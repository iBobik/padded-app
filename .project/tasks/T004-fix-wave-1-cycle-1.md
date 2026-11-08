---
id: T004
title: Fix wave 1 cycle 1 review findings in T002
wave: 3
deps: [T002]
status: pending
agent: null
base: null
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
