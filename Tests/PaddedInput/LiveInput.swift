import Foundation
import Vision

// Live round trips on the disposable "test" account. The editor case expects
// TextEdit frontmost with "Padded input check" in a disposable focused document.
// All recognition is in memory; report only matches for known navigation UI.
private enum Failure: String, Error {
    case wrongArguments, missingLogin, unexpectedScreen, noFrame, ambiguousControl
}

private struct Page {
    let size: CGSize
    let items: [VNRecognizedTextObservation]

    init(_ image: CGImage) throws {
        size = CGSize(width: image.width, height: image.height)
        let request = VNRecognizeTextRequest()
        request.recognitionLanguages = ["cs-CZ", "en-US"]
        try VNImageRequestHandler(cgImage: image).perform([request])
        items = request.results ?? []
    }

    func boxes(_ names: [String]) -> [CGRect] {
        items.compactMap { item in
            guard let text = item.topCandidates(1).first?.string.lowercased(), names.contains(text)
            else { return nil }
            return item.boundingBox
        }
    }

    var overview: Bool {
        !boxes(["zpřístupnění", "accessibility"]).isEmpty &&
        !boxes(["zrak", "vision"]).isEmpty && !boxes(["sluch", "hearing"]).isEmpty
    }
    var visionOptions: Bool {
        !overview && !boxes(["voiceover", "zoom", "zvětšení"]).isEmpty
    }

    func editor(contains marker: String) -> Bool {
        !boxes(["textedit"]).isEmpty && items.contains { item in
            item.topCandidates(1).first?.string.lowercased().contains(marker) == true
        }
    }

    func click(_ names: [String], on connection: Connection) async throws {
        let matches = boxes(names)
        guard matches.count == 1, let box = matches.first else { throw Failure.ambiguousControl }
        let x = Int32(size.width * box.midX), y = Int32(size.height * (1 - box.midY))
        try await connection.input(.pointer(x, y, 1))
        try await connection.input(.pointer(x, y, 0))
    }
}

private func waitForPage(_ connection: Connection, where matches: (Page) -> Bool) async throws -> Page {
    let deadline = ContinuousClock.now.advanced(by: .seconds(25))
    var sawFrame = false
    while ContinuousClock.now < deadline {
        if case .frame(let image) = try await connection.poll() {
            sawFrame = true
            let page = try Page(image)
            if matches(page) { return page }
        }
    }
    throw sawFrame ? Failure.unexpectedScreen : Failure.noFrame
}

private func checkResolution(_ client: Connection) async throws {
    for size in [CGSize(width: 960, height: 600), CGSize(width: 1080, height: 660)] {
        guard let target = WindowResolution(size: size, scale: 2), await client.resize(target) == .sent else {
            throw Failure.unexpectedScreen
        }
        let deadline = ContinuousClock.now.advanced(by: .seconds(20))
        var matched = false
        while !matched && ContinuousClock.now < deadline {
            if case .frame(let frame) = try await client.poll() {
                matched = frame.width == target.pixelWidth && frame.height == target.pixelHeight
            }
        }
        guard matched else { throw Failure.unexpectedScreen }
        print("PASS: received \(target.pixelWidth) × \(target.pixelHeight) on the same connection.")
    }
}

private func check() async throws {
    let args = Array(CommandLine.arguments.dropFirst())
    guard args.count == 3, args.prefix(2).elementsEqual(["--account", "test"]),
          ["onboarding", "editor", "resize"].contains(args[2]) else {
        throw Failure.wrongArguments
    }
    func loadPassword() async throws -> String {
        guard let password = try await LoginStore.load("test") else { throw Failure.missingLogin }
        return password
    }
    let client = Connection()
    let resumed = Connection()
    do {
        try await client.open(account: "test", password: loadPassword)
        if args.last == "resize" {
            try await checkResolution(client)
            await client.close()
            return
        }
        let marker = "padded " + String(Int.random(in: 200000...999999))
        if args.last == "editor" {
            _ = try await waitForPage(client) { $0.editor(contains: "padded input check") && !$0.editor(contains: marker) }
            for byte in (" " + marker).utf8 {
                try await client.input(.key(UInt32(byte), true))
                try await client.input(.key(UInt32(byte), false))
            }
            _ = try await waitForPage(client) { $0.editor(contains: marker) }
            print("PASS: typed marker visible in TextEdit.")
        } else {
            let start = try await waitForPage(client) { $0.overview || $0.visionOptions }
            if start.overview {
                try await start.click(["zrak", "vision"], on: client)
                _ = try await waitForPage(client, where: \.visionOptions)
                print("PASS: VNC pointer opened Vision options in the returned frame.")
            } else {
                print("Vision options already open; skipped pointer test.")
            }
        }
        await client.close()

        try await resumed.open(account: "test", password: loadPassword)
        if args.last == "editor" {
            _ = try await waitForPage(resumed) { $0.editor(contains: marker) }
            print("PASS: same typed marker visible after reconnect.")
        } else {
            _ = try await waitForPage(resumed, where: \.visionOptions)
            print("PASS: Vision options still visible on a fresh connection.")
        }
        await resumed.close()
    } catch {
        await client.close()
        await resumed.close()
        throw error
    }
}

@main
private struct LiveInputCheck {
    static func main() async {
        do { try await check() }
        catch { fputs("Live check stopped: \(error)\n", stderr); exit(1) }
    }
}
