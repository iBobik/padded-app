import Foundation
import LabContracts

/// SAFE synthetic transactions, never a native runner or authorization source.
///
/// INPUT: exact {schemaVersion:1, operation, request:<unchanged request-v1>,
/// interruptionPoint:null|boundary}. Only capture/restore accept a boundary.
/// All other operation/boundary combinations refuse before filesystem mutation.
/// Native/static requests cannot enter this synthetic transaction producer.
///
/// STORAGE (all paths relative to the explicit caller-created OpenCode scratch):
/// - input/<cloneID>/<component.relativePath>: caller-created small synthetic
///   components for capture; exact JSON {schemaVersion:1,role,cloneID,value}.
///   value is a nonsecret "synthetic-" token. Every file must be inventoried.
/// - inbox/<cloneID>/<runID>.json: optional prior result to retain before reset,
///   exact {schemaVersion:1,label:pass|fail|interrupted,note:"synthetic-..."}.
///   note is ALWAYS replaced by "redacted" before any publication.
/// - clones/<cloneID>/baseline/{manifest.json,closure/...}: immutable capture.
/// - clones/<cloneID>/staging/<runID>/...: independent full-copy generations;
///   no generation is deleted or reused, even on failure/interruption.
/// - clones/<cloneID>/active.json: the sole replaceable pointer, atomically
///   published only after retained results and full staged closure validation.
/// - results/<cloneID>/<runID>/{request.json,operation.json,closure/...,prior.json,
///   journal/NN-boundary.json,receipt-<boundary>.json}: append-only. Evidence,
///   red results and interrupted snapshots never live under replaceable state.
/// - registry/<cloneID>.json: retained initial identity; locks/*.lock: flock.
///
/// Capture pins an existing caller-created complete input closure. Restore
/// copies the pin, NOT input/current writable state. Repeat uses fresh run,
/// challenge and endpoint IDs. Each successful restore invalidates authority:
/// the next mutation needs increasing enrollment AND consent revisions plus
/// renewed prerequisite references. Baseline content/identity pins cannot change.
/// Recover uses the interrupted run's exact embedded request and replays its
/// original operation idempotently; it never guesses or steals a live lock.
/// Discover is read-only, returning an evidence-v1 closure of retained receipts
/// and journals (unknown/incomplete if any run has no completed journal).
/// Contention takes a real exclusive clone lock and verifies a second open
/// cannot acquire it, recording only a synthetic contention observation.
///
/// Every stable boundary is journaled before the requested interruption. Recovery
/// resumes the next step; a published generation remains usable. fsync/rename
/// behavior here is bounded local synthetic evidence, not native crash durability.
public enum LabTransactions {
    public static let boundaries = ["started", "retentionPrepared", "retained", "staged", "validated", "published"]

    public static func runModel(_ request: Data, scratch: URL) throws -> Data {
        let command = try Command(request)
        let store = try Store(scratch)
        // Even discover requires exclusive access to its clone: no partial
        // receipt can race an in-progress publication and masquerade as final.
        let lock = try store.lock("locks/" + command.binding.cloneID + ".lock")
        return try withExtendedLifetime(lock) {
            try register(command, store)
            if command.operation == "discover" { return try discover(command, store).data }
            if command.operation == "recover" { return try recover(command, store).data }
            if command.operation == "contention" { return try contention(command, store).data }
            return try transact(command, store).data
        }
    }

    public static func validateEvidence(_ envelope: Data, root: URL) throws -> Data {
        let v = try Value.parse(envelope)
        let store = try Store(root)
        return try Evidence.validate(v, store: store)
    }

    private static func register(_ c: Command, _ s: Store) throws {
        // A short shared registry lock protects identity reservation only; full
        // copy/retention work on distinct clones proceeds independently.
        let registryLock = try s.lock("locks/registry.lock", wait: true)
        try withExtendedLifetime(registryLock) {
            try s.mkdir("registry")
            let path = "registry/" + c.binding.cloneID + ".json"
            let existing = try s.names("registry")
            try check(existing.count < 64 || existing.contains(c.binding.cloneID + ".json"), "registry.bound")
            for name in existing {
                let bytes = try s.read("registry/" + name)
                let other = try Binding.parse(bytes)
                if other.cloneID == c.binding.cloneID {
                    try check(pin(try Value.parse(bytes)) == pin(c.bindingValue), "identity.pinChanged")
                } else {
                    try EnrollmentHistory.independentClones(other, c.binding, writableNamespaceA: "clones/" + other.cloneID, writableNamespaceB: c.clone)
                }
            }
            if !(try s.exists(path)) {
                try check(c.operation == "capture", "identity.notCaptured")
                try s.writeNew(path, c.bindingValue.data)
            }
        }
    }

    private static func pin(_ v: Value) -> Value {
        guard case .object(var d) = v else { return v }
        for k in ["runID", "challenge", "endpointID", "enrollmentRevision"] { d.removeValue(forKey: k) }
        return .object(d)
    }
    private static func contentPin(_ v: Value) -> Value {
        guard case .object(var d) = v else { return v }
        for k in ["enrollmentRevision", "consentRevision"] { d.removeValue(forKey: k) }
        return .object(d)
    }
    private static func ensure(_ s: Store, _ path: String, _ data: Data) throws {
        if try s.exists(path) { try check(try s.read(path) == data, "journal.existingMismatch") }
        else { try s.writeNew(path, data) }
    }
    private static func event(_ c: Command, _ boundary: String) -> Value {
        .object(["schemaVersion": .number(1), "boundary": .string(boundary), "operation": .string(c.operation), "binding": c.bindingValue])
    }
    private static func operationRecord(_ c: Command) -> Value {
        .object(["schemaVersion": .number(1), "operation": .string(c.operation), "binding": c.bindingValue])
    }
    private static func recordedOperation(_ s: Store, _ namespace: String, binding: Value) throws -> String {
        let v = try Value.parse(s.read(namespace + "/operation.json")).object("schemaVersion operation binding")
        try check(v["schemaVersion"] == .number(1) && v["binding"] == binding, "journal.operationBinding")
        let op = try v["operation"]!.text()
        try check(["capture", "restore", "contention"].contains(op), "journal.operation")
        return op
    }
    private static func eventPath(_ c: Command, _ boundary: String) -> String {
        let index = boundaries.firstIndex(of: boundary) ?? 6
        return c.namespace + "/journal/0" + String(index) + "-" + boundary + ".json"
    }
    private static func has(_ c: Command, _ s: Store, _ boundary: String) throws -> Bool { try s.exists(eventPath(c, boundary)) }

    private static func fresh(_ c: Command, _ s: Store) throws {
        try s.mkdir("results/" + c.binding.cloneID)
        let runs = try s.names("results/" + c.binding.cloneID)
        try check(runs.count < 128, "transaction.runBound")
        var latestRevision: UInt64 = 0, latestConsent: UInt64 = 0
        var renew = false
        var usedReferences = Set<String>()
        for run in runs {
            let ns = "results/" + c.binding.cloneID + "/" + run
            let prior = try Value.parse(s.read(ns + "/request.json"))
            let r = try prior.object("schemaVersion evidenceClass binding prerequisites capacity baseline")
            let b = try Binding.parse(r["binding"]!.data)
            try check(c.binding.runID != b.runID && c.binding.challenge != b.challenge && c.binding.endpointID != b.endpointID, "authority.replay")
            let priorBaseline = try r["baseline"]!.object("schemaVersion cloneID hardwareID baselineDigest configurationDigest shutdownState components enrollmentRevision consentRevision")
            latestRevision = max(latestRevision, b.enrollmentRevision)
            latestConsent = max(latestConsent, try priorBaseline["consentRevision"]!.uint())
            // An unfinished operation must be recovered explicitly, not hidden
            // by a later run. Red failure snapshots remain discoverable.
            try check(try s.exists(ns + "/journal/06-completed.json"), "transaction.recoveryRequired")
            let op = try recordedOperation(s, ns, binding: r["binding"]!)
            let completed = try Value.parse(s.read(ns + "/journal/06-completed.json")).object("schemaVersion boundary operation binding")
            try check(completed["operation"] == .string(op) && completed["binding"] == r["binding"]!, "journal.historyChanged")
            if op == "restore" {
                renew = true
                let prereqs = try r["prerequisites"]!.object("preparation terms readiness signing consent connectivity")
                for (_, p) in prereqs {
                    let pp = try p.object("state configurationDigest provenance")
                    if case .object(let provenance) = pp["provenance"] { usedReferences.insert(try provenance["reference"]!.text()) }
                }
            }
        }
        if renew {
            try check(c.binding.enrollmentRevision > latestRevision && c.consentRevision > latestConsent, "authority.restoreInvalidated")
            for (_, p) in c.prerequisites {
                let pp = try p.object("state configurationDigest provenance")
                if case .object(let provenance) = pp["provenance"] {
                    try check(!usedReferences.contains(try provenance["reference"]!.text()), "authority.referencesNotRenewed")
                }
            }
        } else {
            try check(c.binding.enrollmentRevision >= latestRevision && c.consentRevision >= latestConsent, "authority.rollback")
        }
    }

    private static func closure(_ c: Command, _ s: Store, at prefix: String) throws -> [(String, Data)] {
        let all = try s.regularFiles(prefix)
        let expected = c.components.map { prefix + "/" + $0.path }
        try check(Set(all) == Set(expected), "baseline.effectiveInventory")
        var result = [(String, Data)](), total = 0
        for component in c.components {
            let data = try s.read(prefix + "/" + component.path, limit: 65_536)
            total += data.count
            try check(total <= 8_388_608 && data.count == component.length && digestBytes(data) == component.digest, "baseline.integrity")
            try check(try s.allocatedBytes(prefix + "/" + component.path) == component.allocated, "baseline.allocatedBytes")
            let value = try Value.parse(data)
            try Evidence.validateArtifact(value)
            let v = try value.object("schemaVersion role cloneID value")
            try check(v["role"] == .string(component.role) && v["cloneID"] == .string(c.binding.cloneID), "baseline.siblingComponent")
            result.append((component.path, data))
        }
        _ = try Baseline.validateInventory(c.baseline.data, attachedWritableDisks: Set(c.components.filter { $0.role == "writableDisk" }.map(\.path)), cloneID: c.binding.cloneID, hardwareID: c.binding.hardwareID)
        return result
    }

    private static func transact(_ c: Command, _ s: Store, resuming: Bool = false) throws -> Value {
        if !resuming {
            try fresh(c, s)
            if c.operation == "capture" { try check(!(try s.exists(c.clone + "/baseline/manifest.json")), "baseline.alreadyCaptured") }
            else {
                let pinned = try Value.parse(s.read(c.clone + "/baseline/manifest.json"))
                try check(contentPin(pinned) == contentPin(c.baseline), "baseline.pinChanged")
            }
            try s.mkdir(c.namespace + "/journal")
            try s.writeNew(c.namespace + "/request.json", c.request.data)
            try s.writeNew(c.namespace + "/operation.json", operationRecord(c).data)
        }
        do {
            for boundary in boundaries + ["completed"] {
                if try has(c, s, boundary) { continue }
                switch boundary {
                case "started": break
                case "retentionPrepared":
                    // Parse/redact before any replaceable state is touched.
                    try s.mkdir("inbox/" + c.binding.cloneID)
                    let inbox = "inbox/" + c.binding.cloneID + "/" + c.binding.runID + ".json"
                    if try s.exists(inbox) {
                        let report = try Value.parse(s.read(inbox, limit: 65_536)).object("schemaVersion label note")
                        try check(report["schemaVersion"] == .number(1) && ["pass", "fail", "interrupted"].contains(try report["label"]!.text()), "redaction.report")
                        let note = try report["note"]!.text()
                        try check(note.hasPrefix("synthetic-") && token(note), "redaction.undeclaredPayload")
                        let redacted = Value.object(["schemaVersion": .number(1), "label": report["label"]!, "note": .string("redacted")])
                        try ensure(s, c.namespace + "/prior.json", redacted.data)
                    }
                case "retained":
                    let source = c.operation == "capture" ? "input/" + c.binding.cloneID : c.clone + "/baseline/closure"
                    for (path, bytes) in try closure(c, s, at: source) { try ensure(s, c.namespace + "/closure/" + path, bytes) }
                    try ensure(s, c.namespace + "/manifest.json", c.baseline.data)
                    _ = try closure(c, s, at: c.namespace + "/closure")
                    // Prior red/failed/interrupted receipts must still validate;
                    // corrupt retention blocks replacement, never overwrites it.
                    for run in try s.names("results/" + c.binding.cloneID) where run != c.binding.runID {
                        let prefix = "results/" + c.binding.cloneID + "/" + run
                        for name in try s.names(prefix) where name.hasPrefix("receipt-") {
                            _ = try Evidence.validate(Value.parse(s.read(prefix + "/" + name)), store: s)
                        }
                    }
                case "staged":
                    for (path, bytes) in try closure(c, s, at: c.namespace + "/closure") { try ensure(s, c.clone + "/staging/" + c.binding.runID + "/" + path, bytes) }
                    if c.operation == "capture" {
                        for (path, bytes) in try closure(c, s, at: c.namespace + "/closure") { try ensure(s, c.clone + "/baseline/closure/" + path, bytes) }
                        try ensure(s, c.clone + "/baseline/manifest.json", c.baseline.data)
                    }
                case "validated":
                    _ = try closure(c, s, at: c.clone + "/staging/" + c.binding.runID)
                    _ = try closure(c, s, at: c.clone + "/baseline/closure")
                case "published":
                    // Recheck immediately before the only readiness publication.
                    _ = try closure(c, s, at: c.clone + "/staging/" + c.binding.runID)
                    let pointer = c.clone + "/active.json"
                    let generation = "staging/" + c.binding.runID
                    let alreadyPublished = try s.exists(pointer) ? try Value.parse(s.read(pointer)).text() == generation : false
                    if !alreadyPublished {
                        try s.publishPointer(pointer, generation: generation, nonce: c.binding.runID)
                    }
                case "completed":
                    _ = try closure(c, s, at: c.clone + "/staging/" + c.binding.runID)
                    _ = try closure(c, s, at: c.clone + "/baseline/closure")
                    try check(try Value.parse(s.read(c.clone + "/active.json")).text() == "staging/" + c.binding.runID, "transaction.publicationMissing")
                default: throw ContractError("journal.boundary")
                }
                try ensure(s, eventPath(c, boundary), event(c, boundary).data)
                if c.interruption == boundary {
                    let category = boundary == "started" ? "run" : ["retentionPrepared", "retained"].contains(boundary) ? "retention" : "restore"
                    return try receipt(c, s, boundary: boundary, interruption: category)
                }
            }
            return try receipt(c, s, boundary: "completed")
        } catch {
            // Never include filesystem error descriptions or payload contents.
            // Best-effort red snapshot cannot mask the original stable refusal.
            try? ensure(s, eventPath(c, "failed"), event(c, "failed").data)
            _ = try? receipt(c, s, boundary: "failed", failed: true)
            if let e = error as? ContractError { throw e }
            throw ContractError("transaction.ioFailure")
        }
    }

    private static func receipt(_ c: Command, _ s: Store, boundary: String, interruption: String = "none", failed: Bool = false) throws -> Value {
        let files = try s.regularFiles(c.namespace).filter { !$0.contains("/receipt-") }
        let records = try files.map { fileRecord($0, try s.read($0)) }
        let success = boundary == "completed" ? ["fullShutdownClosure", "retainedResults"] : []
        let value = try Evidence.make(request: c.request, operation: c.operation, files: records, journal: eventPath(c, boundary), namespace: c.namespace, interruption: interruption, successful: success, failed: failed)
        _ = try Evidence.validate(value, store: s)
        try ensure(s, c.namespace + "/receipt-" + boundary + ".json", value.data)
        return value
    }

    private static func recover(_ c: Command, _ s: Store) throws -> Value {
        let request = try Value.parse(s.read(c.namespace + "/request.json"))
        try check(request == c.request, "recovery.wrongRequest")
        let operation = try recordedOperation(s, c.namespace, binding: c.bindingValue)
        try check(["capture", "restore"].contains(operation), "recovery.operation")
        let original = try Command(Value.object(["schemaVersion": .number(1), "operation": .string(operation), "request": request, "interruptionPoint": .null]).data)
        // Validate the event chain; don't treat a stray later event as complete.
        var missing = false
        for boundary in boundaries + ["completed"] {
            if try has(original, s, boundary) {
                try check(!missing && (try Value.parse(s.read(eventPath(original, boundary)))) == event(original, boundary), "recovery.journalOrder")
            } else { missing = true }
        }
        return try transact(original, s, resuming: true)
    }

    private static func discover(_ c: Command, _ s: Store) throws -> Value {
        let prefix = "results/" + c.binding.cloneID
        let runs = try s.names(prefix)
        var all = [Value](), incomplete = false
        for run in runs {
            let ns = prefix + "/" + run
            if !(try s.exists(ns + "/journal/06-completed.json")) { incomplete = true }
            for path in try s.regularFiles(ns) {
                let data = try s.read(path)
                if path.contains("/receipt-") { _ = try Evidence.validate(Value.parse(data), store: s) }
                all.append(fileRecord(path, data))
            }
        }
        // Read-only: discover an already existing run; no artificial new receipt
        // or journal is fabricated to make discovery look like a completed run.
        try check(runs.contains(c.binding.runID), "discovery.runMissing")
        let candidates = try s.names(c.namespace + "/journal")
        guard let last = candidates.last else { throw ContractError("discovery.journalMissing") }
        return try Evidence.make(request: c.request, operation: "discover", files: all, journal: c.namespace + "/journal/" + last, namespace: c.namespace, interruption: incomplete ? "run" : "none", successful: incomplete ? [] : ["retainedResults"])
    }

    private static func contention(_ c: Command, _ s: Store) throws -> Value {
        do {
            let unexpected = try s.lock("locks/" + c.binding.cloneID + ".lock")
            withExtendedLifetime(unexpected) {}
            throw ContractError("lock.positiveControlFailed")
        } catch let e as ContractError { try check(e.description == "lock.busyOrUnsafe", "lock.positiveControlFailed") }
        try fresh(c, s)
        try s.mkdir(c.namespace + "/journal")
        try s.writeNew(c.namespace + "/request.json", c.request.data)
        try s.writeNew(c.namespace + "/operation.json", operationRecord(c).data)
        try s.writeNew(eventPath(c, "completed"), event(c, "contentionRefused").data)
        return try receipt(c, s, boundary: "completed")
    }
}

private struct Component {
    let path, role, digest: String
    let length, allocated: UInt64
}
private struct Command {
    let operation: String, interruption: String?
    let request, bindingValue, baseline: Value
    let binding: Binding
    let consentRevision: UInt64
    let components: [Component]
    let prerequisites: [String: Value]
    var clone: String { "clones/" + binding.cloneID }
    var namespace: String { "results/" + binding.cloneID + "/" + binding.runID }
    init(_ data: Data) throws {
        let c = try Value.parse(data).object("schemaVersion operation request interruptionPoint")
        try check(c["schemaVersion"] == .number(1), "transaction.version")
        operation = try c["operation"]!.text()
        try check(["capture", "restore", "recover", "discover", "contention"].contains(operation), "transaction.operation")
        interruption = c["interruptionPoint"] == .null ? nil : try c["interruptionPoint"]!.text()
        if let point = interruption { try check(["capture", "restore"].contains(operation) && LabTransactions.boundaries.contains(point), "transaction.interruption") }
        request = c["request"]!
        let evaluated = try Value.parse(LabContracts.evaluate(request.data)).object("schemaVersion state reasons binding")
        let r = try request.object("schemaVersion evidenceClass binding prerequisites capacity baseline")
        try check(r["evidenceClass"] == .string("model"), "transaction.modelOnly")
        try check(evaluated["state"] == .string("modelAllowed"), "transaction.prerequisiteRefused")
        try noSensitiveText(request)
        bindingValue = r["binding"]!; binding = try Binding.parse(bindingValue.data)
        baseline = r["baseline"]!
        let b = try baseline.object("schemaVersion cloneID hardwareID baselineDigest configurationDigest shutdownState components enrollmentRevision consentRevision")
        consentRevision = try b["consentRevision"]!.uint()
        prerequisites = try r["prerequisites"]!.object("preparation terms readiness signing consent connectivity")
        // Synthetic producer is disconnected-only. Enabled connectivity remains
        // a validator branch, never an operation that opens a channel.
        let connectivity = try prerequisites["connectivity"]!.object("state configurationDigest provenance")
        try check(connectivity["state"] == .string("absent"), "transaction.disconnectedOnly")
        components = try b["components"]!.list().map {
            let x = try $0.object("role relativePath sha256 logicalBytes allocatedBytes generation")
            let length = try x["logicalBytes"]!.uint(), allocated = try x["allocatedBytes"]!.uint()
            try check(length <= 65_536 && allocated <= 1_048_576, "baseline.syntheticBound")
            return Component(path: try x["relativePath"]!.text(), role: try x["role"]!.text(), digest: try x["sha256"]!.text(), length: length, allocated: allocated)
        }
        try check(components.reduce(UInt64(0)) { $0 + $1.length } <= 8_388_608, "baseline.syntheticBound")
    }
}
