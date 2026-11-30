import AppKit

let target = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
let instances = NSRunningApplication.runningApplications(withBundleIdentifier: "org.padded.localvnc")
    .filter { $0.bundleURL?.resolvingSymlinksInPath().path == target.path }
for app in instances { app.terminate() }
let deadline = Date().addingTimeInterval(5)
while instances.contains(where: { !$0.isTerminated }), Date() < deadline {
    RunLoop.current.run(until: Date().addingTimeInterval(0.1))
}
if instances.contains(where: { !$0.isTerminated }) {
    fputs("Quit the previous Padded Local VNC window before rebuilding.\n", stderr)
    exit(1)
}
