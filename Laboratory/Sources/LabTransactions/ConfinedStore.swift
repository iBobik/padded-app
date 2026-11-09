import Foundation
import Darwin
import CryptoKit
import LabContracts

func digestBytes(_ bytes: Data) -> String { SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined() }

/// Descriptor-relative filesystem access. No URL-selected external component,
/// symlink, hardlink, special file or case alias is followed. Reads compare
/// identity/size/mtime/ctime before and after and rewalk the path after reading.
/// Cooperating writers use per-clone flock. This is not a sandbox against a
/// malicious same-UID process with arbitrary access to the entire scratch root.
final class Store {
    static let approvedTemp = "/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode"
    let fd: Int32
    let url: URL
    private static func canonical(_ path: String) -> String? {
        guard let result = realpath(path, nil) else { return nil }
        defer { free(result) }; return String(cString: result)
    }
    init(_ url: URL) throws {
        let pieces = url.path.split(separator: "/", omittingEmptySubsequences: false).dropFirst()
        try check(url.isFileURL && url.query == nil && url.fragment == nil && url.path.hasPrefix(Self.approvedTemp + "/") && pieces.allSatisfy { !$0.isEmpty && $0 != "." && $0 != ".." } && url.path == Self.canonical(url.path), "root.confinement")
        self.url = url
        fd = Darwin.open(url.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        try check(fd >= 0, "root.open")
        do { try directory(fd) } catch { Darwin.close(fd); throw error }
    }
    deinit { Darwin.close(fd) }
    func directory(_ f: Int32) throws {
        var s = stat(); try check(fstat(f, &s) == 0 && (s.st_mode & S_IFMT) == S_IFDIR && s.st_uid == getuid() && (s.st_mode & 0o022) == 0, "path.directory")
    }
    func alive() throws {
        let fresh = Darwin.open(url.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        defer { if fresh >= 0 { Darwin.close(fresh) } }
        var a = stat(), b = stat()
        try check(fresh >= 0 && fstat(fd, &a) == 0 && fstat(fresh, &b) == 0 && a.st_ino == b.st_ino && a.st_dev == b.st_dev && Self.canonical(url.path) == url.path, "path.rootRace")
    }
    private func alias(_ parent: Int32, _ name: String) throws {
        let names = try entries(parent)
        try check(!names.contains { $0 != name && $0.lowercased() == name.lowercased() }, "path.alias")
    }
    private func entries(_ parent: Int32) throws -> [String] {
        // openat(".") creates an independent directory stream offset (dup does not).
        let copy = openat(parent, ".", O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard copy >= 0, let dir = fdopendir(copy) else { if copy >= 0 { Darwin.close(copy) }; throw ContractError("path.enumerate") }
        defer { closedir(dir) }
        var result = [String]()
        while let entry = readdir(dir) {
            let name = withUnsafePointer(to: &entry.pointee.d_name) { p in
                p.withMemoryRebound(to: CChar.self, capacity: Int(entry.pointee.d_namlen) + 1) { String(cString: $0) }
            }
            if name != "." && name != ".." { result.append(name) }
            try check(result.count <= 4096, "path.entryBound")
        }
        return result.sorted()
    }
    func dir(_ path: String, create: Bool = false) throws -> Int32 {
        try check(pathOK(path), "path.syntax"); try alive()
        var current = dup(fd)
        do {
            for part in path.split(separator: "/").map(String.init) {
                try alias(current, part)
                if create && mkdirat(current, part, 0o700) != 0 { try check(errno == EEXIST, "path.mkdir") }
                let next = openat(current, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
                if next < 0 { throw ContractError(errno == ENOENT ? "path.missingDirectory" : "path.openDirectory") }
                do { try directory(next) } catch { Darwin.close(next); throw error }
                Darwin.close(current); current = next
            }
            return current
        } catch { Darwin.close(current); throw error }
    }
    func mkdir(_ path: String) throws { let d = try dir(path, create: true); Darwin.close(d) }
    func names(_ path: String) throws -> [String] { let d = try dir(path); defer { Darwin.close(d) }; return try entries(d) }
    func exists(_ path: String) throws -> Bool {
        let pair: (Int32, String)
        do { pair = try parent(path) }
        catch let e as ContractError where e.description == "path.missingDirectory" { return false }
        let (p, n) = pair
        defer { Darwin.close(p) }
        var s = stat()
        if fstatat(p, n, &s, AT_SYMLINK_NOFOLLOW) == 0 { return true }
        try check(errno == ENOENT, "path.stat"); return false
    }
    private func parent(_ path: String, create: Bool = false) throws -> (Int32, String) {
        try check(pathOK(path), "path.syntax")
        var parts = path.split(separator: "/").map(String.init)
        let name = parts.removeLast()
        let p = parts.isEmpty ? dup(fd) : try dir(parts.joined(separator: "/"), create: create)
        do { try alias(p, name); return (p, name) } catch { Darwin.close(p); throw error }
    }
    func read(_ path: String, limit: Int = 1_048_576, hook: (() throws -> Void)? = nil) throws -> Data {
        let (p, n) = try parent(path); defer { Darwin.close(p) }
        let f = openat(p, n, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        try check(f >= 0, "path.openFile"); defer { Darwin.close(f) }
        var before = stat(), after = stat(), named = stat()
        try check(fstat(f, &before) == 0 && (before.st_mode & S_IFMT) == S_IFREG && before.st_nlink == 1 && before.st_uid == getuid() && before.st_size >= 0 && before.st_size <= limit, "path.regularBound")
        try hook?()
        var bytes = Data(), buffer = [UInt8](repeating: 0, count: 8192)
        while true {
            let count = Darwin.read(f, &buffer, buffer.count)
            try check(count >= 0, "path.read")
            if count == 0 { break }
            try check(bytes.count + count <= limit, "path.readBound"); bytes.append(contentsOf: buffer.prefix(count))
        }
        let fresh = try parent(path); defer { Darwin.close(fresh.0) }
        try check(fstat(f, &after) == 0 && fstatat(fresh.0, fresh.1, &named, AT_SYMLINK_NOFOLLOW) == 0, "path.race")
        func same(_ a: stat, _ b: stat) -> Bool {
            a.st_dev == b.st_dev && a.st_ino == b.st_ino && a.st_mode == b.st_mode && a.st_nlink == b.st_nlink && a.st_size == b.st_size && a.st_mtimespec.tv_sec == b.st_mtimespec.tv_sec && a.st_mtimespec.tv_nsec == b.st_mtimespec.tv_nsec && a.st_ctimespec.tv_sec == b.st_ctimespec.tv_sec && a.st_ctimespec.tv_nsec == b.st_ctimespec.tv_nsec
        }
        try check(same(before, after) && same(after, named) && bytes.count == before.st_size, "path.race")
        try alive(); return bytes
    }
    func writeNew(_ path: String, _ data: Data) throws {
        try check(data.count <= 1_048_576, "path.writeBound")
        let (p, n) = try parent(path, create: true); defer { Darwin.close(p) }
        let f = openat(p, n, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        try check(f >= 0, "path.exclusiveCreate"); defer { Darwin.close(f) }
        try data.withUnsafeBytes { bytes in
            var offset = 0
            while offset < bytes.count {
                let count = Darwin.write(f, bytes.baseAddress!.advanced(by: offset), bytes.count - offset)
                try check(count > 0, "path.write"); offset += count
            }
        }
        try check(fsync(f) == 0 && fsync(p) == 0, "path.sync"); try alive()
    }
    func allocatedBytes(_ path: String) throws -> UInt64 {
        _ = try read(path)
        let (p, n) = try parent(path); defer { Darwin.close(p) }
        var s = stat()
        try check(fstatat(p, n, &s, AT_SYMLINK_NOFOLLOW) == 0 && (s.st_mode & S_IFMT) == S_IFREG && s.st_nlink == 1 && s.st_blocks >= 0, "path.allocation")
        let (bytes, overflow) = UInt64(s.st_blocks).multipliedReportingOverflow(by: 512)
        try check(!overflow, "path.allocationOverflow"); return bytes
    }
    // Only the tiny active-generation pointer is replaced. All generation,
    // baseline, journal and result files use exclusive creation forever.
    func publishPointer(_ path: String, generation: String, nonce: String) throws {
        let temporary = path + "." + nonce
        try writeNew(temporary, Value.string(generation).data)
        let (p, n) = try parent(path); defer { Darwin.close(p) }
        if try exists(path) { _ = try read(path) }
        let tempName = n + "." + nonce
        try check(renameat(p, tempName, p, n) == 0 && fsync(p) == 0, "path.publish")
        try alive()
    }
    func lock(_ path: String, wait: Bool = false) throws -> FileLock {
        let (p, n) = try parent(path, create: true); defer { Darwin.close(p) }
        let f = openat(p, n, O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
        try check(f >= 0, "lock.open")
        var s = stat()
        if fstat(f, &s) != 0 || (s.st_mode & S_IFMT) != S_IFREG || s.st_nlink != 1 || s.st_uid != getuid() {
            Darwin.close(f); throw ContractError("lock.busyOrUnsafe")
        }
        var acquired = flock(f, LOCK_EX | LOCK_NB) == 0
        if wait {
            for _ in 0..<200 where !acquired { usleep(5_000); acquired = flock(f, LOCK_EX | LOCK_NB) == 0 }
        }
        if !acquired { Darwin.close(f); throw ContractError("lock.busyOrUnsafe") }
        return FileLock(f)
    }
    func regularFiles(_ path: String) throws -> [String] {
        var budget = 8192
        return try walk(path, depth: 0, budget: &budget)
    }
    private func walk(_ path: String, depth: Int, budget: inout Int) throws -> [String] {
        budget -= 1
        try check(budget >= 0, "path.walkBound")
        try check(depth <= 16, "path.depth")
        let d = try dir(path); defer { Darwin.close(d) }
        var result = [String]()
        for n in try entries(d) {
            budget -= 1; try check(budget >= 0, "path.walkBound")
            try check(pathOK(n), "path.syntax")
            var s = stat(); try check(fstatat(d, n, &s, AT_SYMLINK_NOFOLLOW) == 0, "path.stat")
            let child = path + "/" + n
            if (s.st_mode & S_IFMT) == S_IFDIR { result += try walk(child, depth: depth + 1, budget: &budget) }
            else { _ = try read(child); result.append(child) }
            try check(result.count <= 4096, "path.fileBound")
        }
        return result.sorted()
    }
}

final class FileLock {
    let fd: Int32
    init(_ fd: Int32) { self.fd = fd }
    deinit { flock(fd, LOCK_UN); Darwin.close(fd) }
}
