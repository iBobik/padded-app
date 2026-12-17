#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <rfb/rfbclient.h>

int padded_rfb_read_host_key(rfbClient *, uint8_t *);
int padded_rfb_authenticate_session(rfbClient *, const uint8_t *, const char *, const char *, int);
int padded_rfb_authenticated(rfbClient *);
const char *padded_rfb_auth_error(void);
int terminal_mac_virtual_session(rfbClient *);

int main(int argc, char **argv)
{
    assert(argc == 3);
    rfbClient *client = rfbGetClient(8, 3, 4);
    assert(client);
    client->sock = atoi(argv[1]);
    client->readTimeout = 2;
    uint8_t der[294];
    if (!padded_rfb_read_host_key(client, der)) {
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
        assert(HandleRFBServerMessage(client)); /* drag with multiple chunks */
        assert(HandleRFBServerMessage(client)); /* opaque Apple clipboard offer */
        assert(HandleRFBServerMessage(client)); /* empty drag */
        assert(HandleRFBServerMessage(client)); /* following Apple NOP */
        assert(!HandleRFBServerMessage(client)); /* excessive size */
    }
    rfbClientCleanup(client);
    puts(selected ? "virtual session selected" : "virtual session rejected");
}
