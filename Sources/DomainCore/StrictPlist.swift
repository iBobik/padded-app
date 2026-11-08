import Foundation

public enum ImportFailure: Error, Equatable {
    case malformed(String)
    case duplicateKey(String)
    case missing(String)
    case wrongType(String)
    case unsupported(String)
    case identity(String)
    case untrustedSource
    case ambiguous(String)
}

indirect enum PlistValue {
    case string(String), integer(Int64), boolean(Bool), dictionary([String: PlistValue]), other
}

/// A bounded metadata-only reader. Duplicate detection precedes dictionary insertion
/// in BOTH encodings. Foundation's lossy dictionary decoder is deliberately unused.
enum StrictPlist {
    static func read(_ data: Data) throws -> [String: PlistValue] {
        guard !data.isEmpty, data.count <= 1_048_576 else { throw ImportFailure.malformed("size") }
        let value: PlistValue
        if data.starts(with: Data("bplist00".utf8)) { value = try BinaryReader(data).read() }
        else {
            let delegate = XMLReader()
            let parser = XMLParser(data: data)
            parser.shouldResolveExternalEntities = false
            parser.delegate = delegate
            guard parser.parse(), delegate.failure == nil, let root = delegate.root else {
                throw delegate.failure ?? ImportFailure.malformed("xml")
            }
            value = root
        }
        guard case let .dictionary(result) = value else { throw ImportFailure.wrongType("root") }
        return result
    }
}

private final class XMLReader: NSObject, XMLParserDelegate {
    struct Frame { var tag: String; var text = ""; var fields: [String: PlistValue] = [:]; var key: String? }
    var frames: [Frame] = []
    var root: PlistValue?
    var failure: ImportFailure?
    var sawPlist = false

    func fail(_ failure: ImportFailure, _ parser: XMLParser) { self.failure = failure; parser.abortParsing() }
    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        guard frames.count < 32 else { fail(.malformed("depth"), parser); return }
        if frames.isEmpty {
            guard name == "plist", !sawPlist, attributes == ["version": "1.0"] else { fail(.malformed("plist-root"), parser); return }
            sawPlist = true
        } else {
            guard ["plist", "dict"].contains(frames.last!.tag),
                  ["dict", "key", "string", "integer", "true", "false", "real", "date", "data", "array"].contains(name),
                  attributes.isEmpty else { fail(.malformed("element"), parser); return }
            if name == "key", frames.last!.tag != "dict" { fail(.malformed("key-position"), parser); return }
        }
        frames.append(Frame(tag: name))
    }
    func parser(_ parser: XMLParser, foundCharacters text: String) {
        guard !frames.isEmpty else { return }
        frames[frames.count - 1].text += text
    }
    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        fail(.malformed("cdata-not-writer-format"), parser)
    }
    func parser(_ parser: XMLParser, foundInternalEntityDeclarationWithName name: String, value: String?) {
        fail(.malformed("entity-declaration"), parser)
    }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard let frame = frames.popLast(), frame.tag == name else { fail(.malformed("nesting"), parser); return }
        if name == "plist" {
            if root == nil || !frame.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { fail(.malformed("empty-plist"), parser) }
            return
        }
        if name == "key" {
            guard !frames.isEmpty, frames.last!.tag == "dict", frames.last!.key == nil else { fail(.malformed("key-without-value"), parser); return }
            guard frames.last!.fields[frame.text] == nil else { fail(.duplicateKey(frame.text), parser); return }
            frames[frames.count - 1].key = frame.text; return
        }
        let value: PlistValue
        switch name {
        case "dict":
            guard frame.key == nil, frame.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { fail(.malformed("dict-value"), parser); return }
            value = .dictionary(frame.fields)
        case "string": value = .string(frame.text)
        case "integer":
            let text = frame.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let number = Int64(text), text.range(of: "^-?[0-9]+$", options: .regularExpression) != nil else { fail(.wrongType("integer"), parser); return }
            value = .integer(number)
        case "true", "false":
            guard frame.text.isEmpty else { fail(.wrongType(name), parser); return }; value = .boolean(name == "true")
        default: value = .other
        }
        guard !frames.isEmpty else { fail(.malformed("no-parent"), parser); return }
        if frames.last!.tag == "plist" {
            guard root == nil else { fail(.malformed("multiple-roots"), parser); return }; root = value
        } else {
            guard let key = frames.last!.key, frames.last!.fields.count < 100 else { fail(.malformed("value-without-key"), parser); return }
            frames[frames.count - 1].fields[key] = value; frames[frames.count - 1].key = nil
        }
    }
}

private struct BinaryReader {
    let bytes: [UInt8]
    let offsetSize: Int
    let refSize: Int
    let count: Int
    let top: Int
    let table: Int

    init(_ data: Data) throws {
        let b = Array(data)
        guard b.count >= 40 else { throw ImportFailure.malformed("binary-trailer") }
        let t = b.count - 32
        func uint(_ at: Int, _ size: Int) throws -> Int {
            guard size > 0, size <= 8, at >= 0, at <= b.count - size else { throw ImportFailure.malformed("binary-integer") }
            var n: UInt64 = 0
            for v in b[at..<(at + size)] { n = (n << 8) | UInt64(v) }
            guard n <= UInt64(Int.max) else { throw ImportFailure.malformed("binary-overflow") }; return Int(n)
        }
        let os = Int(b[t + 6]), rs = Int(b[t + 7])
        let n = try uint(t + 8, 8), root = try uint(t + 16, 8), ot = try uint(t + 24, 8)
        guard [1, 2, 4, 8].contains(os), [1, 2, 4, 8].contains(rs), n > 0, n <= 1024,
              root < n, ot >= 8, ot <= t, n <= (t - ot) / os else { throw ImportFailure.malformed("binary-layout") }
        bytes = b; offsetSize = os; refSize = rs; count = n; top = root; table = ot
    }
    func uint(_ at: Int, _ size: Int, limit: Int) throws -> Int {
        guard size > 0, size <= 8, at >= 0, at <= limit - size else { throw ImportFailure.malformed("binary-bounds") }
        var n: UInt64 = 0
        for v in bytes[at..<(at + size)] { n = (n << 8) | UInt64(v) }
        guard n <= UInt64(Int.max) else { throw ImportFailure.malformed("binary-overflow") }; return Int(n)
    }
    func read() throws -> PlistValue { try object(top, ancestry: []) }
    func object(_ index: Int, ancestry: Set<Int>) throws -> PlistValue {
        guard index >= 0, index < count, !ancestry.contains(index), ancestry.count < 32 else { throw ImportFailure.malformed("binary-reference") }
        let start = try uint(table + index * offsetSize, offsetSize, limit: bytes.count - 32)
        guard start >= 8, start < table else { throw ImportFailure.malformed("binary-offset") }
        let marker = bytes[start], kind = marker >> 4, small = Int(marker & 15)
        var cursor = start + 1
        func length() throws -> Int {
            if small < 15 { return small }
            guard cursor < table, bytes[cursor] >> 4 == 1, bytes[cursor] & 15 <= 3 else { throw ImportFailure.malformed("binary-length") }
            let width = 1 << Int(bytes[cursor] & 15); cursor += 1
            let n = try uint(cursor, width, limit: table); cursor += width; return n
        }
        var visited = ancestry; visited.insert(index)
        switch kind {
        case 0:
            if marker == 8 { return .boolean(false) }; if marker == 9 { return .boolean(true) }; return .other
        case 1:
            guard small <= 3 else { throw ImportFailure.wrongType("binary-integer-width") }
            let width = 1 << small
            // Eight-byte integers may carry signed negatives. Metadata validation rejects negative IDs.
            if width == 8 {
                guard cursor <= table - 8 else { throw ImportFailure.malformed("binary-integer") }
                var n: UInt64 = 0
                for v in bytes[cursor..<(cursor + 8)] { n = (n << 8) | UInt64(v) }
                return .integer(Int64(bitPattern: n))
            }
            return .integer(Int64(try uint(cursor, width, limit: table)))
        case 5, 6:
            let n = try length(), width = kind == 5 ? 1 : 2
            guard n <= 65_536, n <= (table - cursor) / width else { throw ImportFailure.malformed("binary-string") }
            let data = Data(bytes[cursor..<(cursor + n * width)])
            guard let text = String(data: data, encoding: kind == 5 ? .ascii : .utf16BigEndian) else { throw ImportFailure.malformed("binary-string-encoding") }
            return .string(text)
        case 13:
            let n = try length()
            guard n <= 100, n <= (table - cursor) / refSize / 2 else { throw ImportFailure.malformed("binary-dictionary") }
            var result: [String: PlistValue] = [:]
            for i in 0..<n {
                let keyRef = try uint(cursor + i * refSize, refSize, limit: table)
                guard case let .string(key) = try object(keyRef, ancestry: visited) else { throw ImportFailure.wrongType("binary-key") }
                guard result[key] == nil else { throw ImportFailure.duplicateKey(key) }
                let valueRef = try uint(cursor + (n + i) * refSize, refSize, limit: table)
                result[key] = try object(valueRef, ancestry: visited)
            }
            return .dictionary(result)
        default: return .other
        }
    }
}
