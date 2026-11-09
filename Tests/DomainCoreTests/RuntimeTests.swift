import XCTest
@testable import DomainCore

final class RuntimeTests: XCTestCase {
    @MainActor private func selected(_ scenario: String = "valid", client: InMemorySessionClient? = nil) -> SyntheticRuntime {
        let runtime = client.map { SyntheticRuntime(client: $0) } ?? SyntheticRuntime()
        runtime.send(.init(name: "loadScenario", arguments: ["id": scenario]))
        if let domain = runtime.snapshot.domains.first {
            runtime.send(.init(name: "selectGUID", arguments: ["guid": domain.guid]))
        }
        return runtime
    }
    @MainActor private func verify(_ runtime: SyntheticRuntime) {
        runtime.send(.init(name: "connect"))
        for gate in SyntheticGate.allCases { runtime.send(.init(name: "advanceGate", arguments: ["gate": gate.rawValue])) }
    }

    func testOrderedGatesIndependentAxesAndDuplicateConnection() async {
        await MainActor.run {
            let client = InMemorySessionClient(), runtime = selected(client: nil)
            let instrumented = selected(client: client)
            instrumented.send(.init(name: "connect"))
            let generation = instrumented.snapshot.generation
            instrumented.send(.init(name: "connect"))
            XCTAssertEqual(instrumented.snapshot.generation, generation)
            XCTAssertEqual(client.effects.filter { if case .start = $0 { return true }; return false }.count, 1)
            XCTAssertEqual(instrumented.snapshot.accountState, "ready")
            XCTAssertEqual(instrumented.snapshot.operationState, "connecting")
            XCTAssertFalse(instrumented.snapshot.canPresent)
            for gate in SyntheticGate.allCases {
                instrumented.send(.init(name: "advanceGate", arguments: ["gate": gate.rawValue]))
                XCTAssertEqual(instrumented.snapshot.tokenIssueCount, gate == .gui ? 1 : 0)
            }
            XCTAssertTrue(instrumented.snapshot.canInput)
            XCTAssertEqual(instrumented.snapshot.operationState, "idle")
            XCTAssertEqual(runtime.snapshot.domains[0].displayName, runtime.snapshot.domains[1].displayName)
            XCTAssertNotEqual(runtime.snapshot.domains[0].guid, runtime.snapshot.domains[1].guid)
        }
    }

    func testScenarioFailureMatrixAndNoTokenAcrossFailedGate() async {
        await MainActor.run {
            let cases = ["wrongEndpoint": "WRONG_ENDPOINT", "authRejected": "AUTH_REJECTED", "unknownGUI": "UNKNOWN_GUI",
                         "replayedGUI": "REPLAYED_GUI", "changedGUID": "GUID_MISMATCH", "staleGeneration": "STALE_GENERATION",
                         "outOfOrder": "OUT_OF_ORDER", "invalidDimensions": "INVALID_DIMENSIONS"]
            for (scenario, cause) in cases {
                let runtime = selected(scenario)
                verify(runtime)
                XCTAssertFalse(runtime.snapshot.canPresent, scenario)
                XCTAssertFalse(runtime.snapshot.canInput, scenario)
                XCTAssertEqual(runtime.snapshot.tokenIssueCount, 0, scenario)
                XCTAssertTrue(runtime.snapshot.diagnostics.contains(cause), scenario)
                XCTAssertEqual(runtime.snapshot.accountState, "ready", scenario)
            }
            for scenario in ["empty", "malformedFixture"] {
                let runtime = selected(scenario); runtime.send(.init(name: "connect"))
                XCTAssertFalse(runtime.snapshot.canPresent)
                XCTAssertNil(runtime.snapshot.selectedGUID)
            }
        }
    }

    func testReconnectProfileOverlayAndRetainedWork() async {
        await MainActor.run {
            let runtime = selected()
            runtime.send(.init(name: "setProfile", arguments: ["id": "detail"]))
            runtime.send(.init(name: "changeWork", arguments: ["marker": "synthetic-drawing-1"]))
            verify(runtime)
            let generation = runtime.snapshot.generation
            runtime.send(.init(name: "toggleOverlay"))
            XCTAssertEqual(runtime.snapshot.frameWidth, 1280)
            XCTAssertEqual(runtime.snapshot.frameHeight, 720)
            runtime.send(.init(name: "reconnect"))
            XCTAssertGreaterThan(runtime.snapshot.generation, generation)
            XCTAssertFalse(runtime.snapshot.canPresent)
            XCTAssertEqual(runtime.snapshot.workMarker, "synthetic-drawing-1")
            XCTAssertEqual(runtime.snapshot.profileID, "detail")
            for gate in SyntheticGate.allCases { runtime.send(.init(name: "advanceGate", arguments: ["gate": gate.rawValue])) }
            XCTAssertTrue(runtime.snapshot.canPresent)
            XCTAssertEqual(runtime.snapshot.tokenIssueCount, 2)
        }
    }

    func testEvidenceBindingsReplayAndMalformedArguments() async {
        await MainActor.run {
            let injected = selected(); injected.send(.init(name: "connect"))
            let challenge = injected.snapshot.diagnostics.last!.replacingOccurrences(of: "CHALLENGE:", with: "")
            for gate in SyntheticGate.allCases {
                injected.send(.init(name: "injectEvidence", arguments: ["guid": injected.snapshot.selectedGUID!,
                    "generation": String(injected.snapshot.generation), "gate": gate.rawValue, "challenge": challenge]))
            }
            XCTAssertTrue(injected.snapshot.canPresent)
            injected.send(.init(name: "reconnect"))
            injected.send(.init(name: "injectEvidence", arguments: ["guid": injected.snapshot.selectedGUID!,
                "generation": String(injected.snapshot.generation - 1), "gate": "endpoint", "challenge": challenge]))
            XCTAssertFalse(injected.snapshot.canPresent)
            XCTAssertTrue(injected.snapshot.diagnostics.contains("STALE_GENERATION"))
            for mutation in ["guid", "generation", "gate", "challenge"] {
                let runtime = selected(); runtime.send(.init(name: "connect"))
                var a = ["guid": runtime.snapshot.selectedGUID!, "generation": String(runtime.snapshot.generation),
                         "gate": "endpoint", "challenge": runtime.snapshot.diagnostics.last!.replacingOccurrences(of: "CHALLENGE:", with: "")]
                a[mutation] = ["guid": "33333333-3333-4333-8333-333333333333", "generation": "0", "gate": "gui", "challenge": "replayed"][mutation]
                runtime.send(.init(name: "injectEvidence", arguments: a))
                XCTAssertFalse(runtime.snapshot.canPresent); XCTAssertEqual(runtime.snapshot.tokenIssueCount, 0)
                XCTAssertEqual(runtime.snapshot.connectionState, "blocked")
            }
            let runtime = selected(); verify(runtime)
            runtime.send(.init(name: "advanceGate", arguments: ["gate": "gui"]))
            XCTAssertTrue(runtime.snapshot.diagnostics.contains("REPLAYED_EVIDENCE"))
            XCTAssertFalse(runtime.snapshot.canInput)
            for command in [DemoCommand(name: "unknown"), .init(name: "connect", arguments: ["extra": "x"]),
                            .init(name: "setProfile"), .init(name: "holdSyntheticInput", arguments: ["id": "realKey"])] {
                runtime.send(command); XCTAssertFalse(runtime.snapshot.canPresent)
            }
            let old = selected(); old.send(.init(name: "connect")); let generation = old.snapshot.generation
            old.send(.init(name: "loadScenario", arguments: ["id": "valid"]))
            old.send(.init(name: "selectGUID", arguments: ["guid": old.snapshot.domains[0].guid]))
            old.send(.init(name: "connect")); XCTAssertGreaterThan(old.snapshot.generation, generation)
            let commands = ["loadScenario", "selectGUID", "connect", "advanceGate", "disconnect", "reconnect", "setProfile",
                "toggleOverlay", "changeWork", "mapPoint", "holdSyntheticInput", "loseFocus", "loseCapture", "losePermission", "injectEvidence"]
            for name in commands {
                let r = selected(); verify(r)
                r.send(.init(name: name, arguments: ["unexpected": "refuse"]))
                XCTAssertFalse(r.snapshot.canPresent, name)
                XCTAssertEqual(r.snapshot.diagnostics.last, "INVALID_COMMAND_ARGUMENTS", name)
            }
        }
    }

    func testInputOriginGenerationAndLossRaces() async {
        await MainActor.run {
            for loss in ["loseFocus", "loseCapture", "losePermission"] {
                let client = InMemorySessionClient(), runtime = selected(client: nil)
                let r = selected(client: client); verify(r)
                r.send(.init(name: "holdSyntheticInput", arguments: ["id": "demoModifier"]))
                r.send(.init(name: loss)); XCTAssertEqual(r.snapshot.pressedCount, 0)
                XCTAssertEqual(r.snapshot.releaseDisposition, "delivered-to-origin")
                XCTAssertFalse(r.snapshot.canInput)
                XCTAssertTrue(r.snapshot.canPresent)
                XCTAssertFalse(runtime.snapshot.canInput)
            }
            let client = InMemorySessionClient(), r = selected("releaseRace", client: nil)
            let race = selected("releaseRace", client: client); verify(race)
            let originGeneration = race.snapshot.generation
            race.send(.init(name: "holdSyntheticInput", arguments: ["id": "demoModifier"]))
            race.send(.init(name: "reconnect")); race.send(.init(name: "loseFocus"))
            XCTAssertEqual(race.snapshot.releaseDisposition, "undelivered-origin-unavailable")
            XCTAssertEqual(race.snapshot.pressedCount, 0)
            XCTAssertGreaterThan(race.snapshot.generation, originGeneration)
            XCTAssertFalse(client.effects.contains { if case .releaseDemoModifier = $0 { return true }; return false })
            verify(r); r.send(.init(name: "holdSyntheticInput", arguments: ["id": "demoModifier"]))
            r.send(.init(name: "disconnect")); r.send(.init(name: "loseFocus"))
            XCTAssertEqual(r.snapshot.releaseDisposition, "undelivered-origin-unavailable")
        }
    }

    func testGeometryCornersNegativeOriginOutsideAndOverflow() {
        func map(_ x: Double, _ y: Double, _ ox: Double = 0, _ oy: Double = 0,
                 _ w: Double = 640, _ h: Double = 360) -> MappedPoint? {
            SyntheticGeometry.map(x: x, y: y, originX: ox, originY: oy, contentX: 0, contentY: 0,
                                  contentWidth: w, contentHeight: h, frameWidth: 640, frameHeight: 360)
        }
        XCTAssertEqual(map(0, 0), MappedPoint(x: 0, y: 0))
        XCTAssertEqual(map(640, 0), MappedPoint(x: 639, y: 0))
        XCTAssertEqual(map(0, 360), MappedPoint(x: 0, y: 359))
        XCTAssertEqual(map(640, 360), MappedPoint(x: 639, y: 359))
        XCTAssertEqual(map(-1920, -1080, -1920, -1080), MappedPoint(x: 0, y: 0))
        XCTAssertEqual(map(-1280, -720, -1920, -1080), MappedPoint(x: 639, y: 359))
        for point in [(-1.0, 0.0), (641, 0), (0, -1), (0, 361), (.nan, 0), (.infinity, 0)] {
            XCTAssertNil(map(point.0, point.1))
        }
        XCTAssertNil(map(0, 0, 0, 0, 0, 360))
        XCTAssertNil(map(0, 0, .greatestFiniteMagnitude, 0, .greatestFiniteMagnitude, 360))
        XCTAssertFalse(SyntheticGeometry.validFrame(width: Int.max, height: Int.max))
        XCTAssertFalse(SyntheticGeometry.validFrame(width: -1, height: 1))
    }

    func testCodableSeamAndNegativeOriginCommand() async throws {
        try await MainActor.run {
            let runtime = selected("negativeOrigin"); verify(runtime)
            runtime.send(.init(name: "mapPoint", arguments: ["x": "-1920", "y": "-1080", "originX": "-1920", "originY": "-1080",
                "contentX": "0", "contentY": "0", "contentWidth": "640", "contentHeight": "360"]))
            XCTAssertEqual(runtime.snapshot.diagnostics.last, "MAP_RESULT:x=0:y=0")
            for invalid in ["nan", "inf", "0x1", "1e9999", " 1", ""] {
                runtime.send(.init(name: "mapPoint", arguments: ["x": invalid, "y": "0", "originX": "0", "originY": "0",
                    "contentX": "0", "contentY": "0", "contentWidth": "640", "contentHeight": "360"]))
                XCTAssertEqual(runtime.snapshot.diagnostics.last, "MAP_REFUSED")
            }
            XCTAssertEqual(try JSONDecoder().decode(DemoSnapshot.self, from: JSONEncoder().encode(runtime.snapshot)), runtime.snapshot)
            let command = DemoCommand(name: "connect")
            XCTAssertEqual(try JSONDecoder().decode(DemoCommand.self, from: JSONEncoder().encode(command)), command)
        }
    }
}
