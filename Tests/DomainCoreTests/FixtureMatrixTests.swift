import XCTest
@testable import DomainCore

final class FixtureMatrixTests: XCTestCase {
    private let fixtureRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Fixtures/Legacy")
    private var identity: LegacyIdentity {
        LegacyIdentity(domain: "fixture-a", controller: "fixture-controller", controllerUID: 1501,
            controllerGUID: UUID(uuidString: "11111111-1111-4111-8111-111111111111")!,
            domainGUID: UUID(uuidString: "22222222-2222-4222-8222-222222222222")!, uniqueID: 1502,
            home: "/Users/fixture-a", shell: "/bin/zsh")
    }
    private func bytes(_ name: String) throws -> Data { try Data(contentsOf: fixtureRoot.appendingPathComponent(name)) }
    private func binary(_ name: String) throws -> Data {
        let text = try String(decoding: bytes(name + ".binary.hex"), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count % 2 == 0 else { throw ImportFailure.malformed("fixture-hex-length") }
        var data = Data(); var index = text.startIndex
        while index < text.endIndex {
            let end = text.index(index, offsetBy: 2)
            guard let byte = UInt8(text[index..<end], radix: 16) else { throw ImportFailure.malformed("fixture-hex") }
            data.append(byte); index = end
        }
        return data
    }
    private func trust(_ status: String) -> SourceTrust {
        SourceTrust(location: ["deleted", "externally-removed"].contains(status) ? .receipt : .active)
    }
    private func parse(_ data: Data, status: String = "ready") throws -> NativeMetadata {
        try LegacyImporter.parse(data, expected: identity, trust: trust(status))
    }
    private func dictionary(_ status: String) throws -> [String: Any] {
        try XCTUnwrap(PropertyListSerialization.propertyList(from: bytes(status + ".xml"), format: nil) as? [String: Any])
    }
    private func assertRejectsBoth(_ dictionary: [String: Any], status: String = "ready", code: ImportFailure? = nil,
                                   file: StaticString = #filePath, line: UInt = #line) throws {
        for format in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
            let data = try PropertyListSerialization.data(fromPropertyList: dictionary, format: format, options: 0)
            XCTAssertThrowsError(try parse(data, status: status), "\(status) \(format)", file: file, line: line) {
                XCTAssertNotNil($0 as? ImportFailure, file: file, line: line)
                if let code { XCTAssertEqual($0 as? ImportFailure, code, file: file, line: line) }
            }
        }
    }

    func testFixtureMatrixAllSixStatusesXMLAndExplicitBinaryE9E10E11N5() throws {
        struct Row: Decodable { let id: String; let xmlSHA256: String; let binarySHA256: String }
        struct Manifest: Decodable { let schemaVersion: Int; let historicalCompatibility: String; let displayNameAnnotation: String; let fixtures: [Row] }
        let manifest = try JSONDecoder().decode(Manifest.self, from: bytes("manifest.json"))
        XCTAssertEqual(manifest.schemaVersion, 1)
        XCTAssertEqual(manifest.historicalCompatibility, "unverified-and-unsupported")
        XCTAssertEqual(Set(manifest.fixtures.map(\.id)), Set(LegacyStatus.allCases.map(\.rawValue)))
        XCTAssertEqual(manifest.fixtures.count, 6)
        for row in manifest.fixtures {
            let xml = try bytes(row.id + ".xml"), bin = try binary(row.id)
            XCTAssertEqual(LegacyImporter.sha256(xml), row.xmlSHA256, row.id)
            XCTAssertEqual(LegacyImporter.sha256(bin), row.binarySHA256, row.id)
            XCTAssertTrue(bin.starts(with: Data("bplist00".utf8)))
            for data in [xml, bin] {
                let first = try parse(data, status: row.id)
                XCTAssertEqual(first.status.rawValue, row.id)
                XCTAssertEqual(first.identity, identity)
                XCTAssertEqual(first.schemaVersion, 1)
                XCTAssertEqual(first.legacyScriptVersion, "0.4.11")
                XCTAssertEqual(first.displayNameAnnotation, manifest.displayNameAnnotation)
                for _ in 0..<3 { XCTAssertEqual(try parse(data, status: row.id), first) }
                XCTAssertEqual(first.originalSHA256, LegacyImporter.sha256(data))
            }
            let x = try parse(xml, status: row.id), b = try parse(bin, status: row.id)
            XCTAssertEqual(x.identity, b.identity); XCTAssertEqual(x.status, b.status)
            XCTAssertEqual(x.deletion, b.deletion); XCTAssertEqual(x.reconciliation, b.reconciliation)
            XCTAssertEqual(try bytes(row.id + ".xml"), xml) // Independent read, not a retained mutable buffer.
            XCTAssertEqual(try binary(row.id), bin)
        }
    }

    func testFixtureMatrixEveryMissingAndWrongWriterTypeBothEncodings() throws {
        for status in LegacyStatus.allCases {
            let original = try dictionary(status.rawValue)
            for (key, value) in original {
                var missing = original; missing.removeValue(forKey: key)
                try assertRejectsBoth(missing, status: status.rawValue, code: .missing(key))
                var wrong = original
                if value is String { wrong[key] = NSNumber(value: 7) }
                else { wrong[key] = "wrong-writer-type" }
                try assertRejectsBoth(wrong, status: status.rawValue, code: .wrongType(key))
            }
        }
        var ids = try dictionary("ready"); ids["ControllerUID"] = true
        try assertRejectsBoth(ids, code: .wrongType("ControllerUID"))
        ids = try dictionary("ready"); ids["UniqueID"] = 1502.0
        // The binary writer may encode integral real as real; both must refuse the writer type.
        try assertRejectsBoth(ids, code: .wrongType("UniqueID"))
    }

    // Emits separate key objects: duplicate detection may not depend on shared object references.
    private func duplicateBinary(key: String) -> Data {
        func text(_ value: String) -> Data {
            let b = Data(value.utf8)
            return Data(b.count < 15 ? [0x50 | UInt8(b.count)] : [0x5f, 0x10, UInt8(b.count)]) + b
        }
        let objects = [Data([0xd2, 1, 2, 3, 4]), text(key), text(key), text("ready"), text("ready")]
        var result = Data("bplist00".utf8), offsets = Data()
        for object in objects { offsets.append(UInt8(result.count)); result += object }
        let table = result.count; result += offsets
        result += Data(repeating: 0, count: 6); result += Data([1, 1])
        func eight(_ n: Int) -> Data { Data((0..<8).reversed().map { UInt8((UInt64(n) >> ($0 * 8)) & 255) }) }
        result += eight(objects.count); result += eight(0); result += eight(table)
        return result
    }

    func testFixtureMatrixDuplicateSerializedKeysXMLAndBinaryBeforeLossyDecode() throws {
        let bin = try binary("duplicate-key")
        XCTAssertEqual(LegacyImporter.sha256(bin), "7c671ee6e61528ac250e72ba932c5f18ee0d66250ca9096f23a7b538a4b869b3")
        XCTAssertEqual(LegacyImporter.sha256(try bytes("duplicate-key.xml")), "747b0233de612e3683a62950378a60a024ad8c7344c0d550172d0b7db634087d")
        for data in [try bytes("duplicate-key.xml"), bin] {
            XCTAssertThrowsError(try parse(data)) { XCTAssertEqual($0 as? ImportFailure, .duplicateKey("Status")) }
        }
        var keys: Set<String> = []
        for status in LegacyStatus.allCases { keys.formUnion(try dictionary(status.rawValue).keys) }
        keys.insert("SchemaVersion")
        for key in keys {
            let xml = Data("<plist version=\"1.0\"><dict><key>\(key)</key><string>ready</string><key>\(key)</key><string>ready</string></dict></plist>".utf8)
            for data in [xml, duplicateBinary(key: key)] {
                XCTAssertThrowsError(try parse(data), key) { XCTAssertEqual($0 as? ImportFailure, .duplicateKey(key)) }
            }
        }
    }

    func testFixtureMatrixUnknownVersionsIdentityAndHistoricalUnverified() throws {
        let base = try dictionary("ready")
        for version in ["0.4.10", "0.3", "99.0", ""] {
            var d = base; d["ScriptVersion"] = version
            try assertRejectsBoth(d, code: .unsupported("legacy-version:\(version):historical-unverified"))
        }
        for version in [-1, 0, 2, Int.max] {
            var d = base; d["SchemaVersion"] = version
            try assertRejectsBoth(d, code: .unsupported("native-schema-version"))
        }
        var d = base; d["SchemaVersion"] = "1"; try assertRejectsBoth(d, code: .wrongType("SchemaVersion"))
        d = base; d["SchemaVersion"] = 1
        for format in [PropertyListSerialization.PropertyListFormat.xml, .binary] {
            XCTAssertEqual(try parse(PropertyListSerialization.data(fromPropertyList: d, format: format, options: 0)).schemaVersion, 1)
        }
        for (key, replacement) in ["Domain": "reused-name", "Controller": "other-controller",
            "GeneratedUID": "33333333-3333-4333-8333-333333333333", "ControllerGeneratedUID": "33333333-3333-4333-8333-333333333333",
            "Home": "/Users/reused-name", "Shell": "/bin/other"] {
            var d = base; d[key] = replacement; try assertRejectsBoth(d)
        }
        for key in ["ControllerUID", "UniqueID"] {
            for value in [0, -1, 9999] { var d = base; d[key] = value; try assertRejectsBoth(d) }
        }
        for key in ["GeneratedUID", "ControllerGeneratedUID"] {
            var d = base; d[key] = "not-a-guid"; try assertRejectsBoth(d, code: .identity(key))
        }
        for name in ["", "Upper", "1leading", "a/b", "a\n", String(repeating: "a", count: 32)] {
            var d = base; d["Domain"] = name; try assertRejectsBoth(d)
        }
        d = base; d["Status"] = "invented"; try assertRejectsBoth(d, code: .unsupported("status"))
        d = base; d["DisplayName"] = "Žluťoučký"; try assertRejectsBoth(d, code: .unsupported("unknown-or-wrong-phase-field"))
        d = base; d["CreatedAt"] = Date(timeIntervalSince1970: 0); try assertRejectsBoth(d, code: .wrongType("CreatedAt"))
    }

    func testFixtureMatrixSourceTrustAnnotationsAndReceiptCleanupDebt() throws {
        let ready = try bytes("ready.xml")
        var untrusted: [SourceTrust] = []
        var t = trust("ready"); t.owner = 501; untrusted.append(t)
        t = trust("ready"); t.group = 20; untrusted.append(t)
        t = trust("ready"); t.mode = 0o666; untrusted.append(t)
        t = trust("ready"); t.parentMode = 0o777; untrusted.append(t)
        t = trust("ready"); t.hasACL = true; untrusted.append(t)
        t = trust("ready"); t.isSymlink = true; untrusted.append(t)
        t = trust("ready"); t.parentIsSymlink = true; untrusted.append(t)
        t = trust("ready"); t.parentHasACL = true; untrusted.append(t)
        t = trust("ready"); t.parentOwner = 501; untrusted.append(t)
        t = trust("ready"); t.parentGroup = 20; untrusted.append(t)
        for attributes in untrusted {
            XCTAssertThrowsError(try LegacyImporter.parse(ready, expected: identity, trust: attributes)) {
                XCTAssertEqual($0 as? ImportFailure, .untrustedSource)
            }
        }
        let alternateName = try LegacyImporter.parse(ready, expected: identity, trust: trust("ready"), displayNameAnnotation: "Jiná česká doména")
        XCTAssertEqual(alternateName.identity, try parse(ready).identity)
        for (activeStatus, receiptStatus) in [("deleting", "deleted"), ("forgetting", "externally-removed")] {
            let active = try parse(bytes(activeStatus + ".xml"), status: activeStatus)
            let receipt = try parse(bytes(receiptStatus + ".xml"), status: receiptStatus)
            let both = try ImportedTransaction(active: active, receipt: receipt, credentialAvailability: .available)
            XCTAssertEqual(both.credentialCleanupDebt, .retainedActiveTransaction)
            for access in [CredentialAvailability.locked, .denied, .error] {
                XCTAssertEqual(try ImportedTransaction(active: active, receipt: receipt, credentialAvailability: access).credentialCleanupDebt, .blockedLookup)
            }
            XCTAssertEqual(try ImportedTransaction(active: nil, receipt: receipt, credentialAvailability: .absent).credentialCleanupDebt, .none)
            XCTAssertThrowsError(try ImportedTransaction(active: try parse(ready), receipt: receipt, credentialAvailability: .available))
        }
        XCTAssertThrowsError(try ImportedTransaction(active: nil, receipt: nil, credentialAvailability: .absent))
        var wrong = try dictionary("externally-removed"); wrong["HomePreserved"] = true
        try assertRejectsBoth(wrong, status: "externally-removed")
        wrong = try dictionary("forgetting"); wrong["ReconciliationReason"] = "invented"
        try assertRejectsBoth(wrong, status: "forgetting")
    }

    func testFixtureMatrixPendingBindingsAvailabilityAndConflictsE9() {
        let operation = UUID(uuidString: "44444444-4444-4444-8444-444444444444")!
        let final = TokenItem(service: TokenItem.finalService, account: identity.domainGUID.uuidString, token: .fixtureA,
                              controllerGUID: identity.controllerGUID, domainGUID: identity.domainGUID)
        let pending = TokenItem(service: TokenItem.pendingService, account: identity.domain, token: .fixtureA,
            controllerGUID: identity.controllerGUID, domainGUID: identity.domainGUID, operationID: operation, phase: .readyForResolution)
        func resolve(_ items: [TokenItem], _ access: CredentialAvailability = .available) -> TokenResolution {
            SyntheticCredentialResolver.resolve(availability: access, items: items, identity: identity, operationID: operation, phase: .readyForResolution)
        }
        XCTAssertEqual(resolve([], .absent), .absent)
        XCTAssertEqual(resolve([]), .error)
        XCTAssertEqual(resolve([final]), .available(.fixtureA))
        XCTAssertEqual(resolve([pending]), .pendingBound(.fixtureA))
        XCTAssertEqual(resolve([final, final, pending]), .available(.fixtureA))
        for access in [CredentialAvailability.locked, .denied, .error] {
            XCTAssertEqual(resolve([], access), [.locked: TokenResolution.locked, .denied: .denied, .error: .error][access])
            XCTAssertEqual(resolve([final], access), resolve([], access))
        }
        XCTAssertEqual(resolve([final], .absent), .conflict)
        var other = pending; other.token = .fixtureB
        XCTAssertEqual(resolve([final, other]), .conflict)
        XCTAssertEqual(resolve([pending, other]), .conflict)
        var invalid: [TokenItem] = []
        var p = pending; p.controllerGUID = nil; invalid.append(p)
        p = pending; p.domainGUID = nil; invalid.append(p)
        p = pending; p.operationID = nil; invalid.append(p)
        p = pending; p.phase = nil; invalid.append(p)
        p = pending; p.account = "reused-name"; invalid.append(p)
        p = pending; p.service = "unknown"; invalid.append(p)
        p = pending; p.controllerGUID = identity.domainGUID; invalid.append(p)
        p = pending; p.domainGUID = identity.controllerGUID; invalid.append(p)
        p = pending; p.operationID = identity.domainGUID; invalid.append(p)
        p = pending; p.phase = .prepared; invalid.append(p)
        p = pending; p.account = ""; invalid.append(p)
        for item in invalid { XCTAssertEqual(resolve([item]), .unbound); XCTAssertEqual(resolve([final, item]), .unbound) }
        p = final; p.account = identity.domain; XCTAssertEqual(resolve([p]), .unbound)
        p = final; p.domainGUID = nil; XCTAssertEqual(resolve([p]), .unbound)
        p = final; p.controllerGUID = nil; XCTAssertEqual(resolve([p]), .unbound)
    }

    func testFixtureMatrixMalformedBoundedAndTruncatedInput() throws {
        for data in [Data(), Data("not a plist".utf8), Data(repeating: 0, count: 1_048_577), Data("<plist version=\"1.0\"><dict>".utf8)] {
            XCTAssertThrowsError(try parse(data))
        }
        let bin = try binary("ready")
        for n in [1, 8, 20, bin.count - 1] { XCTAssertThrowsError(try parse(Data(bin.prefix(n)))) }
        var cyclic = duplicateBinary(key: "Status"); cyclic[11] = 0 // root self-reference as value
        XCTAssertThrowsError(try parse(cyclic))
    }
}
