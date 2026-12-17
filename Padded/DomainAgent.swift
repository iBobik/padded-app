import AppKit
import ServiceManagement

// Register from the domain itself. Neither the host nor the login agent
// runs as root. The host still needs a matching audit session, signed build
// and a fresh challenge from the active framebuffer on every connection.
@MainActor
enum DomainAgent {
    static let flag = "--padded-domain-agent"
    static let plist = "cz.poboril.padded.domain.plist"
    private static let key = "agent.approvedHost"
    private static var service: SMAppService { .agent(plistName: plist) }

    struct Approval: Codable, Equatable {
        let host: DomainAccount.Identity
        let domain: uid_t

        func permits(_ pair: ConsoleSession.Pair, current: DomainAccount.Identity) -> Bool {
            guard let target = pair.target else { return false }
            return domain == target.uid && pair.uid == domain && host == current &&
                host.uid == pair.host.uid && domain != host.uid && host.uid >= 501 &&
                target.auditID != pair.host.auditID
        }
    }

    private static func host(_ pair: ConsoleSession.Pair) throws -> (String, DomainAccount.Identity) {
        var pwd = passwd(), result: UnsafeMutablePointer<passwd>?
        var buffer = [CChar](repeating: 0, count: 16384)
        let size = buffer.count
        guard getpwuid_r(pair.host.uid, &pwd, &buffer, size, &result) == 0, result != nil else {
            throw ConsoleSession.Failure.unavailable
        }
        let name = String(cString: pwd.pw_name)
        guard let identity = try DomainAccount.lookup(name), identity.uid == pair.host.uid else {
            throw ConsoleSession.Failure.changed
        }
        return (name, identity)
    }

    static func setup(_ pair: ConsoleSession.Pair) {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        do {
            let (name, identity) = try host(pair)
            let approval = Approval(host: identity, domain: geteuid())
            guard approval.permits(pair, current: identity) else { throw ConsoleSession.Failure.changed }
            let alert = NSAlert()
            alert.messageText = "Povolit agenta v doméně \(NSUserName())?"
            alert.informativeText = "Při přihlášení do této domény se spustí agent pro hostitele „\(name)“. Po ověření plochy propojí schránku, přenos souborů a volitelný zvuk. Povolení můžeš spravovat v Nastavení systému → Obecné → Přihlašovací položky a rozšíření."
            let registered = service.status != .notRegistered && service.status != .notFound
            alert.addButton(withTitle: registered ? "Obnovit registraci" : "Povolit při přihlášení")
            alert.addButton(withTitle: "Zrušit")
            if registered { alert.addButton(withTitle: "Odebrat registraci") }
            let choice = alert.runModal()
            guard choice != .alertSecondButtonReturn else { return }
            guard try ConsoleSession.domainPair() == pair, try host(pair).1 == identity else {
                throw ConsoleSession.Failure.changed
            }
            if registered {
                try service.unregister()
                UserDefaults.standard.removeObject(forKey: key)
            }
            guard choice == .alertFirstButtonReturn else { return }
            UserDefaults.standard.set(try JSONEncoder().encode(approval), forKey: key)
            guard UserDefaults.standard.synchronize() else { throw CocoaError(.fileWriteUnknown) }
            do { try service.register() }
            catch {
                UserDefaults.standard.removeObject(forKey: key)
                let fallback = NSAlert()
                fallback.messageText = "macOS nepovolil registraci agenta"
                fallback.informativeText = error.localizedDescription
                fallback.addButton(withTitle: "Spustit jen pro tuto relaci")
                fallback.addButton(withTitle: "Zrušit")
                guard fallback.runModal() == .alertFirstButtonReturn,
                      try ConsoleSession.domainPair() == pair, try host(pair).1 == identity,
                      let hash = ClipboardChannel.buildHash else { return }
                app.setActivationPolicy(.accessory)
                Task {
                    await listen(pair, hash: hash)
                    app.terminate(nil)
                }
                app.run()
                return
            }
            if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { NSAlert(error: error).runModal() }
    }

    static func run() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let approval = try? JSONDecoder().decode(Approval.self, from: data),
              approval.domain == geteuid(), service.status == .enabled,
              let hash = ClipboardChannel.buildHash else { return }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task {
            // launchd may start us before the virtual login has completed.
            while !Task.isCancelled {
                if let pair = try? ConsoleSession.domainPair(), let identity = try? host(pair).1,
                   approval.permits(pair, current: identity) {
                    await listen(pair, hash: hash)
                }
                try? await Task.sleep(for: .seconds(5))
            }
            app.terminate(nil)
        }
        app.run()
    }

    private static func listen(_ pair: ConsoleSession.Pair, hash: String) async {
        guard let target = pair.target else { return }
        let lock = FileManager.default.temporaryDirectory
            .appendingPathComponent("cz.poboril.padded.agent.\(target.auditID).\(hash)").path
        let fd = Darwin.open(lock, O_CREAT | O_EXLOCK | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return }
        defer { close(fd) }
        while !Task.isCancelled, (try? ConsoleSession.domainPair()) == pair {
            let receiver = ClipboardReceiver()
            try? await receiver.serve(pair)
            if !receiver.authenticated { try? await Task.sleep(for: .seconds(1)) }
        }
    }
}
