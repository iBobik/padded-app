import Foundation
import Darwin
import CoreGraphics
import XCTest
@testable import ProductCore
import ProductDemo

// Self-process diagnostics only. These values include XCTest/Swift/CF/CG,
// stacks, mappings, allocator bookkeeping and caches, not just owned payload.
enum AllocationObservation {
    static func sample(_ stage: String) throws {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { throw ProductError.unavailableTransport }
        var usage = rusage()
        guard getrusage(RUSAGE_SELF, &usage) == 0 else { throw ProductError.unavailableTransport }
        let budget = PayloadBudget.snapshot
        let record: [String: Any] = [
            "stage": stage, "units": "bytes (Darwin)",
            "resident": info.resident_size, "residentPeak": info.resident_size_peak,
            "physicalFootprint": info.phys_footprint, "maxRSS": usage.ru_maxrss,
            "ownedRawBytes": Dictionary(uniqueKeysWithValues: PayloadPartition.allCases.map { ($0.rawValue, budget.rawLive[$0, default: 0]) }),
            "admittedBytes": Dictionary(uniqueKeysWithValues: PayloadPartition.allCases.map { ($0.rawValue, budget.live[$0, default: 0]) }),
            "limits": "Self process, not system/GPU/WindowServer accounting or an opaque-framework hard ceiling; RSS minus payload is not exact overhead."
        ]
        print("T005-ALLOCATION " + String(decoding: try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]), as: UTF8.self))
    }
}

extension ProductTests {
    func testAggregateBuilderAdmissionBeforeConstruction() async throws {
        await tick(100_000_000)
        let target = target()
        let binding = Binding(targetID: target.id, targetRevision: target.revision, generation: 1)
        let before = PayloadBudget.snapshot
        let available = PayloadPartition.json.limit - before.live[.json, default: 0]
        var full: PayloadBytes? = try PayloadBytes(count: available, partition: .json) { _ in }
        let entries = WireConstruction.admittedBodies, allocations = PayloadBudget.snapshot.allocations
        let lazy = binding.wire
        XCTAssertEqual(PayloadBudget.snapshot.allocations, allocations)
        XCTAssertThrowsError(try target.request(binding))
        XCTAssertEqual(WireConstruction.admittedBodies, entries, "native request body ran before aggregate admission")
        XCTAssertEqual(PayloadBudget.snapshot.allocations, allocations)
        XCTAssertThrowsError(try lazy.data())
        XCTAssertEqual(PayloadBudget.snapshot.allocations, allocations, "lazy Binding allocated output before credit")
        full = nil
        let encoded = try binding.wire.data()
        XCTAssertEqual(try Binding(WireValue.parse(encoded)), binding)
        XCTAssertEqual(try binding.wire.object(["targetID", "targetRevision", "instanceID", "generation"])["targetID"]!.string(), binding.targetID.uuidString)
        XCTAssertNoThrow(try SessionRequest(target.request(binding)))
        try WireConstruction.perform {
            for revision in [UInt64(1), UInt64.max] {
                let value = Binding(targetID: binding.targetID, targetRevision: revision,
                                    instanceID: binding.instanceID, generation: UInt64.max)
                let explicit = WireValue.object(["targetID": .string(value.targetID.uuidString),
                    "targetRevision": .number(String(value.targetRevision)), "instanceID": .string(value.instanceID.uuidString),
                    "generation": .number(String(value.generation))])
                XCTAssertEqual(try value.wire.data(), try explicit.data(), "public Binding wire bytes changed")
            }
        }
        withExtendedLifetime(full) {}
    }

    func testNativeRepresentationLayoutsAndSmallDataLifetime() throws {
        try WireConstruction.perform {
            let samples = [String(repeating: "x", count: 4096), String(repeating: "é😀", count: 682), ""]
            for text in samples {
                let data = try WireValue.object(["text": .string(text)]).data()
                let shape = try data.withUnsafeBytes { try NativeWireShape.scan($0) }
                let parsed = try WireValue.parse(data).object(["text"])
                XCTAssertEqual(try parsed["text"]!.string(), text)
                XCTAssertGreaterThanOrEqual(shape.textBytes * 4, text.utf8.count + text.utf16.count * 2)
                XCTAssertLessThanOrEqual(text.utf8.count, 4096)
            }
            var dictionary: [String: WireValue] = [:]
            for index in 0..<20 {
                dictionary["key-\(index)"] = .number(String(index))
                XCTAssertLessThanOrEqual(dictionary.capacity, 64)
            }
            let array = [UInt8](repeating: 0, count: 4098)
            XCTAssertLessThanOrEqual(array.capacity, 8192)
            print("T005-NATIVE-LAYOUT " + String(decoding: try JSONSerialization.data(withJSONObject: [
                "wireStride": MemoryLayout<WireValue>.stride, "stringStride": MemoryLayout<String>.stride,
                "dictionaryStride": MemoryLayout<[String: WireValue]>.stride, "dictionaryCapacityAt20": dictionary.capacity,
                "utf8ArrayCapacityAt4098": array.capacity, "builderReservation": NativeWireShape.construction.reservation,
                "bindingStride": MemoryLayout<Binding>.stride, "dataStride": MemoryLayout<Data>.stride
            ], options: [.sortedKeys]), as: UTF8.self))
        }
        let initial = PayloadBudget.snapshot
        var tiny: Data? = try WireValue.bool(true).data()
        XCTAssertGreaterThanOrEqual(tiny!.count, 16)
        XCTAssertEqual(try WireValue.parse(tiny!).bool(), true)
        XCTAssertGreaterThan(PayloadBudget.snapshot.rawLive[.json, default: 0], initial.rawLive[.json, default: 0])
        tiny = nil
        XCTAssertEqual(PayloadBudget.snapshot.rawLive, initial.rawLive)
    }

    func testRendererSharingAndMeasuredPlatformOverhead() async throws {
        await tick(100_000_000)
        try AllocationObservation.sample("renderer-baseline")
        let initial = PayloadBudget.snapshot
        let ownership = RendererOwnership.snapshot
        try autoreleasepool {
            let resources = SurfaceResources()
            var source: OwnedFrame? = try DemoTransport.pattern(width: 1024, height: 768)
            var other: OwnedFrame? = try source!.cloned()
            let a = try SurfaceFrame(source!, permit: XCTUnwrap(ProductWorkLimits.frameResources.acquire()), resources: resources)
            let b = try SurfaceFrame(other!, permit: XCTUnwrap(ProductWorkLimits.frameResources.acquire()), resources: resources)
            source = nil; other = nil
            XCTAssertEqual(PayloadBudget.snapshot.rawLive[.frames, default: 0] - initial.rawLive[.frames, default: 0], 6_291_456)
            XCTAssertEqual(PayloadBudget.snapshot.live[.frames, default: 0], PayloadBudget.snapshot.rawLive[.frames, default: 0])
            XCTAssertEqual(RendererOwnership.snapshot.shared - ownership.shared, 2)
            // This is a known owned raster/conversion destination, NOT overhead.
            let output = try PayloadBytes(count: 3_145_728, partition: .workspace) { _ in }
            try autoreleasepool {
                let context = try XCTUnwrap(CGContext(data: output.pointer, width: 1024, height: 768,
                    bitsPerComponent: 8, bytesPerRow: 4096, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue))
                for _ in 0..<8 {
                    XCTAssertTrue(a.draw(in: context, rect: CGRect(x: 0, y: 0, width: 1024, height: 768)))
                    XCTAssertTrue(b.draw(in: context, rect: CGRect(x: 0, y: 0, width: 1024, height: 768)))
                }
                XCTAssertEqual(output.withUnsafeBytes { $0[3] }, 255, "actual raster output is required")
                try AllocationObservation.sample("max-two-images-with-owned-conversion-output")
                resources.revoke()
                XCTAssertFalse(a.hasBacking); XCTAssertFalse(b.hasBacking)
                XCTAssertFalse(a.draw(in: context, rect: CGRect(x: 0, y: 0, width: 1024, height: 768)))
                XCTAssertEqual(PayloadBudget.snapshot.rawLive[.frames, default: 0], initial.rawLive[.frames, default: 0])
                XCTAssertEqual(RendererOwnership.snapshot.released - ownership.released, 2)
                XCTAssertEqual(RendererOwnership.snapshot.mismatches, ownership.mismatches)
                try AllocationObservation.sample("revoked-inputs-output-still-owned")
            }
        }
        XCTAssertEqual(PayloadBudget.snapshot.rawLive, initial.rawLive)
        try AllocationObservation.sample("renderer-terminal")
    }
}
