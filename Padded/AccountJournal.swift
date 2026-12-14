import Foundation

// Only one account creation may be outstanding for this host user. The
// advisory lock dies with the process; the atomic record survives it.
final class AccountJournal {
    struct Record: Codable, Equatable {
        let id: UUID
        let account: String
        let label: String
        let color: String
        var verified: DomainAccount.Identity?

        init(account: String, label: String, color: String) {
            id = UUID()
            self.account = account
            self.label = label
            self.color = color
        }

        func check(_ actual: DomainAccount.Identity?) throws -> DomainAccount.Identity {
            guard let verified else { throw DomainAccount.Failure.changed }
            try verified.verify(actual)
            return verified
        }
    }

    enum Failure: LocalizedError {
        case busy, pending, invalid
        var errorDescription: String? {
            switch self {
            case .busy: "Jiná instance Padded právě spravuje účet."
            case .pending: "Nejdřív vyřeš rozpracovanou doménu v přehledu."
            case .invalid: "Rozpracovanou změnu účtu nelze bezpečně načíst."
            }
        }
    }

    private let lock: FileHandle
    private let file: URL
    let staging: URL

    init(directory: URL = URL.applicationSupportDirectory.appending(path: "Padded/Provisioning")) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        var info = stat()
        guard lstat(directory.path, &info) == 0, info.st_uid == geteuid(),
              info.st_mode & S_IFMT == S_IFDIR, info.st_mode & 0o777 == 0o700 else { throw Failure.invalid }
        let fd = open(directory.appending(path: "lock").path,
                      O_CREAT | O_EXLOCK | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW | O_RDWR, 0o600)
        guard fd >= 0 else { throw Failure.busy }
        lock = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        file = directory.appending(path: "pending.json")
        staging = directory.appending(path: "Encrypted")
    }

    func read() throws -> Record? {
        let fd = open(file.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
        if fd < 0 && errno == ENOENT { return nil }
        guard fd >= 0 else { throw Failure.invalid }
        let reader = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_uid == geteuid(), info.st_mode & S_IFMT == S_IFREG,
              (1...65536).contains(info.st_size), let data = try reader.read(upToCount: 65536),
              let record = try? JSONDecoder().decode(Record.self, from: data) else { throw Failure.invalid }
        try DomainAccount.validate(record.account)
        return record
    }

    func begin(_ record: Record) throws {
        guard try read() == nil else { throw Failure.pending }
        try DomainAccount.validate(record.account)
        guard record.verified == nil, record.label.utf8.count <= 1024 else { throw Failure.invalid }
        try JSONEncoder().encode(record).write(to: file, options: .atomic)
    }

    func confirm(_ record: Record, identity: DomainAccount.Identity) throws -> Record {
        guard try read() == record, record.verified == nil else { throw Failure.invalid }
        var result = record
        result.verified = identity
        try JSONEncoder().encode(result).write(to: file, options: .atomic)
        return result
    }

    func finish(_ record: Record) throws {
        guard try read() == record else { throw Failure.invalid }
        try FileManager.default.removeItem(at: file)
    }
}
