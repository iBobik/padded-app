---
id: T001
title: Implement inert laboratory authority and exact capacity contracts
wave: 1
deps: []
status: pending
agent: null
base: null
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
