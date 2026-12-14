import SwiftUI
import LocalAuthentication
import OpenDirectory

// Reports contain only predefined values and measured numbers. In particular,
// never append account names, server keys, arbitrary errors or window titles.
struct DiagnosticRow: Identifiable {
    enum State { case ok, note, warning, error }
    let title: String
    let value: String
    let state: State
    var id: String { title }

    init(_ title: String, _ value: String, _ state: State = .note) {
        self.title = title
        self.value = value
        self.state = state
    }

    var symbol: String {
        switch state {
        case .ok: "checkmark.circle.fill"
        case .note: "info.circle"
        case .warning: "exclamationmark.triangle.fill"
        case .error: "xmark.circle.fill"
        }
    }
    var tint: Color {
        switch state {
        case .ok: .green
        case .note: .secondary
        case .warning: .orange
        case .error: .red
        }
    }
}

private struct DomainChecks {
    var rows = [DiagnosticRow]()
    var unpinned: DomainAccount.Identity?

    static func inspect(_ user: String, expected: String?) -> Self {
        var result = Self()
        do {
            guard let identity = try DomainAccount.lookup(user) else {
                result.rows.append(.init("Účet", "Chybí. Zkontroluj Uživatelé a skupiny.", .error))
                return result
            }
            if let expected {
                guard identity.uuid == expected else {
                    result.rows.append(.init("Identita účtu", "Účet byl nahrazen. Připojení je zablokováno.", .error))
                    return result
                }
                result.rows.append(.init("Identita účtu", "UUID odpovídá uložené doméně", .ok))
            } else {
                result.unpinned = identity
                result.rows.append(.init("Identita účtu", "Starší doména bez uloženého UUID", .warning))
            }
            do {
                _ = try ConsoleSession.current(target: identity.uid)
                result.rows.append(.init("Grafická relace", "Přihlášená, stav zámku neznámý", .ok))
            } catch ConsoleSession.Failure.signedOut {
                result.rows.append(.init("Grafická relace", "Odhlášená · použij Přihlásit a připojit"))
            } catch ConsoleSession.Failure.nested {
                result.rows.append(.init("Grafická relace", "Otevři Padded na fyzické konzoli Macu.", .error))
            } catch {
                result.rows.append(.init("Grafická relace", "Nelze potvrdit samostatnou relaci", .warning))
            }
            do {
                let node = try ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes))
                let group = try node.record(withRecordType: kODRecordTypeGroups, name: "com.apple.access_screensharing", attributes: nil)
                let account = try node.record(withRecordType: kODRecordTypeUsers, name: user, attributes: nil)
                try group.isMemberRecord(account)
                result.rows.append(.init("Skupina Sdílení obrazovky", "Účet je členem", .ok))
            } catch {
                result.rows.append(.init("Skupina Sdílení obrazovky", "Členství nepotvrzeno. Služba může povolovat všechny uživatele."))
            }
        } catch {
            result.rows.append(.init("Účet", "Místní účet nelze bezpečně ověřit", .error))
        }
        return result
    }
}

extension Viewer {
    var imageDiagnostics: [DiagnosticRow] {
        var rows = [DiagnosticRow]()
        if let frame = image {
            rows.append(.init("Přijatý obraz", "\(frame.width) × \(frame.height) px", .ok))
            if let request = resolutionRequest {
                let target = request.target
                rows.append(.init("Plocha", "\(target.width) × \(target.height) bodů"))
                let matches = frame.width == target.pixelWidth && frame.height == target.pixelHeight
                let detail = target.limited ? " · limit rozlišení" : (matches ? " · shoda" : " · odlišný obraz")
                rows.append(.init("Požadováno", "\(target.pixelWidth) × \(target.pixelHeight) px\(detail)",
                                  matches && !target.limited ? .ok : .warning))
            }
            rows.append(.init("Požadované kódování", requestedRaw ? "RAW" : "ZRLE"))
        }
        if let time = activity.firstFrame {
            rows.append(.init("První obraz včetně přihlášení", time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1)))))
        }
        if image != nil, let rate = activity.updatesPerSecond {
            rows.append(.init("Změny obrazu", "\(rate) za sekundu"))
        }
        return rows
    }
}

struct DomainDiagnostics: View {
    let account: String
    @ObservedObject var workspace: Workspace
    @Environment(\.dismiss) private var dismiss
    @State private var checks: DomainChecks?
    @State private var refresh = UUID()
    @State private var pinFailed = false
    @State private var saveFailed = false

    private var session: [DiagnosticRow] {
        guard let viewer = workspace.viewer(for: account), viewer.active else {
            return [.init("Spojení", "Odpojeno · dostupnost služby se ověří při připojení")]
        }
        var rows = [DiagnosticRow("Spojení", viewer.presenting ? "Připojeno přes RSA/SRP" : viewer.phase.rawValue)]
        rows.append(.init("Profil celé obrazovky", viewer.displayProfile.title))
        rows += viewer.imageDiagnostics
        rows.append(.init("Doménový agent", viewer.agentStatus.rawValue,
                          viewer.agentStatus == .connected ? .ok : .note))
        if viewer.agentStatus == .connected {
            rows.append(.init("Schránka", viewer.clipboardActive ? "Aktivní" : "Pozastavená mimo plochu"))
            rows.append(.init("Zvuk", viewer.audioEnabled ? "Vyžádán" : "Vypnutý"))
        }
        return rows
    }

    private func inspect() async {
        let expected = UserDefaults.standard.string(forKey: "domainIdentity.\(account)")
        let user = account
        var result = await Task.detached { DomainChecks.inspect(user, expected: expected) }.value
        guard !Task.isCancelled else { return }
        do {
            let pinned = try ScreenSharingTrust.local.hasStoredKey()
            result.rows.append(.init("Otisk serveru", pinned ? "Uložený · ověřuje se při spojení" : "Zatím neuložený"))
        } catch { result.rows.append(.init("Otisk serveru", "Nelze načíst uložený otisk", .error)) }
        #if !PADDED_TEST_PLAINTEXT
        do {
            let saved = try LoginStore.hasRecord(account)
            result.rows.append(.init("Heslo", saved ? "Šifrovaný záznam existuje · platnost neověřena" : "Zadáš při připojení"))
        } catch { result.rows.append(.init("Heslo", "Úložiště není dostupné", .warning)) }
        let biometrics = LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        result.rows.append(.init("Touch ID", biometrics ? "Dostupné" : "Nedostupné · heslo bude třeba zadávat", biometrics ? .ok : .warning))
        #endif
        let granted = AXIsProcessTrusted()
        result.rows.append(.init("Zpřístupnění", granted ? "Povoleno" : "Systémové zkratky mohou zůstat na hostiteli", granted ? .ok : .warning))
        checks = result
    }

    private func saveReport() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Padded-diagnostika.txt"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let rows = (checks?.rows ?? []) + session
        let report = ["Padded · \(ProcessInfo.processInfo.operatingSystemVersionString)"] +
            rows.map { "\($0.title): \($0.value)" }
        do { try report.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8) }
        catch { saveFailed = true }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Diagnostika · \(workspace.displayName(for: account))").font(.title2.bold())
            Text("Kontrola neotevírá spojení ani neodemyká heslo.").foregroundStyle(.secondary)
            if let checks {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(checks.rows + session) { row in
                            HStack(alignment: .top) {
                                Image(systemName: row.symbol).foregroundStyle(row.tint).frame(width: 20)
                                Text(row.title).frame(width: 180, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                                Text(row.value).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if let identity = checks.unpinned, !workspace.isOpen(account) {
                            Button("Svázat doménu s aktuálním účtem (UID \(identity.uid))") {
                                do { try workspace.pinAccount(account, identity: identity); refresh = UUID() }
                                catch { pinFailed = true }
                            }
                        }
                        if pinFailed { Text("Identita se změnila. Obnov kontrolu.").foregroundStyle(.red) }
                        if saveFailed { Text("Zprávu se nepodařilo uložit.").foregroundStyle(.red) }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } else { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
            HStack {
                Button("Obnovit") { refresh = UUID() }
                Button("Nastavení sdílení…") { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Sharing-Settings.extension")!) }
                Button("Uložit bez jmen…", action: saveReport).disabled(checks == nil)
                Spacer()
                Button("Hotovo") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width: 620, height: 510)
            .task(id: refresh) { await inspect() }
    }
}
