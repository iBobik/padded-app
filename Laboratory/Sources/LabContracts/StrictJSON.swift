import Foundation

public struct ContractError: Error, Equatable, CustomStringConvertible {
    public let description: String
    public init(_ code: String) { description = code }
}

func require(_ condition: Bool, _ code: String) throws {
    if !condition { throw ContractError(code) }
}

/// Integer-only contract JSON. Bounds and duplicate detection precede decoding.
/// No floating point, Boolean/integer coercion, or dictionary last-writer wins.
indirect enum JSON: Equatable {
    case object([String: JSON]), array([JSON]), string(String), uint(UInt64), bool(Bool), null

    var canonical: String {
        switch self {
        case .object(let v): return "{" + v.keys.sorted().map { JSON.string($0).canonical + ":" + v[$0]!.canonical }.joined(separator: ",") + "}"
        case .array(let v): return "[" + v.map(\.canonical).joined(separator: ",") + "]"
        case .string(let s): return String(data: try! JSONEncoder().encode(s), encoding: .utf8)!
        case .uint(let n): return String(n)
        case .bool(let b): return b ? "true" : "false"
        case .null: return "null"
        }
    }
    func object(_ keys: String) throws -> [String: JSON] {
        guard case .object(let v) = self else { throw ContractError("type.object") }
        try require(Set(v.keys) == Set(keys.split(separator: " ").map(String.init)), "fields")
        return v
    }
    func text() throws -> String {
        guard case .string(let s) = self else { throw ContractError("type.string") }; return s
    }
    func number() throws -> UInt64 {
        guard case .uint(let n) = self else { throw ContractError("type.uint64") }; return n
    }
    func boolean() throws -> Bool {
        guard case .bool(let b) = self else { throw ContractError("type.boolean") }; return b
    }
    func list() throws -> [JSON] {
        guard case .array(let a) = self else { throw ContractError("type.array") }; return a
    }
    static func parse(_ data: Data) throws -> JSON {
        try require(!data.isEmpty && data.count <= 1_048_576, "json.size")
        var parser = Reader(bytes: Array(data))
        let value = try parser.value(0)
        parser.space()
        try require(parser.i == parser.bytes.count, "json.trailing")
        return value
    }
}

private struct Reader {
    let bytes: [UInt8]
    var i = 0
    var nodes = 0
    mutating func space() { while i < bytes.count && [9, 10, 13, 32].contains(bytes[i]) { i += 1 } }
    mutating func consume(_ c: UInt8) -> Bool {
        space(); if i < bytes.count && bytes[i] == c { i += 1; return true }; return false
    }
    mutating func string() throws -> String {
        space(); let start = i
        try require(i < bytes.count && bytes[i] == 34, "json.string")
        i += 1
        while i < bytes.count {
            let c = bytes[i]; i += 1
            if c == 34 {
                try require(i - start <= 16_386, "json.stringBound")
                let s = try JSONDecoder().decode(String.self, from: Data(bytes[start..<i]))
                try require(s.utf8.count <= 4096, "json.stringBound")
                return s
            }
            if c == 92 { try require(i < bytes.count, "json.escape"); i += 1 }
            try require(i - start <= 16_386, "json.stringBound")
        }
        throw ContractError("json.unterminated")
    }
    mutating func value(_ depth: Int) throws -> JSON {
        nodes += 1; space()
        try require(depth <= 32 && nodes <= 32_768 && i < bytes.count, "json.bound")
        if bytes[i] == 34 { return .string(try string()) }
        if consume(123) {
            var v: [String: JSON] = [:]
            if consume(125) { return .object(v) }
            repeat {
                let key = try string()
                try require(v[key] == nil, "json.duplicateKey")
                try require(consume(58), "json.colon")
                v[key] = try value(depth + 1)
                if consume(125) { return .object(v) }
                try require(v.count < 4096, "json.objectBound")
            } while consume(44)
            throw ContractError("json.object")
        }
        if consume(91) {
            var v: [JSON] = []
            if consume(93) { return .array(v) }
            repeat {
                try require(v.count < 4096, "json.arrayBound")
                v.append(try value(depth + 1))
                if consume(93) { return .array(v) }
            } while consume(44)
            throw ContractError("json.array")
        }
        for (token, v) in [("true", JSON.bool(true)), ("false", .bool(false)), ("null", .null)] {
            let b = Array(token.utf8)
            if bytes[i...].starts(with: b) { i += b.count; return v }
        }
        let start = i
        while i < bytes.count && (48...57).contains(bytes[i]) { i += 1 }
        try require(i > start && i - start <= 20, "json.integer")
        try require(i - start == 1 || bytes[start] != 48, "json.leadingZero")
        guard let n = UInt64(String(decoding: bytes[start..<i], as: UTF8.self)) else { throw ContractError("json.overflow") }
        return .uint(n)
    }
}

func digest(_ s: String) -> Bool {
    s.utf8.count == 64 && s.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
}
func identifier(_ s: String) -> Bool {
    !s.isEmpty && s.utf8.count <= 128 && s.utf8.allSatisfy {
        (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 95].contains($0)
    }
}
func confinedPath(_ s: String) -> Bool {
    let parts = s.split(separator: "/", omittingEmptySubsequences: false)
    return !s.isEmpty && s.utf8.count <= 1024 && parts.allSatisfy { identifier(String($0)) || validFilename(String($0)) }
}
private func validFilename(_ s: String) -> Bool {
    !s.isEmpty && s != "." && s != ".." && s.utf8.count <= 128 && s.utf8.allSatisfy {
        (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 95, 46].contains($0)
    }
}
