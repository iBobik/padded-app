# Roadmap — Padded

Initial roadmap — 2026-11-08. Owner approval received; canonical checkpoint and milestone status are recorded in STATE.md and the entries below. Approval is not product verification.

Owner ruling, 2026-11-08: „Schvaluju“; qualification verbatim: „Ale snad není nutné commitovat @INIT_PLAN.md a @padded.sh“. The supplied reference inputs remain local and unmodified, excluded only by this checkout's Git info/exclude; they are not included in the roadmap checkpoint. Source hashes and availability limits are recorded in SOURCE-INPUTS.md.

Authority: [approved charter](CHARTER.md), [settled synthesis D01–D09](SYNTHESIS.md), and subordinate [initial product requirements](../INIT_PLAN.md), with the explicit owner addition recorded below. Evidence: archived [research manifest](archive/001-synthetic-walkthrough-and-proof-contracts/research/RESEARCH.md), [domain](archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-domain.md), [stack](archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-stack.md), [pitfalls](archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-pitfalls.md), and [capability map](archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-capability-map.md). [LESSONS.md](LESSONS.md) was read for this re-slice; it records exact-format handoff lessons. Existing research does not establish headless-task feasibility. This re-slice performs no product verification.

Boundary re-slice proposal — 2026-11-09, pending owner approval: [STATE.md § Log](STATE.md#log), 2026-11-09 build entry beginning “deferred roadmap re-slice at first boundary after integrated M001”, records owner rulings verbatim: “Rád bych to začlenil do roadmap.” then “Po dokončení M001 (recommended)”. The 2026-11-09 inspect entry records M001 integration at `eae29867519db753efcf27fcd6a5d0907d57b799` and this deferred follow-up before M002 definition. Requested scope source: local read-only [TODO.md § Spouštění úloh v doméně bez desktopu](../TODO.md#spouštění-úloh-v-doméně-bez-desktopu), available and read at this re-slice; STATE records SHA256 `58c921f36b9cd35986b1b2dfe22fb03127d001fb87e7fa70203542dfd3ef618e`. TODO remains local, unmodified and excluded from the checkpoint; future readers must not assume it is available in another checkout. The bounded requirements are captured in M005/M006, not the entire TODO. Its backlog label is not implementation approval. The immutable baseline is [ROADMAP.before-reslice.md](ROADMAP.before-reslice.md); M001 and active M002 are unchanged. Archived [discussion A001](archive/001-synthetic-walkthrough-and-proof-contracts/discuss/ANSWERS.md#answer-a001--2026-11-09--nezávazný-podnět-testování-bez-vm-a-fake-door-ui) is nonbinding context only: no fake-door deliverable, cloud purchase, host-test replacement or contract expansion follows from it.

Owner approval of this boundary re-slice — 2026-11-09: “Schválit roadmapu (recommended)”. This approves the M005 headless-task addition and M006 release regression, not implementation, VM preparation, host installation or service/network effects. The proposal paragraph above records its pre-approval provenance; STATE.md and the approval checkpoint record the accepted state.

## Coverage and sequencing

Seven milestones isolate the environment, native transport, and physical proof gates that cannot be replaced by synthetic success. The usable imported-domain client, full lifecycle and remaining daily UX share one product milestone rather than separate infrastructure-only increments. Personal-release acceptance follows; templates remain a conditional later stage.

The owner-added headless tasks join pending M005's existing domain identity, authorization, lifecycle and daily GUI outcome; M006 owns their actual-release regression. No additional milestone is necessary: a separate task runner would duplicate the same safety/product gates, while M005 can ship the integrated capability using only its existing dependencies. M005 must resolve task identity/authorization and GUI-independent lifetime assumptions through milestone research and a signed native lab proof gate before task-management UI implementation or broader task-runner rollout; a GUI-only demonstration cannot clear it. This does not move broad lifecycle work ahead of M003/M004 or change active M002's deferred preparation gate.

| Charter coverage | Owning milestones |
| --- | --- |
| Full scope in: feasibility before broad rewrite; SC1 | M001 proof contracts; M002 safe lab; M003 native session proof; M004 physical feasibility; all must precede M005 |
| Full scope in: own client and UX01–UX09; SC2–SC5, SC8 | M001 synthetic walkthrough only; M003–M004 real feasibility; M005 complete daily product; M006 release regression |
| Full scope in: adoption/create/overview/onboarding/doctor/recovery/reconciliation/quarantine; SC6–SC7 | M001 typed synthetic foundations; M005 native implementation and migration; M006 release preservation |
| Full scope in: GUID credentials/consent/narrow broker/internal protection/home ACL preservation; SC3, SC6–SC7 | M001 refusal contracts; M003 connection trust; M005 real credential and authorized operation evidence; M006 security closure |
| Full scope in: synthetic backend/disposable VM/controlled physical testing; SC8–SC9 | M001 nonprivileged backend; M002 lab; M004 physical validation; M005–M006 ongoing isolated native evidence |
| Full scope in: personal release/security/migration/local signing/helper lifecycle/support limits; SC9 | M003–M004 measured feasibility; M005 migration/helper proof; M006 final personal-release acceptance |
| Full scope in: separately approved later private templates; conditional SC10 | M007 only after its explicit entry approval; not a first-release gate |
| Explicit owner addition: named GUI-configured one-shot tasks/services without domain GUI login; command/args/cwd/optional environment; start/stop/restart/log/status/uptime/exit; concurrent independent tasks, service deduplication, domain-only environment and owned-process stop; survive VNC disconnect and GUI logout (STATE 2026-11-09 deferred ruling; local TODO source above) | M005 Domain task configurations and controls, native proof gate and integrated acceptance; M006 same-surface release regression, security and lifecycle closure |

| Synthesis coverage | Owning milestones |
| --- | --- |
| D01 architecture and independent state axes | M001 foundation; M003 replaceable native adapter; M005 product integration |
| D02 pinned interoperability candidate and security gates | M001 bounded static audit and executed isolated non-secret malformed-protocol/decoder/auth/refusal harness with exact-code receipts; M003 complete remediated candidate-closure checks before credentials and native acceptance; M006 exact release closure |
| D03 connection-bound endpoint/GUID/GUI/display trust | M001 synthetic refusal model; M003 real witness/stream proof; M004 physical confirmation; M005–M006 regression |
| D04 measured profiles/AppKit geometry | M001 synthetic geometry; M003 real received dimensions; M004 physical profile; M005 persistence; M006 support matrix |
| D05 focus-gated public input/lock recovery | M001 pure routing; M003 native lock/reconnect; M004 approved capture/physical proof; M005 product UX; M006 limitation acceptance |
| D06 typed legacy import/GUID credential transactions | M001 observed 0.4.11 fixtures; M005 authentic historical evidence and live adoption; M006 migration receipts |
| D07 resumable operations/narrow broker | M001 bounded safety model only; M005 signed guest authorization prototype then native lifecycle; M006 upgrade/uninstall |
| D08 user-session disconnected-first lab | M001 proof specifications; M002 deferred enablement; M003/M005/M006 use proven lab |
| D09 personal release/later template boundary | M001/M003 provenance; M006 personal release; M007 separately approved templates |

All charter vetoes and corrections apply throughout. Standard macOS accounts share the kernel/services; neither lab VMs nor a verified client imply complete account isolation. Remote product access from the Internet, irreversible purge, public catalog, general root execution, automatic console/anonymous fallback, secret-bearing diagnostics and permission bypasses remain excluded. This does not prohibit constrained, explicitly approved laboratory package/Git/API egress under D08, with audited restrictions and proven host/LAN/inbound denial. Clipboard/file sharing defaults off; any later per-session opt-in never includes login passwords. Public licensing/distribution/notarization requires a new proposal, not an added personal-release gate.

Future approval questions below are carried gates, not present scope conflicts or permission to ask for VM preparation now. Each owning milestone must resolve its open questions through milestone-scoped research/decision and obtain the named approvals before dependent planning, implementation, testing or acceptance as applicable. Failure of a required feasibility criterion blocks dependent work; it does not authorize a scope cut. Current actionable NEEDS-USER scope cuts: **0**.

## Milestones

### M001 — synthetic-walkthrough-and-proof-contracts

Goal: Deliver the thinnest clearly synthetic native end-to-end domain walkthrough with fail-closed safety contracts, a bounded static candidate audit and executed isolated no-credentials malformed-protocol/decoder/auth/refusal checks, without real system integration.
Depends on: []
Surfaces: Synthetic domain overview, Synthetic session viewport, Synthetic safety diagnostics
Status: shipped
Archive: .project/archive/001-synthetic-walkthrough-and-proof-contracts
Integrated: eae29867519db753efcf27fcd6a5d0907d57b799

Scope: in
- Native Swift management shell, AppKit session window, DomainCore independent account/connection/operation axes and replaceable non-root SessionClient boundary, using only in-memory credential/directory/filesystem/operation adapters and synthetic frames.
- Fixture overview to selected GUID, fake endpoint/auth/session outcomes, trusted synthetic framebuffer, focused input decisions, disconnect and fresh-generation reconnect retaining fake work. Model stored profile before display, overlay stability, coordinate transforms and Space lifecycle without claiming physical behavior.
- Typed observed 0.4.11 XML and explicitly checked binary-equivalent fixtures; native SchemaVersion 1 distinct from ScriptVersion; all six statuses, journals/receipts, cleanup debt, malformed/duplicate/unknown fields, identity reuse and pending/final conflicts. No broad lifecycle rewrite.
- Pure connection-generation and input/refusal/release logic; explicit gate specifications and stop conditions for D02/D03/D05/D08 native proofs, including endpoint enrollment, witness-to-stream binding, capture/escape, guest identity/network/recovery and redacted evidence.
- Bounded static security/provenance comparison of D02's pinned Chapoly iShareScreen candidate against its original and experimental C fork. Record M2, downgrade, console/error fallback, recorder key export, decoder advisories and dependency/license closure gaps; released LibVNCClient 0.9.15 is not a safe default.
- Deliver and execute a bounded isolated non-secret malformed-protocol/decoder/authentication/refusal harness in this foundation, using reviewed minimal code or documented-behavior slices and synthetic non-secret inputs only, with no live endpoint or account credentials, including synthetic account passwords. Exercise malformed/truncated/oversized frames, unsolicited encodings, invalid authentication/server-proof outcomes, downgrade and forbidden fallback refusals. Record real check receipts identifying exactly exercised source revisions/code, dependency artifacts, cases and observed outcomes; preserve reuse/translation provenance and applicable terms. Do not embed an unsafe unreviewed candidate stack in the app or equate checks of a model/reviewed slice with execution of an unexercised upstream decoder/auth implementation. Exposed defects and unexercised candidate paths remain explicit blockers; complete remediated candidate-closure acceptance stays in M003.

Scope: out
- Real credentials, account or Keychain access, services, helper registration, permission prompts, native event taps, VM setup and physical certification. None is required to ship this synthetic slice.
- Candidate credential-bearing execution, full remediated dependency-closure acceptance and actual native endpoint/authentication/session proof deferred to M003; the bounded isolated no-credentials harness and its exact-code execution receipts are required here, not deferred. Lab enablement belongs to M002; physical proof to M004; general lifecycle/migration to M005.

Success criteria
1. Synthetic domain overview visibly labels all domains and outcomes synthetic; selecting a fixture GUID and connecting completes the fake endpoint/auth/GUI path into its own synthetic session, with account, connection and operation states separately visible.
2. Synthetic session viewport applies the saved fake profile before presentation, keeps fake remote dimensions/content stable under local overlays, exercises corner/monitor-origin transforms, and disconnects/reconnects with a new generation while retaining fake work. Fullscreen behavior observed here is not physical support evidence.
3. Synthetic safety diagnostics gives a specific blocked cause for wrong endpoint, authentication rejection, unknown/replayed GUI evidence, account recreation and stale generations; no trusted frame/input or inappropriate credential release crosses a failed gate. Pure focus/capture/permission-loss scenarios clear local keys and never send stale releases to a replacement connection; undelivered remote releases remain explicit.
4. Typed fixture outcomes preserve all six legacy statuses and receipt/cleanup distinctions, reject ambiguous identity/type/version/pending bindings, preserve original records and distinguish locked/denied/error from absent credentials. Hypothetical old-version fixtures are labelled unsupported evidence, not historical compatibility.
5. The static audit identifies exact candidate pins and known unsafe paths with reviewed-source provenance and unclosed obligations. Synthetic safety diagnostics exposes the executed isolated no-credentials harness outcomes for malformed frames/protocol, unsolicited encodings, invalid auth/server-proof outcomes, downgrade and forbidden fallback. Reviewable receipts identify the exact exercised source/code and artifacts, inputs, checks and observed results; a specification or static review alone cannot satisfy this criterion. Model/slice checks are explicitly distinguished from candidate implementation checks; unexercised code has no inferred pass. Unresolved candidate defects block candidate execution/adoption as applicable without being relabelled remediated. No as-is candidate is accepted, and bounded checks do not claim complete crypto/decoder security or native interoperability. Each risky native contract retains its evidence requirement and failure stop before dependent work.
6. The walkthrough and executed isolated harness require no credentials, real accounts, Keychain, service changes, permission prompts or VM, and the harness makes no live endpoint connections; outputs contain no secrets or recorded keystrokes. Only reviewed minimal code/dependencies enter the isolated harness, not an unsafe unreviewed candidate embedded in the app. Safety-model coverage remains bounded to this walkthrough and early protocol risk burn-down rather than implementing the later lifecycle in advance.

Risks
- A coherent fake client can conceal an impossible native endpoint/GUI binding; M003–M004 remain mandatory before broad rewrite regardless of this milestone's result.
- Static analysis and bounded harness execution can expose disqualifying defects, but receipts cover only the exact exercised code/cases, not an untested candidate closure or general codec safety. Synthetic geometry cannot certify physical input or displays.

Open questions
- None

The bounded synthetic deliverable, static audit and executed isolated non-secret harness are settled by D01–D06/D08; native unknowns and full candidate remediation are explicitly owned below, not prerequisites quietly imported into M001. The empty-list marker is normalized to the router's exact format; no question, scope or dependency was removed.

### M002 — deferred-safe-laboratory

Goal: Deliver an approved disposable macOS laboratory that can safely authorize isolated native experiments without host privilege or personal secrets.
Depends on: [M001]
Surfaces: Laboratory runner console
Status: active
Archive: null
Integrated: null

Scope: in
- After the deferred preparation approval only, app-based Apple Virtualization runner under padded; applicable terms, actual toolchain readiness and measured resource fit. Domains remain accounts inside the guest, not a production VM redesign.
- Disconnected-first guest with synthetic accounts; authenticated runner/run/guest/control-channel and allowlisted GUID binding; restricted code/artifact transfer without personal mounts. If connectivity is necessary, constrained explicitly approved package/Git/API egress with audited app-managed restrictions and observed host/LAN/inbound IPv4/IPv6 denial; no NAT/host-only-as-isolation claim.
- Pinned consistent shutdown golden base and complete writable/auxiliary/identity/configuration recovery; per-clone separation, redacted result retention and stable lab signing/Bundle IDs distinct from personal release identities. First consent is explicit, not copied TCC state.

Scope: out
- Preparation or allocation while the current deferral stands; host sudo/root daemon, personal home/Keychain/SSH agent/cloud/keys, clipboard/folder/USB passthrough and unrestricted networking.
- Product session feasibility, physical display/input acceptance and production helper installation belong to M003–M006; successful lab boot proves none of them.

Success criteria
1. Laboratory runner console shows actual signed non-admin launch/configuration/boot, guest/run identity, synthetic target allowlist, approved configuration and measured peak disk/RAM/headroom; it refuses native privileged execution for a wrong guest/run, stale endpoint, unknown GUID or unverified enrollment.
2. Laboratory runner console exposes an approved code/artifact channel and demonstrates no personal passthrough or secrets. Network-free operation is explicit; any enabled restricted connectivity has native denial evidence for host/LAN/inbound IPv4/IPv6, not just a NAT label. SSH, if used, rejects independently unenrolled/mismatched keys.
3. Laboratory runner console can restore the complete pinned shutdown baseline and demonstrate independent concurrent clone identities/state, recover retained redacted results after interruption, and report failed restore without silently destroying evidence. Disk overlay or memory save alone is not accepted.
4. Applicable macOS/Xcode/runner terms and actual signing/consent continuity are recorded before provisioning/suites; lab signatures do not confer blanket helper/TCC authority. No suite can affect host accounts or personal secrets.

Risks
- Observed M5/32 GB and roughly 30 GiB free do not prove workload fit; unsuitable capacity or unproven enrollment/artifact isolation blocks dependent experiments.
- Virtualization licensing, first boot and signed permission continuity remain unverified until this milestone; network labels and guest markers are not security boundaries.

Open questions
- [Future user approval — lab enablement milestone, before VM-dependent work] User later confirms preparation, location, capacity and approved lab configuration; keep privileged work blocked until then. Do not ask again now or substitute host tests. (SYNTHESIS Still unknown: Deferred VM location/resources/configuration; charter correction “Zatím pracujme bez toho, zařídím později”.)
- [RESEARCH / lab enablement before privileged suites] Actual runner launch/configuration/boot, authenticated enrollment and artifact channel, host/LAN denial, complete restore and signing continuity need native proof. Read applicable macOS 27/Xcode/runner terms before provisioning; measure image minimums plus peak workload disk/RAM/headroom, not an invented GB allocation. (SYNTHESIS Still unknown: Runner as padded; D08.)
- [RESEARCH / environment readiness] Confirm selected toolchain onboarding/build capability and host/guest versions; the Xcode path alone is not a successful build receipt. No installation permission follows from this roadmap.

### M003 — audited-native-session-feasibility

Goal: Prove a remediated native client can safely open and reconnect the selected standard-account GUI on the same guest while its controller remains logged in.
Depends on: [M001, M002]
Surfaces: Native feasibility session window, Native feasibility diagnostics
Status: pending
Archive: null
Integrated: null

Scope: in
- Minimal reviewed native interoperability adapter using D02's selected strategy, not the Python viewer/proxy/clipboard stack. Exact source/artifact/transitive/codec closure, provenance and personal-use terms before candidate use.
- Building on M001's bounded audit and executed non-secret harness receipts, complete and verify the exact remediated candidate closure before any account credential run, including synthetic passwords: audited crypto/server M2 and no downgrade, removal of console/anonymous/error fallback and recorder key/secret capture paths, decoder advisory remediation, strict unsolicited encoding refusal and isolated non-secret malformed-frame/authentication evidence against that closure. Extend or repeat checks where code/closure differs or coverage is missing; M001 model/slice receipts do not clear unexercised candidate paths. Unknown C-fork patch status is not remediation.
- Prepared-lab actual same-host new login and existing GUI reconnect, connection-bound endpoint enrollment/continuity, non-downgrading auth before encrypted alternate-session credentials, and fresh GUID/GUI/display/actual-stream binding before trusted presentation/input. Minimal non-root witness experiment only, not an assumed attestation API.
- Real frames/profile negotiation, fullscreen prototype, media-path observation, lock/controller-lock/user-switch and transport-loss behavior with retained work. Diagnose safe unlock capability without blind framebuffer typing. Quality targets govern acceptance; physical capture and geometry acceptance remain M004.

Scope: out
- Broad lifecycle rewrite before both M003 and M004 feasibility pass; production dependency acceptance without all required native/physical/license receipts; a launcher as the MVP.
- Native system-key capture until M004 policy approval; physical support certification, silent degraded modes, inferred HP over a TCP tunnel and automatic destructive recovery.

Success criteria
1. Native feasibility session window displays actual frames from the selected synthetic standard account while the guest controller stays logged in, but only after independent endpoint/auth/GUID/GUI/display/stream binding for the current connection generation. A correct-GUID report without actual stream binding cannot pass.
2. Native feasibility diagnostics demonstrates bad/replaced/occupied endpoints, auth rejection, invalid server proof/downgrade, unknown/replayed GUI witness, console/user switches, recreation and transport loss fail closed at the correct trust gate. No unverified secret release, console/anonymous fallback, trusted wrong desktop or input into an unknown session occurs.
3. Native feasibility session window reconnects existing work under a fresh verified generation and distinguishes disconnected, locked and authentication-failed states. Target/controller lock and user switch have actual receipts; no password typing into unverified focus, logout or restart substitutes for reconnect. Any remaining manual-unlock limit is explicitly accepted before this feature passes.
4. Native feasibility diagnostics records reviewed code/artifact closure, hardware/OS, lab identity/network policy, controller/domain GUIDs, generation, enrollment/auth path, actual media path, received dimensions, points/backing/profile, permission state and redacted negative results. Beyond M001's bounded executed harness, candidate remediation and isolated non-secret protocol/decoder checks cover the exact remediated closure and pass before any secret-bearing run; static review or receipts for different/unexercised code cannot satisfy them.
5. Actual small-text/scroll/pointer/refresh/latency measurements meet explicitly approved candidate profile/quality targets before prototype quality acceptance. Caps and unsupported modes are visible; HP is optional and never inferred from TCP forwarding or a 4K stream labelled 5K/6K. Physical feasibility remains unaccepted until M004.

Risks
- No proven ready-made GUI attestation is supplied; the witness may fail to bind the actual stream under replay/console switching. Failure blocks UX02/SC3 and expansion, requiring a bounded technical redesign rather than waived identity proof.
- Apple interoperability may fail same-host safety, native bridge, licensing or quality gates. Only then reconsider bounded per-domain capture with explicit login/lock design; do not quietly adopt another unsafe engine.

Open questions
- [RESEARCH / native prototype proof] Can independently enrolled trust remain bound to the actual endpoint, audited authentication and selected GUID/GUI/display/stream through new login, reconnect, console switches and lock? Prepared-lab native proof here plus required physical feasibility in M004 must pass before M005. If stream binding or same-host safety fails, block and revisit the technical design, never waive SC1/SC3. (SYNTHESIS Still unknown: Transport/endpoint/auth/GUI; D02–D03.)
- [RESEARCH / dependency acceptance] Before candidate use, pin and review exact source/artifact/transitive/codec closure and remediate known blockers; before production adoption, complete native interoperability/security/license receipts under D02/D09. No baseline/fork is already accepted. Physical receipts are supplied by M004 and release closure rechecked by M006. (SYNTHESIS Still unknown: Exact candidate suitability.)
- [Future user approval — session feasibility milestone, before prototype quality acceptance] Present measured candidate modes and caps, then obtain explicit profile/quality/latency criteria before a pass/fail acceptance decision. Measurements without product thresholds may inform that decision; they cannot set it. No arbitrary threshold, HP mandate, 4K-as-5K claim or silent degradation. (SYNTHESIS Still unknown: Quantitative quality/profile/latency targets.)
- [RESEARCH plus Future user approval — reconnect/lock milestone before feature acceptance, and explicitly before personal release] Prove actual lock/identity behavior without blind typing or destructive recovery; present concrete safe capabilities and obtain acceptance of any remaining manual-unlock limitation. Do not preselect the limitation as acceptable. Initial owner: M003; M005 integrates the approved behavior and M006 rechecks its release acceptance. (SYNTHESIS Still unknown: Safe unlock path.)
- [RESEARCH / feasibility support matrix] Pin actually tested Apple silicon/macOS 27/toolchain versions and measured profiles before declaring support; M5/32 GB/virtual-display observations are not physical or capacity certification. Schedule/budget estimates follow technical proof, with no invented deadline. (SYNTHESIS Still unknown: Supported environment.)

### M004 — approved-physical-input-and-geometry-feasibility

Goal: Prove the native session's input, fullscreen, fixed geometry and measured quality on separately approved physical configurations before broad product development.
Depends on: [M003]
Surfaces: Physical prototype session window, Physical input and profile controls
Status: pending
Archive: null
Integrated: null

Scope: in
- Separately approved physical experiment on actual specified displays and signed build; non-root minimal-mask active session event tap only after shortcut/escape policy approval and target-build permission measurement.
- Focus/current verified GUI generation/explicit capture gating, exclusive Command Space, transport-independent disengage/fullscreen exit, modifier recovery, Secure Input refusal, permission revocation/tap timeout/death, Czech/English layouts and dead keys.
- Persistent AppKit fullscreen window/Space, fixed profile after settled transition before presentation, actual accepted dimensions, overlay stability, coordinate/corner mapping, monitor origins, HiDPI/notch, monitor change/unplug, Mission Control and reconnect Space reuse.
- Measured profile/support record and confirmation of actual physical same-host endpoint/GUI/media safety; guest-only graphics and VM capturesSystemKeys are not substitutes. Any required physical account/helper/service effects need separate concrete approval, never agent host sudo.

Scope: out
- Unapproved physical/account/service effects, Secure Input/TCC bypass, blanket forwarding of all shortcuts, production privilege for the agent and claims for untested displays/modes.
- Broad lifecycle development until this gate passes; HP/hardware decode certification without actual observations; global loginwindow/WindowServer changes.

Success criteria
1. Physical prototype session window demonstrates actual same-host selected-domain/controller coexistence, previously required endpoint/GUI/stream safety, saved accepted profile before desktop display, persistent fullscreen Space and reconnect preserving work on each approved supported configuration.
2. Physical prototype session window remains stable when local menus/controls appear; remote dimensions, scaling and content position do not change. Physical records distinguish panel mode, local points, backing pixels, received framebuffer and transform, with pointer corners, negative origins, notch/non-notch/internal/external configurations and monitor transitions checked as approved. Missing required hardware evidence blocks the applicable claim rather than becoming a pass.
3. Physical input and profile controls routes Command Space exclusively to the verified focused domain with capture enabled and back to the host outside it. Czech/English/dead keys and approved other-shortcut policy behave observably; actual signed-build consent states are documented.
4. Physical input and profile controls disengages immediately on focus/verification/transport/permission/tap loss or Secure Input, clears local keys, and reports remote releases only if delivered to the still-authenticated original generation. The approved local escape and fullscreen exit work even with broken transport; no keystrokes/password fields are recorded.
5. Physical input and profile controls shows honest caps and explicit profile transitions. Measured sharpness/refresh/latency meets the targets approved before acceptance; neither a virtual display nor 4K-as-5K/6K can satisfy SC8. The supported physical matrix and unresolved modes are explicit.

Risks
- Consent/event-tap restrictions, Secure Input, display behavior or same-host hardware performance may invalidate the approach despite guest success; dependent broad development stays blocked.
- Available physical displays may not cover the required matrix. That is future missing evidence requiring resolution, not a presently authorized scope cut.

Open questions
- [Future user approval — physical feasibility/validation milestone, before respective physical tests] Identify actual notch/non-notch/internal/external displays and approve exact focus/input/helper/service effects where applicable. Current virtual display is not evidence; physical approval is distinct from VM approval. (SYNTHESIS Still unknown: Available physical displays and concrete test approvals.)
- [Future user approval — native input prototype milestone, before implementing/enabling system-key capture] Supply collision/capability evidence and obtain explicit routing/escape policy; Command Space priority is settled, other chords are not. Pure configurable policy-model tests need no guessed product choice. (SYNTHESIS Still unknown: Other system shortcuts and escape chord.)
- [RESEARCH / signed native and physical prototype] Before enabling real capture, approve shortcut/escape policy and measure target-build permissions; before UX03–UX06/SC8 acceptance, prove physical geometry, actual received profile, exclusive Command Space, layouts, modifier recovery and escape. No unmeasured permission/geometry/API capability is accepted. (SYNTHESIS Still unknown: Public input APIs/permissions/Secure Input/geometry; D04–D05.)
- [RESEARCH / physical support] Confirm which physical modes meet M003's approved quality/latency targets, including actual media/decode limits and safe notch placement. Any changed targets or additional effects require approval before acceptance; finalize the evidence-backed matrix in M006.

### M005 — native-domain-client-and-resumable-lifecycle

Goal: Deliver a usable one-action imported-domain client and complete native domain management, including GUI-managed headless tasks and services under standard domain identity, with consent-respecting credentials and recoverable, narrowly authorized operations.
Depends on: [M003, M004]
Surfaces: Domain overview and Connect, Import and create dialogs, Onboarding and Doctor, Session and lock controls, Delete and recovery controls, Domain task configurations and controls
Status: pending
Archive: null
Integrated: null

Scope: in
- Integrate proven client, saved full-quality profiles, stable fullscreen/input and specific error/remedy UX with real consent-respecting GUID-bound Keychain access; one-action connection to safely adopted existing domains.
- Typed migration from observed 0.4.11 plus earlier versions supported by authentic older source or independently sanitized evidence; preserve originals/provenance and explicit compatibility rules, never infer older support from current code or hypothetical fixtures.
- Early signed guest SMAppService/XPC prototype proving available SDK signature/effective-user/client checks, per-domain and per-operation authorization, version compatibility and replay refusal before broker rollout; typed known-identity operations, not arbitrary commands/paths/binaries.
- Native create/import/delete/reconcile journals, UUIDs, real locks, every-boundary crash recovery and GUID/operation-bound pending credentials. Preserve working passwords; validate pending promotion with current identity and safe authentication proof. Distinguish absent/locked/denied/error/conflicts and visible cleanup debt.
- Standard account create with random password, unique short name/Unicode display name, private new home, verified configurable idle defaults and honest first-login readiness. Preserve old home ACLs/preferences and unrelated/nested groups; narrowly scoped approved Screen Sharing membership, SSH only if actually required by the proven path.
- Accurate account/connection/operation states; onboarding/doctor checked/missing/unknown capabilities and consent effects; ownership-based transport cleanup. Disconnect, lock, explicit logout and delete remain distinct.
- Exact inactive-identity/device/inode validation and private quarantine preservation before account-record deletion; interruption receipts and credential cleanup; conservative external-removal reconciliation and all relevant historical regressions.
- Domain task configurations and controls: predefined named configurations with command, arguments, working directory and optional non-secret environment; one-shot tasks and long-running services, start/stop/restart/log actions, stopped/starting/running/completed/failed status, uptime and exit result. Multiple independent tasks may run concurrently; repeated/concurrent service start must not create unintended duplicates.
- Task execution under the revalidated standard domain identity and its permissions without domain GUI login, independent of desktop/VNC lifetime, with explicit domain environment and no inherited administrator PATH, credentials/secrets, SSH agent or Docker socket. Account passwords and other secrets remain forbidden in task argv/environment/logs/artifacts under charter vetoes; optional environment is not a credential-delivery exception.
- Task-owned lifecycle and recovery: graceful stop first, any forced termination only of positively owned task processes, never the whole account or unrelated processes. VNC disconnect and explicit domain GUI logout do not stop managed services. Integrate task state/ownership and operation debt with doctor, reconciliation, deletion and helper lifecycle; running tasks cannot be ignored to claim an inactive deletion target, and stopping them never grants permission to delete unknown data.
- Before task-management UI implementation or broader runner rollout, signed prepared-lab proof of GUI-independent start/lifetime, controller/domain/task identity, authorized configuration execution, deduplication, explicit environment and owned-process stop. Preserve D07's typed known-identity broker boundary: user-configured commands execute only as the standard domain account, never through arbitrary root command/path/binary requests. Task backend remains unselected until milestone research/decision; launchd is optional and an own process manager is permissible, not presumed proven.

Scope: out
- Host helper/service installation absent its specific approval, agent host sudo, unknown-data cleanup, live-password reset, destructive reconnect, home ACL normalization, irreversible purge and general root commands.
- Unsupported historical records cannot be silently accepted; obtaining real historical evidence remains required, not dropped. Personal release acceptance is M006; templates M007.
- Root/general-command runner, task-induced privilege escalation, implicit administrator environment/secret/socket forwarding, whole-account kill and an assumed GUI-session-bound lifetime. No new unsolicited network service or host installation follows from a task configuration; concrete service/network effects retain separate approvals. No backend choice or launchd requirement is imposed by this roadmap.

Success criteria
1. Domain overview and Connect lets a prepared safely adopted domain enter its verified own desktop with one action, no credential clipboard/manual username/host choice, saved full-quality profile before presentation and no silent cap downgrade. Account/connection/operation states and actionable specific errors remain separate. UX01–UX05/UX08 hold on the approved physical matrix, not just fixtures.
2. Import and create dialogs preserves originals, GUID/controller identity and existing ACL/preferences through real guest adoption; earlier-version support names authentic pinned source/sanitized evidence and explicit compatibility outcomes. Same-name/new-GUID or recycled UID, unknown/malformed metadata and conflicting pending items refuse adoption rather than guessing. New accounts are standard, use new random passwords and validated names/home; repeated create never resets a live password.
3. Onboarding and Doctor shows only actual missing consent/service steps and their effects, reports checked/missing/unknown plus operation/credential debt, treats added home ACL as informational and verifies actual sharing access separately from SSH. First login is not marked ready from best-effort preferences. Rejected consent is respected, and service/network isolation is tested rather than inferred from stored preferences.
4. Session and lock controls meets UX06–UX07/UX09: approved exclusive focused shortcuts, safe input release/local escape, stable reconnect preserving work, current verified generation, explicit locked state and proven approved unlock/manual path. Disconnect does not logout; logout has explicit loss consequences; established ACLs remain untouched and sharing stays off unless separately enabled for that session.
5. Delete and recovery controls shows the exact inactive target and preserved home location, proves quarantine/device/inode preservation before removing only its account record, resumes interruption and keeps data/credential-cleanup status visible. Active GUI, symlink/swapped inode/cross-filesystem ambiguity, account reappearance, inherited groups and unknown data fail safely; no global session shutdown or purge occurs.
6. Native isolated guest evidence covers pending/account/manifest/home/ready/final/cleanup crash boundaries, double clicks/live and stale locks, Keychain consent/locked/denied/error/conflicts, identity reuse, home ACLs, symlinks, external removal, precise distnoted handling and historical zsh/keepHome/inaccessible-CWD failures. No original password reset or unknown-data loss is accepted.
7. The signed guest helper prototype refuses unauthorized signatures/effective users, other-domain/path/arbitrary-command requests, stale/replayed UUIDs and incompatible protocols before rollout. Registration is never authorization; controller ownership follows authenticated IPC rather than foreground console. Strict internal metadata/lock/quarantine protection coexists with preserved home rights.
8. Domain task configurations and controls saves and displays a named command/arguments/working-directory/optional non-secret environment configuration, runs a one-shot task without domain GUI login, shows its actual standard-domain identity, stopped/starting/running/completed/failed state as applicable, uptime, exit code and redacted log, and exposes specific actionable failures rather than invented success. Start, Stop, Restart and Show log are usable there for the applicable task/service state.
9. Domain task configurations and controls starts a configured dev server before the domain has a GUI login; Domain overview and Connect then opens that domain's verified desktop. Session and lock controls disconnects VNC and reconnects without stopping the server, then explicitly logs out the domain GUI; Domain task configurations and controls still shows the same running service with continuing uptime and native liveness evidence, and safely stops it from Padded afterward. Actual native prepared-lab receipts must demonstrate the full sequence, not a simulation or mere VNC disconnect in place of logout.
10. Domain task configurations and controls runs independent tasks concurrently, deduplicates simultaneous/repeated starts of the same service, and restarts only the selected service. Native negative evidence demonstrates correct GUID/UID/controller/task ownership, rejection of stale/replayed/other-domain or unauthorized configurations, and no administrator/root execution or inherited administrator PATH/secrets/SSH agent/Docker socket. Configuration values, task logs and diagnostics retain charter secret prohibitions.
11. Domain task configurations and controls requests graceful stop first and reports its outcome; any necessary forced termination affects only proven-owned task processes, including owned descendants as established by the proof gate, while unrelated same-account work and other tasks remain running. Unknown ownership or reused process/account identity fails closed with visible recovery debt. Delete and recovery controls refuses to treat a domain with active managed tasks as inactive, and reconciles interrupted task control without broad process cleanup or data loss.

Risks
- Historical evidence may remain unavailable; legacy compatibility cannot be certified or silently removed. Migration planning and acceptance must resolve that gap explicitly.
- SDK client-verification/authorization or crash-durability behavior can defeat broker rollout; halt before installation if the contract cannot be enforced.
- GUI-independent execution/lifetime or trustworthy process ownership may require capabilities not established by existing research. A GUI-bound agent, UID/PID/name snapshot or registered service alone proves neither logout survival nor authorization; failed native proof blocks this capability, not a silent downgrade to disconnect-only persistence or a root runner.

Open questions
- [RESEARCH / migration milestone] Source format is mapped, runtime importer/adoption not proved. Before live migration, validate in guest with consent and identity/ACL/race/crash cases. Before accepting older-version import, obtain authentic older source or independently sanitized non-secret samples and pin explicit compatibility rules. No older-version claim from hypothetical fixtures. (SYNTHESIS Still unknown: Static 0.4.11 formats/migration/earlier versions; D06.)
- [RESEARCH / signed guest helper prototype before broker rollout] Validate supported SDK API/client requirements, operation authorization negatives and update/uninstall behavior; host install/service effects need separate user approval before any actual host mutation. Neither SMAppService registration nor a lab signature proves authorization/TCC trust. Personal update/uninstall acceptance is completed in M006. (SYNTHESIS Still unknown: Broker verification API/authorization/signing continuity; D07/D09.)
- [Future user approval — before any host helper/service mutation] Present exact install, membership, service and networking consequences for the proven configuration; obtain separate approval. Guest authorization or roadmap approval grants no host mutation rights and no host sudo to the agent.
- [RESEARCH / product lock integration] Integrate only M003/M004's proven safe recovery and accepted limits; changed unlock capabilities or manual limits require renewed explicit acceptance before feature acceptance, with release confirmation in M006.
- [RESEARCH / headless-task identity, authorization and lifecycle-before-UI gate] After M002/M003/M004 gates and before task-management UI implementation or broader runner rollout, establish and prove in the authenticated disposable lab how a task starts as the selected standard domain account without domain GUI login, retains owned service identity across VNC disconnect and actual GUI logout, authenticates controller/configuration authority and refuses replay, identity reuse and privilege escalation. Research backend alternatives before selection: launchd is optional, an own process manager is allowed; neither is established by D01/D07 or by a registration receipt. Preserve D07's narrow SMAppService/XPC broker direction and typed authorization boundary; any genuine conflict must return NEEDS-USER rather than silently amending synthesis. No new prerequisite is imposed on immutable M001/active M002.
- [RESEARCH / headless-task environment and owned-process safety gate] Before dependent task UI/rollout, prove explicit domain environment construction without inherited administrator PATH/secrets/SSH agent/Docker socket, concurrency/service deduplication, redacted logs/status/uptime/exit, graceful then strictly owned-process stop despite descendants/PID reuse, and interruption recovery. Establish interaction with existing account locks, reconciliation, inactive-target deletion, credential consent and helper update/uninstall without terminating unrelated domain work. The native dev-server-before-login → verified desktop → VNC disconnect/reconnect → actual GUI logout → persisted service → app stop acceptance sequence is mandatory. Missing consent/capability or failed proof blocks dependent work; VM deferral and separate host/service/network approvals remain binding, with no host substitute.

### M006 — personal-release-security-and-lifecycle-acceptance

Goal: Accept an evidence-backed personal-use release with complete UX01–UX09, headless-task regression, migration/security closure and locally signed helper update/uninstall preserving domains.
Depends on: [M005]
Surfaces: Personal release onboarding and support, Helper update and uninstall controls, Domain task configurations and controls
Status: pending
Archive: null
Integrated: null

Scope: in
- Release-config-specific security review of client/decoder/auth/trust/credential/IPC/journals/quarantine and redacted artifacts; exact native/transitive/codec dependency terms, notices and source provenance for actual personal conveying/network-user facts.
- Necessary approved local app/helper signing and real permission onboarding, distinct from lab identities; upgrade/rollback/version compatibility and uninstall preserving domains/work/homes, with residual state and transport cleanup visible.
- Complete UX01–UX09, native guest regressions, final separately approved physical smoke on supported configurations, measured hardware/OS/profile matrix, documented shared-host limits, lock/unlock policy and migration receipts including evidenced historical support.
- Confirm laboratory guest isolation from host accounts/secrets and configuration-specific continuity; record remaining unsupported modes honestly. Public distribution is not implied.
- Release-configuration regression of M005's Domain task configurations and controls, including the native before-login dev-server/desktop/VNC disconnect/reconnect/GUI logout/persist/app-stop sequence, standard identity and explicit environment, one-shot exit/log/status/uptime, concurrent independent tasks/service deduplication, authorization negatives and owned-process graceful/forced stop. Revalidate task recovery and deletion/update/uninstall interactions under actual personal signing; lab identity alone does not clear release continuity.

Scope: out
- Public app licensing/source publication/distribution/notarization workflow as a personal-release gate; any such proposal needs new approval and compatibility review.
- Unapproved host install/service/physical effects, unproven manual-unlock acceptability, unsupported environment claims, templates, public catalog and purge.

Success criteria
1. Personal release onboarding and support walks the actual signed local configuration through UX01–UX09 and shows concrete required consents, verified/missing/unknown states, specific remedies, measured modes/caps, supported hardware/OS/displays and shared-host security limits. First-session quality, own GUI, geometry, input, reconnect and ACL preservation have native and required physical receipts, not synthetic stand-ins.
2. Personal release onboarding and support includes explicit user acceptance of any remaining manual-unlock limitation before release, with a verified safe path and clear distinction between disconnect/lock/logout/delete. The support matrix includes measured points/backing/received pixels/refresh/latency and does not overclaim HP, hardware decode or untested displays.
3. Helper update and uninstall controls demonstrates authorized compatible upgrade/rollback and uninstall for the approved local signatures, handles interruption and denied consent safely, preserves all domains/homes/work and reports residual service/credential/cleanup state. App uninstall never deletes a domain; lab signing does not substitute for this evidence.
4. The exact release closure has reviewed personal-use dependency/codec/native-artifact obligations and notices, security findings resolved, migration receipts backed by authentic compatibility evidence, and secret-free diagnostics/crash/test artifacts. Neither a top-level license label nor personal-use intent is full clearance.
5. Native guest regression and approved final physical smoke cover charter SC1–SC9 with checked receipts; laboratory isolation proves no host account/secret interference. Required host install/service effects and new physical tests have separate concrete approvals. No public notarization or publishing action is required for this personal-use pass.
6. Domain task configurations and controls on the exact release configuration passes M005's task configuration/actions/status/uptime/exit/log and native dev-server-before-login → desktop → VNC disconnect/reconnect → domain GUI logout → still-running service → app stop walkthrough. Native receipts also cover concurrent independent tasks, duplicate-service refusal, standard-domain identity, explicit environment/no inherited administrator PATH/secrets/SSH agent/Docker socket, unauthorized/replayed/cross-domain requests and scoped graceful/forced stop with unrelated work preserved. Personal release onboarding and support explains that GUI logout preserves managed services while desktop work may end, and that explicit task stop and domain deletion are separate actions.
7. Helper update and uninstall controls retains task ownership/recovery evidence through actual-release interruption and signed upgrade/rollback/uninstall or refuses unsafe operations with visible debt. It reports the service/task disposition and residual state without killing unrelated work or deleting domains/homes; native regression also proves task persistence never bypasses M005's inactive-target deletion gates. Changed task identity, authorization or GUI-independent lifetime behavior blocks release until native proof is renewed.

Risks
- Release signing changes can invalidate Keychain/TCC/helper continuity even after lab success; update/uninstall must be proved for actual local identities.
- Exact codec/artifact usage, residual vulnerabilities or unsupported display/lock behavior may block release; documentation cannot waive a charter success criterion.
- Release signing/helper changes can break task authorization, process ownership or logout-independent lifetime despite M005 lab success; release regression cannot be replaced by recorded synthetic outcomes or disconnect-only persistence.

Open questions
- [RESEARCH / personal release dependency gate] D09 requires exact usage/closure review before adoption and release. Future user approval, only if public distribution is proposed: choose app license/source/distribution model before conveying/publishing and redo compatibility review. No current public-license values blocker. (SYNTHESIS Still unknown: Personal dependency terms/future public licensing.)
- [RESEARCH / personal signing and update continuity] Revalidate supported client-verification APIs, operation authorization, permission/Keychain continuity, upgrade/rollback and uninstall under the approved personal identity; obtain separate user approval before any actual host helper/service mutation. Registration or lab signatures do not prove authorization/TCC trust. (SYNTHESIS Still unknown: Broker verification/signing/update continuity.)
- [Future user approval — explicitly before personal release] Present the proved safe lock/unlock capabilities and obtain acceptance of any remaining manual-unlock limitation; do not preselect it as acceptable. Confirm M003's ruling still matches the released configuration. (SYNTHESIS Still unknown: Safe unlock path and acceptable manual-unlock limits.)
- [RESEARCH / personal-release support matrix] Pin tested hardware/OS/toolchain/displays and measured profiles before declaring support; observed Xcode location/M5/32 GB/virtual display alone proves none of these. Any new physical test requires the same display-specific focus/input/helper/service approval as M004, distinct from VM approval; changed quality criteria need approval before acceptance. (SYNTHESIS Still unknown: Supported environment; Physical displays; Quantitative targets.)
- [RESEARCH / personal-release headless-task continuity] Revalidate M005's chosen backend and native identity/authorization/environment/owned-process/lifetime proof against exact personal app/helper signatures, supported OS and update/rollback/uninstall configuration, including before-login start and actual GUI logout persistence. Establish concrete residual service/task handling and visible recovery debt without assuming account-wide termination or domain deletion is acceptable. Changed host service/network effects require separate approval before mutation; no launchd choice, blanket install consent or new public-release gate is implied.

### M007 — separately-approved-private-templates

Goal: After explicit later-stage entry approval, deliver consistent private drafts, reviewed allowlist export and pinned-template creation with new domain identities.
Depends on: [M006]
Surfaces: Private draft controls, Template export review, Create from pinned template
Status: pending
Archive: null
Integrated: null

Scope: in
- Separately approved template intent and acceptance at entry, not implicit authorization from roadmap reservation. Consistent logged-out or otherwise proven-consistent untouched source, private working draft that can be opened and curated.
- Explicit allowlist manifest with stable identity/content/schema versions, compatibility/tool/settings declarations, exact-data local secret review before first commit, redacted findings and unresolved/unreviewed content blocking export.
- Pinned digest/version creation recording origin with new UID/GUID/random password and domain-owned credential placeholders; later template updates never mutate already-created domains. Untrusted recipes remain untrusted; global dependencies require separately declared approval.

Scope: out
- First-release gate, automatic implementation before entry approval, whole-home blacklist export, source credential reuse, automatic root recipes, public catalog/publication and irreversible purge.

Success criteria
1. Private draft controls proves source consistency and no source mutation, opens an independent private draft for curation, and clearly distinguishes a private copy from a reviewed export.
2. Template export review shows the exact allowlisted content and manifest, excludes Keychains/private keys/cloud/browser sessions/history/logs/unreviewed binaries, scans before first commit and blocks unresolved or unreviewed findings. Placeholders name secrets without values; diagnostics stay redacted and never promise that a scan guarantees no private information.
3. Create from pinned template displays and records the immutable selected digest/version/origin, creates a distinct domain with new UID/GUID/password, and obtains secrets from the new domain's own credential source. Source credentials are not reused; subsequent template changes do not change existing domains. Community code never executes automatically as root and global dependencies require separate approval.

Risks
- Source consistency and secrets in ordinary documents/settings cannot be guaranteed by a scanner; review must cover exact exported data, with leakage requiring revocation/rotation rather than cosmetic deletion.
- Export/manifests may expose unreviewed global dependencies; a private draft must never be mistaken for a safe public catalog artifact.

Open questions
- [Future user approval — only at entry to later template stage] Derive its own intent and source-consistency/export/secret/new-identity acceptance before work. Public catalog/purge remains out; no implicit approval by reserving the boundary. (SYNTHESIS Still unknown: Separately approved templates and any future catalog; charter conditional SC10.)
- [RESEARCH — after stage entry approval] Establish exact consistent-source/draft mechanics, manifest compatibility, allowlist review and pinned-create evidence under that approved intent, preserving D09. No public publication or licensing change is authorized; a future public proposal must obtain the separate M006-carried license/source/distribution ruling before conveying/publishing.
