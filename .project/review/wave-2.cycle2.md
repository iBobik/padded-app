# Review — wave 2, cycle 2

Wave verdict: pass
Cycle: 2
Depth: full
Tasks reviewed: 2

Inspection mode: immutable patches. The parents of `f4f6075` and `921cc3d` match their recorded bases `8d7bff2` and `682c3d2`. The original verifier blob was unchanged between the original landing and the repair base. The reviewed app, project, walkthrough and scope checker match the original landing; the repaired verifier matches `921cc3d`. Both task Logs match their landings. The only product change in the repair is `Laboratory/Verification/console.py`. Evidence is the recorded isolated Verify for each landing; no replay.

## T004 — Deliver the real inert Laboratory runner console and own-view walkthrough: pass

- ✅ T004/AC1, T004/IF1, T004/IF2, T004/IF6 — The separate unsigned Safe scheme, producer-backed scenarios and disabled native controls are unchanged. The original task Log records an isolated rendered walkthrough pass, explicitly model-only/native-unverified.
- ✅ T004/AC2, T004/IF3, T004/IF4, T004/IF7 — The unchanged controller calls the transaction and evidence producers under explicit synthetic roots. The own-view walkthrough clicks real controls, captures the window content and checks restore, repeat, separate clone namespaces, interruption and red-result discovery. The repair keeps the bitmap, action and executable checks and requires the recorded milestones.
- ✅ T004/AC3 — The original Safe source/build/link/output checks, negative graph probes and inert sibling control are unchanged; the repair adds only in-memory record comparisons. Neither landing changes M001.
- ✅ T004/IF5, T004/AC4 — Both isolated task Logs record exit 0. Fresh scratch, readiness before build, package and Safe app builds, and retained current and deliberate-red walkthrough checks remain in the verifier. The linked repair now rejects absent required checks and captures independently of the app inventory, as detailed below.

Warnings (non-blocking): none.

## T015 — Detect missing required console scenarios and captures independently: pass

- ✅ T015/AC1 — At `921cc3d`, `Laboratory/Verification/console.py:23–80` specifies 46 scenario IDs, seven further observations and 125 capture milestones including repeated loading captures. It checks the intact records, then removes only `scenario:disk-short` from checks and only `scenario-disk-short` from captures in separate controls. Acceptance of either omission or a diagnostic other than its exact missing-record reason fails the run. Both controls are mandatory on the positive path at lines 229–230. The T015 task Log and `.project/build/T015-repair-evidence.json` record isolated exit 0 for this landing. The patch removes only the producer-derived expectation; existing build and evidence gates remain.

Warnings (non-blocking): none.

## Fixed since last cycle

- T004/AC4 — Confirmed fixed by `921cc3d`. The repair receipt links the cycle 1 finding to T015's isolated pass. Removing the one-byte disk-shortage scenario from the producer can no longer remove it from verifier expectations; its missing check and missing capture have distinct, verified refusals. No regression found in affected walkthrough checks.

## Summary for orchestrator

- blocked findings: none.
- repeat offenders: none.
- warnings worth a human eye: none. Neither task owns an INTENT success criterion; the pass covers the Safe console only.
