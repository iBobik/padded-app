import SwiftUI

// A frame or agent update must not rebuild a menu while AppKit tracks it.
// Take one snapshot per click, including the changing display statistics.
struct SessionMenuButton: NSViewRepresentable {
    let viewer: Viewer
    let desktopWindow: () -> NSWindow?
    let showDomains: () -> Void
    let fullscreen: Bool

    final class Button: NSButton {
        var source: SessionMenuButton?

        @objc func openMenu() {
            guard let source else { return }
            let menu = source.snapshot()
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: isFlipped ? bounds.maxY : 0), in: self)
        }
    }

    func makeNSView(context: Context) -> Button {
        let button = Button(frame: .zero)
        button.title = ""
        button.isBordered = false
        button.isTransparent = true
        button.target = button
        button.action = #selector(Button.openMenu)
        button.setAccessibilityIdentifier("session-menu")
        return button
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: Button, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 36, height: 26))
    }

    func updateNSView(_ button: Button, context: Context) {
        button.source = self
        button.setAccessibilityLabel("Nabídka relace · \(viewer.displayName)")
        button.setAccessibilityValue(viewer.agentStatus.rawValue)
    }

    private final class Item: NSMenuItem {
        var performAction: (() -> Void)?
        @objc func invoke() { performAction?() }
    }

    private func snapshot() -> NSMenu {
        let menu = NSMenu()
        func add(_ parent: NSMenu, _ title: String, checked: Bool = false,
                 action: (() -> Void)? = nil) {
            let item = Item(title: title, action: action == nil ? nil : #selector(Item.invoke), keyEquivalent: "")
            item.target = item
            item.performAction = action
            item.state = checked ? .on : .off
            parent.addItem(item)
        }
        func submenu(_ title: String) -> NSMenu {
            let child = NSMenu(title: title)
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = child
            return child
        }

        add(menu, "Doménový agent · \(viewer.account)")
        add(menu, viewer.agentStatus.rawValue)
        if viewer.agentStatus == .connected {
            add(menu, "Přehrávat zvuk domény", checked: viewer.audioEnabled) {
                if viewer.agentStatus == .connected { viewer.audioEnabled.toggle() }
            }
            add(menu, "Oprávnění zvuku v doméně…") { viewer.openAudioSettings() }
        }
        menu.addItem(.separator())
        let keys = submenu("Klávesnice")
        add(keys, "Přepínat aplikace ⌘Tab v doméně", checked: viewer.commandTab) { viewer.commandTab.toggle() }
        if viewer.commandTab, let surface = desktopWindow()?.firstResponder as? DesktopView,
           !surface.tabCaptureAvailable {
            add(keys, "⌘Tab není zachycený · ověřit Zpřístupnění…") { AccessibilityPermission.request() }
        }
        add(keys, "Přepnout aplikaci v doméně · ⌘Tab") { viewer.enqueue(.shortcut(key: 0xff09, modifier: 0xffe7)) }
        add(keys, "Spotlight v doméně · ⌘Mezerník") { viewer.enqueue(.shortcut(key: 0x20, modifier: 0xffe7)) }
        add(keys, "Mission Control v doméně · ⌃↑") { viewer.enqueue(.shortcut(key: 0xff52, modifier: 0xffe3)) }
        add(keys, "Okna aplikace v doméně · ⌃↓") { viewer.enqueue(.shortcut(key: 0xff54, modifier: 0xffe3)) }
        add(keys, "Odpoutat vstup · ⌘. nebo ⌃⌥Esc") { viewer.detach() }
        add(keys, "Přepnout celou obrazovku · ⌃⌥F") { desktopWindow()?.toggleFullScreen(nil) }
        let scale = submenu("Rozlišení celé obrazovky")
        for profile in DisplayProfile.allCases {
            add(scale, profile.title, checked: profile == viewer.displayProfile) { viewer.displayProfile = profile }
        }
        if viewer.image != nil {
            let info = submenu("Informace o obrazu")
            for row in viewer.imageDiagnostics { add(info, "\(row.title): \(row.value)") }
        }
        if fullscreen {
            menu.addItem(.separator())
            add(menu, "Ukončit celou obrazovku") { desktopWindow()?.toggleFullScreen(nil) }
            add(menu, "Přehled domén", action: showDomains)
            add(menu, "Odpojit") { desktopWindow()?.close() }
        }
        return menu
    }
}
