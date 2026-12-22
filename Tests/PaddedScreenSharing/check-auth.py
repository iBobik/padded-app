#!/usr/bin/env python3
"""Exercise the compiled type-33 client over a Unix socket pair; no macOS service needed.

Usage: python3 check-auth.py /path/to/compiled/AuthClient /path/to/openssl
"""
import hashlib
import pathlib
import socket
import struct
import subprocess
import sys
import tempfile
import zlib


VERSION = b"RFB 003.889\n"
GROUP = bytes.fromhex("""
    FFFFFFFF FFFFFFFF C90FDAA2 2168C234 C4C6628B 80DC1CD1 29024E08 8A67CC74
    020BBEA6 3B139B22 514A0879 8E3404DD EF9519B3 CD3A431B 302B0A6D F25F1437
    4FE1356D 6D51C245 E485B576 625E7EC6 F44C42E9 A637ED6B 0BFF5CB6 F406B7ED
    EE386BFB 5A899FA5 AE9F2411 7C4B1FE6 49286651 ECE45B3D C2007CB8 A163BF05
    98DA4836 1C55D39A 69163FA8 FD24CF5F 83655D23 DCA3AD96 1C62F356 208552BB
    9ED52907 7096966D 670C354E 4ABC9804 F1746C08 CA18217C 32905E46 2E36CE3B
    E39E772C 180E8603 9B2783A2 EC07A28F B5C55DF0 6F4C52C9 DE2BCBF6 95581718
    3995497C EA956AE5 15D22618 98FA0510 15728E5A 8AAAC42D AD33170D 04507A33
    A85521AB DF1CBA64 ECFB8504 58DBEF0A 8AEA7157 5D060C7D B3970F85 A6E1E4C7
    ABF5AE8C DB0933D7 1E8C94E0 4A25619D CEE3D226 1AD2EE6B F12FFA06 D98A0864
    D8760273 3EC86A64 521F2B18 177B200C BBE11757 7A615D6C 770988C0 BAD946E2
    08E24FA0 74E5AB31 43DB5BFC E0FD108E 4B82D120 A9210801 1A723C12 A787E6D7
    88719A10 BDBA5B26 99C32718 6AF4E23C 1A946834 B6150BDA 2583E9CA 2AD44CE8
    DBBBC2DB 04DE8EF9 2E8EFC14 1FBECAA6 287C5947 4E6BC05D 99B2964F A090C3A2
    233BA186 515BE7ED 1F612970 CEE2D7AF B81BDD76 2170481C D0069127 D5B05AA9
    93B4EA98 8D8FDDC1 86FFB7DC 90A6C08F 4DF435C9 34063199 FFFFFFFF FFFFFFFF
""")


def sha512(*parts):
    return hashlib.sha512(b"".join(parts)).digest()


def receive(peer, length):
    received = bytearray()
    while len(received) < length:
        chunk = peer.recv(length - len(received))
        assert chunk, "client disconnected before the expected message"
        received.extend(chunk)
    return bytes(received)


def send_blob(peer, body):
    peer.sendall(struct.pack("!I", len(body)) + body)


def select_session(peer, case, openssl, session):
    assert receive(peer, 1) == b"\xc1"
    if case == "no-session-offer":
        peer.sendall(bytes(24))
        assert peer.recv(1) == b""
        return "virtual session rejected"

    pixel_format = struct.pack("!BBBBHHHBBB3x", 32, 24, 0, 1, 255, 255, 255, 16, 8, 0)
    desktop = b"\0\0" + struct.pack("!I", 4) + bytes(16) + b"fixture-agent\0"
    peer.sendall(struct.pack("!HH", 2, 2) + pixel_format + struct.pack("!I", len(desktop)) + desktop)
    name = b"fixture-console\0".ljust(64, b"\0")
    offer = struct.pack("!HII", 1, 5, 0) + name + bytes(8)
    peer.sendall(struct.pack("!H", len(offer)) + offer)
    if case == "existing":
        assert receive(peer, 74) == struct.pack("!HHIBB", 72, 1, 0, 2, 0) + name
    else:
        command = receive(peer, 202)
        assert command[:74] == struct.pack("!HHIBB", 200, 2, 0, 2, 0) + b"Padded".ljust(64, b"\0")
        key = hashlib.sha256(session).digest()[:16]
        fields = subprocess.check_output(
            [openssl, "enc", "-d", "-aes-128-ecb", "-K", key.hex(), "-nopad", "-nosalt"],
            input=command[74:])
        assert len(fields) == 128 and fields[:64].split(b"\0")[0] == b"fixture"
        assert fields[64:].split(b"\0")[0] == b"synthetic-password"
    status = 1 if case == "virtual-denied" else 0
    peer.sendall(struct.pack("!HHI", 80, 1, status) + bytes(74))
    if status:
        assert peer.recv(1) == b"", "Client sent session setup after denial"
        return "virtual session rejected"

    assert receive(peer, 66)[0] == 33  # ViewerInfo
    assert receive(peer, 4) == bytes([10, 0, 0, 1])
    assert receive(peer, 8) == bytes([13, 1, 0, 0, 0, 0, 0, 0])
    assert receive(peer, 8) == bytes([21, 0, 0, 0, 0, 0, 0, 0])
    rect = struct.pack("!BBHHHHH", 0, 0, 1, 0, 0, 2, 2)
    stream = zlib.compressobj()
    tile = stream.compress(b"\x01\x54\x54\x54") + stream.flush(zlib.Z_SYNC_FLUSH)
    peer.sendall(struct.pack("!BII", 32, 123, 8201) + b"\xfe" * 8201
                 + struct.pack("!BBHIII", 31, 1, 0, 123, 0xffffffff, 7) + b"ignored"
                 + struct.pack("!BII", 32, 123, 0)
                 + rect + struct.pack("!I", 0) + b"\x37" * 16
                 + rect + struct.pack("!II", 16, len(tile)) + tile + b"\x07"
                 + struct.pack("!BII", 32, 124, 0xffffffff))
    for _ in range(2):
        assert receive(peer, 10) == struct.pack("!BBHHHH", 3, 1, 0, 0, 2, 2)
    return "virtual session selected"


def authenticate(peer, openssl, key, public_key, case):
    assert receive(peer, 15) == b"\x21\x00\x00\x00\x0a\x01\x00RSA1" + bytes(4)
    send_blob(peer, struct.pack("!HI", 1, len(public_key)) + public_key + b"\0")
    username = receive(peer, 654)
    assert struct.unpack_from("!I", username)[0] == 650
    result = subprocess.run(
        [openssl, "pkeyutl", "-decrypt", "-inkey", str(key),
         "-pkeyopt", "rsa_padding_mode:pkcs1"],
        input=username[14:270], stdout=subprocess.PIPE, check=True,
    )
    assert result.stdout == b"\0\0\0\x0e\0\0\0\x07fixture\0\0\0"

    salt = b"\x13" * 32
    rounds = 10000
    options = b"\x31" * 80
    modulus, generator = int.from_bytes(GROUP, "big"), 5
    padded_generator = generator.to_bytes(512, "big")
    private_b = 987654321
    derived = hashlib.pbkdf2_hmac("sha512", b"synthetic-password", salt, rounds, 128)
    exponent = int.from_bytes(sha512(salt, sha512(b":", derived)), "big")
    verifier = pow(generator, exponent, modulus)
    multiplier = int.from_bytes(sha512(GROUP, padded_generator), "big")
    public_b = ((multiplier * verifier + pow(generator, private_b, modulus)) % modulus).to_bytes(512, "big")
    challenge = (
        struct.pack("!IHHHBH", 2, 1159, 0, 1155, 0, len(GROUP)) + GROUP
        + b"\x00\x01\x05\x20" + salt + struct.pack("!H", len(public_b)) + public_b
        + struct.pack("!QH", rounds, len(options)) + options
    )
    send_blob(peer, challenge)

    proof = receive(peer, 1080)
    assert proof[:20] == struct.pack("!IH4sHHHHH", 1076, 256, b"RSA1", 2, 682, 0, 678, 512)
    public_a = proof[20:532]
    assert proof[532] == 64 and proof[597:680] == struct.pack("!H", 80) + options + b"\x10"
    scrambling = int.from_bytes(sha512(public_a, public_b), "big")
    shared = pow(int.from_bytes(public_a, "big") * pow(verifier, scrambling, modulus), private_b, modulus)
    session = sha512(shared.to_bytes(512, "big"))
    xor_ng = bytes(a ^ b for a, b in zip(sha512(GROUP), sha512(padded_generator)))
    m1 = sha512(xor_ng, sha512(b""), salt, public_a, public_b, session)
    assert proof[533:597] == m1

    if case == "missing-server-proof":
        peer.shutdown(socket.SHUT_WR)
        assert peer.recv(1) == b""
        return "Pokud se heslo změnilo"

    m2 = sha512(public_a, m1, session)
    if case == "wrong-m2":
        m2 = bytes([m2[0] ^ 1]) + m2[1:]
    final = struct.pack("!IHHHB", 2, 92, 0, 88, 64) + m2 + b"\x10" + bytes(22)
    peer.sendall(struct.pack("!I", len(final)) + final + bytes(4))
    if case == "wrong-m2":
        assert peer.recv(1) == b"", "ClientInit sent despite invalid M2"
        return "Ověření identity serveru"
    return select_session(peer, case, openssl, session)


def exercise(client, openssl, key, public_key, case):
    peer, child = socket.socketpair()
    with peer, child, subprocess.Popen(
        [client, str(child.fileno()), "0" if case == "existing" else "1"],
        pass_fds=(child.fileno(),), stdout=subprocess.PIPE, text=True,
    ) as process:
        child.close()
        # The production greeting deadline is 15 s. Keep the fixture open
        # until the client, not the test harness, terminates a silent peer.
        peer.settimeout(20 if case == "silent-server" else 8)
        try:
            if case in ("no-banner", "silent-server"):
                if case == "no-banner":
                    peer.shutdown(socket.SHUT_WR)
                assert peer.recv(1) == b""
                expected = "ukončilo spojení" if case == "no-banner" else "neodpovědělo"
            else:
                peer.sendall(VERSION)
                assert receive(peer, 12) == VERSION
            if case == "type-30-only":
                peer.sendall(b"\x01\x1e")
                assert peer.recv(1) == b"", "Client selected a legacy type"
                expected = "nenabídlo požadované přihlášení"
            elif case not in ("no-banner", "silent-server"):
                peer.sendall(b"\x02\x1e\x21")
                expected = authenticate(peer, openssl, key, public_key, case)
        finally:
            peer.close()
        output, _ = process.communicate(timeout=8)
        assert process.returncode == 0 and expected in output.strip(), output
        assert ("retryable greeting timeout" in output) == (case == "silent-server"), case


def main():
    client, openssl = sys.argv[1:]
    with tempfile.TemporaryDirectory() as work:
        key = pathlib.Path(work) / "fixture.pem"
        subprocess.run(
            [openssl, "genpkey", "-algorithm", "RSA", "-pkeyopt", "rsa_keygen_bits:2048",
             "-out", str(key)],
            stderr=subprocess.DEVNULL, check=True,
        )
        public_key = subprocess.check_output([openssl, "pkey", "-in", str(key), "-pubout", "-outform", "DER"])
        for case in ("existing", "valid", "virtual-denied", "no-session-offer", "wrong-m2", "type-30-only",
                     "no-banner", "silent-server", "missing-server-proof"):
            exercise(client, openssl, key, public_key, case)
    print("PASS: type 33, sealed version-2 virtual session selection and denial, wrong M2, and no type-30 fallback")
    print("PASS: Apple drag events, RAW and ZRLE frames after drop, incremental requests and oversized payload rejection")
    print("PASS: only a silent greeting is retryable, not EOF or a failed login")


if __name__ == "__main__":
    main()
