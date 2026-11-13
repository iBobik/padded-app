---
id: T005
title: Deliver the ordinary product app and generation-owned shared frontend
wave: 3
deps: []
status: pending
agent: null
base: null
worktree: null
task_branch: null
files:
  - Product/Package.swift
  - Product/Sources/ProductCore
  - Product/Sources/ProductDemo
  - Product/App
  - Product/Padded.xcodeproj
  - Product/Tests/ProductCoreTests
  - Product/Tests/OwnView
  - Product/Verification/ui.py
  - Product/Verification/readiness.py
  - Product/Verification/scope.py
  - Product/Scripts/build.py
  - Product/README.md
---

# T005 — Deliver the ordinary product app and generation-owned shared frontend

## Context

M2-D06/M2-D09 require an additive product app, not conversion of PaddedSynthetic or Laboratory Safe. Sources/DomainCore/SyntheticRuntime.swift:59–64 is a synchronous synthetic SessionClient; App/Session.swift draws generated shapes and cannot be labelled a real transport. Deliver the biggest independent walking slice now: normal launch, target management, asynchronous controller, same shared overview/editor/session views, focused responder input, private evidence and deterministic demo adapter. This task owns SC5, not actual remote delivery or SC6.

## Approach

- No target, engine or VM prerequisite. Keep all existing root App/Sources/Tests/manifests/projects, Laboratory and receipts unchanged. Product/Package.swift initially exports only ProductCore and ProductDemo; a separate Padded.xcodeproj builds `Padded`, Bundle ID `io.padded.product`. Reuse patterns read-only, not synthetic trust/GUID tokens. The normal app is not compiled with test-only automatic walkthrough/capture entry points; test executable links the same real views/controller.
- Retained ordinary bundle destination is `/Users/padded/padded-app/build/Product/Padded.app`. Product/Scripts/build.py builds with installed tools only, refuses symlink/unowned destination collisions, retains/reports prior output before replacement, and never installs/signs/accepts terms or changes trust. ui.py uses an exclusive sidecar-local equivalent path for isolation and records the canonical deployment instructions. A real ordinary Finder launch/relaunch at the canonical path by the standard user is a required parent-observed acceptance item before SC5 pass, independent of Verify/test flags; its build/source hashes must match the reviewed bundle. Do not claim a sidecar executable invocation alone proves that launch. If normal launch is refused, block, do not use Terminal/root/consent reset or self-sign as a workaround.
- Overview/editor are usable product screens, not fixture-button panels: explicit mode, user-created nonsecret target rows, stable IDs, host/port/profile/trust inputs, validation and actionable errors. No launch/edit/select autoconnect; repeated Connect focuses one owned window. Same names remain separate identities. Editing a connected target creates a new revision and invalidates old pending authority without retargeting it. Create/import/helper/tasks/sharing are unavailable with reasons; connection creation is not account creation.
- Actual asynchronous workers/scheduler and bounded owned pixel values feed MainActor through the seam below. Cancel retires queued work/timers and authority, not only labels. Test delayed success/error/frame/credential/input completions after cancel, edit, target switch, close and reconnect, and actual buffer ownership after source-buffer mutation. Independent account/connection/operation axes remain truthful: generic targets have no proved account state.
- Session host renders owned BGRA buffers from the selected adapter; no second renderer for tests/demo/real. Implement own-window keyDown/keyUp/flagsChanged and pointer handling only. App/key-window/viewport focus, current binding and presentation settlement gate input; editor/secure-entry/fullscreen transitions revoke it. Clear local presses and release only to still-authenticated origin, otherwise show undelivered status. Local fullscreen/exit/disengage/disconnect remain responsive with stalled transport; preserve window identity and fixed remote geometry across overlay/reconnect. Unsupported mapping/IME/dead-key/system chords are visible limitations. No global monitor/event tap, AX, event posting or system-key interception.
- Real-mode evidence policy is deny BEFORE writing, including remote/secure-entry descendants, error/failure/reconnect captures, snapshots/hierarchy descriptions and caches. Only synthetic demo capture is permitted by an unforgeable composition-specific test capability, never by an environment flag on the normal real app. Allowlisted state/result/generation/profile/dimensions/build metadata use safe aliases, not remote text, typed input or content hashes as anonymization. Demo never requests account passwords; secure-entry UI may exercise only explicitly non-account-secret sentinel buffers offline. No personal configuration/Keychain/agent access or password persistence.
- ui.py builds in exclusive approved temporary scratch, sanitizes HOME/config/cache/env, checks actual installed tool readiness without install/onboarding/developer-selection/acceptance, and retains exact input/build/link/command/output inventories with bounds/timeouts and cleanup. scope.py checks product graph/normal launch and actual injected boundary negatives for helper/accounts/services/ACL/VM/unsolicited networking, with deliberate forbidden-source/link mutations. This is the declared SC5 absence space, not OS-wide proof. No network/listener/DNS, permission prompt, VM or host system mutation is allowed in this task.

## Interface contract

- Product/Sources/ProductCore exports `public protocol ProductSessionTransport: AnyObject, Sendable { func start(request: Data, emit: @escaping @Sendable (Data) -> Void) async throws; func submit(input: Data) async throws; func cancel(binding: Data) async }`. Data is strict UTF-8 product-wire-v1 JSON: no duplicate/unknown keys, wrong types or implicit defaults. Binding has exactly targetID (UUID string), targetRevision (positive UInt64), instanceID (UUID string), generation (positive UInt64). Request has exactly schemaVersion (1), binding, mode (demo/existingServer), host (nonempty explicit string), port (1...65535), profileID (nonempty string), profileDigest (lowercase SHA256), trustReference (nonsecret string), closureReference (nonsecret string), approvalReference (nonsecret string). cancel receives Binding alone. These fields are references, not self-authenticating approval or account GUIDs.
- ProductSessionTransport event has exactly schemaVersion (1), binding, kind, payload. kind is connecting/peerVerified/credentialRequest/connected/frame/inputResult/failed/disconnected/retired. payload is kind-specific: connecting/retired `{}`; peerVerified `{peerDigest:String}`; credentialRequest `{requestID:UUID-string, principalAlias:String}`; connected `{width:Int,height:Int,profileDigest:String}`; frame `{width:Int,height:Int,stride:Int,bgraBase64:String}` (owned packed BGRA8, stride=width*4, exact bounded bytes); inputResult `{sequence:UInt64,delivered:Bool}`; failed/disconnected `{code:String}` from a closed sanitized code inventory. Input has exactly schemaVersion (1), binding, sequence (positive UInt64), kind (key/pointer/releaseAll), payload: key `{keysym:UInt32,down:Bool}`, pointer `{x:UInt16,y:UInt16,buttons:UInt8}`, releaseAll `{}`. ProductCore rejects stale target/revision/instance/generation before event presentation or input serialization; transports independently enforce the same binding and acknowledge actual retirement.
- ProductCore defines `public protocol ProductCredentialProvider: Sendable { func withCredential(request: Data, consume: @escaping @Sendable (UnsafeRawBufferPointer) throws -> Void) async throws }`. Strict request keys are schemaVersion (1), binding (product-wire-v1 Binding), requestID (UUID string), principalAlias (safe nonsecret string), peerDigest, profileDigest, closureReference, approvalReference (nonsecret strings). consume is synchronous, nonescaping for the borrowed bytes; no pointer survives it. Implementations recheck current authority after asynchronous entry and immediately before serialization, confine owned copies/lifetimes, never Codable/log/interpolate credentials, and do not claim guaranteed Swift/OS memory zeroization. Provider is injected in memory, never URL/argv/environment/config/clipboard/Keychain. Actual account credentials require reviewed exact closure and U5; offline sentinels are explicitly not usable credentials.

## Intent coverage

- SC5

## Acceptance criteria

1. SC5 / Product overview and connection editor: actual native standard-user app, reproducible build and retained canonical-path normal Finder launch/relaunch evidence; overview, create/edit/select explicit target, pending/cancel/error/session/back work on the actual shared views. No VM/admin/helper or external viewer. N5: conspicuous demo/existing-server labels and unavailable system actions; demo success never claims native backend or domain proof.
2. E11–E13: empty/invalid host/port/profile yields specific visible validation error with zero transport starts; equal labels keep different IDs/revisions; repeated Connect while delayed setup is pending owns exactly one transport/window. Cancel/edit/switch/reconnect races cannot render old frames, release credentials or input to a different binding. Actual worker cancellation/retirement and owned-buffer tests, not fake Boolean gates, must pass.
3. Own-view walkthrough operates real rendered controls and inspects visible/nonclipped empty/loading/error/success/return states plus local fullscreen success/failure, responder/focus/editor transitions and network-independent local exit. Actual shared BGRA rendering is checked against a generated known pattern; input output assertions cover origin-only releases and stale refusal, not claimed remote or physical delivery.
4. Declared Product source/build/link/normal-bundle/UI artifact space has zero helper/account/service/ACL/VM or unsolicited-connection paths; source/link mutation controls must fail. Capture-denied real mode rejects screenshot/snapshot/descendant/failure/reconnect requests before output creation even when sentinels are placed in remote and secure-entry views. No sentinel in saved targets/logs/receipts/diagnostics/images/argv/environment; only generated nonsecret controlled-input files are excluded and enumerated. No use of personal content/secrets.
5. ui.py executes an exact required named test/control inventory with no skips; removing target validation, late-event filtering, cancellation, privacy denial or actual view wiring makes it nonzero. Build-only/state-dump-only results cannot pass. Retain normal build instructions and distinguish automated sidecar own-view proof from separately observed ordinary Finder launch. Missing normal-launch observation keeps AC1/SC5 unverified and landing blocked; orchestrator supplies it before task acceptance, not by fabricated receipt.

## Verify

```bash
python3 -B Product/Verification/ui.py
```

Heavy: yes

## Log

- 2026-11-13 — created by planner for independent non-network implementation after replacement-plan approval. Stable-path Finder walkthrough is an explicit standard-user observation required before acceptance; no launch or Verify performed during planning.
