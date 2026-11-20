# T007 — bounded source review result

**Verdict: no-go for the checked options, not impossibility.** No documented
positive current-stream proof, and no exact reviewed native transport closure
for the selected Apple account path. T007 is unaccepted; T012/T008 remain stopped.
Scope: the [approved source tranche](T007-offline-recovery-proposal.md#owner-ruling).
The review used public sources and installed SDK headers only. No external code
was executed, copied into Product, downloaded as a dependency, or accepted.

## 1. Current-surface proof (the decisive gate)

| Checked source | Established | Not established |
| --- | --- | --- |
| [Apple Screen Sharing User Guide, macOS 27](https://support.apple.com/en-euro/guide/mac-help/mh14066/27/mac/27) and [Remote Desktop control/observe](https://support.apple.com/guide/remote-desktop/apd4f46319e/mac) | Apple's own apps document sign-in, desktop/display choice and different viewing modes. In Remote Desktop the authenticated account and the selected desktop can differ. | A third-party client API or verifiable receipt tying the actual built-in service stream to the selected account, current GUI session and display before pixels or input. The two Apple products' documentation is not interchangeable. |
| [Core Graphics `CGSessionCopyCurrentDictionary`](https://developer.apple.com/documentation/coregraphics/cgsessioncopycurrentdictionary()) and installed `CGSession.h:23` | Metadata for the **caller's** current WindowServer session, or no result outside a Quartz GUI session. | The GUI session or display being served on a particular Apple Screen Sharing connection. Running in the controller session cannot fill that gap. |
| [ScreenCaptureKit `SCDisplay`](https://developer.apple.com/documentation/screencapturekit/scdisplay) and installed `SCShareableContent.h:96–101`, `SCStream.h:475` | Display IDs and filters for a capture stream the caller creates; public `SCDisplay` is documented from macOS 12.3. | Binding that own capture stream to an already-running Apple RFB stream. It is a different source of pixels, not an attestation for another stream or an authorization to capture. |
| Local `Security/SecTask.h:57–65` and [RFC 6143 §7.3.2](https://www.rfc-editor.org/rfc/rfc6143.html#section-7.3.2) | A task can be identified from an audit token; standard RFB ServerInit supplies geometry, pixel format, and desktop name. | Per-connection GUI routing and invalidation upon display/session change. Combining local process identity with a desktop label still lacks the essential trusted join. RFC 6143 does not settle private Apple extensions. |

Installed SDK identity from `SDKSettings.plist`: `macosx27.2`. Header SHA256s
under `System/Library/Frameworks`:

- `CoreGraphics.framework/Headers/CGSession.h`: `471b7f3720173a1f638254ce6e3f97c97631d9dcd1aee185aebc48885b10f9b9`
- `ScreenCaptureKit.framework/Headers/SCShareableContent.h`: `46a2606f2ca96ca1ba7f6796002dcdd22d593ffaa92088ea1c9db6aece3a491c`
- `ScreenCaptureKit.framework/Headers/SCStream.h`: `49e047f914d48373811857fca3154e2538d5138a0ced5b9f371c629cdb8c6ccd`
- `Security.framework/Headers/SecTask.h`: `f10e7bc0490568fef3e542d10fd0a8b4d0d657f090d5841782e325faecb4bd68`

These static interfaces are not evidence about the live target's version
or configuration. No supported source checked here supplies a mechanism for
revoking authority on a wrong, replaced or reconnected Apple stream.

## 2. Native transport

- [Apple's Remote Desktop encryption matrix](https://support.apple.com/guide/remote-desktop/encrypt-network-data-apdfe8e386b/mac)
  is version- and task-dependent. It explains historical RSA/SRP/DH/AES use, but
  is not a wire specification for the selected unknown-version Screen Sharing
  profile. [IANA's RFB registry](https://www.iana.org/assignments/rfb/rfb.xhtml)
  identifies Apple assignments, not a checked full transcript or integrity
  policy. [RFC 5054](https://www.rfc-editor.org/rfc/rfc5054.txt) supplies an SRP
  profile for **TLS** with TLS Finished messages, not the required Apple
  transcript or record semantics.
- [OpenSSL 3.5.0 SRP header](https://github.com/openssl/openssl/blob/636dfadc70ce26f2473870570bfd9ec352806b1d/include/openssl/srp.h.in)
  exposes deprecated SRP primitives (deprecated in 3.0); its
  [license](https://github.com/openssl/openssl/blob/636dfadc70ce26f2473870570bfd9ec352806b1d/LICENSE.txt)
  is Apache 2.0. [wolfSSL v5.9.1-stable's SRP header](https://github.com/wolfSSL/wolfssl/blob/1d363f3adceba9d1478230ede476a37b0dcdef24/wolfssl/wolfcrypt/srp.h)
  exposes proof generation/verification APIs; the checked
  [COPYING](https://github.com/wolfSSL/wolfssl/blob/1d363f3adceba9d1478230ede476a37b0dcdef24/COPYING)
  is GPLv3. API presence does not establish exact transcript compatibility,
  an independently validated Apple server-proof positive, authenticated
  record handling, or trusted selection. No dependency or license acceptance.

No candidate closes both tracks. A new native library would not on its own
answer the decisive surface question. Do not implement a speculative backend
or repeat existing UI and refusal-only tests.

## Recommended handoff

Preserve the landed frontend and open the **bounded fallback design decision**
already identified by program SYNTHESIS D02: per-domain capture/transport.
The first design deliverable would compare supported login/lock behavior,
per-account capture and input isolation, and proof of the exact produced
stream before display/input. Start with documents and an effect inventory;
no helper, permission, capture, account, service or VM action is included.
This changes the proposed transport and needs the owning intent/plan gates
before implementation. Alternatively, keep the existing Apple path blocked
until versioned evidence establishes the missing Apple stream-binding and
transport contracts. Do not present either route as product acceptance.
