import AppKit
import SwiftUI

// Exercise the real responder without a VNC connection or account credentials.
final class FocusedTestWindow: NSWindow {
    override var isKeyWindow: Bool { true }
}
_ = NSApplication.shared
let window = FocusedTestWindow(contentRect: CGRect(x: 0, y: 0, width: 400, height: 300),
                      styleMask: [.titled], backing: .buffered, defer: false)
let surface = DesktopView(frame: window.contentView!.bounds)
window.contentView = surface
surface.frameImage = CGContext(data: nil, width: 200, height: 100, bitsPerComponent: 8,
                               bytesPerRow: 800, space: CGColorSpaceCreateDeviceRGB(),
                               bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()
var pointers: [(Int32,Int32,Int32)] = []
var keys: [(UInt32,Bool)] = []
var typed: [UInt32] = []
var shortcuts: [(UInt32, UInt32)] = []
var detached = false
var pasteCount = 0
surface.send = { event in
    switch event {
    case .paste: pasteCount += 1
    case .pointer(let x, let y, let mask, _): pointers.append((x,y,mask))
    case .key(let key, let down): keys.append((key,down))
    case .typedSymbol(let symbol): typed.append(symbol)
    case .shortcut(let key, let modifier): shortcuts.append((key, modifier))
    default: break
    }
}
surface.detach = { detached = true }
surface.enabled = true
surface.captureFocus()
func mouse(_ type: NSEvent.EventType, _ x: Int, _ y: Int) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: CGPoint(x: x, y: y), modifierFlags: [], timestamp: 0,
                       windowNumber: window.windowNumber, context: nil, eventNumber: 1,
                       clickCount: 1, pressure: 0)!
}
surface.mouseDown(with: mouse(.leftMouseDown, 20, 20))
precondition(pointers.isEmpty, "Click in the letterbox")
surface.mouseDown(with: mouse(.leftMouseDown, 200, 150))
surface.mouseDragged(with: mouse(.leftMouseDragged, 401, 0))
surface.mouseUp(with: mouse(.leftMouseUp, 401, 0))
precondition(pointers.count == 3 && pointers[0] == (100,50,1) &&
             pointers[1] == (199,99,1) && pointers[2] == (199,99,0))
let hover = DesktopInput.pointer(10, 10, 0, motion: true)
precondition(!hover.canReplace(.pointer(199, 99, 0)), "Hover must not overwrite a queued button release")
precondition(hover.canReplace(.pointer(1, 1, 0, motion: true)))
let drag = DesktopInput.pointer(7, 9, 1, motion: true)
precondition(!drag.canReplace(.pointer(1, 1, 1)) && !drag.canReplace(hover))
precondition(drag.canReplace(.pointer(3, 5, 1, motion: true)))
precondition(!DesktopInput.pointer(7, 9, 0).canReplace(drag))
for down in [true,false] {
    let key = NSEvent.keyEvent(with: down ? .keyDown : .keyUp, location: .zero, modifierFlags: [],
                               timestamp: 0, windowNumber: window.windowNumber, context: nil,
                               characters: "ř", charactersIgnoringModifiers: "ř", isARepeat: false, keyCode: 21)!
    if down { surface.keyDown(with: key) } else { surface.keyUp(with: key) }
}
precondition(keys.count == 2 && keys[0] == (0x01000159,true) && keys[1] == (0x01000159,false))
func optionTwo(_ flags: NSEvent.ModifierFlags, characters: String) {
    for down in [true, false] {
        let event = NSEvent.keyEvent(with: down ? .keyDown : .keyUp, location: .zero, modifierFlags: flags,
                                     timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                     characters: characters, charactersIgnoringModifiers: "ě", isARepeat: false, keyCode: 19)!
        if down { surface.keyDown(with: event) } else { surface.keyUp(with: event) }
    }
}
optionTwo(.option, characters: "@")
precondition(typed == [0x40] && keys.count == 2, "Option+2 must emit one literal @ and no bare ě")
optionTwo([.command, .option], characters: "@")
precondition(typed == [0x40] && keys.suffix(2).elementsEqual([(0x0100011b,true),(0x0100011b,false)], by: ==))
func commandQEvent(_ type: NSEvent.EventType) -> NSEvent {
    NSEvent.keyEvent(with: type, location: .zero, modifierFlags: .command,
                     timestamp: 0, windowNumber: window.windowNumber, context: nil,
                     characters: "q", charactersIgnoringModifiers: "q", isARepeat: false, keyCode: 12)!
}
func commandModifier(_ down: Bool) -> NSEvent {
    NSEvent.keyEvent(with: .flagsChanged, location: .zero, modifierFlags: down ? .command : [],
                     timestamp: 0, windowNumber: window.windowNumber, context: nil,
                     characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 55)!
}
surface.flagsChanged(with: commandModifier(true))
for type in [NSEvent.EventType.keyDown, .keyUp] {
    NSApp.postEvent(commandQEvent(type), atStart: true)
    if let event = NSApp.nextEvent(matching: [.keyDown, .keyUp], until: Date(), inMode: .default, dequeue: true) {
        NSApp.sendEvent(event)
    }
}
surface.flagsChanged(with: commandModifier(false))
precondition(keys.suffix(4).elementsEqual([(0xffe7, true), (0x71, true), (0x71, false), (0xffe7, false)], by: ==),
             "⌘Q must reach the remote responder")
let spotlight = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                                 timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                 characters: " ", charactersIgnoringModifiers: " ", isARepeat: false, keyCode: 49)!
precondition(surface.performKeyEquivalent(with: spotlight))
precondition(shortcuts.elementsEqual([(0x20, 0xffe7)], by: ==), "⌘Space must request remote Spotlight")
let escape = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                              timestamp: 0, windowNumber: window.windowNumber, context: nil,
                              characters: ".", charactersIgnoringModifiers: ".", isARepeat: false, keyCode: 47)!
let paste = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                             timestamp: 0, windowNumber: window.windowNumber, context: nil,
                             characters: "v", charactersIgnoringModifiers: "v", isARepeat: false, keyCode: 9)!
precondition(surface.performKeyEquivalent(with: paste) && pasteCount == 1 && keys.count == 8)
precondition(surface.performKeyEquivalent(with: escape))
surface.keyDown(with: paste)
precondition(pasteCount == 1)
precondition(detached && !surface.enabled && keys.count == 8)
surface.mouseDown(with: mouse(.leftMouseDown, 200, 150))
precondition(pointers.count == 3, "Input escaped after detaching")
detached = false
surface.enabled = true
surface.captureFocus()
window.makeFirstResponder(nil)
precondition(detached)
print("PASS: letterbox, drag/release outside image, Czech keysym, Command+Q, Command+Space, loss of focus")

precondition(DesktopShortcut.route(code: 123, flags: .maskControl) == nil)
precondition(DesktopShortcut.route(code: 124, flags: .maskControl) == nil)
precondition(DesktopShortcut.route(code: 48, flags: []) == nil)
precondition(DesktopShortcut.route(code: 49, flags: [.maskCommand, .maskAlternate]) == nil)
guard case .shortcut(0xff09, 0xffe7)? = DesktopShortcut.route(code: 48, flags: [.maskCommand, .maskShift]),
      case .shortcut(0xff09, 0xffe7)? = DesktopShortcut.route(code: 48, flags: .maskCommand),
      case .shortcut(0x20, 0xffe7)? = DesktopShortcut.route(code: 49, flags: .maskCommand) else {
    preconditionFailure("Targeted shortcuts were not routed")
}
surface.enabled = true
surface.captureFocus()
for down in [true, false] {
    let event = NSEvent.keyEvent(with: down ? .keyDown : .keyUp, location: .zero, modifierFlags: .function,
                                 timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                 characters: "\u{f70f}", charactersIgnoringModifiers: "\u{f70f}",
                                 isARepeat: false, keyCode: 111)!
    if down { surface.keyDown(with: event) } else { surface.keyUp(with: event) }
}
precondition(keys.suffix(2).elementsEqual([(0xffc9, true), (0xffc9, false)], by: ==))
window.makeFirstResponder(nil)
print("PASS: host Space navigation, Command-Tab, targeted Spotlight and remote F12")
var swipe = MissionSwipe()
func contacts(_ count: Int, x: Double = 0, y: Double = 0.6) -> [AnyHashable: CGPoint] {
    Dictionary(uniqueKeysWithValues: (0..<count).map { (AnyHashable($0), CGPoint(x: x + Double($0) * 0.1, y: y)) })
}
precondition(!swipe.update(contacts(3)) && !swipe.update(contacts(4)))
precondition(!swipe.update(contacts(4, y: 0.56)) && swipe.update(contacts(4, y: 0.44)))
precondition(!swipe.update(contacts(4, y: 0.2)) && !swipe.update([:]))
precondition(!swipe.update(contacts(4)) && !swipe.update(contacts(4, x: 0.3, y: 0.44)))
precondition(!swipe.update(contacts(5)) && !swipe.update(contacts(4, y: 0.2)))
print("PASS: four-finger downward swipe fires once, rejects horizontal and extra contacts")

let viewport = DesktopViewport(frame: window.contentView!.bounds)
window.contentView = viewport
let large = CGContext(data: nil, width: 1600, height: 1200, bitsPerComponent: 8,
                      bytesPerRow: 6400, space: CGColorSpaceCreateDeviceRGB(),
                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
viewport.surface.frameImage = large
viewport.layoutSubtreeIfNeeded()
viewport.updateGeometry()
let backing = window.backingScaleFactor
precondition(viewport.surface.frame.width * backing == CGFloat(large.width))
precondition(viewport.surface.frame.height * backing == CGFloat(large.height))
viewport.contentView.scroll(to: CGPoint(x: 60, y: 70))
let origin = viewport.contentView.bounds.origin
viewport.updateGeometry()
precondition(viewport.contentView.bounds.origin == origin)
let local = CGPoint(x: origin.x + 50, y: origin.y + 50)
let click = viewport.surface.convert(local, to: nil)
viewport.surface.send = surface.send
viewport.surface.enabled = true
viewport.surface.captureFocus()
viewport.surface.mouseDown(with: mouse(.leftMouseDown, Int(click.x), Int(click.y)))
precondition(pointers.last!.0 == Int32(local.x * backing))
precondition(pointers.last!.1 == Int32(CGFloat(large.height) - local.y * backing))
viewport.surface.frameImage = surface.frameImage
viewport.updateGeometry()
precondition(viewport.surface.frame.size == viewport.contentView.bounds.size)
print("PASS: native backing pixels, stable scrolled origin, pointer after scrolling, smaller framebuffer")

viewport.surface.fillsViewport = true
viewport.updateGeometry()
precondition(!viewport.hasVerticalScroller && !viewport.hasHorizontalScroller)
precondition(viewport.surface.frame.size == viewport.contentView.bounds.size)
let nearTopEdge = viewport.surface.convert(CGPoint(x: 8, y: viewport.surface.bounds.maxY - 5), to: nil)
let pointerCount = pointers.count
viewport.surface.mouseDown(with: mouse(.leftMouseDown, Int(nearTopEdge.x), Int(nearTopEdge.y)))
precondition(pointers.count == pointerCount + 1 && pointers.last!.2 == 1 &&
             pointers.last!.0 < 10 && pointers.last!.1 < 10,
             "Fullscreen input must map across the filled image")
viewport.surface.mouseUp(with: mouse(.leftMouseUp, Int(nearTopEdge.x), Int(nearTopEdge.y)))
viewport.surface.fillsViewport = false
viewport.surface.frameImage = large
viewport.updateGeometry()
precondition(viewport.hasVerticalScroller && viewport.hasHorizontalScroller)
precondition(viewport.surface.frame.height * backing == CGFloat(large.height))
print("PASS: fullscreen stretches the framebuffer to the viewport and maps input at the top edge")

let display = CGRect(x: -1470, y: 120, width: 1470, height: 956)
let safeFrame = CGRect(x: -1470, y: 120, width: 1470, height: 923)
let top = DesktopStrip.area(screen: display, window: safeFrame, inset: 32)!
precondition(top.height == 33 && safeFrame.union(top) == display)
precondition(DesktopStrip.area(screen: display, window: display, inset: 32) == nil)
precondition(DesktopStrip.area(screen: display, window: safeFrame, inset: 0) == nil)
let panel = NSPanel(contentRect: top, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
let strip = DesktopStrip(frame: CGRect(origin: .zero, size: top.size))
panel.contentView = strip
strip.surface = viewport.surface
viewport.surface.strip = strip
viewport.surface.fillsViewport = true
window.setContentSize(safeFrame.size)
viewport.layoutSubtreeIfNeeded()
viewport.updateGeometry()
let stripDown = NSEvent.mouseEvent(with: .leftMouseDown, location: CGPoint(x: 735, y: 32),
                                   modifierFlags: [], timestamp: 0, windowNumber: panel.windowNumber,
                                   context: nil, eventNumber: 1, clickCount: 1, pressure: 0)!
strip.mouseDown(with: stripDown)
precondition(pointers.last! == (800, 1, 1))
let crossing = viewport.surface.convert(CGPoint(x: 735, y: viewport.surface.bounds.maxY - 1), to: nil)
viewport.surface.mouseUp(with: mouse(.leftMouseUp, Int(crossing.x), Int(crossing.y)))
precondition(pointers.last! == (800, 42, 0))
print("PASS: notch strip and main viewport share one continuous pointer mapping")

for width in [5880, 2940] {
    viewport.surface.frameImage = CGContext(data: nil, width: width, height: 1912, bitsPerComponent: 8,
        bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()
    viewport.updateGeometry()
    strip.mouseDown(with: stripDown)
    precondition(pointers.last! == (Int32(width / 2), 2, 1))
    viewport.surface.mouseUp(with: mouse(.leftMouseUp, Int(crossing.x), Int(crossing.y)))
    precondition(pointers.last! == (Int32(width / 2), 68, 0))
}
viewport.surface.frameImage = large
viewport.updateGeometry()
print("PASS: pointer mapping follows recovery from 5880 to 2940 pixels")

let fixture = UUID().uuidString
let preview = DesktopPreview.thumbnail(viewport.surface.frameImage!)!
precondition(preview.width == 64 && preview.height == 48)
try DesktopPreview.save(preview, for: fixture)
precondition(DesktopPreview.load(fixture)?.width == 64 && DesktopPreview.load(fixture + "-other") == nil)
DesktopPreview.remove(fixture)
precondition(DesktopPreview.load(fixture) == nil)
print("PASS: bounded desktop preview persists per profile and is removable")

var hue = DomainColor(stored: "Červená")
for light in [false, true] {
    hue = DomainColor(light ? Color(red: 1, green: 0.75, blue: 0.75) : Color(red: 0.65, green: 0, blue: 0))
    precondition(hue.light == light)
    let restored = DomainColor(stored: hue.stored)
    precondition(restored == hue)
    let badge = DomainBadge(name: "žlutá", tint: restored, height: 33)
    precondition(badge.title == "Žlutá" && DomainBadge(name: "AI", tint: hue).title == "AI")
    MainActor.assumeIsolated {
        let image = NSBitmapImageRep(cgImage: ImageRenderer(content: badge).cgImage!)
        let pixel = image.colorAt(x: 4, y: 7)!.usingColorSpace(.sRGB)!
        precondition(pixel.alphaComponent > 0.99 && pixel.redComponent > pixel.greenComponent + 0.2)
        let full = DomainBadge(name: "Delší doména", tint: restored, height: 28, fullName: true)
        precondition(ImageRenderer(content: full).cgImage!.width > 70)
        let tab = DomainBadge(name: "Test", tint: restored, height: 33, overlap: 16)
        let rendered = NSBitmapImageRep(cgImage: ImageRenderer(content: tab).cgImage!)
        precondition(rendered.pixelsWide == 52 && rendered.pixelsHigh == 33)
        precondition(rendered.colorAt(x: 0, y: 32)!.alphaComponent > 0.99)
        precondition(rendered.colorAt(x: 51, y: 32)!.alphaComponent < 0.1)
    }
}
print("PASS: dark and light domain badge colors render, survive storage and preserve second-letter case")
for invalid in ["", "-admin", "user\nname", "../test", "foo bar", String(repeating: "a", count: 64)] {
    do { try DomainAccount.validate(invalid); preconditionFailure("Accepted an invalid account name") }
    catch DomainAccount.Failure.invalid {}
}
try DomainAccount.validate("example.domain-1")
print("PASS: account name validation without account creation")

func checkAccountRecovery() throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let record = AccountJournal.Record(account: "example", label: "Example", color: hue.stored)
    let identity = DomainAccount.Identity(uid: 508, uuid: UUID().uuidString)
    do {
        let journal = try AccountJournal(directory: dir)
        try journal.begin(record)
        do {
            _ = try AccountJournal(directory: dir)
            preconditionFailure("Accepted two concurrent writers")
        } catch AccountJournal.Failure.busy {}
        withExtendedLifetime(journal) {}
    }
    do {
        let journal = try AccountJournal(directory: dir)
        guard let pending = try journal.read() else { preconditionFailure() }
        do {
            _ = try pending.check(identity)
            preconditionFailure("Recovered a never-verified account")
        } catch DomainAccount.Failure.changed {}
        _ = try journal.confirm(pending, identity: identity)
    }
    let journal = try AccountJournal(directory: dir)
    guard let verified = try journal.read(), try verified.check(identity) == identity else { preconditionFailure() }
    for replacement in [nil, DomainAccount.Identity(uid: 509, uuid: identity.uuid),
                        DomainAccount.Identity(uid: 508, uuid: UUID().uuidString)] {
        do {
            _ = try verified.check(replacement)
            preconditionFailure("Accepted a replaced account")
        } catch DomainAccount.Failure.changed {}
    }
    try journal.finish(verified)
    guard try journal.read() == nil else { preconditionFailure() }
}
try checkAccountRecovery()
print("PASS: provisioning lock, recovery before and after confirmation, rejection of changed UID/UUID")
