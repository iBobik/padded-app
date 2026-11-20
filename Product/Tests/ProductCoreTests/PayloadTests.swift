import Foundation
import XCTest
@testable import ProductCore
import ProductDemo

extension ProductTests {
    func testPayloadStorageAdmissionAndAliasLifetime() throws {
        let initial = PayloadBudget.snapshot
        var initialized = false
        XCTAssertThrowsError(try PayloadBytes(count: Int.max, partition: .frames) { _ in initialized = true })
        XCTAssertFalse(initialized)
        XCTAssertEqual(PayloadBudget.snapshot.allocations, initial.allocations)
        var bytes: PayloadBytes? = try PayloadBytes(count: 4096, partition: .frames) { p in
            for i in p.indices { p[i] = UInt8(truncatingIfNeeded: i) }
        }
        weak var owner = bytes
        var alias: Data? = try bytes!.readOnlyData()
        bytes = nil
        XCTAssertNotNil(owner, "Data must retain actual owner/credit until last alias use")
        XCTAssertEqual(PayloadBudget.snapshot.live[.frames, default: 0], initial.live[.frames, default: 0] + 4096)
        XCTAssertEqual(alias![257], 1)
        alias = nil
        XCTAssertNil(owner)
        XCTAssertEqual(PayloadBudget.snapshot.live, initial.live)
        let allocated = PayloadBudget.snapshot.allocations
        XCTAssertThrowsError(try PayloadBytes(count: 4096, partition: .frames) { p in
            p[0] = 77; throw ProductError.invalidFrame
        })
        XCTAssertEqual(PayloadBudget.snapshot.allocations, allocated + 1)
        XCTAssertEqual(PayloadBudget.snapshot.liveBuffers, initial.liveBuffers, "throwing initializer leaked actual allocation")
        XCTAssertEqual(PayloadBudget.snapshot.live, initial.live, "throwing initializer leaked credit")
    }

    func testPayloadMaximumFrameCodecOverlap() throws {
        let initial = PayloadBudget.snapshot
        try autoreleasepool {
            let frame = try OwnedFrame.generate(width: 1024, height: 768) { p in
                for i in p.indices { p[i] = UInt8(truncatingIfNeeded: i &* 31) }
            }
            let binding = Binding(targetID: UUID(), targetRevision: 1, generation: 1)
            let data = try SessionEvent.encodeFrame(binding, frame)
            XCTAssertLessThan(data.count, 6_000_000)
            let event = try SessionEvent(data)
            let decoded = try SessionEvent.frame(event.payload)
            XCTAssertEqual(decoded, frame)
            let current = PayloadBudget.snapshot
            XCTAssertEqual(current.live[.frames, default: 0] - initial.live[.frames, default: 0], 2 * 3_145_728)
            XCTAssertGreaterThanOrEqual(current.live[.json, default: 0] - initial.live[.json, default: 0], data.count * 2)
            XCTAssertGreaterThan(current.zeroCopyExports, initial.zeroCopyExports)
            for partition in PayloadPartition.allCases {
                XCTAssertLessThanOrEqual(current.live[partition, default: 0], partition.limit)
            }
        }
        let final = PayloadBudget.snapshot
        XCTAssertEqual(final.live, initial.live)
        XCTAssertEqual(final.liveBuffers, initial.liveBuffers)
        let before = final.allocations
        XCTAssertThrowsError(try OwnedFrame.generate(width: Int.max, height: 768) { _ in XCTFail("allocation before geometry") })
        XCTAssertThrowsError(try OwnedFrame.generate(width: 1024, height: 769) { _ in XCTFail("allocation before geometry") })
        XCTAssertEqual(PayloadBudget.snapshot.allocations, before)
    }

    func testPayloadPartitionSaturationAndCleanup() async throws {
        // Prior async fixture retirement owns real buffers until its scheduled
        // cancellation completes. Do not reset/recycle their global credits.
        for _ in 0..<200 {
            if PayloadBudget.snapshot.live.values.allSatisfy({ $0 == 0 }) { break }
            await tick(10_000_000)
        }
        let initial = PayloadBudget.snapshot
        XCTAssertEqual(initial.live.values.reduce(0, +), 0)
        var owners: [PayloadBytes] = []
        for partition in PayloadPartition.allCases {
            let size = partition == .ingress ? 4 * 1024 * 1024 : partition.limit
            let chunks = partition.limit / size
            for _ in 0..<chunks {
                owners.append(try PayloadBytes(count: size, partition: partition) { p in
                    p[0] = 17; p[p.count - 1] = 29
                })
            }
            let allocations = PayloadBudget.snapshot.allocations
            XCTAssertThrowsError(try PayloadBytes(count: 64, partition: partition) { _ in XCTFail("over-cap initializer ran") })
            XCTAssertEqual(PayloadBudget.snapshot.allocations, allocations)
        }
        XCTAssertEqual(PayloadBudget.snapshot.live.values.reduce(0, +), 96 * 1024 * 1024)
        XCTAssertEqual(owners.count, 7)
        owners.removeAll()
        XCTAssertEqual(PayloadBudget.snapshot.live, initial.live)
        XCTAssertEqual(PayloadBudget.snapshot.liveBuffers, initial.liveBuffers)
    }

    func testPayloadSpanStrictnessAndSourceIndependence() throws {
        for text in [#"{"bgraBase64":"\q"}"#, #"{"bgraBase64":"\uZZZZ"}"#,
                     #"{"bgraBase64":"\u00ff"}"#] {
            XCTAssertThrowsError(try WireValue.parse(Data(text.utf8)))
        }
        var source = Data(#"{"bgraBase64":"AAECAw=="}"#.utf8)
        var parsed: WireValue? = try WireValue.parse(source)
        source.resetBytes(in: 0..<source.count)
        let object = try parsed!.object(["bgraBase64"])
        var decoded = [UInt8]()
        try Base64Pixels.characters(object["bgraBase64"]!) { decoded.append($0) }
        XCTAssertEqual(decoded, Array("AAECAw==".utf8))
        parsed = nil
        let unicode = try WireValue.parse(Data(#"{"text":"\uD83D\uDE00\/\t"}"#.utf8)).object(["text"])
        XCTAssertEqual(try unicode["text"]!.string(), "😀/\t")
        for text in [#"{"text":"\uD800"}"#, #"{"text":"\uDC00"}"#, #"{"text":"\uD800\u0041"}"#,
                     #"{"text":"\x"}"#, #"{"a":1,"\u0061":2}"#] {
            XCTAssertThrowsError(try WireValue.parse(Data(text.utf8)))
        }
        XCTAssertThrowsError(try WireValue.parse(Data([123, 34, 120, 34, 58, 34, 0xff, 34, 125])))
    }

    func testPayloadExactEnvelopeAdmission() throws {
        let initial = PayloadBudget.snapshot
        try autoreleasepool {
            let frame = try OwnedFrame.generate(width: 1024, height: 768) { p in
                for i in p.indices { p[i] = 255 }
            }
            let binding = Binding(targetID: UUID(), targetRevision: 1, generation: 1)
            let data = try SessionEvent.encodeFrame(binding, frame)
            let exact = try PayloadBytes(count: 6_000_000, partition: .json) { p in
                for i in p.indices { p[i] = 32 }
                data.withUnsafeBytes { source in
                    UnsafeMutableRawBufferPointer(rebasing: p[(p.count - data.count)...]).copyMemory(from: source)
                }
            }
            let event = try SessionEvent(exact.readOnlyData())
            XCTAssertEqual(try event.payload["width"]!.uint(), 1024)
            let oversized = try PayloadBytes(count: 6_000_001, partition: .json) { _ in }
            let over = try oversized.readOnlyData()
            let allocations = PayloadBudget.snapshot.allocations
            XCTAssertThrowsError(try SessionEvent(over))
            XCTAssertEqual(PayloadBudget.snapshot.allocations, allocations, "above-envelope parse allocated before refusal")
            withExtendedLifetime(event) {}
        }
        XCTAssertEqual(PayloadBudget.snapshot.live, initial.live)
        XCTAssertEqual(PayloadBudget.snapshot.liveBuffers, initial.liveBuffers)
    }

    func testPayloadExhaustionCannotPreventRetirement() async throws {
        let demo = DemoTransport()
        let controller = ProductController(surfaceVerifier: { _ in demo.surfaceVerifier }) { _ in demo }
        try controller.save(target()); controller.connect()
        await tick(650_000_000)
        XCTAssertEqual(controller.state, "connected")
        controller.focus(app: true, key: true, viewport: true, settled: true, editor: false)
        XCTAssertTrue(controller.canInput)
        let available = PayloadPartition.json.limit - PayloadBudget.snapshot.live[.json, default: 0]
        var full: PayloadBytes? = try PayloadBytes(count: available, partition: .json) { _ in }
        controller.cancel()
        XCTAssertNil(controller.frame); XCTAssertFalse(controller.canInput)
        for _ in 0..<200 {
            if controller.retiredCount == 1 { break }
            await tick(10_000_000)
        }
        XCTAssertEqual(controller.retiredCount, 1, "retirement must not allocate another Binding/JSON message")
        full = nil
        controller.connect(); await tick(650_000_000)
        XCTAssertEqual(controller.state, "connected", "actual old demo surface must retire even on exhausted JSON capacity")
        controller.cancel()
        withExtendedLifetime(full) {}
    }
}
