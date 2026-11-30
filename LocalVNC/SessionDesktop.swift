import SwiftUI

struct WindowResolution: Equatable {
    let width, height, pixelWidth, pixelHeight: Int32
    init?(size: CGSize, scale: CGFloat) {
        guard size.width >= 1, size.height >= 1, scale >= 1,
              size.width * scale <= 8192, size.height * scale <= 8192 else { return nil }
        width = Int32(size.width.rounded())
        height = Int32(size.height.rounded())
        pixelWidth = Int32((size.width * scale).rounded())
        pixelHeight = Int32((size.height * scale).rounded())
    }
}

struct SessionDesktop: View {
    @ObservedObject var viewer: Viewer
    @Environment(\.openWindow) private var openWindow
    @Environment(\.displayScale) private var displayScale
    @AppStorage("openDesktopFullscreen") private var preferFullscreen = true
    @State private var fullscreen = false
    @State private var panel = false
    @State private var initialPresentation = true
    private var window: NSWindow? {
        NSApp.windows.first { $0.identifier?.rawValue == "viewer" || $0.title == "Padded · Local VNC" }
    }

    private var controls: some View {
        HStack {
            Button(viewer.controlling ? "Odpoutat vstup (⌘.)" : "Poznávám plochu – ovládat") {
                if viewer.controlling { viewer.detach() } else { viewer.controlling = true }
            }.disabled(viewer.image == nil)
            if let image = viewer.image {
                VStack(alignment: .leading) {
                    Text("Displej: \(image.width) × \(image.height) px")
                    if let target = viewer.requestedResolution,
                       image.width != target.pixelWidth || image.height != target.pixelHeight {
                        Text(viewer.resizeSent ? "Požadováno: \(target.pixelWidth) × \(target.pixelHeight)" : "Rozlišení se nepodařilo vyžádat.")
                    }
                }.font(.caption).frame(height: 32)
            }
            Button(fullscreen ? "Zpět do okna" : "Celá obrazovka") { toggleFullscreen() }
            Button { openWindow(id: "domains") } label: {
                Image(systemName: "sidebar.left")
            }.accessibilityLabel("Přehled domén").help("Přehled domén")
            Button("Odpojit") { viewer.disconnect() }.disabled(!viewer.active)
        }
    }

    private func toggleFullscreen() {
        guard let window else { return }
        window.collectionBehavior.subtract([.fullScreenNone, .fullScreenAuxiliary])
        window.collectionBehavior.insert(.fullScreenPrimary)
        window.makeKeyAndOrderFront(nil)
        window.toggleFullScreen(nil)
    }

    private func presentDesktop() {
        guard initialPresentation, viewer.image != nil, let window else { return }
        initialPresentation = false
        if preferFullscreen && !window.styleMask.contains(.fullScreen) {
            DispatchQueue.main.async { toggleFullscreen() }
        }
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
                                guard let target else { return }
                                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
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
                        } else {
                            Button("Znovu připojit") { viewer.connect() }.disabled(viewer.account.isEmpty)
                            Button("Přehled domén") { openWindow(id: "domains") }
                        }
                    }.foregroundStyle(.white).padding()
                }
            }.overlay(alignment: .topTrailing) {
                if fullscreen {
                    VStack(alignment: .trailing) {
                        Button(panel ? "Skrýt panel" : "Panel relace") { panel.toggle() }
                        if panel {
                            Text(viewer.status)
                            controls
                        }
                    }.padding(8).background(.regularMaterial).padding(8)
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
                presentDesktop()
            }
        }
        .onChange(of: viewer.image != nil) { _, _ in presentDesktop() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didEnterFullScreenNotification)) { note in
            if note.object as? NSWindow === window { fullscreen = true; panel = false }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)) { note in
            if note.object as? NSWindow === window { fullscreen = false; panel = false }
        }
        .onDisappear { viewer.disconnect(); initialPresentation = true }
    }
}
