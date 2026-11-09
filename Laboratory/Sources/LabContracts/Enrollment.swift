import Foundation

/// An inert value model of the history a future runner must retain OUTSIDE
/// replaceable guest state. No serialization, enrollment ceremony, credential,
/// cryptographic verification or native authority is provided by this type.
/// `expected` must be separately established; equality with fixture JSON is not
/// independent native provenance. All successful methods mean modelAllowed.
public struct EnrollmentHistory {
    public struct Entry: Equatable {
        public let binding: Binding
        public let approvalReference, consentReference: String
    }
    public private(set) var entries: [Entry] = []
    private var usedRuns = Set<String>(), usedChallenges = Set<String>(), usedEndpoints = Set<String>()
    public init() {}

    public mutating func enroll(_ candidate: Binding, expected: Binding, retainedHighWatermark: UInt64,
                                approvalReference: String, consentReference: String) throws {
        try require(entries.isEmpty, "enrollment.duplicate")
        try require(retainedHighWatermark == 0, "enrollment.historyMissing")
        try require(candidate == expected, "enrollment.bindingMismatch")
        try references(approvalReference, consentReference)
        entries.append(Entry(binding: candidate, approvalReference: approvalReference, consentReference: consentReference))
    }

    private func references(_ approval: String, _ consent: String) throws {
        try require(confinedPath(approval) && confinedPath(consent) && approval != consent, "enrollment.renewedAuthorityMissing")
    }

    /// Replacement is not a second enroll. It preserves history and requires
    /// separately renewed, exact-bound model authority and increasing revision.
    public mutating func replace(_ candidate: Binding, expected: Binding, retainedHighWatermark: UInt64,
                                 previousRevision: UInt64, approvalReference: String, consentReference: String) throws {
        guard let prior = entries.last else { throw ContractError("enrollment.historyMissing") }
        try require(retainedHighWatermark == prior.binding.enrollmentRevision && previousRevision == retainedHighWatermark, "enrollment.rollback")
        try require(candidate == expected && candidate.cloneID == prior.binding.cloneID && candidate.hardwareID == prior.binding.hardwareID, "enrollment.bindingMismatch")
        try require(candidate.enrollmentRevision > retainedHighWatermark, "enrollment.revisionNotRenewed")
        try references(approvalReference, consentReference)
        try require(!entries.contains { $0.approvalReference == approvalReference || $0.consentReference == consentReference }, "enrollment.authorityNotRenewed")
        try require(entries.count < 4096, "enrollment.bound")
        entries.append(Entry(binding: candidate, approvalReference: approvalReference, consentReference: consentReference))
    }

    /// A run can be consumed once. The retained high watermark detects restoring
    /// an older history snapshot; the caller must not derive it from the guest.
    public mutating func consumeRun(_ candidate: Binding, expected: Binding, syntheticGUID: String, retainedHighWatermark: UInt64) throws -> String {
        guard let pin = entries.last?.binding else { throw ContractError("enrollment.missing") }
        try require(pin.enrollmentRevision == retainedHighWatermark && candidate.enrollmentRevision == retainedHighWatermark, "enrollment.rollback")
        try require(candidate == expected, "enrollment.staleOrWrongBinding")
        try require(candidate.cloneID == pin.cloneID && candidate.hardwareID == pin.hardwareID, "enrollment.wrongClone")
        try require(candidate.peerKeyDigest == pin.peerKeyDigest, "enrollment.changedKey")
        try require(candidate.runnerCodeDigest == pin.runnerCodeDigest && candidate.configurationDigest == pin.configurationDigest && candidate.baselineDigest == pin.baselineDigest && candidate.syntheticGUIDs == pin.syntheticGUIDs, "enrollment.evidenceInvalidated")
        try require(!syntheticGUID.isEmpty && candidate.syntheticGUIDs.contains(syntheticGUID), "enrollment.unknownGUID")
        try require(!usedRuns.contains(candidate.runID) && !usedChallenges.contains(candidate.challenge) && !usedEndpoints.contains(candidate.endpointID), "enrollment.replay")
        try require(usedRuns.count < 4096, "enrollment.bound")
        usedRuns.insert(candidate.runID); usedChallenges.insert(candidate.challenge); usedEndpoints.insert(candidate.endpointID)
        return "modelAllowed"
    }

    /// Creating a new clone is NOT restoring a sibling's baseline or just
    /// renaming it. This checks declared model identities, not actual hardware.
    public static func independentClones(_ a: Binding, _ b: Binding, writableNamespaceA: String, writableNamespaceB: String) throws {
        try require(a.cloneID != b.cloneID && a.hardwareID != b.hardwareID && a.peerKeyDigest != b.peerKeyDigest && Set(a.syntheticGUIDs).isDisjoint(with: b.syntheticGUIDs), "enrollment.cloneCollision")
        try require(confinedPath(writableNamespaceA) && confinedPath(writableNamespaceB) && writableNamespaceA != writableNamespaceB && !writableNamespaceA.hasPrefix(writableNamespaceB + "/") && !writableNamespaceB.hasPrefix(writableNamespaceA + "/"), "enrollment.sharedWritableState")
    }
}

/// Conditional SSH policy model only. This does not select SSH, open a socket,
/// read user configuration, or claim a known-hosts hash establishes bootstrap.
public struct SSHPolicy {
    public let strictKnownKey, isolatedTrust, isolatedConfiguration: Bool
    public let independentEnrollmentReference: String?
    public let personalAgent, inheritedKeys, inheritedConfiguration, multiplexReuse: Bool
    public init(strictKnownKey: Bool, independentEnrollmentReference: String?, isolatedTrust: Bool, isolatedConfiguration: Bool,
                personalAgent: Bool, inheritedKeys: Bool, inheritedConfiguration: Bool, multiplexReuse: Bool) {
        self.strictKnownKey = strictKnownKey; self.independentEnrollmentReference = independentEnrollmentReference
        self.isolatedTrust = isolatedTrust; self.isolatedConfiguration = isolatedConfiguration
        self.personalAgent = personalAgent; self.inheritedKeys = inheritedKeys; self.inheritedConfiguration = inheritedConfiguration; self.multiplexReuse = multiplexReuse
    }
    public func validateModel(knownKeyDigest: String?, offeredKeyDigest: String) throws -> String {
        try require(strictKnownKey && independentEnrollmentReference.map(confinedPath) == true && isolatedTrust && isolatedConfiguration && !personalAgent && !inheritedKeys && !inheritedConfiguration && !multiplexReuse, "ssh.unsafePolicy")
        try require(knownKeyDigest != nil && digest(offeredKeyDigest) && knownKeyDigest == offeredKeyDigest, "ssh.unknownOrChangedKey")
        return "modelAllowed"
    }
}
