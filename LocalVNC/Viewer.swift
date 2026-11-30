import SwiftUI

private struct ViewerError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

// Keep the C client, including its mutable framebuffer, on one serial executor.
actor Connection {
    private var handle: OpaquePointer?
    private var sequence: UInt64 = 0
    private var waitingSince: ContinuousClock.Instant?
    private var refreshRequested = false

    func open(account: String, password: String) throws {
        guard tm_vnc_available() != 0 else { throw ViewerError("Chybí knihovna virtuálních relací.") }
        guard let client = tm_vnc_create("127.0.0.1", 5900, account, password) else {
            throw ViewerError("VNC klienta se nepodařilo vytvořit.")
        }
        handle = client
        guard tm_vnc_connect(client) != 0 else { throw ViewerError(String(cString: tm_vnc_error(client))) }
    }

    enum Update { case unchanged, waiting, frame(CGImage) }

    func resize(_ target: WindowResolution) -> Bool {
        guard let handle else { return false }
        return padded_resize_display(handle, target.width, target.height, target.pixelWidth, target.pixelHeight) != 0
    }

    func poll() throws -> Update {
        guard let client = handle else { throw ViewerError("Odpojeno.") }
        guard tm_vnc_poll(client, 40) >= 0 else { throw ViewerError(String(cString: tm_vnc_error(client))) }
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
        guard let pixels = tm_vnc_pixels(client), width > 0, height > 0,
              width <= 8192, height <= 8192, width * height <= 16_777_216,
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
        case .spotlight:
            let command: UInt32 = 0xffe7
            let needsCommand = pressed.isDisjoint(with: [command, 0xffe8])
            if needsCommand { try key(handle, command, down: true) }
            try key(handle, 0x20, down: true)
            try key(handle, 0x20, down: false)
            if needsCommand { try key(handle, command, down: false) }
        case .key(let symbol, let down):
            try key(handle, symbol, down: down)
        case .pointer(let x, let y, let mask):
            guard tm_vnc_pointer(handle, x, y, mask) != 0 else { throw ViewerError("Spojení nepřijalo událost myši.") }
            lastPointer = (x,y,mask)
        case .wheel(let x, let y, let delta):
            guard tm_vnc_scroll(handle, x, y, 0, delta) != 0 else { throw ViewerError("Spojení nepřijalo posun.") }
        }
    }

    func close() {
        try? input(.release)
        if let handle { tm_vnc_destroy(handle) }
        handle = nil
    }
}

@MainActor
final class Viewer: ObservableObject {
    @Published var account = UserDefaults.standard.string(forKey: "lastAccount") ?? ""
    @Published var profiles = UserDefaults.standard.stringArray(forKey: "localAccounts") ?? []
    @Published private(set) var labels = UserDefaults.standard.dictionary(forKey: "accountLabels") as? [String: String] ?? [:]
    @Published private(set) var requestedResolution: WindowResolution?
    @Published private(set) var resizeSent = false

    func resize(to target: WindowResolution) async {
        guard let client = connection, image != nil, requestedResolution != target else { return }
        requestedResolution = target
        resizeSent = true
        if controlling { detach() }
        let sent = await client.resize(target)
        if connection === client && requestedResolution == target { resizeSent = sent }
    }
    @Published var password = ""
    @Published var status = "Cíl: 127.0.0.1:5900"
    @Published var image: CGImage?
    @Published var active = false
    @Published var controlling = false
    private var pending: [DesktopInput] = []
    private var connection: Connection?

    func saveProfile(account user: String, label: String) {
        guard !active else { return }
        if !profiles.contains(user) { profiles.append(user); profiles.sort() }
        labels[user] = label.isEmpty ? nil : label
        UserDefaults.standard.set(labels, forKey: "accountLabels")
        UserDefaults.standard.set(profiles, forKey: "localAccounts")
        select(user)
    }

    func select(_ user: String) {
        guard !active else { return }
        password = ""
        account = user
        UserDefaults.standard.set(user, forKey: "lastAccount")
        status = "Cíl: 127.0.0.1:5900"
    }

    func connect() {
        guard !active else { return }
        let user = account.trimmingCharacters(in: .whitespacesAndNewlines)
        let entered = password
        password = ""
        let client = Connection()
        connection = client
        requestedResolution = nil
        active = true
        controlling = false
        pending.removeAll()
        status = "Připojování účtu \(user)…"
        Task {
            guard connection === client else { return }
            do {
                let secret = try entered.isEmpty ? LoginStore.load(user) : entered
                guard let secret, !secret.isEmpty else { throw ViewerError("Pro tento účet zadej heslo poprvé ručně.") }
                guard !user.isEmpty, user.utf8.count <= 63, secret.utf8.count <= 63,
                      !user.utf8.contains(0), !secret.utf8.contains(0)
                else { throw ViewerError("ARD vyžaduje jméno a heslo do 63 bajtů bez nulového znaku.") }
                try await client.open(account: user, password: secret)
                guard connection === client else { return }
                account = user
                if !profiles.contains(user) { profiles.append(user); profiles.sort() }
                UserDefaults.standard.set(profiles, forKey: "localAccounts")
                UserDefaults.standard.set(user, forKey: "lastAccount")
                var storageNote = ""
                if !entered.isEmpty {
                    do { try LoginStore.save(secret, for: user) }
                    catch { storageNote = " Heslo nebylo uloženo: \(error.localizedDescription)" }
                }
                status = "Připojeno jako \(user)." + storageNote
                receiveFrames(from: client)
            } catch {
                if connection === client { disconnect(error.localizedDescription) }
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
                        if let image, image.width != frame.width || image.height != frame.height { detach() }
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
        if case .pointer(_,_,0) = event, case .pointer(_,_,0)? = pending.last {
            pending[pending.count - 1] = event
        } else if pending.count < 128 {
            pending.append(event)
        } else {
            detach()
        }
    }

    func detach() {
        controlling = false
        pending = [.release]
    }

    func disconnect(_ message: String = "Odpojeno.") {
        guard let previous = connection else { return }
        connection = nil
        controlling = false
        pending.removeAll()
        image = nil
        status = message
        Task {
            await previous.close()
            active = false
        }
    }
}

#if !PADDED_LIVE_INPUT_CHECK
@main
struct LocalVNCApp: App {
    @StateObject private var viewer = Viewer()
    var body: some Scene {
        Window("Padded · Domény", id: "domains") {
            DomainOverview(viewer: viewer)
        }.defaultSize(width: 800, height: 480)
        Window("Padded · Local VNC", id: "viewer") {
            SessionDesktop(viewer: viewer)
        }.commands {
            CommandMenu("Relace") {
                Button("Odpoutat vstup") { viewer.detach() }
                    .keyboardShortcut(".", modifiers: .command)
                    .disabled(!viewer.controlling)
                Button("Odeslat ⌘Space do domény") { viewer.enqueue(.spotlight) }
                    .disabled(!viewer.controlling)
            }
        }
    }
}
#endif
