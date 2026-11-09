import AppKit
import SwiftUI
import DomainCore

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let controller = AppController(arguments: CommandLine.arguments)
    app.delegate = controller
    app.run()
}
