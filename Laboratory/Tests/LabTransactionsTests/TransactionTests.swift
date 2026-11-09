import Foundation
import XCTest
import Darwin
@testable import LabTransactions
import LabContracts

final class TransactionTests: XCTestCase {
    func testStrictEnvelopePreMutation() throws {
        let f = try Fixture("strict-envelope")
        let good = f.envelope("capture")
        let bad: [Value] = [f.request, good.setting("unknown", .bool(true)), good.setting("schemaVersion", .number(2)), good.setting("operation", .string("boot")), good.setting("interruptionPoint", .string("unknown")), f.envelope("discover", "started"), good.setting("request.evidenceClass", .string("native")), good.setting("request.evidenceClass", .string("static")), good.setting("request.binding.cloneID", .string("../sibling")), good.setting("request.prerequisites.terms.state", .string("denied"))]
        for v in bad { XCTAssertThrowsError(try LabTransactions.runModel(v.data, scratch: f.root)) }
        let names = try FileManager.default.contentsOfDirectory(atPath: f.root.path)
        XCTAssertEqual(names, ["input"])
        XCTAssertNoThrow(try f.run("capture"))
    }

    func testCaptureFullRestoreRepeatAndRenewal() throws {
        let f = try Fixture("full-repeat")
        let captured = try f.run("capture")
        XCTAssertEqual(try f.evaluation(captured), "unknown")
        let original = try f.activeData()
        for c in f.components {
            let path = try c.dictionary["relativePath"]!.text()
            try f.overwrite("clones/" + f.clone + "/" + f.active() + "/" + path, Data("synthetic-diverged".utf8))
        }
        XCTAssertNotEqual(try f.activeData(), original)
        f.next("restore-one")
        let one = try f.run("restore")
        XCTAssertEqual(try f.activeData(), original)
        let first = try f.active()
        f.next("restore-two", revision: 2)
        _ = try f.run("restore")
        XCTAssertEqual(try f.activeData(), original)
        XCTAssertNotEqual(try f.active(), first)
        XCTAssertEqual(try f.evaluation(one), "unknown")
        XCTAssertTrue(try f.store().exists("results/clone-a/run-restore-one/receipt-completed.json"))
        XCTAssertNoThrow(try f.run("discover"))
    }

    func testEveryComponentMissingMismatchAndExtraDisk() throws {
        // Every role AND the second attached disk independently exercised.
        for index in 0..<12 {
            for missing in [true, false] {
                let f = try Fixture("component-\(index)-\(missing)")
                let c = f.components[index].dictionary
                let path = "input/" + f.clone + "/" + (try c["relativePath"]!.text())
                if missing { try FileManager.default.removeItem(at: f.root.appendingPathComponent(path)) }
                else { try f.overwrite(path, Data("synthetic-mismatch".utf8)) }
                XCTAssertThrowsError(try f.run("capture"))
                XCTAssertFalse(try f.store().exists("clones/clone-a/active.json"))
                XCTAssertTrue(try f.store().exists(f.namespace + "/receipt-failed.json"))
                let restored = try Fixture("restore-component-\(index)-\(missing)")
                _ = try restored.run("capture")
                let prior = try restored.activeData()
                let component = restored.components[index].dictionary
                let baselinePath = "clones/clone-a/baseline/closure/" + (try component["relativePath"]!.text())
                if missing { try FileManager.default.removeItem(at: restored.root.appendingPathComponent(baselinePath)) }
                else { try restored.overwrite(baselinePath, Data("synthetic-mismatch".utf8)) }
                restored.next("bad-baseline")
                XCTAssertThrowsError(try restored.run("restore"))
                XCTAssertEqual(try restored.activeData(), prior)
            }
        }
        let f = try Fixture("extra-disk")
        try f.store().writeNew("input/clone-a/unlistedDisk.json", Data("{}".utf8))
        XCTAssertThrowsError(try f.run("capture"))
        let g = try Fixture("baseline-missing")
        _ = try g.run("capture"); let active = try g.activeData()
        let path = try g.components[0].dictionary["relativePath"]!.text()
        try FileManager.default.removeItem(at: g.root.appendingPathComponent("clones/clone-a/baseline/closure/" + path))
        g.next("missing")
        XCTAssertThrowsError(try g.run("restore"))
        XCTAssertEqual(try g.activeData(), active)
    }

    func testSiblingCollisionAndImmutablePin() throws {
        let f = try Fixture("collision")
        _ = try f.run("capture")
        let original = try f.activeData()
        let sibling = try Fixture("ignored", clone: "clone-b", hardware: "hardware-a", key: String(repeating: "c", count: 64), guid: "22222222-2222-4222-8222-222222222222", root: f.root)
        XCTAssertThrowsError(try sibling.run("capture"))
        let sameKey = try Fixture("ignored", clone: "clone-c", hardware: "hardware-c", root: f.root)
        XCTAssertThrowsError(try sameKey.run("capture"))
        f.next("changed")
        for key in ["hardwareID", "baselineDigest", "configurationDigest", "peerKeyDigest", "runnerCodeDigest"] {
            let saved = f.request
            f.request = f.request.setting("binding." + key, .string(key == "hardwareID" ? "hardware-changed" : String(repeating: "d", count: 64)))
            f.renewReferences()
            XCTAssertThrowsError(try f.run("restore")); f.request = saved
        }
        let saved = f.request
        f.request = f.request.setting("baseline.components", .array(Array(f.components.dropLast())))
        XCTAssertThrowsError(try f.run("restore")); f.request = saved
        XCTAssertEqual(try f.activeData(), original)
    }

    func testRollbackReplayAndRenewal() throws {
        let f = try Fixture("rollback")
        _ = try f.run("capture")
        XCTAssertThrowsError(try f.run("capture"))
        f.next("first"); _ = try f.run("restore")
        let prior = try f.active()
        let operationPath = f.namespace + "/operation.json"
        let operationBytes = try f.store().read(operationPath)
        try f.overwrite(operationPath, Value.parse(operationBytes).setting("operation", .string("capture")).data)
        f.next("tampered-history", revision: 2)
        XCTAssertThrowsError(try f.run("restore"))
        try f.overwrite(operationPath, operationBytes)
        f.next("stale")
        f.request = f.request.setting("binding.enrollmentRevision", .number(1)).setting("baseline.enrollmentRevision", .number(1)).setting("baseline.consentRevision", .number(1)); f.renewReferences()
        XCTAssertThrowsError(try f.run("restore"))
        XCTAssertEqual(try f.active(), prior)
        f.next("renewed", revision: 2)
        let saved = f.request
        f.request = f.request.setting("baseline.consentRevision", .number(1)); f.renewReferences()
        XCTAssertThrowsError(try f.run("restore")); f.request = saved
        f.request = f.request.setting("prerequisites.terms.provenance.reference", .string("fixtures/approval-1-1.json"))
        XCTAssertThrowsError(try f.run("restore")); f.request = saved
        XCTAssertNoThrow(try f.run("restore"))
        f.next("rollback", revision: 1)
        XCTAssertThrowsError(try f.run("restore"))
    }

    func testAllBoundariesCaptureRestoreRecoveryAndDiscovery() throws {
        for op in ["capture", "restore"] {
            for boundary in LabTransactions.boundaries {
                let f = try Fixture("interrupt-" + op + "-" + boundary)
                var prior: [Data]?
                if op == "restore" { _ = try f.run("capture"); prior = try f.activeData(); f.next("interrupted") }
                try f.report("interrupted")
                let interrupted = try f.run(op, boundary)
                XCTAssertEqual(interrupted.dictionary["completeness"], .string("incomplete"))
                XCTAssertNotEqual(try f.evaluation(interrupted), "modelAllowed")
                let old = try f.store().read(f.namespace + "/receipt-" + boundary + ".json")
                let discovery = try f.run("discover")
                XCTAssertEqual(discovery.dictionary["completeness"], .string("incomplete"))
                if let prior = prior { XCTAssertEqual(try f.activeData(), prior) }
                let recovered = try f.run("recover")
                XCTAssertEqual(recovered.dictionary["completeness"], .string("complete"))
                XCTAssertEqual(try f.store().read(f.namespace + "/receipt-" + boundary + ".json"), old)
                XCTAssertNoThrow(try f.run("recover"))
                XCTAssertNoThrow(try f.run("discover"))
                XCTAssertEqual(try f.activeData().count, 12)
            }
        }
    }

    func testRetentionRedactionFailurePreservesState() throws {
        let f = try Fixture("retention-failure")
        _ = try f.run("capture"); let prior = try f.activeData(); let pointer = try f.active()
        f.next("redaction-failure")
        try f.store().writeNew("inbox/clone-a/run-redaction-failure.json", Data("{\"schemaVersion\":1,\"label\":\"fail\",\"undeclared\":\"synthetic-private-marker\",\"note\":\"synthetic-ok\"}".utf8))
        XCTAssertThrowsError(try f.run("restore"))
        XCTAssertEqual(try f.active(), pointer); XCTAssertEqual(try f.activeData(), prior)
        XCTAssertTrue(try f.store().exists(f.namespace + "/receipt-failed.json"))
        // Correct only the caller-owned inbox input; existing red evidence stays.
        try f.overwrite("inbox/clone-a/run-redaction-failure.json", Value.object(["schemaVersion": .number(1), "label": .string("fail"), "note": .string("synthetic-fixed")]).data)
        XCTAssertNoThrow(try f.run("recover"))
        let g = try Fixture("retention-integrity")
        _ = try g.run("capture"); let state = try g.active()
        try g.overwrite(g.namespace + "/journal/00-started.json", Data("{}".utf8))
        g.next("retention-integrity")
        XCTAssertThrowsError(try g.run("restore"))
        XCTAssertEqual(try g.active(), state)
    }

    func testRetainedRedInterruptedAndNoOverwrite() throws {
        let f = try Fixture("red-preserved")
        try f.report("fail"); _ = try f.run("capture")
        let old = try f.store().regularFiles(f.namespace).map { ($0, try f.store().read($0)) }
        f.next("interrupted"); _ = try f.run("restore", "staged")
        _ = try f.run("recover")
        for (path, bytes) in old { XCTAssertEqual(try f.store().read(path), bytes) }
        XCTAssertThrowsError(try f.store().writeNew(old[0].0, Data("overwrite".utf8)))
        let discovery = try f.run("discover")
        XCTAssertTrue(discovery.dictionary["files"]!.elements.contains { $0.dictionary["relativePath"] == .string("results/clone-a/run-capture/prior.json") })
        XCTAssertEqual(try f.store().read("results/clone-a/run-capture/prior.json"), Value.object(["schemaVersion": .number(1), "label": .string("fail"), "note": .string("redacted")]).data)
    }

    func testSameCloneRealContentionAndLockRelease() throws {
        let f = try Fixture("same-clone")
        _ = try f.run("capture"); f.next("contention")
        XCTAssertNoThrow(try f.run("contention"))
        var held: FileLock? = try f.store().lock("locks/clone-a.lock")
        try withExtendedLifetime(held) {
            let done = expectation(description: "concurrent refusal")
            DispatchQueue.global().async {
                do { _ = try f.run("restore"); XCTFail("live clone lock was ignored") }
                catch { XCTAssertEqual((error as? ContractError)?.description, "lock.busyOrUnsafe") }
                done.fulfill()
            }
            wait(for: [done], timeout: 5)
        }
        held = nil
        // Existing lock files do not constitute stale ownership after FD close.
        f.next("after-lock")
        XCTAssertNoThrow(try f.run("restore"))
        f.next("concurrent-reset", revision: 2)
        let outcomes = LockedOutcomes()
        let concurrent = expectation(description: "same clone reset attempts"); concurrent.expectedFulfillmentCount = 2
        let start = DispatchSemaphore(value: 0)
        for _ in 0..<2 {
            DispatchQueue.global().async {
                start.wait()
                do { _ = try f.run("restore"); outcomes.record(true) }
                catch { outcomes.record(false) }
                concurrent.fulfill()
            }
        }
        start.signal(); start.signal()
        wait(for: [concurrent], timeout: 15)
        XCTAssertEqual(outcomes.values.filter { $0 }.count, 1)
        XCTAssertEqual(outcomes.values.filter { !$0 }.count, 1)
        // Independent unlocked clone excludes a reject-all lock implementation.
        let g = try Fixture("independent-lock")
        XCTAssertNoThrow(try g.run("capture"))
    }

    func testTwoConcurrentIndependentClones() throws {
        let a = try Fixture("two-clones")
        let b = try Fixture("ignored", clone: "clone-b", hardware: "hardware-b", key: String(repeating: "c", count: 64), guid: "22222222-2222-4222-8222-222222222222", root: a.root)
        let done = expectation(description: "both real captures"); done.expectedFulfillmentCount = 2
        for f in [a, b] {
            DispatchQueue.global().async {
                do { _ = try f.run("capture") } catch { XCTFail("independent capture refused: \(error)") }
                done.fulfill()
            }
        }
        wait(for: [done], timeout: 15)
        XCTAssertNotEqual(try a.activeData(), try b.activeData())
        let bBefore = try b.activeData()
        let path = try a.components[0].dictionary["relativePath"]!.text()
        try a.overwrite("clones/clone-a/" + a.active() + "/" + path, Data("synthetic-clone-a-write".utf8))
        XCTAssertEqual(try b.activeData(), bBefore)
        XCTAssertTrue(try a.store().exists("results/clone-a/run-capture/receipt-completed.json"))
        XCTAssertTrue(try a.store().exists("results/clone-b/run-capture/receipt-completed.json"))
    }

    func testEvidencePositiveModelAndNativeNeverAuthority() throws {
        let f = try Fixture("model-positive")
        let produced = try f.run("capture")
        XCTAssertEqual(produced.dictionary["evidenceClass"], .string("model"))
        let complete = f.completeModel(produced)
        XCTAssertEqual(try f.evaluation(complete), "modelAllowed")
        try f.store().writeNew(f.namespace + "/model-parser-positive.json", complete.data)
        for cls in ["static", "native"] {
            var e = complete.setting("evidenceClass", .string(cls)).setting("provenance.measurementScope.kind", .string(cls == "native" ? "nativeClaim" : "static")).setting("provenance.samplingLimits", .string(cls == "native" ? "claimedNativeObservationsNotAuthenticated" : "boundedStaticObservations"))
            XCTAssertThrowsError(try f.evaluation(e)) // class field alone is no authority
            // A fully consistent but unauthenticated native claim STILL cannot pass.
            let requestPath = f.namespace + "/request.json"
            try f.overwrite(requestPath, f.request.setting("evidenceClass", .string(cls)).data)
            e = refreshed(e, f)
            XCTAssertEqual(try f.evaluation(e), "nativeUnverified")
            let claimRoot = f.root.appendingPathComponent("claim-" + cls)
            try FileManager.default.createDirectory(at: claimRoot, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            let claimStore = try Store(claimRoot)
            for file in e.dictionary["files"]!.elements {
                let path = try file.dictionary["relativePath"]!.text()
                try claimStore.writeNew(path, f.store().read(path))
            }
            let evaluation = try LabTransactions.validateEvidence(e.data, root: claimRoot)
            try claimStore.writeNew("envelope.json", e.data)
            try claimStore.writeNew("evaluation-native-unverified.json", evaluation)
            try f.overwrite(requestPath, f.request.data)
        }
    }

    func testEveryMandatoryCaseDuplicateAndConnectivityBranches() throws {
        let f = try Fixture("required-cases")
        let e = f.completeModel(try f.run("capture"))
        let cases = e.dictionary["cases"]!.elements
        XCTAssertEqual(cases.count, 34)
        for index in cases.indices {
            var missing = cases; missing.remove(at: index)
            XCTAssertThrowsError(try f.evaluation(e.setting("cases", .array(missing))))
        }
        XCTAssertThrowsError(try f.evaluation(e.setting("cases", .array(cases + [cases[0]]))))
        let p = f.request.dictionary["prerequisites"]!.dictionary["terms"]!
        let enabledRequest = f.request.setting("prerequisites.connectivity", p)
        try f.overwrite(f.namespace + "/request.json", enabledRequest.data)
        var enabled = refreshed(e.setting("provenance.measurementScope.connectivity", .string("enabled")), f)
        XCTAssertThrowsError(try f.evaluation(enabled))
        let template = cases[0]
        enabled = enabled.setting("cases", .array(cases + Cases.network.map { template.setting("id", .string($0)) }))
        XCTAssertThrowsError(try f.evaluation(enabled)) // arbitrary journal is not a reachable control
        var files = enabled.dictionary["files"]!.elements
        var networkCases = [Value]()
        for branch in Cases.network {
            let path = f.namespace + "/control-" + branch + ".json"
            let observation = Value.object(["schemaVersion": .number(1), "kind": .string("modelObservation"), "binding": f.request.dictionary["binding"]!, "caseID": .string(branch), "expected": .string("pass"), "observed": .string("pass"), "measurement": .number(1), "unit": .string("count"), "samplingLimit": .number(1)])
            try f.store().writeNew(path, observation.data)
            files.append(fileRecord(path, observation.data))
            networkCases.append(template.setting("id", .string(branch)).setting("controlReferences", strings([path])))
        }
        enabled = enabled.setting("files", .array(files)).setting("provenance.artifactDigests", .array(files.map { $0.dictionary["sha256"]! })).setting("cases", .array(cases + networkCases))
        XCTAssertEqual(try f.evaluation(enabled), "modelAllowed")
        for branch in Cases.network {
            let values = enabled.dictionary["cases"]!.elements
            XCTAssertThrowsError(try f.evaluation(enabled.setting("cases", .array(values.filter { $0.dictionary["id"] != .string(branch) }))))
            XCTAssertThrowsError(try f.evaluation(enabled.setting("cases", .array(values.map { $0.dictionary["id"] == .string(branch) ? $0.setting("controlReferences", .array([])) : $0 }))))
        }
        XCTAssertThrowsError(try f.evaluation(enabled.setting("provenance.measurementScope.connectivity", .string("absent"))))
        try f.overwrite(f.namespace + "/request.json", f.request.data)
    }

    func testEvidenceStrictParserBoundsTypesFields() throws {
        let f = try Fixture("parser")
        let e = f.completeModel(try f.run("capture"))
        let malformedStrings = ["{\"a\":1,\"\\u0061\":2}", "{\"a\":true,\"a\":false}", "{\"n\":1e0}", "{\"n\":-1}", "{\"n\":18446744073709551616}", "{\"n\":01}", String(repeating: "[", count: 34) + "0" + String(repeating: "]", count: 34), "\"" + String(repeating: "a", count: 4097) + "\""]
        let malformed: [Data] = malformedStrings.map { Data($0.utf8) } + [Data(), Data([0xff, 0xfe]), Data(e.data.dropLast()), e.data + Data("x".utf8), Data(repeating: 32, count: 1_048_577)]
        for bytes in malformed { XCTAssertThrowsError(try LabTransactions.validateEvidence(bytes, root: f.root)) }
        for (key, value) in [("schemaVersion", Value.bool(true)), ("status", .string("green")), ("unknown", .null), ("retention.extra", .string("no")), ("provenance.unknown", .number(1)), ("provenance.units", strings(["GiB"]))] {
            XCTAssertThrowsError(try f.evaluation(e.setting(key, value)))
        }
        XCTAssertEqual(try f.evaluation(e), "modelAllowed")
    }

    func testPathsSymlinksHardlinksAliasesAndRace() throws {
        let f = try Fixture("paths")
        let e = f.completeModel(try f.run("capture"))
        let first = e.dictionary["files"]!.elements[0]
        let original = try first.dictionary["relativePath"]!.text()
        XCTAssertThrowsError(try LabTransactions.validateEvidence(e.data, root: URL(fileURLWithPath: "/tmp")))
        let rootAlias = f.root.appendingPathComponent("root-alias")
        try FileManager.default.createSymbolicLink(at: rootAlias, withDestinationURL: f.root)
        XCTAssertThrowsError(try LabTransactions.validateEvidence(e.data, root: rootAlias))
        try FileManager.default.removeItem(at: rootAlias)
        for bad in ["", "/absolute", "../escape", "a/../b", "a/./b", "a//b", "a\\b", "a/", "~/a", "a\u{0000}b"] {
            var files = e.dictionary["files"]!.elements; files[0] = first.setting("relativePath", .string(bad))
            XCTAssertThrowsError(try f.evaluation(e.setting("files", .array(files))))
        }
        let bytes = try f.store().read(original)
        let saved = f.root.appendingPathComponent("saved.json")
        try bytes.write(to: saved)
        try FileManager.default.removeItem(at: f.root.appendingPathComponent(original))
        try FileManager.default.createSymbolicLink(at: f.root.appendingPathComponent(original), withDestinationURL: saved)
        XCTAssertThrowsError(try f.evaluation(e))
        try FileManager.default.removeItem(at: f.root.appendingPathComponent(original))
        XCTAssertEqual(link(saved.path, f.root.appendingPathComponent(original).path), 0)
        XCTAssertThrowsError(try f.evaluation(e))
        try FileManager.default.removeItem(at: f.root.appendingPathComponent(original)); try f.overwrite(original, bytes)
        XCTAssertThrowsError(try f.store().read(original.uppercased()))
        XCTAssertThrowsError(try f.store().read(original, hook: {
            try FileManager.default.removeItem(at: f.root.appendingPathComponent(original))
            try bytes.write(to: f.root.appendingPathComponent(original))
        }))
        XCTAssertNoThrow(try f.evaluation(e))
        let parent = f.root.appendingPathComponent("results/clone-a")
        let moved = f.root.appendingPathComponent("moved-results")
        try FileManager.default.moveItem(at: parent, to: moved)
        try FileManager.default.createSymbolicLink(at: parent, withDestinationURL: moved)
        XCTAssertThrowsError(try f.evaluation(e))
        try FileManager.default.removeItem(at: parent)
        try FileManager.default.moveItem(at: moved, to: parent)
        // No unsafe test fixture is left as a surviving evidence dependency.
    }

    func testEvidenceHashLengthClosureAndReferences() throws {
        let f = try Fixture("hash-length")
        let e = f.completeModel(try f.run("capture"))
        let original = e.dictionary["files"]!.elements
        for field in ["sha256", "byteCount"] {
            var files = original
            files[0] = files[0].setting(field, field == "sha256" ? .string(String(repeating: "f", count: 64)) : .number(999999))
            XCTAssertThrowsError(try f.evaluation(e.setting("files", .array(files))))
        }
        XCTAssertThrowsError(try f.evaluation(e.setting("files", .array(original + [original[0]]))))
        XCTAssertThrowsError(try f.evaluation(e.setting("provenance.artifactDigests", .array([]))))
        XCTAssertThrowsError(try f.evaluation(e.setting("retention.journalReference", .string("clones/clone-a/active.json"))))
        XCTAssertThrowsError(try f.evaluation(e.setting("provenance.termsReferences", strings(["not/retained.json"]))))
        let huge = original[0].setting("byteCount", .number(UInt64.max))
        XCTAssertThrowsError(try f.evaluation(e.setting("files", .array([huge]))))
    }

    func testSentinelLeakageReportsDiagnostics() throws {
        let f = try Fixture("leakage")
        let marker = "synthetic-SENTINEL-" + UUID().uuidString
        try f.report("fail", note: marker)
        _ = try f.run("capture")
        let emitted = try f.store().regularFiles("results/clone-a")
        for path in emitted { XCTAssertFalse(String(decoding: try f.store().read(path), as: UTF8.self).contains(marker)) }
        f.next("rejected")
        let bad = Value.object(["schemaVersion": .number(1), "label": .string("fail"), "note": .string(marker), "password": .string(marker)])
        try f.store().writeNew("inbox/clone-a/run-rejected.json", bad.data)
        do { _ = try f.run("restore"); XCTFail("undeclared payload accepted") }
        catch { XCTAssertFalse(String(describing: error).contains(marker)) }
        for path in try f.store().regularFiles("results/clone-a") { XCTAssertFalse(String(decoding: try f.store().read(path), as: UTF8.self).contains(marker)) }
        // Nonsecret sentinel input is intentionally outside publication inventory.
        try Value.object(["sentinelSHA256": .string(digestBytes(Data(marker.utf8)))]).data.write(to: f.root.appendingPathComponent("sentinel-hash.json"))
    }

    func testIncompleteRedAndForgedEvidence() throws {
        let f = try Fixture("forgery")
        let incomplete = try f.run("capture", "retentionPrepared")
        XCTAssertThrowsError(try f.evaluation(f.completeModel(incomplete)))
        let produced = try f.run("recover")
        let complete = f.completeModel(produced)
        XCTAssertThrowsError(try f.evaluation(complete.setting("evidenceClass", .string("native"))))
        XCTAssertThrowsError(try f.evaluation(complete.setting("provenance.authenticated", .bool(true))))
        XCTAssertThrowsError(try f.evaluation(complete.setting("binding.runID", .string("wrong-run"))))
        XCTAssertEqual(try f.evaluation(complete.setting("status", .string("fail"))), "blocked")
        let unknown = complete.setting("status", .string("unknown"))
        XCTAssertEqual(try f.evaluation(unknown), "unknown")
    }

    func testRecoveryRejectsWrongRequestAndJournalGap() throws {
        let f = try Fixture("wrong-recovery")
        _ = try f.run("capture", "validated")
        let saved = f.request
        f.request = f.request.setting("capacity.availableRAM", .number(101))
        XCTAssertThrowsError(try f.run("recover")); f.request = saved
        let path = f.namespace + "/journal/01-retentionPrepared.json"
        let bytes = try f.store().read(path)
        try FileManager.default.removeItem(at: f.root.appendingPathComponent(path))
        XCTAssertThrowsError(try f.run("recover"))
        try f.store().writeNew(path, bytes)
        XCTAssertNoThrow(try f.run("recover"))
        f.next("next")
        XCTAssertNoThrow(try f.run("restore"))
    }

    private func refreshed(_ e: Value, _ f: Fixture) -> Value {
        let files = e.dictionary["files"]!.elements.map { file -> Value in
            let path = try! file.dictionary["relativePath"]!.text()
            return fileRecord(path, try! f.store().read(path))
        }
        return e.setting("files", .array(files)).setting("provenance.artifactDigests", .array(files.map { $0.dictionary["sha256"]! }))
    }
}
