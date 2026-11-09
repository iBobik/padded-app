import AppKit
import Foundation
import LabContracts

// Runs inside the actual unsigned application on its actual displayed window.
// It never sends system events or asks Accessibility/screen recording for access.
@MainActor final class OwnViewWalkthrough {
    unowned let app: ConsoleController
    let output: URL
    var captures = [[String: Any]]()
    var actions = [[String: Any]]()
    var checks = [String]()
    var step = "startup"
    init(app: ConsoleController, output: URL) { self.app = app; self.output = output }

    func require(_ condition: Bool, _ code: String) throws { try ConsoleIO.require(condition, "walkthrough." + code) }
    func save(_ value: Any, _ name: String) throws { try ConsoleIO.writeNew(value, output.appendingPathComponent(name)) }
    func pause() async throws { try await Task.sleep(nanoseconds: 35_000_000) }
    func settled() async throws {
        for _ in 0..<200 { if !app.loading { return }; try await pause() }
        throw ContractError("walkthrough.operationTimeout")
    }
    func click(_ id: String) async throws {
        step = "click-" + id
        app.window.makeKeyAndOrderFront(nil)
        let view = app.window.contentView!
        view.layoutSubtreeIfNeeded(); view.display()
        guard let button = app.controls[id], button.isEnabled, !button.isHiddenOrHasHiddenAncestor,
              let parent = button.superview, button.visibleRect.contains(button.bounds),
              let hit = button.hitTest(button.convert(NSPoint(x: button.bounds.midX, y: button.bounds.midY), to: parent)),
              hit === button || hit.isDescendant(of: button) else { throw ContractError("walkthrough.visibleHitTest-" + id) }
        let before = app.actionCount
        actions.append(["id": id, "title": button.title, "frame": NSStringFromRect(button.frame),
                        "windowNumber": app.window.windowNumber, "method": "own NSButton hitTest/performClick target-action", "before": before])
        button.performClick(nil)
        try require(app.actionCount == before + 1 && app.lastAction == id, "targetAction-" + id)
        if app.loading { try capture("loading-" + id); try require(app.state == "loading", "loadingState") }
        try await settled(); try await pause()
    }

    func capture(_ name: String) throws {
        step = name
        let window = app.window!, view = window.contentView!
        try require(Thread.isMainThread && window.isVisible && window.isOnActiveSpace, "visibleMainThreadWindow")
        guard let screen = window.screen else { throw ContractError("walkthrough.screenMissing") }
        try require(screen.visibleFrame.contains(window.frame), "windowClippedByDisplay")
        view.layoutSubtreeIfNeeded(); view.display()
        var labelRecords = [[String: Any]](), controlRecords = [[String: Any]]()
        for (id, label) in app.labels.sorted(by: { $0.key < $1.key }) {
            let bounds = label.attributedStringValue.boundingRect(with: NSSize(width: label.bounds.width, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading])
            try require(!label.isHiddenOrHasHiddenAncestor && label.visibleRect.contains(label.bounds) &&
                        view.bounds.contains(label.frame) && bounds.height <= label.bounds.height && bounds.width <= label.bounds.width + 1,
                        "labelClipped-" + id)
            labelRecords.append(["id": id, "text": label.stringValue, "frame": NSStringFromRect(label.frame),
                                 "textHeight": bounds.height, "textWidth": bounds.width, "red": label.textColor == .systemRed])
        }
        for (id, button) in app.controls.sorted(by: { $0.key < $1.key }) {
            let intrinsic = button.intrinsicContentSize
            try require(!button.isHiddenOrHasHiddenAncestor && button.visibleRect.contains(button.bounds) && view.bounds.contains(button.frame) &&
                        intrinsic.width <= button.bounds.width && intrinsic.height <= button.bounds.height, "controlClipped-" + id)
            controlRecords.append(["id": id, "title": button.title, "enabled": button.isEnabled, "frame": NSStringFromRect(button.frame)])
        }
        for id in app.nativeIDs { try require(app.controls[id]?.isEnabled == false, "nativeControlEnabled") }
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw ContractError("walkthrough.bitmapMissing") }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let pixels = bitmap.bitmapData, bitmap.pixelsWide > 0, bitmap.pixelsHigh > 0 else { throw ContractError("walkthrough.bitmapEmpty") }
        var colors = Set<UInt8>()
        for byte in UnsafeBufferPointer(start: pixels, count: bitmap.bytesPerRow * bitmap.pixelsHigh) {
            colors.insert(byte); if colors.count > 8 { break }
        }
        try require(colors.count > 8, "bitmapBlank")
        guard let bytes = bitmap.representation(using: .png, properties: [:]) else { throw ContractError("walkthrough.pngMissing") }
        let file = String(format: "%03d", captures.count) + "-" + name + ".png"
        try bytes.write(to: output.appendingPathComponent(file), options: .withoutOverwriting)
        captures.append(["name": name, "image": file, "imageSHA256": ConsoleIO.hash(bytes), "byteCount": bytes.count,
            "state": app.state, "detail": app.detail, "lastAction": app.lastAction, "actionCount": app.actionCount,
            "labels": labelRecords, "controls": controlRecords, "windowNumber": window.windowNumber,
            "windowFrame": NSStringFromRect(window.frame), "contentBounds": NSStringFromRect(view.bounds),
            "backingScale": window.backingScaleFactor, "pixelsWide": bitmap.pixelsWide, "pixelsHigh": bitmap.pixelsHigh,
            "nonuniformByteValues": colors.count, "method": "own bitmapImageRepForCachingDisplay/cacheDisplay; no screen capture"])
    }

    func active(_ f: SyntheticConfiguration) throws -> [String: String] {
        let pointer = try JSONSerialization.jsonObject(with: Data(contentsOf: f.root.appendingPathComponent("clones/\(f.clone)/active.json")), options: [.fragmentsAllowed]) as! String
        try require(pointer.hasPrefix("staging/") && !pointer.contains(".."), "activePointer")
        return try Dictionary(uniqueKeysWithValues: f.components.map { component in
            let path = component["relativePath"] as! String
            return (path, ConsoleIO.hash(try Data(contentsOf: f.root.appendingPathComponent("clones/\(f.clone)/\(pointer)/\(path)"))))
        })
    }
    func pinned(_ f: SyntheticConfiguration) -> [String: String] {
        Dictionary(uniqueKeysWithValues: f.components.map { ($0["relativePath"] as! String, $0["sha256"] as! String) })
    }
    func retainedHashes(_ root: URL) throws -> [String: String] {
        let results = root.appendingPathComponent("results")
        guard let enumerator = FileManager.default.enumerator(at: results, includingPropertiesForKeys: [.isRegularFileKey]) else { throw ContractError("walkthrough.resultsMissing") }
        var values = [String: String]()
        for case let file as URL in enumerator {
            try require(values.count < 4096, "retainedBound")
            if try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true {
                values[String(file.path.dropFirst(root.path.count + 1))] = ConsoleIO.hash(try Data(contentsOf: file))
            }
        }
        return values
    }
    func preserve(_ before: [String: String], _ root: URL) throws {
        let after = try retainedHashes(root)
        try require(before.allSatisfy { after[$0.key] == $0.value }, "retainedBytesOverwritten")
    }

    func run() async {
        var status = "blocked", failure = "none"
        do {
            try await pause(); try capture("empty")
            try require(app.fixture == nil && app.state == "empty", "initialEmpty")
            // Disabled controls must not dispatch even if performClick is called.
            let count = app.actionCount
            for id in app.nativeIDs { app.controls[id]!.performClick(nil) }
            try require(app.actionCount == count, "disabledNativeDispatched")
            checks.append("empty-and-native-controls-disabled-with-no-target-action")
            try await click("load"); try capture("loaded-synthetic")
            try require(app.fixture != nil && app.state == "modelAllowed", "loadPositive")
            try await click("next"); try await click("previous")
            try require(app.selected == 0, "scenarioNavigationBothDirections")
            for scenario in ConsoleScenario.all {
                try require(ConsoleScenario.all[app.selected].id == scenario.id, "scenarioOrder")
                try await click("evaluate")
                if ["modelAllowed", "nativeUnverified"].contains(scenario.expected) {
                    try require(app.state == scenario.expected, "positive-" + scenario.id)
                } else {
                    try require(["blocked", "unknown"].contains(app.state) && app.detail.contains(scenario.expected), "refusal-" + scenario.id)
                }
                try capture("scenario-" + scenario.id.replacingOccurrences(of: ".", with: "-"))
                checks.append("scenario:" + scenario.id)
                try await click("next")
            }
            try await click("capture"); try capture("captured-full-baseline")
            try require(app.state == "unknown" && app.receipt?["status"] as? String == "unknown", "nativeUnknownAfterModelCapture")
            let root = app.root!, f = app.fixture!, expected = pinned(f)
            try require(try active(f) == expected && expected.count == 12, "fullCapture")
            let retained = try retainedHashes(root)
            try await click("diverge"); try capture("all-components-diverged")
            let diverged = try active(f)
            try require(expected.allSatisfy { diverged[$0.key] != $0.value }, "allComponentsActuallyDiverged")
            try await click("restore"); try capture("full-restore")
            try require(try active(f) == expected, "fullRestore")
            try await click("repeat"); try capture("repeat-restore")
            try require(try active(f) == expected, "repeatRestore")
            try preserve(retained, root)
            checks.append("actual-full-copy-capture-all-components-diverge-restore-repeat-preserve")
            try await click("clone-b"); try capture("two-clone-namespaces")
            let b = app.second!
            try require(try active(b) == pinned(b) && active(b) != active(f), "cloneIndependentBytes")
            try EnrollmentHistory.independentClones(Binding.parse(ConsoleIO.data(f.binding)), Binding.parse(ConsoleIO.data(b.binding)),
                                                   writableNamespaceA: "clones/clone-a", writableNamespaceB: "clones/clone-b")
            try await click("contention"); try capture("real-lock-contention-refused")
            try require(app.state == "unknown", "contentionExecuted")
            checks.append("two-independent-actual-clone-and-result-namespaces-real-lock-contention")
            try await click("omitted-evidence"); try capture("omitted-required-evidence-error")
            try require(app.state == "error" && app.detail.hasPrefix("evidence."), "omittedEvidenceRefused")
            checks.append("omitted-required-evidence-refused-not-green")
            for (control, interruption) in [("interrupt-retention", "retention"), ("interrupt-restore", "restore")] {
                let prior = try retainedHashes(root), before = try active(f)
                try await click(control); try capture(control + "-incomplete")
                try require(app.state == "interrupted" && app.receipt?["interruption"] as? String == interruption, "interruptionVisible")
                try require(try active(f) == before, "interruptionPreservesActive")
                let interrupted = try retainedHashes(root)
                try await click("reload"); try capture(control + "-reloaded-discovery")
                try require(app.history.contains("prior fail") && app.history.contains("interrupted snapshots") && app.history.contains("Prior fail and interrupted evidence remains red"), "reloadRedDiscovery")
                try require(app.state == "interrupted", "reloadIncompleteNotGreen")
                try await click("recover"); try capture(control + "-recovered")
                try require(try active(f) == expected && app.state == "unknown", "recoveryFullClosure")
                try preserve(prior, root); try preserve(interrupted, root)
                checks.append(control + ":reload-discover-preserve-recover")
            }
            try await click("discover"); try capture("prior-red-and-interrupted-discovered")
            let oldWindow = app.window.windowNumber
            try await click("reload"); try capture("final-reloaded-console")
            try require(app.window.windowNumber != oldWindow && app.history.contains("prior fail 3") && app.history.contains("interrupted snapshots 2"), "actualReloadPreservesRed")
            try preserve(retained, root)
            try save(try retainedHashes(root), "retained-result-hashes.json")
            checks.append("new-window-reload-retains-three-prior-red-and-two-interrupted-snapshots")
            status = "pass"
        } catch { failure = String(describing: error) }
        do {
            let executable = URL(fileURLWithPath: CommandLine.arguments[0])
            try save(["schemaVersion": 1, "status": status, "failure": failure, "step": step,
                "scope": "Actual unsigned SAFE app, rendered own NSWindow, own controls, bounded synthetic file transactions only",
                "nativeAcceptance": "SC1–SC4 unverified; model-only/native-unverified", "checks": checks,
                "executableSHA256": ConsoleIO.hash(try Data(contentsOf: executable)), "captures": captures, "actions": actions,
                "remainingTasks": 0, "limitation": "No native VM/consent/provenance/durability or OS-wide security evidence"], "walkthrough.json")
        } catch { fputs("WALKTHROUGH receipt write failed\n", stderr); exit(1) }
        print("SAFE own-view \(status): \(failure)")
        exit(status == "pass" ? 0 : 1)
    }
}
