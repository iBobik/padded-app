import Foundation

// Only an adapter with reviewed peer/closure authority may authorize a complete
// request. Reference strings do not authorize themselves. This T005 composition
// never authorizes an account request or constructs a secure-entry UI.
public final class CredentialScope: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Data?
    public init() {}
    public func authorize(request: Data) throws {
        _ = try CredentialRequest(request)
        let storage = try PayloadBytes(count: request.count, partition: .json) { destination in
            request.withUnsafeBytes { destination.copyMemory(from: $0) }
        }
        let owned = try storage.readOnlyData()
        lock.lock(); current = owned; lock.unlock()
    }
    public func retire() { lock.lock(); current = nil; lock.unlock() }
    fileprivate func retire(request: Data) {
        lock.lock(); if current == request { current = nil }; lock.unlock()
    }
    fileprivate func check(_ request: Data) throws {
        lock.lock(); defer { lock.unlock() }
        guard current == request else { throw ProductError.staleAuthority }
    }
    fileprivate func borrow(_ principal: [UInt8], _ password: [UInt8], request: Data, consume: @Sendable (UnsafeRawBufferPointer, UnsafeRawBufferPointer) throws -> Void) throws {
        lock.lock(); defer { lock.unlock() }
        guard current == request else { throw ProductError.staleAuthority }
        try Task.checkCancellation()
        try principal.withUnsafeBytes { p in try password.withUnsafeBytes { s in try consume(p, s) } }
    }
}
// Not Codable, CustomStringConvertible, persisted or put into observable state.
public struct CredentialEntry: Sendable {
    fileprivate var principal: [UInt8], password: [UInt8]
    public init(principal: [UInt8], password: [UInt8]) {
        self.principal = principal; self.password = password
    }
}
public struct ScopedCredentialProvider: ProductCredentialProvider {
    private let scope: CredentialScope
    private let principalLimit: Int, passwordLimit: Int
    private let entry: @Sendable () async throws -> CredentialEntry
    private let now: @Sendable () -> UInt64
    private let timeoutNanoseconds: UInt64
    public init(scope: CredentialScope, principalLimit: Int = 256, passwordLimit: Int = 1024, timeoutNanoseconds: UInt64 = 60_000_000_000, now: @escaping @Sendable () -> UInt64 = { DispatchTime.now().uptimeNanoseconds }, entry: @escaping @Sendable () async throws -> CredentialEntry) {
        self.scope = scope; self.entry = entry; self.principalLimit = principalLimit; self.passwordLimit = passwordLimit; self.now = now; self.timeoutNanoseconds = timeoutNanoseconds
    }
    public func withCredential(request: Data, consume: @escaping @Sendable (UnsafeRawBufferPointer, UnsafeRawBufferPointer) throws -> Void) async throws {
        guard let caller = ProductWorkLimits.credentialCalls.acquire() else { throw ProductError.budgetExceeded }
        defer { caller.release() }
        _ = try CredentialRequest(request)
        try scope.check(request)
        let start = now()
        let entry = self.entry // producer captures no request, scope or consumer
        var owned: CredentialEntry
        do {
            owned = try await BoundedAwait.entry(nanoseconds: timeoutNanoseconds, operation: entry)
        } catch {
            scope.retire(request: request)
            throw error
        }
        defer {
            _ = owned.principal.withUnsafeMutableBytes { $0.initializeMemory(as: UInt8.self, repeating: 0) }
            _ = owned.password.withUnsafeMutableBytes { $0.initializeMemory(as: UInt8.self, repeating: 0) }
        }
        do {
            let end = now()
            guard end >= start, end - start <= timeoutNanoseconds else { throw ProductError.timeout }
            guard (1...256).contains(principalLimit), (1...1024).contains(passwordLimit) else { throw ProductError.credentialUnavailable }
            for (bytes, limit) in [(owned.principal, principalLimit), (owned.password, passwordLimit)] {
                guard !bytes.isEmpty, bytes.count <= limit, !bytes.contains(0), String(bytes: bytes, encoding: .utf8) != nil else { throw ProductError.credentialUnavailable }
            }
            try Task.checkCancellation()
            try scope.check(request)
            try scope.borrow(owned.principal, owned.password, request: request, consume: consume)
        } catch {
            scope.retire(request: request)
            throw error
        }
        // This overwrite is best effort, not a guaranteed Swift/OS zeroization.
    }
}
