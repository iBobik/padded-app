import Foundation

// Only startup is serialized. Once a desktop is visible it keeps its own
// connection and independent frame/input loop.
@MainActor
final class DisplayStartupQueue {
    private struct Entry {
        let id: ObjectIdentifier
        var waiter: CheckedContinuation<Bool, Never>?
    }
    private var entries: [Entry] = []

    func enqueue(_ client: AnyObject) -> Bool {
        entries.append(Entry(id: ObjectIdentifier(client)))
        return entries.count == 1
    }

    func wait(_ client: AnyObject) async -> Bool {
        guard let index = entries.firstIndex(where: { $0.id == ObjectIdentifier(client) }) else { return false }
        if index == 0 { return true }
        return await withCheckedContinuation { entries[index].waiter = $0 }
    }

    func finish(_ client: AnyObject) {
        guard let index = entries.firstIndex(where: { $0.id == ObjectIdentifier(client) }) else { return }
        entries.remove(at: index).waiter?.resume(returning: false)
        if index == 0, !entries.isEmpty {
            entries[0].waiter?.resume(returning: true)
            entries[0].waiter = nil
        }
    }
}
