import Foundation

enum WireEncoder {
    static func encode(_ value: WireValue) throws -> Data {
        let workspace = try PayloadBudget.reserve(.workspace, 65_536)
        defer { workspace.release() }
        var size = 0, nodes = 0
        func count(_ n: Int) throws {
            guard n >= 0, n <= 6_000_000, size <= 6_000_000 - n else { throw ProductError.budgetExceeded }
            size += n
        }
        func measure(_ value: WireValue, depth: Int) throws {
            nodes += 1
            guard depth < 8, nodes <= 128 else { throw ProductError.invalidWire }
            switch value.plain {
            case .object(let o):
                guard o.count <= 20 else { throw ProductError.invalidWire }
                try count(2 + max(0, o.count - 1))
                for (k, v) in o {
                    guard k.utf16.count <= 64, k.utf8.count <= 64 else { throw ProductError.invalidWire }
                    try measure(.string(k), depth: depth + 1); try count(1); try measure(v, depth: depth + 1)
                }
            case .string(let s):
                guard s.utf16.count <= 4096, s.utf8.count <= 4096 else { throw ProductError.invalidWire }
                try count(2)
                for b in s.utf8 { try count(b < 32 ? 6 : ([34, 92].contains(b) ? 2 : 1)) }
            case .number(let n):
                guard n.utf16.count <= 20, let u = UInt64(n), String(u) == n else { throw ProductError.invalidWire }
                try count(n.utf8.count)
            case .bool(let b): try count(b ? 4 : 5)
            case .base64(let s): try count(s.range.count)
            case .pixels(let f): try count(2 + (f.storage.count + 2) / 3 * 4)
            case .binding(let b):
                nodes += 8
                guard nodes <= 128, depth + 1 < 8 else { throw ProductError.invalidWire }
                try count("{\"generation\":".utf8.count + decimalCount(b.generation) +
                          ",\"instanceID\":\"".utf8.count + 36 + "\",\"targetID\":\"".utf8.count + 36 +
                          "\",\"targetRevision\":".utf8.count + decimalCount(b.targetRevision) + 1)
            case .retained: preconditionFailure("plain value")
            }
        }
        try measure(value, depth: 0)
        let contentSize = size
        size = max(16, size) // avoid Foundation's unowned inline-Data representation
        let storage = try PayloadBytes(count: size, partition: .json) { bytes in
            var i = 0
            func byte(_ b: UInt8) { precondition(i < bytes.count); bytes[i] = b; i += 1 }
            func text(_ s: String) { for b in s.utf8 { byte(b) } }
            func decimal(_ n: UInt64) {
                withUnsafeTemporaryAllocation(of: UInt8.self, capacity: 20) { digits in
                    var value = n, count = 0
                    repeat { digits[count] = UInt8(value % 10) + 48; count += 1; value /= 10 } while value != 0
                    for index in (0..<count).reversed() { byte(digits[index]) }
                }
            }
            func uuid(_ value: UUID) {
                var raw = value.uuid
                withUnsafeBytes(of: &raw) { source in
                    for index in 0..<16 {
                        if index == 4 || index == 6 || index == 8 || index == 10 { byte(45) }
                        let a = source[index] >> 4, b = source[index] & 15
                        byte(a < 10 ? a + 48 : a + 55); byte(b < 10 ? b + 48 : b + 55)
                    }
                }
            }
            func write(_ value: WireValue) throws {
                switch value.plain {
                case .object(let o):
                    byte(123)
                    for (index, key) in o.keys.sorted().enumerated() {
                        if index > 0 { byte(44) }
                        try write(.string(key)); byte(58); try write(o[key]!)
                    }
                    byte(125)
                case .string(let s):
                    byte(34)
                    for b in s.utf8 {
                        if b < 32 {
                            text("\\u00"); byte(hex(b >> 4)); byte(hex(b & 15))
                        } else {
                            if b == 34 || b == 92 { byte(92) }
                            byte(b)
                        }
                    }
                    byte(34)
                case .number(let n): text(n)
                case .bool(let b): text(b ? "true" : "false")
                case .base64(let source):
                    source.data.withUnsafeBytes { raw in for b in raw[source.range] { byte(b) } }
                case .pixels(let frame):
                    byte(34)
                    frame.storage.withUnsafeBytes { raw in
                        var j = 0
                        while j < raw.count {
                            let a = raw[j], hasB = j + 1 < raw.count, hasC = j + 2 < raw.count
                            let b = hasB ? raw[j + 1] : 0, c = hasC ? raw[j + 2] : 0
                            byte(alphabet(a >> 2)); byte(alphabet(((a & 3) << 4) | (b >> 4)))
                            byte(hasB ? alphabet(((b & 15) << 2) | (c >> 6)) : 61)
                            byte(hasC ? alphabet(c & 63) : 61); j += 3
                        }
                    }
                    byte(34)
                case .binding(let b):
                    text("{\"generation\":"); decimal(b.generation)
                    text(",\"instanceID\":\""); uuid(b.instanceID)
                    text("\",\"targetID\":\""); uuid(b.targetID)
                    text("\",\"targetRevision\":"); decimal(b.targetRevision); byte(125)
                case .retained: preconditionFailure("plain value")
                }
            }
            try write(value); precondition(i == contentSize)
            while i < size { byte(32) }
        }
        return try storage.readOnlyData()
    }
    private static func hex(_ b: UInt8) -> UInt8 { b < 10 ? b + 48 : b + 87 }
    private static func decimalCount(_ n: UInt64) -> Int {
        var value = n, count = 1
        while value >= 10 { value /= 10; count += 1 }
        return count
    }
    private static func alphabet(_ b: UInt8) -> UInt8 {
        switch b { case 0..<26: return 65 + b; case 26..<52: return 97 + b - 26; case 52..<62: return 48 + b - 52; case 62: return 43; default: return 47 }
    }
}

enum Base64Pixels {
    static func characters(_ value: WireValue, _ body: (UInt8) throws -> Void) throws {
        switch value.plain {
        case .string(let s): for b in s.utf8 { try body(b) }
        case .base64(let source): try source.characters(body)
        default: throw ProductError.invalidFrame
        }
    }
    static func digit(_ b: UInt8) throws -> UInt8 {
        switch b {
        case 65...90: return b - 65
        case 97...122: return b - 97 + 26
        case 48...57: return b - 48 + 52
        case 43: return 62
        case 47: return 63
        case 61: return 64
        default: throw ProductError.invalidFrame
        }
    }
    static func validate(_ value: WireValue, bytes expected: Int) throws {
        var count = 0, position = 0, a: UInt8 = 0, b: UInt8 = 0, c: UInt8 = 0, ended = false
        var decoded = 0
        try characters(value) { character in
            guard !ended, count < 4_194_304 else { throw ProductError.invalidFrame }
            let n = try digit(character); count += 1
            switch position {
            case 0: guard n < 64 else { throw ProductError.invalidFrame }; a = n
            case 1: guard n < 64 else { throw ProductError.invalidFrame }; b = n
            case 2: c = n
            default:
                if c == 64 {
                    guard n == 64, b & 15 == 0 else { throw ProductError.invalidFrame }
                    decoded += 1; ended = true
                } else if n == 64 {
                    guard c & 3 == 0 else { throw ProductError.invalidFrame }
                    decoded += 2; ended = true
                } else { decoded += 3 }
            }
            _ = a; position = (position + 1) % 4
        }
        guard position == 0, decoded == expected, count == (expected + 2) / 3 * 4 else { throw ProductError.invalidFrame }
    }
    static func decode(_ value: WireValue, width: Int, height: Int) throws -> OwnedFrame {
        try validate(value, bytes: width * height * 4)
        return try OwnedFrame.generate(width: width, height: height) { output in
            var bits: UInt32 = 0, available = 0, index = 0
            try characters(value) { b in
                if b == 61 { return }
                bits = (bits << 6) | UInt32(try digit(b)); available += 6
                if available >= 8 {
                    available -= 8
                    guard index < output.count else { throw ProductError.invalidFrame }
                    output[index] = UInt8(truncatingIfNeeded: bits >> available); index += 1
                }
            }
            guard index == output.count else { throw ProductError.invalidFrame }
        }
    }
}
