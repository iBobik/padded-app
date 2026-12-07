/* Included by the pinned LibVNCClient after its Apple session helpers.
 * Apple RSA/SRP (RFB security type 33), Standard virtual-session path.
 * Wire reference: iShareScreen apple_vnc_rfc.md §4.2.4 and RFC 5054 App. A.
 * Use the native 3.889 version to retain Apple's virtual-session negotiation.
 */
#include <errno.h>
#include <poll.h>
#include <openssl/bn.h>
#include <openssl/crypto.h>
#include <openssl/evp.h>
#include <openssl/rand.h>
#include <openssl/rsa.h>
#include <openssl/x509.h>

enum {
    PADDED_RSA_SRP = 33,
    PADDED_KEY_SIZE = 294,
    PADDED_GROUP_SIZE = 512,
    PADDED_HASH_SIZE = 64
};

static int padded_wait(int socket, short events, uint64_t deadline)
{
    for (;;) {
        uint64_t now = tm_monotonic_microseconds();
        if (!now || now >= deadline) return 0;
        struct pollfd fd = { .fd = socket, .events = events };
        int ready = poll(&fd, 1, (int)((deadline - now + 999) / 1000));
        if (ready < 0 && errno == EINTR) continue;
        return ready > 0 && (fd.revents & events);
    }
}

static int padded_read(int socket, void *buffer, size_t length, uint64_t deadline)
{
    uint8_t *next = buffer;
    while (length && padded_wait(socket, POLLIN, deadline)) {
        ssize_t count = recv(socket, next, length, MSG_DONTWAIT);
        if (count < 0 && (errno == EINTR || errno == EAGAIN)) continue;
        if (count <= 0) return 0;
        next += count;
        length -= (size_t)count;
    }
    return length == 0;
}

static int padded_write(int socket, const void *buffer, size_t length, uint64_t deadline)
{
    // Apple's auth framing expects each full request in one write.
    // A partial write is fatal; don't send its remainder as another packet.
    return padded_wait(socket, POLLOUT, deadline) &&
           send(socket, buffer, length, MSG_DONTWAIT) == (ssize_t)length;
}

static int padded_read_blob(int socket, uint8_t *bytes, uint32_t length, uint64_t deadline)
{
    uint8_t header[4];
    return padded_read(socket, header, sizeof(header), deadline) &&
           tm_u32(header) == length && padded_read(socket, bytes, length, deadline);
}

static EVP_PKEY *padded_decode_key(const uint8_t der[PADDED_KEY_SIZE])
{
    const uint8_t *end = der;
    EVP_PKEY *key = d2i_PUBKEY(NULL, &end, PADDED_KEY_SIZE);
    uint8_t canonical[PADDED_KEY_SIZE], *out = canonical;
    BIGNUM *exponent = NULL;
    if (key && end == der + PADDED_KEY_SIZE && EVP_PKEY_is_a(key, "RSA") &&
        EVP_PKEY_get_bits(key) == 2048 &&
        EVP_PKEY_get_bn_param(key, "e", &exponent) && BN_is_word(exponent, 65537) &&
        i2d_PUBKEY(key, NULL) == PADDED_KEY_SIZE &&
        i2d_PUBKEY(key, &out) == PADDED_KEY_SIZE &&
        memcmp(canonical, der, PADDED_KEY_SIZE) == 0) {
        BN_free(exponent);
        return key;
    }
    BN_free(exponent);
    EVP_PKEY_free(key);
    return NULL;
}

int padded_rfb_read_host_key(rfbClient *client, uint8_t der[PADDED_KEY_SIZE])
{
    const char version[] = "RFB 003.889\n";
    const uint8_t request[15] = {PADDED_RSA_SRP, 0, 0, 0, 10, 1, 0, 'R', 'S', 'A', '1'};
    char banner[12];
    uint8_t count, offered[255], reply[301];
    int socket = client->sock;
    uint64_t deadline = tm_monotonic_microseconds() + 5000000;
    if (!padded_read(socket, banner, sizeof(banner), deadline) ||
        memcmp(banner, version, sizeof(banner)) != 0 ||
        !padded_write(socket, version, sizeof(banner), deadline) ||
        !padded_read(socket, &count, 1, deadline) || !count ||
        !padded_read(socket, offered, count, deadline) ||
        !memchr(offered, PADDED_RSA_SRP, count) ||
        !padded_write(socket, request, sizeof(request), deadline) ||
        !padded_read_blob(socket, reply, sizeof(reply), deadline) ||
        tm_u16(reply) != 1 || tm_u32(reply + 2) != PADDED_KEY_SIZE || reply[300] != 0)
        return 0;

    EVP_PKEY *key = padded_decode_key(reply + 6);
    if (!key) return 0;
    EVP_PKEY_free(key);
    memcpy(der, reply + 6, PADDED_KEY_SIZE);
    return 1;
}

static int padded_send_username(int socket, const uint8_t *der, const char *username, uint64_t deadline)
{
    size_t length = strlen(username);
    if (!length || length > 234) return 0;  // 245-byte RSA plaintext minus the 11-byte envelope.
    uint8_t plaintext[245] = {0};
    plaintext[3] = 7 + length;
    plaintext[7] = length;
    memcpy(plaintext + 8, username, length);

    uint8_t packet[654] = {0, 0, 2, 138, 1, 0, 'R', 'S', 'A', '1', 0, 2, 1, 0};
    size_t ciphertext_length = 256;
    EVP_PKEY *key = padded_decode_key(der);
    EVP_PKEY_CTX *ctx = key ? EVP_PKEY_CTX_new(key, NULL) : NULL;
    int ok = ctx && EVP_PKEY_encrypt_init(ctx) > 0 &&
             EVP_PKEY_CTX_set_rsa_padding(ctx, RSA_PKCS1_PADDING) > 0 &&
             EVP_PKEY_encrypt(ctx, packet + 14, &ciphertext_length, plaintext, length + 11) > 0 &&
             ciphertext_length == 256 && padded_write(socket, packet, sizeof(packet), deadline);
    EVP_PKEY_CTX_free(ctx);
    EVP_PKEY_free(key);
    OPENSSL_cleanse(plaintext, sizeof(plaintext));
    return ok;
}

struct padded_bytes { const void *data; size_t length; };

static int padded_sha512(EVP_MD_CTX *ctx, uint8_t *out, const struct padded_bytes *parts, size_t count)
{
    if (!EVP_DigestInit_ex(ctx, EVP_sha512(), NULL)) return 0;
    for (size_t i = 0; i < count; ++i) {
        if (!EVP_DigestUpdate(ctx, parts[i].data, parts[i].length)) return 0;
    }
    return EVP_DigestFinal_ex(ctx, out, NULL);
}

#define PADDED_PARTS(...) ((const struct padded_bytes[]){__VA_ARGS__})
#define PADDED_HASH(ctx, out, ...) \
    padded_sha512(ctx, out, PADDED_PARTS(__VA_ARGS__), sizeof(PADDED_PARTS(__VA_ARGS__)) / sizeof(struct padded_bytes))

/* The validated type-33 profile uses fixed lengths and the RFC 5054 4096-bit
 * group. Never run the password KDF with unbounded server-selected parameters.
 */
static int padded_srp_proofs(const uint8_t challenge[1165], const char *password,
                             uint8_t public_a[512], uint8_t m1[64], uint8_t m2[64],
                             uint8_t wrap_key[32])
{
    // Outer challenge envelope followed by the SRP flag and modulus length.
    const uint8_t header[] = {0, 0, 0, 2, 4, 135, 0, 0, 4, 131, 0, 2, 0};
    const uint8_t group_digest[] = {
        0x4e, 0xe9, 0x51, 0x87, 0x68, 0x2b, 0xcb, 0x23, 0x0a, 0xd2, 0x6a, 0x95, 0x20, 0x5f, 0x69, 0x20,
        0xe8, 0x47, 0x08, 0xf6, 0x25, 0x1b, 0x38, 0x94, 0x32, 0x9b, 0x09, 0xec, 0x23, 0x91, 0x9e, 0x33
    };
    const uint8_t *modulus = challenge + 13, *salt = challenge + 529, *public_b = challenge + 563;
    uint8_t digest[64];
    uint32_t rounds = tm_u32(challenge + 1079);
    if (memcmp(challenge, header, sizeof(header)) != 0 ||
        tm_u16(challenge + 525) != 1 || challenge[527] != 5 || challenge[528] != 32 ||
        tm_u16(challenge + 561) != 512 || tm_u32(challenge + 1075) != 0 ||
        rounds < 10000 || rounds > 250000 || tm_u16(challenge + 1083) != 80 ||
        !EVP_Digest(modulus, PADDED_GROUP_SIZE, digest, NULL, EVP_sha256(), NULL) ||
        memcmp(digest, group_digest, sizeof(group_digest)) != 0)
        return 0;

    int ok = 0;
    uint8_t gp[512] = { [511] = 5 }, derived[128], shared[512], session[64], xor_ng[64], empty[64];
    BN_CTX *bn = BN_CTX_secure_new();
    EVP_MD_CTX *hash = EVP_MD_CTX_new();
    if (!bn || !hash) goto done;
    BN_CTX_start(bn);
    BIGNUM *n = BN_CTX_get(bn), *g = BN_CTX_get(bn), *b = BN_CTX_get(bn);
    BIGNUM *a = BN_CTX_get(bn), *x = BN_CTX_get(bn), *k = BN_CTX_get(bn), *u = BN_CTX_get(bn);
    BIGNUM *value = BN_CTX_get(bn), *base = BN_CTX_get(bn), *exponent = BN_CTX_get(bn);
    if (!exponent || !BN_bin2bn(modulus, 512, n) || !BN_set_word(g, 5) ||
        !BN_bin2bn(public_b, 512, b) || BN_is_zero(b) || BN_cmp(b, n) >= 0 ||
        !BN_priv_rand(a, 512, BN_RAND_TOP_ONE, BN_RAND_BOTTOM_ODD) ||
        !BN_mod_exp_mont_consttime(value, g, a, n, bn, NULL) ||
        BN_bn2binpad(value, public_a, 512) != 512 ||
        !PKCS5_PBKDF2_HMAC(password, (int)strlen(password), salt, 32, (int)rounds, EVP_sha512(), 128, derived) ||
        !PADDED_HASH(hash, digest, {":", 1}, {derived, 128}) ||
        !PADDED_HASH(hash, digest, {salt, 32}, {digest, 64}) || !BN_bin2bn(digest, 64, x) ||
        !PADDED_HASH(hash, digest, {modulus, 512}, {gp, 512}) || !BN_bin2bn(digest, 64, k) ||
        !PADDED_HASH(hash, digest, {public_a, 512}, {public_b, 512}) ||
        !BN_bin2bn(digest, 64, u) || BN_is_zero(u))
        goto finish_bn;

    if (!BN_mod_exp_mont_consttime(value, g, x, n, bn, NULL) ||
        !BN_mod_mul(value, k, value, n, bn) ||
        !BN_mod_sub(base, b, value, n, bn) || BN_is_zero(base) ||
        !BN_mul(exponent, u, x, bn) || !BN_add(exponent, exponent, a) ||
        !BN_mod_exp_mont_consttime(value, base, exponent, n, bn, NULL) ||
        BN_bn2binpad(value, shared, 512) != 512 ||
        !PADDED_HASH(hash, session, {shared, 512}) ||
        !PADDED_HASH(hash, xor_ng, {modulus, 512}) ||
        !PADDED_HASH(hash, digest, {gp, 512}) ||
        !PADDED_HASH(hash, empty, {"", 0}))
        goto finish_bn;

    for (size_t i = 0; i < sizeof(xor_ng); ++i) xor_ng[i] ^= digest[i];
    ok = PADDED_HASH(hash, m1, {xor_ng, 64}, {empty, 64}, {salt, 32},
                     {public_a, 512}, {public_b, 512}, {session, 64}) &&
         PADDED_HASH(hash, m2, {public_a, 512}, {m1, 64}, {session, 64}) &&
         EVP_Digest(session, sizeof(session), wrap_key, NULL, EVP_sha256(), NULL);

finish_bn:
    BN_CTX_end(bn);
done:
    BN_CTX_free(bn);
    EVP_MD_CTX_free(hash);
    OPENSSL_cleanse(derived, sizeof(derived));
    OPENSSL_cleanse(shared, sizeof(shared));
    OPENSSL_cleanse(session, sizeof(session));
    OPENSSL_cleanse(digest, sizeof(digest));
    return ok;
}

#undef PADDED_HASH
#undef PADDED_PARTS

int padded_rfb_authenticate(rfbClient *client, const uint8_t *der, const char *username, const char *password)
{
    if (!*password || strlen(password) > 63) return 0;
    int socket = client->sock;
    uint64_t deadline = tm_monotonic_microseconds() + 5000000;
    uint8_t challenge[1165], m2[64], wrap_key[32], final[98], result[4];
    // RSA1 envelope and lengths, followed by A, M1, echoed options and nonce.
    uint8_t proof[1080] = {
        0, 0, 4, 52, 1, 0, 'R', 'S', 'A', '1', 0, 2, 2, 170, 0, 0, 2, 166, 2, 0
    };
    if (!padded_send_username(socket, der, username, deadline) ||
        !padded_read_blob(socket, challenge, sizeof(challenge), deadline))
        return 0;

    proof[532] = 64;
    proof[598] = 80;
    memcpy(proof + 599, challenge + 1085, 80);
    proof[679] = 16;
    const uint8_t final_header[] = {0, 0, 0, 2, 0, 92, 0, 0, 0, 88, 64};
    int ok = padded_srp_proofs(challenge, password, proof + 20, proof + 533, m2, wrap_key) &&
             RAND_bytes(proof + 680, 16) == 1 &&
             padded_write(socket, proof, sizeof(proof), deadline) &&
             padded_read_blob(socket, final, sizeof(final), deadline) &&
             memcmp(final, final_header, sizeof(final_header)) == 0 &&
             CRYPTO_memcmp(m2, final + 11, sizeof(m2)) == 0 &&
             final[75] == 16 && memcmp(final + 92, "\0\0\0\0\0\0", 6) == 0 &&
             padded_read(socket, result, sizeof(result), deadline) && tm_u32(result) == 0 &&
             // The existing Apple encrypted-input messages use the first 16 bytes.
             tm_store_auth_key(client, wrap_key);
    if (ok) client->authScheme = PADDED_RSA_SRP;
    OPENSSL_cleanse(wrap_key, sizeof(wrap_key));
    OPENSSL_cleanse(m2, sizeof(m2));
    OPENSSL_cleanse(proof, sizeof(proof));
    OPENSSL_cleanse(final, sizeof(final));
    return ok;
}

int padded_rfb_authenticated(rfbClient *client)
{
    return client->authScheme == PADDED_RSA_SRP &&
           rfbClientGetClientData(client, &terminalMacKeyTag) != NULL;
}
