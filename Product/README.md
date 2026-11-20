# Padded Product — offline native UI

Additive macOS app, `io.padded.product`. Neither PaddedSynthetic nor Laboratory
Safe is changed. Existing-server mode refuses without contact until reviewed
T012. No account credentials, personal configuration/Keychain, helper, service,
ACL, VM, network/listener/DNS or external viewer is used.

**Source-freeze candidate, not acceptance.** Exact source/build inventories and
focused evidence are recorded in the task Log. Parent review, genuine current
standard-user canonical Finder observation and authoritative default Verify
remain required. Coder-focused checks cannot authorize that observation or SC5.

## Ordinary build and launch — parent/user only, after source freeze

From the reviewed checkout, with installed tools already ready:

```sh
python3 -B Product/Scripts/build.py
```

Destination: **`/Users/padded/padded-app/build/Product/Padded.app`**.
The script prints an exclusive external evidence directory, checks installed
tools and builds `Product/Padded.xcodeproj`, scheme `Padded`, Release. It neither
installs/onboards/accepts terms, selects developers, signs/changes trust, resets
consent nor launches the app. Unsafe/unowned/symlink destinations, unknown or
modified prior output refuse. Recognized prior output is inventoried and retained
as `Padded.previous-<timestamp>.app` before replacement, not silently deleted.

After completion/review, the parent independently observes ordinary **Finder**
launch by the standard user, walkthrough, application-menu **Quit Padded**, then
Finder relaunch at that same canonical path. No fixture flags. Refusal blocks:
no Terminal exception, root, self-sign or consent workaround. Build success,
typecheck, sidecar executable and own-view launch are not Finder evidence.
The coder has not deployed or launched the canonical app.

## Everyday walkthrough

1. Launch starts empty; no connection is automatic. **Try offline demo**
   deliberately creates a ready generated desktop, without a host/hash/password.
2. **Add connection** opens the focused cancellable editor. Demo has ready
   defaults; its named **Preview a connection error** scenario makes failure/back
   discoverable. Save does not connect. Cancel editing discards changes.
3. Rows show distinct short IDs even for equal labels. Selection displays a
   readable summary; **Edit connection** reopens details. Saving increments the
   revision and retires old authority. Compact overview is usable at 820×620.
4. Existing-server selection clears demo values. Host/port are explicit;
   profile/digest/trust/closure/approval/**surface reference** are advanced,
   scrollable nonsecret details. References are not proof, account identity or
   permission. Invalid host/port/profile gets a specific error with zero starts.
5. Double Connect while pending keeps one window/worker. Cancel stops the demo
   timer. Connect again displays owned BGRA in the sole shared renderer.
6. Click viewport for basic input. Focus/editor/secure-entry/presentation changes
   revoke the worker's input epoch lease before async cancellation. Releases
   target only the still-authenticated origin; otherwise status is undelivered.
   Local fullscreen/exit/disengage/disconnect/back do not await the transport.
   Reconnect retains the window and fixed remote geometry, not old authority.
7. Existing-server connect truthfully refuses: no contact. Create/import/helper/
   tasks/sharing remain unavailable with reasons. Connection creation is not
   account creation.

Targets are in memory only; relaunch is empty. ASCII/arrows, Shift/Control and
own-window pointer handling are supported; IME/dead keys/system chords, clipboard,
files/audio and remote resizing are unavailable. Command/Option disengage.
No global monitor, tap, AX, event posting or system-key interception is used.
Demo acknowledgements are not remote/physical delivery or Padded-domain proof.

## v2 composition and bounded evidence

ProductCore and ProductDemo are the only exported package products. Normal
`App/main.swift` uses the same shared views/controller/renderer as OwnView.
Each demo producer is paired with its instance-owned one-shot synthetic verifier;
that verifier refuses other compositions and real requests. Default real surface
verifier and transport refuse. Peer verification and authenticated connection
alone show **awaiting verified surface**, with no pixels/input. Geometry is fixed
within 1024×768 packed BGRA8; incompatible geometry must refuse, not resize.

`PRODUCT_OWN_VIEW` is only a separately compiled test composition. Normal target
has no capture factory, automatic walkthrough or environment capture override.
Real/secure-entry/descendant/failure/reconnect/snapshot/hierarchy/cache evidence
is denied before traversal/bitmap/output, never redacted after writing.
Only explicitly synthetic demo captures are permitted by its test capability.
Controlled sentinels are never usable account credentials. Only the enumerated
generated input files are excluded from artifact scans. No remote text, typed
input or content hashes are used as anonymization.

The scoped credential seam borrows validated principal UTF-8 then password UTF-8
only synchronously; nothing is Codable/persisted. Exact current request authority
is rechecked after async entry and before borrowing. Generic 256/1024-byte limits
and narrower profile slots reject NUL/invalid UTF-8/empty/overlength data, never
truncate/normalize. Best-effort overwrite is not guaranteed zeroization.
No account entry is available in this composition.

### Actual worker and credential lifetimes

Process-wide admission reserves a cancellation slot **before** transport factory/
start work: at most four active-or-retiring sessions and four actual start calls.
Every retirement, including controller destruction, transfers its reserved slot
to the actual cancel Task. Cancellation does not release a slot until that
operation really returns. An indefinitely stalled adapter therefore exhausts the
fixed capacity and refuses new attempts, rather than spawning unbounded Tasks,
skipping cancel, silently recycling credit or targeting a replacement.

The input worker queue has 64 global credits across controllers, held through
actual submit completion even after focus loss/cancellation. Exhaustion reports
undelivered; it does not promise a release that could not be queued.

Credential attempts hold a single global caller/borrower slot for their entire
call, so a stalled synchronous consumer cannot accumulate further attempts.
Credential entry uses a separate single global producer slot and an absolute
monotonic deadline of at most 60 seconds; callers may only shorten it. Timeout/
cancellation resolves the waiter independently of producer cooperation, retires
only the matching request authority, cancels the timer/producer and drops the
consumer continuation. A never-returning producer keeps the one occupied slot,
so later attempts refuse without creating more abandoned Tasks. Late bytes cannot
reach a consumer. The producer closure has no request, scope or consuming
serializer passed to it. Byte/profile/cancellation/authority checks remain
immediately before synchronous borrow. An arbitrary injected closure's own memory
or CPU allocations are not controlled by Swift cancellation; owned future secure
entry still needs its reviewed bounded storage. This is not a guaranteed
zeroization or hard real-time OS scheduling claim.

These work credits bound actual Tasks and their held input values, **not** the
96-MiB partitioned pixel/JSON/conversion budget described below.

### Owned payload accounting

`PayloadStorage.swift` attaches partition reservations to actual raw buffers.
`WireValue.parse` admits a single credited immutable message copy and borrows
base64 spans from it, rather than constructing a whole-message String/UTF8 Array
or Foundation JSON tree. Bounded metadata strings use a strict byte decoder.
`PayloadCodec.swift` preflights the envelope and streams pixel base64 directly
into pre-sized owned output; frame decode writes directly into owned BGRA.
Demo uses this path. Unchanged large Data aliases retain their owner/credit;
throwing initialization and actual final-alias release are exercised.

The hard simultaneous partitions are ingress/decryption 16 MiB (each buffer
≤4 MiB), JSON/base64/native representations 32 MiB, decoded/current/pending/
renderer/old-frame backing 32 MiB, and conversion workspace 16 MiB: total 96 MiB.
Every owned raw allocation reserves before allocation and releases at actual
last use. `rawLive` records actual requested buffer capacities; `live` also
contains pre-admitted native/conversion space and is not an RSS measurement.
This offline complete-message frontend has no ingress/decryption or partial-read
implementation. Its producers/consumers enforce the 6,000,000-byte envelope,
1024×768 packed BGRA, queue and work limits without inferring Apple compatibility.

`Binding.wire` is now a direct inline enum value (no String/dictionary/indirect
box). Its encoder writes UUID bytes and decimal digits from fixed stack storage,
preserving canonical Binding JSON and the public API. Request/event/input native
tree construction and demo payload generation run inside `WireConstruction`
admission **before** constructing native values. A synchronous autorelease pool
destroys temporary values before that outer credit is released; only separately
credited Data leaves the scope. Small generic JSON is whitespace-padded to at
least 16 bytes to avoid Foundation inline Data dropping the backing owner.

Native admission is computed from checked shapes/layouts, not a whole-message
UTF16 guess: allocation-free lexical scan counts object/token bounds and
metadata spans before parsing. Native strings are ≤4096 raw bytes, keys ≤64,
objects ≤20 entries, parser ≤128 value nodes/depth <8. The representation charge
includes four text byte lanes (UTF8 + two-byte UTF16 conversion + UTF8 workspace),
64 key/value slots per object with old/new/validation overlap, and four
WireValue plus two String inline slots per token. The observed toolchain layouts
are logged by the focused test; the formula uses `MemoryLayout`, not those
observations as magic constants. Typical protocol builders are bounded by
64 tokens/four objects/8192 metadata bytes. Parser/encoder workspace separately
covers bounded UTF8 arrays/sorted keys; a possible incoming Data contiguity copy
is pre-admitted too. Dictionary capacity and UTF8 array capacity are checked in
the focused layout workload. Arbitrary native copies deliberately made by
external Swift callers are outside this owned production path.

### Revocable resource migration

The historical counterexamples remain in the append-only task Log. Owned production
pixel handoffs now use `SurfaceFrame`: backing, provider and private image are
invalidated together by a connection-specific `SurfaceResources` capsule.
`PixelView` receives that resource, not a Data or returned CGImage. The worker
can invalidate backing while MainActor is suspended; future backing comparisons
and drawing refuse immediately. A synchronous draw already in progress
linearizes before revocation; AppKit repaint/placeholder cleanup runs safely
on MainActor afterward. No claim is made about erasing pixels already scanned
out by the OS compositor during an indefinite MainActor stall.

`OwnedFrame` no longer exports/stores a mutable Data alias; explicit `cloned()`
reserves before copying. Long-lived worker metadata uses `OwnedText`, which
retains its parsed representation credit without exporting the native String.
Short scoped parsing borrows and the fixed public transport Data seam remain.
Arbitrary external callers can still allocate/copy outside the owned path; this
is not claimed to sandbox Swift/Foundation.

Actual provider/image owners share two global admission slots, pending
decode/publication shares one, and queued parsed structural events share 16.
Backpressure drops surplus frames before decoding; structural overflow revokes
both current and pending resources. Credits/slots follow actual backing and
publication lifetime, not controller labels. A monotonic timer actively retires
a handshake after at most 30 seconds (the test seam can only shorten it);
a checked surface disarms it. Complete-message callbacks are not a partial-read
network implementation.

The renderer has **no two-raster allowance**. Its direct CGDataProvider borrows
the one credited immutable pixel buffer, the private CGImage is required to
retain that same provider, and the release callback checks the original pointer
and byte count. No provider/image `.data` getter materializes another raster.
Two maximum frames therefore own 6,291,456 pixel bytes, counted once through
their actual provider/image lifetimes. Explicit clones reserve another buffer.
The renderer measurement also draws into an explicitly owned 3,145,728-byte
conversion destination charged to workspace; that known raster is not overhead.

As required by PLAN, platform/app overhead is measured separately, not asserted
to fit the payload partitions. The installed-runtime self-process test records
resident/peak resident, physical footprint and Darwin maxRSS before maximum
images, during repeated actual draws, after revocation and after terminal
cleanup, alongside raw owned capacities and admission. The max-envelope old/new
pipeline has the same self-process observation. Exact tool/build/runtime and
measurements are retained with commands/results in the task Log. These readings
include Swift/XCTest/CF/CG, mappings, stacks, allocator bookkeeping and caches;
they are process observations, not an opaque-framework hard ceiling, exact
RSS-minus-payload subtraction, system/GPU/WindowServer accounting or performance
promise. OwnView's synthetic capture bitmaps/PNGs are diagnostic-only, absent
from the normal target, and their process highwater is reported separately.

The aggregate mutation removes construction admission and must fail the actual
request-builder before-allocation assertion. Exact required inventories retain
every prior case/control; missing checks, skips, wrong failures and absent
genuine parent observation remain nonzero. No default Verify has been run by
the coder for this source-freeze candidate.

### Exact owned source/build/link closure

`build.sources()` inventories normal compile inputs: `Sources/ProductCore`,
`Sources/ProductDemo`, `App`, `Padded.xcodeproj`, `Package.swift`.
`build.review_sources()` / `ui.observation_ui_inventory()` additionally bind
`Tests/ProductCoreTests`, `Tests/OwnView`, `Scripts`, `Verification`, `README.md`.
Every file under these actual UI trees is inventoried, not an extension filter.
Source changes/additions/deletions renew observation.

`Protocol` and `AppleProtocol` are independent, **unlinked** packages, not UI
dependencies and not accepted by this UI evidence. This is not a blanket scanner
exclusion: `scope.py` checks the actual manifest, imports, Xcode local package/
file/product references and linked images/maps. A sibling import, dependency,
project source/product or actual link addition must enter the exact closure and
currently fails. Dedicated sibling-import/link controls exercise that boundary.
This separation prevents unrelated T007 work from looking accepted or silently
altering the deployed UI hash.

## Verification

```sh
python3 -B Product/Verification/ui.py
```

Parent owns authoritative Verify after genuine observation. Missing/invalid
observation exits 2 **before tool/build/UI work**. The matching channel is checked
again after the complete local inventory before success. No live path, environment
or Boolean override. Missing required v2 tests/mutations stays nonzero; no skips,
compile-failure-as-negative, build-only or state-dump-only success.
Focused helpers are not default Verify and cannot authorize the observation.
Heavy commands run serially in approved sanitized scratch with exact commands,
logs, source/artifact inventories and bounded timeouts. No historical/full-repo/
project suite is part of a focused segment.

## Trusted ordinary-launch observation — finder-launch-v1

Trusted **parent-owned evidence channel**, not cryptographic proof of GUI events.
The parent must independently collect/check actual observations. Coder/test
fixtures may not write the live record or the parent Log pin.

The fixed record path is:

```text
<git-common-dir>/gsd-path/observations/T005/finder-launch.json
```

Git-common-dir and first/main worktree are discovered by read-only Git commands.
Pin comes only from the first worktree's task Log, not this isolate's editable
copy; default Verify in the main worktree refuses. The latest standalone heading
in `## Log` must match exactly:

```text
- YYYY-MM-DD — Orchestrator Finder observation SHA256: <64 lowercase hex> — observationID: <canonical lowercase UUID> — parentSessionID: <ses_ followed by 1–92 alphanumeric characters>
```

SHA256 covers exact UTF-8 record bytes, not re-encoded JSON. Date equals the UTC
date of `observedAt`; session/observation IDs match the record. Malformed/latest/
wrong pin never falls back to an older pin or coder quote. `role` alone grants
nothing. Filesystem location plus independent parent pin is the trusted boundary,
not proof of who typed JSON. No live-record writer is included.

All inspected paths reject symlinks, nonregular/multiply-linked files and unsafe
ancestors. Trusted record/parent Log additionally require current-user ownership
and no group/other write permissions. Duplicate (including escaped), unknown,
missing fields, nonfinite numbers, coercions and Boolean-as-integer refuse.

| Object | Exact required keys / values |
|---|---|
| Root | `schemaVersion`: integer 1; `taskID`: `"T005"`; `bundleID`: `"io.padded.product"`; `bundlePath`: canonical absolute path above; `sourceInventory`; `artifactInventory`; `standardUser`; `events`; `walkthrough`; `parentProvenance` |
| Inventory entry | `path`: relative POSIX; `sha256`: 64 lowercase hex; `byteCount`: integer 0…128000000 |
| standardUser | `uid`: actual integer 1…4294967295; `alias`: safe nonsecret `[A-Za-z0-9_-]{1,64}`; `accountType`: `"standard"` (parent checks nonadministrator identity, not only non-root) |
| Event | `kind`, `timestamp`, `method`, `outcome`, in the exact order below |
| Walkthrough entry | `id`, `outcome`: `"observed"`, `timestamp` |
| parentProvenance | `role`: `"orchestrator"`; `sessionID`: actual parent `ses_` plus 1–92 alphanumerics; `observationID`: fresh canonical lowercase UUID; `observedAt`; `collectionMethod`: `"independent-standard-user-Finder-observation"` |

No `pass`/`approved`/`status` field. Timestamps are real valid second-resolution
UTC `YYYY-MM-DDTHH:MM:SSZ`, without fractional seconds/offsets; observedAt is not
future. Events exactly:

| kind | method | outcome |
|---|---|---|
| launch | Finder | opened |
| quit | application-menu | terminated |
| relaunch | Finder | opened |

`launch < quit < relaunch <= observedAt`. Walkthrough exactly, in order:

```text
overview-empty
create-edit-select-target
invalid-host-port-profile
equal-label-distinct-targets
pending-double-connect-cancel
demo-session-pattern
demo-error-back
focused-input-disengage
local-fullscreen-exit-reconnect
unavailable-system-and-existing-server
relaunch-empty
```

Each timestamp lies within `[launch, quit]` or `[relaunch, observedAt]`;
relaunch-empty lies in the second interval. Retain no typed text, personal
usernames, remote content or screenshots in this record.

sourceInventory is the **complete owned UI closure** defined above, relative to
Product, not independent unlinked protocol packages. artifactInventory is the
complete deployed canonical app, relative to Padded.app, including the marker,
executable, Info.plist and all other files. Inventories are sorted, unique,
nonempty, ≤4096 entries / 512000000 total bytes; tree traversals ≤8192 directories.
Paths `[A-Za-z0-9_./-]`, ≤512 characters, no empty/`.`/`..` components.
Record ≤4000000 bytes. Actual inventories must equal the record exactly.
Deployed marker's sources must equal `build.sources()`, artifacts equal actual
app excluding only marker self-reference. Sidecar output is not substituted for
the deployed observed artifact. No invented TTL: freshness is latest matching pin,
valid times and unchanged complete relevant source/deployed inventories.

Parent order: finish/review/freeze source → build/deploy/check exact ordinary
artifact → independently observe all real events → publish record and exact pin
only after observation → run authoritative isolated default Verify. Relevant
drift renews observation/pin. A refusal stops; no exception or fabricated receipt.

### Focused observation-interface fixtures only

```sh
python3 -B Product/Verification/ui.py --test-observation
```

This runs exactly twelve named synthetic parser/provenance tests in approved
scratch, not default Verify. Positive records/pins are labelled SYNTHETIC and
written only in that scratch. Git discovery and canonical reads are mocked in
integration cases. No live record/parent Log, canonical app, tools, core suite or
GUI is accessed. The missing-observation refusal test calls default main only
with the observation reader mocked to refuse and checks tools/core are not run.
Fixtures prove encoding/validation, never actual Finder events. Default Verify
also runs these fixtures after genuine initial observation validation.
