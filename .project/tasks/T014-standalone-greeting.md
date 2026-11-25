---
id: T014
title: Prepare and verify the standalone C12 greeting reader offline
wave: 3
deps: []
status: done
agent: build_t014
base: 937c0efbfb7f4478d83211e43196eaa3fab438d6
worktree: null
task_branch: null
files:
  - Observations/C12/greeting.py
  - Observations/C12/verify_offline.py
  - Observations/C12/README.md
---

# T014 — Prepare and verify the standalone C12 greeting reader offline

## Context

M2-D16 and stack S53–S55 establish that an RFB server declares its version before a client reply. Whether this Mac's endpoint responds is unknown. Prepare an isolated standard-library reader, its offline checks and its manual operator instructions. No consumer in Product, Laboratory, CI or ship verification. No SC credit, C11 continuation or production gate depends on the result.

## Approach

- No contact on import, default invocation, invalid invocation, build or Verify. A distinct manual entry is reserved for the parent after full review of the exact artifact, scope and stops and separate explicit single-use user consent. A flag is not evidence of consent. Without consent stop before socket creation. Once the authorized attempt starts it is spent, even on cancellation, timeout or connect failure; never resume or repeat it.
- One IPv4 TCP attempt on this Mac to literal numeric `127.0.0.1:5900` only; no endpoint options, lookup, proxy, redirect, alternate family, fallback, retry, readiness/service probes, listener or test server. Zero application writes, including a version reply. No authentication library, account/credential access, service changes, desktop, input or subsequent negotiation.
- Use one monotonic deadline at most five seconds from before connect; each blocking step is limited to the remaining budget. Check expiry/cancellation before admitting work and before accepting a result. Close promptly on completion, first detectable invalid byte, EOF, error, cancellation or deadline, whichever comes first. Bound every read to the remaining cumulative 12-byte budget; never peek ahead, await another chunk after a known mismatch or treat a short read as a complete greeting.
- Match exactly ASCII `RFB ddd.ddd\n` (six ASCII decimal digits and final LF). Only a complete match returns the declared `ddd.ddd`, preserving leading zeros, including unfamiliar versions. Otherwise return only a closed stop category. No raw/partial greeting, exception detail, peer metadata, trace or packet log on any path. EOF/timeout does not establish absence; a match does not identify the process, account, session or surface.

## Interface contract

- None

## Intent coverage

- None

## Acceptance criteria

1. Standalone manual path uses the reviewed fixed endpoint and bounded reader. No socket construction on default/import/refused paths. Instructions require parent review and new single-use consent before socket creation and end the lane after one attempt irrespective of outcome. No wiring into automated entry points.
2. Offline Verify exercises the same connect/read/close ordering with an injected recording transport and monotonic clock. Check whole, one-byte and uneven chunks (including unfamiliar and zero-padded versions); invalid prefix, digit, separator and terminator stop on the first detectable mismatch. Assert remaining read sizes, at most 12 bytes accepted, zero writes, one attempt and no operation after termination except cleanup.
3. Check EOF before completion, connect/read error, stalled connect, partial reads crossing the original deadline, late completion, and cancellation before and during the attempt. Assert decreasing operation budgets, no late success, prompt release of each acquired handle, no retries and no raw sentinel text in any emitted result, stdout or stderr.
4. Offline verification fails on broken controls (e.g. timeout reset after a fragment or another read after mismatch). Block real socket creation, DNS and process launches in the verification harness before loading the reader; exercise the actual adapter against fakes as well as its default/refusal paths. No socket pairs, listening fixture, diagnostic, server probe or live invocation, including as a negative control. Retain only structural offline test outcomes.

## Verify

```bash
python3 -B Observations/C12/verify_offline.py
```

Heavy: no

## Log

- 2026-11-25 — Planned at recovery base `34ed86c1`; offline implementation and verification only. Manual contact is outside task dispatch and Verify.
- 2026-11-25 — build_t014 implemented the standalone reader, parent manual procedure and in-memory verifier. Coder check `python3 -B Observations/C12/verify_offline.py` passed, including deadline-reset and extra-read negative controls. No manual invocation or endpoint contact; authoritative isolated Verify belongs to the parent.
- 2026-11-25 — orchestrator Verify (sidecar gsd-path-verify/task-t014-verify): pass, exit 0; output tail:
  ```
  PASS: offline C12 ordering, limits, stops and negative controls
  ```
