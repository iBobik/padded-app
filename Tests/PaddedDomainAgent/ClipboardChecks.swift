import AppKit
import AVFoundation

@main
struct ClipboardChecks {
    @MainActor
    static func main() async throws {
        let host = ConsoleSession(uid: 501, id: 1, auditID: 101)
        let target = ConsoleSession(uid: 502, id: 2, auditID: 102)
        let pair = ConsoleSession.Pair(host: host, uid: target.uid, target: target)
        let ticket = try DomainAgent.Ticket(pair: pair, build: "fixture")
        let replaced = ConsoleSession(uid: 502, id: 3, auditID: 103)
        let newSession = try DomainAgent.Ticket(pair: .init(host: host, uid: 502, target: replaced), build: "fixture")
        let updated = try DomainAgent.Ticket(pair: pair, build: "next")
        precondition(ticket.arguments != newSession.arguments && ticket.arguments != updated.arguments)
        do {
            _ = try DomainAgent.Ticket(pair: .init(host: host, uid: 503, target: target), build: "fixture")
            preconditionFailure("Accepted mismatched launch UID")
        } catch ConsoleSession.Failure.unavailable {}
        var error: NSDictionary?
        precondition(NSAppleScript(source: DomainAgent.launchScript)?.compileAndReturnError(&error) == true)
        print("PASS: agent launch bound to session and build; authorization script compiles without execution")
        try ClipboardPayload.checkLocalTransfer()
        let source = NSPasteboard.withUniqueName()
        let destination = NSPasteboard.withUniqueName()
        defer {
            source.releaseGlobally()
            destination.releaseGlobally()
        }

        let rich = NSPasteboardItem()
        precondition(rich.setString("Příliš žluťoučký 🦜", forType: .string))
        precondition(rich.setData(Data("<b>Příliš žluťoučký 🦜</b>".utf8), forType: .html))
        let link = NSPasteboardItem()
        precondition(link.setString("https://example.test/", forType: .URL))
        precondition(source.writeObjects([rich, link]))
        let payload = try ClipboardPayload(reading: source)
        precondition(payload.items.count == 2 && payload.items[0].count == 2)
        try ClipboardPayload(decoding: payload.encode()).write(to: destination)
        let roundTrip = try ClipboardPayload(reading: destination)
        precondition(payload == roundTrip)

        let generation = destination.changeCount
        let file = NSPasteboardItem()
        precondition(file.setString("file:///private/example.txt", forType: .fileURL))
        precondition(file.setString("example.txt", forType: .string))
        source.clearContents()
        precondition(source.writeObjects([file]))
        do {
            try ClipboardPayload(reading: source).write(to: destination)
            preconditionFailure("file URL accepted as clipboard content")
        } catch ClipboardPayload.Failure.filesRequireSeparateTransfer {}

        let large = NSPasteboardItem()
        precondition(large.setData(Data(count: 16 * 1024 * 1024 + 1), forType: .png))
        source.clearContents()
        precondition(source.writeObjects([large]))
        do {
            try ClipboardPayload(reading: source).write(to: destination)
            preconditionFailure("large representation accepted")
        } catch ClipboardPayload.Failure.tooLarge {}

        let disguisedFile = ClipboardPayload.Representation(type: NSPasteboard.PasteboardType.URL.rawValue,
                                                            data: Data("file:///private/example.txt".utf8))
        let encoded = try PropertyListEncoder().encode([[disguisedFile]])
        do {
            try ClipboardPayload(decoding: encoded).write(to: destination)
            preconditionFailure("received file URL accepted as a regular link")
        } catch ClipboardPayload.Failure.filesRequireSeparateTransfer {}

        precondition(destination.changeCount == generation)
        print("PASS: ordered pasteboard items, rich Unicode clipboard, file routing and size limit")

        let nonce = UUID().uuidString
        let code = try ClipboardChallenge.image(nonce)
        let matches = try ClipboardChallenge.matches(code, nonce)
        let stale = try ClipboardChallenge.matches(code, UUID().uuidString)
        precondition(matches && !stale)
        let service = DomainClipboard(destination)
        func message(_ op: ClipboardChannel.Op, _ data: Data = Data()) throws -> (ClipboardChannel.Op, Data) {
            try service.respond(.init(op: op, id: 1, data: data))
        }
        _ = try message(.baseline)
        let old = try message(.poll)
        precondition(old.0 == .ok)
        let png = NSBitmapImageRep(cgImage: code).representation(using: .png, properties: [:])!
        destination.clearContents()
        precondition(destination.setData(png, forType: .png))
        let change = try message(.poll)
        let captured = try ClipboardPayload(decoding: change.1)
        precondition(change.0 == .changed && captured.items[0].contains { $0.data == png })
        try payload.write(to: source)
        let capturedPaste = try ClipboardPaste(board: source, epoch: 9)
        source.clearContents()
        precondition(source.setString("later copy", forType: .string))
        let pasted = try message(.paste, capturedPaste.data)
        let receivedPaste = try ClipboardPayload(reading: destination)
        precondition(receivedPaste == payload && capturedPaste.epoch == 9)
        let echo = try message(.poll)
        precondition(pasted.0 == .ok && echo.0 == .ok)
        _ = try message(.pause)
        destination.clearContents()
        precondition(destination.setString("inactive", forType: .string))
        do {
            _ = try message(.paste, payload.encode())
            preconditionFailure("paste while paused")
        } catch ClipboardChannel.Failure.protocolError {}
        _ = try message(.baseline)
        let resumed = try message(.poll)
        let denied = try message(.paste, encoded)
        precondition(resumed.0 == .ok && denied.0 == .rejected && destination.string(forType: .string) == "inactive")
        print("PASS: QR challenge, PNG copy, paste confirmation, no echo or inactive catch-up")

        var activation = ClipboardActivation()
        let previous = activation.epoch
        activation.confirmBaseline(previous, focused: true)
        precondition(activation.accepts(previous, focused: true))
        precondition(!activation.accepts(previous, focused: false))
        activation.invalidate()
        activation.confirmBaseline(previous, focused: true)
        precondition(!activation.armed)
        activation.confirmBaseline(activation.epoch, focused: true)
        precondition(activation.armed && !activation.accepts(previous, focused: true))
        print("PASS: stale clipboard responses rejected after leaving and returning to a Space")

        var fds = [Int32](repeating: -1, count: 2)
        precondition(socketpair(AF_UNIX, SOCK_STREAM, 0, &fds) == 0)
        let client = try ClipboardChannel(fds[0]), server = try ClipboardChannel(fds[1])
        let responder = Task.detached {
            let request = try server.receive()
            precondition(request.op == .paste && request.data == change.1)
            try server.send(.ok, id: request.id + 1)
        }
        do {
            _ = try await client.request(.paste, data: change.1)
            preconditionFailure("unrelated acknowledgement")
        } catch ClipboardChannel.Failure.protocolError {}
        try await responder.value
        print("PASS: socket framing and rejection of unrelated acknowledgement")

        let sound = AudioSamples()
        let stereo: [Float] = [0.25, -0.5, 0.75, -1.5]
        let samples = stereo.withUnsafeBytes { Data($0) }
        let limit = AudioSamples.maxFrames * AudioSamples.bytesPerFrame
        sound.append(Data(repeating: 0, count: limit))
        sound.append(samples)
        let soundReply = Task.detached {
            let request = try server.receive()
            precondition(request.op == .poll && request.data == Data([1]))
            try server.send(.audio, id: request.id, data: sound.take()!)
        }
        let pcm = try await client.request(.poll, data: Data([1]))
        try await soundReply.value
        precondition(pcm.op == .audio && pcm.data.count == limit && sound.take()?.isEmpty == true)
        let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
        let decoded = try AudioPlayback.decode(pcm.data, format: format)
        let last = AudioSamples.maxFrames - 1
        precondition(decoded.floatChannelData![0][last-1] == 0.25 && decoded.floatChannelData![1][last-1] == -0.5)
        precondition(decoded.floatChannelData![0][last] == 0.75 && decoded.floatChannelData![1][last] == -1)
        for malformed in [Data([1]), Data(repeating: 255, count: 8), Data(count: limit + 8)] {
            do {
                _ = try AudioPlayback.decode(malformed, format: format)
                preconditionFailure("Accepted invalid PCM")
            } catch ClipboardChannel.Failure.protocolError {}
        }
        sound.fail()
        sound.append(samples)
        precondition(sound.take() == nil)
        print("PASS: stereo PCM socket roundtrip, bounded backlog, sample validation and capture failure")

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let original = directory.appendingPathComponent("Žlutý obrázek.png")
        try png.write(to: original)
        source.clearContents()
        precondition(source.writeObjects([original as NSURL]))
        do {
            _ = try ClipboardPaste(board: source, epoch: 1)
            preconditionFailure("Finder selection accepted without separate permission")
        } catch ClipboardFile.Failure.permission {}
        let selection = try ClipboardPaste(board: source, epoch: 1, allowPNG: true)
        precondition(selection.data.isEmpty && selection.file != nil)
        let snapshot = try ClipboardFile(source: selection.file!, recipient: geteuid())
        try Data("changed".utf8).write(to: original)
        let transfer = Task { try await client.request(.pastePNG, snapshot: snapshot) }
        let packet = try await Task.detached { try server.receive() }.value
        precondition(packet.op == .pastePNG && String(decoding: packet.data, as: UTF8.self) == original.lastPathComponent)
        let response = try service.respond(packet)
        try server.send(response.0, id: packet.id)
        let ack = try await transfer.value
        precondition(ack.op == .ok)
        guard let localURL = destination.pasteboardItems?.first?.string(forType: .fileURL),
              let result = URL(string: localURL) else { throw ClipboardFile.Failure.invalid }
        precondition(result != original && result.lastPathComponent == original.lastPathComponent)
        defer { try? FileManager.default.removeItem(at: result.deletingLastPathComponent()) }
        let actual = try Data(contentsOf: result)
        precondition(actual == png)
        let noEcho = try message(.poll)
        precondition(noEcho.0 == .ok)
        let beforeInvalid = destination.changeCount
        let traversal = try service.respond(.init(op: .pastePNG, id: 8, data: Data("../escape.png".utf8), file: packet.file))
        precondition(traversal.0 == .rejected && destination.changeCount == beforeInvalid)
        try Data(png.prefix(12)).write(to: original)
        let truncated = try ClipboardFile(source: original, recipient: geteuid())
        let rejected = try service.respond(.init(op: .pastePNG, id: 9, data: Data("bad.png".utf8), file: truncated.reader))
        precondition(rejected.0 == .rejected && destination.changeCount == beforeInvalid)
        let textAfter = try message(.paste, payload.encode())
        precondition(textAfter.0 == .ok && destination.string(forType: .string) == "Příliš žluťoučký 🦜")
        let symlink = directory.appendingPathComponent("link.png")
        try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: result)
        do {
            _ = try ClipboardFile(source: symlink, recipient: geteuid())
            preconditionFailure("Followed a symlink")
        } catch ClipboardFile.Failure.snapshot {}
        print("PASS: Finder PNG selection, permission, descriptor snapshot, local URL, traversal/symlink rejection, text after truncated PNG")
    }
}
