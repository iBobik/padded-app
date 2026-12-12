import AppKit
import ApplicationServices

// Run deliberately against the prepared test account. Leaves the viewer
// connected and with remote input detached.
func fail(_ message: String) -> Never {
    fputs("\(message)\n", stderr)
    exit(1)
}
guard CommandLine.arguments.dropFirst().elementsEqual(["--account", "test"]),
      AXIsProcessTrusted() else { fail("Requires AX permission and --account test.") }
let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "cz.poboril.padded")
guard apps.count == 1, let app = apps.first, app.isActive else { fail("Bring the single viewer to the front.") }
let application = AXUIElementCreateApplication(app.processIdentifier)

func attribute(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
    var result: CFTypeRef?
    AXUIElementCopyAttributeValue(element, key as CFString, &result)
    return result
}
func descendants(_ root: AXUIElement) -> [AXUIElement] {
    [root] + (attribute(root, "AXChildren") as? [AXUIElement] ?? []).flatMap(descendants)
}
func window(_ title: String? = nil) -> AXUIElement? {
    (attribute(application, "AXWindows") as? [AXUIElement])?.first {
        if let title { return attribute($0, "AXTitle") as? String == title }
        return attribute($0, "AXIdentifier") as? String == "domain-desktop:test"
    }
}
func first(_ predicate: (AXUIElement) -> Bool) -> AXUIElement? {
    guard let window = window() else { return nil }
    return descendants(window).first(where: predicate)
}
func button(_ label: String) -> AXUIElement? {
    first { attribute($0, "AXDescription") as? String == label && attribute($0, "AXEnabled") as? Bool == true }
}
func wait(_ description: String, _ check: () -> Bool) {
    let deadline = Date().addingTimeInterval(35)
    while !check() {
        guard Date() < deadline else { fail("Timed out: \(description)") }
        Thread.sleep(forTimeInterval: 0.1)
    }
}
func press(_ label: String) {
    wait(label) { button(label) != nil }
    guard let control = button(label), AXUIElementPerformAction(control, kAXPressAction as CFString) == .success
    else { fail("Could not press \(label)") }
}
func surfaceSize() -> CGSize? {
    guard let surface = first({ attribute($0, "AXDescription") as? String == "Obraz vzdálené plochy" }),
          let size = attribute(surface, "AXSize") else { return nil }
    var value = CGSize.zero
    return AXValueGetValue(size as! AXValue, .cgSize, &value) ? value : nil
}
guard let overview = window("Padded · Domény") else { fail("Open the domains window.") }
func overviewButton(_ name: String) -> AXUIElement? {
    descendants(overview).first { attribute($0, "AXDescription") as? String == name
        && attribute($0, "AXEnabled") as? Bool == true }
}
func pressOverview(_ name: String) {
    wait(name) { overviewButton(name) != nil }
    guard let action = overviewButton(name), AXUIElementPerformAction(action, kAXPressAction as CFString) == .success
    else { fail("Failed overview action: \(name)") }
}
for action in ["Přidat profil", "Upravit profil"] {
    pressOverview(action)
    wait("profile editor") { overviewButton("Zrušit") != nil }
    if action == "Přidat profil", overviewButton("Uložit profil") != nil { fail("Empty profile accepted") }
    pressOverview("Zrušit")
    wait("profile editor dismissed") { overviewButton("Zrušit") == nil }
}
let details = descendants(overview)
guard details.contains(where: { attribute($0, "AXIdentifier") as? String == "profile-account"
    && attribute($0, "AXValue") as? String == "test" }),
      let open = details.first(where: { attribute($0, "AXDescription") as? String == "Otevřít plochu" }),
      AXUIElementPerformAction(open, kAXPressAction as CFString) == .success else {
    fail("Select the disconnected test profile.")
}
let autoFullscreen = details.first { attribute($0, "AXRole") as? String == "AXCheckBox" }
    .flatMap { attribute($0, "AXValue") as? NSNumber }?.boolValue ?? true
if !autoFullscreen {
    press("Celá obrazovka")
}
wait("desktop without windowed controls") {
    let fullscreen = window().flatMap { attribute($0, "AXFullScreen") as? Bool } == true
    return fullscreen && surfaceSize() != nil && button("Celá obrazovka") == nil && button("Odpojit") == nil
}
wait("fullscreen session menu") {
    first { attribute($0, "AXIdentifier") as? String == "session-menu" } != nil
}
guard first({ attribute($0, "AXDescription") as? String == "Panel relace" }) == nil
else { fail("Unexpected panel over the desktop") }
func postKey(_ code: CGKeyCode, flags: CGEventFlags) {
    for down in [true, false] {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
        event.flags = flags
        event.postToPid(app.processIdentifier)
    }
}
postKey(3, flags: [.maskControl, .maskAlternate]) // Local fullscreen toggle.
wait("windowed") { button("Celá obrazovka") != nil }
press("Odpojit")
wait("desktop closed") { window() == nil }
pressOverview("Otevřít plochu")
wait("desktop focus") {
    guard let focus = attribute(application, "AXFocusedUIElement") else { return false }
    return attribute(focus as! AXUIElement, "AXDescription") as? String == "Obraz vzdálené plochy"
}
// Send only a local release chord, never a choice in the remote onboarding.
guard app.isActive else { fail("Viewer lost focus") }
postKey(47, flags: .maskCommand)
wait("input detached") {
    guard let surface = first({ attribute($0, "AXDescription") as? String == "Obraz vzdálené plochy" }) else { return false }
    return attribute(surface, "AXHelp") as? String == "Vstup je odpoutaný."
}
print("PASS: fullscreen without overlay, reconnect, automatic focus and local release")
