import Foundation

// Only the two authenticated GUI sessions can use this job. No credentials
// in the ticket, command line, environment or launchd configuration.
struct AgentLaunch: Codable {
    static let prepare = "--prepare-domain-agent"
    static let flag = "--session-domain-agent"
    let hostName: String
    let host: DomainAccount.Identity
    let domain: DomainAccount.Identity
    let console: UInt32
    let desktop: UInt32

    func matches(_ pair: ConsoleSession.Pair) -> Bool {
        host.uid == pair.host.uid && domain.uid == pair.uid && domain.uid == pair.target?.uid &&
        console == pair.host.auditID && desktop == pair.target?.auditID &&
        console != desktop && host.uid != domain.uid
    }

    private static let script = #"""
    log_user 0
    set timeout 15
    fconfigure stdin -translation binary
    if {[gets stdin name] < 1 || [gets stdin command] < 1 || [gets stdin password] < 1} {exit 2}
    spawn -noecho /usr/bin/su $name -c [encoding convertfrom utf-8 $command]
    fconfigure $spawn_id -encoding binary
    expect {
        -nocase -re {password:[ \t]*$} {send -- "$password\r"}
        timeout {exit 3}
        eof {exit 4}
    }
    expect {
        timeout {exit 5}
        eof {
            set result [wait]
            if {[llength $result] != 4 || [lindex $result 2] != 0} {exit 6}
            exit [lindex $result 3]
        }
    }
    """#

    // Test traversal and execution from the domain user's shell, not as the
    // owner of the development build. Keep the existing single su invocation.
    static func prepareCommand(path: String, ticket: String) -> String {
        let quoted = path.replacingOccurrences(of: "'", with: "'\\''")
        return "/bin/test -x '\(quoted)' || exit 126; exec '\(quoted)' \(prepare) \(ticket)"
    }

    static func launchIssue(_ code: Int32) -> String {
        if code == 126 {
            return "Doména nemůže spustit agenta. Spusť Padded ze složky /Applications (stav 126)."
        }
        return "Spuštění agenta selhalo (stav \(code))."
    }

    static func start(_ account: String, identity: DomainAccount.Identity,
                      pair: ConsoleSession.Pair, password: String) throws -> Int32 {
        try pair.check()
        try identity.verify(DomainAccount.checkedIdentity(account))
        guard let target = pair.target, target.uid == identity.uid,
              let host = try DomainAccount.localRecord(NSUserName(), allowSelf: true)?.identity,
              host.uid == geteuid(), let path = Bundle.main.executablePath,
              !path.contains("\n"), !password.isEmpty, password.utf8.count < 1024,
              password.utf8.allSatisfy({ $0 >= 32 && $0 != 127 }) else { throw ConsoleSession.Failure.changed }
        let ticket = AgentLaunch(hostName: NSUserName(), host: host, domain: identity,
                                 console: pair.host.auditID, desktop: target.auditID)
        guard ticket.matches(pair) else { throw ConsoleSession.Failure.changed }
        let value = try JSONEncoder().encode(ticket).base64EncodedString()
        let command = prepareCommand(path: path, ticket: value)
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/expect")
        process.arguments = ["-N", "-n", "-c", script]
        process.environment = ["PATH": "/usr/bin:/bin", "LC_ALL": "C"]
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        process.standardInput = pipe
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        defer { try? pipe.fileHandleForWriting.close() }
        try pipe.fileHandleForWriting.write(contentsOf: Data("\(account)\n\(command)\n\(password)\n".utf8))
        process.waitUntilExit()
        return process.terminationStatus
    }

    // Called as the domain user, before touching AppKit.
    static func decode(_ arguments: [String]) throws -> AgentLaunch {
        guard arguments.count == 2, let data = Data(base64Encoded: arguments[1]) else {
            throw ConsoleSession.Failure.changed
        }
        let ticket = try JSONDecoder().decode(Self.self, from: data)
        guard ticket.domain.uid == geteuid(), geteuid() >= 501,
              ticket.host.uid != geteuid(), ticket.host.uid >= 501 else { throw ConsoleSession.Failure.changed }
        try ticket.domain.verify(DomainAccount.localRecord(NSUserName(), allowSelf: true)?.identity)
        return ticket
    }

    func bootstrap(_ value: String) throws -> Int32 {
        guard let path = Bundle.main.executablePath, let hash = ClipboardChannel.buildHash else { return 7 }
        let label = "cz.poboril.padded.session.\(console).\(desktop).\(hash)"
        let gui = "gui/\(domain.uid)"
        func launchctl(_ arguments: [String]) throws -> Int32 {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
            process.arguments = arguments
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        }
        var job: [String: Any] = [
            "Label": label, "ProgramArguments": [path, Self.flag, value],
            "LimitLoadToSessionType": "Aqua", "RunAtLoad": true,
            "KeepAlive": ["Crashed": true]
        ]
        #if PADDED_CODEMAGIC
        let log = URL(fileURLWithPath: path).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("agent.log").path
        job["StandardOutPath"] = log
        job["StandardErrorPath"] = log
        #endif
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".plist")
        let data = try PropertyListSerialization.data(fromPropertyList: job, format: .xml, options: 0)
        try data.write(to: file, options: .withoutOverwriting)
        defer { try? FileManager.default.removeItem(at: file) }
        if try launchctl(["print", "\(gui)/\(label)"]) == 0 {
            return try launchctl(["kickstart", "\(gui)/\(label)"])
        }
        return try launchctl(["bootstrap", gui, file.path])
    }
}
