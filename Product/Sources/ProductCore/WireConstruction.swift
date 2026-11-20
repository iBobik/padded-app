import Foundation

// Payload representation admission, not malloc/RSS accounting. Four byte lanes
// cover native UTF8, a UTF16 conversion (two bytes/unit), and one UTF8 workspace.
// Collections include both old/new storage during rehash and validation sets.
// Runtime object headers, allocator bookkeeping and framework internals are
// measured as process/platform overhead, not asserted to fit this byte budget.
struct NativeWireShape {
    var tokens = 0, objects = 0, textBytes = 0
    var reservation: Int {
        let slot = MemoryLayout<String>.stride + MemoryLayout<WireValue>.stride
        return textBytes * 4 + objects * 64 * slot * 2 +
               tokens * (MemoryLayout<WireValue>.stride * 4 + MemoryLayout<String>.stride * 2)
    }
    static let construction = NativeWireShape(tokens: 64, objects: 4, textBytes: 8192)
    // Allocation-free lexical upper bound. Keys are deliberately included as
    // tokens. Oversized strings are capped at the parser's native string limit:
    // they either remain raw base64 spans or refuse before String construction.
    static func scan(_ bytes: UnsafeRawBufferPointer) throws -> NativeWireShape {
        var shape = NativeWireShape(), i = 0
        while i < bytes.count {
            let b = bytes[i]
            if b == 34 {
                let start = i; i += 1
                var escaped = false, closed = false
                while i < bytes.count {
                    let c = bytes[i]; i += 1
                    if c < 32 { throw ProductError.invalidWire }
                    if c == 34 && !escaped { closed = true; break }
                    escaped = c == 92 && !escaped
                }
                guard closed else { throw ProductError.invalidWire }
                shape.tokens += 1; shape.textBytes += min(4096, i - start - 2)
            } else if b == 123 {
                shape.objects += 1; shape.tokens += 1; i += 1
            } else if b == 125 || b == 58 || b == 44 || b == 32 || b == 9 || b == 10 || b == 13 {
                i += 1
            } else {
                let start = i
                while i < bytes.count && ![123, 125, 58, 44, 34, 32, 9, 10, 13].contains(bytes[i]) { i += 1 }
                shape.tokens += 1; shape.textBytes += min(20, i - start)
            }
            guard shape.tokens <= 256, shape.objects <= 128 else { throw ProductError.invalidWire }
        }
        return shape
    }
}

public enum WireConstruction {
    private static let lock = NSLock()
    private static var entries: UInt64 = 0
    public static var admittedBodies: UInt64 { lock.lock(); defer { lock.unlock() }; return entries }
    private static func scoped<R>(_ body: () throws -> R) throws -> R {
        let credit = try PayloadBudget.reserve(.json, NativeWireShape.construction.reservation)
        defer { credit.release() }
        lock.lock(); entries += 1; lock.unlock()
        // The closure's native locals and autoreleased conversions are destroyed
        // before this pool returns and before the outer admission is released.
        return try autoreleasepool(invoking: body)
    }
    // Only Data (with its own actual buffer owner) or Void crosses these scopes.
    // This does not constrain deliberately allocating external Swift closures.
    static func data(_ body: () throws -> Data) throws -> Data { try scoped(body) }
    public static func perform(_ body: () throws -> Void) throws { try scoped(body) }
}
