# Review — wave 1, cycle 1

Wave verdict: pass
Cycle: 1
Depth: full
Tasks reviewed: 3

## Inspection and evidence boundary

Immutable-patch review in the assigned sidecar at `0232882b761df90b281553f681857ab727d909cf`. No Verify, product command, contact, native effect, or Git mutation. The retained e7972e55 recovery review was read for context, not used as a verdict.

| Task | Recorded base | Landing | Identity |
|---|---|---|---|
| T001 | `5ffb692d86928ed93f21b9c7dce0b599a3983538` | `2d64729a99edbecbd1b78348dd75bf778760559b` | Parent is T003 landing; base-to-parent diff is empty for every T001 product path, so the isolated task patch produces the same blobs. The original manifest was judged directly from the landing, not the later shared manifest. |
| T002 | `347b48c8efc7d179146dc2cbdd971e899230c96b` | `7670eccb030306e0da06a0408dbbcabbbe0d3d1b` | Parent equals base. Manifest and declared product paths match the landing at review HEAD. |
| T003 | `5ffb692d86928ed93f21b9c7dce0b599a3983538` | `fcaa175958fd5939293f940f0067a65f8a5dfe23` | Parent equals base. All four declared product files, including `doc_links.py`, match the landing at review HEAD. |

All other T001 product files match its landing. The three task files are unchanged from the C10 recovery base. Each landing's changed paths are task-declared files plus its own task file; task-file edits are dispatch/landing metadata and append-only Logs. No M001 archived path changed. The authoritative isolated records are T001 Log lines 73–77 (exit 0, model/static only), T002 Log lines 83–87 (exit 0, SAFE model only), and T003 Log lines 61–64 (exit 0, 16 checks); T002 and T003 are also present in the tracked Verify ledger. No external scratch receipt was needed or replayed.

## T001 — Implement inert laboratory authority and exact capacity contracts: pass

- ✅ T001/AC1 — `StrictJSON.swift:44–115` bounds parsing and refuses decoded duplicate keys; `LabContracts.swift:84–147` evaluates without effects; `Enrollment.swift:16–64` compares separately supplied binding and retained history. `ContractTests.swift:21–72,183–256` exercises positive, wrong/equal-name identity, GUID, stale run/endpoint/challenge, replay/rollback, key change, duplicate and explicit replacement cases. Isolated Verify passed.
- ✅ T001/AC2 — `LabContracts.swift:103–126,140–147` distinguishes missing/denied/revoked/unknown and checks configuration, full provenance binding, consent revision and restore generation; fixture claims cannot grant native execution. `ContractTests.swift:74–104` exercises refusal and stale evidence; `Fixtures.swift:40–49` sets the disconnected default.
- ✅ T001/AC3 — `Capacity.swift:5–65` uses checked byte arithmetic, different GB/GiB units, separate inventory/measurement/reserve quantities and inclusive comparisons. `ContractTests.swift:106–180,230–242` covers threshold neighbors, unsupported/incomplete/overflow cases, reserves, missing roles or disks, generation/shutdown/identity refusal and independent clones.
- ✅ T001/AC4 — `contracts.py:117–202,204–294` snapshots the owned subset, confines build/cache outputs, checks readiness before compiling the package, requires all 13 named tests with no skips and executed red mutations, and retains tool/source/output inventories and a bounded denied-symbol count. The isolated pass identifies model/static evidence, not native readiness or permission.
- ✅ T001/IF1 — Original `Laboratory/Package.swift:4–12` exports the dependency-free LabContracts product. `LabContracts.swift:84–96` implements the two exact Data seams; the three committed versioned schemas and `StrictJSON.swift:26–51,78–115` cover exact fields, canonical output and malformed/duplicate/type rejection.
- ✅ T001/IF2 — `request-v1.json:6–92`, `evaluation-v1.json:6–17` and `LabContracts.swift:95–147` specify the required request/binding/prerequisite/capacity and evaluation fields, explicit states and stable reasons. Only the model path can yield `modelAllowed`; static/native claims cannot issue native authority.
- ✅ T001/IF3 — `baseline-v1.json:7–39` and `LabContracts.swift:34–81` enforce the schema, required roles, consistent shutdown claim, digests, confined paths, coherent generation and exact clone/hardware identity. The independently supplied disk set is checked for exact coverage; the pure interface does not claim to inspect actual attachments or file types.
- ✅ T001/IF4 — `readiness.py:74–147` exposes `check(mode, scratch)` for Swift or app, requires fresh owned external scratch, records Python, OS, selected tools/SDK and the bounded compile, and blocks on unavailable tools without install, onboarding, selection or terms acceptance.

## T002 — Implement complete synthetic restore retention and evidence validation: pass

- ✅ T002/AC1 — `LabTransactions.swift:125–296` checks complete closure and identity, stages real full-file copies, retains evidence before pointer publication and supports recovery from all six documented interruption boundaries. `TransactionTests.swift:18–179,407–420` covers capture/repeat, each absent or mismatched component, sibling/collision, rollback and renewal, retention refusal and preserved prior/red evidence. Isolated Verify passed for synthetic files only.
- ✅ T002/AC2 — `ConfinedStore.swift:114–166` uses exclusive creates and real flock; `LabTransactions.swift:67–90,298–333` separates clone and run namespaces and reports incomplete discovery. `TransactionTests.swift:168–238` checks append-only final bytes, real same-clone contention and simultaneous distinct writable states with positive controls.
- ✅ T002/AC3 — `Value.swift:23–105`, `ConfinedStore.swift:39–113` and `Evidence.swift:57–148` enforce bounded parsing, descriptor-relative no-follow file access with identity rechecks, reference/hash/length closure, complete cases and enabled-connectivity controls. `TransactionTests.swift:240–405` exercises malformed inputs, omitted or duplicate cases, missing connectivity controls, symlink/alias/race refusal, integrity, native claim non-promotion and nonsecret sentinel checks. The recorded pass is SAFE model evidence only.
- ✅ T002/AC4 — `transactions.py:46–90,92–198,199–227` isolates sources/caches, performs T001 readiness first, requires all 18 named tests and expected-red controls, checks retained interrupted and red receipts and sentinel absence, runs the T001 shared-manifest regression once, and records hashes/output with failure on missing work. The isolated wrapper passed. The verifier adds no native or excluded input/effect path.
- ✅ T002/IF1 — The isolated manifest patch adds LabTransactions and its tests, preserving the LabContracts product/target/test declarations. Its two public Data seams and exact schemas are unchanged; the isolated T002 wrapper's pass includes the required T001 regression.
- ✅ T002/IF2 — The T001 baseline schema and checks remain unchanged. `LabTransactions.swift:169–186,347–376` consumes the exact format and verifies the actual bounded synthetic inventory, allocated and logical counts, SHA256, component role and clone identity.
- ✅ T002/IF3 — `Laboratory/Package.swift:7–14` and `LabTransactions.swift:46–65` provide the exported library and both public Data/URL seams. `ConfinedStore.swift:13–29` requires explicit confined external scratch; `Evidence.swift:139–148` prevents native promotion.
- ✅ T002/IF4 — `evidence-v1.json:6–61` and `Evidence.swift:26–148` define the envelope, binding/provenance, case/file sets, interruption, completeness and retention states. The fixed case inventory and conditional controls are enforced; hashes do not authenticate a producer. `LabTransactions.swift:189–280` retains results outside the replaceable active state via exclusive writes.
- ✅ T002/IF5 — Shared `readiness.py` is unchanged; `transactions.py:89–90` calls `check('swift', ready_path)` on fresh scratch before compilation. The input isolation and blocked/no-install semantics are those checked for T001.
- ✅ T002/IF6 — `LabTransactions.swift:3–44,345–376` requires the exact transaction envelope, permits the five documented operations, checks supported boundary combinations and unchanged request-v1, and refuses non-model or enabled-connectivity requests before mutation. `LabTransactions/README.md:7–58` defines the stable boundaries and relative layout consumed by T004.

## T003 — Align three approved historical research links with the M001 archive: pass

- ✅ T003/AC1 — The landing changes only the stack target at `docs/candidate-audit.md:7`. The report is a regular archived blob unchanged from base; candidate pins, limitations and blockers are unchanged.
- ✅ T003/AC2 — The three changes at `docs/foundation-contracts.md:7–8` add archive destinations to the existing citation labels. The capability-map, pitfalls and stack targets are regular archived blobs unchanged from base. T001/T003 context, contract claims, pins and runtime files are untouched.
- ✅ T003/AC3 — Only stack/domain destinations change at `docs/native-proof-gates.md:5–6`. The active charter and synthesis links, gate prose and all archive blobs remain unchanged.
- ✅ T003/AC4 — `doc_links.py:21–35,48–84,95–114,125–215` checks the six exact replacements and existing regular targets against the pinned base, rejects missing fixes, prose drift and unsafe targets, and retains a bounded standard-library receipt with nonzero failure. The isolated record reports 16 checks and exit 0; the script contains no product, compiler or full-suite invocation.

## Summary for orchestrator

- Blocked findings: none. Repeat offenders: none.
- The C10 change concerns later SC6 work, not these preserved contracts. `PLAN.md:136–153` assigns no success criterion to wave 1; this report does not accept any native runner, live Product client, or later effect.
- Bounded source/command inventories are not syscall traces. Synthetic restore and retention are not native crash-durability or authenticated enrollment evidence.
