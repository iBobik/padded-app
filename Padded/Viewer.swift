import SwiftUI
import CryptoKit
import LocalAuthentication
import os

private struct CredentialFailure: LocalizedError {
    let message: String
    var failedToUnlock = false
    var errorDescription: String? { message }
}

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
    nonisolated let log = SessionLog()
    private let queue = DispatchSerialQueue(label: "cz.poboril.padded.connection")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private var handle: OpaquePointer?
    private var sequence: UInt64 = 0
    private var sessions: ConsoleSession.Pair?
    private var suspension: ConsoleSession.Suspension?
    private var pauseReported = false
    private var nextSessionCheck = ContinuousClock.now
    private var waitingSince: ContinuousClock.Instant?
    private var refreshRequested = false
    private var releaseAfterSelection = false
    private(set) var requestedRaw = false
    private let opening = OpeningCancellation()

    @discardableResult
    nonisolated func cancelOpening() -> Bool { opening.cancel() }

    @MainActor
    func open(account: String, identity: DomainAccount.Identity? = nil, allowLogin: Bool = false,
              launchIssue: (@MainActor @Sendable (String) -> Void)? = nil,
              password: () async throws -> String) async throws {
        let trust = ScreenSharingTrust.local
        log.record("opening", ["login": allowLogin ? 1 : 0])
        try await withTaskCancellationHandler {
            do {
                try Task.checkCancellation()
                let target = try identity ?? DomainAccount.checkedIdentity(account)
                let key = try await readHostKey(uid: target.uid, allowLogin: allowLogin)
                log.record("greeting_complete")
                try Task.checkCancellation()
                let attempt = try trust.begin(fingerprint: Data(SHA256.hash(data: key)))
                defer { trust.end(attempt) }
                let secret = try await password()
                try Task.checkCancellation()
                try trust.check(attempt)
                log.record("auth_start")
                try await authenticate(key: key, account: account, target: target, password: secret)
                try Task.checkCancellation()
                try trust.confirm(attempt)
                log.record("auth_confirmed")
                try await finishOpening()
                log.record("connected", ["raw": await requestedRaw ? 1 : 0])
                try Task.checkCancellation()
                #if !PADDED_TEST_APP && !PADDED_LIVE_INPUT_CHECK
                let pair = try await clipboardPair()
                Task.detached { [log] in
                    do {
                        let code = try AgentLaunch.start(account, identity: target, pair: pair, password: secret)
                        log.record("agent_launch", ["status": Int(code)])
                        if code != 0 { await launchIssue?(AgentLaunch.launchIssue(code)) }
                    } catch {
                        log.record("agent_launch_failed")
                        await launchIssue?("Spuštění agenta v doméně se nezdařilo.")
                    }
                }
                #endif
            } catch {
                log.record("opening_failed", ["cancelled": Task.isCancelled ? 1 : 0,
                                              "console": error is ConsoleSession.Failure ? 1 : 0])
                await close()
                throw error
            }
        } onCancel: {
            self.cancelOpening()
        }
    }

    private func readHostKey(uid: uid_t, allowLogin: Bool) async throws -> Data {
        guard !opening.isCancelled else { throw CancellationError() }
        let expected = try ConsoleSession.current(target: uid, allowLogin: allowLogin)
        sessions = expected
        guard tm_vnc_available() != 0 else { throw ViewerError("Chybí knihovna virtuálních relací.") }
        if let key = try readGreeting(allowRetry: true) { return key }
        log.record("greeting_timeout_retry")
        // Only a timeout before the server version, before sending any bytes.
        // Dispose of both the old socket and its cancellation descriptor.
        opening.finish()
        if let handle { tm_vnc_destroy(handle) }
        handle = nil
        try await Task.sleep(for: .seconds(1))
        guard !opening.isCancelled, sessions == expected else { throw CancellationError() }
        try expected.check()
        guard let key = try readGreeting(allowRetry: false) else { throw ViewerError("Sdílení obrazovky neodpovědělo.") }
        return key
    }

    private func readGreeting(allowRetry: Bool) throws -> Data? {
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
        if received == -1 && allowRetry { return nil }
        guard received == 1 else { throw ViewerError(String(cString: tm_vnc_error(client))) }
        return Data(der)
    }

    private func checkSessions(force: Bool = true) throws {
        guard let sessions else { throw ConsoleSession.Failure.changed }
        guard suspension == nil else { throw ConsoleSession.Failure.inconsistent }
        guard force || .now >= nextSessionCheck else { return }
        do {
            try sessions.check()
            nextSessionCheck = .now.advanced(by: .milliseconds(250))
        } catch ConsoleSession.Failure.inconsistent where sessions.target != nil {
            log.record("console_paused")
            suspension = try ConsoleSession.Suspension(sessions)
            throw ConsoleSession.Failure.inconsistent
        } catch {
            // Invalidate queued input, including key releases during close.
            self.sessions = nil
            throw error
        }
    }

    private func authenticate(key: Data, account: String, target: DomainAccount.Identity, password: String) throws {
        guard !opening.isCancelled, let handle else { throw CancellationError() }
        // The account may have changed while Touch ID was on screen.
        try target.verify(DomainAccount.checkedIdentity(account))
        try checkSessions()
        guard !account.isEmpty, account.utf8.count <= 63, password.utf8.count <= 63,
              !account.utf8.contains(0), !password.utf8.contains(0)
        else { throw ViewerError("ARD vyžaduje jméno a heslo do 63 bajtů bez nulového znaku.") }
        let accepted = key.withUnsafeBytes { bytes in
            padded_vnc_authenticate(handle, bytes.bindMemory(to: UInt8.self).baseAddress, account, password,
                                    sessions?.target == nil ? 1 : 0)
        }
        guard !opening.isCancelled else { throw CancellationError() }
        if accepted < 0 { throw CredentialFailure(message: String(cString: tm_vnc_error(handle))) }
        guard accepted == 1 else { throw ViewerError(String(cString: tm_vnc_error(handle))) }
    }

    private func finishOpening() throws {
        guard !opening.isCancelled, let handle else { throw CancellationError() }
        defer { opening.finish() }
        try checkSessions()
        let raw = UserDefaults.standard.bool(forKey: "useRawFramebuffer")
        requestedRaw = raw
        guard let plan = sessions else { throw ConsoleSession.Failure.changed }
        let connected = padded_vnc_finish(handle, raw ? 1 : 0, plan.target == nil ? 1 : 0)
        guard !opening.isCancelled else { throw CancellationError() }
        guard connected != 0 else { throw ViewerError(String(cString: tm_vnc_error(handle))) }
        sessions = try plan.connected(ConsoleSession.current(target: plan.uid))
    }

    enum Update { case unchanged, waiting, suspended, frame(CGImage) }

    #if PADDED_DISPLAY_LAB && PADDED_CODEMAGIC
    func requestLabDisplays() throws {
        try checkSessions()
        guard let handle, padded_lab_three_displays(handle) == 1 else {
            throw ViewerError("VM: požadavek na tři displeje selhal.")
        }
    }
    #endif

    func clipboardPair() throws -> ConsoleSession.Pair {
        try checkSessions()
        guard let sessions, sessions.target != nil else { throw ConsoleSession.Failure.changed }
        return sessions
    }

    func refreshDisplay() throws {
        guard let handle, suspension == nil else { return }
        guard padded_vnc_display_pending(handle) == 0 else { return }
        try checkSessions()
        guard tm_vnc_request_frame(handle) != 0 else {
            throw ViewerError("Nepodařilo se vyžádat úplný snímek.")
        }
    }

    func resize(_ target: WindowResolution, requireFrame: Bool = true, skipMatching: Bool = false) -> ResizeAttempt {
        guard !Task.isCancelled, let handle else { return .failed }
        do { try checkSessions() } catch { return .failed }
        guard padded_vnc_display_pending(handle) == 0 else { return .notReady }
        guard !requireFrame || tm_vnc_sequence(handle) != 0 else { return .notReady }
        if skipMatching, padded_vnc_display_matches(handle, target.width, target.height,
                                                   target.pixelWidth, target.pixelHeight) != 0 {
            return .matched
        }
        // Avoid creating another virtual display if the selected screen
        // hasn't supplied its logical dimensions yet.
        if padded_vnc_selected_display(handle) != 0 && padded_vnc_display_points(handle) == 0 { return .selected }
        let result = padded_resize_display(handle, target.width, target.height, target.pixelWidth, target.pixelHeight)
        log.record("resize", ["width": Int(target.pixelWidth), "height": Int(target.pixelHeight),
                              "points_w": Int(target.width), "points_h": Int(target.height), "result": Int(result)])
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

    private var recentMessages: [UInt32] = []

    private func displayCount() -> Int? {
        guard let handle else { return nil }
        let count = padded_vnc_display_count(handle)
        return count >= 0 ? Int(count) : nil
    }

    func selectedDisplay() -> UInt32? {
        guard let handle, padded_vnc_display_pending(handle) == 0 else { return nil }
        let id = padded_vnc_selected_display(handle)
        return id == 0 ? nil : id
    }

    func displayPoints() -> CGSize? {
        guard let handle, padded_vnc_display_pending(handle) == 0 else { return nil }
        let packed = padded_vnc_display_points(handle)
        guard packed != 0 else { return nil }
        return CGSize(width: Int(packed >> 16), height: Int(packed & 65535))
    }

    func pollDisplay(wait: UInt32 = 40) async throws -> (Update, Int?) {
        if let pause = suspension {
            if !pauseReported {
                pauseReported = true
                return (.suspended, displayCount())
            }
            try await Task.sleep(for: .milliseconds(200))
            guard let handle, sessions == pause.expected else { throw ConsoleSession.Failure.changed }
            guard try pause.confirmed(read: { try ConsoleSession.current(target: pause.expected.uid) })
            else { return (.suspended, displayCount()) }
            suspension = nil
            log.record("console_resumed")
            pauseReported = false
            try input(.release)
            guard padded_vnc_refresh_after_pause(handle) != 0 else {
                throw ViewerError("Po ověření relace se nepodařilo vyžádat nový obraz.")
            }
            sequence = 0
            waitingSince = nil
            refreshRequested = false
            return (.waiting, displayCount())
        }
        do {
            return (try poll(wait: wait), displayCount())
        } catch ConsoleSession.Failure.inconsistent where suspension != nil {
            pauseReported = true
            return (.suspended, displayCount())
        }
    }

    private var nextSample = ContinuousClock.now
    private var lastPollEnd: ContinuousClock.Instant?
    private var stats = SessionStats()
    private var dragging = false
    private var dragReleasedAt: ContinuousClock.Instant?

    func poll(wait: UInt32 = 40) throws -> Update {
        guard let client = handle else { throw ViewerError("Odpojeno.") }
        let started = ContinuousClock.now
        if let lastPollEnd {
            let gap = lastPollEnd.duration(to: started).logMilliseconds
            if gap >= 500 { log.record("poll_gap", ["gap_ms": gap]) }
        }
        defer { lastPollEnd = .now }
        let selectingBefore = padded_vnc_display_pending(client)
        var transition = false
        let messages = try FramePump.drain(wait: wait, read: { timeout in
            guard !transition else { return false }
            let result = tm_vnc_poll(client, timeout)
            guard result != 0 else { return false }
            let type = padded_vnc_last_message(client)
            if type <= 255 && type != recentMessages.last {
                if recentMessages.count == 12 { recentMessages.removeFirst() }
                recentMessages.append(type)
            }
            if result < 0 {
                for (index, message) in recentMessages.enumerated() {
                    log.record("rfb_history", ["index": index, "type": Int(message)])
                }
                log.record("rfb_failed", ["type": Int(type), "encoding": Int(padded_vnc_last_encoding(client)),
                                           "read_ms": started.duration(to: .now).logMilliseconds])
                let trace = recentMessages.map(String.init).joined(separator: " → ")
                let count = displayCount().map { " · displeje: \($0)" } ?? ""
                throw ViewerError(String(cString: tm_vnc_error(client)) + "\nRFB: " + trace + count)
            }
            if type == 31 || type == 32 { log.record("rfb_offer", ["type": Int(type)]) }
            // Return to the viewer before consuming a selection confirmation
            // or refilling an invalidated framebuffer with new geometry.
            transition = padded_vnc_display_pending(client) != selectingBefore ||
                (sequence != 0 && tm_vnc_sequence(client) == 0)
            return true
        })
        let readMS = started.duration(to: .now).logMilliseconds
        stats.messages += messages
        stats.peakRead = max(stats.peakRead, readMS)
        if messages > 1 { stats.batches += 1 }
        if readMS >= 500 {
            log.record("slow_read", ["read_ms": readMS, "type": Int(padded_vnc_last_message(client)),
                                     "backlog_bytes": Int(padded_vnc_backlog(client))])
        }
        if .now >= nextSample {
            log.record("sample", stats.fields(backlog: Int(padded_vnc_backlog(client))))
            stats = SessionStats()
            nextSample = .now.advanced(by: .seconds(10))
        }
        try checkSessions(force: false)
        let selecting = padded_vnc_display_pending(client) != 0
        if selecting {
            releaseAfterSelection = true
        } else if releaseAfterSelection {
            try input(.release)
            releaseAfterSelection = false
        }
        let current = selecting ? 0 : tm_vnc_sequence(client)
        guard current != 0 else {
            sequence = 0
            let start = waitingSince ?? .now
            waitingSince = start
            let elapsed = start.duration(to: .now)
            if elapsed >= .seconds(20) {
                log.record("frame_timeout", ["selecting": selecting ? 1 : 0, "pixels": Int(padded_vnc_received_pixels(client)),
                                             "width": Int(tm_vnc_width(client)), "height": Int(tm_vnc_height(client))])
                let count = displayCount().map { " · počet displejů: \($0)" } ?? ""
                if selecting { throw ViewerError("Server nepotvrdil výběr hlavního displeje\(count).") }
                let pixels = padded_vnc_received_pixels(client)
                throw ViewerError("Relace se připojila, ale ani po obnově nedorazil úplný snímek.\nObraz: \(tm_vnc_width(client)) × \(tm_vnc_height(client)) px\(count) · přijato: \(pixels) px")
            }
            if !selecting, elapsed >= .seconds(3), !refreshRequested,
               tm_vnc_width(client) > 0, tm_vnc_height(client) > 0 {
                guard tm_vnc_request_frame(client) != 0 else {
                    throw ViewerError("Nepodařilo se vyžádat úplný snímek.")
                }
                refreshRequested = true
                log.record("refresh", ["pixels": Int(padded_vnc_received_pixels(client))])
            }
            return .waiting
        }
        waitingSince = nil
        refreshRequested = false
        guard sequence != current else { return .unchanged }
        let copyStart = ContinuousClock.now
        let width = Int(tm_vnc_width(client)), height = Int(tm_vnc_height(client))
        guard let pixels = tm_vnc_pixels(client), WindowResolution.supportsPixels(width: width, height: height),
              let provider = CGDataProvider(data: Data(bytes: pixels, count: width * height * 4) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: [.byteOrder32Little, CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)],
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { throw ViewerError("Neplatný obraz relace.") }
        if let dragReleasedAt {
            log.record("frame_after_drag", ["delay_ms": dragReleasedAt.duration(to: .now).logMilliseconds])
            self.dragReleasedAt = nil
        }
        if sequence == 0 {
            let points = displayPoints()
            log.record("frame_ready", ["width": width, "height": height, "screens": displayCount() ?? -1,
                                       "points_w": Int(points?.width ?? 0), "points_h": Int(points?.height ?? 0)])
        }
        stats.frames += 1
        stats.peakCopy = max(stats.peakCopy, copyStart.duration(to: .now).logMilliseconds)
        sequence = current
        return .frame(image)
    }

    private var pressed = Set<UInt32>()
    private var lastPointer: (Int32,Int32,Int32) = (0,0,0)

    private func key(_ handle: OpaquePointer, _ symbol: UInt32, down: Bool) throws {
        guard tm_vnc_key(handle, symbol, down ? 1 : 0) != 0 else { throw ViewerError("Spojení nepřijalo klávesu.") }
        if down { pressed.insert(symbol) } else { pressed.remove(symbol) }
    }

    func input(_ event: DesktopInput, queuedAt: ContinuousClock.Instant? = nil) throws {
        guard let handle else { throw ViewerError("Odpojeno.") }
        let start = ContinuousClock.now
        if let queuedAt {
            let delay = queuedAt.duration(to: start).logMilliseconds
            stats.peakQueue = max(stats.peakQueue, delay)
        }
        defer {
            let elapsed = start.duration(to: .now).logMilliseconds
            stats.peakSend = max(stats.peakSend, elapsed)
            if elapsed >= 500 { log.record("slow_send", ["send_ms": elapsed]) }
        }
        try checkSessions(force: false)
        guard padded_vnc_display_pending(handle) == 0 else { return }
        if case .release = event {
            if dragging { log.record("drag_cancel"); dragging = false }
            var ok = true
            for symbol in pressed where tm_vnc_key(handle, symbol, 0) == 0 { ok = false }
            pressed.removeAll()
            if lastPointer.2 != 0 {
                let x = min(lastPointer.0, max(0, tm_vnc_width(handle) - 1))
                let y = min(lastPointer.1, max(0, tm_vnc_height(handle) - 1))
                ok = tm_vnc_pointer(handle, x, y, 0) != 0 && ok
            }
            lastPointer.2 = 0
            guard ok else { throw ViewerError("Nepodařilo se uvolnit vzdálený vstup.") }
            return
        }
        guard tm_vnc_sequence(handle) != 0 else { return }
        switch event {
        case .release: break
        case .paste: return // Only an acknowledged transfer may enqueue the actual shortcut.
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
        case .pointer(let x, let y, let mask, let motion):
            guard tm_vnc_pointer(handle, x, y, mask) != 0 else { throw ViewerError("Spojení nepřijalo událost myši.") }
            if motion && mask != 0 && !dragging { log.record("drag_start"); dragging = true }
            if mask == 0 && dragging {
                log.record("drag_release")
                dragReleasedAt = .now
                dragging = false
            }
            lastPointer = (x,y,mask)
        case .wheel(let x, let y, let delta):
            guard tm_vnc_scroll(handle, x, y, 0, delta) != 0 else { throw ViewerError("Spojení nepřijalo posun.") }
        }
    }

    func close() {
        if let handle { log.record("closing", stats.fields(backlog: Int(padded_vnc_backlog(handle)))) }
        opening.finish()
        try? input(.release)
        if let handle { tm_vnc_destroy(handle) }
        handle = nil
    }
}

@MainActor
final class Viewer: ObservableObject, ClipboardDesktop {
    private static let startups = DisplayStartupQueue()
    private var startupDeadline: Task<Void, Never>?

    private func finishStartup(_ client: Connection) {
        startupDeadline?.cancel()
        startupDeadline = nil
        Self.startups.finish(client)
    }

    enum Phase: String {
        case ready = "Připraveno k připojení"
        case connecting = "Připojuji…"
        case waiting = "Čekám na úplný obraz…"
        case verifying = "Ověřuji relaci…"
        case connected = "Připojeno"
        case signedOut = "Účet je odhlášený"
        case password = "Je potřeba heslo"
        case disconnected = "Spojení přerušeno"
    }

    // Keep the overview responsive without observing every framebuffer.
    var onPhase: ((Phase) -> Void)?
    private(set) var phase: Phase = .ready {
        didSet { if phase != oldValue { onPhase?(phase) } }
    }

    let account: String
    private(set) var requestedRaw = false
    private(set) var activity = FrameActivity()
    private var started = ContinuousClock.now
    @Published private(set) var presenting = false
    @Published var displayProfile: DisplayProfile {
        didSet { UserDefaults.standard.set(displayProfile.rawValue, forKey: "displayProfile.\(account)") }
    }
    @Published private(set) var resolutionRequest: (target: WindowResolution, status: ResolutionStatus)?
    var viewportTarget: WindowResolution?
    private(set) var displayCount: Int?
    private(set) var primaryDisplay: UInt32?
    private(set) var remotePoints: CGSize?
    private(set) var recovery = DisplayRecovery()

    private func recoverDisplay(_ client: Connection) async throws {
        let target = viewportTarget
        let sent = resolutionRequest?.target == target && resolutionRequest?.status.configured == true
        let size = image.map { CGSize(width: $0.width, height: $0.height) }
        guard let action = recovery.action(target: target, sent: sent, frame: size), let target else { return }
        if action == .refresh {
            do { try await client.refreshDisplay() }
            catch ConsoleSession.Failure.inconsistent { return }
            return
        }
        let result = await client.resize(target, requireFrame: false)
        guard connection === client, viewportTarget == target else { return }
        resolutionRequest = (target, ResolutionStatus(result))
    }

    func resize(to target: WindowResolution?) async {
        #if !PADDED_TEST_APP
        guard !Task.isCancelled else { return }
        guard let client = connection, image != nil else { return }
        guard let target else {
            resolutionRequest = nil
            presentFrame(warning: "Rozměry displeje nepodporujeme. Zobrazuji přijatý obraz.")
            return
        }
        do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
        guard !Task.isCancelled, connection === client, image != nil else { return }
        // A resize can temporarily clear the framebuffer. Reappearing with
        // the same target must not trigger an endless sequence of resizes.
        if resolutionRequest?.target != target || resolutionRequest?.status != .sent {
            resolutionRequest = (target, .sending)
            guard let result = await ResizeAttempt.sendWithRetry(send: {
                guard self.connection === client, self.image != nil else { return nil }
                let result = await client.resize(target, skipMatching: true)
                // The first reply can clear the framebuffer and cancel the
                // SwiftUI task before sendWithRetry returns. Remember a sent
                // request even in that case, but never for another session.
                if result == .sent, self.connection === client, self.resolutionRequest?.target == target {
                    self.resolutionRequest = (target, .sent)
                }
                return result
            }), connection === client, !Task.isCancelled else { return }
            if result != .sent { resolutionRequest = (target, ResolutionStatus(result)) }
        }
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while !Task.isCancelled, connection === client, let frame = image {
            let size = CGSize(width: frame.width, height: frame.height)
            if case .ready(let warning) = target.decision(frame: size, points: remotePoints,
                                                         status: resolutionRequest?.status, expired: .now >= deadline) {
                presentFrame(warning: warning)
                return
            }
            do { try await Task.sleep(for: .milliseconds(40)) } catch { return }
        }
        #endif
    }

    private func presentFrame(warning: String?) {
        guard image != nil, let client = connection else { return }
        if !presenting {
            finishStartup(client)
            phase = .connected
            presenting = true
        }
        if let warning { showNotice(warning) }
    }
    @Published var status = "Cíl: 127.0.0.1:5900"
    @Published var image: CGImage?
    @Published var active = false
    @Published private(set) var controlling = false
    @Published private(set) var agentStatus = AgentStatus.disconnected
    private(set) var agentDisplay: AgentDisplay?
    private(set) var agentFailure: String?
    private(set) var launchFailure: String?
    func fileCopyFailed() {
        showNotice("Soubory z domény nelze zkopírovat. Zkontroluj výběr, oprávnění a volné místo.")
    }
    @Published var audioEnabled = false {
        didSet { if !audioEnabled { clipboard?.stopAudio() } }
    }

    func audioFailed(_ message: String) {
        audioEnabled = false
        showNotice(message)
    }

    func openAudioSettings() {
        guard let clipboard, agentStatus == .connected else { return }
        Task {
            do { try await clipboard.openAudioSettings() }
            catch {
                if self.clipboard === clipboard {
                    showNotice("V doméně otevři Soukromí a zabezpečení → Záznam obrazovky a systémového zvuku.")
                }
            }
        }
    }
    @Published var displayStrip: DesktopStrip?
    @Published private(set) var notice: String?
    private var queuedPaste: ClipboardPaste?
    private var transferringPaste: Task<Void, Never>?
    private var dropping: Task<Void, Never>?
    @Published private(set) var dropInProgress = false

    private var dropVisible: Bool {
        guard let window = desktopWindow else { return false }
        return agentStatus == .connected && presenting && image != nil && window.isOnActiveSpace &&
            window.isVisible && !window.isMiniaturized && window.occlusionState.contains(.visible)
    }

    func receiveDrop(_ board: NSPasteboard) -> Bool {
        guard dropVisible, let sharing = clipboard, !dropInProgress else { return false }
        let urls: [URL]
        do {
            guard let selection = try ClipboardFiles.selection(board) else { throw ClipboardFiles.Failure.selection }
            urls = selection
        } catch { reportPasteError(error); return false }
        let access = urls.filter { $0.startAccessingSecurityScopedResource() }
        dropInProgress = true
        dropping = Task {
            defer {
                access.forEach { $0.stopAccessingSecurityScopedResource() }
                if !Task.isCancelled { dropInProgress = false; dropping = nil }
            }
            do {
                let folder = try await sharing.drop(urls) { self.dropVisible && self.clipboard === sharing }
                if !Task.isCancelled {
                    showNotice(folder.isEmpty ? "Uloženo na ploše domény." : "Uloženo v doméně: Plocha → \(folder)")
                }
            } catch {
                if !Task.isCancelled { reportPasteError(error) }
            }
        }
        return true
    }
    private var clearNotice: Task<Void, Never>?
    private var clipboard: ClipboardSharing?
    weak var desktopWindow: NSWindow?
    var clipboardActive: Bool {
        guard presenting, image != nil, let window = desktopWindow, window.isVisible, !window.isMiniaturized,
              window.isOnActiveSpace, window.occlusionState.contains(.visible) else { return false }
        // Several windowed domains may share a Space. Only the key one wins.
        return window.styleMask.contains(.fullScreen) || (NSApp.isActive && window.isKeyWindow)
    }
    var clipboardFocused: Bool {
        controlling && clipboardActive && NSApp.isActive && desktopWindow?.isKeyWindow == true
    }

    func cancelDrop() {
        dropping?.cancel()
        dropping = nil
        dropInProgress = false
    }

    private func stopClipboard() {
        cancelDrop()
        transferringPaste?.cancel()
        transferringPaste = nil
        clearNotice?.cancel()
        notice = nil
        queuedPaste = nil
        clipboard?.stop()
        clipboard = nil
        agentStatus = .disconnected
        agentDisplay = nil
        agentFailure = nil
        launchFailure = nil
        audioEnabled = false
        pending.removeAll { if case .paste = $0.event { return true }; return false }
    }

    func agentStatusChanged(_ status: AgentStatus) {
        if status != .connected { agentDisplay = nil }
        if status == .connected { agentFailure = nil; launchFailure = nil }
        if status == .disconnected && audioEnabled { audioEnabled = false }
        if agentStatus != status {
            connection?.log.record("agent_state", ["connected": status == .connected ? 1 : 0])
            agentStatus = status
        }
    }
    func agentDisplayChanged(_ display: AgentDisplay?) {
        if let display, display.width != agentDisplay?.width || display.height != agentDisplay?.height ||
            display.scale != agentDisplay?.scale {
            connection?.log.record("agent_display", ["points_w": display.width, "points_h": display.height,
                                                     "scale_pct": Int(exactly: display.scale * 100) ?? -1])
        }
        agentDisplay = display
    }
    func agentConnectionFailed(_ reason: String) { agentFailure = reason }
    private func reportPasteError(_ error: Error) {
        let message = switch error {
        case ClipboardPayload.Failure.empty: "Schránka je prázdná nebo macOS nepovolil její čtení."
        case ClipboardPayload.Failure.filesRequireSeparateTransfer: "Vyber místní soubory ve Finderu."
        case ClipboardPayload.Failure.tooLarge: "Obsah schránky je příliš velký."
        case ClipboardPayload.Failure.changed: "Obsah schránky se během čtení změnil."
        case is ClipboardPayload.Failure: "Tento formát schránky nelze přenést."
        case ClipboardPaste.Failure.disconnected:
            "Schránka není propojená. Zkontroluj stav agenta v nabídce domény."
        case is ClipboardChannel.Failure: "Spojení se schránkou domény selhalo."
        default: error.localizedDescription
        }
        showNotice(message)
    }

    private func showNotice(_ message: String) {
        clearNotice?.cancel()
        notice = message
        clearNotice = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            self?.notice = nil
        }
    }
    private struct QueuedInput {
        let event: DesktopInput
        let time = ContinuousClock.now
    }
    private var pending: [QueuedInput] = []
    private(set) var logID: String?
    private var connection: Connection?
    private var opening: Task<Void, Never>?
    private var closing: Task<Void, Never>?

    @Published var displayName: String
    @Published var tint = DomainColor.blue
    @Published private(set) var preview: CGImage?
    private var nextPreview = ContinuousClock.now

    init(account: String) {
        self.account = account
        displayProfile = UserDefaults.standard.string(forKey: "displayProfile.\(account)")
            .flatMap(DisplayProfile.init(rawValue:)) ?? .native
        displayName = account
        preview = DesktopPreview.load(account)
    }

    func savePreview() {
        guard let image, let thumbnail = DesktopPreview.thumbnail(image) else { return }
        preview = thumbnail
        try? DesktopPreview.save(thumbnail, for: account)
        nextPreview = .now.advanced(by: .seconds(30))
    }

    @Published private(set) var signedOut = false
    @Published private(set) var needsPassword = false
    @Published private(set) var canRetryUnlock = false
    private(set) var loginIdentity: DomainAccount.Identity?

    func connect(password entered: String = "", allowLogin: Bool = false, alreadyStored: Bool = false) {
        guard !active else { return }
        activity = FrameActivity()
        phase = .connecting
        signedOut = false
        needsPassword = false
        canRetryUnlock = false
        let user = account.trimmingCharacters(in: .whitespacesAndNewlines)
        let client = Connection()
        connection = client
        logID = client.log.id
        client.log.record("queued")
        active = true
        controlling = false
        pending.removeAll()
        let connecting = allowLogin ? "Přihlašuji účet \(user)…" : "Připojování účtu \(user)…"
        status = Self.startups.enqueue(client) ? connecting : "Čekám na připojení předchozí domény…"
        let previousClose = closing
        opening = Task { [self] in
            defer {
                if connection === client { opening = nil }
            }
            await previousClose?.value
            guard await Self.startups.wait(client), connection === client else { return }
            status = connecting
            started = .now
            do {
                let target = try DomainAccount.checkedIdentity(user)
                try loginIdentity?.verify(target)
                loginIdentity = target
                try await client.open(account: user, identity: target, allowLogin: allowLogin, launchIssue: { [weak self] reason in
                    guard let self, self.connection === client, self.agentStatus != .connected else { return }
                    self.launchFailure = reason
                }) {
                    if !entered.isEmpty { return entered }
                    let stored: String?
                    do { stored = try await LoginStore.load(user) }
                    catch { throw CredentialFailure(message: error.localizedDescription, failedToUnlock: true) }
                    guard let secret = stored, !secret.isEmpty else {
                        throw CredentialFailure(message: "Pro účet \(user) není uložené heslo.")
                    }
                    return secret
                }
                guard connection === client else { return }
                requestedRaw = await client.requestedRaw
                guard connection === client else { return }
                #if PADDED_TEST_APP
                let initialFrame = try await client.firstTestFrame()
                guard connection === client else { return }
                NSLog("Padded Test: first VNC frame %d × %d", initialFrame.width, initialFrame.height)
                image = initialFrame
                presentFrame(warning: nil)
                activity.record(frame: true, elapsed: started.duration(to: .now))
                #endif
                var storageNote = ""
                if !entered.isEmpty && !alreadyStored {
                    try target.verify(DomainAccount.checkedIdentity(user))
                    do { try LoginStore.save(entered, for: user) }
                    catch {
                        storageNote = " Heslo nebylo uloženo: \(error.localizedDescription)"
                        showNotice(storageNote)
                    }
                }
                status = "Připojeno jako \(user)." + storageNote
                if image == nil { phase = .waiting }
                // A hidden Space may not run its SwiftUI presentation task.
                // Never let that block subsequent windows indefinitely.
                if !presenting {
                    startupDeadline = Task { [weak self] in
                        do { try await Task.sleep(for: .seconds(23)) } catch { return }
                        guard let self, self.connection === client else { return }
                        self.finishStartup(client)
                    }
                }
                receiveFrames(from: client)
            } catch {
                if connection === client {
                    if case ConsoleSession.Failure.signedOut = error { signedOut = true }
                    if let failure = error as? CredentialFailure {
                        needsPassword = true
                        signedOut = allowLogin
                        #if !PADDED_TEST_PLAINTEXT
                        canRetryUnlock = failure.failedToUnlock && (try? LoginStore.hasRecord(user)) == true &&
                            LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
                        #endif
                    }
                    disconnect(error.localizedDescription)
                }
            }
        }
    }

    // Keep VNC polling while the agent receives an image. Input behind ⌘V
    // (including Command-up) stays ordered until the write is acknowledged.
    private func transferPaste(to client: Connection) {
        let captured = queuedPaste
        queuedPaste = nil
        transferringPaste = Task {
            defer {
                if !Task.isCancelled && connection === client { transferringPaste = nil }
            }
            do {
                try Task.checkCancellation()
                guard let sharing = clipboard, let captured else { throw ClipboardPaste.Failure.disconnected }
                try await sharing.paste(captured)
                try Task.checkCancellation()
                guard connection === client, clipboard === sharing, clipboardFocused else {
                    throw ClipboardPaste.Failure.focus
                }
                pending.insert(QueuedInput(event: .shortcut(key: 0x76, modifier: 0xffe7)), at: 0)
            } catch {
                if !Task.isCancelled && connection === client { reportPasteError(error) }
            }
        }
    }

    private func receiveFrames(from client: Connection) {
        Task {
            do {
                while connection === client {
                    // Yield between sends: focus loss can discard queued input
                    // before the next event reaches the transport.
                    for _ in 0..<8 where transferringPaste == nil && !pending.isEmpty {
                        let queued = pending.removeFirst()
                        if case .paste = queued.event {
                            transferPaste(to: client)
                            break
                        }
                        do { try await client.input(queued.event, queuedAt: queued.time) }
                        catch ConsoleSession.Failure.inconsistent { break }
                        guard connection === client else { return }
                    }
                    let ready = !pending.isEmpty && transferringPaste == nil
                    let (update, count) = try await client.pollDisplay(wait: ready ? 0 : 40)
                    guard connection === client else { return }
                    displayCount = count
                    if (count ?? 0) > 1 {
                        let selected = await client.selectedDisplay()
                        guard connection === client else { return }
                        primaryDisplay = selected
                    } else { primaryDisplay = nil }
                    let newFrame: Bool
                    if case .frame = update { newFrame = true } else { newFrame = false }
                    activity.record(frame: newFrame, elapsed: started.duration(to: .now))
                    switch update {
                    case .unchanged: break
                    case .suspended:
                        if phase != .verifying {
                            detach()
                            stopClipboard()
                            pending.removeAll()
                            image = nil
                            presenting = false
                            phase = .verifying
                            status = "Ověřuji původní relaci po změně konzole…"
                        }
                        continue
                    case .waiting:
                        if phase == .verifying {
                            phase = .waiting
                            status = "Připojeno jako \(account)."
                        }
                        if image != nil {
                            savePreview()
                            detach()
                            image = nil
                            presenting = false
                            phase = .waiting
                        }
                    case .frame(let frame):
                        let points = await client.displayPoints()
                        guard connection === client else { return }
                        remotePoints = points
                        #if PADDED_TEST_APP
                        if image == nil { NSLog("Padded Test: first VNC frame %d × %d", frame.width, frame.height) }
                        #endif
                        image = frame
                        #if PADDED_TEST_APP
                        presentFrame(warning: nil)
                        #endif
                        if .now >= nextPreview { savePreview() }
                        if clipboard == nil {
                            let pair: ConsoleSession.Pair
                            do { pair = try await client.clipboardPair() }
                            catch ConsoleSession.Failure.inconsistent { continue }
                            guard connection === client else { return }
                            clipboard = ClipboardSharing(viewer: self, pair: pair)
                        }
                    }
                    #if !PADDED_TEST_APP
                    try await recoverDisplay(client)
                    #endif
                }
            } catch {
                if connection === client {
                    client.log.record("stream_failed", ["console": error is ConsoleSession.Failure ? 1 : 0])
                    disconnect(error.localizedDescription)
                }
            }
        }
    }

    func enqueue(_ event: DesktopInput) {
        guard controlling, connection != nil, image != nil else { return }
        if case .paste = event {
            do {
                guard agentStatus == .connected, let clipboard else { throw ClipboardPaste.Failure.disconnected }
                guard queuedPaste == nil, transferringPaste == nil else { throw ClipboardPaste.Failure.busy }
                queuedPaste = try clipboard.capturePaste()
                notice = nil
            } catch {
                reportPasteError(error)
                return
            }
        }
        let queued = QueuedInput(event: event)
        if event.canReplace(pending.last?.event) {
            pending[pending.count - 1] = queued
        } else if pending.count < 128 {
            pending.append(queued)
        } else {
            connection?.log.record("input_overflow")
            detach()
        }
    }

    func attach() {
        guard !controlling, presenting, image != nil else { return }
        controlling = true
    }

    func detach() {
        transferringPaste?.cancel()
        transferringPaste = nil
        queuedPaste = nil
        clipboard?.deactivate()
        guard controlling else { return }
        controlling = false
        pending = [QueuedInput(event: .release)]
    }

    func disconnect(_ message: String = "Odpojeno.") {
        guard let previous = connection else { return }
        previous.log.record("disconnect", ["pending": pending.count])
        stopClipboard()
        #if PADDED_TEST_APP
        NSLog("Padded Test: %@", message)
        #endif
        opening?.cancel()
        opening = nil
        let mustFinishClosing = previous.cancelOpening()
        finishStartup(previous)
        connection = nil
        resolutionRequest = nil
        recovery = DisplayRecovery()
        displayCount = nil
        primaryDisplay = nil
        remotePoints = nil
        controlling = false
        pending.removeAll()
        savePreview()
        image = nil
        presenting = false
        status = message
        let cleanup = Task { await previous.close() }
        // An attempt cancelled before the handshake cannot authenticate.
        // A retry need not wait for that attempt's TCP connect to unwind.
        if mustFinishClosing { closing = cleanup }
        active = false
        phase = needsPassword ? .password : (signedOut ? .signedOut : .disconnected)
    }
}

#if !PADDED_LIVE_INPUT_CHECK
@main
enum PaddedEntry {
    @MainActor static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if DomainAgent.handleLaunch(arguments) { return }
        PaddedApp.main()
    }
}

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
        alert.informativeText += "\n\nTest používá dvě dočasné schránky v tomto účtu. Systémovou schránku nečte ani nemění."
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
                if !accessibility.granted {
                    Button("Povolit systémové zkratky", action: AccessibilityPermission.request)
                }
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
