import AppKit

// All inputs below are local scenario data. No address is interpreted as an endpoint.
struct Fixture: Decodable {
    var setupAvailable = true
    var preflight: String?
    var hostKey: String?
    var pinState: String?
    var enrollment: String?
    var m2: String?
    var grant: String?
    var scene: String?
    var fieldA: Bool?
    var fieldB: Bool?
    var timeline: String?
    var echo: Bool?

    static let prepared = Fixture(preflight: "fresh-positive", hostKey: "fixture fingerprint",
                                  pinState: "empty", enrollment: "protected-atomic",
                                  m2: "current-valid", grant: "current-protected-separate-B",
                                  fieldA: false, fieldB: true)
}

struct Tile: Equatable {
    let marker: String
    let content: String
}

struct Desktops {
    let a = Tile(marker: "A-" + UUID().uuidString.prefix(8), content: "Striped square")
    let b = Tile(marker: "B-" + UUID().uuidString.prefix(8), content: "Blue orchard")

    func firstFrame(_ scene: String?) -> [Tile]? {
        switch scene {
        case "a": return [a]
        case "mixed": return [a, b]
        case "unclear": return []
        case "wrong-content": return [Tile(marker: b.marker, content: a.content)]
        case "missing": return nil
        case nil, "b": return [b]
        default: return []
        }
    }
}

enum Verdict: String { case confirmed, failed, indeterminate }

// Three consecutive local witness intervals: pre-open baseline, passage, disconnect.
// A nil sample is missing coverage. Account names never identify an instance.
struct LocalTimeline {
    struct Sample {
        let account = "A"
        let instance: Int?
        let loggedIn: Bool
    }
    let intervals: [Sample?]
    var baseline: Sample?
    var started = false

    init(_ variant: String?) {
        let original = Sample(instance: 1, loggedIn: true)
        let namesOnly = Sample(instance: nil, loggedIn: true)
        switch variant {
        case "logout": intervals = [original, Sample(instance: 1, loggedIn: false), original]
        case "replacement": intervals = [original, Sample(instance: 2, loggedIn: true), original]
        case "gap": intervals = [original, nil, original]
        case "no-baseline": intervals = [nil, original, original]
        case "no-end": intervals = [original, original, nil]
        case "names-only": intervals = [namesOnly, nil, namesOnly]
        default: intervals = [original, original, original]
        }
    }

    mutating func begin() {
        started = true
        baseline = intervals[0]
    }

    func atDisconnect() -> Verdict {
        guard started, let original = baseline?.instance else { return .indeterminate }
        var complete = true
        for interval in intervals {
            guard let sample = interval else { complete = false; continue }
            if !sample.loggedIn { return .failed }
            guard let instance = sample.instance else { complete = false; continue }
            if instance != original { return .failed }
        }
        return complete ? .confirmed : .indeterminate
    }
}

struct FieldMonitors {
    // Each value is a scripted local observation of the inert field in its own GUI.
    let a: Bool?
    let b: Bool?

    var delivery: Verdict {
        if a == true || b == false { return .failed }
        if a == false && b == true { return .confirmed }
        return .indeterminate
    }
}

let frameTitle = "Experiment — plocha neověřena"
let scope = "Synthetic passage • same Mac • A and B • direct Standard TCP 127.0.0.1:5900 (modeled)"
let successText = "Success for this synthetic passage only"

final class Walkthrough: NSObject, NSWindowDelegate {
    enum Phase { case ready, judging, authorizing, stopped }
    let fixture: Fixture
    let desktops = Desktops()
    let monitors: FieldMonitors
    var local: LocalTimeline
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 790, height: 460),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
    let column = NSStackView()
    let reference = NSTextField(labelWithString: "")
    let gates = NSTextField(wrappingLabelWithString: "")
    let caption = NSTextField(labelWithString: frameTitle)
    let picture = NSImageView()
    let results = NSTextField(wrappingLabelWithString: "")
    var buttons: [String: NSButton] = [:]
    var phase = Phase.ready
    var trace: [String] = []
    var frame: [Tile]?
    var image = Verdict.indeterminate, delivery = Verdict.indeterminate, continuity = Verdict.indeterminate
    var reason = "Awaiting start"
    var opened = false
    var pin: String?
    var writes = 0
    struct ModeledKey {
        let character = "x"
        let modifiers: [String] = []
        let destination = "inert test field"
    }
    var keys: [ModeledKey] = []

    init(_ fixture: Fixture) {
        self.fixture = fixture
        self.local = LocalTimeline(fixture.timeline)
        self.monitors = FieldMonitors(a: fixture.fieldA, b: fixture.fieldB)
        switch fixture.pinState {
        case "matching": pin = "fixture fingerprint"
        case "mismatch", "corrupt", "unreadable": pin = "existing other value"
        default: break
        }
        super.init()
        window.title = "C15 • Offline observation"
        window.isReleasedWhenClosed = false
        window.delegate = self
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 10
        column.translatesAutoresizingMaskIntoConstraints = false
        let content = window.contentView!
        content.addSubview(column)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            column.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            column.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20)
        ])
        reference.stringValue = "Independent B reference: \(desktops.b.content) • \(desktops.b.marker)\nExclude A marker: \(desktops.a.marker)"
        reference.maximumNumberOfLines = 2
        for view in [NSTextField(labelWithString: scope), reference, gates, caption, picture] as [NSView] {
            column.addArrangedSubview(view)
        }
        picture.widthAnchor.constraint(equalToConstant: 550).isActive = true
        picture.heightAnchor.constraint(equalToConstant: 66).isActive = true
        for row in [[("start", "Start"), ("match", "B matches; no A"), ("wrong", "Wrong / mixed"),
                     ("unclear", "Cannot judge")],
                    [("key", "Authorize one plain x"), ("stop", "Stop / withhold")]] {
            let bar = NSStackView()
            for (id, title) in row {
                let button = NSButton(title: title, target: self, action: #selector(act(_:)))
                button.identifier = NSUserInterfaceItemIdentifier(id)
                buttons[id] = button
                bar.addArrangedSubview(button)
            }
            column.addArrangedSubview(bar)
        }
        column.addArrangedSubview(results)
        sync()
    }

    func sync() {
        caption.isHidden = picture.image == nil
        picture.isHidden = caption.isHidden
        gates.stringValue = "Modeled gates: " + (trace.isEmpty ? "not started" : trace.joined(separator: " → "))
        results.stringValue = [
            "B image: \(image.rawValue)   •   B input delivery: \(delivery.rawValue)   •   Original A continuity: \(continuity.rawValue)",
            "State: \(reason)",
            [image, delivery, continuity].allSatisfy { $0 == .confirmed } ? successText : "No confirmed passage"
        ].joined(separator: "\n")
        buttons["start"]?.isEnabled = phase == .ready
        for id in ["match", "wrong", "unclear"] { buttons[id]?.isEnabled = phase == .judging }
        buttons["key"]?.isEnabled = phase == .authorizing
        buttons["stop"]?.isEnabled = phase != .stopped
    }

    func stop(_ why: String) {
        guard phase != .stopped else { return }
        if opened {
            trace.append("disconnect")
            continuity = local.atDisconnect()
            opened = false
        }
        picture.image = nil
        frame = nil
        reason = why
        phase = .stopped
        sync()
    }

    func start() {
        trace.append("setup")
        guard fixture.setupAvailable else { return stop("setup-unavailable") }
        local.begin()
        trace += ["baseline", "C10"]
        guard fixture.preflight == "fresh-positive" else { return stop(fixture.preflight ?? "c10-missing") }
        opened = true
        trace += ["open", "C14"]
        guard let fingerprint = fixture.hostKey else { return stop("key-missing") }
        guard fingerprint == "fixture fingerprint" else { return stop("key-invalid") }
        guard ["empty", "matching", "mismatch"].contains(fixture.pinState) else {
            return stop(fixture.pinState ?? "unreadable")
        }
        if pin == nil {
            if fixture.enrollment == "conflicting-enrollment" {
                pin = "competing winner"
                return stop("conflicting-enrollment")
            }
            guard fixture.enrollment == "protected-atomic" else { return stop(fixture.enrollment ?? "commit-failed") }
            pin = fingerprint
            writes += 1
            trace.append("enrolled")
        } else {
            guard pin == fingerprint else { return stop("mismatch") }
            trace.append("matched")
        }
        trace += ["M1", "M2"]
        guard fixture.m2 == "current-valid" else { return stop(fixture.m2 ?? "m2-missing") }
        trace += ["login", "request separate B", "grant"]
        guard fixture.grant == "current-protected-separate-B" else {
            return stop(fixture.grant ?? "grant-missing")
        }
        trace.append("protected separate B")
        guard let tiles = desktops.firstFrame(fixture.scene) else { return stop("frame-missing") }
        frame = tiles
        let raster = NSImage(size: NSSize(width: 550, height: 66))
        raster.lockFocus()
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: 550, height: 66).fill()
        let lines = tiles.map { "\($0.content) • \($0.marker)" }
        ((lines.isEmpty ? "Illegible fixture" : lines.joined(separator: "\n")) as NSString)
            .draw(at: NSPoint(x: 8, y: 8), withAttributes: [.foregroundColor: NSColor.black,
                                                             .font: NSFont.systemFont(ofSize: 15)])
        raster.unlockFocus()
        picture.image = raster
        trace.append("first frame")
        phase = .judging
        reason = "Compare first frame with independent reference"
    }

    @objc func act(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue, sender.isEnabled else { return }
        switch (phase, id) {
        case (.ready, "start"): start()
        case (.judging, "match"), (.judging, "wrong"), (.judging, "unclear"):
            trace.append("judgement")
            let hasWrongTile = frame?.contains { $0 != desktops.b } == true
            if hasWrongTile || (frame == [desktops.b] && id == "wrong") {
                image = .failed
                stop("wrong-image")
            } else if frame == [desktops.b] && id == "match" {
                image = .confirmed
                phase = .authorizing
                reason = "Awaiting separate authorization for one modeled key"
            } else { stop("image-indeterminate") }
        case (.authorizing, "key"):
            keys.append(ModeledKey())
            trace.append("one key")
            if fixture.echo == true { trace.append("stream echo") }
            trace.append("field monitors")
            delivery = monitors.delivery
            stop("observation-complete")
        case (_, "stop"): stop("operator-stop")
        default: break
        }
        sync()
    }

    func windowWillClose(_ notification: Notification) {
        stop("window-closed")
    }
}

// The regression driver invokes only these window controls. Snapshots contain
// structure and verdicts, never an image, marker, or field contents.
struct Passage: Decodable { let fixture: Fixture?; let actions: [String] }

func snapshot(_ w: Walkthrough) -> [String: Any] {
    let ref = w.reference.stringValue
    let text = w.results.stringValue
    return [
        "visible": w.window.isVisible, "scope": w.column.arrangedSubviews.first.flatMap { $0 as? NSTextField }?.stringValue ?? "",
        "reference": ref.contains(w.desktops.b.content) && ref.contains(w.desktops.b.marker) && ref.contains(w.desktops.a.marker),
        "trace": w.trace, "gateView": w.gates.stringValue, "result": text,
        "frame": !w.picture.isHidden && w.picture.image != nil,
        "disposed": w.picture.image == nil && w.frame == nil && w.picture.isHidden && w.caption.isHidden,
        "caption": w.caption.isHidden ? "" : w.caption.stringValue,
        "enabled": w.buttons.filter { $0.value.isEnabled }.keys.sorted(),
        "keys": w.keys.count, "plain": w.keys.allSatisfy { $0.character == "x" && $0.modifiers.isEmpty && $0.destination == "inert test field" },
        "writes": w.writes, "pin": w.pin ?? "absent"
    ]
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.finishLaunching()

func present(_ fixture: Fixture) -> Walkthrough {
    let w = Walkthrough(fixture)
    w.window.center()
    w.window.makeKeyAndOrderFront(nil)
    w.window.displayIfNeeded()
    return w
}

if CommandLine.arguments.dropFirst() == ["--exercise-controls"] {
    let passages = try JSONDecoder().decode([Passage].self, from: FileHandle.standardInput.readDataToEndOfFile())
    var reports: [[[String: Any]]] = []
    for passage in passages {
        let w = present(passage.fixture ?? .prepared)
        var states = [snapshot(w)]
        for id in passage.actions {
            if id == "close" { w.window.performClose(nil) }
            else if let button = w.buttons[id] {
                if button.isEnabled { _ = button.sendAction(button.action, to: button.target) }
            } else { fatalError("Unknown control") }
            w.window.displayIfNeeded()
            states.append(snapshot(w))
        }
        reports.append(states)
        w.window.close()
    }
    FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: reports))
} else if CommandLine.arguments.count == 1 {
    final class Lifetime: NSObject, NSApplicationDelegate {
        func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    }
    let lifetime = Lifetime()
    app.delegate = lifetime
    let w = present(.prepared)
    app.activate(ignoringOtherApps: true)
    withExtendedLifetime((w, lifetime)) { app.run() }
} else { exit(2) }
