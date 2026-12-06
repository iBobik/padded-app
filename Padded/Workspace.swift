import SwiftUI

@MainActor
final class Workspace: NSObject, ObservableObject, NSApplicationDelegate {
    private struct OpenDesktop: Codable {
        let account: String
        var fullscreen: Bool
    }

    @Published private(set) var account: String
    @Published private(set) var profiles: [String]
    @Published private(set) var labels: [String: String]
    @Published var password = ""
    @Published private var openDesktops: [OpenDesktop]
    @Published private(set) var focusedViewer: Viewer?
    private let defaults: UserDefaults
    private var viewers: [String: Viewer] = [:]
    private var windows: [String: DesktopWindowController] = [:]
    private var restorationStarted = false
    private var terminating = false

    override convenience init() { self.init(defaults: .standard) }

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
        var seen = Set<String>()
        let saved = defaults.data(forKey: "openDesktops")
            .flatMap { try? JSONDecoder().decode([OpenDesktop].self, from: $0) } ?? []
        openDesktops = saved.filter { profiles.contains($0.account) && seen.insert($0.account).inserted }
        super.init()
    }

    func select(_ user: String) {
        guard account != user else { return }
        password = ""
        account = user
        defaults.set(user, forKey: "lastAccount")
    }

    func saveProfile(account user: String, label: String) {
        if !profiles.contains(user) { profiles.append(user); profiles.sort() }
        labels[user] = label.isEmpty ? nil : label
        persistProfiles()
        select(user)
    }

    func removeProfile(_ user: String) throws {
        guard profiles.contains(user), !isOpen(user) else { return }
        try LoginStore.remove(user.trimmingCharacters(in: .whitespacesAndNewlines))
        profiles.removeAll { $0 == user }
        labels.removeValue(forKey: user)
        persistProfiles()
        if account == user { select(profiles.first ?? "") }
    }

    func isOpen(_ user: String) -> Bool { openDesktops.contains { $0.account == user } }

    func showSelected(fullscreen: Bool, showDomains: @escaping () -> Void) {
        let user = account
        guard profiles.contains(user) else { return }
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
        let secret = password
        password = ""
        let window = open(presentation.account, password: secret, showDomains: showDomains)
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
        let restored = openDesktops.filter { windows[$0.account] == nil }
        // Create the regular windows before entering any fullscreen Space, so a
        // saved windowed desktop stays on the regular desktop.
        for desktop in restored {
            // Defer Touch ID until the user chooses to reconnect in this window.
            open(desktop.account, password: nil, showDomains: showDomains)
        }
        restoreFullscreen(restored.filter(\.fullscreen).map(\.account)[...])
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
    private func open(_ user: String, password: String?, showDomains: @escaping () -> Void) -> DesktopWindowController {
        let viewer = viewers[user] ?? Viewer(account: user)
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
        if let password { viewer.connect(password: password) }
        window.show(viewer: viewer, showDomains: showDomains)
        return window
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        terminating = true
        return .terminateNow
    }

    private func forgetDesktop(_ user: String) {
        guard !terminating, isOpen(user) else { return }
        openDesktops.removeAll { $0.account == user }
        persistOpenDesktops()
    }

    private func persistProfiles() {
        defaults.set(labels, forKey: "accountLabels")
        defaults.set(profiles, forKey: "localAccounts")
    }

    private func persistOpenDesktops() {
        defaults.set(try? JSONEncoder().encode(openDesktops), forKey: "openDesktops")
    }
}
