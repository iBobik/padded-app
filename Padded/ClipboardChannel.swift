import Foundation
import Security

// One connection per desktop. Both endpoints run the same signed Padded build.
final class ClipboardChannel: @unchecked Sendable {
    enum Failure: Error { case transport, identity, protocolError }
    enum Op: UInt8 {
        case hello = 1, ready, baseline, poll, paste, ok, changed, rejected, pause, files
        case audio, audioUnavailable, fileFailure, drop, audioSettings
        case display
    }
    struct Packet {
        let op: Op
        let id: UInt32
        let data: Data
        var files: ClipboardFiles.Incoming? = nil
    }

    private let fd: Int32
    private let lock = NSLock()
    private var sequence: UInt32 = 0

    init(_ fd: Int32) throws {
        self.fd = fd
        var yes: Int32 = 1
        var timeout = timeval(tv_sec: 15, tv_usec: 0)
        guard fd >= 0, fcntl(fd, F_SETFD, FD_CLOEXEC) == 0,
              setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &yes, 4) == 0,
              setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout.size(ofValue: timeout))) == 0,
              setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout.size(ofValue: timeout))) == 0
        else { if fd >= 0 { close(fd) }; throw Failure.transport }
    }

    deinit { close(fd) }
    func cancel() { shutdown(fd, SHUT_RDWR) }

    static let buildHash: String? = {
        var own: SecCode?, file: SecStaticCode?, info: CFDictionary?
        guard SecCodeCopySelf([], &own) == errSecSuccess, let own,
              SecCodeCopyStaticCode(own, [], &file) == 0, let file,
              SecCodeCopySigningInformation(file, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == 0,
              let value = (info as? [String: Any])?[kSecCodeInfoUnique as String] as? Data,
              !value.isEmpty else { return nil }
        return value.map { String(format: "%02x", $0) }.joined()
    }()

    func verify(_ expected: ConsoleSession) throws {
        var token = audit_token_t()
        var length = socklen_t(MemoryLayout.size(ofValue: token))
        guard getsockopt(fd, SOL_LOCAL, LOCAL_PEERTOKEN, &token, &length) == 0,
              length == MemoryLayout.size(ofValue: token),
              expected.uid != geteuid(), audit_token_to_euid(token) == expected.uid,
              UInt32(bitPattern: audit_token_to_asid(token)) == expected.auditID else { throw Failure.identity }
        let attributes = [kSecGuestAttributeAudit as String: withUnsafeBytes(of: token) { Data($0) }]
        var peer: SecCode?
        guard SecCodeCopyGuestWithAttributes(nil, attributes as CFDictionary, [], &peer) == errSecSuccess,
              let peer, SecCodeCheckValidity(peer, [], nil) == errSecSuccess,
              let ownHash = Self.buildHash else { throw Failure.identity }
        let rule = "cdhash H\"\(ownHash)\""
        var requirement: SecRequirement?
        guard SecRequirementCreateWithString(rule as CFString, [], &requirement) == 0,
              let requirement, SecCodeCheckValidity(peer, [], requirement) == 0 else { throw Failure.identity }
    }

    static func open(_ pair: ConsoleSession.Pair, listening: Bool, timeout: Duration = .seconds(60)) throws -> ClipboardChannel {
        guard let target = pair.target, let hash = buildHash else { throw Failure.identity }
        // Concurrent installed and test builds must not claim each other's listener.
        let name = "cz.poboril.padded.clipboard.\(pair.host.auditID).\(target.auditID).\(hash.prefix(12))"
        let path = "/Users/Shared/\(name).sock"
        let channel = try ClipboardChannel(socket(AF_UNIX, SOCK_STREAM, 0))
        // A quit or crash during accept can leave a socket behind. Serialize
        // cleanup in this user's private temp directory across app instances.
        var lockFD: Int32 = -1
        defer { if lockFD >= 0 { close(lockFD) } }
        if listening {
            let lockPath = FileManager.default.temporaryDirectory.appendingPathComponent(name).path
            lockFD = Darwin.open(lockPath, O_CREAT | O_EXLOCK | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW, 0o600)
            guard lockFD >= 0 else { throw Failure.transport }
            var info = stat()
            if lstat(path, &info) == 0 {
                guard info.st_uid == geteuid(), info.st_mode & S_IFMT == S_IFSOCK,
                      unlink(path) == 0 else { throw Failure.transport }
            }
        }
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        try withUnsafeMutableBytes(of: &address.sun_path) { storage in
            guard path.utf8.count < storage.count else { throw Failure.transport }
            storage.copyBytes(from: path.utf8)
        }
        let result = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                let size = socklen_t(MemoryLayout<sockaddr_un>.size)
                return listening ? bind(channel.fd, $0, size) : connect(channel.fd, $0, size)
            }
        }
        guard result == 0 else { throw Failure.transport }
        if !listening {
            try channel.verify(target)
            return channel
        }
        defer { unlink(path) }
        let grant = "user:::\(pair.host.uid):allow:write"
        guard let acl = acl_from_text("!#acl 1\n\(grant)\n") else { throw Failure.transport }
        defer { acl_free(UnsafeMutableRawPointer(acl)) }
        guard chmod(path, 0o600) == 0, acl_set_file(path, ACL_TYPE_EXTENDED, acl) == 0,
              listen(channel.fd, 1) == 0 else { throw Failure.transport }
        var descriptor = pollfd(fd: channel.fd, events: Int16(POLLIN), revents: 0)
        let deadline = ContinuousClock.now.advanced(by: timeout)
        var nextCheck = ContinuousClock.now
        while !Task.isCancelled && .now < deadline {
            if .now >= nextCheck {
                guard try ConsoleSession.domainPair() == pair else { throw ConsoleSession.Failure.changed }
                nextCheck = .now.advanced(by: .seconds(5))
            }
            if poll(&descriptor, 1, 200) == 0 { continue }
            let peer = try ClipboardChannel(accept(channel.fd, nil, nil))
            try peer.verify(pair.host)
            return peer
        }
        throw Failure.transport
    }

    // Version 1: strictly alternating requests and responses with a bounded body.
    func send(_ op: Op, id: UInt32, data body: Data = Data(), snapshot: ClipboardFiles.Snapshot? = nil) throws {
        guard (op == .files || op == .drop) == (snapshot != nil) else { throw Failure.protocolError }
        let data = snapshot?.manifest ?? body
        guard data.count <= ClipboardPayload.maxWireBytes else { throw Failure.protocolError }
        var frame = Data([1, op.rawValue])
        for value in [id, UInt32(data.count)] {
            withUnsafeBytes(of: value.bigEndian) { frame.append(contentsOf: $0) }
        }
        frame.append(data)
        try frame.withUnsafeBytes { bytes in
            var offset = 0
            while offset < bytes.count {
                let n = Darwin.write(fd, bytes.baseAddress! + offset, bytes.count - offset)
                guard n > 0 else { throw Failure.transport }
                offset += n
            }
        }
        do { try snapshot?.send(to: fd) }
        catch { cancel(); throw error }
    }

    func receive(allowFiles: Bool = false, allowDrop: Bool = false) throws -> Packet {
        func readExactly(_ count: Int) throws -> Data {
            var data = Data(count: count)
            try data.withUnsafeMutableBytes { bytes in
                var offset = 0
                while offset < count {
                    let n = Darwin.read(fd, bytes.baseAddress! + offset, count - offset)
                    guard n > 0 else { throw Failure.transport }
                    offset += n
                }
            }
            return data
        }
        let header = try readExactly(10)
        func word(_ index: Int) -> UInt32 {
            header.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: index, as: UInt32.self).bigEndian }
        }
        let size = Int(word(6))
        guard header[0] == 1, let op = Op(rawValue: header[1]),
              size <= ClipboardPayload.maxWireBytes else { throw Failure.protocolError }
        var packet = Packet(op: op, id: word(2), data: try readExactly(size))
        if op == .files || op == .drop {
            guard op == .drop ? allowDrop : allowFiles else { throw Failure.protocolError }
            do { packet.files = try ClipboardFiles.Incoming(manifest: packet.data, socket: fd) }
            catch ClipboardFiles.Failure.snapshot { /* consumed; report a failed copy without disconnecting */ }
        }
        return packet
    }

    func request(_ op: Op, data: Data = Data(), snapshot: ClipboardFiles.Snapshot? = nil) async throws -> Packet {
        try Task.checkCancellation()
        let transaction = Task.detached { [self] in
            try lock.withLock {
                defer { withExtendedLifetime(snapshot) {} }
                // A poll or large transfer may have held the lock across a
                // Space change. Once sent, always drain the matching reply.
                try Task.checkCancellation()
                sequence &+= 1
                try send(op, id: sequence, data: data, snapshot: snapshot)
                let reply = try receive(allowFiles: op == .poll)
                guard reply.id == sequence else { throw Failure.protocolError }
                return reply
            }
        }
        return try await withTaskCancellationHandler {
            try await transaction.value
        } onCancel: { transaction.cancel() }
    }
}
