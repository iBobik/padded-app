#include <sys/types.h>

int padded_send_file(int socket, int file);
int padded_receive_file(int socket);
int padded_make_snapshot(const char *source, const char *directory, uid_t recipient);
int padded_copy_snapshot(int snapshot, const char *directory, const char *name);
