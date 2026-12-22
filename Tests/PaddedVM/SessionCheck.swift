import AppKit

// A drop is successful only when the destination inside B reads B's fixture.
// The source's endedAt callback also runs for cancelled drags.
private final class DropTarget: NSView {
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard let marker = window as? MarkerWindow, sender.draggingSource as? MarkerWindow === marker,
              sender.draggingSourceOperationMask.contains(.copy) else { return [] }
        return .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard draggingEntered(sender) == .copy, let marker = window as? MarkerWindow,
              let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                  options: [.urlReadingFileURLsOnly: true]) as? [URL],
              urls == [marker.fixture], (try? Data(contentsOf: marker.fixture)) == Data("VM".utf8)
        else { return false }
        marker.receivedDrop = true
        print("B drop target verified the local fixture")
        return true
    }
}

// Two ordinary GUI applications in the guest. The feedback channel is a file
// written by B, not the Screen Sharing connection whose routing we are testing.
private final class MarkerWindow: NSWindow, NSDraggingSource {
    private var dragActive = false
    private(set) var drops = 0
    var receivedDrop = false
    let fixture = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".txt")
    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation { .copy }
    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        dragActive = false
        if receivedDrop && operation == .copy { drops += 1 }
        try? FileManager.default.removeItem(at: fixture)
        print("Marker ended file drag operation=\(operation.rawValue) drops=\(drops)")
    }
    override var canBecomeKey: Bool { true }
    private(set) var clicks = 0
    #if PADDED_DISPLAY_LAB
    private(set) var retinaClicks = 0
    private(set) var clickPosition = ""
    #endif
    private(set) var presses = 0
    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDragged, !dragActive, drops < 2, let view = contentView {
            receivedDrop = false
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
            #if PADDED_DISPLAY_LAB
            if let screen, screen.backingScaleFactor == 2, screen.frame.size == CGSize(width: 1470, height: 956) {
                let point = convertPoint(toScreen: event.locationInWindow)
                retinaClicks += 1
                clickPosition = "\(Int((point.x - screen.frame.minX) * 2)) \(Int((screen.frame.maxY - point.y) * 2))"
                print("Retina marker click \(retinaClicks): \(clickPosition)")
                super.sendEvent(event)
                return
            }
            #endif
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
    #if PADDED_CODEMAGIC && !PADDED_DRAG_LAB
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
            if testDrag {
                let target = DropTarget(frame: NSRect(x: size.width * 0.625, y: 0,
                                                       width: size.width * 0.375, height: size.height))
                target.registerForDraggedTypes([.fileURL])
                view.addSubview(target)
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

    static func matches(_ image: CGImage, code: UInt32, width: Int = 1280, height: Int = 800) -> Bool {
        guard image.width == width, image.height == height, image.bitsPerPixel == 32,
              let data = image.dataProvider?.data, let pixels = CFDataGetBytePtr(data) else { return false }
        for bit in 0..<32 {
            let x = (360 + (bit % 8) * 80) * width / 1280
            let y = (325 + (bit / 8) * 50) * height / 800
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
            #if PADDED_CODEMAGIC
            if FileManager.default.fileExists(atPath: directory.appendingPathComponent("input-finished").path) {
                print("B marker stopped before display-only tests")
                return
            }
            #endif
            guard try ConsoleSession.domainPair() == session else { throw ConsoleSession.Failure.changed }
            #if PADDED_DISPLAY_LAB
            let screens = NSScreen.screens.map { screen in
                let id = (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
                return "\(id):\(Int(screen.frame.width))x\(Int(screen.frame.height))@\(screen.backingScaleFactor) origin=\(Int(screen.frame.minX)),\(Int(screen.frame.minY))"
            }
            let sample = "\(target.auditID) \(ProcessInfo.processInfo.systemUptime) \(screens.count) " + screens.joined(separator: ",")
            try sample.write(to: directory.appendingPathComponent("screens"), atomically: false, encoding: .utf8)
            #endif
            var result = ""
            if let bits = UInt32(try String(contentsOf: challenge, encoding: .utf8)) {
                show(bits)
                #if PADDED_DISPLAY_LAB
                if window.isKeyWindow && NSApp.isActive {
                    try "\(target.auditID) \(bits) \(window.retinaClicks) \(window.clickPosition)".write(
                        to: directory.appendingPathComponent("retina"), atomically: false, encoding: .utf8)
                }
                #endif
                if window.isKeyWindow && NSApp.isActive && (!testDrag || window.drops == min(2, window.clicks)) {
                    result = "\(target.auditID) \(bits) \(window.clicks) \(window.presses)"
                    try reportMotion(bits, previous: &lastPosition)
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
        #if PADDED_CODEMAGIC
        #if PADDED_DISPLAY_LAB || PADDED_DRAG_LAB
        try await roundTrips(account, identity, before, secret)
        #else
        var baselineFailure: Error?
        do {
            try await roundTrips(account, identity, before, secret)
            print("PASS: A/B baseline including reconnect")
        } catch {
            print("INCOMPLETE: A/B baseline: \(error.localizedDescription) (\(error))")
            baselineFailure = error
        }
        try Data().write(to: directory.appendingPathComponent("input-finished"))
        try await Task.sleep(for: .seconds(1))
        try await stress(secret, host: before.host)
        if let baselineFailure { throw baselineFailure }
        #endif
        #else
        try await roundTrips(account, identity, before, secret)
        #endif
        print("PASS: VM round trip and reconnect")
    }

    #if PADDED_CODEMAGIC
    // Transport-only comparison. Never send input to an unmarked desktop.
    static func stress(_ secret: String, host: ConsoleSession) async throws {
        let accounts = ["paddedb", "paddedc", "paddedd", "paddede"]
        var complete = true
        for parallel in [false, true] {
            let mode = parallel ? "parallel" : "queued"
            print("BEGIN: \(mode) four-domain display test")
            let queue = DisplayStartupQueue()
            let clients = accounts.map { _ in Connection() }
            var finished = 0
            let tasks = zip(accounts, clients).map { account, client in
                if !parallel { _ = queue.enqueue(client) }
                return Task { @MainActor in
                    if !parallel { _ = await queue.wait(client) }
                    var ready = false
                    do {
                        let identity = try DomainAccount.checkedIdentity(account)
                        let file = account == "paddedb" ? "fixture" : account
                        let uuid = try String(contentsOf: directory.appendingPathComponent(file + ".uuid"), encoding: .utf8)
                            .trimmingCharacters(in: .newlines)
                        guard identity.uuid == uuid, identity.uid > 501 else { throw ConsoleSession.Failure.changed }
                        let password = account == "paddedb" ? secret :
                            try String(contentsOf: directory.appendingPathComponent(file), encoding: .utf8)
                                .trimmingCharacters(in: .newlines)
                        let pair = try ConsoleSession.current(target: identity.uid, allowLogin: true)
                        guard pair.host == host else { throw ConsoleSession.Failure.changed }
                        print("\(mode) \(account) opening login=\(pair.target == nil)")
                        try await client.open(account: account, identity: identity, allowLogin: pair.target == nil) { password }
                        let connected = try pair.connected(try await client.clipboardPair())
                        for scale: CGFloat in [2, 1] {
                            let size = WindowResolution(size: CGSize(width: 1470, height: 956), scale: scale)!
                            let result = await client.resize(size, requireFrame: false, skipMatching: true)
                            guard result != .failed else { throw Failure.resize }
                            let deadline = ContinuousClock.now.advanced(by: .seconds(20))
                            var last = ""
                            var match = false
                            var recovery = DisplayRecovery()
                            var frame: CGSize?
                            while .now < deadline {
                                let (update, count) = try await client.pollDisplay()
                                switch update {
                                case .frame(let image): frame = CGSize(width: image.width, height: image.height)
                                case .waiting: frame = nil
                                case .suspended: frame = nil; continue
                                case .unchanged: break
                                }
                                let selected = (count ?? 0) > 1 ? await client.selectedDisplay() : nil
                                let state = "\(frame.map { "\(Int($0.width))x\(Int($0.height))" } ?? "waiting") displays=\(count ?? -1) primary=\(selected ?? 0)"
                                if state != last { print("\(mode) \(account) \(scale)x \(state)"); last = state }
                                if let frame, frame.width == CGFloat(size.pixelWidth), frame.height == CGFloat(size.pixelHeight),
                                   count == nil || count == 1 || selected != nil { match = true; break }
                                if recovery.action(target: size, sent: true, frame: frame) == .refresh {
                                    try await client.refreshDisplay()
                                    print("\(mode) \(account) refresh only")
                                }
                            }
                            if !match { complete = false; print("INCOMPLETE: \(mode) \(account) scale=\(scale)") }
                            try connected.check()
                        }
                        finished += 1
                        ready = true
                        queue.finish(client)
                        var paused = false
                        while finished < clients.count || paused {
                            let (update, count) = try await client.pollDisplay()
                            switch update {
                            case .suspended:
                                if !paused { print("\(mode) \(account) console paused") }
                                paused = true
                            case .waiting: paused = true
                            case .frame(let image):
                                if paused {
                                    try connected.check()
                                    print("\(mode) \(account) resumed \(image.width)x\(image.height) displays=\(count ?? -1) same audits")
                                    let selected = await client.selectedDisplay()
                                    if image.width != 1470 || image.height != 956 || (count != nil && count != 1 && selected == nil) {
                                        complete = false
                                    }
                                    paused = false
                                }
                            default: break
                            }
                        }
                        try connected.check()
                    } catch {
                        complete = false
                        print("INCOMPLETE: \(mode) \(account) \(error.localizedDescription)")
                        if case ConsoleSession.Failure.inconsistent = error {
                            let start = ContinuousClock.now
                            for _ in 0..<50 {
                                try? await Task.sleep(for: .milliseconds(100))
                                if let id = try? DomainAccount.checkedIdentity(account),
                                   let pair = try? ConsoleSession.current(target: id.uid, allowLogin: true) {
                                    print("\(mode) \(account) console stable after \(start.duration(to: .now)), same host=\(pair.host == host)")
                                    break
                                }
                            }
                        }
                    }
                    await client.close()
                    if !ready { finished += 1; queue.finish(client) }
                }
            }
            for task in tasks { await task.value }
            for account in accounts {
                let id = try DomainAccount.checkedIdentity(account)
                guard try ConsoleSession.current(target: id.uid, allowLogin: true).host == host else { throw ConsoleSession.Failure.changed }
            }
            print("PASS: \(mode) A retained audit \(host.auditID)")
            try await Task.sleep(for: .seconds(2))
        }
        print("\(complete ? "PASS" : "INCOMPLETE"): four-domain resolution and reconnect")
    }
    #endif

    #if PADDED_DISPLAY_LAB
    static func screenSample(_ label: String, audit: UInt32) async throws -> Int? {
        let start = ProcessInfo.processInfo.systemUptime
        for _ in 0..<20 {
            let line = try String(contentsOf: directory.appendingPathComponent("screens"), encoding: .utf8)
            let fields = line.split(separator: " ")
            if fields.count >= 3, UInt32(fields[0]) == audit, let timestamp = Double(fields[1]),
               timestamp >= start, let count = Int(fields[2]) {
                print("B screens \(label): \(line)")
                return count
            }
            try await Task.sleep(for: .milliseconds(100))
        }
        print("INCOMPLETE: B screen sample \(label)")
        return nil
    }

    static func displayLab(_ client: Connection, session: ConsoleSession.Pair, audit: UInt32) async throws {
        let baseline = try await screenSample("before", audit: audit)
        let bits = UInt32.random(in: .min ... .max)
        try String(bits).write(to: challenge, atomically: false, encoding: .utf8)
        try await client.requestLabDisplays()
        var verified = false
        var checkedPointer = false
        var last = ""
        let deadline = ContinuousClock.now.advanced(by: .seconds(30))
        do {
            while .now < deadline {
                let (update, count) = try await client.pollDisplay()
                let selected = await client.selectedDisplay()
                var report = "displays=\(count ?? -1) primary=\(selected ?? 0)"
                if case .frame(let image) = update {
                    report += " frame=\(image.width)x\(image.height)"
                    let marked = matches(image, code: bits, width: 2940, height: 1912)
                    verified = count == 3 && selected != nil && marked
                    if marked, !checkedPointer, count == 1 || selected != nil {
                        checkedPointer = true
                        try await checkRetinaMotion(client, session: session, bits: bits)
                        try await checkRetinaClicks(client, session: session, bits: bits, audit: audit)
                    }
                }
                if case .unchanged = update { continue }
                if report != last { print("Display lab: \(report)"); last = report }
                if verified { break }
            }
        } catch { print("INCOMPLETE: display lab \(error.localizedDescription)") }
        let during = try await screenSample("connected", audit: audit)
        print("\(verified && during == 3 ? "PASS" : "INCOMPLETE"): three displays, primary marker")
        if checkedPointer, during == 1 {
            do { try await checkScaleChange(client, audit: audit) }
            catch { print("INCOMPLETE: scale change on connected desktop: \(error)") }
        }
        await client.close()
        let closed = ContinuousClock.now
        var finalCount: Int?
        for seconds in [2, 10, 30, 60] {
            try await Task.sleep(until: closed.advanced(by: .seconds(seconds)), clock: .continuous)
            try session.check()
            finalCount = try await screenSample("closed +\(seconds)s", audit: audit)
        }
        let released = baseline == 1 && during == 3 && finalCount == 1
        print("\(released ? "PASS" : "INCOMPLETE"): extra displays released after disconnect")
    }

    static func checkRetinaMotion(_ client: Connection, session: ConsoleSession.Pair, bits: UInt32) async throws {
        // The marker reports motion normalized to 1280x800 in B, independently
        // of both the framebuffer scale and the host's own cursor.
        let points = await client.displayPoints()
        print("Retina server points: \(Int(points?.width ?? 0))x\(Int(points?.height ?? 0))")
        for (index, y) in [478, 1434, 478].enumerated() {
            try session.check()
            try await client.input(.pointer(1470, Int32(y), 0, motion: true))
            let deadline = ContinuousClock.now.advanced(by: .seconds(4))
            var observed = false
            var position = "unknown"
            while .now < deadline {
                let (update, _) = try await client.pollDisplay()
                switch update {
                case .waiting, .suspended: throw Failure.unconfirmedImageOrFocus
                case .frame(let image):
                    guard matches(image, code: bits, width: 2940, height: 1912) else { throw Failure.unconfirmedImageOrFocus }
                case .unchanged: break
                }
                let coords = try String(contentsOf: motion, encoding: .utf8).split(separator: " ")
                if coords.count == 3, UInt32(coords[0]) == bits,
                   let px = Int(coords[1]), let py = Int(coords[2]) {
                    position = "\(px),\(py)"
                    if abs(px - 640) <= 4 && abs(py - y * 800 / 1912) <= 4 { observed = true; break }
                }
            }
            print("\(observed ? "PASS" : "INCOMPLETE"): Retina pointer \(index+1) y=\(y), B normalized=\(position)")
        }
    }

    static func checkRetinaClicks(_ client: Connection, session: ConsoleSession.Pair, bits: UInt32, audit: UInt32) async throws {
        // Both points lie inside the verified marker (vertical range 717...1195).
        for (index, y) in [800, 1112].enumerated() {
            try session.check()
            guard window.isKeyWindow, NSApp.isActive, window.clicks == 0, window.retinaClicks == 0,
                  await client.displayPoints() == CGSize(width: 1470, height: 956) else { throw Failure.unconfirmedImageOrFocus }
            try await client.input(.pointer(1470, Int32(y), 0))
            try await client.input(.pointer(1470, Int32(y), 1))
            try await client.input(.pointer(1470, Int32(y), 0))
            let deadline = ContinuousClock.now.advanced(by: .seconds(5))
            var confirmed = false
            while .now < deadline {
                let (update, _) = try await client.pollDisplay()
                switch update {
                case .waiting, .suspended: throw Failure.unconfirmedImageOrFocus
                case .frame(let image):
                    guard matches(image, code: bits, width: 2940, height: 1912) else { throw Failure.unconfirmedImageOrFocus }
                case .unchanged: break
                }
                let fields = try String(contentsOf: directory.appendingPathComponent("retina"), encoding: .utf8).split(separator: " ")
                if fields.count == 5, UInt32(fields[0]) == audit, UInt32(fields[1]) == bits, Int(fields[2]) == index + 1,
                   let px = Int(fields[3]), let py = Int(fields[4]), abs(px - 1470) <= 4, abs(py - y) <= 4 {
                    confirmed = true
                    break
                }
            }
            try session.check()
            guard confirmed, window.clicks == 0, window.retinaClicks == 0 else { throw Failure.unconfirmedClick }
            print("PASS: Retina click in B y=\(y), A received none")
        }
    }

    static func checkScaleChange(_ client: Connection, audit: UInt32) async throws {
        for scale in [1, 2] {
            let points = CGSize(width: 2940 / scale, height: 1912 / scale)
            let mode = WindowResolution(size: points, scale: CGFloat(scale))!
            let bits = UInt32.random(in: .min ... .max)
            try String(bits).write(to: challenge, atomically: false, encoding: .utf8)
            guard await client.resize(mode, skipMatching: true) == .sent else { throw Failure.resize }
            let deadline = ContinuousClock.now.advanced(by: .seconds(15))
            var matched = false
            while .now < deadline {
                let (update, _) = try await client.pollDisplay()
                if case .frame(let image) = update, matches(image, code: bits, width: 2940, height: 1912),
                   await client.displayPoints() == points { matched = true; break }
            }
            let count = try await screenSample("scale \(scale)x", audit: audit)
            let actual = try String(contentsOf: directory.appendingPathComponent("screens"), encoding: .utf8)
            let geometry = ":\(Int(points.width))x\(Int(points.height))@\(scale).0 "
            guard matched, count == 1, actual.contains(geometry) else { throw Failure.resize }
            print("PASS: fixed 2940x1912 framebuffer at \(scale)x confirmed by B")
        }
    }
    #endif

    static func roundTrips(_ account: String, _ identity: DomainAccount.Identity,
                           _ before: ConsoleSession.Pair, _ secret: String) async throws {
        var established: ConsoleSession.Pair?
        var attempt = 0
        var usedMarkers: Set<UInt32> = [~code]
        var allowLogin = before.target == nil
        func roundTrip(_ client: Connection) async throws {
            // A login without a frame still establishes a session. Its next
            // connection must verify motion even before the first click.
            let reconnect = established != nil
            print("Opening \(allowLogin ? "signed-out" : "existing") guest desktop")
            #if PADDED_DRAG_LAB
            UserDefaults.standard.register(defaults: ["useRawFramebuffer": attempt == 1])
            #endif
            try await client.open(account: account, identity: identity, allowLogin: allowLogin) { secret }
            #if PADDED_DRAG_LAB
            print("Drag lab requested: \(await client.requestedRaw ? "RAW" : "ZRLE")")
            #endif
            let session = try await client.clipboardPair()
            guard let target = session.target, session.host == before.host,
                  established == nil || established == session else { throw ConsoleSession.Failure.changed }
            established = session
            print("Connected: A audit \(session.host.auditID), B audit \(target.auditID)")
            let size = WindowResolution(size: CGSize(width: 1280, height: 800), scale: 1)!
            guard await client.resize(size, requireFrame: false) == .sent else { throw Failure.resize }
            // The display-only fixture measures NSScreen in the marker itself.
            // It does not depend on clipboard/audio agent registration.
            #if PADDED_CODEMAGIC && !PADDED_DISPLAY_LAB && !PADDED_DRAG_LAB
            let agent = Task.detached {
                let start = ContinuousClock.now
                let status = try AgentLaunch.start(account, identity: identity, pair: session, password: secret)
                print("Agent launch status: \(status)")
                return start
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
            if allowLogin && lastSize.isEmpty {
                print("INCOMPLETE: no full frame on initial login; testing explicit reconnect")
                await client.close()
                try await Task.sleep(for: .seconds(2))
                #if PADDED_CODEMAGIC
                // Require B's fresh audit-bound reply before reconnecting.
                while !ready(clicks: attempt, presses: attempt), .now < deadline {
                    try await Task.sleep(for: .milliseconds(250))
                }
                guard ready(clicks: attempt, presses: attempt) else {
                    throw Failure.unconfirmedImageOrFocus
                }
                #endif
                try session.check()
                allowLogin = false
                return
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
            if reconnect || testDrag {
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
            let drag = testDrag && attempt < 2
            if drag {
                for x in stride(from: 650, through: 800, by: 10) {
                    try await client.input(.pointer(Int32(x), 400, 1, motion: true))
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
            if drag { print("PASS: internal file drag accepted in B") }
            try session.check()
            try await client.input(.key(0x78, true))
            try await Task.sleep(for: .milliseconds(80))
            try await client.input(.key(0x78, false))
            let ack = ContinuousClock.now.advanced(by: .seconds(5))
            while !ready(clicks: attempt + 1, presses: attempt + 1), .now < ack { _ = try await client.poll() }
            let acknowledged = ready(clicks: attempt + 1, presses: attempt + 1)
            print("Before disconnect: A presses \(window.presses), B acknowledged: \(acknowledged)")
            #if PADDED_CODEMAGIC && !PADDED_DISPLAY_LAB && !PADDED_DRAG_LAB
            if acknowledged {
                do { try await verifyAgent(client, session: session, start: agent.value) }
                catch { print("INCOMPLETE: agent verification in B: \(error)") }
            }
            #endif
            #if PADDED_DISPLAY_LAB
            // Measure before reconnecting: a failed reconnect must not erase
            // evidence about the displays left behind by the first session.
            if attempt == 0 && acknowledged {
                try await displayLab(client, session: session, audit: target.auditID)
            }
            #endif
            await client.close()
            try await Task.sleep(for: .seconds(2))
            try session.check()
            print("PASS: A and B retained their audit sessions after disconnect")
            guard acknowledged, window.presses == 0, window.clicks == 0 else { throw Failure.wrongInput }
            print("PASS: B received x, A received none and retained its session after disconnect")
            attempt += 1
        }
        while attempt < 3 {
            let client = Connection()
            do { try await roundTrip(client) }
            catch {
                await client.close()
                throw error
            }
        }
    }

    #if PADDED_CODEMAGIC && !PADDED_DISPLAY_LAB
    static func verifyAgent(_ client: Connection, session: ConsoleSession.Pair, start: ContinuousClock.Instant) async throws {
        var next = ContinuousClock.now
        while .now < start.advanced(by: .seconds(60)) {
            _ = try await client.pollDisplay()
            guard .now >= next else { continue }
            next = .now.advanced(by: .seconds(1))
            try session.check()
            guard let socket = try? ClipboardChannel.open(session, listening: false) else { continue }
            defer { socket.cancel() }
            let hello = try await Task.detached { try socket.receive() }.value
            guard hello.op == .hello, hello.id == 0, let nonce = String(data: hello.data, encoding: .utf8),
                  UUID(uuidString: nonce) != nil else { throw ClipboardChannel.Failure.protocolError }
            print("PASS: agent UID, audit session and code in B after \(start.duration(to: .now))")
            let until = ContinuousClock.now.advanced(by: .seconds(8))
            while .now < until {
                let (update, _) = try await client.pollDisplay()
                guard case .frame(let image) = update, try ClipboardChallenge.matches(image, nonce) else { continue }
                try session.check()
                guard try await socket.request(.ready).op == .ok else { throw ClipboardChannel.Failure.identity }
                let reply = try await socket.request(.display)
                let report = try JSONDecoder().decode(AgentDisplay.self, from: reply.data)
                guard reply.op == .ok, report.width == 1280, report.height == 800, report.scale == 1 else {
                    throw Failure.resize
                }
                print("PASS: agent verified by frame, B reports 1280x800 at 1x")
                return
            }
            throw Failure.unconfirmedImageOrFocus
        }
        throw ClipboardChannel.Failure.transport
    }
    #endif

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
        if NSUserName() == "paddedb" { print("B marker entered main before AppKit startup") }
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
