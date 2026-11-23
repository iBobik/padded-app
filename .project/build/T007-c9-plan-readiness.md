# C9 demo planning preflight — blocked on T007 input

The owner approved the exact [C9 program addenda](T007-c9-program-alignment.md).
The program documents and [M2-D13](../research/SYNTHESIS.md#m2-d13--hold-the-c9-preview-at-the-exact-profile-evidence-gate)
now agree: the demo is view-only and may omit automatic desktop proof, but
production SC6 and all peer, credential, record and live-effect gates stand.
This removes the documentation block, not the technical one.

| Gate before a runnable replacement plan | Current evidence |
| --- | --- |
| Pin the exact target OS and installed component identities. | [26B131 offline check](T007-macos-26B131-offline-check.md) pins macOS 27.2.1 and hashes of on-disk binaries. It does not identify the configured protocol profile or prove the active peer. |
| Establish an independently grounded, exact-build profile reference (documented or independently produced, with provenance and no account secrets) and a reviewable implementation direction. | **Missing first input.** It must show independent trust in the actual TCP peer before any sensitive response, expected server proof and integrity of accepted records, explicit alternate-session grant on that connection, and a compatible bounded frame format. [Stack S39–S43](../research/evidence-stack.md#c9-apple-same-host-view-only-supplement--2026-11-21) and the [selection cross-check](T007-session-result-crosscheck.md) did not establish this combined route. |
| Establish the isolated verification design for that route. | Conditional on the missing input: actual candidate code and positive conformance reference; rejection of untrusted peer, malformed/stale/denied selection, invalid records and oversized frames; no input or capture; immediate discard on mismatch/loss/change/expiry. Synthetic UI alone does not exercise the missing contract. |
| Plan and separately authorize a time-bounded live preview. | Deferred until the above. Exact service/accounts, test authority, all possible nonsensitive desktops, view-only effects and stop behavior need U5 review. No request for a password, target contact or effects now. |

No ready, evidence-backed implementation task can be dispatched on this
input. Do not add a placeholder task, repeat the former static refusal
verifier, or represent a mock renderer as progress on the missing transport.
The previous PLAN, landed T005/T006, and T007 archive retain their original
meanings. T012/T008 are not released. Reopen planning when the new
evidence reaches the second row or the owner explicitly approves a
different scope. This preflight is not a replacement PLAN or a live grant.

## Owner clarification — transport versus GUI lifecycle

> V zásadě netrvám na VNC, ale jeho výhodou je že umí přímo v OS zajistit vytvoření GUI session v jiném účtu a napojit se na ní bez toho aby uživatel musel svou GUI session se na ten účet přihlásit a tam povolovat snímání obrazovky. Navíc myslím že v nějakém předchozím výzkumu jsme zjistili že neexistuje způsob jak udržet funkční GUI session bez aktivní konzole s displejem nebo VNC spojení.

Do not read this as selection of the [drafted per-account transport](T007-per-account-transport-design.md):
that draft assumes a manually opened GUI session and explicit capture
consent in that session. It neither creates the session nor proves it can
remain usable when the controller is in the foreground. The owner's
clarification separates a replaceable transport choice from the required
user experience; it does not approve dropping the session lifecycle or
changing SC6. Any substantive alternative must explain both initial GUI
session establishment and continued availability/reconnect without
switching the controller's GUI to that account for manual setup.

[Archived stack S19](../archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-stack.md#finding-s19--a-per-domain-capture-agent-is-a-larger-alternative-not-a-login-mechanism)
supports the narrower conclusion that ScreenCaptureKit captures content
from an existing permitted GUI context and is not a public cross-account
login/unlock mechanism. The public API and the [draft design](T007-per-account-transport-design.md)
do not establish background GUI availability on this build. They do not
prove that all sessions stop functioning without an active console or VNC.
Neither the VNC gate above nor the GUI-lifecycle gap is cleared. No changes
to plan scope, no target contact, and no account or permission effects.
