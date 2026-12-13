import SwiftUI
import CryptoKit
import os

private struct ViewerError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

private final class OpeningCancellation: Sendable {
    private struct State {
        var cancelled = false
        var enteredHandshake = false
        var socket: Int32?
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    var isCancelled: Bool { state.withLock { $0.cancelled } }

    func watch(_ socket: Int32) -> Bool {
        state.withLock {
            guard !$0.cancelled else { return false }
            // LibVNCClient can close its descriptor on failure. Keep a separate
            // descriptor so a concurrent cancel cannot shut down a recycled one.
            let duplicate = fcntl(socket, F_DUPFD_CLOEXEC, 0)
            guard duplicate >= 0 else { return false }
            var enabled: Int32 = 1
            guard setsockopt(socket, SOL_SOCKET, SO_NOSIGPIPE, &enabled,
                             socklen_t(MemoryLayout<Int32>.size)) == 0 else {
                Darwin.close(duplicate)
                return false
            }
            $0.socket = duplicate
            $0.enteredHandshake = true
            return true
        }
    }

    func cancel() -> Bool {
        state.withLock {
            $0.cancelled = true
            if let socket = $0.socket { shutdown(socket, SHUT_RDWR) }
            return $0.enteredHandshake
        }
    }

    func finish() {
        state.withLock {
            if let socket = $0.socket { Darwin.close(socket) }
            $0.socket = nil
        }
    }
}

// Keep the C client, including its mutable framebuffer, on one serial executor.
actor Connection {
    private let queue = DispatchSerialQueue(label: "cz.poboril.padded.connection")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var handle: OpaquePointer?
    private var sequence: UInt64 = 0
    private var sessions: ConsoleSession.Pair?
    private var nextSessionCheck = ContinuousClock.now
    private var waitingSince: ContinuousClock.Instant?
    private var refreshRequested = false
    private let opening = OpeningCancellation()

    @discardableResult
    nonisolated func cancelOpening() -> Bool { opening.cancel() }

    @MainActor
    func open(account: String, allowLogin: Bool = false, password: () async throws -> String) async throws {
        let trust = ScreenSharingTrust.local
        try await withTaskCancellationHandler {
            do {
                try Task.checkCancellation()
                let key = try await readHostKey(account: account, allowLogin: allowLogin)
                try Task.checkCancellation()
                let attempt = try trust.begin(fingerprint: Data(SHA256.hash(data: key)))
                defer { trust.end(attempt) }
                let secret = try await password()
                try Task.checkCancellation()
                try trust.check(attempt)
                try await authenticate(key: key, account: account, password: secret)
                try Task.checkCancellation()
                try trust.confirm(attempt)
                try await finishOpening()
                try Task.checkCancellation()
            } catch {
                await close()
                throw error
            }
        } onCancel: {
            self.cancelOpening()
        }
    }

    private func readHostKey(account: String, allowLogin: Bool) throws -> Data {
        guard !opening.isCancelled else { throw CancellationError() }
        var record = passwd()
        var result: UnsafeMutablePointer<passwd>?
        var buffer = [CChar](repeating: 0, count: 16384)
        let capacity = buffer.count
        guard !account.utf8.contains(0), (1...63).contains(account.utf8.count),
              getpwnam_r(account, &record, &buffer, capacity, &result) == 0, result != nil
        else { throw ViewerError("Místní účet domény se nepodařilo ověřit.") }
        sessions = try ConsoleSession.current(target: record.pw_uid, allowLogin: allowLogin)
        guard tm_vnc_available() != 0 else { throw ViewerError("Chybí knihovna virtuálních relací.") }
        guard let client = tm_vnc_create("127.0.0.1", 5900, "", "") else {
            throw ViewerError("VNC klienta se nepodařilo vytvořit.")
        }
        handle = client
        var der = [UInt8](repeating: 0, count: 294)
        let received = padded_vnc_read_host_key(client, &der, { socket, context in
            guard let context else { return 0 }
            let cancellation = Unmanaged<OpeningCancellation>.fromOpaque(context).takeUnretainedValue()
            return cancellation.watch(socket) ? 1 : 0
        }, Unmanaged.passUnretained(opening).toOpaque())
        guard !opening.isCancelled else { throw CancellationError() }
        guard received != 0 else { throw ViewerError(String(cString: tm_vnc_error(client))) }
        return Data(der)
    }

    private func checkSessions(force: Bool = true) throws {
        guard let sessions else { throw ConsoleSession.Failure.changed }
        guard force || .now >= nextSessionCheck else { return }
        do {
            try sessions.check()
            nextSessionCheck = .now.advanced(by: .milliseconds(250))
        } catch {
            // Invalidate queued input, including key releases during close.
            self.sessions = nil
            throw error
        }
    }

    private func authenticate(key: Data, account: String, password: String) throws {
        guard !opening.isCancelled, let handle else { throw CancellationError() }
        try checkSessions()
        guard !account.isEmpty, account.utf8.count <= 63, password.utf8.count <= 63,
              !account.utf8.contains(0), !password.utf8.contains(0)
        else { throw ViewerError("ARD vyžaduje jméno a heslo do 63 bajtů bez nulového znaku.") }
        let accepted = key.withUnsafeBytes { bytes in
            padded_vnc_authenticate(handle, bytes.bindMemory(to: UInt8.self).baseAddress, account, password,
                                    sessions?.target == nil ? 1 : 0)
        }
        guard !opening.isCancelled else { throw CancellationError() }
        guard accepted != 0 else { throw ViewerError(String(cString: tm_vnc_error(handle))) }
    }

    private func finishOpening() throws {
        guard !opening.isCancelled, let handle else { throw CancellationError() }
        defer { opening.finish() }
        try checkSessions()
        let raw = UserDefaults.standard.bool(forKey: "useRawFramebuffer")
        guard let plan = sessions else { throw ConsoleSession.Failure.changed }
        let connected = padded_vnc_finish(handle, raw ? 1 : 0, plan.target == nil ? 1 : 0)
        guard !opening.isCancelled else { throw CancellationError() }
        guard connected != 0 else { throw ViewerError(String(cString: tm_vnc_error(handle))) }
        sessions = try plan.connected(ConsoleSession.current(target: plan.uid))
    }

    enum Update { case unchanged, waiting, frame(CGImage) }

    func resize(_ target: WindowResolution, requireFrame: Bool = true) -> ResizeAttempt {
        guard !Task.isCancelled, let handle else { return .failed }
        do { try checkSessions() } catch { return .failed }
        guard !requireFrame || tm_vnc_sequence(handle) != 0 else { return .notReady }
        let result = padded_resize_display(handle, target.width, target.height, target.pixelWidth, target.pixelHeight)
        if result < 0 {
            // A partial write may have left the stream between messages.
            tm_vnc_destroy(handle)
            self.handle = nil
        }
        return result == 1 ? .sent : .failed
    }

    #if PADDED_TEST_APP || PADDED_LIVE_INPUT_CHECK
    func firstTestFrame() throws -> CGImage {
        // Ask for a different virtual size if the original display keeps
        // sending only dirty rectangles. Never publish a partial framebuffer.
        for size in [CGSize(width: 960, height: 600), CGSize(width: 1080, height: 660)] {
            guard let target = WindowResolution(size: size, scale: 2),
                  resize(target, requireFrame: false) == .sent else {
                throw ViewerError("Testovací konfiguraci virtuálního displeje se nepodařilo odeslat.")
            }
            waitingSince = nil
            refreshRequested = false
            let deadline = ContinuousClock.now.advanced(by: .seconds(9))
            while .now < deadline {
                try Task.checkCancellation()
                if case .frame(let image) = try poll(),
                   image.width == target.pixelWidth, image.height == target.pixelHeight {
                    return image
                }
            }
        }
        throw ViewerError("Ani po dvou testovacích konfiguracích nedorazil úplný snímek.")
    }
    #endif

    func poll() throws -> Update {
        guard let client = handle else { throw ViewerError("Odpojeno.") }
        guard tm_vnc_poll(client, 40) >= 0 else { throw ViewerError(String(cString: tm_vnc_error(client))) }
        try checkSessions(force: false)
        let current = tm_vnc_sequence(client)
        guard current != 0 else {
            sequence = 0
            let start = waitingSince ?? .now
            waitingSince = start
            let elapsed = start.duration(to: .now)
            if elapsed >= .seconds(20) {
                throw ViewerError("Relace se připojila, ale ani po obnově nedorazil úplný snímek.")
            }
            if elapsed >= .seconds(3), !refreshRequested {
                guard tm_vnc_request_frame(client) != 0 else {
                    throw ViewerError("Nepodařilo se vyžádat úplný snímek.")
                }
                refreshRequested = true
            }
            return .waiting
        }
        waitingSince = nil
        refreshRequested = false
        guard sequence != current else { return .unchanged }
        let width = Int(tm_vnc_width(client)), height = Int(tm_vnc_height(client))
        guard let pixels = tm_vnc_pixels(client), WindowResolution.supportsPixels(width: width, height: height),
              let provider = CGDataProvider(data: Data(bytes: pixels, count: width * height * 4) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: [.byteOrder32Little, CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)],
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { throw ViewerError("Neplatný obraz relace.") }
        sequence = current
        return .frame(image)
    }

    private var pressed = Set<UInt32>()
    private var lastPointer: (Int32,Int32,Int32) = (0,0,0)

    private func key(_ handle: OpaquePointer, _ symbol: UInt32, down: Bool) throws {
        guard tm_vnc_key(handle, symbol, down ? 1 : 0) != 0 else { throw ViewerError("Spojení nepřijalo klávesu.") }
        if down { pressed.insert(symbol) } else { pressed.remove(symbol) }
    }

    func input(_ event: DesktopInput) throws {
        guard let handle else { throw ViewerError("Odpojeno.") }
        try checkSessions(force: false)
        if case .release = event {
            var ok = true
            for symbol in pressed where tm_vnc_key(handle, symbol, 0) == 0 { ok = false }
            pressed.removeAll()
            if lastPointer.2 != 0 { ok = tm_vnc_pointer(handle, lastPointer.0, lastPointer.1, 0) != 0 && ok }
            lastPointer.2 = 0
            guard ok else { throw ViewerError("Nepodařilo se uvolnit vzdálený vstup.") }
            return
        }
        guard tm_vnc_sequence(handle) != 0 else { return }
        switch event {
        case .release: break
        case .typedSymbol(let symbol):
            // Send the layout's final character, without applying Option/Shift
            // a second time on the remote Mac. Restore either side if held.
            let modifiers = [UInt32(0xffe9), 0xffea, 0xffe1, 0xffe2].filter(pressed.contains)
            for modifier in modifiers { try key(handle, modifier, down: false) }
            try key(handle, symbol, down: true)
            try key(handle, symbol, down: false)
            for modifier in modifiers { try key(handle, modifier, down: true) }
        case .shortcut(let symbol, let modifier):
            let needsModifier = pressed.isDisjoint(with: [modifier, modifier + 1])
            if needsModifier { try key(handle, modifier, down: true) }
            try key(handle, symbol, down: true)
            try key(handle, symbol, down: false)
            if needsModifier { try key(handle, modifier, down: false) }
        case .key(let symbol, let down):
            try key(handle, symbol, down: down)
        case .pointer(let x, let y, let mask, _):
            guard tm_vnc_pointer(handle, x, y, mask) != 0 else { throw ViewerError("Spojení nepřijalo událost myši.") }
            lastPointer = (x,y,mask)
        case .wheel(let x, let y, let delta):
            guard tm_vnc_scroll(handle, x, y, 0, delta) != 0 else { throw ViewerError("Spojení nepřijalo posun.") }
        }
    }

    func close() {
        opening.finish()
        try? input(.release)
        if let handle { tm_vnc_destroy(handle) }
        handle = nil
    }
}

@MainActor
final class Viewer: ObservableObject {
    enum ResolutionStatus { case sending, sent, failed }

    let account: String
    @Published private(set) var resolutionRequest: (target: WindowResolution, status: ResolutionStatus)?

    func resize(to target: WindowResolution?) async {
        #if !PADDED_TEST_APP
        guard !Task.isCancelled else { return }
        resolutionRequest = nil
        guard let target, let client = connection, image != nil else { return }
        do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
        guard !Task.isCancelled, connection === client, image != nil else { return }
        resolutionRequest = (target, .sending)
        guard let result = await ResizeAttempt.sendWithRetry(send: {
            guard self.connection === client, self.image != nil else { return nil }
            return await client.resize(target)
        }), !Task.isCancelled, connection === client, image != nil else { return }
        resolutionRequest = (target, result == .sent ? .sent : .failed)
        #endif
    }
    @Published var status = "Cíl: 127.0.0.1:5900"
    @Published var image: CGImage?
    @Published var active = false
    @Published private(set) var controlling = false
    private var pending: [DesktopInput] = []
    private var connection: Connection?
    private var opening: Task<Void, Never>?
    private var closing: Task<Void, Never>?

    init(account: String) { self.account = account }

    @Published private(set) var signedOut = false

    func connect(password entered: String = "", allowLogin: Bool = false) {
        guard !active else { return }
        signedOut = false
        let user = account.trimmingCharacters(in: .whitespacesAndNewlines)
        let client = Connection()
        connection = client
        active = true
        controlling = false
        pending.removeAll()
        status = allowLogin ? "Přihlašuji účet \(user)…" : "Připojování účtu \(user)…"
        let previousClose = closing
        opening = Task {
            defer {
                if connection === client { opening = nil }
            }
            await previousClose?.value
            guard connection === client else { return }
            do {
                try await client.open(account: user, allowLogin: allowLogin) {
                    let secret = try await (entered.isEmpty ? LoginStore.load(user) : entered)
                    guard let secret, !secret.isEmpty else {
                        throw ViewerError("Pro tento účet zadej heslo ručně.")
                    }
                    return secret
                }
                guard connection === client else { return }
                #if PADDED_TEST_APP
                let initialFrame = try await client.firstTestFrame()
                guard connection === client else { return }
                NSLog("Padded Test: first VNC frame %d × %d", initialFrame.width, initialFrame.height)
                image = initialFrame
                #endif
                var storageNote = ""
                if !entered.isEmpty {
                    do { try LoginStore.save(entered, for: user) }
                    catch { storageNote = " Heslo nebylo uloženo: \(error.localizedDescription)" }
                }
                status = "Připojeno jako \(user)." + storageNote
                receiveFrames(from: client)
            } catch {
                if connection === client {
                    if case ConsoleSession.Failure.signedOut = error { signedOut = true }
                    disconnect(error.localizedDescription)
                }
            }
        }
    }

    private func receiveFrames(from client: Connection) {
        Task {
            do {
                while connection === client {
                    // Yield between sends: focus loss can discard queued input
                    // before the next event reaches the transport.
                    for _ in 0..<8 where !pending.isEmpty {
                        let event = pending.removeFirst()
                        try await client.input(event)
                        guard connection === client else { return }
                    }
                    let update = try await client.poll()
                    guard connection === client else { return }
                    switch update {
                    case .unchanged: break
                    case .waiting: if image != nil { detach(); image = nil }
                    case .frame(let frame):
                        #if PADDED_TEST_APP
                        if image == nil { NSLog("Padded Test: first VNC frame %d × %d", frame.width, frame.height) }
                        #endif
                        image = frame
                    }
                }
            } catch {
                if connection === client { disconnect(error.localizedDescription) }
            }
        }
    }

    func enqueue(_ event: DesktopInput) {
        guard controlling, connection != nil, image != nil else { return }
        if event.canReplace(pending.last) {
            pending[pending.count - 1] = event
        } else if pending.count < 128 {
            pending.append(event)
        } else {
            detach()
        }
    }

    func attach() {
        guard !controlling, image != nil else { return }
        controlling = true
    }

    func detach() {
        guard controlling else { return }
        controlling = false
        pending = [.release]
    }

    func disconnect(_ message: String = "Odpojeno.") {
        guard let previous = connection else { return }
        #if PADDED_TEST_APP
        NSLog("Padded Test: %@", message)
        #endif
        opening?.cancel()
        opening = nil
        let mustFinishClosing = previous.cancelOpening()
        connection = nil
        resolutionRequest = nil
        controlling = false
        pending.removeAll()
        image = nil
        status = message
        let cleanup = Task { await previous.close() }
        // An attempt cancelled before the handshake cannot authenticate.
        // A retry need not wait for that attempt's TCP connect to unwind.
        if mustFinishClosing { closing = cleanup }
        active = false
    }
}

#if !PADDED_LIVE_INPUT_CHECK
@main
struct PaddedApp: App {
    @NSApplicationDelegateAdaptor(Workspace.self) private var workspace
    @ObservedObject private var accessibility = AccessibilityPermission.shared
    @AppStorage("useRawFramebuffer") private var useRawFramebuffer = false

    private func checkClipboard() {
        let alert = NSAlert()
        do {
            try ClipboardPayload.checkLocalTransfer()
            alert.messageText = "Místní test schránky prošel"
            alert.informativeText = "Dvě zkušební položky zachovaly pořadí, český text, emoji, HTML i odkaz. Soubor byl správně odmítnut."
        } catch {
            alert.alertStyle = .warning
            alert.messageText = "Místní test schránky selhal"
            alert.informativeText = "Nepodařilo se ověřit převod zkušebních položek. Kód: \(error)"
        }
        alert.informativeText += "\n\nTest používá dvě dočasné schránky v tomto účtu. Systémovou schránku nečte ani nemění. Přenos mezi účty zatím není dostupný."
        alert.runModal()
    }

    private func forgetScreenSharingIdentity() {
        let alert = NSAlert()
        alert.messageText = "Zapomenout identitu místního serveru?"
        alert.informativeText = "Padded při příštím připojení přijme nový klíč Screen Sharing. Pokračuj jen tehdy, pokud změnu očekáváš."
        alert.addButton(withTitle: "Zrušit")
        alert.addButton(withTitle: "Zapomenout")
        guard alert.runModal() == .alertSecondButtonReturn else { return }
        do { try ScreenSharingTrust.local.forget() }
        catch { NSAlert(error: error).runModal() }
    }

    var body: some Scene {
        Window("Padded · Domény", id: "domains") {
            DomainOverview(workspace: workspace)
        }.defaultSize(width: 800, height: 480).commands {
            CommandMenu("Relace") {
                Button("Přepnout celou obrazovku") { workspace.toggleFullscreen() }
                    .keyboardShortcut("f", modifiers: [.control, .option])
                Button("Odpoutat vstup") { workspace.focusedViewer?.detach() }
                    .keyboardShortcut(".", modifiers: .command)
                    .disabled(workspace.focusedViewer == nil)
                Button("Odeslat ⌘Space do domény") {
                    workspace.focusedViewer?.enqueue(.shortcut(key: 0x20, modifier: 0xffe7))
                }.disabled(workspace.focusedViewer == nil)
                if !accessibility.granted {
                    Button("Povolit systémové zkratky", action: AccessibilityPermission.request)
                }
                Button("Mission Control v doméně") {
                    workspace.focusedViewer?.enqueue(.shortcut(key: 0xff52, modifier: 0xffe3))
                }.disabled(workspace.focusedViewer == nil)
                Button("Okna aplikace v doméně") {
                    workspace.focusedViewer?.enqueue(.shortcut(key: 0xff54, modifier: 0xffe3))
                }.disabled(workspace.focusedViewer == nil)
                Divider()
                Toggle("Nekomprimovaný obraz RAW pro nová připojení", isOn: $useRawFramebuffer)
                Button("Otestovat místní schránku…", action: checkClipboard)
                Divider()
                Button("Zapomenout identitu místního serveru…", action: forgetScreenSharingIdentity)
            }
        }
    }
}
#endif
