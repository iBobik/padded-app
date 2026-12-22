import SwiftUI
import OpenDirectory

@MainActor
final class Workspace: NSObject, ObservableObject, NSApplicationDelegate {
    private struct OpenDesktop: Codable {
        let account: String
        var fullscreen: Bool
    }

    @Published private(set) var account: String
    @Published private(set) var profiles: [String]
    @Published private(set) var labels: [String: String]
    @Published private var colors: [String: String]
    @Published private var openDesktops: [OpenDesktop]
    @Published private(set) var focusedViewer: Viewer?
    private let defaults: UserDefaults
    private var viewers: [String: Viewer] = [:]
    @Published private var phases: [String: Viewer.Phase] = [:]
    private var windows: [String: DesktopWindowController] = [:]
    private var restorationStarted = false
    private var terminating = false
    @Published private(set) var pendingAccount: AccountJournal.Record?
    @Published var accountNotice: String?
    @Published private(set) var creatingAccount = false

    func refreshPendingAccount() {
        #if !PADDED_TEST_PLAINTEXT
        guard !creatingAccount else { return }
        do { pendingAccount = try AccountJournal().read() }
        catch { accountNotice = error.localizedDescription }
        #endif
    }

    func createDomain(name: String, label: String, tint: DomainColor, secret: String) async throws {
        #if PADDED_TEST_PLAINTEXT
        throw DomainAccount.Failure.unavailable
        #else
        guard !creatingAccount else { throw AccountJournal.Failure.busy }
        creatingAccount = true
        defer { creatingAccount = false }
        let journal = try AccountJournal()
        defer { pendingAccount = try? journal.read() }
        guard try !LoginStore.hasRecord(name), try !LoginStore.hasRecord(name, directory: journal.staging) else {
            throw AccountJournal.Failure.invalid
        }
        let record = AccountJournal.Record(account: name, label: label, color: tint.stored)
        try journal.begin(record)
        // The user has also recorded the generated password. On Macs with
        // no usable Secure Enclave, recovery will require manual entry.
        do { try LoginStore.save(secret, for: name, directory: journal.staging) }
        catch { accountNotice = "Heslo nelze bezpečně uložit. Při prvním připojení ho zadej ručně." }
        let identity = try await Task.detached { try DomainAccount.create(name, password: secret) }.value
        let confirmed = try journal.confirm(record, identity: identity)
        try completeAccount(confirmed, journal: journal)
        #endif
    }

    #if !PADDED_TEST_PLAINTEXT
    private func completeAccount(_ record: AccountJournal.Record, journal: AccountJournal) throws {
        let user = record.account
        let identity = try record.check(DomainAccount.lookup(user))
        if profiles.contains(user), defaults.string(forKey: "domainIdentity.\(user)") != identity.uuid {
            throw DomainAccount.Failure.changed
        }
        let stored = try LoginStore.promote(user, from: journal.staging)
        saveProfile(account: user, label: record.label, tint: DomainColor(stored: record.color), identity: identity)
        guard defaults.synchronize() else { throw CocoaError(.fileWriteUnknown) }
        try LoginStore.remove(user, directory: journal.staging)
        try journal.finish(record)
        if !stored { accountNotice = "Při připojení zadej poznamenané heslo domény." }
    }
    #endif

    func recoverAccount(_ record: AccountJournal.Record, discard: Bool) async {
        #if !PADDED_TEST_PLAINTEXT
        do {
            try await DomainConfirmation.confirm(discard ? "Zrušit rozpracování domény \(record.account)" :
                                                    "Dokončit přidání domény \(record.account)")
            let journal = try AccountJournal()
            guard try journal.read() == record else { throw AccountJournal.Failure.invalid }
            if discard {
                try LoginStore.remove(record.account, directory: journal.staging)
                try journal.finish(record)
            } else {
                try completeAccount(record, journal: journal)
            }
            pendingAccount = nil
        } catch { accountNotice = error.localizedDescription }
        #endif
    }

    override convenience init() {
        #if PADDED_TEST_APP
        let defaults = UserDefaults.standard
        defaults.removeVolatileDomain(forName: UserDefaults.argumentDomain)
        defaults.setVolatileDomain([
            "didMigrateLocalVNCPreferences": true,
            "localAccounts": ["test"],
            "lastAccount": "test",
            "openDesktops": Data()
        ], forName: UserDefaults.argumentDomain)
        self.init(defaults: defaults)
        #else
        self.init(defaults: .standard)
        #endif
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        let migrationKey = "didMigrateLocalVNCPreferences"
        if !defaults.bool(forKey: migrationKey) {
            let previous = defaults.persistentDomain(forName: "org.padded.localvnc") ?? [:]
            for key in ["lastAccount", "localAccounts", "accountLabels", "openDesktopFullscreen"]
                where defaults.object(forKey: key) == nil {
                if let value = previous[key] { defaults.set(value, forKey: key) }
            }
            defaults.set(true, forKey: migrationKey)
        }
        let profiles = defaults.stringArray(forKey: "localAccounts") ?? []
        self.profiles = profiles
        let selected = defaults.string(forKey: "lastAccount") ?? ""
        account = profiles.contains(selected) ? selected : profiles.first ?? ""
        // Migrate old display names once. After adoption the host owns the
        // badge: edits to a domain's directory record must not rename it.
        var savedLabels = defaults.dictionary(forKey: "accountLabels") as? [String: String] ?? [:]
        for user in profiles where savedLabels[user] == nil {
            savedLabels[user] = Self.localFullName(for: user) ?? user
        }
        labels = savedLabels
        defaults.set(savedLabels, forKey: "accountLabels")
        colors = defaults.dictionary(forKey: "domainColors") as? [String: String] ?? [:]
        var seen = Set<String>()
        let saved = defaults.data(forKey: "openDesktops")
            .flatMap { try? JSONDecoder().decode([OpenDesktop].self, from: $0) } ?? []
        openDesktops = saved.filter { profiles.contains($0.account) && seen.insert($0.account).inserted }
        super.init()
    }

    func select(_ user: String) {
        guard account != user else { return }
        account = user
        defaults.set(user, forKey: "lastAccount")
    }

    func tint(for user: String) -> DomainColor {
        colors[user].map(DomainColor.init(stored:)) ?? .blue
    }

    func saveProfile(account user: String, label: String, tint: DomainColor, identity: DomainAccount.Identity? = nil) {
        if let identity { defaults.set(identity.uuid, forKey: "domainIdentity.\(user)") }
        if !profiles.contains(user) { profiles.append(user); profiles.sort() }
        labels[user] = label.isEmpty ? user : label
        colors[user] = tint.stored
        viewers[user]?.tint = tint
        windows[user]?.rename(displayName(for: user))
        viewers[user]?.displayName = displayName(for: user)
        persistProfiles()
        select(user)
    }

    func displayName(for user: String) -> String {
        labels[user] ?? user
    }

    private static func localFullName(for user: String) -> String? {
        guard !user.isEmpty, user.utf8.count <= 63, !user.utf8.contains(0),
              let node = try? ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes)),
              let record = try? node.record(withRecordType: kODRecordTypeUsers, name: user, attributes: [kODAttributeTypeFullName]),
              let names = try? record.values(forAttribute: kODAttributeTypeFullName) as? [String] else { return nil }
        return names.lazy.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    func removeProfile(_ user: String) async throws {
        guard profiles.contains(user), !isOpen(user) else { return }
        let pin = defaults.string(forKey: "domainIdentity.\(user)")
        try await DomainConfirmation.confirm("Odebrat doménu \(user) a uložené heslo z Padded")
        guard profiles.contains(user), !isOpen(user), defaults.string(forKey: "domainIdentity.\(user)") == pin
        else { throw DomainAccount.Failure.changed }
        try LoginStore.remove(user.trimmingCharacters(in: .whitespacesAndNewlines))
        profiles.removeAll { $0 == user }
        labels.removeValue(forKey: user)
        colors.removeValue(forKey: user)
        defaults.removeObject(forKey: "domainIdentity.\(user)")
        defaults.removeObject(forKey: "displayProfile.\(user)")
        viewers.removeValue(forKey: user)
        DesktopPreview.remove(user)
        persistProfiles()
        if account == user { select(profiles.first ?? "") }
    }

    func isOpen(_ user: String) -> Bool { openDesktops.contains { $0.account == user } }

    func viewer(for account: String) -> Viewer? { viewers[account] }

    func phase(for account: String) -> Viewer.Phase? { phases[account] }

    func resumeSelected() {
        guard let desktop = windows[account], let viewer = viewers[account],
              !viewer.active, !viewer.needsPassword else { return }
        desktop.bringToFront()
        viewer.connect(allowLogin: viewer.signedOut)
    }

    func pinAccount(_ user: String, identity: DomainAccount.Identity) async throws {
        try await DomainConfirmation.confirm("Svázat doménu \(user) s místním účtem UID \(identity.uid)")
        guard profiles.contains(user), !isOpen(user), defaults.string(forKey: "domainIdentity.\(user)") == nil,
              try DomainAccount.lookup(user) == identity else { throw DomainAccount.Failure.changed }
        defaults.set(identity.uuid, forKey: "domainIdentity.\(user)")
    }

    func showSelected(fullscreen: Bool, showDomains: @escaping () -> Void) {
        let user = account
        guard profiles.contains(user) else { return }
        #if PADDED_TEST_APP
        guard user == "test" else { return }
        #endif
        if let desktop = windows[user] {
            desktop.bringToFront()
            return
        }
        let presentation = openDesktops.first { $0.account == user }
            ?? OpenDesktop(account: user, fullscreen: fullscreen)
        if !isOpen(user) {
            openDesktops.append(presentation)
            persistOpenDesktops()
        }
        let window = open(presentation.account, connect: true, showDomains: showDomains)
        if presentation.fullscreen { window.enterFullscreen {} }
    }

    func close(_ user: String) {
        if let desktop = windows[user] {
            desktop.close()
        } else {
            forgetDesktop(user)
        }
    }

    func toggleFullscreen() {
        guard let user = focusedViewer?.account else { return }
        windows[user]?.toggleFullscreen()
    }

    func restore(showDomains: @escaping () -> Void) {
        guard !restorationStarted else { return }
        restorationStarted = true
        #if PADDED_TEST_APP
        if CommandLine.arguments.contains("--prompt-password") {
            openDesktops = [OpenDesktop(account: "test", fullscreen: false)]
            open("test", connect: false, showDomains: showDomains)
        } else {
            showSelected(fullscreen: false, showDomains: showDomains)
        }
        #else
        let restored = openDesktops.filter { windows[$0.account] == nil }
        // Create the regular windows before entering any fullscreen Space, so a
        // saved windowed desktop stays on the regular desktop.
        for desktop in restored {
            // Defer Touch ID until the user chooses to reconnect in this window.
            open(desktop.account, connect: false, showDomains: showDomains)
        }
        restoreFullscreen(restored.filter(\.fullscreen).map(\.account)[...])
        #endif
    }

    private func restoreFullscreen(_ remaining: ArraySlice<String>) {
        guard !terminating, let user = remaining.first else { return }
        let next = { [weak self] in
            DispatchQueue.main.async { self?.restoreFullscreen(remaining.dropFirst()) }
        }
        guard let window = windows[user] else {
            next()
            return
        }
        // Wait for AppKit to finish creating each Space before starting the next one.
        window.enterFullscreen(presented: next)
    }

    @discardableResult
    private func open(_ user: String, connect: Bool, showDomains: @escaping () -> Void) -> DesktopWindowController {
        let viewer = viewers[user] ?? Viewer(account: user)
        phases[user] = viewer.phase
        viewer.onPhase = { [weak self] phase in self?.phases[user] = phase }
        viewer.displayName = displayName(for: user)
        viewer.tint = tint(for: user)
        viewers[user] = viewer
        let window = DesktopWindowController()
        windows[user] = window
        window.onFocus = { [weak self, weak viewer] focused in
            guard let self, let viewer else { return }
            if focused { self.focusedViewer = viewer }
            else if self.focusedViewer === viewer { self.focusedViewer = nil }
        }
        window.onFullscreen = { [weak self] fullscreen in
            guard let self, !self.terminating,
                  let index = self.openDesktops.firstIndex(where: { $0.account == user }) else { return }
            guard self.openDesktops[index].fullscreen != fullscreen else { return }
            var desktop = self.openDesktops[index]
            desktop.fullscreen = fullscreen
            if fullscreen {
                self.openDesktops.remove(at: index)
                self.openDesktops.append(desktop)
            } else {
                self.openDesktops[index] = desktop
            }
            self.persistOpenDesktops()
        }
        window.onClose = { [weak self, weak viewer] in
            guard let self else { return }
            if self.focusedViewer === viewer { self.focusedViewer = nil }
            viewer?.onPhase = nil
            self.phases.removeValue(forKey: user)
            self.windows.removeValue(forKey: user)
            self.forgetDesktop(user)
        }
        if connect { viewer.connect() }
        #if PADDED_TEST_APP
        let title = "Padded Test · \(user)"
        #else
        let title = displayName(for: user)
        #endif
        window.show(viewer: viewer, title: title, showDomains: showDomains)
        return window
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !creatingAccount else { return .terminateCancel }
        terminating = true
        for viewer in viewers.values { viewer.savePreview() }
        SessionLog.writer.flush()
        return .terminateNow
    }

    private func forgetDesktop(_ user: String) {
        guard !terminating, isOpen(user) else { return }
        openDesktops.removeAll { $0.account == user }
        persistOpenDesktops()
    }

    private func persistProfiles() {
        defaults.set(labels, forKey: "accountLabels")
        defaults.set(colors, forKey: "domainColors")
        defaults.set(profiles, forKey: "localAccounts")
    }

    private func persistOpenDesktops() {
        defaults.set(try? JSONEncoder().encode(openDesktops), forKey: "openDesktops")
    }
}
