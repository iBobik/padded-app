import Foundation

public enum RFBEvent {
    case send(Data)
    case ready(width: Int, height: Int)
    case frame(width: Int, height: Int, stride: Int, bgra: Data)
}

/// No server-controlled strings or bytes are carried by errors.
public enum RFBError: Error, Equatable {
    case closed, version, security, authentication, pixelFormat, bounds
    case encoding, message, unsolicited, timeout, clock, truncated
}

public enum RFBLimits {
    public static let dimension = 4096
    public static let pixels = 4_194_304
    public static let framebufferBytes = 16_777_216
    public static let rectangles = 1024
    public static let stringBytes = 4096
    public static let bufferedBytes = 16_842_752
    public static let updateBytes = 16_842_752
    public static let outstandingRequests = 1
    public static let frameQueue = 2
}

private let pixelFormat: [UInt8] = [32, 24, 0, 1, 0, 255, 0, 255, 0, 255, 16, 8, 0, 0, 0, 0]

private func be16(_ value: UInt16) -> [UInt8] {
    [UInt8(value >> 8), UInt8(value & 255)]
}

public enum RestrictedRFBEncoder {
    public static func key(keysym: UInt32, down: Bool) throws -> Data {
        Data([4, down ? 1 : 0, 0, 0, UInt8(keysym >> 24),
              UInt8((keysym >> 16) & 255), UInt8((keysym >> 8) & 255), UInt8(keysym & 255)])
    }

    public static func pointer(x: UInt16, y: UInt16, buttons: UInt8) throws -> Data {
        guard x < RFBLimits.dimension, y < RFBLimits.dimension else { throw RFBError.bounds }
        return Data([5, buttons] + be16(x) + be16(y))
    }

    public static func update(width: UInt16, height: UInt16, incremental: Bool) throws -> Data {
        _ = try checkedFrame(Int(width), Int(height))
        return Data([3, incremental ? 1 : 0, 0, 0, 0, 0] + be16(width) + be16(height))
    }
}

private func checkedFrame(_ width: Int, _ height: Int) throws -> Int {
    guard width > 0, height > 0, width <= RFBLimits.dimension,
          height <= RFBLimits.dimension else { throw RFBError.bounds }
    let (pixels, overflow) = width.multipliedReportingOverflow(by: height)
    let (bytes, byteOverflow) = pixels.multipliedReportingOverflow(by: 4)
    guard !overflow, !byteOverflow, pixels <= RFBLimits.pixels,
          bytes <= RFBLimits.framebufferBytes else { throw RFBError.bounds } // MUTATION_BOUNDS
    return bytes
}

/// PRECONDITION: caller has independently verified the current approved
/// authenticated encrypted stream and destination. This is not authentication.
/// Caller owns connection/generation binding, serialization and event lifetimes.
public struct RestrictedRFBDecoder {
    private enum Phase {
        case version, securityCount, securityTypes(Int), result
        case reasonLength, reason(Int), serverInit, name(Int)
        case messages, rectangles(Int), raw(x: Int, y: Int, width: Int, height: Int, bytes: Int, left: Int)
        case closed
    }
    private var phase: Phase = .version
    private var input = Data()
    private var cursor = 0
    private var framebuffer = Data()
    private var width = 0
    private var height = 0
    private var outstanding = false
    private var updateBytes = 0
    private var started: UInt64?
    private var progress: UInt64?
    private var lastNow: UInt64?
    private var active = true

    public init() {}

    public mutating func reset() { self = Self() }

    private mutating func close() {
        phase = .closed
        input = Data()
        framebuffer = Data()
        cursor = 0
        outstanding = false
    }

    public mutating func finish() throws {
        // EOF is never a complete connection: even at a message boundary the
        // transport is gone. This also makes every truncated prefix fail closed.
        if case .closed = phase { throw RFBError.closed }
        close()
        throw RFBError.truncated
    }

    private var available: Int { input.count - cursor }
    private func byte(_ offset: Int) -> UInt8 { input[cursor + offset] }
    private func u16(_ offset: Int) -> Int { Int(byte(offset)) << 8 | Int(byte(offset + 1)) }
    private func u32(_ offset: Int) -> UInt32 {
        UInt32(byte(offset)) << 24 | UInt32(byte(offset + 1)) << 16 |
        UInt32(byte(offset + 2)) << 8 | UInt32(byte(offset + 3))
    }
    private mutating func take(_ count: Int) { cursor += count }

    /// Stage only the current field. In particular, a coalesced unsupported
    /// message/encoding cannot cause its body to be copied into our buffer.
    private var requiredBytes: Int {
        switch phase {
        case .version: return 12
        case .securityCount: return 1
        case .securityTypes(let count), .reason(let count), .name(let count): return count
        case .result, .reasonLength: return 4
        case .serverInit: return 24
        case .messages: return available > 0 && byte(0) == 0 ? 4 : 1
        case .rectangles: return 12
        case .raw(_, _, _, _, let count, _): return count
        case .closed: return 0
        }
    }

    private mutating func request(incremental: Bool, events: inout [RFBEvent]) throws {
        guard !outstanding else { throw RFBError.unsolicited }
        events.append(.send(try RestrictedRFBEncoder.update(
            width: UInt16(width), height: UInt16(height), incremental: incremental)))
        outstanding = true
    }

    private mutating func deliver(events: inout [RFBEvent]) throws {
        guard events.filter({ if case .frame = $0 { return true }; return false }).count < RFBLimits.frameQueue
        else { throw RFBError.bounds }
        events.append(.frame(width: width, height: height, stride: width * 4, bgra: framebuffer))
        outstanding = false
        active = false
        phase = .messages
    }

    public mutating func consume(_ bytes: Data, nowNanoseconds now: UInt64) throws -> [RFBEvent] {
        do {
            if case .closed = phase { throw RFBError.closed }
            if let lastNow, now < lastNow { throw RFBError.clock }
            lastNow = now
            if started == nil { started = now; progress = now }
            let handshaking: Bool
            switch phase {
            case .messages, .rectangles, .raw: handshaking = false
            default: handshaking = true
            }
            if handshaking, now - started! >= 30_000_000_000 { throw RFBError.timeout }
            if active, now - progress! >= 10_000_000_000 { throw RFBError.timeout }
            guard bytes.count <= RFBLimits.bufferedBytes - available else { throw RFBError.bounds }
            var events: [RFBEvent] = []
            // A new call is demand for the next frame, after the previous
            // returned events were handled. Never prefetch a second response.
            if case .messages = phase, !outstanding {
                try request(incremental: true, events: &events)
                active = true
                progress = now
            }
            var incoming = bytes.startIndex
            while true {
                if try step(events: &events) { progress = now; continue }
                guard incoming < bytes.endIndex else { break }
                let count = min(requiredBytes - available, bytes.endIndex - incoming)
                // step's partial-read contract always asks for more bytes;
                // a zero-progress loop is a terminal implementation error.
                guard count > 0 else { throw RFBError.message }
                if cursor > 0 { input = Data(input[cursor...]); cursor = 0 }
                input.append(contentsOf: bytes[incoming..<incoming + count])
                incoming += count
                progress = now
            }
            if cursor > 0 { input = Data(input[cursor...]); cursor = 0 }
            return events
        } catch {
            close()
            throw error
        }
    }

    private mutating func step(events: inout [RFBEvent]) throws -> Bool {
        switch phase {
        case .version:
            guard available >= 12 else { return false }
            guard Array(input[cursor..<cursor + 12]) == Array("RFB 003.008\n".utf8) else { throw RFBError.version }
            take(12); events.append(.send(Data("RFB 003.008\n".utf8))); phase = .securityCount
        case .securityCount:
            guard available >= 1 else { return false }
            let count = Int(byte(0)); take(1)
            phase = count == 0 ? .reasonLength : .securityTypes(count)
        case .securityTypes(let count):
            guard available >= count else { return false }
            guard input[cursor..<cursor + count].contains(1) else { throw RFBError.security }
            take(count); events.append(.send(Data([1]))); phase = .result
        case .result:
            guard available >= 4 else { return false }
            let result = u32(0); take(4)
            if result == 0 { events.append(.send(Data([1]))); phase = .serverInit }
            else if result == 1 { phase = .reasonLength }
            else { throw RFBError.authentication }
        case .reasonLength:
            guard available >= 4 else { return false }
            let count = u32(0)
            guard count <= RFBLimits.stringBytes else { throw RFBError.bounds }
            take(4); phase = .reason(Int(count))
        case .reason(let count):
            guard available >= count else { return false }
            // Never decode, retain, echo or log an untrusted failure reason.
            throw RFBError.authentication
        case .serverInit:
            guard available >= 24 else { return false }
            let w = u16(0), h = u16(2)
            _ = try checkedFrame(w, h)
            guard Array(input[cursor + 4..<cursor + 20]) == pixelFormat else { throw RFBError.pixelFormat }
            let count = u32(20)
            guard count <= RFBLimits.stringBytes else { throw RFBError.bounds }
            width = w; height = h; take(24); phase = .name(Int(count))
        case .name(let count):
            guard available >= count else { return false }
            guard String(data: Data(input[cursor..<cursor + count]), encoding: .utf8) != nil else { throw RFBError.message }
            take(count)
            framebuffer = Data(repeating: 0, count: try checkedFrame(width, height))
            for i in stride(from: 3, to: framebuffer.count, by: 4) { framebuffer[i] = 255 }
            events.append(.send(Data([0, 0, 0, 0] + pixelFormat)))
            events.append(.send(Data([2, 0, 0, 1, 0, 0, 0, 0])))
            events.append(.ready(width: width, height: height))
            phase = .messages
            try request(incremental: false, events: &events)
        case .messages:
            guard available >= 1 else { return false }
            switch byte(0) {
            case 2: take(1) // Bell has no body.
            case 0:
                guard outstanding else { throw RFBError.unsolicited }
                guard available >= 4 else { return false }
                guard byte(1) == 0 else { throw RFBError.message }
                let count = u16(2)
                guard count <= RFBLimits.rectangles else { throw RFBError.bounds }
                take(4); updateBytes = 4
                if count == 0 { try deliver(events: &events) } else { phase = .rectangles(count) }
            default:
                // Includes ServerCutText, colour maps, resize and every extension.
                // Refuse on type byte, before reading/copying any declared body.
                throw RFBError.message
            }
        case .rectangles(let left):
            guard available >= 12 else { return false }
            let x = u16(0), y = u16(2), w = u16(4), h = u16(6)
            let encoding = u32(8)
            guard encoding == 0 else { throw RFBError.encoding } // MUTATION_ENCODING
            let count = try checkedFrame(w, h)
            guard x <= width, y <= height, w <= width - x, h <= height - y else { throw RFBError.bounds }
            guard count <= RFBLimits.updateBytes - updateBytes - 12 else { throw RFBError.bounds }
            updateBytes += 12 + count
            take(12); phase = .raw(x: x, y: y, width: w, height: h, bytes: count, left: left)
        case .raw(let x, let y, let w, let h, let count, let left):
            guard available >= count else { return false }
            // Data's value semantics detach on mutation if an earlier delivered
            // frame is retained. No second temporary full-frame allocation.
            for row in 0..<h {
                for column in 0..<w {
                    let src = cursor + (row * w + column) * 4
                    let dst = ((y + row) * width + x + column) * 4
                    framebuffer[dst] = input[src] // MUTATION_PIXEL
                    framebuffer[dst + 1] = input[src + 1]
                    framebuffer[dst + 2] = input[src + 2]
                    framebuffer[dst + 3] = 255
                }
            }
            take(count)
            if left == 1 { try deliver(events: &events) } else { phase = .rectangles(left - 1) }
        case .closed: throw RFBError.closed
        }
        return true
    }
}
