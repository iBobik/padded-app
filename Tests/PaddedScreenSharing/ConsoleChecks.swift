import Foundation

@main
struct ConsoleChecks {
    static func main() throws {
        func entry(_ uid: UInt32, _ id: UInt32, active: Bool) -> [String: Any] {
            ["kCGSSessionUserIDKey": NSNumber(value: uid),
             "kCGSSessionIDKey": NSNumber(value: id),
             "kCGSSessionAuditIDKey": NSNumber(value: 100000 + id),
             "kCGSSessionOnConsoleKey": NSNumber(value: active),
             "kCGSessionLoginDoneKey": NSNumber(value: true)]
        }
        let host = entry(502, 257, active: true)
        let remote = entry(505, 258, active: false)
        let test = entry(509, 261, active: false)
        func check(_ entries: [[String: Any]], owner: UInt32 = 502, caller: UInt32 = 502,
                   target: UInt32 = 505) throws -> ConsoleSession.Pair {
            try ConsoleSession.validate(["UID": NSNumber(value: owner), "SessionInfo": entries],
                                        owner: owner, caller: caller, target: target)
        }
        let valid = try check([host, remote])
        precondition(valid.target.id == 258)
        let renewed = try check([host, entry(505, 262, active: false)])
        precondition(valid != renewed)
        do {
            _ = try check([test, host, remote], owner: 509, caller: 505, target: 509)
            preconditionFailure("Accepted inconsistent console owner")
        } catch ConsoleSession.Failure.inconsistent {}
        do {
            _ = try check([host, remote, test], caller: 505, target: 509)
            preconditionFailure("Accepted nested connection")
        } catch ConsoleSession.Failure.nested {}
        for entries in [[host], [host, remote, remote]] {
            do {
                _ = try check(entries)
                preconditionFailure("Accepted absent or ambiguous target")
            } catch ConsoleSession.Failure.unavailable {}
        }
        print("PASS: console mismatch, nested connection, missing, duplicate and replaced sessions")
    }
}
