import SwiftUI
import Carbon.HIToolbox

enum DesktopInput {
    case key(UInt32, Bool)
    case pointer(Int32, Int32, Int32)
    case wheel(Int32, Int32, Int32)
    case spotlight
    case release
}

struct DesktopSurface: NSViewRepresentable {
    let frame: CGImage
    let enabled: Bool
    let send: (DesktopInput) -> Void
    let detach: () -> Void

    func makeNSView(context: Context) -> DesktopViewport { DesktopViewport() }
    func updateNSView(_ viewport: DesktopViewport, context: Context) {
        let view = viewport.surface
        view.frameImage = frame
        viewport.updateGeometry()
        view.send = send
        view.detach = detach
        if view.enabled != enabled {
            view.enabled = enabled
            if enabled { view.captureFocus() }
            else { view.clearInput() }
        }
    }
}

final class DesktopViewport: NSScrollView {
    let surface = DesktopView()
    private var previousImageSize: CGSize = .zero

    override init(frame: NSRect) {
        super.init(frame: frame)
        drawsBackground = true
        backgroundColor = .black
        scrollerStyle = .overlay
        autohidesScrollers = true
        documentView = surface
    }
    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    override func layout() {
        super.layout()
        updateGeometry()
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateGeometry()
    }

    func updateGeometry() {
        guard let image = surface.frameImage else { return }
        if !hasHorizontalScroller { hasHorizontalScroller = true }
        if !hasVerticalScroller { hasVerticalScroller = true }
        let pixel = 1 / (window?.backingScaleFactor ?? 1)
        let viewport = contentView.bounds.size
        let imageSize = CGSize(width: CGFloat(image.width) * pixel, height: CGFloat(image.height) * pixel)
        let size = CGSize(width: max(viewport.width, imageSize.width), height: max(viewport.height, imageSize.height))
        if size != surface.frame.size { surface.setFrameSize(size) }
        if previousImageSize != imageSize {
            contentView.scroll(to: CGPoint(x: 0, y: max(0, size.height - viewport.height)))
            reflectScrolledClipView(contentView)
            previousImageSize = imageSize
        }
    }
}

final class DesktopView: NSView {
    var frameImage: CGImage? { didSet { needsDisplay = true } }
    var enabled = false
    var send: ((DesktopInput) -> Void)?
    var detach: (() -> Void)?
    private var mask: Int32 = 0
    private var held = [UInt16: UInt32]()
    private var scrollRemainder = 0.0
    override var acceptsFirstResponder: Bool { true }
    private var escapeMonitor: Any?
    private var spotlightKey: EventHotKeyRef?
    private var spotlightHandler: EventHandlerRef?

    // Register just this chord while the confirmed surface has focus. A system
    // reservation may win; the Session menu offers the same remote action.
    private func registerSpotlight() {
        guard focused, spotlightHandler == nil else { return }
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let id = EventHotKeyID(signature: 0x50564453, id: 1)
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, event, data in
            guard let event, let data else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard result == noErr, id.signature == 0x50564453, id.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            let view = Unmanaged<DesktopView>.fromOpaque(data).takeUnretainedValue()
            if view.focused { view.send?(.spotlight) }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &spotlightHandler)
        guard installed == noErr else { return }
        if RegisterEventHotKey(UInt32(kVK_Space), UInt32(cmdKey), id, GetApplicationEventTarget(),
                               0, &spotlightKey) != noErr { unregisterSpotlight() }
    }

    private func unregisterSpotlight() {
        if let spotlightKey { UnregisterEventHotKey(spotlightKey); self.spotlightKey = nil }
        if let spotlightHandler { RemoveEventHandler(spotlightHandler); self.spotlightHandler = nil }
    }

    private static func isLocalEscape(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        return (event.charactersIgnoringModifiers == "." && flags == .command)
            || (event.keyCode == 53 && flags == [.control, .option])
    }

    func captureFocus() {
        window?.makeFirstResponder(self)
        registerSpotlight()
        guard escapeMonitor == nil else { return }
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.enabled, self.window?.isKeyWindow == true,
                  Self.isLocalEscape(event) else { return event }
            self.lostFocus()
            return nil
        }
    }

    override func accessibilityLabel() -> String? { "Obraz vzdálené plochy" }
    override func accessibilityRole() -> NSAccessibility.Role? { .image }
    override func accessibilityHelp() -> String? {
        guard enabled else { return "Vstup je odpoutaný." }
        return spotlightKey != nil ? "⌘Space je registrovaný pro doménu. ⌘. odpoutá vstup."
            : "Systém neuvolnil ⌘Space. Použij nabídku Relace. ⌘. odpoutá vstup."
    }
    override func isAccessibilityElement() -> Bool { true }

    private var destination: CGRect {
        guard let image = frameImage else { return .zero }
        let scale = 1 / (window?.backingScaleFactor ?? 1)
        let size = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
        var rect = CGRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                          width: size.width, height: size.height)
        // Centering a small image can otherwise put its origin between two backing pixels.
        let pixels = convertToBacking(rect)
        rect.origin = convertFromBacking(CGRect(x: pixels.minX.rounded(), y: pixels.minY.rounded(),
                                                width: pixels.width, height: pixels.height)).origin
        return rect
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        if let frameImage, let context = NSGraphicsContext.current?.cgContext {
            context.interpolationQuality = .none
            context.draw(frameImage, in: destination)
        }
    }

    override func viewDidMoveToWindow() {
        NotificationCenter.default.removeObserver(self)
        if let window {
            NotificationCenter.default.addObserver(self, selector: #selector(lostFocus),
                name: NSWindow.didResignKeyNotification, object: window)
            window.acceptsMouseMovedEvents = true
        }
    }
    @objc private func lostFocus() {
        guard enabled else { return }
        enabled = false
        clearInput()
        detach?()
    }
    override func resignFirstResponder() -> Bool { lostFocus(); return true }
    func clearInput() {
        unregisterSpotlight()
        if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor); self.escapeMonitor = nil }
        held.removeAll()
        mask = 0
        scrollRemainder = 0
    }
    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil { lostFocus() }
        super.viewWillMove(toWindow: newWindow)
    }
    private var focused: Bool { enabled && window?.isKeyWindow == true && window?.firstResponder === self }

    private func position(_ event: NSEvent, clamp: Bool = false) -> (Int32, Int32)? {
        let rect = destination
        let point = convert(event.locationInWindow, from: nil)
        guard focused, let image = frameImage, !rect.isEmpty, clamp || rect.contains(point) else { return nil }
        let x = (point.x - rect.minX) / rect.width * CGFloat(image.width)
        let y = (rect.maxY - point.y) / rect.height * CGFloat(image.height)
        return (Int32(max(0, min(CGFloat(image.width - 1), x))), Int32(max(0, min(CGFloat(image.height - 1), y))))
    }
    private func pointer(_ event: NSEvent, bit: Int32 = 0, down: Bool = false) {
        if down && enabled { window?.makeFirstResponder(self) }
        guard let (x,y) = position(event, clamp: mask != 0) else { return }
        if down { mask |= bit } else { mask &= ~bit }
        send?(.pointer(x,y,mask))
    }
    override func mouseMoved(with event: NSEvent) { pointer(event) }
    override func mouseDragged(with event: NSEvent) { pointer(event) }
    override func rightMouseDragged(with event: NSEvent) { pointer(event) }
    override func mouseDown(with event: NSEvent) { pointer(event, bit: 1, down: true) }
    override func mouseUp(with event: NSEvent) { pointer(event, bit: 1) }
    override func rightMouseDown(with event: NSEvent) { pointer(event, bit: 4, down: true) }
    override func rightMouseUp(with event: NSEvent) { pointer(event, bit: 4) }
    override func scrollWheel(with event: NSEvent) {
        guard focused else { super.scrollWheel(with: event); return }
        guard let (x,y) = position(event) else { return }
        scrollRemainder += event.scrollingDeltaY * (event.hasPreciseScrollingDeltas ? 1 : 8)
        let delta = Int32(max(-80, min(80, scrollRemainder)))
        if delta != 0 { send?(.wheel(x,y,delta)); scrollRemainder -= Double(delta) }
    }

    private let special: [UInt16: UInt32] = [36:0xff0d, 48:0xff09, 51:0xff08, 53:0xff1b,
        117:0xffff, 123:0xff51, 124:0xff53, 125:0xff54, 126:0xff52,
        115:0xff50, 119:0xff57, 116:0xff55, 121:0xff56]
    override func keyDown(with event: NSEvent) {
        guard focused else { return }
        if Self.isLocalEscape(event) {
            lostFocus(); return
        }
        let symbol: UInt32
        if let known = special[event.keyCode] { symbol = known }
        else if let text = event.charactersIgnoringModifiers, text.unicodeScalars.count == 1,
                let scalar = text.unicodeScalars.first, scalar.value >= 32 {
            symbol = scalar.value <= 255 ? scalar.value : 0x01000000 | scalar.value
        } else { return }
        let value = held[event.keyCode] ?? symbol
        held[event.keyCode] = value
        send?(.key(value,true))
    }
    override func keyUp(with event: NSEvent) {
        if focused, let value = held.removeValue(forKey: event.keyCode) { send?(.key(value,false)) }
    }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard focused, event.type == .keyDown, event.modifierFlags.contains(.command) else {
            return super.performKeyEquivalent(with: event)
        }
        keyDown(with: event); return true
    }
    override func flagsChanged(with event: NSEvent) {
        let modifiers: [UInt16:(NSEvent.ModifierFlags, UInt32)] = [
            56:(.shift,0xffe1),60:(.shift,0xffe2),59:(.control,0xffe3),62:(.control,0xffe4),
            58:(.option,0xffe9),61:(.option,0xffea),55:(.command,0xffe7),54:(.command,0xffe8)]
        guard focused, let (flag, symbol) = modifiers[event.keyCode] else { return }
        let down = event.modifierFlags.contains(flag) && held[event.keyCode] == nil
        if down { held[event.keyCode] = symbol } else { held.removeValue(forKey: event.keyCode) }
        send?(.key(symbol,down))
    }
}
