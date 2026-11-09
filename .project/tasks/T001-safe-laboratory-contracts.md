---
id: T001
title: Implement inert laboratory authority and exact capacity contracts
wave: 1
deps: []
status: done
agent: build_t001
base: 5ffb692d86928ed93f21b9c7dce0b599a3983538
worktree: null
task_branch: null
files:
  - Laboratory/Package.swift
  - Laboratory/Sources/LabContracts
  - Laboratory/Tests/LabContractsTests
  - Laboratory/Contracts/request-v1.json
  - Laboratory/Contracts/evaluation-v1.json
  - Laboratory/Contracts/baseline-v1.json
  - Laboratory/Verification/readiness.py
  - Laboratory/Verification/contracts.py
---

# T001 — Implement inert laboratory authority and exact capacity contracts

## Context

M2-D01/D03 require separate lab authority, not reuse of SyntheticRuntime tokens. Channel/bootstrap remains low-confidence: this task attacks channel-neutral contracts without constructing VM objects or choosing an unproved guest interface. M2-D02 needs complete per-clone shutdown inventory, and M2-D05 requires explicit model versus native authority. No native criterion is satisfied by these tests.

## Approach

- Build a separate dependency-free Swift package under Laboratory; preserve root Package.swift and every M001 source/inventory. Read existing StrictPlist/Receipt and generation models only as patterns.
- Implement pure typed parsing/evaluation, not merely specification files. No native side-effect adapter, VM/Network/Security import, process-based effect launcher, personal-data scan or entitlement change. Identity fields are distinct, never inferred from names.
- Bind approval/terms/readiness/signature/consent to exact code/configuration/baseline/restore revision, with missing/denied/revoked/unknown and invalidation on change. Fixture approval can only yield modelAllowed, never executable native authority. Independent enrollment provenance remains an unsolved native prerequisite, not a Boolean claiming trust.
- P01–P03: enrollment history outside replaceable guest state; reject wrong clone/run/GUID, empty/unknown GUID, stale endpoint/challenge, replay/rollback, duplicate enrollment, mismatched/substituted key and silent trust overwrite. Explicit replacement requires separately renewed authority and history; no TOFU. Include conditional SSH policy fixtures without opening SSH or selecting it.
- P06/P11: complete inventory must enumerate all writable disks, auxiliary/NVRAM, serialized machine/hardware identity, effective runner/device/channel/network configuration, synthetic account state and enrollment/consent dependencies. Independent clone creation differs from restoring that clone's own baseline.
- Use checked integer byte arithmetic and explicit units, inclusive thresholds, overflow rejection and missing-sample unknown. Separate image minimums, configured resources, actual measured workload/host peaks, allocated/logical bytes, restore media/full copies/staging overlap/logs/caches/results and approved reserve. No guessed GB allocation or rounding before sufficiency comparisons.
- Supply bounded readiness.py used by later verifiers: actual Python/OS/Swift/SDK checks and a tiny compile in fresh scratch; optional app mode checks Xcode. Fail without installation/developer selection/acceptance. No guest/Virtualization readiness is required for pure tests. It exposes `check(mode, scratch)` for mode `swift` or `app`, returning the recorded tool observations or raising a blocked error before build.

## Interface contract

- Laboratory/Package.swift exports LabContracts; public `LabContracts.evaluate(_ request: Data) throws -> Data` accepts request-v1 and returns evaluation-v1; `LabContracts.validateBaseline(_ manifest: Data) throws -> Data` accepts baseline-v1 and returns its validated canonical bytes. The version-1 JSON contracts are committed at Laboratory/Contracts/request-v1.json, Laboratory/Contracts/evaluation-v1.json and Laboratory/Contracts/baseline-v1.json; unknown fields/versions, duplicate keys and invalid types are refused, never defaulted.
- request-v1 has exact top-level keys schemaVersion, evidenceClass, binding, prerequisites, capacity, baseline; evidenceClass is model/static/native; binding has runnerCodeDigest, configurationDigest, baselineDigest, cloneID, hardwareID, runID, challenge, endpointID, peerKeyDigest, enrollmentRevision, syntheticGUIDs; prerequisites has preparation, terms, readiness, signing, consent, connectivity, each with state, configurationDigest, provenance; capacity has unit, availableDisk, requiredDisk, availableRAM, requiredRAM, diskReserve, ramReserve, samplesComplete, supported; baseline is a baseline-v1 object. evaluation-v1 has exact keys schemaVersion, state, reasons, binding; state is blocked/unknown/modelAllowed/nativeUnverified, reasons is a nonempty array of stable diagnostic codes except for modelAllowed, and no SAFE producer can issue native pass or execution authority.
- baseline-v1 has exact keys schemaVersion, cloneID, hardwareID, baselineDigest, configurationDigest, shutdownState, components, enrollmentRevision, consentRevision; shutdownState must be consistentShutdown; each component has role, relativePath, sha256, logicalBytes, allocatedBytes, generation; required roles are writableDisk, auxiliary, machineIdentity, hardwareModel, runnerConfiguration, deviceConfiguration, channelConfiguration, networkConfiguration, syntheticAccounts, enrollmentDependencies, consentDependencies, with every attached writable disk represented. Digests are lowercase SHA256 hex; paths are confined relative regular-file paths; clone identity is never a display name.
- Laboratory/Verification/readiness.py provides `check(mode, scratch)` for mode swift/app; it records bounded actual selected tool/SDK/OS observations and fails blocked before dependent build when unavailable, without install, onboarding, developer selection or terms acceptance. scratch is caller-created exclusive temporary storage, not a repository source path.

## Intent coverage

- None

## Acceptance criteria

1. Dependency-free LabContracts implements strict bounded parser and pure refusal/evaluation with runnable adversarial and positive-control tests; wrong/equal-name identity, empty/unknown GUID, stale endpoint/run, replay/rollback, substituted/changed keys, duplicate enrollment and explicit replacement prerequisites are covered without granting native authority.
2. All approval/terms/readiness/consent/signing prerequisites distinguish missing/denied/revoked/unknown and invalidate affected evidence on configuration/signature/baseline/restore changes. Default connectivity is absent; unauthenticated discovery/marker/hash/fixture consent cannot authorize execution.
3. Exact capacity tests cover one byte below/at/above thresholds, GB/GiB presentation, overflow, unsupported image, incomplete sampling and reserves; shortage never becomes sufficient through rounding. Inventory tests reject missing/mixed-generation components, sibling identity and incomplete shutdown state, with independent-clone semantics.
4. contracts.py provisions fresh bounded scratch/build caches and fixtures from committed sources, runs current no-effects readiness before compiler use, compiles and tests this owned package subset, and records exact source/tool/test/output inventory plus bounded zero forbidden SAFE operations. It fails on skipped tests/reject-all implementations and uses no excluded input or VM/system/network effect. No native pass is emitted.

## Verify

```bash
python3 -B Laboratory/Verification/contracts.py
```

Heavy: no

## Log

- 2026-11-09 — created by planner; SAFE only. Native acceptance and U1–U4 remain unfulfilled.
- 2026-11-09 — coder preflight at HEAD 5ffb692d86928ed93f21b9c7dce0b599a3983538 on gsd-path-task/T001: read isolated AGENTS/WORKFLOW, coder role/template, authoritative INTENT and actual generated intent view; shared interface bullets agree with consuming T002/T004/T005–T007. All product paths are new task-declared paths. Existing StrictPlist, Receipt and SyntheticRuntime generation/authority patterns were read only; no M001 code or suite used as laboratory authority.
- 2026-11-09 — implemented separate dependency-free LabContracts package: bounded integer-only duplicate-refusing JSON parser; exact versioned schemas and canonical baseline validation; exact-bound prerequisite refusal/invalidation; model-only evaluation; external-history enrollment/replacement/replay/rollback model; conditional SSH policy without transport; complete role/disk-set/generation inventory model and independent-clone checks; separate image/configured/measured/logical/allocated byte capacity inputs and checked inclusive arithmetic. Public evaluate/validateBaseline seams are unchanged. Provenance object shape is committed in request-v1.json; it is a claim/reference with full binding, consentRevision and restoreGeneration, never authenticated authority. Stateless evaluate cannot itself prove freshness, enrollment, file hashes or native shutdown: use the separate retained-history/inventory models for synthetic checks; actual native producers and authentication remain unimplemented.
- 2026-11-09 — readiness.check(swift/app, scratch) records selected tools/SDK/OS/Python, hashes and fresh tiny compile/run, blocking without installation/selection/acceptance; swift mode does not demand app/VM readiness. contracts.py snapshots only owned source/test/schema files, extracts exact dependency-free owned declarations from the shared manifest for an isolated subset, uses native SwiftPM backend with two jobs and local bounded caches, and retains verbose command/tool/source/test/output inventories plus reject-all/allow-all red mutations. Native backend deprecation is visible in compiler output; failure on a future unsupported backend remains blocked, not installation/fallback authorization.
- 2026-11-09 — initial selfcheck failed on an extra test parenthesis; generated SwiftPM cache symlinks also exposed an overstrict output-inventory check. Sources/output retained at /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-m002-t001-lu2sjzl1 (no result.json due to that initial inventory exception). Fixed the owned test and inventoried generated scratch-confined symlinks without following them; source symlinks remain refused. Intermediate passing receipts, superseded by current-source verification, remain at padded-m002-t001-90b4dick/result.json and padded-m002-t001-l9h1irdl/result.json under the same approved temporary parent.
- 2026-11-09 — selfcheck Verify `python3 -B Laboratory/Verification/contracts.py` exit 0 on current sources: 13 XCTest tests executed with zero failures/skips; reject-all and allow-all mutations each executed tests and exited 1 as expected; local schema unknown-field controls refused. Actual observations: macOS 27.0.1 build 26A434, Swift 6.4.2, selected MacOSX27.2 SDK; these prove only the bounded pure-tool workload, not guest/native readiness. Retained evidence: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-m002-t001-izcofe_l/result.json SHA256 52f9866f3db881db4b4d87908eb40306f48317c3a18bed19e48813f1537786e4; output-inventory.json SHA256 f69a5b1d1c3bfcb7059df9d5a7aeb5ad08ee67e1f76cadbae5909ca3a307823b; exact retained output 637857133 bytes. Current/reject-all/allow-all output SHA256 respectively da459252db1d47678d697e246c6a1371af62cbd2ad9077f59068ad2e37f9340c / 788077ba7798f32fa9f2180211a2697df7f62ccb1a4acd48f9fe0e7eee1fbcd8 / dfcf75e28ffc5f447babf3152fb5f48642be1282b08795d11601c4fce8e3cadf. Recorded owned subprocess groups remaining: zero. `git diff --check` exited 0. Parent owns independent Verify, acceptance, task status and landing.
- 2026-11-09 — limitations: no VM object/import/adapter, resource provisioning, download/mount/boot, account/service/Keychain/personal input, socket/endpoint, explicit signing/trust/consent mutation, sudo, UI/event/prompt or tool installation/license/developer-selection command was attempted. Zero denied-symbol operations is scoped to the declared pure source/recorded command inventory, not a syscall trace or OS-wide security proof. Fixtures/references/hashes cannot authenticate native provenance; history persistence, actual closure/disk enumeration, measured native capacity, independent bootstrap, consent continuity and all SC1–SC4/U1–U4 native acceptance remain unverified. No Git mutation, sibling/primary write, delegation, existing M001 suite or PLAN project Verify was performed.
- 2026-11-09 — orchestrator Verify (isolate gsd-path-task/T001): pass, exit 0; output tail:
  ```
  T001 retained evidence: /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-m002-t001-v56zcok4
  T001 pass; model/static contracts only; native prerequisites unverified; /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-m002-t001-v56zcok4/result.json
  ```
