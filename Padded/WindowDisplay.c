// Compiled in the pinned bridge translation unit (access to its private TMVNC).
// Apple VirtualDisplay (0x1d), one display and one mode. Wire fields:
// noVNC-ARD d699293, ard/hp/virtual-display.js. All numbers are big-endian.
static void display_u32(uint8_t *out, uint32_t value) {
    out[0] = value >> 24; out[1] = value >> 16; out[2] = value >> 8; out[3] = value;
}
static void display_mm(uint8_t *out, int points) {
    float mm = points * (25.4f / 132);
    uint32_t bits;
    memcpy(&bits, &mm, sizeof(bits));
    display_u32(out, bits);
}
static void display_record(uint8_t *record, int width, int height, int pixels_w, int pixels_h) {
    record[1] = 184;
    memcpy(record + 2, "Screen Sharing Virtual Display", sizeof("Screen Sharing Virtual Display"));
    display_mm(record + 130, width);
    display_mm(record + 134, height);
    display_u32(record + 138, 8192);
    display_u32(record + 142, 8192);
    record[153] = 7;
    record[155] = 1;
    display_u32(record + 156, pixels_w);
    display_u32(record + 160, pixels_h);
    display_u32(record + 164, width);
    display_u32(record + 168, height);
    record[172] = 0x40; record[173] = 0x4e; // IEEE-754 binary64: 60 Hz
}
// 1: sent; 0: rejected before writing; -1: failed write, possibly partial.
int padded_resize_display(TMVNC *c, int width, int height, int pixels_w, int pixels_h) {
    if (!c || !c->client || !virtual_session(c->client) || width < 1 || height < 1 ||
        pixels_w < width || pixels_h < height || !padded_wire_size(pixels_w, pixels_h, 0)) return 0;
    __typeof__(&WriteToRFBServer) write_message = dlsym(library, "WriteToRFBServer");
    if (!write_message) return 0;
    uint8_t message[196] = {29, 0, 0, 192, 0, 1, 0, 1};
    display_record(message + 12, width, height, pixels_w, pixels_h);
    return write_message(c->client, (const char *)message, sizeof(message)) ? 1 : -1;
}

#ifdef PADDED_VM_CHECK
int padded_lab_three_displays(TMVNC *c) {
    if (!c || !c->client || !virtual_session(c->client)) return 0;
    __typeof__(&WriteToRFBServer) write_message = dlsym(library, "WriteToRFBServer");
    if (!write_message) return 0;
    uint8_t message[12 + 3 * 184] = {29, 0, 2, 48, 0, 1, 0, 3};
    for (int i = 0; i < 3; i++)
        display_record(message + 12 + i * 184, 1470, 956, 2940, 1912);
    return write_message(c->client, (const char *)message, sizeof(message)) ? 1 : 0;
}
#endif
