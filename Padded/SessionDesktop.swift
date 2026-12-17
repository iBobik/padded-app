import SwiftUI

@MainActor
private final class CameraPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
}

@MainActor
private final class DesktopWindow: NSWindow {
    func setFullscreenChrome(_ fullscreen: Bool) {
        if styleMask.contains(.fullSizeContentView) != fullscreen {
            if fullscreen { styleMask.insert(.fullSizeContentView) }
            else { styleMask.remove(.fullSizeContentView) }
        }
        titleVisibility = fullscreen ? .hidden : .visible
        titlebarAppearsTransparent = fullscreen
        (contentView as? NSHostingView<SessionDesktop>)?.safeAreaRegions = fullscreen ? [] : .all
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = fullscreen
        }
    }

    override func sendEvent(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        if event.type == .keyDown, flags == [.control, .option],
           event.charactersIgnoringModifiers?.lowercased() == "f" {
            if !event.isARepeat { toggleFullScreen(nil) }
            return
        }
        super.sendEvent(event)
    }
}

@MainActor
final class DesktopWindowController: NSObject, NSWindowDelegate {
    private var window: DesktopWindow?
    private var cameraPanel: CameraPanel?
    private var inFullscreen = false
    private weak var viewer: Viewer?
    private var presented: (() -> Void)?
    var onFocus: (Bool) -> Void = { _ in }
    var onFullscreen: (Bool) -> Void = { _ in }
    var onClose: () -> Void = {}

    func show(viewer: Viewer, title: String, showDomains: @escaping () -> Void) {
        let window = DesktopWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: 640),
                                   styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                   backing: .buffered, defer: false, screen: NSApp.keyWindow?.screen)
        window.title = title
        window.setAccessibilityIdentifier("domain-desktop:\(viewer.account)")
        // AppKit would otherwise put a new desktop in a tab of the fullscreen window.
        window.tabbingMode = .disallowed
        window.collectionBehavior = [.fullScreenNone, .fullScreenDisallowsTiling]
        window.contentMinSize = NSSize(width: 640, height: 380)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = NSHostingView(rootView: SessionDesktop(
            viewer: viewer, desktopWindow: { [weak window] in window }, showDomains: showDomains))
        window.center()
        self.window = window
        self.viewer = viewer
        viewer.desktopWindow = window
        window.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { [weak window] in
            window?.collectionBehavior = [.fullScreenPrimary, .fullScreenDisallowsTiling]
        }
    }

    func enterFullscreen(presented: @escaping () -> Void) {
        guard let window, !window.styleMask.contains(.fullScreen) else { presented(); return }
        self.presented = presented
        DispatchQueue.main.async { [weak self, weak window] in
            guard let self, let window, self.window === window else { return }
            window.makeKeyAndOrderFront(nil)
            window.toggleFullScreen(nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        removeCameraPanel()
        viewer?.disconnect()
        window = nil
        onClose()
        finishPresentation()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        onFocus(true)
        cameraPanel?.level = .statusBar
    }
    func windowDidResignKey(_ notification: Notification) {
        onFocus(false)
        cameraPanel?.level = .normal
    }

    func window(_ window: NSWindow, willUseFullScreenContentSize proposedSize: NSSize) -> NSSize {
        window.screen?.frame.size ?? proposedSize
    }

    func window(_ window: NSWindow,
                willUseFullScreenPresentationOptions proposedOptions: NSApplication.PresentationOptions)
        -> NSApplication.PresentationOptions {
        [.fullScreen, .hideMenuBar, .hideDock]
    }

    func windowWillEnterFullScreen(_ notification: Notification) { window?.setFullscreenChrome(true) }

    func windowDidEnterFullScreen(_ notification: Notification) {
        window?.setFullscreenChrome(true)
        inFullscreen = true
        updateCameraPanel()
        onFullscreen(true)
        finishPresentation()
    }

    func windowDidChangeScreen(_ notification: Notification) {
        updateCameraPanel()
    }

    func windowDidResize(_ notification: Notification) {
        updateCameraPanel()
    }

    private func removeCameraPanel() {
        guard let panel = cameraPanel else { return }
        cameraPanel = nil
        viewer?.displayStrip = nil
        window?.removeChildWindow(panel)
        panel.orderOut(nil)
        panel.contentView = nil
    }

    private func updateCameraPanel() {
        guard inFullscreen, let window, let screen = window.screen, let viewer,
              let root = (window.contentView as? NSHostingView<SessionDesktop>)?.rootView,
              let area = DesktopStrip.area(screen: screen.frame, window: window.frame,
                                           inset: screen.safeAreaInsets.top)
        else { removeCameraPanel(); return }
        guard cameraPanel?.frame != area else { return }
        removeCameraPanel()
        let panel = CameraPanel(contentRect: area, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
        panel.collectionBehavior = [.fullScreenAuxiliary, .ignoresCycle]
        panel.isReleasedWhenClosed = false
        panel.hasShadow = false
        panel.isMovable = false
        panel.acceptsMouseMovedEvents = true
        panel.hidesOnDeactivate = false
        let strip = DesktopStrip(frame: NSRect(origin: .zero, size: area.size))
        let right = screen.auxiliaryTopRightArea
        let overlap: CGFloat = right == nil ? 0 : 16
        let bottomInset = 2 / screen.backingScaleFactor
        let menu = NSHostingView(rootView: root.stripMenu(height: area.height - bottomInset, overlap: overlap))
        menu.safeAreaRegions = []
        menu.frame = NSRect(x: (right?.minX ?? area.maxX - 36) - area.minX - overlap,
                            y: bottomInset, width: 36 + overlap, height: area.height - bottomInset)
        strip.addSubview(menu)
        panel.contentView = strip
        cameraPanel = panel
        window.addChildWindow(panel, ordered: .above)
        panel.level = window.isKeyWindow ? .statusBar : .normal
        panel.setFrame(area, display: true)
        if window.isOnActiveSpace { panel.orderFront(nil) }
        viewer.displayStrip = strip
    }

    func windowWillExitFullScreen(_ notification: Notification) {
        inFullscreen = false
        removeCameraPanel()
    }

    func windowDidFailToExitFullScreen(_ window: NSWindow) {
        inFullscreen = true
        updateCameraPanel()
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        window?.setFullscreenChrome(false)
        onFullscreen(false)
    }

    func windowDidFailToEnterFullScreen(_ window: NSWindow) {
        self.window?.setFullscreenChrome(false)
        finishPresentation()
    }

    private func finishPresentation() {
        let callback = presented
        presented = nil
        callback?()
    }

    func bringToFront() { window?.makeKeyAndOrderFront(nil) }
    func close() { window?.close() }
    func rename(_ title: String) { window?.title = title }

    func toggleFullscreen() {
        guard let window else { return }
        window.makeKeyAndOrderFront(nil)
        window.toggleFullScreen(nil)
    }
}

struct SessionDesktop: View {
    @ObservedObject var viewer: Viewer
    let desktopWindow: () -> NSWindow?
    let showDomains: () -> Void
    @Environment(\.displayScale) private var displayScale
    @ObservedObject private var accessibility = AccessibilityPermission.shared
    @State private var fullscreen = false
    @State private var password = ""
    @State private var changingPassword = false
    @State private var setup = false
    @State private var dropping = false
    private var window: NSWindow? { desktopWindow() }

    private var controls: some View {
        HStack {
            if let image = viewer.image {
                VStack(alignment: .leading) {
                    Text("Displej: \(image.width) × \(image.height) px")
                    if let request = viewer.resolutionRequest,
                       image.width != request.target.pixelWidth || image.height != request.target.pixelHeight {
                        switch request.status {
                        case .sending: Text("Vyjednávám rozlišení…")
                        case .sent: Text("Požadováno: \(request.target.pixelWidth) × \(request.target.pixelHeight)")
                        case .failed: Text("Rozlišení se nepodařilo vyžádat.")
                        }
                    }
                }.font(.caption).frame(height: 32)
                SessionMenu(viewer: viewer, desktopWindow: desktopWindow, showDomains: showDomains,
                            height: 26, overlap: 0, fullscreen: false)
            }
            Button("Celá obrazovka") { window?.toggleFullScreen(nil) }
            Button(action: showDomains) {
                Image(systemName: "sidebar.left")
            }.accessibilityLabel("Přehled domén").help("Přehled domén")
            Button("Odpojit") { window?.close() }
        }
    }

    fileprivate func stripMenu(height: CGFloat, overlap: CGFloat = 0) -> some View {
        SessionMenu(viewer: viewer, desktopWindow: desktopWindow, showDomains: showDomains,
                    height: height, overlap: overlap, fullscreen: true)
    }

    private struct SessionMenu: View {
        @ObservedObject var viewer: Viewer
        let desktopWindow: () -> NSWindow?
        let showDomains: () -> Void
        let height: CGFloat
        let overlap: CGFloat
        let fullscreen: Bool

        var body: some View {
            DomainBadge(name: viewer.displayName, tint: viewer.tint, height: height, overlap: overlap,
                        fullName: fullscreen && overlap == 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .overlay {
                    SessionMenuButton(viewer: viewer, desktopWindow: desktopWindow,
                                      showDomains: showDomains, fullscreen: fullscreen)
                }
        }
    }

    private var requiresPassword: Bool {
        #if PADDED_TEST_APP
        CommandLine.arguments.contains("--prompt-password")
        #else
        viewer.needsPassword
        #endif
    }

    private func reconnect() {
        guard !requiresPassword || (1...63).contains(password.utf8.count) else { return }
        viewer.connect(password: password, allowLogin: viewer.signedOut)
        password = ""
    }

    private func updateInputCapture() {
        guard NSApp.isActive, let window, window.isKeyWindow, window.isOnActiveSpace,
              viewer.presenting else {
            viewer.detach()
            return
        }
        viewer.attach()
    }

    private func liveDesktop(_ image: CGImage) -> some View {
        let accept: ((NSPasteboard) -> Bool)?
        if viewer.agentStatus == .connected && !viewer.dropInProgress {
            accept = { board in viewer.receiveDrop(board) }
        } else { accept = nil }
        return DesktopSurface(frame: image, enabled: viewer.controlling, fillsViewport: fullscreen,
                              accessibilityGranted: accessibility.granted,
                              send: viewer.enqueue, detach: viewer.detach, strip: viewer.displayStrip,
                              fileDrop: accept, highlightDrop: { dropping = $0 })
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color.black
                if viewer.image != nil {
                    GeometryReader { geometry in
                        let size = CGSize(width: geometry.size.width,
                                          height: geometry.size.height + (viewer.displayStrip?.bounds.height ?? 0))
                        let scale = viewer.displayProfile.scale(backing: displayScale, fullscreen: fullscreen)
                        let target = WindowResolution(size: size, scale: scale)
                        Color.clear.task(id: target) { await viewer.resize(to: target) }
                    }.allowsHitTesting(false)
                }
                if viewer.presenting, let image = viewer.image {
                    liveDesktop(image)
                } else {
                    if let preview = viewer.preview {
                        Image(decorative: preview, scale: 1).resizable().interpolation(.high)
                            .overlay(.black.opacity(0.45)).allowsHitTesting(false)
                    }
                    VStack(spacing: 14) {
                        if viewer.active { ProgressView().controlSize(.large) }
                        Text(viewer.displayName).font(.title.bold())
                        Text(viewer.status)
                        if viewer.active {
                            Text(viewer.image == nil ? "Čekám na úplný snímek…" : "Nastavuji rozlišení…")
                            Button("Zrušit připojení") { window?.close() }
                        } else {
                            if requiresPassword {
                                #if !PADDED_TEST_PLAINTEXT
                                if viewer.canRetryUnlock {
                                    Button {
                                        password = ""
                                        viewer.connect(allowLogin: viewer.signedOut)
                                    } label: {
                                        Label("Zkusit Touch ID znovu", systemImage: "touchid")
                                    }
                                }
                                #endif
                                SecureField("Heslo účtu \(viewer.account)", text: $password)
                                    .frame(maxWidth: 250).onSubmit(reconnect)
                                Text(password.utf8.count > 63 ? "Heslo může mít nejvýše 63 bajtů." :
                                     "Zadej heslo domény, ne správce Macu.").font(.caption)
                                Button("Vygenerovat a nastavit nové heslo…") {
                                    password = ""
                                    changingPassword = true
                                }
                            }
                            Button(viewer.signedOut ? "Přihlásit a připojit" : "Znovu připojit", action: reconnect)
                                .disabled(requiresPassword && !(1...63).contains(password.utf8.count))
                            Button("Průvodce nastavením…") { setup = true }
                            Button("Přehled domén", action: showDomains)
                        }
                    }.foregroundStyle(.white).padding(24)
                        .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 18))
                }
            }
            if !fullscreen {
                HStack {
                    Text(viewer.account).font(.headline)
                    Spacer()
                    controls
                }.frame(height: 32).padding(10)
            }
        }.frame(minWidth: 640, minHeight: 380)
        .sheet(isPresented: $setup) { SetupGuide(account: viewer.account) }
        .sheet(isPresented: $changingPassword) {
            if let identity = viewer.loginIdentity {
                PasswordChange(account: viewer.account, identity: identity, reconnect: true) { secret, stored in
                    viewer.connect(password: secret, allowLogin: viewer.signedOut, alreadyStored: stored)
                }
            }
        }
        .overlay(alignment: .top) {
            if fullscreen && viewer.displayStrip == nil { stripMenu(height: 28) }
        }
        .ignoresSafeArea(.container, edges: fullscreen ? .all : [])
        .overlay {
            if dropping && viewer.agentStatus == .connected && viewer.image != nil {
                RoundedRectangle(cornerRadius: 16).stroke(.white, lineWidth: 3).padding(10)
                    .background(viewer.tint.color.opacity(0.35))
                    .overlay {
                        Label("Zkopírovat na plochu · \(viewer.displayName)", systemImage: "square.and.arrow.down")
                            .font(.headline).padding().background(.regularMaterial, in: Capsule())
                    }.allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) {
            if viewer.presenting && !viewer.controlling && !dropping && !viewer.dropInProgress && viewer.notice == nil {
                HStack {
                    Text("Vstup je odpoutaný")
                    Button("Převzít vstup") {
                        window?.makeKeyAndOrderFront(nil)
                        updateInputCapture()
                    }
                    Button("Přehled domén", action: showDomains)
                }.padding(12).background(.regularMaterial, in: Capsule()).padding(.bottom, 30)
            } else if viewer.dropInProgress {
                Label("Kopíruji na plochu domény…", systemImage: "arrow.down.doc")
                    .padding().background(.regularMaterial, in: Capsule()).padding(.bottom, 60)
            } else if let message = viewer.notice {
                Text(message).foregroundStyle(.white).padding(10)
                    .background(.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 10))
                    .padding(.bottom, 60).allowsHitTesting(false)
            } else if viewer.offerAgentSetup && viewer.agentStatus == .disconnected && viewer.controlling && !dropping {
                HStack(spacing: 12) {
                    Label("Schránka a soubory jsou volitelné.", systemImage: "doc.on.clipboard")
                    Button("Propojit bez správce…", action: viewer.explainAgentSetup)
                    Button("Skrýt", action: viewer.dismissAgentSetup)
                        .help("Návod zůstane v nabídce domény.")
                }.padding(12).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                    .padding(.bottom, 30)
            }
        }
        .onAppear {
            DispatchQueue.main.async {
                fullscreen = window?.styleMask.contains(.fullScreen) == true
                updateInputCapture()
            }
        }
        .onChange(of: viewer.presenting) { _, _ in
            dropping = false
            updateInputCapture()
        }
        .onChange(of: accessibility.granted) { old, granted in
            if old && !granted { viewer.detach() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { note in
            if note.object as? NSWindow === window {
                fullscreen = true
                updateInputCapture()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)) { note in
            if note.object as? NSWindow === window {
                fullscreen = false
                updateInputCapture()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            if note.object as? NSWindow === window {
                DispatchQueue.main.async { updateInputCapture() }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { note in
            if note.object as? NSWindow === window { viewer.detach() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            DispatchQueue.main.async { updateInputCapture() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
            viewer.detach()
        }
        .onReceive(NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.activeSpaceDidChangeNotification)) { _ in
            dropping = false
            viewer.cancelDrop()
            viewer.detach()
            updateInputCapture()
            DispatchQueue.main.async { updateInputCapture() }
        }
    }
}
