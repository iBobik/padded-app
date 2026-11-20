import Foundation
import XCTest
@testable import ProductCore
import ProductDemo

private actor Adversary: ProductInputAuthorityTransport {
    nonisolated let lease = InputLease()
    var request: SessionRequest?
    var emit: (@Sendable (Data) -> Void)?
    var starts = 0
    nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {
        lease.set(binding: binding, epoch: epoch, enabled: enabled)
    }
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        self.request = try SessionRequest(request); self.emit = emit; starts += 1
    }
    func submit(input: Data) async throws {
        let i = try SessionInput(input)
        let ticket = try lease.capture(i.binding)
        await Task.yield()
        try Task.checkCancellation()
        try lease.check(ticket)
    }
    func cancel(binding: Data) async { lease.revoke(); request = nil }
    func send(_ b: Binding, _ kind: String, _ payload: [String: WireValue] = [:]) throws {
        emit?(try SessionEvent.encode(b, kind, payload))
    }
    func ready(_ b: Binding) throws {
        try send(b, "peerVerified", ["peerDigest": .string("offline"), "channelID": .string("offline-channel")])
        try send(b, "connected", ["width": .number("320"), "height": .number("180"), "profileDigest": .string(DemoTransport.digest), "connectionID": .string("offline-connection")])
    }
    func forgedSurface(_ b: Binding) throws {
        guard let request else { throw ProductError.cancelled }
        try send(b, "surfaceVerified", [
            "accountIdentity": .string("not-proof"), "guiSessionID": .string("not-proof"), "displayID": .string("not-proof"), "streamID": .string("not-proof"),
            "channelID": .string("offline-channel"), "connectionID": .string("offline-connection"),
            "profileDigest": .string(DemoTransport.digest), "challenge": .string(request.challenge), "proofReference": .string("not-proof")
        ])
    }
    func raw(_ data: Data) { emit?(data) }
}
private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var n = 0
    func add() { lock.lock(); n += 1; lock.unlock() }
    var count: Int { lock.lock(); defer { lock.unlock() }; return n }
}
@MainActor final class ProductTests: XCTestCase {
    func target(_ host: String = "demo") -> Target {
        Target(label: "Same label", host: host, profileID: "demo-bgra-v1", profileDigest: DemoTransport.digest)
    }
    func tick(_ n: UInt64 = 50_000_000) async { try? await Task.sleep(nanoseconds: n) }
    private func setup() async throws -> (ProductController, Adversary, Binding) {
        let t = Adversary(), c = ProductController { _ in t }
        try c.save(target()); c.connect(); await tick()
        return (c, t, try XCTUnwrap(c.binding))
    }
    func testTargetValidationNoStarts() throws {
        let c = ProductController { _ in Adversary() }
        for (field, value) in [("host", ""), ("host", "a..b"), ("host", "user@host"), ("host", "999.1.1.1"), ("host", "[broken]"), ("port", "0"), ("port", "65536"), ("port", "01"), ("profile", ""), ("digest", "A")] {
            var t = target()
            switch field {
            case "host": t.host = value
            case "port": t.port = value
            case "profile": t.profileID = value
            default: t.profileDigest = value
            }
            XCTAssertThrowsError(try c.save(t))
        }
        XCTAssertEqual(c.transportStarts, 0); XCTAssertTrue(c.targets.isEmpty)
    }
    func testEqualLabelsDistinctIdentityAndRevision() throws {
        let c = ProductController { _ in Adversary() }, a = target(), b = target()
        try c.save(a); try c.save(b)
        XCTAssertEqual(c.targets.count, 2); XCTAssertNotEqual(a.id, b.id)
        c.select(a.id); try c.save(a)
        XCTAssertEqual(c.selected?.revision, 2); XCTAssertEqual(c.targets[1].revision, 1)
        XCTAssertThrowsError(try c.save(a))
    }
    func testStrictWireNegatives() throws {
        for s in ["{\"x\":1,\"x\":2}", "{\"x\":1,\"\\u0078\":2}", "{\"x\":01}", "{\"x\":1.0}", "{\"x\":-1}", "{\"x\":null}", "{\"x\":1}junk", "{\"x\":true,}"] {
            XCTAssertThrowsError(try WireValue.parse(Data(s.utf8)))
        }
        XCTAssertThrowsError(try WireValue.parse(Data([0xff])))
        XCTAssertThrowsError(try WireValue.parse(Data(repeating: 32, count: 6_000_001)))
    }
    func testV2ExactShapesAndFreshChallenge() throws {
        let t = target(), b = Binding(targetID: t.id, targetRevision: 1, generation: 1)
        let d = try t.request(b), r = try SessionRequest(d), r2 = try SessionRequest(t.request(b))
        XCTAssertNotEqual(r.challenge, r2.challenge); XCTAssertTrue(isDigest(r.challenge))
        guard case .object(var o) = try WireValue.parse(d) else { return XCTFail("object") }
        o["schemaVersion"] = .number("1"); XCTAssertThrowsError(try SessionRequest(WireValue.object(o).data()))
        o["schemaVersion"] = .number("2"); o["surfaceReference"] = nil
        XCTAssertThrowsError(try SessionRequest(WireValue.object(o).data()))
        XCTAssertThrowsError(try SessionEvent.encode(b, "peerVerified", ["peerDigest": .string("old-v1")]))
        XCTAssertThrowsError(try SessionEvent.encode(b, "failed", ["code": .string("remote secret error")]))
        XCTAssertThrowsError(try SessionInput.encode(b, sequence: 0, kind: "releaseAll", payload: [:]))
        XCTAssertThrowsError(try SessionInput.encode(b, sequence: 1, kind: "key", payload: ["keysym": .number("4294967296"), "down": .bool(true)]))
    }
    func testOwnedBufferAfterProducerMutation() throws {
        let p = UnsafeMutableRawPointer.allocate(byteCount: 4, alignment: 4)
        defer { p.deallocate() }
        p.storeBytes(of: UInt32(0xff123456), as: UInt32.self)
        let borrowed = Data(bytesNoCopy: p, count: 4, deallocator: .none)
        let owned = try OwnedFrame(width: 1, height: 1, stride: 4, bgra: borrowed)
        p.storeBytes(of: UInt32(0), as: UInt32.self)
        XCTAssertEqual(owned.withUnsafePixels { Array($0) }, [0x56, 0x34, 0x12, 0xff])
        XCTAssertThrowsError(try OwnedFrame(width: 1025, height: 1, stride: 4100, bgra: Data(count: 4100)))
        XCTAssertThrowsError(try SessionEvent.encode(Binding(targetID: UUID(), targetRevision: 1, generation: 1), "frame", ["width": .number("1025"), "height": .number("1"), "stride": .number("4100"), "bgraBase64": .string("")]))
    }
    func testDuplicateConnectSingleWorker() async throws {
        let (c, t, b) = try await setup()
        for _ in 0..<30 { c.connect() }
        await tick()
        let starts = await t.starts
        XCTAssertEqual(starts, 1); XCTAssertEqual(c.binding, b); c.cancel()
    }
    func testPeerConnectedWithoutSurfaceHasNoPixelsOrInput() async throws {
        let (c, t, b) = try await setup()
        try await t.ready(b); await tick()
        XCTAssertEqual(c.state, "awaitingSurface"); XCTAssertNil(c.frame)
        c.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertFalse(c.canInput)
        c.key(97, down: true); XCTAssertTrue(c.pressed.isEmpty)
        c.cancel()
    }
    func testMatchingReferencesCannotForgeSurface() async throws {
        let (c, t, b) = try await setup()
        try await t.ready(b); try await t.forgedSurface(b); await tick()
        XCTAssertEqual(c.error, .surfaceRejected); XCTAssertNil(c.frame); XCTAssertFalse(c.canInput)
    }
    func testCancelEditSwitchCloseReconnectLateEvents() async throws {
        for action in ["cancel", "edit", "switch", "close", "reconnect"] {
            let (c, t, b) = try await setup()
            switch action {
            case "edit": var v = try XCTUnwrap(c.selected); v.host = "edited"; try c.save(v)
            case "switch": let v = target("different"); try c.save(v); c.select(v.id)
            case "close": c.close()
            case "reconnect": c.reconnect()
            default: c.cancel()
            }
            await tick()
            try await t.ready(b)
            try await t.send(b, "credentialRequest", ["requestID": .string(UUID().uuidString), "principalAlias": .string("offline")])
            try await t.send(b, "inputResult", ["sequence": .number("1"), "delivered": .bool(true)])
            try await t.send(b, "failed", ["code": .string("transportFailed")])
            await tick()
            XCTAssertNil(c.frame); XCTAssertNotEqual(c.binding, b)
            if action == "reconnect" { XCTAssertEqual(c.state, "connecting") }
            c.cancel()
        }
    }
    func testLeaseRecheckAfterSuspensionAndEpochRollback() async throws {
        let lease = InputLease(), b = Binding(targetID: UUID(), targetRevision: 1, generation: 1)
        let data = try b.wire.data()
        lease.set(binding: data, epoch: 1, enabled: true)
        let ticket = try lease.capture(b)
        await Task.yield()
        lease.set(binding: data, epoch: 2, enabled: false)
        XCTAssertThrowsError(try lease.check(ticket))
        lease.set(binding: data, epoch: 1, enabled: true)
        XCTAssertThrowsError(try lease.capture(b))
        lease.set(binding: data, epoch: 3, enabled: true)
        _ = try lease.capture(b)
        let other = Binding(targetID: b.targetID, targetRevision: 1, generation: 1)
        XCTAssertThrowsError(try lease.capture(other))
    }
    func testDemoSurfaceFrameRevocationAndOriginRelease() async throws {
        let t = DemoTransport()
        let c = ProductController(surfaceVerifier: { mode in mode == .demo ? t.surfaceVerifier : RefusingSurfaceVerifier() }) { _ in t }
        try c.save(target()); c.connect(); await tick(650_000_000)
        let b = try XCTUnwrap(c.binding)
        XCTAssertEqual(c.state, "connected"); XCTAssertTrue(c.frame?.matches(try DemoTransport.pattern()) == true)
        c.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertTrue(c.canInput); c.key(97, down: true); await tick()
        c.focus(app: true, key: false, viewport: false, settled: true, editor: false); await tick()
        let inputs = await t.inputs
        XCTAssertEqual(inputs.map(\.kind), ["key", "releaseAll"])
        XCTAssertTrue(inputs.allSatisfy { $0.binding == b })
        XCTAssertTrue(c.pressed.isEmpty); XCTAssertFalse(c.canInput)
        c.cancel(); XCTAssertNil(c.frame)
        do { try await t.submit(input: SessionInput.encode(b, sequence: 10, kind: "releaseAll", payload: [:])); XCTFail("retired origin accepted") } catch {}
    }
    func testDemoProofCannotCrossComposition() async throws {
        let t = DemoTransport(), other = DemoTransport()
        let c = ProductController(surfaceVerifier: { _ in other.surfaceVerifier }) { _ in t }
        try c.save(target()); c.connect(); await tick(650_000_000)
        XCTAssertEqual(c.error, .surfaceRejected); XCTAssertNil(c.frame); XCTAssertFalse(c.canInput)
    }
    func testActualWorkerCancellation() async throws {
        let t = DemoTransport(), c = ProductController { _ in t }
        try c.save(target()); c.connect(); await tick(30_000_000); c.cancel(); await tick(100_000_000)
        let completed = await t.completedWorkers
        XCTAssertEqual(completed, 1); XCTAssertEqual(c.retiredCount, 1); XCTAssertNil(c.frame)
    }
    func testErrorThenReconnectRenewsInputLease() async throws {
        let t = DemoTransport()
        let c = ProductController(surfaceVerifier: { _ in t.surfaceVerifier }) { _ in t }
        try c.save(target("demo-error")); c.connect(); await tick(650_000_000)
        XCTAssertEqual(c.error, .transportFailed)
        let failedEpoch = c.inputEpoch
        var replacement = try XCTUnwrap(c.selected); replacement.host = "demo"
        try c.save(replacement); c.connect(); await tick(650_000_000)
        XCTAssertEqual(c.state, "connected"); XCTAssertNotNil(c.frame)
        c.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertTrue(c.canInput); XCTAssertGreaterThan(c.inputEpoch, failedEpoch)
        c.key(97, down: true); await tick()
        let inputs = await t.inputs
        XCTAssertEqual(inputs.count, 1); XCTAssertEqual(inputs.first?.kind, "key")
        XCTAssertEqual(inputs.first?.binding, c.binding)
        c.cancel()
    }
    func credentialRequest(_ b: Binding) throws -> Data {
        try WireValue.object(["schemaVersion": .number("2"), "binding": b.wire, "requestID": .string(UUID().uuidString), "principalAlias": .string("offline"), "peerDigest": .string("offline"), "channelID": .string("offline-channel"), "profileDigest": .string(DemoTransport.digest), "closureReference": .string("offline-non-account-secret-test"), "approvalReference": .string("offline-non-account-secret-test")]).data()
    }
    func testCredentialPrincipalPasswordValidationAndLateRecheck() async throws {
        let b = Binding(targetID: UUID(), targetRevision: 1, generation: 1), scope = CredentialScope(), consumed = Counter()
        let request = try credentialRequest(b)
        try scope.authorize(request: request)
        let p = ScopedCredentialProvider(scope: scope) {
            try await Task.sleep(nanoseconds: 80_000_000)
            return CredentialEntry(principal: Array("offline-principal".utf8), password: Array("non-account-sentinel".utf8))
        }
        let job = Task { try await p.withCredential(request: request) { _, _ in consumed.add() } }
        await tick(20_000_000); scope.retire()
        do { try await job.value; XCTFail("late credential consumed") } catch {}
        XCTAssertEqual(consumed.count, 0)
        try scope.authorize(request: request)
        try await p.withCredential(request: request) { principal, password in
            if principal.count == 17 && password.count == 20 { consumed.add() }
        }
        XCTAssertEqual(consumed.count, 1)
        for (principal, password) in [([], [65]), ([65], []), ([0], [65]), ([65], [0]), ([0xff], [65]), ([65], [0xff]), (Array(repeating: UInt8(65), count: 257), [65]), ([65], Array(repeating: UInt8(65), count: 1025))] {
            try scope.authorize(request: request)
            let invalid = ScopedCredentialProvider(scope: scope) { CredentialEntry(principal: principal, password: password) }
            do { try await invalid.withCredential(request: request) { _, _ in consumed.add() }; XCTFail("invalid byte slot accepted") }
            catch { XCTAssertEqual(error as? ProductError, .credentialUnavailable) }
        }
        try scope.authorize(request: request)
        let narrow = ScopedCredentialProvider(scope: scope, principalLimit: 2, passwordLimit: 2) { CredentialEntry(principal: [65, 66, 67], password: [68]) }
        do { try await narrow.withCredential(request: request) { _, _ in consumed.add() }; XCTFail("profile limit ignored") }
        catch { XCTAssertEqual(error as? ProductError, .credentialUnavailable) }
        do { try await RefusingCredentialProvider().withCredential(request: request) { _, _ in consumed.add() }; XCTFail("normal provider accepted") } catch {}
        XCTAssertEqual(consumed.count, 1)
    }
}
