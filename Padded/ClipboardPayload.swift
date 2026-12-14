import AppKit
import ImageIO
import UniformTypeIdentifiers

struct ClipboardPayload: Equatable, Sendable {
    struct Representation: Codable, Equatable, Sendable {
        let type: String
        let data: Data
    }

    enum Failure: Error, Equatable {
        case empty, filesRequireSeparateTransfer, unsupportedItem, tooLarge, changed, invalidPayload, writeFailed
    }

    let items: [[Representation]]

    private static let imageTypes: [NSPasteboard.PasteboardType] = [
        .png, .init("public.jpeg"), .init("com.compuserve.gif"), .init("public.heic"),
        .init("public.webp"), .init("com.microsoft.bmp"), .tiff
    ]
    private static let supportedTypes: Set<NSPasteboard.PasteboardType> = [
        .string, .html, .rtf, .rtfd, .pdf, .URL
    ]
    private static let fileTypes: Set<NSPasteboard.PasteboardType> = [
        .fileURL, .init("NSFilenamesPboardType"), .init("NSFilesPromisePboardType"),
        .init("com.apple.pasteboard.promised-file-url"),
        .init("com.apple.pasteboard.promised-file-content-type")
    ]
    private static let maxItems = 64
    private static let maxBytes = 16 * 1024 * 1024
    // Binary property lists encode bytes directly. Allow bounded room for
    // item/type metadata and the object table before invoking the decoder.
    static let maxWireBytes = maxBytes + 1024 * 1024

    // Exercise the same AppKit and wire paths without accessing either account's
    // general pasteboard. No connected desktop is needed.
    @MainActor
    static func checkLocalTransfer() throws {
        let source = NSPasteboard.withUniqueName()
        let destination = NSPasteboard.withUniqueName()
        defer {
            source.releaseGlobally()
            destination.releaseGlobally()
        }
        let rich = NSPasteboardItem()
        let link = NSPasteboardItem()
        let text = "Příliš žluťoučký 🦜"
        let html = Data("<b>\(text)</b>".utf8)
        let url = "https://example.test/"
        guard rich.setString(text, forType: .string),
              rich.setData(html, forType: .html),
              link.setString(url, forType: .URL),
              source.writeObjects([rich, link]) else { throw Failure.writeFailed }
        let payload = try Self(reading: source)
        try Self(decoding: payload.encode()).write(to: destination)
        guard let result = destination.pasteboardItems, result.count == 2,
              result[0].string(forType: .string) == text,
              result[0].data(forType: .html) == html,
              result[1].string(forType: .URL) == url else { throw Failure.invalidPayload }

        let file = NSPasteboardItem()
        source.clearContents()
        guard file.setString("file:///private/example.txt", forType: .fileURL),
              file.setString("example.txt", forType: .string),
              source.writeObjects([file]) else { throw Failure.writeFailed }
        do {
            _ = try Self(reading: source)
            throw Failure.invalidPayload
        } catch Failure.filesRequireSeparateTransfer {}
    }

    @MainActor
    init(reading pasteboard: NSPasteboard) throws {
        let generation = pasteboard.changeCount
        let sources = pasteboard.pasteboardItems ?? []
        guard !sources.isEmpty else { throw Failure.empty }
        guard sources.count <= Self.maxItems else { throw Failure.tooLarge }
        // A Finder item can include a plain-text name as well as a file URL.
        // Route the whole selection to file transfer before reading any flavors.
        guard Self.fileTypes.isDisjoint(with: pasteboard.types ?? []),
              sources.allSatisfy({ Self.fileTypes.isDisjoint(with: $0.types) }) else {
            throw Failure.filesRequireSeparateTransfer
        }

        var remaining = Self.maxBytes
        var captured: [[Representation]] = []
        for source in sources {
            var representations: [Representation] = []
            // Some apps advertise a path as text next to the actual pixels.
            // Prefer a compact image over a redundant, often much larger TIFF.
            let types = Set(source.types)
            let images = Self.imageTypes.filter(types.contains)
            if !images.isEmpty {
                var oversized = false
                for type in images {
                    guard let bytes = source.data(forType: type), !bytes.isEmpty else { continue }
                    guard bytes.count <= remaining else { oversized = true; continue }
                    remaining -= bytes.count
                    representations.append(Representation(type: type.rawValue, data: bytes))
                    break
                }
                guard !representations.isEmpty else { throw oversized ? Failure.tooLarge : Failure.unsupportedItem }
            }
            for type in source.types where Self.supportedTypes.contains(type) {
                if !images.isEmpty && (type == .string || type == .URL),
                   let text = source.string(forType: type), Self.isLocalPath(text) { continue }
                let data: Data
                if type == .URL {
                    guard let text = source.string(forType: type), let url = URL(string: text),
                          url.scheme != nil else { continue }
                    guard !url.isFileURL else { throw Failure.filesRequireSeparateTransfer }
                    data = Data(text.utf8)
                } else {
                    guard let bytes = source.data(forType: type) else { continue }
                    data = bytes
                }
                guard data.count <= remaining else { throw Failure.tooLarge }
                remaining -= data.count
                representations.append(Representation(type: type.rawValue, data: data))
            }
            guard !representations.isEmpty else { throw Failure.unsupportedItem }
            captured.append(representations)
        }
        guard pasteboard.changeCount == generation else { throw Failure.changed }
        items = captured
    }

    func encode() throws -> Data {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let data = try encoder.encode(items)
        guard data.count <= Self.maxWireBytes else { throw Failure.tooLarge }
        return data
    }

    init(decoding data: Data) throws {
        guard data.count <= Self.maxWireBytes else { throw Failure.tooLarge }
        let items = try PropertyListDecoder().decode([[Representation]].self, from: data)
        guard !items.isEmpty else { throw Failure.empty }
        guard items.count <= Self.maxItems else { throw Failure.tooLarge }
        var remaining = Self.maxBytes
        for item in items {
            guard !item.isEmpty else { throw Failure.unsupportedItem }
            var seen: Set<NSPasteboard.PasteboardType> = []
            for representation in item {
                let type = NSPasteboard.PasteboardType(representation.type)
                guard (Self.supportedTypes.contains(type) || Self.imageTypes.contains(type)),
                      seen.insert(type).inserted else {
                    throw Failure.invalidPayload
                }
                guard representation.data.count <= remaining else { throw Failure.tooLarge }
                remaining -= representation.data.count
                if type == .URL {
                    guard let text = String(data: representation.data, encoding: .utf8),
                          let url = URL(string: text), url.scheme != nil else { throw Failure.invalidPayload }
                    guard !url.isFileURL else { throw Failure.filesRequireSeparateTransfer }
                }
            }
        }
        self.items = items
    }

    private static func isLocalPath(_ text: String) -> Bool {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.hasPrefix("/") || value.hasPrefix("~/") || value.lowercased().hasPrefix("file:")
    }

    // Finder needs file objects, not a text clipping or another user's URL.
    // Only materialize bytes already in the validated payload, with an
    // extension derived from ImageIO rather than a sender-supplied filename.
    @MainActor
    func writeForFinder(to pasteboard: NSPasteboard) throws {
        let images = items.compactMap { item in
            item.first { Self.imageTypes.contains(.init($0.type)) }
        }
        guard !images.isEmpty else { return try write(to: pasteboard) }
        guard images.count == items.count else { throw Failure.unsupportedItem }
        let manager = FileManager.default
        let directory = manager.temporaryDirectory.appendingPathComponent("Padded-\(UUID().uuidString)", isDirectory: true)
        try manager.createDirectory(at: directory, withIntermediateDirectories: false,
                                    attributes: [.posixPermissions: 0o700])
        do {
            let files = try images.enumerated().map { index, image -> NSURL in
                guard let source = CGImageSourceCreateWithData(image.data as CFData, nil),
                      let identifier = CGImageSourceGetType(source) as String?,
                      Self.imageTypes.contains(.init(identifier)), CGImageSourceGetCount(source) > 0,
                      CGImageSourceGetStatus(source) == .statusComplete,
                      let ext = UTType(identifier)?.preferredFilenameExtension else { throw Failure.invalidPayload }
                let url = directory.appendingPathComponent("Obrázek \(index + 1).\(ext)")
                guard manager.createFile(atPath: url.path, contents: image.data,
                                         attributes: [.posixPermissions: 0o600]) else { throw Failure.writeFailed }
                return url as NSURL
            }
            pasteboard.prepareForNewContents(with: .currentHostOnly)
            guard pasteboard.writeObjects(files) else { throw Failure.writeFailed }
            // Finder copies asynchronously and may outlive the agent. Leave
            // the private temporary originals available for repeated pastes.
        } catch {
            try? manager.removeItem(at: directory)
            throw error
        }
    }

    // Let AppKit choose the representation at paste time; prepare all items
    // before replacing the current contents.
    @MainActor
    func write(to pasteboard: NSPasteboard) throws {
        let objects = try items.map { representations in
            let item = NSPasteboardItem()
            for representation in representations {
                let type = NSPasteboard.PasteboardType(representation.type)
                guard item.setData(representation.data, forType: type) else { throw Failure.writeFailed }
            }
            return item
        }
        pasteboard.prepareForNewContents(with: .currentHostOnly)
        guard pasteboard.writeObjects(objects) else { throw Failure.writeFailed }
    }
}
