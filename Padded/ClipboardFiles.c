#include "ClipboardFiles.h"
#include <errno.h>
#include <fcntl.h>
#include <membership.h>
#include <string.h>
#include <sys/acl.h>
#include <sys/clonefile.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>

// Each descriptor has its own marker following the length-delimited manifest.
union file_control {
    struct cmsghdr alignment;
    char bytes[CMSG_SPACE(sizeof(int))];
};

int padded_send_file(int socket, int file) {
    char marker = 'F';
    struct iovec vec = { &marker, 1 };
    union file_control control = {0};
    struct msghdr msg = { .msg_iov = &vec, .msg_iovlen = 1,
        .msg_control = control.bytes, .msg_controllen = sizeof(control.bytes) };
    struct cmsghdr *header = CMSG_FIRSTHDR(&msg);
    header->cmsg_level = SOL_SOCKET;
    header->cmsg_type = SCM_RIGHTS;
    header->cmsg_len = CMSG_LEN(sizeof(file));
    memcpy(CMSG_DATA(header), &file, sizeof(file));
    return sendmsg(socket, &msg, 0) == 1;
}

int padded_receive_file(int socket) {
    char marker;
    struct iovec vec = { &marker, 1 };
    union file_control control = {0};
    struct msghdr msg = { .msg_iov = &vec, .msg_iovlen = 1,
        .msg_control = control.bytes, .msg_controllen = sizeof(control.bytes) };
    if (recvmsg(socket, &msg, 0) != 1) return -1;
    struct cmsghdr *header = CMSG_FIRSTHDR(&msg);
    if (!header || header->cmsg_level != SOL_SOCKET || header->cmsg_type != SCM_RIGHTS ||
        header->cmsg_len != CMSG_LEN(sizeof(int))) return -1;
    int file;
    memcpy(&file, CMSG_DATA(header), sizeof(file));
    if (marker != 'F' || (msg.msg_flags & MSG_CTRUNC) ||
        fcntl(file, F_SETFD, FD_CLOEXEC) < 0 || (fcntl(file, F_GETFL) & O_ACCMODE) != O_RDONLY) {
        close(file);
        return -1;
    }
    return file;
}

static int valid_file(int fd, struct stat *info) {
    unsigned char signature[8];
    return fstat(fd, info) == 0 && S_ISREG(info->st_mode) &&
        info->st_size >= 8 && info->st_size <= 128 * 1024 * 1024 &&
        pread(fd, signature, sizeof(signature), 0) == sizeof(signature) &&
        memcmp(signature, "\x89PNG\r\n\x1a\n", 8) == 0;
}

static int copy_private(int source, int directory, const char *name) {
    struct stat input, output;
    if (!valid_file(source, &input)) return -1;
    int cloned = fclonefileat(source, directory, name, CLONE_NOOWNERCOPY) == 0;
    int file = openat(directory, name, O_CLOEXEC | O_NOFOLLOW | O_RDONLY |
                      (cloned ? 0 : O_CREAT | O_EXCL), 0600);
    if (file < 0) return -1;
    if (!cloned) {
        int writer = openat(directory, name, O_CLOEXEC | O_NOFOLLOW | O_WRONLY);
        if (writer < 0) goto fail;
        off_t offset = 0;
        char buffer[65536];
        while (offset < input.st_size) {
            size_t count = (size_t)(input.st_size - offset);
            if (count > sizeof(buffer)) count = sizeof(buffer);
            ssize_t n = pread(source, buffer, count, offset);
            if (n <= 0 || write(writer, buffer, n) != n) break;
            offset += n;
        }
        close(writer);
        if (offset != input.st_size) goto fail;
    }
    if (fchmod(file, 0600) < 0 || !valid_file(file, &output) || output.st_uid != geteuid() ||
        output.st_size != input.st_size || (output.st_mode & 07777) != 0600) goto fail;
    acl_t acl = acl_get_fd_np(file, ACL_TYPE_EXTENDED);
    if (acl) {
        acl_entry_t entry;
        int empty = acl_get_entry(acl, ACL_FIRST_ENTRY, &entry) < 0 && errno == EINVAL;
        acl_free(acl);
        if (!empty) goto fail;
    } else if (errno != ENOENT) goto fail;
    return file;
fail:
    close(file);
    unlinkat(directory, name, 0);
    return -1;
}

int padded_make_snapshot(const char *source, const char *directory, uid_t recipient) {
    int original = open(source, O_RDONLY | O_NONBLOCK | O_CLOEXEC | O_NOFOLLOW);
    if (original < 0) return -1;
    int dir = open(directory, O_DIRECTORY | O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    int snapshot = dir < 0 ? -1 : copy_private(original, dir, "snapshot");
    close(original);
    if (dir >= 0) close(dir);
    if (snapshot < 0) return -1;
    // Permission to inspect metadata is needed for cross-UID APFS cloning.
    // If unavailable, the recipient can still read via the descriptor.
    uuid_t uuid;
    acl_t acl = acl_init(1);
    acl_entry_t entry;
    acl_permset_t perms;
    if (acl && mbr_uid_to_uuid(recipient, uuid) == 0 &&
        acl_create_entry(&acl, &entry) == 0 && acl_set_tag_type(entry, ACL_EXTENDED_ALLOW) == 0 &&
        acl_set_qualifier(entry, uuid) == 0 && acl_get_permset(entry, &perms) == 0 &&
        acl_add_perm(perms, ACL_READ_ATTRIBUTES) == 0 &&
        acl_add_perm(perms, ACL_READ_EXTATTRIBUTES) == 0 &&
        acl_add_perm(perms, ACL_READ_SECURITY) == 0)
        acl_set_fd_np(snapshot, acl, ACL_TYPE_EXTENDED);
    if (acl) acl_free(acl);
    return snapshot;
}

int padded_copy_snapshot(int snapshot, const char *directory, const char *name) {
    if (!*name || strchr(name, '/') || !strcmp(name, ".") || !strcmp(name, "..")) return 0;
    // ImageIO may identify even a truncated stream by its header. A PNG
    // ends in a zero-length IEND chunk with a fixed CRC.
    unsigned char end[12];
    struct stat info;
    if (!valid_file(snapshot, &info) || info.st_size < 45 ||
        pread(snapshot, end, sizeof(end), info.st_size - sizeof(end)) != sizeof(end) ||
        memcmp(end, "\0\0\0\0IEND\xae\x42\x60\x82", sizeof(end)) != 0) return 0;
    int dir = open(directory, O_DIRECTORY | O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (dir < 0) return 0;
    int file = copy_private(snapshot, dir, name);
    close(dir);
    if (file < 0) return 0;
    close(file);
    return 1;
}
