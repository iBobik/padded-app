import AppKit

// The wire tree contains basenames and earlier parent indices, never paths
// for the other account to open. Only regular files receive descriptors.
enum ClipboardFiles {
    enum Failure: LocalizedError {
        case selection, snapshot, limit, invalid, symlink, permission, missing, unsupported, destination
        var errorDescription: String? {
            switch self {
            case .selection: "Finder nepředal místní cestu. Ulož soubor na Mac a přetáhni ho z Finderu."
            case .symlink: "Výběr obsahuje symbolický odkaz. Přetáhni přímo původní soubor nebo složku."
            case .permission: "Padded nemá přístup ke zdroji. Na hostiteli zkontroluj Soukromí a zabezpečení → Soubory a složky."
            case .missing: "Zdroj už není dostupný. U souboru v iCloudu nejdřív zvol Stáhnout."
            case .unsupported: "Přenášet lze běžné soubory a složky."
            case .destination: "Zápis na plochu domény selhal. V doméně zkontroluj volné místo a přístup Padded ke složce Plocha."
            case .snapshot: "Soubor nelze zkopírovat. Zkontroluj oprávnění a volné místo."
            case .limit: "Výběr překročil limit 10 000 položek, 64 úrovní nebo 16 GiB."
            case .invalid: "Neplatný seznam přenášených souborů."
            }
        }
    }

    struct Entry: Codable, Sendable {
        let parent: Int?
        let name: String
        let size: Int64? // nil is a directory, including an empty one
    }

    private struct Budget {
        var remaining: Int64 = 16 << 30
        var depths: [Int?] = []

        mutating func check(_ entry: Entry) throws {
            guard depths.count < 10_000 else { throw Failure.limit }
            guard validName(entry.name) else { throw Failure.invalid }
            var depth = 1
            if let parent = entry.parent {
                guard depths.indices.contains(parent), let level = depths[parent] else { throw Failure.invalid }
                depth = level + 1
            }
            guard depth <= 64 else { throw Failure.limit }
            if let size = entry.size {
                guard size >= 0, size <= remaining else { throw Failure.limit }
                remaining -= size
                depths.append(nil)
            } else { depths.append(depth) }
        }
    }

    private static func validName(_ name: String) -> Bool {
        !name.isEmpty && name != "." && name != ".." && name.utf8.count <= 1024 &&
            !name.contains("/") && !name.utf8.contains(0)
    }

    @MainActor
    static func selection(_ board: NSPasteboard) throws -> [URL]? {
        let generation = board.changeCount
        guard let items = board.pasteboardItems, items.contains(where: { $0.types.contains(.fileURL) }) else {
            return nil
        }
        guard items.count <= 10_000 else { throw Failure.limit }
        // Ask AppKit for the actual URLs while the drag is still active, so
        // Finder's temporary access grant isn't lost in a string round trip.
        guard items.allSatisfy({ $0.types.contains(.fileURL) }),
              let urls = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [NSURL],
              urls.count == items.count else { throw Failure.selection }
        let result = try urls.map { reference -> URL in
            let url = reference as URL
            guard url.isFileURL,
                  (url.host ?? "").isEmpty || url.host == "localhost", url.path.hasPrefix("/"),
                  !url.path.utf8.contains(0), validName(url.lastPathComponent) else { throw Failure.selection }
            // Finder can supply a file-reference URL (/.file/id=…), which
            // must be converted before using POSIX openat and the basename.
            if reference.isFileReferenceURL() {
                guard let path = reference.filePathURL else { throw Failure.missing }
                return path
            }
            return url
        }
        guard board.changeCount == generation else { throw ClipboardPayload.Failure.changed }
        return result
    }

    private static func stagingDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Padded-\(UUID())", isDirectory: true)
        guard mkdir(url.path, 0o700) == 0 else { throw Failure.snapshot }
        return url
    }

    final class Snapshot: Sendable {
        let entries: [Entry]
        let manifest: Data
        private let directory: URL

        init(sources: [URL], recipient: uid_t) throws {
            guard !sources.isEmpty else { throw Failure.selection }
            let root = try stagingDirectory()
            var tree = [Entry](), budget = Budget()
            func visit(_ parentFD: Int32, _ path: String, _ name: String, _ parent: Int?) throws {
                try Task.checkCancellation()
                let fd = openat(parentFD, path, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW)
                guard fd >= 0 else {
                    switch errno {
                    case ELOOP: throw Failure.symlink
                    case EPERM, EACCES: throw Failure.permission
                    case ENOENT, ENOTDIR: throw Failure.missing
                    default: throw Failure.snapshot
                    }
                }
                defer { close(fd) }
                var info = stat()
                guard fstat(fd, &info) == 0 else { throw Failure.snapshot }
                let type = info.st_mode & S_IFMT
                guard type == S_IFREG || type == S_IFDIR else { throw Failure.unsupported }
                let index = tree.count
                let entry = Entry(parent: parent, name: name, size: type == S_IFREG ? info.st_size : nil)
                try budget.check(entry)
                tree.append(entry)
                if let size = entry.size {
                    let copy = padded_make_snapshot(fd, root.path, String(index), recipient, size)
                    guard copy >= 0 else { throw Failure.snapshot }
                    close(copy)
                    return
                }
                // Anchor recursion to the opened directory, even if an entry
                // is replaced by a symlink during enumeration.
                let duplicate = fcntl(fd, F_DUPFD_CLOEXEC, 0)
                guard duplicate >= 0 else { throw Failure.snapshot }
                guard let dir = fdopendir(duplicate) else { close(duplicate); throw Failure.snapshot }
                defer { closedir(dir) }
                while true {
                    errno = 0
                    guard let next = readdir(dir) else {
                        if errno != 0 { throw Failure.snapshot }
                        break
                    }
                    guard let child = withUnsafeBytes(of: next.pointee.d_name, {
                        String(validating: $0.prefix(Int(next.pointee.d_namlen)), as: UTF8.self)
                    }) else { throw Failure.selection }
                    if child == "." || child == ".." { continue }
                    try visit(fd, child, child, index)
                }
            }
            do {
                for source in sources {
                    guard source.isFileURL, validName(source.lastPathComponent) else { throw Failure.selection }
                    try visit(AT_FDCWD, source.path, source.lastPathComponent, nil)
                }
                manifest = try JSONEncoder().encode(tree)
                guard manifest.count <= ClipboardPayload.maxWireBytes else { throw Failure.limit }
                directory = root
                entries = tree
            } catch {
                try? FileManager.default.removeItem(at: root)
                throw error
            }
        }

        func send(to socket: Int32) throws {
            for index in entries.indices where entries[index].size != nil {
                let fd = open(directory.appendingPathComponent(String(index)).path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
                guard fd >= 0 else { throw Failure.snapshot }
                defer { close(fd) }
                guard padded_send_file(socket, fd) != 0 else { throw ClipboardChannel.Failure.transport }
            }
        }

        deinit { try? FileManager.default.removeItem(at: directory) }
    }

    final class Incoming: Sendable {
        private let directory: URL
        let roots: [URL]
        @MainActor private var published = false

        static func validate(_ entries: [Entry]) throws {
            guard !entries.isEmpty else { throw Failure.invalid }
            var budget = Budget()
            for entry in entries { try budget.check(entry) }
        }

        init(manifest: Data, socket: Int32) throws {
            let tree = try JSONDecoder().decode([Entry].self, from: manifest)
            try Self.validate(tree)
            let root = try stagingDirectory()
            var paths = [URL](), top = [URL]()
            var failed = false
            do {
                for (index, entry) in tree.enumerated() {
                    // Separate top-level containers also handle selections
                    // with identical basenames from different folders.
                    let parent = entry.parent.map { paths[$0] } ?? root.appendingPathComponent(String(index))
                    if entry.parent == nil && mkdir(parent.path, 0o700) != 0 { failed = true }
                    let url = parent.appendingPathComponent(entry.name, isDirectory: entry.size == nil)
                    if entry.parent == nil { top.append(url) }
                    paths.append(url)
                    if let size = entry.size {
                        let fd = padded_receive_file(socket)
                        guard fd >= 0 else { throw ClipboardChannel.Failure.transport }
                        defer { close(fd) }
                        if !failed && padded_copy_snapshot(fd, parent.path, entry.name, size) == 0 { failed = true }
                    } else if !failed && mkdir(url.path, 0o700) != 0 { failed = true }
                }
                // Consume every descriptor even when the destination is full,
                // so the next clipboard message remains correctly framed.
                guard !failed else { throw Failure.snapshot }
                roots = top
                directory = root
            } catch {
                try? FileManager.default.removeItem(at: root)
                throw error
            }
        }

        @MainActor func publish(to board: NSPasteboard) throws {
            board.prepareForNewContents(with: .currentHostOnly)
            guard board.writeObjects(roots.map { $0 as NSURL }) else { throw ClipboardPayload.Failure.writeFailed }
            published = true
        }

        // A drop has a fixed destination controlled by the receiver. Build
        // the collection privately, then expose it in one exclusive rename.
        // No guessed Finder paths, clipboard replacement or simulated paste.
        func deliver(to desktop: URL) throws -> String {
            let manager = FileManager.default
            // A single item lands directly on the desktop. On collision
            // keep both copies by using the same collection as a multi-drop.
            if roots.count == 1, let item = roots.first {
                let target = desktop.appendingPathComponent(item.lastPathComponent)
                if renamex_np(item.path, target.path, UInt32(RENAME_EXCL)) == 0 { return "" }
                guard errno == EEXIST || errno == EXDEV else { throw Failure.destination }
            }
            let id = UUID().uuidString
            let folder = "Padded \(id.prefix(8))"
            let staging = desktop.appendingPathComponent(".padded-\(id)", isDirectory: true)
            guard mkdir(staging.path, 0o700) == 0 else { throw Failure.snapshot }
            defer { try? manager.removeItem(at: staging) }
            for (index, item) in roots.enumerated() {
                var target = staging.appendingPathComponent(item.lastPathComponent)
                // A search result can contain several items of the same name.
                if manager.fileExists(atPath: target.path) {
                    let group = staging.appendingPathComponent("Padded-\(id)-\(index)", isDirectory: true)
                    guard mkdir(group.path, 0o700) == 0 else { throw Failure.snapshot }
                    target = group.appendingPathComponent(item.lastPathComponent)
                }
                try manager.moveItem(at: item, to: target)
            }
            let final = desktop.appendingPathComponent(folder, isDirectory: true)
            guard renamex_np(staging.path, final.path, UInt32(RENAME_EXCL)) == 0 else { throw Failure.snapshot }
            return folder
        }

        deinit {
            if !published { try? FileManager.default.removeItem(at: directory) }
        }
    }
}
