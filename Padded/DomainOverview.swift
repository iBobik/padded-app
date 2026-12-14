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

struct DomainOverview: View {
    @ObservedObject var workspace: Workspace
    @Environment(\.openWindow) private var openWindow
    @AppStorage("openDesktopFullscreen") private var fullscreen = true
    @State private var editing = false
    @State private var existing = false
    @State private var user = ""
    @State private var label = ""
    @State private var tint = DomainColor.blue
    @State private var confirmingRemoval = false
    @State private var removalError: String?
    @ObservedObject private var accessibility = AccessibilityPermission.shared

    private func editor(existing: Bool) {
        self.existing = existing
        user = existing ? workspace.account : ""
        label = existing ? workspace.labels[user] ?? "" : ""
        tint = workspace.tint(for: user)
        editing = true
    }

    private func openDesktop() {
        workspace.showSelected(fullscreen: fullscreen) { openWindow(id: "domains") }
    }

    private var profileAccount: String {
        user.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var duplicateProfile: Bool {
        !existing && workspace.profiles.contains(profileAccount)
    }

    private var canSaveProfile: Bool {
        let account = profileAccount
        return !duplicateProfile && !account.isEmpty && account.utf8.count <= 63 && !account.utf8.contains(0)
    }

    private func saveProfile() {
        guard editing, canSaveProfile else { return }
        workspace.saveProfile(account: profileAccount, label: label.trimmingCharacters(in: .whitespacesAndNewlines), tint: tint)
        editing = false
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
                        Text(workspace.displayName(for: account))
                        if workspace.isOpen(account) { Image(systemName: "macwindow") }
                    }.tag(account)
                }
                Button { editor(existing: false) } label: { Label("Přidat profil", systemImage: "plus") }
                    .padding([.leading, .bottom])
            }.frame(minWidth: 180, idealWidth: 220, maxWidth: 320)

            VStack(alignment: .leading, spacing: 16) {
                if workspace.profiles.contains(workspace.account) {
                    let isOpen = workspace.isOpen(workspace.account)
                    Label("MÍSTNÍ DOMÉNA", systemImage: "desktopcomputer").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Text(workspace.displayName(for: workspace.account)).font(.largeTitle.bold())
                        Spacer()
                        Button("Upravit profil") { editor(existing: true) }
                        Button("Odstranit profil", role: .destructive) {
                            removalError = nil
                            confirmingRemoval = true
                        }
                            .disabled(isOpen)
                    }
                    if let removalError {
                        Text(removalError).font(.callout).foregroundStyle(.red)
                    }
                    LabeledContent("Účet macOS") { Text(workspace.account).accessibilityIdentifier("profile-account") }
                    LabeledContent("Sdílení obrazovky", value: "127.0.0.1:5900")
                    Divider()
                    if !isOpen {
                        Toggle("Otevírat plochu na celé obrazovce", isOn: $fullscreen)
                    }
                    HStack {
                        Button(isOpen ? "Zobrazit otevřenou relaci" : "Otevřít plochu", action: openDesktop)
                            .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        if isOpen {
                            Button("Odpojit") { workspace.close(workspace.account) }
                                .help("Zavřít plochu a odpojit klienta. Účet se neodhlásí.")
                        }
                    }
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
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if !accessibility.granted {
                permissionBanner
                Divider()
            }
            domainSplit
        }.frame(minWidth: 640, minHeight: 380)
        .onAppear {
            accessibility.refresh()
            DispatchQueue.main.async {
                workspace.restore { openWindow(id: "domains") }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            accessibility.refresh()
        }
        .onChange(of: workspace.account) { _, _ in removalError = nil }
        .alert("Odstranit profil?", isPresented: $confirmingRemoval, presenting: workspace.account) { account in
            Button("Odstranit profil", role: .destructive) {
                do { try workspace.removeProfile(account) }
                catch { removalError = "Uložené heslo se nepodařilo odstranit. Profil zůstal uložený. \(error.localizedDescription)" }
            }
            Button("Zrušit", role: .cancel) {}
        } message: { account in
            Text("Profil „\(workspace.displayName(for: account))“ a jeho uložené heslo zmizí z Padded. Účet macOS zůstane zachován.")
        }
        .sheet(isPresented: $editing) {
            VStack(alignment: .leading, spacing: 14) {
                Text(existing ? "Upravit profil" : "Přidat profil").font(.title2.bold())
                Text("Profil odkazuje na existující účet na tomto Macu.").foregroundStyle(.secondary)
                Group {
                    TextField("Krátké jméno účtu", text: $user).disabled(existing)
                    if let fullName = workspace.fullName(for: profileAccount) {
                        LabeledContent("Zobrazovaný název", value: fullName)
                    } else {
                        TextField("Náhradní popisek (volitelný)", text: $label)
                    }
                }.onSubmit(saveProfile)
                LabeledContent("Barva domény") {
                    DomainBadge(name: workspace.fullName(for: profileAccount) ?? (label.isEmpty ? profileAccount : label), tint: tint)
                    Picker("Barva", selection: $tint) {
                        ForEach(DomainColor.allCases, id: \.self) { Text($0.rawValue) }
                    }.labelsHidden().frame(width: 135)
                }
                if duplicateProfile { Text("Profil tohoto účtu už existuje.").foregroundStyle(.red) }
                HStack {
                    Spacer()
                    Button("Zrušit") { editing = false }.keyboardShortcut(.cancelAction)
                    Button("Uložit profil", action: saveProfile).disabled(!canSaveProfile)
                }
            }.textFieldStyle(.roundedBorder).padding(24).frame(width: 420)
        }
    }
}
