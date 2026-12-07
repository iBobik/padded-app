import Foundation

@main
struct TrustChecks {
    @MainActor
    static func main() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let pin = directory.appendingPathComponent("pin")
        defer { try? FileManager.default.removeItem(at: directory) }
        let trust = ScreenSharingTrust { pin }
        let first = Data(repeating: 0x11, count: 32)
        let different = Data(repeating: 0x22, count: 32)

        let failedLogin = try trust.begin(fingerprint: first)
        do {
            _ = try trust.begin(fingerprint: different)
            preconditionFailure("An unconfirmed enrollment was replaced")
        } catch ScreenSharingTrust.Failure.enrollmentInProgress {}
        trust.end(failedLogin)
        precondition(!FileManager.default.fileExists(atPath: pin.path))

        let confirmed = try trust.begin(fingerprint: first)
        try trust.confirm(confirmed)
        trust.end(confirmed)
        let persisted = try Data(contentsOf: pin)
        precondition(persisted == first)
        let reopened = ScreenSharingTrust { pin }
        let reconnect = try reopened.begin(fingerprint: first)
        try reopened.check(reconnect)
        do {
            _ = try reopened.begin(fingerprint: different)
            preconditionFailure("A changed key was accepted")
        } catch ScreenSharingTrust.Failure.changedKey {}

        try reopened.forget()
        try reopened.forget()
        do {
            try reopened.confirm(reconnect)
            preconditionFailure("An in-flight reconnect restored a forgotten pin")
        } catch ScreenSharingTrust.Failure.changedKey {}
        let replacement = try reopened.begin(fingerprint: different)
        try reopened.confirm(replacement)
        reopened.end(replacement)

        try first.dropLast().write(to: pin)
        do {
            _ = try reopened.begin(fingerprint: different)
            preconditionFailure("A corrupt pin was treated as a first connection")
        } catch ScreenSharingTrust.Failure.invalidPin {}
        print("PASS: Screen Sharing pin enrollment, reconnect, mismatch, reset and corrupt pin")
    }
}
