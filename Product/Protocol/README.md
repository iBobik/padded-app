# RestrictedRFB — offline, original RFB 3.8 / Raw slice

This dependency-free Swift package implements actual RFB wire bytes, not
ProtocolProof's invented PM model. Original implementation from RFC 6143
§§7.1–7.6 (https://www.rfc-editor.org/rfc/rfc6143), provenance/obligations:
`.project/research/evidence-stack.md` S20 and `evidence-domain.md` D19.
No upstream engine code was translated or incorporated. This is not a selected
live engine, a crypto implementation, a live interoperability result, or
acceptance of any server, account domain, profile, quality or capacity.

## Mandatory consumer precondition

Before **any** `consume`, the caller must already possess current independently
verified authority for the approved authenticated encrypted stream AND its
destination, binding every returned write/frame/input to that same connection
and generation. `init()` and inner security type 1 (None) do **not** authenticate
a peer. There is deliberately no boolean "authenticate" API here. Without that
external authority, the caller must refuse before calling this module. The
test-only precondition harness demonstrates ordering, not actual trust or
crypto verification. T007 must prove its own real authority and composition.
No live target or credential use is authorized by this package/tests.

Only exact `RFB 003.008\n` is accepted. Inner None is selected explicitly from
the server's offer; DES, Apple type30, anonymous/plain/VeNCrypt, mid-handshake
TLS and all unknown schemes are unsupported, with no downgrade. Failure-result
and no-security reason lengths are bounded; reason bytes are never decoded or
echoed. Errors are sanitized `RFBError` enum values without remote content.

## Fixed profile and limits

ServerInit must already describe little-endian 32-bpp, depth24, true-color1,
maxima255, shifts16/8/0, reserved bytes0. The same exact format is announced
with SetPixelFormat; SetEncodings announces **only Raw (0)**. Initial dimensions
are fixed. Name is bounded UTF-8 and discarded, not an identity. Raw pixels are
packed B,G,R,ignored; output is owned BGRA8 with alpha255 and stride width×4.
Shared ClientInit=1. Bell is the only accepted ancillary message (zero body).
Cut text, colour-map, clipboard, files, audio, chat, resize, redirect, cursor,
compressed and pseudo encodings are refused at the message type/rectangle
header, before body allocation or dispatch. No registry or outbound cut text.

| Bound | Exact ceiling |
|---|---:|
| Each dimension | 1…4096 |
| Pixels | 4,194,304 |
| Current owned framebuffer | 16,777,216 bytes |
| Rectangles/update | 1024 |
| Desktop name or failure reason | 4096 bytes |
| Buffered undecoded input | 16,842,752 bytes |
| Total update (header + rectangle headers + bodies) | 16,842,752 bytes |
| Outstanding request | 1 |
| Frame-delivery queue | ≤2 (this implementation emits ≤1 per consume) |
| Stalled partial read / outstanding response | 10 seconds |
| Total handshake | 30 seconds |

These are defensive limits, **not accepted quality/capacity thresholds**.
Checked products and subtraction-based geometry/budget checks precede
allocation/copy. The initial name/header is validated before frame allocation.
No rectangle staging allocation: copy only into the fixed current frame.
Data value semantics detach the frame when a consumer retains an earlier one.
Memory accounting is not just the 16 MiB frame: during copy-on-write the old
and new frame can overlap (2×16,777,216), with up to 16,842,752 undecoded input;
input compaction can conservatively overlap two input stores
(2×16,842,752). Thus parser operations conservatively allow 67,239,936 bytes
of frame/input payload overlap, plus bounded metadata/name/events and caller's
input. Allocator overhead is not a measured RSS claim. The caller must bound
its own retained returned frames/input; those are no longer parser queues.

After ready an initial nonincremental request is returned. Completing an update
returns one frame and does not prefetch. The **next call** to `consume` is the
consumer's demand for the next incremental update (an empty Data call suffices).
Handle returned send events in order before feeding their response bytes.
There is never more than one outstanding request. An extra coalesced update
without intervening demand is refused, rather than overflowing a delivery
queue. Input staging copies only the exact current field, so even coalesced
unsupported message/encoding bodies are not copied into the parser buffer.
Do not poll empty reads in a tight loop: empty calls make no progress;
timeouts check injected monotonic nanoseconds, including an outstanding request.
Byte arrival advances the stall deadline but never the total handshake deadline.
Backwards clocks refuse. Consume work is linear in bounded accepted bytes and
rectangle/pixel counts; no retry loop waits for absent bytes. EOF `finish()`
always reports a typed terminal disconnect/truncation and closes even at a
message boundary. Every error destroys buffered/frame state; `reset()` starts a
fresh byte-stream parser but grants no new connection/generation authority.

Encoder keysyms are opaque UInt32 protocol values (layout/IME mapping belongs
to the caller). Pointer bounds enforce the profile ceiling; the consumer must
also enforce its negotiated geometry and focus/current-connection authority.
Encoder writes alone cannot authorize an outstanding request or input.

## Exact offline verification

From the repository root:

```sh
python3 -B Product/Protocol/Verification/offline.py
```

Requires an already-installed usable Swift toolchain; bounded readiness/build
timeouts, no install/license acceptance or dependency fetching. It copies this
package into fresh retained approved external scratch and directs all builds,
caches, temporary files and outputs there. It runs 20 exact XCTest families,
including all split boundaries, bytewise/coalesced input, every proper prefix
of positive and security-failure transcripts finalized as EOF, profile/geometry/
length/total-update/input/rectangle/phase limits, unsupported paths, virtual
timeouts, request/queue bounds, reset, actual pixel bytes and retained frames.
The synthetic `Fixtures/raw.hex` is independently read and checked against the
generated positive transcript. Each compiled mutation executes the **same full
suite**: accept encoding1, bypass dimension bounds, corrupt blue pixel. It must
fail its named assertion after compilation, never merely time out/fail to build.
Case names/counts, zero skips and loop iteration counts are required. The
receipt retains exact SHA256 identities for source/tests/inputs, compiler,
each variant's inputs and executable and raw stdout/stderr. Failed runs retain
their logs/receipt and exit nonzero. The parent owns authoritative isolated
verification and landing.

Effect claims cover this declared module, these test/build commands and retained
outputs only: no networking/listeners/DNS, accounts, credentials, personal
inputs, Keychain, VM, services/ACL, signing or installation API is requested.
Swift's installed platform standard libraries are build dependencies, not
reviewed authentication/transport code. This is not a whole-OS absence claim.
