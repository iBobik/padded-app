import SwiftUI
import LocalAuthentication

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
                try ScreenSharingSettings.checkMembership(user)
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
        if let logID { rows.append(.init("ID spojení v logu", logID)) }
        if let frame = image {
            rows.append(.init("Přijatý obraz", "\(frame.width) × \(frame.height) px", .ok))
            if let displayCount { rows.append(.init("Displeje hlášené serverem", "\(displayCount)")) }
            if recovery.attempted { rows.append(.init("Obnova displeje", "Vyzkoušena")) }
            if let primaryDisplay { rows.append(.init("Hlavní displej", "ID \(primaryDisplay)")) }
            if let display = agentDisplay {
                rows.append(.init("Plocha v doméně", "\(display.width) × \(display.height) bodů · \(display.scale)×",
                                  display.matches(frame) ? .ok : .warning))
                if let p = display.cursor {
                    rows.append(.init("Kurzor v doméně", "\(Int(p.x)), \(Int(p.y)) bodů"))
                }
            } else if let failure = launchFailure ?? agentFailure {
                rows.append(.init("Agent", failure, .warning))
            }
            rows.append(.init("Vstup", controlling ? "Převzatý" : "Odpoutaný"))
            if let request = resolutionRequest {
                let target = request.target
                rows.append(.init("Cílová plocha", "\(target.width) × \(target.height) bodů"))
                if let points = remotePoints {
                    rows.append(.init("Plocha serveru", "\(Int(points.width)) × \(Int(points.height)) bodů",
                                      target.matchesPoints(points) ? .ok : .warning))
                }
                let pixelsMatch = frame.width == target.pixelWidth && frame.height == target.pixelHeight
                let matches = pixelsMatch && remotePoints.map(target.matchesPoints) == true &&
                    (agentDisplay.map { $0.matches(frame) && $0.width == target.width && $0.height == target.height } ?? true)
                let detail = target.limited ? " · limit rozlišení" : (matches ? (agentDisplay == nil ? " · shoda dle serveru" : " · shoda") :
                    (pixelsMatch ? " · shoda jen v pixelech" : " · odlišný obraz"))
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
    @State private var pinError: String?
    @State private var saveFailed = false

    private var session: [DiagnosticRow] {
        let current = workspace.viewer(for: account)
        guard let viewer = current, viewer.active else {
            var rows = [DiagnosticRow("Spojení", "Odpojeno · dostupnost služby se ověří při připojení")]
            if let id = current?.logID { rows.append(.init("Poslední ID spojení v logu", id)) }
            return rows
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
                                Task {
                                    pinError = nil
                                    do { try await workspace.pinAccount(account, identity: identity); refresh = UUID() }
                                    catch { pinError = error.localizedDescription }
                                }
                            }
                        }
                        if let pinError { Text(pinError).foregroundStyle(.red) }
                        if saveFailed { Text("Zprávu se nepodařilo uložit.").foregroundStyle(.red) }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } else { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
            HStack {
                Button("Obnovit") { refresh = UUID() }
                Button("Logy") { NSWorkspace.shared.open(SessionLog.directory) }
                    .disabled(!FileManager.default.fileExists(atPath: SessionLog.directory.path))
                Button("Nastavení sdílení…") { NSWorkspace.shared.open(ScreenSharingSettings.url) }
                Button("Uložit bez jmen…", action: saveReport).disabled(checks == nil)
                Spacer()
                Button("Hotovo") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width: 620, height: 510)
            .task(id: refresh) { await inspect() }
    }
}
