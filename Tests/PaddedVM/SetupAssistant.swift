import AppKit

// Fallback for an unexpected first-login pane in the disposable Codemagic
// user. Never send global events or request consent dialogs on the runner.
@MainActor
enum SetupAssistant {
    private static let bundle = "com.apple.SetupAssistant"

    private static func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &result) == .success else { return nil }
        return result
    }

    private static func nextButton(_ pid: pid_t) -> (String, AXUIElement)? {
        let app = AXUIElementCreateApplication(pid)
        guard let windows = attribute(app, kAXWindowsAttribute) as? [AXUIElement],
              windows.count == 1 else { return nil }
        var stack = windows
        var labels = Set<String>()
        var buttons = [String: [AXUIElement]]()
        for _ in 0..<400 {
            guard let item = stack.popLast() else { break }
            let role = attribute(item, kAXRoleAttribute) as? String
            if role == kAXStaticTextRole, let label = attribute(item, kAXValueAttribute) as? String {
                labels.insert(label)
            }
            if role == kAXButtonRole, let title = attribute(item, kAXTitleAttribute) as? String,
               attribute(item, kAXEnabledAttribute) as? Bool == true {
                buttons[title, default: []].append(item)
            }
            stack += attribute(item, kAXChildrenAttribute) as? [AXUIElement] ?? []
        }
        guard stack.isEmpty else { return nil }
        // Only skip optional features; Continue is limited to informational panes.
        let optional = ["Set Up Later", "Not Now", "Skip", "Nastavit později", "Teď ne", "Přeskočit"]
        let info = ["Data & Privacy", "Data a soukromí", "Accessibility", "Zpřístupnění"]
        let titles = optional + (labels.isDisjoint(with: info) ? [] : ["Continue", "Pokračovat"])
        for title in titles {
            if let matches = buttons[title], matches.count == 1 { return (title, matches[0]) }
        }
        return nil
    }

    static func finishIfNeeded() async throws {
        guard NSUserName() == "paddedb" else { throw Failure.wrongSession }
        var idle = 0
        for _ in 0..<25 {
            let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundle)
            if apps.isEmpty {
                if !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").isEmpty {
                    return
                }
            } else {
                guard apps.count == 1, let app = apps.first,
                      app.bundleURL?.path == "/System/Library/CoreServices/Setup Assistant.app",
                      app.isActive else { throw Failure.wrongSession }
                guard AXIsProcessTrusted() else { throw Failure.accessibilityUnavailable }
                if let (title, button) = nextButton(app.processIdentifier) {
                    _ = try ConsoleSession.domainPair()
                    guard app.isActive, AXUIElementPerformAction(button, kAXPressAction as CFString) == .success
                        else { throw Failure.pressFailed }
                    print("Setup Assistant B: \(title)")
                    idle = 0
                } else {
                    idle += 1
                    if idle >= 4 { throw Failure.unknownPane }
                }
            }
            try await Task.sleep(for: .seconds(1))
        }
        throw Failure.timeout
    }

    private enum Failure: Error {
        case wrongSession, accessibilityUnavailable, unknownPane, pressFailed, timeout
    }
}
