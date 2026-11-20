# T007 — cross-check of Apple SessionSelect

**Result: narrowed the gap; no T007 graduation.** Public source confirms
that a third-party client can structurally distinguish acceptance of an
explicit alternate-session request from rejection. None of the checked
implementations establishes authenticated origin and binds the actual VNC
frame stream to the approved account, GUI session and display before use.
Public source was read only. No target contact, credential, code import,
build, execution, capture or new permission.

| Exact source inspected | New evidence | Limit |
| --- | --- | --- |
| Rocuronium `6efaa3fb57cac689a340e4d02e4ee2d1596144b6`: [selection parser](https://github.com/kageroumado/rocuronium/blob/6efaa3fb57cac689a340e4d02e4ee2d1596144b6/Rocuronium/Core/Session/AgentRFBProtocol.swift#L85-L125), [connection](https://github.com/kageroumado/rocuronium/blob/6efaa3fb57cac689a340e4d02e4ee2d1596144b6/Rocuronium/Core/Session/AgentRFBConnection.swift#L118-L189), [license](https://github.com/kageroumado/rocuronium/blob/6efaa3fb57cac689a340e4d02e4ee2d1596144b6/LICENSE) | Native Swift loopback implementation explicitly requires the alternate-session offer and checks a bounded, structured result, including refusal; it does not accept an arbitrary nonempty reply. Also distinguishes a console-capture flag from whether alternate selection can be offered. | The checked handshake sends credentials using legacy type 30 without independent peer authentication. After selection it holds the connection and drains metadata without requesting framebuffer or input traffic. Its app uses a separate agent for capture, so this is not evidence about the origin of pixels on that RFB stream. Repository license is MIT; no code accepted for Padded. |
| noVNC-ARD `d699293635083c9e0c30c8f9480993865653772a`: [SessionResult](https://github.com/peetinc/noVNC-ARD/blob/d699293635083c9e0c30c8f9480993865653772a/ard/ard-patch.js#L838-L869), [RSATunnel key receipt](https://github.com/peetinc/noVNC-ARD/blob/d699293635083c9e0c30c8f9480993865653772a/ard/ard-patch.js#L2076-L2088), [credential wrapping](https://github.com/peetinc/noVNC-ARD/blob/d699293635083c9e0c30c8f9480993865653772a/ard/ard-patch.js#L2197-L2217) | Another implementation distinguishes grant, pending and denial, and continues after a grant. | The checked result handler uses status to decide, not an authenticated account/GUI/display-to-stream binding. Its type-33 wrapping uses a key supplied in negotiation; the inspected receipt/wrapping path does not independently establish the key's identity. The source-level layout and acceptance rules also differ from Rocuronium's; do not silently treat these as a versioned, interchangeable contract. Not a candidate frontend or accepted dependency. |

These results narrow T007/P25 (selection), not T007/P23–P24 (trust and
record integrity) or P26 (current surface). For the fixed `localhost`
scenario, the missing positive evidence is **one exact supported macOS
build/profile** with (1) independent trust in the actual peer before any
sensitive response and verified protection of records and (2) a documented
or independently grounded way to validate that the correct alternate
session produces the subsequent frames on that same authenticated
connection, with invalidation on change. Neither the user's password nor a
live success looking at a frame can replace these prerequisites under SC6.

Do not revive console sharing, merge a speculative parser, or request a
live test on this basis. Keep T012/T008 stopped. A new artifact establishing
the two missing relations can reopen the Apple path; the separately
[drafted alternative](T007-per-account-transport-design.md) would require
an explicit scope change and is not VNC or SC6 acceptance.
