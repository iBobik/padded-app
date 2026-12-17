// Compiled in the pinned bridge translation unit, which owns the loaded library.
static void padded_auth_failure(TMVNC *c) {
    const char *(*error_message)(void) = dlsym(library, "padded_rfb_auth_error");
    const char *message = error_message ? error_message() : NULL;
    set_error(c, message ? message : "Přihlášení ke Sdílení obrazovky selhalo.");
}

int padded_vnc_read_host_key(TMVNC *c, uint8_t *der, int (*socket_ready)(int, void *), void *context) {
    rfbBool (*connect_server)(rfbClient *, const char *, int) = dlsym(library, "ConnectToRFBServer");
    int (*read_key)(rfbClient *, uint8_t *) = dlsym(library, "padded_rfb_read_host_key");
    if (!connect_server || !read_key) {
        set_error(c, "Knihovna nepodporuje ověření klíče Screen Sharing.");
        return 0;
    }
    rfbClient *client = c->client;
    if (!connect_server(client, client->serverHost, client->serverPort)) {
        set_error(c, "Místní Sdílení obrazovky není dostupné. Zkontroluj, zda je zapnuté.");
        return 0;
    }
    if (!socket_ready(client->sock, context)) return 0;
    if (!read_key(client, der)) {
        padded_auth_failure(c);
        return 0;
    }
    return 1;
}

int padded_vnc_authenticate(TMVNC *c, const uint8_t *der, const char *username, const char *password, int login) {
    int (*authenticate)(rfbClient *, const uint8_t *, const char *, const char *, int) =
        dlsym(library, "padded_rfb_authenticate_session");
    if (!authenticate) {
        set_error(c, "Knihovna nepodporuje přihlášení RSA/SRP.");
        return 0;
    }
    if (!authenticate(c->client, der, username, password, login)) {
        padded_auth_failure(c);
        int (*missing_proof)(void) = dlsym(library, "padded_rfb_missing_proof");
        return missing_proof && missing_proof() ? -1 : 0;
    }
    // tm_vnc_connect must never fall back to ARD 30 for a Padded connection.
    return 1;
}

int padded_vnc_finish(TMVNC *c, int raw, int login) {
    int (*authenticated)(rfbClient *) = dlsym(library, "padded_rfb_authenticated");
    if (!authenticated || !authenticated(c->client)) {
        set_error(c, "Relace vyžaduje potvrzené přihlášení RSA/SRP.");
        return 0;
    }
#ifdef PADDED_TEST_RAW
    raw = 1;
#endif
    if (raw) c->client->appData.encodingsString = "raw";
    if (!login) return tm_vnc_connect(c);
    unsigned int previous = c->client->readTimeout;
    c->client->readTimeout = 65;
    int connected = tm_vnc_connect(c);
    if (c->client) c->client->readTimeout = previous;
    return connected;
}

// Only report numeric server message types, never clipboard bytes or input.
uint32_t padded_vnc_last_message(TMVNC *c) {
    return c && c->client && last_message ? last_message(c->client) : UINT32_MAX;
}
