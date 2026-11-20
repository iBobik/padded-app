import AppKit

@MainActor final class ProductDelegate: NSObject, NSApplicationDelegate {
    var ui: ProductUI?
    func applicationDidFinishLaunching(_ notification: Notification) {
        ui = ProductUI(); ui?.show()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
MainActor.assumeIsolated {
let app = NSApplication.shared
let delegate = ProductDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
let menu = NSMenu(), item = NSMenuItem(), submenu = NSMenu()
submenu.addItem(withTitle: "Quit Padded", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
item.submenu = submenu; menu.addItem(item); app.mainMenu = menu
app.run()
}
