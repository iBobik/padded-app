# Review — wave 2, cycle 1

Wave verdict: blocked
Cycle: 1
Depth: full
Tasks reviewed: 1

Inspection mode: immutable patch in the assigned recovery sidecar. Landing `f4f607509d3b3df1d598fb8f0fb897ccf87b9231` has parent `8d7bff2f0d7dfd41e069c117d9ef534446b3bd2e`, the recorded base. Compared the reviewed Laboratory sources, project, contracts, verifier and task Log with the landing: no differences. The landing changed nine declared product files and only dispatch metadata and appended Verify output in T004. The authoritative task Log records isolated exit 0, “T004 pass; model-only/native-unverified”. No replay.

## T004 — Deliver the real inert Laboratory runner console and own-view walkthrough: fail

- ✅ T004/AC1, T004/IF1, T004/IF2, T004/IF6 — The Safe app build checks its distinct bundle ID and unsigned output (`console.py:91–110`). `Scenarios.swift` exercises the unchanged LabContracts request/evaluation and enrollment interfaces. The AppKit controller routes model operations to the producers and disables native actions; the walkthrough checks rendered empty, loading, refusal, error and positive states.
- ✅ T004/AC2, T004/IF3, T004/IF4, T004/IF7 — `SyntheticConfiguration.envelope` supplies the four documented fields; the controller calls the unchanged LabTransactions interfaces under synthetic scratch. `OwnViewWalkthrough.swift` hit-tests and clicks controls, captures their actual window content, compares active files with all twelve pins, checks both clone namespaces, omitted evidence, recovery and red history after reload. `console.py:151–185` binds bitmaps to hashes and the executable, and requires current success and two deliberate control failures. The recorded pass covers the present scenarios.
- ✅ T004/AC3 — `safe_scope.py` checks the Safe graph and forbidden source/link references; `console.py:61–90,99–133` checks negative graph mutations, the inert sibling, actual compiled Swift inputs, linked symbols and bundle inventory. The landing touches no M001 paths. This is scoped Safe evidence only.
- ✅ T004/IF5 — `console.py:45–49` calls the unchanged app readiness producer with fresh scratch before issuing dependent build commands.
- ❌ console.py provisions exclusive fresh caches/derived data/fixtures/scratch, runs current app readiness before build, builds the actual Safe app and package, executes/retains the bounded rendered walkthrough and fails if any required state/control/capture/test is missing. No permission prompts, system events, excluded inputs or VM effects. This command remains valid after native sources are added outside the Safe graph. — found: `console.py:168–171` derives required scenario IDs from the same `Scenarios.swift` list that drives the walkthrough. For example, removing the `disk-short` list entry drops the one-byte disk-shortage case from both execution and expectation; none of the independent checks at lines 172–181 requires it. Likewise lines 157–163 validate only captures present, and lines 174–175 require only empty/loading capture states, not a capture for each required scenario. Exit 0 on the intact product does not establish the missing-case gate.
  fix: In `Laboratory/Verification/console.py`, specify the required scenario IDs and capture milestones independently of the app’s inventory. Compare the recorded checks and captures against them, including a refusal when the disk-short check or its bitmap record is individually absent.

Warnings (non-blocking): none.

## Summary for orchestrator

- blocked findings: T004/AC4, missing-state and missing-capture detection in `Laboratory/Verification/console.py`.
- repeat offenders: none.
- warnings worth a human eye: none. T004 owns no INTENT success criterion.
