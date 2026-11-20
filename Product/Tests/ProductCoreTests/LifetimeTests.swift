import Foundation
import XCTest
@testable import ProductCore
import ProductDemo

private final class LifetimeCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0
    func add() { lock.lock(); value += 1; lock.unlock() }
    var count: Int { lock.lock(); defer { lock.unlock() }; return value }
}
// Deliberately ignores Task cancellation. Opening is test cleanup, not the
// production mechanism relied upon to time out or return cancellation.
private final class Suspension: @unchecked Sendable {
    private let lock = NSLock()
    private var opened = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    func wait() async {
        await withCheckedContinuation { continuation in
            lock.lock()
            if opened { lock.unlock(); continuation.resume(); return }
            waiters.append(continuation); lock.unlock()
        }
    }
    func open() {
        lock.lock(); opened = true; let continuations = waiters; waiters = []; lock.unlock()
        for c in continuations { c.resume() }
    }
}
private actor HungTransport: ProductInputAuthorityTransport {
    nonisolated let startGate = Suspension(), cancelGate = Suspension()
    nonisolated let starts = LifetimeCounter(), cancels = LifetimeCounter()
    nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {}
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        _ = try SessionRequest(request); starts.add(); await startGate.wait()
    }
    func submit(input: Data) async throws { throw ProductError.staleAuthority }
    func cancel(binding: Data) async {
        guard (try? Binding(WireValue.parse(binding))) != nil else { return }
        cancels.add(); await cancelGate.wait()
    }
}
private final class ConsumerProbe: @unchecked Sendable {
    let touched: LifetimeCounter
    init(_ touched: LifetimeCounter) { self.touched = touched }
    func touch() { touched.add() }
}
private actor SuspendedInputTransport: ProductInputAuthorityTransport {
    nonisolated let demo = DemoTransport(), lease = InputLease()
    nonisolated let gate = Suspension(), entered = LifetimeCounter()
    nonisolated var surfaceVerifier: any ProductSurfaceVerifier { demo.surfaceVerifier }
    nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {
        lease.set(binding: binding, epoch: epoch, enabled: enabled)
        demo.setInputAuthority(binding: binding, epoch: epoch, enabled: enabled)
    }
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        try await demo.start(request: request, emit: emit)
    }
    func submit(input: Data) async throws {
        let i = try SessionInput(input)
        let ticket = i.kind == "releaseAll" ? nil : try lease.capture(i.binding)
        entered.add(); await gate.wait()
        try Task.checkCancellation()
        if let ticket { try lease.check(ticket) }
        try await demo.submit(input: input)
    }
    func cancel(binding: Data) async { lease.revoke(); await demo.cancel(binding: binding) }
}
extension ProductTests {
    private func lifetimeWait(_ condition: () -> Bool) async {
        for _ in 0..<200 {
            if condition() { return }
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
    }
    func testControllerDestructionKeepsBoundedRetirement() async throws {
        await lifetimeWait { ProductWorkLimits.sessionWorkers.active == 0 && ProductWorkLimits.retirementWorkers.active == 0 }
        let t = HungTransport()
        defer { t.startGate.open(); t.cancelGate.open() }
        var c: ProductController? = ProductController { _ in t }
        weak var weakController = c
        try c?.save(target()); c?.connect()
        await lifetimeWait { t.starts.count == 1 }
        c = nil
        XCTAssertNil(weakController)
        await lifetimeWait { t.cancels.count == 1 }
        XCTAssertEqual(t.cancels.count, 1, "destruction must use its reserved cancel slot")
        XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, 1)
        XCTAssertEqual(ProductWorkLimits.sessionWorkers.active, 1)
        t.startGate.open(); t.cancelGate.open()
        await lifetimeWait { ProductWorkLimits.sessionWorkers.active == 0 && ProductWorkLimits.retirementWorkers.active == 0 }
        XCTAssertEqual(ProductWorkLimits.sessionWorkers.active, 0)
        XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, 0)
    }
    func testGloballyBoundedInputQueue() async throws {
        await lifetimeWait { ProductWorkLimits.inputWorkers.active == 0 && ProductWorkLimits.retirementWorkers.active == 0 }
        let transport = SuspendedInputTransport()
        let first = ProductController(surfaceVerifier: { _ in transport.surfaceVerifier }) { _ in transport }
        let otherTransport = DemoTransport()
        let other = ProductController(surfaceVerifier: { _ in otherTransport.surfaceVerifier }) { _ in otherTransport }
        addTeardownBlock { @MainActor in
            // Also runs after a failed prerequisite or thrown setup error.
            // Revoke before releasing noncooperating submits; await actual
            // completion rather than leaving async retirement to the next test.
            first.cancel(); other.cancel(); transport.gate.open()
            await self.lifetimeWait {
                ProductWorkLimits.inputWorkers.active == 0 &&
                ProductWorkLimits.sessionWorkers.active == 0 &&
                ProductWorkLimits.retirementWorkers.active == 0
            }
            XCTAssertEqual(ProductWorkLimits.inputWorkers.active, 0)
            XCTAssertEqual(ProductWorkLimits.sessionWorkers.active, 0)
            XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, 0)
            XCTAssertEqual(first.retiredCount, first.transportStarts)
            XCTAssertEqual(other.retiredCount, other.transportStarts)
            let staleWrites = await transport.demo.inputs
            XCTAssertTrue(staleWrites.isEmpty)
            print("T005-INPUT-CLEANUP inputs=\(ProductWorkLimits.inputWorkers.active) starts=\(ProductWorkLimits.sessionWorkers.active) retirements=\(ProductWorkLimits.retirementWorkers.active) firstRetired=\(first.retiredCount) otherRetired=\(other.retiredCount) staleWrites=\(staleWrites.count)")
        }
        try first.save(target()); first.connect(); await tick(650_000_000)
        first.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertTrue(first.canInput)
        for _ in 0..<64 { first.key(97, down: true) }
        await lifetimeWait { transport.entered.count == 64 }
        XCTAssertEqual(transport.entered.count, 64)
        XCTAssertEqual(ProductWorkLimits.inputWorkers.capacity, 64)
        XCTAssertEqual(ProductWorkLimits.inputWorkers.active, 64)
        // These assertions remain failures, not skips. Do not continue into a
        // same-surface release when the single-site mutant breaks the global
        // bound assumed by the independent retained-registration safeguard.
        guard transport.entered.count == 64, ProductWorkLimits.inputWorkers.capacity == 64,
              ProductWorkLimits.inputWorkers.active == 64 else { return }
        first.disengage()
        XCTAssertTrue(first.pressed.isEmpty)
        XCTAssertEqual(first.releaseStatus, "undelivered", "full queue cannot promise an origin release")
        // A second live, surface-verified controller must share the same bound;
        // cancellation of suspended work is not permission to recycle credits.
        try other.save(target()); other.connect(); await tick(650_000_000)
        other.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertTrue(other.canInput); other.key(98, down: true); await tick()
        let written = await otherTransport.inputs
        XCTAssertTrue(written.isEmpty)
        XCTAssertEqual(other.releaseStatus, "undelivered")
        XCTAssertEqual(ProductWorkLimits.inputWorkers.active, 64)
        XCTAssertLessThanOrEqual(ProductWorkLimits.inputWorkers.highWater, 64)
        first.cancel(); other.cancel()
        XCTAssertEqual(ProductWorkLimits.inputWorkers.active, 64)
        transport.gate.open()
        await lifetimeWait { ProductWorkLimits.inputWorkers.active == 0 }
        XCTAssertEqual(ProductWorkLimits.inputWorkers.active, 0)
        let staleWrites = await transport.demo.inputs
        XCTAssertTrue(staleWrites.isEmpty)
    }
    func testBoundedStalledRetirement() async throws {
        await lifetimeWait { ProductWorkLimits.sessionWorkers.active == 0 && ProductWorkLimits.retirementWorkers.active == 0 }
        let cap = ProductWorkLimits.retirementWorkers.capacity
        XCTAssertEqual(cap, ProductWorkLimits.sessionWorkers.capacity)
        var controllers: [ProductController] = [], transports: [HungTransport] = []
        defer { for t in transports { t.startGate.open(); t.cancelGate.open() } }
        for _ in 0..<cap {
            let t = HungTransport(), c = ProductController { _ in t }
            transports.append(t); controllers.append(c)
            try c.save(target()); c.connect()
            await lifetimeWait { t.starts.count == 1 }
            XCTAssertEqual(t.starts.count, 1)
            c.cancel()
        }
        await lifetimeWait { transports.allSatisfy { $0.cancels.count == 1 } }
        XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, cap)
        XCTAssertEqual(ProductWorkLimits.sessionWorkers.active, cap)
        let factoryCalls = LifetimeCounter(), extraTransport = HungTransport()
        defer { extraTransport.startGate.open(); extraTransport.cancelGate.open() }
        let extra = ProductController { _ in factoryCalls.add(); return extraTransport }
        try extra.save(target())
        for _ in 0..<32 { extra.connect() }
        XCTAssertEqual(extra.error, .budgetExceeded)
        XCTAssertEqual(factoryCalls.count, 0); XCTAssertEqual(extra.transportStarts, 0)
        XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, cap)
        XCTAssertLessThanOrEqual(ProductWorkLimits.retirementWorkers.highWater, cap)
        // Even once cancels complete, noncooperating start calls retain their
        // independent actual-completion credits. Failed admission leaks none.
        for t in transports { t.cancelGate.open() }
        await lifetimeWait { ProductWorkLimits.retirementWorkers.active == 0 }
        extra.connect()
        XCTAssertEqual(extra.error, .budgetExceeded); XCTAssertEqual(factoryCalls.count, 0)
        XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, 0)
        for t in transports { t.startGate.open() }
        await lifetimeWait { ProductWorkLimits.sessionWorkers.active == 0 }
        XCTAssertEqual(ProductWorkLimits.sessionWorkers.active, 0)
        XCTAssertEqual(ProductWorkLimits.retirementWorkers.active, 0)
        _ = controllers
    }
    func testCredentialEntryActiveTimeout() async throws {
        await lifetimeWait { ProductWorkLimits.credentialWorkers.active == 0 }
        let scope = CredentialScope(), gate = Suspension(), entered = LifetimeCounter(), consumed = LifetimeCounter()
        defer { gate.open() }
        let request = try credentialRequest(Binding(targetID: UUID(), targetRevision: 1, generation: 1))
        try scope.authorize(request: request)
        let provider = ScopedCredentialProvider(scope: scope, timeoutNanoseconds: 20_000_000) {
            entered.add(); await gate.wait()
            return CredentialEntry(principal: Array("offline-principal".utf8), password: Array("never-account-secret".utf8))
        }
        let completed = LifetimeCounter()
        let job = Task {
            defer { completed.add() }
            do { try await provider.withCredential(request: request) { _, _ in consumed.add() }; return "accepted" }
            catch { return (error as? ProductError)?.rawValue ?? "other" }
        }
        await lifetimeWait { completed.count == 1 }
        XCTAssertEqual(completed.count, 1, "noncooperating entry must not hold its caller")
        XCTAssertEqual(ProductWorkLimits.credentialCallers.active, 0)
        XCTAssertEqual(ProductWorkLimits.credentialWorkers.active, 1, "slot belongs to actual producer, not timed-out caller")
        XCTAssertEqual(entered.count, 1); XCTAssertEqual(consumed.count, 0)
        do {
            try await provider.withCredential(request: request) { _, _ in consumed.add() }
            XCTFail("expired request retained credential authority")
        } catch { XCTAssertEqual(error as? ProductError, .staleAuthority) }
        // Reapproval of a request does not bypass the single process-wide
        // noncooperating producer slot or spawn another abandoned Task.
        for _ in 0..<32 {
            try scope.authorize(request: request)
            do {
                try await provider.withCredential(request: request) { _, _ in consumed.add() }
                XCTFail("stalled global entry budget bypassed")
            } catch { XCTAssertEqual(error as? ProductError, .budgetExceeded) }
        }
        XCTAssertEqual(entered.count, 1); XCTAssertEqual(ProductWorkLimits.credentialWorkers.highWater, 1)
        // Make a missing-timer mutation fail assertions without hanging XCTest.
        job.cancel(); gate.open()
        let outcome = await job.value
        XCTAssertEqual(outcome, "timeout"); XCTAssertEqual(consumed.count, 0)
        await lifetimeWait { ProductWorkLimits.credentialWorkers.active == 0 }
        XCTAssertEqual(ProductWorkLimits.credentialWorkers.active, 0)
        try scope.authorize(request: request)
        let positive = ScopedCredentialProvider(scope: scope) {
            CredentialEntry(principal: Array("offline-principal".utf8), password: Array("never-account-secret".utf8))
        }
        try await positive.withCredential(request: request) { _, _ in consumed.add() }
        XCTAssertEqual(consumed.count, 1)
        let tooLong = ScopedCredentialProvider(scope: scope, timeoutNanoseconds: 60_000_000_001) {
            entered.add(); return CredentialEntry(principal: [65], password: [66])
        }
        do { try await tooLong.withCredential(request: request) { _, _ in consumed.add() }; XCTFail("deadline cap widened") }
        catch { XCTAssertEqual(error as? ProductError, .credentialUnavailable) }
        XCTAssertEqual(entered.count, 1)
    }
    func testCredentialBorrowerAdmissionIsGlobal() async throws {
        await lifetimeWait { ProductWorkLimits.credentialCallers.active == 0 && ProductWorkLimits.credentialWorkers.active == 0 }
        let scope = CredentialScope(), gate = DispatchSemaphore(value: 0)
        let entryCount = LifetimeCounter(), borrowEntered = LifetimeCounter(), secondDone = LifetimeCounter()
        let request = try credentialRequest(Binding(targetID: UUID(), targetRevision: 1, generation: 1))
        try scope.authorize(request: request)
        let provider = ScopedCredentialProvider(scope: scope) {
            entryCount.add(); return CredentialEntry(principal: [65], password: [66])
        }
        let first = Task.detached {
            do {
                try await provider.withCredential(request: request) { _, _ in
                    borrowEntered.add(); gate.wait()
                }
                return "consumed"
            } catch { return (error as? ProductError)?.rawValue ?? "other" }
        }
        await lifetimeWait { borrowEntered.count == 1 }
        XCTAssertEqual(borrowEntered.count, 1)
        XCTAssertEqual(ProductWorkLimits.credentialCallers.active, 1)
        let second = Task.detached {
            defer { secondDone.add() }
            do { try await provider.withCredential(request: request) { _, _ in }; return "accepted" }
            catch { return (error as? ProductError)?.rawValue ?? "other" }
        }
        await lifetimeWait { secondDone.count == 1 }
        XCTAssertEqual(secondDone.count, 1, "borrower admission must precede the locked scope")
        XCTAssertEqual(entryCount.count, 1)
        XCTAssertEqual(ProductWorkLimits.credentialCallers.capacity, 1)
        // A missing-bound control must fail assertions, not hang on the locked
        // synchronous consumer. Releasing this fixture is cleanup, not timeout.
        gate.signal()
        let firstResult = await first.value, secondResult = await second.value
        XCTAssertEqual(firstResult, "consumed")
        XCTAssertEqual(secondResult, "budgetExceeded")
        await lifetimeWait { ProductWorkLimits.credentialCallers.active == 0 && ProductWorkLimits.credentialWorkers.active == 0 }
        XCTAssertEqual(ProductWorkLimits.credentialCallers.active, 0)
    }
    func testCredentialEntryCancellationNoncooperative() async throws {
        await lifetimeWait { ProductWorkLimits.credentialWorkers.active == 0 }
        let scope = CredentialScope(), gate = Suspension(), entered = LifetimeCounter(), consumed = LifetimeCounter()
        defer { gate.open() }
        let request = try credentialRequest(Binding(targetID: UUID(), targetRevision: 1, generation: 1))
        try scope.authorize(request: request)
        let provider = ScopedCredentialProvider(scope: scope) {
            entered.add(); await gate.wait()
            return CredentialEntry(principal: [65], password: [66])
        }
        var probe: ConsumerProbe? = ConsumerProbe(consumed)
        weak var weakProbe = probe
        let completed = LifetimeCounter()
        var job: Task<String, Never>? = Task { [probe] in
            defer { completed.add() }
            do {
                try await provider.withCredential(request: request) { [probe] _, _ in probe?.touch() }
                return "accepted"
            } catch { return (error as? ProductError)?.rawValue ?? "other" }
        }
        probe = nil
        await lifetimeWait { entered.count == 1 }
        job?.cancel()
        await lifetimeWait { completed.count == 1 }
        XCTAssertEqual(completed.count, 1, "cancellation must not await uncooperative entry")
        if completed.count == 0 { gate.open() } // failing control must not hang XCTest
        let outcome = await job?.value; job = nil
        XCTAssertEqual(outcome, "cancelled")
        XCTAssertEqual(ProductWorkLimits.credentialCallers.active, 0)
        XCTAssertNil(weakProbe, "abandoned producer retained consumer/serialization closure")
        XCTAssertEqual(ProductWorkLimits.credentialWorkers.active, 1)
        do { try await provider.withCredential(request: request) { _, _ in consumed.add() }; XCTFail("cancelled request retained authority") }
        catch { XCTAssertEqual(error as? ProductError, .staleAuthority) }
        gate.open()
        await lifetimeWait { ProductWorkLimits.credentialWorkers.active == 0 }
        XCTAssertEqual(ProductWorkLimits.credentialWorkers.active, 0)
        XCTAssertEqual(consumed.count, 0)
    }
}
