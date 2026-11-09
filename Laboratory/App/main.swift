import AppKit

// AppKit's executable entry runs on the main thread; keep all controller setup
// and the application lifetime on the same MainActor as its target-actions.
MainActor.assumeIsolated {
    let application = NSApplication.shared
    application.setActivationPolicy(.regular)
    let controller = ConsoleController()
    application.delegate = controller
    application.run()
}
