import Foundation
import SystemConfiguration

// A local safety interlock, not proof of the VNC framebuffer's identity.
struct ConsoleSession: Equatable {
    let uid: uid_t
    let id: UInt32
    let auditID: UInt32

    enum Failure: LocalizedError {
        case inconsistent, nested, sameUser, unavailable, changed

        var errorDescription: String? {
            switch self {
            case .inconsistent: "macOS nepotvrdil jednoznačného uživatele konzole. Připojení bylo zastaveno."
            case .nested: "Padded lze připojit jen z účtu aktivního na fyzické konzoli Macu."
            case .sameUser: "Nelze otevřít vlastní účet jako vzdálenou doménu."
            case .unavailable: "Doména nemá samostatnou přihlášenou plochu. Přihlas ji nejdřív přes rychlé přepínání uživatelů macOS."
            case .changed: "Grafická relace se změnila. Připojení bylo zastaveno."
            }
        }
    }

    struct Pair: Equatable {
        let host: ConsoleSession
        let target: ConsoleSession

        func check() throws {
            guard try ConsoleSession.current(target: target.uid) == self else { throw Failure.changed }
        }
    }

    static func current(target: uid_t) throws -> Pair {
        var device = stat()
        guard stat("/dev/console", &device) == 0,
              let store = SCDynamicStoreCreate(nil, "Padded" as CFString, nil, nil),
              let state = SCDynamicStoreCopyValue(store, SCDynamicStoreKeyCreateConsoleUser(nil))
                as? [String: Any] else { throw Failure.inconsistent }
        return try validate(state, owner: device.st_uid, caller: geteuid(), target: target)
    }

    static func validate(_ state: [String: Any], owner: uid_t, caller: uid_t, target: uid_t) throws -> Pair {
        guard owner != 0, state["UID"] as? uid_t == owner,
              let entries = state["SessionInfo"] as? [[String: Any]] else { throw Failure.inconsistent }
        let consoles = entries.filter { $0["kCGSSessionOnConsoleKey"] as? Bool == true }
        guard consoles.count == 1, let host = session(consoles[0]), host.uid == owner else {
            throw Failure.inconsistent
        }
        guard caller == owner else { throw Failure.nested }
        guard caller != target else { throw Failure.sameUser }
        let matches = entries.filter { $0["kCGSSessionUserIDKey"] as? uid_t == target }
        guard target != 0, matches.count == 1,
              matches[0]["kCGSSessionOnConsoleKey"] as? Bool == false,
              let remote = session(matches[0]), remote.id != host.id, remote.auditID != host.auditID
        else { throw Failure.unavailable }
        return Pair(host: host, target: remote)
    }

    private static func session(_ entry: [String: Any]) -> ConsoleSession? {
        guard entry["kCGSessionLoginDoneKey"] as? Bool == true,
              let uid = entry["kCGSSessionUserIDKey"] as? uid_t,
              let id = entry["kCGSSessionIDKey"] as? UInt32,
              let auditID = entry["kCGSSessionAuditIDKey"] as? UInt32 else { return nil }
        return ConsoleSession(uid: uid, id: id, auditID: auditID)
    }
}
