import Foundation

/// One observation, for one immutable request. It is not TCP peer proof.
public final class AppleListenerPreflight: @unchecked Sendable {
    public struct Command: Sendable {
        public let executable: String, arguments: [String]
        public let deadlineNanoseconds: UInt64, maxOutputBytes: Int
    }
    public enum CommandResult: Sendable {
        case exited(status: Int32, stdout: Data)
        case denied, timedOut, truncated, unavailable
    }
    public struct DiagnosticPolicy: Sendable {
        fileprivate struct Candidate: Sendable {
            let macOS: String, build: String, pinned: Target
            let socketType: String, mapping: Data
        }
        fileprivate let candidate: Candidate?
        // No attested ordinary-user format or production authorization exists.
        public static let unavailable = Self(candidate: nil)

        #if PRODUCT_C10_OFFLINE_CHECKS
        public static func synthetic(macOS: String, build: String, pinned: Target,
                                     socketType: String, mapping: Data) -> Self {
            Self(candidate: Candidate(macOS: macOS, build: build, pinned: pinned,
                                      socketType: socketType, mapping: mapping))
        }
        #endif

        fileprivate func validate(_ request: SessionRequest) throws {
            let target = request.target, binding = request.binding
            guard target.mode == .existingServer,
                  target.host == "127.0.0.1" || target.host == "::1", target.port == "5900" else {
                throw ProductError.listenerTargetRejected
            }
            guard let candidate else { throw ProductError.listenerEvidenceUnavailable }
            guard candidate.macOS == "27.2.1", candidate.build == "26B131" else {
                throw ProductError.listenerBuildUnsupported
            }
            let pinned = candidate.pinned
            guard binding.targetID == pinned.id, binding.targetRevision == pinned.revision,
                  binding.generation > 0 else { throw ProductError.staleAuthority }
            guard pinned.mode == target.mode, pinned.host == target.host, pinned.port == target.port else {
                throw ProductError.listenerTargetRejected
            }
            guard target.profileID == pinned.profileID, target.profileDigest == pinned.profileDigest else {
                throw ProductError.listenerProfileUnverified
            }
            // Request-supplied trust/closure/approval/surface references are not
            // evidence. The only supported policy is an offline test pin.
            try Candidate26B131.validateMapping(candidate)
        }
    }

    private struct Instant: Sendable {
        let tick: UInt64, uptime: UInt64
        func within(_ duration: UInt64, of start: Self) -> Bool {
            tick >= start.tick && tick - start.tick < duration &&
                uptime >= start.uptime && uptime - start.uptime < duration
        }
    }
    private enum State {
        case idle, observing(Observation), opening, opened(Instant, Instant), retired
    }
    private static let commandLifetime: UInt64 = 500_000_000
    private static let freshness: UInt64 = 100_000_000
    private static let maxOutputBytes = 4096
    // Hold the slot until actual return, not just until the waiter times out.
    private static let runners = WorkPool(2)
    private let request: SessionRequest, policy: DiagnosticPolicy
    private let clock: @Sendable () -> UInt64
    private let runner: @Sendable (Command) async -> CommandResult
    private let lock = NSLock()
    private var state = State.idle

    public init(request: SessionRequest, policy: DiagnosticPolicy, clock: @escaping @Sendable () -> UInt64,
                runner: @escaping @Sendable (Command) async -> CommandResult) {
        self.request = request; self.policy = policy; self.clock = clock; self.runner = runner
    }

    public func beforeOpen(open: @Sendable (String, UInt16, Binding) throws -> Void) async throws {
        let observation = Observation()
        try lock.withLock {
            guard case .idle = state else { throw ProductError.staleAuthority }
            state = .observing(observation)
        }
        do {
            try await withTaskCancellationHandler {
                try policy.validate(request)
                let clock = self.clock, runner = self.runner
                let issued = Self.now(clock)
                let (deadline, overflow) = issued.tick.addingReportingOverflow(Self.commandLifetime)
                guard !overflow else { throw ProductError.listenerDiagnosticTimedOut }
                let command = Command(executable: "/bin/launchctl", arguments: ["print", Candidate26B131.job],
                                      deadlineNanoseconds: deadline, maxOutputBytes: Self.maxOutputBytes)
                let observed = try await observation.wait(until: issued.uptime + Self.commandLifetime) {
                    let began = Self.now(clock)
                    guard began.within(Self.commandLifetime, of: issued) else {
                        throw ProductError.listenerDiagnosticTimedOut
                    }
                    let result = await runner(command)
                    let received = Self.now(clock)
                    guard received.within(Self.commandLifetime, of: issued), received.tick >= began.tick else {
                        throw ProductError.listenerDiagnosticTimedOut
                    }
                    try Candidate26B131.evaluate(result, maxBytes: command.maxOutputBytes)
                    return received // Never put raw diagnostic bytes in the waiter or gate.
                }
                let admitted = Self.now(clock)
                try lock.withLock {
                    guard case .observing(let pending) = state, pending === observation, !Task.isCancelled else {
                        throw ProductError.cancelled
                    }
                    let atAdmission = Instant(tick: admitted.tick, uptime: DispatchTime.now().uptimeNanoseconds)
                    guard atAdmission.within(Self.commandLifetime, of: issued),
                          atAdmission.within(Self.freshness, of: observed) else { throw ProductError.listenerExpired }
                    // Linearization point: consume before calling open. Invalidation
                    // may retire an already admitted open, but cannot wait on injected
                    // code or admit any later open. Recheck on return before login.
                    state = .opening
                }
                do { try open(request.target.host, 5900, request.binding) }
                catch { throw ProductError.transportFailed }
                let opened = Self.now(clock)
                try lock.withLock {
                    guard case .opening = state, !Task.isCancelled else { throw ProductError.cancelled }
                    guard opened.tick >= admitted.tick, opened.within(Self.freshness, of: observed) else {
                        throw ProductError.listenerExpired
                    }
                    state = .opened(observed, opened)
                }
            } onCancel: { self.invalidate() }
        } catch {
            let retired = lock.withLock {
                if case .retired = state { return true }
                state = .retired
                return false
            }
            throw retired ? ProductError.cancelled : error
        }
    }

    public func beforeLogin(current: Binding, contradictionDetected: Bool) throws {
        guard current == request.binding else { throw ProductError.staleAuthority }
        let now = Self.now(clock)
        try lock.withLock {
            guard case .opened(let observed, let opened) = state else { throw ProductError.staleAuthority }
            if Task.isCancelled {
                state = .retired
                throw ProductError.cancelled
            }
            if contradictionDetected {
                state = .retired
                throw ProductError.listenerContradiction
            }
            guard now.tick >= opened.tick, now.within(Self.freshness, of: observed) else {
                state = .retired
                throw ProductError.listenerExpired
            }
        }
    }

    public func invalidate() {
        let pending = lock.withLock { () -> Observation? in
            defer { state = .retired }
            if case .observing(let observation) = state { return observation }
            return nil
        }
        pending?.resolve(.failure(.cancelled))
    }

    private static func now(_ clock: @Sendable () -> UInt64) -> Instant {
        Instant(tick: clock(), uptime: DispatchTime.now().uptimeNanoseconds)
    }

    private final class Observation: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<Instant, Error>?
        private var result: Result<Instant, ProductError>?
        private var timer: DispatchSourceTimer?

        func wait(until deadline: UInt64, operation: @escaping @Sendable () async throws -> Instant) async throws -> Instant {
            try await withCheckedThrowingContinuation { waiter in
                lock.lock()
                if let result { lock.unlock(); waiter.resume(with: result); return }
                guard let permit = AppleListenerPreflight.runners.acquire() else {
                    lock.unlock(); waiter.resume(throwing: ProductError.budgetExceeded); return
                }
                let source = DispatchSource.makeTimerSource(queue: .global(qos: .userInitiated))
                source.schedule(deadline: DispatchTime(uptimeNanoseconds: deadline), leeway: .nanoseconds(0))
                source.setEventHandler { [weak self] in self?.resolve(.failure(.listenerDiagnosticTimedOut)) }
                continuation = waiter; timer = source
                source.resume()
                lock.unlock()
                Task.detached {
                    defer { permit.release() }
                    guard self.lock.withLock({ self.result == nil }) else { return }
                    let outcome: Result<Instant, ProductError>
                    do { outcome = .success(try await operation()) }
                    catch { outcome = .failure((error as? ProductError) ?? .listenerDiagnosticFailed) }
                    permit.release()
                    self.resolve(outcome)
                }
            }
        }
        func resolve(_ outcome: Result<Instant, ProductError>) {
            lock.lock()
            guard result == nil else { lock.unlock(); return }
            result = outcome
            let waiter = continuation, source = timer
            continuation = nil; timer = nil
            lock.unlock()
            source?.cancel()
            waiter?.resume(with: outcome)
        }
    }
}

/// Strict, synthetic S44–S45 shape, not a grammar claimed for host launchd.
private enum Candidate26B131 {
    static let job = "system/com.apple.screensharing"
    static let alias = "vnc-server"

    static func validateMapping(_ candidate: AppleListenerPreflight.DiagnosticPolicy.Candidate) throws {
        guard candidate.socketType == "stream" else { throw ProductError.listenerMappingUnsupported }
        let mapping = try lines(candidate.mapping, maxBytes: 256, malformed: .listenerMappingUnsupported)
        var transports = Set<Substring>()
        for row in mapping {
            let fields = row.split(separator: " ", omittingEmptySubsequences: false)
            guard fields.count == 2, fields[0] == alias else { throw ProductError.listenerMappingUnsupported }
            let service = fields[1].split(separator: "/", omittingEmptySubsequences: false)
            guard service.count == 2, service[1] == "tcp" || service[1] == "udp" else {
                throw ProductError.listenerMappingUnsupported
            }
            guard transports.insert(service[1]).inserted else { throw ProductError.listenerAmbiguous }
            guard service[0] == "5900" else {
                throw service[1] == "tcp" ? ProductError.listenerWrongPort : ProductError.listenerMappingUnsupported
            }
        }
        guard transports.contains("tcp") else { throw ProductError.listenerMappingUnsupported }
    }

    static func evaluate(_ result: AppleListenerPreflight.CommandResult, maxBytes: Int) throws {
        let stdout: Data
        switch result {
        case .unavailable: throw ProductError.listenerDiagnosticUnavailable
        case .denied: throw ProductError.listenerDiagnosticDenied
        case .timedOut: throw ProductError.listenerDiagnosticTimedOut
        case .truncated: throw ProductError.listenerOutputTruncated
        case .exited(let status, let data):
            guard data.count <= maxBytes else { throw ProductError.listenerOutputTooLarge }
            guard status == 0 else { throw ProductError.listenerDiagnosticFailed }
            stdout = data
        }
        let report = try lines(stdout, maxBytes: maxBytes, malformed: .listenerFormatUnsupported)
        guard let first = report.first, first.hasSuffix(" = {"), first.hasPrefix("system/") else {
            throw ProductError.listenerFormatUnsupported
        }
        guard first == "\(job) = {" else { throw ProductError.listenerWrongJob }
        var keys = Set<Substring>()
        for line in report {
            let stripped = line.drop(while: { $0 == "\t" })
            guard let delimiter = stripped.range(of: " = ") else { continue }
            guard keys.insert(stripped[..<delimiter.lowerBound]).inserted else {
                throw ProductError.listenerAmbiguous
            }
        }
        guard keys.contains("Listener") else { throw ProductError.listenerMissing }
        guard report.count == 10,
              report[1] == "\tstate = running" || report[1] == "\tstate = not running",
              report[2] == "\tsockets = {", report[3] == "\t\tListener = {",
              report[7...] == ["\t\t}", "\t}", "}"] else { throw ProductError.listenerFormatUnsupported }
        guard report[4] == "\t\t\tactive = 0" || report[4] == "\t\t\tactive = 1",
              report[5] == "\t\t\tpassive = 0" || report[5] == "\t\t\tpassive = 1",
              report[6].hasPrefix("\t\t\tservice name = ") else { throw ProductError.listenerFormatUnsupported }
        guard report[4] == "\t\t\tactive = 1" else { throw ProductError.listenerInactive }
        guard report[5] == "\t\t\tpassive = 1" else { throw ProductError.listenerNotPassive }
        guard report[6] == "\t\t\tservice name = \(alias)" else { throw ProductError.listenerMappingUnsupported }
    }

    private static func lines(_ data: Data, maxBytes: Int, malformed: ProductError) throws -> [Substring] {
        guard !data.isEmpty, data.count <= maxBytes, data.last == 10,
              data.allSatisfy({ $0 == 9 || $0 == 10 || (32...126).contains($0) }) else { throw malformed }
        return String(decoding: data, as: UTF8.self).dropLast().split(separator: "\n", omittingEmptySubsequences: false)
    }
}

/// Refusing Product path. A factory makes a new instance for every attempt.
/// No event/credential producer, real runner or real connector is linked here.
public final class AppleListenerAttemptTransport: ProductC10AttemptTransport, @unchecked Sendable {
    private let policy: AppleListenerPreflight.DiagnosticPolicy
    private let clock: @Sendable () -> UInt64
    private let runner: @Sendable (AppleListenerPreflight.Command) async -> AppleListenerPreflight.CommandResult
    private let open: @Sendable (String, UInt16, Binding) throws -> Void
    private let contradiction: @Sendable () -> Bool
    private let lock = NSLock()
    private var origin: Binding?, gate: AppleListenerPreflight?
    // Before start the controller can retire its one origin. Remember exact
    // bindings, not a global cancelled bit that could reject an unrelated one.
    private var retiredBeforeStart: Set<Binding> = []

    public convenience init() {
        self.init(policy: .unavailable, clock: { DispatchTime.now().uptimeNanoseconds },
                  runner: { _ in .unavailable }, open: { _, _, _ in throw ProductError.unavailableTransport },
                  contradiction: { false })
    }
    private init(policy: AppleListenerPreflight.DiagnosticPolicy, clock: @escaping @Sendable () -> UInt64,
                 runner: @escaping @Sendable (AppleListenerPreflight.Command) async -> AppleListenerPreflight.CommandResult,
                 open: @escaping @Sendable (String, UInt16, Binding) throws -> Void,
                 contradiction: @escaping @Sendable () -> Bool) {
        self.policy = policy; self.clock = clock; self.runner = runner; self.open = open; self.contradiction = contradiction
    }
    #if PRODUCT_C10_OFFLINE_CHECKS
    public static func offline(policy: AppleListenerPreflight.DiagnosticPolicy, clock: @escaping @Sendable () -> UInt64,
                               runner: @escaping @Sendable (AppleListenerPreflight.Command) async -> AppleListenerPreflight.CommandResult,
                               open: @escaping @Sendable (String, UInt16, Binding) throws -> Void,
                               contradiction: @escaping @Sendable () -> Bool = { false }) -> Self {
        Self(policy: policy, clock: clock, runner: runner, open: open, contradiction: contradiction)
    }
    #endif

    public func start(request data: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        let request = try SessionRequest(data)
        let gate = AppleListenerPreflight(request: request, policy: policy, clock: clock, runner: runner)
        try lock.withLock {
            guard origin == nil else { throw ProductError.staleAuthority }
            origin = request.binding
            let retired = retiredBeforeStart.contains(request.binding)
            retiredBeforeStart.removeAll()
            guard !retired else { throw ProductError.cancelled }
            self.gate = gate
        }
        defer { gate.invalidate(); lock.withLock { self.gate = nil } }
        try await gate.beforeOpen(open: open)
        try gate.beforeLogin(current: request.binding, contradictionDetected: contradiction())
        throw ProductError.listenerLoginUnavailable
    }

    public func invalidateAttempt(binding: Binding) {
        let retiring = lock.withLock { () -> AppleListenerPreflight? in
            if origin == nil { retiredBeforeStart.insert(binding) }
            return origin == binding ? gate : nil
        }
        retiring?.invalidate()
    }
    public func cancel(binding: Data) async {
        if let parsed = try? Binding(WireValue.parse(binding)) { invalidateAttempt(binding: parsed) }
    }
    public func submit(input: Data) async throws { throw ProductError.listenerLoginUnavailable }
    public func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {}
}
