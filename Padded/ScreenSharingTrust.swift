import Foundation
import Darwin

@MainActor
final class ScreenSharingTrust {
    static let local = ScreenSharingTrust {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                 appropriateFor: nil, create: false)
        #if PADDED_TEST_APP
        return support.appendingPathComponent("Padded/TestCredentials/ScreenSharingHostKey.sha256")
        #else
        return support.appendingPathComponent("Padded/ScreenSharingHostKey.sha256")
        #endif
    }

    struct Attempt {
        fileprivate let fingerprint: Data
        fileprivate let enrollment: UUID?
    }

    enum Failure: LocalizedError {
        case invalidPin, changedKey, enrollmentInProgress

        var errorDescription: String? {
            switch self {
            case .invalidPin:
                return "Otisk místního Screen Sharing nelze načíst."
            case .changedKey:
                return "Klíč místního Screen Sharing se změnil. Pokud je změna očekávaná, zvol Relace → Zapomenout identitu místního serveru."
            case .enrollmentInProgress:
                return "První ověření místního Screen Sharing už probíhá. Zkus to po jeho dokončení."
            }
        }
    }

    private let location: () throws -> URL
    private var enrollment: UUID?

    init(location: @escaping () throws -> URL) { self.location = location }

    func hasStoredKey() throws -> Bool { try read(location()) != nil }

    func begin(fingerprint: Data) throws -> Attempt {
        guard fingerprint.count == 32 else { throw Failure.invalidPin }
        if let saved = try read(location()) {
            guard saved == fingerprint else { throw Failure.changedKey }
            return Attempt(fingerprint: fingerprint, enrollment: nil)
        }
        guard enrollment == nil else { throw Failure.enrollmentInProgress }
        let token = UUID()
        enrollment = token
        return Attempt(fingerprint: fingerprint, enrollment: token)
    }

    func check(_ attempt: Attempt) throws {
        if let saved = try read(location()) {
            guard saved == attempt.fingerprint else { throw Failure.changedKey }
        } else {
            guard let token = attempt.enrollment, enrollment == token else { throw Failure.changedKey }
        }
    }

    func confirm(_ attempt: Attempt) throws {
        try check(attempt)
        let path = try location()
        if try read(path) != nil { return }
        let directory = path.deletingLastPathComponent()
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                    attributes: [.posixPermissions: 0o700])
        let temporary = directory.appendingPathComponent(".host-key-\(UUID().uuidString)")
        try attempt.fingerprint.write(to: temporary, options: .withoutOverwriting)
        defer { try? manager.removeItem(at: temporary) }
        // Publish the complete pin atomically without overwriting one added by another instance.
        do { try manager.linkItem(at: temporary, to: path) }
        catch CocoaError.fileWriteFileExists {
            guard try read(path) == attempt.fingerprint else { throw Failure.changedKey }
        }
    }

    func end(_ attempt: Attempt) {
        if enrollment == attempt.enrollment { enrollment = nil }
    }

    func forget() throws {
        do { try FileManager.default.removeItem(at: location()) }
        catch CocoaError.fileNoSuchFile {}
        enrollment = nil
    }

    private func read(_ path: URL) throws -> Data? {
        let fd = open(path.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        if fd < 0, errno == ENOENT { return nil }
        guard fd >= 0 else { throw Failure.invalidPin }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_uid == geteuid(), info.st_size == 32,
              info.st_mode & S_IFMT == S_IFREG,
              let data = try file.read(upToCount: 33), data.count == 32
        else { throw Failure.invalidPin }
        return data
    }
}
