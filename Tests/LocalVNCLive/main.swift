import AppKit
import ApplicationServices

// Run deliberately against the prepared test account. Leaves the viewer
// connected, windowed, and with remote input detached.
func fail(_ message: String) -> Never {
    fputs("\(message)\n", stderr)
    exit(1)
}
guard CommandLine.arguments.dropFirst().elementsEqual(["--account", "test"]),
      AXIsProcessTrusted() else { fail("Requires AX permission and --account test.") }
let apps = NSRunningApplication.runningApplications(withBundleIdentifier: "org.padded.localvnc")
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
func window(_ title: String = "Padded · Local VNC") -> AXUIElement? {
    (attribute(application, "AXWindows") as? [AXUIElement])?.first {
        attribute($0, "AXTitle") as? String == title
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
let enable = "Poznávám plochu – ovládat"
let detach = "Odpoutat vstup (⌘.)"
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
    wait("complete desktop") { button(enable) != nil }
    press("Celá obrazovka")
}
wait("fullscreen panel") { button("Panel relace") != nil }
Thread.sleep(forTimeInterval: 1) // Allow the system fullscreen animation to settle.
guard let before = surfaceSize(), before.width > 0 else { fail("Missing desktop surface") }
press("Panel relace")
wait("open panel") { button("Skrýt panel") != nil }
guard surfaceSize() == before else { fail("Panel changed surface geometry") }
press("Odpojit")
press("Znovu připojit")
wait("complete desktop after reconnect") { button(enable) != nil }
guard window().flatMap({ attribute($0, "AXFullScreen") as? Bool }) == true else { fail("Lost fullscreen on reconnect") }
press("Zpět do okna")
wait("windowed") { button("Celá obrazovka") != nil }
press(enable)
wait("desktop focus") {
    guard let focus = attribute(application, "AXFocusedUIElement") else { return false }
    return attribute(focus as! AXUIElement, "AXDescription") as? String == "Obraz vzdálené plochy"
}
// Send only a local release chord, never a choice in the remote onboarding.
guard app.isActive, button(detach) != nil else { fail("Viewer lost focus") }
if let surface = first({ attribute($0, "AXDescription") as? String == "Obraz vzdálené plochy" }),
   let help = attribute(surface, "AXHelp") as? String { print(help) }
for down in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: 47, keyDown: down)!
    event.flags = .maskCommand
    event.postToPid(app.processIdentifier)
}
Thread.sleep(forTimeInterval: 0.5)
if button(detach) != nil {
    press(detach)
    fail("Fullscreen, panel and reconnect passed; synthetic ⌘. did not release input. Released via button.")
}
wait("input detached") { button(enable) != nil }
print("PASS: live test frame, stable fullscreen panel, reconnect in place, focus and local release")
