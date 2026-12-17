import CryptoKit
import Foundation

// Linked in place of Padded/CredentialKey.swift, only into the credential check.
enum CredentialKey {
    private enum Denial: Error {
        case authenticationRequired
    }

    // Shared only by the two synthetic builds so they can exchange fixtures.
    private static let fixtureKey = SymmetricKey(data: SHA256.hash(data: Data("Padded mock credential key".utf8)))

    static func generate() throws -> (publicKey: P256.KeyAgreement.PublicKey, wrappedKey: Data) {
        let key = P256.KeyAgreement.PrivateKey()
        let wrapped = try ChaChaPoly.seal(key.rawRepresentation, using: fixtureKey)
        return (key.publicKey, wrapped.combined)
    }

    final class UnlockContext: Sendable {
        private let approved: Bool

        init(allowInteraction: Bool, reason: String) {
            approved = allowInteraction && ProcessInfo.processInfo.environment["PADDED_MOCK_TOUCH_ID"] == "approved"
        }

        func restore(_ wrappedKey: Data) throws -> P256.KeyAgreement.PrivateKey {
            guard approved else { throw Denial.authenticationRequired }
            let raw = try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: wrappedKey), using: fixtureKey)
            return try P256.KeyAgreement.PrivateKey(rawRepresentation: raw)
        }

        func invalidate() {}
    }
}
