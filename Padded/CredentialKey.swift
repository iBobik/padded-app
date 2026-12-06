#if !PADDED_TEST_PLAINTEXT
import CryptoKit
import Foundation
import LocalAuthentication
import Security

enum CredentialKey {
    private struct BiometricsUnavailable: LocalizedError {
        var errorDescription: String? {
            "Bez dostupného a nastaveného Touch ID nelze heslo bezpečně uložit."
        }
    }

    static func generate() throws -> (publicKey: P256.KeyAgreement.PublicKey, wrappedKey: Data) {
        guard SecureEnclave.isAvailable,
              LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        else { throw BiometricsUnavailable() }
        var error: Unmanaged<CFError>?
        guard let access = SecAccessControlCreateWithFlags(
            nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, [.privateKeyUsage, .biometryCurrentSet], &error
        ) else {
            if let error { throw error.takeRetainedValue() }
            throw BiometricsUnavailable()
        }
        let key = try SecureEnclave.P256.KeyAgreement.PrivateKey(accessControl: access)
        return (key.publicKey, key.dataRepresentation)
    }

    // Configure before sending to the worker. Cancellation may invalidate the
    // same context while LocalAuthentication is waiting for the user.
    final class UnlockContext: @unchecked Sendable {
        private let context = LAContext()

        init(allowInteraction: Bool) {
            context.localizedReason = "Odemknout uložené heslo domény v Padded"
            context.localizedFallbackTitle = ""
            context.interactionNotAllowed = !allowInteraction
        }

        func restore(_ wrappedKey: Data) throws -> SecureEnclave.P256.KeyAgreement.PrivateKey {
            try SecureEnclave.P256.KeyAgreement.PrivateKey(
                dataRepresentation: wrappedKey, authenticationContext: context)
        }

        func invalidate() {
            context.invalidate()
        }
    }
}
#endif
