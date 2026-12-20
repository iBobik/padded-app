import Foundation
import OpenDirectory

enum DomainAccount {
    struct Identity: Codable, Equatable {
        let uid: uid_t
        let uuid: String

        func verify(_ current: Identity?) throws {
            guard self == current else { throw Failure.changed }
        }
    }

    enum Failure: LocalizedError {
        case invalid, unavailable, changed, creation
        var errorDescription: String? {
            switch self {
            case .invalid: "Použij krátké jméno začínající písmenem, bez mezer a diakritiky."
            case .unavailable: "Toto jméno patří systému, vlastnímu účtu nebo již existující domovské složce."
            case .changed: "Účet se změnil. Zkontroluj jeho identitu a přidej doménu znovu."
            case .creation: "Vytvoření účtu se nepodařilo potvrdit. Zkontroluj Uživatelé a skupiny v Nastavení systému."
            }
        }
    }

    static func validate(_ name: String) throws {
        guard name.range(of: #"\A[a-zA-Z][a-zA-Z0-9._-]{0,62}\z"#, options: .regularExpression) != nil
        else { throw Failure.invalid }
    }

    static func lookup(_ name: String) throws -> Identity? {
        try localRecord(name)?.identity
    }

    static func checkedIdentity(_ name: String) throws -> Identity {
        guard let identity = try lookup(name) else { throw Failure.changed }
        if let pinned = UserDefaults.standard.string(forKey: "domainIdentity.\(name)"),
           pinned != identity.uuid { throw Failure.changed }
        return identity
    }

    static func localRecord(_ name: String, allowSelf: Bool = false) throws -> (record: ODRecord, identity: Identity)? {
        try validate(name)
        var pwd = passwd(), result: UnsafeMutablePointer<passwd>?
        var buffer = [CChar](repeating: 0, count: 16384)
        let capacity = buffer.count
        guard getpwnam_r(name, &pwd, &buffer, capacity, &result) == 0 else { throw Failure.unavailable }
        guard result != nil else {
            var info = stat()
            guard lstat("/Users/\(name)", &info) == -1, errno == ENOENT else { throw Failure.unavailable }
            return nil
        }
        guard pwd.pw_uid >= 501, allowSelf || pwd.pw_uid != geteuid(), String(cString: pwd.pw_name) == name else {
            throw Failure.unavailable
        }
        let node = try ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes))
        let record = try node.record(withRecordType: kODRecordTypeUsers, name: name,
                                     attributes: [kODAttributeTypeGUID, kODAttributeTypeUniqueID])
        guard record.recordName == name,
              let ids = try record.values(forAttribute: kODAttributeTypeUniqueID) as? [String],
              ids.first == String(pwd.pw_uid),
              let values = try record.values(forAttribute: kODAttributeTypeGUID) as? [String],
              let uuid = values.first, UUID(uuidString: uuid) != nil else { throw Failure.unavailable }
        return (record, Identity(uid: pwd.pw_uid, uuid: uuid))
    }

    // sysadminctl's interactive mode handles administrator authorization.
    // Only the generated *new* password is sent through a private pipe/PTY.
    // Neither the password nor account input is interpolated into Tcl source.
    static let createScript = #"""
    log_user 0
    set timeout 180
    if {[gets stdin name] < 1 || [gets stdin secret] < 1} {exit 2}
    spawn -noecho /usr/sbin/sysadminctl interactive -addUser $name -fullName $name -password -
    set sent 0
    expect {
        -nocase -re {admin[^\r\n]*password[^\r\n]*:} {exit 3}
        -nocase -re {(password|verify|confirm)[^\r\n]*:[ \t]*$} {
            if {[incr sent] > 2} {exit 4}
            send -- "$secret\r"
            exp_continue
        }
        timeout {exit 5}
        eof {if {!$sent} {exit 6}; exit [lindex [wait] 3]}
    }
    """#

    static func create(_ name: String, password: String) throws -> Identity {
        guard try lookup(name) == nil else { throw Failure.changed }
        let proc = Process(), pipe = Pipe()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/expect")
        proc.arguments = ["-N", "-n", "-c", createScript]
        proc.standardInput = pipe
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        try proc.run()
        try pipe.fileHandleForWriting.write(contentsOf: Data("\(name)\n\(password)\n".utf8))
        try pipe.fileHandleForWriting.close()
        proc.waitUntilExit()
        guard proc.terminationStatus == 0, let identity = try lookup(name) else { throw Failure.creation }
        // sysadminctl may exit successfully even if the operation failed.
        let node = try ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes))
        let record = try node.record(withRecordType: kODRecordTypeUsers, name: name, attributes: nil)
        try record.verifyPassword(password)
        guard try lookup(name) == identity else { throw Failure.changed }
        return identity
    }
}
