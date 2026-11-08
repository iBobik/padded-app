---
id: T002
title: Execute bounded protocol refusal proofs with exact-code provenance
wave: 1
deps: []
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - ProtocolProof/Package.swift
  - ProtocolProof/Sources
  - ProtocolProof/Tests
  - ProtocolProof/Fixtures
  - ProtocolProof/verify.sh
  - ProtocolProof/receipt-schema.json
  - docs/candidate-audit.md
  - docs/native-proof-gates.md
  - docs/proof-provenance.json
---

# T002 — Execute bounded protocol refusal proofs with exact-code provenance

## Context

D02 selects a bounded interoperability investigation, not an accepted dependency. Research stack S03/S06/S07/S18/S21 establishes decoder advisories, skipped M2, downgrade, console/error fallback, recorder key export and incomplete closure. M001 requires executed isolated malformed-input checks, but cannot run credential-bearing candidates or claim native cryptographic correctness. Use committed research and a minimal original documented-behavior model/slice; no candidate stack installation or fresh research is authorized by this task.

## Approach

- Keep ProtocolProof an independent dependency-free Swift package, not a child of root DomainCore. Only installed Swift/Apple SDK and shell/Python 3.9+ tooling; check readiness, provision fresh package build/output directories without installs, downloads, secrets, sockets or primary caches. Bound input sizes, allocations, time and child lifetime. Audit the exact small source set before execution; record SHA-256 and minimal SDK/toolchain dependency inventory.
- Implement a clearly labelled local original model/documented-behavior slice with bounded binary frame/header parsing and synthetic pixel decoding plus auth/refusal decisions. Execute truncated headers/payloads, malformed lengths, zero/excess dimensions, overflow products, oversized input, decoder row/output bounds, unsolicited encodings, invalid server/auth/proof outcomes, downgrade requests and console/anonymous/error fallback. Tests require explicit refusal before allocation/render/trust. Auth/server-proof tests consume symbolic invalid outcomes, not credentials, SRP/RSA acceptance or production crypto. This is real execution of local code, not upstream implementation coverage.
- Use explicit limits and complete case enumeration in code/tests/receipts; record rejected inputs by fixture ID and hash rather than logging arbitrary bytes. Execute valid bounded control cases too, so “reject everything” cannot pass. Run a deliberate failing case in an expected-failure sub-run to prove failure retention and non-green reporting; verify must distinguish expected negative control from successful security assertions. Repeat runs preserve distinct IDs and all prior failures.
- Bounded static comparison cites committed stack S01–S09/S18/S20/S21, the exact pins and source paths/symbols below, clearly labelled inherited source review rather than a new full closure audit. Include Chapoly iShareScreen `91c0409f7a2dc12d1671e7018fa11cb5296a35f4`, original `9ab40d3a3151524f954cff9d6239d891197c1705`, experimental C `21307a4013bdcca569a9112b138d7d94ac3426a1`, LibVNC 0.9.15 `9b54b1ec32731bd23158ca014dc18014db4194c3`, and unmerged PR head `b16271e95d53aae7a93c3d5bc9b86f6072ab3a56` as context, not accepted code. Trace `_read_srp_result`, `_phase_auth`, `_phase_session_select`, `connect_and_negotiate`, `_negotiate_and_burst` and Tight advisories GHSA-v9pm-47h4-jcq8/GHSA-jcc5-8wj4-7c58. Unknown C-fork patch status stays unknown.
- Do not fetch/copy full upstream source or the excluded originals. Record original-model authorship versus knowledge provenance; any actual translation/copy would require exact reviewed slice/source digest, applicable notices/terms and minimal dependency review before execution, otherwise block. GPL-2.0-or-later/AGPL-3.0-or-later candidate declarations are not personal-use closure acceptance; unresolved artifact/codec/transitive/conveying/network-user obligations remain explicit.
- Native proof gates are specifications only: D02 exact remediated closure/server proof/no downgrade/no fallback/no key export/decoder negatives before any credentials; D03 independently enrolled connection-bound endpoint plus GUID/GUI/display/actual-stream challenge binding and replay/switch/reconnect negatives; D04 physical profile/received geometry thresholds; D05 separately approved shortcut/escape policy plus signed native consent/focus/Secure Input proof; D08 deferred user VM preparation, authenticated guest/run, disconnected-first transfer/network-denial/complete recovery and capacity proof. Each lists required artifact fields and stop/dependent-work rule. No implementation of later lab/helper/capture/native crypto/lifecycle.

## Interface contract

- Protocol receipt seam — T002 defines, T003 consumes: `bash ProtocolProof/verify.sh --output OUTPUT_ROOT` provisions/builds/tests only the local proof package from tracked inputs, writes a generated output named `receipt.json` and artifacts nested under the supplied output root and a unique run identifier per invocation, prints receipt paths, and returns nonzero on unexpected failure or missing evidence. These dynamically generated outputs are not layer-base source inputs or tracked source paths. `--output` is required; existing runs are never overwritten. Receipt JSON version 1 requires `schemaVersion: 1`, `runID: string`, `startedAt: string`, `finishedAt: string`, `reviewedRevision: string`, `codeKind: "local-model" | "reviewed-slice"`, `code: [{path: string, sha256: string}]`, `artifacts: [{path: string, sha256: string}]`, `dependencies: [{name: string, version: string, provenance: string}]`, `cases: [{id: string, inputPath: string, inputSHA256: string, expected: string, observed: string, result: "pass" | "fail" | "blocked"}]`, `upstreamExecuted: boolean`, `openBlockers: [string]`, `status: "pass" | "fail" | "blocked"`. This milestone's original model sets upstreamExecuted false; it cannot report candidate security acceptance. Paths are run-root-relative regular files with traversal/symlinks rejected; receipt consumers verify referenced hashes and reject missing, malformed or unknown-version data. A receipt can be red/blocked independently of process outcome for an explicitly expected failing control. Schema is committed in `ProtocolProof/receipt-schema.json`; audit/proof gate references are `docs/candidate-audit.md`, `docs/native-proof-gates.md`, `docs/proof-provenance.json`.

## Intent coverage

- None

## Acceptance criteria

1. AC1: Verify really compiles and executes bounded local parser/decoder/auth/refusal code with no credentials or network. Every required malformed/truncated/oversized/unsolicited/auth/server-proof/downgrade/fallback family and bounded valid control produces observed outcomes; missing cases, assertion failure, timeout or unexplained exit fail Verify. Exact executed source hashes, revision, toolchain/dependency artifacts and input fixture hashes are retained.
2. AC2: Two executions have distinct immutable run paths/IDs. The deliberate failure control remains recorded as failed with distinct evidence; a subsequent passing run never rewrites it. Receipt schema/validation rejects tampering, unknown versions, traversal, symlinks and missing artifacts. Tests do not label upstream tests as local execution or local model tests as upstream tests.
3. AC3: Audit includes all exact pins, source-symbol/advisory references, scope and inherited-evidence status, known unsafe paths, unknown C patch state and unresolved provenance/license/closure obligations. Native proof specifications cover D02/D03/D04/D05/D08, required redacted receipts and concrete stops before their dependent later work. No candidate is accepted as-is, no model pass closes an upstream blocker and no static audit/specification is reported as a passing runtime test.

## Verify

```bash
bash ProtocolProof/verify.sh --output .verification/T002
```

Heavy: yes

## Log

- 2026-11-08 — created by planner; commands not executed during planning.
- 2026-11-08 — T002 coder preflight: isolated HEAD is fdb9b760b36c63a385e55618d1cf735686259459 on gsd-path-task/T002. Read isolated AGENTS.md, WORKFLOW.md, INTENT.md, actual generated helper intent context, coder role and committed synthesis/stack evidence; no owned SCs. All declared product paths are new. T002/T003 receipt seam confirmed verbatim; declared Verify path supplied by this patch. No task frontmatter/interface/criteria or other task files changed.
- 2026-11-08 — Implemented original dependency-free ProtocolProof package: bounded PM frame/header/row decoder, checked products/output/input limits and symbolic endpoint/auth/server-proof/downgrade/fallback refusals; 34 enumerated fixture declarations, positive controls and all-header-prefix XCTest. Added local-only bounded evidence driver with fresh source/cache/build snapshots, source/executable/toolchain/fixture hashes, receipt v1 schema/strict validation, negative-control and repeated immutable sub-runs, failure retention and process-group cleanup. Added inherited pinned-candidate audit, original-authorship/knowledge provenance and outstanding D02/D03/D04/D05/D08 native gate specifications. No upstream/candidate code copied, installed, fetched or executed; all upstream/security/license/native blockers retained.
- 2026-11-08 — Static inspection only: bash -n ProtocolProof/verify.sh passed; Python AST and fixture/schema/provenance JSON syntax passed; 34 declared fixture IDs match the independent required-ID set and their hex is well formed; git diff --check passed. These are syntax/contract inspections, NOT runtime evidence or acceptance verdicts.
- 2026-11-08 — HEAVY VERIFY UNRUN: parent assigned the sole heavy slot to T001 and explicitly withheld Swift build/test, task Verify and model execution. No heavy command, candidate stack, credentials, network/account/Keychain/service/permission/VM operation or background process was launched. No generated execution receipt exists or is claimed. Implementation ready for parent-owned isolated authoritative Verify after slot release: bash ProtocolProof/verify.sh --output .verification/T002. Product project Verify not run.
- 2026-11-08 — orchestrator Verify (isolate gsd-path-task/T002): fail, exit 1; output tail:
  ```
  /Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/task/T002/.verification/T002/run-da981548-580d-4945-a6af-c5a257b80265/receipt.json
  ```
- 2026-11-09 — orchestrator rejection: receipt reports blocked/build failed and zero executed cases; no compiler cause inferred from the four-line build output. Full declared product patch, append-only Log and task-generated verification output retained at primary .git/gsd-path/rejections/T002-attempt1/retained-attempt.tar.gz; exact path set in rejection.json. Rejected patch SHA-256 3cfbf0e561d7db676aeed2241dad2bf589523890e4f46f86a6782e3809746e83; archive SHA-256 99434792b897f3004c59e81890ca2c4176f53f7939adb1102cd1634cb83a3b25. Only declared product files, owned task bookkeeping and generated .verification/T002 evidence were changed. One implementation redispatch is authorized by the unchanged build contract; retry must use a new clean base/isolate and preserve this failed evidence.
- 2026-11-09 — retired the exact rejected isolate through isolation.py after evidence retention; reset task to pending for its sole implementation retry at a fresh committed base. No acceptance criterion, Verify or interface changed.
