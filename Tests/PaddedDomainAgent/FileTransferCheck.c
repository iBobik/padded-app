#include <assert.h>
#include <err.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <membership.h>
#include <bsm/libbsm.h>
#include <Security/Security.h>
#include <Security/AuthSession.h>
#include <sys/acl.h>
#include <sys/attr.h>
#include <sys/clonefile.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <unistd.h>

static void send_snapshot(int socket, int snapshot) {
    char marker = 'F';
    struct iovec payload = {&marker, 1};
    union {
        struct cmsghdr alignment;
        char bytes[CMSG_SPACE(sizeof(int))];
    } control = {0};
    struct msghdr message = {
        .msg_iov = &payload, .msg_iovlen = 1,
        .msg_control = control.bytes, .msg_controllen = sizeof(control.bytes)
    };
    struct cmsghdr *header = CMSG_FIRSTHDR(&message);
    header->cmsg_level = SOL_SOCKET;
    header->cmsg_type = SCM_RIGHTS;
    header->cmsg_len = CMSG_LEN(sizeof(snapshot));
    memcpy(CMSG_DATA(header), &snapshot, sizeof(snapshot));
    if (sendmsg(socket, &message, 0) != 1) err(1, "sendmsg");
}

static int receive_snapshot(int socket) {
    char marker;
    struct iovec payload = {&marker, 1};
    union {
        struct cmsghdr alignment;
        char bytes[CMSG_SPACE(sizeof(int))];
    } control = {0};
    struct msghdr message = {
        .msg_iov = &payload, .msg_iovlen = 1,
        .msg_control = control.bytes, .msg_controllen = sizeof(control.bytes)
    };
    if (recvmsg(socket, &message, 0) != 1) err(1, "recvmsg");
    struct cmsghdr *header = CMSG_FIRSTHDR(&message);
    assert(marker == 'F' && !(message.msg_flags & MSG_CTRUNC));
    assert(header && header->cmsg_level == SOL_SOCKET && header->cmsg_type == SCM_RIGHTS);
    assert(header->cmsg_len == CMSG_LEN(sizeof(int)) && !CMSG_NXTHDR(&message, header));
    int snapshot;
    memcpy(&snapshot, CMSG_DATA(header), sizeof(snapshot));
    assert((fcntl(snapshot, F_GETFL) & O_ACCMODE) == O_RDONLY);
    return snapshot;
}

static uint64_t clone_id(int file) {
    struct attrlist attributes = {
        .bitmapcount = ATTR_BIT_MAP_COUNT,
        .forkattr = ATTR_CMNEXT_CLONEID
    };
    // Attribute buffers have four-byte alignment, including the length prefix.
    uint32_t buffer[3];
    if (fgetattrlist(file, &attributes, buffer, sizeof(buffer), FSOPT_ATTR_CMN_EXTENDED) < 0)
        err(1, "fgetattrlist clone ID");
    assert(buffer[0] == sizeof(buffer));
    uint64_t result;
    memcpy(&result, buffer + 1, sizeof(result));
    return result;
}

static void check_empty_acl(int file) {
    acl_t acl = acl_get_fd_np(file, ACL_TYPE_EXTENDED);
    if (!acl) {
        if (errno == ENOENT) return;
        err(1, "read ACL");
    }
    acl_entry_t entry;
    if (acl_get_entry(acl, ACL_FIRST_ENTRY, &entry) == 0) errx(1, "unexpected ACL");
    if (errno != EINVAL) err(1, "inspect ACL");
    acl_free(acl);
}

static int copy_snapshot(int snapshot, int destination) {
    int copy = openat(destination, "copy", O_CREAT | O_EXCL | O_RDWR, 0600);
    if (copy < 0) err(1, "create copy");
    char buffer[16384];
    ssize_t count;
    while ((count = read(snapshot, buffer, sizeof(buffer))) > 0) {
        ssize_t offset = 0;
        while (offset < count) {
            ssize_t written = write(copy, buffer + offset, (size_t)(count - offset));
            if (written <= 0) err(1, "write copy");
            offset += written;
        }
    }
    if (count < 0) err(1, "read snapshot");
    return copy;
}

static int check_receiver(int socket, const char *path, int allow_fallback) {
    int snapshot = receive_snapshot(socket);
    int destination = open(path, O_RDONLY | O_DIRECTORY);
    if (destination < 0) err(1, "open destination");
    int clone_error = fclonefileat(snapshot, destination, "copy", CLONE_NOOWNERCOPY) == 0 ? 0 : errno;
    int cloned = clone_error == 0;
    if (!cloned) {
        if (!allow_fallback || (errno != EACCES && errno != EPERM && errno != EXDEV &&
                               errno != ENOTSUP)) err(1, "fclonefileat");
        warn("fclonefileat; testing a byte copy");
    }
    int copy = cloned ? openat(destination, "copy", O_RDWR | O_NOFOLLOW) :
                       copy_snapshot(snapshot, destination);
    if (copy < 0) err(1, "open copy");
    struct stat status, source_status;
    if (fstat(copy, &status) < 0 || fstat(snapshot, &source_status) < 0) err(1, "fstat");
    assert(status.st_uid == geteuid() && (status.st_mode & 0777) == 0600);
    assert(status.st_dev == source_status.st_dev && status.st_ino != source_status.st_ino);
    check_empty_acl(copy);
    if (cloned) assert(clone_id(copy) == clone_id(snapshot));
    char first_byte;
    if (pread(copy, &first_byte, 1, 0) != 1) err(1, "read copy");
    assert(first_byte == 'A');
    if (pwrite(copy, "B", 1, 0) != 1) err(1, "modify clone");
    if (pread(snapshot, &first_byte, 1, 0) != 1) err(1, "read snapshot");
    assert(first_byte == 'A');
    close(copy);
    if (unlinkat(destination, "copy", 0) < 0) err(1, "remove copy");
    close(destination);
    close(snapshot);
    return clone_error;
}

static void grant_snapshot_metadata_read(int snapshot, uid_t recipient) {
    uuid_t recipient_id;
    int error = mbr_uid_to_uuid(recipient, recipient_id);
    if (error != 0) errc(1, error, "mbr_uid_to_uuid");
    acl_t acl = acl_init(1);
    acl_entry_t entry;
    acl_permset_t permissions;
    if (!acl || acl_create_entry(&acl, &entry) < 0 ||
        acl_set_tag_type(entry, ACL_EXTENDED_ALLOW) < 0 ||
        acl_set_qualifier(entry, recipient_id) < 0 ||
        acl_get_permset(entry, &permissions) < 0 ||
        acl_add_perm(permissions, ACL_READ_ATTRIBUTES) < 0 ||
        acl_add_perm(permissions, ACL_READ_EXTATTRIBUTES) < 0 ||
        acl_add_perm(permissions, ACL_READ_SECURITY) < 0 ||
        acl_set_fd_np(snapshot, acl, ACL_TYPE_EXTENDED) < 0) err(1, "grant snapshot metadata read");
    acl_free(acl);
}

static void check_sender(int socket, const uid_t *snapshot_reader) {
    int original = open("original", O_CREAT | O_EXCL | O_RDWR, 0600);
    if (original < 0) err(1, "open original");
    char contents[65536];
    memset(contents, 'A', sizeof(contents));
    if (write(original, contents, sizeof(contents)) != sizeof(contents)) err(1, "write original");
    if (clonefile("original", "snapshot", CLONE_NOOWNERCOPY) < 0) err(1, "clone snapshot");
    int snapshot = open("snapshot", O_RDONLY | O_NOFOLLOW);
    if (snapshot < 0) err(1, "open snapshot");
    assert(clone_id(snapshot) == clone_id(original));
    if (snapshot_reader) grant_snapshot_metadata_read(snapshot, *snapshot_reader);
    check_empty_acl(original);
    if (pwrite(original, "C", 1, 0) != 1) err(1, "modify original");
    send_snapshot(socket, snapshot);
    close(snapshot);
    char first_byte;
    if (pread(original, &first_byte, 1, 0) != 1) err(1, "read original");
    assert(first_byte == 'C');
    close(original);
}

static uid_t check_peer(int socket, const char *expected_uid) {
    audit_token_t token;
    socklen_t token_size = sizeof(token);
    if (getsockopt(socket, SOL_LOCAL, LOCAL_PEERTOKEN, &token, &token_size) < 0)
        err(1, "LOCAL_PEERTOKEN");
    if (token_size != sizeof(token)) errx(1, "invalid audit token");
    uid_t uid = audit_token_to_euid(token);
    char actual[32];
    snprintf(actual, sizeof(actual), "%u", uid);
    if (strcmp(actual, expected_uid) != 0 || uid == geteuid()) errx(1, "unexpected peer UID");

    // Both sides execute the same fixture. Pin its code hash via the kernel's
    // peer token instead of asking the other side for a path or PID.
    CFDataRef audit_data = CFDataCreate(NULL, (const UInt8 *)&token, sizeof(token));
    const void *keys[] = {kSecGuestAttributeAudit};
    const void *values[] = {audit_data};
    CFDictionaryRef attributes = CFDictionaryCreate(NULL, keys, values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    SecCodeRef peer = NULL, self = NULL;
    CFDictionaryRef peer_info = NULL, self_info = NULL;
    OSStatus status = SecCodeCopyGuestWithAttributes(NULL, attributes, kSecCSDefaultFlags, &peer);
    if (status != errSecSuccess) errx(1, "resolve peer code: %d", (int)status);
    status = SecCodeCheckValidity(peer, kSecCSDefaultFlags, NULL);
    if (status != errSecSuccess) errx(1, "verify peer code: %d", (int)status);
    if (SecCodeCopySelf(kSecCSDefaultFlags, &self) != errSecSuccess ||
        SecCodeCopySigningInformation(self, kSecCSSigningInformation, &self_info) != errSecSuccess ||
        SecCodeCopySigningInformation(peer, kSecCSSigningInformation, &peer_info) != errSecSuccess)
        errx(1, "read signing information");
    CFTypeRef peer_hash = CFDictionaryGetValue(peer_info, kSecCodeInfoUnique);
    CFTypeRef self_hash = CFDictionaryGetValue(self_info, kSecCodeInfoUnique);
    if (!peer_hash || !self_hash || !CFEqual(peer_hash, self_hash)) errx(1, "unexpected peer code hash");
    CFRelease(self_info);
    CFRelease(peer_info);
    CFRelease(self);
    CFRelease(peer);
    CFRelease(attributes);
    CFRelease(audit_data);
    return uid;
}

enum { challenge_size = 8 };

static void check_cross_account(const char *role, const char *path, const char *uid, const char *challenge) {
    struct sockaddr_un address = {.sun_family = AF_UNIX};
    if (strlcpy(address.sun_path, path, sizeof(address.sun_path)) >= sizeof(address.sun_path))
        errx(1, "socket path too long");
    int socket_fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (socket_fd < 0) err(1, "socket");
    alarm(150);
    int receiving = strncmp(role, "receive", 7) == 0;
    if (!receiving) {
        if (bind(socket_fd, (struct sockaddr *)&address, sizeof(address)) < 0 ||
            chmod(path, 0666) < 0 || listen(socket_fd, 1) < 0) err(1, "listen");
        int peer = accept(socket_fd, NULL, NULL);
        if (peer < 0) err(1, "accept");
        uid_t peer_uid = check_peer(peer, uid);
        if (challenge && write(peer, challenge, challenge_size) != challenge_size)
            err(1, "send display challenge");
        check_sender(peer, strcmp(role, "send-grant") == 0 ? &peer_uid : NULL);
        unsigned char clone_error;
        if (read(peer, &clone_error, 1) != 1)
            errx(1, "receiver did not verify the copy");
        if (clone_error)
            printf("PASS: byte copy across UIDs; APFS clone failed (%s).\n", strerror(clone_error));
        else
            puts("PASS: APFS clone ID matches across UIDs.");
        close(peer);
    } else {
        if (connect(socket_fd, (struct sockaddr *)&address, sizeof(address)) < 0) err(1, "connect");
        check_peer(socket_fd, uid);
        char display_token[challenge_size + 1] = {0};
        if (strcmp(role, "receive-gui") == 0) {
            SecuritySessionId session;
            SessionAttributeBits attributes;
            if (SessionGetInfo(callerSecuritySession, &session, &attributes) != errSecSuccess ||
                !(attributes & sessionHasGraphicAccess)) errx(1, "receiver has no GUI session");
            if (recv(socket_fd, display_token, challenge_size, MSG_WAITALL) != challenge_size)
                err(1, "read display challenge");
        }
        char destination[] = "/private/tmp/padded-clone.XXXXXX";
        if (!mkdtemp(destination)) err(1, "mkdtemp");
        unsigned char clone_error = (unsigned char)check_receiver(socket_fd, destination, 1);
        if (rmdir(destination) < 0) err(1, "rmdir");
        // The sender has now created the original, in a directory beside the socket.
        char denied[sizeof(address.sun_path) + 32];
        snprintf(denied, sizeof(denied), "%.*s/source/original", (int)(strrchr(path, '/') - path), path);
        if (open(denied, O_RDONLY) >= 0 || errno != EACCES) errx(1, "original was not private");
        if (write(socket_fd, &clone_error, 1) != 1) err(1, "confirm copy");
        if (*display_token) printf("PADDED GUI %s\n", display_token);
    }
    close(socket_fd);
    puts("PADDED CLONE PASS: different UID");
}

int main(int argc, char **argv) {
    umask(077);
    if ((argc == 4 || argc == 5) && argv[2][0] == '/' &&
        (strcmp(argv[1], "send") == 0 || strcmp(argv[1], "send-grant") == 0 ||
         strcmp(argv[1], "receive") == 0 || strcmp(argv[1], "receive-gui") == 0)) {
        const char *challenge = argc == 5 ? argv[4] : NULL;
        if (challenge && (strcmp(argv[1], "send-grant") != 0 ||
                          strlen(challenge) != challenge_size ||
                          strspn(challenge, "0123456789ABCDEF") != challenge_size))
            errx(1, "invalid display challenge");
        check_cross_account(argv[1], argv[2], argv[3], challenge);
        return 0;
    }
    if (argc != 1) errx(1, "expected no arguments or send|send-grant|receive|receive-gui socket peer-uid");
    if (mkdir("destination", 0700) < 0) err(1, "mkdir");
    int sockets[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sockets) < 0) err(1, "socketpair");
    pid_t child = fork();
    if (child < 0) err(1, "fork");
    if (child == 0) {
        close(sockets[0]);
        check_receiver(sockets[1], "destination", 0);
        close(sockets[1]);
        return 0;
    }
    close(sockets[1]);
    check_sender(sockets[0], NULL);
    close(sockets[0]);
    int status;
    if (waitpid(child, &status, 0) < 0) err(1, "waitpid");
    assert(WIFEXITED(status) && WEXITSTATUS(status) == 0);
    puts("Předání čtecího deskriptoru, APFS clone ID a nezávislý zápis: OK (stejné UID)");
}
