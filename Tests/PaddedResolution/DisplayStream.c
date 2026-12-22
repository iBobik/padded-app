// Exercise the actual patched decoder over a local socket pair, with no login.
#include <assert.h>
#include <rfb/rfbclient.h>
#include <sys/socket.h>
#include <unistd.h>

extern int padded_display_pending(rfbClient *);
extern unsigned padded_received_pixels(rfbClient *);
extern uint32_t padded_selected_display(rfbClient *);
extern int padded_display_matches(rfbClient *, uint32_t, uint32_t);
extern void terminal_mac_clear_session(rfbClient *);
static unsigned frames;
static void updated(rfbClient *client, int x, int y, int w, int h) {
    assert(!padded_display_pending(client) && x == 0 && y == 0 && w == 2940 && h == 1912);
    frames++;
}

static void put16(unsigned char *p, unsigned value) {
    p[0] = value >> 8;
    p[1] = value;
}

static void info(rfbClient *client, int server, unsigned width, int selected) {
    unsigned char packet[18 + 20 + 3*56] = {0,0,0,1};
    put16(packet+8, width);
    put16(packet+10, 1912);
    put16(packet+14, 1105);
    put16(packet+16, sizeof(packet)-18);
    unsigned char *body = packet+18;
    put16(body, 1);
    put16(body+2, width/2);
    put16(body+4, 956);
    put16(body+6, width);
    put16(body+8, 1912);
    if (selected) body[13] = 42;
    else memset(body+10, 255, 4);
    put16(body+18, 3);
    for (unsigned i = 0; i < 3; i++) {
        unsigned char *entry = body+20+56*i;
        entry[19] = 41+i;
        // Same pixels, but the selected screen can have a different
        // logical mode than the header's default backing ratio.
        unsigned scale = selected == 2 ? 1 : 2;
        put16(entry+22, i*2940/scale);
        put16(entry+24, 1912/scale);
        put16(entry+26, (i+1)*2940/scale);
        put16(entry+30, i*2940);
        put16(entry+32, 1912);
        put16(entry+34, (i+1)*2940);
        entry[39] = i == 1;
    }
    assert(write(server, packet, sizeof(packet)) == sizeof(packet));
    assert(HandleRFBServerMessage(client));
}

int main(void) {
    for (unsigned width = 5880; width <= 8820; width += 2940) {
        int pair[2];
        assert(socketpair(AF_UNIX, SOCK_STREAM, 0, pair) == 0);
        rfbClient *client = rfbGetClient(8,3,4);
        assert(client);
        client->sock = pair[0];
        client->isUpdateRectManagedByLib = TRUE;
        client->GotFrameBufferUpdate = updated;
        // Legacy DisplayInfo can announce the aggregate before DisplayInfo2.
        unsigned char legacy[16+8+3*28] = {0,0,0,1};
        put16(legacy+14,1101);
        put16(legacy+16,width);
        put16(legacy+18,1912);
        put16(legacy+20,3);
        assert(write(pair[1],legacy,sizeof legacy) == sizeof legacy);
        assert(HandleRFBServerMessage(client) && padded_display_pending(client));
        unsigned char discard[32];
        while (recv(pair[1],discard,sizeof discard,MSG_DONTWAIT) > 0) {}
        if (width == 5880) {
            // Legacy-only servers may replace a multi-head announcement
            // with a single display without ever sending DisplayInfo2.
            put16(legacy+16,2940);
            put16(legacy+20,1);
            assert(write(pair[1],legacy,52) == 52);
            assert(HandleRFBServerMessage(client));
            assert(!padded_display_pending(client));
            while (recv(pair[1],discard,sizeof discard,MSG_DONTWAIT) > 0) {}
            // Legacy size, early pixels, then the first logical dimensions:
            // the new metadata does not imply a change of scale.
            unsigned char pixel[20] = {0,0,0,1,0,0,0,0,0,1,0,1};
            assert(write(pair[1],pixel,sizeof pixel) == sizeof pixel);
            assert(HandleRFBServerMessage(client) && padded_received_pixels(client) == 1);
            unsigned char single[3+20+56] = {81,0,76,0,1};
            put16(single+5,1470);
            put16(single+7,956);
            put16(single+9,2940);
            put16(single+11,1912);
            put16(single+21,1);
            assert(write(pair[1],single,sizeof single) == sizeof single);
            assert(HandleRFBServerMessage(client));
            assert(padded_received_pixels(client) == 1);
            while (recv(pair[1],discard,sizeof discard,MSG_DONTWAIT) > 0) {}
        }
        info(client, pair[1], width, 0);
        assert(padded_display_pending(client) && client->width == (int)width);
        unsigned char request[8];
        assert(recv(pair[1],request,8,MSG_DONTWAIT) == 8);
        assert(!memcmp(request, (unsigned char[]){13,0,0,0,0,0,0,42},8));
        // A late tile belonging to the aggregate must not publish a frame.
        unsigned char tile[20] = {0,0,0,1,0,0,0,0,0,1,0,1};
        assert(write(pair[1],tile,sizeof(tile)) == sizeof(tile));
        assert(HandleRFBServerMessage(client) && frames == 0);
        info(client, pair[1], 2940, 1);
        assert(!padded_display_pending(client) && padded_selected_display(client) == 42);
        assert(client->width == 2940 && client->height == 1912);
        const uint32_t retina = (1470U << 16) | 956, pixels = (2940U << 16) | 1912;
        assert(padded_display_matches(client, retina, pixels));
        assert(write(pair[1],tile,sizeof tile) == sizeof tile);
        assert(HandleRFBServerMessage(client) && padded_received_pixels(client) == 1);
        info(client, pair[1], 2940, 2);
        assert(padded_received_pixels(client) == 0);
        assert(!padded_display_matches(client, retina, pixels));
        assert(padded_display_matches(client, pixels, pixels));
        info(client, pair[1], 2940, 1);
        assert(padded_display_matches(client, retina, pixels));
        // RRE: one solid rectangle, zero subrectangles.
        unsigned char full[24] = {0,0,0,1,0,0,0,0,11,124,7,120,0,0,0,2};
        assert(write(pair[1],full,sizeof(full)) == sizeof(full));
        assert(HandleRFBServerMessage(client) && frames == 1);
        frames = 0;
        terminal_mac_clear_session(client);
        free(client->frameBuffer);
        rfbClientCleanup(client);
        close(pair[1]);
    }
    puts("PASS: decoder selected display 42 from 5880 and 8820, published only 2940x1912");
}
