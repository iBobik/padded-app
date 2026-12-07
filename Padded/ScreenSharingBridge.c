// Compiled in the pinned bridge translation unit, which owns the loaded library.
int padded_vnc_read_host_key(TMVNC *c, uint8_t *der, int (*socket_ready)(int, void *), void *context) {
    rfbBool (*connect_server)(rfbClient *, const char *, int) = dlsym(library, "ConnectToRFBServer");
    int (*read_key)(rfbClient *, uint8_t *) = dlsym(library, "padded_rfb_read_host_key");
    if (!connect_server || !read_key) {
        set_error(c, "Knihovna nepodporuje ověření klíče Screen Sharing.");
        return 0;
    }
    rfbClient *client = c->client;
    if (!connect_server(client, client->serverHost, client->serverPort) ||
        !socket_ready(client->sock, context) || !read_key(client, der)) {
        set_error(c, "Místní Screen Sharing neposkytl podporovaný klíč RSA/SRP (typ 33).");
        return 0;
    }
    return 1;
}

int padded_vnc_authenticate(TMVNC *c, const uint8_t *der, const char *username, const char *password) {
    int (*authenticate)(rfbClient *, const uint8_t *, const char *, const char *) =
        dlsym(library, "padded_rfb_authenticate");
    if (!authenticate || !authenticate(c->client, der, username, password)) {
        set_error(c, "Přihlášení RSA/SRP selhalo nebo server nepotvrdil důkaz SRP.");
        return 0;
    }
    // tm_vnc_connect must never fall back to ARD 30 for a Padded connection.
    return 1;
}

int padded_vnc_finish(TMVNC *c) {
    int (*authenticated)(rfbClient *) = dlsym(library, "padded_rfb_authenticated");
    if (!authenticated || !authenticated(c->client)) {
        set_error(c, "Relace vyžaduje potvrzené přihlášení RSA/SRP.");
        return 0;
    }
    return tm_vnc_connect(c);
}
