import SwiftUI

@MainActor
private final class DesktopWindow: NSWindow {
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
    private var window: NSWindow?
    private weak var viewer: Viewer?
    private var presented: (() -> Void)?
    var onFocus: (Bool) -> Void = { _ in }
    var onFullscreen: (Bool) -> Void = { _ in }
    var onClose: () -> Void = {}

    func show(viewer: Viewer, showDomains: @escaping () -> Void) {
        let window = DesktopWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: 640),
                                   styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                   backing: .buffered, defer: false, screen: NSApp.keyWindow?.screen)
        window.title = "Padded · \(viewer.account)"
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

    func windowDidEnterFullScreen(_ notification: Notification) {
        onFullscreen(true)
        finishPresentation()
    }

    func windowDidExitFullScreen(_ notification: Notification) { onFullscreen(false) }
    func windowDidFailToEnterFullScreen(_ window: NSWindow) { finishPresentation() }

    private func finishPresentation() {
        let callback = presented
        presented = nil
        callback?()
    }

    func bringToFront() { window?.makeKeyAndOrderFront(nil) }
    func close() { window?.close() }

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

    private func reconnect() {
        viewer.connect(password: password)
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
                        DesktopSurface(frame: image, enabled: viewer.controlling,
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
                            SecureField("Heslo (prázdné = uložené)", text: $password)
                                .frame(maxWidth: 250).onSubmit(reconnect)
                            Button("Znovu připojit", action: reconnect)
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
