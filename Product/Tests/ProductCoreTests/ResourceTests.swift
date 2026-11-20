import Foundation
import CoreGraphics
import XCTest
@testable import ProductCore
import ProductDemo

private final class ResourceCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0
    func increment() -> Int { lock.lock(); defer { lock.unlock() }; value += 1; return value }
    var count: Int { lock.lock(); defer { lock.unlock() }; return value }
}
private actor ResourceGate {
    var held = true
    private var waiters: [CheckedContinuation<Void, Never>] = []
    func wait() async {
        if !held { return }
        await withCheckedContinuation { waiters.append($0) }
    }
    func open() {
        held = false; let pending = waiters; waiters = []
        pending.forEach { $0.resume() }
    }
}
// The ordinary paired DemoProof supplies all authority. This wrapper only
// schedules/replays bytes and suspends work; it cannot manufacture approval.
private final class ResourceRelay: ProductInputAuthorityTransport, @unchecked Sendable {
    let demo: DemoTransport
    let inputGate = ResourceGate(), inputEntered = ResourceCounter()
    let releaseCancelled = ResourceCounter()
    let frameFinished = DispatchSemaphore(value: 0)
    let lease = InputLease()
    private let lock = NSLock()
    private var emit: (@Sendable (Data) -> Void)?
    private var frameMessage: Data?, surfaceMessage: Data?
    init(width: Int = 320, height: Int = 180) { demo = DemoTransport(width: width, height: height) }
    var verifier: any ProductSurfaceVerifier { demo.surfaceVerifier }
    func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {
        lease.set(binding: binding, epoch: epoch, enabled: enabled)
        demo.setInputAuthority(binding: binding, epoch: epoch, enabled: enabled)
    }
    private func install(_ emit: @escaping @Sendable (Data) -> Void) { lock.lock(); self.emit = emit; lock.unlock() }
    private func record(_ data: Data) -> Bool {
        guard let event = try? SessionEvent(data) else { return false }
        lock.lock()
        if event.kind == "frame" { frameMessage = data }
        if event.kind == "surfaceVerified" { surfaceMessage = data }
        lock.unlock()
        return event.kind == "frame"
    }
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        install(emit)
        try await demo.start(request: request) { [weak self] data in
            let frame = self?.record(data) ?? false
            emit(data)
            if frame { self?.frameFinished.signal() }
        }
    }
    func submit(input: Data) async throws {
        let event = try SessionInput(input)
        let ticket = event.kind == "releaseAll" ? nil : try lease.capture(event.binding)
        _ = inputEntered.increment()
        try await withTaskCancellationHandler {
            await inputGate.wait()
            try Task.checkCancellation()
            if let ticket { try lease.check(ticket) }
            try await demo.submit(input: input)
        } onCancel: {
            if event.kind == "releaseAll" { _ = self.releaseCancelled.increment() }
        }
    }
    func cancel(binding: Data) async { await demo.cancel(binding: binding) }
    func send(_ data: Data) { lock.lock(); let callback = emit; lock.unlock(); callback?(data) }
    func frame() throws -> Data { lock.lock(); defer { lock.unlock() }; return try XCTUnwrap(frameMessage) }
    func surface() throws -> Data { lock.lock(); defer { lock.unlock() }; return try XCTUnwrap(surfaceMessage) }
}
private actor ResourceHung: ProductInputAuthorityTransport {
    nonisolated let gate = ResourceGate()
    nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {}
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws { await gate.wait() }
    func submit(input: Data) async throws { throw ProductError.staleAuthority }
    func cancel(binding: Data) async {}
}

private struct ResourceReadinessFailure: Error, CustomStringConvertible {
    let description: String
}

// Fixture readiness, not a production timeout: a checked surface can precede
// frame decode/publication. Never accept a replacement binding or hide an error.
@MainActor private func currentFrame(_ controller: ProductController, expected: Binding,
                                     within nanoseconds: UInt64 = 5_000_000_000) async throws -> SurfaceFrame {
    precondition(nanoseconds > 0 && nanoseconds <= 5_000_000_000)
    let deadline = DispatchTime.now().uptimeNanoseconds + nanoseconds
    while true {
        try Task.checkCancellation()
        let now = DispatchTime.now().uptimeNanoseconds
        guard controller.binding == expected, controller.error == nil, now < deadline else {
            throw ResourceReadinessFailure(description:
                "current-frame readiness failed: expected=\(expected) current=\(String(describing: controller.binding)) " +
                "state=\(controller.state) error=\(String(describing: controller.error)) backing=\(controller.frame?.hasBacking ?? false) " +
                "starts=\(ProductWorkLimits.sessionWorkers.active) retirements=\(ProductWorkLimits.retirementWorkers.active) " +
                "inputs=\(ProductWorkLimits.inputWorkers.active) decode=\(ProductWorkLimits.decoding.active) " +
                "frames=\(ProductWorkLimits.retainedFrames.active) structural=\(ProductWorkLimits.structuralQueue.active) " +
                "payload=\(PayloadBudget.snapshot.live)")
        }
        if controller.state == "connected", let frame = controller.frame, frame.hasBacking { return frame }
        try await Task.sleep(nanoseconds: min(10_000_000, deadline - now))
    }
}

extension ProductTests {
    func testWorkerRevokedEpochCannotBeReenabled() throws {
        let transport = ResourceRelay(), clock = AuthorityEpoch()
        let binding = Binding(targetID: UUID(), targetRevision: 1, generation: 1)
        clock.activate(binding, data: try binding.wire.data())
        _ = clock.update(binding, transport: transport, enabled: true)
        let ticket = try transport.lease.capture(binding)
        clock.revoke(binding, transport: transport)
        XCTAssertThrowsError(try transport.lease.check(ticket))
        // Models a focus decision computed before worker revocation, arriving
        // afterward. A newer numeric epoch must not restore a retired surface.
        _ = clock.update(binding, transport: transport, enabled: true)
        XCTAssertThrowsError(try transport.lease.capture(binding))
        let replacement = Binding(targetID: binding.targetID, targetRevision: 1, generation: 2)
        clock.activate(replacement, data: try replacement.wire.data())
        _ = clock.update(replacement, transport: transport, enabled: true)
        XCTAssertNoThrow(try transport.lease.capture(replacement))
        clock.revoke(binding, transport: transport)
        XCTAssertNoThrow(try transport.lease.capture(replacement))
    }

    func testTwoActualSurfaceResourcesHoldAdmission() async throws {
        await tick(100_000_000)
        let pixels = try DemoTransport.pattern(width: 1024, height: 768)
        let first = SurfaceResources(), second = SurfaceResources()
        let a = try SurfaceFrame(pixels, permit: XCTUnwrap(ProductWorkLimits.frameResources.acquire()), resources: first)
        let b = try SurfaceFrame(pixels, permit: XCTUnwrap(ProductWorkLimits.frameResources.acquire()), resources: second)
        XCTAssertTrue(a.hasBacking && b.hasBacking)
        let third = ProductWorkLimits.frameResources.acquire()
        XCTAssertNil(third, "two actual provider/image owners must refuse a third before allocation")
        first.revoke()
        XCTAssertFalse(a.hasBacking); XCTAssertTrue(b.hasBacking)
        let released = ProductWorkLimits.frameResources.acquire()
        XCTAssertNotNil(released, "invalidating actual first backing releases its admission")
        released?.release(); third?.release()
        second.revoke()
        XCTAssertFalse(b.hasBacking)
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 0)
    }

    func testGlobalDecodePublicationAcrossControllers() async throws {
        await tick(100_000_000)
        let first = ResourceRelay(), second = ResourceRelay()
        let a = ProductController(surfaceVerifier: { _ in first.verifier }) { _ in first }
        let b = ProductController(surfaceVerifier: { _ in second.verifier }) { _ in second }
        defer { a.cancel(); b.cancel() }
        try a.save(target()); try b.save(target())
        a.connect(); b.connect(); await tick(10_000_000)
        XCTAssertEqual(first.frameFinished.wait(timeout: .now() + 2), .success)
        XCTAssertEqual(second.frameFinished.wait(timeout: .now() + 2), .success)
        XCTAssertEqual(ProductWorkLimits.decoding.active, 1)
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 1)
        XCTAssertNil(a.frame); XCTAssertNil(b.frame)
        a.cancel(); b.cancel()
        XCTAssertEqual(ProductWorkLimits.decoding.active, 0)
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 0)
        await tick()
    }

    func testSimultaneousPartitionedOwnershipBudget() async throws {
        for _ in 0..<200 {
            if ProductWorkLimits.retainedFrames.active == 0 && ProductWorkLimits.decoding.active == 0 { break }
            await tick(10_000_000)
        }
        let relay = ResourceRelay(width: 1024, height: 768), decodes = ResourceCounter()
        let controller = ProductController(surfaceVerifier: { _ in relay.verifier }) { _ in relay }
        controller.decodeFrame = { payload in _ = decodes.increment(); return try SessionEvent.frame(payload) }
        defer { controller.cancel() }
        try controller.save(target()); controller.connect()
        for _ in 0..<500 {
            if controller.frame != nil || controller.error != nil { break }
            await tick(10_000_000)
        }
        XCTAssertNil(controller.error, "maximum pipeline failed before resource publication")
        let old = try XCTUnwrap(controller.frame)
        XCTAssertTrue(old.matches(try DemoTransport.pattern(width: 1024, height: 768)))
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 1)
        let message = try relay.frame()
        var padded: PayloadBytes? = try PayloadBytes(count: 6_000_000, partition: .json) { destination in
            for i in destination.indices { destination[i] = 32 }
            message.withUnsafeBytes { source in
                UnsafeMutableRawBufferPointer(rebasing: destination[(destination.count - message.count)...]).copyMemory(from: source)
            }
        }
        var envelope: Data? = try padded!.readOnlyData()
        let pending = DispatchSemaphore(value: 0)
        // The consumer (this MainActor) is intentionally not running its drain.
        // Two extra frames must backpressure without decode/publication Tasks.
        DispatchQueue.global().async { [envelope] in
            for _ in 0..<3 { relay.send(envelope!) }
            pending.signal()
        }
        XCTAssertEqual(pending.wait(timeout: .now() + 15), .success)
        XCTAssertEqual(decodes.count, 2)
        XCTAssertEqual(ProductWorkLimits.decoding.active, 1)
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 2)
        XCTAssertEqual(PayloadBudget.snapshot.live[.frames, default: 0], 2 * 3_145_728)
        XCTAssertEqual(PayloadBudget.snapshot.rawLive[.frames, default: 0], 2 * 3_145_728)
        XCTAssertTrue(old.hasBacking)
        let overlap = PayloadBudget.snapshot
        try AllocationObservation.sample("max-envelope-pipeline-old-new-pending")
        for partition in PayloadPartition.allCases {
            XCTAssertLessThanOrEqual(overlap.live[partition, default: 0], partition.limit)
        }
        let origin = try XCTUnwrap(controller.binding)
        let structural = try SessionEvent.encode(origin, "inputResult", ["sequence": .number("1"), "delivered": .bool(false)])
        let full = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            for _ in 0..<16 { relay.send(structural) }
            full.signal()
        }
        XCTAssertEqual(full.wait(timeout: .now() + 2), .success)
        XCTAssertEqual(ProductWorkLimits.structuralQueue.active, 16)
        let terminal = DispatchSemaphore(value: 0)
        DispatchQueue.global().async { relay.send(structural); terminal.signal() }
        XCTAssertEqual(terminal.wait(timeout: .now() + 2), .success)
        XCTAssertFalse(old.hasBacking)
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 0)
        XCTAssertEqual(ProductWorkLimits.decoding.active, 0)
        XCTAssertEqual(ProductWorkLimits.structuralQueue.active, 0)
        XCTAssertEqual(PayloadBudget.snapshot.live[.frames, default: 0], 0)
        // Releasing test producer aliases is separate from production resource
        // revocation. They remain credited until their actual final use.
        envelope = nil; padded = nil
        await tick()
        XCTAssertEqual(controller.error, .budgetExceeded)
        print("T005-PIPELINE-OVERLAP " + PayloadPartition.allCases.map {
            "\($0.rawValue)=\(overlap.live[$0, default: 0])"
        }.joined(separator: " "))
    }

    func testOwnedTextAndExplicitFrameCloneLifetime() throws {
        let initial = PayloadBudget.snapshot
        var text: OwnedText?
        try autoreleasepool {
            let tree = try WireValue.parse(Data(("{\"text\":\"" + String(repeating: "x", count: 4096) + "\"}").utf8))
            text = try OwnedText(tree.object(["text"])["text"]!)
        }
        XCTAssertEqual(text?.utf8Count, 4096)
        XCTAssertGreaterThan(PayloadBudget.snapshot.live[.json, default: 0], initial.live[.json, default: 0])
        text = nil
        XCTAssertEqual(PayloadBudget.snapshot.live, initial.live)
        let pixels = try OwnedFrame.generate(width: 1024, height: 768) { p in p[0] = 91 }
        let clone = try pixels.cloned()
        XCTAssertEqual(clone, pixels)
        XCTAssertNotEqual(pixels.withUnsafePixels { $0.baseAddress }, clone.withUnsafePixels { $0.baseAddress })
        let available = PayloadPartition.frames.limit - PayloadBudget.snapshot.live[.frames, default: 0]
        let pressure = try PayloadBytes(count: available, partition: .frames) { _ in }
        let allocations = PayloadBudget.snapshot.allocations
        XCTAssertThrowsError(try pixels.cloned())
        XCTAssertEqual(PayloadBudget.snapshot.allocations, allocations)
        withExtendedLifetime(pressure) {}
    }

    func testHandshakeDeadlineIsActiveAndBounded() async throws {
        let transport = ResourceHung()
        let controller = ProductController(handshakeNanoseconds: 20_000_000) { _ in transport }
        try controller.save(target()); controller.connect()
        await tick(100_000_000)
        XCTAssertEqual(controller.error, .timeout)
        XCTAssertNil(controller.frame)
        XCTAssertEqual(ProductWorkLimits.sessionWorkers.active, 1, "timeout must not recycle an uncooperative start")
        await transport.gate.open()
        await tick()
        let calls = ResourceCounter()
        let widened = ProductController(handshakeNanoseconds: 30_000_000_001) { _ in _ = calls.increment(); return transport }
        try widened.save(target()); widened.connect()
        XCTAssertEqual(widened.error, .timeout); XCTAssertEqual(calls.count, 0)
        let demo = DemoTransport()
        let positive = ProductController(handshakeNanoseconds: 700_000_000, surfaceVerifier: { _ in demo.surfaceVerifier }) { _ in demo }
        try positive.save(target()); positive.connect(); await tick(850_000_000)
        XCTAssertEqual(positive.state, "connected", "checked surface must disarm handshake timer")
        positive.cancel()
    }

    func testSurfaceRevocationDuringFrameAndInputSuspension() async throws {
        let relay = ResourceRelay(), decodes = ResourceCounter()
        let decoding = DispatchSemaphore(value: 0), resumeDecode = DispatchSemaphore(value: 0)
        let controller = ProductController(surfaceVerifier: { _ in relay.verifier }) { _ in relay }
        controller.decodeFrame = { payload in
            if decodes.increment() == 2 { decoding.signal(); resumeDecode.wait() }
            return try SessionEvent.frame(payload)
        }
        defer { resumeDecode.signal(); controller.cancel() }
        try controller.save(target()); controller.connect()
        let origin = try XCTUnwrap(controller.binding)
        let old = try await currentFrame(controller, expected: origin)
        XCTAssertTrue(old.hasBacking)
        controller.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        controller.key(97, down: true)
        for _ in 0..<100 { if relay.inputEntered.count == 1 { break }; await tick(10_000_000) }
        XCTAssertEqual(relay.inputEntered.count, 1)
        controller.disengage()
        for _ in 0..<100 { if relay.inputEntered.count == 2 { break }; await tick(10_000_000) }
        XCTAssertEqual(relay.inputEntered.count, 2, "origin release must be suspended too")
        controller.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertTrue(controller.canInput)
        let frame = try relay.frame()
        DispatchQueue.global().async { relay.send(frame) }
        XCTAssertEqual(decoding.wait(timeout: .now() + 2), .success)
        XCTAssertEqual(ProductWorkLimits.decoding.active, 1)
        let revoked = DispatchSemaphore(value: 0)
        let invalidation = try SessionEvent.encode(origin, "surfaceInvalidated", ["code": .string("surfaceInvalidated")])
        DispatchQueue.global().async { relay.send(invalidation); revoked.signal() }
        XCTAssertEqual(revoked.wait(timeout: .now() + 2), .success)
        // No MainActor drain has run. This is the actual retained resource,
        // not a nil-label getter or an off-main NSView mutation.
        XCTAssertFalse(old.hasBacking)
        XCTAssertFalse(old.matches(try DemoTransport.pattern()))
        XCTAssertFalse(controller.canInput)
        XCTAssertEqual(relay.releaseCancelled.count, 1, "pending origin release must be cancelled without a MainActor drain")
        XCTAssertEqual(ProductWorkLimits.decoding.active, 1, "suspended work retains its global permit")
        resumeDecode.signal()
        await relay.inputGate.open()
        await tick(150_000_000)
        XCTAssertNil(controller.frame)
        let inputs = await relay.demo.inputs
        XCTAssertTrue(inputs.isEmpty)
        XCTAssertEqual(ProductWorkLimits.decoding.active, 0)
        XCTAssertEqual(ProductWorkLimits.retainedFrames.active, 0)
        controller.connect()
        let replacement = try await currentFrame(controller, expected: XCTUnwrap(controller.binding))
        XCTAssertTrue(replacement.hasBacking); XCTAssertFalse(old.hasBacking)
        // Stale binding cannot invalidate or publish into the replacement.
        let beforeStale = decodes.count
        relay.send(frame)
        XCTAssertEqual(decodes.count, beforeStale, "stale binding reached the actual decoder")
        XCTAssertTrue(replacement.hasBacking)
        let proof = try relay.surface()
        let parsed = try SessionEvent(proof)
        var wrong = parsed.payload; wrong["streamID"] = .string("wrong-stream")
        let wrongStream = try SessionEvent.encode(try XCTUnwrap(controller.binding), "surfaceVerified", wrong)
        let wrongDone = DispatchSemaphore(value: 0)
        DispatchQueue.global().async { relay.send(wrongStream); wrongDone.signal() }
        XCTAssertEqual(wrongDone.wait(timeout: .now() + 2), .success)
        XCTAssertFalse(replacement.hasBacking)
        await tick()
        controller.connect()
        let replayResource = try await currentFrame(controller, expected: XCTUnwrap(controller.binding))
        let replay = try relay.surface()
        let replayDone = DispatchSemaphore(value: 0)
        DispatchQueue.global().async { relay.send(replay); replayDone.signal() }
        XCTAssertEqual(replayDone.wait(timeout: .now() + 2), .success)
        XCTAssertFalse(replayResource.hasBacking)
        await tick()
        controller.connect()
        let editResource = try await currentFrame(controller, expected: XCTUnwrap(controller.binding))
        try controller.save(try XCTUnwrap(controller.selected))
        XCTAssertFalse(editResource.hasBacking)
        controller.cancel()
    }
}
