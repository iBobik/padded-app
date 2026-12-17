import LocalAuthentication

// Confirms local profile changes only; this grants no administrator rights.
enum DomainConfirmation {
    struct Failure: LocalizedError {
        var errorDescription: String? { "Touch ID změnu nepotvrdilo. Nic se nezměnilo." }
    }

    static func confirm(_ reason: String) async throws {
        let context = LAContext()
        defer { context.invalidate() }
        context.localizedFallbackTitle = ""
        let policy = LAPolicy.deviceOwnerAuthenticationWithBiometrics
        var error: NSError?
        let available = context.canEvaluatePolicy(policy, error: &error)
        try await check(available: available, error: error) {
            try await context.evaluatePolicy(policy, localizedReason: reason)
        }
    }

    static func check(available: Bool, error: NSError?, evaluate: () async throws -> Bool) async throws {
        try Task.checkCancellation()
        guard available else {
            // Only a missing sensor/enrollment permits the in-app confirmation
            // alone. Do not retry a cancelled or locked-out biometric prompt.
            guard let error = error as? LAError,
                  [.biometryNotAvailable, .biometryNotEnrolled].contains(error.code) else { throw Failure() }
            return
        }
        do {
            guard try await evaluate() else { throw Failure() }
            try Task.checkCancellation()
        } catch { throw Failure() }
    }
}
