---
id: T001
title: Prove native rendering readiness and typed synthetic foundations
wave: 1
deps: []
status: done
agent: build_t001
base: fdb9b760b36c63a385e55618d1cf735686259459
worktree: null
task_branch: null
files:
  - Package.swift
  - Sources/DomainCore
  - Sources/NativeSurfaceProbe
  - Tests/DomainCoreTests
  - Fixtures/Legacy
  - scripts/native-environment.sh
  - scripts/verify-foundation.sh
  - docs/foundation-contracts.md
---

# T001 — Prove native rendering readiness and typed synthetic foundations

## Context

There is no product code. D01/D03–D06 require independent state axes, a replaceable SessionClient, pure identity/generation/input/geometry logic and typed legacy parsing, not real integration. Committed evidence-capability-map fields/statuses and evidence-pitfalls P08/P09 are the format source; excluded padded.sh and INIT_PLAN.md do not exist automatically in sidecars. Xcode's recorded path is not a build receipt, and permission-free native rendering must be proved before building the user walkthrough.

## Approach

- Create a dependency-free Swift package exposing DomainCore and a small real AppKit/SwiftUI NativeSurfaceProbe executable. Use installed tools only; record `xcodebuild -version`, `xcodebuild -showsdks`, `xcrun --find swift`, `swift --version`, selected SDK and actual compilation/execution outcomes. No install, license acceptance, developer-path mutation, signing identity or consent request. Probe main-thread NSApplication/NSWindow/NSHostingView and actual drawn framebuffer, a real NSButton target/action, own-view bitmap capture and fullscreen enter/exit completion. No XCTest UI/AX, AppleScript UI scripting, screen capture, injected events or event monitors.
- Put protocol/client orchestration behind a replaceable `SessionClient` protocol, with only an in-memory implementation; no sockets. The exported runtime seam below is binding; internals are coder-owned. Model account/connection/operation independently. Fake endpoint → auth → GUI evidence binds selected GUID, one-use challenge and fresh generation. Reconnect invalidates old authority, retains only fake work and rechecks gates. Fake tokens have no authentication semantics and cannot be issued across a failed prerequisite gate.
- Pure input handles modeled focus/capture/permission loss and transport races; retain origin generation for held state, clear local state on gate loss, release remotely only to that still-verified origin and label unavailable delivery. Do not record real keys. Geometry checks corners, negative monitor origins, outside-content refusal, zero/nonfinite/overflowing dimensions and saved profile before presentation; overlays cannot renegotiate it.
- Import base strings Domain, Controller, ControllerGeneratedUID, GeneratedUID, Home, Shell, CreatedAt, ScriptVersion, Status; integer ControllerUID/UniqueID. Preserve creating/ready/deleting/deleted/forgetting/externally-removed; deletion strings DeletionStartedAt/QuarantineHome/DeletedAt and integer HomeDevice/HomeInode; reconciliation strings ReconciliationStartedAt/ReconciliationReason/ReconciledAt and Boolean HomePreserved. Reason is external-account-and-home-removal. Native SchemaVersion 1 is distinct from legacy ScriptVersion 0.4.11. No live path inspection, adoption or lifecycle execution.
- Reject missing/duplicate/wrong-type/version/identity/pending ambiguity explicitly before lossy dictionary decoding. XML and binary fixtures both need duplicate-key negatives: Foundation's final dictionary alone cannot establish absence of duplicate serialized keys. Keep original byte hashes and independently compare repeated reads. Native display names including Czech text are fixture annotations, not invented observed legacy keys.
- Final service/domain-GUID and pending service/short-name are only in-memory metadata (`io.padded.account-password.v1`, `io.padded.account-password.pending.v1`). Pending resolution needs controller/domain GUID, operation UUID and phase binding; short name alone cannot promote. Distinguish absent/locked/denied/error and conflicting duplicate tokens. Do not generate even a synthetic system-account password; use non-authenticating typed tokens rather than the research's password-shaped examples. Hypothetical historical cases are explicitly unsupported evidence.
- Fixtures cover source trust attributes and receipt/active coexistence as supplied metadata, never real filesystem/account queries. Model credential cleanup debt separately; avoid a broad operation journal/lock/reconciliation engine. Sources: capability-map base/receipt/pending tables and safe fixture family; pitfalls P01–P09; stack S16/S17. All later native claims remain open.

## Interface contract

- Runtime seam — T001 defines, T003 consumes: `DomainCore` exports `@MainActor public final class SyntheticRuntime` with `public init()`, `public func send(_ command: DemoCommand)`, and `public var snapshot: DemoSnapshot { get }`. `DemoCommand` and `DemoSnapshot` are Codable. Commands are a struct with `name: String` and `arguments: [String: String]`; accepted names are `loadScenario`, `selectGUID`, `connect`, `advanceGate`, `disconnect`, `reconnect`, `setProfile`, `toggleOverlay`, `changeWork`, `mapPoint`, `holdSyntheticInput`, `loseFocus`, `loseCapture`, `losePermission`, `injectEvidence`. Unknown names/invalid arguments fail closed into diagnostics. Snapshot is a struct with `revision: UInt64`, `scenario: String`, `domains: [DemoDomain]`, `selectedGUID: String?`, `accountState: String`, `connectionState: String`, `operationState: String`, `generation: UInt64`, `profileID: String`, `frameWidth: Int`, `frameHeight: Int`, `workMarker: String`, `canPresent: Bool`, `canInput: Bool`, `tokenIssueCount: Int`, `pressedCount: Int`, `releaseDisposition: String`, `diagnostics: [String]`. DemoDomain has `guid: String`, `displayName: String`, `status: String`. Runtime validates GUIDs internally; strings at this UI seam confer no authority. Scenarios: `valid`, `empty`, `malformedFixture`, `wrongEndpoint`, `authRejected`, `unknownGUI`, `replayedGUI`, `changedGUID`, `staleGeneration`, `outOfOrder`, `invalidDimensions`, `negativeOrigin`, `releaseRace`. Arguments and scenario semantics, including gate-step ordering, are specified and tested in `docs/foundation-contracts.md`; T003 reads this committed contract and may not invent alternate safety semantics.
- Runtime arguments — T001 defines, T003 consumes: Command arguments are fixed: `loadScenario` takes `id` from the scenario list; `selectGUID` takes `guid`; `advanceGate` takes `gate` equal to `endpoint`, `auth` or `gui`, in that order; `setProfile` takes `id` equal to `standard` (640×360) or `detail` (1280×720); `changeWork` takes a nonsecret `marker`; `mapPoint` takes decimal `x`, `y`, `originX`, `originY`, `contentX`, `contentY`, `contentWidth`, `contentHeight` and reports its mapped/refused result in diagnostics; `holdSyntheticInput` takes `id` equal to `demoModifier`; `injectEvidence` takes `guid`, decimal `generation`, `gate` and `challenge` (a synthetic opaque identifier). Other commands take no arguments. Missing/extra/malformed arguments refuse. Default profile is standard. `connect` starts a fresh pending generation, duplicate connect is a no-op, each valid advance clears its corresponding fake gate, and only all three gates permit presentation/input. `reconnect` starts new pending gates while retaining work/profile; `disconnect` invalidates presentation/input. Scenario failure is applied at its named gate; replay/stale/out-of-order/replacement evidence cannot advance it. Scenario loading resets demonstration state, not a real domain. `releaseRace` models disconnect of the held-input origin before replacement verification. `invalidDimensions` supplies a zero-size frame; `negativeOrigin` exercises a monitor origin below zero. Diagnostics include deterministic cause codes and the current synthetic challenge; neither is authentication evidence. `docs/foundation-contracts.md` documents this fixed seam rather than inventing new cross-task arguments.
- Native environment seam — T001 defines, T003 consumes: `bash scripts/native-environment.sh OUTPUT_ROOT` checks installed Xcode/Swift/macOS SDK readiness without changes, creates only the supplied sidecar-local output root, writes `environment.json` with actual versions/commands/statuses, and returns nonzero on missing/unready tools. It never installs or accepts licenses. `bash scripts/verify-foundation.sh` provisions its own fresh scratch outputs, compiles/tests DomainCore and executes NativeSurfaceProbe; it returns nonzero on any failed assertion or native evidence gate and prints retained artifact paths. Neither command needs excluded originals, external packages or primary caches.

## Intent coverage

- SC4

## Acceptance criteria

1. AC1: Fresh-sidecar Verify records actual Xcode/SDK/Swift readiness and successful build, native rendered NSWindow/NSHostingView/framebuffer bitmap, real button action and completed fullscreen enter/exit. Missing GUI/rendering or tools yields nonzero `NATIVE-EVIDENCE-BLOCKED` with step/artifacts, not skipped success. Pure tests establish independent state axes, one connection per active GUID, ordered fake gates, generation-safe input/release and bounded geometry; this is prerequisite proof, not final surface acceptance.
2. AC2: SC4/E9–E11/N5: Committed synthetic XML and explicitly tested binary equivalents preserve all six observed statuses, journals, receipts and cleanup debt, strict writer types, GUID identity despite Czech display names, unsupported/failed results for every missing required binding field, duplicate keys, wrong types, unknown native/legacy versions and ambiguous controller/domain/pending bindings. Repeated parsing leaves original bytes/identity unchanged. Locked/denied/error never become absent; conflicting final/pending tokens never become ready. Hypothetical old formats are labelled unverified, never historical compatibility. Verify runs named fixture-matrix tests and fails on missing families or changed fixture hashes.
3. AC3: Exported seam and committed contract describe deterministic command arguments and results needed by the app; fake-token, stale evidence, overlay, coordinate and disconnect/lost-focus races have executable negative tests. No real accounts, credentials, services, permissions, VM or live endpoints are touched; implementation imports/capabilities remain Apple SDK plus pure in-memory adapters.

## Verify

```bash
bash scripts/verify-foundation.sh
```

Heavy: yes

## Log

- 2026-11-08 — created by planner; commands not executed during planning.
- 2026-11-08 — coder preflight: isolated HEAD `fdb9b760b36c63a385e55618d1cf735686259459`, branch `gsd-path-task/T001`; only the orchestrator's task-frontmatter activation was dirty initially. Read coder role, isolated AGENTS/WORKFLOW, approved task, authoritative INTENT and generated unabridged intent view, program synthesis/charter and committed capability-map/pitfalls plus stack S16/S17. SC4 exists; declared product paths were absent and are new. T003 runtime/argument/native-environment contract text matches verbatim; no sibling, state, frontmatter or contract edits made.
- 2026-11-08 — implementation: dependency-free Apple-SDK Swift package; replaceable SessionClient and typed in-memory effects; independent snapshot axes, GUID/challenge/ordered-generation gates, symbolic input origin/release, fixed profiles and bounded coordinate mapping. Added bounded duplicate-aware XML/binary typed importer, exact status/journal/receipt identity checks, supplied source-trust attributes, non-authenticating token metadata/pending binding and separate cleanup debt. Six synthetic XML originals, six independently generated bplist00 equivalents represented losslessly as hex, independent duplicate XML/binary negatives and pinned hashes; no excluded original copied or executed. Fixed seam, scenarios, diagnostics, evidence limits and command arguments documented in `docs/foundation-contracts.md`.
- 2026-11-08 — checked `bash scripts/native-environment.sh /private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-t001-native-preflight`: exit 0, actual Xcode 27.2/27B52, Swift 6.4.2 and macOS27.2 SDK recorded. No install/license/developer-path/signing/permission change.
- 2026-11-08 — intermediate `bash scripts/verify-foundation.sh` runs: `padded-foundation.fcBW0PXs` failed because SwiftPM flags preceded its build subcommand; fixed script argument placement. `padded-foundation.7sw3GmK8` failed compilation at main-actor Probe initialization; fixed main-thread actor entry. Logs retained under the temp root printed by each run. Subsequent `padded-foundation.GkykgUz7` passed native/runtime-only checks before the fixture matrix existed; not cited as complete task evidence. `padded-foundation.lmvmZxGB` passed native plus completed fixture/runtime tests before final inventory tightening.
- 2026-11-08 — final coder Verify: `bash scripts/verify-foundation.sh`, exit 0. Retained `/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-foundation.CctXvh8J/` (`foundation-result.json`, `environment/environment.json`, `build.log`, `tests.log`, executed-test inventory, fixture-input hashes, `native/native-probe.json`, execution log and own-view framebuffer/hosting/window PNGs). Actual NSApplication/NSWindow/NSHostingView draw and nonblank bitmap capture, real NSButton hitTest/performClick target/action, fullscreen enter and exit completion recorded. All 14 named DomainCoreTests passed (7 fixture-matrix methods including per-field/per-encoding cases; 7 runtime methods); no failed or skipped test family substituted. Verify checks required executed names, native steps and images and fails nonzero on absence. Parent still owns authoritative isolated Verify/acceptance/landing.
- 2026-11-08 — limitations: all identities, tokens, work and input are synthetic; no real account/Keychain/credential/service/socket/clipboard/permission/event tap/VM path implemented or exercised. Native own-view/fullscreen prerequisite is not T003 surface, transport, authentication, physical-display or future native acceptance. Earlier script compatibility remains unsupported/unverified. No project Verify, stage, commit, push, worktree or pipeline mutation performed. Every foreground build/test/probe exited; final `pgrep -fl '/padded-foundation[.][^/]+/.*(NativeSurfaceProbe|xctest|swift-frontend)'` returned no matches (exit 1). Heavy execution slot released; ready for parent verification.
- 2026-11-08 — orchestrator Verify (isolate gsd-path-task/T001): pass, exit 0; output tail:
  ```
  Foundation artifacts: /var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T//opencode/padded-foundation.9FYu0ijp
  /var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-foundation.9FYu0ijp/environment/environment.json
  Foundation Verify passed; retained artifacts: /var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T//opencode/padded-foundation.9FYu0ijp
  ```
- 2026-11-08 — orchestrator Verify (isolate gsd-path-task/T001): pass, exit 0; output tail:
  ```
  Foundation artifacts: /var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T//opencode/padded-foundation.2TmiLMdf
  /var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-foundation.2TmiLMdf/environment/environment.json
  Foundation Verify passed; retained artifacts: /var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T//opencode/padded-foundation.2TmiLMdf
  ```
