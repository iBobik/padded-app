import Foundation
import CryptoKit

enum EvidenceError: Error { case invalid(String) }

struct EvidenceReceipt {
    let url: URL
    let value: [String: Any]
    var runID: String { value["runID"] as! String }
    var status: String { value["status"] as! String }
    var pages: [String] {
        var result = ["Run \(runID)\nStatus: \(status)\nCode kind: \(value["codeKind"]!)\nupstreamExecuted: \((value["upstreamExecuted"] as! Bool) ? "true" : "false")\nReviewed revision: \(value["reviewedRevision"]!)\n\(value["startedAt"]!) → \(value["finishedAt"]!)\nLOCAL EVIDENCE ONLY — no candidate accepted.\n\((value["openBlockers"] as! [String]).joined(separator: "\n"))"]
        for field in ["dependencies", "code", "artifacts", "cases"] {
            let header = "\(runID) — \(status) — \(field)\n"
            var page = ""; var lineCount = 0
            for record in value[field] as! [[String: Any]] {
                let body = record.keys.sorted().map { "\($0): \(record[$0]!)" }.joined(separator: "\n")
                let lines = body.components(separatedBy: "\n").count + 1
                if !page.isEmpty && (header.count + page.count + body.count > 1200 || lineCount + lines > 22) {
                    result.append(header + page); page = ""; lineCount = 0
                }
                page += body + "\n\n"; lineCount += lines
            }
            if !page.isEmpty { result.append(header + page) }
        }
        return result
    }
}

enum ReceiptReader {
    static func hash(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }
    static func require(_ condition: Bool, _ reason: String) throws {
        if !condition { throw EvidenceError.invalid(reason) }
    }
    static func regular(_ url: URL) throws {
        // Do not use standardizedFileURL here: Darwin may shorten /private/var
        // to the /var symlink, inventing a symlink absent from the supplied path.
        try require(url.isFileURL && !url.pathComponents.contains(".."), "nonlocal/traversing root")
        var current = url
        while current.path != "/" {
            let values = try current.resourceValues(forKeys: [.isSymbolicLinkKey])
            try require(values.isSymbolicLink == false, "symlink component")
            current.deleteLastPathComponent()
        }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        try require(values.isRegularFile == true, "missing regular file")
    }
    static func reference(_ path: String, root: URL, sha: String) throws {
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        try require(!path.isEmpty && !path.hasPrefix("/") && !path.contains("\\") &&
                    parts.allSatisfy { !$0.isEmpty && $0 != "." && $0 != ".." }, "path traversal")
        try require(sha.range(of: "^[0-9a-f]{64}$", options: .regularExpression) != nil, "digest syntax")
        let url = root.appendingPathComponent(path)
        try regular(url)
        try require((try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? Int.max) <= 256 * 1024 * 1024, "artifact size bound")
        try require(hash(try Data(contentsOf: url)) == sha, "tampered reference: \(path)")
    }
    static func load(_ url: URL) throws -> EvidenceReceipt {
        try regular(url)
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? Int.max
        try require(size <= 2_000_000, "oversized receipt")
        let data = try Data(contentsOf: url)
        return try decode(data, at: url)
    }
    static func decode(_ data: Data, at url: URL) throws -> EvidenceReceipt {
        try require(data.count <= 2_000_000, "oversized receipt")
        // Reject duplicate object keys before Foundation's lossy dictionary conversion.
        var syntax = UniqueJSON(data)
        try syntax.check()
        guard let v = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw EvidenceError.invalid("object required") }
        try require(Set(v.keys) == Set(["schemaVersion", "runID", "startedAt", "finishedAt", "reviewedRevision", "codeKind", "code", "artifacts", "dependencies", "cases", "upstreamExecuted", "openBlockers", "status"]), "receipt fields")
        guard let version = v["schemaVersion"] as? NSNumber else { throw EvidenceError.invalid("schema type") }
        try require(["i", "q"].contains(String(cString: version.objCType)) && version.intValue == 1, "unknown schema")
        for key in ["runID", "startedAt", "finishedAt", "reviewedRevision"] {
            try require(!(v[key] as? String ?? "").isEmpty, "missing identity")
        }
        let dates = ISO8601DateFormatter(); dates.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let wholeSeconds = ISO8601DateFormatter(); wholeSeconds.formatOptions = [.withInternetDateTime]
        guard let start = dates.date(from: v["startedAt"] as! String) ?? wholeSeconds.date(from: v["startedAt"] as! String),
              let end = dates.date(from: v["finishedAt"] as! String) ?? wholeSeconds.date(from: v["finishedAt"] as! String), end >= start else {
            throw EvidenceError.invalid("timestamp timezone/order")
        }
        try require((v["reviewedRevision"] as! String).range(of: "^[0-9a-f]{40}$", options: .regularExpression) != nil, "revision")
        try require(["local-model", "reviewed-slice"].contains(v["codeKind"] as? String ?? ""), "code kind")
        try require((v["upstreamExecuted"] as? NSNumber)?.objCType.pointee == 99, "upstream boolean")
        try require(v["codeKind"] as! String != "local-model" || (v["upstreamExecuted"] as? Bool) == false, "false local-model upstream claim")
        try require(["pass", "fail", "blocked"].contains(v["status"] as? String ?? ""), "status")
        let root = url.deletingLastPathComponent()
        var paths = Set<String>()
        for field in ["code", "artifacts"] {
            guard let items = v[field] as? [[String: String]], !items.isEmpty else { throw EvidenceError.invalid("missing evidence") }
            for item in items {
                try require(Set(item.keys) == ["path", "sha256"], "file fields")
                try require(paths.insert(item["path"]!).inserted, "duplicate evidence")
                try reference(item["path"]!, root: root, sha: item["sha256"]!)
            }
        }
        guard let deps = v["dependencies"] as? [[String: String]], !deps.isEmpty else { throw EvidenceError.invalid("dependencies") }
        for dep in deps { try require(Set(dep.keys) == ["name", "version", "provenance"] && dep.values.allSatisfy { !$0.isEmpty }, "dependency fields") }
        guard let blockers = v["openBlockers"] as? [String], !blockers.isEmpty, blockers.allSatisfy({ !$0.isEmpty }),
              let cases = v["cases"] as? [[String: String]] else { throw EvidenceError.invalid("cases/blockers") }
        var ids = Set<String>(); var results: [String] = []
        for c in cases {
            try require(Set(c.keys) == ["id", "inputPath", "inputSHA256", "expected", "observed", "result"] && c.values.allSatisfy { !$0.isEmpty }, "case fields")
            try require(ids.insert(c["id"]!).inserted && ["pass", "fail", "blocked"].contains(c["result"]!), "case identity/result")
            try reference(c["inputPath"]!, root: root, sha: c["inputSHA256"]!)
            try require(c["result"] != "pass" || c["expected"] == c["observed"], "false case pass")
            results.append(c["result"]!)
        }
        try require(v["status"] as! String != "pass" || (!results.isEmpty && results.allSatisfy { $0 == "pass" }), "false run pass")
        try require(v["status"] as! String != "fail" || results.contains("fail"), "missing failure")
        return EvidenceReceipt(url: url, value: v)
    }
}

// A bounded recursive JSON syntax walk; strings decoded by Foundation so escaped
// spellings of the same key also collide. Final grammar/value validation is Foundation's.
private struct UniqueJSON {
    var bytes: [UInt8]; var i = 0
    init(_ data: Data) { bytes = Array(data) }
    mutating func ws() { while i < bytes.count && [9, 10, 13, 32].contains(bytes[i]) { i += 1 } }
    mutating func string() throws -> String {
        let start = i; i += 1; var escaped = false
        while i < bytes.count {
            let c = bytes[i]; i += 1
            if c == 34 && !escaped {
                let d = Data(bytes[start..<i])
                return try JSONSerialization.jsonObject(with: d, options: [.fragmentsAllowed]) as! String
            }
            if c == 92 && !escaped { escaped = true } else { escaped = false }
        }
        throw EvidenceError.invalid("truncated string")
    }
    mutating func value(_ depth: Int) throws {
        try ReceiptReader.require(depth < 64, "JSON nesting")
        ws(); try ReceiptReader.require(i < bytes.count, "truncated JSON")
        if bytes[i] == 34 { _ = try string(); return }
        if bytes[i] == 123 || bytes[i] == 91 {
            let object = bytes[i] == 123; let end: UInt8 = object ? 125 : 93
            i += 1; ws(); var keys = Set<String>()
            if i < bytes.count && bytes[i] == end { i += 1; return }
            while i < bytes.count {
                if object {
                    ws(); try ReceiptReader.require(i < bytes.count && bytes[i] == 34, "object key")
                    let key = try string(); try ReceiptReader.require(keys.insert(key).inserted, "duplicate JSON key")
                    ws(); try ReceiptReader.require(i < bytes.count && bytes[i] == 58, "colon"); i += 1
                }
                try value(depth + 1); ws()
                try ReceiptReader.require(i < bytes.count, "truncated container")
                if bytes[i] == end { i += 1; return }
                try ReceiptReader.require(bytes[i] == 44, "comma"); i += 1
            }
            throw EvidenceError.invalid("truncated container")
        }
        let start = i
        while i < bytes.count && ![9, 10, 13, 32, 44, 93, 125].contains(bytes[i]) { i += 1 }
        try ReceiptReader.require(i > start, "JSON value")
    }
    mutating func check() throws { try value(0); ws(); try ReceiptReader.require(i == bytes.count, "trailing JSON") }
}
