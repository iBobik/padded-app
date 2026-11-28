---
id: T016
title: Document the remaining Standard transport and surface-binding evidence
wave: 4
deps: []
status: done
agent: build_t016
base: d50cf34242508879fae279d6b4b2857e86b2ad79
worktree: null
task_branch: null
files:
  - docs/standard-transport-evidence.json
  - docs/verify_standard_transport_evidence.py
---

# T016 — Document the remaining Standard transport and surface-binding evidence

## Context

For macOS 27.2.1 build 26B131, release identity is known; direct Standard TCP profile applicability is unknown. C10 checks the listener before each open. C14/M2-D18 permits protected atomic first-use pin enrollment or requires a matching pin before M1 solely for numeric `127.0.0.1:5900`; a copied key can match, including on reconnect. Pin failure stops without M1 or overwrite. Neither check authenticates the service; M2 from this exchange must verify before accepting login. Login alone grants no surface authority.

## Approach

- Start with T007's recorded dispositions, the [closed public intake](../build/T007-public-source-intake.md) and [installed report](../build/T007-owner-installed-evidence.md) as boundaries. Release tags, warning text, primitive imports and one selected daemon port did not establish the missing links. Do not revisit their underlying artifacts, URLs, queries or traces, repeat C12, or reinterpret existing material as independent confirmation.
- One documentary pass: at most eight public read-only requests total (search, redirect, failed request and metadata page each count), at most two candidate revisions and 45 minutes, whichever limit is reached first. Use only genuinely new independent nonsecret public documentation or source metadata. Record each attempt, novelty relative to prior coverage, result and stopping reason; stop early when no eligible lead remains. No retries, mirrors of exhausted material, recursive crawling or automatic dependency resolution.
- No vulnerability/exploit investigation, binary analysis, protocol reproduction, wire recipes, fixture generation, downloads of executable artifacts, execution of candidate code, service discovery/contact/login, endpoint tests, secrets or Product changes. Public documentary access grants no target access. No engine selection, license acceptance or mechanism design.
- Address each claim separately:
  1. Exact build → applicable direct Standard profile and implementation revision (distinguish build identity from protocol support); candidate evidence for key presentation/pin ordering, sensitive-response exposure and current-exchange M2 before login.
  2. Candidate transport provenance: upstream publisher, immutable source revision, component/backend and direct/transitive dependencies with pinned revisions and license/notice locators, including unresolved closure or use restrictions. Distinguish candidate provenance from exact-build compatibility. Assess documented authenticated control, selection, frame and outbound-input records and compatible geometry/work bounds.
  3. Documented client-visible protected alternate-session grant on the current connection/generation while the controller stays logged in; binding of approved account → GUI session → display → actual frame source and focused key/pointer destination before use. Cover rebind, logout, detach, agent replacement, queued frame/input invalidation before the next operation and fresh authority on reconnect. Labels, a plausible picture and server-local routing do not establish this relation.

## Interface contract

- `docs/standard-transport-evidence.json` is a read-only documentary report for T007 review, with `claims`, `sources`, `attempts`, `stopReason` and `t007Disposition` (`held`). It supplies neither executable policy nor dispatch authority.

## Intent coverage

- None

## Acceptance criteria

1. A reviewer can trace each atomic claim above to supporting evidence, contrary evidence and what remains unknown. Use explicit empty findings where appropriate. For each citation include publisher, document/revision/date, exact URL and section/line/manifest entry, a short nonsecret excerpt or metadata fact, and why it applies or fails to apply to this build, route and claim. Separate observed fact from inference. Conflicting sources remain visible. Each unresolved link identifies the missing evidence; an exhausted search is never proof of absence.
2. The attempt ledger identifies the budget used (elapsed minutes, requests, candidates), excluded prior coverage and stop condition. No eligible new source is a valid outcome: record zero eligible findings and exact gaps. A passing report leaves T007 held before dispatch/Verify for independent technical review; no U5, SC6, T012 or T008 release.
3. Supply a Python standard-library checker with a fixed claim checklist independent of the report. Offline it validates coverage, cited-source references/locators, contrary and unknown fields, unsupported conclusions, budget accounting and held disposition. Exercise in-memory negative controls (drop a required claim, break a citation, assert support without evidence, exceed budget, change hold), requiring each to fail for its intended reason. Accept a complete honestly unknown report. The checker assesses report structure and traceability; the full reviewer compares claims with retained facts and assesses applicability without fetching sources.

## Verify

```bash
python3 -B docs/verify_standard_transport_evidence.py docs/standard-transport-evidence.json
```

Heavy: no

## Log

- 2026-11-28 — Created by planner. Documentary research has not run.
- 2026-11-28 — Serial coder at `d50cf342`: retained the owner's 26B131 offer as reported only. Five public metadata requests (including one 404), one GNOME candidate revision, one minute rounded up; stopped at component provenance. No selection, compatible Standard profile or client-verifiable surface binding established. Wrote the report and offline checker. Coder Verify: `PASS: 32 claims; 5 negative controls; T007 held (documentary check only)`. Returned for isolated Verify.
- 2026-11-28 — orchestrator Verify (sidecar gsd-path-verify/task-t016-verify): pass, exit 0; output tail:
  ```
  PASS: 32 claims; 5 negative controls; T007 held (documentary check only)
  ```
