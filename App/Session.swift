import AppKit
import DomainCore

final class SurfaceBackground: NSView {
    override func draw(_ dirtyRect: NSRect) { NSColor.windowBackgroundColor.setFill(); bounds.fill() }
}

final class SyntheticFrame: NSView {
    var snapshot: DemoSnapshot?
    private(set) var drawCount = 0
    private(set) var firstFrames: [[String: Any]] = []
    var recordedGeneration: UInt64?
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        drawCount += 1
        NSColor.black.setFill(); bounds.fill()
        guard let s = snapshot, s.canPresent else { return }
        if recordedGeneration != s.generation {
            firstFrames.append(["guid": s.selectedGUID!, "generation": s.generation, "profile": s.profileID,
                                "width": s.frameWidth, "height": s.frameHeight])
            recordedGeneration = s.generation
        }
        NSColor.systemBlue.setFill(); bounds.fill()
        NSColor.systemOrange.setFill(); NSRect(x: 12, y: 12, width: 140, height: 90).fill()
        NSColor.systemGreen.setFill(); NSRect(x: 490, y: 250, width: 130, height: 90).fill()
        let text = "SYNTHETIC FRAME • \(s.frameWidth)×\(s.frameHeight)\n\(s.selectedGUID!)\nGeneration \(s.generation) • \(s.profileID)\n\(s.workMarker)\nNot a real desktop or physical sharpness proof"
        (text as NSString).draw(in: NSRect(x: 20, y: 130, width: 600, height: 180), withAttributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 16, weight: .medium), .foregroundColor: NSColor.white])
    }
}

@MainActor final class SessionSurface: NSObject, NSWindowDelegate {
    let guid: String
    let window: NSWindow
    let frameView = SyntheticFrame(frame: NSRect(x: 20, y: 185, width: 640, height: 360))
    let status = NSTextField(wrappingLabelWithString: "")
    let overlay = NSTextField(labelWithString: "LOCAL OVERLAY — framebuffer transform unchanged")
    var controls: [String: NSButton] = [:]
    weak var controller: AppController?
    var settled = false
    var transitioning = false
    var fullscreenEvents: [String] = []
    init(guid: String, controller: AppController) {
        self.guid = guid; self.controller = controller
        window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 900, height: 680),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        super.init()
        window.title = "Synthetic session viewport — \(guid)"
        window.isReleasedWhenClosed = false; window.collectionBehavior = [.fullScreenPrimary]; window.delegate = self
        let root = SurfaceBackground(frame: NSRect(x: 0, y: 0, width: 900, height: 680))
        let banner = NSTextField(labelWithString: "Synthetic session viewport • SYNTHETIC ONLY • virtual, not physical display evidence")
        banner.frame = NSRect(x: 20, y: 635, width: 860, height: 24); root.addSubview(banner)
        status.frame = NSRect(x: 20, y: 550, width: 860, height: 80); root.addSubview(status)
        root.addSubview(frameView)
        overlay.frame = NSRect(x: 24, y: 505, width: 620, height: 30); overlay.textColor = .white
        overlay.backgroundColor = .black; overlay.drawsBackground = true; root.addSubview(overlay); overlay.isHidden = true
        let items = [("gate-endpoint", "Fake endpoint"), ("gate-auth", "Fake auth"), ("gate-gui", "Fake GUI"),
                     ("disconnect", "Disconnect"), ("reconnect", "Reconnect"), ("overlay", "Toggle overlay"),
                     ("work", "Change fake work"), ("fullscreen", "Local fullscreen"), ("exit-fullscreen", "Local exit fullscreen"),
                     ("corner-tl", "Map top-left"), ("corner-tr", "Map top-right"), ("corner-bl", "Map bottom-left"), ("corner-br", "Map bottom-right"), ("outside", "Map outside"),
                     ("hold", "Hold demoModifier"), ("loseFocus", "Model focus loss"), ("loseCapture", "Model capture loss"),
                     ("losePermission", "Model permission loss"), ("duplicate", "Connect again"), ("diagnostics", "Diagnostics")]
        for (index, item) in items.enumerated() {
            let b = NSButton(title: item.1, target: self, action: #selector(action(_:)))
            b.identifier = NSUserInterfaceItemIdentifier(item.0); b.bezelStyle = .rounded
            b.frame = NSRect(x: 20 + (index % 5) * 174, y: 140 - (index / 5) * 34, width: 170, height: 30)
            controls[item.0] = b; root.addSubview(b)
        }
        window.contentView = root
    }
    func prepare() {
        window.makeKeyAndOrderFront(nil)
        if !window.styleMask.contains(.fullScreen) && !transitioning {
            settled = false; transitioning = true; window.toggleFullScreen(nil)
        } else if !transitioning { settled = true }
    }
    func update(_ s: DemoSnapshot, overlayShown: Bool) {
        status.stringValue = "GUID \(guid) • generation \(s.generation) • profile \(s.profileID) \(s.frameWidth)×\(s.frameHeight)\n\(s.connectionState) / \(s.operationState) • input \(s.canInput) • pressed \(s.pressedCount) • release \(s.releaseDisposition)\n\(s.diagnostics.last ?? "")"
        frameView.snapshot = settled && s.selectedGUID == guid && s.canPresent ? s : nil
        frameView.needsDisplay = true
        overlay.isHidden = !overlayShown || frameView.snapshot == nil
        controls["hold"]?.isEnabled = s.canInput
    }
    @objc func action(_ sender: NSButton) {
        guard let controller, let id = sender.identifier?.rawValue else { return }
        switch id {
        case "gate-endpoint", "gate-auth", "gate-gui": controller.send("advanceGate", ["gate": String(id.dropFirst(5))])
        case "overlay": controller.overlayShown.toggle(); controller.send("toggleOverlay")
        case "work": controller.send("changeWork", ["marker": "synthetic-work-retained"])
        case "fullscreen": if !transitioning { transitioning = true; window.toggleFullScreen(nil) }
        case "exit-fullscreen": if window.styleMask.contains(.fullScreen) && !transitioning { transitioning = true; window.toggleFullScreen(nil) }
        case "hold": controller.send("holdSyntheticInput", ["id": "demoModifier"])
        case "duplicate": controller.connect()
        case "corner-tl", "corner-tr", "corner-bl", "corner-br", "outside": controller.map(id)
        case "diagnostics": controller.showDiagnostics()
        default: controller.send(id)
        }
    }
    func windowDidEnterFullScreen(_ notification: Notification) {
        fullscreenEvents.append("enter-completed"); settled = true; transitioning = false; controller?.refresh()
    }
    func windowDidExitFullScreen(_ notification: Notification) {
        fullscreenEvents.append("exit-completed"); settled = true; transitioning = false; controller?.refresh()
    }
    func windowDidFailToEnterFullScreen(_ window: NSWindow) { controller?.nativeFailure = "fullscreen-enter-failed" }
    func windowDidFailToExitFullScreen(_ window: NSWindow) { controller?.nativeFailure = "fullscreen-exit-failed" }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        controller?.send("disconnect"); sender.orderOut(nil); return false
    }
}
