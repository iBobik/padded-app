#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <rfb/rfbclient.h>

int padded_rfb_read_host_key(rfbClient *, uint8_t *);
int padded_rfb_banner_timeout(void);
int padded_rfb_authenticate_session(rfbClient *, const uint8_t *, const char *, const char *, int);
int padded_rfb_authenticated(rfbClient *);
const char *padded_rfb_auth_error(void);
int terminal_mac_virtual_session(rfbClient *);
const char *padded_display_failure(rfbClient *);
void terminal_mac_clear_session(rfbClient *);
static unsigned frames;
static void updated(rfbClient *client, int x, int y, int w, int h) {
    assert(x == 0 && y == 0 && w == 2 && h == 2);
    frames++;
}

int main(int argc, char **argv)
{
    assert(argc == 3);
    rfbClient *client = rfbGetClient(8, 3, 4);
    assert(client);
    client->sock = atoi(argv[1]);
    client->readTimeout = 2;
    uint8_t der[294];
    if (!padded_rfb_read_host_key(client, der)) {
        if (padded_rfb_banner_timeout()) puts("retryable greeting timeout");
        rfbClientCleanup(client);
        puts(padded_rfb_auth_error());
        return 0;
    }
    if (!padded_rfb_authenticate_session(client, der, "fixture", "synthetic-password", atoi(argv[2]))) {
        assert(!padded_rfb_authenticated(client));
        rfbClientCleanup(client);
        puts(padded_rfb_auth_error());
        return 0;
    }
    assert(padded_rfb_authenticated(client));
    assert(!padded_rfb_auth_error());
    int selected = InitialiseRFBConnection(client);
    assert(!selected || terminal_mac_virtual_session(client));
    if (selected) {
        client->width = client->updateRect.w = 2;
        client->height = client->updateRect.h = 2;
        client->updateRect.x = client->updateRect.y = 0;
        client->GotFrameBufferUpdate = updated;
        assert(client->MallocFrameBuffer(client));
        assert(HandleRFBServerMessage(client)); /* drag with multiple chunks */
        assert(HandleRFBServerMessage(client)); /* opaque Apple clipboard offer */
        assert(HandleRFBServerMessage(client)); /* empty drag */
        assert(!padded_display_failure(client));
        assert(HandleRFBServerMessage(client) && frames == 1);
        assert(client->frameBuffer[0] == 0x37 && client->frameBuffer[15] == 0x37);
        assert(HandleRFBServerMessage(client) && frames == 2);
        assert(client->frameBuffer[0] == 0x54 && client->frameBuffer[12] == 0x54);
        assert(HandleRFBServerMessage(client)); /* following Apple NOP */
        assert(!HandleRFBServerMessage(client)); /* excessive size */
        assert(padded_display_failure(client) && strstr(padded_display_failure(client), "16 MiB"));
        free(client->frameBuffer);
    }
    terminal_mac_clear_session(client);
    rfbClientCleanup(client);
    puts(selected ? "virtual session selected" : "virtual session rejected");
}
