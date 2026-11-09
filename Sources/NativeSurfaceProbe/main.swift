import AppKit
import SwiftUI

// This paints only generated data in our own view. No screen-reading API.
final class Framebuffer: NSView {
    private(set) var drawCount = 0
    override func draw(_ dirtyRect: NSRect) {
        drawCount += 1
        NSColor.systemBlue.setFill()
        bounds.fill()
        NSColor.systemOrange.setFill()
        NSRect(x: 20, y: 20, width: 120, height: 80).fill()
        ("SYNTHETIC framebuffer — not a remote session" as NSString).draw(
            at: NSPoint(x: 20, y: 140),
            withAttributes: [.foregroundColor: NSColor.white, .font: NSFont.systemFont(ofSize: 17)])
    }
}

@MainActor
final class Probe: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let output: URL
    var window: NSWindow!
    var framebuffer: Framebuffer!
    var button: NSButton!
    var hosting: NSHostingView<Text>!
    var steps: [String] = []
    var clicked = false
    var finished = false

    init(output: URL) { self.output = output }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard Thread.isMainThread else { finish("main-thread"); return }
        window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 640, height: 360),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable],
                          backing: .buffered, defer: false)
        window.title = "SYNTHETIC — Native prerequisite probe"
        window.collectionBehavior = [.fullScreenPrimary]
        window.delegate = self
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 640, height: 360))
        hosting = NSHostingView(rootView: Text("SYNTHETIC SwiftUI hosting — prerequisite only"))
        hosting.frame = NSRect(x: 10, y: 300, width: 620, height: 50)
        root.addSubview(hosting)
        framebuffer = Framebuffer(frame: NSRect(x: 10, y: 60, width: 620, height: 230))
        root.addSubview(framebuffer)
        button = NSButton(title: "Run synthetic action", target: self, action: #selector(action(_:)))
        button.frame = NSRect(x: 20, y: 10, width: 230, height: 40)
        root.addSubview(button)
        window.contentView = root
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
        steps.append("main-thread-NSApplication-NSWindow-NSHostingView")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.inspect() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { self.finish("fullscreen-or-render-timeout") }
    }

    @objc func action(_ sender: NSButton) { clicked = sender === button }

    func capture(_ view: NSView, name: String) throws {
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            throw NSError(domain: "probe", code: 1)
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard bitmap.pixelsWide > 0, bitmap.pixelsHigh > 0,
              let bytes = bitmap.bitmapData,
              Set(UnsafeBufferPointer(start: bytes, count: bitmap.bytesPerRow * bitmap.pixelsHigh)).count > 8,
              let data = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "probe", code: 2)
        }
        try data.write(to: output.appendingPathComponent(name))
    }

    func inspect() {
        guard window.isVisible, framebuffer.drawCount > 0,
              button.hitTest(NSPoint(x: button.bounds.midX, y: button.bounds.midY)) != nil else {
            finish("visible-render-or-control-hit-test"); return
        }
        do {
            try capture(framebuffer, name: "framebuffer.png")
            try capture(hosting, name: "hosting.png")
            try capture(window.contentView!, name: "window.png")
        } catch { finish("own-view-bitmap: \(error)"); return }
        steps.append("drawn-framebuffer-and-nonblank-own-view-bitmaps")
        button.performClick(nil)
        guard clicked else { finish("NSButton-target-action"); return }
        steps.append("real-NSButton-hitTest-performClick-target-action")
        window.toggleFullScreen(nil)
    }

    func windowDidEnterFullScreen(_ notification: Notification) {
        guard window.styleMask.contains(.fullScreen) else { finish("enter-style"); return }
        steps.append("fullscreen-enter-completed")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.window.toggleFullScreen(nil) }
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        guard !window.styleMask.contains(.fullScreen) else { finish("exit-style"); return }
        steps.append("fullscreen-exit-completed")
        finish(nil)
    }

    func windowDidFailToEnterFullScreen(_ window: NSWindow) { finish("fullscreen-enter-failed") }
    func windowDidFailToExitFullScreen(_ window: NSWindow) { finish("fullscreen-exit-failed") }

    func finish(_ failure: String?) {
        guard !finished else { return }
        finished = true
        let receipt: [String: Any] = [
            "schemaVersion": 1, "status": failure == nil ? "pass" : "blocked",
            "steps": steps, "failure": failure ?? "none",
            "limitation": "Own synthetic views and current display only; not endpoint, physical display, permission or product acceptance.",
        ]
        do {
            try JSONSerialization.data(withJSONObject: receipt, options: [.prettyPrinted, .sortedKeys])
                .write(to: output.appendingPathComponent("native-probe.json"))
        } catch { fputs("NATIVE-EVIDENCE-BLOCKED: receipt write \(error)\n", stderr); exit(1) }
        if let failure { fputs("NATIVE-EVIDENCE-BLOCKED: \(failure)\n", stderr) }
        exit(failure == nil ? 0 : 1)
    }
}

guard CommandLine.arguments.count == 2 else {
    fputs("usage: NativeSurfaceProbe OUTPUT_ROOT\n", stderr); exit(2)
}
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let probe = Probe(output: output)
    app.delegate = probe
    app.run()
}
