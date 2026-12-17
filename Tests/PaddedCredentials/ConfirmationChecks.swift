import LocalAuthentication

@main
struct ConfirmationChecks {
    static func main() async throws {
        for code in [LAError.Code.biometryNotAvailable, .biometryNotEnrolled] {
            try await DomainConfirmation.check(available: false, error: LAError(code) as NSError) {
                fatalError("No biometric prompt expected")
            }
        }
        for error in [LAError(.biometryLockout) as NSError, LAError(.systemCancel) as NSError, nil] {
            do {
                try await DomainConfirmation.check(available: false, error: error) { true }
                fatalError("Unavailable policy must not approve an unknown error or lockout")
            } catch is DomainConfirmation.Failure {}
        }
        for cancelled in [false, true] {
            do {
                try await DomainConfirmation.check(available: true, error: nil) {
                    if cancelled { throw LAError(.userCancel) }
                    return false
                }
                fatalError("Denied action must not proceed")
            } catch is DomainConfirmation.Failure {}
        }
        try await DomainConfirmation.check(available: true, error: nil) { true }
        print("PASS: simulated profile confirmation, no enrollment, lockout, denial and cancellation")
    }
}
