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
    @Published private var accountFullNames: [String: String]
    @Published private var colors: [String: String]
    @Published private var openDesktops: [OpenDesktop]
    @Published private(set) var focusedViewer: Viewer?
    private let defaults: UserDefaults
    private var viewers: [String: Viewer] = [:]
    private var windows: [String: DesktopWindowController] = [:]
    private var restorationStarted = false
    private var terminating = false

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
        labels = defaults.dictionary(forKey: "accountLabels") as? [String: String] ?? [:]
        colors = defaults.dictionary(forKey: "domainColors") as? [String: String] ?? [:]
        accountFullNames = profiles.reduce(into: [:]) { $0[$1] = Self.localFullName(for: $1) }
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
        colors[user].flatMap(DomainColor.init(rawValue:)) ?? .blue
    }

    func saveProfile(account user: String, label: String, tint: DomainColor) {
        if !profiles.contains(user) { profiles.append(user); profiles.sort() }
        labels[user] = label.isEmpty ? nil : label
        colors[user] = tint.rawValue
        viewers[user]?.tint = tint
        accountFullNames[user] = Self.localFullName(for: user)
        windows[user]?.rename(displayName(for: user))
        viewers[user]?.displayName = displayName(for: user)
        persistProfiles()
        select(user)
    }

    func displayName(for user: String) -> String {
        accountFullNames[user] ?? labels[user] ?? user
    }

    func fullName(for user: String) -> String? {
        accountFullNames[user] ?? Self.localFullName(for: user)
    }

    private static func localFullName(for user: String) -> String? {
        guard !user.isEmpty, user.utf8.count <= 63, !user.utf8.contains(0),
              let node = try? ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes)),
              let record = try? node.record(withRecordType: kODRecordTypeUsers, name: user, attributes: [kODAttributeTypeFullName]),
              let names = try? record.values(forAttribute: kODAttributeTypeFullName) as? [String] else { return nil }
        return names.lazy.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }

    func removeProfile(_ user: String) throws {
        guard profiles.contains(user), !isOpen(user) else { return }
        try LoginStore.remove(user.trimmingCharacters(in: .whitespacesAndNewlines))
        profiles.removeAll { $0 == user }
        labels.removeValue(forKey: user)
        colors.removeValue(forKey: user)
        viewers.removeValue(forKey: user)
        DesktopPreview.remove(user)
        accountFullNames.removeValue(forKey: user)
        persistProfiles()
        if account == user { select(profiles.first ?? "") }
    }

    func isOpen(_ user: String) -> Bool { openDesktops.contains { $0.account == user } }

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
        terminating = true
        for viewer in viewers.values { viewer.savePreview() }
        return .terminateNow
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        let names = profiles.reduce(into: [String: String]()) { $0[$1] = Self.localFullName(for: $1) }
        guard names != accountFullNames else { return }
        accountFullNames = names
        for (user, window) in windows {
            window.rename(displayName(for: user))
            viewers[user]?.displayName = displayName(for: user)
        }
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
