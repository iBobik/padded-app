import Foundation
import SystemConfiguration
import CoreGraphics

// A local safety interlock, not proof of the VNC framebuffer's identity.
struct ConsoleSession: Equatable {
    let uid: uid_t
    let id: UInt32
    let auditID: UInt32

    enum Failure: LocalizedError {
        case inconsistent, nested, sameUser, unavailable, changed, signedOut

        var errorDescription: String? {
            switch self {
            case .inconsistent: "macOS nepotvrdil jednoznačného uživatele konzole. Připojení bylo zastaveno."
            case .nested: "Padded lze připojit jen z účtu aktivního na fyzické konzoli Macu."
            case .sameUser: "Nelze otevřít vlastní účet jako vzdálenou doménu."
            case .signedOut: "Doména je odhlášená."
            case .unavailable: "macOS nepotvrdil samostatnou přihlášenou plochu domény."
            case .changed: "Grafická relace se změnila. Připojení bylo zastaveno."
            }
        }
    }

    struct Pair: Equatable {
        let host: ConsoleSession
        let uid: uid_t
        let target: ConsoleSession?

        func check() throws {
            guard try ConsoleSession.current(target: uid, allowLogin: target == nil) == self else { throw Failure.changed }
        }

        func connected(_ result: Pair) throws -> Pair {
            guard host == result.host, uid == result.uid, result.target != nil,
                  target == nil || target == result.target else { throw Failure.changed }
            return result
        }
    }

    // Keep an established connection quarantined while macOS updates the
    // console owner during another user's login. Never adopt a new pair.
    struct Suspension {
        let expected: Pair
        let deadline: ContinuousClock.Instant

        init(_ pair: Pair, now: ContinuousClock.Instant = .now) throws {
            guard pair.target != nil else { throw Failure.changed }
            expected = pair
            deadline = now.advanced(by: .seconds(15))
        }

        func confirmed(now: ContinuousClock.Instant = .now, read: () throws -> Pair) throws -> Bool {
            guard now < deadline else { throw Failure.inconsistent }
            do {
                guard try read() == expected else { throw Failure.changed }
                return true
            } catch Failure.inconsistent {
                return false
            }
        }
    }

    static func current(target: uid_t, allowLogin: Bool = false) throws -> Pair {
        try localPair(target: target, allowLogin: allowLogin, domain: false)
    }

    static func domainPair() throws -> Pair {
        try localPair(target: geteuid(), allowLogin: false, domain: true)
    }

    private static func localPair(target: uid_t, allowLogin: Bool, domain: Bool) throws -> Pair {
        var device = stat()
        guard stat("/dev/console", &device) == 0,
              let store = SCDynamicStoreCreate(nil, "Padded" as CFString, nil, nil),
              let state = SCDynamicStoreCopyValue(store, SCDynamicStoreKeyCreateConsoleUser(nil))
                as? [String: Any] else { throw Failure.inconsistent }
        let pair = try validate(state, owner: device.st_uid, caller: domain ? nil : geteuid(), target: target, allowLogin: allowLogin)
        let expected = domain ? pair.target : pair.host
        guard let local = CGSessionCopyCurrentDictionary() as? [String: Any],
              let expected, expected.uid == geteuid(),
              local["kCGSSessionOnConsoleKey"] as? Bool == !domain,
              local["kCGSSessionUserIDKey"] as? uid_t == expected.uid,
              local["kCGSSessionAuditIDKey"] as? UInt32 == expected.auditID else { throw Failure.nested }
        return pair
    }

    static func validate(_ state: [String: Any], owner: uid_t, caller: uid_t?, target: uid_t,
                         allowLogin: Bool = false) throws -> Pair {
        guard owner != 0, state["UID"] as? uid_t == owner,
              let entries = state["SessionInfo"] as? [[String: Any]] else { throw Failure.inconsistent }
        let consoles = entries.filter { $0["kCGSSessionOnConsoleKey"] as? Bool == true }
        // Screen Sharing can assign /dev/console to the most recent virtual login.
        // Determine the physical host from OnConsole and the caller's audit session.
        guard consoles.count == 1, let host = session(consoles[0]), host.uid != 0,
              entries.contains(where: { session($0)?.uid == owner }) else {
            throw Failure.inconsistent
        }
        if let caller, caller != host.uid { throw Failure.nested }
        guard host.uid != target else { throw Failure.sameUser }
        let matches = entries.filter { $0["kCGSSessionUserIDKey"] as? uid_t == target }
        guard target != 0 else { throw Failure.unavailable }
        if matches.isEmpty {
            guard allowLogin else { throw Failure.signedOut }
            return Pair(host: host, uid: target, target: nil)
        }
        guard matches.count == 1,
              matches[0]["kCGSSessionOnConsoleKey"] as? Bool == false,
              let remote = session(matches[0]), remote.id != host.id, remote.auditID != host.auditID
        else { throw Failure.unavailable }
        return Pair(host: host, uid: target, target: remote)
    }

    private static func session(_ entry: [String: Any]) -> ConsoleSession? {
        guard entry["kCGSessionLoginDoneKey"] as? Bool == true,
              let uid = entry["kCGSSessionUserIDKey"] as? uid_t,
              let id = entry["kCGSSessionIDKey"] as? UInt32,
              let auditID = entry["kCGSSessionAuditIDKey"] as? UInt32 else { return nil }
        return ConsoleSession(uid: uid, id: id, auditID: auditID)
    }
}
