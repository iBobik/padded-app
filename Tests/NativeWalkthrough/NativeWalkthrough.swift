import AppKit
import Foundation
import DomainCore

@MainActor final class NativeWalkthrough {
    unowned let app: AppController
    let output: URL
    var steps: [[String: Any]] = []
    var actions: [[String: Any]] = []
    var currentStep = "startup"
    let first = "22222222-2222-4222-8222-222222222222"
    let second = "33333333-3333-4333-8333-333333333333"
    init(controller: AppController, output: URL) { app = controller; self.output = output }
    func pause(_ seconds: Double = 0.08) async throws {
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        if let failure = app.nativeFailure { throw EvidenceError.invalid(failure) }
    }
    func wait(_ predicate: () -> Bool, _ reason: String) async throws {
        for _ in 0..<150 { if predicate() { return }; try await pause(0.1) }
        throw EvidenceError.invalid(reason)
    }
    func find(_ view: NSView, _ id: String) -> NSButton? {
        if let b = view as? NSButton, b.identifier?.rawValue == id || (b as? OwnedDemoButton)?.controlID == id { return b }
        for child in view.subviews { if let b = find(child, id) { return b } }
        return nil
    }
    func click(_ id: String, in window: NSWindow) async throws {
        currentStep = "click-\(id)"
        window.makeKeyAndOrderFront(nil)
        try await wait({ window.isOnActiveSpace }, "own window not on active Space: \(id)")
        window.contentView!.layoutSubtreeIfNeeded(); window.contentView!.displayIfNeeded()
        guard let b = find(window.contentView!, id), b.isEnabled, !b.isHiddenOrHasHiddenAncestor, let parent = b.superview,
              let hit = b.hitTest(b.convert(NSPoint(x: b.bounds.midX, y: b.bounds.midY), to: parent)),
              hit === b || hit.isDescendant(of: b) else { throw EvidenceError.invalid("rendered enabled hitTest control missing: \(id)") }
        actions.append(["id": id, "title": b.title, "windowNumber": window.windowNumber,
                        "frame": NSStringFromRect(b.frame), "method": "own NSButton hitTest/performClick target-action"])
        b.performClick(nil); try await pause()
    }
    func saveJSON(_ value: Any, _ name: String) throws {
        try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]).write(to: output.appendingPathComponent(name), options: .withoutOverwriting)
    }
    func capture(_ window: NSWindow, surface: String, sc: [String], step: String) throws {
        currentStep = step
        try ReceiptReader.require(Thread.isMainThread && window.isVisible, "native main-thread/visible window")
        let view = window.contentView!; view.layoutSubtreeIfNeeded(); view.display()
        if window === app.diagnostics {
            for label in [app.diagnosticState, app.evidenceText] {
                let textBounds = label.attributedStringValue.boundingRect(
                    with: NSSize(width: label.bounds.width, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading])
                try ReceiptReader.require(textBounds.height <= label.bounds.height, "diagnostic text clipped; missing visible evidence")
            }
        }
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw EvidenceError.invalid("own bitmap unavailable") }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let bytes = bitmap.bitmapData, bitmap.pixelsWide > 0, bitmap.pixelsHigh > 0 else {
            throw EvidenceError.invalid("blank/uncompleted render")
        }
        var colors = Set<UInt8>()
        for byte in UnsafeBufferPointer(start: bytes, count: bitmap.bytesPerRow * bitmap.pixelsHigh) {
            colors.insert(byte)
            if colors.count > 8 { break } // Same nonuniform predicate; stop once it is proven.
        }
        guard colors.count > 8, let data = bitmap.representation(using: .png, properties: [:]) else {
            throw EvidenceError.invalid("blank/uncompleted render")
        }
        let name = String(format: "%04d", steps.count) + "-" + step + ".png"
        try data.write(to: output.appendingPathComponent(name), options: .withoutOverwriting)
        let state = try JSONSerialization.jsonObject(with: JSONEncoder().encode(app.snapshot))
        let session = app.snapshot.selectedGUID.flatMap { app.sessions[$0] }
        let actualSessionWindows = NSApplication.shared.windows.filter { w in app.sessions.values.contains { $0.window === w } }
        try ReceiptReader.require(actualSessionWindows.count == app.sessions.count &&
                                  actualSessionWindows.filter(\.isVisible).count <= 1, "actual NSApplication session window inventory/flood")
        steps.append(["surface": surface, "criteria": sc, "step": step, "image": name, "imageSHA256": ReceiptReader.hash(data),
                      "snapshot": state, "windowNumber": window.windowNumber, "windowFrame": NSStringFromRect(window.frame),
                      "contentBounds": NSStringFromRect(view.bounds), "backingScale": window.backingScaleFactor,
                      "sessionWindowCount": actualSessionWindows.count, "visibleSessionWindowCount": actualSessionWindows.filter(\.isVisible).count,
                      "frameBounds": session.map { NSStringFromRect($0.frameView.frame) } ?? "none",
                      "frameTransform": "fixed 640x360 view; top-left pixel mapping uses validated snapshot dimensions",
                      "frameDraws": session?.frameView.drawCount ?? 0, "firstFrames": session?.frameView.firstFrames ?? [],
                      "diagnosticsVisible": window === app.diagnostics ? app.diagnosticState.stringValue : "see own-view bitmap",
                      "evidenceVisible": window === app.diagnostics ? app.evidenceText.stringValue : "not this surface",
                      "evidenceRed": window === app.diagnostics && app.evidenceText.textColor == .systemRed])
    }
    func overview(_ step: String) throws { try capture(app.overview, surface: "Synthetic domain overview", sc: ["SC1"], step: step) }
    func diagnostic(_ step: String) throws { try capture(app.diagnostics, surface: "Synthetic safety diagnostics", sc: ["SC3", "SC5"], step: step) }
    func viewport(_ step: String) throws { try capture(session.window, surface: "Synthetic session viewport", sc: ["SC2"], step: step) }
    var session: SessionSurface { app.sessions[app.snapshot.selectedGUID!]! }
    func scenario(_ name: String) async throws {
        try await click("scenario-\(name)", in: app.overview)
        try ReceiptReader.require(app.loading && app.snapshot.domains.isEmpty && !app.snapshot.canPresent, "loading stale authority")
        try overview("loading-\(name)")
        try await wait({ !app.loading }, "fixture loading timeout")
        try await pause()
    }
    func connect(_ guid: String? = nil) async throws {
        if let guid { try await click("select-\(guid)", in: app.overview) }
        try await click("connect", in: app.overview)
        try await wait({ self.session.settled && !self.session.transitioning }, "fullscreen before first frame")
        try await pause(0.25)
        try ReceiptReader.require(!app.snapshot.canPresent && session.frameView.snapshot == nil, "early trusted frame")
    }
    func gates() async throws {
        for gate in ["endpoint", "auth", "gui"] where app.snapshot.connectionState != "blocked" {
            try await click("gate-\(gate)", in: session.window)
            try viewport("gate-\(gate)-\(app.snapshot.scenario)")
        }
    }
    func exitFullscreen() async throws {
        if session.window.styleMask.contains(.fullScreen) {
            try await click("exit-fullscreen", in: session.window)
            try await wait({ !self.session.transitioning && !self.session.window.styleMask.contains(.fullScreen) }, "fullscreen exit completion")
            try await pause(0.25)
        }
    }
    func checkConsumerSchema(_ url: URL) throws {
        let original = try ReceiptReader.load(url)
        var records: [[String: String]] = []
        func check(_ id: String, changes: ([String: Any]) -> [String: Any], accepted: Bool) throws {
            let data = try JSONSerialization.data(withJSONObject: changes(original.value))
            do {
                _ = try ReceiptReader.decode(data, at: url)
                try ReceiptReader.require(accepted, "consumer accepted invalid schema control: \(id)")
                records.append(["id": id, "observed": "accepted metadata", "result": "pass"])
            } catch {
                if accepted { throw error }
                // Do not catch our own assertion as an expected refusal.
                if String(describing: error).contains("consumer accepted invalid") { throw error }
                records.append(["id": id, "observed": "refused metadata", "result": "pass"])
            }
        }
        try check("valid-blocked-zero-observations", changes: { value in
            var v = value; v["status"] = "blocked"; v["cases"] = [[String: String]](); return v
        }, accepted: true)
        try check("invalid-green-zero-observations", changes: { value in
            var v = value; v["cases"] = [[String: String]](); return v
        }, accepted: false)
        try check("valid-whole-second-RFC3339", changes: { value in
            var v = value; v["startedAt"] = "2026-11-09T00:00:00Z"; v["finishedAt"] = "2026-11-09T00:00:01Z"; return v
        }, accepted: true)
        try check("invalid-local-model-upstream-claim", changes: { value in
            var v = value; v["upstreamExecuted"] = true; return v
        }, accepted: false)
        try check("reviewed-slice-flag-is-metadata-not-security-acceptance", changes: { value in
            var v = value; v["codeKind"] = "reviewed-slice"; v["upstreamExecuted"] = true; return v
        }, accepted: true)
        try saveJSON(["scope": "In-memory schema controls over actual hash-validated references; NOT additional protocol runs or upstream execution/acceptance.",
                      "checks": records], "receipt-consumer-checks.json")
    }
    func run() async {
        do {
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
            try saveJSON(SafetyChecks.run(), "adapter-negative-runs.json")
            try await pause(0.6)
            try overview("initial-no-selection")
            func hierarchy(_ view: NSView) -> [String: Any] {
                ["class": String(describing: type(of: view)), "id": view.identifier?.rawValue ?? "none", "frame": NSStringFromRect(view.frame),
                 "buttonID": (view as? OwnedDemoButton)?.controlID ?? "none", "enabled": (view as? NSButton)?.isEnabled ?? false,
                 "children": view.subviews.map(hierarchy)]
            }
            try saveJSON(hierarchy(app.overview.contentView!), "initial-view-hierarchy.json")
            try ReceiptReader.require(find(app.overview.contentView!, "connect")?.isEnabled == false, "Connect missing or enabled without selection")
            for id in ["empty", "malformedFixture"] {
                try await scenario(id); try overview(id)
                try ReceiptReader.require(find(app.overview.contentView!, "connect")?.isEnabled == false, "Connect enabled with no records")
            }
            try await scenario("valid")
            try ReceiptReader.require(app.snapshot.domains.count == 2 && app.snapshot.domains[0].displayName == app.snapshot.domains[1].displayName, "equal-name fixtures")
            try await click("select-\(second)", in: app.overview); try overview("second-guid-selected")
            try ReceiptReader.require(app.snapshot.selectedGUID == second, "GUID selection")
            try await click("select-\(first)", in: app.overview)
            try await click("profile-detail", in: app.overview); try overview("saved-detail-before-connect")
            try await connect()
            let window = session.window; let windowNumber = window.windowNumber; let generation = app.snapshot.generation
            try viewport("pending-no-frame-fullscreen-settled")
            try await click("duplicate", in: window)
            try ReceiptReader.require(app.snapshot.generation == generation && app.sessions.count == 1, "duplicate concurrent connect")
            try await gates()
            try ReceiptReader.require(app.snapshot.canPresent && app.snapshot.canInput && session.frameView.firstFrames.first?["profile"] as? String == "detail", "first frame saved profile")
            try await click("duplicate", in: window)
            try ReceiptReader.require(app.snapshot.generation == generation && app.sessions.count == 1, "verified duplicate connect")
            let frame = session.frameView.frame; let bounds = session.frameView.bounds
            try viewport("first-detail-frame")
            try await click("overlay", in: window); try viewport("overlay-visible")
            try ReceiptReader.require(session.frameView.frame == frame && session.frameView.bounds == bounds && app.snapshot.frameWidth == 1280 && app.snapshot.frameHeight == 720, "overlay moved frame")
            try await click("overlay", in: window); try viewport("overlay-hidden")
            for (id, expected) in [("corner-tl", "MAP_RESULT:x=0:y=0"), ("corner-tr", "MAP_RESULT:x=1279:y=0"), ("corner-bl", "MAP_RESULT:x=0:y=719"), ("corner-br", "MAP_RESULT:x=1279:y=719"), ("outside", "MAP_REFUSED")] {
                try await click(id, in: window); try viewport(id)
                try ReceiptReader.require(app.snapshot.diagnostics.last == expected, "rendered mapping \(id)")
            }
            try await click("work", in: window)
            for n in 0..<2 {
                let old = app.snapshot.generation
                try await click("disconnect", in: window); try viewport("disconnected-\(n)")
                try ReceiptReader.require(!app.snapshot.canPresent && session.frameView.snapshot == nil, "disconnected frame")
                try await click("reconnect", in: window); try await gates()
                try ReceiptReader.require(app.snapshot.generation > old && app.snapshot.workMarker == "synthetic-work-retained" &&
                                          app.snapshot.profileID == "detail" && app.sessions.count == 1 && session.window === window && window.windowNumber == windowNumber, "reconnect retained work/profile/window")
                try viewport("reconnect-\(n)")
            }
            try await exitFullscreen(); try viewport("fullscreen-exit-completed")
            try ReceiptReader.require(session.fullscreenEvents.contains("enter-completed") && session.fullscreenEvents.contains("exit-completed"), "fullscreen notifications")
            try await scenario("negativeOrigin"); try await connect(first); try await gates()
            for (id, expected) in [("corner-tl", "MAP_RESULT:x=0:y=0"), ("corner-tr", "MAP_RESULT:x=1279:y=0"), ("corner-bl", "MAP_RESULT:x=0:y=719"), ("corner-br", "MAP_RESULT:x=1279:y=719"), ("outside", "MAP_REFUSED")] {
                try await click(id, in: session.window); try viewport("negative-origin-\(id)")
                try ReceiptReader.require(app.snapshot.diagnostics.last == expected, "negative-origin mapping")
            }
            try await exitFullscreen()
            let failures = [("wrongEndpoint", "WRONG_ENDPOINT"), ("authRejected", "AUTH_REJECTED"), ("unknownGUI", "UNKNOWN_GUI"),
                            ("replayedGUI", "REPLAYED_GUI"), ("changedGUID", "GUID_MISMATCH"), ("staleGeneration", "STALE_GENERATION"),
                            ("outOfOrder", "OUT_OF_ORDER"), ("invalidDimensions", "INVALID_DIMENSIONS")]
            for (id, cause) in failures {
                try await scenario(id); try await connect(first); try await gates()
                try ReceiptReader.require(app.snapshot.connectionState == "blocked" && !app.snapshot.canPresent && !app.snapshot.canInput &&
                                          app.snapshot.tokenIssueCount == 0 && app.snapshot.diagnostics.contains(cause) && session.frameView.snapshot == nil, "failed gate authority: \(id)")
                try await exitFullscreen()
                try await click("diagnostics", in: session.window)
                try ReceiptReader.require(app.diagnosticState.stringValue.contains(cause), "cause not rendered")
                try diagnostic("refusal-\(id)")
            }
            for loss in ["loseFocus", "loseCapture", "losePermission"] {
                try await scenario("valid"); try await connect(first); try await gates()
                try await click("hold", in: session.window)
                try ReceiptReader.require(app.snapshot.pressedCount == 1, "symbolic press")
                try await click(loss, in: session.window)
                try ReceiptReader.require(app.snapshot.pressedCount == 0 && !app.snapshot.canInput && app.snapshot.releaseDisposition == "delivered-to-origin", "modeled loss release")
                try await exitFullscreen()
                try await click("diagnostics", in: session.window); try diagnostic("input-\(loss)")
            }
            try await scenario("releaseRace"); try await connect(first); try await gates()
            try await click("hold", in: session.window); let old = app.snapshot.generation
            try await click("reconnect", in: session.window); try await click("loseFocus", in: session.window)
            try ReceiptReader.require(app.snapshot.generation > old && app.snapshot.pressedCount == 0 && !app.snapshot.canPresent &&
                                      app.snapshot.releaseDisposition == "undelivered-origin-unavailable", "origin race release")
            try await exitFullscreen()
            try await click("diagnostics", in: session.window); try diagnostic("undelivered-release-race")
            try await scenario("valid"); try await connect(second); try await gates()
            try ReceiptReader.require(app.snapshot.selectedGUID == second && app.snapshot.canPresent && app.sessions.count == 2 &&
                                      session.window !== window && session.frameView.snapshot?.selectedGUID == second && !window.isVisible,
                                      "equal-name second GUID session/window binding")
            try viewport("second-guid-distinct-session"); try await exitFullscreen()
            try await click("clear-receipts", in: app.diagnostics); try diagnostic("no-executed-receipts")
            try await click("load-receipts", in: app.diagnostics); try diagnostic("receipt-loading")
            try await wait({ !self.app.receiptURLs.isEmpty || self.app.receiptError != nil }, "receipt load timeout")
            try ReceiptReader.require(app.receiptURLs.count >= 6, "fresh/repeat/red/invalid receipt inventory missing: \(app.receiptError ?? "none")")
            try checkConsumerSchema(app.receiptURLs[0])
            var seen = Set<String>(); var red = 0; var errors = 0; var green = 0
            for index in app.receiptURLs.indices {
                if index > 0 { try await click("next-run", in: app.diagnostics) }
                if let r = app.displayedReceipt {
                    try ReceiptReader.require(seen.insert(r.runID).inserted, "duplicate executed run ID")
                    if r.status == "fail" { red += 1; try ReceiptReader.require(app.evidenceText.textColor == .systemRed, "failed control not red") }
                    if r.status == "pass" { green += 1 }
                    for page in app.pages.indices {
                        if page > 0 { try await click("next-page", in: app.diagnostics) }
                        try diagnostic("receipt-\(index)-page-\(page)")
                    }
                } else {
                    errors += 1; try ReceiptReader.require(app.receiptError != nil && app.evidenceText.textColor == .systemRed && app.evidenceText.stringValue.contains("NOT PASS"), "invalid receipt green")
                    try diagnostic("invalid-receipt-\(index)")
                }
            }
            try ReceiptReader.require(green >= 2 && red >= 1 && errors >= 3, "missing fresh/repeat/red/refusal evidence")
            for doc in ["audit", "native-gates", "provenance"] {
                try await click(doc, in: app.diagnostics)
                try ReceiptReader.require(app.receiptError == nil && !app.pages.isEmpty, "missing static document")
                for page in app.pages.indices {
                    if page > 0 { try await click("next-page", in: app.diagnostics) }
                    try diagnostic("\(doc)-page-\(page)")
                }
            }
            try saveJSON(["status": "pass", "schemaVersion": 1, "steps": steps, "actions": actions,
                          "surfaceCriteria": ["Synthetic domain overview": ["SC1"], "Synthetic session viewport": ["SC2"], "Synthetic safety diagnostics": ["SC3", "SC5"]],
                          "nativeMainThread": Thread.isMainThread, "fullscreenEvents": session.fullscreenEvents,
                          "executedForbidden": app.boundary.executedForbidden,
                          "limitation": "Own app views, synthetic frames, symbolic input, current virtual display. Not physical quality, real endpoint/GUI identity, permissions, candidate crypto/decoder/native acceptance."], "walkthrough-index.json")
            finish(0)
        } catch {
            try? saveJSON(["status": "blocked", "step": currentStep, "failure": "\(error)", "steps": steps, "actions": actions], "walkthrough-index.json")
            fputs("NATIVE-EVIDENCE-BLOCKED: \(currentStep): \(error); \(output.path)\n", stderr)
            finish(1)
        }
    }
    func finish(_ code: Int32) -> Never {
        for s in app.sessions.values { s.window.orderOut(nil) }
        app.overview.orderOut(nil); app.diagnostics.orderOut(nil)
        exit(code)
    }
}
