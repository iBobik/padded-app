# Evidence — codebase

Repo root: /Users/padded/padded-app
Scanned: 2026-11-09
Checks run: Read-only Git inventory/history and static source inspection in the supplied `verify/inspect-codebase` sidecar only. `git status --short` → empty before inspection; `git rev-parse HEAD` → `ff4871a95aab9b16d661d1464afce2818cf77d0c` (matches assigned baseline); `git log -12 --format='%h %s'` → roadmap approval, M001 integration/shipment, walkthrough/proof/evidence repair work. `git ls-files ':! .git' ':!:node_modules' ':!:.project/archive' ':!:.gsd-path' ':!:.agents' ':!:.claude' ':!:.opencode'` and `git ls-files '.project/*' ':!:.project/archive'` supplied tracked inventory. Inline `python3 -B -` readers printed named committed files with line numbers or selected declarations/assertions; they did not import or execute project modules. No build, test, help, project/task Verify, app, probe, protocol runner or environment-preparation command ran. No new runtime pass is claimed; static executable/test sources are used rather than repeating M001 acceptance evidence.

## Map

- **Stack**: Swift, SwiftUI/AppKit, Foundation and CryptoKit; two dependency-free SwiftPM manifests use tools version 5.9 (`Package.swift:1–16`, `ProtocolProof/Package.swift:1–14`). Root package targets macOS 13+ and exports `DomainCore` plus `NativeSurfaceProbe`. Xcode has one Debug application target, Swift language mode 5.0 and macOS deployment target 13.0; these are declared settings, not inspected installed compiler/OS versions (`PaddedSynthetic.xcodeproj/project.pbxproj:7–20`). Python 3.9+ standard-library scripts and bash orchestrate local evidence generation (`Tests/NativeWalkthrough/verify.py:96–106`). No third-party package dependency, dependency lockfile or CI workflow appeared in the nonexcluded tracked inventory.
- **Entry points**: `App/main.swift:5–11` starts an `NSApplication` with `AppController`; the actual app is built through `PaddedSynthetic.xcodeproj`, not a root SwiftPM executable. `Sources/NativeSurfaceProbe/main.swift:124–135` starts a separate own-view prerequisite probe. `ProtocolProof/Sources/ProofRunner/main.swift:25–64` accepts one fixture file and emits a bounded result. `scripts/verify-project.sh:1–6` is the ship-only wrapper; foundation, walkthrough and protocol verification have separate wrappers.
- **Architecture**: SwiftUI overview controls and AppKit session/diagnostic windows call `AppController.send`, which passes string-named, exactly shaped `DemoCommand` values into a MainActor `SyntheticRuntime` and refreshes snapshots (`App/AppController.swift:56–87`; `Sources/DomainCore/SyntheticRuntime.swift:209–221`). Runtime authority binds GUID, generation and challenge, sequences endpoint/auth/GUI gates, and routes only through `SessionClient` to `MemoryBoundary`/`InMemorySessionClient`; no native transport adapter is connected. Session windows draw generated content only after runtime trust and fullscreen-settlement checks (`App/Session.swift:14–29,71–82`). Legacy plist parsing/credential resolution is a separate pure fixture-oriented DomainCore capability, not wired into overview loading. Independent ProtocolProof code generates synthetic frame/policy observations; the app reads explicitly supplied, locally hash-validated execution receipts rather than running an upstream candidate.
- **Conventions**: MainActor owns UI/session state; structs/enums carry identities, effects and snapshots. Commands use camelCase names with explicit key-set validation; model refusal produces specific diagnostic codes while importer/receipt readers throw typed failures (`SyntheticRuntime.swift:131–145,209–221`; `StrictPlist.swift:3–12`; `App/Receipt.swift:30–34`). Parsers reject ambiguous encodings before lossy dictionary conversion and bound sizes/depth. XCTest methods name concrete scenarios, often matrices/loops and async MainActor execution; Python `unittest`/assertions cover scanner and receipt-retention boundaries. Observed commit subjects use `roadmap:`, `integrate:`, `ship:`, `build:` and task identifiers such as `T003:`/`T004:`; this describes recent history, not a new enforced commit policy.
- **Maturity**: Implemented synthetic UI, generation/input/geometry model, strict XML/binary metadata importer, synthetic credential resolver, bounded PM decoder/policy model and own-view walkthrough instrumentation. Static test inventory contains seven runtime methods, seven fixture-matrix methods and two BoundedModel methods (`Tests/DomainCoreTests/RuntimeTests.swift:18–178`; `Tests/DomainCoreTests/FixtureMatrixTests.swift:45–241`; `ProtocolProof/Tests/BoundedModelTests/ModelTests.swift:5–25`). Native walkthrough checks include generated images and real own-control actions; they are not VM, real account, native credential, endpoint or physical-input proofs. M001 shipment is supplied settled context and corroborated by recent commit subjects; excluded archive acceptance outputs were not reopened or rerun.
- **Recent activity**: Last 12 commit subjects cluster around M001 walkthrough delivery, authoritative evidence retention, proof repairs, final ship/integration and approved program roadmap (`git log -12 --format='%h %s'`). `ff4871a` changes program planning; source inspection found no laboratory runner or headless domain-task implementation among committed product files.
- **Inventory and exclusions**: Inspected product roots `App/`, `Sources/`, `Tests/`, `Fixtures/Legacy/`, `ProtocolProof/`, `scripts/`, Xcode project, both manifests, and selected machine-readable provenance/safety declarations. Read `AGENTS.md` and current charter/roadmap for constraints, not as substitutes for code evidence. `.git` contents, `node_modules`, `.project/archive`, installed GSD Path/path skill bundles and local originals `INIT_PLAN.md`, `padded.sh`, `TODO.md` were excluded from the codebase scan. The assigned installed role/template/operating instructions were read only to execute this assignment. No original was copied, executed or treated as inspected. Parent owns pipeline gates/state/collection; only this report is written.

## Finding: The application and SwiftPM executable are different entry points

- **Claim**: Root `swift build` products are DomainCore and NativeSurfaceProbe; the actual PaddedSynthetic app has a separate Xcode target that also compiles walkthrough/safety instrumentation into Debug.
- **Source**: `Package.swift:7–15`; `PaddedSynthetic.xcodeproj/project.pbxproj:11–29`; `Tests/NativeWalkthrough/verify.py:156–168`.
- **Confidence**: high
- **Why it matters here**: A package-only build does not exercise the app. Existing probe/UI instrumentation is a synthetic foundation, not a ready laboratory runner.

## Finding: Session authority and effects are intentionally synthetic and in memory

- **Claim**: The active app boundary wraps only InMemorySessionClient, and its forbidden-effect API records symbolic refusals without a command/path/executable payload. The session viewport paints generated shapes/text rather than received remote pixels.
- **Source**: `App/AppController.swift:29–32`; `App/MemoryBoundary.swift:4–25`; `Sources/DomainCore/SyntheticRuntime.swift:51–85,165–205`; `App/Session.swift:14–29`.
- **Confidence**: high
- **Why it matters here**: Biggest load-bearing surprise: a real native window/fullscreen walkthrough is not a native remote-session backend or VM capability. Replacing this boundary requires later approved proof, not merely enabling an existing connection option.

## Finding: Overview scenarios do not exercise the strict legacy importer

- **Claim**: Runtime scenario loading constructs two ready domains from hardcoded GUIDs (or assigns empty/invalid state); it does not parse the committed legacy fixtures. LegacyImporter exists independently and uses caller-supplied expected identity and SourceTrust attributes.
- **Source**: `Sources/DomainCore/SyntheticRuntime.swift:125–129,146–164`; `App/AppController.swift:69–81`; `Sources/DomainCore/LegacyImport.swift:49–80`; `Tests/DomainCoreTests/FixtureMatrixTests.swift:45–74`.
- **Confidence**: high
- **Why it matters here**: Rendered selection and fixture parser tests cover separate seams. Neither proves real filesystem provenance, directory adoption or live migration; their separation is deliberate foundation scope, not grounds to reopen immutable M001.

## Finding: Legacy compatibility and credential state have narrow explicit boundaries

- **Claim**: The importer accepts ScriptVersion 0.4.11, rejects other versions as historically unverified, distinguishes native schema version, and preserves all six statuses plus active/receipt cleanup distinctions. Credentials are closed synthetic token cases, not actual Keychain values; unresolved pending tokens are not silently promoted.
- **Source**: `Sources/DomainCore/LegacyImport.swift:4–6,98–103,147–156,160–207,211–235`; `Sources/DomainCore/StrictPlist.swift:18–36,71–101,124–138`; `Tests/DomainCoreTests/FixtureMatrixTests.swift:129–239`.
- **Confidence**: high
- **Why it matters here**: Existing types/tests offer reusable contracts, but do not establish older historical support, trusted host metadata or credential access. Local unavailable originals cannot close that evidence gap.

## Finding: ProtocolProof executes an original toy wire model, not candidate RFB or crypto

- **Claim**: The independently built model checks a PM version-1 bounded row format (input 4096 bytes, dimensions at most 16, output at most 512 bytes) and symbolic authentication policy. Even accepting observations never set native trust; there is no upstream decoder/authentication implementation in its dependency graph.
- **Source**: `ProtocolProof/Package.swift:4–13`; `ProtocolProof/Sources/BoundedModel/Model.swift:1–15,18–25,61–83`; `ProtocolProof/Tests/BoundedModelTests/ModelTests.swift:16–24`. `docs/proof-provenance.json:3–5,14–24` corroborates provenance only.
- **Confidence**: high
- **Why it matters here**: Model receipts cannot accept a candidate closure or authorize a credential-bearing native run. Existing candidate revision strings are documentary pins, not dependencies loaded by the app or proof executable.

## Finding: Evidence presentation fails closed but is not signed lab enrollment

- **Claim**: ReceiptReader rejects duplicate JSON keys, invalid schema/status relationships, traversing/symlink paths and changed referenced bytes, and accepts only local-model/reviewed-slice kinds. Diagnostics requires an explicit absolute-path manifest and shows missing/malformed receipts as errors; no signed runner/guest enrollment protocol is implemented there.
- **Source**: `App/Receipt.swift:30–112,116–159`; `App/AppController.swift:129–157`; `Tests/NativeWalkthrough/verify.py:125–154`.
- **Confidence**: high
- **Why it matters here**: Local evidence integrity and clear non-green states can inform later laboratory UX, but SHA256/local-file checks do not independently establish runner/run/guest/control-channel identity.

## Finding: Full Verify is a composition of expensive native-own-view checks

- **Claim**: The ship wrapper calls walkthrough verification with project inventory; walkthrough in turn executes foundation Verify, protocol Verify, an arm64 Xcode build, binary inspections and the native app. It expects two passing protocol runs and a deliberately failing negative-control run with distinct identities.
- **Source**: `scripts/verify-project.sh:1–6`; `Tests/NativeWalkthrough/verify.py:70–93,113–161,171–212`; `scripts/verify-foundation.sh:28–44,49–80`.
- **Confidence**: high
- **Why it matters here**: This is not a cheap/read-only discovery command. No command needed rerunning for this static map; M001 acceptance is not reopened. New source additions would also interact with explicit inventories, not automatic suite discovery alone.

## Finding: Current build and safety evidence cannot supply M002 signing or isolation proof

- **Claim**: The only Xcode application configuration explicitly disables signing, sandbox and hardened runtime. SafetyChecks tests typed negative adapter paths, with an explicit limit that counters are not OS-wide syscall evidence; source/link/output scans are bounded rather than an OS security sandbox. No Virtualization runner target appears in the inspected manifests/project.
- **Source**: `PaddedSynthetic.xcodeproj/project.pbxproj:7–20`; `Package.swift:7–15`; `ProtocolProof/Package.swift:7–13`; `Tests/SafetyBoundary/SafetyChecks.swift:8–42`; `scripts/check-no-effects.py:101–154`; `docs/m001-safety-scope.json:18–30` (scope declaration).
- **Confidence**: high
- **Why it matters here**: M002 cannot inherit signed runner launch, authenticated guest enrollment, restricted artifact transfer, native network denial or complete baseline recovery from these sources. Their absence is future work/evidence, not a defect in the shipped synthetic slice. Do not provision or substitute host experiments while preparation remains deferred.

## Apparent intent

- **Inference**: This is a deliberately replaceable synthetic native-client foundation, not a partially enabled production account manager. Supported by SessionClient, explicit synthetic authorities, separate account/connection/operation snapshot fields and generated frame labeling (`Sources/DomainCore/SyntheticRuntime.swift:20–63`; `App/Session.swift:23–28`).
- **Inference**: The code is becoming an evidence-visible, fail-closed system: replay/generation refusals, explicit undelivered releases and hash-bound receipt UI are first-class paths rather than generic connection errors (`SyntheticRuntime.swift:132–144,180–205`; `App/Receipt.swift:48–112`). This does not imply that native trust mechanisms are already available.
- **Settled boundary, not inference**: M002 preparation is deferred: “Zatím pracujme bez toho, zařídím později”. No VM allocation/provision/boot/purchase, host privilege, account/service/Keychain/credential/permission/event/network mutation or preparation question is authorized. M001 is shipped and its archives immutable. Headless task work is approved roadmap scope for M005 and regression M006 only; no backend choice or present implementation follows (`.project/ROADMAP.md:95–117,209–217,242–243,259–284`; assignment constraints).

## Open questions for define

- **Future intent boundary, not a question to ask now**: Which bounded, non-provisioning outcome should M002 define while preparation remains deferred? The committed product has no lab runner and the roadmap's native launch/isolation/recovery criteria cannot be demonstrated by the existing in-memory boundary. Preserve the deferred approval gate rather than converting preparation into a current prerequisite or inferring that documentation/static models satisfy native criteria (`.project/ROADMAP.md:95–117`; findings above).
- No new product-policy ruling is inferred from this scan. VM location/resources/configuration, native quality thresholds, physical shortcut/escape policy and headless-task backend selection retain their existing later owners/gates; no preparation prompt or M005 implementation request is raised here.

## Blocked areas

- Local originals `INIT_PLAN.md`, `padded.sh`, `TODO.md` — excluded and unavailable in the sidecar; not copied, executed or inspected. Authentic historical-source compatibility cannot be inferred from fixture code or these filenames.
- `.project/archive` and installed pipeline bundles — excluded from the scan; archives were neither opened for acceptance reassessment nor modified. Previously accepted M001 execution evidence was not rerun. Static checks describe implementation/test contracts, not newly reproduced runtime results.
- Native lab, real endpoint/auth/GUI/stream binding, real Keychain/account operations, signed helper authorization, physical input/geometry and GUI-independent task lifecycle — no implemented/proven adapter found in the inspected product; tests would require later authorization/evidence. Current deferral and no-effects constraints preclude host substitutes.
- Installed compiler/SDK readiness, VM terms/capacity, actual current build/test status — not probed; manifest settings and existing verification code do not prove the environment. No blocker here authorizes installation, provisioning or repeated M001 Verify.
