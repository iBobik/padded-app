#if !PADDED_TEST_PLAINTEXT
import Foundation
import Security

enum LoginStore {
    // This app uses the local file-based login Keychain. Disable its optional
    // UI for the lifetime of this process, including add and update operations.
    private static let noInteraction = SecKeychainSetUserInteractionAllowed(false)

    private static func requireSilentAccess() throws {
        guard noInteraction == errSecSuccess else { throw Failure(status: noInteraction) }
    }
    private static func item(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "org.padded.localvnc.signed.127.0.0.1:5900",
         kSecAttrAccount as String: account,
         kSecAttrSynchronizable as String: false]
    }

    struct Failure: LocalizedError {
        let status: OSStatus
        var errorDescription: String? {
            if status == errSecInteractionNotAllowed || status == errSecAuthFailed {
                return "Klíčenka nepovolila přístup bez dotazu. Pro toto spojení můžeš zadat heslo ručně."
            }
            return "Klíčenka: \(SecCopyErrorMessageString(status, nil) as String? ?? String(status))"
        }
    }

    static func load(_ account: String) throws -> String? {
        try requireSilentAccess()
        var query = item(account)
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw Failure(status: status) }
        guard let bytes = result as? Data, let value = String(data: bytes, encoding: .utf8)
        else { throw Failure(status: errSecDecode) }
        return value
    }

    static func save(_ value: String, for account: String) throws {
        try requireSilentAccess()
        let query = item(account)
        let data = [kSecValueData as String: Data(value.utf8)]
        var status = SecItemAdd(query.merging(data) { _, new in new } as CFDictionary, nil)
        if status == errSecDuplicateItem {
            status = SecItemUpdate(query as CFDictionary, data as CFDictionary)
        }
        guard status == errSecSuccess else { throw Failure(status: status) }
    }
}
#endif
