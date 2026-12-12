import AppKit

@main
struct ClipboardChecks {
    @MainActor
    static func main() throws {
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
    }
}
