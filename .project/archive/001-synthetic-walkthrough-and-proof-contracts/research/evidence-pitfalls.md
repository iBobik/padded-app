# Evidence — pitfalls

Dimension: pitfalls
Questions assigned: Transport a posloupnost ověření endpointu, autentizace a ověření GUI relace; prokázat fail-closed chování, same-host relace a zamčení, ne pouze existenci RFB autentizačního typu.; Veřejná rozhraní pro klávesnici, potřebné souhlasy, Secure Input, geometrie/HiDPI a skutečné limity přenosu. capturesSystemKeys pro VM není důkaz pro klienta účtové domény.; Statická inspekce padded.sh 0.4.11, přesné formáty metadat/credentials a regresní fixture; starší verze neslibovat jako ověřené bez zdrojů nebo vzorků.

Research date: 2026-11-08. Live web access confirmed by actual primary-source reads below. Inputs read: root AGENTS.md, WORKFLOW.md, CHARTER.md, INIT_PLAN.md, RESEARCH.md, installed researcher role and evidence template. `evidence-codebase.md` was absent; direct static source inspection supplies brownfield evidence instead. No script, project help/test/build, account operation, Keychain access, VM creation, elevation or service mutation was performed. Confidence describes source-backed claims, not successful runtime verification. This file selects no architecture.

## Finding: P01 — RFB success and a desktop name do not establish macOS GUI identity

- **Claim**: RFC 6143 SecurityResult reports security-handshake success, while ServerInit supplies framebuffer dimensions, pixel format and a desktop name, not a macOS account GUID or authenticated GUI-session binding.
- **Source**: [RFC 6143 §§7.1.3, 7.3.2](https://www.rfc-editor.org/rfc/rfc6143.html); `padded.sh:3408–3528`, `connect_domain` launches Apple's client and returns without inspecting its framebuffer/session identity.
- **Confidence**: high
- **Why it matters here**: CHARTER SC1/SC3 require independent endpoint and GUI identity evidence; neither an ARD authentication-type number, username in a URL nor a plausible desktop screenshot closes this gap.

Risk consequence: do not present an unverified framebuffer as the chosen domain or enable its input. A future proof must bind selected controller/domain GUIDs, authenticated endpoint, connection generation and actual GUI session; reject stale/replayed identity evidence after reconnect, console switching, lock and account recreation. No reliable source read here establishes a public, ready-made macOS same-host GUI-attestation mechanism. That mechanism and its end-to-end proof remain RESEARCH, not an assumed DomainAgent capability.

## Finding: P02 — Script listener checks are static controls, not connection-bound authentication

- **Claim**: The script classifies TCP 5900 as trusted by root ownership and its tunnel by controller UID plus process basename `ssh`, rechecking before `open`; these checks do not authenticate the peer of the eventual Screen Sharing socket or its selected GUI session.
- **Source**: `padded.sh:3097–3256`, `listener_identity_state`, `root_service_listener_state`, `require_live_trusted_ssh_tunnel`; `padded.sh:3477–3507`, `connect_domain`.
- **Confidence**: high
- **Why it matters here**: Root is explicitly in the script's trusted computing base, but a process-list snapshot and later URL handoff leave a check/use boundary; this cannot be promoted to the charter's stronger credential-before-target-verification guarantee.

Preserve the existing refusals for closed, non-root and unreadable listeners, occupied ports and dead control sockets as regression expectations. Add adversarial replacement between preflight and connect, a same-UID misleading process name, destination-service replacement after tunnel creation and connection-generation reuse. These are proposed fixtures, not reproduced exploits. Account domains share the host kernel/services and are not VM isolation.

## Finding: P03 — accept-new and successful forwarding have narrower guarantees than target verification

- **Claim**: OpenSSH `StrictHostKeyChecking=accept-new` automatically trusts newly observed host keys, and `ExitOnForwardFailure` does not establish that the ultimate forwarded destination accepts connections.
- **Source**: [OpenSSH ssh_config, StrictHostKeyChecking and ExitOnForwardFailure](https://man.openbsd.org/ssh_config); `padded.sh:3287–3358`, `ensure_ssh_tunnel`, specifically lines 3329 and 3334.
- **Confidence**: high
- **Why it matters here**: The script's first-use loopback host key is not independently pinned to the intended Mac; SSH authenticates a host, not a selected standard-account GUI session.

The script improves on bare SSH exit status with listener reachability/ownership checks and control-master checks. Still require authenticated endpoint continuity before releasing a domain secret and a separate GUI-binding check before showing trusted content or accepting input. Do not treat a new loopback address, local TCP port or accepted first key as identity proof. This is a security requirement, not selection of SSH as the transport.

## Finding: P04 — The existing optional clipboard flow violates the new no-clipboard credential contract

- **Claim**: `connect --copy-password` reads the GUID-keyed secret into the general pasteboard before launching Screen Sharing, with concealment metadata and best-effort 45-second clearing; it does not inject directly into an authenticated protocol channel.
- **Source**: `padded.sh:1503–1580`, `copy_generated_password` and watchdogs; `padded.sh:3479–3519`, `connect_domain`; [RFC 6143 §7.2.2](https://www.rfc-editor.org/rfc/rfc6143.html) describes legacy VNC's weak DES challenge response and eight-character truncation.
- **Confidence**: high
- **Why it matters here**: CHARTER vetoes any password in the clipboard; delayed clearing does not undo disclosure, and strong generated account passwords must not silently fall back to weak legacy VNC authentication.

Future negative evidence must show no secret release on bad endpoint, unknown auth scheme, auth failure, wrong/unknown GUI identity or reconnect to a replacement endpoint; no fallback to anonymous/console sharing. Credential delivery must use the proven authentication sequence, not keyboard typing into a lock screen. Redaction must cover URL/argv/environment/logs/crash reports/screenshots/test recordings, not merely terminal stdout. No runtime leak audit was performed.

## Finding: P05 — A global NSEvent monitor cannot suppress the host's Command Space

- **Claim**: Apple's global NSEvent monitor observes copies asynchronously and cannot prevent delivery to the original application; an active CGEvent tap is a public filtering interface but may fail creation or lose requested event-mask bits for lack of access.
- **Source**: [NSEvent.addGlobalMonitorForEvents](https://developer.apple.com/tutorials/data/documentation/appkit/nsevent/addglobalmonitorforevents(matching:handler:).json), Discussion; [CGEvent.tapCreate](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgevent/tapcreate(tap:place:options:eventsofinterest:callback:userinfo:).json), parameters/return value; [CGPreflightListenEventAccess](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgpreflightlisteneventaccess().json); [Apple Input Monitoring controls](https://support.apple.com/guide/mac-help/control-access-to-input-monitoring-on-mac-mchl4cedafb6/mac).
- **Confidence**: high
- **Why it matters here**: UX06 needs exclusive routing only while focused; observing and forwarding could trigger both host and domain Spotlight.

Research candidate, not selected implementation: a non-root session-level active tap with minimal mask and a fast callback, gated by active app + key window + focused framebuffer + verified connection/session generation + explicit capture mode. Separate local observation/filtering from posting synthetic events locally and from protocol KeyEvent messages; those are different capabilities. The exact Accessibility/Input Monitoring permission matrix for the signed macOS 27 build remains native-test evidence, not settled by API presence. Apple's tap page retains OS X 10.4/root-era language; do not infer that root bypasses modern TCC from it.

## Finding: P06 — Secure Input can make the keyboard interception path unavailable

- **Claim**: Apple's TN2150 explains that Secure Event Input prevents keyboard interception, including event taps, even when the process enabling it is in the background.
- **Source**: [Apple TN2150, Using Secure Event Input Fairly](https://developer.apple.com/library/archive/technotes/tn2150/_index.html), Discussion and Summary; [VZVirtualMachineView.capturesSystemKeys](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineview/capturessystemkeys.json) explicitly targets guest rather than host shortcuts.
- **Confidence**: high
- **Why it matters here**: Capture must fail safely rather than bypass Secure Input, assume all shortcuts arrive, or borrow a VM-only guarantee for account-domain clients.

TN2150 is archived (2007), not current macOS 27 runtime proof. Test foreground/background secure fields, tap disablement/timeout, revoked consent, app deactivation, focus loss with held modifiers and connection death. On loss of any gate, stop capture immediately, preserve a local exit independent of transport, and clear local pressed-key state. Send release events only to the still-authenticated original connection where possible; if the connection is gone, do not claim remote key-up delivery or send stale releases into a new/unknown session. Reconnect needs a proven reset/resynchronization policy. Czech/English layout, dead keys and modifier mapping require native evidence; RFC 6143 §7.5.4 documents keysyms, not macOS layout equivalence.

## Finding: P07 — Local geometry and remote resolution are separate contracts

- **Claim**: Apple distinguishes points from backing pixels, warns that backingScaleFactor is not physical pixel density, and documents automatic safe-area placement for system fullscreen; Screen Sharing dynamic resolution explicitly makes the virtual display follow window size.
- **Source**: [Apple High Resolution APIs, Converting Coordinates/Getting Scale Information](https://developer.apple.com/library/archive/documentation/GraphicsAnimation/Conceptual/HighResolutionOSX/APIs/APIs.html); [NSScreen.safeAreaInsets](https://developer.apple.com/tutorials/data/documentation/appkit/nsscreen/safeareainsets.json); [Apple Screen Sharing, Adjust virtual display settings/Set view options](https://support.apple.com/guide/mac-help/share-the-screen-of-another-mac-mh14066/mac); RFC 6143 §7.3.2 supplies received framebuffer pixel dimensions.
- **Confidence**: high
- **Why it matters here**: UX03–UX05 and SC8 cannot be evidenced by fullscreen status or a Retina label; toolbar/menu/notch events must not silently renegotiate the domain display.

Record local view points, backing pixel size, physical panel mode when known, negotiated/received framebuffer size, viewport transform, selected profile and any transport cap. Use object coordinate conversion APIs and explicit pixel alignment; test corner pointer mapping, nonzero/negative monitor origins, letterboxing, scale changes, monitor disconnect and transition completion. Treat overlays as local composition, not framebuffer resize requests. A 4K framebuffer is not pixel-exact 5K/6K; neither the virtual active display nor VM results establish physical notch, Spaces, decode or latency behavior. This research does not close exact transport limits; that remains candidate-specific stack evidence and measurement.

## Finding: P08 — Version 0.4.11 manifests bind both account identities but are not a versioned app schema

- **Claim**: `write_manifest` emits an XML plist at `/private/var/db/padded/domains/<domain>.plist` with domain/controller GUID and UID fields, but no separate SchemaVersion; `manifest_record_matches` compares current account attributes and rejects untrusted file ownership, mode or ACLs.
- **Source**: `padded.sh:559–574`, `ensure_manifest_dir`; `padded.sh:774–881`, `write_manifest`, `set_manifest_status`, `manifest_record_matches`; `padded.sh:443–501`, `require_managed_domain_for_controller`.
- **Confidence**: high
- **Why it matters here**: Migration must validate source provenance and both identities, not adopt an account merely because its short name or UID matches; unsupported historical records must remain unknown rather than auto-repaired.

Exact base keys/types: `Domain`, `Controller`, `ControllerGeneratedUID`, `GeneratedUID`, `Home`, `Shell`, `CreatedAt`, `ScriptVersion`, `Status` are strings; `ControllerUID`, `UniqueID` integers. Initial Status is `creating`; setter accepts `creating`, `ready`, `deleting`, `deleted`, `forgetting`. Active files are root:wheel 0644 and ACL-free, parent roots 0755. Public readability of non-secret identity metadata is current script behavior, not permission to store secrets there. The app should not conflate `ready` account setup with credential commit, unlocked GUI or transport readiness. Preserve user home ACLs and owner RWX with extra mode bits; strict internal metadata checks are a distinct boundary.

Deletion extension: string `DeletionStartedAt`, `QuarantineHome`; integer `HomeDevice`, `HomeInode`; deleted receipt adds string `DeletedAt` under `/private/var/db/padded/deleted/<domain>-<GUID>.plist` (0600, parent 0700). Reconciliation adds strings `ReconciliationStartedAt`, `ReconciliationReason=external-account-and-home-removal`, boolean `HomePreserved=false`; archived receipt sets `Status=externally-removed`, adds string `ReconciledAt`, and lives under `reconciled/<domain>-<GUID>.plist` (0600, parent 0700). Sources: `begin_deletion_manifest:2198–2223`, `archive_deleted_manifest:2226–2272`, `begin_forgetting_manifest:2886–2903`, `archive_reconciled_manifest:2932–2959`. This is statically extracted wire/storage format, not inspection of real user manifests.

## Finding: P09 — Pending credentials have a weaker identity key than final credentials

- **Claim**: Script credentials are generic-password Keychain items with final service `io.padded.account-password.v1` keyed by domain GUID, but pending service `io.padded.account-password.pending.v1` keyed by short name; ready-account recovery verifies a pending password using `dscl -authonly` before promotion, whereas connect's fallback calls promotion without that authentication check.
- **Source**: `padded.sh:29–30`; `prepare_pending_password:1352–1378`, `recover_ready_domain_credential:1380–1412`, `promote_pending_password:1466–1500`, `connect_domain:3484–3489`; `generate_domain_password:994–1009`, `store_password_hex:1307–1349`.
- **Confidence**: high
- **Why it matters here**: Stale pending items and reused short names need explicit migration transaction rules; a newly GUID-keyed item must not be called verified merely because promotion copied it.

Exact emitted labels: final `Padded-<domain>`, pending `Padded-pending-<domain>`; item kind string `Padded-account-password`; generated value is ASCII `Aa7-` followed by 48 lowercase hex digits (52 bytes, 24 random bytes), represented by 104 hex digits for interactive `security -X`. The script trusts `/usr/bin/security` with `-T`, not `-A`, omits duplicate overwrite `-U`, and verifies readback. It pins a controller login-Keychain path and parent identity (`resolve_login_keychain_path`, `pin_login_keychain`, `validate_pinned_login_keychain:1080–1216`); app migration must respect access prompts rather than assume the app inherits the CLI's trust. These static controls do not prove absence from crash artifacts or equivalence to a signed native app's Keychain policy.

## Finding: P10 — Partial account creation is not generally resumable in the script

- **Claim**: A retry of create for an existing account requires a fully ready managed manifest before credential recovery, so failure after account creation but before ready manifest completion does not automatically resume that account's lifecycle.
- **Source**: `create_domain_privileged:1750–1851` creates/verifies account before writing `creating` manifest and final readiness; `create_domain:1881–1888`; `require_managed_domain_for_controller:446–449` requires Status ready; `acquire_compatible_lock:611–650` uses a kernel mutex before reclaiming an empty legacy directory lock.
- **Confidence**: high
- **Why it matters here**: SC6 requires recovery at every transaction boundary without resetting a live password, not just successful retry of the final Keychain write.

Proposed fixtures: crash after pending write, account creation, auth check, manifest creation, home setup, ready status, final Keychain write and pending deletion; denied/locked/changed Keychain, conflicting duplicate, item-not-found versus read failure; double-click create and live/stale locks; malformed identity/controller GUID/UID and symlinked metadata. Assert no password reset, no unowned cleanup and visible recoverable partial state. The script's conservative stop can be safe without satisfying app recovery UX. Process-name scanning for `*padded*.sh*` during old-lock recovery may conservatively block unrelated matches; no liveness proof was run.

## Finding: P11 — Quarantine-before-record-deletion is explicit, but crash and race behavior still needs native evidence

- **Claim**: The 0.4.11 deletion path records device/inode, moves and verifies home into quarantine before `dscl` account-record deletion, and has no fallback to unqualified `sysadminctl -deleteUser` when that deletion fails.
- **Source**: `padded.sh:2334–2555`, `delete_domain_privileged`, particularly 2405–2408 and 2498–2539; `verify_deleted_archive:2275–2308`; `prepare_forget_privileged:2962–3006` requires account/home artifacts already absent before reconciliation.
- **Confidence**: high
- **Why it matters here**: SC7 can inherit invariants, not a claim that preservation/recovery has already passed; external deletion and quarantined data must not be mistaken for permission to purge.

Native regression fixtures must interrupt before/after quarantine, record deletion, receipt archive and credential cleanup; attempt active GUI/process targets, distnoted-only exception, cross-filesystem home, swapped inode, symlink or ambiguous legacy `(Deleted)` location, inherited groups, reused UID/GUID and account reappearance. Assert precise identity revalidation, preservation before record mutation, no global loginwindow/WindowServer changes, no inherited/shared-group rewrite, and visible credential-cleanup debt. Fixtures for historical zsh `status`, unsupported `sysadminctl -keepHome` and inaccessible inherited working directory are named by INIT_PLAN:115; current source uses other local variable names, `cd /` and `dscl` deletion, which is static remediation evidence only, not reproduction of those historical failures.

## Assigned questions — answers

- Transport a posloupnost ověření endpointu, autentizace a ověření GUI relace; prokázat fail-closed chování, same-host relace a zamčení, ne pouze existenci RFB autentizačního typu. → P01–P04 establish why the script and generic RFB do not supply this proof. Required order is selected-identity validation → connection-bound endpoint verification → credential release only through the proved auth sequence → authenticated binding of actual GUI session to selected GUID and connection generation → trusted display/input enablement. This is an acceptance invariant, not a selected implementation. Authentication failure, endpoint replacement or unknown GUI identity must halt without console/anonymous fallback. Repeat identity checks on reconnect; model locked separately from disconnected/auth-failed, never type an unlock password blindly or logout/restart to recover. No reliable source found for an already-proven complete same-host sequence meeting these conditions. Runtime proof remains blocked pending approved laboratory preparation (CHARTER:40,67); postponement waived no gate.

- Veřejná rozhraní pro klávesnici, potřebné souhlasy, Secure Input, geometrie/HiDPI a skutečné limity přenosu. capturesSystemKeys pro VM není důkaz pro klienta účtové domény. → P05–P07 identify public CGEvent filtering, permission preflight, NSEvent observation limitations, Secure Input constraints, backing-coordinate conversions and safe-area fullscreen behavior with primary Apple sources. `capturesSystemKeys` explicitly concerns VM guests only. Exact non-root consent requirements, Command Space suppression/delivery, local escape under tap/transport failure, Czech/English mapping and secure-field behavior remain native macOS 27 tests; old root-era tap prose is not a TCC bypass allowance. Record points/backing/received pixels and actual mode limits independently. Dynamic resolution following local window size is a concrete geometry hazard. No measured transport cap, physical notch proof or quality/latency threshold is supplied by this dimension; no promise that 4K equals 5K/6K.

- Statická inspekce padded.sh 0.4.11, přesné formáty metadat/credentials a regresní fixture; starší verze neslibovat jako ověřené bez zdrojů nebo vzorků. → P08–P11 extract exact active/deletion/reconciliation plist fields, types, paths and permission expectations, final/pending credential services/accounts/labels/value format and known recovery boundaries. They enumerate synthetic fixture requirements for identity reuse, credentials, lock liveness, interrupted create/delete, ACL/symlink/inode validation, stale metadata, nested groups and historical shell/deletion/CWD regressions. These are proposed fixtures, not created files or test results. Older script compatibility is UNKNOWN: historical prose and compatibility comments are not inspected older implementations or real sanitized samples; absent fields/unknown versions must stay explicit unsupported/needs-inspection states. Do not promise import support for those versions from this source alone.

## Dead ends

- `/Users/padded/padded-app/.project/research/evidence-codebase.md` — absent when checked; no mapper claims invented. The supplied script itself was read statically.
- Apple developer function HTML page for `CGPreflightPostEventAccess` — returned no readable body; no posting-permission semantics inferred from that attempt. Other Apple API bodies were read through their public DocC JSON endpoints.
- Apple forum thread `https://developer.apple.com/forums/thread/678819` — security-verification interstitial; not used as evidence for root/TCC semantics.
- Guessed NSView DocC overload URL ending `converttobacking(_:)-7gavw.json` — 404; the actually read Apple High Resolution API guide supplies coordinate-conversion evidence instead.
- Generic RFB and Apple two-Mac Screen Sharing instructions — useful protocol/UI documentation, not evidence of selected-account same-host GUI binding, automatic unlocking or an app-specific permission matrix. Archived TN2150 and legacy tap prose likewise do not prove current OS behavior.
- Historical-version claims in INIT_PLAN and current compatibility comments — leads for regression fixtures only; no earlier script source or sanitized manifest/Keychain sample was inspected. No historical compatibility verdict and no runtime security verdict issued.
