---
id: T002
title: Implement complete synthetic restore retention and evidence validation
wave: 1
deps: [T001]
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Laboratory/Package.swift
  - Laboratory/Sources/LabTransactions
  - Laboratory/Tests/LabTransactionsTests
  - Laboratory/Contracts/evidence-v1.json
  - Laboratory/Contracts/required-cases-v1.json
  - Laboratory/Verification/transactions.py
---

# T002 — Implement complete synthetic restore retention and evidence validation

## Context

M2-D02/D04 require complete per-clone closure and retained evidence outside replacement, not an overlay or memory snapshot. M2-D05 separates new laboratory evidence from unchanged M001 receipts and mandates the complete required case set rather than whichever cases a caller supplies. This task implements all independent transactional behavior on small synthetic files with journaled interruption/concurrency tests. Native durability and authenticated provenance remain future evidence obligations.

## Approach

- Consume T001 contracts directly without editing their source; extend the package manifest additively to export LabTransactions and its tests only when their sources land. Work solely within caller-created temporary synthetic roots. No real baseline, result-store location, expiry/deletion policy, VM object or production credential.
- P02/P06–P08: validate complete closure and retain redacted prior results before reset; stage replacement, validate hashes/identity/completeness, journal each boundary, then publish readiness. Retention/redaction failure blocks replacement. Preserve last usable state and old red/failed/interrupted evidence; recover deterministically after interruption at every phase.
- Model exclusive clone/run namespaces with locks and ownership; concurrent same-clone resets must serialize/refuse honestly, different clones must not share mutable state or overwrite results. Wrong sibling/colliding identities and stale restore authority refuse. Complete closure includes all T001 roles, not only toy disk data.
- P04/P05/P08: bounded UTF-8/JSON decoding before lossy conversion, duplicate/unknown/schema rejection, strict path confinement including absolute/dot/empty/backslash/symlink/alias/race inputs, digest/length checks and total closure bounds. Redact allowlisted synthetic fields before publication; reject secret-like/undeclared payloads without writing their contents to logs. Use generated nonsecret sentinel strings for leakage tests, not real secrets.
- Required native cases are fixed in the owned versioned inventory: signedNonAdminLaunch, validatedConfiguration, actualBoot, wrongClone, wrongRun, staleEndpoint, emptyGUID, unknownGUID, missingEnrollment, replay, rollback, duplicateEnrollment, changedKey, approvedTransfer, forbiddenInputInventory, forbiddenTransferAttempts, disconnectedObservation, capacityMeasurements, fullShutdownClosure, repeatedRestore, missingBaselinePart, identityCollision, twoConcurrentClones, interruptedRun, interruptedRestore, retainedResults, firstConsent, deniedConsent, revokedConsent, changedSignature, changedConfiguration, restoredConsent, termsBeforeProvisioning, zeroUnauthorizedHostOperations. Enabled connectivity additionally requires hostIPv4, hostIPv6, lanIPv4, lanIPv6, inboundIPv4, inboundIPv6 denial cases each with positive reachability controls. These are mandatory applicable cases, not optional evidence supplied by the receipt. Cases that cannot be observed remain blocked/unknown.
- Evidence class model/static cannot become native through a field/digest; SAFE validator always returns nativeUnverified for native envelopes without actual authenticated producer verification. Native producer integration belongs T007. Hash integrity alone is never provenance.

## Interface contract

- Laboratory/Package.swift exports LabContracts; public `LabContracts.evaluate(_ request: Data) throws -> Data` accepts request-v1 and returns evaluation-v1; `LabContracts.validateBaseline(_ manifest: Data) throws -> Data` accepts baseline-v1 and returns its validated canonical bytes. The version-1 JSON contracts are committed at Laboratory/Contracts/request-v1.json, Laboratory/Contracts/evaluation-v1.json and Laboratory/Contracts/baseline-v1.json; unknown fields/versions, duplicate keys and invalid types are refused, never defaulted.
- baseline-v1 has exact keys schemaVersion, cloneID, hardwareID, baselineDigest, configurationDigest, shutdownState, components, enrollmentRevision, consentRevision; shutdownState must be consistentShutdown; each component has role, relativePath, sha256, logicalBytes, allocatedBytes, generation; required roles are writableDisk, auxiliary, machineIdentity, hardwareModel, runnerConfiguration, deviceConfiguration, channelConfiguration, networkConfiguration, syntheticAccounts, enrollmentDependencies, consentDependencies, with every attached writable disk represented. Digests are lowercase SHA256 hex; paths are confined relative regular-file paths; clone identity is never a display name.
- Laboratory/Package.swift exports LabTransactions; public `LabTransactions.runModel(_ request: Data, scratch: URL) throws -> Data` returns evidence-v1 from complete synthetic restore/retention operations; public `LabTransactions.validateEvidence(_ envelope: Data, root: URL) throws -> Data` returns evaluation-v1 with blocked/unknown/modelAllowed/nativeUnverified state and never authenticates native provenance itself. scratch/root must be explicit confined synthetic or approved lab roots, not implicit home paths.
- evidence-v1 has exact keys schemaVersion, evidenceClass, status, binding, provenance, requiredCaseSet, cases, files, interruption, completeness, retention; binding follows request-v1; provenance has codeRevision, artifactDigests, configurationDigest, termsReferences, approvalReferences, enrollmentReferences, measurementScope, units, samplingLimits; requiredCaseSet is laboratory-v1; cases each have id, expected, observed, result, inputReferences, outputReferences, controlReferences; files each have relativePath, sha256, byteCount; interruption is none/run/retention/restore; completeness is complete/incomplete; retention has namespace, state, journalReference. status is pass/fail/blocked/unknown, and native pass requires authenticated provenance and every applicable case from Laboratory/Contracts/required-cases-v1.json, never just a nonempty list. Finalized files are append-only and retained outside replaceable clone state.
- Laboratory/Verification/readiness.py provides `check(mode, scratch)` for mode swift/app; it records bounded actual selected tool/SDK/OS observations and fails blocked before dependent build when unavailable, without install, onboarding, developer selection or terms acceptance. scratch is caller-created exclusive temporary storage, not a repository source path.

- LabTransactions.runModel consumes a strict model transaction envelope with exact keys schemaVersion, operation, request, interruptionPoint: schemaVersion is 1; operation is capture/restore/recover/discover/contention; request embeds unchanged request-v1; interruptionPoint is null or a supported documented journal boundary. T002 documents bounded relative synthetic storage and boundary identifiers; T004 consumes them under explicit caller-created scratch. No native effects or caller-selected external paths.

## SAFE transaction input clarification — owner ruling 2026-11-09

`runModel` consumes a separate strict version-1 model transaction envelope, not a modified request-v1: exact top-level keys `schemaVersion`, `operation`, `request`, `interruptionPoint`. `schemaVersion` is 1; `request` is the unchanged request-v1 object passed directly to LabContracts; `operation` is capture/restore/recover/discover/contention; `interruptionPoint` is null or a documented stable journal-boundary identifier. Unknown/duplicate keys, unsupported operation/boundary combinations and native-effect requests refuse before mutation. Repeated restore is multiple real restore calls, not a decorative counter. Operations act only on small caller-created synthetic state beneath the explicit scratch root. No caller-selected absolute path, home default, real baseline or persistent native store is introduced.

T002 owns and documents the bounded transaction envelope, journal-boundary identifiers and deterministic relative synthetic baseline/active/staging/results layout in its owned source/tests. Results remain outside replaceable active state, append-only, discoverable after reload; same-clone operations synchronize while distinct clones have independent namespaces. T004 uses this same documented envelope/layout, rather than inventing filesystem control inputs. Both public Swift signatures and T001 schemas/source remain unchanged. This clarification selects input convention only; all existing ACs, evidence output, failure preservation and SAFE/native limits remain binding.

## Intent coverage

- None

## Acceptance criteria

1. Real executable synthetic transactions cover capture/full restore/repeat, every component missing or mismatched, collision/sibling refusal, rollback/re-enrollment invalidation, all journal interruption points, retention failure and recovery with prior usable state and red evidence intact. No VM artifacts or allocations are used.
2. Deterministic concurrent clone/run and same-clone contention tests prove independent writable state and result namespaces, no overwrite of finalized files and honest incomplete/error discovery after interruption; positive controls prevent reject-all green checks.
3. Versioned bounded evidence parser/validator and redaction/path handling reject duplicate/unknown/malformed/truncated/oversized envelopes, hash/length mismatch, unsafe/symlink/racing paths, forged class/native provenance, omitted/duplicate required cases and disabled/missing connectivity branches. Complete model receipts remain labelled model; native proof remains unverified. Sentinel leakage tests cover emitted files, diagnostics and logs without using actual secrets.
4. transactions.py provisions fresh synthetic scratch, invokes T001 readiness before isolated compilation, runs contracts.py again because Package.swift is shared, executes the full owned transaction/evidence test inventory and retains passing, deliberately red and interrupted closures with hashes; nonzero on missing work. It needs no VM/tool install/network/account/service/Keychain/signing/consent effect or excluded local input.

## Verify

```bash
python3 -B Laboratory/Verification/transactions.py
```

Heavy: no

## Log

- 2026-11-09 — created by planner; SAFE implementation, not native restore or authentication evidence.
- 2026-11-09 — Orchestrator answer: owner selected verbatim “Samostatný požadavek (recommended)”. Use the separate strict model transaction envelope in Interface contract clarification, containing unchanged request-v1; operation/interruption are explicit, storage stays beneath caller-created synthetic scratch. Paired T004 contract and PLAN dependency note clarified; no T001 change, criterion waiver, native authorization or failed-implementation retry. Sources: T002 AC1–4; T004 Approach and AC1–2; PLAN SAFE boundary and Dependency notes; SYNTHESIS M2-D02/D04/D05; owner interactive ruling 2026-11-09.
- 2026-11-09 — coder preflight: HEAD 1cebafefb90e8e27a3566706eace018ddfcb366b on gsd-path/M002; only existing task activation metadata was dirty. Read coder role/template, supplied generated intent context, approved PLAN, settled milestone SYNTHESIS, WORKFLOW, T001 and all consuming sibling interface contracts, committed request/baseline/evaluation schemas, producer implementation, manifest, fixtures and readiness/retention verifier patterns. No product files changed or build/test/native commands run.
- 2026-11-09 — NEEDS-ORCHESTRATOR: What is the approved caller-input/storage convention for selecting capture, restore/repeat, contention and interruption/recovery through the unchanged public runModel(request, scratch) seam? — readings: (A) request is exactly request-v1 and each call executes one fixed complete synthetic scenario using a newly defined private scratch layout; (B) caller selects individual operations/interruption boundaries and supplies existing synthetic baseline/active/result locations through an additional request or scratch-control convention. T002 Interface contract fixes only the byte-oriented runModel signature and evidence output, while Approach/AC1–2 require real capture/restore/recovery and T004 Approach item 3 plus AC1–2 require distinct wired capture/restore/contention/interruption/discovery controls and reload preservation. Laboratory/Contracts/request-v1.json lines 6–8 permits exactly schemaVersion/evidenceClass/binding/prerequisites/capacity/baseline; Laboratory/Sources/LabContracts/LabContracts.swift lines 95–96 enforces those exact keys, and baseline component relativePath does not designate baseline versus active/results locations or an operation. Neither the approved task contracts nor PLAN Dependency notes specify that missing convention. Adding operation fields would violate T001's strict seam; inventing a caller-visible filesystem control protocol would silently expand it. Blocked before product implementation pending an append-only Orchestrator answer defining one convention; existing T001 source/contracts and all root M001 products remain untouched. Verify not run because implementation preflight is blocked; no child processes started, no sidecar entered, no scratch/evidence tree created, no Git mutation performed.
