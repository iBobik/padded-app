import Foundation
import XCTest
@testable import RestrictedRFB

final class RestrictedRFBTests: XCTestCase {
    let format: [UInt8] = [32,24,0,1,0,255,0,255,0,255,16,8,0,0,0,0]
    func be16(_ n: Int) -> [UInt8] { [UInt8((n >> 8) & 255), UInt8(n & 255)] }
    func be32(_ n: UInt32) -> [UInt8] {
        [UInt8(n >> 24), UInt8((n >> 16) & 255), UInt8((n >> 8) & 255), UInt8(n & 255)]
    }
    func hello(w: Int = 2, h: Int = 1, name: [UInt8] = [84], length: UInt32? = nil,
               pf: [UInt8]? = nil) -> Data {
        Data(Array("RFB 003.008\n".utf8) + [1,1,0,0,0,0] + be16(w) + be16(h) +
             (pf ?? format) + be32(length ?? UInt32(name.count)) + name)
    }
    func rectangle(x: Int = 0, y: Int = 0, w: Int = 2, h: Int = 1,
                   encoding: UInt32 = 0, pixels: [UInt8] = [3,2,1,0,6,5,4,99]) -> Data {
        Data(be16(x) + be16(y) + be16(w) + be16(h) + be32(encoding) + pixels)
    }
    func update(_ rect: Data? = nil, count: Int = 1) -> Data {
        Data([0,0] + be16(count)) + (rect ?? rectangle())
    }
    func initialized(w: Int = 2, h: Int = 1) throws -> RestrictedRFBDecoder {
        var d = RestrictedRFBDecoder()
        _ = try d.consume(hello(w: w, h: h), nowNanoseconds: 0)
        return d
    }
    func sends(_ events: [RFBEvent]) -> [Data] {
        events.compactMap { if case .send(let data) = $0 { return data }; return nil }
    }
    func frames(_ events: [RFBEvent]) -> [Data] {
        events.compactMap { if case .frame(_, _, _, let data) = $0 { return data }; return nil }
    }
    func refusal(_ data: Data, afterHello: Bool = false, error expected: RFBError,
                 file: StaticString = #filePath, line: UInt = #line) throws {
        var d = try afterHello ? initialized() : RestrictedRFBDecoder()
        XCTAssertThrowsError(try d.consume(data, nowNanoseconds: 0), file: file, line: line) {
            XCTAssertEqual($0 as? RFBError, expected, file: file, line: line)
        }
        XCTAssertThrowsError(try d.consume(Data(), nowNanoseconds: 0), file: file, line: line) {
            XCTAssertEqual($0 as? RFBError, .closed, file: file, line: line)
        }
    }

    func testValidWireAndPixels() throws {
        var d = RestrictedRFBDecoder()
        let events = try d.consume(hello(), nowNanoseconds: 0)
        XCTAssertEqual(sends(events), [Data("RFB 003.008\n".utf8), Data([1]), Data([1]),
            Data([0,0,0,0] + format), Data([2,0,0,1,0,0,0,0]), Data([3,0,0,0,0,0,0,2,0,1])])
        XCTAssertTrue(events.contains { if case .ready(width: 2, height: 1) = $0 { return true }; return false })
        let result = try d.consume(update(), nowNanoseconds: 1)
        XCTAssertEqual(frames(result), [Data([3,2,1,255,6,5,4,255])], "PIXEL_ASSERTION")
        XCTAssertTrue(result.contains { if case .frame(width: 2, height: 1, stride: 8, bgra: _) = $0 { return true }; return false })
    }

    func testEncoderBytes() throws {
        XCTAssertEqual(try RestrictedRFBEncoder.key(keysym: 0x010020ac, down: true), Data([4,1,0,0,1,0,32,172]))
        XCTAssertEqual(try RestrictedRFBEncoder.key(keysym: .max, down: false), Data([4,0,0,0,255,255,255,255]))
        XCTAssertEqual(try RestrictedRFBEncoder.pointer(x: 258, y: 4095, buttons: 255), Data([5,255,1,2,15,255]))
        XCTAssertEqual(try RestrictedRFBEncoder.update(width: 2, height: 1, incremental: true), Data([3,1,0,0,0,0,0,2,0,1]))
        XCTAssertThrowsError(try RestrictedRFBEncoder.pointer(x: 4096, y: 0, buttons: 0))
        XCTAssertThrowsError(try RestrictedRFBEncoder.update(width: 0, height: 1, incremental: false))
        XCTAssertThrowsError(try RestrictedRFBEncoder.update(width: 4096, height: 4096, incremental: false))
    }

    func testEveryFragmentBoundary() throws {
        let wire = hello() + update()
        for boundary in 0...wire.count {
            var d = RestrictedRFBDecoder()
            let a = try d.consume(Data(wire.prefix(boundary)), nowNanoseconds: 0)
            let b = try d.consume(Data(wire.dropFirst(boundary)), nowNanoseconds: 1)
            XCTAssertEqual(frames(a + b), [Data([3,2,1,255,6,5,4,255])])
        }
        var d = RestrictedRFBDecoder(), all: [RFBEvent] = []
        for byte in wire { all += try d.consume(Data([byte]), nowNanoseconds: 0) }
        XCTAssertEqual(frames(all).count, 1)
        print("RFB_CASE fragmentation=\(wire.count + 2)")
    }

    func testEveryTruncatedPrefixEOF() throws {
        let wires = [hello() + update(), Data("RFB 003.008\n".utf8) + Data([0,0,0,0,3,65,66,67]),
                     Data("RFB 003.008\n".utf8) + Data([1,1,0,0,0,1,0,0,0,3,65,66,67])]
        var count = 0
        for wire in wires {
            for end in 0..<wire.count {
                var d = RestrictedRFBDecoder()
                _ = try d.consume(Data(wire.prefix(end)), nowNanoseconds: 0)
                XCTAssertThrowsError(try d.finish())
                XCTAssertThrowsError(try d.consume(Data(), nowNanoseconds: 0))
                count += 1
            }
        }
        print("RFB_CASE truncated=\(count)")
    }

    func testDimensionsAndArithmetic() throws {
        for (w,h) in [(0,1),(1,0),(4097,1),(1,4097),(65535,65535),(4096,1025),(2049,2048)] {
            try refusal(hello(w: w, h: h), error: .bounds)
        }
        for (w,h) in [(1,1),(4096,1),(1,4096),(4096,1024)] {
            var d = RestrictedRFBDecoder()
            XCTAssertFalse(try d.consume(hello(w: w, h: h), nowNanoseconds: 0).isEmpty)
        }
        XCTAssertThrowsError(try RestrictedRFBEncoder.update(width: 4097, height: 1, incremental: false), "BOUNDS_ASSERTION")
    }

    func testPixelProfileEveryField() throws {
        for field in 0..<16 {
            var bad = format; bad[field] ^= 1
            try refusal(hello(pf: bad), error: .pixelFormat)
        }
    }

    func testNamesAndFailureReasons() throws {
        for length: UInt32 in [4097, 0x80000000, .max] {
            try refusal(hello(name: [], length: length), error: .bounds)
            try refusal(Data("RFB 003.008\n".utf8) + Data([0] + be32(length)), error: .bounds)
        }
        try refusal(hello(name: [255]), error: .message)
        for count in [0,4096] {
            var d = RestrictedRFBDecoder()
            _ = try d.consume(hello(name: Array(repeating: 65, count: count)), nowNanoseconds: 0)
            let reason = Data(be32(UInt32(count)) + Array(repeating: 65, count: count))
            try refusal(Data("RFB 003.008\n".utf8) + Data([0]) + reason, error: .authentication)
            try refusal(Data("RFB 003.008\n".utf8) + Data([1,1,0,0,0,1]) + reason, error: .authentication)
        }
    }

    func testSecurityAllowlistAndVersion() throws {
        for v in ["RFB 003.003\n", "RFB 003.007\n", "RFB 003.009\n", "PM00garbage!!"] {
            try refusal(Data(v.utf8), error: .version)
        }
        for scheme: UInt8 in [0,2,16,18,19,20,30,129,255] {
            try refusal(Data("RFB 003.008\n".utf8) + Data([1,scheme]), error: .security)
        }
        try refusal(Data("RFB 003.008\n".utf8) + Data([1,1,0,0,0,2]), error: .authentication)
        var d = RestrictedRFBDecoder()
        XCTAssertEqual(sends(try d.consume(Data("RFB 003.008\n".utf8) + Data([3,2,1,19]), nowNanoseconds: 0)).last, Data([1]))
    }

    func testUnsupportedEncodingBeforeBody() throws {
        for encoding: UInt32 in [1,2,5,6,7,16,0xffffff21,0xffffff11,0xffffff20,.max] {
            // Intentionally no body: assertion distinguishes allowlist refusal
            // from a later length/EOF failure and catches compiled mutation.
            var d = try initialized()
            XCTAssertThrowsError(try d.consume(update(rectangle(encoding: encoding, pixels: [])), nowNanoseconds: 0), "ENCODING_ASSERTION") {
                XCTAssertEqual($0 as? RFBError, .encoding, "ENCODING_ASSERTION")
            }
        }
        let bad = update(rectangle(encoding: 16,pixels: []))
        for boundary in 0...bad.count {
            var d = try initialized()
            var refused = false
            do {
                _ = try d.consume(Data(bad.prefix(boundary)),nowNanoseconds: 0)
                _ = try d.consume(Data(bad.dropFirst(boundary)),nowNanoseconds: 1)
            } catch {
                XCTAssertEqual(error as? RFBError,.encoding)
                refused = true
            }
            XCTAssertTrue(refused)
        }
        print("RFB_CASE malformedEncodingSplits=17")
    }

    func testAncillaryMessagesRefusedAtType() throws {
        for type: UInt8 in [1,3,4,5,6,7,150,248,250,251,252,253,254,255] {
            try refusal(Data([type]), afterHello: true, error: .message)
        }
        var d = try initialized()
        XCTAssertTrue(try d.consume(Data([2,2,2]), nowNanoseconds: 0).isEmpty)
        XCTAssertEqual(frames(try d.consume(update(), nowNanoseconds: 0)).count, 1)
    }

    func testRectangleGeometryAndCounts() throws {
        for rect in [rectangle(w: 0),rectangle(h: 0),rectangle(x: 2),rectangle(y: 1),
                     rectangle(x: 65535,w: 65535),rectangle(y: 65535,h: 65535),rectangle(w: 3)] {
            try refusal(update(rect), afterHello: true, error: .bounds)
        }
        for count in [1025,65535] {
            try refusal(Data([0,0] + be16(count)), afterHello: true, error: .bounds)
        }
        var d = try initialized()
        let rect = rectangle(w: 1,pixels: [9,8,7,0])
        let events = try d.consume(update(Data(repeating: 0, count: 0), count: 1024) +
            (0..<1024).reduce(into: Data()) { data, _ in data.append(rect) }, nowNanoseconds: 0)
        XCTAssertEqual(frames(events).first, Data([9,8,7,255,0,0,0,255]))
    }

    func testUpdateByteBudgetBeforeBody() throws {
        var d = try initialized(w: 4096,h: 1024)
        let rect = rectangle(w: 4096,h: 1024,pixels: [])
        // First rectangle fits; second header would exceed the total update
        // budget even though both individually fit the frame and input budget.
        _ = try d.consume(Data([0,0,0,2]) + rect, nowNanoseconds: 0)
        _ = try d.consume(Data(repeating: 17,count: 16_777_216), nowNanoseconds: 1)
        XCTAssertThrowsError(try d.consume(rect, nowNanoseconds: 2)) {
            XCTAssertEqual($0 as? RFBError, .bounds)
        }
    }

    func testInputBudget() throws {
        var d = RestrictedRFBDecoder()
        XCTAssertThrowsError(try d.consume(Data(repeating: 0,count: RFBLimits.bufferedBytes + 1), nowNanoseconds: 0)) {
            XCTAssertEqual($0 as? RFBError, .bounds)
        }
        var partial = try initialized(w: 4096,h: 1024)
        _ = try partial.consume(update(rectangle(w: 4096,h: 1024,pixels: [])), nowNanoseconds: 0)
        _ = try partial.consume(Data(repeating: 0,count: 1024), nowNanoseconds: 1)
        XCTAssertThrowsError(try partial.consume(Data(repeating: 0,count: RFBLimits.bufferedBytes), nowNanoseconds: 2))
    }

    func testTimeoutsAndClock() throws {
        var d = RestrictedRFBDecoder()
        _ = try d.consume(Data(),nowNanoseconds: 0)
        XCTAssertThrowsError(try d.consume(Data(),nowNanoseconds: 10_000_000_000)) { XCTAssertEqual($0 as? RFBError,.timeout) }
        var total = RestrictedRFBDecoder()
        for (i,b) in Array("RFB 003.008\n".utf8).prefix(6).enumerated() {
            _ = try total.consume(Data([b]),nowNanoseconds: UInt64(i) * 5_000_000_000)
        }
        XCTAssertThrowsError(try total.consume(Data(),nowNanoseconds: 30_000_000_000)) { XCTAssertEqual($0 as? RFBError,.timeout) }
        var stalled = try initialized()
        _ = try stalled.consume(Data([0,0]),nowNanoseconds: 1)
        XCTAssertThrowsError(try stalled.consume(Data(),nowNanoseconds: 10_000_000_001))
        var clock = RestrictedRFBDecoder()
        _ = try clock.consume(Data(),nowNanoseconds: 10)
        XCTAssertThrowsError(try clock.consume(Data(),nowNanoseconds: 9)) { XCTAssertEqual($0 as? RFBError,.clock) }
        var edge = RestrictedRFBDecoder()
        _ = try edge.consume(Data(),nowNanoseconds: UInt64.max - 1)
        _ = try edge.consume(Data(),nowNanoseconds: UInt64.max)
    }

    func testDemandAndQueueExhaustion() throws {
        var d = try initialized()
        XCTAssertTrue(sends(try d.consume(Data(),nowNanoseconds: 1)).isEmpty)
        let result = try d.consume(update(),nowNanoseconds: 2)
        XCTAssertEqual(frames(result).count,1)
        XCTAssertTrue(sends(result).isEmpty)
        XCTAssertEqual(sends(try d.consume(Data(),nowNanoseconds: 3)),[Data([3,1,0,0,0,0,0,2,0,1])])
        // Extra frames cannot accumulate: reject the second unsolicited update,
        // a stricter bound than the declared two-frame queue ceiling.
        try refusal(update() + update() + update(),afterHello: true,error: .unsolicited)
        var empty = try initialized()
        XCTAssertEqual(frames(try empty.consume(Data([0,0,0,0]),nowNanoseconds: 0)).count,1)
    }

    func testWrongPhaseDuplicateAndTrailing() throws {
        try refusal(update() + hello(),error: .version)
        try refusal(hello(),afterHello: true,error: .message)
        try refusal(update() + Data([255]),afterHello: true,error: .message)
        try refusal(Data([0,1,0,0]),afterHello: true,error: .message)
        var d = RestrictedRFBDecoder()
        _ = try d.consume(Data("RFB 003.008\n".utf8),nowNanoseconds: 0)
        _ = try d.consume(Data("RFB 003.008\n".utf8),nowNanoseconds: 0)
        // In this phase an R byte is a count (82), not an identifiable banner;
        // EOF must still reject the incomplete offered-security list.
        XCTAssertThrowsError(try d.finish())
    }

    func testResetAndImmutableFrames() throws {
        var d = try initialized()
        let first = frames(try d.consume(update(),nowNanoseconds: 0))[0]
        _ = try d.consume(Data(),nowNanoseconds: 1)
        let second = frames(try d.consume(update(rectangle(pixels: [9,9,9,0,8,8,8,0])),nowNanoseconds: 2))[0]
        XCTAssertEqual(first,Data([3,2,1,255,6,5,4,255]))
        XCTAssertEqual(second,Data([9,9,9,255,8,8,8,255]))
        d.reset()
        _ = try d.consume(hello(w: 1,h: 1),nowNanoseconds: 0)
        XCTAssertEqual(frames(try d.consume(update(rectangle(w: 1,pixels: [7,6,5,4])),nowNanoseconds: 0)),[Data([7,6,5,255])])
        XCTAssertEqual(first,Data([3,2,1,255,6,5,4,255]))
        XCTAssertThrowsError(try d.finish())
        d.reset()
        XCTAssertFalse(try d.consume(hello(),nowNanoseconds: 0).isEmpty)
    }

    func testPartialRectanglesPreserveFrame() throws {
        var d = try initialized(w: 2,h: 2)
        let a = rectangle(x: 1,y: 0,w: 1,h: 1,pixels: [1,2,3,4])
        let b = rectangle(x: 0,y: 1,w: 1,h: 1,pixels: [5,6,7,8])
        let result = try d.consume(update(a + b,count: 2),nowNanoseconds: 0)
        XCTAssertEqual(frames(result),[Data([0,0,0,255,1,2,3,255,5,6,7,255,0,0,0,255])])
    }

    func testAuthenticatedStreamCallerPrecondition() throws {
        // Test-only boundary, NOT a product authority or accepted trust proof.
        // The API deliberately has no "verified=true" authentication shortcut.
        // A consumer must refuse before invoking it if its stream is unverified.
        var invocations = 0
        func feed(_ independentlyVerified: Bool, _ d: inout RestrictedRFBDecoder) throws -> [RFBEvent] {
            guard independentlyVerified else { throw RFBError.security }
            invocations += 1
            return try d.consume(hello(),nowNanoseconds: 0)
        }
        var d = RestrictedRFBDecoder()
        XCTAssertThrowsError(try feed(false,&d))
        XCTAssertEqual(invocations,0)
        XCTAssertFalse(try feed(true,&d).isEmpty)
        XCTAssertEqual(invocations,1)
    }

    func testRetainedFixtureIdentity() throws {
        let path = try XCTUnwrap(ProcessInfo.processInfo.environment["RFB_FIXTURES"])
        let text = try String(contentsOfFile: path + "/raw.hex",encoding: .utf8)
        let wire = Data(try text.split(whereSeparator: { $0.isWhitespace }).map { try XCTUnwrap(UInt8($0,radix: 16)) })
        XCTAssertEqual(wire,hello() + update())
        var d = RestrictedRFBDecoder()
        XCTAssertEqual(frames(try d.consume(wire,nowNanoseconds: 0)),[Data([3,2,1,255,6,5,4,255])])
    }
}
