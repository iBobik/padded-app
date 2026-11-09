import Foundation
import XCTest
@testable import LabContracts

final class ContractTests: XCTestCase {
    func evaluation(_ request: JSON) throws -> [String: JSON] {
        try JSON.parse(LabContracts.evaluate(request.data)).object("schemaVersion state reasons binding")
    }
    func state(_ request: JSON) throws -> String { try evaluation(request)["state"]!.text() }
    func blocked(_ request: JSON, _ code: String) throws {
        let e = try evaluation(request)
        XCTAssertEqual(e["state"], .string("blocked"))
        XCTAssertTrue(try e["reasons"]!.list().contains(.string(code)), code)
    }
    func history() throws -> EnrollmentHistory {
        var h = EnrollmentHistory(); let b = try Fixtures.b()
        try h.enroll(b, expected: b, retainedHighWatermark: 0, approvalReference: "authority/first.json", consentReference: "consent/first.json")
        return h
    }

    func testPositiveCanonicalSeamAndNativeNeverAuthorized() throws {
        let request = Fixtures.request
        XCTAssertEqual(try state(request), "modelAllowed")
        XCTAssertEqual(try evaluation(request)["reasons"], .array([]))
        let canonical = try LabContracts.validateBaseline(Fixtures.baseline.data)
        XCTAssertEqual(canonical, try LabContracts.validateBaseline(canonical))
        for kind in ["static", "native"] {
            let e = try evaluation(request.setting("evidenceClass", .string(kind)))
            XCTAssertEqual(e["state"], .string("nativeUnverified"))
            XCTAssertEqual(try e["reasons"]!.list().count, 2)
        }
        // Retained test-generated fixture/output bytes, explicitly model only.
        if let path = ProcessInfo.processInfo.environment["LAB_CONTRACT_ARTIFACTS"] {
            let root = URL(fileURLWithPath: path, isDirectory: true)
            try request.data.write(to: root.appendingPathComponent("request-model.json"), options: .withoutOverwriting)
            try canonical.write(to: root.appendingPathComponent("baseline-model.json"), options: .withoutOverwriting)
            try LabContracts.evaluate(request.data).write(to: root.appendingPathComponent("evaluation-model.json"), options: .withoutOverwriting)
            try LabContracts.evaluate(request.setting("evidenceClass", .string("native")).data).write(to: root.appendingPathComponent("evaluation-native-unverified.json"), options: .withoutOverwriting)
        }
    }

    func testStrictDuplicateDecodedKeysAndMalformedBounds() throws {
        let bad = ["{\"x\":1,\"x\":2}", "{\"x\":1,\"\\u0078\":2}", "{\"a\":{\"x\":1,\"x\":2}}", "{\"x\":1,}",
                   "[1,]", "01", "1.0", "1e0", "-1", "18446744073709551616", "true false", "\"\\uD800\"", "\"\n\"", "", "\"\\q\"",
                   String(repeating: "[", count: 34) + "1" + String(repeating: "]", count: 34),
                   "\"" + String(repeating: "a", count: 4097) + "\"", "[" + Array(repeating: "1", count: 4097).joined(separator: ",") + "]"]
        for text in bad { XCTAssertThrowsError(try JSON.parse(Data(text.utf8)), text.prefix(80).description) }
        XCTAssertThrowsError(try JSON.parse(Data(repeating: 32, count: 1_048_577)))
        XCTAssertEqual(try JSON.parse(Data("18446744073709551615".utf8)), .uint(UInt64.max))
        XCTAssertEqual(try JSON.parse(Data("{\"x\":\"\\u0061\"}".utf8)), .object(["x": .string("a")]))
    }

    func testExactFieldsVersionsAndTypesNeverDefault() throws {
        for path in ["schemaVersion", "evidenceClass", "binding", "prerequisites", "capacity", "baseline",
                     "binding.cloneID", "binding.syntheticGUIDs", "prerequisites.terms.state", "capacity.samplesComplete", "baseline.components"] {
            XCTAssertThrowsError(try LabContracts.evaluate(Fixtures.request.setting(path, nil).data), path)
        }
        for (path, value) in [("extra", JSON.bool(true)), ("binding.displayName", .string("same-name")),
                               ("baseline.extra", .uint(1)), ("capacity.extra", .uint(1)), ("prerequisites.terms.extra", .uint(1)),
                               ("schemaVersion", .uint(2)), ("baseline.schemaVersion", .uint(2)), ("schemaVersion", .bool(true)),
                               ("capacity.requiredDisk", .bool(true)), ("capacity.samplesComplete", .uint(1)),
                               ("binding.enrollmentRevision", .string("1")), ("binding.runID", .null),
                               ("prerequisites.terms.provenance.kind", .string("trusted")), ("prerequisites.terms.state", .string("pass")),
                               ("evidenceClass", .string("pass")), ("capacity.unit", .string("GB"))] {
            XCTAssertThrowsError(try LabContracts.evaluate(Fixtures.request.setting(path, value).data), path)
        }
        for guid in ["", "unknown", "00000000-0000-0000-0000-000000000000"] {
            XCTAssertThrowsError(try Fixtures.b(Fixtures.binding.setting("syntheticGUIDs", .array([.string(guid)]))))
        }
        XCTAssertThrowsError(try Fixtures.b(Fixtures.binding.setting("syntheticGUIDs", .array([]))))
        XCTAssertThrowsError(try Fixtures.b(Fixtures.binding.setting("peerKeyDigest", .string(hashA.uppercased()))))
    }

    func testPrerequisiteMissingDeniedRevokedUnknownAndDisconnectedDefault() throws {
        for name in ["preparation", "terms", "readiness", "signing", "consent", "connectivity"] {
            for s in ["missing", "denied", "revoked", "unknown"] {
                let q = Fixtures.request.setting("prerequisites.\(name).state", .string(s))
                if s == "unknown" { XCTAssertEqual(try state(q), "unknown") }
                else { try blocked(q, "\(name).\(s)") }
            }
        }
        XCTAssertEqual(try state(Fixtures.request), "modelAllowed")
        try blocked(Fixtures.request.setting("prerequisites.connectivity.state", .string("accepted")), "connectivity.missingProvenance")
        try blocked(Fixtures.request.setting("prerequisites.consent.provenance", .null), "consent.missingProvenance")
        try blocked(Fixtures.request.setting("prerequisites.terms.state", .string("unknown")).setting("prerequisites.preparation.state", .string("denied")), "preparation.denied")
    }

    func testEveryBindingAndRestoreChangeInvalidatesAllAffectedEvidence() throws {
        let changes: [(String, JSON)] = [("runnerCodeDigest", .string(hashB)), ("configurationDigest", .string(hashB)),
            ("baselineDigest", .string(hashB)), ("cloneID", .string("same-display-name-other-clone")), ("hardwareID", .string("hardware-b")),
            ("runID", .string("old-run")), ("challenge", .string("old-challenge")), ("endpointID", .string("old-endpoint")),
            ("peerKeyDigest", .string(hashB)), ("enrollmentRevision", .uint(2)), ("syntheticGUIDs", .array([.string(guidB)]))]
        for name in ["preparation", "terms", "readiness", "signing", "consent"] {
            for (field, value) in changes {
                try blocked(Fixtures.request.setting("prerequisites.\(name).provenance.binding.\(field)", value), "\(name).staleEvidence")
            }
            for field in ["consentRevision", "restoreGeneration"] {
                try blocked(Fixtures.request.setting("prerequisites.\(name).provenance.\(field)", .uint(2)), "\(name).staleEvidence")
            }
            try blocked(Fixtures.request.setting("prerequisites.\(name).configurationDigest", .string(hashB)), "\(name).configurationChanged")
        }
        try blocked(Fixtures.request.setting("binding.cloneID", .string("same-display-name-other-clone")), "baseline.identityMismatch")
        try blocked(Fixtures.request.setting("baseline.enrollmentRevision", .uint(2)), "baseline.bindingMismatch")
    }

    func testExactCapacityBelowAtAboveAndOverflow() throws {
        for axis in ["Disk", "RAM"] {
            for (n, expected) in [(UInt64(119), "blocked"), (120, "modelAllowed"), (121, "modelAllowed")] {
                XCTAssertEqual(try state(Fixtures.request.setting("capacity.available\(axis)", .uint(n))), expected)
            }
        }
        try blocked(Fixtures.request.setting("capacity.requiredDisk", .uint(UInt64.max)), "capacity.diskOverflow")
        try blocked(Fixtures.request.setting("capacity.requiredRAM", .uint(UInt64.max)), "capacity.ramOverflow")
        try blocked(Fixtures.request.setting("capacity.supported", .bool(false)), "capacity.unsupported")
        XCTAssertEqual(try state(Fixtures.request.setting("capacity.samplesComplete", .bool(false))), "unknown")
        let gb = try Capacity.bytes(1, unit: .GB), gib = try Capacity.bytes(1, unit: .GiB)
        XCTAssertEqual(gb, 1_000_000_000); XCTAssertEqual(gib, 1_073_741_824)
        let q = Fixtures.request.setting("capacity.requiredDisk", .uint(gib)).setting("capacity.diskReserve", .uint(0))
        XCTAssertEqual(try state(q.setting("capacity.availableDisk", .uint(gib - 1))), "blocked")
        XCTAssertEqual(try state(q.setting("capacity.availableDisk", .uint(gib))), "modelAllowed")
        XCTAssertThrowsError(try Capacity.bytes(UInt64.max, unit: .GiB))
        XCTAssertThrowsError(try Capacity.sum([UInt64.max, 1]))
    }

    func testMeasuredCapacitySeparatesMinimumsConfiguredPeaksInventoryAndReserve() throws {
        func plan(sample: Bool = true, peak: UInt64? = 20, configured: UInt64 = 40, supported: Bool = true) -> Capacity.Plan {
            let usage = Capacity.DiskUsage(logicalBytes: 1000, allocatedBytes: 10)
            return Capacity.Plan(imageMinimumDisk: 30, imageMinimumRAM: 30, configuredDisk: configured, configuredRAM: configured,
                measuredWorkloadDiskPeak: peak, measuredWorkloadRAMPeak: peak, measuredHostRAMPeak: 5,
                restoreMedia: [usage], fullCopies: [usage, usage], stagingOverlap: [usage], logs: [usage], caches: [usage], results: [usage],
                diskReserve: 10, ramReserve: 10, supported: supported, samplesComplete: sample)
        }
        let a = try Capacity.assess(plan(), availableDisk: 100, availableRAM: 55)
        XCTAssertEqual(a.state, "modelAllowed"); XCTAssertEqual(a.requiredDisk, 100); XCTAssertEqual(a.requiredRAM, 55)
        XCTAssertEqual(a.logicalInventory, 7000); XCTAssertEqual(a.allocatedInventory, 70)
        XCTAssertEqual(try Capacity.assess(plan(), availableDisk: 99, availableRAM: 55).state, "blocked")
        XCTAssertEqual(try Capacity.assess(plan(), availableDisk: 100, availableRAM: 54).state, "blocked")
        XCTAssertEqual(try Capacity.assess(plan(sample: false), availableDisk: 100, availableRAM: 55).state, "unknown")
        XCTAssertEqual(try Capacity.assess(plan(peak: nil), availableDisk: 100, availableRAM: 55).state, "unknown")
        XCTAssertEqual(try Capacity.assess(plan(configured: 29), availableDisk: 100, availableRAM: 55).state, "blocked")
        XCTAssertEqual(try Capacity.assess(plan(supported: false), availableDisk: 100, availableRAM: 55).state, "blocked")
        XCTAssertEqual(try Capacity.assess(plan(peak: 41), availableDisk: 100, availableRAM: 55).state, "blocked")
    }

    func testCompleteInventoryEveryRoleAllDisksAndGeneration() throws {
        let b = Fixtures.baseline
        let components = try b.object("schemaVersion cloneID hardwareID baselineDigest configurationDigest shutdownState components enrollmentRevision consentRevision")["components"]!.list()
        for index in components.indices {
            var missing = components; missing.remove(at: index)
            XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("components", .array(missing)).data))
            var mixed = components; mixed[index] = mixed[index].setting("generation", .uint(2))
            XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("components", .array(mixed)).data))
        }
        let disks: Set<String> = ["state/writableDisk.bin"]
        XCTAssertNoThrow(try Baseline.validateInventory(b.data, attachedWritableDisks: disks, cloneID: "clone-a", hardwareID: "hardware-a"))
        XCTAssertThrowsError(try Baseline.validateInventory(b.data, attachedWritableDisks: disks.union(["state/extra.bin"]), cloneID: "clone-a", hardwareID: "hardware-a"))
        let extra = components.first!.setting("role", .string("writableDisk")).setting("relativePath", .string("state/extra.bin"))
        let two = b.setting("components", .array(components + [extra]))
        XCTAssertNoThrow(try Baseline.validateInventory(two.data, attachedWritableDisks: disks.union(["state/extra.bin"]), cloneID: "clone-a", hardwareID: "hardware-a"))
        XCTAssertThrowsError(try Baseline.validateInventory(two.data, attachedWritableDisks: disks, cloneID: "clone-a", hardwareID: "hardware-a"))
        XCTAssertThrowsError(try Baseline.validateInventory(b.data, attachedWritableDisks: disks, cloneID: "clone-b", hardwareID: "hardware-b"))
        for state in ["running", "interrupted", "memorySave", "overlayOnly", "unknown"] {
            XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("shutdownState", .string(state)).data))
        }
    }

    func testBaselinePathDigestTypesDuplicatesAndRegularFileClaims() throws {
        let b = Fixtures.baseline
        var c = try b.object("schemaVersion cloneID hardwareID baselineDigest configurationDigest shutdownState components enrollmentRevision consentRevision")["components"]!.list()
        for path in ["/tmp/a", "../escape", "a/../b", "a//b", "a/./b", "a/", "a\\b", "file:///tmp/a", "a\u{0}b"] {
            var bad = c; bad[0] = bad[0].setting("relativePath", .string(path))
            XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("components", .array(bad)).data), path)
        }
        for (field, value) in [("sha256", JSON.string("marker")), ("logicalBytes", .bool(true)), ("allocatedBytes", .string("64")), ("generation", .uint(0)), ("role", .string("memorySave")), ("extra", .uint(1))] {
            var bad = c; bad[0] = bad[0].setting(field, value)
            XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("components", .array(bad)).data), field)
        }
        c[0] = c[0].setting("relativePath", .string("state"))
        XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("components", .array(c)).data))
        XCTAssertThrowsError(try LabContracts.validateBaseline(b.setting("components", .array(c + [c[0]])).data))
    }

    func testEnrollmentWrongEqualNameRunEndpointChallengeGUIDAndKey() throws {
        let b = try Fixtures.b()
        for (field, value) in [("cloneID", JSON.string("equal-name-other-clone")), ("hardwareID", .string("other-hardware")),
            ("runID", .string("old-run")), ("endpointID", .string("old-endpoint")), ("challenge", .string("old-challenge")), ("peerKeyDigest", .string(hashB))] {
            var h = try history()
            XCTAssertThrowsError(try h.consumeRun(Fixtures.b(Fixtures.binding.setting(field, value)), expected: b, syntheticGUID: guidA, retainedHighWatermark: 1), field)
        }
        for guid in ["", "unknown", guidB] {
            var h = try history()
            XCTAssertThrowsError(try h.consumeRun(b, expected: b, syntheticGUID: guid, retainedHighWatermark: 1))
        }
        var h = try history()
        let changed = try Fixtures.b(Fixtures.binding.setting("peerKeyDigest", .string(hashB)))
        XCTAssertThrowsError(try h.consumeRun(changed, expected: changed, syntheticGUID: guidA, retainedHighWatermark: 1))
        for field in ["runnerCodeDigest", "configurationDigest", "baselineDigest"] {
            let changed = try Fixtures.b(Fixtures.binding.setting(field, .string(hashB)))
            XCTAssertThrowsError(try h.consumeRun(changed, expected: changed, syntheticGUID: guidA, retainedHighWatermark: 1))
        }
        XCTAssertEqual(try h.consumeRun(b, expected: b, syntheticGUID: guidA, retainedHighWatermark: 1), "modelAllowed")
    }

    func testReplayRollbackDuplicateAndExplicitReplacementHistory() throws {
        var h = try history(); let b = try Fixtures.b()
        XCTAssertThrowsError(try h.enroll(b, expected: b, retainedHighWatermark: 1, approvalReference: "authority/new.json", consentReference: "consent/new.json"))
        XCTAssertEqual(try h.consumeRun(b, expected: b, syntheticGUID: guidA, retainedHighWatermark: 1), "modelAllowed")
        XCTAssertThrowsError(try h.consumeRun(b, expected: b, syntheticGUID: guidA, retainedHighWatermark: 1))
        let fresh = Fixtures.binding.setting("runID", .string("run-b")).setting("challenge", .string("challenge-b")).setting("endpointID", .string("endpoint-b"))
        for field in ["runID", "challenge", "endpointID"] {
            let stale = try Fixtures.b(fresh.setting(field, .string(field == "runID" ? "run-a" : field == "challenge" ? "challenge-a" : "endpoint-a")))
            XCTAssertThrowsError(try h.consumeRun(stale, expected: stale, syntheticGUID: guidA, retainedHighWatermark: 1))
        }
        XCTAssertEqual(try h.consumeRun(Fixtures.b(fresh), expected: Fixtures.b(fresh), syntheticGUID: guidA, retainedHighWatermark: 1), "modelAllowed")
        let replacement = try Fixtures.b(fresh.setting("peerKeyDigest", .string(hashB)).setting("enrollmentRevision", .uint(2))
            .setting("runID", .string("run-c")).setting("challenge", .string("challenge-c")).setting("endpointID", .string("endpoint-c")))
        for (revision, approval, consent) in [(UInt64(0), "authority/new.json", "consent/new.json"), (1, "authority/first.json", "consent/new.json"), (1, "authority/new.json", "consent/first.json"), (1, "", "")] {
            XCTAssertThrowsError(try h.replace(replacement, expected: replacement, retainedHighWatermark: 1, previousRevision: revision, approvalReference: approval, consentReference: consent))
        }
        try h.replace(replacement, expected: replacement, retainedHighWatermark: 1, previousRevision: 1, approvalReference: "authority/new.json", consentReference: "consent/new.json")
        XCTAssertEqual(h.entries.count, 2); XCTAssertEqual(h.entries.first!.binding, b)
        XCTAssertEqual(try h.consumeRun(replacement, expected: replacement, syntheticGUID: guidA, retainedHighWatermark: 2), "modelAllowed")
        XCTAssertThrowsError(try h.consumeRun(b, expected: b, syntheticGUID: guidA, retainedHighWatermark: 2))
        var restoredOldHistory = try history()
        XCTAssertThrowsError(try restoredOldHistory.consumeRun(b, expected: b, syntheticGUID: guidA, retainedHighWatermark: 2))
        var empty = EnrollmentHistory()
        XCTAssertThrowsError(try empty.enroll(b, expected: b, retainedHighWatermark: 2, approvalReference: "a.json", consentReference: "b.json"))
    }

    func testIndependentCloneCreationNotSiblingRestoreOrRename() throws {
        let a = try Fixtures.b()
        let value = Fixtures.binding.setting("cloneID", .string("clone-b")).setting("hardwareID", .string("hardware-b"))
            .setting("peerKeyDigest", .string(hashB)).setting("syntheticGUIDs", .array([.string(guidB)]))
        let b = try Fixtures.b(value)
        XCTAssertNoThrow(try EnrollmentHistory.independentClones(a, b, writableNamespaceA: "clones/a", writableNamespaceB: "clones/b"))
        for field in ["cloneID", "hardwareID", "peerKeyDigest", "syntheticGUIDs"] {
            let original = try Fixtures.binding.object("runnerCodeDigest configurationDigest baselineDigest cloneID hardwareID runID challenge endpointID peerKeyDigest enrollmentRevision syntheticGUIDs")[field]!
            XCTAssertThrowsError(try EnrollmentHistory.independentClones(a, Fixtures.b(value.setting(field, original)), writableNamespaceA: "clones/a", writableNamespaceB: "clones/b"))
        }
        for path in ["clones/a", "clones/a/child", "clones", "../b"] {
            XCTAssertThrowsError(try EnrollmentHistory.independentClones(a, b, writableNamespaceA: "clones/a", writableNamespaceB: path))
        }
    }

    func testConditionalSSHStrictKeysNoTOFUOrPersonalInheritance() throws {
        func policy(_ bad: Int? = nil, reference: String? = "fixture/enrollment.json") -> SSHPolicy {
            SSHPolicy(strictKnownKey: bad != 0, independentEnrollmentReference: reference, isolatedTrust: bad != 1, isolatedConfiguration: bad != 2,
                      personalAgent: bad == 3, inheritedKeys: bad == 4, inheritedConfiguration: bad == 5, multiplexReuse: bad == 6)
        }
        XCTAssertEqual(try policy().validateModel(knownKeyDigest: hashA, offeredKeyDigest: hashA), "modelAllowed")
        XCTAssertThrowsError(try policy().validateModel(knownKeyDigest: nil, offeredKeyDigest: hashA))
        XCTAssertThrowsError(try policy().validateModel(knownKeyDigest: hashA, offeredKeyDigest: hashB))
        XCTAssertThrowsError(try policy(reference: nil).validateModel(knownKeyDigest: hashA, offeredKeyDigest: hashA))
        for bad in 0...6 { XCTAssertThrowsError(try policy(bad).validateModel(knownKeyDigest: hashA, offeredKeyDigest: hashA)) }
    }
}
