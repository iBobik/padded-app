---
id: T009
title: Prove approved signed boot and independent non-IP enrollment feasibility
wave: 6
deps: [T001, T002]
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Laboratory/NativeRunner.xcodeproj
  - Laboratory/NativeApp
  - Laboratory/Sources/LabNativeBoot
  - Laboratory/Guest/Bootstrap
  - Laboratory/Tests/NativeBoot
  - Laboratory/Contracts/native-feasibility-v1.json
  - Laboratory/Verification/native_boot.py
---

# T009 — Prove approved signed boot and independent non-IP enrollment feasibility

## Context

This is the first native VM-effect task and is currently NOT authorized for dispatch, despite initial pending status; the separately gated existing-server branch precedes it. M2-D03 selects investigation of a supported non-IP channel, not an existing macOS guest implementation or trustworthy bootstrap. M2-D01 requires actual signed non-admin runner execution, and M2-D02's ordinary copies/staging need measured feasibility. This bounded spike must produce evidence or an honest blocked gap before dependent native implementation, never invent a signer, attestation API, credential origin or guest transport.

## Approach

- STOP BEFORE DISPATCH: wave 5 actual existing-server acceptance precedes wave 6 by approved program order, not an invented code dependency. Orchestrator must complete PLAN Native pre-dispatch checkpoint, recording concrete later U1/U3/U4 approvals and actual readiness; U2 remains inapplicable only for no-NIC/no-external-network operation. A dependency completion, plan approval or fixture Boolean is not authorization. No first failed attempt/retry to discover missing approval. This contract applies to coder probes and isolated Verify alike.
- Keep Safe graph and pure package exactly inert. Add Laboratory/NativeRunner.xcodeproj with native app entry/UI in Laboratory/NativeApp and Bundle ID `io.padded.laboratory.runner`, compiling LabNativeBoot directly only after approved signing inputs/entitlements are available. Do not edit Laboratory/App, PaddedLaboratory.xcodeproj, Package.swift or any frozen source inventory. LabNativeBoot is a public Swift namespace in the native target, not a new package dependency. Use approved nonpersonal lab signing method, no certificate/trust/Keychain bootstrap invention. No root daemon, host sudo/account/service/helper effects or production keys.
- Before acquiring/preparing/allocating anything, match applicable delivered terms and actual accepted versions/use/copy inventory, exact current host/SDK/image support and approved minimum/budget/reserve. Measure bounded acquisition/install/boot/full-copy/staging consumption with units and sampling limits; unknown/insufficient resources remain blocked. No fixed GB allocation from examples/historical host values. Scope experiment to explicitly approved locations/effects; approval updates must precede any expansion.
- Establish exact public API/driver behavior for selected host SDK and actual macOS guest build in a disconnected configuration. Native first-boot setup is a candidate only when actually supported/approved; credentials never enter argv/environment/URLs/logs/crash/test artifacts/clipboard. Do not implement broad account lifecycle or M005 services.
- Prove bidirectional bounded non-IP transfer and independent bootstrap tying runner code/configuration, hardware/baseline/clone, fresh run challenge, authenticated peer/key and allowlisted synthetic GUIDs. Specify observed ceremony, trust-material origin, custody and restore/rollback history outside guest replacement. A guest marker, self-report/local digest or key fetched from the unauthenticated channel is not evidence. If no credential-safe independently authenticated path works, preserve bounded spike evidence and stop dependent tasks for design reconsideration.
- No silent SSH/NAT/host-only fallback, network socket/service, personal configuration/key inheritance, passthrough or host-privileged substitute. A technical failure is an evidence-backed blocked result, not permission to weaken criteria. An unexpected approval/configuration mismatch halts all native effects pending renewed checkpoint.

## Interface contract

- Laboratory/Package.swift exports LabContracts; public `LabContracts.evaluate(_ request: Data) throws -> Data` accepts request-v1 and returns evaluation-v1; `LabContracts.validateBaseline(_ manifest: Data) throws -> Data` accepts baseline-v1 and returns its validated canonical bytes. The version-1 JSON contracts are committed at Laboratory/Contracts/request-v1.json, Laboratory/Contracts/evaluation-v1.json and Laboratory/Contracts/baseline-v1.json; unknown fields/versions, duplicate keys and invalid types are refused, never defaulted.
- Laboratory/Package.swift exports LabTransactions; public `LabTransactions.runModel(_ request: Data, scratch: URL) throws -> Data` returns evidence-v1 from complete synthetic restore/retention operations; public `LabTransactions.validateEvidence(_ envelope: Data, root: URL) throws -> Data` returns evaluation-v1 with blocked/unknown/modelAllowed/nativeUnverified state and never authenticates native provenance itself. scratch/root must be explicit confined synthetic or approved lab roots, not implicit home paths.
- evidence-v1 has exact keys schemaVersion, evidenceClass, status, binding, provenance, requiredCaseSet, cases, files, interruption, completeness, retention; binding follows request-v1; provenance has codeRevision, artifactDigests, configurationDigest, termsReferences, approvalReferences, enrollmentReferences, measurementScope, units, samplingLimits; requiredCaseSet is laboratory-v1; cases each have id, expected, observed, result, inputReferences, outputReferences, controlReferences; files each have relativePath, sha256, byteCount; interruption is none/run/retention/restore; completeness is complete/incomplete; retention has namespace, state, journalReference. status is pass/fail/blocked/unknown, and native pass requires authenticated provenance and every applicable case from Laboratory/Contracts/required-cases-v1.json, never just a nonempty list. Finalized files are append-only and retained outside replaceable clone state.
- Laboratory/NativeRunner.xcodeproj provides scheme PaddedLaboratoryRunner, Bundle ID io.padded.laboratory.runner, with Laboratory/NativeApp presenting Laboratory runner console and direct native source wiring; the existing PaddedLaboratorySafe project/App/package graph is unchanged and never imports the native runner.
- LabNativeBoot exposes public `LabNativeBoot.probe(_ request: Data, approvedRoot: URL) async throws -> Data` returning native-feasibility-v1; public `LabNativeBoot.execute(_ request: Data, approvedRoot: URL) async throws -> Data` returns evidence-v1 for bounded approved boot/channel operations only after a supported authenticated feasibility result and renewed effect-specific checkpoint. Data follows request-v1; these APIs never infer approval from Data alone. native-feasibility-v1 has exact keys schemaVersion, status, configurationDigest, hostBuild, sdkBuild, guestBuild, imageDigest, runnerCodeDigest, signingReference, approvalReferences, termsReferences, supportObservations, bootstrapReferences, enrollmentReferences, channelReferences, capacityReferences, retainedEvidence, gaps; status is supported/blocked. All References point to hash-bound retained observations, not secrets; supported requires actual signed non-admin boot, exact guest channel support and independent credential-safe enrollment, no-NIC configuration and bounded copy/staging feasibility. Missing evidence is blocked and consumers must not dispatch.

## Intent coverage

- None

## Acceptance criteria

1. Pre-dispatch manual record exists for the exact approved effects/configuration/terms/readiness/signing/consents and independent SAFE tasks/reviews are complete. native_boot.py independently refuses nonzero NEEDS-ORCHESTRATOR before effects if approved external inputs are absent or mismatched; it cannot self-approve, install or accept licenses.
2. Actual separate signed native app launches under padded with observed effective non-admin identity, exact executable/entitlements/configuration and no NIC/personal passthrough, validates actual supported image and boots approved guest. Bounded measurements record minimum versus observed allocated/logical disk/RAM/staging and reserve; insufficiency/unsupported/unknown blocks rather than estimates a pass.
3. Exact guest non-IP support and bounded bidirectional round trip are actually observed; independent bootstrap origin/ceremony/authentication binds clone/hardware/baseline/runner/configuration/fresh run/peer/GUID. Actual negative cases reject wrong/equal-name clone/run/GUID, empty/unknown GUID, stale endpoint, replay/rollback, duplicate enrollment and changed/substituted key before privileged guest execution. Trust replacement cannot be silent. No assumed native API or synthetic success supplies this evidence.
4. native-feasibility-v1 is retained with all observations/provenance/gaps. Unsupported/bootstrap/capacity failure produces blocked/nonzero and preserved red evidence, stops dependent dispatch and carries a precise design gap, not a fallback. Success clears only this bounded feasibility spike, never all SC or native suite acceptance.
5. native_boot.py provisions fresh isolated sidecar scratch/builds and approved guest experiment state from approved inputs and retains exact actual experiment receipts. It verifies the new native target and byte-unchanged frozen Safe inputs without rerunning historical T001–T004 commands. No excluded original/untracked cache dependency, M001 full Verify, personal key/host privilege/network effect is used. No prerequisite is discovered by an unauthorized launch.

## Verify

```bash
python3 -B Laboratory/Verification/native_boot.py
```

Heavy: yes

## Log

- 2026-11-13 — recovery resequences unstarted native T005 as T009, after the approved client-first branch; no landed contract changed. New native project avoids modifying the frozen Safe graph. Retained historical stop below describes original task numbering, not new dispatch permission.
- 2026-11-09 — created by planner; NATIVE, currently not dispatch-ready. Initial pending is template state, not authorization. U1–U4 checkpoint and exact unsupported/bootstrap gap handling are mandatory.
- 2026-11-09 — orchestrator pre-dispatch stop: T001–T004 landed; canonical full wave-1.cycle1 and wave-2.cycle1 reviews pass. Current owner approval remains PLAN approval of T001–T004 only; INTENT C1/C4 and PLAN SAFE boundary retain “Zatím pracujme bez toho, zařídím později” and forbid requesting preparation now. No concrete later U1 preparation/image/locations/resource/configuration approval, U3 applicable delivered-terms acceptance inventory, or U4 signing/entitlement/consent approval is recorded for T005; therefore there are no approved native input hashes or allowed native effects to list. U2 cannot authorize any connectivity and remains conditional; no network configuration is approved. Successful unsigned own-view/tool readiness is not native readiness or consent. T005 remains pending with null dispatch metadata: no isolation, child, native Verify, VM allocation/acquisition/provisioning/boot, signing or host substitute was started. This is the planned authorization boundary, not a failed task or implementation retry. Native SC1–SC4 and M002 shipment remain unverified/blocked; resume only after a later owner-initiated configuration-specific checkpoint under PLAN lines 49–62.
