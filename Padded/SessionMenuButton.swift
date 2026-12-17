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
        } else if viewer.agentStatus == .disconnected {
            add(menu, "Jak propojit doménu bez hesla správce…") {
                let alert = NSAlert()
                alert.messageText = "Jednorázové nastavení v doméně"
                alert.informativeText = "Ve Finderu uvnitř domény otevři tuto stejnou aplikaci a povol spuštění při přihlášení:\n\n\(Bundle.main.bundlePath)\n\nPadded se potom připojí automaticky."
                alert.runModal()
            }
        }
        menu.addItem(.separator())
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
