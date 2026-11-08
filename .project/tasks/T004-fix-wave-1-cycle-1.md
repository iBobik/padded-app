---
id: T004
title: Fix wave 1 cycle 1 review findings in T002
wave: 3
deps: [T002]
status: done
agent: build_t004
base: f55e6656e76948947087d3de6c06da3fb1bd8147
worktree: null
task_branch: null
files:
  - ProtocolProof/Fixtures
  - ProtocolProof/Package.swift
  - ProtocolProof/Sources
  - ProtocolProof/Tests
  - ProtocolProof/receipt-schema.json
  - ProtocolProof/verify.sh
  - docs/candidate-audit.md
  - docs/native-proof-gates.md
  - docs/proof-provenance.json
---

# T004 — Fix wave 1 cycle 1 review findings in T002

## Context

Repair task created from the wave 1 cycle 1 review of T002.
The failed criteria and every reviewer observation are recorded verbatim under Review findings.
The source task contracts are unchanged; read them and .project/intent/INTENT.md before editing.

## Approach

- Fix only what the Review findings name, inside the listed files; do not change the source
  tasks' acceptance criteria or interface contracts.
- Re-run the source tasks' Verify commands after the fix and record the result in the Log.

## Interface contract

- None

## Intent coverage

- None

## Acceptance criteria

1. AC1: Verify really compiles and executes bounded local parser/decoder/auth/refusal code with no credentials or network. Every required malformed/truncated/oversized/unsolicited/auth/server-proof/downgrade/fallback family and bounded valid control produces observed outcomes; missing cases, assertion failure, timeout or unexplained exit fail Verify. Exact executed source hashes, revision, toolchain/dependency artifacts and input fixture hashes are retained.
2. AC2: Two executions have distinct immutable run paths/IDs. The deliberate failure control remains recorded as failed with distinct evidence; a subsequent passing run never rewrites it. Receipt schema/validation rejects tampering, unknown versions, traversal, symlinks and missing artifacts. Tests do not label upstream tests as local execution or local model tests as upstream tests.

## Verify

```bash
set -e
(
bash ProtocolProof/verify.sh --output .verification/T002
)
```

Heavy: yes

## Review findings

### t002_ac1
Criterion: AC1: Verify really compiles and executes bounded local parser/decoder/auth/refusal code with no credentials or network. Every required malformed/truncated/oversized/unsolicited/auth/server-proof/downgrade/fallback family and bounded valid control produces observed outcomes; missing cases, assertion failure, timeout or unexplained exit fail Verify. Exact executed source hashes, revision, toolchain/dependency artifacts and input fixture hashes are retained.
- AC1: Verify really compiles and executes bounded local parser/decoder/auth/refusal code with no credentials or network. Every required malformed/truncated/oversized/unsolicited/auth/server-proof/downgrade/fallback family and bounded valid control produces observed outcomes; missing cases, assertion failure, timeout or unexplained exit fail Verify. Exact executed source hashes, revision, toolchain/dependency artifacts and input fixture hashes are retained. — T002/AC1; locator `t002_ac1`. V2 proves process exit 0, but A2's authoritative main receipt is absent at the exact path printed in V2 stdout and task Log lines 80–85. Thus the required retained exact-code/toolchain/input-hash and per-case observed evidence cannot be read or bound to this patch. `ProtocolProof/Tests/evidence.py:275–302,348–401` implements generation and hash recording, but source code is not the missing generated evidence. fix: Restore the complete original authoritative A2 invocation tree, including source snapshots, command/toolchain/build/test logs, executable, inputs and observations, at an accessible retained location; provide its provenance and preserve the original receipt-relative paths/hashes. If those bytes were not retained, the orchestrator must obtain and retain replacement isolated evidence for this unchanged final patch before acceptance. Do not substitute coder selfchecks, handwritten receipts or an upstream-security claim.

### t002_ac2
Criterion: AC2: Two executions have distinct immutable run paths/IDs. The deliberate failure control remains recorded as failed with distinct evidence; a subsequent passing run never rewrites it. Receipt schema/validation rejects tampering, unknown versions, traversal, symlinks and missing artifacts. Tests do not label upstream tests as local execution or local model tests as upstream tests.
- AC2: Two executions have distinct immutable run paths/IDs. The deliberate failure control remains recorded as failed with distinct evidence; a subsequent passing run never rewrites it. Receipt schema/validation rejects tampering, unknown versions, traversal, symlinks and missing artifacts. Tests do not label upstream tests as local execution or local model tests as upstream tests. — T002/AC2; locator `t002_ac2`. V2 prints distinct expected-failure/repeat paths, but both A2 sub-receipts are absent on direct inspection. Their failed/passing case statuses, retained failure observation/exit, validator-check results and retention hashes cannot be inspected. `ProtocolProof/Tests/evidence.py:63–170,231–292,442–500` and the schema implement the bounded validation/retention design; that design and a green process exit do not supply the now-missing reviewable failed/repeated records. fix: Restore the same A2 evidence set, including both sub-run receipts, their referenced artifacts, `validator-checks.json` and `repeat-retention.json`; verify their hashes, distinct IDs and preserved deliberately failed assertion. Preserve the red control rather than relabelling it successful. This is the same evidence-retention gap as `t002_ac1`, not a separate product redesign.

## Log

- 2026-11-08 — created by dispatch_driver.py fix-tasks from wave 1 cycle 1
- 2026-11-09 — T004 serial coder preflight: read coder role first, root AGENTS.md/WORKFLOW.md, exact T004 and source T002 contracts, authoritative INTENT.md, generated padded-t004-intent.md and canonical wave-1.cycle1.md. Confirmed HEAD f55e6656e76948947087d3de6c06da3fb1bd8147 on gsd-path/M001; read every existing declared file. No owned SCs or exchanged T004 interface; all referenced product/Verify paths exist. Old authoritative A2 bytes are missing per the checked review, not recoverable from passing process metadata; no restoration or coder-as-authoritative substitution attempted.
- 2026-11-09 — Implemented retention only in ProtocolProof/Tests/evidence.py, ProtocolProof/Tests/retention_tests.py and docs/candidate-audit.md. Original required --output behavior, receipt v1 fields, relative artifact paths and original receipt bytes remain unchanged. Before exit zero, the driver verifies the complete main/failed-control/repeat evidence closure, copies only that closure into a fresh private directory under OS getconf DARWIN_USER_TEMP_DIR's pre-existing opencode scratch, revalidates source/copy inventories and all three receipts, writes a source-location/file-hash manifest and prints persistent receipt/manifest paths. No caller-selected retention root, TMPDIR/HOME override, arbitrary output-sibling/cache copy or source/receipt rewriting. Missing/tampered copies, incomplete validator/repeat proof or lost deliberately red assertion fail retention/Verify. Copied files/directories become read-only; unrelated build/cache intermediates are not proof artifacts and are not copied. Scratch survives sidecar retirement, not OS/user scratch cleanup; parent must collect its authoritative replacement run.
- 2026-11-09 — Coder self-Verify bash ProtocolProof/verify.sh --output .verification/T002 exited 0 for run-332116ca-0d6a-4328-81aa-a21f75cb909a (before adding the retirement regression) and final-source run-8a774a03-fcb2-44a6-9681-f2e2c69e9ca7. Both actually built/tested the local package, executed 34 main and 34 repeat fixtures, preserved the distinct deliberately failed control and 13 validator refusal checks. First selfcheck manifest: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-mg81lhjv/retention.json. Final-source selfcheck manifest: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-n6zcspzh/retention.json. Final retained main receipt: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-n6zcspzh/run-8a774a03-fcb2-44a6-9681-f2e2c69e9ca7/receipt.json; beneath that invocation, expected-failure-7760d5d0-8a6b-4f6a-affe-ce39ea2b6163/receipt.json remains fail with observed refuse:server-proof and child exit 1, and repeat-500fb2aa-fb7d-4c7c-a5be-4da379a1bc9b/receipt.json remains pass. These are implementation selfchecks only, not old A2 recovery or parent-authoritative acceptance evidence.
- 2026-11-09 — python3 -B ProtocolProof/Tests/retention_tests.py .verification/T002/run-8a774a03-fcb2-44a6-9681-f2e2c69e9ca7 passed all 9 regression tests (4.574s): identical hashes, survival after deleting only a disposable source copy, missing repeat receipt, missing failed observation, tampered executable, symlink source, incomplete validator checks even with updated hash, destination/environment refusal and injected copy corruption. The injected failure intentionally prints an incomplete-proof diagnostic and creates no complete manifest; test scratch is cleaned. A separate read-only selfcheck verified both manifests' 369-file inventories against original and retained trees, all referenced hashes and final live source equality to the executed snapshot. All 154 distinct recorded command process groups were absent via signal-0 checks. Scoped git diff --check passed. No remaining subprocess, project Verify, upstream/candidate execution, network/credentials/accounts/Keychain/services/permissions/VM/sudo/install, staging/commit/push/worktree operation, delegation, parent-sidecar access, discussion edit or unrelated local-file edit. Parent owns authoritative isolated Verify and landing.
- 2026-11-08 — orchestrator Verify (sidecar gsd-path-verify/task-t004-verify): pass, exit 0; output tail:
  ```
  /Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/verify/task-t004-verify/.verification/T002/run-ed18af1b-cdb4-4618-b353-71e23a285b4a/expected-failure-99dae305-428c-4946-9fc5-18801216c1d6/receipt.json
  /Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/verify/task-t004-verify/.verification/T002/run-ed18af1b-cdb4-4618-b353-71e23a285b4a/repeat-c721dec1-7634-465a-b5f0-41c2e82d934b/receipt.json
  /Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/verify/task-t004-verify/.verification/T002/run-ed18af1b-cdb4-4618-b353-71e23a285b4a/receipt.json
  Retained proof manifest: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-4h2sk_4q/retention.json
  /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-4h2sk_4q/run-ed18af1b-cdb4-4618-b353-71e23a285b4a/expected-failure-99dae305-428c-4946-9fc5-18801216c1d6/receipt.json
  /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-4h2sk_4q/run-ed18af1b-cdb4-4618-b353-71e23a285b4a/repeat-c721dec1-7634-465a-b5f0-41c2e82d934b/receipt.json
  /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-protocol-proof-4h2sk_4q/run-ed18af1b-cdb4-4618-b353-71e23a285b4a/receipt.json
  ```
