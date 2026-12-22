#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

typedef struct {
    void *keys[3], *values[3];
    unsigned writes;
    unsigned char message[8];
} rfbClient;
static void *rfbClientGetClientData(rfbClient *c, void *key) {
    for (int i = 0; i < 3; i++) if (c->keys[i] == key) return c->values[i];
    return NULL;
}
static void rfbClientSetClientData(rfbClient *c, void *key, void *value) {
    int i = 0;
    while (i < 3 && c->keys[i] && c->keys[i] != key) i++;
    assert(i < 3);
    c->keys[i] = key;
    c->values[i] = value;
}
static int WriteToRFBServer(rfbClient *c, char *bytes, size_t length) {
    assert(length == sizeof(c->message));
    memcpy(c->message, bytes, length);
    c->writes++;
    return 1;
}
static uint16_t tm_u16(const unsigned char *p) { return p[0] * 256 + p[1]; }
static uint32_t tm_u32(const unsigned char *p) { return ((uint32_t)tm_u16(p) << 16) | tm_u16(p+2); }
#include "../../Padded/DisplaySelection.h"

int main(void) {
    rfbClient client = {0};
    assert(padded_legacy_display(&client,3,1) && padded_display_pending(&client));
    assert(padded_legacy_display(&client,1,0) && !padded_display_pending(&client));
    unsigned char list[20 + 3*56] = {0};
    list[19] = 3;
    memset(list+10, 255, 4);
    unsigned char *mainEntry = list + 20 + 56;
    const unsigned char expected[] = {13,0,0,0,0x12,0x34,0x56,0x78};
    memcpy(mainEntry+16, expected+4, 4);
    mainEntry[39] = 1;
    const unsigned char rect[] = {0,0,11,124,7,120,22,248};
    memcpy(mainEntry+28, rect, 8);
    assert(padded_wire_size(8820,1912,1) && !padded_wire_size(8820,1912,0));
    assert(!padded_wire_size(12288,8192,1));
    assert(padded_select_main(&client,list,sizeof list,8820,1912) == 1);
    assert(padded_display_pending(&client) && !padded_selected_display(&client));
    assert(!memcmp(expected,client.message,8));
    assert(padded_select_main(&client,list,sizeof list,5880,1912) == 0);
    memcpy(list+10, expected+4, 4);
    assert(padded_select_main(&client,list,sizeof list,5880,1912) == 0);
    assert(padded_display_pending(&client) && client.writes == 1);
    assert(padded_select_main(&client,list,sizeof list,2940,1912) == 1);
    assert(!padded_display_pending(&client) && padded_selected_display(&client) == 0x12345678);
    assert(padded_select_main(&client,list,sizeof list,2940,1912) == 0);
    list[20+39] = 1;
    assert(padded_select_main(&client,list,sizeof list,2940,1912) < 0);
    assert(padded_select_main(&client,list,sizeof list-1,2940,1912) < 0);
    assert(client.writes == 1);
    puts("PASS: three displays, primary selection, bounded aggregate, duplicate and ambiguous reports");
}
