---
id: T013
title: Implement the C10 listener preflight and fail-closed Product attempt ordering offline
wave: 3
deps: [T005]
status: done
agent: build_t013
base: d697a380586d56552043bc260bde99ea1923e2ca
worktree: null
task_branch: null
files:
  - Product/Sources/ProductCore/AppleListenerPreflight.swift
  - Product/Sources/ProductCore/Controller.swift
  - Product/Sources/ProductCore/Wire.swift
  - Product/App/SharedViews.swift
  - Product/Tests/C10Preflight
  - Product/Verification/c10_preflight.py
---

# T013 — Implement the C10 listener preflight and fail-closed Product attempt ordering offline

## Context

Approved C10 and M2-D14 separate a bounded per-attempt system listener observation from authentication, session grant and current-surface proof. T005 is landed: its normal `ProductUI` already injects a refusing existing-server transport and a separate demo adapter into the same `ProductController`, and renders closed `ProductError` values. Deliver a reusable, actual offline gate in that composition, not a wire-path prototype, alternate renderer or C9 preview. macOS 27.2.1 (26B131) is the candidate fixture profile, not verified ordinary-app diagnostic support, a verified live listener or proof of the TCP acceptor.

## Approach

- Own the Swift evaluator and reusable attempt-ordering gate under ProductCore, plus the narrow existing-server composition and typed refusal messages in `Product/App/SharedViews.swift` and `Product/Sources/ProductCore/Wire.swift`. Use the landed Controller start/reconnect/error flow; extend retirement only to synchronously invalidate C10 attempts before the existing async cancel, including abandonment. Keep the existing demo, renderer, target validation, cancellation, input/surface and capture-denial contracts; no change to product-wire-v2 event grammar, package manifests, Finder observation or earlier verifiers. Normal composition refuses with a specific reason and cannot use fixtures, run a diagnostic or open a socket; explicit fixture doubles are available only to offline checks.
- Inject the command runner, monotonic time and connector boundary. The command request represents only the exact non-elevated `/bin/launchctl` with argv `["print", "system/com.apple.screensharing"]` (no shell); this task does not implement or invoke a host command runner. Use explicit finite output/lifetime/freshness bounds; check them even against a misbehaving injected runner and retire late/expired results with bounded outstanding work. Reject any target other than the one per-attempt pinned numeric loopback address/family at TCP 5900, without DNS, proxy, redirect, address-family retry or fallback. Validate mode, immutable target/profile revision/binding and applicable non-effect gate inputs before requesting the observation; a nonempty reference is not authorization.
- Version the evaluator by exact declared OS/build and supported diagnostic shape. Require one unambiguous exact system job and active/passive named `Listener`, stream definition and local TCP alias mapping corroborating 5900. Reject a bare PID/running state/plist/`print-disabled`/alias/lsof or supplied historical synopsis alone. Use fixed sanitized **synthetic** 26B131-shaped diagnostic and mapping vectors labeled with their S44–S45 derivation and assumptions; do not call them an observed, authoritative or accepted host format. Unknown grammar/mapping or absent independently checked provenance for the exact ordinary-user context must never enable a real positive.
- Bind each accepted observation to one immutable target revision/transport instance/generation and fresh clock window. Consume it once immediately before the injected connector; reconnect (or any future fresh connection) repeats preflight. Recheck current identity after asynchronous stages, retire on cancellation/edit/switch/expiry, and reject stale/late successes and errors. A detected contradiction after injected open and before login cancels/retires that origin and blocks credentials; it cannot validate the already-open connection. The injected open continues only to a refusing inert next gate. No `peerVerified`, peer digest, authenticated or surface event, credentials, pixels or input can result. Later T012 owns the separately evidenced production caller and all actual release/write rechecks; do not add them now.
- Use installed local compiler/test tooling with sanitized scratch and data-only fixtures. No launchctl, OS/version/listener/port/host readiness probes, actual production app launch/deployment, TCP/socket/listener/resolver/process witness, capture, private source/log copying, account secrets or effects; no fetching/installing dependencies. Only scoped builds/execution of the owned offline checks and linked landed Product source in isolation are in scope. Record bounded structural results and closed refusal codes; never retain raw untrusted diagnostics.

## Interface contract

- ProductCore adds `public protocol ProductC10AttemptTransport: ProductInputAuthorityTransport { func invalidateAttempt(binding: Binding) }`. Controller synchronously calls it on the retiring origin before async cancel; it is thread-safe, nonblocking and performs no IO. Implementations latch invalidation even if `start` is pending, reject only the matching origin, and cannot report old completion as current. This is attempt lifecycle, not input focus authority or a wire event. Demo need not conform.
- ProductCore C10 listener gate (`Product/Sources/ProductCore/AppleListenerPreflight.swift`): public attempt-scoped `AppleListenerPreflight` exposes `beforeOpen(open: @Sendable (String, UInt16, Binding) throws -> Void) async throws`, `beforeLogin(current: Binding, contradictionDetected: Bool) throws` and `invalidate()`. One instance is initialized with the immutable `SessionRequest`, versioned exact-build diagnostic policy, `@Sendable () -> UInt64` monotonic nanosecond clock and `@Sendable (Command) async -> CommandResult` runner (`Command` and `CommandResult` nested under `AppleListenerPreflight`). Command fields are `executable: String`, `arguments: [String]`, `deadlineNanoseconds: UInt64`, `maxOutputBytes: Int`; CommandResult is one of `exited(status: Int32, stdout: Data)`, `denied`, `timedOut`, `truncated`, `unavailable`. The synchronous injected connector receives only pinned numeric address, TCP port and exact Binding; its admission is ordered atomically against invalidation, does not await, and it is never invoked on refusal. Use typed `ProductError` refusal; no listener-preflight success event or peer digest. Invalidation is terminal and cannot grant another generation authority. T013 supplies fixture-only positive controls and a refusing normal composition; T012 consumes the gate at actual worker open and pre-login boundaries, with a production runner and format policy only after independently evidenced ordinary-user exact-build provenance and specific effect approval. This contract does not authorize effects or prescribe a TCP trust event.

## Intent coverage

- None

## Acceptance criteria

1. The actual versioned evaluator accepts the explicitly synthetic 26B131 positive control only at the injected boundary. Wrong service/job/port/transport/build or grammar; missing/inactive/nonpassive, duplicate/conflicting or unsupported listener/mapping; failure/denial/timeout/over-bound/truncated output; and plist/PID/alias-only inputs all produce specific typed redacted refusals. None counts as observation of a real listener. Unapproved/missing evidence never enables a real positive.
2. The actual shared Product existing-server Connect/reconnect uses the new gate and shows actionable typed refusals through the existing controls. Valid fixture ordering is exactly a fresh completed observation before one inert connector call; no connector on failed preflight and no credentials, proof events, input or pixels even on the positive. No host address/port rewrite, fallback or resolver call. Ordinary composition remains unavailable and neither launches a diagnostic nor reads fixtures; demo still deliberately works with its separate synthetic authority.
3. Injected timing/order cases prove first versus reconnect, independent target revision/instance/generation, stale/expired/late result, duplicate Connect, cancel/edit/switch and contradiction after injected open before login. Late callbacks cannot alter successor state; invalidation retires the origin and no cached approval or released credentials survive. A redaction control confirms untrusted diagnostic text does not reach a visible error or retained output.
4. Focused Verify executes the new production evaluator and attempt gate through the actual Product controller and shared refusal presentation with injected runner/connector, meaningful positive and negative controls, no skipped case, and no host queries/effects. Bypassed preflight, reused preflight, or late success controls fail the intended ordering assertions. Do not rerun T005/T006 or Project Verify; this is only local behavior evidence, not a new Finder receipt, active listener, interoperability or SC6 acceptance.

## Verify

```bash
python3 -B Product/Verification/c10_preflight.py
```

Heavy: no

## Log

- 2026-11-23 — Created in C10 replacement plan for the independently dispatchable offline slice. T007 retains its historic blocked proof role. No product code, fixtures, build, tests, format acceptance or effects performed by planning.
- 2026-11-23 — Implemented the C10 one-shot evaluator and refusing shared Product path. Exact-build evidence is unavailable in the ordinary composition; the S44–S45 synthetic policy and injected transport hooks exist only in the offline-check build. Listener results never become wire codes or peer/session/surface authority. Controller retirement latches C10 invalidation before async cancel, including abandonment.
- 2026-11-23 — Coder local `python3 -B Product/Verification/c10_preflight.py` passed: normal composition compiled without fixtures; 29 diagnostic and 19 pre-observation refusal cases plus independently pinned first/reconnect, retirement/race/expiry, bounded stalled runners, redaction and storage release, unchanged wire refusal grammar, and separate demo controls. No real diagnostic, socket, live launch, credentials, or historical/project Verify; authoritative isolated Verify remains parent-owned.
- 2026-11-23 — orchestrator Verify (sidecar gsd-path-verify/task-t013-verify): pass, exit 0; output tail:
  ```
  C10 refusals: 29 diagnostic + 19 pre-observation cases
  C10 PASS: shared Product composition and refusal presentation; pinned per-attempt order and retirement; synthetic only
  ```
