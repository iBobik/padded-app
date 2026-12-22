import AppKit
import AVFoundation

@main
struct ClipboardChecks {
    @MainActor
    static func main() async throws {
        let host = ConsoleSession(uid: 501, id: 1, auditID: 101)
        let target = ConsoleSession(uid: 502, id: 2, auditID: 102)
        let pair = ConsoleSession.Pair(host: host, uid: target.uid, target: target)
        let identity = DomainAccount.Identity(uid: host.uid, uuid: UUID().uuidString)
        let domain = DomainAccount.Identity(uid: target.uid, uuid: UUID().uuidString)
        let launch = AgentLaunch(hostName: "host", host: identity, domain: domain,
                                 console: host.auditID, desktop: target.auditID)
        precondition(launch.matches(pair))
        precondition(!launch.matches(.init(host: host, uid: 503, target: target)))
        precondition(!launch.matches(.init(host: host, uid: target.uid, target: nil)))
        let otherHost = ConsoleSession(uid: host.uid, id: host.id, auditID: 103)
        let otherTarget = ConsoleSession(uid: target.uid, id: target.id, auditID: 104)
        precondition(!launch.matches(.init(host: otherHost, uid: target.uid, target: target)))
        precondition(!launch.matches(.init(host: host, uid: target.uid, target: otherTarget)))
        precondition((try? AgentLaunch.decode([AgentLaunch.flag, "not-a-ticket"])) == nil)
        print("PASS: session agent rejects mismatched UID, replaced sessions and invalid tickets")
        do {
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("Agent's test \(UUID())")
            try Data("#!/bin/sh\n[ \"$1\" = '--prepare-domain-agent' ] && [ \"$2\" = fixture ]\n".utf8)
                .write(to: file, options: .withoutOverwriting)
            defer { try? FileManager.default.removeItem(at: file) }
            for mode in [0o600, 0o700] {
                try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: file.path)
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/bin/sh")
                process.arguments = ["-c", AgentLaunch.prepareCommand(path: file.path, ticket: "fixture")]
                try process.run()
                process.waitUntilExit()
                precondition(process.terminationStatus == (mode == 0o600 ? 126 : 0))
            }
            print("PASS: agent executable access check, including spaces and apostrophes")
        }
        let frame = CGRect(x: -1470, y: 80, width: 1470, height: 956)
        let sample = AgentDisplay(frame: frame, scale: 2, pointer: CGPoint(x: -735, y: 797))
        let display = try JSONDecoder().decode(AgentDisplay.self, from: JSONEncoder().encode(sample))
        precondition(display == sample && display.cursor == CGPoint(x: 735, y: 239))
        precondition(AgentDisplay(frame: frame, scale: 2, pointer: .zero).cursor == nil)
        print("PASS: agent reports logical cursor from upper left and ignores other displays")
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
        precondition(code.width == 33 && code.height == 33)
        for scale in [1, 2] {
            let frame = CGContext(data: nil, width: 1470 * scale, height: 956 * scale, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
            frame.interpolationQuality = .none
            frame.draw(code, in: CGRect(x: 718 * scale, y: 923 * scale, width: 33 * scale, height: 33 * scale))
            let verified = try ClipboardChallenge.matches(frame.makeImage()!, nonce)
            precondition(verified, "Top-center challenge not readable at \(scale)×")
        }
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
        let blocking = Task { try await client.request(.poll) }
        let waiting = try await Task.detached { try server.receive() }.value
        let stalePaste = Task { try await client.request(.paste, data: Data([0])) }
        await Task.yield()
        stalePaste.cancel()
        try server.send(.ok, id: waiting.id)
        _ = try await blocking.value
        do {
            _ = try await stalePaste.value
            preconditionFailure("A cancelled paste reached the agent")
        } catch is CancellationError {}
        let responder = Task.detached {
            let request = try server.receive()
            precondition(request.id == waiting.id + 1 && request.op == .paste && request.data == change.1)
            try server.send(.ok, id: request.id + 1)
        }
        do {
            _ = try await client.request(.paste, data: change.1)
            preconditionFailure("unrelated acknowledgement")
        } catch ClipboardChannel.Failure.protocolError {}
        try await responder.value
        print("PASS: socket framing and rejection of unrelated acknowledgement")

        let sound = AudioSamples()
        func eligible(_ pid: pid_t, _ owner: uid_t?) -> Bool {
            DomainAudio.allowed(pid, running: [101, 102, 103], agent: 102, uid: 501, owner: { _ in owner })
        }
        precondition(eligible(101, 501) && !eligible(102, 501) && !eligible(103, 502))
        precondition(!eligible(104, 501) && !eligible(101, nil))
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
        let ref = CFURLCreateFileReferenceURL(nil, original as CFURL, nil)!.takeRetainedValue()
        source.clearContents()
        precondition(source.setString(CFURLGetString(ref) as String, forType: .fileURL))
        let resolved = try ClipboardFiles.selection(source)
        precondition(resolved?.first?.lastPathComponent == original.lastPathComponent)
        source.clearContents()
        precondition(source.writeObjects([original as NSURL]))
        let selection = try ClipboardPaste(board: source, epoch: 1)
        precondition(selection.data.isEmpty && selection.files?.count == 1)
        let snapshot = try ClipboardFiles.Snapshot(sources: selection.files!, recipient: geteuid())
        try Data("changed".utf8).write(to: original)
        let transfer = Task { try await client.request(.files, snapshot: snapshot) }
        let packet = try await Task.detached { try server.receive(allowFiles: true) }.value
        precondition(packet.op == .files && !String(decoding: packet.data, as: UTF8.self).contains(directory.path))
        let response = try service.respond(packet)
        try server.send(response.0, id: packet.id)
        let ack = try await transfer.value
        precondition(ack.op == .ok)
        guard let localURL = destination.pasteboardItems?.first?.string(forType: .fileURL),
              let result = URL(string: localURL) else { throw ClipboardFiles.Failure.invalid }
        precondition(result != original && result.lastPathComponent == original.lastPathComponent)
        defer { try? FileManager.default.removeItem(at: result.deletingLastPathComponent().deletingLastPathComponent()) }
        let actual = try Data(contentsOf: result)
        precondition(actual == png)
        let noEcho = try message(.poll)
        precondition(noEcho.0 == .ok)
        let folder = directory.appendingPathComponent("Projekt", isDirectory: true)
        let empty = folder.appendingPathComponent("Podsložka/Prázdná", isDirectory: true)
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        let binary = Data((0..<256).map(UInt8.init))
        try binary.write(to: folder.appendingPathComponent("Podsložka/data.bin"))
        try Data().write(to: folder.appendingPathComponent(".hidden"))
        destination.clearContents()
        precondition(destination.writeObjects([folder as NSURL, original as NSURL]))
        let changedFiles = try message(.poll)
        precondition(changedFiles.0 == .files && service.selection?.count == 2)
        let outbound = try ClipboardFiles.Snapshot(sources: service.selection!, recipient: geteuid())
        let reply = Task.detached {
            let poll = try server.receive()
            try server.send(.files, id: poll.id, snapshot: outbound)
        }
        let incoming = try await client.request(.poll)
        try await reply.value
        guard let received = incoming.files else { throw ClipboardFiles.Failure.invalid }
        try received.publish(to: source)
        let urls = try ClipboardFiles.selection(source)!
        defer { try? FileManager.default.removeItem(at: urls[0].deletingLastPathComponent().deletingLastPathComponent()) }
        precondition(urls.map(\.lastPathComponent) == ["Projekt", original.lastPathComponent])
        let copy = try Data(contentsOf: urls[0].appendingPathComponent("Podsložka/data.bin"))
        let zero = try Data(contentsOf: urls[0].appendingPathComponent(".hidden"))
        let second = try Data(contentsOf: urls[1])
        precondition(copy == binary && zero.isEmpty && second == Data("changed".utf8))
        precondition(FileManager.default.fileExists(atPath: urls[0].appendingPathComponent("Podsložka/Prázdná").path))
        let beforeDrop = destination.changeCount
        let downloads = directory.appendingPathComponent("Downloads", isDirectory: true)
        try FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: false)
        let dropping = Task { try await client.request(.drop, snapshot: outbound) }
        let drop = try await Task.detached { try server.receive(allowDrop: true) }.value
        guard drop.op == .drop, let delivery = drop.files else { throw ClipboardFiles.Failure.invalid }
        let folderName = try delivery.deliver(to: downloads)
        try server.send(.ok, id: drop.id, data: Data(folderName.utf8))
        let receipt = try await dropping.value
        let delivered = downloads.appendingPathComponent(String(decoding: receipt.data, as: UTF8.self))
        let dropped = try Data(contentsOf: delivered.appendingPathComponent("Projekt/Podsložka/data.bin"))
        precondition(dropped == binary && destination.changeCount == beforeDrop)
        let contents = try FileManager.default.contentsOfDirectory(atPath: downloads.path)
        precondition(contents == [folderName])
        let desktop = directory.appendingPathComponent("Desktop", isDirectory: true)
        try FileManager.default.createDirectory(at: desktop, withIntermediateDirectories: false)
        let direct = desktop.appendingPathComponent(original.lastPathComponent)
        for collision in [false, true] {
            let request = Task { try await client.request(.drop, snapshot: snapshot) }
            let incoming = try await Task.detached { try server.receive(allowDrop: true) }.value
            guard let files = incoming.files else { throw ClipboardFiles.Failure.invalid }
            let group = try files.deliver(to: desktop)
            try server.send(.ok, id: incoming.id, data: Data(group.utf8))
            _ = try await request.value
            precondition(group.isEmpty != collision)
            let path = collision ? desktop.appendingPathComponent(group).appendingPathComponent(original.lastPathComponent) : direct
            let received = try Data(contentsOf: path)
            precondition(received == png)
            if !collision { try binary.write(to: direct) }
        }
        let untouched = try Data(contentsOf: direct)
        precondition(untouched == binary && destination.changeCount == beforeDrop)
        print("PASS: direct desktop drop and collision without overwrite")
        print("PASS: explicit drop delivers an atomic collection without changing the clipboard")
        for bad in [ClipboardFiles.Entry(parent: nil, name: "../escape", size: 0),
                    .init(parent: 0, name: "cycle", size: nil), .init(parent: nil, name: "..", size: nil),
                    .init(parent: nil, name: "bad\0name", size: 0)] {
            do {
                try ClipboardFiles.Incoming.validate([bad])
                preconditionFailure("Accepted an invalid tree")
            } catch ClipboardFiles.Failure.invalid {}
        }
        let textAfter = try message(.paste, payload.encode())
        precondition(textAfter.0 == .ok && destination.string(forType: .string) == "Příliš žluťoučký 🦜")
        let symlink = folder.appendingPathComponent("link.png")
        try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: result)
        do {
            _ = try ClipboardFiles.Snapshot(sources: [folder], recipient: geteuid())
            preconditionFailure("Followed a symlink")
        } catch ClipboardFiles.Failure.symlink {}
        print("PASS: two-way Finder snapshots, mixed selection, nested/empty folders, binary and hidden files, no echo, traversal/symlink rejection")
    }
}
