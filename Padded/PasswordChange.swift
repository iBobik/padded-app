import SwiftUI
import OpenDirectory

struct PasswordChange: View {
    let account: String
    let changed: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var generated = Self.generate()
    @State private var recorded = false
    @State private var busy = false
    @State private var failed = false

    static func generate() -> String {
        let groups = ["ABCDEFGHJKLMNPQRSTUVWXYZ", "abcdefghijkmnopqrstuvwxyz", "23456789", "!+_%-"]
        let alphabet = Array(groups.joined())
        var characters = groups.map { $0.randomElement()! }
        for _ in 0..<20 { characters.append(alphabet.randomElement()!) }
        return String(characters.shuffled())
    }

    private nonisolated static func change(_ account: String, current: String, new: String) throws {
        let node = try ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes))
        let record = try node.record(withRecordType: kODRecordTypeUsers, name: account,
                                     attributes: [kODAttributeTypeUniqueID])
        guard record.recordName == account, !current.isEmpty, !current.utf8.contains(0),
              let ids = try record.values(forAttribute: kODAttributeTypeUniqueID) as? [String],
              let first = ids.first, let uid = uid_t(first), uid >= 501 else {
            throw ConsoleSession.Failure.unavailable
        }
        _ = try ConsoleSession.current(target: uid, allowLogin: true)
        try record.changePassword(current, toPassword: new)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Změnit heslo účtu macOS „\(account)“").font(.headline)
            SecureField("Současné heslo účtu", text: $current)
            Text("Nové heslo").foregroundStyle(.secondary)
            Text(generated).font(.system(.title3, design: .monospaced))
            Toggle("Nové heslo mám bezpečně poznamenané.", isOn: $recorded)
            Text("Změna platí i mimo Padded. Po úspěšném připojení se Padded pokusí heslo uložit přes Touch ID.")
            if failed { Text("macOS heslo nezměnil. Zkontroluj současné heslo a pravidla účtu.").foregroundStyle(.red) }
            HStack {
                Button("Zrušit") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Nastavit heslo a připojit") {
                    busy = true
                    let user = account, old = current, new = generated
                    current = ""
                    Task {
                        do {
                            try await Task.detached { try Self.change(user, current: old, new: new) }.value
                            dismiss()
                            changed(new)
                        } catch { failed = true; busy = false }
                    }
                }.disabled(!recorded || current.isEmpty)
            }
        }.disabled(busy).interactiveDismissDisabled(busy).padding(24).frame(width: 440)
    }
}
