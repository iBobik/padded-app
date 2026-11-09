import Foundation
import CryptoKit

public enum LegacyStatus: String, Codable, CaseIterable {
    case creating, ready, deleting, deleted, forgetting
    case externallyRemoved = "externally-removed"
}
public struct LegacyIdentity: Codable, Equatable {
    public let domain: String
    public let controller: String
    public let controllerUID: Int64
    public let controllerGUID: UUID
    public let domainGUID: UUID
    public let uniqueID: Int64
    public let home: String
    public let shell: String
    public init(domain: String, controller: String, controllerUID: Int64, controllerGUID: UUID,
                domainGUID: UUID, uniqueID: Int64, home: String, shell: String) {
        self.domain = domain; self.controller = controller; self.controllerUID = controllerUID
        self.controllerGUID = controllerGUID; self.domainGUID = domainGUID; self.uniqueID = uniqueID
        self.home = home; self.shell = shell
    }
}
public struct DeletionJournal: Codable, Equatable {
    public let startedAt: String
    public let quarantineHome: String
    public let homeDevice: Int64
    public let homeInode: Int64
    public let deletedAt: String?
}
public struct ReconciliationJournal: Codable, Equatable {
    public let startedAt: String
    public let reason: String
    public let homePreserved: Bool
    public let reconciledAt: String?
}
public struct NativeMetadata: Codable, Equatable {
    public let schemaVersion: Int
    public let legacyScriptVersion: String
    public let identity: LegacyIdentity
    public let status: LegacyStatus
    public let createdAt: String
    public let deletion: DeletionJournal?
    public let reconciliation: ReconciliationJournal?
    public let originalSHA256: String
    public let displayNameAnnotation: String
}

/// Supplied fixture attributes ONLY. No stat, directory, account or ownership query.
public struct SourceTrust: Equatable {
    public enum Location { case active, receipt }
    public var owner: Int = 0
    public var group: Int = 0
    public var mode: Int
    public var parentMode: Int
    public var hasACL = false
    public var isSymlink = false
    public var parentIsSymlink = false
    public var parentHasACL = false
    public var parentOwner = 0
    public var parentGroup = 0
    public var location: Location
    public init(location: Location) {
        self.location = location
        mode = location == .active ? 0o644 : 0o600
        parentMode = location == .active ? 0o755 : 0o700
    }
    var trusted: Bool {
        owner == 0 && group == 0 && parentOwner == 0 && parentGroup == 0 && !hasACL && !isSymlink &&
        !parentIsSymlink && !parentHasACL && mode == (location == .active ? 0o644 : 0o600) &&
        parentMode == (location == .active ? 0o755 : 0o700)
    }
}

public enum LegacyImporter {
    public static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    public static func parse(_ data: Data, expected: LegacyIdentity, trust: SourceTrust,
                             displayNameAnnotation: String = "SYNTHETIC Žluťoučký 🧪") throws -> NativeMetadata {
        guard trust.trusted else { throw ImportFailure.untrustedSource }
        let fields = try StrictPlist.read(data)
        func string(_ key: String) throws -> String {
            guard let value = fields[key] else { throw ImportFailure.missing(key) }
            guard case let .string(text) = value else { throw ImportFailure.wrongType(key) }; return text
        }
        func integer(_ key: String) throws -> Int64 {
            guard let value = fields[key] else { throw ImportFailure.missing(key) }
            guard case let .integer(number) = value else { throw ImportFailure.wrongType(key) }; return number
        }
        func bool(_ key: String) throws -> Bool {
            guard let value = fields[key] else { throw ImportFailure.missing(key) }
            guard case let .boolean(flag) = value else { throw ImportFailure.wrongType(key) }; return flag
        }
        func guid(_ key: String) throws -> UUID {
            guard let value = UUID(uuidString: try string(key)) else { throw ImportFailure.identity(key) }; return value
        }
        let version = try string("ScriptVersion")
        guard version == "0.4.11" else { throw ImportFailure.unsupported("legacy-version:\(version):historical-unverified") }
        if fields["SchemaVersion"] != nil {
            guard try integer("SchemaVersion") == 1 else { throw ImportFailure.unsupported("native-schema-version") }
        }
        guard let status = LegacyStatus(rawValue: try string("Status")) else { throw ImportFailure.unsupported("status") }
        let domain = try string("Domain"), controller = try string("Controller")
        func shortName(_ name: String) -> Bool {
            name.range(of: "^[a-z_][a-z0-9_-]{0,30}$", options: .regularExpression) != nil
        }
        guard shortName(domain), shortName(controller) else { throw ImportFailure.identity("short-name") }
        let identity = try LegacyIdentity(domain: domain, controller: controller,
            controllerUID: integer("ControllerUID"), controllerGUID: guid("ControllerGeneratedUID"),
            domainGUID: guid("GeneratedUID"), uniqueID: integer("UniqueID"), home: string("Home"), shell: string("Shell"))
        guard identity.controllerUID > 0, identity.uniqueID > 0, identity.controllerUID != identity.uniqueID,
              identity.controllerGUID != identity.domainGUID, identity.home == "/Users/\(domain)", identity.shell == "/bin/zsh",
              identity == expected else { throw ImportFailure.identity("controller-domain-binding") }
        func timestamp(_ key: String) throws -> String {
            let value = try string(key)
            let formatter = ISO8601DateFormatter()
            guard value.range(of: "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$", options: .regularExpression) != nil,
                  let date = formatter.date(from: value), formatter.string(from: date) == value else { throw ImportFailure.wrongType(key) }
            return value
        }
        let created = try timestamp("CreatedAt")
        var allowed: Set<String> = ["Domain", "Controller", "ControllerUID", "ControllerGeneratedUID", "GeneratedUID", "UniqueID",
            "Home", "Shell", "CreatedAt", "ScriptVersion", "Status", "SchemaVersion"]
        var deletion: DeletionJournal?, reconciliation: ReconciliationJournal?
        if status == .deleting || status == .deleted {
            allowed.formUnion(["DeletionStartedAt", "QuarantineHome", "HomeDevice", "HomeInode"])
            if status == .deleted { allowed.insert("DeletedAt") }
            let started = try timestamp("DeletionStartedAt"), quarantine = try string("QuarantineHome")
            let device = try integer("HomeDevice"), inode = try integer("HomeInode")
            // These are uninterpreted metadata paths, never inspected or executed.
            guard quarantine.hasPrefix("/Users/Deleted Users/Padded/\(domain)-"),
                  quarantine.hasSuffix(identity.domainGUID.uuidString), !quarantine.contains("/../"),
                  device >= 0, inode > 0 else { throw ImportFailure.identity("deletion-journal") }
            deletion = try DeletionJournal(startedAt: started, quarantineHome: quarantine, homeDevice: device, homeInode: inode,
                                            deletedAt: status == .deleted ? timestamp("DeletedAt") : nil)
        }
        if status == .forgetting || status == .externallyRemoved {
            allowed.formUnion(["ReconciliationStartedAt", "ReconciliationReason", "HomePreserved"])
            if status == .externallyRemoved { allowed.insert("ReconciledAt") }
            let started = try timestamp("ReconciliationStartedAt"), reason = try string("ReconciliationReason")
            let preserved = try bool("HomePreserved")
            guard reason == "external-account-and-home-removal", !preserved else { throw ImportFailure.identity("reconciliation-journal") }
            reconciliation = try ReconciliationJournal(startedAt: started, reason: reason, homePreserved: preserved,
                reconciledAt: status == .externallyRemoved ? timestamp("ReconciledAt") : nil)
        }
        guard Set(fields.keys).isSubset(of: allowed) else { throw ImportFailure.unsupported("unknown-or-wrong-phase-field") }
        let isReceipt = status == .deleted || status == .externallyRemoved
        guard (trust.location == .receipt) == isReceipt else { throw ImportFailure.identity("source-location-phase") }
        guard displayNameAnnotation.count <= 100, !displayNameAnnotation.isEmpty,
              displayNameAnnotation.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) else {
            throw ImportFailure.wrongType("display-name-annotation")
        }
        return NativeMetadata(schemaVersion: 1, legacyScriptVersion: version, identity: identity, status: status,
            createdAt: created, deletion: deletion, reconciliation: reconciliation,
            originalSHA256: sha256(data), displayNameAnnotation: displayNameAnnotation)
    }
}

public enum CredentialAvailability: String, Codable, CaseIterable { case absent, available, locked, denied, error }
public enum SyntheticToken: String, Codable { case fixtureA = "non-authenticating-token-A", fixtureB = "non-authenticating-token-B" }
public enum PendingPhase: String { case prepared, readyForResolution }
public struct TokenItem {
    public static let finalService = "io.padded.account-password.v1"
    public static let pendingService = "io.padded.account-password.pending.v1"
    public var service: String
    public var account: String
    public var token: SyntheticToken
    public var controllerGUID: UUID?
    public var domainGUID: UUID?
    public var operationID: UUID?
    public var phase: PendingPhase?
    public init(service: String, account: String, token: SyntheticToken, controllerGUID: UUID? = nil,
                domainGUID: UUID? = nil, operationID: UUID? = nil, phase: PendingPhase? = nil) {
        self.service = service; self.account = account; self.token = token
        self.controllerGUID = controllerGUID; self.domainGUID = domainGUID; self.operationID = operationID; self.phase = phase
    }
}
public enum TokenResolution: Equatable {
    case absent, locked, denied, error, conflict, unbound, available(SyntheticToken), pendingBound(SyntheticToken)
}
public enum SyntheticCredentialResolver {
    public static func resolve(availability: CredentialAvailability, items: [TokenItem], identity: LegacyIdentity,
                               operationID: UUID, phase: PendingPhase) -> TokenResolution {
        switch availability {
        case .absent: return items.isEmpty ? .absent : .conflict
        case .locked: return .locked
        case .denied: return .denied
        case .error: return .error
        case .available: break
        }
        guard !items.isEmpty else { return .error }
        var final: [SyntheticToken] = [], pending: [SyntheticToken] = []
        for item in items {
            guard item.controllerGUID == identity.controllerGUID, item.domainGUID == identity.domainGUID else { return .unbound }
            if item.service == TokenItem.finalService {
                guard item.account == identity.domainGUID.uuidString else { return .unbound }
                final.append(item.token)
            } else if item.service == TokenItem.pendingService {
                guard item.account == identity.domain, item.operationID == operationID, item.phase == phase,
                      phase == .readyForResolution else { return .unbound }
                pending.append(item.token)
            } else { return .unbound }
        }
        guard Set((final + pending).map(\.rawValue)).count == 1 else { return .conflict }
        if let token = final.first { return .available(token) }
        return .pendingBound(pending[0]) // Never silently promote into a ready final item.
    }
}

public enum CredentialCleanupDebt: String, Codable { case none, retainedActiveTransaction, blockedLookup }
public struct ImportedTransaction: Equatable {
    public let active: NativeMetadata?
    public let receipt: NativeMetadata?
    public let credentialCleanupDebt: CredentialCleanupDebt
    public init(active: NativeMetadata?, receipt: NativeMetadata?, credentialAvailability: CredentialAvailability) throws {
        guard active != nil || receipt != nil else { throw ImportFailure.missing("transaction") }
        if let active, [.deleted, .externallyRemoved].contains(active.status) { throw ImportFailure.ambiguous("active-phase") }
        if let receipt, ![.deleted, .externallyRemoved].contains(receipt.status) { throw ImportFailure.ambiguous("receipt-phase") }
        if let active, let receipt {
            guard active.identity == receipt.identity,
                  (active.status == .deleting && receipt.status == .deleted &&
                   active.deletion?.startedAt == receipt.deletion?.startedAt &&
                   active.deletion?.quarantineHome == receipt.deletion?.quarantineHome &&
                   active.deletion?.homeDevice == receipt.deletion?.homeDevice && active.deletion?.homeInode == receipt.deletion?.homeInode) ||
                  (active.identity == receipt.identity && active.status == .forgetting && receipt.status == .externallyRemoved &&
                   active.reconciliation?.startedAt == receipt.reconciliation?.startedAt &&
                   active.reconciliation?.reason == receipt.reconciliation?.reason && active.reconciliation?.homePreserved == receipt.reconciliation?.homePreserved)
            else { throw ImportFailure.ambiguous("receipt-active-binding") }
        }
        self.active = active; self.receipt = receipt
        if [.locked, .denied, .error].contains(credentialAvailability) { credentialCleanupDebt = .blockedLookup }
        else if active != nil && receipt != nil { credentialCleanupDebt = .retainedActiveTransaction }
        else { credentialCleanupDebt = .none }
    }
}
