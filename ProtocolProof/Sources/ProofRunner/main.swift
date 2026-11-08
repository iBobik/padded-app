import Foundation
import BoundedModel

struct Fixture: Decodable {
    let id: String
    let kind: String
    let hex: String?
    let padding: Int?
    let endpoint: String?
    let auth: String?
    let proof: String?
    let downgrade: Bool?
    let fallback: String?
    let expected: String
}

struct Result: Encodable {
    let id: String
    let expected: String
    let observed: String
    let result: String
    let observation: Observation
}

do {
    guard CommandLine.arguments.count == 2 else { throw CocoaError(.fileReadInvalidFileName) }
    let url = URL(fileURLWithPath: CommandLine.arguments[1])
    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? Int.max
    guard size <= 32768 else { throw CocoaError(.fileReadTooLarge) }
    let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    let observation: Observation
    if fixture.kind == "frame" {
        let hex = fixture.hex ?? ""
        guard hex.count <= 8192, hex.count % 2 == 0 else { throw CocoaError(.fileReadCorruptFile) }
        let characters = Array(hex)
        var bytes: [UInt8] = []
        for i in stride(from: 0, to: characters.count, by: 2) {
            guard let byte = UInt8(String(characters[i...i + 1]), radix: 16) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            bytes.append(byte)
        }
        let padding = fixture.padding ?? 0
        guard padding >= 0, padding <= 4097 - bytes.count else { throw CocoaError(.fileReadTooLarge) }
        bytes.append(contentsOf: repeatElement(0, count: padding))
        observation = BoundedModel.frame(bytes)
    } else if fixture.kind == "policy" {
        observation = BoundedModel.policy(endpoint: fixture.endpoint ?? "missing",
            auth: fixture.auth ?? "missing", proof: fixture.proof ?? "missing",
            downgrade: fixture.downgrade ?? false, fallback: fixture.fallback ?? "missing")
    } else {
        throw CocoaError(.fileReadCorruptFile)
    }
    let safeRefusal = !observation.allocatedOutput && !observation.rendered && !observation.trusted
    let matches = observation.outcome == fixture.expected &&
        (!fixture.expected.hasPrefix("refuse:") || safeRefusal)
    let result = Result(id: fixture.id, expected: fixture.expected, observed: observation.outcome,
                        result: matches ? "pass" : "fail", observation: observation)
    print(String(decoding: try JSONEncoder().encode(result), as: UTF8.self))
    exit(matches ? 0 : 1)
} catch {
    // No input bytes or arbitrary error descriptions enter diagnostics.
    fputs("proof-runner: invalid fixture or invocation\n", stderr)
    exit(2)
}
