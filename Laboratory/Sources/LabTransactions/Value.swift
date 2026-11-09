import Foundation
import LabContracts

func check(_ condition: Bool, _ code: String) throws {
    if !condition { throw ContractError(code) }
}

// Deliberately independent of the producer's internal parser; public T001
// entry points still validate every embedded request/baseline/binding.
indirect enum Value: Equatable {
    case object([String: Value]), array([Value]), string(String), number(UInt64), bool(Bool), null
    var data: Data { Data(canonical.utf8) }
    var canonical: String {
        switch self {
        case .object(let v): return "{" + v.keys.sorted().map { Value.string($0).canonical + ":" + v[$0]!.canonical }.joined(separator: ",") + "}"
        case .array(let a): return "[" + a.map(\.canonical).joined(separator: ",") + "]"
        case .string(let s): return String(data: try! JSONEncoder().encode(s), encoding: .utf8)!
        case .number(let n): return String(n)
        case .bool(let b): return b ? "true" : "false"
        case .null: return "null"
        }
    }
    func object(_ keys: String) throws -> [String: Value] {
        guard case .object(let v) = self else { throw ContractError("type.object") }
        try check(Set(v.keys) == Set(keys.split(separator: " ").map(String.init)), "json.fields")
        return v
    }
    func text() throws -> String {
        guard case .string(let s) = self else { throw ContractError("type.string") }; return s
    }
    func uint() throws -> UInt64 {
        guard case .number(let n) = self else { throw ContractError("type.integer") }; return n
    }
    func list() throws -> [Value] {
        guard case .array(let a) = self else { throw ContractError("type.array") }; return a
    }
    func flag() throws -> Bool {
        guard case .bool(let b) = self else { throw ContractError("type.boolean") }; return b
    }
    static func parse(_ data: Data) throws -> Value {
        try check(!data.isEmpty && data.count <= 1_048_576 && String(data: data, encoding: .utf8) != nil, "json.sizeOrUTF8")
        var r = Reader(bytes: Array(data))
        let v = try r.value(0); r.space()
        try check(r.i == r.bytes.count, "json.trailing")
        return v
    }
}

private struct Reader {
    let bytes: [UInt8]
    var i = 0, nodes = 0
    mutating func space() { while i < bytes.count && [9, 10, 13, 32].contains(bytes[i]) { i += 1 } }
    mutating func take(_ b: UInt8) -> Bool {
        space(); if i < bytes.count && bytes[i] == b { i += 1; return true }; return false
    }
    mutating func string() throws -> String {
        space(); let start = i
        try check(i < bytes.count && bytes[i] == 34, "json.string"); i += 1
        while i < bytes.count {
            let b = bytes[i]; i += 1
            if b == 34 {
                try check(i - start <= 16_386, "json.stringBound")
                guard let s = try? JSONDecoder().decode(String.self, from: Data(bytes[start..<i])) else { throw ContractError("json.stringEncoding") }
                try check(s.utf8.count <= 4096, "json.stringBound"); return s
            }
            if b == 92 { try check(i < bytes.count, "json.escape"); i += 1 }
            try check(i - start <= 16_386, "json.stringBound")
        }
        throw ContractError("json.truncated")
    }
    mutating func value(_ depth: Int) throws -> Value {
        nodes += 1; space()
        try check(depth <= 32 && nodes <= 32_768 && i < bytes.count, "json.bound")
        if bytes[i] == 34 { return .string(try string()) }
        if take(123) {
            var v = [String: Value]()
            if take(125) { return .object(v) }
            repeat {
                let k = try string(); try check(v[k] == nil, "json.duplicate")
                try check(take(58), "json.colon"); v[k] = try value(depth + 1)
                if take(125) { return .object(v) }
                try check(v.count < 4096, "json.objectBound")
            } while take(44)
            throw ContractError("json.object")
        }
        if take(91) {
            var a = [Value]()
            if take(93) { return .array(a) }
            repeat {
                try check(a.count < 4096, "json.arrayBound"); a.append(try value(depth + 1))
                if take(93) { return .array(a) }
            } while take(44)
            throw ContractError("json.array")
        }
        for (s, v) in [("true", Value.bool(true)), ("false", .bool(false)), ("null", .null)] {
            let b = Array(s.utf8)
            if bytes[i...].starts(with: b) { i += b.count; return v }
        }
        let start = i
        while i < bytes.count && (48...57).contains(bytes[i]) { i += 1 }
        try check(i > start && i - start <= 20 && (i - start == 1 || bytes[start] != 48), "json.integer")
        guard let n = UInt64(String(decoding: bytes[start..<i], as: UTF8.self)) else { throw ContractError("json.overflow") }
        return .number(n)
    }
}

func token(_ s: String) -> Bool {
    !s.isEmpty && s.utf8.count <= 128 && s.utf8.allSatisfy {
        (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 95].contains($0)
    }
}
func pathOK(_ s: String) -> Bool {
    !s.isEmpty && s.utf8.count <= 1024 && s.split(separator: "/", omittingEmptySubsequences: false).allSatisfy { p in
        !p.isEmpty && p != "." && p != ".." && p.utf8.count <= 128 && p.utf8.allSatisfy {
            (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 95, 46].contains($0)
        }
    }
}
func isDigest(_ s: String) -> Bool {
    s.utf8.count == 64 && s.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
}
func strings(_ a: [String]) -> Value { .array(a.map(Value.string)) }
