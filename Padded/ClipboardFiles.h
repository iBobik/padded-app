#include <sys/types.h>

int padded_send_file(int socket, int file);
int padded_receive_file(int socket);
int padded_make_snapshot(int original, const char *directory, const char *name, uid_t recipient, off_t size);
int padded_copy_snapshot(int snapshot, const char *directory, const char *name, off_t size);
