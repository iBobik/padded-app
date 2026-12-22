// DisplayInfo2 and SetDisplay wire layout: noVNC-ARD d699293, ard/display-info.js.
// The list describes every display even when the stream is already narrowed.
// Keep the request and its acknowledgement local to this RFB connection.
#include "DisplayLimits.h"

static char padded_pending_tag, padded_selected_tag, padded_logical_tag;

uint32_t padded_display_points(rfbClient *client)
{
    return (uint32_t)(uintptr_t)rfbClientGetClientData(client, &padded_logical_tag);
}

int padded_display_pending(rfbClient *client)
{
    return rfbClientGetClientData(client, &padded_pending_tag) != NULL;
}

uint32_t padded_selected_display(rfbClient *client)
{
    return (uint32_t)(uintptr_t)rfbClientGetClientData(client, &padded_selected_tag);
}

// Legacy DisplayInfo has no usable primary ID. Never guess one; wait for
// DisplayInfo2 or a subsequent single-display announcement.
static int padded_legacy_display(rfbClient *client, unsigned count, int resized)
{
    int pending = padded_display_pending(client);
    uint32_t selected = padded_selected_display(client);
    if (count == 1 && (pending || selected)) {
        rfbClientSetClientData(client, &padded_pending_tag, NULL);
        rfbClientSetClientData(client, &padded_selected_tag, NULL);
        resized = 1;
    } else if (count > 1 && !pending && (!selected || resized)) {
        rfbClientSetClientData(client, &padded_pending_tag, (void *)(uintptr_t)UINT32_MAX);
        rfbClientSetClientData(client, &padded_selected_tag, NULL);
    }
    if (resized) rfbClientSetClientData(client, &padded_logical_tag, NULL);
    return resized;
}

// Returns -1 on failure, 1 when even a same-size buffer must be invalidated.
static int padded_select_main(rfbClient *client, const unsigned char *payload, size_t length,
                              unsigned width, unsigned height)
{
    if (length < 20) return -1;
    unsigned count = tm_u16(payload + 18);
    if (count > 64 || length < 20 + count * 56) return -1;
    uint32_t oldLogical = padded_display_points(client);
    unsigned pw = tm_u16(payload + 2), ph = tm_u16(payload + 4);
    uint32_t logical = pw && ph && pw <= width && ph <= height &&
                       tm_u16(payload + 6) == width && tm_u16(payload + 8) == height
                       ? (pw << 16) | ph : 0;
    rfbClientSetClientData(client, &padded_logical_tag, (void *)(uintptr_t)logical);
    uint32_t previous = padded_selected_display(client);
    uintptr_t pending = (uintptr_t)rfbClientGetClientData(client, &padded_pending_tag);
    // DisplayInfo can precede both the first tiles and DisplayInfo2. Learning
    // the backing ratio for the first time is not a transition between modes.
    if (!count) return oldLogical && logical && oldLogical != logical;
    if (count == 1) {
        rfbClientSetClientData(client, &padded_pending_tag, NULL);
        rfbClientSetClientData(client, &padded_selected_tag, NULL);
        return pending || previous || (oldLogical && logical && oldLogical != logical);
    }

    const unsigned char *main = NULL;
    unsigned i;
    for (i = 0; i < count; ++i) {
        const unsigned char *entry = payload + 20 + 56 * i;
        if (tm_u32(entry + 36) & 1) {
            if (main) return -1;
            main = entry;
        }
    }
    if (!main) return -1;
    uint32_t id = tm_u32(main + 16);
    if (!id || id == UINT32_MAX) return -1;
    for (i = 0; i < count; ++i) {
        const unsigned char *entry = payload + 20 + 56 * i;
        if (entry != main && tm_u32(entry + 16) == id) return -1;
    }
    int w = (int16_t)tm_u16(main + 34) - (int16_t)tm_u16(main + 30);
    int h = (int16_t)tm_u16(main + 32) - (int16_t)tm_u16(main + 28);
    if (tm_u32(payload + 10) == id && w == (int)width && h == (int)height) {
        // The selected stream's pixel size alone cannot distinguish a
        // 2940-point desktop from a 1470-point Retina desktop.
        int pointsW = (int16_t)tm_u16(main + 26) - (int16_t)tm_u16(main + 22);
        int pointsH = (int16_t)tm_u16(main + 24) - (int16_t)tm_u16(main + 20);
        if (pointsW > 0 && pointsH > 0 && pointsW <= w && pointsH <= h) {
            logical = ((uint32_t)pointsW << 16) | (uint32_t)pointsH;
            rfbClientSetClientData(client, &padded_logical_tag, (void *)(uintptr_t)logical);
        }
        rfbClientSetClientData(client, &padded_pending_tag, NULL);
        rfbClientSetClientData(client, &padded_selected_tag, (void *)(uintptr_t)id);
        return pending || previous != id || (oldLogical && logical && oldLogical != logical);
    }
    if (pending == id) return 0;
    unsigned char request[8] = {13, 0, 0, 0, id >> 24, id >> 16, id >> 8, id};
    if (!WriteToRFBServer(client, (char *)request, sizeof(request))) return -1;
    rfbClientSetClientData(client, &padded_pending_tag, (void *)(uintptr_t)id);
    rfbClientSetClientData(client, &padded_selected_tag, NULL);
    return 1;
}
