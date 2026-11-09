import Foundation
import CryptoKit
import Darwin
import LabContracts

// Generated nonsecret inputs only. No user-selected artifact paths or native data.
enum ConsoleIO {
    static let temporaryParent = "/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode"
    static func require(_ condition: Bool, _ code: String) throws {
        if !condition { throw ContractError(code) }
    }
    static func data(_ value: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .fragmentsAllowed])
    }
    static func object(_ bytes: Data) throws -> [String: Any] {
        guard let value = try JSONSerialization.jsonObject(with: bytes) as? [String: Any] else { throw ContractError("console.object") }
        return value
    }
    static func hash(_ bytes: Data) -> String { SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined() }
    static func root(_ path: String) throws -> URL {
        guard let canonical = realpath(path, nil) else { throw ContractError("console.explicitRootMissing") }
        defer { free(canonical) }
        var info = stat()
        try require(path.hasPrefix(temporaryParent + "/") && String(cString: canonical) == path &&
                    lstat(path, &info) == 0 && (info.st_mode & S_IFMT) == S_IFDIR &&
                    info.st_uid == getuid() && (info.st_mode & 0o077) == 0, "console.rootConfinement")
        return URL(fileURLWithPath: path, isDirectory: true)
    }
    static func writeNew(_ value: Any, _ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try data(value).write(to: url, options: .withoutOverwriting)
    }
    static func set(_ object: [String: Any], _ path: String, _ value: Any) -> [String: Any] {
        var result = object, parts = path.split(separator: ".").map(String.init)
        let first = parts.removeFirst()
        if parts.isEmpty { result[first] = value }
        else { result[first] = set(result[first] as! [String: Any], parts.joined(separator: "."), value) }
        return result
    }
}

struct SyntheticConfiguration {
    let root: URL
    var request: [String: Any]
    var binding: [String: Any] { request["binding"] as! [String: Any] }
    var components: [[String: Any]] { (request["baseline"] as! [String: Any])["components"] as! [[String: Any]] }
    var clone: String { binding["cloneID"] as! String }
    var runID: String { binding["runID"] as! String }
    var namespace: String { "results/\(clone)/\(runID)" }

    init(root: URL, clone: String = "clone-a") throws {
        self.root = root
        let second = clone == "clone-b", a = String(repeating: "a", count: 64)
        let binding: [String: Any] = ["runnerCodeDigest": a, "configurationDigest": a, "baselineDigest": a,
            "cloneID": clone, "hardwareID": second ? "hardware-b" : "hardware-a", "runID": "run-capture",
            "challenge": "challenge-capture", "endpointID": "endpoint-capture", "peerKeyDigest": String(repeating: second ? "c" : "b", count: 64),
            "enrollmentRevision": 1, "syntheticGUIDs": [second ? "22222222-2222-4222-8222-222222222222" : "11111111-1111-4111-8111-111111111111"]]
        var components = [[String: Any]]()
        for (index, role) in (Baseline.requiredRoles.sorted() + ["writableDisk"]).enumerated() {
            let path = "state/\(role)\(index).json", url = root.appendingPathComponent("input/\(clone)/" + path)
            let component: [String: Any] = ["schemaVersion": 1, "role": role, "cloneID": clone, "value": "synthetic-initial-\(clone)-\(index)"]
            let bytes = try ConsoleIO.data(component)
            if !FileManager.default.fileExists(atPath: url.path) { try ConsoleIO.writeNew(component, url) }
            try ConsoleIO.require(try Data(contentsOf: url) == bytes, "console.inputChanged")
            var info = stat()
            try ConsoleIO.require(lstat(url.path, &info) == 0 && (info.st_mode & S_IFMT) == S_IFREG && info.st_nlink == 1, "console.inputRegular")
            components.append(["role": role, "relativePath": path, "sha256": ConsoleIO.hash(bytes), "logicalBytes": bytes.count,
                               "allocatedBytes": UInt64(info.st_blocks) * 512, "generation": 1])
        }
        request = ["schemaVersion": 1, "evidenceClass": "model", "binding": binding,
            "baseline": ["schemaVersion": 1, "cloneID": clone, "hardwareID": binding["hardwareID"]!, "baselineDigest": a,
                         "configurationDigest": a, "shutdownState": "consistentShutdown", "components": components, "enrollmentRevision": 1, "consentRevision": 1],
            "prerequisites": [:], "capacity": ["unit": "bytes", "availableDisk": 100, "requiredDisk": 50, "diskReserve": 10,
                                                "availableRAM": 100, "requiredRAM": 50, "ramReserve": 10, "samplesComplete": true, "supported": true]]
        renew()
    }
    mutating func renew() {
        let baseline = request["baseline"] as! [String: Any]
        let provenance: [String: Any] = ["kind": "fixture", "binding": binding, "consentRevision": baseline["consentRevision"]!,
            "restoreGeneration": 1, "reference": "fixtures/approval-\(binding["enrollmentRevision"]!)-\(baseline["consentRevision"]!).json"]
        var prerequisites = [String: Any]()
        for name in ["preparation", "terms", "readiness", "signing", "consent"] {
            prerequisites[name] = ["state": "accepted", "configurationDigest": binding["configurationDigest"]!, "provenance": provenance]
        }
        prerequisites["connectivity"] = ["state": "absent", "configurationDigest": binding["configurationDigest"]!, "provenance": NSNull()]
        request["prerequisites"] = prerequisites
    }
    mutating func next(_ name: String, revision: Int) {
        for (key, prefix) in [("runID", "run-"), ("challenge", "challenge-"), ("endpointID", "endpoint-")] {
            request = ConsoleIO.set(request, "binding." + key, prefix + name)
        }
        request = ConsoleIO.set(request, "binding.enrollmentRevision", revision)
        request = ConsoleIO.set(request, "baseline.enrollmentRevision", revision)
        request = ConsoleIO.set(request, "baseline.consentRevision", revision)
        renew()
    }
    func envelope(_ operation: String, boundary: String? = nil) throws -> Data {
        try ConsoleIO.data(["schemaVersion": 1, "operation": operation, "request": request, "interruptionPoint": boundary as Any? ?? NSNull()])
    }
    func priorRed() throws {
        try ConsoleIO.writeNew(["schemaVersion": 1, "label": "fail", "note": "synthetic-prior-red"],
                               root.appendingPathComponent("inbox/\(clone)/\(runID).json"))
    }
}
