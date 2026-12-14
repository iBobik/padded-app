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
        let menu = NSHostingView(rootView: root.stripMenu(height: area.height))
        menu.safeAreaRegions = []
        let right = screen.auxiliaryTopRightArea
        menu.frame = NSRect(x: (right?.minX ?? area.maxX - 36) - area.minX,
                            y: 0, width: 36, height: area.height)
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
                Menu {
                    AgentControls(viewer: viewer)
                } label: {
                    DomainBadge(name: viewer.displayName, tint: viewer.tint, connected: viewer.agentStatus == .connected)
                }
                .fixedSize()
                .help(viewer.agentStatus.rawValue)
            }
            Button("Celá obrazovka") { window?.toggleFullScreen(nil) }
            Button(action: showDomains) {
                Image(systemName: "sidebar.left")
            }.accessibilityLabel("Přehled domén").help("Přehled domén")
            Button("Odpojit") { window?.close() }
        }
    }

    fileprivate func stripMenu(height: CGFloat) -> some View {
        SessionMenu(viewer: viewer, desktopWindow: desktopWindow, showDomains: showDomains, height: height)
    }

    private struct AgentControls: View {
        @ObservedObject var viewer: Viewer
        var body: some View {
            Section("Doménový agent · \(viewer.account)") {
                Label(viewer.agentStatus.rawValue, systemImage: viewer.agentStatus == .connected
                      ? "checkmark.circle.fill" : "exclamationmark.circle")
                if viewer.agentStatus == .connected {
                    Toggle("Přehrávat zvuk domény", isOn: $viewer.audioEnabled)
                } else {
                    Button("Spustit agenta…") { viewer.launchAgent() }
                        .disabled(viewer.agentStatus != .disconnected || !viewer.presenting)
                }
            }
            if viewer.image != nil {
                Menu("Klávesnice") {
                    Toggle("Přepínat aplikace ⌘Tab v doméně", isOn: $viewer.commandTab)
                    Text("⌘Mezerník · Spotlight v doméně")
                    Text("⌃← a ⌃→ · plochy hostitele")
                    Text("⌘. nebo ⌃⌥Esc · odpoutat vstup")
                    Text("⌃⌥F · celá obrazovka")
                }
                Menu("Informace o obrazu") {
                    ForEach(viewer.imageDiagnostics) { row in
                        Text("\(row.title): \(row.value)")
                    }
                }
            }
            Menu("Rozlišení celé obrazovky") {
                Picker("Měřítko", selection: $viewer.displayProfile) {
                    ForEach(DisplayProfile.allCases, id: \.self) { Text($0.title).tag($0) }
                }.pickerStyle(.inline)
            }
        }
    }

    private struct SessionMenu: View {
        @ObservedObject var viewer: Viewer
        let desktopWindow: () -> NSWindow?
        let showDomains: () -> Void
        let height: CGFloat

        var body: some View {
            Menu {
                AgentControls(viewer: viewer)
                Section {
                    Button("Ukončit celou obrazovku") { desktopWindow()?.toggleFullScreen(nil) }
                    Button("Přehled domén", action: showDomains)
                    Button("Odpojit", role: .destructive) { desktopWindow()?.close() }
                }
            } label: {
                Image(nsImage: NSImage(size: NSSize(width: 36, height: height)))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Nabídka relace · \(viewer.displayName)")
            .accessibilityValue(viewer.agentStatus.rawValue)
            .accessibilityIdentifier("session-menu")
            .frame(width: 36, height: height)
            // Native menu labels can discard SwiftUI backgrounds. Paint the
            // badge above the control, outside both its label and VNC content.
            .overlay {
                DomainBadge(name: viewer.displayName, tint: viewer.tint,
                            connected: viewer.agentStatus == .connected, height: height)
                    .allowsHitTesting(false).accessibilityHidden(true)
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
                              fileDrop: accept, highlightDrop: { dropping = $0 }, commandTab: viewer.commandTab)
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
                                SecureField("Heslo účtu \(viewer.account)", text: $password)
                                    .frame(maxWidth: 250).onSubmit(reconnect)
                                Text(password.utf8.count > 63 ? "Heslo může mít nejvýše 63 bajtů." :
                                     "Po připojení se Padded pokusí heslo uložit.").font(.caption)
                                Button("Vygenerovat a nastavit nové heslo…") {
                                    password = ""
                                    changingPassword = true
                                }
                            }
                            Button(viewer.signedOut ? "Přihlásit a připojit" : "Znovu připojit", action: reconnect)
                                .disabled(requiresPassword && !(1...63).contains(password.utf8.count))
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
        .sheet(isPresented: $changingPassword) {
            if let identity = viewer.loginIdentity {
                PasswordChange(account: viewer.account, identity: identity) { secret in
                    viewer.connect(password: secret, allowLogin: viewer.signedOut)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            if fullscreen && viewer.displayStrip == nil { stripMenu(height: 28) }
        }
        .ignoresSafeArea(.container, edges: fullscreen ? .all : [])
        .overlay {
            if dropping && viewer.agentStatus == .connected && viewer.image != nil {
                RoundedRectangle(cornerRadius: 16).stroke(.white, lineWidth: 3).padding(10)
                    .background(viewer.tint.color.opacity(0.35))
                    .overlay {
                        Label("Zkopírovat do Stažených · \(viewer.displayName)", systemImage: "square.and.arrow.down")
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
                Label("Kopíruji do Stažených…", systemImage: "arrow.down.doc")
                    .padding().background(.regularMaterial, in: Capsule()).padding(.bottom, 60)
            } else if let message = viewer.notice {
                Text(message).foregroundStyle(.white).padding(10)
                    .background(.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 10))
                    .padding(.bottom, 60).allowsHitTesting(false)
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
