import AppKit
import SwiftUI
import DomainCore

@MainActor final class AppController: NSObject, NSApplicationDelegate, ObservableObject {
    let boundary: MemoryBoundary
    let runtime: SyntheticRuntime
    @Published var snapshot: DemoSnapshot
    @Published var loading = false
    var overview: NSWindow!
    var diagnostics: NSWindow!
    let diagnosticState = NSTextField(wrappingLabelWithString: "")
    let evidenceText = NSTextField(wrappingLabelWithString: "No executed receipts — never green")
    var diagnosticControls: [String: NSButton] = [:]
    var sessions: [String: SessionSurface] = [:]
    var savedProfiles: [String: String] = [:]
    var overlayShown = false
    var nativeFailure: String?
    var receiptURLs: [URL] = []
    var receiptIndex = 0
    var pageIndex = 0
    var pages = ["No executed receipts — never green"]
    var receiptError: String?
    var displayedReceipt: EvidenceReceipt?
    var output: URL?
    var manifest: URL?
    var walkthrough: NativeWalkthrough?
    var loadEpoch = 0
    init(arguments: [String]) {
        let boundary = MemoryBoundary(); self.boundary = boundary
        let runtime = SyntheticRuntime(client: boundary); self.runtime = runtime
        snapshot = runtime.snapshot
        super.init()
        var i = 1
        while i < arguments.count {
            if arguments[i] == "--walkthrough", i + 1 < arguments.count {
                output = URL(fileURLWithPath: arguments[i + 1], isDirectory: true); i += 2
            } else if arguments[i] == "--receipts", i + 1 < arguments.count {
                manifest = URL(fileURLWithPath: arguments[i + 1]); i += 2
            } else { nativeFailure = "unknown launch argument"; i += 1 }
        }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        overview = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 920, height: 680),
                            styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        overview.title = "Synthetic domain overview"
        overview.isReleasedWhenClosed = false
        overview.contentView = NSHostingView(rootView: Overview(controller: self))
        createDiagnostics()
        overview.makeKeyAndOrderFront(nil); NSApplication.shared.activate(ignoringOtherApps: true)
        if let output {
            let runner = NativeWalkthrough(controller: self, output: output); walkthrough = runner
            Task { await runner.run() }
        }
    }
    func refresh() {
        snapshot = runtime.snapshot
        for surface in sessions.values { surface.update(snapshot, overlayShown: overlayShown) }
        diagnosticState.stringValue = "SYNTHETIC • \(snapshot.scenario) • account \(snapshot.accountState) / connection \(snapshot.connectionState) / operation \(snapshot.operationState)\nGUID \(snapshot.selectedGUID ?? "none") • generation \(snapshot.generation) • frame \(snapshot.canPresent) / input \(snapshot.canInput) / fake tokens \(snapshot.tokenIssueCount)\npressed \(snapshot.pressedCount) • release \(snapshot.releaseDisposition)\n" + snapshot.diagnostics.suffix(5).joined(separator: "\n")
    }
    func send(_ name: String, _ args: [String: String] = [:]) {
        runtime.send(DemoCommand(name: name, arguments: args))
        if name == "setProfile", let guid = runtime.snapshot.selectedGUID, runtime.snapshot.connectionState != "blocked" {
            savedProfiles[guid] = runtime.snapshot.profileID
        }
        if name == "reconnect", let guid = snapshot.selectedGUID { sessions[guid]?.prepare() }
        refresh()
    }
    func loadScenario(_ id: String) {
        loadEpoch += 1; let epoch = loadEpoch
        // Loading is a real rendered UI state; remove stale rows/authority immediately.
        send("loadScenario", ["id": "empty"]); loading = true
        sessions.values.forEach { $0.window.orderOut(nil) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self, self.loadEpoch == epoch else { return }
            self.overlayShown = false; self.send("loadScenario", ["id": id]); self.loading = false
        }
    }
    func select(_ guid: String) {
        send("selectGUID", ["guid": guid])
        if let profile = savedProfiles[guid], snapshot.connectionState == "disconnected" { send("setProfile", ["id": profile]) }
        for (id, s) in sessions where id != guid { s.window.orderOut(nil) }
    }
    func connect() {
        guard !loading, let guid = snapshot.selectedGUID else { return }
        if sessions[guid] == nil { sessions[guid] = SessionSurface(guid: guid, controller: self) }
        send("connect"); sessions[guid]!.prepare(); refresh()
    }
    func map(_ id: String) {
        guard let surface = snapshot.selectedGUID.flatMap({ sessions[$0] }) else { return }
        // AppKit bottom-left local coordinates -> explicit top-left model values.
        let bounds = surface.frameView.bounds
        let local = NSPoint(x: id == "corner-br" || id == "corner-tr" ? bounds.maxX : id == "outside" ? bounds.minX - 1 : bounds.minX,
                            y: id == "corner-br" || id == "corner-bl" ? bounds.minY : bounds.maxY)
        let x = local.x - bounds.minX, y = bounds.maxY - local.y
        let ox = snapshot.scenario == "negativeOrigin" ? -1920.0 : 0.0
        let oy = snapshot.scenario == "negativeOrigin" ? -1080.0 : 0.0
        send("mapPoint", ["x": "\(x + ox)", "y": "\(y + oy)", "originX": "\(ox)", "originY": "\(oy)",
                          "contentX": "0", "contentY": "0", "contentWidth": "\(bounds.width)", "contentHeight": "\(bounds.height)"])
    }
    func createDiagnostics() {
        diagnostics = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 1050, height: 820),
                               styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        diagnostics.title = "Synthetic safety diagnostics"; diagnostics.isReleasedWhenClosed = false
        let root = SurfaceBackground(frame: NSRect(x: 0, y: 0, width: 1050, height: 820))
        let title = NSTextField(labelWithString: "Synthetic safety diagnostics • BOUNDED CODE EVIDENCE ONLY • no candidate accepted")
        title.frame = NSRect(x: 20, y: 782, width: 1010, height: 25); root.addSubview(title)
        diagnosticState.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        diagnosticState.frame = NSRect(x: 20, y: 605, width: 1010, height: 170); root.addSubview(diagnosticState)
        let buttons = [("load-receipts", "Load executed receipts"), ("previous-run", "Previous run"), ("next-run", "Next run"),
                       ("previous-page", "Previous page"), ("next-page", "Next page"),
                       ("audit", "Pinned audit"), ("native-gates", "Native proof stops"), ("provenance", "Provenance"),
                       ("clear-receipts", "No receipts"), ("show-overview", "Domain overview")]
        for (i, item) in buttons.enumerated() {
            let b = NSButton(title: item.1, target: self, action: #selector(diagnosticAction(_:)))
            b.identifier = NSUserInterfaceItemIdentifier(item.0); b.bezelStyle = .rounded
            b.frame = NSRect(x: 20 + (i % 5) * 202, y: 565 - (i / 5) * 34, width: 198, height: 30)
            diagnosticControls[item.0] = b; root.addSubview(b)
        }
        evidenceText.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        evidenceText.frame = NSRect(x: 20, y: 20, width: 1010, height: 500); root.addSubview(evidenceText)
        diagnostics.contentView = root; refresh()
    }
    func showDiagnostics() { diagnostics.makeKeyAndOrderFront(nil); refresh() }
    func renderEvidence() {
        evidenceText.stringValue = "Page \(pageIndex + 1)/\(pages.count) • run \(receiptIndex + 1)/\(receiptURLs.count)\n" + pages[pageIndex]
        evidenceText.textColor = receiptError != nil || displayedReceipt?.status == "fail" || displayedReceipt?.status == "blocked" ? .systemRed : .labelColor
    }
    func chooseReceipt() {
        displayedReceipt = nil; receiptError = nil; pageIndex = 0
        do {
            guard receiptURLs.indices.contains(receiptIndex) else { throw EvidenceError.invalid("missing receipt") }
            let receipt = try ReceiptReader.load(receiptURLs[receiptIndex]); displayedReceipt = receipt; pages = receipt.pages
        } catch { receiptError = String(describing: error); pages = ["RECEIPT ERROR — NOT PASS\n\(error)"] }
        renderEvidence()
    }
    @objc func diagnosticAction(_ sender: NSButton) {
        switch sender.identifier?.rawValue {
        case "load-receipts":
            displayedReceipt = nil; receiptError = nil; pages = ["Loading executed receipt — no trust granted"]; pageIndex = 0; renderEvidence()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                guard let self else { return }
                do {
                    guard let manifest = self.manifest else { throw EvidenceError.invalid("No explicit receipt manifest supplied") }
                    try ReceiptReader.regular(manifest)
                    let data = try Data(contentsOf: manifest)
                    try ReceiptReader.require(data.count < 32_768, "manifest size")
                    let paths = try JSONDecoder().decode([String].self, from: data)
                    try ReceiptReader.require(!paths.isEmpty && paths.count <= 32 && paths.allSatisfy { $0.hasPrefix("/") }, "manifest paths")
                    self.receiptURLs = paths.map { URL(fileURLWithPath: $0) }; self.receiptIndex = 0; self.chooseReceipt()
                } catch { self.receiptError = "\(error)"; self.pages = ["RECEIPT ERROR — NOT PASS\n\(error)"]; self.renderEvidence() }
            }
        case "previous-run": receiptIndex = max(0, receiptIndex - 1); chooseReceipt()
        case "next-run": receiptIndex = min(max(0, receiptURLs.count - 1), receiptIndex + 1); chooseReceipt()
        case "previous-page": pageIndex = max(0, pageIndex - 1); renderEvidence()
        case "next-page": pageIndex = min(pages.count - 1, pageIndex + 1); renderEvidence()
        case "clear-receipts": receiptURLs = []; receiptIndex = 0; displayedReceipt = nil; receiptError = nil; pages = ["No executed receipts — never green"]; pageIndex = 0; renderEvidence()
        case "show-overview": overview.makeKeyAndOrderFront(nil)
        case "audit": document("candidate-audit", extension: "md")
        case "native-gates": document("native-proof-gates", extension: "md")
        case "provenance": document("proof-provenance", extension: "json")
        default: receiptError = "unknown diagnostic action"; pages = ["RECEIPT ERROR — NOT PASS"]; pageIndex = 0; renderEvidence()
        }
    }
    func document(_ name: String, extension ext: String) {
        displayedReceipt = nil; receiptError = nil; pageIndex = 0
        do {
            guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { throw EvidenceError.invalid("missing bundled document") }
            let text = try String(contentsOf: url, encoding: .utf8)
            pages = []; var current = ""; var lines = 0
            for line in text.components(separatedBy: "\n") {
                if !current.isEmpty && (current.count + line.count > 1200 || lines >= 20) {
                    pages.append(current); current = ""; lines = 0
                }
                current += line + "\n"; lines += 1
            }
            if !current.isEmpty { pages.append(current) }
        } catch { receiptError = "\(error)"; pages = ["DOCUMENT ERROR — \(error)"] }
        renderEvidence()
    }
}
