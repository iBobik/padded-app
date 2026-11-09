---
id: T004
title: Deliver the real inert Laboratory runner console and own-view walkthrough
wave: 2
deps: [T001, T002]
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Laboratory/App
  - Laboratory/PaddedLaboratory.xcodeproj
  - Laboratory/Tests/OwnView
  - Laboratory/Verification/console.py
  - Laboratory/Verification/safe_scope.py
---

# T004 — Deliver the real inert Laboratory runner console and own-view walkthrough

## Context

M2-D01 requires a distinct app target and Bundle ID, preserving the unsigned synthetic product. The SAFE walking skeleton must actually render and exercise Laboratory runner console, not supply only docs or an internal model. T001/T002 already implement the independent authority/capacity/complete restore/retention/evidence contracts; this task exposes all of them using inert adapters. This is real own-view UI evidence but not SC1–SC4 native acceptance, owned later by T007.

## Approach

- Build separate PaddedLaboratory app/project with unsigned Safe configuration and distinct `io.padded.laboratory.safe` Bundle ID. Safe build includes only AppKit/SwiftUI/local pure package code; no native adapter or virtualization entitlement. Native target configuration is future gated T005 work; do not sign now.
- MainActor state and native controls follow existing App/AppController.swift patterns without changing M001. Use own NSButton hitTest/performClick and bitmapImageRepForCachingDisplay/cacheDisplay from actual displayed content; no AX/TCC, events or screen recording. Assert visible non-clipped labels/controls and nonblank hashed bitmaps, not merely a second renderer/state dump.
- Show empty configuration, bounded loading/validation, missing/denied/revoked approvals/terms/readiness/signing/consent, wrong/stale/replayed enrollment/keys, same-name identity, unsupported/short capacity and incomplete evidence separately. Native controls cannot execute; model success always says model-only/native-unverified.
- Wire complete synthetic capture/restore/repeat/two-clone contention/interruption/retention/discovery controls to T002, not decorative counters. Explicit fake config and byte quantities must never look like measured current capacity. Preserve red/interrupted results through UI reload.
- safe_scope.py inventories exact SAFE sources/resources/manifest/build inputs/linked products/output closure and rejects operative forbidden APIs/effects. Native source additions later must remain outside Safe build graph, not weaken the scanner. Report limits honestly; symbolic refusal counters do not establish OS-wide security.

## Interface contract

- Laboratory/Package.swift exports LabContracts; public `LabContracts.evaluate(_ request: Data) throws -> Data` accepts request-v1 and returns evaluation-v1; `LabContracts.validateBaseline(_ manifest: Data) throws -> Data` accepts baseline-v1 and returns its validated canonical bytes. The version-1 JSON contracts are committed at Laboratory/Contracts/request-v1.json, Laboratory/Contracts/evaluation-v1.json and Laboratory/Contracts/baseline-v1.json; unknown fields/versions, duplicate keys and invalid types are refused, never defaulted.
- request-v1 has exact top-level keys schemaVersion, evidenceClass, binding, prerequisites, capacity, baseline; evidenceClass is model/static/native; binding has runnerCodeDigest, configurationDigest, baselineDigest, cloneID, hardwareID, runID, challenge, endpointID, peerKeyDigest, enrollmentRevision, syntheticGUIDs; prerequisites has preparation, terms, readiness, signing, consent, connectivity, each with state, configurationDigest, provenance; capacity has unit, availableDisk, requiredDisk, availableRAM, requiredRAM, diskReserve, ramReserve, samplesComplete, supported; baseline is a baseline-v1 object. evaluation-v1 has exact keys schemaVersion, state, reasons, binding; state is blocked/unknown/modelAllowed/nativeUnverified, reasons is a nonempty array of stable diagnostic codes except for modelAllowed, and no SAFE producer can issue native pass or execution authority.
- Laboratory/Package.swift exports LabTransactions; public `LabTransactions.runModel(_ request: Data, scratch: URL) throws -> Data` returns evidence-v1 from complete synthetic restore/retention operations; public `LabTransactions.validateEvidence(_ envelope: Data, root: URL) throws -> Data` returns evaluation-v1 with blocked/unknown/modelAllowed/nativeUnverified state and never authenticates native provenance itself. scratch/root must be explicit confined synthetic or approved lab roots, not implicit home paths.
- evidence-v1 has exact keys schemaVersion, evidenceClass, status, binding, provenance, requiredCaseSet, cases, files, interruption, completeness, retention; binding follows request-v1; provenance has codeRevision, artifactDigests, configurationDigest, termsReferences, approvalReferences, enrollmentReferences, measurementScope, units, samplingLimits; requiredCaseSet is laboratory-v1; cases each have id, expected, observed, result, inputReferences, outputReferences, controlReferences; files each have relativePath, sha256, byteCount; interruption is none/run/retention/restore; completeness is complete/incomplete; retention has namespace, state, journalReference. status is pass/fail/blocked/unknown, and native pass requires authenticated provenance and every applicable case from Laboratory/Contracts/required-cases-v1.json, never just a nonempty list. Finalized files are append-only and retained outside replaceable clone state.
- Laboratory/Verification/readiness.py provides `check(mode, scratch)` for mode swift/app; it records bounded actual selected tool/SDK/OS observations and fails blocked before dependent build when unavailable, without install, onboarding, developer selection or terms acceptance. scratch is caller-created exclusive temporary storage, not a repository source path.
- Laboratory/PaddedLaboratory.xcodeproj provides scheme PaddedLaboratorySafe compiling Laboratory/App with LabContracts and LabTransactions only, unsigned and without Virtualization/native adapters; later native integration must preserve this exact no-effects Safe build and console.py walkthrough. Laboratory/App presents Laboratory runner console; model paths remain available without native authorization.

- LabTransactions.runModel consumes a strict model transaction envelope with exact keys schemaVersion, operation, request, interruptionPoint: schemaVersion is 1; operation is capture/restore/recover/discover/contention; request embeds unchanged request-v1; interruptionPoint is null or a supported documented journal boundary. T002 documents bounded relative synthetic storage and boundary identifiers; T004 consumes them under explicit caller-created scratch. No native effects or caller-selected external paths.

## Paired SAFE input clarification — 2026-11-09

Consume T002's documented strict version-1 transaction envelope with exact keys schemaVersion/operation/request/interruptionPoint; request embeds unchanged request-v1, operation is capture/restore/recover/discover/contention, and interruptionPoint is null or a supported documented journal boundary. Use repeated restore calls for repeat; use the T002-documented relative synthetic baseline/active/staging/results layout under explicit caller-created scratch. No hidden filesystem control protocol, arbitrary external paths or T001 schema changes. Reload discovers retained red/interrupted evidence through this same seam. All existing ACs and SAFE/native limits remain unchanged. Authority: owner selected “Samostatný požadavek (recommended)” for T002's contract question, 2026-11-09.

## Intent coverage

- None

## Acceptance criteria

1. Actual separate unsigned app opens Laboratory runner console and shows all empty/loading/error/blocked/model states specified in PLAN; controls exercise T001/T002 contracts, not isolated mock snapshots. Complete synthetic restore/retention/discovery is usable; missing native proof is never native success.
2. Own-view walkthrough clicks actual rendered NSButtons and captures actual own view bitmaps/state/action/linked-source hashes. It checks missing/denied/changed prerequisites, identity/replay/key replacement, exact capacity shortage, omitted evidence, complete restore/repeat, two synthetic clone namespaces, interrupted retention/restore and prior red-result discovery. Positive controls and deliberate red control prevent empty or reject-all success.
3. Safe source/build/link/output inventory and negative boundary checks show zero forbidden effect paths within the declared Safe graph, including no VM construction/preparation/network/personal account/service/Keychain/signing/consent/events. No global absence claim or native SC claim is made; M001 remains unchanged.
4. console.py provisions exclusive fresh caches/derived data/fixtures/scratch, runs current app readiness before build, builds the actual Safe app and package, executes/retains the bounded rendered walkthrough and fails if any required state/control/capture/test is missing. No permission prompts, system events, excluded inputs or VM effects. This command remains valid after native sources are added outside the Safe graph.

## Verify

```bash
python3 -B Laboratory/Verification/console.py
```

Heavy: yes

## Log

- 2026-11-09 — created by planner; SAFE surface subset. All SC1–SC4 remain native-unverified; finish all SAFE tasks/reviews before native checkpoint.
