import Foundation

public struct WorkSnapshot: Sendable {
    public let capacity: Int, active: Int, highWater: Int
}
final class WorkPool: @unchecked Sendable {
    private let lock = NSLock()
    private let capacity: Int
    private var active = 0, highWater = 0
    init(_ capacity: Int) { self.capacity = capacity }
    func acquire() -> WorkPermit? {
        lock.lock(); defer { lock.unlock() }
        guard active < capacity else { return nil }
        active += 1; highWater = max(highWater, active)
        return WorkPermit(pool: self)
    }
    fileprivate func release() {
        lock.lock(); active -= 1; precondition(active >= 0); lock.unlock()
    }
    var snapshot: WorkSnapshot {
        lock.lock(); defer { lock.unlock() }
        return WorkSnapshot(capacity: capacity, active: active, highWater: highWater)
    }
}
final class WorkPermit: @unchecked Sendable {
    private let lock = NSLock()
    private var pool: WorkPool?
    fileprivate init(pool: WorkPool) { self.pool = pool }
    func release() {
        lock.lock(); let p = pool; pool = nil; lock.unlock()
        p?.release()
    }
    deinit { release() }
}
// Process-wide, not per-controller/provider. A noncooperating worker retains
// its slot until ACTUAL completion, even after the caller has timed out.
public enum ProductWorkLimits {
    static let decodePublication = WorkPool(1)
    static let frameResources = WorkPool(2)
    static let structuralEvents = WorkPool(16)
    public static var decoding: WorkSnapshot { decodePublication.snapshot }
    public static var retainedFrames: WorkSnapshot { frameResources.snapshot }
    public static var structuralQueue: WorkSnapshot { structuralEvents.snapshot }
    static let starts = WorkPool(4)
    static let retirements = WorkPool(4)
    static let inputs = WorkPool(64)
    static let credentialEntries = WorkPool(1)
    static let credentialCalls = WorkPool(1)
    public static var sessionWorkers: WorkSnapshot { starts.snapshot }
    public static var retirementWorkers: WorkSnapshot { retirements.snapshot }
    public static var inputWorkers: WorkSnapshot { inputs.snapshot }
    public static var credentialWorkers: WorkSnapshot { credentialEntries.snapshot }
    public static var credentialCallers: WorkSnapshot { credentialCalls.snapshot }
}

private final class DeadlineCell<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Value, Error>?
    private var earlyResult: Result<Value, Error>?
    private var finished = false
    private var worker: Task<Void, Never>?
    private var timer: DispatchSourceTimer?
    func install(_ continuation: CheckedContinuation<Value, Error>) -> Bool {
        lock.lock()
        if finished {
            let result = earlyResult!; earlyResult = nil; lock.unlock()
            continuation.resume(with: result); return false
        }
        self.continuation = continuation; lock.unlock(); return true
    }
    func attach(_ worker: Task<Void, Never>, deadline: UInt64) {
        lock.lock()
        if finished { lock.unlock(); worker.cancel(); return }
        self.worker = worker; lock.unlock()
        // Dispatch's monotonic timer does not depend on the suspended entry's
        // cooperative executor. No wall-clock or environment approval hook.
        let source = DispatchSource.makeTimerSource(queue: .global(qos: .userInitiated))
        source.schedule(deadline: DispatchTime(uptimeNanoseconds: deadline), leeway: .nanoseconds(0))
        source.setEventHandler { [weak self] in self?.resolve(.failure(ProductError.timeout)) }
        source.resume()
        lock.lock()
        if finished { lock.unlock(); source.cancel(); return }
        timer = source; lock.unlock()
    }
    func resolve(_ result: Result<Value, Error>) {
        lock.lock()
        guard !finished else { lock.unlock(); return }
        finished = true
        let c = continuation; continuation = nil
        if c == nil { earlyResult = result }
        let task = worker, source = timer
        worker = nil; timer = nil; lock.unlock()
        source?.setEventHandler {}; source?.cancel(); task?.cancel()
        // No continuation/consumer/request/credential scope is retained by the
        // stalled producer after this resume. Its only remaining resources are
        // the bounded entry closure, this empty cell and its occupied permit.
        c?.resume(with: result)
    }
}

enum BoundedAwait {
    static func entry<Value: Sendable>(nanoseconds: UInt64, operation: @escaping @Sendable () async throws -> Value) async throws -> Value {
        guard nanoseconds > 0, nanoseconds <= 60_000_000_000 else { throw ProductError.credentialUnavailable }
        guard let permit = ProductWorkLimits.credentialEntries.acquire() else { throw ProductError.budgetExceeded }
        let (deadline, overflow) = DispatchTime.now().uptimeNanoseconds.addingReportingOverflow(nanoseconds)
        guard !overflow else { permit.release(); throw ProductError.timeout }
        let cell = DeadlineCell<Value>()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                guard cell.install(continuation) else { permit.release(); return }
                let worker = Task.detached {
                    defer { permit.release() }
                    do {
                        try Task.checkCancellation()
                        let value = try await operation()
                        try Task.checkCancellation()
                        cell.resolve(.success(value))
                    } catch {
                        cell.resolve(.failure((error as? ProductError) ?? (error is CancellationError ? ProductError.cancelled : ProductError.credentialUnavailable)))
                    }
                }
                cell.attach(worker, deadline: deadline)
            }
        } onCancel: {
            cell.resolve(.failure(ProductError.cancelled))
        }
    }
}
