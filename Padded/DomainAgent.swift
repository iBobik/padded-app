import AppKit
import ServiceManagement

@MainActor
enum DomainAgent {
    // Keep the old bundle manifest only so existing registrations can retire.
    private static func retireLoginItem() {
        let service = SMAppService.agent(plistName: "cz.poboril.padded.domain.plist")
        if service.status == .enabled || service.status == .requiresApproval {
            try? service.unregister()
        }
        UserDefaults.standard.removeObject(forKey: "agent.approvedHost")
    }

    static func handleLaunch(_ arguments: [String]) -> Bool {
        if arguments.first == "--padded-domain-agent" {
            retireLoginItem()
            return true
        }
        guard arguments.first == AgentLaunch.prepare || arguments.first == AgentLaunch.flag else { return false }
        do {
            let ticket = try AgentLaunch.decode(arguments)
            if arguments.first == AgentLaunch.prepare { exit(try ticket.bootstrap(arguments[1])) }
            #if PADDED_CODEMAGIC
            setbuf(stdout, nil)
            print("Agent: decoded launch, uid \(geteuid())")
            #endif
            let pair = try ConsoleSession.domainPair()
            guard ticket.matches(pair), try DomainAccount.lookup(ticket.hostName) == ticket.host,
                  let hash = ClipboardChannel.buildHash else { throw ConsoleSession.Failure.changed }
            let app = NSApplication.shared
            app.setActivationPolicy(.accessory)
            #if !PADDED_LIVE_INPUT_CHECK
            retireLoginItem()
            #endif
            Task {
                await listen(pair, hash: hash)
                app.terminate(nil)
            }
            app.run()
        } catch {
            #if PADDED_CODEMAGIC
            print("Agent: rejected launch \(error)")
            #endif
            exit(8)
        }
        return true
    }

    private static func listen(_ pair: ConsoleSession.Pair, hash: String) async {
        guard let target = pair.target else { return }
        let lock = FileManager.default.temporaryDirectory
            .appendingPathComponent("cz.poboril.padded.agent.\(target.auditID).\(hash)").path
        let fd = Darwin.open(lock, O_CREAT | O_EXLOCK | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW, 0o600)
        #if PADDED_CODEMAGIC
        print("Agent: session \(target.auditID), lock \(fd), errno \(errno)")
        #endif
        guard fd >= 0 else { return }
        defer { close(fd) }
        while !Task.isCancelled {
            do {
                guard try ConsoleSession.domainPair() == pair else { return }
            } catch ConsoleSession.Failure.inconsistent {
                // A concurrent virtual login can briefly change /dev/console.
                // The old receiver is closed. Reopen only for the exact pair.
                do {
                    let pause = try ConsoleSession.Suspension(pair)
                    while try !pause.confirmed(read: ConsoleSession.domainPair) {
                        try await Task.sleep(for: .milliseconds(200))
                    }
                } catch { return }
            } catch { return }
            let receiver = ClipboardReceiver()
            do { try await receiver.serve(pair) }
            catch {
                #if PADDED_CODEMAGIC
                print("Agent: receiver \(error), errno \(errno)")
                #endif
            }
            if !receiver.authenticated { try? await Task.sleep(for: .seconds(1)) }
        }
    }
}
