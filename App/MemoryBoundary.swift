import Foundation
import DomainCore

// Exhaustive symbolic requests. There is deliberately no command/path/executable
// payload and no host implementation. Refusal counters are not a syscall audit.
enum ForbiddenEffect: String, CaseIterable {
    case account, credential, service, helper, permission, eventCapture, vm, endpoint, clipboard, realKey
}
@MainActor final class MemoryBoundary: SessionClient {
    let memory = InMemorySessionClient()
    private(set) var attempted: [String: Int] = [:]
    private(set) var executedForbidden = 0
    private(set) var operations = ["start": 0, "verify": 0, "stop": 0, "releaseDemoModifier": 0]
    func refuse(_ effect: ForbiddenEffect) -> Bool {
        attempted[effect.rawValue, default: 0] += 1
        return false
    }
    func start(_ a: SyntheticAuthority) { operations["start"]! += 1; memory.start(a) }
    func verify(_ g: SyntheticGate, authority a: SyntheticAuthority) -> Bool {
        operations["verify"]! += 1; return memory.verify(g, authority: a)
    }
    func stop() { operations["stop"]! += 1; memory.stop() }
    func releaseDemoModifier(origin: SyntheticAuthority) -> Bool {
        operations["releaseDemoModifier"]! += 1; return memory.releaseDemoModifier(origin: origin)
    }
}
