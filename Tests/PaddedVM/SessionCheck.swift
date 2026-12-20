import AppKit

// Two ordinary GUI applications in the guest. The feedback channel is a file
// written by B, not the Screen Sharing connection whose routing we are testing.
private final class MarkerWindow: NSWindow, NSDraggingSource {
    private var dragActive = false
    private(set) var dragEnded = false
    private let fixture = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".txt")
    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation { .copy }
    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        dragActive = false
        dragEnded = true
        try? FileManager.default.removeItem(at: fixture)
        print("Marker ended file drag")
    }
    override var canBecomeKey: Bool { true }
    private(set) var clicks = 0
    private(set) var presses = 0
    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDragged, !dragActive, !dragEnded, let view = contentView {
            guard FileManager.default.createFile(atPath: fixture.path, contents: Data("VM".utf8)) else { return }
            let item = NSDraggingItem(pasteboardWriter: fixture as NSURL)
            item.setDraggingFrame(NSRect(origin: event.locationInWindow, size: CGSize(width: 32, height: 32)),
                                  contents: NSWorkspace.shared.icon(forFile: fixture.path))
            dragActive = true
            print("Marker started file drag")
            view.beginDraggingSession(with: [item], event: event, source: self)
            return
        }
        if event.type == .leftMouseDown {
            clicks += 1
            print("Marker received click (\(clicks))")
        }
        if event.type == .keyDown { print("Marker received keyDown") }
        if event.type == .keyDown && event.charactersIgnoringModifiers == "x" {
            presses += 1
            print("Marker received x (\(presses))")
            return
        }
        super.sendEvent(event)
    }
}

@MainActor
private enum Probe {
    #if PADDED_CODEMAGIC
    // Measure session routing independently of the experimental file drag.
    static let testDrag = false
    #else
    static let testDrag = true
    #endif
    static let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    static let response = directory.appendingPathComponent("response")
    static let challenge = directory.appendingPathComponent("challenge")
    static let motion = directory.appendingPathComponent("motion")
    static let code = UInt32(CommandLine.arguments[2])!
    static let window = MarkerWindow(contentRect: .zero, styleMask: .borderless,
                                     backing: .buffered, defer: false)

    static var displayed: UInt32?
    static func show(_ bits: UInt32) {
        guard let screen = NSScreen.main else { return }
        let frame = screen.frame
        let size = CGSize(width: frame.width / 2, height: frame.height / 4)
        let rect = CGRect(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2,
                          width: size.width, height: size.height)
        if window.frame != rect || displayed != bits {
            window.setFrame(rect, display: false)
            let view = NSView(frame: CGRect(origin: .zero, size: size))
            for bit in 0..<32 {
                let w = size.width / 8, h = size.height / 4
                let cell = NSView(frame: CGRect(x: CGFloat(bit % 8) * w, y: CGFloat(3 - bit / 8) * h,
                                                width: w, height: h))
                cell.wantsLayer = true
                cell.layer?.backgroundColor = (bits & (1 << bit) == 0 ? NSColor.black : .white).cgColor
                view.addSubview(cell)
            }
            window.contentView = view
            displayed = bits
        }
        window.level = .floating
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func reportMotion(_ bits: UInt32, previous: inout String) throws {
        guard let frame = window.screen?.frame, frame.width > 0, frame.height > 0 else { return }
        let point = NSEvent.mouseLocation
        guard frame.contains(point) else { return }
        let x = (point.x - frame.minX) * 1280 / frame.width
        let y = (frame.maxY - point.y) * 800 / frame.height
        let position = "\(bits) \(Int(x)) \(Int(y))"
        if position != previous {
            try position.write(to: motion, atomically: false, encoding: .utf8)
            previous = position
        }
    }

    static func matches(_ image: CGImage, code: UInt32) -> Bool {
        guard image.width == 1280, image.height == 800, image.bitsPerPixel == 32,
              let data = image.dataProvider?.data, let pixels = CFDataGetBytePtr(data) else { return false }
        for bit in 0..<32 {
            let x = 360 + (bit % 8) * 80, y = 325 + (bit / 8) * 50
            let offset = image.bytesPerRow * y + x * 4
            for c in 0..<3 {
                if code & (1 << bit) == 0 ? pixels[offset+c] > 45 : pixels[offset+c] < 210 { return false }
            }
        }
        return true
    }

    static func receive() async throws {
        #if PADDED_CODEMAGIC
        try await SetupAssistant.finishIfNeeded()
        #endif
        let session = try ConsoleSession.domainPair()
        guard let target = session.target else { throw ConsoleSession.Failure.unavailable }
        print("B marker running in audit \(target.auditID)")
        var reported = ""
        var lastPosition = ""
        while true {
            guard try ConsoleSession.domainPair() == session else { throw ConsoleSession.Failure.changed }
            var result = ""
            if let bits = UInt32(try String(contentsOf: challenge, encoding: .utf8)) {
                show(bits)
                if window.isKeyWindow && NSApp.isActive && (!testDrag || window.clicks == 0 || window.dragEnded) {
                    result = "\(target.auditID) \(bits) \(window.clicks) \(window.presses)"
                    #if PADDED_CODEMAGIC
                    try reportMotion(bits, previous: &lastPosition)
                    #endif
                }
            }
            if result != reported {
                print("B ready: \(!result.isEmpty), clicks=\(window.clicks), presses=\(window.presses)")
                try result.write(to: response, atomically: false, encoding: .utf8)
                reported = result
            }
            try await Task.sleep(for: .milliseconds(250))
        }
    }

    static func connect() async throws {
        let account = "paddedb"
        let identity = try DomainAccount.checkedIdentity(account)
        let before = try ConsoleSession.current(target: identity.uid, allowLogin: true)
        #if PADDED_CODEMAGIC
        guard before.target == nil else { throw ConsoleSession.Failure.changed }
        #endif
        let initial = try String(contentsOf: directory.appendingPathComponent("fixture"), encoding: .utf8)
            .trimmingCharacters(in: .newlines)
        #if PADDED_CODEMAGIC
        let uuid = try String(contentsOf: directory.appendingPathComponent("fixture.uuid"), encoding: .utf8)
            .trimmingCharacters(in: .newlines)
        var virtual: Int32 = 0, size = MemoryLayout<Int32>.size
        guard sysctlbyname("kern.hv_vmm_present", &virtual, &size, nil, 0) == 0, virtual == 1,
              identity.uuid == uuid, identity.uid > 501, !initial.isEmpty else { throw ConsoleSession.Failure.changed }
        let secret = PasswordChange.generate()
        try PasswordChange.change(account, identity: identity, current: initial, new: secret, saved: false)
        guard let local = try DomainAccount.localRecord(account), local.identity == identity else {
            throw ConsoleSession.Failure.changed
        }
        try local.record.verifyPassword(secret)
        print("PASS: B password changed and verified using its current password, without administrator authorization")
        #else
        let secret = initial
        #endif
        show(~code)
        var established: ConsoleSession.Pair?
        var attempt = 0
        var usedMarkers: Set<UInt32> = [~code]
        var allowLogin = before.target == nil
        while attempt < (testDrag ? 2 : 3) {
            let client = Connection()
            print("Opening \(allowLogin ? "signed-out" : "existing") guest desktop")
            try await client.open(account: account, identity: identity, allowLogin: allowLogin) { secret }
            let session = try await client.clipboardPair()
            guard let target = session.target, session.host == before.host,
                  established == nil || established == session else { throw ConsoleSession.Failure.changed }
            established = session
            print("Connected: A audit \(session.host.auditID), B audit \(target.auditID)")
            let size = WindowResolution(size: CGSize(width: 1280, height: 800), scale: 1)!
            guard await client.resize(size, requireFrame: false) == .sent else { throw Failure.resize }
            #if PADDED_CODEMAGIC
            let agent = Task.detached {
                let start = ContinuousClock.now
                let status = try AgentLaunch.start(account, identity: identity, pair: session, password: secret)
                print("Agent launch status: \(status)")
                while .now < start.advanced(by: .seconds(45)) {
                    if let socket = try? ClipboardChannel.open(session, listening: false) {
                        defer { socket.cancel() }
                        guard try socket.receive().op == .hello else { throw ClipboardChannel.Failure.protocolError }
                        print("PASS: agent UID, audit session and code in B after \(start.duration(to: .now))")
                        return
                    }
                    try await Task.sleep(for: .milliseconds(200))
                }
                print("INCOMPLETE: agent UID, audit session and code in B")
                throw ClipboardChannel.Failure.transport
            }
            #endif
            // Never arm a reconnect with a cached frame or stale acknowledgement.
            var bits = UInt32.random(in: .min ... .max)
            while !usedMarkers.insert(bits).inserted { bits = UInt32.random(in: .min ... .max) }
            try String(bits).write(to: challenge, atomically: false, encoding: .utf8)
            func ready(clicks: Int, presses: Int) -> Bool {
                (try? String(contentsOf: response, encoding: .utf8)) ==
                    "\(target.auditID) \(bits) \(clicks) \(presses)"
            }
            let deadline = ContinuousClock.now.advanced(by: .seconds(60))
            var matched = false
            var sawMarker = false
            var sawReady = false
            var lastSize = ""
            while .now < deadline {
                if allowLogin, lastSize.isEmpty, .now > deadline.advanced(by: .seconds(-45)) { break }
                if case .frame(let image) = try await client.poll() {
                    let size = "\(image.width)x\(image.height)"
                    if size != lastSize { print("Received \(size)"); lastSize = size }
                    matched = matches(image, code: bits)
                    sawMarker = sawMarker || matched
                }
                let focused = ready(clicks: attempt, presses: attempt)
                sawReady = sawReady || focused
                if matched, focused { break }
            }
            // Exercise the same explicit reconnect offered by the UI. Never
            // retry authentication failures or send input on an unverified image.
            #if PADDED_CODEMAGIC
            try await agent.value
            #endif
            if allowLogin && lastSize.isEmpty {
                print("INCOMPLETE: no full frame on initial login; testing explicit reconnect")
                await client.close()
                try await Task.sleep(for: .seconds(2))
                try session.check()
                allowLogin = false
                continue
            }
            allowLogin = false
            guard .now < deadline, matched, window.isKeyWindow, NSApp.isActive, window.presses == 0,
                  window.clicks == 0, ready(clicks: attempt, presses: attempt) else {
                print("Image gate: marker seen=\(sawMarker), last frame matched=\(matched), expired=\(ContinuousClock.now >= deadline)")
                print("Focus gate: A key=\(window.isKeyWindow), active=\(NSApp.isActive), clicks=\(window.clicks), presses=\(window.presses)")
                print("B ready seen=\(sawReady), now=\(ready(clicks: attempt, presses: attempt))")
                await client.close()
                throw Failure.unconfirmedImageOrFocus
            }
            print("PASS: B marker at 1280x800, focusing marker")
            try session.check()
            if attempt > 0 && !testDrag {
                // Verify actual motion inside B's marker, not a cursor left at
                // the previous click position. Never repeat a missing click.
                let start = ContinuousClock.now
                for x in [480, 800] {
                    let until = ContinuousClock.now.advanced(by: .seconds(5))
                    var observed = false
                    var moves = 0
                    var nextMove = ContinuousClock.now
                    while .now < until {
                        if .now >= nextMove {
                            guard matched, ready(clicks: attempt, presses: attempt),
                                  window.isKeyWindow, NSApp.isActive else { throw Failure.unconfirmedImageOrFocus }
                            try session.check()
                            let offset = moves % 2 == 0 ? 0 : 2
                            try await client.input(.pointer(Int32(x + offset), 400, 0))
                            moves += 1
                            nextMove = .now.advanced(by: .milliseconds(500))
                        }
                        if case .frame(let image) = try await client.poll() {
                            matched = matches(image, code: bits)
                        }
                        let coords = try String(contentsOf: motion, encoding: .utf8).split(separator: " ")
                        if coords.count == 3, UInt32(coords[0]) == bits,
                           let px = Int(coords[1]), let py = Int(coords[2]),
                           abs(px - x) <= 4, abs(py - 400) <= 4 {
                            observed = true
                            break
                        }
                    }
                    print("B pointer at \(x): \(observed), moves=\(moves), elapsed=\(start.duration(to: .now))")
                    guard observed else { await client.close(); throw Failure.unconfirmedMotion }
                }
                guard matched, ready(clicks: attempt, presses: attempt) else { throw Failure.unconfirmedImageOrFocus }
                try session.check()
            }
            try await client.input(.pointer(640, 400, 0))
            try await client.input(.pointer(640, 400, 1))
            let drag = testDrag && attempt == 0
            if drag {
                for x in stride(from: 650, through: 800, by: 10) {
                    try await client.input(.pointer(Int32(x), 400, 1))
                    _ = try await client.poll()
                }
            }
            try await client.input(.pointer(drag ? 800 : 640, 400, 0))
            let sent = ContinuousClock.now
            while .now < sent.advanced(by: .seconds(5)) {
                if .now >= sent.advanced(by: .milliseconds(500)),
                   ready(clicks: attempt + 1, presses: attempt) { break }
                _ = try await client.poll()
            }
            guard ready(clicks: attempt + 1, presses: attempt), window.clicks == 0,
                  window.presses == 0, window.isKeyWindow, NSApp.isActive else {
                print("Click not confirmed: A clicks \(window.clicks), B still ready without click: \(ready(clicks: attempt, presses: attempt)); withholding x")
                await client.close()
                throw Failure.unconfirmedClick
            }
            print("PASS: B acknowledged click \(attempt + 1), sending x")
            try session.check()
            try await client.input(.key(0x78, true))
            try await Task.sleep(for: .milliseconds(80))
            try await client.input(.key(0x78, false))
            let ack = ContinuousClock.now.advanced(by: .seconds(5))
            while !ready(clicks: attempt + 1, presses: attempt + 1), .now < ack { _ = try await client.poll() }
            let acknowledged = ready(clicks: attempt + 1, presses: attempt + 1)
            print("Before disconnect: A presses \(window.presses), B acknowledged: \(acknowledged)")
            await client.close()
            try await Task.sleep(for: .seconds(2))
            try session.check()
            print("PASS: A and B retained their audit sessions after disconnect")
            guard acknowledged, window.presses == 0, window.clicks == 0 else { throw Failure.wrongInput }
            print("PASS: B received x, A received none and retained its session after disconnect")
            attempt += 1
        }
        print("PASS: VM round trip and reconnect")
    }

    enum Failure: Error { case resize, unconfirmedImageOrFocus, unconfirmedMotion, unconfirmedClick, wrongInput }
}

@main
struct SessionCheck {
    @MainActor static func main() {
        #if PADDED_CODEMAGIC
        if DomainAgent.handleLaunch(Array(CommandLine.arguments.dropFirst())) { return }
        #endif
        guard CommandLine.arguments.count == 3,
              CommandLine.arguments[1].hasPrefix("/Users/Shared/padded-vm."),
              UInt32(CommandLine.arguments[2]) != nil else { exit(2) }
        #if PADDED_CODEMAGIC
        guard NSUserName() == "paddedb" ||
            (geteuid() >= 501 && FileManager.default.isReadableFile(atPath: CommandLine.arguments[1] + "/fixture"))
            else { exit(2) }
        #else
        guard ["paddeda", "paddedb"].contains(NSUserName()) else { exit(2) }
        #endif
        setbuf(stdout, nil)
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        Task { @MainActor in
            do {
                if NSUserName() == "paddedb" { try await Probe.receive() }
                else { try await Probe.connect() }
                exit(0)
            } catch {
                print("FAIL: \(error.localizedDescription) (\(error))")
                exit(1)
            }
        }
        app.run()
    }
}
