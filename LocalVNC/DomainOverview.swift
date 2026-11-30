import SwiftUI

struct DomainOverview: View {
    @ObservedObject var viewer: Viewer
    @Environment(\.openWindow) private var openWindow
    @AppStorage("openDesktopFullscreen") private var fullscreen = true
    @State private var editing = false
    @State private var existing = false
    @State private var user = ""
    @State private var label = ""

    private func editor(existing: Bool) {
        self.existing = existing
        user = existing ? viewer.account : ""
        label = existing ? viewer.labels[user] ?? "" : ""
        editing = true
    }

    private func openDesktop() {
        if !viewer.active { viewer.connect() }
        openWindow(id: "viewer")
    }

    var body: some View {
        HSplitView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Domény").font(.title2.bold()).padding([.top, .horizontal])
                List(viewer.profiles, id: \.self, selection: Binding<String?>(
                    get: { viewer.account },
                    set: { if let selected = $0 { viewer.select(selected) } }
                )) { account in
                    Label(viewer.labels[account] ?? account, systemImage: "desktopcomputer")
                        .tag(account)
                }.disabled(viewer.active)
                Button { editor(existing: false) } label: { Label("Přidat profil", systemImage: "plus") }
                    .disabled(viewer.active).padding([.leading, .bottom])
            }.frame(minWidth: 180, idealWidth: 220, maxWidth: 320)

            VStack(alignment: .leading, spacing: 16) {
                if viewer.profiles.contains(viewer.account) {
                    Label("MÍSTNÍ DOMÉNA", systemImage: "desktopcomputer").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Text(viewer.labels[viewer.account] ?? viewer.account).font(.largeTitle.bold())
                        Spacer()
                        Button("Upravit profil") { editor(existing: true) }.disabled(viewer.active)
                    }
                    LabeledContent("Účet macOS") { Text(viewer.account).accessibilityIdentifier("profile-account") }
                    LabeledContent("Sdílení obrazovky", value: "127.0.0.1:5900")
                    Divider()
                    if !viewer.active {
                        SecureField("Heslo (prázdné = uložené)", text: $viewer.password)
                            .textFieldStyle(.roundedBorder).onSubmit { openDesktop() }
                        Toggle("Otevírat plochu v samostatném fullscreen Space", isOn: $fullscreen)
                    }
                    HStack {
                        Button(viewer.active ? "Zobrazit otevřenou relaci" : "Otevřít plochu", action: openDesktop)
                            .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        if viewer.active {
                            Button("Odpojit") { viewer.disconnect() }
                                .help("Odpojit klienta a uvolnit výběr jiné domény. Účet se neodhlásí.")
                        }
                    }
                    Text(viewer.status).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                } else {
                    Text("Připojení k existujícímu účtu").font(.title.bold())
                    Text("Přidej místní profil s krátkým jménem účtu, který má povolené Sdílení obrazovky.")
                    Button("Přidat první profil") { editor(existing: false) }.buttonStyle(.borderedProminent)
                }
                Spacer()
                #if PADDED_TEST_PLAINTEXT
                Label("Testovací sestavení ukládá hesla nešifrovaně.", systemImage: "info.circle")
                    .font(.caption).foregroundStyle(.secondary)
                #endif
            }.padding(24).frame(minWidth: 395, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }.frame(minWidth: 640, minHeight: 380)
        .sheet(isPresented: $editing) {
            let account = user.trimmingCharacters(in: .whitespacesAndNewlines)
            let duplicate = !existing && viewer.profiles.contains(account)
            VStack(alignment: .leading, spacing: 14) {
                Text(existing ? "Upravit profil" : "Přidat profil").font(.title2.bold())
                Text("Profil odkazuje na existující účet na tomto Macu.").foregroundStyle(.secondary)
                TextField("Krátké jméno účtu", text: $user).disabled(existing)
                TextField("Zobrazovaný název (volitelný)", text: $label)
                if duplicate { Text("Profil tohoto účtu už existuje.").foregroundStyle(.red) }
                HStack {
                    Spacer()
                    Button("Zrušit") { editing = false }.keyboardShortcut(.cancelAction)
                    Button("Uložit profil") {
                        viewer.saveProfile(account: account, label: label.trimmingCharacters(in: .whitespacesAndNewlines))
                        editing = false
                    }.keyboardShortcut(.defaultAction)
                        .disabled(duplicate || account.isEmpty || account.utf8.count > 63 || account.utf8.contains(0))
                }
            }.textFieldStyle(.roundedBorder).padding(24).frame(width: 420)
        }
    }
}
