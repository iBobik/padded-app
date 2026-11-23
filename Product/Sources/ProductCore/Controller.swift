import Foundation
import Combine

private enum Delivery: Sendable {
    case event(SessionEvent, WorkPermit)
    case frame(SurfaceFrame, WorkPermit)
    case failure(ProductError)
}

// One positive monotonic epoch sequence for both MainActor focus transitions
// and worker-side invalidation. Old mailboxes cannot revoke a replacement.
final class AuthorityEpoch: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Binding?, epoch: UInt64 = 0
    private var bindingData: Data?
    private var revoked = false
    func activate(_ binding: Binding, data: Data) {
        lock.lock(); current = binding; bindingData = data; revoked = false; lock.unlock()
    }
    func update(_ binding: Binding, transport: any ProductInputAuthorityTransport, enabled: Bool) -> UInt64 {
        lock.lock(); defer { lock.unlock() }
        guard current == binding, let data = bindingData else { return epoch }
        if epoch < UInt64.max { epoch += 1 }
        transport.setInputAuthority(binding: data, epoch: epoch, enabled: enabled && !revoked && epoch < UInt64.max)
        return epoch
    }
    func revoke(_ binding: Binding, transport: any ProductInputAuthorityTransport) {
        lock.lock(); defer { lock.unlock() }
        guard current == binding, let data = bindingData else { return }
        revoked = true
        if epoch < UInt64.max { epoch += 1 }
        transport.setInputAuthority(binding: data, epoch: epoch, enabled: false)
    }
    func retire(_ binding: Binding) {
        lock.lock(); if current == binding { current = nil; bindingData = nil }; lock.unlock()
    }
}

// A single synchronous callback owns decoding. Contending producers fail closed
// rather than accumulating callbacks/Tasks. Structural overflow is terminal.
private final class EventMailbox: @unchecked Sendable {
    private let decoder = NSLock(), lock = NSLock()
    private let request: Data, parsed: SessionRequest
    private let verifier: any ProductSurfaceVerifier
    private weak var transport: (any ProductInputAuthorityTransport)?
    private let authorityEpoch: AuthorityEpoch
    private let decodeFrame: @Sendable ([String: WireValue]) throws -> OwnedFrame
    private var events: [Delivery] = [], frame: Delivery?, scheduled = false, stopped = false
    private var peer: OwnedText?, channel: OwnedText?, connection: OwnedText?, geometry: (Int, Int)?
    private var surface = false
    private let resources = SurfaceResources()
    private var deadlineTimer: DispatchSourceTimer?
    init(request: Data, parsed: SessionRequest, verifier: any ProductSurfaceVerifier, transport: any ProductInputAuthorityTransport, authorityEpoch: AuthorityEpoch,
         decodeFrame: @escaping @Sendable ([String: WireValue]) throws -> OwnedFrame) {
        self.request = request; self.parsed = parsed; self.verifier = verifier; self.transport = transport; self.authorityEpoch = authorityEpoch; self.decodeFrame = decodeFrame
    }
    func armDeadline(nanoseconds: UInt64, drain: @escaping @Sendable () -> Void) {
        let timer = DispatchSource.makeTimerSource(queue: .global(qos: .userInitiated))
        timer.schedule(deadline: .now() + .nanoseconds(Int(nanoseconds)), leeway: .nanoseconds(0))
        timer.setEventHandler { [weak self] in self?.abort(.timeout, drain: drain) }
        timer.resume()
        lock.lock()
        if stopped { lock.unlock(); timer.cancel(); return }
        deadlineTimer = timer; lock.unlock()
    }
    private func cancelDeadline() {
        lock.lock(); let timer = deadlineTimer; deadlineTimer = nil; lock.unlock()
        timer?.setEventHandler {}; timer?.cancel()
    }
    func put(_ data: Data, drain: @escaping @Sendable () -> Void) {
        guard decoder.try() else { abort(.budgetExceeded, drain: drain); return }
        defer { decoder.unlock() }
        lock.lock(); let dead = stopped; lock.unlock()
        guard !dead else { return }
        do {
            let e = try SessionEvent(data)
            guard e.binding == parsed.binding else { return }
            var decodedDelivery: Delivery?
            switch e.kind {
            case "connecting": break
            case "peerVerified":
                guard peer == nil, connection == nil else { throw ProductError.peerRejected }
                peer = try OwnedText(e.payload["peerDigest"]!); channel = try OwnedText(e.payload["channelID"]!)
            case "connected":
                guard peer != nil, connection == nil, try e.payload["profileDigest"]!.string() == parsed.target.profileDigest else { throw ProductError.peerRejected }
                geometry = (Int(try e.payload["width"]!.uint()), Int(try e.payload["height"]!.uint()))
                connection = try OwnedText(e.payload["connectionID"]!)
            case "surfaceVerified":
                guard peer != nil, connection != nil, !surface,
                       try channel?.equals(OwnedText(e.payload["channelID"]!)) == true,
                       try connection?.equals(OwnedText(e.payload["connectionID"]!)) == true,
                      try e.payload["profileDigest"]!.string() == parsed.target.profileDigest,
                      try e.payload["challenge"]!.string() == parsed.challenge else { throw ProductError.surfaceRejected }
                // Reference/field equality above is necessary but NOT proof.
                try verifier.verify(event: data, request: request)
                surface = true
                cancelDeadline()
            case "frame":
                guard peer != nil, connection != nil, surface, let g = geometry else { throw ProductError.surfaceRejected }
                guard try e.payload["width"]!.uint() == g.0, try e.payload["height"]!.uint() == g.1 else { throw ProductError.invalidFrame }
                // Backpressure: retain the already pending frame rather than
                // start another decode or callback Task. These are global,
                // actual-lifetime permits shared by all controllers.
                guard let publication = ProductWorkLimits.decodePublication.acquire() else { return }
                guard let framePermit = ProductWorkLimits.frameResources.acquire() else { return }
                let pixels = try decodeFrame(e.payload)
                guard pixels.width == g.0, pixels.height == g.1 else { throw ProductError.invalidFrame }
                let resource = try SurfaceFrame(pixels, permit: framePermit, resources: resources)
                decodedDelivery = .frame(resource, publication)
            case "surfaceInvalidated", "disconnected", "failed", "retired":
                abort(e.kind == "surfaceInvalidated" ? .surfaceInvalidated : .transportFailed, drain: drain)
                return
            case "credentialRequest": throw ProductError.credentialUnavailable
            case "inputResult": guard surface else { throw ProductError.surfaceRejected }
            default: throw ProductError.invalidWire
            }
            let delivery: Delivery
            if let decodedDelivery { delivery = decodedDelivery }
            else {
                guard let structural = ProductWorkLimits.structuralEvents.acquire() else { throw ProductError.budgetExceeded }
                delivery = .event(e, structural)
            }
            lock.lock()
            guard !stopped else { lock.unlock(); return }
            if case .frame = delivery { frame = delivery }
            else { events.append(delivery) } // global structural owner admission already bounds this queue
            let run = !scheduled; scheduled = true; lock.unlock()
            if run { drain() }
        } catch { abort((error as? ProductError) ?? .invalidWire, drain: drain) }
    }
    private func abort(_ error: ProductError, drain: @escaping @Sendable () -> Void) {
        cancelDeadline()
        // Revocation is a synchronous local call, not queued behind frames or a
        // MainActor drain. The adapter must already revoke its own surface too.
        lock.lock()
        stopped = true; frame = nil; events = [.failure(error)]
        let run = !scheduled; scheduled = true; lock.unlock()
        if let transport { authorityEpoch.revoke(parsed.binding, transport: transport) }
        resources.revoke()
        if run { drain() }
    }
    func take() -> [Delivery] {
        lock.lock(); defer { lock.unlock() }
        var result = events
        if let frame { result.append(frame) }
        events = []; frame = nil; scheduled = false
        return result
    }
    var permitsPublication: Bool {
        lock.lock(); defer { lock.unlock() }
        return !stopped
    }
    func registerInput(_ job: Task<Void, Never>, sequence: UInt64) { resources.registerInput(job, sequence: sequence) }
    func finishInput(_ sequence: UInt64) { resources.finishInput(sequence) }
    func stop() {
        cancelDeadline()
        resources.revoke()
        lock.lock(); stopped = true; events = []; frame = nil; lock.unlock()
    }
    deinit { stop() }
}

@MainActor public final class ProductController: ObservableObject {
    @Published public private(set) var targets: [Target] = []
    @Published public private(set) var selectedID: UUID?
    @Published public private(set) var binding: Binding?
    @Published public private(set) var state = "disconnected"
    @Published public private(set) var operation = "idle"
    @Published public private(set) var error: ProductError?
    @Published public private(set) var frame: SurfaceFrame?
    @Published public private(set) var releaseStatus = "none"
    public let accountState = "unproved — connection target is not an account domain"
    public private(set) var retiredCount = 0, transportStarts = 0, ignoredEvents = 0
    public private(set) var pressed: Set<UInt32> = []
    public private(set) var buttons: UInt8 = 0
    public private(set) var inputEpoch: UInt64 = 0
    public var onFocusSession: (() -> Void)?
    public var onChange: (() -> Void)?
    private var transport: (any ProductInputAuthorityTransport)?
    private var retirementPermit: WorkPermit?
    // Plain owned resource identity for nonisolated destruction; never used as
    // presentation/input approval. @Published binding's getter is MainActor.
    private var lifetimeBinding: Binding?
    private var lifetimeBindingData: Data?
    private var startTask: Task<Void, Never>?, inputTasks: [UInt64: Task<Void, Never>] = [:]
    private var mailbox: EventMailbox?
    private var generation: UInt64 = 0, sequence: UInt64 = 0
    private var peer = false, authenticated = false, surface = false
    private var geometry: (Int, Int)?
    private var appFocused = false, keyWindow = false, viewportFocused = false, settled = true, editor = false
    private let factory: @Sendable (ProductMode) -> any ProductInputAuthorityTransport
    private let surfaceVerifier: @Sendable (ProductMode) -> any ProductSurfaceVerifier
    private let authorityEpoch = AuthorityEpoch()
    // Internal work seam: tests can suspend the actual decode path, not grant
    // authority. Normal composition always uses the checked production codec.
    var decodeFrame: @Sendable ([String: WireValue]) throws -> OwnedFrame = { try SessionEvent.frame($0) }
    private let handshakeNanoseconds: UInt64
    public init(handshakeNanoseconds: UInt64 = 30_000_000_000, surfaceVerifier: @escaping @Sendable (ProductMode) -> any ProductSurfaceVerifier = { _ in RefusingSurfaceVerifier() }, factory: @escaping @Sendable (ProductMode) -> any ProductInputAuthorityTransport) {
        self.factory = factory; self.surfaceVerifier = surfaceVerifier; self.handshakeNanoseconds = handshakeNanoseconds
    }
    deinit {
        if let b = lifetimeBinding, let t = transport {
            (t as? any ProductC10AttemptTransport)?.invalidateAttempt(binding: b)
            authorityEpoch.revoke(b, transport: t)
        }
        startTask?.cancel(); inputTasks.values.forEach { $0.cancel() }; mailbox?.stop()
        if let b = lifetimeBinding, let t = transport {
            _ = authorityEpoch.update(b, transport: t, enabled: false)
            authorityEpoch.retire(b)
            if let permit = retirementPermit, let data = lifetimeBindingData {
                Task {
                    defer { permit.release() }
                    await t.cancel(binding: data)
                }
            }
        }
    }
    public var selected: Target? { targets.first { $0.id == selectedID } }
    public var canInput: Bool {
        binding != nil && peer && authenticated && surface && state == "connected" && appFocused && keyWindow && viewportFocused && settled && !editor && mailbox?.permitsPublication == true
    }
    public func save(_ target: Target) throws {
        try target.validate()
        if let binding, binding.targetID != target.id { retire() }
        if let index = targets.firstIndex(where: { $0.id == target.id }) {
            guard target.revision == targets[index].revision else { throw ProductError.staleAuthority }
            let revision = try target.revised()
            if binding?.targetID == target.id { retire() }
            targets[index] = revision
        } else { targets.append(target) }
        selectedID = target.id; error = nil; changed()
    }
    public func select(_ id: UUID) {
        guard targets.contains(where: { $0.id == id }) else { return }
        if selectedID != id { retire(); selectedID = id }
        changed()
    }
    public func connect() {
        if binding != nil { onFocusSession?(); return }
        guard let target = selected else { fail(.invalidHost); return }
        do {
            try target.validate()
            guard handshakeNanoseconds > 0, handshakeNanoseconds <= 30_000_000_000 else { throw ProductError.timeout }
            guard generation < UInt64.max else { throw ProductError.staleAuthority }
            // Reserve the eventual cancel slot BEFORE starting anything. If all
            // prior cancels stall forever, new attempts refuse before factory/
            // transport work instead of skipping cancel or abandoning Tasks.
            guard let retirement = ProductWorkLimits.retirements.acquire(),
                  let start = ProductWorkLimits.starts.acquire() else { throw ProductError.budgetExceeded }
            generation += 1
            let b = Binding(targetID: target.id, targetRevision: target.revision, generation: generation)
            let bindingData = try b.wire.data()
            let request = try target.request(b), t = factory(target.mode)
            let box = EventMailbox(request: request, parsed: try SessionRequest(request), verifier: surfaceVerifier(target.mode), transport: t, authorityEpoch: authorityEpoch, decodeFrame: decodeFrame)
            binding = b; transport = t; mailbox = box
            lifetimeBinding = b
            lifetimeBindingData = bindingData
            retirementPermit = retirement
            authorityEpoch.activate(b, data: bindingData)
            box.armDeadline(nanoseconds: handshakeNanoseconds) { [weak self, weak box] in
                Task { @MainActor [weak self, weak box] in
                    guard let box else { return }
                    for item in box.take() { self?.receive(item, origin: b, box: box) }
                }
            }
            peer = false; authenticated = false; surface = false; geometry = nil; frame = nil; sequence = 0
            updateLease()
            error = nil; state = "connecting"; operation = "connecting"; transportStarts += 1
            startTask = Task { [weak self] in
                defer { start.release() }
                do {
                    try Task.checkCancellation()
                    try await t.start(request: request) { [weak self] data in
                        box.put(data) { [weak self] in
                            Task { @MainActor [weak self] in
                                for item in box.take() { self?.receive(item, origin: b, box: box) }
                            }
                        }
                    }
                } catch {
                    guard let self, self.binding == b else { return }
                    self.fail((error as? ProductError) ?? .transportFailed)
                }
            }
            onFocusSession?(); changed()
        } catch { fail((error as? ProductError) ?? .invalidWire) }
    }
    public func reconnect() { retire(); connect() }
    public func cancel() { retire(); changed() }
    public func close() { retire(); changed() }
    public func focus(app: Bool, key: Bool, viewport: Bool, settled: Bool, editor: Bool) {
        let changedFocus = appFocused != app || keyWindow != key || viewportFocused != viewport || self.settled != settled || self.editor != editor
        let had = canInput
        appFocused = app; keyWindow = key; viewportFocused = viewport; self.settled = settled; self.editor = editor
        if changedFocus { updateLease() }
        if had && !canInput {
            inputTasks.values.forEach { $0.cancel() }; inputTasks.removeAll()
            releaseOrigin()
        }
        changed()
    }
    private func updateLease() {
        guard let b = binding, let t = transport else { return }
        inputEpoch = authorityEpoch.update(b, transport: t, enabled: canInput)
    }
    public func disengage() {
        focus(app: appFocused, key: keyWindow, viewport: false, settled: settled, editor: editor)
    }
    public func key(_ keysym: UInt32, down: Bool) {
        guard canInput else { return }
        do { try WireConstruction.perform {
        if down { pressed.insert(keysym) } else { pressed.remove(keysym) }
        send("key", ["keysym": .number(String(keysym)), "down": .bool(down)])
        } } catch { releaseStatus = "undelivered"; fail(.budgetExceeded) }
    }
    public func pointer(x: UInt16, y: UInt16, buttons: UInt8) {
        guard canInput, let geometry, Int(x) < geometry.0, Int(y) < geometry.1 else { return }
        do { try WireConstruction.perform {
        self.buttons = buttons
        send("pointer", ["x": .number(String(x)), "y": .number(String(y)), "buttons": .number(String(buttons))])
        } } catch { releaseStatus = "undelivered"; fail(.budgetExceeded) }
    }
    public func unsupportedInput() { error = .unsupportedInput; changed() }
    private func send(_ kind: String, _ payload: [String: WireValue]) {
        guard let b = binding, let t = transport, surface, authenticated, sequence < UInt64.max, inputTasks.count < 64,
              kind == "releaseAll" || canInput else { releaseStatus = "undelivered"; return }
        guard let inputPermit = ProductWorkLimits.inputs.acquire() else { releaseStatus = "undelivered"; return }
        sequence += 1
        let s = sequence, epoch = inputEpoch, box = mailbox
        guard let data = try? SessionInput.encode(b, sequence: s, kind: kind, payload: payload) else { releaseStatus = "undelivered"; return }
        inputTasks[s] = Task { [weak self] in
            defer { inputPermit.release() }
            defer { box?.finishInput(s) }
            guard let self else { return }
            defer { if self.binding == b { self.inputTasks[s] = nil } }
            guard self.binding == b, self.surface, self.authenticated, !Task.isCancelled,
                  kind == "releaseAll" || (epoch == self.inputEpoch && self.canInput) else { return }
            do { try await t.submit(input: data) }
            catch { if self.binding == b { self.releaseStatus = "undelivered"; self.changed() } }
        }
        if let job = inputTasks[s] { box?.registerInput(job, sequence: s) }
    }
    private func releaseOrigin() {
        guard !pressed.isEmpty || buttons != 0 else { return }
        pressed.removeAll(); buttons = 0
        if surface && authenticated && binding != nil && mailbox?.permitsPublication == true {
            releaseStatus = "pending"; send("releaseAll", [:])
        } else { releaseStatus = "undelivered" }
    }
    private func retire() {
        let b = binding, t = transport, retirement = retirementPermit, bindingData = lifetimeBindingData
        if let b { (t as? any ProductC10AttemptTransport)?.invalidateAttempt(binding: b) }
        // A synchronous worker lease revoke precedes any await or UI clearing.
        surface = false
        updateLease()
        if !pressed.isEmpty || buttons != 0 { pressed.removeAll(); buttons = 0; releaseStatus = "undelivered — origin retired" }
        retirementPermit = nil
        if let b { authorityEpoch.retire(b) }
        binding = nil; peer = false; authenticated = false; geometry = nil; frame = nil; state = "disconnected"; operation = "idle"
        lifetimeBinding = nil
        lifetimeBindingData = nil
        startTask?.cancel(); startTask = nil
        inputTasks.values.forEach { $0.cancel() }; inputTasks.removeAll()
        mailbox?.stop(); mailbox = nil; transport = nil
        if b != nil, let t, let retirement, let data = bindingData {
            Task { [weak self] in
                defer { retirement.release() }
                await t.cancel(binding: data); self?.retiredCount += 1; self?.changed()
            }
        }
    }
    private func fail(_ code: ProductError) { retire(); error = code; state = "failed"; changed() }
    private func changed() { onChange?() }
    private func receive(_ delivery: Delivery, origin: Binding, box: EventMailbox) {
        guard binding == origin else { ignoredEvents += 1; return }
        switch delivery {
        case .failure(let e): fail(e)
        case .frame(let f, let publication):
            defer { publication.release() }
            guard box.permitsPublication, peer, authenticated, surface, settled, let g = geometry, f.width == g.0, f.height == g.1 else { return }
            frame = f; changed()
        case .event(let e, _):
            guard e.binding == binding, selected?.id == e.binding.targetID, selected?.revision == e.binding.targetRevision, box.permitsPublication else { ignoredEvents += 1; return } // AUTHORITY_EVENT_GUARD
            switch e.kind {
            case "peerVerified": peer = true
            case "connected":
                authenticated = true
                geometry = (Int(try! e.payload["width"]!.uint()), Int(try! e.payload["height"]!.uint()))
                state = "awaitingSurface"; operation = "verifyingSurface"
            case "surfaceVerified":
                surface = true; state = "connected"; operation = "idle"; updateLease()
            case "inputResult":
                guard surface, let s = try? e.payload["sequence"]!.uint(), s <= sequence else { return }
                releaseStatus = (try? e.payload["delivered"]!.bool()) == true ? "adapter acknowledged (not physical proof)" : "undelivered"
            default: break
            }
            changed()
        }
    }
}
