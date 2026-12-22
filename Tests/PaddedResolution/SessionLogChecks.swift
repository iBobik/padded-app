import Foundation

@main
enum SessionLogChecks {
    static func main() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let writer = LogWriter(directory: directory, limit: 80)
        for i in 1...3 { writer.append("session=fixture event=\(i)") }
        writer.flush()
        for (file, event) in [("sessions.previous.log", 2), ("sessions.log", 3)] {
            let url = directory.appendingPathComponent(file)
            let content = try String(contentsOf: url, encoding: .utf8)
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            precondition(content.hasSuffix("event=\(event)\n") && content.utf8.count <= 80)
            precondition(attrs[.posixPermissions] as? Int == 0o600)
        }
        print("PASS: session log rotation, ordering and private file permissions")

        var waits = [UInt32]()
        let start = ContinuousClock.now
        let count = FramePump.drain(wait: 40, read: { waits.append($0); return true }, now: { start })
        precondition(count == 16 && waits == [40] + Array(repeating: 0, count: 15))
        var time = start
        var deltas = [1, 2, 4, 8]
        var pixels = 0
        let burst = FramePump.drain(wait: 0, read: {
            precondition($0 == 0)
            pixels += deltas.removeFirst()
            time = time.advanced(by: .milliseconds(3))
            return true
        }, now: { time })
        precondition(burst == 3 && pixels == 7 && deltas == [8])
        precondition(FramePump.drain(wait: 40, read: { _ in false }) == 0)
        print("PASS: ordered frame deltas, no extra wait, message and time budgets")
    }
}
