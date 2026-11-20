import AppKit
import Foundation
import ProductCore
import ProductDemo

struct WalkFailure: Error { let id: String }
final class OwnViewRelay: ProductInputAuthorityTransport, @unchecked Sendable {
    let demo = DemoTransport()
    private let lock = NSLock()
    private var emit: (@Sendable (Data) -> Void)?
    var surfaceVerifier: any ProductSurfaceVerifier { demo.surfaceVerifier }
    var inputs: [SessionInput] { get async { await demo.inputs } }
    func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {
        demo.setInputAuthority(binding: binding, epoch: epoch, enabled: enabled)
    }
    private func install(_ emit: @escaping @Sendable (Data) -> Void) { lock.lock(); self.emit = emit; lock.unlock() }
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        install(emit); try await demo.start(request: request, emit: emit)
    }
    func submit(input: Data) async throws { try await demo.submit(input: input) }
    func cancel(binding: Data) async { await demo.cancel(binding: binding) }
    func send(_ data: Data) { lock.lock(); let callback = emit; lock.unlock(); callback?(data) }
}
actor StalledTransport: ProductInputAuthorityTransport {
    nonisolated func setInputAuthority(binding: Data, epoch: UInt64, enabled: Bool) {}
    func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws {
        _ = try SessionRequest(request); try await Task.sleep(nanoseconds: 60_000_000_000)
    }
    func submit(input: Data) async throws { throw ProductError.unavailableTransport }
    func cancel(binding: Data) async { _ = try? Binding(WireValue.parse(binding)) }
}
@MainActor final class Walkthrough: NSObject, NSApplicationDelegate {
    var ui: ProductUI?
    var cases: [String] = []
    let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    func check(_ value: @autoclosure () throws -> Bool, _ id: String) throws { guard try value() else { throw WalkFailure(id: id) } }
    func record(_ id: String) { cases.append(id) }
    func wait(_ seconds: Double = 0.12) async { try? await Task.sleep(nanoseconds: UInt64(seconds*1_000_000_000)) }
    func click(_ id: String) throws {
        ui?.overview.layoutSubtreeIfNeeded()
        guard let b = ui?.overview.controls[id], b.isEnabled, !b.isHiddenOrHasHiddenAncestor, b.visibleRect.height > 0 else { throw WalkFailure(id: "missing-control-"+id) }
        b.performClick(nil); ui?.overview.layoutSubtreeIfNeeded()
    }
    func set(_ id: String, _ value: String) throws {
        guard let field = ui?.overview.fields[id], !field.isHiddenOrHasHiddenAncestor else { throw WalkFailure(id: "hidden-field-"+id) }
        field.scrollToVisible(field.bounds); try check(field.visibleRect.height >= field.bounds.height, "editor-field-reachable"); field.stringValue = value
    }
    func capture(_ view: NSView, boundary: EvidenceBoundary, mode: ProductMode, secure: Bool, category: String, file: String) throws -> Bool {
        guard boundary.authorize(mode: mode, secureEntry: secure, category: category) else { return false }
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { throw WalkFailure(id: "bitmap-unavailable") }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else { throw WalkFailure(id: "png-unavailable") }
        try png.write(to: output.appendingPathComponent(file), options: .withoutOverwriting); return true
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { @MainActor in
            do { try await run(); exit(0) }
            catch {
                let id = (error as? WalkFailure)?.id ?? "walkthrough-error"
                try? JSONSerialization.data(withJSONObject: ["status": "blocked", "failed": id, "cases": cases], options: [.sortedKeys]).write(to: output.appendingPathComponent("walkthrough.json"))
                FileHandle.standardError.write(Data(("own-view blocked: "+id+"\n").utf8)); exit(1)
            }
        }
    }
    func run() async throws {
        let demo = OwnViewRelay()
        let injected = ProductController(surfaceVerifier: { mode in
            if mode == .demo { return demo.surfaceVerifier }; return RefusingSurfaceVerifier()
        }) { mode in if mode == .demo { return demo }; return UnavailableTransport() }
        let u = ProductUI(controller: injected); ui = u; u.show(); NSApp.activate(ignoringOtherApps: true); await wait(0.5)
        let c = u.controller, o = u.overview
        try check(c.targets.isEmpty && c.transportStarts == 0, "empty-state")
        try check(u.window.isVisible && o.title.visibleRect.height > 0, "visible-overview"); o.layoutSubtreeIfNeeded()
        try check(!o.isEditing && o.editorScroll.isHidden && o.controls["advanced"]!.isHidden, "focused-editor-hidden")
        for v in [o.status, o.detailBody, o.limitations] { try check(v.bounds.height >= v.fittingSize.height, "nonclipped-label") }
        for id in ["add", "demo"] { try check(o.controls[id]!.visibleRect.height > 0 && !o.controls[id]!.isHiddenOrHasHiddenAncestor, "visible-controls") }
        try click("add")
        try check(o.isEditing && o.fields["digest"]!.isHidden && o.fields["trust"]!.isHidden && o.fields["surface"]!.isHidden && !o.scenario.isHidden, "advanced-details-secondary")
        try check(o.draft().host == "demo" && o.draft().profileDigest == DemoTransport.digest && o.draft().trustReference.isEmpty && o.draft().approvalReference.isEmpty && o.draft().surfaceReference.isEmpty, "ready-offline-defaults")
        let cap = EvidenceBoundary.ownViewDemo()
        try check(try capture(o, boundary: cap, mode: .demo, secure: false, category: "synthetic-overview", file: "editor-demo.png"), "editor-capture-positive")
        try click("dismiss"); try check(c.targets.isEmpty && c.transportStarts == 0, "discard-new-target")
        try check(try capture(o, boundary: cap, mode: .demo, secure: false, category: "synthetic-overview", file: "overview-empty.png"), "capture-positive")
        record("overview-empty-visible")
        try click("add"); try click("advanced"); try set("host", ""); try click("save"); try check(o.validation.stringValue.contains("host") && c.transportStarts == 0, "invalid-host-control")
        try set("host", "demo"); try set("port", "0"); try click("save"); try check(o.validation.stringValue.contains("Port") && c.transportStarts == 0, "invalid-port-control")
        try set("port", "5900"); try set("profile", ""); try click("save"); try check(o.validation.stringValue.contains("profile") && c.transportStarts == 0, "invalid-profile-control")
        try set("profile", "demo-bgra-v1"); try set("label", "Example connection"); try click("save"); let a = try unwrap(c.selectedID)
        try check(!o.isEditing && o.editorScroll.isHidden && !o.controls["edit"]!.isHidden, "selected-detail-not-form")
        try click("add"); try set("label", "Example connection"); try click("save"); let b = try unwrap(c.selectedID)
        try check(a != b && c.targets.count == 2 && c.transportStarts == 0, "equal-label-identity")
        o.table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false); await wait(); try check(c.selectedID == a, "actual-table-selection")
        for row in 0..<2 {
            let cell = try unwrap(o.table.view(atColumn: 0, row: row, makeIfNecessary: true) as? TargetCell)
            let label = try unwrap(cell.subviews.first as? NSTextField)
            try check(cell.selected == (row == 0) && label.stringValue.contains(c.targets[row].id.uuidString.prefix(8)) && label.bounds.height >= label.fittingSize.height, "selected-row-readable-identity")
        }
        u.window.setContentSize(NSSize(width: 820, height: 620)); await wait(); o.layoutSubtreeIfNeeded()
        try check(o.bounds.width == 820 && o.bounds.height == 620, "actual-compact-layout")
        for v in [o.detailTitle, o.detailBody, o.status, o.limitations] {
            try check(v.visibleRect.width >= v.bounds.width && v.visibleRect.height >= v.bounds.height && v.bounds.height >= v.fittingSize.height, "compact-detail-nonclipped")
        }
        try check(try capture(o, boundary: cap, mode: .demo, secure: false, category: "synthetic-overview", file: "overview-selected-compact.png"), "compact-selected-capture")
        try click("edit"); try click("advanced"); try set("surface", ""); try check(o.fields["surface"]!.visibleRect.height > 0, "compact-advanced-scroll-reachable")
        for id in ["save", "dismiss", "advanced"] { try check(o.controls[id]!.visibleRect.width >= o.controls[id]!.bounds.width && o.controls[id]!.visibleRect.height >= o.controls[id]!.bounds.height, "compact-editor-actions-reachable") }
        try click("dismiss"); u.window.setContentSize(NSSize(width: 1080, height: 760)); await wait(); o.layoutSubtreeIfNeeded()
        record("editor-validation-equal-label-selection")
        try click("connect"); try click("connect"); await wait(0.05)
        try check(c.state == "connecting" && c.transportStarts == 1, "pending-duplicate-control")
        let s = try unwrap(u.session), identity = ObjectIdentifier(s.window)
        try check(s.window.isVisible && s.status.stringValue.contains("Opening offline demo") && !s.placeholder.isHidden, "pending-visible")
        try click("cancel"); await wait(0.12); try check(c.binding == nil && c.frame == nil && c.retiredCount == 1, "cancel-control")
        record("pending-double-connect-cancel")
        try click("connect"); await wait(0.8)
        try check(c.state == "connected" && s.pixels.ownedFrame?.matches(try DemoTransport.pattern()) == true, "shared-bgra-pattern")
        s.window.displayIfNeeded(); s.pixels.displayIfNeeded()
        try check(s.pixels.drawCount > 0 && s.pixels.ownedFrame?.hasBacking == true && s.pixels.ownedFrame?.width == 320 && s.pixels.ownedFrame?.height == 180, "actual-renderer-wired")
        try check(s.pixels.ownedFrame === c.frame, "renderer-owned-bytes")
        try check(cap.authorize(mode: c.selected!.mode, secureEntry: false, category: "synthetic-session"), "pixel-inspection-policy")
        let raster = try unwrap(s.pixels.bitmapImageRepForCachingDisplay(in: s.pixels.bounds))
        s.pixels.cacheDisplay(in: s.pixels.bounds, to: raster)
        // Inspect encoded bitmap components. Converting NSCalibratedRGB to a
        // different profile would test display colour conversion, not BGRA
        // wiring. This bitmap is synthetic and policy-admitted above.
        let sample = try unwrap(raster.colorAt(x: raster.pixelsWide / 2, y: raster.pixelsHigh / 2))
        try check(abs(sample.redComponent - 80.0/255) < 0.025 &&
                  abs(sample.greenComponent - 90.0/255) < 0.025 &&
                  abs(sample.blueComponent - 160.0/255) < 0.025, "actual-shared-renderer-pixel-sample")
        try check(try capture(s.window.contentView!, boundary: cap, mode: .demo, secure: false, category: "synthetic-session", file: "session-pattern.png"), "session-capture-positive")
        record("shared-owned-bgra-renderer")
        s.window.makeKeyAndOrderFront(nil); s.window.makeFirstResponder(s.pixels); s.focus(); await wait(); try check(c.canInput, "responder-engaged")
        let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: s.window.windowNumber, context: nil, characters: "a", charactersIgnoringModifiers: "a", isARepeat: false, keyCode: 0)!
        s.pixels.keyDown(with: event); try check(c.pressed.contains(97), "own-responder-key")
        let origin = c.binding; await wait(); s.controls["disengage"]!.performClick(nil); await wait()
        try check(c.pressed.isEmpty && !c.canInput, "disengage-release")
        let emittedInputs = await demo.inputs
        try check(emittedInputs.suffix(2).map(\.kind) == ["key", "releaseAll"] && emittedInputs.suffix(2).allSatisfy { $0.binding == origin }, "responder-origin-only-output")
        try click("edit"); await wait(); try check(o.isEditing && !c.canInput, "editor-revokes-input")
        try click("dismiss"); try check(c.binding == origin && !o.isEditing, "cancel-editor-preserves-origin")
        record("own-responder-focus-editor-disengage")
        s.window.makeKeyAndOrderFront(nil); s.controls["fullscreen"]!.performClick(nil)
        for _ in 0..<40 { if s.window.styleMask.contains(.fullScreen) && !s.transitioning { break }; await wait(0.1) }
        try check(s.window.styleMask.contains(.fullScreen) && s.settled && !s.transitioning, "actual-fullscreen-enter")
        try check(c.frame?.width == 320 && c.frame?.height == 180 && ObjectIdentifier(s.window) == identity, "fullscreen-fixed-geometry")
        s.controls["exit"]!.performClick(nil)
        for _ in 0..<40 { if !s.window.styleMask.contains(.fullScreen) && !s.transitioning { break }; await wait(0.1) }
        try check(!s.window.styleMask.contains(.fullScreen) && s.settled, "actual-local-fullscreen-exit")
        s.transition(); s.windowDidFailToEnterFullScreen(s.window); try check(s.fullscreenFailure && s.settled, "injected-fullscreen-failure-visible")
        record("actual-fullscreen-exit-and-injected-failure")
        let old = c.binding; s.controls["reconnect"]!.performClick(nil); await wait(0.8)
        try check(c.binding != old && c.state == "connected" && ObjectIdentifier(s.window) == identity, "reconnect-window-owned")
        record("fresh-generation-same-window")
        let sentinel = try String(contentsOf: output.appendingPathComponent("controlled-input.txt"), encoding: .utf8)
        let secure = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 200, height: 24)); secure.stringValue = sentinel
        let descendant = NSTextField(labelWithString: sentinel); s.pixels.addSubview(descendant); s.pixels.addSubview(secure)
        s.window.makeFirstResponder(secure); s.focus(); try check(!c.canInput, "secure-entry-revokes-input")
        for category in ["screenshot", "snapshot", "hierarchy", "descendant", "failure", "reconnect", "cache", "synthetic-session"] {
            let name = "denied-"+category+".png"
            // Check policy before invoking any capture, even in a weakened build.
            try check(!cap.authorize(mode: .existingServer, secureEntry: false, category: category), "real-capture-denied")
            try check(!cap.authorize(mode: .demo, secureEntry: true, category: category), "secure-capture-denied")
            try check(!(try capture(s.pixels, boundary: cap, mode: .existingServer, secure: false, category: category, file: name)), "real-capture-denied")
            try check(!(try capture(secure, boundary: cap, mode: .demo, secure: true, category: category, file: name)), "secure-capture-denied")
            try check(!FileManager.default.fileExists(atPath: output.appendingPathComponent(name).path), "denied-no-output")
        }
        try check(!EvidenceBoundary().authorize(mode: .demo, secureEntry: false, category: "synthetic-session"), "normal-composition-no-capability")
        secure.stringValue = ""; secure.removeFromSuperview(); descendant.removeFromSuperview()
        record("real-secure-descendant-before-write-denial")
        let retainedResource = try unwrap(s.pixels.ownedFrame)
        let invalidation = try SessionEvent.encode(try unwrap(c.binding), "surfaceInvalidated", ["code": .string("surfaceInvalidated")])
        let revoked = DispatchSemaphore(value: 0)
        DispatchQueue.global().async { demo.send(invalidation); revoked.signal() }
        try check(revoked.wait(timeout: .now() + 2) == .success, "worker-revocation-independent")
        try check(s.pixels.ownedFrame === retainedResource && !retainedResource.hasBacking, "renderer-backing-revoked-before-main-drain")
        try check(!retainedResource.matches(try DemoTransport.pattern()) && !c.canInput, "revoked-backing-access-refused")
        await wait()
        try check(s.pixels.ownedFrame == nil && !s.placeholder.isHidden, "eventual-main-presentation-cleanup")
        record("worker-revoked-shared-renderer-backing")
        s.controls["back"]!.performClick(nil); await wait(); try check(c.binding == nil && u.window.isVisible && !s.window.isVisible, "back-control")
        try click("edit"); o.scenario.selectItem(at: 1); NSApp.sendAction(o.scenario.action!, to: o, from: o.scenario)
        try check(o.draft().host == "demo-error", "error-demo-discoverable"); try click("save"); try click("connect"); await wait(0.8)
        try check(c.error == .transportFailed && s.status.stringValue.contains("stopped"), "visible-demo-error")
        try check(!s.placeholder.isHidden && s.placeholder.stringValue.contains("intentional"), "actionable-error-overlay")
        try check(try capture(s.window.contentView!, boundary: cap, mode: .demo, secure: false, category: "synthetic-session", file: "session-demo-error.png"), "demo-error-capture")
        s.controls["back"]!.performClick(nil); try click("edit"); o.mode.selectItem(at: 1); NSApp.sendAction(o.mode.action!, to: o, from: o.mode); o.layoutSubtreeIfNeeded()
        try check(o.draft().profileID.isEmpty && o.draft().profileDigest.isEmpty && o.draft().trustReference.isEmpty && o.draft().surfaceReference.isEmpty, "no-demo-approval-in-real-mode")
        try set("host", "example.invalid"); try click("advanced"); try set("profile", "unreviewed-nonsecret-reference"); try set("digest", String(repeating: "b", count: 64))
        try click("save"); try click("connect"); await wait()
        try check(c.error == .unavailableTransport && c.frame == nil && o.status.stringValue.contains("No contact"), "existing-server-truthful-unavailable")
        record("error-back-existing-server-unavailable")
        c.close(); s.window.orderOut(nil); u.window.orderOut(nil)
        let stalled = ProductUI(controller: ProductController { _ in StalledTransport() }); ui = stalled; stalled.show(); try click("demo"); await wait()
        try check(stalled.controller.selected?.host == "demo" && stalled.controller.transportStarts == 1 && !stalled.overview.isEditing, "deliberate-demo-entry")
        let stalledSession = try unwrap(stalled.session); stalledSession.controls["fullscreen"]!.performClick(nil)
        for _ in 0..<40 { if stalledSession.window.styleMask.contains(.fullScreen) && !stalledSession.transitioning { break }; await wait(0.1) }
        try check(stalled.controller.state == "connecting" && stalledSession.window.styleMask.contains(.fullScreen), "stalled-fullscreen-independent")
        stalledSession.controls["exit"]!.performClick(nil)
        for _ in 0..<40 { if !stalledSession.window.styleMask.contains(.fullScreen) && !stalledSession.transitioning { break }; await wait(0.1) }
        try check(!stalledSession.window.styleMask.contains(.fullScreen) && stalled.controller.state == "connecting", "stalled-local-exit-independent")
        stalledSession.controls["disconnect"]!.performClick(nil); await wait()
        try check(stalled.controller.binding == nil && stalled.controller.retiredCount == 1, "stalled-disconnect-independent")
        stalledSession.window.orderOut(nil); stalled.window.orderOut(nil); record("stalled-transport-local-exit-disconnect")
        try JSONSerialization.data(withJSONObject: ["schemaVersion": 1, "status": "pass", "evidenceClass": "isolated-own-view-not-Finder-launch", "cases": cases], options: [.prettyPrinted, .sortedKeys]).write(to: output.appendingPathComponent("walkthrough.json"), options: .withoutOverwriting)
    }
    func unwrap<T>(_ value: T?) throws -> T { guard let value else { throw WalkFailure(id: "missing-owned-value") }; return value }
}
MainActor.assumeIsolated {
let app = NSApplication.shared
let delegate = Walkthrough()
app.delegate = delegate; app.setActivationPolicy(.regular); app.run()
}
