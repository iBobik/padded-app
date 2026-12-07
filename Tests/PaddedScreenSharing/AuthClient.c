#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <rfb/rfbclient.h>

int padded_rfb_read_host_key(rfbClient *, uint8_t *);
int padded_rfb_authenticate(rfbClient *, const uint8_t *, const char *, const char *);
int padded_rfb_authenticated(rfbClient *);

int main(int argc, char **argv)
{
    assert(argc == 2);
    rfbClient *client = rfbGetClient(8, 3, 4);
    assert(client);
    client->sock = atoi(argv[1]);
    client->readTimeout = 2;
    uint8_t der[294];
    if (!padded_rfb_read_host_key(client, der)) {
        rfbClientCleanup(client);
        puts("key rejected");
        return 0;
    }
    if (!padded_rfb_authenticate(client, der, "fixture", "synthetic-password")) {
        assert(!padded_rfb_authenticated(client));
        rfbClientCleanup(client);
        puts("proof rejected");
        return 0;
    }
    assert(padded_rfb_authenticated(client));
    // The fixture only reaches ClientInit and deliberately grants no virtual session.
    assert(!rfbInitClient(client, NULL, NULL));
    puts("proof accepted");
}
