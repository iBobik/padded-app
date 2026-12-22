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
                   target: UInt32 = 505, allowLogin: Bool = false) throws -> ConsoleSession.Pair {
            try ConsoleSession.validate(["UID": NSNumber(value: owner), "SessionInfo": entries],
                                        owner: owner, caller: caller, target: target, allowLogin: allowLogin)
        }
        let valid = try check([host, remote])
        precondition(valid.target?.id == 258)
        let renewed = try check([host, entry(505, 262, active: false)])
        precondition(valid != renewed)
        let start = ContinuousClock.now
        let pause = try ConsoleSession.Suspension(valid, now: start)
        let blocked = try pause.confirmed(now: start) { throw ConsoleSession.Failure.inconsistent }
        let restored = try pause.confirmed(now: start.advanced(by: .seconds(8))) { valid }
        precondition(!blocked && restored)
        do {
            _ = try pause.confirmed(now: start) { renewed }
            preconditionFailure("Resumed a replaced desktop")
        } catch ConsoleSession.Failure.changed {}
        do {
            _ = try pause.confirmed(now: pause.deadline) { valid }
            preconditionFailure("Resumed after the quarantine deadline")
        } catch ConsoleSession.Failure.inconsistent {}
        print("PASS: transient console quarantine, exact pair recovery, replacement and timeout")
        do {
            _ = try check([host, remote], owner: 509)
            preconditionFailure("Accepted unknown console owner")
        } catch ConsoleSession.Failure.inconsistent {}
        do {
            _ = try check([host, remote, test], owner: 505, caller: 505, target: 509, allowLogin: true)
            preconditionFailure("Accepted nested connection")
        } catch ConsoleSession.Failure.nested {}
        do {
            _ = try check([host])
            preconditionFailure("Implicit login")
        } catch ConsoleSession.Failure.signedOut {}
        let plan = try check([host], allowLogin: true)
        let attached = try plan.connected(check([host, remote], owner: 505))
        precondition(plan.target == nil && attached == valid)
        for invalid in [plan, try check([host, test], target: 509),
                        try check([entry(502, 264, active: true), remote])] {
            do {
                _ = try plan.connected(invalid)
                preconditionFailure("Accepted missing target, wrong UID or replaced host")
            } catch ConsoleSession.Failure.changed {}
        }
        do {
            _ = try valid.connected(renewed)
            preconditionFailure("Accepted replaced target")
        } catch ConsoleSession.Failure.changed {}
        var pending = remote
        pending["kCGSessionLoginDoneKey"] = false
        for entries in [[host, pending], [host, remote, remote]] {
            do {
                _ = try check(entries, allowLogin: true)
                preconditionFailure("Accepted absent or ambiguous target")
            } catch ConsoleSession.Failure.unavailable {}
        }
        print("PASS: explicit login, virtual console owner, nested, pending, duplicate and replaced sessions")
    }
}
