import AppKit

// Host and agent are two entry points of the same signed executable. Never
// select an app by bundle ID: different builds can be installed side by side.
enum DomainAgent {
    static let flag = "--padded-domain-agent"

    struct Ticket: Equatable {
        let hostAudit: UInt32
        let targetAudit: UInt32
        let targetUID: uid_t
        let build: String

        init(pair: ConsoleSession.Pair, build: String) throws {
            guard let target = pair.target, target.uid == pair.uid, target.uid != 0,
                  target.uid != pair.host.uid, target.auditID != pair.host.auditID,
                  !build.isEmpty else { throw ConsoleSession.Failure.unavailable }
            hostAudit = pair.host.auditID
            targetAudit = target.auditID
            targetUID = target.uid
            self.build = build
        }

        var arguments: [String] {
            [DomainAgent.flag, String(hostAudit), String(targetAudit), String(targetUID), build]
        }
    }

    enum Failure: LocalizedError {
        case invalidBuild, launch, timeout
        var errorDescription: String? {
            switch self {
            case .invalidBuild: "Nelze ověřit spuštěnou verzi Padded."
            case .launch: "Agenta se nepodařilo spustit. Padded musí být dostupný i účtu domény."
            case .timeout: "Agent se nepropojil. Zkontroluj, že je plocha domény viditelná a odemčená."
            }
        }
    }

    // Arguments are separate osascript parameters, never AppleScript source.
    // Only the system session switch and privilege drop run as administrator.
    // Launch Services opens the app as the target user in their GUI bootstrap.
    static let launchScript = """
    on run argv
        set targetUID to item 1 of argv
        set cmd to "/bin/launchctl asuser " & quoted form of targetUID & " /usr/bin/sudo -n -H -u " & quoted form of ("#" & targetUID) & " -- /usr/bin/open -n -g " & quoted form of (item 2 of argv) & " --args"
        repeat with arg in items 3 thru -1 of argv
            set cmd to cmd & " " & quoted form of (contents of arg)
        end repeat
        try
            do shell script cmd with administrator privileges with prompt "Spustit agenta Padded v přihlášené doméně"
        on error number -128
            return "cancelled"
        end try
        return "started"
    end run
    """

    static func launch(_ pair: ConsoleSession.Pair) async throws {
        guard let hash = ClipboardChannel.buildHash else { throw Failure.invalidBuild }
        let ticket = try Ticket(pair: pair, build: hash)
        let path = Bundle.main.bundleURL.resolvingSymlinksInPath().path
        guard path.hasPrefix("/"), path.hasSuffix(".app") else { throw Failure.invalidBuild }
        try Task.checkCancellation()
        try pair.check()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", launchScript, String(ticket.targetUID), path] + ticket.arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        try process.run()
        let result = await Task.detached {
            process.waitUntilExit()
            return String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }.value
        try Task.checkCancellation()
        if result == "cancelled" { throw CancellationError() }
        guard process.terminationStatus == 0, result == "started" else { throw Failure.launch }
    }

    @MainActor
    static func run(arguments: [String]) {
        guard let pair = try? ConsoleSession.domainPair(), let hash = ClipboardChannel.buildHash,
              let ticket = try? Ticket(pair: pair, build: hash), ticket.arguments == arguments else { return }
        // The socket's own lock only covers accept. Keep this lock through
        // verification and transfer so a repeated launch cannot create a peer.
        let lock = FileManager.default.temporaryDirectory
            .appendingPathComponent("cz.poboril.padded.agent.\(ticket.targetAudit).\(hash)").path
        let fd = Darwin.open(lock, O_CREAT | O_EXLOCK | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return }
        defer { close(fd) }
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        Task {
            // Keep the authorized process in this exact login session after
            // VNC closes. Each new socket needs its own peer and QR checks.
            // No clipboard, capture or QR panel is kept between connections.
            var reconnect = false
            repeat {
                let receiver = ClipboardReceiver()
                try? await receiver.serve(pair, reconnect: reconnect)
                guard receiver.authenticated else { break }
                reconnect = true
            } while !Task.isCancelled && (try? ConsoleSession.domainPair()) == pair
            application.terminate(nil)
        }
        application.run()
    }
}
