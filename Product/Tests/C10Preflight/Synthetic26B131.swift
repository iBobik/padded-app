import Foundation
import ProductCore

// S44-derived stream declaration and local service names/ports, independently
// supplied to this test policy. UDP is present but does not corroborate TCP.
// S45-derived job/Listener/active/passive/alias fields. Brace layout, ordering,
// flags and the exact meaning of this profile are synthetic assumptions, not a
// copy of launchctl output, an ordinary-user receipt or an accepted host format.
enum Synthetic26B131 {
    static let report = """
    system/com.apple.screensharing = {
    \tstate = running
    \tsockets = {
    \t\tListener = {
    \t\t\tactive = 1
    \t\t\tpassive = 1
    \t\t\tservice name = vnc-server
    \t\t}
    \t}
    }

    """
    static let mapping = "vnc-server 5900/tcp\nvnc-server 5900/udp\n"
    static let target = Target(id: UUID(uuidString: "12345678-0000-4000-8000-000000000001")!,
                               label: "Synthetic test target", mode: .existingServer,
                               host: "127.0.0.1", profileID: "offline-only-c10",
                               profileDigest: String(repeating: "a", count: 64))

    static func policy(_ pin: Target = target, macOS: String = "27.2.1", build: String = "26B131",
                       socketType: String = "stream", mapping: String = mapping) -> AppleListenerPreflight.DiagnosticPolicy {
        .synthetic(macOS: macOS, build: build, pinned: pin, socketType: socketType, mapping: Data(mapping.utf8))
    }

    static func output(_ report: String = report) -> AppleListenerPreflight.CommandResult {
        .exited(status: 0, stdout: Data(report.utf8))
    }
}
