// Original synthetic wire format and policy model. NOT RFB/Apple crypto or an
// upstream translation. Knowledge provenance is in docs/proof-provenance.json.
public struct Observation: Codable, Equatable {
    public let outcome: String
    public let allocatedOutput: Bool
    public let rendered: Bool
    public let trusted: Bool

    public init(_ outcome: String, allocatedOutput: Bool = false,
                rendered: Bool = false, trusted: Bool = false) {
        self.outcome = outcome
        self.allocatedOutput = allocatedOutput
        self.rendered = rendered
        self.trusted = trusted
    }
}

public enum BoundedModel {
    public static let maximumInput = 4096
    public static let maximumDimension: UInt32 = 16
    public static let maximumOutput: UInt32 = 512

    // Header: 'PM', version 1, encoding 0, BE u32 width/height/payload length.
    // Payload: BE u16 row count, then BE u16 byte count + RGBA bytes per row.
    // All row metadata and all output bounds are checked BEFORE output allocation.
    public static func frame(_ bytes: [UInt8]) -> Observation {
        guard bytes.count <= maximumInput else { return Observation("refuse:input-limit") }
        guard bytes.count >= 16 else { return Observation("refuse:truncated-header") }
        guard bytes[0] == 80, bytes[1] == 77, bytes[2] == 1 else {
            return Observation("refuse:header")
        }
        guard bytes[3] == 0 else { return Observation("refuse:unsolicited-encoding") }
        func u32(_ at: Int) -> UInt32 {
            bytes[at..<at + 4].reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        }
        func u16(_ at: Int) -> Int { Int(bytes[at]) * 256 + Int(bytes[at + 1]) }
        let width = u32(4), height = u32(8), length = u32(12)
        guard width > 0, height > 0 else { return Observation("refuse:zero-dimension") }
        let (pixels, pixelOverflow) = width.multipliedReportingOverflow(by: height)
        let (outputSize, byteOverflow) = pixels.multipliedReportingOverflow(by: 4)
        guard !pixelOverflow, !byteOverflow else { return Observation("refuse:overflow") }
        guard width <= maximumDimension, height <= maximumDimension else {
            return Observation("refuse:dimension-limit")
        }
        guard outputSize <= maximumOutput else { return Observation("refuse:output-limit") }
        guard length <= UInt32(maximumInput - 16) else { return Observation("refuse:length-limit") }
        guard Int(length) == bytes.count - 16 else { return Observation("refuse:payload-length") }
        guard bytes.count >= 18 else { return Observation("refuse:truncated-rows") }
        let rows = u16(16)
        guard rows == Int(height) else { return Observation("refuse:row-count") }
        var cursor = 18
        for _ in 0..<rows {
            guard cursor + 2 <= bytes.count else { return Observation("refuse:truncated-row-header") }
            let count = u16(cursor)
            cursor += 2
            guard count == Int(width) * 4 else { return Observation("refuse:row-output") }
            guard count <= bytes.count - cursor else { return Observation("refuse:truncated-row") }
            cursor += count
        }
        guard cursor == bytes.count else { return Observation("refuse:trailing-output") }
        var decoded = [UInt8]()
        decoded.reserveCapacity(Int(outputSize))
        cursor = 18
        for _ in 0..<rows {
            let count = u16(cursor)
            cursor += 2
            decoded.append(contentsOf: bytes[cursor..<cursor + count])
            cursor += count
        }
        // No renderer exists. This merely checks a synthetic output buffer.
        guard decoded.count == Int(outputSize) else { return Observation("refuse:decoded-size") }
        return Observation("accept:synthetic-pixels", allocatedOutput: true)
    }

    // These are symbolic gate outcomes, never credentials, SRP/RSA or native trust.
    public static func policy(endpoint: String, auth: String, proof: String,
                              downgrade: Bool, fallback: String) -> Observation {
        guard endpoint == "model-valid" else { return Observation("refuse:server") }
        guard !downgrade else { return Observation("refuse:downgrade") }
        guard fallback == "none" else { return Observation("refuse:fallback") }
        guard auth == "model-valid" else { return Observation("refuse:auth") }
        guard proof == "model-valid" else { return Observation("refuse:server-proof") }
        return Observation("accept:symbolic-gates")
    }
}
