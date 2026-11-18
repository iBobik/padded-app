# Review — wave 1, cycle 1

Wave verdict: pass
Cycle: 1
Depth: full
Tasks reviewed: 3

## Inspection and evidence boundary

Independent immutable-patch review in the assigned disposable checkout at `35237239de86740c5fa55a3c082704d476f6fa7a`, branch `gsd-path-verify/wave-1-cycle-1`. Only this report is authored. No task/project Verify, build, test, help, app, readiness probe, native effect, staging, commit, ref or worktree mutation was performed.

Each task was judged from its own immutable landing patch and recorded base, not from combined review-HEAD execution:

| Task | Recorded base | Landing | Identity checked |
|---|---|---|---|
| T001 | `5ffb692d86928ed93f21b9c7dce0b599a3983538` | `2d64729a99edbecbd1b78348dd75bf778760559b` | Parent is T003 landing `fcaa175958fd5939293f940f0067a65f8a5dfe23`; every declared product path has identical base/parent tree state, so applying this task-only patch to its recorded base produces the landing blobs. |
| T002 | `347b48c8efc7d179146dc2cbdd971e899230c96b` | `7670eccb030306e0da06a0408dbbcabbbe0d3d1b` | Landing parent equals recorded base. |
| T003 | `5ffb692d86928ed93f21b9c7dce0b599a3983538` | `fcaa175958fd5939293f940f0067a65f8a5dfe23` | Landing parent equals recorded base. |

All product files read from this checkout have blobs identical to their respective landing, except T001's shared `Laboratory/Package.swift`: its original 12-line landing object was inspected directly. T002's isolated manifest diff only adds LabTransactions and its tests; its manifest equals this checkout. All three complete task files are byte-identical to recovery base `9ac430999d0944fb7340ccfb5a3faca7a98cff5e`. Landing task-file diffs change only allowed metadata and append Logs; product changed-path inventories stay within declared files. Historical recovery reviews are not this cycle's approval.

Authoritative execution evidence reused, without replay:

- T001: `.project/tasks/T001-safe-laboratory-contracts.md:73–78`, orchestrator isolated Verify, pass/exit 0, explicitly model/static only.
- T002: `.project/tasks/T002-safe-restoration-evidence.md:83–88`, orchestrator isolated sidecar Verify, pass/exit 0, explicitly SAFE model only.
- T003: `.project/tasks/T003-align-archived-doc-links.md:61–64`, orchestrator isolated Verify, pass/exit 0, 16 checks, receipt SHA256 `5b4f56a1b09751b216e297243f3d5f261d3d3592bdcbfcd1e6a14930da02ed35`.

All original task Logs were read, including failed/interrupted development results; those are not substituted for the orchestrator results. An optional direct read of T001's old external temporary `padded-m002-t001-v56zcok4/result.json` returned FileNotFoundError. Its contents/hashes were therefore not independently revalidated; the committed orchestrator output above is the authorized execution record.

Approved INTENT C8 gives the historical C7 proposal wording its approved meaning (`INTENT.md:147`). The current Apple/product-wire-v2 branch does not change these frozen channel-neutral support contracts: PLAN preserves them at lines 20–23, 55–69 and 153–158; milestone SYNTHESIS preserves model/native separation and recovery at lines 19–33. No unimplemented Apple, UI, live, native or physical task is accepted here. Charter vetoes, VM deferral, credential/effect gates and full later acceptance remain binding.

## T001 — Implement inert laboratory authority and exact capacity contracts: pass

- ✅ T001/AC1 — `StrictJSON.swift:13–135` implements bounded duplicate-refusing integer JSON; `LabContracts.swift:3–32,84–147` implements typed pure evaluation; `Enrollment.swift:16–64` implements explicit retained-history model checks. `ContractTests.swift:21–72,183–256` contains positive controls and wrong/equal-name clone, GUID, stale run/endpoint/challenge, replay/rollback, key substitution, duplicate and replacement cases. Recorded T001 isolated Verify passed; `contracts.py:204–264` requires actual execution of all 13 tests and failing reject-all/allow-all mutations.
- ✅ T001/AC2 — `LabContracts.swift:103–126` distinguishes prerequisite states, requires accepted provenance and compares complete binding, consent revision and restore generation; lines 140–145 never grant native authority. `ContractTests.swift:74–104` checks every missing/denied/revoked/unknown prerequisite and binding/configuration/restore invalidation; `Fixtures.swift:40–49` supplies absent default connectivity. Fixture/reference equality is not authenticated native consent or enrollment.
- ✅ T001/AC3 — `Capacity.swift:5–65` uses checked UInt64 conversion/sums, separate minimum/configured/measured/inventory/reserve quantities and inclusive byte comparisons. `ContractTests.swift:106–165` covers below/at/above, GB/GiB, overflow, unsupported/incomplete samples, reserves, every role, extra disks, mixed generation, shutdown and sibling refusal; lines 230–242 check independent clone identities/namespaces. Recorded T001 isolated Verify passed.
- ✅ T001/AC4 — `contracts.py:117–202` snapshots only owned inputs, checks dependency-free subset declarations and bounded denied-symbol inventory, then invokes current readiness before compiler work. Lines 204–294 require executed tests, red mutations, local schemas and exact source/tool/output inventories, with nonzero failure. `readiness.py:57–147` confines environment/probe writes to fresh scratch; no install, selection or terms-acceptance command exists. Recorded isolated Verify passed and reports no native prerequisite acceptance.
- ✅ T001/IF1 — Original landing `Laboratory/Package.swift:4–12` exports only LabContracts with no dependency; `LabContracts.swift:84–96` provides the exact public Data seams. Committed request/evaluation/baseline schemas and `StrictJSON.swift:26–51,78–115` enforce exact keys, versions/types, decoded duplicate refusal and canonical output. `ContractTests.swift:21–72` supplies positive and malformed controls.
- ✅ T001/IF2 — `request-v1.json:6–92` and `LabContracts.swift:10–27,95–145` contain the exact request/binding/prerequisite/capacity fields and evidence classes. `evaluation-v1.json:6–17` and evaluator lines 140–145 restrict output keys/states/reasons; static/native claims remain nativeUnverified, never execution authority.
- ✅ T001/IF3 — `baseline-v1.json:7–39` and `LabContracts.swift:34–81` enforce the exact baseline/component keys, consistentShutdown, complete required roles, unique confined paths, lowercase SHA256, coherent generation and clone/hardware binding. `validateInventory` checks independently supplied effective writable disks; it does not pretend pure JSON observes native files or shutdown. Positive/missing/sibling/extra-disk cases are in `ContractTests.swift:145–180`.
- ✅ T001/IF4 — `readiness.py:74–147` exposes exact swift/app modes, records actual Python/OS/selected tools/SDK and scratch compile/run, checks app onboarding only in app mode, and raises Blocked before dependent builds on failure. Lines 78–86 require caller-created empty owned external scratch. Recorded T001 Verify passed through this readiness call, not a native-readiness claim.

Warnings (non-blocking):
- External temporary T001 receipt unavailable as noted above; committed isolated Verify output is reused, not reconstructed by assertion or rerun.
- SAFE symbol inventories and installed-tool receipts are bounded evidence, not syscall tracing or whole-OS safety. Native enrollment, measured VM capacity and signing/consent acceptance remain unverified.

Contract violations (blocking):
- None.

## T002 — Implement complete synthetic restore retention and evidence validation: pass

- ✅ T002/AC1 — `LabTransactions.swift:125–296` implements actual full-file closure validation/copies, staging, retained results before publication, replay/revision renewal, six journal boundaries and idempotent recovery. `TransactionTests.swift:18–179,407–420` exercises repeated restore, every component missing/mismatched, extra disk, sibling/collision, rollback/renewal, every capture/restore boundary, retention failure and preserved red/prior state. Recorded T002 isolated Verify passed; these are small synthetic files, not VM artifacts.
- ✅ T002/AC2 — `ConfinedStore.swift:117–166` uses exclusive append-only creates and real flock; `LabTransactions.swift:67–90,298–333` separates clone/run namespaces, preserves incomplete discovery and tests contention without fabricated success. `TransactionTests.swift:168–238` checks finalized bytes/no overwrite, actual same-clone refusal and independent concurrent clones with divergent writable state; positive controls prevent reject-all acceptance. Recorded T002 isolated Verify passed.
- ✅ T002/AC3 — `Value.swift:23–122`, `Evidence.swift:57–238` and `ConfinedStore.swift:19–115` enforce bounded strict UTF8/JSON, complete cases/connectivity branches, binding/class/ref/hash/length closure and no-follow regular-file/alias/race checks. `TransactionTests.swift:240–405` covers consistent-but-unauthenticated native claims, omitted/duplicate cases and all six controls, malformed/truncated/oversized input, symlinks/hardlinks/aliases/read replacement, integrity and nonsecret sentinel leakage. Native remains nativeUnverified; complete parser-positive model claims remain model. Recorded T002 isolated Verify passed.
- ✅ T002/AC4 — `transactions.py:46–90` creates fresh isolated inputs/caches and calls readiness before compilation; lines 92–179 require all 18 executed owned tests, current/red/interrupted receipts, exact required-case/schema checks and zero sentinel leakage in published results/diagnostics. Lines 180–198 invoke T001 regression exactly once for the shared manifest and require its successful recorded closure; lines 199–227 inventory tools/output and return nonzero on missing work. Recorded T002 isolated Verify passed, with no VM/network/account/service/Keychain/signing/consent effect introduced.
- ✅ T002/IF1 — T002's isolated `Package.swift` diff additively preserves the exact LabContracts product/target/test declarations and leaves its source and three schemas unchanged. `LabContracts.swift:84–147` retains both public seams and strict refusals; the recorded T002 Verify includes the wrapper-required T001 regression.
- ✅ T002/IF2 — Unchanged `baseline-v1.json:7–39` and `LabContracts.swift:34–81` retain exact keys, complete role/disk and shutdown/identity/generation rules. T002 consumes them directly (`LabTransactions.swift:169–186,347–376`) and validates actual bounded synthetic closure hashes/allocated counts and sibling component identity rather than treating display names as identity.
- ✅ T002/IF3 — T002 landing manifest exports LabTransactions; `LabTransactions.swift:46–65` implements the exact public runModel/validateEvidence signatures, delegates complete synthetic operations and returns evaluation-v1. `ConfinedStore.swift:13–29` requires explicit confined approved external root; no implicit home/persistent native store exists. `Evidence.swift:139–148` never authenticates native provenance.
- ✅ T002/IF4 — `evidence-v1.json:6–61` declares the exact envelope/provenance/case/file/retention fields. `Evidence.swift:26–53,57–148` implements them, requires the full laboratory-v1 case set plus enabled network cases/controls and prevents native promotion. `LabTransactions.swift:10–25,189–280` keeps finalized results/journals outside replaceable active generations and exclusively created. No hash/reference is treated as authenticated provenance.
- ✅ T002/IF5 — T002 leaves `readiness.py` byte-identical to T001; `transactions.py:89–90` calls check(swift, fresh scratch) before compiler work. The unchanged swift/app contract and blocked/no-install behavior are checked at `readiness.py:74–147`; the authoritative T002 isolated Verify passed.
- ✅ T002/IF6 — `LabTransactions.swift:3–44,345–376` strictly accepts only schemaVersion/operation/request/interruptionPoint, embeds unchanged request-v1 and rejects unsupported combinations/native/static/enabled-connectivity requests before storage mutation. All five operations, stable journal identifiers and bounded relative baseline/active/staging/results layout are documented in its owned `README.md:7–58`; `TransactionTests.swift:8–16,125–146` covers refusal and every supported interruption/recovery path. T004 receives a documented synthetic convention, not caller-selected external filesystem paths.

Warnings (non-blocking):
- Advisory locks/read race checks do not claim protection against arbitrary malicious same-UID access. Scratch retention and synthetic fsync/rename observations do not establish native crash durability or a persistent laboratory store (`README.md:23–25,78–82`).
- Required native cases deliberately remain unobserved in generated model receipts; this is correct support behavior, not SC1–SC4 acceptance or a new failed native AC.

Contract violations (blocking):
- None.

## T003 — Align three approved historical research links with the M001 archive: pass

- ✅ T003/AC1 — Isolated landing diff changes only the candidate-audit stack target at `docs/candidate-audit.md:7` to the M001 archive; revision/hash/limitations/blocker prose remains byte-identical. The target is an existing regular non-symlink report, byte-identical to recorded base. Recorded T003 isolated Verify passed.
- ✅ T003/AC2 — Isolated diff changes only three foundation citation locations at `docs/foundation-contracts.md:7–8`, preserving labels, original T001/T003 context, contract prose and pins. The archived capability-map/pitfalls/stack reports are regular non-symlink files unchanged from base. Recorded T003 isolated Verify passed.
- ✅ T003/AC3 — Isolated diff changes only stack/domain targets at `docs/native-proof-gates.md:5–6`; active CHARTER/program SYNTHESIS links and every native gate remain unchanged. All four referenced archive reports were statically checked regular/non-symlink and byte-identical to base; no archive is in any task landing's changed-path list.
- ✅ T003/AC4 — `doc_links.py:21–35,48–60,95–114,125–215` checks the three exact claims and regular targets against the pinned Git base, permits only six approved location replacements, verifies unchanged archive bytes and active program links, and retains a fresh bounded stdlib-only receipt. Missing fixes, non-location changes and missing/directory/traversal/symlink targets are negative controls; failure returns nonzero. Recorded orchestrator isolated output at task Log lines 61–64 reports pass, exit 0 and 16 checks. No product/compiler/full-suite execution is present.

Interface contract: None, as recorded in the task; no numbered interface claims apply.

Warnings (non-blocking):
- None.

Contract violations (blocking):
- None.

## Summary for orchestrator

- blocked findings: 0.
- repeat offenders: none.
- warnings worth a human eye: the old external T001 scratch receipt is absent; its committed isolated Verify output remains the evidence used. All SAFE/native and scratch-retention limitations above remain unchanged.
- ownership checked: all three tasks explicitly own None under Intent coverage; PLAN assigns SC1–SC4 to T011, SC5 to T005 and SC6 to T008 (`PLAN.md:130–149`). Accordingly no SC coverage verdict is emitted for this wave.
- C7/v2 compatibility: reviewed only for preservation of these unchanged support contracts. No native/real/physical proof, account credential use, service/account/ACL mutation, VM preparation, transport/engine acceptance or T005 recovery acceptance follows from this pass.
- collection: parent owns structural validation, transfer, lifecycle retirement/model release and checkpoint. No phase/state/runtime/metadata edits or Git staging were made.
