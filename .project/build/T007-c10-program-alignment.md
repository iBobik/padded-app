# Exact C10 program-text alignment — approval draft

Status: approved and applied. This is a bounded append-only clarification
of the already approved [CHARTER C10](../CHARTER.md#korekce-c10--kontrola-místního-vnc-listeneru-pro-sc6)
and [INTENT C10](../intent/INTENT.md#corrections). It is not a re-slice,
transport selection, replacement plan or U5 approval.

## Append to `.project/SYNTHESIS.md`

> ### C10 clarification of D02 — production same-host listener preflight
>
> For the M002/SC6 built-in same-Mac Apple route only, approved C10
> replaces independent identity verification of the receiving process
> on each TCP connection with an unambiguous, fresh system `launchd`
> report of an active `system/com.apple.screensharing` TCP 5900 listener.
> Restrict the destination to numeric loopback TCP 5900; repeat on
> reconnect and stop on absent, ambiguous or changed evidence as
> specified in INTENT. This is a listener snapshot with accepted
> residual timing risk, not proof of who accepted a TCP stream.
> D02 and its C7 exception, walking skeleton, and U5 criteria are read
> with this qualification for that route only. Exact reviewed closure,
> safe account login, authenticated records, explicit alternate-session
> grant, bounded decoding, pre-display/input current-surface proof,
> and separate concrete effect approval remain. C9, other targets,
> native lab and later milestone acceptance are unchanged.

## Append to `.project/ROADMAP.md`

> ### Active M002 clarification — C10 loopback listener preflight
>
> In M002's D02 coverage, scope and U5 prerequisites, approved C10
> replaces only per-connection receiving-process identity proof for
> the built-in Apple same-Mac SC6 route. The client must obtain the
> fresh positive `launchd` listener report before each attempt on
> numeric loopback TCP 5900 as in INTENT C10. The result neither
> authenticates a specific TCP connection nor identifies its display.
> The precise already-existing target/profile, effect approval, safe
> login/record path, explicit alternate-session grant and current-surface
> binding before display/input remain mandatory. C9's independent
> peer gate, all milestone boundaries, VM deferral and later acceptance
> are unchanged. No transport implementation or contact is approved
> by this clarification.

Supporting evidence: [C10 stack supplement S44–S49](../research/evidence-stack.md#c10-production-sc6-listener-preflight-supplement--2026-11-23).
No credential-bearing implementation or live effect follows from a positive
preflight or from these addenda.

## Owner ruling

`Schválit dodatky (recommended)`. Both exact blocks were appended to the
[program SYNTHESIS](../SYNTHESIS.md) and [ROADMAP](../ROADMAP.md).
No other program wording or effect permissions changed.
