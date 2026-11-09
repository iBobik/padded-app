import Foundation
import LabContracts

struct ConsoleScenario {
    let id: String
    let title: String
    let expected: String
    static let all: [ConsoleScenario] = {
        var items = [ConsoleScenario(id: "positive", title: "Valid synthetic claims", expected: "modelAllowed")]
        for name in ["preparation", "terms", "readiness", "signing", "consent"] {
            for state in ["missing", "denied", "revoked", "unknown"] {
                items.append(ConsoleScenario(id: name + "." + state, title: name.capitalized + " " + state, expected: state == "unknown" ? name + ".unknown" : name + "." + state))
            }
        }
        for (id, title, expected) in [
            ("configuration", "Changed configuration", "terms.configurationChanged"),
            ("signature", "Changed runner signature claim", "signing.staleEvidence"),
            ("restored-consent", "Restored consent needs renewal", "consent.staleEvidence"),
            ("native", "Native claim is not authorization", "nativeUnverified"),
            ("missing-enrollment", "Missing enrollment", "enrollment.missing"),
            ("wrong-clone", "Same name, different clone", "enrollment.wrongClone"),
            ("wrong-run", "Wrong run", "enrollment.staleOrWrongBinding"),
            ("stale-endpoint", "Stale endpoint", "enrollment.staleOrWrongBinding"),
            ("replay", "Replay consumed run", "enrollment.replay"),
            ("rollback", "Rolled-back enrollment", "enrollment.rollback"),
            ("empty-guid", "Empty GUID", "enrollment.unknownGUID"),
            ("unknown-guid", "Unknown GUID", "enrollment.unknownGUID"),
            ("changed-key", "Changed peer key", "enrollment.changedKey"),
            ("unknown-key", "Unenrolled peer key", "ssh.unknownOrChangedKey"),
            ("duplicate", "Duplicate enrollment", "enrollment.duplicate"),
            ("replacement-denied", "Replacement without renewed authority", "enrollment.revisionNotRenewed"),
            ("replacement", "Explicit renewed model replacement", "modelAllowed"),
            ("disk-short", "Disk one byte short", "capacity.diskShortage"),
            ("ram-short", "RAM one byte short", "capacity.ramShortage"),
            ("unsupported", "Unsupported configuration", "capacity.unsupported"),
            ("samples", "Incomplete capacity samples", "capacity.incompleteSamples"),
            ("threshold", "Exact byte threshold", "modelAllowed"),
            ("overflow", "Capacity arithmetic overflow", "capacity.diskOverflow"),
            ("missing-component", "Incomplete baseline", "baseline.missingRole"),
            ("malformed", "Malformed request", "fields")
        ] { items.append(ConsoleScenario(id: id, title: title, expected: expected)) }
        return items
    }()

    func evaluate(_ original: SyntheticConfiguration) throws -> (String, String, [String: Any]) {
        var fixture = original
        var request = fixture.request
        func changed(_ path: String, _ value: Any) { request = ConsoleIO.set(request, path, value) }
        if id.contains("."), let name = id.split(separator: ".").first {
            changed("prerequisites.\(name).state", String(id.split(separator: ".").last!))
        }
        switch id {
        case "configuration": changed("prerequisites.terms.configurationDigest", String(repeating: "d", count: 64))
        case "signature": changed("binding.runnerCodeDigest", String(repeating: "d", count: 64))
        case "restored-consent": changed("baseline.consentRevision", 2)
        case "native": changed("evidenceClass", "native")
        case "disk-short": changed("capacity.availableDisk", 59)
        case "ram-short": changed("capacity.availableRAM", 59)
        case "threshold": changed("capacity.availableDisk", 60); changed("capacity.availableRAM", 60)
        case "unsupported": changed("capacity.supported", false)
        case "samples": changed("capacity.samplesComplete", false)
        case "overflow": changed("capacity.requiredDisk", UInt64.max)
        case "missing-component": changed("baseline.components", fixture.components.filter { $0["role"] as! String != "auxiliary" })
        case "malformed": request["unrecognized"] = true
        default: break
        }
        let identities = ["missing-enrollment", "wrong-clone", "wrong-run", "stale-endpoint", "replay", "rollback", "empty-guid", "unknown-guid", "changed-key", "unknown-key", "duplicate", "replacement-denied", "replacement"]
        if identities.contains(id) {
            var history = EnrollmentHistory()
            let pin = try Binding.parse(ConsoleIO.data(fixture.binding))
            if id != "missing-enrollment" { try history.enroll(pin, expected: pin, retainedHighWatermark: 0, approvalReference: "fixtures/approval.json", consentReference: "fixtures/consent.json") }
            fixture.next("candidate", revision: 1)
            var candidate = fixture.binding
            let guid = (candidate["syntheticGUIDs"] as! [String])[0]
            if id == "wrong-clone" { candidate["cloneID"] = "clone-same-display-name" }
            if id == "changed-key" { candidate["peerKeyDigest"] = String(repeating: "d", count: 64) }
            let offered = try Binding.parse(ConsoleIO.data(candidate))
            var expected = candidate
            if id == "wrong-run" { expected["runID"] = "run-expected" }
            if id == "stale-endpoint" { expected["endpointID"] = "endpoint-fresh" }
            if id == "duplicate" {
                try history.enroll(offered, expected: offered, retainedHighWatermark: 1, approvalReference: "fixtures/a.json", consentReference: "fixtures/c.json")
            } else if id.hasPrefix("replacement") {
                if id == "replacement" { candidate["enrollmentRevision"] = 2; candidate["peerKeyDigest"] = String(repeating: "d", count: 64) }
                let replacement = try Binding.parse(ConsoleIO.data(candidate))
                try history.replace(replacement, expected: replacement, retainedHighWatermark: 1, previousRevision: 1,
                                    approvalReference: "fixtures/renewed-a.json", consentReference: "fixtures/renewed-c.json")
                return ("modelAllowed", "Explicit replacement retains two history entries; fixture authority only.", request)
            } else if id == "unknown-key" {
                let policy = SSHPolicy(strictKnownKey: true, independentEnrollmentReference: "fixtures/enrollment.json", isolatedTrust: true,
                    isolatedConfiguration: true, personalAgent: false, inheritedKeys: false, inheritedConfiguration: false, multiplexReuse: false)
                _ = try policy.validateModel(knownKeyDigest: nil, offeredKeyDigest: offered.peerKeyDigest)
            } else {
                _ = try history.consumeRun(offered, expected: Binding.parse(ConsoleIO.data(expected)),
                    syntheticGUID: id == "empty-guid" ? "" : id == "unknown-guid" ? "33333333-3333-4333-8333-333333333333" : guid,
                    retainedHighWatermark: id == "rollback" ? 2 : 1)
                if id == "replay" { _ = try history.consumeRun(offered, expected: offered, syntheticGUID: guid, retainedHighWatermark: 1) }
            }
            return ("modelAllowed", "Inert history evaluation only", request)
        }
        let result = try ConsoleIO.object(LabContracts.evaluate(ConsoleIO.data(request)))
        return (result["state"] as! String, (result["reasons"] as! [String]).joined(separator: " • "), request)
    }
}
