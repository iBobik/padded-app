import SwiftUI
import OpenDirectory

enum ScreenSharingSettings {
    static let url = URL(string: "x-apple.systempreferences:com.apple.Sharing-Settings.extension")!

    static func checkMembership(_ user: String) throws {
        let node = try ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes))
        let group = try node.record(withRecordType: kODRecordTypeGroups, name: "com.apple.access_screensharing", attributes: nil)
        let account = try node.record(withRecordType: kODRecordTypeUsers, name: user, attributes: nil)
        try group.isMemberRecord(account)
    }
}

struct SetupGuide: View {
    let account: String
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var accessibility = AccessibilityPermission.shared
    @State private var step = 0
    @State private var member: Bool?
    @State private var refresh = UUID()
    @State private var openFailed = false
    private let titles = ["Zapni Sdílení obrazovky", "Povol účet domény", "Systémové zkratky", "Připoj doménu"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Nastavení · \(account)").font(.headline).lineLimit(1)
                Spacer()
                Text("Krok \(step + 1) ze \(titles.count)").foregroundStyle(.secondary)
            }
            ProgressView(value: Double(step + 1), total: Double(titles.count))
            Text(titles[step]).font(.title2.bold())
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch step {
                    case 0:
                        Text("Na tomto Macu otevři Nastavení systému → Obecné → Sdílení. Zapni Sdílení obrazovky (Screen Sharing).")
                        Text("Pokud macOS nabídne Touch ID, můžeš ho použít. Heslo správce patří jen do systémového dialogu na tomto Macu. Sdílení umožňuje přístup i ze sítě, proto zkontroluj povolené účty.")
                        Text("Je přepínač už zapnutý? Pokračuj dál. Pokud Padded přijme heslo, ale chybí nabídka virtuální relace, zkus službu tady vypnout a znovu zapnout. Přeruší to probíhající sdílení.")
                    case 1:
                        Text("Klikni na ⓘ u Sdílení obrazovky. V části Povolit přístup pro vyber Jen tito uživatelé (Only these users). Zachovej potřebné účty a přes + přidej **\(account)**. Potvrď tlačítkem Hotovo.")
                        Text("Samostatné heslo pro klienty VNC ani žádosti o ovládání nejsou pro Padded potřeba.")
                        if let member {
                            Label(member ? "Členství účtu ve skupině potvrzeno. Spojení zatím neověřeno." :
                                  "Členství se nepodařilo potvrdit. Zkontroluj seznam přímo v nastavení.",
                                  systemImage: member ? "checkmark.circle" : "info.circle")
                        } else { ProgressView().controlSize(.small) }
                    case 2:
                        Text("Volitelné pro zkratky jako ⌘Mezerník. Bez Zpřístupnění může tyto zkratky zpracovat místní Mac.")
                        if accessibility.granted {
                            Label("Padded má povolené Zpřístupnění.", systemImage: "checkmark.circle")
                        } else {
                            Text("V Nastavení systému → Soukromí a zabezpečení → Zpřístupnění povol Padded a vrať se sem.")
                            Button("Povolit Zpřístupnění", action: AccessibilityPermission.request)
                        }
                    default:
                        Text("Po zavření průvodce otevři plochu nebo zkus připojení znovu. U odhlášené domény vyber Přihlásit a připojit.")
                        Text("Pokud se zobrazí pole pro heslo, použij heslo účtu **\(account)**. Bez dostupného Touch ID ho můžeš zadávat ručně.")
                        Text("Po připojení můžeš zapnout sdílení schránky a souborů. Postup bez hesla správce najdeš v nabídce štítku domény.")
                        Text("Pokud po přihlášení nepřijde úplný obraz, zvol Znovu připojit. Když to nepomůže, přepni se na Macu do účtu domény a dokonči případné úvodní nastavení macOS. Pak se vrať do původního účtu a připojení zopakuj.")
                    }
                    if step < 2 {
                        HStack {
                            Button("Otevřít nastavení sdílení…") {
                                openFailed = !NSWorkspace.shared.open(ScreenSharingSettings.url)
                            }
                            if step == 1 { Button("Ověřit členství") { refresh = UUID() } }
                        }
                        if openFailed { Text("Otevři Nastavení systému → Obecné → Sdílení ručně.").foregroundStyle(.orange) }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(2)
            }
            Divider()
            HStack {
                Button("Zavřít") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if step > 0 { Button("Zpět") { step -= 1 } }
                Button(step == titles.count - 1 ? "Hotovo" : "Pokračovat") {
                    if step == titles.count - 1 { dismiss() } else { step += 1 }
                }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24).frame(width: 550, height: 420)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh = UUID()
            accessibility.refresh()
        }
        .task(id: refresh) {
            let user = account
            let confirmed = await Task.detached {
                (try? ScreenSharingSettings.checkMembership(user)) != nil
            }.value
            if !Task.isCancelled { member = confirmed }
        }
    }
}
