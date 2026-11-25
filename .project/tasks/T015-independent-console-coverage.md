---
id: T015
title: Detect missing required console scenarios and captures independently
wave: 2
deps: [T004]
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Laboratory/Verification/console.py
---

# T015 — Detect missing required console scenarios and captures independently

## Context

Wave 2 recovery review found that T004 AC4 can pass despite a required rendered case being removed. Preserve T004 and its recorded evidence. Repair only the verifier, not app behavior or capture scope.

## Approach

Specify the required scenario and capture milestones independently of the producer; compare them to the actual walkthrough records. Include focused negative controls for removing just the disk-short check and just its bitmap record. Exercise the corrected verifier against the existing bounded Safe own-window walkthrough only.

## Interface contract

- None

## Intent coverage

- None

## Acceptance criteria

1. The intact walkthrough satisfies independently specified scenario and capture expectations. Removing the one-byte shortage check or its capture independently fails for the intended reason. Preserve all original build, evidence and scope checks.

## Verify

```bash
python3 -B Laboratory/Verification/console.py
```

Heavy: yes

## Review findings

### t004_ac4

Criterion: console.py provisions exclusive fresh caches/derived data/fixtures/scratch, runs current app readiness before build, builds the actual Safe app and package, executes/retains the bounded rendered walkthrough and fails if any required state/control/capture/test is missing. No permission prompts, system events, excluded inputs or VM effects. This command remains valid after native sources are added outside the Safe graph.

- console.py provisions exclusive fresh caches/derived data/fixtures/scratch, runs current app readiness before build, builds the actual Safe app and package, executes/retains the bounded rendered walkthrough and fails if any required state/control/capture/test is missing. No permission prompts, system events, excluded inputs or VM effects. This command remains valid after native sources are added outside the Safe graph. — found: `console.py:168–171` derives required scenario IDs from the same `Scenarios.swift` list that drives the walkthrough. For example, removing the `disk-short` list entry drops the one-byte disk-shortage case from both execution and expectation; none of the independent checks at lines 172–181 requires it. Likewise lines 157–163 validate only captures present, and lines 174–175 require only empty/loading capture states, not a capture for each required scenario. Exit 0 on the intact product does not establish the missing-case gate. fix: In `Laboratory/Verification/console.py`, specify the required scenario IDs and capture milestones independently of the app’s inventory. Compare the recorded checks and captures against them, including a refusal when the disk-short check or its bitmap record is individually absent.

## Log

- 2026-11-25 — Created for canonical wave 2 cycle 1 finding.
