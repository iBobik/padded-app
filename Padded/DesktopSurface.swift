import SwiftUI
import Carbon.HIToolbox

// Trackpad coordinates are normalized, origin bottom left. Require all
// four contacts to move down together, once per physical gesture.
struct MissionSwipe {
    private var start: [AnyHashable: CGPoint] = [:]
    private var finished = false

    mutating func update(_ points: [AnyHashable: CGPoint]) -> Bool {
        if points.isEmpty { self = Self(); return false }
        guard !finished else { return false }
        guard points.count == 4 else {
            if !start.isEmpty || points.count > 4 { finished = true }
            return false
        }
        if start.isEmpty { start = points; return false }
        guard points.keys.allSatisfy({ start[$0] != nil }) else { finished = true; return false }
        guard points.allSatisfy({ id, point in
            let origin = start[id]!
            let distance = origin.y - point.y
            return distance >= 0.10 && distance > abs(origin.x - point.x) * 1.5
        }) else { return false }
        finished = true
        return true
    }
}

// Intercept only named shortcuts. Leave host Space navigation and media
// controls available without disabling other system hotkeys.
enum DesktopShortcut {
    static func route(code: Int64, flags: CGEventFlags) -> DesktopInput? {
        let modifiers = flags.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift])
        switch (code, modifiers) {
        case (Int64(kVK_Space), .maskCommand): return .shortcut(key: 0x20, modifier: 0xffe7)
        case (Int64(kVK_UpArrow), .maskControl): return .shortcut(key: 0xff52, modifier: 0xffe3)
        case (Int64(kVK_DownArrow), .maskControl): return .shortcut(key: 0xff54, modifier: 0xffe3)
        case (Int64(kVK_Tab), .maskCommand), (Int64(kVK_Tab), [.maskCommand, .maskShift]):
            return .shortcut(key: 0xff09, modifier: 0xffe7)
        default: return nil
        }
    }
}

enum DesktopInput {
    case paste
    case key(UInt32, Bool)
    case typedSymbol(UInt32)
    case pointer(Int32, Int32, Int32, motion: Bool = false)
    case wheel(Int32, Int32, Int32)
    case shortcut(key: UInt32, modifier: UInt32)
    case release

    func canReplace(_ queued: DesktopInput?) -> Bool {
        if case .pointer(_, _, let mask, true) = self,
           case .pointer(_, _, let previous, true)? = queued { return mask == previous }
        return false
    }
}

struct DesktopSurface: NSViewRepresentable {
    let frame: CGImage
    let enabled: Bool
    let fillsViewport: Bool
    let accessibilityGranted: Bool
    let send: (DesktopInput) -> Void
    let detach: () -> Void
    var strip: DesktopStrip? = nil
    var fileDrop: ((NSPasteboard) -> Bool)? = nil
    var highlightDrop: ((Bool) -> Void)? = nil

    func makeNSView(context: Context) -> DesktopViewport {
        let viewport = DesktopViewport()
        viewport.surface.allowedTouchTypes = [.indirect]
        return viewport
    }
    static func dismantleNSView(_ viewport: DesktopViewport, coordinator: ()) {
        let surface = viewport.surface
        if let strip = surface.strip, strip.surface === surface {
            strip.surface = nil
            strip.needsDisplay = true
        }
    }
    func updateNSView(_ viewport: DesktopViewport, context: Context) {
        let view = viewport.surface
        view.strip = strip
        strip?.surface = view
        strip?.needsDisplay = true
        view.frameImage = frame
        view.fillsViewport = fillsViewport
        viewport.updateGeometry()
        view.send = send
        view.detach = detach
        view.fileDrop = fileDrop
        view.highlightDrop = highlightDrop
        view.accessibilityGranted = accessibilityGranted
        if view.enabled != enabled {
            view.enabled = enabled
            if enabled { view.captureFocus() }
            else { view.clearInput() }
        }
    }
}

// Only the top slice is in the auxiliary window. Both slices use the same
// image and the main responder's pointer state, including drags across them.
final class DesktopStrip: NSView {
    weak var surface: DesktopView?

    static func area(screen: CGRect, window: CGRect, inset: CGFloat) -> CGRect? {
        let gap = screen.maxY - window.maxY
        guard inset > 0, gap > 0, gap <= inset + 2,
              abs(window.width - screen.width) < 1, abs(window.minX - screen.minX) < 1 else { return nil }
        return CGRect(x: screen.minX, y: window.maxY, width: screen.width, height: gap)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
        guard let surface, let image = surface.frameImage,
              let context = NSGraphicsContext.current?.cgContext else { return }
        context.interpolationQuality = .none
        context.draw(image, in: surface.destination.offsetBy(dx: 0, dy: -surface.bounds.height))
    }

    override func mouseMoved(with event: NSEvent) { surface?.mouseMoved(with: event) }
    override func mouseDown(with event: NSEvent) { surface?.mouseDown(with: event) }
    override func mouseDragged(with event: NSEvent) { surface?.mouseDragged(with: event) }
    override func mouseUp(with event: NSEvent) { surface?.mouseUp(with: event) }
    override func rightMouseDown(with event: NSEvent) { surface?.rightMouseDown(with: event) }
    override func rightMouseDragged(with event: NSEvent) { surface?.rightMouseDragged(with: event) }
    override func rightMouseUp(with event: NSEvent) { surface?.rightMouseUp(with: event) }
    override func scrollWheel(with event: NSEvent) { surface?.scrollWheel(with: event) }
}

final class DesktopViewport: NSScrollView {
    let surface = DesktopView()
    private var previousImageSize: CGSize?

    override init(frame: NSRect) {
        super.init(frame: frame)
        drawsBackground = true
        backgroundColor = .black
        automaticallyAdjustsContentInsets = false
        contentInsets = NSEdgeInsets()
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
        let scrolls = !surface.fillsViewport
        if hasHorizontalScroller != scrolls { hasHorizontalScroller = scrolls }
        if hasVerticalScroller != scrolls { hasVerticalScroller = scrolls }
        let pixel = 1 / (window?.backingScaleFactor ?? 1)
        let viewport = contentView.bounds.size
        let imageSize = CGSize(width: CGFloat(image.width) * pixel, height: CGFloat(image.height) * pixel)
        let size = scrolls
            ? CGSize(width: max(viewport.width, imageSize.width), height: max(viewport.height, imageSize.height))
            : viewport
        if size != surface.frame.size { surface.setFrameSize(size) }
        if !scrolls {
            if contentView.bounds.origin != .zero {
                contentView.scroll(to: .zero)
                reflectScrolledClipView(contentView)
            }
            previousImageSize = nil
        } else if previousImageSize != imageSize {
            contentView.scroll(to: CGPoint(x: 0, y: max(0, size.height - viewport.height)))
            reflectScrolledClipView(contentView)
            previousImageSize = imageSize
        }
    }
}

final class DesktopView: NSView {
    var highlightDrop: ((Bool) -> Void)?
    var fileDrop: ((NSPasteboard) -> Bool)? {
        didSet {
            if oldValue == nil && fileDrop != nil { registerForDraggedTypes([.fileURL]) }
            if oldValue != nil && fileDrop == nil { unregisterDraggedTypes() }
        }
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard fileDrop != nil, sender.draggingSourceOperationMask.contains(.copy),
              sender.draggingPasteboard.types?.contains(.fileURL) == true else { return [] }
        highlightDrop?(true)
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) { highlightDrop?(false) }
    override func draggingEnded(_ sender: NSDraggingInfo) { highlightDrop?(false) }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        highlightDrop?(false)
        guard sender.draggingSourceOperationMask.contains(.copy) else { return false }
        return fileDrop?(sender.draggingPasteboard) == true
    }
    weak var strip: DesktopStrip?
    var frameImage: CGImage? { didSet { needsDisplay = true } }
    var fillsViewport = false { didSet { if oldValue != fillsViewport { needsDisplay = true } } }
    var enabled = false
    var accessibilityGranted = false {
        didSet {
            guard oldValue != accessibilityGranted else { return }
            unregisterSystemShortcuts()
            if accessibilityGranted { registerSystemShortcuts() }
        }
    }
    var send: ((DesktopInput) -> Void)?
    var detach: (() -> Void)?
    private var mask: Int32 = 0
    private var held = [UInt16: UInt32]()
    private var scrollRemainder = 0.0
    override var acceptsFirstResponder: Bool { true }
    private var keyboardMonitor: Any?
    private var shortcutTap: CFMachPort?
    private var shortcutSource: CFRunLoopSource?
    private var interceptedKeys = Set<Int64>()
    private var spotlightKey: EventHotKeyRef?
    private var tabKey: EventHotKeyRef?
    private var reverseTabKey: EventHotKeyRef?
    private var spotlightHandler: EventHandlerRef?
    private var retryRegistration: Timer?

    // Catch selected system shortcuts before the window server handles them.
    private func installShortcutTap() -> Bool {
        let mask = (CGEventMask(1) << CGEventType.keyDown.rawValue)
                 | (CGEventMask(1) << CGEventType.keyUp.rawValue)
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, data in
                guard let data else { return Unmanaged.passUnretained(event) }
                let view = Unmanaged<DesktopView>.fromOpaque(data).takeUnretainedValue()
                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                    view.lostFocus()
                    return Unmanaged.passUnretained(event)
                }
                guard view.capturesSystemShortcuts else {
                    return Unmanaged.passUnretained(event)
                }
                let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
                if type == .keyUp, view.interceptedKeys.remove(keyCode) != nil {
                    return nil
                }
                guard type == .keyDown else { return Unmanaged.passUnretained(event) }
                if view.interceptedKeys.contains(keyCode) { return nil }
                guard let shortcut = DesktopShortcut.route(code: keyCode, flags: event.flags) else {
                    return Unmanaged.passUnretained(event)
                }
                view.send?(shortcut)
                view.interceptedKeys.insert(keyCode)
                return nil
            }, userInfo: Unmanaged.passUnretained(self).toOpaque()),
              let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else { return false }
        shortcutTap = tap
        shortcutSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return CGEvent.tapIsEnabled(tap: tap)
    }

    private func registerSystemShortcuts() {
        guard focused, spotlightHandler == nil, shortcutTap == nil else { return }
        // A password field or Space animation can still own input during
        // first attachment. Retry only while the desktop owns the focus.
        guard capturesSystemShortcuts else {
            if retryRegistration == nil {
                retryRegistration = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
                    MainActor.assumeIsolated {
                        self?.retryRegistration = nil
                        self?.registerSystemShortcuts()
                    }
                }
            }
            return
        }
        let tapped = accessibilityGranted && installShortcutTap()
        // Do not register a competing global hotkey for an event already
        // handled by the session tap.
        if tapped { return }
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let id = EventHotKeyID(signature: 0x50564453, id: 1)
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, event, data in
            guard let event, let data else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard result == noErr, id.signature == 0x50564453, (1...3).contains(id.id) else {
                return OSStatus(eventNotHandledErr)
            }
            let view = Unmanaged<DesktopView>.fromOpaque(data).takeUnretainedValue()
            guard view.capturesSystemShortcuts else { return OSStatus(eventNotHandledErr) }
            if id.id == 1 { view.send?(.shortcut(key: 0x20, modifier: 0xffe7)) }
            else { view.send?(.shortcut(key: 0xff09, modifier: 0xffe7)) }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &spotlightHandler)
        guard installed == noErr else { return }
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(cmdKey), id, GetApplicationEventTarget(), 0, &spotlightKey)
        RegisterEventHotKey(UInt32(kVK_Tab), UInt32(cmdKey), EventHotKeyID(signature: id.signature, id: 2),
                            GetApplicationEventTarget(), 0, &tabKey)
        RegisterEventHotKey(UInt32(kVK_Tab), UInt32(cmdKey | shiftKey), EventHotKeyID(signature: id.signature, id: 3),
                            GetApplicationEventTarget(), 0, &reverseTabKey)
    }

    private func unregisterSystemShortcuts() {
        retryRegistration?.invalidate()
        retryRegistration = nil
        if let shortcutSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), shortcutSource, .commonModes) }
        if let shortcutTap { CFMachPortInvalidate(shortcutTap) }
        shortcutSource = nil
        shortcutTap = nil
        interceptedKeys.removeAll()
        if let spotlightKey { UnregisterEventHotKey(spotlightKey); self.spotlightKey = nil }
        if let tabKey { UnregisterEventHotKey(tabKey); self.tabKey = nil }
        if let reverseTabKey { UnregisterEventHotKey(reverseTabKey); self.reverseTabKey = nil }
        if let spotlightHandler { RemoveEventHandler(spotlightHandler); self.spotlightHandler = nil }
    }

    private static func isLocalEscape(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        return (event.charactersIgnoringModifiers == "." && flags == .command)
            || (event.keyCode == 53 && flags == [.control, .option])
    }

    func captureFocus() {
        window?.makeFirstResponder(self)
        registerSystemShortcuts()
        guard keyboardMonitor == nil else { return }
        keyboardMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self, self.focused else { return event }
            if event.type == .keyDown {
                if Self.isLocalEscape(event) { self.lostFocus(); return nil }
                guard event.modifierFlags.contains(.command) else { return event }
                self.keyDown(with: event)
                return nil
            }
            if self.held[event.keyCode] != nil {
                self.keyUp(with: event)
                return nil
            }
            return event
        }
    }

    override func accessibilityLabel() -> String? { "Obraz vzdálené plochy" }
    override func accessibilityRole() -> NSAccessibility.Role? { .image }
    override func accessibilityHelp() -> String? {
        guard enabled else { return "Vstup je odpoutaný." }
        return spotlightKey != nil || shortcutTap != nil
            ? "⌘Space je registrovaný pro doménu. ⌘. odpoutá vstup."
            : "Systém neuvolnil ⌘Space. ⌘. odpoutá vstup."
    }
    override func isAccessibilityElement() -> Bool { true }

    fileprivate var destination: CGRect {
        guard let image = frameImage else { return .zero }
        if fillsViewport {
            var rect = bounds
            rect.size.height += strip?.bounds.height ?? 0
            return rect
        }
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
            if enabled && window.isKeyWindow { captureFocus() }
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
        missionSwipe = MissionSwipe()
        unregisterSystemShortcuts()
        if let keyboardMonitor { NSEvent.removeMonitor(keyboardMonitor); self.keyboardMonitor = nil }
        held.removeAll()
        mask = 0
        scrollRemainder = 0
    }
    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil { lostFocus() }
        super.viewWillMove(toWindow: newWindow)
    }
    private var focused: Bool { enabled && window?.isKeyWindow == true && window?.firstResponder === self }
    private var capturesSystemShortcuts: Bool {
        focused && NSApp.isActive && window?.isOnActiveSpace == true && !IsSecureEventInputEnabled()
    }

    private func position(_ event: NSEvent, clamp: Bool = false) -> (Int32, Int32)? {
        let rect = destination
        var point = convert(event.locationInWindow, from: nil)
        if let strip, event.window === strip.window {
            point = strip.convert(event.locationInWindow, from: nil)
            point.y += bounds.height
        }
        guard focused, let image = frameImage, !rect.isEmpty, clamp || rect.contains(point) else { return nil }
        // Multiply first so exact Retina boundaries survive integer truncation.
        let x = (point.x - rect.minX) * CGFloat(image.width) / rect.width
        let y = (rect.maxY - point.y) * CGFloat(image.height) / rect.height
        return (Int32(max(0, min(CGFloat(image.width - 1), x))), Int32(max(0, min(CGFloat(image.height - 1), y))))
    }
    private func pointer(_ event: NSEvent, bit: Int32 = 0, down: Bool = false) {
        if down && enabled { window?.makeFirstResponder(self) }
        guard let (x,y) = position(event, clamp: mask != 0) else { return }
        if down { mask |= bit } else { mask &= ~bit }
        // Keep both button transitions even under a high-rate mouse. Only
        // adjacent motion events with the same held buttons can coalesce.
        send?(.pointer(x,y,mask, motion: bit == 0))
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

    private var missionSwipe = MissionSwipe()
    private func trackTouches(_ event: NSEvent) {
        guard fillsViewport, capturesSystemShortcuts else { missionSwipe = MissionSwipe(); return }
        var points = [AnyHashable: CGPoint]()
        for touch in event.touches(matching: .touching, in: self) where touch.type == .indirect {
            guard let identity = touch.identity as? NSObject else { missionSwipe = MissionSwipe(); return }
            points[AnyHashable(identity)] = touch.normalizedPosition
        }
        if missionSwipe.update(points) { send?(.shortcut(key: 0xff52, modifier: 0xffe3)) }
    }
    override func touchesBegan(with event: NSEvent) { trackTouches(event) }
    override func touchesMoved(with event: NSEvent) { trackTouches(event) }
    override func touchesEnded(with event: NSEvent) { trackTouches(event) }
    override func touchesCancelled(with event: NSEvent) { missionSwipe = MissionSwipe() }

    private let special: [UInt16: UInt32] = [36:0xff0d, 48:0xff09, 51:0xff08, 53:0xff1b,
        117:0xffff, 123:0xff51, 124:0xff53, 125:0xff54, 126:0xff52,
        115:0xff50, 119:0xff57, 116:0xff55, 121:0xff56,
        // Hardware F1…F12 key codes, not the system's brightness/volume events.
        122:0xffbe,120:0xffbf,99:0xffc0,118:0xffc1,96:0xffc2,97:0xffc3,
        98:0xffc4,100:0xffc5,101:0xffc6,109:0xffc7,103:0xffc8,111:0xffc9]
    override func keyDown(with event: NSEvent) {
        guard focused else { return }
        if Self.isLocalEscape(event) {
            lostFocus(); return
        }
        if event.charactersIgnoringModifiers?.lowercased() == "v",
           event.modifierFlags.intersection([.command, .control, .option, .shift]) == .command {
            if !event.isARepeat { send?(.paste) }
            return
        }
        if event.keyCode == kVK_Space,
           event.modifierFlags.intersection([.command, .control, .option, .shift]) == .command {
            if !event.isARepeat { send?(.shortcut(key: 0x20, modifier: 0xffe7)) }
            return
        }
        let symbol: UInt32
        if let known = special[event.keyCode] { symbol = known }
        else if held[event.keyCode] == nil, event.modifierFlags.contains(.option),
                event.modifierFlags.intersection([.command, .control, .function]).isEmpty,
                event.characters != event.charactersIgnoringModifiers {
            // AppKit has already applied the local keyboard layout, e.g. Czech
            // Option+2 has characters "@" but charactersIgnoringModifiers "ě".
            guard let text = event.characters, text.unicodeScalars.count == 1,
                  let scalar = text.unicodeScalars.first, scalar.value >= 32,
                  !(0xf700...0xf8ff).contains(scalar.value) else { return }
            send?(.typedSymbol(scalar.value <= 255 ? scalar.value : 0x01000000 | scalar.value))
            return // A complete tap; AppKit key repeat will produce another keyDown.
        }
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
