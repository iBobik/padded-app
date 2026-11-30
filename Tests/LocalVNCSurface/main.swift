import AppKit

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
var detached = false
surface.send = { event in
    switch event {
    case .pointer(let x, let y, let mask): pointers.append((x,y,mask))
    case .key(let key, let down): keys.append((key,down))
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
for down in [true,false] {
    let key = NSEvent.keyEvent(with: down ? .keyDown : .keyUp, location: .zero, modifierFlags: [],
                               timestamp: 0, windowNumber: window.windowNumber, context: nil,
                               characters: "ř", charactersIgnoringModifiers: "ř", isARepeat: false, keyCode: 21)!
    if down { surface.keyDown(with: key) } else { surface.keyUp(with: key) }
}
precondition(keys.count == 2 && keys[0] == (0x01000159,true) && keys[1] == (0x01000159,false))
let escape = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
                              timestamp: 0, windowNumber: window.windowNumber, context: nil,
                              characters: ".", charactersIgnoringModifiers: ".", isARepeat: false, keyCode: 47)!
precondition(surface.performKeyEquivalent(with: escape))
precondition(detached && !surface.enabled && keys.count == 2)
surface.mouseDown(with: mouse(.leftMouseDown, 200, 150))
precondition(pointers.count == 3, "Input escaped after detaching")
detached = false
surface.enabled = true
surface.captureFocus()
window.makeFirstResponder(nil)
precondition(detached)
print("PASS: letterbox, drag/release outside image, Czech keysym, loss of focus")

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
