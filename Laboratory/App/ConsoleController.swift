import AppKit
import Foundation
import LabContracts
import LabTransactions

@MainActor final class ConsoleController: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var labels = [String: NSTextField]()
    var controls = [String: NSButton]()
    var root: URL?
    var fixture: SyntheticConfiguration?
    var second: SyntheticConfiguration?
    var receipt: [String: Any]?
    var selected = 0
    var loading = false
    var state = "empty"
    var detail = "No approved configuration, enrollment or results. Load explicit synthetic fixtures."
    var operation = "No model operation executed"
    var history = "No retained evidence discovered"
    var sequence = 0
    var actionCount = 0
    var lastAction = "startup"
    var displayedRequest: [String: Any]?
    var output: URL?
    var fault: String?
    var runner: OwnViewWalkthrough?
    let nativeIDs = ["native-prepare", "native-boot", "native-transfer", "native-consent"]

    func applicationDidFinishLaunching(_ notification: Notification) {
        createWindow()
        let env = ProcessInfo.processInfo.environment
        do {
            if let path = env["LAB_CONSOLE_ROOT"] { root = try ConsoleIO.root(path) }
            if let path = env["LAB_CONSOLE_OUTPUT"] { output = try ConsoleIO.root(path) }
            if CommandLine.arguments.contains("--walkthrough") {
                guard let output, root != nil else { throw ContractError("console.walkthroughExplicitRootsRequired") }
                fault = env["LAB_CONSOLE_RED_CONTROL"]
                let walkthrough = OwnViewWalkthrough(app: self, output: output)
                runner = walkthrough
                Task { await walkthrough.run() }
            }
        } catch { state = "blocked"; detail = String(describing: error); render() }
    }

    func createWindow() {
        window = NSWindow(contentRect: NSRect(x: 60, y: 60, width: 1080, height: 740),
                          styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "Laboratory runner console"
        window.isReleasedWhenClosed = false
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 1080, height: 740))
        view.wantsLayer = true; view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        labels = [:]; controls = [:]
        func label(_ id: String, _ y: CGFloat, _ height: CGFloat, _ size: CGFloat = 13) {
            let field = NSTextField(wrappingLabelWithString: "")
            field.font = .monospacedSystemFont(ofSize: size, weight: id == "title" ? .bold : .regular)
            field.frame = NSRect(x: 20, y: y, width: 1040, height: height)
            field.identifier = NSUserInterfaceItemIdentifier(id)
            labels[id] = field; view.addSubview(field)
        }
        label("title", 698, 26, 17)
        label("limits", 654, 40)
        label("status", 590, 58)
        label("identity", 527, 58)
        label("capacity", 482, 40)
        label("scenario", 448, 26)
        let rows: [[(String, String)]] = [
            [("load", "Load synthetic config"), ("previous", "Previous scenario"), ("next", "Next scenario"), ("evaluate", "Evaluate selected")],
            [("capture", "Capture full baseline"), ("diverge", "Modify all components"), ("restore", "Restore complete"), ("repeat", "Repeat full restore")],
            [("clone-b", "Capture second clone"), ("contention", "Same-clone contention"), ("interrupt-retention", "Interrupt retention"), ("interrupt-restore", "Interrupt restore")],
            [("recover", "Recover interrupted"), ("discover", "Discover retained"), ("reload", "Reload console"), ("omitted-evidence", "Omit required evidence")],
            [("native-prepare", "Native preparation"), ("native-boot", "Native boot"), ("native-transfer", "Native transfer"), ("native-consent", "Native consent")]
        ]
        for (row, items) in rows.enumerated() {
            for (column, item) in items.enumerated() {
                let button = NSButton(title: item.1, target: self, action: #selector(action(_:)))
                button.identifier = NSUserInterfaceItemIdentifier(item.0); button.bezelStyle = .rounded
                button.frame = NSRect(x: 20 + column * 262, y: 407 - row * 36, width: 254, height: 30)
                controls[item.0] = button; view.addSubview(button)
            }
        }
        label("operation", 180, 72)
        label("evidence", 75, 100)
        label("footer", 18, 50, 12)
        window.contentView = view; render()
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    func render() {
        labels["title"]!.stringValue = "Laboratory runner console • SAFE / unsigned"
        labels["limits"]!.stringValue = "MODEL-ONLY / NATIVE-UNVERIFIED • SC1–SC4 remain unverified. No VM or native adapter.\nDisconnected synthetic files only; fixture approvals are NOT user authorization."
        labels["status"]!.stringValue = "STATE: \(state)\n\(detail)"
        labels["status"]!.textColor = ["blocked", "error", "interrupted"].contains(state) ? .systemRed : .labelColor
        let request = displayedRequest ?? fixture?.request
        if let binding = (displayedRequest?["binding"] ?? receipt?["binding"] ?? request?["binding"]) as? [String: Any] {
            labels["identity"]!.stringValue = "Display name: Synthetic laboratory (both clones) — name is NOT identity\n\(binding["cloneID"]!) / \(binding["hardwareID"]!) / \(binding["runID"]!) / \(binding["endpointID"]!)\nGUID \((binding["syntheticGUIDs"] as! [String]).joined(separator: ", ")) • enrollment revision \(binding["enrollmentRevision"]!)"
        } else { labels["identity"]!.stringValue = "No configuration / no enrollment / no identity. Native controls cannot execute." }
        if let capacity = request?["capacity"] as? [String: Any] {
            labels["capacity"]!.stringValue = "FAKE capacity, bytes (NOT current host measurements): disk \(capacity["availableDisk"]!) vs required \(capacity["requiredDisk"]!) + reserve \(capacity["diskReserve"]!)\nRAM \(capacity["availableRAM"]!) vs required \(capacity["requiredRAM"]!) + reserve \(capacity["ramReserve"]!) • exact integers, no rounding"
        } else { labels["capacity"]!.stringValue = "No measured native capacity or reserve. No resource allocation authorized." }
        let scenario = ConsoleScenario.all[selected]
        labels["scenario"]!.stringValue = "Scenario \(selected + 1)/\(ConsoleScenario.all.count): \(scenario.title)"
        labels["operation"]!.stringValue = operation
        labels["evidence"]!.stringValue = history
        labels["evidence"]!.textColor = history.contains("fail") || history.contains("interrupted") ? .systemRed : .labelColor
        labels["footer"]!.stringValue = "Scope: declared SAFE code, own-view actions and bounded temporary synthetic files; not OS-wide security.\nComplete baseline = 12 files / all 11 roles / two writable disks. Results outside replaceable clone state.\nUnsigned UI/model evidence is neither native launch, isolation, restore durability nor consent proof."
        for (id, button) in controls {
            button.isEnabled = !loading && !nativeIDs.contains(id) && (fixture != nil || ["load", "reload", "next", "previous"].contains(id))
        }
    }

    @objc func action(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue, sender.isEnabled, !nativeIDs.contains(id), !loading else { return }
        lastAction = id; actionCount += 1
        if id == "next" || id == "previous" {
            selected = (selected + (id == "next" ? 1 : ConsoleScenario.all.count - 1)) % ConsoleScenario.all.count
            render(); return
        }
        loading = true; state = "loading"; detail = "Bounded \(id) validation in progress; no execution authority."; render()
        // A real rendered intermediate state, never a pre-computed green page.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self else { return }
            defer { self.loading = false; self.render() }
            do { try self.execute(id) }
            catch { self.state = "error"; self.detail = (error as? ContractError)?.description ?? "console.confinedIOFailure" }
        }
    }

    func ensureRoot() throws -> URL {
        if let root { return root }
        let path = ConsoleIO.temporaryParent + "/padded-console-" + UUID().uuidString.lowercased()
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let created = try ConsoleIO.root(path); root = created; return created
    }

    func execute(_ id: String) throws {
        if id == "load" {
            fixture = try SyntheticConfiguration(root: ensureRoot())
            receipt = nil
            displayedRequest = fixture!.request
            state = "modelAllowed"; detail = "Synthetic configuration loaded. Fixture approval claims only; native-unverified."
            operation = "12 actual small JSON component files • all required baseline roles • two synthetic writable disks"
            return
        }
        if id == "reload" { try reload(); return }
        guard var f = fixture else { throw ContractError("console.configurationMissing") }
        if id == "evaluate" {
            let scenario = ConsoleScenario.all[selected]
            do {
                let result = try scenario.evaluate(f)
                state = result.0; detail = result.1.isEmpty ? "Valid model claims only; no native authority." : result.1
                displayedRequest = result.2
            } catch let e as ContractError { state = "blocked"; detail = e.description; displayedRequest = f.request }
            if fault == "reject-all" { state = "blocked"; detail = "control.rejectAll" }
            if fault == "allow-all" { state = "modelAllowed"; detail = "control.allowAll" }
            operation = "T001 evaluate / EnrollmentHistory / SSHPolicy • \(scenario.title)\nExpected diagnostic is tested by own-view walkthrough, not used to manufacture this result."
            return
        }
        displayedRequest = nil
        if id == "diverge" {
            let pointer = try JSONSerialization.jsonObject(with: Data(contentsOf: f.root.appendingPathComponent("clones/\(f.clone)/active.json")), options: [.fragmentsAllowed]) as! String
            try ConsoleIO.require(pointer.hasPrefix("staging/") && !pointer.contains(".."), "console.pointer")
            for component in f.components {
                let path = component["relativePath"] as! String
                let value: [String: Any] = ["schemaVersion": 1, "role": component["role"]!, "cloneID": f.clone, "value": "synthetic-diverged"]
                try ConsoleIO.data(value).write(to: f.root.appendingPathComponent("clones/\(f.clone)/\(pointer)/\(path)"))
            }
            state = "modelAllowed"; detail = "Modified all 12 active components, not the pinned baseline or retained evidence."
            operation = "Divergence is real confined synthetic file I/O. Restore must copy the complete pin."
            return
        }
        if id == "omitted-evidence" {
            guard var bad = receipt else { throw ContractError("console.noEvidence") }
            bad["cases"] = Array((bad["cases"] as! [[String: Any]]).dropFirst())
            _ = try LabTransactions.validateEvidence(ConsoleIO.data(bad), root: f.root)
            throw ContractError("console.omittedEvidenceAccepted")
        }
        if id == "clone-b" {
            let b = try SyntheticConfiguration(root: f.root, clone: "clone-b")
            if second != nil { throw ContractError("console.secondAlreadyCaptured") }
            try b.priorRed()
            let bytes = try LabTransactions.runModel(b.envelope("capture"), scratch: b.root)
            second = b
            try show(bytes, operation: "capture clone-b — independent identity, key, GUID, writable and result namespaces")
            return
        }
        if id == "discover" { try discover(f); return }
        var op = id, boundary: String?
        if id == "recover" { op = "recover" }
        else if id == "capture" { try f.priorRed() }
        else {
            sequence += 1
            f.next(String(format: "%04d", sequence), revision: sequence + 1)
            if id == "repeat" { op = "restore" }
            if id == "interrupt-retention" { op = "restore"; boundary = "retentionPrepared" }
            if id == "interrupt-restore" { op = "restore"; boundary = "staged" }
            if boundary != nil { try f.priorRed() }
        }
        fixture = f
        let bytes = try LabTransactions.runModel(f.envelope(op, boundary: boundary), scratch: f.root)
        try show(bytes, operation: op + (boundary.map { " interrupted at " + $0 } ?? " completed"))
    }

    func show(_ bytes: Data, operation name: String) throws {
        guard let root else { throw ContractError("console.rootMissing") }
        let evidence = try ConsoleIO.object(bytes)
        let evaluation = try ConsoleIO.object(LabTransactions.validateEvidence(bytes, root: root))
        receipt = evidence
        let interruption = evidence["interruption"] as! String
        state = interruption == "none" ? evaluation["state"] as! String : "interrupted"
        detail = "Model-only / native-unverified • evidence \(evidence["status"]!) / \(evidence["completeness"]!) • interruption \(interruption)"
        let cases = evidence["cases"] as! [[String: Any]]
        operation = "\(name)\n\((evidence["retention"] as! [String: Any])["namespace"]!) • \((evidence["files"] as! [Any]).count) hashed files\nObserved model cases: \(cases.filter { $0["result"] as? String == "pass" }.map { $0["id"] as! String }.joined(separator: ", "))"
        history = "Required laboratory-v1: \(cases.count) cases • \(cases.filter { $0["result"] as? String == "unknown" }.count) unobserved (NOT pass).\nNative launch, transfer, capacity, permissions and durability remain unverified.\nRetained prior red/interrupted snapshots are discoverable; reload does not clear them."
    }

    func discover(_ f: SyntheticConfiguration) throws {
        let bytes = try LabTransactions.runModel(f.envelope("discover"), scratch: f.root)
        try show(bytes, operation: "Read-only producer discovery after reload / interruption")
        let files = receipt!["files"] as! [[String: Any]]
        var red = 0, interrupted = 0, failed = 0
        for file in files {
            let path = file["relativePath"] as! String
            if path.hasSuffix("/prior.json") {
                let prior = try ConsoleIO.object(Data(contentsOf: f.root.appendingPathComponent(path)))
                if prior["label"] as? String == "fail" { red += 1 }
            }
            if path.contains("/receipt-") {
                let prior = try ConsoleIO.object(Data(contentsOf: f.root.appendingPathComponent(path)))
                if prior["interruption"] as? String != "none" { interrupted += 1 }
                if prior["status"] as? String == "fail" { failed += 1 }
            }
        }
        history = "DISCOVERED retained results: prior fail \(red), interrupted snapshots \(interrupted), failed transactions \(failed).\n\(files.count) hash-validated file references • \(f.clone) • outside replaceable active state.\nPrior fail and interrupted evidence remains red, even after successful recovery.\nModel-only; native SC1–SC4 remain unverified. Temporary retention is not a backup."
    }

    func reload() throws {
        let confined = try ensureRoot()
        fixture = nil; second = nil; receipt = nil; displayedRequest = nil; history = "No retained evidence discovered"
        let results = confined.appendingPathComponent("results/clone-a")
        if FileManager.default.fileExists(atPath: results.path) {
            let names = try FileManager.default.contentsOfDirectory(atPath: results.path)
            try ConsoleIO.require(names.count <= 128, "console.reloadBound")
            var requests = [[String: Any]]()
            for name in names {
                try ConsoleIO.require(name.range(of: "^run-[a-zA-Z0-9_-]+$", options: .regularExpression) != nil, "console.runName")
                let bytes = try Data(contentsOf: results.appendingPathComponent(name + "/request.json"))
                _ = try LabContracts.evaluate(bytes)
                requests.append(try ConsoleIO.object(bytes))
            }
            requests.sort {
                (($0["binding"] as! [String: Any])["enrollmentRevision"] as! Int) < (($1["binding"] as! [String: Any])["enrollmentRevision"] as! Int)
            }
            if let latest = requests.last {
                var f = try SyntheticConfiguration(root: confined)
                f.request = latest; fixture = f
                sequence = max(sequence, (f.binding["enrollmentRevision"] as! Int) - 1)
                try discover(f)
            }
        }
        if fixture == nil { state = "empty"; detail = "No retained configuration/results. Native controls disabled." }
        let old = window!
        createWindow(); old.close()
    }
}
