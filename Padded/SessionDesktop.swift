import SwiftUI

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
        viewer?.disconnect()
        window = nil
        onClose()
        finishPresentation()
    }

    func windowDidBecomeKey(_ notification: Notification) { onFocus(true) }
    func windowDidResignKey(_ notification: Notification) { onFocus(false) }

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
        onFullscreen(true)
        finishPresentation()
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
            }
            Button("Celá obrazovka") { window?.toggleFullScreen(nil) }
            Button(action: showDomains) {
                Image(systemName: "sidebar.left")
            }.accessibilityLabel("Přehled domén").help("Přehled domén")
            Button("Odpojit") { window?.close() }
        }
    }

    private var fullscreenMenu: some View {
        GeometryReader { geometry in
            let screen = window?.screen
            let rightOfNotch = screen?.auxiliaryTopRightArea
            let buttonCenterX = if let screen, let rightOfNotch, rightOfNotch.width >= 36 {
                rightOfNotch.minX - screen.frame.minX + 18
            } else {
                geometry.size.width - 18
            }
            Menu {
                Section("Zvuk") {
                    Text("Přenos zvuku z domény není dostupný.")
                    Text("Mikrofon je vypnutý. Tato relace ho nemůže přenášet.")
                }
                Section {
                    Button("Ukončit celou obrazovku") { window?.toggleFullScreen(nil) }
                    Button("Přehled domén", action: showDomains)
                    Button("Odpojit", role: .destructive) { window?.close() }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 24)
                    .background(.black.opacity(0.75), in: Capsule())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Nabídka relace")
            .accessibilityIdentifier("session-menu")
            .position(x: buttonCenterX, y: max(14, (rightOfNotch?.height ?? 0) / 2))
        }
    }

    private var requiresPassword: Bool {
        #if PADDED_TEST_APP
        CommandLine.arguments.contains("--prompt-password")
        #else
        false
        #endif
    }

    private func reconnect() {
        guard !requiresPassword || !password.isEmpty else { return }
        viewer.connect(password: password, allowLogin: viewer.signedOut)
        password = ""
    }

    private func updateInputCapture() {
        guard NSApp.isActive, let window, window.isKeyWindow, window.isOnActiveSpace,
              viewer.image != nil else {
            viewer.detach()
            return
        }
        viewer.attach()
    }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color.black
                if let image = viewer.image {
                    GeometryReader { geometry in
                        let target = WindowResolution(size: geometry.size, scale: displayScale)
                        DesktopSurface(frame: image, enabled: viewer.controlling, fillsViewport: fullscreen,
                                       accessibilityGranted: accessibility.granted,
                                       send: viewer.enqueue, detach: viewer.detach)
                            .task(id: target) {
                                await viewer.resize(to: target)
                            }
                    }
                } else {
                    VStack(spacing: 14) {
                        if viewer.active { ProgressView().controlSize(.large) }
                        Text(viewer.account).font(.title.bold())
                        Text(viewer.status)
                        if viewer.active {
                            Text("Čekám na úplný snímek…")
                            Button("Zrušit připojení") { window?.close() }
                        } else {
                            SecureField(requiresPassword ? "Aktuální heslo" : "Heslo (prázdné = uložené)", text: $password)
                                .frame(maxWidth: 250).onSubmit(reconnect)
                            Button(viewer.signedOut ? "Přihlásit a připojit" : "Znovu připojit", action: reconnect)
                                .disabled(requiresPassword && password.isEmpty)
                            Button("Přehled domén", action: showDomains)
                        }
                    }.foregroundStyle(.white).padding()
                }
            }
            if !fullscreen {
                HStack {
                    Text(viewer.account).font(.headline)
                    Spacer()
                    controls
                }.padding(10)
            }
        }.frame(minWidth: 640, minHeight: 380)
        .ignoresSafeArea(.container, edges: fullscreen ? .all : [])
        .overlay {
            if fullscreen && viewer.image != nil { fullscreenMenu }
        }
        .onAppear {
            DispatchQueue.main.async {
                fullscreen = window?.styleMask.contains(.fullScreen) == true
                updateInputCapture()
            }
        }
        .onChange(of: viewer.image != nil) { _, _ in updateInputCapture() }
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
            updateInputCapture()
            DispatchQueue.main.async { updateInputCapture() }
        }
    }
}
