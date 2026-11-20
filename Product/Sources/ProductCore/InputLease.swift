import Foundation

// Local authority only: this class performs no IO and confers no peer/surface
// proof. Each transport owns one; a replacement transport never inherits it.
public final class InputLease: @unchecked Sendable {
    public struct Ticket: Sendable {
        fileprivate let binding: Binding
        fileprivate let epoch: UInt64
    }
    private let lock = NSLock()
    private var binding: Binding?
    private var epoch: UInt64 = 0
    private var enabled = false
    public init() {}
    public func set(binding data: Data, epoch next: UInt64, enabled: Bool) {
        let b = try? Binding(WireValue.parse(data))
        lock.lock(); defer { lock.unlock() }
        // Malformed/rollback calls fail closed, never restore a stale lease.
        guard let b, next > 0, next > epoch else { self.enabled = false; return }
        binding = b; epoch = next; self.enabled = enabled
    }
    public func capture(_ b: Binding) throws -> Ticket {
        lock.lock(); defer { lock.unlock() }
        guard binding == b, enabled, epoch > 0 else { throw ProductError.staleAuthority }
        return Ticket(binding: b, epoch: epoch)
    }
    public func check(_ ticket: Ticket) throws {
        lock.lock(); defer { lock.unlock() }
        guard enabled, binding == ticket.binding, epoch == ticket.epoch else { throw ProductError.staleAuthority }
    }
    public func revoke() {
        lock.lock(); enabled = false; lock.unlock()
    }
}
