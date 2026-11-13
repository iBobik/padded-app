# Program reconciliation — exact amendment proposal

Status: APPROVED AND APPLIED — 2026-11-13. Owner ruling verbatim: “Schválit sladění (recommended)”, approving all nine replacements and the exceptional review/checkpoint path. Root: `/Users/padded/padded-app`. Bound branch: `gsd-path/M002`. Proposal/pre-approval descriptions below retain historical review context; the approval receipt at EOF controls current status. Separate replacement-plan approval/checkpoint is still outstanding.

## Authority, baseline and scope

C01 permission to prepare is answered by “Povolit sladění (recommended)” ([milestone synthesis, User rulings](../research/SYNTHESIS.md#user-rulings)); approval of this unseen amendment is still outstanding. Approved [CHARTER order correction](../CHARTER.md#korekce-pořadí--produktové-ui-a-existující-vnc-před-vm) and [INTENT C5/C6](../intent/INTENT.md#corrections) settle the narrow UI → securely gated existing-server VNC → VM order, not engine acceptance, live permission or VM preparation.

Whole-file before hashes, computed read-only with `shasum -a 256 .project/SYNTHESIS.md .project/ROADMAP.md`:

| Canonical file | SHA256 before amendment |
| --- | --- |
| `/Users/padded/padded-app/.project/SYNTHESIS.md` | `647c4c1e0f8a7a6cdac13e8f1acd3483f50f46110ef6cbc2462f4cd5bf43d35c` |
| `/Users/padded/padded-app/.project/ROADMAP.md` | `9b0bd9e1223278acafad2dbecf6bec6814f44c6459c25f8178a326c37ca3d5fd` |

Exactly **9 bounded replacements** follow: S1–S4 in program SYNTHESIS, R1–R5 in ROADMAP. OLD/NEW fences are literal UTF-8 text, without the fences themselves; each OLD must match exactly once in the named canonical file. Preserve all bytes outside these replacements, including existing blank-line separators. A changed before hash or nonunique match blocks application and requires renewed review, not contextual guessing. No excluded original was hashed or used as an amendment target.

Evidence: [domain D24](../research/evidence-domain.md#finding-d24--older-prepared-lab-sequencing-conflicts-are-localized-and-require-owner-reconciliation), [stack S18](../research/evidence-stack.md#finding-s18--approved-client-first-correction-conflicts-with-older-scope-not-with-retained-security-gates), [pitfalls P21](../research/evidence-pitfalls.md#finding-p21--older-program-sequencing-must-not-silently-overrule-or-absorb-the-approved-client-exception) locate the conflicts; [milestone synthesis M2-D06–M2-D10](../research/SYNTHESIS.md#decisions) supplies additive composition, profile-first offline direction, protected credentials, ordinary launch/input and layered privacy evidence. M2-D01–M2-D05 retain the laboratory design. These are existing evidence/design commitments, not new research or executed proof.

## Exact program SYNTHESIS replacements

### S1 — D02 Decision paragraph: narrow the Apple strategy's priority

OLD:
```text
- **Decision**: Choose Apple-compatible client interoperability as the first bounded transport strategy, prioritizing alternate-account session selection over HP. Use the pinned Chapoly iShareScreen fork `91c0409f7a2dc12d1671e7018fa11cb5296a35f4` as a protocol-knowledge/source-reuse candidate; compare original `9ab40d3a3151524f954cff9d6239d891197c1705` and experimental C fork `21307a4013bdcca569a9112b138d7d94ac3426a1` during a static engine audit. Build a minimal native SessionClient adapter/protocol slice only from reviewed code or documented behavior; do not embed the Python viewer/browser proxy/clipboard stack as the app. Preserve covered-source provenance and obligations for any translation. Prefer a Standard/full-quality slice if it can meet the same safety and outcome gates; HP adds a separately verified UDP/media path, not an assumption.
```

NEW:
```text
- **Decision**: Choose Apple-compatible client interoperability as the first bounded Apple alternate-account transport strategy for M003, after M002's required native laboratory acceptance, prioritizing alternate-account session selection over HP. This does not select an engine for M002's separate existing-server VNC branch. Use the pinned Chapoly iShareScreen fork `91c0409f7a2dc12d1671e7018fa11cb5296a35f4` as a protocol-knowledge/source-reuse candidate; compare original `9ab40d3a3151524f954cff9d6239d891197c1705` and experimental C fork `21307a4013bdcca569a9112b138d7d94ac3426a1` during a static engine audit. Build a minimal native SessionClient adapter/protocol slice only from reviewed code or documented behavior; do not embed the Python viewer/browser proxy/clipboard stack as the app. Preserve covered-source provenance and obligations for any translation. Prefer a Standard/full-quality slice if it can meet the same safety and outcome gates; HP adds a separately verified UDP/media path, not an assumption.
```

### S2 — D02 Exit gate: explicit bounded exception, unchanged credential gate

OLD:
```text
  **Exit gate**: only a remediated, reviewed exact closure proceeds to the prepared lab's endpoint/auth/session/image/input/reconnect proof (D03–D05). Production dependency acceptance requires those receipts, native bridge feasibility, licensing and approved quality targets. If the Apple interoperability slice cannot satisfy them, stop its expansion and re-enter a bounded prototype decision for per-domain capture/transport with an explicit login/lock design; do not begin lifecycle rewrite, quietly adopt a different unsafe engine or call diagnostic automation complete. This is the selected prototype strategy now, not an unresolved shopping list.
```

NEW:
```text
  **Exit gate**: for the Apple alternate-account strategy, only a remediated, reviewed exact closure proceeds to M003's prepared-lab endpoint/auth/GUID/GUI/display/stream/image/input/reconnect proof (D03–D05), after native M002 acceptance; M004 physical acceptance remains separate. Production dependency acceptance requires those receipts, native bridge feasibility, licensing and approved quality targets. If the Apple interoperability slice cannot satisfy them, stop its expansion and re-enter a bounded prototype decision for per-domain capture/transport with an explicit login/lock design; do not begin lifecycle rewrite, quietly adopt a different unsafe engine or call diagnostic automation complete. This remains the selected Apple prototype strategy, not an unresolved shopping list.

  **M002 existing-server exception**: approved CHARTER § Korekce pořadí and INTENT C5/C6 add independent non-root product UI, then a narrowly gated client for a specifically approved already-existing VNC server, before unstarted VM work. The candidate gate above remains unchanged and applies to the exact selected generic closure too: reviewed source/artifacts/dependencies/licenses, auth/crypto and decoder remediation, removal of forbidden fallback/key-export paths, and actual isolated nonsecret negatives precede any account credentials, including synthetic passwords. No generic engine is accepted here. Milestone M2-D06–M2-D10 govern additive product composition, offline profile-first prototyping, credential authority and private evidence; U5 separately requires exact existing server/profile, owner/test authority, independently established peer/destination trust, permitted auth/input effects and nonsensitive content before discovery/DNS/contact. Unknown or unsafe profile blocks dependent live work, not independent UI/in-memory parser work. Verified generic endpoint/peer trust is not macOS account GUID/GUI/display/stream identity; explicitly authorized existing-desktop display is not automatic console fallback and cannot satisfy M003/M004 or laboratory SC1–SC4. No server, account, service, ACL, helper or VM changes follow. Evidence: research/evidence-domain.md D24; research/evidence-stack.md S18; research/evidence-pitfalls.md P21; research/SYNTHESIS.md M2-D06–M2-D10 and U5.
```

### S3 — For the planner / Walking skeleton

OLD:
```text
- **Walking skeleton**: First, a clearly labelled synthetic app walkthrough: fixture overview → select fixture GUID → connect through fake endpoint/auth/session outcomes → verified synthetic framebuffer in the app viewport → focused input decisions → disconnect/reconnect with fresh generation and retained fake work. Unknown identity shows a specific blocked state, not a real desktop. Stored profile and local overlays exercise geometry without changing fake remote resolution. This proves native product wiring/model behavior only, never SC1/SC3 or real permissions. Next, after candidate remediation and prepared lab gates, replace only the adapter with a real standard-account session inside a disposable guest while its controller remains logged in; prove endpoint/auth/GUI witness, actual frames, reconnect/lock and no fallback/secrets. Then perform separately approved physical input/Space/geometry/latency checks. Broad broker/lifecycle rewrite is blocked until the required real feasibility evidence passes; a green fake or guest-only graphics test cannot release that blocker for physical claims.
```

NEW:
```text
- **Walking skeleton**: Preserve M001's clearly labelled synthetic walkthrough and its bounded receipts; do not recreate it or reinterpret fake endpoint/auth/GUI results as native proof. Under approved CHARTER § Korekce pořadí and INTENT C5/C6, M002 next adds a separate non-root product app/source-and-link closure, preserving PaddedSynthetic and Laboratory Safe. One shared overview/connection editor and AppKit session frontend uses explicitly injected demo and real adapters, not a second test renderer or external viewer. Normal standard-user launch from a documented stable local path → visibly demo-labelled overview → create/edit/select an explicit nonsecret target → shared pending/cancel/error/session/back states → local fullscreen/focus/fresh-generation reconnect walkthrough. Target identity is not an account GUID; unavailable create/import/helper/tasks/sharing remain honest. UI and actual bounded in-memory parser/async-authority negatives need no VM or approved live target. M2-D06–M2-D10 settle this additive design and profile-first offline direction, not a live engine. After supplied compatible profile, exact source/artifact/dependency/license/auth/crypto/decoder remediation and isolated nonsecret closure checks, and separate U5 approval before discovery/DNS/contact, the same frontend may display controlled actual frames, deliver permitted harmless focused input and disconnect/reconnect to the approved existing server. Real mode denies automatic sensitive capture before writing. Unknown profile or missing live approval blocks only dependent live work. This proves UI and that specific generic connection, not a verified macOS account domain or physical quality. Only later approved VM preparation and native M002 SC1–SC4 permit M003's Apple alternate-account adapter/session experiment inside a disposable guest while its controller stays logged in, with independent endpoint/auth/GUID/GUI/display/actual-stream proof, lock/reconnect and no fallback/secrets. Then M004 supplies separately approved physical input/Space/geometry/latency proof. All six M002 criteria remain required to ship; no quality/quantity threshold is invented. Broad broker/lifecycle rewrite remains blocked until M003 and M004 feasibility pass. Sources: CHARTER § Korekce pořadí; INTENT C5/C6/SC5–SC6; research/SYNTHESIS.md M2-D01–M2-D10/U1–U5; domain D24, stack S18, pitfalls P21.
```

### S4 — For the planner / Program coverage/dependency boundaries

OLD:
```text
- **Program coverage/dependency boundaries**: Roadmap must cover safe foundation → audited real session feasibility and lab/physical proof → real imported-domain one-action client → native broker/lifecycle/migration/doctor/onboarding/recovery → full UX01–UX09 including lock/reconnect/display/input → personal security/signing/update/uninstall acceptance; reserve separately approved templates after first release. Lab enablement may precede dependent native work but stays dormant during current VM deferral. Physical proof is a distinct dependency, not implied by lab completion. No milestone promises old-version migration until sample/source evidence is available; resolving that evidence gap belongs to migration, not dropping the charter requirement. This is sequencing guidance, not replacement milestone INTENTs or a pre-approved roadmap. Sources: .project/CHARTER.md § Full scope: in, § Program success criteria; research/evidence-capability-map.md § Finding: The available product implementation is a shell prototype, not the proposed native application.
```

NEW:
```text
- **Program coverage/dependency boundaries**: Preserve shipped M001; M002 adds independent standard-user product UI → separately approved and closure-gated existing-server VNC → later approved native lab enablement. Its native SC1–SC4 remain mandatory alongside additive SC5–SC6. M003 then proves Apple alternate-account same-host endpoint/auth/GUID/GUI/display/stream safety; M004 separately proves physical feasibility; both still precede M005's real imported-domain one-action client, broker/lifecycle/migration/doctor/onboarding/recovery and full daily UX01–UX09, including its already allocated headless tasks. M006 retains personal security/signing/update/uninstall and headless regression; M007 remains separately approved templates after first release. Lab work stays dormant during current VM deferral; generic VNC is neither lab completion nor domain/physical acceptance. No milestone promises old-version migration until sample/source evidence is available; resolving that gap belongs to migration, not dropping the charter requirement. A001 working-file copy/sharing remains unallocated future scope, with M005 only a candidate at a later legal allocation, not part of this amendment. This is sequencing guidance, not replacement milestone INTENTs or a pre-approved roadmap. Sources: CHARTER § Full scope: in, § Program success criteria, § Doplnění A001, § Korekce pořadí; INTENT C5/C6; research/SYNTHESIS.md M2-D06–M2-D10/U5; domain D24, stack S18, pitfalls P21.
```

## Exact ROADMAP replacements

### R1 — Coverage and sequencing / opening paragraph

OLD:
```text
Seven milestones isolate the environment, native transport, and physical proof gates that cannot be replaced by synthetic success. The usable imported-domain client, full lifecycle and remaining daily UX share one product milestone rather than separate infrastructure-only increments. Personal-release acceptance follows; templates remain a conditional later stage.
```

NEW:
```text
Seven milestones isolate the environment, native transport, and physical proof gates that cannot be replaced by synthetic success. Approved CHARTER § Korekce pořadí and INTENT C5/C6 narrowly add to active M002 independent non-root product UI, then a separately approved and securely gated existing-server VNC client before unstarted VM work; native laboratory SC1–SC4 remain mandatory. This is not M003's selected-account GUID/GUI/display/stream proof or M004 physical acceptance. The usable imported-domain client, full lifecycle and remaining daily UX still share M005; personal-release acceptance follows and templates remain conditional. Reconciliation evidence: current research/evidence-domain.md D24, evidence-stack.md S18, evidence-pitfalls.md P21 and research/SYNTHESIS.md M2-D06–M2-D10/U5. A001 working-file copy/sharing remains unallocated future scope, not assigned or implemented by this amendment.
```

### R2 — Charter coverage / own client row

OLD:
```text
| Full scope in: own client and UX01–UX09; SC2–SC5, SC8 | M001 synthetic walkthrough only; M003–M004 real feasibility; M005 complete daily product; M006 release regression |
```

NEW:
```text
| Full scope in: own client and UX01–UX09; SC2–SC5, SC8 | M001 synthetic walkthrough only; M002 additive product UI and gated existing-server VNC, not domain proof; M003–M004 account-domain and physical feasibility; M005 complete daily product; M006 release regression |
```

### R3 — Synthesis coverage / D02 row

OLD:
```text
| D02 pinned interoperability candidate and security gates | M001 bounded static audit and executed isolated non-secret malformed-protocol/decoder/auth/refusal harness with exact-code receipts; M003 complete remediated candidate-closure checks before credentials and native acceptance; M006 exact release closure |
```

NEW:
```text
| D02 pinned interoperability candidate and security gates | M001 bounded static audit and executed isolated non-secret malformed-protocol/decoder/auth/refusal harness with exact-code receipts; M002 separate existing-server profile/engine and exact remediated closure checks before credentials, plus U5 before contact; M003 retains Apple alternate-account strategy and complete candidate-closure checks before credentials/native acceptance after native M002; M006 exact release closure |
```

### R4 — Entire bounded M002 entry (heading through final question)

OLD:
```text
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
```

NEW:
```text
### M002 — deferred-safe-laboratory

Goal: Deliver evaluable non-root product UI and a narrowly approved existing-server VNC client before unstarted VM work, then the approved disposable macOS laboratory for isolated native experiments without host privilege or personal secrets. Client progress does not complete the mandatory native laboratory criteria.
Depends on: [M001]
Surfaces: Laboratory runner console, Product overview and connection editor, Product VNC session window
Status: active
Archive: null
Integrated: null

Scope: in
- Additive product app/source-and-link closure, preserving PaddedSynthetic and Laboratory Safe: one shared native overview/connection editor and AppKit session frontend with explicitly injected demo/real adapters, independent async target/profile/peer/credential/generation authority and ordinary standard-user launch from a documented stable local path. Demo data and unavailable create/import/helper/tasks/sharing are explicit; no external viewer launcher or second test renderer. Independent UI and in-memory exact-parser negatives do not wait for VM or a live target. (INTENT SC5; milestone M2-D06–M2-D10.)
- After exact selected-code/artifact/dependency/license/auth/crypto/decoder remediation and isolated nonsecret negative evidence, and separate U5 approval before discovery/DNS/contact, bounded actual VNC frames, permitted ordinary focused-window input, fullscreen, disconnect and fresh verified reconnect to a specifically approved already-existing server. Reuse the same product frontend; label endpoint/peer trust separately from macOS account-domain identity. M2-D07's original bounded RFB/Raw offline direction is conditional, not an accepted engine or a promise of compatibility with an unknown profile. No account credentials, including synthetic passwords, before closure approval; no personal Keychain or persisted passwords. Real-mode automatic sensitive capture is denied before writing; live evidence uses separately approved nonsensitive content. (INTENT SC6/E14–E16/N6; milestone M2-D07–M2-D10/U5.)
- After the deferred preparation approval only, app-based Apple Virtualization runner under padded; applicable terms, actual toolchain readiness and measured resource fit. Domains remain accounts inside the guest, not a production VM redesign.
- Disconnected-first guest with synthetic accounts; authenticated runner/run/guest/control-channel and allowlisted GUID binding; restricted code/artifact transfer without personal mounts. If connectivity is necessary, constrained explicitly approved package/Git/API egress with audited app-managed restrictions and observed host/LAN/inbound IPv4/IPv6 denial; no NAT/host-only-as-isolation claim.
- Pinned consistent shutdown golden base and complete writable/auxiliary/identity/configuration recovery; per-clone separation, redacted result retention and stable lab signing/Bundle IDs distinct from personal release identities. First consent is explicit, not copied TCC state.

Scope: out
- Preparation or allocation while the current deferral stands; host sudo/root daemon, personal home/Keychain/SSH agent/cloud/keys, clipboard/folder/USB passthrough and unrestricted networking.
- M003's selected-account same-host alternate-login/GUID/GUI/display/stream proof, M004 physical display/system-key acceptance, M005 migration/broker/lifecycle/headless tasks and M006 release acceptance remain outside M002. Existing-server VNC and successful lab boot prove none of them. A001 copy/sharing backend remains future unallocated scope.
- No server discovery/scanning or first contact without U5, server/account/service/ACL changes, new listener/helper installation, global input capture, consent workaround, unknown/changed peer acceptance, security downgrade, automatic console/anonymous/other-target fallback or credential leakage. Explicitly approved existing-desktop display is not automatic console fallback. Missing target/profile or unsafe transport blocks only dependent live work, not independent UI.

Success criteria
1. Laboratory runner console shows actual signed non-admin launch/configuration/boot, guest/run identity, synthetic target allowlist, approved configuration and measured peak disk/RAM/headroom; it refuses native privileged execution for a wrong guest/run, stale endpoint, unknown GUID or unverified enrollment.
2. Laboratory runner console exposes an approved code/artifact channel and demonstrates no personal passthrough or secrets. Network-free operation is explicit; any enabled restricted connectivity has native denial evidence for host/LAN/inbound IPv4/IPv6, not just a NAT label. SSH, if used, rejects independently unenrolled/mismatched keys.
3. Laboratory runner console can restore the complete pinned shutdown baseline and demonstrate independent concurrent clone identities/state, recover retained redacted results after interruption, and report failed restore without silently destroying evidence. Disk overlay or memory save alone is not accepted.
4. Applicable macOS/Xcode/runner terms and actual signing/consent continuity are recorded before provisioning/suites; lab signatures do not confer blanket helper/TCC authority. No suite can affect host accounts or personal secrets.
5. Product overview and connection editor is an actual native app usable without admin rights, VM or host helper, with documented build/ordinary launch from a stable local path. The user can traverse overview, explicit target creation/edit/selection, connecting, error and return from session in the same frontend used by the real adapter. Empty/invalid targets show specific errors without connection; equal labels do not merge target identities and repeated Connect does not create unwanted duplicate sessions. Demo and unavailable system actions are honest and usable for UX feedback, not a laboratory test-button console. The declared product source/build/link graph and UI walkthrough demonstrate no administrator helper, account/service/ACL changes, VM construction or unsolicited connections; this is not a whole-OS claim. (Approved INTENT SC5/E11–E13/N5.)
6. Product VNC session window, only after exact transport closure and separate specific existing-server approval, shows actual received frames, permitted ordinary focused input, fullscreen, disconnect and new connection without automatic target logout/restart. Actual state, target, supported profile and limits are visible; no invented connection/quality claim. Unknown/changed peer, rejected authentication, invalid/unsupported messages, cancel during connecting and connection loss visibly fail closed; stale generations cannot send input to another session and no console/anonymous/other-server fallback occurs. Credentials reach only the preverified approved target over the reviewed path; declared client source/artifact boundaries and controlled negatives with non-account-secret sentinels demonstrate no leakage into argv/environment/clipboard/logs/diagnostics/test artifacts. Automatic evidence retains no personal content; live checks use separately approved nonsensitive content. The flow runs as a standard user without VM or server/host-account/service/ACL changes, explicitly labelled existing VNC server, not verified Padded account domain. It does not satisfy M003 GUID/GUI/display/stream or M004 physical acceptance. (Approved INTENT SC6/E14–E16/N6.)

SC5–SC6 are additive; all six criteria are mandatory to ship M002. Laboratory SC1–SC4 still require actual native evidence after later preparation approval; UI, parser/model receipts and generic VNC never substitute for them. No new quality/quantity threshold or supported-server matrix is promised.

Risks
- Observed M5/32 GB and roughly 30 GiB free do not prove workload fit; unsuitable capacity or unproven enrollment/artifact isolation blocks dependent experiments.
- Virtualization licensing, first boot and signed permission continuity remain unverified until this milestone; network labels and guest markers are not security boundaries.
- Unknown existing server/profile may not fit the bounded offline direction or any safely reviewable engine. Peer/destination trust, actual parser/crypto/bridge closure, asynchronous cancellation/input ownership and privacy confinement need exact-code evidence; no library label, synthetic gate or screenshot can clear them. Independent UI remains possible if live work is blocked. (M2-D06–M2-D10.)

Open questions
- [Future user approval — lab enablement milestone, before VM-dependent work] User later confirms preparation, location, capacity and approved lab configuration; keep privileged work blocked until then. Do not ask again now or substitute host tests. (SYNTHESIS Still unknown: Deferred VM location/resources/configuration; charter correction “Zatím pracujme bez toho, zařídím později”.)
- [RESEARCH / lab enablement before privileged suites] Actual runner launch/configuration/boot, authenticated enrollment and artifact channel, host/LAN denial, complete restore and signing continuity need native proof. Read applicable macOS 27/Xcode/runner terms before provisioning; measure image minimums plus peak workload disk/RAM/headroom, not an invented GB allocation. (SYNTHESIS Still unknown: Runner as padded; D08.)
- [RESEARCH / environment readiness] Confirm selected toolchain onboarding/build capability and host/guest versions; the Xcode path alone is not a successful build receipt. No installation permission follows from this roadmap.
- [Future user approval — U5, before any existing-server discovery/DNS/contact, credentials or input] Supply/approve exact already-existing address/port/software/version/profile, owner/test authority, independently established nonpersonal peer trust/provenance and downstream-service binding for any outer channel, credential method without secret values in chat/config, permitted view/input/share/reconnect effects and nonsensitive content/evidence policy. None is selected or approved yet; respect network privacy denial. Missing U5 does not block independent UI/in-memory parser work. (INTENT Constraints/Open questions; milestone SYNTHESIS U5.)
- [RESEARCH / client profile and exact closure] M2-D07 settles an offline bounded RFB/Raw prototype direction and conditional selection gate, not a live engine. Match the eventual supplied existing profile without server changes; prove exact source/artifact/transitive/license/auth/crypto/decoder remediation and actual isolated nonsecret negatives before credentials, including synthetic passwords. If no safe route fits, block dependent adapter work and revisit with evidence, never weaken gates or force VM preparation. (M2-D07–M2-D08; program D02.)
- [RESEARCH / product delivery and private evidence] Deliver and prove additive shared frontend, stable ordinary standard-user app launch, actual async/cancel/focus/fullscreen/current-generation contracts, capture-denied real mode and controlled received-frame/input/reconnect evidence. UI proof is not remote-delivery, domain or physical proof. Preserve frozen M001/Laboratory Safe meanings and landed work; verify uncovered contracts only. (M2-D06/M2-D09/M2-D10; INTENT SC5–SC6.)
```

### R5 — M003 first Scope: in bullet: retain Apple boundary

OLD:
```text
- Minimal reviewed native interoperability adapter using D02's selected strategy, not the Python viewer/proxy/clipboard stack. Exact source/artifact/transitive/codec closure, provenance and personal-use terms before candidate use.
```

NEW:
```text
- Minimal reviewed native Apple alternate-account interoperability adapter using D02's selected strategy, after M002's mandatory native laboratory acceptance, not the Python viewer/proxy/clipboard stack. M002's generic existing-server branch is not this strategy's acceptance or selected-account GUID/GUI/display/stream proof. Exact source/artifact/transitive/codec closure, provenance and personal-use terms before candidate use.
```

## Affected contract / criterion trace

| Blocks | Governing contract | Change and retained limit |
| --- | --- | --- |
| S1–S2, R3, R5 | Program D02; charter correction; M2-D07–M2-D08 | Apple alternate-account strategy remains M003 after native M002; generic branch has its own unaccepted profile/engine. Original D02 candidate gate is byte-unchanged; exact closure/remediation/isolated negatives still precede any credentials. |
| S3–S4, R1–R2 | Charter order; INTENT C5/C6; M2-D06–M2-D10 | Only scoped client-before-VM order changes. One additive app/shared frontend, separate proof targets, independent UI, current-generation authority and pre-write privacy boundary. No native/physical acceptance inferred. |
| R4 goal/surfaces/in/out/SC5 | INTENT SC5/E11–E13/N5; M2-D06/M2-D09 | Product overview/editor and ordinary stable-path non-admin app, not technical console or launcher. No target/VM prerequisite for independent UI; declared absence-check scope retained. |
| R4 SC6/risks/questions | INTENT SC6/E14–E16/N6; M2-D07–M2-D10/U5 | Actual controlled existing-server frames/input/fullscreen/reconnect require closure and separate target/effect approval. Generic peer/destination identity is not macOS account/GUI identity. Unknown server remains deferred U5. |
| R4 existing lab paragraphs/SC1–SC4 | INTENT SC1–SC4/E1–E10/N1–N4; M2-D01–M2-D05 | Original roadmap SC1–SC4 and lab scope-in paragraphs reproduced byte-for-byte; detailed approved INTENT remains authoritative. All six SCs required to ship. |

## Unchanged assertions and review limits

- Preparation check actually performed: read-only in-memory extraction/application found exactly nine unique OLD matches, reproduced both before hashes, and confirmed unchanged M001, M004–EOF, M002 immutable fields/SC1–SC4 and original D02 candidate gate in the derived candidate. No candidate file was written and no canonical replacement applied. This bounded comparison is not the parent's full semantic review or any runtime gate.
- No canonical file has been amended by preparing this proposal. This proposal is the only authored path. No fresh research/source probe, build/test/Verify, install, network/credential/server/VM effect, delegation, stage or commit was performed.
- M001's entire shipped entry (heading through pre-M002 text) remains byte-identical. No archive changes. M004 through EOF, including M005 headless scope and M006 regression, remains byte-identical. M002 id/slug, active status, dependencies, archive and integrated fields are unchanged; M003 identity/status/dependencies/SCs/risks/questions are unchanged. A001 remains unallocated, not moved into M005 by implication.
- Preserve landed T001–T004 files, contracts, bases and recorded Verify evidence, current recovery base `360f8096c0cdc49d16f8f2e1fa9cebfa6753ecef`, bound branch and milestone identity. This document does not alter PLAN/tasks/reviews or decide review reuse. Historical Verify proves only its original task/base; normal runtime recovery owns which waves need new contract review. Do not rerun historical task commands to review this amendment.
- No source pins or original program D02 candidate-gate bytes change. No engine accepted, transport downgrade, personal Keychain/agent/key access, password persistence/leak, automatic fallback, capture of personal content, server mutation, helper installation, account/ACL/service effect or global system-key permission is granted. M003 GUID/GUI/display/actual-stream binding and M004 physical/exclusive-input gates remain mandatory; broad M005 work stays behind them. No new numeric targets, all-server/all-layout support or quality promises.

## Exceptional review and checkpoint path — explicit approval required

1. **Known unsupported ordinary route:** the selected pinned runtime's ordinary `check_handoffs.py roadmap` and `pipeline_state.py approve --kind roadmap-reslice` reject the current milestone decide/recovery position (parent-reported source inspection; not executed by this child). Installed roadmap preconditions likewise prohibit mid-milestone re-slice and distinguish milestone decide from program decide. Do not claim ordinary roadmap gate success or a standalone roadmap-reslice receipt. Do not forge a roadmap phase, abandon M002 implicitly, edit/monkeypatch runtime, suppress checks or manufacture an approval record.
2. **Proposal review only:** parent compares the two canonical whole-file hashes above; confirms all nine OLD blocks match uniquely; derives the candidate in memory and checks that its only differences are these NEW blocks. Read-only semantic review traces charter/intent/M2-D01–M2-D10, dependency order, each named surface and SC, native completion and future effect gates. Compare M001 and M004–M007 byte-for-byte, M002 immutable fields and SC1–SC4, M003 untouched acceptance, and landed-task preservation. These comparisons are amendment review, not product Verify, normal roadmap lint success or security acceptance. Any mismatch returns the proposal for review before canonical edits.
3. **Two explicit user approvals, not conflated:** first the parent presents this exact artifact and obtains approval of its nine replacements **and this exceptional review/checkpoint path**. Preparation ruling C01 and prior C6 do not supply that approval. After approval, parent rechecks before hashes, applies only the reviewed canonical replacements and records the exact approval/ruling through the selected runtime's normal expected-state transition, without phase forgery. No command/receipt for that transition is invented here; parent resolves actual syntax/current expected state. Parent then reconciles C01 in the milestone artifact through its normal owner handling and runs the normal current-milestone decide gate/transition.
4. **Then replacement planning:** active parent continues automatically only after separately approved amendment/reconciliation, through the revised complete SC1–SC6 plan, normal plan lint, dependency/surface/intent/edge/prohibition coverage, applicable advisory review and a new explicit plan approval. Preserve landed tasks; independent new UI/offline work is not held for U5/VM, while dependent live/native dispatch remains gated. Plan approval does not retroactively approve unread program edits.
5. **Deferred canonical checkpoint, not deferred review:** proposed persistence is the normal recovery `pipeline_state.py approve --kind plan --expected-head <full-current-HEAD>` checkpoint, encompassing the separately approved amendment, its ruling and the newly approved plan. Do not use recovery `--patch` or `--defer-checkpoint`, create a standalone roadmap-reslice receipt, manually stage/commit around the helper, or label the exceptional review an ordinary roadmap pass. `build-recovery.md` documents the normal plan recovery checkpoint and changed-contract review rules, but does **not** itself prove that this selected runtime admits the exceptional program-file delta/ruling into that checkpoint. **UNVERIFIED ROUTE CONCERN:** parent must verify the actual pinned runtime's plan-approval/checkpoint path, allowed canonical changes and expected-state ruling handling before application. If unsupported, keep C01/recovery blocked and report the precise unsupported path; no invented command, successful receipt or silent workaround. Final recovery approval must return its real typed result before build resumes.

This proposal requests no direct user answer from the child; the parent owns the Czech spoken summary and approval question. Current result is preparation only, with amendment approval and checkpoint-path support still outstanding.

## Parent review — 2026-11-13

- **Read-only comparison: PASS.** Parent independently reconstructed all nine replacements in memory from the canonical before hashes. Confirmed unique exact matches, contiguous M001–M007 with earlier-only dependencies, no roadmap waves/task inventory, byte-identical M001 and M004–M007, unchanged M002/M003 immutable fields, native SC1–SC4, D02 candidate security gate, and four landed task contracts against recovery base `360f8096c0cdc49d16f8f2e1fa9cebfa6753ecef`. Canonical files remain unchanged. Candidate SHA256: program synthesis `507c99d38481181bfb3f628354f9d347db77ac3d747313e6e6dccf3c7e545c14`; roadmap `94e96d12299a609956e04ab7dfafd8ff6575225698e70b179f1994d0351a2709`. Two earlier versions of the parent comparison script failed due to its own Markdown-heading/dependency extraction; the corrected comparison ran successfully. No product Verify ran.
- **Exceptional checkpoint path: supported by static runtime inspection, not executed approval.** In the selected runtime `e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31`, `state_checkpoint.py:141–152,452–505,555–681` accepts normal `plan/active` plan approval, restricts changes to `.project/`, checks task briefs and recovery, and includes the approved program files as ordinary checkpoint artifacts; it applies roadmap-reslice-only state/activation checks only for roadmap kinds. `build_recovery.py:305–331` preserves landed task bytes and review ownership; the unchanged-intent restriction applies to plan-only recovery, not this recorded define recovery. This supplies the proposed persistence route without runtime edits, state forgery, a standalone roadmap receipt or skipping normal plan/recovery validation. Future approval can still fail on then-current plan/artifact conditions; only its actual typed result will prove completion. This parent finding resolves the UNVERIFIED ROUTE CONCERN in step 5 at the source-support level, not as a claim of successful future checkpoint execution.
- **Semantic scope review:** the nine blocks implement the approved narrow pre-VM client exception, preserve generic-peer versus macOS-domain proof and all exact-closure/credential/target gates, and leave unrelated allocations unchanged. Approval requested is of these exact replacements and the exceptional path, not of a live server, engine, VM preparation or an unwritten implementation plan. After amendment approval/application, replacement planning continues automatically; the concrete plan still needs its own approval.

## Parent review — 2026-11-13

Status: proposal comparisons PASS; exceptional amendment approval still outstanding. No canonical replacements applied.

- Read-only comparison confirmed both before hashes and exactly one occurrence of each of S1–S4/R1–R5. Derived candidates stayed in memory. M001 entry, M004–M007, M002 identity/status/dependency/archive/integrated fields, original M002 SC1–SC4 and the D02 candidate gate are unchanged. Candidate SHA256: program SYNTHESIS `507c99d38481181bfb3f628354f9d347db77ac3d747313e6e6dccf3c7e545c14`; ROADMAP `94e96d12299a609956e04ab7dfafd8ff6575225698e70b179f1994d0351a2709`. The first comparison attempt had a parent regex error when a fenced roadmap heading was mistaken for a proposal section; no files were written. Corrected section recognition produced the passing comparison above.
- Static inspection resolves the narrow checkpoint-path concern in step 5, not future plan validity or execution success. Selected immutable runtime: `/Users/padded/.gsd-path/runtimes/e05c5aad5982108a3f3615d16754ab136883c6c461f7fb1eb3c1d869b9d5df31`. Its `state_checkpoint.py:555–681` admits only `.project/` changes, validates the replacement plan and recovery, hashes nonmutable artifacts into the journal and retains ROADMAP as an ordinary approval artifact when kind is plan; it does not rewrite it as a roadmap transaction. `state_checkpoint.py:359–448` commits the journaled `.project/` closure through isolation. `isolation.py:2033–2037,5423–5564` explicitly admits CHARTER/ROADMAP/SYNTHESIS and `plan/`, while checking bound branch, exact HEAD and allowed paths. `build_recovery.py:305–331` preserves landed task bytes and prior review evidence; the intent-byte restriction is for plan-only recovery, not this recorded define recovery. `pipeline_state.py:1785–1838` supports an expected-state same-status Log event and enforces milestone identity/pending receipts. Thus separately owner-approved program amendments can be included in the normal later plan checkpoint without a fabricated roadmap-reslice receipt or runtime change. That is source-based path evidence, NOT an executed plan approval, roadmap gate pass or guarantee that the not-yet-written replacement plan will pass.
- After explicit approval of this artifact and exceptional path: recheck hashes, apply only these nine replacements, record the verbatim approval using an expected `decide/active`, branch `gsd-path/M002`, archive `null` transition retaining status `active`; reconcile C01 through its milestone synthesis owner; run the normal decide structural/pending gates and complete decide only if they pass. Replacement planning and its separate explicit approval follow. A future helper refusal blocks and is diagnosed normally; no direct commit, phase forgery, skipped gate or runtime modification is authorized.
- This review does not authorize any implementation, live target/contact, credentials, VM preparation, server/account/service/ACL mutation or new effect. T001–T004 and their original evidence remain preserved. Current research handoff validation passed: domain/stack/pitfalls dispatched, similar skipped, five assigned questions. Discussion pending list is empty.

## Approval and application receipt — 2026-11-13

- Owner selected verbatim “Schválit sladění (recommended)” after the parent linked this complete artifact and explicitly asked about the nine changes and exceptional path. This is amendment approval, not plan approval or effect authorization.
- Applied S1–S4/R1–R5 only. Final canonical SHA256 match the reviewed candidates exactly: program SYNTHESIS `507c99d38481181bfb3f628354f9d347db77ac3d747313e6e6dccf3c7e545c14`; ROADMAP `94e96d12299a609956e04ab7dfafd8ff6575225698e70b179f1994d0351a2709`. Post-application hash comparison caught an extra word introduced while transcribing S4; it was corrected to the exact approved replacement before the successful hash match.
- First expected-state approval Log write refused because STATE had concurrently become `decide/blocked`, not expected `decide/active`. Diagnostic returned `status: ok`, with only dirty-worktree information; latest Log awaited this approval. Normal `decision synthesis resumed` transition from the checked blocked state succeeded, then the expected-state same-status approval Log write succeeded. No state edit or unchanged blind command retry was used.
- Decider child `ses_e2d8fd7f9ffewi25KZoM5VaRRi` reached terminal completion and its model assignment was released. It reconciled C01 in milestone SYNTHESIS only, retaining zero current NEEDS-USER and five deferred U1–U5 groups. Parent owns normal remaining decide gates and subsequent planning. No standalone roadmap approval receipt, product Verify, live/native effect or commit is claimed here.
