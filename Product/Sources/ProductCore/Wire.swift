import Foundation

public protocol ProductSessionTransport: AnyObject, Sendable {
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws
    func submit(input: Data) async throws
    func cancel(binding: Data) async
}
public protocol ProductInputAuthorityTransport: ProductSessionTransport {
    func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool)
}
public protocol ProductC10AttemptTransport: ProductInputAuthorityTransport {
    func invalidateAttempt(binding: Binding)
}
public protocol ProductSurfaceVerifier: Sendable {
    func verify(event: Data, request: Data) throws
}
public struct RefusingSurfaceVerifier: ProductSurfaceVerifier {
    public init() {}
    public func verify(event: Data, request: Data) throws { throw ProductError.surfaceRejected }
}
public protocol ProductCredentialProvider: Sendable {
    func withCredential(request: Data, consume: @escaping @Sendable (UnsafeRawBufferPointer, UnsafeRawBufferPointer) throws -> Void) async throws
}
public enum ProductError: String, Error, Sendable {
    case invalidWire, invalidHost, invalidPort, invalidProfile, unavailableTransport
    case invalidFrame, staleAuthority, unsupportedInput, credentialUnavailable
    case cancelled, timeout, peerRejected, authenticationRejected, transportFailed, unsupportedProfile
    case surfaceRejected, surfaceInvalidated, budgetExceeded
    case listenerTargetRejected, listenerProfileUnverified, listenerBuildUnsupported, listenerEvidenceUnavailable
    case listenerDiagnosticUnavailable, listenerDiagnosticDenied, listenerDiagnosticTimedOut
    case listenerDiagnosticFailed, listenerOutputTruncated, listenerOutputTooLarge, listenerFormatUnsupported
    case listenerWrongJob, listenerMissing, listenerInactive, listenerNotPassive, listenerAmbiguous
    case listenerMappingUnsupported, listenerWrongPort, listenerExpired, listenerContradiction
    case listenerLoginUnavailable

    fileprivate var isWireCode: Bool {
        switch self {
        case .listenerTargetRejected, .listenerProfileUnverified, .listenerBuildUnsupported, .listenerEvidenceUnavailable,
             .listenerDiagnosticUnavailable, .listenerDiagnosticDenied, .listenerDiagnosticTimedOut, .listenerDiagnosticFailed,
             .listenerOutputTruncated, .listenerOutputTooLarge, .listenerFormatUnsupported,
             .listenerWrongJob, .listenerMissing, .listenerInactive, .listenerNotPassive, .listenerAmbiguous,
             .listenerMappingUnsupported, .listenerWrongPort, .listenerExpired, .listenerContradiction, .listenerLoginUnavailable:
            return false // Local refusal only, not a product-wire-v2 error code.
        default: return true
        }
    }
}

// Derived from the preserved T005 parser; duplicate decoded keys, unsigned
// integer lexemes and exact object keys remain mandatory. No JSON defaults.
public enum WireValue: Equatable, Sendable {
    case object([String: WireValue]), string(String), number(String), bool(Bool)
    case retained(OwnedWireValue), base64(OwnedBase64), pixels(OwnedFrame)
    case binding(Binding)
    var plain: WireValue {
        if case .retained(let owner) = self { return owner.value.plain }
        return self
    }
    public static func == (a: WireValue, b: WireValue) -> Bool {
        switch (a.plain, b.plain) {
        case (.object(let x), .object(let y)): return x == y
        case (.string(let x), .string(let y)), (.number(let x), .number(let y)): return x == y
        case (.bool(let x), .bool(let y)): return x == y
        case (.pixels(let x), .pixels(let y)): return x == y
        case (.binding(let x), .binding(let y)): return x == y
        case (.binding(let x), _): return (try? Binding(b)) == x
        case (_, .binding(let y)): return (try? Binding(a)) == y
        case (.base64(let x), .base64(let y)):
            return x.data.withUnsafeBytes { lhs in y.data.withUnsafeBytes { rhs in
                lhs[x.range].elementsEqual(rhs[y.range])
            } }
        default: return false
        }
    }
    public static func parse(_ data: Data) throws -> WireValue {
        guard data.count <= 6_000_000 else { throw ProductError.invalidWire }
        let workspace = try PayloadBudget.reserve(.workspace, data.count + 65_536)
        defer { workspace.release() }
        // Native metadata is bounded independently of the large base64 span.
        // The per-tree credit travels in every parsed child, not a stack defer.
        let shape = try data.withUnsafeBytes { try NativeWireShape.scan($0) }
        let native = try PayloadBudget.reserve(.json, shape.reservation)
        let storage = try PayloadBytes(count: max(16, data.count), partition: .json) { destination in
            for i in destination.indices { destination[i] = 32 }
            data.withUnsafeBytes { source in
                UnsafeMutableRawBufferPointer(rebasing: destination[0..<source.count]).copyMemory(from: source)
            }
        }
        let source = try storage.readOnlyData()
        return try autoreleasepool {
            try source.withUnsafeBytes { bytes in
                var p = Parser(bytes: bytes, source: source, credit: native)
                let result = try p.value(depth: 0)
                p.space()
                guard p.i == p.bytes.count else { throw ProductError.invalidWire }
                return result
            }
        }
    }
    public func object(_ keys: Set<String>) throws -> [String: WireValue] {
        if case .binding = plain { return try Self.parse(data()).object(keys) }
        guard case let .object(v) = plain, v.count == keys.count, v.count <= 20, Set(v.keys) == keys else { throw ProductError.invalidWire }
        return v
    }
    public func string() throws -> String {
        guard case let .string(v) = plain, v.utf16.count <= 4096, v.utf8.count <= 4096 else { throw ProductError.invalidWire }
        return v
    }
    public func uint(_ range: ClosedRange<UInt64> = 1...UInt64.max) throws -> UInt64 {
        guard case let .number(s) = plain, s.utf16.count <= 20, let v = UInt64(s), range.contains(v) else { throw ProductError.invalidWire }
        return v
    }
    public func bool() throws -> Bool {
        guard case let .bool(v) = plain else { throw ProductError.invalidWire }
        return v
    }
    public func data() throws -> Data {
        try WireEncoder.encode(self)
    }
}
private struct Parser {
    let bytes: UnsafeRawBufferPointer
    let source: Data
    let credit: PayloadCredit
    var i = 0
    var nodes = 0
    mutating func space() { while i < bytes.count && [9, 10, 13, 32].contains(bytes[i]) { i += 1 } }
    mutating func take(_ b: UInt8) throws {
        guard i < bytes.count, bytes[i] == b else { throw ProductError.invalidWire }
        i += 1
    }
    mutating func span() throws -> Range<Int> {
        let start = i
        try take(34)
        var escaped = false
        while i < bytes.count {
            let b = bytes[i]; i += 1
            if b < 32 { throw ProductError.invalidWire }
            if b == 34 && !escaped {
                return start..<i
            }
            if b == 92 && !escaped { escaped = true } else { escaped = false }
        }
        throw ProductError.invalidWire
    }
    mutating func string() throws -> String {
        let range = try span()
        guard range.count <= 4098 else { throw ProductError.invalidWire }
        // Bounded metadata only, never a frame: no Foundation JSON tree,
        // autoreleased NSString, whole-message UTF16 or whole-message Array.
        var utf8 = [UInt8]()
        utf8.reserveCapacity(range.count)
        var index = range.lowerBound + 1
        let end = range.upperBound - 1
        func hex() throws -> UInt32 {
            guard index + 4 <= end else { throw ProductError.invalidWire }
            var result: UInt32 = 0
            for _ in 0..<4 {
                let b = bytes[index]; index += 1
                let n: UInt8
                switch b {
                case 48...57: n = b - 48
                case 65...70: n = b - 55
                case 97...102: n = b - 87
                default: throw ProductError.invalidWire
                }
                result = result * 16 + UInt32(n)
            }
            return result
        }
        while index < end {
            let b = bytes[index]; index += 1
            if b != 92 { utf8.append(b); continue }
            guard index < end else { throw ProductError.invalidWire }
            let escape = bytes[index]; index += 1
            switch escape {
            case 34, 47, 92: utf8.append(escape)
            case 98: utf8.append(8)
            case 102: utf8.append(12)
            case 110: utf8.append(10)
            case 114: utf8.append(13)
            case 116: utf8.append(9)
            case 117:
                var scalar = try hex()
                if (0xd800...0xdbff).contains(scalar) {
                    guard index + 2 <= end, bytes[index] == 92, bytes[index + 1] == 117 else { throw ProductError.invalidWire }
                    index += 2
                    let low = try hex()
                    guard (0xdc00...0xdfff).contains(low) else { throw ProductError.invalidWire }
                    scalar = 0x10000 + ((scalar - 0xd800) << 10) + low - 0xdc00
                }
                guard let unicode = UnicodeScalar(scalar) else { throw ProductError.invalidWire }
                utf8.append(contentsOf: String(unicode).utf8)
            default: throw ProductError.invalidWire
            }
        }
        guard let s = String(bytes: utf8, encoding: .utf8) else { throw ProductError.invalidWire }
        return s
    }
    func owned(_ value: WireValue) -> WireValue { .retained(OwnedWireValue(value, credit: credit)) }
    mutating func value(depth: Int, base64: Bool = false) throws -> WireValue {
        nodes += 1
        space()
        guard nodes <= 128, depth < 8, i < bytes.count else { throw ProductError.invalidWire }
        if bytes[i] == 34 {
            if base64 {
                let span = OwnedBase64(data: source, range: try span())
                // Even a generic parse must reject invalid UTF8/JSON escapes.
                // Pixel canonical alphabet/length is checked by SessionEvent.
                try span.characters { _ in }
                return owned(.base64(span))
            }
            return owned(.string(try string()))
        }
        if bytes[i] == 123 {
            i += 1; space()
            var o: [String: WireValue] = [:]
            if i < bytes.count && bytes[i] == 125 { i += 1; return depth == 0 ? .object(o) : owned(.object(o)) }
            while true {
                space()
                let k = try string()
                guard k.utf8.count <= 64, o[k] == nil, o.count < 20 else { throw ProductError.invalidWire }
                space(); try take(58); o[k] = try value(depth: depth + 1, base64: k == "bgraBase64"); space()
                guard i < bytes.count else { throw ProductError.invalidWire }
                if bytes[i] == 125 { i += 1; return depth == 0 ? .object(o) : owned(.object(o)) }
                try take(44)
            }
        }
        for (word, v) in [("true", true), ("false", false)] {
            if bytes[i...].starts(with: word.utf8) { i += word.count; return owned(.bool(v)) }
        }
        let start = i
        while i < bytes.count && (48...57).contains(bytes[i]) { i += 1 }
        guard i > start, i - start <= 20, !(i - start > 1 && bytes[start] == 48) else { throw ProductError.invalidWire }
        return owned(.number(String(decoding: bytes[start..<i], as: UTF8.self)))
    }
}
public struct Binding: Equatable, Hashable, Sendable {
    public let targetID: UUID, targetRevision: UInt64, instanceID: UUID, generation: UInt64
    public init(targetID: UUID, targetRevision: UInt64, instanceID: UUID = UUID(), generation: UInt64) {
        self.targetID = targetID; self.targetRevision = targetRevision; self.instanceID = instanceID; self.generation = generation
    }
    public init(_ value: WireValue) throws {
        if case .binding(let binding) = value.plain {
            guard binding.targetRevision > 0, binding.generation > 0 else { throw ProductError.invalidWire }
            self = binding; return
        }
        let o = try value.object(["targetID", "targetRevision", "instanceID", "generation"])
        guard let t = UUID(uuidString: try o["targetID"]!.string()), let i = UUID(uuidString: try o["instanceID"]!.string()) else { throw ProductError.invalidWire }
        self.init(targetID: t, targetRevision: try o["targetRevision"]!.uint(), instanceID: i, generation: try o["generation"]!.uint())
    }
    public var wire: WireValue {
        .binding(self) // inline value: no String, dictionary or indirect enum box
    }
}
public enum ProductMode: String, Sendable, CaseIterable { case demo, existingServer }
public struct Target: Equatable, Sendable {
    public let id: UUID, revision: UInt64
    public var label: String, mode: ProductMode, host: String, port: String, profileID: String, profileDigest: String
    public var trustReference: String, closureReference: String, approvalReference: String, surfaceReference: String
    public init(id: UUID = UUID(), revision: UInt64 = 1, label: String = "", mode: ProductMode = .demo, host: String = "", port: String = "5900", profileID: String = "", profileDigest: String = "", trustReference: String = "", closureReference: String = "", approvalReference: String = "", surfaceReference: String = "") {
        self.id = id; self.revision = revision; self.label = label; self.mode = mode; self.host = host; self.port = port
        self.profileID = profileID; self.profileDigest = profileDigest; self.trustReference = trustReference
        self.closureReference = closureReference; self.approvalReference = approvalReference; self.surfaceReference = surfaceReference
    }
    public func revised() throws -> Target {
        guard revision < UInt64.max else { throw ProductError.staleAuthority }
        return Target(id: id, revision: revision + 1, label: label, mode: mode, host: host, port: port, profileID: profileID, profileDigest: profileDigest, trustReference: trustReference, closureReference: closureReference, approvalReference: approvalReference, surfaceReference: surfaceReference)
    }
    public func validate() throws {
        try WireConstruction.perform {
        guard !host.isEmpty, host.utf16.count <= 253, host.utf8.count <= 253, host.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 46, 58, 91, 93].contains($0) }) else { throw ProductError.invalidHost }
        if host.contains(":") {
            let literal = host.hasPrefix("[") && host.hasSuffix("]") ? String(host.dropFirst().dropLast()) : host
            var parsed = in6_addr()
            guard inet_pton(AF_INET6, literal, &parsed) == 1 else { throw ProductError.invalidHost }
        } else {
            guard !host.contains("["), !host.contains("]"), host.split(separator: ".", omittingEmptySubsequences: false).allSatisfy({ !$0.isEmpty && $0.count <= 63 && !$0.hasPrefix("-") && !$0.hasSuffix("-") }) else { throw ProductError.invalidHost }
            if host.utf8.allSatisfy({ (48...57).contains($0) || $0 == 46 }) {
                var parsed = in_addr()
                guard inet_pton(AF_INET, host, &parsed) == 1 else { throw ProductError.invalidHost }
            }
        }
        guard label.utf16.count <= 128, label.utf8.count <= 128, !label.unicodeScalars.contains(where: { $0.value < 32 }), revision > 0 else { throw ProductError.invalidWire }
        guard port.utf16.count <= 5, let p = UInt16(port), p > 0, String(p) == port else { throw ProductError.invalidPort }
        guard !profileID.isEmpty, profileID.utf16.count <= 128, profileID.utf8.count <= 128, isDigest(profileDigest) else { throw ProductError.invalidProfile }
        for s in [trustReference, closureReference, approvalReference, surfaceReference] { try reference(s, allowEmpty: true) }
        }
    }
    public func request(_ b: Binding) throws -> Data {
        try WireConstruction.data {
        try validate()
        guard b.targetID == id, b.targetRevision == revision, b.generation > 0 else { throw ProductError.staleAuthority }
        // SystemRandomNumberGenerator uses the platform's secure randomness, not
        // reference text, a timestamp or a reused generation-derived challenge.
        var random = SystemRandomNumberGenerator()
        let challenge = String(unsafeUninitializedCapacity: 64) { output in
            for i in 0..<32 {
                let byte = UInt8.random(in: .min ... .max, using: &random)
                let high = byte >> 4, low = byte & 15
                output[i * 2] = high < 10 ? high + 48 : high + 87
                output[i * 2 + 1] = low < 10 ? low + 48 : low + 87
            }
            return 64
        }
        return try WireValue.object(["schemaVersion": .number("2"), "binding": b.wire, "mode": .string(mode.rawValue), "host": .string(host), "port": .number(port), "profileID": .string(profileID), "profileDigest": .string(profileDigest), "trustReference": .string(trustReference), "closureReference": .string(closureReference), "approvalReference": .string(approvalReference), "surfaceReference": .string(surfaceReference), "challenge": .string(challenge)]).data()
        }
    }
}
public func isDigest(_ s: String) -> Bool {
    s.utf16.count == 64 && s.utf8.count == 64 && s.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
}
public func reference(_ s: String, allowEmpty: Bool = false) throws {
    guard (allowEmpty || !s.isEmpty), s.utf16.count <= 256, s.utf8.count <= 256, s.unicodeScalars.allSatisfy({ $0.value >= 32 && $0.value < 127 }) else { throw ProductError.invalidWire }
}
public struct SessionRequest: Sendable {
    public let binding: Binding, target: Target, challenge: String
    private let ownership: WireValue
    public init(_ data: Data) throws {
        ownership = try WireValue.parse(data)
        let o = try ownership.object(["schemaVersion", "binding", "mode", "host", "port", "profileID", "profileDigest", "trustReference", "closureReference", "approvalReference", "surfaceReference", "challenge"])
        _ = try o["schemaVersion"]!.uint(2...2); binding = try Binding(o["binding"]!)
        guard let mode = ProductMode(rawValue: try o["mode"]!.string()) else { throw ProductError.invalidWire }
        challenge = try o["challenge"]!.string()
        guard isDigest(challenge) else { throw ProductError.invalidWire }
        target = Target(id: binding.targetID, revision: binding.targetRevision, mode: mode, host: try o["host"]!.string(), port: String(try o["port"]!.uint(1...65535)), profileID: try o["profileID"]!.string(), profileDigest: try o["profileDigest"]!.string(), trustReference: try o["trustReference"]!.string(), closureReference: try o["closureReference"]!.string(), approvalReference: try o["approvalReference"]!.string(), surfaceReference: try o["surfaceReference"]!.string())
        try target.validate()
    }
}
public struct OwnedFrame: Equatable, Sendable {
    public let width: Int, height: Int, stride: Int
    let storage: PayloadBytes
    public init(width: Int, height: Int, stride: Int, bgra: Data) throws {
        guard (1...1024).contains(width), (1...768).contains(height), stride == width * 4, bgra.count == stride * height else { throw ProductError.invalidFrame }
        let conversion = try PayloadBudget.reserve(.workspace, bgra.count)
        defer { conversion.release() }
        self.width = width; self.height = height; self.stride = stride
        storage = try PayloadBytes(count: bgra.count, partition: .frames) { output in
            bgra.withUnsafeBytes { output.copyMemory(from: $0) }
        }
    }
    private init(width: Int, height: Int, storage: PayloadBytes) throws {
        self.width = width; self.height = height; stride = width * 4
        self.storage = storage
    }
    public static func generate(width: Int, height: Int, initialize: (UnsafeMutableRawBufferPointer) throws -> Void) throws -> OwnedFrame {
        guard (1...1024).contains(width), (1...768).contains(height) else { throw ProductError.invalidFrame }
        let storage = try PayloadBytes(count: width * height * 4, partition: .frames, initialize: initialize)
        return try OwnedFrame(width: width, height: height, storage: storage)
    }
    public func withUnsafePixels<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R {
        try storage.withUnsafeBytes(body)
    }
    public func cloned() throws -> OwnedFrame {
        try Self.generate(width: width, height: height) { output in
            storage.withUnsafeBytes { output.copyMemory(from: $0) }
        }
    }
    public static func == (a: OwnedFrame, b: OwnedFrame) -> Bool {
        a.width == b.width && a.height == b.height && a.stride == b.stride &&
        a.storage.withUnsafeBytes { lhs in b.storage.withUnsafeBytes { lhs.elementsEqual($0) } }
    }
}
public struct SessionEvent: Sendable {
    public let binding: Binding, kind: String, payload: [String: WireValue]
    private let ownership: WireValue
    // Parsing an event never decodes its pixels. Both authority and fixed
    // geometry must be checked before decoded-frame allocation.
    public init(_ data: Data) throws {
        ownership = try WireValue.parse(data)
        let o = try ownership.object(["schemaVersion", "binding", "kind", "payload"])
        _ = try o["schemaVersion"]!.uint(2...2); binding = try Binding(o["binding"]!); kind = try o["kind"]!.string()
        let keys: Set<String>
        switch kind {
        case "connecting", "retired": keys = []
        case "peerVerified": keys = ["peerDigest", "channelID"]
        case "credentialRequest": keys = ["requestID", "principalAlias"]
        case "connected": keys = ["width", "height", "profileDigest", "connectionID"]
        case "surfaceVerified": keys = ["accountIdentity", "guiSessionID", "displayID", "streamID", "channelID", "connectionID", "profileDigest", "challenge", "proofReference"]
        case "frame": keys = ["width", "height", "stride", "bgraBase64"]
        case "inputResult": keys = ["sequence", "delivered"]
        case "surfaceInvalidated", "failed", "disconnected": keys = ["code"]
        default: throw ProductError.invalidWire
        }
        let fields = try o["payload"]!.object(keys)
        switch kind {
        case "peerVerified":
            try reference(fields["peerDigest"]!.string()); try reference(fields["channelID"]!.string())
        case "credentialRequest":
            guard UUID(uuidString: try fields["requestID"]!.string()) != nil else { throw ProductError.invalidWire }
            try safeAlias(fields["principalAlias"]!)
        case "connected":
            _ = try fields["width"]!.uint(1...1024); _ = try fields["height"]!.uint(1...768)
            guard isDigest(try fields["profileDigest"]!.string()) else { throw ProductError.invalidWire }
            try reference(fields["connectionID"]!.string())
        case "surfaceVerified":
            for key in keys { try reference(fields[key]!.string()) }
            guard isDigest(try fields["challenge"]!.string()), isDigest(try fields["profileDigest"]!.string()) else { throw ProductError.invalidWire }
        case "frame":
            let w = try fields["width"]!.uint(1...1024), h = try fields["height"]!.uint(1...768)
            guard try fields["stride"]!.uint(4...4096) == w * 4 else { throw ProductError.invalidFrame }
            try Base64Pixels.validate(fields["bgraBase64"]!, bytes: Int(w * h * 4))
            // The span shares the parser's single credited immutable message;
            // no second base64 copy. Pixels still wait for the surface gate.
        case "inputResult": _ = try fields["sequence"]!.uint(); _ = try fields["delivered"]!.bool()
        case "surfaceInvalidated", "failed", "disconnected":
            guard ProductError(rawValue: try fields["code"]!.string())?.isWireCode == true else { throw ProductError.invalidWire }
        default: break
        }
        payload = fields
    }
    public static func frame(_ p: [String: WireValue]) throws -> OwnedFrame {
        let w = Int(try p["width"]!.uint(1...1024)), h = Int(try p["height"]!.uint(1...768))
        guard try p["stride"]!.uint(4...4096) == UInt64(w * 4) else { throw ProductError.invalidFrame }
        return try Base64Pixels.decode(p["bgraBase64"]!, width: w, height: h)
    }
    public static func encodeFrame(_ b: Binding, _ frame: OwnedFrame) throws -> Data {
        try WireConstruction.data { try WireValue.object(["schemaVersion": .number("2"), "binding": b.wire, "kind": .string("frame"),
                               "payload": .object(["width": .number(String(frame.width)), "height": .number(String(frame.height)),
                                                   "stride": .number(String(frame.stride)), "bgraBase64": .pixels(frame)])]).data() }
    }
    public static func encode(_ b: Binding, _ kind: String, _ payload: [String: WireValue] = [:]) throws -> Data {
        try WireConstruction.data {
        if kind == "frame" {
            guard Set(payload.keys) == ["width", "height", "stride", "bgraBase64"] else { throw ProductError.invalidWire }
            let w = try payload["width"]!.uint(1...1024), h = try payload["height"]!.uint(1...768)
            guard try payload["stride"]!.uint(4...4096) == w * 4 else { throw ProductError.invalidFrame }
            try Base64Pixels.validate(payload["bgraBase64"]!, bytes: Int(w * h * 4))
        }
        let data = try WireValue.object(["schemaVersion": .number("2"), "binding": b.wire, "kind": .string(kind), "payload": .object(payload)]).data()
        _ = try SessionEvent(data)
        return data
        }
    }
}
public struct SessionInput: Sendable {
    public let binding: Binding, sequence: UInt64, kind: String, payload: [String: WireValue]
    private let ownership: WireValue
    public init(_ data: Data) throws {
        guard data.count <= 4096 else { throw ProductError.invalidWire }
        ownership = try WireValue.parse(data)
        let o = try ownership.object(["schemaVersion", "binding", "sequence", "kind", "payload"])
        _ = try o["schemaVersion"]!.uint(2...2); binding = try Binding(o["binding"]!); sequence = try o["sequence"]!.uint(); kind = try o["kind"]!.string()
        switch kind {
        case "key": payload = try o["payload"]!.object(["keysym", "down"]); _ = try payload["keysym"]!.uint(0...UInt64(UInt32.max)); _ = try payload["down"]!.bool()
        case "pointer": payload = try o["payload"]!.object(["x", "y", "buttons"]); _ = try payload["x"]!.uint(0...65535); _ = try payload["y"]!.uint(0...65535); _ = try payload["buttons"]!.uint(0...255)
        case "releaseAll": payload = try o["payload"]!.object([])
        default: throw ProductError.invalidWire
        }
    }
    public static func encode(_ b: Binding, sequence: UInt64, kind: String, payload: [String: WireValue]) throws -> Data {
        try WireConstruction.data {
        let d = try WireValue.object(["schemaVersion": .number("2"), "binding": b.wire, "sequence": .number(String(sequence)), "kind": .string(kind), "payload": .object(payload)]).data()
        _ = try SessionInput(d)
        return d
        }
    }
}
public func safeAlias(_ value: WireValue) throws {
    let s = try value.string()
    guard !s.isEmpty, s.utf8.count <= 64, s.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 95].contains($0) }) else { throw ProductError.invalidWire }
}
public struct CredentialRequest: Sendable {
    public let binding: Binding, fields: [String: WireValue]
    private let ownership: WireValue
    public init(_ data: Data) throws {
        ownership = try WireValue.parse(data)
        fields = try ownership.object(["schemaVersion", "binding", "requestID", "principalAlias", "peerDigest", "channelID", "profileDigest", "closureReference", "approvalReference"])
        _ = try fields["schemaVersion"]!.uint(2...2); binding = try Binding(fields["binding"]!)
        guard UUID(uuidString: try fields["requestID"]!.string()) != nil else { throw ProductError.invalidWire }
        try safeAlias(fields["principalAlias"]!)
        for key in ["peerDigest", "channelID", "profileDigest", "closureReference", "approvalReference"] { try reference(fields[key]!.string()) }
        guard isDigest(try fields["profileDigest"]!.string()) else { throw ProductError.invalidWire }
    }
}
public struct RefusingCredentialProvider: ProductCredentialProvider {
    public init() {}
    public func withCredential(request: Data, consume: @escaping @Sendable (UnsafeRawBufferPointer, UnsafeRawBufferPointer) throws -> Void) async throws {
        _ = try CredentialRequest(request)
        throw ProductError.credentialUnavailable
    }
}
