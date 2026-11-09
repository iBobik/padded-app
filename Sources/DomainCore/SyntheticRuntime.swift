import Foundation

public struct DemoCommand: Codable, Equatable {
    public var name: String
    public var arguments: [String: String]
    public init(name: String, arguments: [String: String] = [:]) {
        self.name = name; self.arguments = arguments
    }
}

public struct DemoDomain: Codable, Equatable {
    public var guid: String
    public var displayName: String
    public var status: String
    public init(guid: String, displayName: String, status: String) {
        self.guid = guid; self.displayName = displayName; self.status = status
    }
}

public struct DemoSnapshot: Codable, Equatable {
    public var revision: UInt64 = 0
    public var scenario = "valid"
    public var domains: [DemoDomain] = []
    public var selectedGUID: String?
    public var accountState = "ready"
    public var connectionState = "disconnected"
    public var operationState = "idle"
    public var generation: UInt64 = 0
    public var profileID = "standard"
    public var frameWidth = 640
    public var frameHeight = 360
    public var workMarker = "synthetic-work-0"
    public var canPresent = false
    public var canInput = false
    public var tokenIssueCount = 0
    public var pressedCount = 0
    public var releaseDisposition = "none"
    public var diagnostics: [String] = []
}

public enum SyntheticGate: String, Codable, CaseIterable { case endpoint, auth, gui }
public struct SyntheticAuthority: Equatable {
    public let guid: UUID
    public let generation: UInt64
    public let challenge: String
    public init(guid: UUID, generation: UInt64, challenge: String) {
        self.guid = guid; self.generation = generation; self.challenge = challenge
    }
}

/// Exhaustive in-memory effects, not a host-command adapter.
public enum SessionEffect: Equatable {
    case start(SyntheticAuthority)
    case verify(SyntheticGate, SyntheticAuthority)
    case stop(SyntheticAuthority)
    case releaseDemoModifier(SyntheticAuthority)
}

@MainActor public protocol SessionClient: AnyObject {
    func start(_ authority: SyntheticAuthority)
    func verify(_ gate: SyntheticGate, authority: SyntheticAuthority) -> Bool
    func stop()
    func releaseDemoModifier(origin: SyntheticAuthority) -> Bool
}

@MainActor public final class InMemorySessionClient: SessionClient {
    public private(set) var effects: [SessionEffect] = []
    private var active: SyntheticAuthority?
    private var nextGate = 0
    public init() {}
    public func start(_ authority: SyntheticAuthority) {
        stop(); active = authority; nextGate = 0; effects.append(.start(authority))
    }
    public func verify(_ gate: SyntheticGate, authority: SyntheticAuthority) -> Bool {
        guard authority == active, nextGate < 3, SyntheticGate.allCases[nextGate] == gate else { return false }
        effects.append(.verify(gate, authority)); nextGate += 1; return true
    }
    public func stop() {
        if let active { effects.append(.stop(active)) }
        active = nil; nextGate = 0
    }
    public func releaseDemoModifier(origin: SyntheticAuthority) -> Bool {
        guard origin == active, nextGate == 3 else { return false }
        effects.append(.releaseDemoModifier(origin)); return true
    }
}

public struct MappedPoint: Equatable { public let x: Int; public let y: Int }
public enum SyntheticGeometry {
    public static func validFrame(width: Int, height: Int) -> Bool {
        width > 0 && height > 0 && width <= 16_384 && height <= 16_384 && width <= 67_108_864 / height
    }
    /// x/y are desktop points; contentX/Y are monitor-local, top-left coordinates.
    /// Inclusive rectangle corners map to inclusive pixel corners; outside is refused, never clamped.
    public static func map(x: Double, y: Double, originX: Double, originY: Double,
                           contentX: Double, contentY: Double, contentWidth: Double, contentHeight: Double,
                           frameWidth: Int, frameHeight: Int) -> MappedPoint? {
        let values = [x, y, originX, originY, contentX, contentY, contentWidth, contentHeight]
        guard values.allSatisfy({ $0.isFinite }), contentWidth > 0, contentHeight > 0,
              validFrame(width: frameWidth, height: frameHeight) else { return nil }
        let left = originX + contentX, top = originY + contentY
        let right = left + contentWidth, bottom = top + contentHeight
        guard [left, top, right, bottom].allSatisfy({ $0.isFinite }), right > left, bottom > top,
              x >= left, x <= right, y >= top, y <= bottom else { return nil }
        let px = ((x - left) / contentWidth * Double(frameWidth - 1)).rounded(.down)
        let py = ((y - top) / contentHeight * Double(frameHeight - 1)).rounded(.down)
        guard px.isFinite, py.isFinite, px >= 0, py >= 0,
              px < Double(frameWidth), py < Double(frameHeight) else { return nil }
        return MappedPoint(x: Int(px), y: Int(py))
    }
}

@MainActor public final class SyntheticRuntime {
    public static let scenarios = ["valid", "empty", "malformedFixture", "wrongEndpoint", "authRejected",
        "unknownGUI", "replayedGUI", "changedGUID", "staleGeneration", "outOfOrder", "invalidDimensions",
        "negativeOrigin", "releaseRace"]
    public private(set) var snapshot = DemoSnapshot()
    private let client: any SessionClient
    private var authority: SyntheticAuthority?
    private var heldOrigin: SyntheticAuthority?
    private var nextGate = 0
    private var overlay = false
    private var generationClock: UInt64 = 0
    private var focused = true, captured = true, permitted = true
    private let firstGUID = "22222222-2222-4222-8222-222222222222"
    private let secondGUID = "33333333-3333-4333-8333-333333333333"

    public convenience init() { self.init(client: InMemorySessionClient()) }
    public init(client: any SessionClient) { self.client = client; load("valid") }

    private func note(_ code: String) { snapshot.diagnostics.append(code) }
    private func release() {
        if let origin = heldOrigin {
            snapshot.releaseDisposition = client.releaseDemoModifier(origin: origin) ? "delivered-to-origin" : "undelivered-origin-unavailable"
            note("INPUT_RELEASE:\(snapshot.releaseDisposition):generation=\(origin.generation)")
        }
        heldOrigin = nil; snapshot.pressedCount = 0
    }
    private func invalidate(code: String, stopFirst: Bool = false) {
        if stopFirst { client.stop() }
        release(); client.stop(); authority = nil; nextGate = 0
        snapshot.canPresent = false; snapshot.canInput = false
        snapshot.connectionState = "blocked"; snapshot.operationState = "refused"
        note(code)
    }
    private func load(_ id: String) {
        client.stop(); release()
        let revision = snapshot.revision
        snapshot = DemoSnapshot(); snapshot.revision = revision
        snapshot.scenario = id; snapshot.generation = generationClock
        authority = nil; nextGate = 0; overlay = false
        focused = true; captured = true; permitted = true
        if id == "empty" { snapshot.accountState = "absent" }
        else if id == "malformedFixture" {
            snapshot.accountState = "invalid"; note("FIXTURE_MALFORMED")
        } else {
            snapshot.domains = [firstGUID, secondGUID].map {
                DemoDomain(guid: $0, displayName: "SYNTHETIC Žluťoučký 🧪", status: "ready")
            }
        }
        if id == "invalidDimensions" { snapshot.frameWidth = 0 }
        if id == "negativeOrigin" { note("GEOMETRY_NEGATIVE_ORIGIN:originX=-1920:originY=-1080") }
        note("SYNTHETIC_ONLY:no-authentication-authority")
    }
    private func begin() {
        guard let selected = snapshot.selectedGUID, let guid = UUID(uuidString: selected),
              snapshot.domains.contains(where: { $0.guid == selected && $0.status == "ready" }) else {
            invalidate(code: "NO_VALID_SELECTION"); return
        }
        guard generationClock < UInt64.max else { invalidate(code: "GENERATION_EXHAUSTED"); return }
        generationClock += 1; snapshot.generation = generationClock
        let value = SyntheticAuthority(guid: guid, generation: generationClock,
                                       challenge: "synthetic-challenge-\(generationClock)-\(selected)")
        authority = value; nextGate = 0
        snapshot.canPresent = false; snapshot.canInput = false
        snapshot.connectionState = "pendingEndpoint"; snapshot.operationState = "connecting"
        focused = true; captured = true; permitted = true
        client.start(value); note("CHALLENGE:\(value.challenge)")
    }
    private func advance(_ gate: SyntheticGate, evidence: SyntheticAuthority) {
        guard let authority, evidence.guid == authority.guid else { invalidate(code: "GUID_MISMATCH"); return }
        guard evidence.generation == authority.generation else { invalidate(code: "STALE_GENERATION"); return }
        guard evidence.challenge == authority.challenge else { invalidate(code: "CHALLENGE_MISMATCH"); return }
        guard nextGate < 3 else { invalidate(code: "REPLAYED_EVIDENCE"); return }
        guard SyntheticGate.allCases[nextGate] == gate else { invalidate(code: "OUT_OF_ORDER"); return }
        let failures: [String: (SyntheticGate, String)] = [
            "wrongEndpoint": (.endpoint, "WRONG_ENDPOINT"), "authRejected": (.auth, "AUTH_REJECTED"),
            "unknownGUI": (.gui, "UNKNOWN_GUI"), "replayedGUI": (.gui, "REPLAYED_GUI"),
            "changedGUID": (.gui, "GUID_MISMATCH"), "staleGeneration": (.gui, "STALE_GENERATION"),
            "outOfOrder": (.endpoint, "OUT_OF_ORDER"),
        ]
        if let failure = failures[snapshot.scenario], failure.0 == gate {
            invalidate(code: failure.1); return
        }
        guard client.verify(gate, authority: evidence) else { invalidate(code: "CLIENT_REFUSED"); return }
        nextGate += 1; note("GATE_CLEARED:\(gate.rawValue)")
        snapshot.connectionState = nextGate == 1 ? "pendingAuth" : "pendingGUI"
        if nextGate == 3 {
            guard SyntheticGeometry.validFrame(width: snapshot.frameWidth, height: snapshot.frameHeight) else {
                invalidate(code: "INVALID_DIMENSIONS"); return
            }
            snapshot.connectionState = "verified"; snapshot.operationState = "idle"
            snapshot.canPresent = true; snapshot.canInput = focused && captured && permitted
            snapshot.tokenIssueCount += 1
            note("NONAUTHENTICATING_TOKEN_ISSUED")
        }
    }

    public func send(_ command: DemoCommand) {
        snapshot.revision += 1
        let a = command.arguments
        let expected: [String: Set<String>] = [
            "loadScenario": ["id"], "selectGUID": ["guid"], "connect": [], "advanceGate": ["gate"],
            "disconnect": [], "reconnect": [], "setProfile": ["id"], "toggleOverlay": [],
            "changeWork": ["marker"], "mapPoint": ["x", "y", "originX", "originY", "contentX", "contentY", "contentWidth", "contentHeight"],
            "holdSyntheticInput": ["id"], "loseFocus": [], "loseCapture": [], "losePermission": [],
            "injectEvidence": ["guid", "generation", "gate", "challenge"],
        ]
        guard let keys = expected[command.name], Set(a.keys) == keys else {
            invalidate(code: "INVALID_COMMAND_ARGUMENTS"); return
        }
        switch command.name {
        case "loadScenario":
            guard let id = a["id"], Self.scenarios.contains(id) else { invalidate(code: "INVALID_SCENARIO"); return }
            load(id)
        case "selectGUID":
            guard let raw = a["guid"], let guid = UUID(uuidString: raw),
                  snapshot.domains.contains(where: { $0.guid == guid.uuidString }) else {
                invalidate(code: "INVALID_GUID"); return
            }
            if snapshot.selectedGUID != guid.uuidString {
                release(); client.stop(); authority = nil; nextGate = 0
                snapshot.canPresent = false; snapshot.canInput = false
                snapshot.connectionState = "disconnected"; snapshot.operationState = "idle"
                snapshot.selectedGUID = guid.uuidString
            }
        case "connect":
            if authority != nil { note("DUPLICATE_CONNECT_NOOP") } else { begin() }
        case "reconnect":
            // releaseRace specifically loses transport before local focus/held-state cleanup.
            if snapshot.scenario == "releaseRace" { client.stop() }
            release(); client.stop(); authority = nil; begin()
        case "disconnect":
            client.stop(); release(); authority = nil; nextGate = 0
            snapshot.canPresent = false; snapshot.canInput = false
            snapshot.connectionState = "disconnected"; snapshot.operationState = "idle"
            note("DISCONNECTED")
        case "advanceGate":
            guard let raw = a["gate"], let gate = SyntheticGate(rawValue: raw), let authority else {
                invalidate(code: "NO_PENDING_GATE"); return
            }
            advance(gate, evidence: authority)
        case "injectEvidence":
            guard let raw = a["guid"], let guid = UUID(uuidString: raw),
                  let generationText = a["generation"], !generationText.isEmpty,
                  generationText.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }), let generation = UInt64(generationText),
                  let gateText = a["gate"], let gate = SyntheticGate(rawValue: gateText),
                  let challenge = a["challenge"], !challenge.isEmpty else {
                invalidate(code: "MALFORMED_EVIDENCE"); return
            }
            advance(gate, evidence: SyntheticAuthority(guid: guid, generation: generation, challenge: challenge))
        case "setProfile":
            guard let id = a["id"], ["standard", "detail"].contains(id) else { invalidate(code: "INVALID_PROFILE"); return }
            // Saved before presentation; no live framebuffer renegotiation.
            guard authority == nil else { invalidate(code: "PROFILE_REQUIRES_DISCONNECT"); return }
            snapshot.profileID = id
            snapshot.frameWidth = snapshot.scenario == "invalidDimensions" ? 0 : (id == "standard" ? 640 : 1280)
            snapshot.frameHeight = id == "standard" ? 360 : 720
        case "toggleOverlay": overlay.toggle(); note("OVERLAY:\(overlay ? "shown" : "hidden"):FRAME_UNCHANGED")
        case "changeWork":
            guard let marker = a["marker"], !marker.isEmpty, marker.utf8.count <= 100,
                  marker.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) else {
                invalidate(code: "INVALID_WORK_MARKER"); return
            }
            snapshot.workMarker = marker
        case "mapPoint":
            let k = ["x", "y", "originX", "originY", "contentX", "contentY", "contentWidth", "contentHeight"]
            let v = k.compactMap { key -> Double? in
                guard let text = a[key],
                      text.range(of: "^[+-]?(?:[0-9]+(?:\\.[0-9]*)?|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?$", options: .regularExpression) != nil,
                      let number = Double(text), number.isFinite else { return nil }
                return number
            }
            guard snapshot.canInput, v.count == 8, let mapped = SyntheticGeometry.map(
                x: v[0], y: v[1], originX: v[2], originY: v[3], contentX: v[4], contentY: v[5],
                contentWidth: v[6], contentHeight: v[7], frameWidth: snapshot.frameWidth, frameHeight: snapshot.frameHeight) else {
                note("MAP_REFUSED"); return
            }
            note("MAP_RESULT:x=\(mapped.x):y=\(mapped.y)")
        case "holdSyntheticInput":
            guard a["id"] == "demoModifier", snapshot.canInput, let authority else {
                invalidate(code: "INPUT_GATE_REFUSED"); return
            }
            heldOrigin = authority; snapshot.pressedCount = 1; snapshot.releaseDisposition = "held"
        case "loseFocus", "loseCapture", "losePermission":
            if command.name == "loseFocus" { focused = false }
            if command.name == "loseCapture" { captured = false }
            if command.name == "losePermission" { permitted = false }
            release(); snapshot.canInput = false; note("INPUT_GATE_LOST:\(command.name)")
        default: invalidate(code: "UNKNOWN_COMMAND")
        }
    }
}
