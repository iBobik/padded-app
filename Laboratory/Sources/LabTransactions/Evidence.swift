import Foundation
import LabContracts

enum Cases {
    static let base = "signedNonAdminLaunch validatedConfiguration actualBoot wrongClone wrongRun staleEndpoint emptyGUID unknownGUID missingEnrollment replay rollback duplicateEnrollment changedKey approvedTransfer forbiddenInputInventory forbiddenTransferAttempts disconnectedObservation capacityMeasurements fullShutdownClosure repeatedRestore missingBaselinePart identityCollision twoConcurrentClones interruptedRun interruptedRestore retainedResults firstConsent deniedConsent revokedConsent changedSignature changedConfiguration restoredConsent termsBeforeProvisioning zeroUnauthorizedHostOperations".split(separator: " ").map(String.init)
    static let network = ["hostIPv4", "hostIPv6", "lanIPv4", "lanIPv6", "inboundIPv4", "inboundIPv6"]
}

func noSensitiveText(_ value: Value) throws {
    switch value {
    case .object(let v): for (k, x) in v { try noSensitiveText(.string(k)); try noSensitiveText(x) }
    case .array(let a): for x in a { try noSensitiveText(x) }
    case .string(let s):
        let lower = s.lowercased()
        try check(!["password", "secret", "bearer ", "private key", "sentinel", "credential", "-----begin", "token="].contains(where: lower.contains), "redaction.sensitiveInput")
    default: break
    }
}

func fileRecord(_ path: String, _ data: Data) -> Value {
    .object(["relativePath": .string(path), "sha256": .string(digestBytes(data)), "byteCount": .number(UInt64(data.count))])
}

enum Evidence {
    static let keys = "schemaVersion evidenceClass status binding provenance requiredCaseSet cases files interruption completeness retention"
    static func make(request: Value, operation: String, files: [Value], journal: String,
                     namespace: String, interruption: String = "none", successful: [String] = [], failed: Bool = false) throws -> Value {
        let r = try request.object("schemaVersion evidenceClass binding prerequisites capacity baseline")
        let binding = r["binding"]!
        let b = try binding.object("runnerCodeDigest configurationDigest baselineDigest cloneID hardwareID runID challenge endpointID peerKeyDigest enrollmentRevision syntheticGUIDs")
        let prerequisites = try r["prerequisites"]!.object("preparation terms readiness signing consent connectivity")
        let connectivity = try prerequisites["connectivity"]!.object("state configurationDigest provenance")
        let enabled = connectivity["state"] != .string("absent")
        let references = files.compactMap { v -> String? in
            guard case .object(let f) = v, case .string(let p) = f["relativePath"] else { return nil }; return p
        }
        let claim = references.first { $0.hasSuffix("/request.json") } ?? journal
        let cases = (Cases.base + (enabled ? Cases.network : [])).map { id -> Value in
            let passed = successful.contains(id) && interruption == "none" && !failed
            return .object(["id": .string(id), "expected": .string("pass"), "observed": .string(passed ? "pass" : "unobserved"),
                            "result": .string(passed ? "pass" : "unknown"), "inputReferences": strings([claim]),
                            "outputReferences": strings([journal]), "controlReferences": strings(passed ? [journal] : [])])
        }
        let artifacts = try files.map { try $0.object("relativePath sha256 byteCount")["sha256"]!.text() }
        return .object([
            "schemaVersion": .number(1), "evidenceClass": .string("model"), "status": .string(failed ? "fail" : "unknown"),
            "binding": binding, "requiredCaseSet": .string("laboratory-v1"), "cases": .array(cases), "files": .array(files),
            "interruption": .string(interruption), "completeness": .string(interruption == "none" && !failed ? "complete" : "incomplete"),
            "retention": .object(["namespace": .string(namespace), "state": .string(interruption == "none" && !failed ? "retained" : "incomplete"), "journalReference": .string(journal)]),
            "provenance": .object(["codeRevision": b["runnerCodeDigest"]!, "artifactDigests": strings(artifacts), "configurationDigest": b["configurationDigest"]!,
                                   "termsReferences": strings([claim]), "approvalReferences": strings([claim]), "enrollmentReferences": strings([claim]),
                                   "measurementScope": .object(["kind": .string("synthetic"), "connectivity": .string(enabled ? "enabled" : "absent"), "operation": .string(operation)]),
                                   "units": strings(["bytes"]), "samplingLimits": .string("boundedSyntheticFilesNotNativeDurability")])
        ])
    }

    static func validate(_ value: Value, store: Store) throws -> Data {
        try shape(value)
        let v = try value.object(keys)
        try check(v["schemaVersion"] == .number(1) && v["requiredCaseSet"] == .string("laboratory-v1"), "evidence.version")
        let evidenceClass = try v["evidenceClass"]!.text()
        try check(["model", "static", "native"].contains(evidenceClass), "evidence.class")
        let binding = try Binding.parse(v["binding"]!.data)
        let status = try v["status"]!.text(), interruption = try v["interruption"]!.text(), completeness = try v["completeness"]!.text()
        try check(["pass", "fail", "blocked", "unknown"].contains(status) && ["none", "run", "retention", "restore"].contains(interruption) && ["complete", "incomplete"].contains(completeness), "evidence.state")
        let p = try v["provenance"]!.object("codeRevision artifactDigests configurationDigest termsReferences approvalReferences enrollmentReferences measurementScope units samplingLimits")
        try check(p["codeRevision"] == .string(binding.runnerCodeDigest) && p["configurationDigest"] == .string(binding.configurationDigest), "evidence.binding")
        try check(p["units"] == strings(["bytes"]), "evidence.units")
        let sampling = evidenceClass == "model" ? "boundedSyntheticFilesNotNativeDurability" : evidenceClass == "native" ? "claimedNativeObservationsNotAuthenticated" : "boundedStaticObservations"
        try check(p["samplingLimits"] == .string(sampling), "evidence.scope")
        let scope = try p["measurementScope"]!.object("kind connectivity operation")
        let kind = evidenceClass == "model" ? "synthetic" : evidenceClass == "native" ? "nativeClaim" : "static"
        try check(scope["kind"] == .string(kind), "evidence.classForgery")
        try check(["capture", "restore", "recover", "discover", "contention"].contains(try scope["operation"]!.text()), "evidence.operation")
        let connectivity = try scope["connectivity"]!.text()
        try check(["absent", "enabled"].contains(connectivity), "evidence.connectivity")
        let retention = try v["retention"]!.object("namespace state journalReference")
        let namespace = try retention["namespace"]!.text()
        try check(namespace == "results/" + binding.cloneID + "/" + binding.runID, "evidence.namespace")
        let retentionState = try retention["state"]!.text()
        try check(["retained", "incomplete", "failed"].contains(retentionState), "evidence.retention")
        let files = try v["files"]!.list()
        try check(!files.isEmpty && files.count <= 1024, "evidence.fileBound")
        var paths = Set<String>(), folded = Set<String>(), digests = [String](), total: UInt64 = 0
        var artifactsByPath = [String: Value]()
        var embeddedRequest: Value?
        for file in files {
            let f = try file.object("relativePath sha256 byteCount")
            let path = try f["relativePath"]!.text(), digest = try f["sha256"]!.text(), length = try f["byteCount"]!.uint()
            try check(pathOK(path) && path.hasPrefix("results/" + binding.cloneID + "/") && paths.insert(path).inserted && folded.insert(path.lowercased()).inserted, "evidence.path")
            try check(isDigest(digest) && length <= 1_048_576, "evidence.digestOrLength")
            let (next, overflow) = total.addingReportingOverflow(length)
            try check(!overflow && next <= 16_777_216, "evidence.closureBound"); total = next
            let data = try store.read(path)
            try check(data.count == length && digestBytes(data) == digest, "evidence.integrity")
            let artifact = try Value.parse(data)
            try validateArtifact(artifact)
            artifactsByPath[path] = artifact
            if path == namespace + "/request.json" { embeddedRequest = artifact }
            digests.append(digest)
        }
        try check(p["artifactDigests"] == strings(digests), "evidence.artifactInventory")
        guard let request = embeddedRequest else { throw ContractError("evidence.requestMissing") }
        let r = try request.object("schemaVersion evidenceClass binding prerequisites capacity baseline")
        try check(r["binding"] == v["binding"] && r["evidenceClass"] == v["evidenceClass"], "evidence.requestBinding")
        let evaluated = try Value.parse(LabContracts.evaluate(request.data)).object("schemaVersion state reasons binding")
        let prereqs = try r["prerequisites"]!.object("preparation terms readiness signing consent connectivity")
        let c = try prereqs["connectivity"]!.object("state configurationDigest provenance")
        try check((c["state"] == .string("absent")) == (connectivity == "absent"), "evidence.disabledConnectivity")
        func refs(_ value: Value, nonempty: Bool = true) throws {
            let a = try value.list().map { try $0.text() }
            try check((!nonempty || !a.isEmpty) && a.count <= 1024 && Set(a).count == a.count && a.allSatisfy(paths.contains), "evidence.references")
        }
        try refs(strings([try retention["journalReference"]!.text()]))
        for name in ["termsReferences", "approvalReferences", "enrollmentReferences"] { try refs(p[name]!) }
        var ids = Set<String>(), results = [String]()
        for entry in try v["cases"]!.list() {
            let e = try entry.object("id expected observed result inputReferences outputReferences controlReferences")
            let id = try e["id"]!.text(), result = try e["result"]!.text(), observed = try e["observed"]!.text(), expected = try e["expected"]!.text()
            try check(ids.insert(id).inserted, "evidence.duplicateCase")
            try check(["pass", "refuse"].contains(expected) && ["pass", "refused", "unobserved", "interrupted", "fail"].contains(observed) && ["pass", "fail", "blocked", "unknown"].contains(result), "evidence.caseState")
            if result == "pass" { try check((expected == "pass" && observed == "pass") || (expected == "refuse" && observed == "refused"), "evidence.falsePass") }
            if observed == "unobserved" || observed == "interrupted" { try check(result != "pass", "evidence.unobserved") }
            try refs(e["inputReferences"]!); try refs(e["outputReferences"]!)
            try refs(e["controlReferences"]!, nonempty: result == "pass")
            if Cases.network.contains(id) && result == "pass" {
                let controls = try e["controlReferences"]!.list().map { try $0.text() }
                let matching = controls.contains { path in
                    guard case .object(let a) = artifactsByPath[path] else { return false }
                    let observationKind = evidenceClass == "model" ? "modelObservation" : evidenceClass == "native" ? "nativeObservation" : "staticObservation"
                    guard case .number(let count) = a["measurement"], case .number(let limit) = a["samplingLimit"] else { return false }
                    return a["kind"] == .string(observationKind) && a["binding"] == v["binding"] && a["caseID"] == .string(id) && a["expected"] == .string("pass") && a["observed"] == .string("pass") && a["unit"] == .string("count") && count > 0 && limit > 0
                }
                try check(matching, "evidence.reachabilityControlMissing")
            }
            results.append(result)
        }
        try check(ids == Set(Cases.base + (connectivity == "enabled" ? Cases.network : [])), "evidence.requiredCases")
        if status == "pass" { try check(results.allSatisfy { $0 == "pass" } && completeness == "complete" && interruption == "none" && retentionState == "retained", "evidence.incompletePass") }
        var state = "unknown", reasons = ["evidence.unobserved"]
        if status == "fail" || status == "blocked" || results.contains("fail") || results.contains("blocked") || retentionState == "failed" || evaluated["state"] == .string("blocked") {
            state = "blocked"; reasons = ["evidence.refused"]
        } else if status == "pass" && completeness == "complete" && interruption == "none" && retentionState == "retained" && evaluated["state"] != .string("unknown") {
            if evidenceClass == "model" { state = "modelAllowed"; reasons = [] }
            else { state = "nativeUnverified"; reasons = ["authority.nativeExecutionNotGranted"] }
        } else if evidenceClass == "native" {
            state = "nativeUnverified"; reasons = ["authority.nativeExecutionNotGranted", "evidence.unobserved"]
        }
        return Value.object(["schemaVersion": .number(1), "state": .string(state), "reasons": strings(reasons), "binding": v["binding"]!]).data
    }

    // A deliberately closed synthetic publication vocabulary, not arbitrary
    // guest payload logging. Native producers will need their authenticated
    // observation validator; these accepted bytes never grant native authority.
    static func validateArtifact(_ value: Value) throws {
        guard case .object(let o) = value else { throw ContractError("artifact.object") }
        if o["prerequisites"] != nil { _ = try LabContracts.evaluate(value.data) }
        else if o["components"] != nil { _ = try LabContracts.validateBaseline(value.data) }
        else if o["requiredCaseSet"] != nil { try shape(value) }
        else if o["kind"] != nil {
            let v = try value.object("schemaVersion kind binding caseID expected observed measurement unit samplingLimit")
            try check(v["schemaVersion"] == .number(1) && ["modelObservation", "staticObservation", "nativeObservation"].contains(try v["kind"]!.text()), "artifact.observation")
            _ = try Binding.parse(v["binding"]!.data)
            try check(Set(Cases.base + Cases.network).contains(try v["caseID"]!.text()), "artifact.case")
            try check(["pass", "refuse"].contains(try v["expected"]!.text()) && ["pass", "refused", "unobserved", "interrupted", "fail"].contains(try v["observed"]!.text()), "artifact.observationState")
            _ = try v["measurement"]!.uint(); _ = try v["samplingLimit"]!.uint()
            try check(["bytes", "count", "nanoseconds"].contains(try v["unit"]!.text()), "artifact.unit")
        }
        else if o["role"] != nil {
            let v = try value.object("schemaVersion role cloneID value")
            let text = try v["value"]!.text()
            try check(v["schemaVersion"] == .number(1) && Baseline.requiredRoles.contains(try v["role"]!.text()) && token(try v["cloneID"]!.text()) && text.hasPrefix("synthetic-") && token(text), "artifact.syntheticComponent")
        } else if o["boundary"] != nil {
            let v = try value.object("schemaVersion boundary operation binding")
            try check(v["schemaVersion"] == .number(1) && (LabTransactions.boundaries + ["completed", "failed", "discovered", "contentionRefused"]).contains(try v["boundary"]!.text()), "artifact.journal")
            _ = try Binding.parse(v["binding"]!.data)
            try check(["capture", "restore", "recover", "discover", "contention"].contains(try v["operation"]!.text()), "artifact.operation")
        } else if o["operation"] != nil {
            let v = try value.object("schemaVersion operation binding")
            try check(v["schemaVersion"] == .number(1) && ["capture", "restore", "contention"].contains(try v["operation"]!.text()), "artifact.operation")
            _ = try Binding.parse(v["binding"]!.data)
        } else {
            let v = try value.object("schemaVersion label note")
            try check(v["schemaVersion"] == .number(1) && ["pass", "fail", "interrupted"].contains(try v["label"]!.text()) && v["note"] == .string("redacted"), "artifact.report")
        }
        try noSensitiveText(value)
    }

    // Structural-only validation of an envelope retained AS an artifact. Do not
    // recursively open its references (cycles/exponential traversal); discovery
    // separately validates each actual receipt's full closure. No freeform
    // nested payload or unchecked JSON type can hide inside a retained envelope.
    private static func shape(_ value: Value) throws {
        let v = try value.object(keys)
        try check(v["schemaVersion"] == .number(1) && v["requiredCaseSet"] == .string("laboratory-v1"), "evidence.version")
        func member(_ x: Value, _ choices: [String]) throws { try check(choices.contains(try x.text()), "evidence.enum") }
        func references(_ x: Value, empty: Bool = false) throws {
            let list = try x.list().map { try $0.text() }
            try check((empty || !list.isEmpty) && list.count <= 1024 && Set(list).count == list.count && list.allSatisfy(pathOK), "evidence.referenceShape")
        }
        try member(v["evidenceClass"]!, ["model", "static", "native"])
        try member(v["status"]!, ["pass", "fail", "blocked", "unknown"])
        try member(v["completeness"]!, ["complete", "incomplete"])
        try member(v["interruption"]!, ["none", "run", "retention", "restore"])
        _ = try Binding.parse(v["binding"]!.data)
        let p = try v["provenance"]!.object("codeRevision artifactDigests configurationDigest termsReferences approvalReferences enrollmentReferences measurementScope units samplingLimits")
        for key in ["codeRevision", "configurationDigest"] { try check(isDigest(try p[key]!.text()), "evidence.digest") }
        let hashes = try p["artifactDigests"]!.list().map { try $0.text() }
        try check(!hashes.isEmpty && hashes.count <= 1024 && hashes.allSatisfy(isDigest), "evidence.artifactDigests")
        for key in ["termsReferences", "approvalReferences", "enrollmentReferences"] { try references(p[key]!) }
        try check(p["units"] == strings(["bytes"]), "evidence.units")
        try member(p["samplingLimits"]!, ["boundedSyntheticFilesNotNativeDurability", "claimedNativeObservationsNotAuthenticated", "boundedStaticObservations"])
        let scope = try p["measurementScope"]!.object("kind connectivity operation")
        try member(scope["kind"]!, ["synthetic", "static", "nativeClaim"])
        try member(scope["connectivity"]!, ["absent", "enabled"])
        try member(scope["operation"]!, ["capture", "restore", "recover", "discover", "contention"])
        let cases = try v["cases"]!.list()
        try check(cases.count >= 34 && cases.count <= 40, "evidence.caseBound")
        for item in cases {
            let e = try item.object("id expected observed result inputReferences outputReferences controlReferences")
            try member(e["id"]!, Cases.base + Cases.network)
            try member(e["expected"]!, ["pass", "refuse"])
            try member(e["observed"]!, ["pass", "refused", "unobserved", "interrupted", "fail"])
            try member(e["result"]!, ["pass", "fail", "blocked", "unknown"])
            for key in ["inputReferences", "outputReferences", "controlReferences"] { try references(e[key]!, empty: key == "controlReferences") }
        }
        let files = try v["files"]!.list()
        try check(!files.isEmpty && files.count <= 1024, "evidence.fileBound")
        for item in files {
            let f = try item.object("relativePath sha256 byteCount")
            try check(pathOK(try f["relativePath"]!.text()) && isDigest(try f["sha256"]!.text()) && (try f["byteCount"]!.uint()) <= 1_048_576, "evidence.fileShape")
        }
        let r = try v["retention"]!.object("namespace state journalReference")
        try member(r["state"]!, ["retained", "incomplete", "failed"])
        for key in ["namespace", "journalReference"] { try check(pathOK(try r[key]!.text()), "evidence.path") }
        try noSensitiveText(value)
    }
}
