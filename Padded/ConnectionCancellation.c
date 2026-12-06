// Compiled in the pinned bridge translation unit, which owns the loaded library.
int padded_vnc_connect(TMVNC *client, int (*socket_ready)(int, void *), void *context) {
    void (*set_callback)(int (*)(int, void *), void *) =
        dlsym(library, "terminal_mac_set_socket_callback");
    if (!set_callback) {
        set_error(client, "Knihovna nepodporuje zrušení připojení.");
        return 0;
    }
    set_callback(socket_ready, context);
    int connected = tm_vnc_connect(client);
    set_callback(NULL, NULL);
    return connected;
}
