import Foundation

public struct Binding: Equatable {
    public let runnerCodeDigest, configurationDigest, baselineDigest: String
    public let cloneID, hardwareID, runID, challenge, endpointID, peerKeyDigest: String
    public let enrollmentRevision: UInt64
    public let syntheticGUIDs: [String]
    let json: JSON

    init(_ value: JSON) throws {
        let v = try value.object("runnerCodeDigest configurationDigest baselineDigest cloneID hardwareID runID challenge endpointID peerKeyDigest enrollmentRevision syntheticGUIDs")
        runnerCodeDigest = try v["runnerCodeDigest"]!.text()
        configurationDigest = try v["configurationDigest"]!.text()
        baselineDigest = try v["baselineDigest"]!.text()
        peerKeyDigest = try v["peerKeyDigest"]!.text()
        for s in [runnerCodeDigest, configurationDigest, baselineDigest, peerKeyDigest] { try require(digest(s), "binding.digest") }
        cloneID = try v["cloneID"]!.text(); hardwareID = try v["hardwareID"]!.text()
        runID = try v["runID"]!.text(); challenge = try v["challenge"]!.text(); endpointID = try v["endpointID"]!.text()
        for s in [cloneID, hardwareID, runID, challenge, endpointID] { try require(identifier(s), "binding.identity") }
        enrollmentRevision = try v["enrollmentRevision"]!.number()
        try require(enrollmentRevision > 0, "binding.revision")
        syntheticGUIDs = try v["syntheticGUIDs"]!.list().map { try $0.text() }
        try require(!syntheticGUIDs.isEmpty && Set(syntheticGUIDs).count == syntheticGUIDs.count, "binding.guid")
        for s in syntheticGUIDs {
            try require(s == s.lowercased() && UUID(uuidString: s)?.uuidString.lowercased() == s && s != "00000000-0000-0000-0000-000000000000", "binding.guid")
        }
        json = value
    }

    /// Parsing establishes syntax, not identity authenticity or enrollment.
    public static func parse(_ data: Data) throws -> Binding { try Binding(JSON.parse(data)) }
}

public struct Baseline {
    public static let requiredRoles: Set<String> = ["writableDisk", "auxiliary", "machineIdentity", "hardwareModel", "runnerConfiguration", "deviceConfiguration", "channelConfiguration", "networkConfiguration", "syntheticAccounts", "enrollmentDependencies", "consentDependencies"]
    public let cloneID, hardwareID, baselineDigest, configurationDigest: String
    public let enrollmentRevision, consentRevision, generation: UInt64
    public let writableDisks: Set<String>
    let json: JSON

    init(_ value: JSON) throws {
        let v = try value.object("schemaVersion cloneID hardwareID baselineDigest configurationDigest shutdownState components enrollmentRevision consentRevision")
        try require(v["schemaVersion"] == .uint(1), "baseline.version")
        try require(v["shutdownState"] == .string("consistentShutdown"), "baseline.shutdown")
        cloneID = try v["cloneID"]!.text(); hardwareID = try v["hardwareID"]!.text()
        try require(identifier(cloneID) && identifier(hardwareID), "baseline.identity")
        baselineDigest = try v["baselineDigest"]!.text(); configurationDigest = try v["configurationDigest"]!.text()
        try require(digest(baselineDigest) && digest(configurationDigest), "baseline.digest")
        enrollmentRevision = try v["enrollmentRevision"]!.number(); consentRevision = try v["consentRevision"]!.number()
        try require(enrollmentRevision > 0 && consentRevision > 0, "baseline.revision")
        let components = try v["components"]!.list()
        try require(components.count >= Self.requiredRoles.count && components.count <= 256, "baseline.components")
        var roles: [String: Int] = [:]; var paths = Set<String>(); var disks = Set<String>(); var generations = Set<UInt64>()
        for component in components {
            let c = try component.object("role relativePath sha256 logicalBytes allocatedBytes generation")
            let role = try c["role"]!.text(); let path = try c["relativePath"]!.text()
            try require(Self.requiredRoles.contains(role), "baseline.role")
            try require(confinedPath(path) && paths.insert(path).inserted, "baseline.path")
            try require(digest(try c["sha256"]!.text()), "baseline.componentDigest")
            _ = try c["logicalBytes"]!.number(); _ = try c["allocatedBytes"]!.number()
            let g = try c["generation"]!.number(); try require(g > 0, "baseline.generation"); generations.insert(g)
            roles[role, default: 0] += 1
            if role == "writableDisk" { disks.insert(path) }
        }
        try require(Set(roles.keys) == Self.requiredRoles, "baseline.missingRole")
        try require(roles.allSatisfy { $0.key == "writableDisk" || $0.value == 1 }, "baseline.duplicateRole")
        // Ancestor/file collisions cannot describe a regular-file-only closure.
        for path in paths {
            try require(!paths.contains { $0 != path && path.hasPrefix($0 + "/") }, "baseline.pathCollision")
        }
        try require(generations.count == 1, "baseline.mixedGeneration")
        generation = generations.first!; writableDisks = disks; json = value
    }

    /// Pure structural validation cannot observe attachments or regular files.
    /// The caller must supply the independently enumerated effective disk set.
    public static func validateInventory(_ manifest: Data, attachedWritableDisks: Set<String>, cloneID: String, hardwareID: String) throws -> Data {
        let b = try Baseline(JSON.parse(manifest))
        try require(b.cloneID == cloneID && b.hardwareID == hardwareID, "baseline.siblingIdentity")
        try require(!attachedWritableDisks.isEmpty && attachedWritableDisks == b.writableDisks, "baseline.diskInventory")
        return Data(b.json.canonical.utf8)
    }
}

public enum LabContracts {
    /// Canonical validated claims only. No file contents, hash authenticity,
    /// attachment enumeration, native shutdown or consent is attested here.
    public static func validateBaseline(_ manifest: Data) throws -> Data {
        let b = try Baseline(JSON.parse(manifest)); return Data(b.json.canonical.utf8)
    }

    /// Stateless validation of claims. Run consumption/replacement requires
    /// separate retained EnrollmentHistory; JSON alone cannot prove freshness,
    /// consent, trust, inventory completeness or independent enrollment.
    public static func evaluate(_ request: Data) throws -> Data {
        let v = try JSON.parse(request).object("schemaVersion evidenceClass binding prerequisites capacity baseline")
        try require(v["schemaVersion"] == .uint(1), "request.version")
        let evidence = try v["evidenceClass"]!.text()
        try require(["model", "static", "native"].contains(evidence), "request.evidenceClass")
        let binding = try Binding(v["binding"]!)
        let baseline = try Baseline(v["baseline"]!)
        var blocked = [String](); var unknown = [String]()
        if binding.cloneID != baseline.cloneID || binding.hardwareID != baseline.hardwareID { blocked.append("baseline.identityMismatch") }
        if binding.configurationDigest != baseline.configurationDigest || binding.baselineDigest != baseline.baselineDigest || binding.enrollmentRevision != baseline.enrollmentRevision { blocked.append("baseline.bindingMismatch") }
        let prerequisites = try v["prerequisites"]!.object("preparation terms readiness signing consent connectivity")
        for name in ["preparation", "terms", "readiness", "signing", "consent", "connectivity"] {
            let p = try prerequisites[name]!.object("state configurationDigest provenance")
            let state = try p["state"]!.text()
            let config = try p["configurationDigest"]!.text()
            try require(digest(config), "prerequisite.digest")
            let states = ["missing", "denied", "revoked", "unknown", "accepted"] + (name == "connectivity" ? ["absent"] : [])
            try require(states.contains(state), "prerequisite.state")
            // Provenance remains an inspectable fixture claim, never a trust Boolean.
            if p["provenance"]! != .null {
                let provenance = try p["provenance"]!.object("kind binding consentRevision restoreGeneration reference")
                let kind = try provenance["kind"]!.text()
                try require(["fixture", "staticObservation", "nativeObservation"].contains(kind), "provenance.kind")
                let prior = try Binding(provenance["binding"]!)
                let consent = try provenance["consentRevision"]!.number()
                let generation = try provenance["restoreGeneration"]!.number()
                try require(confinedPath(try provenance["reference"]!.text()), "provenance.reference")
                if prior != binding || consent != baseline.consentRevision || generation != baseline.generation { blocked.append("\(name).staleEvidence") }
            } else if state == "accepted" { blocked.append("\(name).missingProvenance") }
            if config != binding.configurationDigest { blocked.append("\(name).configurationChanged") }
            if state == "unknown" { unknown.append("\(name).unknown") }
            else if state != "accepted" && state != "absent" { blocked.append("\(name).\(state)") }
        }
        let capacity = try v["capacity"]!.object("unit availableDisk requiredDisk availableRAM requiredRAM diskReserve ramReserve samplesComplete supported")
        try require(capacity["unit"] == .string("bytes"), "capacity.unit")
        let ad = try capacity["availableDisk"]!.number(), rd = try capacity["requiredDisk"]!.number()
        let ar = try capacity["availableRAM"]!.number(), rr = try capacity["requiredRAM"]!.number()
        let dr = try capacity["diskReserve"]!.number(), mr = try capacity["ramReserve"]!.number()
        if !(try capacity["supported"]!.boolean()) { blocked.append("capacity.unsupported") }
        if !(try capacity["samplesComplete"]!.boolean()) { unknown.append("capacity.incompleteSamples") }
        for (name, available, required, reserve) in [("disk", ad, rd, dr), ("ram", ar, rr, mr)] {
            let (threshold, overflow) = required.addingReportingOverflow(reserve)
            if overflow { blocked.append("capacity.\(name)Overflow") }
            else if available < threshold { blocked.append("capacity.\(name)Shortage") }
        }
        let state: String; let reasons: [String]
        if !blocked.isEmpty { state = "blocked"; reasons = blocked + unknown }
        else if !unknown.isEmpty { state = "unknown"; reasons = unknown }
        else if evidence == "model" { state = "modelAllowed"; reasons = [] }
        else { state = "nativeUnverified"; reasons = ["authority.independentEnrollmentUnverified", "authority.nativeExecutionNotGranted"] }
        return Data(JSON.object(["schemaVersion": .uint(1), "state": .string(state), "reasons": .array(reasons.map(JSON.string)), "binding": binding.json]).canonical.utf8)
    }
}
