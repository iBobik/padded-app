import Foundation

// One random token per connection, never an account, password or user input.
// Only literal event names and numeric measurements cross the logging boundary.
struct SessionLog: Sendable {
    static let directory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/Padded", isDirectory: true)
    static let writer = LogWriter(directory: directory)
    let id = String(UUID().uuidString.prefix(8))
    private let start = ContinuousClock.now

    func record(_ event: StaticString, _ fields: [String: Int] = [:]) {
        let ms = start.duration(to: .now).logMilliseconds
        let values = fields.keys.sorted().map { "\($0)=\(fields[$0]!)" }.joined(separator: " ")
        Self.writer.append("session=\(id) ms=\(ms) \(event) \(values)")
    }
}

extension Duration {
    var logMilliseconds: Int {
        Int(components.seconds * 1000 + components.attoseconds / 1_000_000_000_000_000)
    }
}

// All sessions share a serial writer. Never wait for disk on the UI or RFB queue.
final class LogWriter: Sendable {
    private let queue = DispatchQueue(label: "cz.poboril.padded.logs", qos: .utility)
    private let directory: URL
    private let limit: Int

    init(directory: URL, limit: Int = 2 * 1024 * 1024) {
        self.directory = directory
        self.limit = limit
    }

    func append(_ line: String) {
        let date = Date()
        queue.async { [self] in
            let stamp = date.ISO8601Format(.iso8601(timeZone: .gmt, includingFractionalSeconds: true))
            let data = Data("\(stamp) \(line)\n".utf8)
            guard data.count <= limit else { return }
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                        attributes: [.posixPermissions: 0o700])
                let dir = open(directory.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
                guard dir >= 0 else { return }
                defer { close(dir) }
                let file = "sessions.log"
                var info = stat()
                if fstatat(dir, file, &info, AT_SYMLINK_NOFOLLOW) == 0 {
                    guard info.st_mode & S_IFMT == S_IFREG, info.st_uid == geteuid(), info.st_nlink == 1 else { return }
                    if info.st_size + off_t(data.count) > limit {
                        guard renameat(dir, file, dir, "sessions.previous.log") == 0 else { return }
                    }
                }
                let fd = openat(dir, file, O_WRONLY | O_APPEND | O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK, 0o600)
                guard fd >= 0 else { return }
                let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
                defer { try? handle.close() }
                try handle.write(contentsOf: data)
            } catch {
                // Disk failures must not interrupt a remote session.
            }
        }
    }

    func flush() { queue.sync {} }
}

// Decode every delta in order, but make only one expensive CGImage copy per
// burst. Both limits are important: yield to input even on a busy connection.
enum FramePump {
    static func drain(wait: UInt32, read: (UInt32) throws -> Bool,
                      now: () -> ContinuousClock.Instant = { .now }) rethrows -> Int {
        guard try read(wait) else { return 0 }
        let end = now().advanced(by: .milliseconds(6))
        var count = 1
        while count < 16, now() < end, try read(0) { count += 1 }
        return count
    }
}

struct SessionStats {
    var messages = 0, batches = 0, frames = 0
    var peakRead = 0, peakCopy = 0, peakQueue = 0, peakSend = 0

    func fields(backlog: Int) -> [String: Int] {
        ["messages": messages, "batches": batches, "frames": frames, "backlog_bytes": backlog,
         "max_read_ms": peakRead, "max_copy_ms": peakCopy, "max_queue_ms": peakQueue,
         "max_send_ms": peakSend]
    }
}
