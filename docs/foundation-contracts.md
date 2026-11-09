# T001 foundation contracts

Scope: synthetic, non-authenticating model and own-window native prerequisite.
No endpoint, account, Keychain, permission, keyboard, VM or physical-display
acceptance is implied. No external dependencies or host adapters exist.
Sources: approved T001/T003 interface; `.project/SYNTHESIS.md` D01/D03–D06;
[`.project/research/evidence-capability-map.md`](../.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-capability-map.md) base/receipt/pending tables;
[`evidence-pitfalls.md`](../.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-pitfalls.md) P01–P09 and [`evidence-stack.md`](../.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-stack.md) S16/S17.
Excluded originals were neither copied nor read as implementation inputs.

## Runtime seam (binding for T003)

`import DomainCore`. `@MainActor public final class SyntheticRuntime` has
`public init()`, `public func send(_ command: DemoCommand)` and read-only
`public var snapshot: DemoSnapshot`. Optional client injection is available
through `init(client: any SessionClient)`; the default is `InMemorySessionClient`.
Commands and snapshots are Codable value structs. Construct a command with
`DemoCommand(name: "connect", arguments: [:])`; arguments default to `[:]`.
Runtime calls and snapshot reads belong on the main actor. T003 must use this
runtime, not duplicate its state machine.

`DemoDomain` fields: `guid`, `displayName`, `status` (all String).
The two demonstration GUIDs are `22222222-2222-4222-8222-222222222222` and
`33333333-3333-4333-8333-333333333333`; both have the display name
`SYNTHETIC Žluťoučký 🧪`. Names never select or authorize an identity.
GUID input is parsed as UUID and normalized to canonical UUID text.

`DemoSnapshot` fields and meaning:

| Fields | Contract |
|---|---|
| `revision: UInt64` | Increments for every command, including refusal/no-op. |
| `scenario: String`, `domains: [DemoDomain]`, `selectedGUID: String?` | Current demonstration and selection; initial valid scenario has no selection. |
| `accountState: String` | `ready`, `absent` (empty), or `invalid` (malformedFixture); never inferred from connection. |
| `connectionState: String` | `disconnected`, `pendingEndpoint`, `pendingAuth`, `pendingGUI`, `verified`, `blocked`. |
| `operationState: String` | `idle`, `connecting`, `refused`; independent of account readiness. |
| `generation: UInt64` | Starts at zero, increases on every new connection; not reused even across scenario loading. |
| `profileID: String`, `frameWidth: Int`, `frameHeight: Int` | Default standard 640×360; detail 1280×720; invalidDimensions has width zero. |
| `workMarker: String` | Initially `synthetic-work-0`; retained on disconnect/reconnect, reset on loadScenario. Nonsecret labels only. |
| `canPresent: Bool`, `canInput: Bool` | False until endpoint/auth/gui all clear with valid dimensions; input additionally needs modeled focus/capture/permission. |
| `tokenIssueCount: Int` | Non-authenticating model token count; increments only on complete successful GUI gate. Not a credential or auth proof. |
| `pressedCount: Int` | Zero or one symbolic demoModifier, never real key data. |
| `releaseDisposition: String` | `none`, `held`, `delivered-to-origin`, `undelivered-origin-unavailable`. |
| `diagnostics: [String]` | Ordered deterministic cause codes, including `CHALLENGE:<opaque synthetic id>`; not authentication evidence. |

Only `loadScenario` resets demonstration fields/counts/work/profile/diagnostics;
generation-clock and revision monotonicity are retained to reject old evidence.
There is no persistence across launches and no operation on an actual domain.

## Exact commands and arguments

Argument key sets must match exactly. Missing, extra, unknown or malformed
arguments refuse; unknown commands and argument-schema errors revoke active
authority with `INVALID_COMMAND_ARGUMENTS`. Errors never add an implicit default.

| Command | Exact arguments | Result |
|---|---|---|
| `loadScenario` | `id` from scenario table | Stops old generation, clears local input and resets demo state. Unknown id: `INVALID_SCENARIO`. |
| `selectGUID` | `guid`: existing parsed UUID | Changed selection releases only to verified origin, stops old client and removes trust; same GUID is a no-op. Invalid: `INVALID_GUID`. |
| `connect` | none | Requires selected ready fixture; starts fresh generation and pending endpoint gate. No selection: `NO_VALID_SELECTION`. Duplicate active/pending connect: `DUPLICATE_CONNECT_NOOP` and no new generation/effect. |
| `advanceGate` | `gate`: `endpoint`, `auth`, `gui` | Explicit fake evidence in that order. Clears corresponding gate; no authority: `NO_PENDING_GATE`. |
| `disconnect` | none | Stops origin transport before clearing held state, removes trust; preserves work/profile; `DISCONNECTED`. |
| `reconnect` | none | Clears old input and authority, starts new pending endpoint/auth/gui gates; preserves work/profile. |
| `setProfile` | `id`: `standard` or `detail` | Saves dimensions before connection/first presentation. Active generation refuses with `PROFILE_REQUIRES_DISCONNECT`; invalid id: `INVALID_PROFILE`. |
| `toggleOverlay` | none | Local composition flag only; `OVERLAY:shown:FRAME_UNCHANGED` / `OVERLAY:hidden:FRAME_UNCHANGED`. No dimension/transform negotiation. |
| `changeWork` | `marker`: nonempty, ≤100 UTF-8 bytes, no controls | Stores nonsecret synthetic label; invalid: `INVALID_WORK_MARKER`. Do not pass user secrets or real key data. |
| `mapPoint` | decimal `x`, `y`, `originX`, `originY`, `contentX`, `contentY`, `contentWidth`, `contentHeight` | Requires canInput; `MAP_RESULT:x=<pixel>:y=<pixel>` or `MAP_REFUSED`. Signed decimal/exponent notation allowed, not hex, whitespace, NaN, infinity or overflow. Refusal sends no input and never clamps outside points. |
| `holdSyntheticInput` | `id`: exactly `demoModifier` | Requires canInput; retains original GUID/generation/challenge. Otherwise `INPUT_GATE_REFUSED`. Repeated hold remains one symbolic press. |
| `loseFocus` | none | Clears local held state; sets modeled focus false; `INPUT_GATE_LOST:loseFocus`. |
| `loseCapture` | none | Same, for modeled capture; `INPUT_GATE_LOST:loseCapture`. |
| `losePermission` | none | Same, for modeled permission; `INPUT_GATE_LOST:losePermission`. No OS permission API. |
| `injectEvidence` | `guid`: UUID; `generation`: unsigned decimal UInt64; `gate`: endpoint/auth/gui; `challenge`: nonempty synthetic identifier | Applies exactly the same ordered binding validation as advanceGate. Missing or malformed evidence: `MALFORMED_EVIDENCE` (schema errors use INVALID_COMMAND_ARGUMENTS). |

Connection example: selectGUID → optional saved setProfile → connect →
advanceGate(endpoint) → advanceGate(auth) → advanceGate(gui). Before each
successful step neither presentation nor input is allowed. `GATE_CLEARED:<gate>`
records each step. The last step emits `NONAUTHENTICATING_TOKEN_ISSUED` only
after dimensions validation. A failed gate stops the client, clears input,
sets blocked/refused, and cannot be advanced again without a fresh connect.

Each pending generation exposes `CHALLENGE:synthetic-challenge-<generation>-<GUID>`.
This is deliberately visible deterministic fixture text, not randomness or
security. Evidence must bind all of GUID, generation, challenge, and expected
gate. Each gate is one-use; the final GUI completion consumes the generation's
challenge authority. After completion, repeated evidence is `REPLAYED_EVIDENCE`.
An already-cleared gate before completion is `OUT_OF_ORDER`. Other binding
failures are `GUID_MISMATCH`, `STALE_GENERATION`, `CHALLENGE_MISMATCH`.
A replaceable client refusal is `CLIENT_REFUSED`; exhaustion is
`GENERATION_EXHAUSTED`. No successful auth implies GUI trust.

Focus/capture/permission loss leaves a verified frame present but disables input.
Reconnect is the explicit way to restore all three modeled input gates; they
cannot silently recover. Releases are sent only when the same origin remains
fully verified in the client, with `INPUT_RELEASE:<disposition>:generation=<n>`.
Disconnected, replaced or unverified origin means undelivered, never a release
to the replacement generation. `InMemorySessionClient.effects` contains only
typed start/verify/stop/releaseDemoModifier effects; no arbitrary host effects.

## Scenario semantics

Every nonempty/nonmalformed scenario supplies the same two synthetic ready
domains. Select first, connect, then advance all three gates unless stated.
Scenario loading alone does not connect and never mutates a real domain.

| id | Failure/application step and result |
|---|---|
| `valid` | All ordered gates succeed. |
| `empty` | No domains, account absent, Connect refused. |
| `malformedFixture` | No domains, invalid account and `FIXTURE_MALFORMED`; Connect refused. |
| `wrongEndpoint` | Endpoint: `WRONG_ENDPOINT`. |
| `authRejected` | Auth: `AUTH_REJECTED`. |
| `unknownGUI` | GUI: `UNKNOWN_GUI`. |
| `replayedGUI` | GUI: `REPLAYED_GUI`. |
| `changedGUID` | GUI: `GUID_MISMATCH`. |
| `staleGeneration` | GUI: `STALE_GENERATION`. |
| `outOfOrder` | Endpoint receives modeled GUI-first evidence: `OUT_OF_ORDER`. |
| `invalidDimensions` | Supplies zero-width frame; after gui validation: `INVALID_DIMENSIONS`; no token/frame/input. Setting profile does not mask this fault. |
| `negativeOrigin` | All gates succeed; `GEOMETRY_NEGATIVE_ORIGIN:originX=-1920:originY=-1080`. mapPoint explicitly supplies this origin (no hidden coordinate default). |
| `releaseRace` | All initial gates succeed. Hold demoModifier then reconnect: origin transport stops before cleanup, release is undelivered, new generation starts pending. A later loseFocus cannot transfer release. |

All scenario failures issue zero tokens in a newly loaded demonstration.
Historical tokenIssueCount is not rolled back on a later failure: it is a count
of past synthetic issues, not permission for the new generation.

## Geometry

Pure `SyntheticGeometry.map` takes desktop x/y, monitor origin, monitor-local
top-left content rectangle and fixed frame dimensions. AppKit clients convert
their bottom-left view coordinates explicitly before sending these top-left
values. Content includes inclusive corners: `(0,0)` → `(0,0)`;
`(640,360)` → `(639,359)` for standard at zero origin. Interior values floor
`relative/contentSize * (frameSize-1)`. At origin `(-1920,-1080)`, that desktop
point maps to `(0,0)`; `(-1280,-720)` maps to `(639,359)`. Letterbox/outside
points are refused, not snapped to a corner. All inputs and sums must remain
finite, rectangle extents must remain positive after addition, and frames have
positive dimensions ≤16384 and area ≤67108864. These are model allocation
bounds, not approved physical support/quality thresholds. Overlay flags are
absent from mapping and cannot move or renegotiate the framebuffer.

## Typed import and fixtures — SC4 / E9–E11 / N5

`LegacyImporter.parse` reads supplied bytes and `SourceTrust` attributes with
an explicitly supplied expected `LegacyIdentity`. It never stats a path,
queries an account or adopts anything. Native output `schemaVersion = 1` is
separate from `legacyScriptVersion = "0.4.11"`. Optional plist SchemaVersion
must be integer 1; legacy records need no such key. Unknown native versions,
unknown/absent older script markers and hypothetical missing fields are not
historical compatibility. They fail explicitly; no authentic old samples exist.

All eleven base fields are required with exact observed writer types (string
CreatedAt, integer IDs, not numeric strings/Booleans/reals). GUIDs, UIDs, names,
home and shell bind the expected fixture identity. Six observed statuses remain
distinct. Deleting/deleted require deletion journal, deleted additionally
DeletedAt. Forgetting/externally-removed require reconciliation journal with
exact reason `external-account-and-home-removal`, Boolean false HomePreserved,
and the receipt additionally ReconciledAt. Unknown keys or fields from a
different phase are unsupported, never silently discarded. SourceTrust models
root:wheel, active 0644/parent0755 or receipt0600/parent0700, no ACL/symlink on
file or parent; these are supplied fixture assertions, not OS evidence.

`ImportFailure` distinguishes malformed, duplicateKey, missing, wrongType,
unsupported, identity, untrustedSource and ambiguous. The bounded parser handles
only metadata plists; unknown plist value kinds are refused by the typed schema.
XML and binary dictionaries check duplicate string keys before insertion,
including duplicate binary strings at distinct object indexes. XML external
entity resolution is disabled; internal entity declarations fail. Limits:
1MiB input, 32 levels, 1024 binary objects, 100 dictionary pairs, 65536 binary
string code units. Cycles, overflow and truncated references refuse.

`Fixtures/Legacy/*.xml` are committed synthetic originals.
`*.binary.hex` losslessly represents independently generated `bplist00` bytes
(hex avoids an opaque binary diff). Tests decode hex, verify pinned raw-byte
hashes, actually parse binary separately, compare typed results with XML, and
independently reread originals after repeated import. `manifest.json` pins
all six families. Duplicate XML and binary negatives are independent serialized
fixtures; every required key also has generated missing/wrong-type and
duplicate negatives in both encodings. Czech display names are annotations,
not a fabricated observed legacy key. `DisplayName` in an import is unsupported.

`ImportedTransaction` holds active/receipt coexistence without flattening to
ready. Identity, status pairing and common journal data must agree. Cleanup
debt is separate (`none`, `retainedActiveTransaction`, `blockedLookup`); a
successful preserved-home receipt says nothing about credential cleanup.
This is not a broad operation journal, account deletion or reconciliation engine.

Credentials are typed `SyntheticToken.fixtureA/.fixtureB`, explicitly
non-authenticating identifiers, never password-shaped strings. In-memory
`TokenItem` metadata uses final service `io.padded.account-password.v1` keyed
by domain GUID, pending service `io.padded.account-password.pending.v1` keyed
by short name. All bind controller/domain GUID. Pending additionally binds
operation UUID and `readyForResolution` phase; `prepared`, absent or differing
bindings refuse. `SyntheticCredentialResolver` returns absent/locked/denied/
error/conflict/unbound/available/pendingBound. Identical duplicates agree;
differing final/pending or duplicate tokens conflict. Pending-only remains
pendingBound and never promotes itself to final-ready. None has authentication
semantics, and no system account password is generated.

## Native environment and Verify

`bash scripts/native-environment.sh OUTPUT_ROOT` writes environment.json only
under the supplied sidecar output root. The caller must supply a fresh
sidecar-local path. It records actual command arrays, exit statuses/stdout/
stderr for xcodebuild version/SDKs, xcrun Swift, Swift version, macOS SDK path
and version; missing/unready tools return nonzero. No install, license
acceptance or developer-directory change occurs.

`bash scripts/verify-foundation.sh` creates fresh scratch, preferably under the
harness's temp opencode directory. All package build/config/cache/security/
module outputs stay there. It compiles the native probe, executes it on the
main thread and runs DomainCoreTests. NSApplication/NSWindow/NSHostingView,
actual generated-frame draw, nonblank own-view PNGs, real NSButton hitTest and
performClick target/action, and fullscreen enter/exit completion must all occur.
No AX, UI scripting, screen capture, events/monitors, permission requests or
signing credentials are involved. A bounded process timeout kills and waits
for an unresponsive probe. Any failure exits nonzero with
`NATIVE-EVIDENCE-BLOCKED`, failed step and retained artifacts. This prerequisite
does not substitute for T003's app walkthrough or later native/physical gates.

Retained outputs: environment/environment.json, build.log, native/execution.log,
native/native-probe.json, native/{framebuffer,hosting,window}.png, tests.log,
executed-test-inventory.json, fixture-input-hashes.json, foundation-result.json.
Verify requires every named matrix/runtime test to actually pass and every
native evidence step/image to exist, so disappearing test families cannot turn
into a skipped success. These outputs are execution receipts, not committed
passing substitutes. Parent orchestration independently reruns the same task
Verify at the recorded isolated base plus T001 patch; never project Verify.
