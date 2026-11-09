import Foundation
import Darwin
@testable import LabTransactions
import LabContracts

final class LockedOutcomes {
    private let lock = NSLock()
    private var storage = [Bool]()
    func record(_ value: Bool) { lock.lock(); defer { lock.unlock() }; storage.append(value) }
    var values: [Bool] { lock.lock(); defer { lock.unlock() }; return storage }
}

extension Value {
    func setting(_ key: String, _ value: Value?) -> Value {
        var parts = key.split(separator: ".").map(String.init)
        let first = parts.removeFirst()
        guard case .object(var d) = self else { preconditionFailure("fixture key") }
        if parts.isEmpty { d[first] = value }
        else { d[first] = d[first]!.setting(parts.joined(separator: "."), value) }
        return .object(d)
    }
    var dictionary: [String: Value] { if case .object(let d) = self { return d }; preconditionFailure("fixture object") }
    var elements: [Value] { if case .array(let d) = self { return d }; preconditionFailure("fixture array") }
}

final class Fixture {
    let root: URL
    let clone: String
    let hardware: String
    let guid: String
    var request: Value
    init(_ name: String, clone: String = "clone-a", hardware: String = "hardware-a", key: String = String(repeating: "b", count: 64), guid: String = "11111111-1111-4111-8111-111111111111", root supplied: URL? = nil, disks: Int = 2) throws {
        guard let parent = ProcessInfo.processInfo.environment["LAB_TRANSACTION_ARTIFACTS"] else { throw ContractError("test.explicitRootRequired") }
        root = supplied ?? URL(fileURLWithPath: parent).appendingPathComponent(name + "-" + UUID().uuidString)
        self.clone = clone; self.hardware = hardware; self.guid = guid
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let store = try Store(root)
        var components = [Value]()
        let roles = Baseline.requiredRoles.sorted() + Array(repeating: "writableDisk", count: disks - 1)
        for (index, role) in roles.enumerated() {
            let path = "state/" + role + String(index) + ".json"
            let bytes = Value.object(["schemaVersion": .number(1), "role": .string(role), "cloneID": .string(clone), "value": .string("synthetic-initial-" + clone + "-" + String(index))]).data
            try store.writeNew("input/" + clone + "/" + path, bytes)
            components.append(.object(["role": .string(role), "relativePath": .string(path), "sha256": .string(digestBytes(bytes)), "logicalBytes": .number(UInt64(bytes.count)), "allocatedBytes": .number(try store.allocatedBytes("input/" + clone + "/" + path)), "generation": .number(1)]))
        }
        let a = String(repeating: "a", count: 64)
        let binding: Value = .object(["runnerCodeDigest": .string(a), "configurationDigest": .string(a), "baselineDigest": .string(a), "cloneID": .string(clone), "hardwareID": .string(hardware), "runID": .string("run-capture"), "challenge": .string("challenge-capture"), "endpointID": .string("endpoint-capture"), "peerKeyDigest": .string(key), "enrollmentRevision": .number(1), "syntheticGUIDs": strings([guid])])
        let baseline: Value = .object(["schemaVersion": .number(1), "cloneID": .string(clone), "hardwareID": .string(hardware), "baselineDigest": .string(a), "configurationDigest": .string(a), "shutdownState": .string("consistentShutdown"), "components": .array(components), "enrollmentRevision": .number(1), "consentRevision": .number(1)])
        request = .object(["schemaVersion": .number(1), "evidenceClass": .string("model"), "binding": binding, "baseline": baseline, "prerequisites": .object([:]), "capacity": .object(["unit": .string("bytes"), "availableDisk": .number(100), "requiredDisk": .number(50), "diskReserve": .number(10), "availableRAM": .number(100), "requiredRAM": .number(50), "ramReserve": .number(10), "samplesComplete": .bool(true), "supported": .bool(true)])])
        renewReferences()
    }
    func renewReferences() {
        let b = request.dictionary["binding"]!, baseline = request.dictionary["baseline"]!.dictionary
        let revision = b.dictionary["enrollmentRevision"]!, consent = baseline["consentRevision"]!
        let reference = "fixtures/approval-" + revision.canonical + "-" + consent.canonical + ".json"
        let provenance: Value = .object(["kind": .string("fixture"), "binding": b, "consentRevision": consent, "restoreGeneration": .number(1), "reference": .string(reference)])
        var prerequisites = [String: Value]()
        for name in ["preparation", "terms", "readiness", "signing", "consent"] {
            prerequisites[name] = .object(["state": .string("accepted"), "configurationDigest": b.dictionary["configurationDigest"]!, "provenance": provenance])
        }
        prerequisites["connectivity"] = .object(["state": .string("absent"), "configurationDigest": b.dictionary["configurationDigest"]!, "provenance": .null])
        request = request.setting("prerequisites", .object(prerequisites))
    }
    func next(_ run: String, revision: UInt64? = nil) {
        for (key, prefix) in [("runID", "run-"), ("challenge", "challenge-"), ("endpointID", "endpoint-")] { request = request.setting("binding." + key, .string(prefix + run)) }
        if let revision = revision {
            request = request.setting("binding.enrollmentRevision", .number(revision)).setting("baseline.enrollmentRevision", .number(revision)).setting("baseline.consentRevision", .number(revision))
        }
        renewReferences()
    }
    func envelope(_ op: String, _ point: String? = nil) -> Value {
        .object(["schemaVersion": .number(1), "operation": .string(op), "request": request, "interruptionPoint": point.map(Value.string) ?? .null])
    }
    @discardableResult func run(_ op: String, _ point: String? = nil) throws -> Value {
        try Value.parse(LabTransactions.runModel(envelope(op, point).data, scratch: root))
    }
    var components: [Value] { request.dictionary["baseline"]!.dictionary["components"]!.elements }
    var namespace: String { "results/" + clone + "/" + (try! request.dictionary["binding"]!.dictionary["runID"]!.text()) }
    func store() throws -> Store { try Store(root) }
    func overwrite(_ path: String, _ data: Data) throws { try data.write(to: root.appendingPathComponent(path)) }
    func active() throws -> String { try Value.parse(store().read("clones/" + clone + "/active.json")).text() }
    func activeData() throws -> [Data] {
        let active = try active()
        return try components.map { try store().read("clones/" + clone + "/" + active + "/" + $0.dictionary["relativePath"]!.text()) }
    }
    func report(_ label: String, note: String = "synthetic-normal") throws {
        try store().writeNew("inbox/" + clone + "/" + request.dictionary["binding"]!.dictionary["runID"]!.text() + ".json", Value.object(["schemaVersion": .number(1), "label": .string(label), "note": .string(note)]).data)
    }
    func evaluation(_ evidence: Value) throws -> String {
        try Value.parse(LabTransactions.validateEvidence(evidence.data, root: root)).dictionary["state"]!.text()
    }
    // Deliberately labelled model construction for parser positive controls,
    // not a producer claim that missing native observations happened.
    func completeModel(_ evidence: Value) -> Value {
        var e = evidence.setting("status", .string("pass"))
        e = e.setting("cases", .array(evidence.dictionary["cases"]!.elements.map { item in
            item.setting("observed", .string("pass")).setting("result", .string("pass")).setting("controlReferences", item.dictionary["outputReferences"]!)
        }))
        return e
    }
}
