import Foundation
import ProductCore

// Capability lives in this demo instance, never in Core or an environment flag.
// A different DemoTransport (and every real-mode request) cannot use its proof.
private final class DemoProof: ProductSurfaceVerifier, @unchecked Sendable {
    private let lock = NSLock()
    private var request: Data?, expected: Data?
    func prepare(request: Data, event: Data) {
        lock.lock(); self.request = request; expected = event; lock.unlock()
    }
    func retire() { lock.lock(); request = nil; expected = nil; lock.unlock() }
    func verify(event: Data, request: Data) throws {
        let r = try SessionRequest(request), e = try SessionEvent(event)
        lock.lock(); defer { lock.unlock() }
        guard r.target.mode == .demo, e.kind == "surfaceVerified", self.request == request, expected == event else { throw ProductError.surfaceRejected }
        expected = nil // one-shot; a replay does not produce new authority
    }
}

public actor DemoTransport: ProductInputAuthorityTransport {
    private let proof = DemoProof()
    private nonisolated let lease = InputLease()
    public nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {
        lease.set(binding: binding, epoch: epoch, enabled: enabled)
    }
    public nonisolated var surfaceVerifier: any ProductSurfaceVerifier { proof }
    private var current: Binding?, worker: Task<Void, Error>?
    private var cancellationBinding: Data?
    private var emit: (@Sendable (Data) -> Void)?, sequence: UInt64 = 0
    private var surface = false
    public private(set) var completedWorkers = 0
    public private(set) var inputs: [SessionInput] = []
    private let width: Int, height: Int
    public init(width: Int = 320, height: Int = 180) { self.width = width; self.height = height }
    public static let digest = String(repeating: "a", count: 64)
    public static func pattern(width: Int = 320, height: Int = 180) throws -> OwnedFrame {
        try OwnedFrame.generate(width: width, height: height) { p in
            for y in 0..<height { for x in 0..<width {
                let i = (y * width + x) * 4
                p[i] = UInt8(x % 256); p[i + 1] = UInt8(truncatingIfNeeded: y); p[i + 2] = 80; p[i + 3] = 255
            } }
        }
    }
    public func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        let r = try SessionRequest(request)
        guard (1...1024).contains(width), (1...768).contains(height) else { throw ProductError.invalidFrame }
        guard current == nil, r.target.mode == .demo, r.target.profileID == "demo-bgra-v1", r.target.profileDigest == Self.digest else { throw ProductError.unsupportedProfile }
        let cancellationBinding = try r.binding.wire.data()
        current = r.binding; self.emit = emit; sequence = 0; surface = false; inputs = []
        self.cancellationBinding = cancellationBinding
        let b = r.binding, fail = r.target.host == "demo-error"
        let job = Task.detached {
            emit(try SessionEvent.encode(b, "connecting"))
            try await Task.sleep(nanoseconds: 450_000_000)
            try Task.checkCancellation()
            if fail {
                try WireConstruction.perform { emit(try SessionEvent.encode(b, "failed", ["code": .string("transportFailed")])) }
                return
            }
            try await self.publish(request: request, parsed: r)
        }
        worker = job
        do { try await job.value; completedWorkers += 1 }
        catch { completedWorkers += 1; throw error }
    }
    private func publish(request: Data, parsed r: SessionRequest) throws {
        try WireConstruction.perform {
        guard current == r.binding else { throw ProductError.cancelled }
        try Task.checkCancellation()
        let b = r.binding, channel = UUID().uuidString, connection = UUID().uuidString
        emit?(try SessionEvent.encode(b, "peerVerified", ["peerDigest": .string("offline-demo-not-a-peer-proof"), "channelID": .string(channel)]))
        emit?(try SessionEvent.encode(b, "connected", ["width": .number(String(width)), "height": .number(String(height)), "profileDigest": .string(Self.digest), "connectionID": .string(connection)]))
        let event = try SessionEvent.encode(b, "surfaceVerified", [
            "accountIdentity": .string("synthetic-not-an-account"), "guiSessionID": .string("synthetic-gui"),
            "displayID": .string("synthetic-display"), "streamID": .string("synthetic-stream"),
            "channelID": .string(channel), "connectionID": .string(connection),
            "profileDigest": .string(Self.digest), "challenge": .string(r.challenge),
            "proofReference": .string("instance-owned-offline-demo-only")
        ])
        proof.prepare(request: request, event: event)
        surface = true
        emit?(event)
        let f = try Self.pattern(width: width, height: height)
        try Task.checkCancellation()
        guard surface, current == b else { throw ProductError.staleAuthority }
        emit?(try SessionEvent.encodeFrame(b, f))
        }
    }
    public func submit(input: Data) async throws {
        let i = try SessionInput(input)
        guard surface, i.binding == current, i.sequence > sequence, inputs.count < 64 else { throw ProductError.staleAuthority }
        let ticket = i.kind == "releaseAll" ? nil : try lease.capture(i.binding)
        // Explicit suspension exercises actual worker lease revalidation.
        await Task.yield()
        try Task.checkCancellation()
        guard surface, i.binding == current, i.sequence > sequence else { throw ProductError.staleAuthority }
        if let ticket { try lease.check(ticket) }
        sequence = i.sequence; inputs.append(i)
        try WireConstruction.perform {
            emit?(try SessionEvent.encode(i.binding, "inputResult", ["sequence": .number(String(i.sequence)), "delivered": .bool(true)]))
        }
    }
    public func cancel(binding: Data) async {
        // Cancellation must still revoke if JSON capacity is exhausted. The
        // controller pre-serializes this exact canonical identity before start.
        guard binding == cancellationBinding, let b = current else { return }
        lease.revoke(); proof.retire(); surface = false; current = nil
        inputs = []
        cancellationBinding = nil
        let job = worker; worker = nil; job?.cancel()
        let originEmit = emit; emit = nil
        _ = await job?.result
        if let event = try? SessionEvent.encode(b, "retired") { originEmit?(event) }
    }
}
public actor UnavailableTransport: ProductInputAuthorityTransport {
    public init() {}
    public nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {}
    public func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        _ = try SessionRequest(request); throw ProductError.unavailableTransport
    }
    public func submit(input: Data) async throws { _ = try SessionInput(input); throw ProductError.unavailableTransport }
    public func cancel(binding: Data) async { _ = try? Binding(WireValue.parse(binding)) }
}
