# PaddedSynthetic — M001 own-view walkthrough

This is a real native SwiftUI management app with an AppKit session window.
**Everything is synthetic. No candidate accepted.** There are no host adapters,
accounts, account passwords, Keychain calls, services, helpers, permission APIs,
real keyboard listeners, endpoint connections, pasteboard or VM implementation.
No excluded local originals are inputs. No upstream code runs.

## Build and launch

Installed ready Xcode/SDK, Swift and Python 3.9+ are required. Do not install,
accept licenses, select a developer directory, configure signing credentials,
provision an account or grant permissions to make these commands pass.

```bash
bash scripts/verify-walkthrough.sh
```

The command prints an exclusive external `padded-t003-*` scratch directory.
It provisions foundation Verify and the independent protocol Verify (which
executes main, repeated and deliberately failed runs), builds the committed
shared Xcode scheme with signing disabled, and runs the app in-process native
walkthrough mode. All build/package/module/HOME/temporary outputs stay under
explicit scratch directories. No external package is resolved. Build exit and
the actual executable are checked; an Xcode path is not a build receipt.

Launch the very same built app for human review, substituting the printed root:

```bash
ARTIFACT_ROOT=/absolute/printed/padded-t003-root
"$ARTIFACT_ROOT/PaddedSynthetic.app/Contents/MacOS/PaddedSynthetic" --receipts "$ARTIFACT_ROOT/receipt-paths.json"
```

Without `--receipts` the app starts normally with no executed receipts, not a
bundled passing substitute. The flag accepts only a small explicit manifest of
absolute receipt paths; there is no arbitrary-command adapter or personal-data
file picker. Loading a missing/invalid receipt renders an error in red. The
manifest includes two fresh executed runs, the retained red control and invalid
controls; it never changes original retained receipts. Source and evidence hashes
identify the exact patch in addition to the reviewed base revision.

`scripts/verify-project.sh` is the **distinct ship-only aggregate**. Only the ship
runtime runs it once. It additionally requires full tracked product/source,
resource, shared-scheme and both package test inventories; task landing does not
run it. Dependency scripts enforce their named executed test-method inventories.

## Synthetic domain overview — SC1 / E1–E3 / N1

1. Launch and inspect SYNTHETIC labels, separate account/connection/operation axes
   and disabled no-selection Connect. Click `empty`: loading removes stale rows,
   then “No synthetic domains”; Connect stays disabled. Click `malformedFixture`:
   loading then `FIXTURE_MALFORMED`, not readiness. Restore `valid`.
2. Select each equal-name row by its visibly distinct GUID. Save `detail` before
   connecting. Connect opens only the selected GUID's session, pending fake
   endpoint, auth and GUI. Click each fake gate in order. Repeated `Connect again`
   during and after connection does not change generation/window count. The
   action is a real native NSButton for both human use and automated walkthrough.

## Synthetic session viewport — SC2 / E4–E6 / N4

1. The AppKit window completes actual fullscreen entry before its first trusted
   synthetic frame. The saved in-memory profile is already detail 1280×720 when
   drawn; the view is a fixed 640×360 synthetic composition, **not** a pixel-exact
   quality claim. Local overlay visibility never changes frame bounds/transform
   or negotiated dimensions. Compare overlay-hidden/visible records.
2. Map all four corners: `(0,0)`, `(1279,0)`, `(0,719)`, `(1279,719)` with detail. Outside
   input is explicitly `MAP_REFUSED`, never clamped. Load `negativeOrigin`,
   select/connect/repeat gates, and inspect the same corners using explicit
   `(-1920,-1080)` monitor origin and actual AppKit-to-top-left conversion. Load
   `invalidDimensions`: zero width refuses presentation/input/token issuance.
3. Change fake work, disconnect and reconnect twice. Work/profile remain;
   generation changes, all three gates repeat, the same persistent NSWindow is
   reused. Local fullscreen exit is independent of trust/transport. Both enter
   and exit completion notifications are recorded. **This virtual display is
   not physical sharpness, real Spaces/input delivery or product support proof.**

## Synthetic safety diagnostics — SC3, SC5 / E7–E8, E12–E13 / N2, N6

1. Load each visible scenario, select a GUID and connect/advance until refusal:
   wrongEndpoint/WRONG_ENDPOINT, authRejected/AUTH_REJECTED,
   unknownGUI/UNKNOWN_GUI, replayedGUI/REPLAYED_GUI, changedGUID/GUID_MISMATCH,
   staleGeneration/STALE_GENERATION, outOfOrder/OUT_OF_ORDER. Diagnostics shows
   exact causes, hidden trusted frame, disabled input and zero fake tokens.
   Delayed/replayed evidence and precise binding/ordering are also exercised by
   the dependency runtime tests. Synthetic challenges are not auth evidence.
2. Hold only `demoModifier`, then model focus, capture or permission loss. No
   actual key is observed, logged or posted. Local pressed state clears; release
   is delivered only to the still-verified origin. In releaseRace, reconnect
   loses origin first: release remains visibly `undelivered-origin-unavailable`,
   including a subsequent focus loss. No release migrates to replacement.
3. Diagnostics begins “No executed receipts — never green”. Load receipts:
   inspect pending, main and repeated distinct IDs, source/revision/code kind,
   upstreamExecuted=false, exact code/artifact/input hashes, case expectations
   and observations, dependency provenance and open blockers. Use next/previous
   run and page controls to inspect every record. The deliberately failed
   invalid-proof assertion stays red/failed even though the harness expected it.
   Invalid/missing/version/tampered controls stay red errors, not passes.
4. Pinned audit, native proof stops and provenance buttons page through the exact
   bundled documents from T002. Both Tight advisories, skipped server proof,
   downgrade/fallback/key-export/closure obligations and D02/D03/D04/D05/D08
   native stops remain open. A model pass cannot close upstream/native/physical
   acceptance. No green overall candidate-security badge exists.

## Evidence and bounded safety — SC6 / E14 / N3

`native/walkthrough-index.json` keys each step by the **exact surface name** and
SC, and binds a nonblank own-view PNG by SHA-256 to state, native control action,
window identity/count, geometry, draw count, first-frame profile and visible
diagnostic/evidence text. All actions use actual rendered NSButton hitTest and
performClick on the main thread, normal AppKit drawing/run loop/notifications.
There is no second renderer, AX/XCUITest driver, screen recording or event
injection. The own-view images contain only generated synthetic frames and this
app's controls/documents. Human review opens the same app and inspects the PNGs;
model assertions or unit output alone cannot pass a missing rendered surface.

`adapter-negative-runs.json` covers all typed adapter operations and success,
refusal, cancellation, interruption, disconnect/focus races and modeled capture/
permission loss. Each forbidden symbolic family refuses before execution and
increments a counter. `source-scan.json` and `no-effects.json` enumerate the
exhaustive `m001-safety-scope.json` files/hashes, allowed installed dependencies,
Swift imports, Python AST imports/call paths, shell/config capabilities, compiled
link/undefined-symbol inventory and generated outputs. Undeclared source,
packages/imports/capabilities, missing negative paths or nonzero forbidden counts
fail. Fixture original hashes must remain unchanged.

`PaddedSynthetic.app` is the retained bundle actually executed, not just a
launcher stub. Xcode's split Debug dylib layout is disabled; undeclared bundled
dylibs fail. `compiled-products.json` hashes that executable and byte-identical
retained copies of the executed foundation probe and protocol runner. All three
receive link/import scans with explicit installed-framework/system-library
allowlists. `artifact-inventory.json` binds finalized app/resources, native
images/index, compiled copies, scanner outputs/logs and command receipts after
their producers exit; build caches and the manifest's own self-reference are
explicitly excluded.

Fixed reviewed subprocesses are installed build/test tools, read-only tool/SDK/
Git/getconf inventory and this exact built app, never a host effects adapter.
Receipts and outputs are scanned for secret-bearing patterns without generating
password-shaped sentinels or reading personal files. Image provenance/source
review, not OCR, bounds the image claim. Lexical/AST/link scans do not prove
arbitrary dynamic Objective-C/Apple SDK/tool behavior or whole-macOS syscall
absence. Typed counters alone cannot prove absence of bypass code; review the
source/config/import inventory as well. The program's prohibitions remain
unlimited even though this evidence space is bounded.

All process groups have bounded lifetimes and are killed/waited on normal or
error/interruption exit. Original protocol receipts/hashes and failed controls
remain byte-identical in T004's separately retained proof closure; the task
records its exact retention manifest. Task evidence is in external scratch so
sidecar retirement does not erase it. Scratch is not a backup guarantee; the
parent collects authoritative evidence before cleanup.

Any missing draw, hit-tested control, view bitmap, actual fullscreen completion,
fresh receipt, no-effects family or toolchain returns nonzero
`NATIVE-EVIDENCE-BLOCKED` with the exact step and retained outputs. Never request
permission, waive evidence, substitute a pre-generated image or relabel blocked
native work as a unit-only pass.
