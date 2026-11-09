---
id: T007
title: Deliver and prove all native laboratory criteria on the console
wave: 5
deps: [T001, T002, T004, T005, T006]
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Laboratory/App
  - Laboratory/PaddedLaboratory.xcodeproj
  - Laboratory/Sources/LabNativeAcceptance
  - Laboratory/Tests/NativeAcceptance
  - Laboratory/Verification/native_acceptance.py
  - Laboratory/Verification/project.py
---

# T007 — Deliver and prove all native laboratory criteria on the console

## Context

All SC1–SC4 ultimately belong to this native Laboratory runner console acceptance owner; T001–T004 SAFE outcomes and T005/T006 supporting receipts cannot substitute for the final actual walkthrough. M2-D05 demands authenticated provenance and every mandatory applicable case rather than local hash green checks. T005 supplies observed signed non-admin boot and independent disconnected channel feasibility; T006 supplies actual complete per-clone recovery. M002 still cannot ship if any native case, approval, capacity, isolation or consent branch is absent.

## Approach

- Enforce PLAN manual pre-dispatch checkpoint and renewed effect-specific approval before every actual native action/Verify. Initial pending is not ready. No native dispatch when U1/applicable U2–U4, exact terms/readiness/configuration/signing/consents or supported predecessor evidence is missing. Stop before effects, no retry-to-discover denial.
- Add native console integration while preserving PaddedLaboratorySafe scheme and console.py; distinct runner Bundle ID/signature from Safe/M001/personal release. Compile LabNativeAcceptance only in native graph. Native app calls LabNativeBoot/LabNativeRecovery through their exact seams; do not rewrite their internals outside declared files or negotiate contracts.
- Implement authenticated native evidence production/verification against the actual independently enrolled peer and current runner/configuration/baseline/clone/run/GUID binding. Use T002 versioned required inventory and bounded path/redaction/integrity checks; local file hash/self-reported evidenceClass cannot establish authority. A changed signature/configuration/restore invalidates affected cases. Missing actual provenance yields blocked, never fixture pass.
- SC2/N2 absence space is declared runner/guest/channel/configuration/transfer inputs plus recorded isolated negative attempts. Inventory/check must output zero personal mounts, forwarded secrets/agents, clipboard/folder/USB passthrough and unauthorized network allowances in that space. Exercise bounded approved synthetic code/artifact transfer and rejection of path escape/unintended host reads/secret forwarding. Do not scan/read real personal home or use actual secrets as negative controls.
- Default network remains no NIC; show actual observation, not NAT label. No enabled connectivity feature/fallback is selected by this plan. If later specifically approved and re-planned, native evidence must cover host/LAN/inbound × IPv4/IPv6 six branches with reachable positive controls, alternate routes/bypass conditions and approved topology. Missing/disabled/unobserved branch is blocked, not pass. If SSH is later selected through that gate, refuse independent unenrolled/changed keys, repeated trust replacement, stale multiplex reuse and personal agent/config/key inheritance; SSH success alone is not run/GUID binding.
- SC4/N4 absence space is declared runner/guest transfer/signing/configuration inputs and isolated negative operations, requiring zero unauthorized host-account/personal-secret operations there. Applicable accepted terms precede provisioning/suites. Lab signing/registration never substitutes for helper/TCC authorization; no copied TCC, blanket old consent or unauthorized host helper/service work. Prove actual first/denied/revoked/changed-signature/configuration/restore branches for applicable subsystems with separately approved effects. If a required branch is not testable within authorization/capability, carry blocked rather than waive it or invent a subsystem.
- Measure exact approved install/boot/suite/two-clone/restore staging/results workload peaks with bytes, allocated versus logical disk, configured versus observed host/runner/guest RAM, timestamps/sampling limits and reserve. No product threshold/allocation is invented. Repeat native evidence when binding changes, not unrelated M001 historical claims.
- Actual rendered walkthrough uses app-owned controls/bitmaps only, never system event injection/AX/screen capture. All zero/pass claims are bounded to stated configurations/observations, never general macOS safety or production session feasibility.

## Interface contract

- Laboratory/Package.swift exports LabContracts; public `LabContracts.evaluate(_ request: Data) throws -> Data` accepts request-v1 and returns evaluation-v1; `LabContracts.validateBaseline(_ manifest: Data) throws -> Data` accepts baseline-v1 and returns its validated canonical bytes. The version-1 JSON contracts are committed at Laboratory/Contracts/request-v1.json, Laboratory/Contracts/evaluation-v1.json and Laboratory/Contracts/baseline-v1.json; unknown fields/versions, duplicate keys and invalid types are refused, never defaulted.
- Laboratory/Package.swift exports LabTransactions; public `LabTransactions.runModel(_ request: Data, scratch: URL) throws -> Data` returns evidence-v1 from complete synthetic restore/retention operations; public `LabTransactions.validateEvidence(_ envelope: Data, root: URL) throws -> Data` returns evaluation-v1 with blocked/unknown/modelAllowed/nativeUnverified state and never authenticates native provenance itself. scratch/root must be explicit confined synthetic or approved lab roots, not implicit home paths.
- evidence-v1 has exact keys schemaVersion, evidenceClass, status, binding, provenance, requiredCaseSet, cases, files, interruption, completeness, retention; binding follows request-v1; provenance has codeRevision, artifactDigests, configurationDigest, termsReferences, approvalReferences, enrollmentReferences, measurementScope, units, samplingLimits; requiredCaseSet is laboratory-v1; cases each have id, expected, observed, result, inputReferences, outputReferences, controlReferences; files each have relativePath, sha256, byteCount; interruption is none/run/retention/restore; completeness is complete/incomplete; retention has namespace, state, journalReference. status is pass/fail/blocked/unknown, and native pass requires authenticated provenance and every applicable case from Laboratory/Contracts/required-cases-v1.json, never just a nonempty list. Finalized files are append-only and retained outside replaceable clone state.
- Laboratory/PaddedLaboratory.xcodeproj provides scheme PaddedLaboratorySafe compiling Laboratory/App with LabContracts and LabTransactions only, unsigned and without Virtualization/native adapters; later native integration must preserve this exact no-effects Safe build and console.py walkthrough. Laboratory/App presents Laboratory runner console; model paths remain available without native authorization.
- LabNativeBoot exposes public `LabNativeBoot.probe(_ request: Data, approvedRoot: URL) async throws -> Data` returning native-feasibility-v1; public `LabNativeBoot.execute(_ request: Data, approvedRoot: URL) async throws -> Data` returns evidence-v1 for bounded approved boot/channel operations only after a supported authenticated feasibility result and renewed effect-specific checkpoint. Data follows request-v1; these APIs never infer approval from Data alone. native-feasibility-v1 has exact keys schemaVersion, status, configurationDigest, hostBuild, sdkBuild, guestBuild, imageDigest, runnerCodeDigest, signingReference, approvalReferences, termsReferences, supportObservations, bootstrapReferences, enrollmentReferences, channelReferences, capacityReferences, retainedEvidence, gaps; status is supported/blocked. All References point to hash-bound retained observations, not secrets; supported requires actual signed non-admin boot, exact guest channel support and independent credential-safe enrollment, no-NIC configuration and bounded copy/staging feasibility. Missing evidence is blocked and consumers must not dispatch.
- LabNativeRecovery exposes public `LabNativeRecovery.capture(_ request: Data, approvedRoot: URL) async throws -> Data` returning baseline-v1 and public `LabNativeRecovery.restore(_ request: Data, approvedRoot: URL) async throws -> Data` returning evidence-v1. Inputs follow request-v1 and an approved per-clone baseline; operations require current manual approval and supported authenticated LabNativeBoot evidence, retain prior validated results outside replacement, and never report readiness before complete staged closure publication. No native authority is derived from model evaluation.

## Intent coverage

- SC1
- SC2
- SC3
- SC4

## Acceptance criteria

1. SC1 on actual Laboratory runner console: actual signed non-admin launch/configuration/boot and authenticated guest/run/GUID allowlist are displayed with approved exact configuration and measured peak disk/RAM/reserve, units/run/scope. E1–E4: missing preparation/enrollment, empty/unknown GUID, wrong/equal-name guest/run, stale endpoint, unsupported/short/unknown resources refuse before privileged execution; exact comparisons never round a shortage into success. N1: synthetic/model/estimate/host privileged tests cannot stand in for actual approved guest proof. All associated mandatory inventory cases and positive controls must run.
2. SC2 on actual Laboratory runner console: approved authenticated bounded synthetic code/artifact round trip, explicit observed disconnected default and zero personal mounts/secrets/clipboard/folder/USB/unauthorized network allowances in declared configuration/transfer/negative-run search space. E5/E6: specific consent and independent enrollment precede dependent execution, unknown/missing negative evidence blocks, duplicate enrollment never silently replaces trust, unknown/changed peer keys refuse. N2: NAT/host-only label is not isolation; if connectivity/SSH is later specifically approved through revised gate, all six actual host/LAN/inbound IPv4/IPv6 denials with reachable controls and strict independently enrolled-key/no-personal-inheritance checks are mandatory. No absent applicable case counts as pass; no OS-wide absence claim.
3. SC3 on actual Laboratory runner console: complete pinned consistent shutdown closure, actual repeated restore to same clone-specific baseline, two concurrent independent identities/writable states and interrupted-run retained redacted-result discovery. E7/E8: missing parts, collisions, wrong sibling and incomplete/interrupted restore remain visible failure with previous usable state and prior red evidence intact. N3: neither disk-only/memory-save proof nor silent result destruction/clone substitution satisfies recovery. Actual cases execute through T006 APIs and are displayed/retained, not accepted from model fixtures.
4. SC4 on actual Laboratory runner console: applicable terms and real configuration-specific signing/consent continuity recorded before provisioning/suites, actual first/denied/revoked/changed signature/configuration/restore branches and zero unauthorized host-account/personal-secret operations over declared runner/guest/configuration/transfer/signing inputs and isolated negative attempts. E9/E10: unconfirmed/denied/revoked gates block dependent work, changed binding/restore renews affected evidence, no blanket prior-run consent. N4: signing/registration is not helper/TCC authorization; no copied TCC or host bypass. All native results require later concrete VM preparation approval and real authenticated evidence, not docs/model success.
5. native_acceptance.py builds actual Safe/native app graphs from fresh isolated sidecar scratch and approved external guest inputs, re-runs applicable T004 console.py, T005 native_boot.py and T006 native_recovery.py because shared App/project scopes are touched, and executes full actual native mandatory inventory plus PLAN surface walkthrough with visible states, own-control actions, nonblank own-view image hashes and retained authenticated closures. It fails nonzero on any absent SC/case/control/walkthrough or prerequisite (NEEDS-ORCHESTRATOR before effects); no synthetic fallback, excluded originals, preexisting build output, invented signer/transport or host privilege. Applicable approvals are rechecked before each native command.
6. Distinct ship-only project.py provisions fresh caches/scratch/local dependencies and inventories both products, composes the existing M001 full regression only at ship plus all Laboratory SAFE/native integration checks and actual native surface walkthrough. It fails if any SC remains blocked/unverified or evidence is stale for reviewed code/configuration. This wrapper is not run as this task Verify; final runtime owns its single execution/output/retry reuse through prepare-final. SAFE completion alone never ships M002 or clears M003.

## Verify

```bash
python3 -B Laboratory/Verification/native_acceptance.py
```

Heavy: yes

## Log

- 2026-11-09 — created by planner; eventual native SC1–SC4 and Laboratory runner console acceptance owner. Currently no native execution authorization or acceptance evidence; all remain pending behind explicit checkpoint.
