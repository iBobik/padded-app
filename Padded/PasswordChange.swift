import SwiftUI
import OpenDirectory
import LocalAuthentication

struct PasswordChange: View {
    let account: String
    let identity: DomainAccount.Identity
    let reconnect: Bool
    let changed: (String, Bool) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var generated = Self.generate()
    @State private var recorded = false
    @State private var busy = false
    @State private var failure: String?
    @State private var useSaved = false
    @State private var canUnlock = false

    static func generate() -> String {
        let groups = ["ABCDEFGHJKLMNPQRSTUVWXYZ", "abcdefghijkmnopqrstuvwxyz", "23456789", "!+_%-"]
        let alphabet = Array(groups.joined())
        var characters = groups.map { $0.randomElement()! }
        for _ in 0..<20 { characters.append(alphabet.randomElement()!) }
        return String(characters.shuffled())
    }

    nonisolated static func change(_ account: String, identity: DomainAccount.Identity,
                                   current: String, new: String, saved: Bool) throws {
        guard !current.isEmpty, !current.utf8.contains(0),
              let local = try DomainAccount.localRecord(account) else { throw DomainAccount.Failure.changed }
        try identity.verify(local.identity)
        if saved && !pinned(account, identity) { throw DomainAccount.Failure.changed }
        _ = try ConsoleSession.current(target: identity.uid, allowLogin: true)
        try local.record.changePassword(current, toPassword: new)
    }

    private nonisolated static func store(_ new: String, for account: String, identity: DomainAccount.Identity) -> Bool {
        // The account password has already changed, even if persistence fails.
        // Do not wait for a successful Screen Sharing connection to replace it.
        guard (try? DomainAccount.checkedIdentity(account)) == identity else { return false }
        do {
            try LoginStore.save(new, for: account)
            return true
        } catch {
            // Avoid retrying a now-invalid stored password at the next login.
            if (try? DomainAccount.checkedIdentity(account)) == identity { try? LoginStore.remove(account) }
            return false
        }
    }

    private nonisolated static func pinned(_ user: String, _ target: DomainAccount.Identity) -> Bool {
        UserDefaults.standard.string(forKey: "domainIdentity.\(user)") == target.uuid
    }

    private func submit() {
        guard !busy, recorded, useSaved || !current.isEmpty else { return }
        busy = true
        failure = nil
        let user = account, target = identity, saved = useSaved, typed = current, new = generated
        current = ""
        Task {
            defer { busy = false }
            do {
                try target.verify(DomainAccount.checkedIdentity(user))
                let old: String
                if saved {
                    #if PADDED_TEST_PLAINTEXT
                    return
                    #else
                    guard Self.pinned(user, target) else { throw DomainAccount.Failure.changed }
                    guard let unlocked = try await LoginStore.load(user, reason: "Změnit heslo účtu \(user) na tomto Macu")
                    else {
                        canUnlock = false
                        useSaved = false
                        failure = "Uložené heslo už není dostupné. Zadej současné heslo domény."
                        return
                    }
                    old = unlocked
                    #endif
                } else { old = typed }
                let stored = try await Task.detached {
                    try Self.change(user, identity: target, current: old, new: new, saved: saved)
                    return Self.store(new, for: user, identity: target)
                }.value
                dismiss()
                changed(new, stored)
            } catch let error as DomainAccount.Failure {
                failure = error.localizedDescription
            } catch {
                failure = saved ? "Změna neproběhla. Zkus Touch ID znovu nebo zadej současné heslo domény." :
                    "macOS heslo nezměnil. Zkontroluj současné heslo a pravidla účtu."
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Změnit heslo účtu macOS „\(account)“").font(.headline)
            if canUnlock {
                Toggle("Použít uložené heslo přes Touch ID", isOn: $useSaved)
                    .onChange(of: useSaved) { _, _ in current = ""; if canUnlock { failure = nil } }
            }
            if !useSaved { SecureField("Současné heslo domény", text: $current) }
            Text("Nové heslo").foregroundStyle(.secondary)
            Text(generated).font(.system(.title3, design: .monospaced))
            Toggle("Nové heslo mám bezpečně poznamenané.", isOn: $recorded)
            Text("Změna platí i mimo Padded. Padded se pokusí nové heslo uložit pro příští přihlášení přes Touch ID.")
            if let failure { Text(failure).foregroundStyle(.red) }
            HStack {
                Button("Zrušit") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button(reconnect ? "Nastavit heslo a připojit" : "Změnit heslo", action: submit)
                    .disabled(!recorded || (!useSaved && current.isEmpty))
            }
        }.disabled(busy).interactiveDismissDisabled(busy).padding(24).frame(width: 440)
        .onAppear {
            #if !PADDED_TEST_PLAINTEXT
            canUnlock = Self.pinned(account, identity) && (try? LoginStore.hasRecord(account)) == true &&
                LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
            useSaved = canUnlock
            #endif
        }
    }
}
