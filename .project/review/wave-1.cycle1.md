# Review — wave 1, cycle 1

Wave verdict: pass
Cycle: 1
Depth: full
Tasks reviewed: 3

Inspection mode: immutable patches, in the assigned sidecar. Product evidence below comes from landing objects, not the combined checkout. T002 and T003 landing parents equal their recorded bases. T001's landing parent is `fcaa175`; its tree compared with `5ffb692` has no differences on any T001 product path, so applying the landing delta to that base yields identical product blobs. Each patch changed only declared product files and its task's dispatch metadata and appended Log. Verify results below are the recorded orchestrator runs.

## T001 — Implement inert laboratory authority and exact capacity contracts: pass

- ✅ T001/AC1, T001/IF1 — `2d64729` exports LabContracts without package dependencies. StrictJSON and the three v1 schemas accompany the public canonical evaluation and baseline seams. ContractTests pairs valid requests with malformed/duplicate keys, wrong identities, stale run/endpoint, substituted keys, rollback and replacement history cases. The isolated Verify in the task Log at line 73 exited 0.
- ✅ T001/AC2, T001/IF2 — `LabContracts.swift:95–145` checks exact request and prerequisite fields, configuration, full prior binding, consent revision and restore generation. Missing, denied, revoked and unknown prerequisites retain distinct reasons; absent connectivity does not require discovery. Only model evidence can return `modelAllowed`; valid native claims return `nativeUnverified`.
- ✅ T001/AC3, T001/IF3 — `LabContracts.swift:35–90,129–141` checks baseline roles, attachment inventory and identity, then compares integer bytes against reserve-inclusive thresholds with overflow detection. ContractTests exercises mixed generations, missing disks, sibling restores, regular path claims, display units, threshold neighbors, incomplete samples and unsupported capacity.
- ✅ T001/AC4, T001/IF4 — `readiness.py:check(mode, scratch)` probes the selected tools and compiler in scratch; `contracts.py` snapshots declared inputs, checks imports and inventories outputs. Its success path requires named tests without skips and executed failures of both forced-state variants (`contracts.py:214–264`). The recorded output explicitly limits the result to model/static contracts.

Warnings (non-blocking): none.

## T002 — Implement complete synthetic restore retention and evidence validation: pass

- ✅ T002/AC1, T002/IF6 — `7670ecc:Laboratory/Sources/LabTransactions/LabTransactions.swift:44–59` parses the operation before opening the store and dispatches under a clone lock. README documents the relative layout and interruption points. TransactionTests exercises capture and repeated restore, per-component absence/mismatch, sibling collision, rollback/renewal, interruption at each boundary and retention failure with prior state preserved. The isolated Verify at task Log line 83 exited 0, SAFE model only.
- ✅ T002/AC2, T002/IF3 — The additive LabTransactions library exposes `runModel` and `validateEvidence` with explicit roots (`LabTransactions.swift:46–65`). Tests exercise actual competing opens and distinct concurrent clones, discovery after interruption and non-overwrite of red results. The forced reject-all validator must fail the valid model control.
- ✅ T002/AC3, T002/IF4 — The evidence schema and required-case inventory are checked against `Evidence.swift` and TransactionTests. Tests remove mandatory cases, duplicate them, vary connectivity, corrupt hashes/lengths and submit malformed envelopes, unsafe paths, races and forged evidence. `transactions.py:159–173` checks generated sentinel absence in emitted results and diagnostics and requires both deliberately broken validators to fail. A complete native-labelled envelope cannot establish provenance.
- ✅ T002/IF1, T002/IF2 — Compared T001 and T002 landing objects: LabContracts source and the request, baseline and evaluation schemas are identical. T002 retains the manifest export, consumes unchanged request/baseline validation and compares actual component paths with the expected inventory (`LabTransactions.swift:171–172`).
- ✅ T002/AC4, T002/IF5 — T001 readiness is blob-identical. `transactions.py` copies declared sources to fresh scratch, checks readiness, runs the named transaction tests, validates retained evidence and runs the shared-manifest contracts regression. Lines 176–182 require a successful bounded predecessor exit. The recorded pass covers this synthetic workload only.

Warnings (non-blocking): none.

## T003 — Align three approved historical research links with the M001 archive: pass

- ✅ T003/AC1 — `5ffb692..fcaa175`, `docs/candidate-audit.md`: only the historical stack destination changed. Its archived report is a regular Git blob; candidate revisions and blockers are unchanged.
- ✅ T003/AC2 — The foundation diff links capability-map, pitfalls and stack to regular archived blobs while preserving their labels and surrounding contract text.
- ✅ T003/AC3 — The native-proof diff replaces only the stack and domain destinations. The domain report exists in the landing tree; active charter/synthesis links and native gates are unchanged. No archive path appears in the patch.
- ✅ T003/AC4 — `doc_links.py` compares exact approved replacements against base content and archived bytes. It rejects a missing replacement at each citation, non-location edits and invalid target types. Task Log line 61 records the isolated exit 0, 16 checks and receipt SHA-256 `5b4f56a1b09751b216e297243f3d5f261d3d3592bdcbfcd1e6a14930da02ed35`.

Warnings (non-blocking): none.

## Summary for orchestrator

- blocked findings: none.
- repeat offenders: none.
- warnings worth a human eye: none. Wave 1 owns no INTENT success criterion; these results confer no native acceptance.
