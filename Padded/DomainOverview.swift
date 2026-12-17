import SwiftUI
import ApplicationServices

@MainActor
final class AccessibilityPermission: ObservableObject {
    static let shared = AccessibilityPermission()
    @Published private(set) var granted = AXIsProcessTrusted()

    private init() {
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    func refresh() {
        let trusted = AXIsProcessTrusted()
        if granted != trusted { granted = trusted }
    }

    static func request() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        shared.refresh()
    }
}

private struct ProfileEditor: View {
    @ObservedObject var workspace: Workspace
    @Environment(\.dismiss) private var dismiss
    let existing: Bool
    @State private var user: String
    @State private var label: String
    @State private var tint: DomainColor
    @State private var adoption: DomainAccount.Identity?
    @State private var generated = ""
    @State private var recorded = false
    @State private var busy = false
    @State private var accountError: String?
    init(workspace: Workspace, account: String?) {
        self.workspace = workspace
        existing = account != nil
        _user = State(initialValue: account ?? "")
        _label = State(initialValue: account.map(workspace.displayName(for:)) ?? "")
        _tint = State(initialValue: account.map(workspace.tint(for:)) ?? .blue)
    }

    private var profileAccount: String {
        user.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var duplicateProfile: Bool {
        !existing && workspace.profiles.contains { $0.caseInsensitiveCompare(profileAccount) == .orderedSame }
    }

    private var canSaveProfile: Bool {
        let account = profileAccount
        return !duplicateProfile && !account.isEmpty && account.utf8.count <= 63 && !account.utf8.contains(0)
    }

    private var actionName: String {
        if existing { return "Uložit změny" }
        if adoption != nil { return "Převzít účet" }
        return generated.isEmpty ? "Pokračovat" : "Vytvořit doménu"
    }

    private func saveProfile() {
        guard canSaveProfile, !busy else { return }
        let name = profileAccount
        let display = label.trimmingCharacters(in: .whitespacesAndNewlines)
        accountError = nil
        if existing {
            workspace.saveProfile(account: name, label: display, tint: tint)
            dismiss()
            return
        }
        busy = true
        Task {
            defer { busy = false }
            do {
                if let adoption {
                    try await DomainConfirmation.confirm("Převzít účet \(name) jako doménu v Padded")
                    guard !workspace.profiles.contains(name) else { throw DomainAccount.Failure.changed }
                    let journal = try AccountJournal()
                    guard try journal.read() == nil else { throw AccountJournal.Failure.pending }
                    guard try DomainAccount.lookup(name) == adoption else { throw DomainAccount.Failure.changed }
                    withExtendedLifetime(journal) {
                        workspace.saveProfile(account: name, label: display, tint: tint, identity: adoption)
                    }
                } else if !generated.isEmpty {
                    guard recorded else { return }
                    try await workspace.createDomain(name: name, label: display, tint: tint, secret: generated)
                } else {
                    adoption = try await Task.detached { try DomainAccount.lookup(name) }.value
                    if adoption == nil { generated = PasswordChange.generate() }
                    return
                }
                dismiss()
            } catch {
                workspace.refreshPendingAccount()
                if workspace.pendingAccount != nil {
                    workspace.accountNotice = error.localizedDescription
                    dismiss()
                } else { accountError = error.localizedDescription }
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(existing ? "Upravit doménu" : "Přidat doménu").font(.title2.bold())
            TextField("Krátké jméno účtu", text: $user)
                .disabled(existing || adoption != nil || !generated.isEmpty)
            TextField("Název domény (volitelný)", text: $label)
            let preview = label.trimmingCharacters(in: .whitespacesAndNewlines)
            DomainPalette(tint: $tint, name: preview.isEmpty ? profileAccount : preview)
            if let adoption {
                Text("Účet \(profileAccount) (UID \(adoption.uid)) už existuje. Převzít ho jako doménu bez změny hesla a souborů?")
            } else if !generated.isEmpty {
                Text("macOS vytvoří standardní účet \(profileAccount). Nové heslo:")
                Text(generated).font(.system(.title3, design: .monospaced))
                Toggle("Heslo mám bezpečně poznamenané.", isOn: $recorded)
                Text("Vytvoření účtu potvrdíš v dialogu macOS. Použij Touch ID, pokud ho systém nabídne. Jinak bude potřeba správce Macu.")
                    .font(.callout).foregroundStyle(.secondary)
            } else if !existing {
                Text("Padded ověří jméno a nabídne vytvoření nebo převzetí účtu.").foregroundStyle(.secondary)
            }
            if duplicateProfile { Text("Tuto doménu už máš v Padded.").foregroundStyle(.red) }
            if let accountError { Text(accountError).foregroundStyle(.red) }
            HStack {
                if busy { ProgressView().controlSize(.small) }
                Spacer()
                Button("Zrušit") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(actionName, action: saveProfile)
                    .disabled(!canSaveProfile || (!generated.isEmpty && !recorded))
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }
        }.disabled(busy).interactiveDismissDisabled(busy).textFieldStyle(.roundedBorder).padding(24).frame(width: 460)
    }
}

struct DomainOverview: View {
    @ObservedObject var workspace: Workspace
    @Environment(\.openWindow) private var openWindow
    @AppStorage("openDesktopFullscreen") private var fullscreen = true
    private struct Editor: Identifiable {
        let id = UUID()
        let account: String?
    }
    @State private var editing: Editor?
    @State private var confirmingRemoval = false
    @State private var discardPending = false
    @State private var diagnostics = false
    @State private var setup = false
    private struct PasswordTarget: Identifiable {
        let id: String
        let identity: DomainAccount.Identity
    }
    @State private var passwordTarget: PasswordTarget?
    @State private var removalError: String?
    @ObservedObject private var accessibility = AccessibilityPermission.shared

    private func editor(existing: Bool) {
        removalError = nil
        editing = Editor(account: existing ? workspace.account : nil)
    }

    private func openDesktop() {
        workspace.showSelected(fullscreen: fullscreen) { openWindow(id: "domains") }
    }

    private var permissionBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Padded nemá oprávnění Zpřístupnění").font(.headline)
                Text("Povol ho, aby systémové zkratky jako ⌘Mezerník fungovaly v doméně.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Povolit Zpřístupnění", action: AccessibilityPermission.request)
        }
        .padding(12)
        .background(.regularMaterial)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("accessibility-permission-banner")
    }

    private var domainSplit: some View {
        HSplitView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Domény").font(.title2.bold()).padding([.top, .horizontal])
                List(workspace.profiles, id: \.self, selection: Binding<String?>(
                    get: { workspace.account },
                    set: { if let selected = $0, workspace.profiles.contains(selected) { workspace.select(selected) } }
                )) { account in
                    HStack {
                        DomainBadge(name: workspace.displayName(for: account), tint: workspace.tint(for: account))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(workspace.displayName(for: account)).lineLimit(1)
                            if let phase = workspace.phase(for: account) {
                                Text(phase.rawValue).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                    }.tag(account)
                }
                Button { editor(existing: false) } label: { Label("Přidat doménu", systemImage: "plus") }
                    .padding([.leading, .bottom])
            }.frame(minWidth: 180, idealWidth: 220, maxWidth: 320)

            VStack(alignment: .leading, spacing: 16) {
                if workspace.profiles.contains(workspace.account) {
                    let isOpen = workspace.isOpen(workspace.account)
                    Label("MÍSTNÍ DOMÉNA", systemImage: "desktopcomputer").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Text(workspace.displayName(for: workspace.account)).font(.largeTitle.bold())
                        Spacer()
                        Button("Upravit doménu") { editor(existing: true) }
                        Button("Odebrat z Padded", role: .destructive) {
                            removalError = nil
                            confirmingRemoval = true
                        }
                            .disabled(isOpen)
                    }
                    if let removalError {
                        Text(removalError).font(.callout).foregroundStyle(.red)
                    }
                    LabeledContent("Účet macOS") { Text(workspace.account).accessibilityIdentifier("profile-account") }
                    HStack {
                        Button("Průvodce nastavením…") { setup = true }
                        if !isOpen {
                            Button("Změnit heslo…") {
                                let user = workspace.account
                                do {
                                    passwordTarget = try PasswordTarget(id: user, identity: DomainAccount.checkedIdentity(user))
                                } catch { workspace.accountNotice = error.localizedDescription }
                            }
                        }
                        Spacer()
                        Button("Diagnostika…") { diagnostics = true }
                    }
                    Divider()
                    if !isOpen {
                        Toggle("Otevírat plochu na celé obrazovce", isOn: $fullscreen)
                    }
                    HStack {
                        let phase = workspace.phase(for: workspace.account)
                        if phase == .disconnected || phase == .ready || phase == .signedOut {
                            Button(phase == .signedOut ? "Přihlásit a připojit" : "Znovu připojit") {
                                workspace.resumeSelected()
                            }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        } else {
                            Button(isOpen ? "Zobrazit plochu" : "Otevřít plochu", action: openDesktop)
                                .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        }
                        if isOpen {
                            Button(phase == .connected ? "Odpojit" : "Zavřít plochu") { workspace.close(workspace.account) }
                                .help("Zavřít plochu a odpojit klienta. Účet se neodhlásí.")
                        }
                    }
                } else {
                    Text("První doména").font(.title.bold())
                    Text("Vytvoř novou doménu nebo převezmi existující účet na tomto Macu.")
                    Text("Pak vyber Průvodce nastavením a povol účtu Sdílení obrazovky.").foregroundStyle(.secondary)
                    Button("Přidat doménu") { editor(existing: false) }.buttonStyle(.borderedProminent)
                }
                Spacer()
                #if PADDED_TEST_PLAINTEXT
                Label("Testovací sestavení ukládá hesla nešifrovaně.", systemImage: "info.circle")
                    .font(.caption).foregroundStyle(.secondary)
                #endif
            }.padding(24).frame(minWidth: 395, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let record = workspace.pendingAccount {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Nedokončená doména: \(record.account)").font(.headline)
                        Text(record.verified == nil
                             ? "Vznik účtu není potvrzen. Zruš rozpracování a přidej doménu znovu. Existující účet můžeš převzít."
                             : "Dokončení znovu ověří identitu účtu. Heslo se nezmění.")
                    }
                    Spacer()
                    Button("Zrušit rozpracování…") { discardPending = true }
                    if record.verified != nil {
                        Button("Dokončit") { Task { await workspace.recoverAccount(record, discard: false) } }
                    }
                }.padding().background(.orange.opacity(0.12))
            }
            if let message = workspace.accountNotice {
                HStack {
                    Text(message).font(.callout)
                    Spacer()
                    Button("Zavřít") { workspace.accountNotice = nil }
                }.padding(10)
            }
            if !accessibility.granted {
                permissionBanner
                Divider()
            }
            domainSplit
        }.frame(minWidth: 640, minHeight: 380)
        .onAppear {
            workspace.refreshPendingAccount()
            accessibility.refresh()
            DispatchQueue.main.async {
                workspace.restore { openWindow(id: "domains") }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            accessibility.refresh()
            workspace.refreshPendingAccount()
        }
        .alert("Zrušit rozpracovanou změnu?", isPresented: $discardPending, presenting: workspace.pendingAccount) { record in
            Button("Zrušit rozpracování", role: .destructive) { Task { await workspace.recoverAccount(record, discard: true) } }
            Button("Ponechat", role: .cancel) {}
        } message: { _ in
            Text("Odstraní se pouze záznam operace a dočasná kopie hesla. Případný účet macOS a jeho data zůstanou zachované.")
        }
        .alert("Odebrat doménu z Padded?", isPresented: $confirmingRemoval, presenting: workspace.account) { account in
            Button("Odebrat z Padded", role: .destructive) {
                Task {
                    do { try await workspace.removeProfile(account) }
                    catch { removalError = "Doménu se nepodařilo odebrat. \(error.localizedDescription)" }
                }
            }
            Button("Zrušit", role: .cancel) {}
        } message: { account in
            Text("Doména „\(workspace.displayName(for: account))“ a uložené heslo zmizí z Padded. Účet macOS a jeho soubory zůstanou zachované.")
        }
        .sheet(isPresented: $setup) { SetupGuide(account: workspace.account) }
        .sheet(item: $passwordTarget) { target in
            PasswordChange(account: target.id, identity: target.identity, reconnect: false) { _, stored in
                workspace.accountNotice = stored ? "Nové heslo pro \(target.id) je uložené pro Touch ID." :
                    "Heslo účtu \(target.id) se změnilo, ale nepodařilo se ho uložit. Příště zadej nové heslo ručně."
            }
        }
        .sheet(isPresented: $diagnostics) {
            DomainDiagnostics(account: workspace.account, workspace: workspace)
        }
        .sheet(item: $editing) { target in
            ProfileEditor(workspace: workspace, account: target.account).id(target.id)
        }
    }
}
