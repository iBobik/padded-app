---
id: T010
title: Prove complete per-clone native restoration and persistent evidence recovery
wave: 8
deps: [T001, T002, T009]
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Laboratory/NativeRunner.xcodeproj
  - Laboratory/Sources/LabNativeRecovery
  - Laboratory/Tests/NativeRecovery
  - Laboratory/Verification/native_recovery.py
---

# T010 — Prove complete per-clone native restoration and persistent evidence recovery

## Context

M2-D02 selects ordinary independent per-clone writable disks with a complete pinned consistently shut-down baseline for each clone's own identity. M2-D04 retains finalized redacted evidence in a dedicated approved persistent store outside replaceable guest state and disposable verification scratch. T002's transactions are tested synthetic behavior, not native durability; T009 must first prove actual supported authenticated boot/channel and bounded capacity feasibility. This task supplies native recovery observations consumed by T011 final console acceptance, but does not independently claim full SC3 surface completion.

## Approach

- Native pre-dispatch checkpoint remains mandatory for this exact experiment, restore location/budget/two-clone instance inventory, signing/consent effects and fresh evidence. Require T009 supported result with verified references, not only done status. Failure/configuration mismatch stops native effects; no approval discovery by launch.
- Use T001 complete role inventory and T002 staged retention/journal semantics. Capture all writable attachments, auxiliary/NVRAM, machine/hardware identity, effective runner/device/network/channel configuration, synthetic account state and enrollment/consent dependencies from a consistently shut-down guest. Account/key identities must be independent across clones, not only machine IDs. Pin hashes/generations and refuse missing/mixed-generation closure before readiness.
- Compile LabNativeRecovery as a public Swift namespace directly in NativeRunner.xcodeproj; add only owned source wiring, preserving the frozen Safe graph and T009 launch behavior. No native package dependency or unimplemented future target is introduced.
- Ordinary full independent copies/staging must actually fit approved measured capacity; include result growth and interruption overlap. Do not silently adopt overlays, memory save, share mutable files, drop concurrency or omit components. A failure returns evidence for redecision.
- Retain/redact/validate complete referenced evidence before reset; exclusive clone/run namespaces, append-only finalized results, staged publication and recovery journal preserve last usable state and previous red/interrupted results. Fail retention blocks replacement. Persistent result location/capacity is U1-approved; scratch lifetime is not persistence/backup, and no deletion/expiry policy is invented.
- Test actual process/guest interruption at transaction boundaries within approved effects, recover journal and rediscover results after relaunch. Respect changed configuration/signature/restore invalidation and fresh enrollment/run binding. Do not restore copied TCC state or use sibling identity as replacement.
- No host accounts/services/helper/Keychain/sudo, personal home/credentials, passthrough or networking. Actual guest-side synthetic account setup occurs only within approved bootstrap/effects; broad domain lifecycle remains M005.

## Interface contract

- Laboratory/Package.swift exports LabContracts; public `LabContracts.evaluate(_ request: Data) throws -> Data` accepts request-v1 and returns evaluation-v1; `LabContracts.validateBaseline(_ manifest: Data) throws -> Data` accepts baseline-v1 and returns its validated canonical bytes. The version-1 JSON contracts are committed at Laboratory/Contracts/request-v1.json, Laboratory/Contracts/evaluation-v1.json and Laboratory/Contracts/baseline-v1.json; unknown fields/versions, duplicate keys and invalid types are refused, never defaulted.
- baseline-v1 has exact keys schemaVersion, cloneID, hardwareID, baselineDigest, configurationDigest, shutdownState, components, enrollmentRevision, consentRevision; shutdownState must be consistentShutdown; each component has role, relativePath, sha256, logicalBytes, allocatedBytes, generation; required roles are writableDisk, auxiliary, machineIdentity, hardwareModel, runnerConfiguration, deviceConfiguration, channelConfiguration, networkConfiguration, syntheticAccounts, enrollmentDependencies, consentDependencies, with every attached writable disk represented. Digests are lowercase SHA256 hex; paths are confined relative regular-file paths; clone identity is never a display name.
- Laboratory/Package.swift exports LabTransactions; public `LabTransactions.runModel(_ request: Data, scratch: URL) throws -> Data` returns evidence-v1 from complete synthetic restore/retention operations; public `LabTransactions.validateEvidence(_ envelope: Data, root: URL) throws -> Data` returns evaluation-v1 with blocked/unknown/modelAllowed/nativeUnverified state and never authenticates native provenance itself. scratch/root must be explicit confined synthetic or approved lab roots, not implicit home paths.
- evidence-v1 has exact keys schemaVersion, evidenceClass, status, binding, provenance, requiredCaseSet, cases, files, interruption, completeness, retention; binding follows request-v1; provenance has codeRevision, artifactDigests, configurationDigest, termsReferences, approvalReferences, enrollmentReferences, measurementScope, units, samplingLimits; requiredCaseSet is laboratory-v1; cases each have id, expected, observed, result, inputReferences, outputReferences, controlReferences; files each have relativePath, sha256, byteCount; interruption is none/run/retention/restore; completeness is complete/incomplete; retention has namespace, state, journalReference. status is pass/fail/blocked/unknown, and native pass requires authenticated provenance and every applicable case from Laboratory/Contracts/required-cases-v1.json, never just a nonempty list. Finalized files are append-only and retained outside replaceable clone state.
- LabNativeBoot exposes public `LabNativeBoot.probe(_ request: Data, approvedRoot: URL) async throws -> Data` returning native-feasibility-v1; public `LabNativeBoot.execute(_ request: Data, approvedRoot: URL) async throws -> Data` returns evidence-v1 for bounded approved boot/channel operations only after a supported authenticated feasibility result and renewed effect-specific checkpoint. Data follows request-v1; these APIs never infer approval from Data alone. native-feasibility-v1 has exact keys schemaVersion, status, configurationDigest, hostBuild, sdkBuild, guestBuild, imageDigest, runnerCodeDigest, signingReference, approvalReferences, termsReferences, supportObservations, bootstrapReferences, enrollmentReferences, channelReferences, capacityReferences, retainedEvidence, gaps; status is supported/blocked. All References point to hash-bound retained observations, not secrets; supported requires actual signed non-admin boot, exact guest channel support and independent credential-safe enrollment, no-NIC configuration and bounded copy/staging feasibility. Missing evidence is blocked and consumers must not dispatch.
- LabNativeRecovery exposes public `LabNativeRecovery.capture(_ request: Data, approvedRoot: URL) async throws -> Data` returning baseline-v1 and public `LabNativeRecovery.restore(_ request: Data, approvedRoot: URL) async throws -> Data` returning evidence-v1. Inputs follow request-v1 and an approved per-clone baseline; operations require current manual approval and supported authenticated LabNativeBoot evidence, retain prior validated results outside replacement, and never report readiness before complete staged closure publication. No native authority is derived from model evaluation.
- Laboratory/NativeRunner.xcodeproj provides scheme PaddedLaboratoryRunner, Bundle ID io.padded.laboratory.runner, with Laboratory/NativeApp presenting Laboratory runner console and direct native source wiring; the existing PaddedLaboratorySafe project/App/package graph is unchanged and never imports the native runner.

## Intent coverage

- None

## Acceptance criteria

1. Actual native capture records complete consistent shutdown inventory/hashes and a baseline per independent clone, preserving hardware/account/channel identities and external trust history. Every missing/mismatched component, sibling baseline, collision and stale enrollment is refused visibly before use, with measured full-copy/staging/results capacity and reserve.
2. After modifying every writable category in the approved guest, actual complete restore repeated twice reaches the same pinned clone-specific baseline; fresh run/enrollment/affected consent evidence replaces stale authority. Disk-only or memory-only recovery cannot satisfy checks.
3. Two actual concurrent clones show independent hardware/account/channel identities and writes, no shared mutable clone/result namespace and no collision masquerading as a valid peer. Actual interrupted run/retention/restore and publication boundaries preserve last usable state and prior red evidence, journal recovery and retained-result discovery across relaunch; incomplete retention blocks reset/readiness.
4. native_recovery.py builds from fresh isolated scratch, runs T009 native_boot.py once because NativeRunner.xcodeproj is shared, and runs the actual approved guest/capture/restore/concurrency/interruption scenarios, retaining bounded hash-bound redacted receipts in approved persistent storage separately from scratch. It does not rerun historical T001–T004 commands. Missing prerequisites or unsupported T009 outcome cause nonzero NEEDS-ORCHESTRATOR before effects. No fake/model proof, guessed durability/backup claim, unauthorized host operation or excluded original is used.

## Verify

```bash
python3 -B Laboratory/Verification/native_recovery.py
```

Heavy: yes

## Log

- 2026-11-09 — created by planner; original unstarted T006, originally dependent on T005, with final acceptance T007.
- 2026-11-13 — recovery resequences this pending contract as T010; consumes T009 native feasibility and supplies T011 acceptance. All native outcomes remain mandatory and gated. No historical SAFE Verify rerun or Safe graph change.
