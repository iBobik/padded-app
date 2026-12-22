import AppKit
import CoreImage
import Vision

// Report the primary screen as AppKit sees it in B, independently of RFB.
// Cursor coordinates are relative to its upper left, in logical points.
struct AgentDisplay: Codable, Equatable {
    let width, height: Int
    let scale: CGFloat
    let cursor: CGPoint?

    init(frame: CGRect, scale: CGFloat, pointer: CGPoint) {
        width = Int(frame.width)
        height = Int(frame.height)
        self.scale = scale
        cursor = frame.contains(pointer) ?
            CGPoint(x: pointer.x - frame.minX, y: frame.maxY - pointer.y) : nil
    }

    func matches(_ frame: CGImage) -> Bool {
        CGFloat(width) * scale == CGFloat(frame.width) && CGFloat(height) * scale == CGFloat(frame.height)
    }
}

enum ClipboardChallenge {
    // Keep all UUID bits. Base64 fits version 2 (25 modules) with a
    // four-module quiet zone on each side inside a 33-point camera strip.
    private static func payload(_ nonce: String) throws -> String {
        guard let id = UUID(uuidString: nonce) else { throw ClipboardChannel.Failure.identity }
        return withUnsafeBytes(of: id.uuid) { Data($0).base64EncodedString() }
    }

    static func image(_ nonce: String) throws -> CGImage {
        guard let qr = CIFilter(name: "CIQRCodeGenerator", parameters: [
            "inputMessage": Data(try payload(nonce).utf8), "inputCorrectionLevel": "L"
        ])?.outputImage else { throw ClipboardChannel.Failure.identity }
        // Core Image already includes one white module.
        let area = qr.extent.insetBy(dx: -3, dy: -3)
        let padded = qr.composited(over: CIImage(color: .white).cropped(to: area))
        guard let image = CIContext().createCGImage(padded, from: padded.extent) else {
            throw ClipboardChannel.Failure.identity
        }
        return image
    }

    static func matches(_ frame: CGImage, _ nonce: String) throws -> Bool {
        let expected = try payload(nonce)
        let width = min(frame.width, 160), height = min(frame.height, 112)
        let region = CGRect(x: (frame.width - width) / 2, y: 0, width: width, height: height)
        guard let crop = frame.cropping(to: region),
              let context = CGContext(data: nil, width: width * 6, height: height * 6, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
        else { return false }
        context.interpolationQuality = .none
        context.draw(crop, in: CGRect(x: 0, y: 0, width: width * 6, height: height * 6))
        guard let enlarged = context.makeImage() else { return false }
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        try VNImageRequestHandler(cgImage: enlarged).perform([request])
        return request.results?.contains { $0.payloadStringValue == expected } == true
    }
}

@MainActor
final class DomainClipboard {
    private let board: NSPasteboard
    private let finderActive: () -> Bool
    private var generation: Int?
    private(set) var selection: [URL]?

    init(_ board: NSPasteboard, finderActive: @escaping () -> Bool = { false }) {
        self.board = board
        self.finderActive = finderActive
    }

    func respond(_ packet: ClipboardChannel.Packet) throws -> (ClipboardChannel.Op, Data) {
        selection = nil
        switch packet.op {
        case .pause:
            generation = nil
        case .baseline:
            generation = board.changeCount
        case .poll:
            guard let generation else { throw ClipboardChannel.Failure.protocolError }
            if board.changeCount != generation {
                self.generation = board.changeCount
                do {
                    if let urls = try ClipboardFiles.selection(board) {
                        selection = urls
                        return (.files, Data())
                    }
                    return (.changed, try ClipboardPayload(reading: board).encode())
                }
                catch is ClipboardFiles.Failure { return (.fileFailure, Data()) }
                catch { return (.rejected, Data()) }
            }
        case .files:
            guard generation != nil else { throw ClipboardChannel.Failure.protocolError }
            guard let files = packet.files else { return (.rejected, Data()) }
            do {
                try files.publish(to: board)
                generation = board.changeCount
            } catch { return (.rejected, Data()) }
        case .paste:
            guard generation != nil else { throw ClipboardChannel.Failure.protocolError }
            do {
                let payload = try ClipboardPayload(decoding: packet.data)
                if finderActive() { try payload.writeForFinder(to: board) }
                else { try payload.write(to: board) }
                generation = board.changeCount
            } catch { return (.rejected, Data()) }
        default: throw ClipboardChannel.Failure.protocolError
        }
        return (.ok, Data())
    }
}

@MainActor
final class ClipboardReceiver {
    private(set) var authenticated = false
    private final class ChallengePanel: NSPanel {
        override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    }

    private final class ChallengeView: NSView {
        var code: CGImage?
        override func draw(_ dirtyRect: NSRect) {
            guard let code, let context = NSGraphicsContext.current?.cgContext else { return }
            context.interpolationQuality = .none
            context.draw(code, in: bounds)
        }
    }

    func serve(_ pair: ConsoleSession.Pair) async throws {
        let listener = Task.detached {
            try ClipboardChannel.open(pair, listening: true, timeout: .seconds(1800))
        }
        let socket = try await withTaskCancellationHandler {
            try await listener.value
        } onCancel: { listener.cancel() }
        defer { socket.cancel() }
        try Task.checkCancellation()
        guard try ConsoleSession.domainPair() == pair else { throw ConsoleSession.Failure.changed }
        let nonce = UUID().uuidString
        let code = try ClipboardChallenge.image(nonce)
        guard let screen = NSScreen.screens.first else { throw ClipboardChannel.Failure.identity }
        let rect = NSRect(x: floor(screen.frame.midX - CGFloat(code.width) / 2),
                          y: screen.frame.maxY - CGFloat(code.height),
                          width: CGFloat(code.width), height: CGFloat(code.height))
        let panel = ChallengePanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel],
                                   backing: .buffered, defer: false)
        panel.level = .popUpMenu
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let view = ChallengeView(frame: NSRect(origin: .zero, size: rect.size))
        view.code = code
        panel.contentView = view
        panel.setFrame(rect, display: true)
        panel.orderFrontRegardless()
        defer { panel.orderOut(nil) }
        try socket.send(.hello, id: 0, data: Data(nonce.utf8))
        let ready = try await Task.detached { try socket.receive() }.value
        guard ready.op == .ready, ready.id == 1 else { throw ClipboardChannel.Failure.identity }
        guard try ConsoleSession.domainPair() == pair else { throw ConsoleSession.Failure.changed }
        authenticated = true
        panel.orderOut(nil)
        try socket.send(.ok, id: ready.id)
        let service = DomainClipboard(.general) {
            NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.apple.finder"
        }
        let sound = DomainAudio()
        defer { sound.stop() }
        var id = ready.id
        while !Task.isCancelled {
            let request = try await Task.detached { try socket.receive(allowFiles: true, allowDrop: true) }.value
            try Task.checkCancellation()
            id &+= 1
            guard request.id == id, try ConsoleSession.domainPair() == pair else { throw ConsoleSession.Failure.changed }
            if request.op == .display {
                guard request.data.isEmpty else { throw ClipboardChannel.Failure.protocolError }
                let display = NSScreen.screens.first.map {
                    AgentDisplay(frame: $0.frame, scale: $0.backingScaleFactor, pointer: NSEvent.mouseLocation)
                }
                try socket.send(.ok, id: id, data: try JSONEncoder().encode(display))
                continue
            }
            if request.op == .audioSettings {
                guard request.data.isEmpty else { throw ClipboardChannel.Failure.protocolError }
                // Open only the fixed privacy pane, in the capturing account.
                let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!
                try socket.send(NSWorkspace.shared.open(url) ? .ok : .rejected, id: id)
                continue
            }
            if request.op == .drop {
                let folder = await Task.detached {
                    try? request.files?.deliver(to: .desktopDirectory)
                }.value
                try socket.send(folder == nil ? .rejected : .ok, id: id, data: Data((folder ?? "").utf8))
                continue
            }
            let response = try service.respond(request)
            if let urls = service.selection {
                let snapshot = try? await Task.detached {
                    try ClipboardFiles.Snapshot(sources: urls, recipient: pair.host.uid)
                }.value
                guard try ConsoleSession.domainPair() == pair else { throw ConsoleSession.Failure.changed }
                try await Task.detached {
                    try socket.send(snapshot == nil ? .fileFailure : .files, id: request.id, snapshot: snapshot)
                }.value
                continue
            }
            let op: ClipboardChannel.Op, data: Data
            if request.op == .poll && request.data == Data([1]) && response.0 == .ok {
                if let pcm = sound.read() { (op, data) = (.audio, pcm) }
                else {
                    (op, data) = (.audioUnavailable, Data([sound.failure.rawValue]))
                    sound.stop()
                }
            } else {
                if request.op == .pause || request.op == .baseline ||
                    (request.op == .poll && request.data.isEmpty) { sound.stop() }
                (op, data) = response
            }
            try await Task.detached { try socket.send(op, id: request.id, data: data) }.value
        }
    }
}

@MainActor
protocol ClipboardDesktop: AnyObject {
    var image: CGImage? { get }
    var clipboardActive: Bool { get }
    var clipboardFocused: Bool { get }
    func fileCopyFailed()
    var audioEnabled: Bool { get }
    func audioFailed(_ message: String)
    func agentStatusChanged(_ status: AgentStatus)
    func agentDisplayChanged(_ display: AgentDisplay?)
    func agentConnectionFailed(_ reason: String)
}

enum AgentStatus: String {
    case disconnected = "Agent nepřipojen"
    case verifying = "Ověřuji plochu…"
    case connected = "Agent připojen"
}

// An acknowledgement from a previous visit to the same Space is stale even
// if the same window and VNC connection are focused again.
struct ClipboardActivation {
    private(set) var epoch: UInt64 = 0
    private(set) var armed = false

    mutating func invalidate() {
        epoch &+= 1
        armed = false
    }

    mutating func confirmBaseline(_ sent: UInt64, focused: Bool) {
        if focused && sent == epoch { armed = true }
    }

    func accepts(_ sent: UInt64, focused: Bool) -> Bool {
        armed && focused && sent == epoch
    }
}

// Capture while AppKit is still dispatching the user's paste event. A later
// VNC poll is neither a user gesture nor necessarily the same clipboard.
struct ClipboardPaste {
    let epoch: UInt64
    let data: Data
    let files: [URL]?

    @MainActor
    init(board: NSPasteboard, epoch: UInt64) throws {
        self.epoch = epoch
        files = try ClipboardFiles.selection(board)
        data = files == nil ? try ClipboardPayload(reading: board).encode() : Data()
    }

    enum Failure: LocalizedError {
        case disconnected, focus, rejected, busy
        var errorDescription: String? {
            switch self {
            case .disconnected: "Schránka ještě není propojená s doménou."
            case .focus: "Plocha při vkládání ztratila zaměření."
            case .rejected: "Doména nepotvrdila zápis do schránky."
            case .busy: "Předchozí vložení ještě probíhá."
            }
        }
    }
}

@MainActor
final class ClipboardSharing {
    private var task: Task<Void, Never>?
    private var channel: ClipboardChannel?
    private var activation = ClipboardActivation()
    private var pasting = false
    private var playback: AudioPlayback?
    private let pair: ConsoleSession.Pair
    private weak var viewer: (any ClipboardDesktop)?

    init(viewer: any ClipboardDesktop, pair: ConsoleSession.Pair) {
        self.viewer = viewer
        self.pair = pair
        task = Task { [weak viewer] in
            while !Task.isCancelled, viewer != nil {
                if viewer?.clipboardActive == true {
                    do { try await run() }
                    catch {
                        if !Task.isCancelled {
                            let reason = switch error {
                            case ClipboardChannel.Failure.transport: "Agent není dostupný na místním spojení."
                            case ClipboardChannel.Failure.identity: "Nepodařilo se ověřit identitu agenta nebo značku v obrazu."
                            case is ConsoleSession.Failure: "macOS nepotvrdil původní dvojici relací."
                            default: "Spojení s agentem bylo přerušeno."
                            }
                            viewer?.agentConnectionFailed(reason)
                        }
                    }
                    channel?.cancel()
                    channel = nil
                    deactivate()
                    if Task.isCancelled { return }
                    viewer?.agentStatusChanged(.disconnected)
                }
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stopAudio() {
        playback?.stop()
        playback = nil
    }

    func deactivate() {
        activation.invalidate()
        viewer?.agentDisplayChanged(nil)
        stopAudio()
    }
    func stop() { deactivate(); task?.cancel(); channel?.cancel() }

    private func run() async throws {
        try pair.check()
        let socket = try await Task.detached { [pair] in try ClipboardChannel.open(pair, listening: false) }.value
        channel = socket
        try Task.checkCancellation()
        let hello = try await Task.detached { try socket.receive() }.value
        guard hello.op == .hello, hello.id == 0, let nonce = String(data: hello.data, encoding: .utf8),
              UUID(uuidString: nonce) != nil else { throw ClipboardChannel.Failure.identity }
        try Task.checkCancellation()
        viewer?.agentStatusChanged(.verifying)
        let deadline = ContinuousClock.now.advanced(by: .seconds(10))
        while true {
            try Task.checkCancellation()
            guard .now < deadline, viewer?.clipboardActive == true, let frame = viewer?.image else {
                throw ClipboardChannel.Failure.identity
            }
            if try await Task.detached(operation: { try ClipboardChallenge.matches(frame, nonce) }).value { break }
            try await Task.sleep(for: .milliseconds(200))
        }
        try pair.check()
        guard viewer?.clipboardActive == true, try await socket.request(.ready).op == .ok else {
            throw ClipboardChannel.Failure.identity
        }
        try Task.checkCancellation()
        var nextDisplay = ContinuousClock.now
        while !Task.isCancelled {
            let active = viewer?.clipboardActive == true
            if !active && activation.armed { deactivate() }
            let current = activation.epoch
            let poll = active && activation.armed
            let audio = poll && viewer?.audioEnabled == true
            if !pasting {
                try pair.check()
                if poll, .now >= nextDisplay {
                    nextDisplay = .now.advanced(by: .seconds(1))
                    let reply = try await socket.request(.display)
                    try Task.checkCancellation()
                    guard reply.op == .ok else { throw ClipboardChannel.Failure.protocolError }
                    try pair.check()
                    if activation.accepts(current, focused: viewer?.clipboardActive == true) {
                        viewer?.agentDisplayChanged(try JSONDecoder().decode(AgentDisplay?.self, from: reply.data))
                    }
                    continue
                }
                let reply = try await socket.request(active ? (poll ? .poll : .baseline) : .pause,
                                                     data: audio ? Data([1]) : Data())
                try Task.checkCancellation()
                if active, viewer?.clipboardActive == true, current == activation.epoch, !pasting {
                    switch reply.op {
                    case .audio where audio:
                        if viewer?.audioEnabled == true && !reply.data.isEmpty {
                            do {
                                if playback == nil { playback = try AudioPlayback() }
                                try playback?.play(reply.data)
                            } catch { viewer?.audioFailed("Zvuk na tomto Macu nelze přehrát.") }
                        }
                    case .audioUnavailable where audio:
                        let reason = reply.data.first.flatMap(DomainAudio.Failure.init(rawValue:)) ?? .stream
                        viewer?.audioFailed(reason.message)
                    case .ok:
                        if !poll {
                            activation.confirmBaseline(current, focused: viewer?.clipboardActive == true)
                            viewer?.agentStatusChanged(.connected)
                        }
                    case .fileFailure where poll:
                        viewer?.fileCopyFailed()
                    case .files where poll:
                        try pair.check()
                        if let files = reply.files {
                            do { try files.publish(to: .general) }
                            catch { viewer?.fileCopyFailed() }
                        } else { viewer?.fileCopyFailed() }
                    case .changed where poll:
                        let payload = try ClipboardPayload(decoding: reply.data)
                        try pair.check()
                        if activation.accepts(current, focused: viewer?.clipboardActive == true) {
                            try payload.write(to: .general)
                        }
                    case .rejected where poll: break
                    default: throw ClipboardChannel.Failure.protocolError
                    }
                }
            }
            try await Task.sleep(for: .milliseconds(audio ? 30 : 150))
        }
    }

    func openAudioSettings() async throws {
        guard let channel, viewer?.clipboardActive == true else { throw ClipboardPaste.Failure.disconnected }
        try pair.check()
        guard try await channel.request(.audioSettings).op == .ok else { throw ClipboardPaste.Failure.rejected }
    }

    func capturePaste() throws -> ClipboardPaste {
        guard viewer?.clipboardFocused == true else { throw ClipboardPaste.Failure.focus }
        guard channel != nil else { throw ClipboardPaste.Failure.disconnected }
        guard !pasting else { throw ClipboardPaste.Failure.busy }
        try pair.check()
        return try ClipboardPaste(board: .general, epoch: activation.epoch)
    }

    func drop(_ urls: [URL], stillVisible: () -> Bool) async throws -> String {
        guard let channel, !pasting else { throw ClipboardPaste.Failure.busy }
        let current = activation.epoch
        try pair.check()
        let recipient = pair.uid
        let preparation = Task.detached { try ClipboardFiles.Snapshot(sources: urls, recipient: recipient) }
        let snapshot = try await withTaskCancellationHandler {
            try await preparation.value
        } onCancel: { preparation.cancel() }
        try Task.checkCancellation()
        guard self.channel === channel, activation.epoch == current, stillVisible() else {
            throw ClipboardPaste.Failure.focus
        }
        try pair.check()
        let reply = try await channel.request(.drop, snapshot: snapshot)
        guard reply.op == .ok else { throw ClipboardFiles.Failure.destination }
        if reply.data.isEmpty { return "" }
        guard let name = String(data: reply.data, encoding: .utf8),
              name.range(of: #"\APadded [A-F0-9]{8}\z"#, options: .regularExpression) != nil
        else { throw ClipboardFiles.Failure.snapshot }
        return name
    }

    func paste(_ paste: ClipboardPaste) async throws {
        // A fast ⌘V after switching Spaces can precede the baseline reply.
        // Keep polling active until it arrives, but never cross activations.
        let deadline = ContinuousClock.now.advanced(by: .seconds(1))
        while !activation.armed && paste.epoch == activation.epoch && .now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        guard let channel, activation.armed else { throw ClipboardPaste.Failure.disconnected }
        guard activation.accepts(paste.epoch, focused: viewer?.clipboardFocused == true) else {
            throw ClipboardPaste.Failure.focus
        }
        let snapshot: ClipboardFiles.Snapshot?
        if let sources = paste.files {
            let recipient = pair.uid
            let preparation = Task.detached { try ClipboardFiles.Snapshot(sources: sources, recipient: recipient) }
            snapshot = try await withTaskCancellationHandler {
                try await preparation.value
            } onCancel: { preparation.cancel() }
        } else { snapshot = nil }
        try Task.checkCancellation()
        guard activation.accepts(paste.epoch, focused: viewer?.clipboardFocused == true) else {
            throw ClipboardPaste.Failure.focus
        }
        pasting = true
        defer { pasting = false }
        try pair.check()
        guard try await channel.request(snapshot == nil ? .paste : .files,
                                        data: paste.data, snapshot: snapshot).op == .ok else {
            throw ClipboardPaste.Failure.rejected
        }
        try pair.check()
        guard activation.accepts(paste.epoch, focused: viewer?.clipboardFocused == true) else {
            throw ClipboardPaste.Failure.focus
        }
    }
}
