import AppKit
import SwiftUI
import Combine
import ProductCore
import ProductDemo

// T012 alone may replace the refusing existingServer composition after review.
// Demo proof and its producer are paired; no real composition receives it.
@MainActor func standardProductController() -> ProductController {
    let demo = DemoTransport()
    return ProductController(surfaceVerifier: { mode in
        if mode == .demo { return demo.surfaceVerifier }; return RefusingSurfaceVerifier()
    }) { mode in
        if mode == .demo { return demo }; return AppleListenerAttemptTransport()
    }
}

@MainActor final class ProductUI: NSObject, NSWindowDelegate {
    let controller: ProductController
    let window: NSWindow
    let overview: OverviewView
    private(set) var session: SessionWindow?
    init(controller: ProductController? = nil) {
        let c = controller ?? standardProductController()
        self.controller = c; overview = OverviewView(controller: c)
        window = NSWindow(contentRect: NSRect(x: 100, y: 120, width: 1080, height: 760), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        super.init()
        window.title = "Padded — Connections"; window.isReleasedWhenClosed = false; window.minSize = NSSize(width: 820, height: 620)
        let host = NSHostingView(rootView: OverviewHost(view: overview).frame(maxWidth: .infinity, maxHeight: .infinity))
        host.sizingOptions = []; window.contentView = host
        overview.ui = self; window.delegate = self
        c.onFocusSession = { [weak self] in self?.showSession() }
        c.onChange = { [weak self] in self?.refresh() }
        refresh()
    }
    func show() { window.makeKeyAndOrderFront(nil) }
    func showSession() {
        if session == nil { session = SessionWindow(ui: self) }
        session?.window.makeKeyAndOrderFront(nil); session?.refresh()
    }
    func refresh() { overview.refresh(); session?.refresh() }
    func beginEditor() {
        controller.focus(app: NSApp.isActive, key: window.isKeyWindow, viewport: false, settled: true, editor: true)
        window.makeKeyAndOrderFront(nil); window.makeFirstResponder(overview.fields["label"])
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { controller.close(); NSApp.terminate(nil); return false }
}
struct OverviewHost: NSViewRepresentable {
    let view: OverviewView
    func makeNSView(context: Context) -> OverviewView { view }
    func updateNSView(_ nsView: OverviewView, context: Context) {}
}
@MainActor class ProductBackground: NSView {
    override var isOpaque: Bool { true }
    override func draw(_ dirtyRect: NSRect) { NSColor.windowBackgroundColor.setFill(); bounds.fill() }
}
@MainActor final class OverviewView: ProductBackground, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    let controller: ProductController
    weak var ui: ProductUI?
    let title = NSTextField(labelWithString: "Connections")
    let table = NSTableView()
    let status = NSTextField(wrappingLabelWithString: "")
    let validation = NSTextField(wrappingLabelWithString: "")
    let limitations = NSTextField(wrappingLabelWithString: "Connections stay in memory until you quit. Account creation, import, helper, tasks and sharing are unavailable: no system backend is installed. A connection is not a verified Padded account domain.")
    var fields: [String: NSTextField] = [:], controls: [String: NSButton] = [:]
    let mode = NSPopUpButton(), scenario = NSPopUpButton()
    let detailTitle = NSTextField(labelWithString: "")
    let detailBody = NSTextField(wrappingLabelWithString: "")
    let modeNote = NSTextField(wrappingLabelWithString: "")
    let symbol = NSImageView()
    let scroll = NSScrollView(), editorScroll = NSScrollView()
    let editor = ProductFlippedView()
    let editorTitle = NSTextField(labelWithString: "")
    let nameLabel = NSTextField(labelWithString: "Connection name")
    let modeLabel = NSTextField(labelWithString: "Connection type")
    let scenarioLabel = NSTextField(labelWithString: "Offline experience")
    private var labels: [String: NSTextField] = [:]
    private(set) var isEditing = false, advanced = false
    private var editing: Target?, refreshing = false
    override var isFlipped: Bool { true }
    init(controller: ProductController) {
        self.controller = controller; super.init(frame: NSRect(x: 0, y: 0, width: 1080, height: 760))
        autoresizingMask = [.width, .height]
        title.font = .systemFont(ofSize: 24, weight: .bold); addSubview(title)
        let column = NSTableColumn(identifier: .init("target")); column.width = 250; table.addTableColumn(column)
        table.headerView = nil; table.rowHeight = 70; table.dataSource = self; table.delegate = self
        table.style = .plain; table.selectionHighlightStyle = .none; table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        scroll.hasVerticalScroller = true; scroll.documentView = table; addSubview(scroll)
        for (id, text) in [("add", "Add connection"), ("demo", "Try offline demo"), ("edit", "Edit connection"), ("connect", "Connect"), ("cancel", "Cancel connection"), ("save", "Save connection"), ("dismiss", "Cancel editing"), ("advanced", "Show advanced details")] {
            let b = NSButton(title: text, target: self, action: #selector(action(_:))); b.identifier = .init(id); b.bezelStyle = .rounded; controls[id] = b; addSubview(b)
        }
        controls["demo"]?.contentTintColor = .controlAccentColor; controls["connect"]?.keyEquivalent = "\r"
        detailTitle.font = .systemFont(ofSize: 28, weight: .semibold); detailBody.font = .systemFont(ofSize: 15); detailBody.textColor = .secondaryLabelColor
        status.font = .systemFont(ofSize: 15, weight: .medium)
        limitations.font = .systemFont(ofSize: 11); limitations.textColor = .secondaryLabelColor
        symbol.image = NSImage(systemSymbolName: "desktopcomputer", accessibilityDescription: "Connection")
        symbol.contentTintColor = .controlAccentColor; symbol.imageScaling = .scaleProportionallyUpOrDown
        for v in [detailTitle, detailBody, status, limitations, symbol] { addSubview(v) }
        editorScroll.hasVerticalScroller = true; editorScroll.documentView = editor; editorScroll.drawsBackground = false; addSubview(editorScroll)
        editorTitle.font = .systemFont(ofSize: 24, weight: .semibold); modeNote.textColor = .secondaryLabelColor
        for v in [editorTitle, nameLabel, modeLabel, scenarioLabel, modeNote] { editor.addSubview(v) }
        mode.addItems(withTitles: ["Demo — offline", "Existing VNC server — unavailable"]); mode.target = self; mode.action = #selector(modeChanged); editor.addSubview(mode)
        scenario.addItems(withTitles: ["Explore the demo desktop", "Preview a connection error"]); scenario.target = self; scenario.action = #selector(scenarioChanged); editor.addSubview(scenario)
        for row in [("label", "Connection name"), ("host", "Host or IP address"), ("port", "Port"), ("profile", "Profile ID"), ("digest", "Profile SHA256"), ("trust", "Trust reference"), ("closure", "Closure reference"), ("approval", "Approval reference"), ("surface", "Surface reference")] {
            let field = NSTextField(); field.identifier = .init(row.0); field.delegate = self; fields[row.0] = field; editor.addSubview(field)
            if row.0 != "label" { let label = NSTextField(labelWithString: row.1); labels[row.0] = label; editor.addSubview(label) }
        }
        fields["label"]?.placeholderString = "e.g. Studio desktop"; fields["host"]?.placeholderString = "Enter an explicit destination"
        validation.textColor = .systemRed; addSubview(validation); load(nil); refresh()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) unavailable") }
    func load(_ target: Target?) {
        editing = target; mode.selectItem(at: target?.mode == .existingServer ? 1 : 0)
        let values = ["label": target?.label ?? "Offline demo", "host": target?.host ?? "demo", "port": target?.port ?? "5900", "profile": target?.profileID ?? "demo-bgra-v1", "digest": target?.profileDigest ?? DemoTransport.digest, "trust": target?.trustReference ?? "", "closure": target?.closureReference ?? "", "approval": target?.approvalReference ?? "", "surface": target?.surfaceReference ?? ""]
        for (k, v) in values { fields[k]?.stringValue = v }
        validation.stringValue = ""; scenario.selectItem(at: target?.host == "demo-error" ? 1 : 0); advanced = false
    }
    func draft() -> Target {
        Target(id: editing?.id ?? UUID(), revision: editing?.revision ?? 1, label: fields["label"]!.stringValue, mode: mode.indexOfSelectedItem == 0 ? .demo : .existingServer, host: fields["host"]!.stringValue, port: fields["port"]!.stringValue, profileID: fields["profile"]!.stringValue, profileDigest: fields["digest"]!.stringValue, trustReference: fields["trust"]!.stringValue, closureReference: fields["closure"]!.stringValue, approvalReference: fields["approval"]!.stringValue, surfaceReference: fields["surface"]!.stringValue)
    }
    @objc func modeChanged() {
        for key in ["host", "profile", "digest", "trust", "closure", "approval", "surface"] { fields[key]?.stringValue = "" }
        if mode.indexOfSelectedItem == 0 { fields["host"]?.stringValue = "demo"; fields["profile"]?.stringValue = "demo-bgra-v1"; fields["digest"]?.stringValue = DemoTransport.digest }
        scenario.selectItem(at: 0); validation.stringValue = ""; needsLayout = true; ui?.beginEditor()
    }
    @objc func scenarioChanged() { fields["host"]?.stringValue = scenario.indexOfSelectedItem == 0 ? "demo" : "demo-error" }
    func openEditor(_ target: Target?) { load(target); isEditing = true; needsLayout = true; ui?.beginEditor() }
    func controlTextDidBeginEditing(_ obj: Notification) {
        controller.focus(app: NSApp.isActive, key: window?.isKeyWindow ?? false, viewport: false, settled: true, editor: true)
    }
    @objc func action(_ sender: NSButton) {
        switch sender.identifier?.rawValue {
        case "add": openEditor(nil)
        case "edit": openEditor(controller.selected)
        case "dismiss": isEditing = false; validation.stringValue = ""; refresh()
        case "advanced": advanced.toggle(); needsLayout = true
        case "demo":
            load(nil)
            do { try controller.save(draft()); isEditing = false; refresh(); controller.connect() } catch { showError(error) }
        case "save":
            do { try controller.save(draft()); editing = controller.selected; isEditing = false; validation.stringValue = ""; refresh() } catch { showError(error) }
        case "connect":
            guard !isEditing else { validation.stringValue = "Save or cancel your changes before connecting."; return }
            controller.connect()
        case "cancel": controller.cancel()
        default: break
        }
    }
    func showError(_ error: Error) {
        switch error as? ProductError {
        case .invalidHost: validation.stringValue = "Enter a nonempty host without spaces, URL paths or user information."
        case .invalidPort: validation.stringValue = "Port must be an integer from 1 to 65535."
        case .invalidProfile: validation.stringValue = "Open advanced details and enter a profile ID and lowercase 64-character SHA256 digest."
        default: validation.stringValue = "Connection details are invalid; edit and save again."
        }
    }
    func refresh() {
        refreshing = true; table.reloadData()
        if let id = controller.selectedID, let index = controller.targets.firstIndex(where: { $0.id == id }) { table.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false) }
        refreshing = false
        controls["edit"]?.isEnabled = controller.selected != nil; controls["connect"]?.isEnabled = controller.selected != nil; controls["cancel"]?.isEnabled = controller.binding != nil
        detailTitle.stringValue = controller.selected.map { $0.label.isEmpty ? "Unnamed connection" : $0.label } ?? "Your desktops, together."
        detailBody.stringValue = controller.selected.map {
            $0.mode == .demo ? "OFFLINE DEMO\nExplore a generated desktop without a server, password or network connection. This is not a native backend."
            : "EXISTING VNC SERVER · UNAVAILABLE\n\($0.host):\($0.port)\nA reviewed transport and separate target approval are required. Saving details does not authorize contact."
        } ?? "Add an explicit VNC destination, or explore Padded with an offline demo. Nothing connects until you choose to connect."
        status.stringValue = controller.error.map(errorMessage) ?? connectionStatus(controller); status.textColor = controller.error == nil ? .secondaryLabelColor : .systemRed
        needsLayout = true
    }
    override func layout() {
        super.layout()
        let w = bounds.width, h = bounds.height, x: CGFloat = 304, width = w - 336
        title.frame = NSRect(x: 20, y: 24, width: 250, height: 32); scroll.frame = NSRect(x: 12, y: 78, width: 258, height: h - 196)
        controls["add"]?.frame = NSRect(x: 20, y: h - 100, width: 242, height: 32); controls["demo"]?.frame = NSRect(x: 20, y: h - 58, width: 242, height: 32)
        symbol.frame = NSRect(x: x, y: 60, width: 64, height: 64); detailTitle.frame = NSRect(x: x, y: 150, width: width, height: 42)
        detailBody.frame = NSRect(x: x, y: 206, width: width, height: 120); status.frame = NSRect(x: x, y: 346, width: width, height: 100)
        limitations.frame = NSRect(x: x, y: h - 100, width: width, height: 78)
        controls["connect"]?.title = controller.binding == nil ? (controller.selected?.mode == .demo ? "Open demo" : "Connect") : "Show session"
        controls["connect"]?.frame = NSRect(x: x, y: h - 158, width: 156, height: 36); controls["edit"]?.frame = NSRect(x: x + 166, y: h - 158, width: 156, height: 36)
        controls["cancel"]?.frame = NSRect(x: x + 332, y: h - 158, width: max(140, width - 332), height: 36)
        if width < 510 { controls["cancel"]?.frame = NSRect(x: x, y: h - 204, width: 156, height: 36); status.frame.size.height = max(60, h - 560) }
        for v in [symbol, detailTitle, detailBody, status] { v.isHidden = isEditing }
        for id in ["edit", "connect", "cancel"] { controls[id]?.isHidden = isEditing || controller.selected == nil }
        controls["cancel"]?.isHidden = isEditing || controller.binding == nil
        editorScroll.isHidden = !isEditing
        for id in ["save", "dismiss", "advanced"] { controls[id]?.isHidden = !isEditing }
        validation.isHidden = !isEditing && validation.stringValue.isEmpty; validation.frame = NSRect(x: x, y: h - 208, width: width, height: 48)
        editorScroll.frame = NSRect(x: x, y: 28, width: width, height: h - 252)
        let ew = max(420, width - 18), real = mode.indexOfSelectedItem == 1
        editor.frame = NSRect(x: 0, y: 0, width: ew, height: advanced ? 1000 : (real ? 500 : 350))
        editorTitle.stringValue = editing == nil ? "New connection" : "Edit connection"; editorTitle.frame = NSRect(x: 0, y: 0, width: ew, height: 36)
        nameLabel.frame = NSRect(x: 0, y: 58, width: ew, height: 22); fields["label"]?.frame = NSRect(x: 0, y: 86, width: ew, height: 28)
        modeLabel.frame = NSRect(x: 0, y: 132, width: ew, height: 22); mode.frame = NSRect(x: 0, y: 158, width: ew, height: 30)
        modeNote.stringValue = real ? "Unavailable in this build. No server is contacted. Nonsecret references do not establish trust, approval or surface authority." : "Ready to explore. Generated pixels only; no host, password or approval is needed. Advanced values identify this offline fixture, not a real server."
        modeNote.frame = NSRect(x: 0, y: 204, width: ew, height: 66)
        scenarioLabel.isHidden = real; scenario.isHidden = real
        scenarioLabel.frame = NSRect(x: 0, y: 280, width: ew, height: 22); scenario.frame = NSRect(x: 0, y: 308, width: ew, height: 30)
        var y: CGFloat = real ? 282 : 360
        for key in ["host", "port", "profile", "digest", "trust", "closure", "approval", "surface"] {
            let visible = advanced || (real && ["host", "port"].contains(key)); fields[key]?.isHidden = !visible; labels[key]?.isHidden = !visible
            if visible { labels[key]?.frame = NSRect(x: 0, y: y, width: ew, height: 22); fields[key]?.frame = NSRect(x: 0, y: y + 26, width: ew, height: 28); y += 76 }
        }
        editor.frame.size.height = max(editorScroll.bounds.height, y + 12)
        controls["advanced"]?.title = advanced ? "Hide advanced details" : "Show advanced details"; controls["advanced"]?.frame = NSRect(x: x, y: h - 150, width: width, height: 30)
        controls["save"]?.frame = NSRect(x: x, y: h - 108, width: 170, height: 34); controls["dismiss"]?.frame = NSRect(x: x + 180, y: h - 108, width: 150, height: 34); limitations.isHidden = isEditing
    }
    func numberOfRows(in tableView: NSTableView) -> Int { controller.targets.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let t = controller.targets[row], cell = TargetCell(selected: controller.selectedID == controller.targets[row].id, width: tableView.bounds.width)
        let text = NSTextField(wrappingLabelWithString: "\(t.label.isEmpty ? "Unnamed connection" : t.label)\n\(t.mode == .demo ? "Offline demo" : t.host + ":" + t.port) · \(t.id.uuidString.prefix(8))")
        text.font = .systemFont(ofSize: 13); text.lineBreakMode = .byTruncatingTail; text.maximumNumberOfLines = 2
        text.frame = NSRect(x: 8, y: 12, width: max(180, tableView.bounds.width - 24), height: 44); text.autoresizingMask = [.width]; cell.addSubview(text); return cell
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !refreshing, controller.targets.indices.contains(table.selectedRow) else { return }
        let t = controller.targets[table.selectedRow]; isEditing = false; controller.select(t.id); load(t); needsLayout = true
    }
}
@MainActor final class ProductFlippedView: NSView { override var isFlipped: Bool { true } }
@MainActor final class TargetCell: NSView {
    let selected: Bool
    init(selected: Bool, width: CGFloat) { self.selected = selected; super.init(frame: NSRect(x: 0, y: 0, width: width, height: 70)) }
    required init?(coder: NSCoder) { fatalError("init(coder:) unavailable") }
    override func draw(_ dirtyRect: NSRect) {
        if selected { NSColor.controlAccentColor.withAlphaComponent(0.14).setFill(); NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 8, yRadius: 8).fill() }
    }
}
@MainActor final class SessionBackground: ProductBackground {
    var arrange: (() -> Void)?
    override func layout() { super.layout(); arrange?() }
}
@MainActor func connectionStatus(_ c: ProductController) -> String {
    switch c.state {
    case "connecting": return c.selected?.mode == .demo ? "Opening offline demo… You can cancel at any time." : "Connecting… You can cancel at any time."
    case "awaitingSurface": return "Endpoint authenticated. Awaiting independently verified surface; pixels and input are blocked."
    case "connected": return c.selected?.mode == .demo ? "Demo is open. Synthetic surface authority only." : "Connected to the approved current surface."
    default: return c.selected == nil ? "No connections yet. Try the offline demo to get started." : "Not connected. Selection and editing never connect automatically."
    }
}
func errorMessage(_ e: ProductError) -> String {
    switch e {
    case .unavailableTransport: return "Existing-server transport is unavailable until exact closure review and target approval. No contact was made."
    case .listenerTargetRejected: return "Use the individually approved numeric loopback address and TCP port 5900. No contact was made."
    case .listenerProfileUnverified: return "The saved profile does not match the reviewed listener-check profile. Select the reviewed connection details."
    case .listenerBuildUnsupported: return "This macOS build has no supported listener-check format. Use a reviewed build."
    case .listenerEvidenceUnavailable: return "The listener check is unavailable until its format is verified for this macOS build and standard-user context. No contact was made."
    case .listenerDiagnosticUnavailable: return "The system listener diagnostic is unavailable. Use a reviewed configuration."
    case .listenerDiagnosticDenied: return "The standard-user listener check was denied. Existing-server connection is unavailable in this context."
    case .listenerDiagnosticTimedOut: return "The system listener check exceeded its time limit. Reconnect to run a fresh check."
    case .listenerDiagnosticFailed: return "The system listener check failed. Confirm that the saved target is the approved Screen Sharing service."
    case .listenerOutputTruncated: return "The system listener report was incomplete. A complete reviewed report is required."
    case .listenerOutputTooLarge: return "The system listener report exceeded its size limit. Review diagnostic compatibility before retrying."
    case .listenerFormatUnsupported: return "The system listener report did not match the reviewed format. Check build compatibility."
    case .listenerWrongJob: return "The system report identified a different service. The approved Screen Sharing job is required."
    case .listenerMissing: return "The system did not report the required Screen Sharing listener. Confirm the approved service is available."
    case .listenerInactive: return "The system reported an inactive Screen Sharing listener. Confirm that the approved service is available."
    case .listenerNotPassive: return "The reported Screen Sharing socket was not in listener mode. Review the saved configuration."
    case .listenerAmbiguous: return "The system listener report or mapping was ambiguous. Review the configuration before retrying."
    case .listenerMappingUnsupported: return "The report could not establish the reviewed TCP service mapping. Check configuration compatibility."
    case .listenerWrongPort: return "The reported TCP service did not map to port 5900. No contact was made."
    case .listenerExpired: return "The listener observation expired. Reconnect to run a fresh check."
    case .listenerContradiction: return "The listener check was contradicted before login. The attempt stopped without sending credentials."
    case .listenerLoginUnavailable: return "Existing-server login is unavailable until the transport and target are reviewed and approved. No credentials were sent."
    case .unsupportedProfile: return "This connection profile is unsupported. Create a new Demo connection to restore its built-in profile."
    case .unsupportedInput: return "Input unavailable: basic ASCII, arrows and own-window modifiers only; no IME/dead keys/system chords."
    case .timeout: return "Connection stopped: the destination did not respond. Reconnect when ready."
    case .peerRejected: return "Connection stopped: the server identity could not be verified."
    case .authenticationRejected: return "Connection stopped: authentication was rejected. No alternative server was selected."
    case .credentialUnavailable: return "Connection stopped: approved credential entry is unavailable."
    case .surfaceRejected, .surfaceInvalidated: return "Connection stopped: current surface authority is absent, invalid or revoked. No pixels or input are permitted."
    case .budgetExceeded: return "Connection stopped: the bounded resource envelope was exceeded."
    case .transportFailed: return "Connection stopped. Check the destination or reconnect. In the error demo this failure is intentional."
    case .invalidWire, .invalidFrame: return "Connection stopped: an invalid or unsupported response was received."
    case .staleAuthority: return "Connection stopped because its details changed. Select the current connection and reconnect."
    case .cancelled: return "Connection cancelled. Reconnect when ready."
    default: return "Connection details are invalid. Edit the destination and try again."
    }
}
@MainActor final class PixelView: NSView {
    weak var session: SessionWindow?
    var ownedFrame: SurfaceFrame? { didSet { needsDisplay = true } }
    private(set) var drawCount = 0
    override var acceptsFirstResponder: Bool { true }
    override var isFlipped: Bool { true }
    override func becomeFirstResponder() -> Bool { session?.focus(); return true }
    override func resignFirstResponder() -> Bool { modifiers = []; session?.focus(viewport: false); return true }
    var displayRect: NSRect {
        guard let f = ownedFrame else { return bounds }
        let scale = min(bounds.width / CGFloat(f.width), bounds.height / CGFloat(f.height))
        let size = NSSize(width: CGFloat(f.width) * scale, height: CGFloat(f.height) * scale)
        return NSRect(x: (bounds.width - size.width)/2, y: (bounds.height - size.height)/2, width: size.width, height: size.height)
    }
    override func draw(_ dirtyRect: NSRect) {
        drawCount += 1; NSColor.black.setFill(); bounds.fill()
        guard let resource = ownedFrame, let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState(); context.interpolationQuality = .none; context.translateBy(x: 0, y: bounds.height); context.scaleBy(x: 1, y: -1)
        let r = displayRect; resource.draw(in: context, rect: CGRect(x: r.minX, y: bounds.height - r.maxY, width: r.width, height: r.height)); context.restoreGState()
    }
    override func keyDown(with event: NSEvent) { key(event, down: true) }
    override func keyUp(with event: NSEvent) { key(event, down: false) }
    func key(_ event: NSEvent, down: Bool) {
        guard !event.modifierFlags.contains(.command), !event.modifierFlags.contains(.option), let c = event.charactersIgnoringModifiers, c.unicodeScalars.count == 1, let scalar = c.unicodeScalars.first else { session?.ui?.controller.unsupportedInput(); return }
        let special: [UInt32: UInt32] = [0xf700: 0xff52, 0xf701: 0xff54, 0xf702: 0xff51, 0xf703: 0xff53, 13: 0xff0d, 27: 0xff1b, 127: 0xff08, 9: 0xff09]
        guard let key = special[scalar.value] ?? ((32...126).contains(scalar.value) ? scalar.value : nil) else { session?.ui?.controller.unsupportedInput(); return }
        session?.ui?.controller.key(key, down: down)
    }
    private var modifiers: NSEvent.ModifierFlags = []
    func clearModifiers() { modifiers = [] }
    override func flagsChanged(with event: NSEvent) {
        if event.modifierFlags.contains(.command) || event.modifierFlags.contains(.option) { session?.ui?.controller.disengage(); modifiers = []; return }
        for (flag, key) in [(NSEvent.ModifierFlags.shift, UInt32(0xffe1)), (.control, UInt32(0xffe3))] where modifiers.contains(flag) != event.modifierFlags.contains(flag) { session?.ui?.controller.key(key, down: event.modifierFlags.contains(flag)) }
        modifiers = event.modifierFlags
    }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(self); pointer(event, buttons: 1) }
    override func mouseUp(with event: NSEvent) { pointer(event, buttons: 0) }
    override func mouseDragged(with event: NSEvent) { pointer(event, buttons: 1) }
    override func rightMouseDown(with event: NSEvent) { pointer(event, buttons: 4) }
    override func rightMouseUp(with event: NSEvent) { pointer(event, buttons: 0) }
    func pointer(_ event: NSEvent, buttons: UInt8) {
        let p = convert(event.locationInWindow, from: nil), r = displayRect
        guard r.contains(p), let f = ownedFrame else { return }
        session?.ui?.controller.pointer(x: UInt16(min(f.width - 1, Int((p.x - r.minX)/r.width*CGFloat(f.width)))), y: UInt16(min(f.height - 1, Int((p.y - r.minY)/r.height*CGFloat(f.height)))), buttons: buttons)
    }
}
@MainActor final class SessionWindow: NSObject, NSWindowDelegate {
    weak var ui: ProductUI?
    let window: NSWindow, pixels = PixelView(frame: .zero)
    let status = NSTextField(wrappingLabelWithString: "")
    let sessionTitle = NSTextField(labelWithString: "")
    let placeholder = NSTextField(wrappingLabelWithString: "")
    let limitations = NSTextField(wrappingLabelWithString: "Own-window basic input only. No IME, dead keys, system shortcuts, clipboard, files or remote resizing. Demo acknowledgement is not remote/physical delivery. Click viewport to engage; local controls always remain available.")
    var controls: [String: NSButton] = [:]
    private(set) var transitioning = false, settled = true, fullscreenFailure = false
    private var observers: [NSObjectProtocol] = []
    init(ui: ProductUI) {
        self.ui = ui; window = NSWindow(contentRect: NSRect(x: 160, y: 160, width: 1000, height: 700), styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        super.init(); window.title = "Padded — Session"; window.isReleasedWhenClosed = false; window.minSize = NSSize(width: 900, height: 650); window.delegate = self; window.collectionBehavior = [.fullScreenPrimary]
        let root = SessionBackground(frame: NSRect(x: 0, y: 0, width: 1000, height: 700)); root.autoresizingMask = [.width, .height]
        sessionTitle.font = .systemFont(ofSize: 21, weight: .semibold); root.addSubview(sessionTitle); status.font = .systemFont(ofSize: 12); root.addSubview(status)
        pixels.session = self; root.addSubview(pixels); placeholder.alignment = .center; placeholder.font = .systemFont(ofSize: 18, weight: .medium); placeholder.textColor = .white; pixels.addSubview(placeholder)
        for a in [("fullscreen", "Fullscreen"), ("exit", "Exit fullscreen"), ("disengage", "Disengage"), ("disconnect", "Disconnect"), ("reconnect", "Reconnect"), ("back", "Connections")] {
            let b = NSButton(title: a.1, target: self, action: #selector(action(_:))); b.bezelStyle = .rounded; b.identifier = .init(a.0); controls[a.0] = b; root.addSubview(b)
        }
        limitations.font = .systemFont(ofSize: 11); limitations.textColor = .secondaryLabelColor; root.addSubview(limitations)
        root.arrange = { [weak self, weak root] in
            guard let self, let root else { return }
            let w = root.bounds.width, h = root.bounds.height
            self.sessionTitle.frame = NSRect(x: 24, y: h - 50, width: w - 48, height: 28); self.status.frame = NSRect(x: 24, y: h - 122, width: w - 48, height: 66)
            self.pixels.frame = NSRect(x: 24, y: 156, width: w - 48, height: h - 290); self.placeholder.frame = NSRect(x: 24, y: max(12, self.pixels.bounds.midY - 42), width: self.pixels.bounds.width - 48, height: 84)
            let ids = ["fullscreen", "exit", "disengage", "disconnect", "reconnect", "back"], bw = (w - 48)/6
            for (i, id) in ids.enumerated() { self.controls[id]?.frame = NSRect(x: 24 + CGFloat(i)*bw, y: 104, width: bw - 6, height: 34) }
            self.limitations.frame = NSRect(x: 24, y: 18, width: w - 48, height: 70)
        }
        window.contentView = root; root.needsLayout = true
        for name in [NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.focus() } })
        }
    }
    func refresh() {
        guard let c = ui?.controller else { return }
        pixels.ownedFrame = settled ? c.frame : nil
        sessionTitle.stringValue = c.selected?.label.isEmpty == false ? c.selected!.label : "Connection session"
        let mode = c.selected?.mode == .existingServer ? "EXISTING VNC SERVER" : "OFFLINE DEMO · Generated pixels, synthetic authority, not a native backend"
        status.stringValue = "\(mode)\n\(c.error.map(errorMessage) ?? connectionStatus(c))\nInput: \(c.canInput ? "engaged" : "disengaged") · Releases: \(c.releaseStatus)\(fullscreenFailure ? " · Fullscreen failed; windowed view available" : "")"
        placeholder.isHidden = pixels.ownedFrame != nil
        placeholder.stringValue = c.error.map(errorMessage) ?? (c.state == "connecting" ? "Opening connection…\nCancel or return to Connections at any time." : (c.state == "awaitingSurface" ? "Awaiting verified surface.\nPixels and input are blocked." : "Session is closed.\nReconnect or return to Connections."))
        window.contentView?.needsLayout = true
    }
    func focus(viewport: Bool? = nil) {
        if !NSApp.isActive || !window.isKeyWindow || viewport == false || !settled || transitioning { pixels.clearModifiers() }
        ui?.controller.focus(app: NSApp.isActive, key: window.isKeyWindow, viewport: viewport ?? (window.firstResponder === pixels), settled: settled && !transitioning, editor: ui?.overview.isEditing ?? false)
    }
    @objc func action(_ sender: NSButton) {
        guard let c = ui?.controller else { return }
        switch sender.identifier?.rawValue {
        case "fullscreen": if !transitioning && !window.styleMask.contains(.fullScreen) { transition(); window.toggleFullScreen(nil) }
        case "exit": if !transitioning && window.styleMask.contains(.fullScreen) { transition(); window.toggleFullScreen(nil) }
        case "disengage": window.makeFirstResponder(nil); c.disengage()
        case "disconnect": c.cancel()
        case "reconnect": c.reconnect()
        case "back": c.cancel(); window.orderOut(nil); ui?.show()
        default: break
        }
    }
    func transition() { transitioning = true; settled = false; focus(); refresh() }
    func windowWillEnterFullScreen(_ notification: Notification) { transition() }
    func windowWillExitFullScreen(_ notification: Notification) { transition() }
    func windowDidEnterFullScreen(_ notification: Notification) { finishTransition() }
    func windowDidExitFullScreen(_ notification: Notification) { finishTransition() }
    func finishTransition() { transitioning = false; settled = true; fullscreenFailure = false; focus(); refresh() }
    func windowDidFailToEnterFullScreen(_ window: NSWindow) { fullscreenFailure = true; transitioning = false; settled = true; focus(); refresh() }
    func windowDidFailToExitFullScreen(_ window: NSWindow) { fullscreenFailure = true; transitioning = false; settled = true; focus(); refresh() }
    func windowDidResignKey(_ notification: Notification) { focus(viewport: false) }
    func windowDidBecomeKey(_ notification: Notification) { focus() }
    func windowShouldClose(_ sender: NSWindow) -> Bool { ui?.controller.close(); window.orderOut(nil); return false }
}
// Denial precedes traversal/allocation/output. Normal builds cannot mint this
// composition-specific synthetic own-view capability.
final class EvidenceBoundary {
    private let syntheticOwnView: Bool
    init() { syntheticOwnView = false }
    private init(syntheticOwnView: Bool) { self.syntheticOwnView = syntheticOwnView }
    #if PRODUCT_OWN_VIEW
    static func ownViewDemo() -> EvidenceBoundary { EvidenceBoundary(syntheticOwnView: true) }
    #endif
    func authorize(mode: ProductMode, secureEntry: Bool, category: String) -> Bool {
        guard syntheticOwnView, mode == .demo, !secureEntry else { return false } // PRIVACY_BEFORE_WRITE
        return ["synthetic-overview", "synthetic-session"].contains(category)
    }
}
