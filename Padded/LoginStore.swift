#if !PADDED_TEST_PLAINTEXT
import CryptoKit
import Darwin
import Foundation

enum LoginStore {
    private struct Record: Codable {
        let version: Int
        let wrappedKey: Data
        let encapsulatedKey: Data
        let ciphertext: Data
    }

    private enum Failure: LocalizedError {
        case invalidRecord
        case unlockFailed

        var errorDescription: String? {
            switch self {
            case .invalidRecord:
                return "Uložené heslo nelze načíst. Zadej heslo domény znovu."
            case .unlockFailed:
                return "Heslo se nepodařilo odemknout přes Touch ID. Zkus to znovu nebo zadej heslo domény ručně."
            }
        }
    }

    private static let version = 1
    private static let suite = HPKE.Ciphersuite.P256_SHA256_AES_GCM_256
    private static let maxRecordSize = 4096

    static func load(
        _ account: String, directory: URL? = nil, allowInteraction: Bool = true,
        reason: String = "Odemknout uložené heslo domény v Padded"
    ) async throws -> String? {
        guard let path = try location(account, directory: directory, create: false) else { return nil }
        let fd = open(path.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        if fd < 0, errno == ENOENT { return nil }
        guard fd >= 0 else { throw fileError() }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_uid == geteuid(),
              info.st_mode & S_IFMT == S_IFREG, info.st_mode & 0o777 == 0o600,
              (1...Int64(maxRecordSize)).contains(info.st_size),
              let data = try file.read(upToCount: maxRecordSize + 1), data.count == info.st_size
        else { throw Failure.invalidRecord }
        let record = try JSONDecoder().decode(Record.self, from: data)
        guard record.version == version else { throw Failure.invalidRecord }

        let context = CredentialKey.UnlockContext(allowInteraction: allowInteraction, reason: reason)
        defer { context.invalidate() }

        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            let secret: String = try await withCheckedThrowingContinuation { continuation in
                // Secure Enclave key agreement may block while the system shows Touch ID.
                DispatchQueue.global(qos: .userInitiated).async {
                    do {
                        let key = try context.restore(record.wrappedKey)
                        var recipient = try HPKE.Recipient(
                            privateKey: key, ciphersuite: suite, info: encryptionInfo(account),
                            encapsulatedKey: record.encapsulatedKey)
                        let plaintext = try recipient.open(record.ciphertext)
                        guard let value = String(data: plaintext, encoding: .utf8), !value.isEmpty
                        else { throw Failure.invalidRecord }
                        continuation.resume(returning: value)
                    } catch {
                        continuation.resume(throwing: Failure.unlockFailed)
                    }
                }
            }
            try Task.checkCancellation()
            return secret
        } onCancel: {
            context.invalidate()
        }
    }

    static func save(_ value: String, for account: String, directory: URL? = nil) throws {
        let key = try CredentialKey.generate()
        var sender = try HPKE.Sender(recipientKey: key.publicKey, ciphersuite: suite, info: encryptionInfo(account))
        let ciphertext = try sender.seal(Data(value.utf8))
        let record = Record(version: version, wrappedKey: key.wrappedKey,
                            encapsulatedKey: sender.encapsulatedKey, ciphertext: ciphertext)
        let encoded = try JSONEncoder().encode(record)
        guard encoded.count <= maxRecordSize,
              let path = try location(account, directory: directory, create: true)
        else { throw Failure.invalidRecord }

        let template = path.deletingLastPathComponent().appendingPathComponent(".new.XXXXXX")
        var temporary = template.path.utf8CString
        let fd = temporary.withUnsafeMutableBufferPointer { mkstemp($0.baseAddress!) }
        guard fd >= 0 else { throw fileError() }
        let temporaryPath = temporary.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
        defer { unlink(temporaryPath) }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        try file.write(contentsOf: encoded)
        try file.synchronize()
        guard rename(temporaryPath, path.path) == 0 else { throw fileError() }
    }

    // Checks the container only. Does not read the record or prompt Touch ID.
    static func hasRecord(_ account: String, directory: URL? = nil) throws -> Bool {
        guard let path = try location(account, directory: directory, create: false) else { return false }
        var info = stat()
        if lstat(path.path, &info) != 0 {
            if errno == ENOENT { return false }
            throw fileError()
        }
        guard info.st_uid == geteuid(), info.st_mode & S_IFMT == S_IFREG,
              info.st_mode & 0o777 == 0o600, (1...Int64(maxRecordSize)).contains(info.st_size)
        else { throw Failure.invalidRecord }
        return true
    }

    // Both locations use identical account-bound HPKE context. Never replace
    // another credential while recovering from a crash.
    static func promote(_ account: String, from staging: URL, to directory: URL? = nil) throws -> Bool {
        guard try hasRecord(account, directory: staging),
              let source = try location(account, directory: staging, create: false) else { return false }
        var info = stat()
        guard lstat(source.path, &info) == 0,
              let destination = try location(account, directory: directory, create: true) else { throw Failure.invalidRecord }
        if link(source.path, destination.path) != 0 {
            var other = stat()
            guard errno == EEXIST, lstat(destination.path, &other) == 0,
                  info.st_dev == other.st_dev, info.st_ino == other.st_ino else { throw Failure.invalidRecord }
        }
        return true
    }

    static func remove(_ account: String, directory: URL? = nil) throws {
        guard let path = try location(account, directory: directory, create: false) else { return }
        guard unlink(path.path) == 0 || errno == ENOENT else { throw fileError() }
    }

    private static func encryptionInfo(_ account: String) -> Data {
        Data("cz.poboril.padded.credentials.v1\u{0}127.0.0.1:5900\u{0}\(account)".utf8)
    }

    private static func location(_ account: String, directory: URL?, create: Bool) throws -> URL? {
        let manager = FileManager.default
        let root: URL
        if let directory {
            root = directory
        } else {
            root = try manager.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                   appropriateFor: nil, create: create)
                .appendingPathComponent("Padded/EncryptedCredentials", isDirectory: true)
        }
        if create {
            try manager.createDirectory(at: root, withIntermediateDirectories: true,
                                        attributes: [.posixPermissions: 0o700])
        }
        var info = stat()
        if lstat(root.path, &info) != 0 {
            if !create, errno == ENOENT { return nil }
            throw fileError()
        }
        guard info.st_uid == geteuid(), info.st_mode & S_IFMT == S_IFDIR,
              info.st_mode & 0o777 == 0o700 else { throw Failure.invalidRecord }
        let name = SHA256.hash(data: Data(account.utf8)).map { String(format: "%02x", $0) }.joined()
        return root.appendingPathComponent(name)
    }

    private static func fileError() -> NSError {
        NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
    }
}
#endif
