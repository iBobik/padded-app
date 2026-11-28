# Review — wave 2, cycle 1

Wave verdict: pass
Cycle: 1
Depth: full
Tasks reviewed: 2

Inspection mode: immutable patches. The parents of `f4f6075` and `921cc3d` match the recorded task bases `8d7bff2` and `682c3d2`, respectively. Product evidence below comes from those objects and the corresponding orchestrator Verify logs. Each landing changes only its declared product files and its own task metadata/log.

## T004 — Deliver the real inert Laboratory runner console and own-view walkthrough: pass

- ✅ T004/AC1, T004/IF6 — At `f4f6075`, `PaddedLaboratorySafe` builds a separate unsigned app with bundle ID `io.padded.laboratory.safe`. `ConsoleController.swift` opens the runner window and routes its controls to evaluation, transactions and discovery. The recorded isolated Verify exited 0; its success path requires actual executable identity, empty/loading renders, disabled native controls, and visible native-unverified labels.
- ✅ T004/IF1, T004/IF2 — `Scenarios.swift` changes the synthetic request and calls the unchanged `LabContracts.evaluate`; the walkthrough checks returned states and diagnostic reasons for positive, refused and malformed cases. The landing leaves the package, public entry points and versioned schemas untouched.
- ✅ T004/IF3, T004/IF4, T004/IF7 — `SyntheticConfiguration.swift` constructs the four-field transaction envelope. `ConsoleController.swift` passes explicit clone scratch roots to `runModel` and validates evidence against its root. The walkthrough checks omission refusal, distinct clone bytes, retained file hashes and rediscovery of prior failures; the capture control requires an unknown receipt after model capture. No producer or evidence schema changed.
- ✅ T004/AC2 — `OwnViewWalkthrough.swift` checks hit testing and the action count across `performClick`, then captures the visible window content with `cacheDisplay`. Assertions cover scenario reasons, all 12 components before and after both restores, independent clones, contention, interrupted retention/restore and a new window rediscovering three prior failures and two interrupted snapshots. The successful Verify also requires hashed bitmap files and both deliberately incorrect app modes to fail rendered checks.
- ✅ T004/AC3 — `safe_scope.py` checks the scheme, target phases, package products, source imports, signing settings and forbidden symbols. `console.py` compares actual compiler inputs, inspects direct links and the built bundle, and requires prohibited graph changes to be rejected while an unreachable sibling leaves the Safe graph unchanged. This evidence covers the declared graph only; no M001 files changed.
- ✅ T004/IF5, T004/AC4 — `console.py` creates exclusive scratch and checks app readiness before building the app and package with isolated build paths. It verifies the executed binary, action set, bitmap bytes and retained evidence. For the historically missing coverage gate, `.project/build/T015-repair-evidence.json` binds the repair to `921cc3d`. That patch independently enumerates expectations and checks both disk-short omissions (below). T015's orchestrator Verify exited 0 with `T004 pass; model-only/native-unverified`.

Warnings (non-blocking): none.

Contract violations (blocking): none.

## T015 — Detect missing required console scenarios and captures independently: pass

- ✅ T015/AC1 — At `921cc3d`, `console.py:23–80` specifies 46 scenario IDs independently of `Scenarios.swift`, requires seven other observations, and checks the exact multiplicities of 125 named captures. The intact records must pass before the verifier removes only `scenario:disk-short` from checks and, separately, only `scenario-disk-short` from captures. Each control requires its own exact missing-record diagnostic; acceptance or a different reason fails Verify. The diff preserves the build, bitmap hash, visibility, action and scope checks. The isolated T015 Log records exit 0.

Warnings (non-blocking): none.

Contract violations (blocking): none.

## Summary for orchestrator

- Blocked findings: none. T015 resolves the T004/AC4 missing-case finding.
- Repeat offenders: none.
- Warnings worth a human eye: none. Neither task owns a native success criterion.
