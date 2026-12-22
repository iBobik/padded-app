// Compiled in the pinned bridge translation unit, which owns the loaded library.
#include <sys/ioctl.h>

int padded_vnc_backlog(TMVNC *c) {
    int bytes = 0;
    if (!c || !c->client || ioctl(c->client->sock, FIONREAD, &bytes) != 0) return -1;
    return bytes + c->client->buffered;
}

uint32_t padded_vnc_last_encoding(TMVNC *c) {
    return c && c->client && last_encoding ? last_encoding(c->client) : UINT32_MAX;
}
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
        int (*timeout)(void) = dlsym(library, "padded_rfb_banner_timeout");
        return timeout && timeout() ? -1 : 0;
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

int padded_vnc_display_count(TMVNC *c) {
    int (*count)(rfbClient *) = dlsym(library, "padded_display_count");
    return c && c->client && count ? count(c->client) : -1;
}

unsigned int padded_vnc_received_pixels(TMVNC *c) {
    unsigned int (*count)(rfbClient *) = dlsym(library, "padded_received_pixels");
    return c && c->client && count ? count(c->client) : 0;
}

int padded_vnc_refresh_after_pause(TMVNC *c) {
    void (*discard)(rfbClient *) = dlsym(library, "padded_discard_coverage");
    if (!discard || !c || !c->client || !c->pixels) return 0;
    discard(c->client);
    c->has_frame = 0;
    c->pixels_changed = 0;
    return tm_vnc_request_frame(c);
}

int padded_vnc_display_pending(TMVNC *c) {
    int (*pending)(rfbClient *) = dlsym(library, "padded_display_pending");
    return !c || !c->client || !pending || pending(c->client);
}

uint32_t padded_vnc_selected_display(TMVNC *c) {
    uint32_t (*selected)(rfbClient *) = dlsym(library, "padded_selected_display");
    return c && c->client && selected ? selected(c->client) : 0;
}

uint32_t padded_vnc_display_points(TMVNC *c) {
    uint32_t (*points)(rfbClient *) = dlsym(library, "padded_display_points");
    return c && c->client && points ? points(c->client) : 0;
}

int padded_vnc_display_matches(TMVNC *c, int w, int h, int pw, int ph) {
    if (!c || !c->client || !c->has_frame || c->width != pw || c->height != ph ||
        (padded_vnc_display_count(c) != 1 && !padded_vnc_selected_display(c))) return 0;
    int (*matches)(rfbClient *, uint32_t, uint32_t) = dlsym(library, "padded_display_matches");
    return matches && matches(c->client, ((uint32_t)w << 16) | h, ((uint32_t)pw << 16) | ph);
}
