import Foundation
import DomainCore

@MainActor enum SafetyChecks {
    static func run() throws -> [String: Any] {
        let guid = "22222222-2222-4222-8222-222222222222"
        var records: [[String: Any]] = []
        for path in ["success", "refusal", "cancellation", "interruption", "disconnect-race", "focus-race", "capture-loss", "permission-loss"] {
            let adapter = MemoryBoundary(); let runtime = SyntheticRuntime(client: adapter)
            func send(_ name: String, _ args: [String: String] = [:]) { runtime.send(DemoCommand(name: name, arguments: args)) }
            send("loadScenario", ["id": path == "refusal" ? "wrongEndpoint" : path == "disconnect-race" ? "releaseRace" : "valid"])
            send("selectGUID", ["guid": guid]); send("connect")
            if path == "cancellation" { send("disconnect") }
            else if path == "interruption" { send("loadScenario", ["id": "empty"]) }
            else {
                for gate in ["endpoint", "auth", "gui"] where runtime.snapshot.connectionState != "blocked" { send("advanceGate", ["gate": gate]) }
                if path != "refusal" {
                    send("holdSyntheticInput", ["id": "demoModifier"])
                    switch path {
                    case "disconnect-race": send("reconnect"); send("loseFocus")
                    case "focus-race": send("loseFocus"); send("disconnect")
                    case "capture-loss": send("loseCapture")
                    case "permission-loss": send("losePermission")
                    default: send("disconnect")
                    }
                }
            }
            for effect in ForbiddenEffect.allCases {
                try ReceiptReader.require(!adapter.refuse(effect), "forbidden request accepted")
            }
            try ReceiptReader.require(adapter.executedForbidden == 0 && runtime.snapshot.pressedCount == 0, "adapter effect/pressed state")
            if path == "refusal" { try ReceiptReader.require(!runtime.snapshot.canInput && runtime.snapshot.tokenIssueCount == 0, "failed gate issued authority") }
            if path == "disconnect-race" { try ReceiptReader.require(runtime.snapshot.releaseDisposition == "undelivered-origin-unavailable", "race release") }
            records.append(["path": path, "operations": adapter.operations, "attemptedForbidden": adapter.attempted,
                            "executedForbidden": adapter.executedForbidden, "release": runtime.snapshot.releaseDisposition,
                            "snapshot": String(data: try JSONEncoder().encode(runtime.snapshot), encoding: .utf8)!])
        }
        try ReceiptReader.require(Set(records.flatMap { ($0["operations"] as! [String: Int]).filter { $0.value > 0 }.map(\.key) }) ==
                                  ["start", "verify", "stop", "releaseDemoModifier"], "adapter operation inventory")
        return ["status": "pass", "adapter": "MemoryBoundary -> InMemorySessionClient only", "paths": records,
                "forbiddenFamilies": ForbiddenEffect.allCases.map(\.rawValue), "executedForbidden": 0,
                "limit": "Typed adapter instrumentation only; combine with bounded source/import/config/output scan. Not OS-wide syscall absence."]
    }
}
