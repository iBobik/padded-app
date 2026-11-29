---
id: T017
title: Build a separate fixture-only C15 observation walkthrough
wave: 3
deps: []
status: done
agent: build_t017
base: 36b2e324aee22b041eb6dcadf70dc6afd7de19b3
worktree: null
task_branch: null
files:
  - C15Observation/Observation.swift
  - C15Observation/run.py
  - C15Observation/verify.py
---

# T017 — Build a separate fixture-only C15 observation walkthrough

## Context

[C15](../intent/INTENT.md#corrections) and [M2-D19](../research/SYNTHESIS.md#m2-d19--prepare-the-c15-observation-in-a-separate-offline-test-build-2026-11-29) allow one simulated passage, modeling A and B on the same Mac and direct Standard TCP to numeric `127.0.0.1:5900`. Only automatic grant-to-image/input binding is replaced by observation. S64–S68 distinguish model behavior from actual profile, protected grant, witness readiness and live results; all of the latter remain unproved. This task needs no transport, production adapter, system diagnostic, research or U5.

## Approach

- Build an independently launchable Swift/AppKit fixture executable with installed tools only; `python3 -B C15Observation/run.py` from the repo root builds in temporary scratch and opens its own walkthrough window. Keep this target, entry, files and fixtures out of every Product graph. No live mode, network APIs, credentials, persistent pins, actual account/session queries, HID events, clipboard, screenshots, image logging/export or other service/system effects. Treat C10, pin state, M1, M2, record protection and grant as injected model events, never implemented protocol or claims of authentication.
- Keep expected one-use A/B markers and nonsensitive B reference content on a fixture path independent of the presented frame. Likewise source field receipts from separate simulated A/B GUI-field monitors and continuity from a simulated local session timeline; do not derive any witness from a frame, stream echo, target selection, sent event or account label. Allow each input to disagree independently while the displayed labels stay fixed.

## Interface contract

- None

## Intent coverage

- None

## Acceptance criteria

1. Normal entry clearly identifies a synthetic passage. Show independent reference, start/stop and gate state, ephemeral first post-grant image labelled **Experiment — plocha neověřena**, explicit operator image judgement and separate single-key authorization. Close/hide and discard the frame at stop. Show three named verdicts (`confirmed`, `failed`, `indeterminate`) and stop reason even on early termination. Only three confirmations yield success, explicitly for this synthetic passage. No retry, second key, reconnect or transfer of authority.
2. If fixture setup is unavailable, refuse before starting. Begin continuous original-A observation before modeled open. Require fresh positive C10 before open; require protected atomic first enrollment or matching stored fingerprint before modeled M1. Check missing/invalid key, mismatch, corrupt/unreadable pin, commit failure and losing conflicting enrollment: no M1 or overwrite on refusal. Missing/invalid/stale M2 after M1 stops before accepting login. Then require a protected explicit separate-B grant in this exchange; missing/stale/unprotected/denied/ambiguous/console grant stops before frame or input. Verify exact refusal stage and absence of later effects using ordered model observations, including no open on failed preflight.
3. Image confirmed only for unambiguous B in the first displayed frame with no A and operator confirmation. Wrong/A or mixed frame fails; ambiguous or missing observation stays indeterminate. Each prevents all input. Even on a match, withheld authorization sends nothing. After authorization model exactly one harmless unmodified key to an inert field. Independently observed B receipt plus observed A nonreceipt confirms delivery. Observed wrong recipient (including both receiving) or observed failure to deliver fails; absent witness on either side or echo alone cannot confirm. Neither commands, shortcuts, repeated authorization nor retries may send a second event.
4. Track the original logged-in A GUI session by instance and continuous coverage through disconnect outside the modeled stream. Logout or replacement (including same-name replacement) fails; a gap, missing baseline/end or matching endpoint names alone is indeterminate. Preserve unrelated observed verdicts: a failed recipient need not change image or continuity, and a continuity gap need not change confirmed delivery. Unattempted observations are indeterminate; do not turn a refusal into three failures or three passes.
5. Focused isolated Verify builds the separate target in fresh scratch and exercises the normal walkthrough entry, presentation, operator controls and result view with synthetic actions on its own controls (no OS input injection). Check the all-confirmed path, first-use and matching-pin paths, all gate stops above, operator withholding and independent witness contradictions/omissions with unchanged grant and labels. Assert expected verdict triples, observed gate order, frame visibility/disposal and modeled key count for each applicable case. Fail on missing cases, skipped assertions, incorrect refusal reason or weakened order; print only structural counts, outcomes and reasons. No desktop capture or stored frames, test-only alternate workflow or calls to predecessor/ship verifiers.

## Verify

```bash
python3 -B C15Observation/verify.py
```

Heavy: no

## Log

- 2026-11-29 — Created by planner for C15. No implementation, verification or live passage claimed.
- 2026-11-29 — Added the standalone in-memory AppKit walkthrough and temporary-build launcher. The operator compares a one-use reference with the first frame before separately authorizing one modeled key; the two local field monitors and original-session timeline supply independent fixture observations.
- 2026-11-29 — Coder Verify: `python3 -B C15Observation/verify.py` exited 0; 44 fixture passages, 388 checked window states. Includes exact gate stops, contradictory and missing observations, frame disposal and repeated control actions. Synthetic behavior only; ready for parent isolated Verify.
- 2026-11-29 — orchestrator Verify (sidecar gsd-path-verify/task-t017-verify): pass, exit 0; output tail:
  ```
  operator-rejects: failed/indeterminate/confirmed; wrong-image
  operator-unsure: indeterminate/indeterminate/confirmed; image-indeterminate
  a: failed/indeterminate/confirmed; wrong-image
  mixed: failed/indeterminate/confirmed; wrong-image
  wrong-content: failed/indeterminate/confirmed; wrong-image
  unclear: indeterminate/indeterminate/confirmed; image-indeterminate
  missing: indeterminate/indeterminate/confirmed; frame-missing
  wrong-recipient: confirmed/failed/confirmed; observation-complete
  both-receive: confirmed/failed/confirmed; observation-complete
  neither-receives: confirmed/failed/confirmed; observation-complete
  no-A-monitor: confirmed/indeterminate/confirmed; observation-complete
  no-B-monitor: confirmed/indeterminate/confirmed; observation-complete
  echo-only: confirmed/indeterminate/confirmed; observation-complete
  logout: confirmed/confirmed/failed; observation-complete
  replacement: confirmed/confirmed/failed; observation-complete
  gap: confirmed/confirmed/indeterminate; observation-complete
  no-baseline: confirmed/confirmed/indeterminate; observation-complete
  no-end: confirmed/confirmed/indeterminate; observation-complete
  names-only: confirmed/confirmed/indeterminate; observation-complete
  44 fixture passages; 388 checked window states
  ```
