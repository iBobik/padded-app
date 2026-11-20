import Foundation

public enum PayloadPartition: String, CaseIterable, Sendable {
    case ingress, json, frames, workspace
    public var limit: Int {
        switch self {
        case .ingress, .workspace: return 16 * 1024 * 1024
        case .json, .frames: return 32 * 1024 * 1024
        }
    }
}
public struct PayloadSnapshot: Sendable {
    public let live: [PayloadPartition: Int], peak: [PayloadPartition: Int]
    public let rawLive: [PayloadPartition: Int]
    public let allocations: UInt64, refused: UInt64, zeroCopyExports: UInt64
    public let liveBuffers: Int
}
public enum PayloadBudget {
    private static let lock = NSLock()
    private static var live: [PayloadPartition: Int] = [:], peak: [PayloadPartition: Int] = [:]
    private static var allocations: UInt64 = 0, refused: UInt64 = 0, zeroCopyExports: UInt64 = 0
    private static var buffers = 0
    private static var rawLive: [PayloadPartition: Int] = [:]
    static func reserve(_ partition: PayloadPartition, _ bytes: Int) throws -> PayloadCredit {
        lock.lock(); defer { lock.unlock() }
        let used = live[partition, default: 0]
        guard bytes >= 0, bytes <= partition.limit, used <= partition.limit - bytes else {
            refused += 1; throw ProductError.budgetExceeded
        }
        live[partition] = used + bytes; peak[partition] = max(peak[partition, default: 0], used + bytes)
        return PayloadCredit(partition, bytes)
    }
    fileprivate static func release(_ partition: PayloadPartition, _ bytes: Int) {
        lock.lock(); live[partition, default: 0] -= bytes
        precondition(live[partition, default: 0] >= 0); lock.unlock()
    }
    fileprivate static func allocated(_ partition: PayloadPartition, _ bytes: Int) {
        lock.lock(); allocations += 1; buffers += 1; rawLive[partition, default: 0] += bytes; lock.unlock()
    }
    fileprivate static func freed(_ partition: PayloadPartition, _ bytes: Int) {
        lock.lock(); buffers -= 1; rawLive[partition, default: 0] -= bytes; lock.unlock()
    }
    fileprivate static func exported() { lock.lock(); zeroCopyExports += 1; lock.unlock() }
    public static var snapshot: PayloadSnapshot {
        lock.lock(); defer { lock.unlock() }
        let current = Dictionary(uniqueKeysWithValues: PayloadPartition.allCases.map { ($0, live[$0, default: 0]) })
        let raw = Dictionary(uniqueKeysWithValues: PayloadPartition.allCases.map { ($0, rawLive[$0, default: 0]) })
        return PayloadSnapshot(live: current, peak: peak, rawLive: raw, allocations: allocations, refused: refused,
                               zeroCopyExports: zeroCopyExports, liveBuffers: buffers)
    }
}
final class PayloadCredit: @unchecked Sendable {
    private let partition: PayloadPartition, bytes: Int
    private let lock = NSLock()
    private var held = true
    fileprivate init(_ partition: PayloadPartition, _ bytes: Int) { self.partition = partition; self.bytes = bytes }
    func release() {
        lock.lock(); let release = held; held = false; lock.unlock()
        if release { PayloadBudget.release(partition, bytes) }
    }
    deinit { release() }
}

// The reservation is made before allocation and is a property of the actual
// storage object. Data/provider aliases retain this object; no frame-counter
// decrements on cancellation can release its capacity prematurely.
final class PayloadBytes: @unchecked Sendable {
    public let count: Int, capacity: Int
    let pointer: UnsafeMutableRawPointer
    private let credit: PayloadCredit
    private let partition: PayloadPartition
    public init(count: Int, partition: PayloadPartition,
                initialize: (UnsafeMutableRawBufferPointer) throws -> Void) throws {
        guard count >= 0, count <= partition.limit else { throw ProductError.budgetExceeded }
        if partition == .ingress && count > 4 * 1024 * 1024 { throw ProductError.budgetExceeded }
        self.count = count; capacity = max(64, count)
        self.partition = partition
        credit = try PayloadBudget.reserve(partition, capacity)
        pointer = .allocate(byteCount: capacity, alignment: 64)
        PayloadBudget.allocated(partition, capacity)
        pointer.initializeMemory(as: UInt8.self, repeating: 0, count: capacity)
        try initialize(UnsafeMutableRawBufferPointer(start: pointer, count: count))
    }
    deinit {
        pointer.deallocate(); PayloadBudget.freed(partition, capacity)
        credit.release()
    }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R {
        try body(UnsafeRawBufferPointer(start: pointer, count: count))
    }
    public func readOnlyData() throws -> Data {
        guard count >= 16 else { throw ProductError.budgetExceeded }
        // Pre-credit even an unexpected Foundation copy. Publish only if this
        // installed runtime actually adopts our large buffer without copying.
        let conversion = try PayloadBudget.reserve(.workspace, max(64, count))
        defer { conversion.release() }
        let owner = self
        let result = Data(bytesNoCopy: pointer, count: count, deallocator: .custom { _, _ in
            withExtendedLifetime(owner) {}
        })
        if count > 14 {
            guard result.withUnsafeBytes({ $0.baseAddress == UnsafeRawPointer(pointer) }) else {
                throw ProductError.budgetExceeded
            }
            PayloadBudget.exported()
        }
        return result
    }
}

// Parsed native metadata is capped by the lexical NativeWireShape scan and
// parser limits. Long-lived owned handoffs retain this representation credit;
// deliberately detached native copies by external Swift callers are not owned.
// Large base64 is never converted to a native String by the parser.
public final class OwnedWireValue: @unchecked Sendable {
    var value: WireValue
    let credit: PayloadCredit
    init(_ value: WireValue, credit: PayloadCredit) { self.value = value; self.credit = credit }
    deinit { value = .bool(false) } // drop native values before credit destruction
}
// Long-lived native metadata handoffs retain the parsed representation credit.
// No native String/NSString is exported by this handle.
public final class OwnedText: @unchecked Sendable {
    private let value: String
    private let ownership: WireValue
    init(_ ownership: WireValue) throws {
        value = try ownership.string(); self.ownership = ownership
    }
    public func equals(_ other: OwnedText) -> Bool { value == other.value }
    public func equals(_ literal: String) -> Bool { value == literal }
    public var utf8Count: Int { value.utf8.count }
}
public final class OwnedBase64: @unchecked Sendable {
    let data: Data, range: Range<Int>
    init(data: Data, range: Range<Int>) { self.data = data; self.range = range }
    // The span includes quotes. Decode JSON ASCII escapes without a whole
    // String, UTF16 representation, Array or Foundation base64 conversion.
    func characters(_ body: (UInt8) throws -> Void) throws {
        try data.withUnsafeBytes { bytes in
            let p = bytes.bindMemory(to: UInt8.self)
            var i = range.lowerBound
            guard range.count >= 2, p[i] == 34, p[range.upperBound - 1] == 34 else { throw ProductError.invalidFrame }
            i += 1
            while i < range.upperBound - 1 {
                var b = p[i]; i += 1
                guard b >= 32, b < 128, b != 34 else { throw ProductError.invalidWire }
                if b == 92 {
                    guard i < range.upperBound - 1 else { throw ProductError.invalidFrame }
                    b = p[i]; i += 1
                    if b == 117 {
                        guard i + 4 <= range.upperBound - 1 else { throw ProductError.invalidFrame }
                        var n: UInt16 = 0
                        for _ in 0..<4 {
                            let v = p[i]; i += 1
                            let digit: UInt8
                            switch v { case 48...57: digit = v - 48; case 65...70: digit = v - 55; case 97...102: digit = v - 87; default: throw ProductError.invalidFrame }
                            n = n * 16 + UInt16(digit)
                        }
                        guard n < 128 else { throw ProductError.invalidFrame }; b = UInt8(n)
                    } else if b != 47 && b != 92 && b != 34 { throw ProductError.invalidFrame }
                }
                try body(b)
            }
        }
    }
}
