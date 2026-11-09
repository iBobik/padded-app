import Foundation
@testable import LabContracts

let hashA = String(repeating: "a", count: 64)
let hashB = String(repeating: "b", count: 64)
let guidA = "11111111-1111-4111-8111-111111111111"
let guidB = "22222222-2222-4222-8222-222222222222"

extension JSON {
    var data: Data { Data(canonical.utf8) }
    func setting(_ path: String, _ value: JSON?) -> JSON {
        let parts = path.split(separator: ".").map(String.init)
        return setting(parts, value)
    }
    private func setting(_ path: [String], _ value: JSON?) -> JSON {
        guard let first = path.first, case .object(var v) = self else { preconditionFailure("fixture path") }
        if path.count == 1 { v[first] = value }
        else { v[first] = v[first]!.setting(Array(path.dropFirst()), value) }
        return .object(v)
    }
}

enum Fixtures {
    static var binding: JSON {
        .object(["runnerCodeDigest": .string(hashA), "configurationDigest": .string(hashA), "baselineDigest": .string(hashA),
                 "cloneID": .string("clone-a"), "hardwareID": .string("hardware-a"), "runID": .string("run-a"),
                 "challenge": .string("challenge-a"), "endpointID": .string("endpoint-a"), "peerKeyDigest": .string(hashA),
                 "enrollmentRevision": .uint(1), "syntheticGUIDs": .array([.string(guidA)])])
    }
    static var baseline: JSON {
        let components = Baseline.requiredRoles.sorted().map { role in
            JSON.object(["role": .string(role), "relativePath": .string("state/" + role + ".bin"), "sha256": .string(hashA),
                         "logicalBytes": .uint(100), "allocatedBytes": .uint(64), "generation": .uint(1)])
        }
        return .object(["schemaVersion": .uint(1), "cloneID": .string("clone-a"), "hardwareID": .string("hardware-a"),
                        "baselineDigest": .string(hashA), "configurationDigest": .string(hashA), "shutdownState": .string("consistentShutdown"),
                        "components": .array(components), "enrollmentRevision": .uint(1), "consentRevision": .uint(1)])
    }
    static var request: JSON {
        let provenance: JSON = .object(["kind": .string("fixture"), "binding": binding, "consentRevision": .uint(1),
                                        "restoreGeneration": .uint(1), "reference": .string("fixtures/approval.json")])
        var p: [String: JSON] = [:]
        for name in ["preparation", "terms", "readiness", "signing", "consent"] {
            p[name] = .object(["state": .string("accepted"), "configurationDigest": .string(hashA), "provenance": provenance])
        }
        p["connectivity"] = .object(["state": .string("absent"), "configurationDigest": .string(hashA), "provenance": .null])
        return .object(["schemaVersion": .uint(1), "evidenceClass": .string("model"), "binding": binding,
                        "prerequisites": .object(p), "baseline": baseline,
                        "capacity": .object(["unit": .string("bytes"), "availableDisk": .uint(120), "requiredDisk": .uint(100),
                                             "availableRAM": .uint(120), "requiredRAM": .uint(100), "diskReserve": .uint(20),
                                             "ramReserve": .uint(20), "samplesComplete": .bool(true), "supported": .bool(true)])])
    }
    static func b(_ value: JSON = binding) throws -> Binding { try Binding.parse(value.data) }
}
