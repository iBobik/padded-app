import AppKit
import ImageIO

// Unlike an image representation, a Finder selection is a file reference.
// Only its basename and a read-only private snapshot cross the socket.
final class ClipboardFile: Sendable {
    enum Failure: LocalizedError {
        case permission, selection, snapshot, invalid
        var errorDescription: String? {
            switch self {
            case .permission: "V nabídce domény povol vkládání PNG souborů a zopakuj ⌘V."
            case .selection: "Z Finderu lze zatím vložit jeden místní soubor PNG."
            case .snapshot: "Nelze připravit PNG. Zkontroluj oprávnění a velikost (nejvýše 128 MiB)."
            case .invalid: "Obrázek PNG je neplatný nebo neúplný."
            }
        }
    }

    let name: String
    let reader: FileHandle
    private let directory: URL

    static func validName(_ name: String) -> Bool {
        name.utf8.count <= 255 && !name.isEmpty && !name.hasPrefix(".") &&
        !name.contains("/") && !name.contains(":") && !name.utf8.contains(0) &&
        (name as NSString).pathExtension.lowercased() == "png"
    }

    @MainActor
    static func selection(_ board: NSPasteboard, allowed: Bool) throws -> URL? {
        let generation = board.changeCount
        guard let items = board.pasteboardItems, items.contains(where: { $0.types.contains(.fileURL) }) else {
            return nil
        }
        guard allowed else { throw Failure.permission }
        guard items.count == 1, let text = items[0].string(forType: .fileURL),
              let url = URL(string: text), url.isFileURL, (url.host ?? "").isEmpty || url.host == "localhost",
              url.path.hasPrefix("/"), !url.path.utf8.contains(0), validName(url.lastPathComponent),
              board.changeCount == generation else { throw Failure.selection }
        return url
    }

    private static func stagingDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Padded-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        return url
    }

    init(source: URL, recipient: uid_t) throws {
        guard source.isFileURL, Self.validName(source.lastPathComponent) else { throw Failure.selection }
        name = source.lastPathComponent
        directory = try Self.stagingDirectory()
        let fd = padded_make_snapshot(source.path, directory.path, recipient)
        guard fd >= 0 else {
            try? FileManager.default.removeItem(at: directory)
            throw Failure.snapshot
        }
        reader = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    deinit { try? FileManager.default.removeItem(at: directory) }

    static func materialize(name: String, reader: FileHandle) throws -> URL {
        guard validName(name) else { throw Failure.selection }
        let directory = try stagingDirectory()
        let file = directory.appendingPathComponent(name)
        guard padded_copy_snapshot(reader.fileDescriptor, directory.path, name) != 0,
              let image = CGImageSourceCreateWithURL(file as CFURL, nil),
              CGImageSourceGetType(image) as String? == "public.png",
              CGImageSourceGetCount(image) > 0, CGImageSourceGetStatus(image) == .statusComplete,
              CGImageSourceCopyPropertiesAtIndex(image, 0, nil) != nil,
              CGImageSourceGetStatusAtIndex(image, 0) == .statusComplete else {
            try? FileManager.default.removeItem(at: directory)
            throw Failure.invalid
        }
        return file
    }
}
