import Foundation
import ProductCore
import ProductDemo

private typealias Fixture = Synthetic26B131
private typealias Gate = AppleListenerPreflight

private struct CheckFailure: Error { let label: String }
private func require(_ condition: @autoclosure () -> Bool, _ label: String) throws {
    guard condition() else { throw CheckFailure(label: label) }
}
private func refusal(_ expected: ProductError, _ label: String, _ body: () async throws -> Void) async throws {
    do { try await body() }
    catch let code as ProductError {
        try require(code == expected && !errorMessage(code).isEmpty, label)
        return
    }
    throw CheckFailure(label: label)
}
private func waitFor(_ label: String, _ condition: () -> Bool) async throws {
    let deadline = DispatchTime.now().uptimeNanoseconds + 2_000_000_000
    while !condition() {
        try require(DispatchTime.now().uptimeNanoseconds < deadline, label)
        try await Task.sleep(nanoseconds: 1_000_000)
    }
}
private final class Trace: @unchecked Sendable {
    enum Event: Equatable {
        case requested, observed, opened(String, UInt16, Binding), invalidated(Binding), cancelled(Binding), emitted, input
    }
    private let lock = NSLock()
    private var values: [Event] = []
    func add(_ event: Event) { lock.withLock { values.append(event) } }
    var events: [Event] { lock.withLock { values } }
    func connector(_ address: String, _ port: UInt16, _ binding: Binding) { add(.opened(address, port, binding)) }
}
private final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var ticks: [UInt64]
    init(_ ticks: [UInt64] = [100]) { self.ticks = ticks }
    func read() -> UInt64 { lock.withLock { ticks.count > 1 ? ticks.removeFirst() : ticks[0] } }
    func set(_ tick: UInt64) { lock.withLock { ticks = [tick] } }
}
private final class HeldResult: @unchecked Sendable {
    private let lock = NSLock()
    private var waiter: CheckedContinuation<Gate.CommandResult, Never>?
    func run() async -> Gate.CommandResult { await withCheckedContinuation { c in lock.withLock { waiter = c } } }
    var waiting: Bool { lock.withLock { waiter != nil } }
    func release(_ result: Gate.CommandResult) {
        lock.withLock { let old = waiter; waiter = nil; return old }?.resume(returning: result)
    }
}
private final class ReleaseProbe: @unchecked Sendable {
    private let lock = NSLock()
    private var released = false
    var didRelease: Bool { lock.withLock { released } }
    func response() -> Gate.CommandResult {
        let bytes = Array((Fixture.report + "C10_UNTRUSTED_CONSOLE_MARKER\n").utf8)
        let buffer = UnsafeMutableRawPointer.allocate(byteCount: bytes.count, alignment: 1)
        bytes.withUnsafeBytes { buffer.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
        let data = Data(bytesNoCopy: buffer, count: bytes.count, deallocator: .custom { pointer, _ in
            pointer.deallocate()
            self.lock.withLock { self.released = true }
        })
        return .exited(status: 0, stdout: data)
    }
}
private final class TracedTransport: ProductC10AttemptTransport, Sendable {
    let inner: AppleListenerAttemptTransport, trace: Trace
    init(_ inner: AppleListenerAttemptTransport, _ trace: Trace) { self.inner = inner; self.trace = trace }
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        try await inner.start(request: request) { [trace] value in trace.add(.emitted); emit(value) }
    }
    func invalidateAttempt(binding: Binding) { trace.add(.invalidated(binding)); inner.invalidateAttempt(binding: binding) }
    func cancel(binding: Data) async {
        if let parsed = try? Binding(WireValue.parse(binding)) { trace.add(.cancelled(parsed)) }
        await inner.cancel(binding: binding)
    }
    func submit(input: Data) async throws { trace.add(.input); try await inner.submit(input: input) }
    func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {}
}

private func request(_ target: Target = Fixture.target, generation: UInt64 = 1) throws -> SessionRequest {
    try SessionRequest(target.request(Binding(targetID: target.id, targetRevision: target.revision, generation: generation)))
}
private func fake(_ trace: Trace, _ clock: Clock = Clock(), _ policy: Gate.DiagnosticPolicy = Fixture.policy(),
                  contradict: Bool = false, runner: @escaping @Sendable (Gate.Command) async -> Gate.CommandResult)
    -> TracedTransport {
    TracedTransport(.offline(policy: policy, clock: { clock.read() }, runner: { command in
        trace.add(.requested)
        let result = await runner(command)
        trace.add(.observed)
        return result
    }, open: { trace.connector($0, $1, $2) }, contradiction: { contradict }), trace)
}

@MainActor private func failed(_ controller: ProductController, _ error: ProductError, _ label: String) async throws {
    try await waitFor(label) { controller.state == "failed" }
    try require(controller.error == error && controller.binding == nil && controller.frame == nil &&
                !controller.canInput && controller.releaseStatus == "none", label)
}

@MainActor private func matrix() async throws {
    let report = Fixture.report, sentinel = "C10_UNTRUSTED_CONSOLE_MARKER"
    let noListener = "system/com.apple.screensharing = {\n\tstate = running\n\tsockets = {\n\t}\n}\n"
    let diagnosticCases: [(String, Gate.CommandResult, ProductError)] = [
        ("wrong job", Fixture.output(report.replacingOccurrences(of: "com.apple.screensharing", with: "com.apple.other")), .listenerWrongJob),
        ("wrong domain", Fixture.output(report.replacingOccurrences(of: "system/", with: "gui/")), .listenerFormatUnsupported),
        ("wrong alias", Fixture.output(report.replacingOccurrences(of: "vnc-server", with: "other-service")), .listenerMappingUnsupported),
        ("wrong port in report does not substitute for alias", Fixture.output(report.replacingOccurrences(of: "vnc-server", with: "5901")), .listenerMappingUnsupported),
        ("unexpected listener grammar", Fixture.output(report.replacingOccurrences(of: "active = 1", with: "active = yes")), .listenerFormatUnsupported),
        ("unsupported socket shape", Fixture.output(report.replacingOccurrences(of: "state = running", with: "socket type = dgram")), .listenerFormatUnsupported),
        ("missing listener", Fixture.output(noListener), .listenerMissing),
        ("renamed listener", Fixture.output(report.replacingOccurrences(of: "Listener", with: "Other")), .listenerMissing),
        ("inactive", Fixture.output(report.replacingOccurrences(of: "active = 1", with: "active = 0")), .listenerInactive),
        ("nonpassive", Fixture.output(report.replacingOccurrences(of: "passive = 1", with: "passive = 0")), .listenerNotPassive),
        ("duplicate job", Fixture.output(report + report), .listenerAmbiguous),
        ("conflicting listener", Fixture.output(report.replacingOccurrences(of: "\t}\n}", with: "\t\tListener = {\n\t\t\tactive = 0\n\t\t}\n\t}\n}")), .listenerAmbiguous),
        ("duplicate field", Fixture.output(report.replacingOccurrences(of: "active = 1", with: "active = 1\n\t\t\tactive = 1")), .listenerAmbiguous),
        ("failed exit", .exited(status: 1, stdout: Data(report.utf8)), .listenerDiagnosticFailed),
        ("denial", .denied, .listenerDiagnosticDenied),
        ("runner timeout", .timedOut, .listenerDiagnosticTimedOut),
        ("runner unavailable", .unavailable, .listenerDiagnosticUnavailable),
        ("truncation", .truncated, .listenerOutputTruncated),
        ("excess output with good prefix", Fixture.output(report + String(repeating: " ", count: 4096)), .listenerOutputTooLarge),
        ("incomplete success", Fixture.output(String(report.dropLast())), .listenerFormatUnsupported),
        ("invalid bytes", .exited(status: 0, stdout: Data([255, 10])), .listenerFormatUnsupported),
        ("plist only", Fixture.output("<plist><key>Listener</key></plist>\n"), .listenerFormatUnsupported),
        ("bare PID", Fixture.output("pid = 123\n"), .listenerFormatUnsupported),
        ("job and PID only", Fixture.output("system/com.apple.screensharing = {\n\tstate = running\n\tpid = 123\n}\n"), .listenerMissing),
        ("alias only", Fixture.output("vnc-server 5900/tcp\n"), .listenerFormatUnsupported),
        ("print-disabled only", Fixture.output("disabled services = { \"com.apple.screensharing\" => enabled }\n"), .listenerFormatUnsupported),
        ("lsof only", Fixture.output("screensharingd 1 TCP *:5900 (LISTEN)\n"), .listenerFormatUnsupported),
        ("historical synopsis only", Fixture.output("Listener active=1 passive=1 service name=vnc-server; state=running\n"), .listenerFormatUnsupported),
        ("redaction", Fixture.output(report + sentinel + "\n"), .listenerFormatUnsupported),
    ]
    var messages: [ProductError: String] = [:]
    for (label, result, code) in diagnosticCases {
        let trace = Trace()
        let c = ProductController { _ in fake(trace) { command in
            guard command.executable == "/bin/launchctl",
                  command.arguments == ["print", "system/com.apple.screensharing"],
                  command.deadlineNanoseconds == 500_000_100, command.maxOutputBytes == 4096 else { return .unavailable }
            return result
        } }
        try c.save(Fixture.target); c.connect()
        try await failed(c, code, label)
        try require(Array(trace.events.prefix(2)) == [.requested, .observed], label)
        try require(trace.events.dropFirst(2).allSatisfy {
            if case .invalidated = $0 { return true }; if case .cancelled = $0 { return true }; return false
        }, label)
        let message = c.error.map(errorMessage) ?? ""
        try require(!message.contains(sentinel) && !message.contains(Fixture.report) && !message.isEmpty, label)
        messages[code] = message
    }
    try require(Set(messages.values).count == messages.count, "distinct redacted shared refusals")
    var host = Fixture.target; host.host = "localhost"
    var foreign = Fixture.target; foreign.host = "192.0.2.9"
    var otherFamily = Fixture.target; otherFamily.host = "::1"
    var port = Fixture.target; port.port = "5901"
    var digest = Fixture.target; digest.profileDigest = String(repeating: "b", count: 64)
    var profile = Fixture.target; profile.profileID = "different-profile"
    var demoMode = Fixture.target; demoMode.mode = .demo
    var references = Fixture.target
    references.approvalReference = "not-approval"
    references.trustReference = "not-trust"
    references.closureReference = "not-reviewed"
    references.surfaceReference = "not-surface-proof"
    let policyCases: [(String, Target, Gate.DiagnosticPolicy, ProductError)] = [
        ("hostname", host, Fixture.policy(), .listenerTargetRejected),
        ("foreign address", foreign, Fixture.policy(), .listenerTargetRejected),
        ("unpinned family", otherFamily, Fixture.policy(), .listenerTargetRejected),
        ("saved port", port, Fixture.policy(), .listenerTargetRejected),
        ("demo mode", demoMode, Fixture.policy(), .listenerTargetRejected),
        ("unsupported OS", Fixture.target, Fixture.policy(macOS: "27.2"), .listenerBuildUnsupported),
        ("unsupported build", Fixture.target, Fixture.policy(build: "26B132"), .listenerBuildUnsupported),
        ("references without provenance", references, .unavailable, .listenerEvidenceUnavailable),
        ("wrong revision", try Fixture.target.revised(), Fixture.policy(), .staleAuthority),
        ("wrong target ID", Fixture.target, Fixture.policy(Target()), .staleAuthority),
        ("wrong profile digest", digest, Fixture.policy(), .listenerProfileUnverified),
        ("wrong profile ID", profile, Fixture.policy(), .listenerProfileUnverified),
        ("datagram", Fixture.target, Fixture.policy(socketType: "dgram"), .listenerMappingUnsupported),
        ("UDP alias only", Fixture.target, Fixture.policy(mapping: "vnc-server 5900/udp\n"), .listenerMappingUnsupported),
        ("wrong TCP port", Fixture.target, Fixture.policy(mapping: "vnc-server 5901/tcp\n"), .listenerWrongPort),
        ("duplicate mapping", Fixture.target, Fixture.policy(mapping: Fixture.mapping + "vnc-server 5900/tcp\n"), .listenerAmbiguous),
        ("conflicting mapping", Fixture.target, Fixture.policy(mapping: Fixture.mapping + "vnc-server 5901/tcp\n"), .listenerAmbiguous),
        ("unknown mapping grammar", Fixture.target, Fixture.policy(mapping: "vnc-server tcp 5900\n"), .listenerMappingUnsupported),
        ("missing mapping", Fixture.target, Fixture.policy(mapping: ""), .listenerMappingUnsupported),
    ]
    for (label, target, policy, code) in policyCases {
        let trace = Trace()
        let c = ProductController { _ in fake(trace, Clock(), policy) { _ in Fixture.output() } }
        try c.save(target); c.connect()
        try await failed(c, code, label)
        try require(trace.events.allSatisfy {
            if case .invalidated = $0 { return true }; if case .cancelled = $0 { return true }; return false
        }, label + ": refuses before runner")
    }
    let release = ReleaseProbe(), trace = Trace()
    let c = ProductController { _ in fake(trace) { _ in release.response() } }
    try c.save(Fixture.target); c.connect()
    try await failed(c, .listenerFormatUnsupported, "redacted report refused")
    try await waitFor("raw response storage released") { release.didRelease }
    try require(c.error.map(errorMessage)?.contains(sentinel) == false, "refusal retains only the redacted code")
    print("C10 refusals: \(diagnosticCases.count) diagnostic + \(policyCases.count) pre-observation cases")
}

private func ordered(_ events: [Trace.Event], address: String, binding: Binding) -> Bool {
    Array(events.prefix(3)) == [.requested, .observed, .opened(address, 5900, binding)] &&
        events.dropFirst(3).allSatisfy { $0 == .invalidated(binding) || $0 == .cancelled(binding) }
}

@MainActor private func firstAndReconnect() async throws {
    for address in ["127.0.0.1", "::1"] {
        var target = Fixture.target; target.host = address
        let initial = Trace(), replacement = Trace(), held = HeldResult(), policy = Fixture.policy(target)
        let factory = Factory([
            fake(initial, Clock(), policy) { _ in await held.run() },
            fake(replacement, Clock(), policy) { _ in Fixture.output() },
        ])
        let c = ProductController { _ in factory.next() }
        try c.save(target); c.connect()
        guard let first = c.binding else { throw CheckFailure(label: "first binding") }
        c.connect()
        try await waitFor("duplicate Connect while pending") { held.waiting }
        try require(c.transportStarts == 1 && c.binding == first && initial.events == [.requested], "duplicate Connect did not open or request twice")
        held.release(Fixture.output())
        try await failed(c, .listenerLoginUnavailable, "first inert refusal")
        try require(ordered(initial.events, address: address, binding: first), "first complete observation before one pinned open")
        c.reconnect()
        guard let second = c.binding else { throw CheckFailure(label: "reconnect binding") }
        try await failed(c, .listenerLoginUnavailable, "reconnect inert refusal")
        try require(c.transportStarts == 2 && second.targetID == first.targetID && second.targetRevision == first.targetRevision &&
                    second.instanceID != first.instanceID && second.generation == first.generation + 1 &&
                    ordered(replacement.events, address: address, binding: second), "reconnect uses independent attempt and fresh observation")
        c.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        c.key(65, down: true); c.pointer(x: 0, y: 0, buttons: 1)
        try require(!c.canInput && c.frame == nil && c.pressed.isEmpty && c.buttons == 0 && !replacement.events.contains(.input), "no post-preflight pixels/input")
        try require(!ordered([.opened(address, 5900, first), .requested, .observed], address: address, binding: first),
                    "negative control: checker rejects preflight bypass")
        try require(!ordered([.opened(address, 5900, second)], address: address, binding: second),
                    "negative control: checker rejects reused preflight")
    }
}

private final class Factory: @unchecked Sendable {
    private let lock = NSLock()
    private var queued: [TracedTransport]
    init(_ queued: [TracedTransport]) { self.queued = queued }
    func next() -> any ProductInputAuthorityTransport {
        lock.withLock {
            if !queued.isEmpty { return queued.removeFirst() }
            return AppleListenerAttemptTransport()
        }
    }
}

@MainActor private func lifecycle() async throws {
    for action in ["cancel", "edit", "switch", "reconnect", "abandon"] {
        let first = Trace(), second = Trace(), held = HeldResult(), successorResult = HeldResult()
        let initial = Fixture.target
        let edited = try initial.revised()
        let other = Target(mode: .existingServer, host: "::1", profileID: initial.profileID, profileDigest: initial.profileDigest)
        let selected = action == "edit" ? edited : (action == "switch" ? other : initial)
        let factory = Factory([
            fake(first) { _ in await held.run() },
            fake(second, Clock(), Fixture.policy(selected)) { _ in await successorResult.run() },
        ])
        var controller: ProductController? = ProductController { _ in factory.next() }
        try controller!.save(other); try controller!.save(initial); controller!.connect()
        let previous = controller!.binding!
        try await waitFor("origin runner pending") { held.waiting }
        switch action {
        case "cancel": controller!.cancel()
        case "edit": try controller!.save(initial)
        case "switch": controller!.select(other.id)
        case "reconnect": controller!.reconnect()
        default:
            weak let abandoned = controller
            controller = nil
            try require(abandoned == nil, "abandoned controller released")
        }
        try require(first.events == [.requested, .invalidated(previous)], "synchronous origin invalidation before async cancel")
        if action != "reconnect" { controller?.connect() }
        let next = controller?.binding
        if let next {
            try require(next.targetRevision == selected.revision && next.targetID == selected.id &&
                        next.instanceID != previous.instanceID && next.generation != previous.generation, "independent successor identity")
            try await waitFor("successor runner pending") { successorResult.waiting }
        }
        held.release(action == "switch" ? .denied : Fixture.output())
        try await waitFor("retired runner returned and cancel called") {
            first.events.contains(.observed) && first.events.contains(.cancelled(previous))
        }
        let retireOnly: (Trace.Event) -> Bool = { $0 == .observed || $0 == .cancelled(previous) }
        try require(first.events.dropFirst(2).allSatisfy(retireOnly), "late success/error never opens retired origin")
        try require(![Trace.Event.opened(initial.host, 5900, previous)].allSatisfy(retireOnly),
                    "negative control: checker rejects late open")
        if let c = controller, let next {
            try require(c.binding == next && c.state == "connecting" && c.error == nil, "late origin did not alter successor")
            successorResult.release(Fixture.output())
            try await failed(c, .listenerLoginUnavailable, "successor inert refusal")
            try require(ordered(second.events, address: selected.host, binding: next), "successor independently observed before connect")
        }
    }
    let req = try request()
    let data = try Fixture.target.request(req.binding)
    let trace = Trace(), transport = fake(trace) { _ in Fixture.output() }
    transport.inner.invalidateAttempt(binding: req.binding)
    await transport.inner.cancel(binding: try req.binding.wire.data())
    try await refusal(.cancelled, "pending start latched exactly") { try await transport.start(request: data) { _ in } }
    try require(trace.events.isEmpty, "latched pending start did not observe")
    let unrelated = try request(generation: 2)
    let trace2 = Trace(), transport2 = fake(trace2) { _ in Fixture.output() }
    transport2.inner.invalidateAttempt(binding: unrelated.binding)
    try await refusal(.listenerLoginUnavailable, "different pending binding not revoked") {
        try await transport2.start(request: data) { _ in }
    }
    try require(ordered(trace2.events, address: Fixture.target.host, binding: req.binding), "pending invalidation matches only exact binding")

    let early = Trace()
    let c = ProductController { _ in fake(early) { _ in Fixture.output() } }
    try c.save(Fixture.target); c.connect()
    let origin = c.binding!
    c.cancel()
    try require(early.events == [.invalidated(origin)], "retiring before async start is synchronous")
    try await waitFor("retired before start also receives async cancel") { early.events.contains(.cancelled(origin)) }
    try require(early.events == [.invalidated(origin), .cancelled(origin)], "cancel before runner performs no observation")
}

@MainActor private func boundaries() async throws {
    let req = try request(), trace = Trace(), clock = Clock()
    let open: @Sendable (String, UInt16, Binding) -> Void = { trace.connector($0, $1, $2) }
    let gate = Gate(request: req, policy: Fixture.policy(), clock: { clock.read() }, runner: { _ in
        trace.add(.requested); trace.add(.observed); return Fixture.output()
    })
    try await refusal(.staleAuthority, "no login before open") { try gate.beforeLogin(current: req.binding, contradictionDetected: false) }
    try await gate.beforeOpen(open: open)
    for different in [
        Binding(targetID: req.binding.targetID, targetRevision: 2, instanceID: req.binding.instanceID, generation: 1),
        Binding(targetID: req.binding.targetID, targetRevision: 1, generation: 1),
        Binding(targetID: req.binding.targetID, targetRevision: 1, instanceID: req.binding.instanceID, generation: 2),
    ] {
        try await refusal(.staleAuthority, "pre-login binding mismatch") { try gate.beforeLogin(current: different, contradictionDetected: true) }
    }
    try gate.beforeLogin(current: req.binding, contradictionDetected: false)
    try await refusal(.staleAuthority, "single-use open") { try await gate.beforeOpen(open: open) }
    try require(ordered(trace.events, address: Fixture.target.host, binding: req.binding), "single observed open only")
    clock.set(100_000_100)
    try await refusal(.listenerExpired, "pre-login exact freshness limit") { try gate.beforeLogin(current: req.binding, contradictionDetected: false) }
    try await refusal(.staleAuthority, "expired origin is terminal") { try await gate.beforeOpen(open: open) }
    try await refusal(.invalidWire, "local listener errors do not enter product-wire-v2") {
        _ = try SessionEvent.encode(req.binding, "failed", ["code": .string(ProductError.listenerInactive.rawValue)])
    }
    _ = try SessionEvent.encode(req.binding, "failed", ["code": .string(ProductError.transportFailed.rawValue)])

    for (ticks, productError) in [
        ([UInt64(100), 100, 500_000_100], ProductError.listenerDiagnosticTimedOut),
        ([100, 100, 99], .listenerDiagnosticTimedOut),
        ([100, 100, 100, 100_000_100], .listenerExpired),
        ([UInt64.max], .listenerDiagnosticTimedOut),
    ] {
        let clock = Clock(ticks), t = Trace()
        let late = Gate(request: req, policy: Fixture.policy(), clock: { clock.read() }, runner: { _ in Fixture.output() })
        try await refusal(productError, "late or stale successful result") { try await late.beforeOpen { t.connector($0, $1, $2) } }
        try require(t.events.isEmpty, "late/stale result cannot open")
    }
    let contradiction = Trace()
    let c = ProductController { _ in fake(contradiction, contradict: true) { _ in Fixture.output() } }
    try c.save(Fixture.target); c.connect()
    let binding = c.binding!
    try await failed(c, .listenerContradiction, "post-open contradiction")
    try await waitFor("contradiction retired and cancelled origin") { contradiction.events.contains(.cancelled(binding)) }
    try require(ordered(contradiction.events, address: Fixture.target.host, binding: binding) &&
                Array(contradiction.events.suffix(2)) == [.invalidated(binding), .cancelled(binding)], "contradiction refused after inert open before login")

    let rejecting = Gate(request: req, policy: Fixture.policy(), clock: { 100 }, runner: { _ in Fixture.output() })
    try await refusal(.transportFailed, "connector failure stays closed") {
        try await rejecting.beforeOpen { _, _, _ in throw CheckFailure(label: "not a public error") }
    }
    try await refusal(.staleAuthority, "failed open cannot reach login") {
        try rejecting.beforeLogin(current: req.binding, contradictionDetected: false)
    }

    let inOpen = Trace(), resumeOpen = DispatchSemaphore(value: 0)
    let racing = Gate(request: req, policy: Fixture.policy(), clock: { 100 }, runner: { _ in Fixture.output() })
    let active = Task.detached {
        try await racing.beforeOpen { address, port, binding in
            inOpen.connector(address, port, binding)
            guard resumeOpen.wait(timeout: .now() + .seconds(2)) == .success else {
                throw CheckFailure(label: "invalidation waited on connector")
            }
        }
    }
    try await waitFor("inert open admitted") { !inOpen.events.isEmpty }
    let start = DispatchTime.now().uptimeNanoseconds
    racing.invalidate()
    let returned = DispatchTime.now().uptimeNanoseconds
    resumeOpen.signal()
    try require(returned - start < 1_000_000_000, "invalidation did not wait on the injected open")
    try await refusal(.cancelled, "in-flight open cannot restore retired state") { try await active.value }
    try await refusal(.staleAuthority, "pre-login for retired in-flight open") {
        try racing.beforeLogin(current: req.binding, contradictionDetected: false)
    }
}

@MainActor private func boundedRunner() async throws {
    let req = try request(), held = HeldResult(), held2 = HeldResult(), trace = Trace()
    let a = Gate(request: req, policy: Fixture.policy(), clock: { 100 }, runner: { _ in await held.run() })
    let b = Gate(request: req, policy: Fixture.policy(), clock: { 100 }, runner: { _ in await held2.run() })
    let open: @Sendable (String, UInt16, Binding) -> Void = { trace.connector($0, $1, $2) }
    let first = Task { try await a.beforeOpen(open: open) }, second = Task { try await b.beforeOpen(open: open) }
    try await waitFor("two ignored deadlines armed") { held.waiting && held2.waiting }
    a.invalidate()
    try await refusal(.cancelled, "invalidation releases waiter before runner") { try await first.value }
    try await refusal(.listenerDiagnosticTimedOut, "independent wall-time cap despite stalled injected clock") { try await second.value }
    let third = Gate(request: req, policy: Fixture.policy(), clock: { 100 }, runner: { _ in trace.add(.requested); return Fixture.output() })
    try await refusal(.budgetExceeded, "stalled workers retain process-wide budget") { try await third.beforeOpen(open: open) }
    held.release(Fixture.output()); held2.release(.denied)
    try require(trace.events.isEmpty, "stalled/over-budget workers cannot open")
}

@MainActor private func standardComposition() async throws {
    let c = standardProductController()
    try c.save(Fixture.target); c.connect()
    try await failed(c, .listenerEvidenceUnavailable, "ordinary Product has no checked format")
    try require(c.error.map(errorMessage)?.contains("No contact") == true, "ordinary refusal is actionable")
    c.reconnect()
    try await failed(c, .listenerEvidenceUnavailable, "ordinary reconnect remains unavailable")
    let demo = Target(mode: .demo, host: "demo", profileID: "demo-bgra-v1", profileDigest: DemoTransport.digest)
    try c.save(demo); c.connect()
    try await waitFor("separate demo proof and frame") { c.state == "connected" && c.frame != nil }
    try require(c.error == nil && !c.canInput, "synthetic demo remains separate")
    c.cancel()
}

@main private struct Checks {
    @MainActor static func main() async {
        do {
            try await standardComposition()
            try await matrix()
            try await firstAndReconnect()
            try await lifecycle()
            try await boundaries()
            try await boundedRunner()
            print("C10 PASS: shared Product composition and refusal presentation; pinned per-attempt order and retirement; synthetic only")
        } catch let failure as CheckFailure {
            print("C10 FAIL: \(failure.label)")
            exit(1)
        } catch let code as ProductError {
            print("C10 FAIL: unexpected \(code.rawValue)")
            exit(1)
        } catch {
            print("C10 FAIL: unexpected harness error")
            exit(1)
        }
    }
}
