---
id: T003
title: Align three approved historical research links with the M001 archive
wave: 1
deps: []
status: done
agent: build_t003
base: 5ffb692d86928ed93f21b9c7dce0b599a3983538
worktree: null
task_branch: null
files:
  - docs/candidate-audit.md
  - docs/foundation-contracts.md
  - docs/native-proof-gates.md
  - Laboratory/Verification/doc_links.py
---

# T003 — Align three approved historical research links with the M001 archive

## Context

DOCS-AUDIT queue 1–3 identify historical M001 evidence links still pointing at active research locations now used by M002. INTENT C3 approves fix-doc for all three, and the planning selection is “Zahrnout všechny (recommended)”. This coherent documentation-only task changes location references, not behavior, upstream findings, source pins or native gates. The parent owns audit Planned updates; do not edit audit/state/archive.

## Approach

- Queue 1: docs/candidate-audit.md inherited stack link must resolve to `.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-stack.md`.
- Queue 2: docs/foundation-contracts.md capability-map/pitfalls/stack links resolve to that archive's research evidence files, retaining original T001/T003 context.
- Queue 3: docs/native-proof-gates.md stack/domain links resolve to that archive's research evidence; active program CHARTER.md/SYNTHESIS.md links remain active.
- Reproduce the audit's claim check by extracting these exact Markdown targets, resolving relative paths, requiring existing regular archived reports and absence of stale active-research targets in those historical citations. Compare non-link content and pins against Git base/history to prove only approved location changes; record bounded checks rather than rerunning product suites.
- The verifier uses Python standard library and a fresh small scratch receipt; no imports of product modules, compiler, network request, archive write or M001 Verify. No new audit, no upstream refresh and no copied originals.

## Interface contract

- None

## Intent coverage

- None

## Acceptance criteria

1. Queue 1's exact stale structure claim is resolved with a durable archive link to existing historical stack evidence; all candidate hashes/revisions, limitations and acceptance blockers remain unchanged.
2. Queue 2's three historical foundation citations resolve to existing archived capability-map/pitfalls/stack reports without changing contract claims, runtime behavior or historical pins.
3. Queue 3's stack/domain citations resolve to existing archived reports, active charter/program synthesis references remain active and every native preparation/consent/proof gate remains unchanged. No archive is modified.
4. doc_links.py rechecks all three audit claims, required exact target existence and unchanged non-location content/pins/gates, records its actual bounded result and exits nonzero if any claimed fix is absent. It runs from a fresh sidecar with no excluded local inputs, product execution or full-repository Verify.

## Verify

```bash
python3 -B Laboratory/Verification/doc_links.py
```

Heavy: no

## Log

- 2026-11-09 — created by planner; DOCS-AUDIT queue 1 → T003, queue 2 → T003, queue 3 → T003. Parent updates Planned after gate; this task does not edit audit.
- 2026-11-09 — coder preflight at 5ffb692d86928ed93f21b9c7dce0b599a3983538: read isolated AGENTS/WORKFLOW, assigned brief/template, authoritative intent and generated intent context, approved plan and audit queue/rulings, all three declared existing docs. No owned SC or exchanged interface; verifier is declared new. Six historical citations map to four existing archived reports; active program references stay active. Initial task-file changes were dispatch metadata and were preserved.
- 2026-11-09 — implemented only six archive-target citations (foundation citation labels retain their original text and T001/T003 context) and the stdlib bounded verifier. Exact byte comparison against pinned Git base permits only those replacements, preserving all other prose/pins/gates; archived inputs must be regular, non-symlink files byte-identical to Git base. Receipt retains exact doc/verifier/base/archive snapshots and SHA-256 inventory in exclusive approved OpenCode scratch. Git reads have 10-second and 256-KiB output-file bounds; no product imports/execution, network, compiler, VM, excluded originals, or archive writes.
- 2026-11-09 — coder Verify: initial `python3 -B Laboratory/Verification/doc_links.py` exited 1 before creating scratch because Python did not expose CS_DARWIN_USER_TEMP_DIR; replaced that lookup with bounded read-only `/usr/bin/getconf DARWIN_USER_TEMP_DIR`. Intermediate run then exited 0 (receipt /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-doc-links-tntt5u81/receipt.json). After adding child output/core limits, final owned Verify exited 0: 16 checks including all three claims, six absent-fix negatives, three non-location-change negatives and missing/directory/traversal/symlink target negatives; regular-target positive control also executed. Final receipt: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-doc-links-7wca_g01/receipt.json; SHA-256 5b4f56a1b09751b216e297243f3d5f261d3d3592bdcbfcd1e6a14930da02ed35. `git -c core.fsmonitor=false diff --check` exited 0. Coder selfcheck only, not parent authoritative Verify or acceptance. All foreground subprocesses completed; no background processes started. Ready for parent isolated verification/landing; no staging/commit/state/audit edits.
- 2026-11-09 — orchestrator Verify (isolate gsd-path-task/T003): pass, exit 0; output tail:
  ```
  {"status": "pass", "receipt": "/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-doc-links-_k9s0idj/receipt.json", "receipt_sha256": "5b4f56a1b09751b216e297243f3d5f261d3d3592bdcbfcd1e6a14930da02ed35", "checks": 16}
  ```
