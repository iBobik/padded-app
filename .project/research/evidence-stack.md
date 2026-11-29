# Evidence — stack

Dimension: stack
Questions assigned: Skutečný app runner launch/configuration/boot, ověřený enrollment/kanál, host/LAN/inbound IPv4/IPv6 odmítnutí, úplná obnova a podpisová kontinuita; příslušné podmínky před provisioningem; minimum image a peak workload disk/RAM/rezerva, nikoli vymyšlená GB alokace.; Ověřit skutečnou připravenost nástrojů a host/guest verze v dovoleném prostoru před závislou prací. Samotná cesta nebo deployment target není důkaz a nedává oprávnění k instalaci.; Jakou neprivilegovanou práci lze bezpečně provést před pozdější přípravou při zachování úplných nativních kritérií M002? Žádný dílčí model/dokumentace nenahradí SC1–SC4.; Který přesně prověřitelný klientský transport/auth/decoder pro konkrétní typ existujícího VNC serveru umožní neprivilegovaný macOS provoz, ověřenou protistranu, bezpečné credentials a lokální adversariální testy bez VM? Porovnat dostupné strategie a migraci od syntetické SessionClient hranice; žádný engine dosud přijat není.; Jak dodat jeden skutečný produktový frontend s jasně odděleným demo/reálným adaptérem, normálním lokálním spuštěním bez admin práv a hodnotitelným přehledem/editorovým/relacovým UX; jak testovat reálné frames/input/fullscreen/reconnect a neukládat osobní obsah do důkazů?; Přesný Apple account-auth profil pro cílovou verzi macOS, neprivilegovaná same-host nativní integrace, bezpečné ověření endpointu a konkrétně schválené plochy, kryptografické důkazy před credentials, minimální source/bridge/codec/license closure a skutečné necredentialové negativní testy. Původní A/B/C ani script `connect` nejsou přijaté řešení. Nepodporovaný/nebezpečný profil se zastaví, nemění server.

Research date: 2026-11-09. Live capability confirmed first by successful webfetch of Apple's Virtualization index; its HTML was only a JavaScript shell. Subsequent Apple documentation JSON returned substantive documentation, declarations, platform availability and inline sample source. Live search was also used. This is documentation/static-source evidence, not a native experiment or a stack selection.

Authority read: `/Users/padded/padded-app/AGENTS.md`, `WORKFLOW.md`, `.project/CHARTER.md`, `.project/SYNTHESIS.md` (especially D08), `.project/ROADMAP.md` M002, approved `.project/intent/INTENT.md` including C1–C4, `.project/research/RESEARCH.md`, `evidence-codebase.md` and `DOCS-AUDIT.md`. Relative repository citations below resolve under `/Users/padded/padded-app`. The parent owns discussion receipts, phase gates and state. This child writes only this evidence file. No shell/project command, build, Verify, application launch, tool installation, developer selection, license acceptance, signing mutation, credential test or guest preparation was executed. No local originals or archived acceptance records were reopened by this child.

## Finding: S01 — Apple supplies a signed app runner example, not this host's non-admin boot proof

- **Claim**: Apple's current sample separates InstallationTool from a Mac VM app, requires a pre-existing installed VM bundle and code-signing setup, and runs VZVirtualMachine through an app delegate and VZVirtualMachineView; the process requires `com.apple.security.virtualization`.
- **Source**: [Apple sample JSON, including inline Swift source](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [entitlement setup](https://developer.apple.com/tutorials/data/documentation/virtualization/adding-the-virtualization-entitlement-to-your-project.json); [entitlement definition](https://developer.apple.com/tutorials/data/documentation/bundleresources/entitlements/com.apple.security.virtualization.json); [isSupported](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachine/issupported.json), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: Fits settled D08's user-session app architecture, but SC1 still needs the exact lab-signed executable, effective non-admin identity, configuration validation and actual boot under padded after preparation approval. The entitlement is not proof of those observations. No root runner is established as necessary by these sources, and no elevated substitute is authorized.

## Finding: S02 — Restore compatibility is selected from the image and current host, not a deployment target

- **Claim**: A macOS restore image can contain multiple hardware models; `mostFeaturefulSupportedConfiguration` is optional and denotes compatibility with both that image and the current host. Installation requires a valid Mac platform configuration and Mac boot loader, and VZMacOSInstaller starts from a stopped VM.
- **Source**: [Installing macOS](https://developer.apple.com/tutorials/data/documentation/virtualization/installing-macos-on-a-virtual-machine.json); [restore-image API](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacosrestoreimage.json); [supported configuration](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacosrestoreimage/mostfeaturefulsupportedconfiguration.json), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: Later receipts need exact IPSW provenance/digest, image OS/build, selected hardware model, actual host/toolchain and validation outcome. A latest-image URL is mutable, and macOS 13 in Package.swift proves neither macOS 27 compatibility nor image availability. Loading/downloading/installing an image was not attempted during deferral.

## Finding: S03 — The presently published sample has macOS/Xcode 27 requirements

- **Claim**: The checked sample metadata names macOS 27 and Xcode 27; its narrative says the default deployment target is macOS 27 and earlier builds require API removal or conditional compilation. Its new shared-base Swift target uses DiskImageKit; the older single-VM Swift and Objective-C variants remain described separately.
- **Source**: [Current Apple sample JSON, Overview and Configure the sample](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [WWDC26 session, DiskImageKit section](https://developer.apple.com/videos/play/wwdc2026/224/), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: The public sample is not evidence that this checkout's installed Xcode can compile these APIs. Availability dates in documentation are API metadata, not inspected SDK declarations or a tested support matrix. No sample archive was downloaded, built or executed.

## Finding: S04 — VM reload and VM cloning have different identity requirements

- **Claim**: VZMacPlatformConfiguration requires restoration of original hardwareModel, machineIdentifier and auxiliaryStorage when reloading a saved VM, but separate VMs require unique machine identifiers and auxiliary storage; VZMacMachineIdentifier explicitly prohibits sharing one identifier between concurrent VMs.
- **Source**: [Mac platform configuration](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacplatformconfiguration.json); [machine identifier](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacmachineidentifier.json); [sample createMacPlatform(vmIndex:) source](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: SC3 needs a pinned baseline closure for each clone's identity plus independent writable state, not a byte-identical machine identity copied into two running guests. Apple's sample generates/persists per-VM identifiers and copies auxiliary storage independently. This hardware identity does not authenticate a guest agent, synthetic account GUID or current run. Disk cloning may also duplicate guest-side enrollment keys/account state; renewing and binding those is a separate unproven contract.

## Finding: S05 — Auxiliary storage is a necessary part of the recovery closure

- **Claim**: Apple requires auxiliary storage to be moved/backed up with the main disk; it contains boot/guest data, is used on subsequent boots, and must match the hardware model used to create it or behavior is undefined.
- **Source**: [VZMacAuxiliaryStorage](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacauxiliarystorage.json); [WWDC26, cloning warning after DiskImageKit example](https://developer.apple.com/videos/play/wwdc2026/224/), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: An overlay reset alone cannot satisfy SC3. A future shutdown baseline manifest must enumerate all disks/layers, auxiliary storage, serialized machine/hardware identity, runner/device/channel/network configuration and relevant guest enrollment state. Restore must validate completeness and identity before publishing readiness, retain previous redacted evidence outside replaceable guest state, and fail visibly on missing files/interruption. The manifest/transaction design is engineering inference from these APIs and SC3, not an Apple atomic-backup guarantee.

## Finding: S06 — Runtime save/restore is paused execution state, not the pinned shutdown baseline

- **Claim**: `saveMachineStateTo` requires a paused VM; restore requires a stopped VM and a compatible saved file/configuration, then leaves the VM paused. `validateSaveRestoreSupport` warns that not every configuration is safely savable/restorable. These methods are documented from macOS 14.
- **Source**: [saveMachineStateTo](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachine/savemachinestateto(url:completionhandler:).json); [restoreMachineStateFrom](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachine/restoremachinestatefrom(url:completionhandler:).json); [validateSaveRestoreSupport](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineconfiguration/validatesaverestoresupport().json), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: SC3/D08 expressly require a complete consistently shut-down base. Memory-save support cannot discharge that gate, prove portability, restore external resources or preserve artifacts. No saved-state or restore operation was attempted.

## Finding: S07 — The no-NIC configuration is explicit; the Apple sample's NAT is not acceptable evidence of denial

- **Claim**: `networkDevices` defaults to an empty array; adding VZNATNetworkDeviceAttachment instead routes guest packets through the host to external networks. The checked shared-base sample explicitly installs NAT network devices.
- **Source**: [networkDevices](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineconfiguration/networkdevices.json); [NAT attachment](https://developer.apple.com/tutorials/data/documentation/virtualization/vznatnetworkdeviceattachment.json); [sample createNetworkDeviceConfiguration(vmIndex:)](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: D08 disconnected-first can be represented without host firewall changes, but actual no-network operation remains a later native observation. NAT has no documented host/LAN/inbound IPv4/IPv6 denial guarantee here. The sample also includes audio input entitlement and interactive key capture: copying its configuration wholesale would not meet this intent's least-capability or no-passthrough contract.

## Finding: S08 — App-managed packets expose a policy boundary, not a ready-made restricted egress implementation

- **Claim**: VZFileHandleNetworkDeviceAttachment transfers data-link frames through an app-managed connected datagram socket and does not require `com.apple.vm.networking`; the app manages the corresponding transfers. Apple's newer vmnet topology APIs also allow port forwarding and do not persist a network after its last reference is released.
- **Source**: [File-handle attachment](https://developer.apple.com/tutorials/data/documentation/virtualization/vzfilehandlenetworkdeviceattachment.json); [WWDC26, Advanced network topologies](https://developer.apple.com/videos/play/wwdc2026/224/), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: If connectivity is later approved, an app-owned fail-closed packet/user-space gateway is a technically plausible D08 boundary, but significant new implementation/audit work. It needs IPv4/IPv6, ARP/NDP, DNS/address revalidation, redirects, fragments, loopback/link-local/private routes, forwarding and inbound policy coverage plus actual denied attempts and positive permitted controls. This checklist is inference from raw-frame scope and SC2, not provided filtering functionality. Missing IP-family/test evidence remains unknown/blocked; there is no authorization now to create sockets, alter networks or enable connectivity.

## Finding: S09 — Port/console APIs make a non-IP control channel plausible but do not establish macOS guest enrollment

- **Claim**: Apple exposes a single Virtio socket device for host/guest port-based communication and Virtio console serial communication; public XNU source defines AF_VSOCK address layout, host CID and port constants. None of these checked representations provides authenticated app/run/guest/GUID enrollment.
- **Source**: [Virtio socket configuration](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtiosocketdeviceconfiguration.json); [socketDevices](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineconfiguration/socketdevices.json); [Virtio console](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtioconsoledeviceconfiguration.json); [serial configuration](https://developer.apple.com/tutorials/data/documentation/virtualization/vzserialportconfiguration.json); [Apple public XNU vsock.h](https://raw.githubusercontent.com/apple-oss-distributions/xnu/main/bsd/sys/vsock.h), opened 2026-11-09. XNU `main` is a mutable public source reference, not a pin or inspected installed SDK/guest kernel.
- **Confidence**: medium
- **Why it matters here**: A bounded agent/artifact protocol over a supported non-IP device could avoid guest external networking and personal directory mounts, but selected macOS guest driver/API availability, configuration validation and actual bidirectional transfer are empirically unverified. Public host API availability and an XNU header do not prove that exact guest path works. Fresh run challenges, independently approved enrollment/trust material, configuration/baseline/clone binding, synthetic GUID allowlists, bounded framing and replay/mismatch refusal are still required. No hardware attestation or automatic trustworthy bootstrap was found. Custom Virtio in the WWDC26 source is specifically presented for Linux and is not proof of macOS guest support.

## Finding: S10 — SSH strict verification is a primitive, not independent bootstrap

- **Claim**: OpenSSH documents that StrictHostKeyChecking=yes does not automatically add new keys and refuses changed keys; accept-new automatically adds unknown keys. HostKeyAlias selects a trust-database identity; IdentityAgent=none disables the agent, whereas forwarding an agent exposes signing operations to the remote side.
- **Source**: [OpenSSH upstream ssh_config manual](https://man.openbsd.org/ssh_config), especially StrictHostKeyChecking, HostKeyAlias, UserKnownHostsFile, IdentityAgent and ForwardAgent, opened 2026-11-09 (including focused strict-checking text extraction).
- **Confidence**: high
- **Why it matters here**: A later SSH option needs independently enrolled per-clone endpoint keys, isolated lab-only trust/configuration, no personal agent/config/key inheritance, and run/GUID verification beyond successful SSH. Same-name/IP or a key learned from the very unauthenticated connection is not bootstrap. Restore can resurrect old host keys: trust history must detect rollback/replacement and repeated enrollment must not silently overwrite it. No SSH connection/key generation/service enabling was attempted; installed Apple OpenSSH version/options are unknown.

## Finding: S11 — macOS 27 first-boot provisioning does not reconfigure an existing guest

- **Claim**: VZMacGuestProvisioningOptions requires guest macOS 27+, is evaluated only on the first boot after restore and cannot reconfigure an already provisioned guest; earlier guests ignore these settings. It can supply account credentials and enable automatic or remote login.
- **Source**: [Provisioning options](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacguestprovisioningoptions.json); [WWDC26, macOS guest provisioning](https://developer.apple.com/videos/play/wwdc2026/224/), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: This is a possible later synthetic bootstrap path, not present setup permission or a repair/enrollment API. Account privilege and resulting guest GUIDs still require actual observation. The talk suggests possible password sources including environment/configuration; those suggestions do not override this project's no-password-in-environment/log/argv prohibition or personal Keychain veto. No provisioning credentials were created or passed.

## Finding: S12 — Code identity continuity and subsystem authorization are distinct

- **Claim**: Apple's code-signing technical note describes designated requirements as the update identity mechanism and explicitly states that each validating subsystem applies its own trust policy; valid/stable signing is not universal permission.
- **Source**: [Apple TN2206, Trust and Code Signing; Code Designated Requirement](https://developer.apple.com/library/archive/technotes/tn2206/_index.html); [Virtualization entitlement](https://developer.apple.com/tutorials/data/documentation/bundleresources/entitlements/com.apple.security.virtualization.json), opened 2026-11-09. TN2206 is archived documentation, not empirical macOS 27 TCC behavior.
- **Confidence**: high
- **Why it matters here**: SC4 requires exact lab Bundle IDs/signing requirements, executable/configuration hashes and first-consent evidence; changed signatures/configurations/restore invalidate affected proof. Neither entitlement, helper registration nor copied TCC state supplies consent. Choosing or creating a certificate, changing trust settings, reading personal keys or performing signing was not authorized or attempted. Actual local lab signing feasibility/continuity remains unverified.

## Finding: S13 — Image minimum memory and disk format are not workload capacity measurements

- **Claim**: minimumSupportedMemorySize is configuration-specific and Apple calls running/installing below it undefined behavior; DiskImageKit's read-only shared base plus per-VM ASIF overlays separates writes, but does not remove auxiliary files or measure peak resource demand. Foundation reports total allocated file size in bytes including metadata.
- **Source**: [Minimum memory](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacosconfigurationrequirements/minimumsupportedmemorysize.json); [configuration requirements](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacosconfigurationrequirements.json); [WWDC26 DiskImageKit](https://developer.apple.com/videos/play/wwdc2026/224/); [totalFileAllocatedSizeKey](https://developer.apple.com/tutorials/data/documentation/foundation/urlresourcekey/totalfileallocatedsizekey.json); [fileAllocatedSizeKey](https://developer.apple.com/tutorials/data/documentation/foundation/urlresourcekey/fileallocatedsizekey.json), opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: The sample's 128 GB logical disk is an example, not an accepted minimum/allocation. Later measurement must distinguish logical bytes, physical/allocated bytes and sharing, IPSW/install temporaries, complete base/auxiliary state, two concurrent writable clones, build/suite growth, retained redacted results and restore staging. RAM evidence must include configured guest memory versus measured runner/VM/host peaks and memory pressure, workload, sampling limits, exact units and remaining reserve; a single process RSS or guest setting is not whole-workload peak. No reliable measured minimum disk, RAM peak or headroom for this M002 workload was found; no current free-space/RAM query ran. Existing M5/32 GB/~30 GiB observations do not establish fit.

## Finding: S14 — Installed-tool readiness is historical/unknown, not freshly verified

- **Claim**: The checked project declares Swift tools 5.9, Swift language mode 5.0 and macOS deployment target 13; its native-environment script would query Xcode version/SDKs/compiler/SDK path/version and write a receipt. This child did not execute it, and no current installed compiler/SDK/guest version or readiness result is established by the supplied active evidence.
- **Source**: `Package.swift:1–16`; `PaddedSynthetic.xcodeproj/project.pbxproj:7–20`; `scripts/native-environment.sh:3–29`; `.project/research/evidence-codebase.md` Map and Blocked areas; `.project/research/DOCS-AUDIT.md:22,64–65`; `.project/CHARTER.md:39`, all opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: Q2 has an explicit null result for current readiness. Charter records a 2026-11-08 macOS 27.0.1 (26A434)/Xcode-selection-path observation; the audit reuses accepted M001 tool/build/native-own-view evidence, not a new M002 execution. It does not supply exact current Xcode/Swift/SDK versions here, completed onboarding for the selected new APIs, Virtualization entitlement validation or any guest OS/build. Source settings and historical success cannot be promoted to a current check pass. Later isolated, approved readiness evidence must precede dependent operations; failure blocks rather than triggering installation, license acceptance or developer selection.

## Finding: S15 — Moving from the unsigned synthetic app to a lab app adds new authority and storage boundaries

- **Claim**: The only checked Xcode app target disables signing, sandbox and hardened runtime; its ReceiptReader accepts local-model/reviewed-slice receipts with local file hashes, not a signed guest enrollment protocol. The settled codebase inspection found no lab runner.
- **Source**: `PaddedSynthetic.xcodeproj/project.pbxproj:11–20`; `Package.swift:7–15`; `App/Receipt.swift:30–112`; `.project/research/evidence-codebase.md` findings on signing, synthetic effects and receipt integrity, opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: Migration cost is substantial new capability, not flipping a transport flag: distinct lab target/signing/entitlements and console, typed side-effect adapter, complete bundle/configuration lifecycle, independent enrollment/channel protocol, policy enforcement, resource measurement and retained native proof. Existing typed models/diagnostic refusal UX and strict receipt parsing can be reused as patterns, not trusted identity. Preserve M001's unsigned synthetic target, local-model meaning and bounded no-effects checks rather than globally converting its settings or counting symbolic counters as lab isolation proof.

## Finding: S16 — Three implementation variations remain within D08, with different costs and the same native gates

- **Claim**: Apple's checked APIs/sample support both ordinary disk-image and newer layered-disk app configurations, while transport APIs expose non-IP devices and app-managed packet attachments; none supplies the entire M002 enrollment/isolation/recovery proof automatically.
- **Source**: [Apple sample source](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [WWDC26](https://developer.apple.com/videos/play/wwdc2026/224/); [Virtio socket](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtiosocketdeviceconfiguration.json); [file-handle networking](https://developer.apple.com/tutorials/data/documentation/virtualization/vzfilehandlenetworkdeviceattachment.json); `.project/SYNTHESIS.md` D08; `.project/intent/INTENT.md` SC1–SC4, opened 2026-11-09.
- **Confidence**: medium
- **Why it matters here**: This is a comparison for the decider, not a selection. All remain app-based Apple Virtualization laboratories, never replacement production-domain VMs.

| Allowed variation for later consideration | Evidence-backed benefit | Migration/uncertainty cost and stop |
| --- | --- | --- |
| A. Small Swift app, ordinary per-clone disk files, no NIC, bounded non-IP agent/artifact channel if the selected macOS guest supports it | Fewer new storage-format APIs; explicit disconnected configuration; no host mounts required by the proposed channel | Full independent writable copies/staging may be expensive; guest non-IP endpoint support and independent enrollment bootstrap are unproved. Keep native execution blocked if channel fails; do not silently add NAT. |
| B. Same disconnected app/channel, macOS 27 DiskImageKit pinned read-only base plus independent per-clone overlays and complete auxiliary/identity/configuration closure | Official sample shows two simultaneous VMs, new identifiers, separate auxiliary files and layered writes | Requires actual selected Xcode/SDK 27 readiness and overlay compatibility/error handling; sample's NAT/audio and reset-all-overlays behavior are not safe acceptance defaults. Evidence retention and complete restore are additional work, not inherited from the sample. |
| C. Same app/complete base with a separately approved app-managed packet boundary, potentially strict SSH for code/results | Raw-frame attachment permits user-space mediation; SSH offers established host-key verification primitives | Largest networking/policy/bootstrap audit and native denial burden. Only after concrete connectivity consent and IPv4/IPv6 host/LAN/inbound negatives; no host firewall/root daemon, host-only/NAT shortcut or personal agent. Does not weaken the default disconnected requirement. |

## Finding: S17 — Pre-preparation engineering can prepare contracts, but not satisfy M002

- **Claim**: Approved INTENT C1–C4 permits research and nonprivileged development/tests without VM/account/service effects, while expressly reserving every native SC1–SC4 result for later preparation approval.
- **Source**: `.project/intent/INTENT.md:11,21–26,58–75,90–102`; `.project/ROADMAP.md` M002; `.project/research/DOCS-AUDIT.md` queue 1–3; `.project/research/evidence-codebase.md`; `App/Receipt.swift`, opened 2026-11-09.
- **Confidence**: high
- **Why it matters here**: Permitted future work can define typed configuration/approval/capacity/enrollment contracts, pure parsers and negative fixtures, clone/restore transaction state machines over disposable synthetic data, redaction/retention formats and explicitly blocked console presentation. It can cover stale runs/endpoints, equal names/wrong GUIDs, key replacement/replay, identity collision, missing closure files, interrupted restore preserving old results and capacity arithmetic without claiming a VM ran. The approved three archive-link fixes can be scoped separately without full-suite repeats. Such work must remain separate from actual VM allocations, image downloads/mounts/provisioning/boot, signing/consent mutation, services/accounts/Keychain/network/event changes or native suites. No such development or test was performed by this researcher, and none would complete a native criterion by itself.

## Assigned questions — answers

- Skutečný app runner launch/configuration/boot, ověřený enrollment/kanál, host/LAN/inbound IPv4/IPv6 odmítnutí, úplná obnova a podpisová kontinuita; příslušné podmínky před provisioningem; minimum image a peak workload disk/RAM/rezerva, nikoli vymyšlená GB alokace. → S01–S13, S15–S16 establish documented components and three in-boundary variations, not working lab acceptance. Apple supplies signed app/installer/configuration primitives, persistent Mac platform components, unique clone identity, no-NIC defaults, app-managed packets and optional port/console devices. Complete shutdown restore, independent trust bootstrap, actual macOS agent/artifact channel, current non-admin signed boot, dual-stack denial, retained results and measured resource envelope are still **empirically unverified/deferred**. No reliable ready-made macOS lab enrollment/attestation mechanism or workload-specific minimum/peak was found. Apple legal SLA index was opened and explicitly warns that applicable delivered terms may differ; attempted macOS 27/Xcode PDF reads failed in this reader. Thus applicable exact macOS/Xcode/sample/runner terms and acceptance remain **unconfirmed**, not legal clearance. These are pre-provisioning gates; there is no request to prepare now.
- Ověřit skutečnou připravenost nástrojů a host/guest verze v dovoleném prostoru před závislou prací. Samotná cesta nebo deployment target není důkaz a nedává oprávnění k instalaci. → S03/S14: **current readiness/version check unverified** under the static-only assignment. Record available historical observation separately (charter macOS 27.0.1 build 26A434 and selected Xcode path; audit references accepted M001 builds) from unknown current Xcode/Swift/SDK/onboarding/Virtualization support and nonexistent proven guest build. No new tool or project command ran. Public API availability is documented but is not installed-tool evidence. No installation, license acceptance or configuration mutation follows from this gap.
- Jakou neprivilegovanou práci lze bezpečně provést před pozdější přípravou při zachování úplných nativních kritérií M002? Žádný dílčí model/dokumentace nenahradí SC1–SC4. → S15/S17: pure model/schema/parser/policy/restore-retention logic with synthetic non-secret fixtures, proof-format and negative-test specifications, truthful blocked console wiring and the approved bounded doc-link fixes can be considered by planning. Later authorized isolated checks must exercise only those owned contracts, not rerun M001/task/project Verify as discovery. No native adapter execution, guest creation, host substitutes, signing mutation, account/service/permission/network/Keychain access or preparation prompt is authorized. M002 remains incomplete until actual approved lab evidence covers all four native criteria.

- Který přesně prověřitelný klientský transport/auth/decoder pro konkrétní typ existujícího VNC serveru umožní neprivilegovaný macOS provoz, ověřenou protistranu, bezpečné credentials a lokální adversariální testy bez VM? Porovnat dostupné strategie a migraci od syntetické SessionClient hranice; žádný engine dosud přijat není. → S19–S25 compare **A original Swift RFB3.8/Raw over an already available independently authenticated encrypted stream**, **B reviewed TigerVNC client-only C++/GnuTLS X509Plain bridge**, and **C only a remediated policy-constrained exact LibVNCClient source/C bridge**, with actual opened protocol/API/source/license/advisory citations in the source register. A has the smallest proposed decoder closure but no arbitrary VeNCrypt/Apple-extension compatibility; B has reusable core APIs but weak defaults, broad codecs/clipboard and a larger GPL/GnuTLS/codec bridge closure; C's current exact source has two observed Tight guards but release 0.9.15 remains blocked and pin/subtype/unsolicited-decoder policies still need remediation. No route is accepted/audited/tested end-to-end; no reliable evidence establishes a safe ready-to-use engine for the **still unspecified/unapproved actual server**. No Apple unsafe candidate is revived. Concrete profile/pin/credential-order/cancellation/negative-test inputs are available now; exact build/dependency/license/security closure and actual nonsecret adversarial receipts precede any account credentials. Target/profile/live permission and independent trust remain deferred separate checkpoints; no password requested and no contact attempted. SessionClient is actually in SyntheticRuntime.swift and cannot carry asynchronous frames/transport truth unchanged: add a product facade/contract while freezing M001 semantics and Safe graph (S19/S26).
- Jak dodat jeden skutečný produktový frontend s jasně odděleným demo/reálným adaptérem, normálním lokálním spuštěním bez admin práv a hodnotitelným přehledem/editorovým/relacovým UX; jak testovat reálné frames/input/fullscreen/reconnect a neukládat osobní obsah do důkazů? → S19/S26–S28 provide two additive migration options and one shared native overview/editor/AppKit viewport with explicit injected demo/real adapters, target IDs distinct from account GUIDs, honest unavailable system capabilities, actionable states, deduplicated generation-owned sessions and ordinary own-window input/fullscreen only. Separate product target and retained actual app/absolute launch path/normal Finder launch are still missing deliverables, not existing facts. UI-only actual-control/fixture tests do not wait for VM or live target; in-memory exact parser/auth tests are a separate transport gate. Later approved existing-server proof observes controlled nonsecret actual frames/input/fullscreen/reconnect without destructive recovery; it does not prove M003/M004. Disable automatic real-frame/credential capture and retain only allowlisted structural metadata by default; own-view `cacheDisplay` includes real descendants and is not privacy clearance. Scope source/build/link/artifact negatives explicitly and preserve M001/Laboratory contracts. S18 identifies old roadmap/synthesis conflicts for their owners; only higher approved C5/C6 changes the narrow order, not credentials or lab gates. No implementation, test/build/Verify, launch or native pass occurred in this supplement.
- Přesný Apple account-auth profil pro cílovou verzi macOS, neprivilegovaná same-host nativní integrace, bezpečné ověření endpointu a konkrétně schválené plochy, kryptografické důkazy před credentials, minimální source/bridge/codec/license closure a skutečné necredentialové negativní testy. Původní A/B/C ani script `connect` nejsou přijaté řešení. Nepodporovaný/nebezpečný profil se zastaví, nemění server. → S29–S38 and the opened C7 source register below compare three conditional in-process approaches: remediated RoyalVNCKit Swift adapter; remediated LibVNCClient C adapter; and a narrowly reimplemented/translated, independently reviewed Apple extended-auth/session-selection native slice using the pinned iShareScreen only as unsafe protocol-knowledge evidence. Royal/LibVNC implement legacy ARD credential exchange, not accepted endpoint authentication or separate-session selection; Royal has newly observed unsafe UTF-8 slot handling, None-first selection and clear TCP. The extended source contains SessionSelect cmd=2 but explicitly skips SRP M2 verification, retries a different auth method and can default to console sharing; it is blocked as-is, not a safe fallback. No reliable source found for a ready safe native same-host account/approved-surface binding implementation, accepted exact target profile, or Apple public embeddable attestation API in the checked sources. Actual target version/profile remains unknown. T006 is landed bounded inner-None/Raw work, not Apple auth. Retained T005 already supplies an async Product seam and shared renderer, but is dormant/unaccepted, rejects credentialRequest, lacks a separate surface-binding event and limits frames to 1024×768; reuse its frontend/authority patterns while legally reconciling missing real composition, dimensions and pre-display binding. Exact crypto/backend/bridge/decoder/license/artifact closure and actual non-account-secret negative receipts remain prerequisites, followed separately by exact host/account/service/trust/surface/effect approval and approved-content live observations. No tests, native security/runtime acceptance, engine choice or permission is inferred. Older assigned answers above remain historical; their unknown-generic-server/missing-Product statements are qualified by this C7 delta, not silently rewritten. Full lab/M003/M004 remain mandatory; D02/M2-D07/task ordering/profile conflicts go to their legal owners.

## Dead ends

- Apple Virtualization HTML index — fetched successfully but returned only a JS documentation title; not used as substantive API evidence. Resolved through `https://developer.apple.com/tutorials/data/documentation/virtualization.json`, whose topic links supplied canonical hyphenated paths.
- `https://developer.apple.com/tutorials/data/documentation/virtualization/running_macos_in_a_virtual_machine_on_apple_silicon.json` — 404; underscore path was wrong. Hyphenated sample JSON succeeded and contained actual code listings.
- Search `site.developer.apple.com Virtualization macOS guest virtio socket macOS 27 socketDevices` — found official socket configuration/sample/WWDC26 and secondary leads, not exact selected guest driver/runtime proof. Secondary how-to claims were not adopted. Public XNU `vsock.h` confirms ABI symbols only; it does not close guest transport availability/enrollment. Custom Virtio Linux examples cannot be relabelled macOS support.
- Search `site.apple.com/legal/sla macOS 27 license virtualization 2026` — found official macOS27.pdf and secondary legal summaries. `https://www.apple.com/legal/sla/docs/macOS27.pdf` and `https://www.apple.com/legal/sla/docs/xcode.pdf` fetches failed with `Unsupported fetched file content type: application/pdf`. Search excerpts are leads, not a completed terms review. No PDF claims are treated as checked clearance. The successfully opened [Apple SLA index](https://www.apple.com/legal/sla/) warns to verify applicable purchase/delivered terms before installation/use. Domain evidence owner may supply a successful primary representation; no acceptance was performed here.
- `https://raw.githubusercontent.com/apple-oss-distributions/OpenSSH/main/ssh_config` — 404. Used the opened upstream OpenBSD ssh_config manual instead; it is not a statement of the locally installed Apple SSH version.
- Official sample uses NAT, audio input and resettable overlays — useful implementation examples, not an M002 security configuration, resource allocation recommendation or proof-preserving restore implementation. No sample instructions to download/install/delete VM.bundle were followed.
- No current installed-tool/SDK header probe, free-space/peak-memory measure, VM image inspection, native signed launch or channel/network/restore test was permitted in this assignment. Null empirical results remain explicit; static settings, local receipt hashes and symbolic safety counters cannot fill them.

## C5/C6 supplement — 2026-11-12

Scope: research delta only. S01–S17, their original three answers and all preceding dead ends are preserved historical laboratory evidence, not re-researched or upgraded. Live search was independently confirmed with `LibVNCClient 0.9.15 security advisory 2025 2026 TLS certificate validation TigerVNC`; RFC 6143 and the primary sources below were successfully opened. Additional focused searches covered LibVNCClient 2026 advisories and TigerVNC client security. Public HTTP/source reads and narrow static local reads only; no shell, build/test/Verify/help/readiness/native probe, package resolution/install, clone, listener, target DNS/socket/connection, credentials/Keychain/home access, signing, consent, event injection, account/service/VM operation or archive edit. No processes were launched by this researcher. Parent owns discussion receipts, decisions, phase gates and status; only this report is edited.

Authority: current INTENT C5/C6/SC5–SC6/E11–E16/N5–N6, CHARTER § Korekce pořadí, RESEARCH.md assignments, current ROADMAP/SYNTHESIS, supplied brownfield map, AGENTS/WORKFLOW and installed researcher/template. Local citations resolve under `/Users/padded/padded-app`. Public `master` snapshots below are research observations, **not accepted dependencies**. GitHub commit endpoints were opened to resolve exact current source: [LibVNC](https://api.github.com/repos/LibVNC/libvncserver/commits/master) → `98aaee0560baa0332339b2ef464ea96ed9b9b28c` (2026-10-07), [TigerVNC](https://api.github.com/repos/TigerVNC/tigervnc/commits/master) → `d9e03b94695ac9c4062f0041d68b049a78600f1a` (2026-11-12). Neither source inspection nor current maintenance is an audit/test pass.

### Opened primary source register for the supplement

- **RFB**: [RFC 6143](https://www.rfc-editor.org/rfc/rfc6143.txt), especially §§6–7.7, 9 and copyright notice. [IETF TLP](https://trustee.ietf.org/documents/trust-legal-provisions/tlp-5/) was also opened: its applicability section says earlier RFCs retain the provisions applicable at publication; its corrected BSD naming must not be confused with a blanket new license for RFC 6143.
- **Apple TLS/trust**: [NWProtocolTLS.Options](https://developer.apple.com/tutorials/data/documentation/network/nwprotocoltls/options.json), [verify block](https://developer.apple.com/tutorials/data/documentation/security/sec_protocol_options_set_verify_block(_:_:_:).json), [create trust](https://developer.apple.com/tutorials/data/documentation/security/sectrustcreatewithcertificates(_:_:_:).json), [SSL hostname policy](https://developer.apple.com/tutorials/data/documentation/security/secpolicycreatessl(_:_:).json), [evaluate trust](https://developer.apple.com/tutorials/data/documentation/security/sectrustevaluatewitherror(_:_:).json), [keychain search control](https://developer.apple.com/tutorials/data/documentation/security/sectrustsetkeychains(_:_:).json), [explicit anchors](https://developer.apple.com/tutorials/data/documentation/security/sectrustsetanchorcertificates(_:_:).json), [anchor-only control](https://developer.apple.com/tutorials/data/documentation/security/sectrustsetanchorcertificatesonly(_:_:).json), [network-fetch control](https://developer.apple.com/tutorials/data/documentation/security/sectrustsetnetworkfetchallowed(_:_:).json).
- **Tiger** at `d9e03b94695ac9c4062f0041d68b049a78600f1a`: [CConnection.h](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/CConnection.h), [CConnection.cxx](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/CConnection.cxx), [SecurityClient](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/SecurityClient.cxx), [CSecurityTLS](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/CSecurityTLS.cxx), [CSecurityPlain](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/CSecurityPlain.cxx), [DecodeManager](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/DecodeManager.cxx), [client/library CMake](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/common/rfb/CMakeLists.txt), [top CMake](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/CMakeLists.txt), [GPL text](https://raw.githubusercontent.com/TigerVNC/tigervnc/d9e03b94695ac9c4062f0041d68b049a78600f1a/LICENCE.TXT). Also [official project](https://tigervnc.org/), [viewer manual](https://tigervnc.org/doc/vncviewer.html), [maintainer security release notices reproduced on oss-security](https://www.openwall.com/lists/oss-security/2026/03/26/7), [CVE-2026-34352 advisory](https://github.com/advisories/GHSA-4vj5-vh2w-8g5j). The [repository advisory API](https://api.github.com/repos/TigerVNC/tigervnc/security-advisories) returned an empty list; that is not evidence of absence of vulnerabilities.
- **LibVNC** at `98aaee0560baa0332339b2ef464ea96ed9b9b28c`: [Tight decoder](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/src/libvncclient/tight.c), [rfbclient dispatcher/auth/encodings](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/src/libvncclient/rfbclient.c), [client header](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/include/rfb/rfbclient.h), [OpenSSL TLS](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/src/libvncclient/tls_openssl.c), [GPL text](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/COPYING); [current CMake](https://raw.githubusercontent.com/LibVNC/libvncserver/master/CMakeLists.txt) opened separately (mutable, not a build pin); [released 0.9.15 Tight code](https://raw.githubusercontent.com/LibVNC/libvncserver/LibVNCServer-0.9.15/src/libvncclient/tight.c). Maintainer advisories [GHSA-jcc5-8wj4-7c58 / CVE-2026-44988](https://github.com/LibVNC/libvncserver/security/advisories/GHSA-jcc5-8wj4-7c58) and [GHSA-v9pm-47h4-jcq8 / CVE-2026-50538](https://github.com/LibVNC/libvncserver/security/advisories/GHSA-v9pm-47h4-jcq8).
- **AppKit**: [keyDown](https://developer.apple.com/tutorials/data/documentation/appkit/nsresponder/keydown(with:).json), [toggleFullScreen](https://developer.apple.com/tutorials/data/documentation/appkit/nswindow/togglefullscreen(_:).json), [own-view cacheDisplay](https://developer.apple.com/tutorials/data/documentation/appkit/nsview/cachedisplay(in:to:).json). [OpenSSH ssh_config](https://man.openbsd.org/ssh_config) was reopened for strict trust/agent boundaries only, not as a local installed-version check.

## Finding: S18 — Approved client-first correction conflicts with older scope, not with retained security gates

- **Claim**: CHARTER's approved 2026-11-12 correction and INTENT C6 explicitly allow SC5 UI and separately gated existing-server SC6 before VM; unchanged ROADMAP M002 still lists only the lab surface and excludes product session feasibility, while SYNTHESIS D02 exit/Walking skeleton still places real session work after the prepared lab.
- **Source**: `.project/CHARTER.md:106–115`; `.project/intent/INTENT.md:13,34–37,100–101,133–134`; `.project/ROADMAP.md:86–117`; `.project/SYNTHESIS.md:29–39,109–112`.
- **Confidence**: high
- **Why it matters here**: Deciding/roadmap owners must explicitly reconcile this scoped ordering/scope conflict before a new approved plan; this report neither rewrites decisions nor waives them. D02 exact closure/remediation/non-secret tests before credentials survive. SC1–SC4, M003 actual account/GUI/display/stream proof and M004 physical/system-key gates remain required; no VNC target/type has been approved.

## Finding: S19 — Actual SessionClient is a synchronous synthetic gate API, not a framebuffer transport interface

- **Claim**: There is no `Sources/DomainCore/SessionClient.swift`; `SessionClient` is declared inside `SyntheticRuntime.swift:59–64` with only `start(SyntheticAuthority)`, synchronous `verify(SyntheticGate, authority:) -> Bool`, parameterless `stop()` and `releaseDemoModifier(origin:) -> Bool`. It has no destination, asynchronous lifecycle, credential callback, received pixel buffer or ordinary input methods.
- **Source**: `Sources/DomainCore/SyntheticRuntime.swift:20–85,113–129`; `App/AppController.swift:5–32,56–87`; `App/MemoryBoundary.swift:4–25`; `App/Session.swift:8–29,71–82`; `App/Overview.swift:30–67`; `.project/research/evidence-codebase.md` architecture/boundary findings (historical baseline).
- **Confidence**: high
- **Why it matters here**: Merely substituting a network object for `MemoryBoundary` cannot deliver SC6 honestly: `SyntheticAuthority` GUID/challenge and fake gate advancement must never become real endpoint/GUI authentication. The new product seam needs typed connection ID, target ID/profile, generation, cancellation, asynchronous state/frames, bounded input and verified-peer credential request. Those are migration inputs, not implementation assignments.

Evidence-backed migration options: (A) add a separate product state/controller and asynchronous transport contract, with a demo adapter projecting synthetic snapshots and a real adapter projecting decoded frames into **one shared product viewport**; leave M001 runtime/renderer and its proof app intact. This minimizes interference with frozen semantics but adds mapping code. (B) introduce an additive product facade around reusable identity/generation/geometry concepts and host it in a new app target; preserve existing `SessionClient` and synthetic APIs rather than changing their meanings. This can reduce duplicated presentation/state logic but requires explicit regression boundaries. Neither permits wiring real I/O into `SyntheticRuntime.verify` or exposing a synthetic `gui` result as native witness proof. Product `ConnectionTargetID` must not be a fabricated macOS account GUID; identical labels do not merge targets. Worker decoding/network callbacks cross to MainActor only through owned generation-tagged value events, not synchronous I/O on MainActor.

## Finding: S20 — A minimal original RFB slice can avoid broad decoder dependencies but has a narrow compatibility contract

- **Claim**: RFC 6143 documents RFB 3.8 negotiation, fixed pixel formats, Raw rectangles, key/pointer events and client-requested updates; its VNC authentication is DES with an eight-character password limit and is explicitly cryptographically weak, not authenticated encryption of the session.
- **Source**: RFB register, §§6, 7.1–7.7, 9 and copyright/TLP applicability; Apple TLS register. No third-party implementation was copied or executed.
- **Confidence**: high
- **Confidence limits**: high for specified wire behavior; medium for proposed engineering fit
- **Why it matters here**: Strategy A is inspectable original Swift parsing/Raw rendering over a separately authenticated encrypted byte stream, not a complete VNC engine or new crypto implementation. It can be attacked with in-memory byte fixtures before any VM/server exists, but all implementation, interoperability, transport and negative evidence is still missing.

Possible bounded profile, **not a selected profile**: exact RFB 3.8; fixed validated 32-bpp true-color wire format; Raw only initially; explicit framebuffer pixel/byte/rectangle/message/name limits, checked multiplication/addition and incremental reads with time/resource bounds. Reject unsupported versions/security/encodings/extensions before dispatch; no automatic 3.3/weak-auth downgrade. Consume only explicitly bounded supported ancillary messages, never activate clipboard, file transfer, audio or server redirection; oversized/unknown messages fail closed. Demand-driven full then incremental updates; fixed remote dimensions and local scaling/overlay separation. `ClientInit` shared mode avoids requesting other viewers' disconnection, but actual server behavior remains unverified.

Compatibility is limited to an existing server that accepts this exact RFB/pixel/Raw/security profile and already exposes an approved authenticated outer transport. A TLS-from-first-byte endpoint is **not** ordinary RFB TCP or VeNCrypt's mid-handshake upgrade; Network TLS options alone do not implement that upgrade. A server offering only DES VncAuth, Apple ARD/type-30/alternate-login extensions, anonymous TLS, proprietary codecs or mandatory unimplemented extensions is unsupported until separately researched/remediated—not permission to enable server options or fall back. Raw has high bandwidth/copy cost and no established latency/quality result. An implementation based on public behavior avoids importing GPL engine code, but RFC extracted code notices, any copied/translated code, applicable SDK terms and actual source provenance still need review; this is not license clearance.

## Finding: S21 — Platform TLS offers trust controls, but defaults can search personal keychains and fetch network certificates

- **Claim**: Apple documents a TLS verification block and hostname-aware SSL policy; its trust evaluator may search the user's keychains and fetch missing certificates. `SecTrustSetKeychains` with an empty array disables keychain search, explicit anchors/anchor-only policy restrict roots, and `SecTrustSetNetworkFetchAllowed(false)` disables certificate network fetch for that evaluation.
- **Source**: Apple TLS/trust register, specifically `SecPolicyCreateSSL`, `SecTrustEvaluateWithError`, `SecTrustSetKeychains`, `SecTrustSetAnchorCertificatesOnly` and `SecTrustSetNetworkFetchAllowed`; OpenSSH register for the alternative strict-host-key primitive.
- **Confidence**: high
- **Confidence limits**: high for documented controls; medium for integration feasibility
- **Why it matters here**: Strategy A can use system TLS rather than invent encryption, with full independently provisioned nonsecret chain/expected hostname and, when required, an independently enrolled exact leaf/key continuity pin. Verification completion must fail until all approved checks pass; never implement an accept-all block, same-connection TOFU, wildcard target or certificate-error override. A bare SHA comparison without authenticated TLS possession is not a channel.

Per-profile closure must identify Network/Security APIs, platform OS/SDK build, trust inputs and pin algorithm/representation, protocol minimum/cipher policy, certificate validity/hostname/replacement/revocation behavior, and absence of personal keychain/certificate-fetch side effects. Proposed trust setup must be tested against the actual supported API/build; documented knobs are not proof of no personal access or full revocation semantics. If defaults cannot be confined, block that route. No DES/SRP/RSA/AES primitive implementation is proposed here; adding VncAuth would add a separately reviewed DES path and does not make it safe outside authenticated encryption.

An existing SSH service could alternatively provide an authenticated encrypted byte stream only with separately enrolled host key and an approved endpoint-to-VNC destination binding. Strict verification, isolated trust/config, no personal agent/keys, no agent forwarding and no unsolicited local listener are required. SSH host authentication proves the SSH server, not automatically the downstream VNC process/GUI. No SSH bridge implementation/dependency closure was audited here, so SSH is a conditional transport profile, not a fourth accepted engine or ready launch recipe.

## Finding: S22 — TigerVNC exposes reusable C++ client primitives, with significant policy and native-bridge work

- **Claim**: At checked Tiger SHA, `CConnection` accepts caller-owned streams/framebuffer and supplies credential/certificate/host-key callbacks plus key/pointer methods; `CSecurityTLS` uses GnuTLS hostname verification for X509 types, while anonymous TLS returns without peer verification. `SecurityClient` enables weak/anonymous alternatives by default, and `CConnection::updateEncodings` advertises multiple compiled codecs plus extended clipboard and other pseudo-encodings, not just a preferred Raw codec.
- **Source**: Tiger register: `CConnection.h`, `CConnection.cxx:243–320,1122–1177`, `SecurityClient.cxx:50–126`, `CSecurityTLS.cxx:173–178,240–343`, `CSecurityPlain.cxx:35–45`, `DecodeManager.cxx:95–168`, CMake and license files; official manual.
- **Confidence**: high
- **Confidence limits**: high for exact inspected behavior; medium for Swift/AppKit integration
- **Why it matters here**: Strategy B is a reviewed source-built client-only C++ core behind an Objective-C++/C ABI adapter into the same product renderer—not launching TigerVNC's FLTK viewer. It is plausible for a specifically approved TigerVNC/VeNCrypt X509Plain-capable server, but is not an accepted audited library and is not proof of Apple alternate-account sessions.

The exposed X509Plain stack orders TLS before username/password serialization; Plain or TLSPlain alone is not equivalent: Plain writes credentials into its current stream, and TLSPlain uses anonymous TLS. A route would need exact allowed security/subtype policy, independently approved trust/hostname plus continuity checking even when CA validation already succeeds, fail-closed callbacks without interactive trust override, no default config/history reads, no clipboard capabilities, and strict pre-decoder allowed-encoding enforcement (compiled support is not negotiated permission). `setPreferredEncoding(Raw)` is not an allowlist. Framebuffer ownership, C++ exception containment, decoder-thread lifetime, callback cancellation, key release and generation races need bridge evidence.

Closure/cost: GPL-2.0-or-later notices are present in inspected source; the opened GPL text does not restrict running, but translating/linking is not an escape from modification/conveying obligations. Actual personal-use/conveying facts and all file notices still require review. CMake exposes `core/rdr/rfb/rfbclient`, zlib/JPEG, GnuTLS and optional Nettle/Hogweed/auth/media paths; full viewer adds FLTK. Excluding viewer/server/H264/clipboard/auth paths must be demonstrated in exact compiled/linked closure, not assumed from intent. Versions, native artifact hashes, GnuTLS/transitive/codec terms and vulnerability review remain unclosed. Official Mac binaries show maintained platform work, not a reviewed embeddable Swift package or tested local build. Current SHA CMake says development `1.16.80`; no release-name-based acceptance follows.

The opened March 2026 maintainer notices warn that 1.16.1 omitted its announced security fix and 1.16.2 corrected **x0vncserver shared-memory permissions**. This is server-side evidence, not a finding against the embedded client, and emphatically not proof that a client version is globally safe. No complete current client advisory inventory/audit or exact-closure fuzz/sanitizer receipt was found. No installation/build was attempted.

## Finding: S23 — Current LibVNC source contains two specific Tight guards, while released 0.9.15 and policy defaults remain unsuitable

- **Claim**: Opened LibVNC SHA `98aaee…` `tight.c:232–235` checks Gradient maximum width and `349–352` rejects excess decompressed rows **before** `filterFn`; opened release-tag 0.9.15 code lacks those guards and checks total rows after writes. The two opened maintainer advisories still say “None known”/“None” for patched versions, despite these current source changes.
- **Source**: LibVNC register, exact current/released Tight source and both GHSA reports; current dispatcher/header/OpenSSL TLS/CMake/COPYING.
- **Confidence**: high
- **Confidence limits**: high for those exact source differences; low for overall candidate safety
- **Why it matters here**: Strategy C is only a conditional future audit of a precisely remediated source-built LibVNCClient C bridge. It does **not** revive the blocked released 0.9.15 or any unsafe pinned Apple fork as usable. Source-level presence of these guards answers a specific remediation observation; it is not a patched-release, full-decoder, transitive-closure or test-pass claim. Contradictory advisory status remains visible for the decider.

The C callback surface (`GetPassword`, `GetCredential`, `MallocFrameBuffer`, update callbacks and input APIs) is bridge-friendly. Costs remain material: selected crypto backend and TLS backend are separate CMake choices (OpenSSL/GnuTLS/Libgcrypt/built-in crypto), codec/SASL/LZO/JPEG/zlib closure, C ownership/copies/secret lifetime, logging/file/repeater/listener paths, and receive-side encoding authorization. Setting `encodingsString="raw"` changes advertised preferences, while `HandleRFBServerMessage` retains compiled Tight dispatch; this alone does not block unsolicited Tight. Disabling one build option is not a whole-parser audit.

Inspected OpenSSL path is not a strict pinning API as-is: `cert_verify_callback` returns success immediately on `preverify_ok`, and only consults the expected fingerprint/decision callback on verification failure. Therefore its expected fingerprint field does not require continuity against a different otherwise CA-valid leaf. VeNCrypt subtype selection includes anonymous/unencrypted alternatives, and top-level `SetClientAuthSchemes` does not itself prove subtype restriction. These are concrete policy gaps to remediate/test, not permission to pass a pin/allowlist and proceed. GPL source notices plus exact crypto/codec/transitive license obligations are unclosed; no built artifact exists in this investigation. Complete current auth/parser/decoder review, explicit security policy, secret cleanup, negative tests and exact build/link evidence are missing. If those cannot be supplied, this route remains blocked.

## Finding: S24 — No server profile is selected, so the useful comparison is conditional compatibility and audit burden

- **Claim**: Current INTENT explicitly leaves the live server/type unapproved; the three inspectable strategies above expose different documented stream/auth/decoder boundaries, and none supplies accepted code/artifact/dependency closure or native SC6 evidence now.
- **Source**: `.project/intent/INTENT.md:100–101,123–125`; CHARTER correction; RFB/Apple/Tiger/LibVNC registers and S20–S23.
- **Confidence**: high
- **Why it matters here**: Concrete planning inputs are possible before a live server is chosen, but a claim that any route connects securely to “any VNC server” is unsupported. The actual server software/version, existing enabled transport/auth/encoding profile, endpoint trust provenance and permitted effects remain a later target checkpoint, not a question requesting credentials now.

| Research option; no selection | Inspectable benefit / compatible existing profile | Migration, crypto/license cost and missing evidence |
| --- | --- | --- |
| A — original bounded Swift RFB 3.8/Raw + platform authenticated outer TLS | Small review surface; Foundation/Data + AppKit bitmap + Network/Security; existing approved TLS-from-first-byte RFB endpoint only, or separately reviewed already-available authenticated stream | New parser/transport implementation and adversarial coverage; no arbitrary VeNCrypt upgrade or Apple extension claim. No third-party codec/crypto engine needed for Raw, but platform/trust configuration and source/license provenance remain gates. No compatible live profile or implementation proven. |
| B — reviewed TigerVNC client-only C++ source behind native bridge | Existing GnuTLS VeNCrypt X509Plain-style server can avoid writing protocol/auth/codec stack from scratch; callback/framebuffer/input APIs are inspectable | Objective-C++/C bridge, worker/ownership and strict security/encoding/clipboard-policy changes; GPL plus exact GnuTLS/zlib/JPEG/native/transitive closure. No bridge build/audit/test/profile acceptance. Default security and encoding policies are not acceptable unchanged. |
| C — remediated, policy-constrained exact LibVNCClient source behind C bridge | Small C ABI, in-process callback credential path and framebuffer updates; compatible selected X509/VeNCrypt profile only after exact policy correction | Two observed Tight guards do not clear other decoder/auth paths; strict pin continuity/subtype/unsolicited-codec remediation required. GPL and multiple crypto/TLS/codec build closures. Released 0.9.15 remains blocked; no as-is library is usable/accepted here. |

All routes preserve an owned native product viewport and non-root execution design. None needs a root renderer/helper by the interfaces inspected; actual non-admin launch/permissions are still evidence to obtain. No recommendation of an engine is made: absent a real approved server profile and audit receipts, ranking interoperability success would invent facts. A smaller Raw route trades audit surface for limited compatibility/bandwidth; maintained C/C++ reuse trades implementation effort for larger foreign-code/dependency/policy review.

## Finding: S25 — Safe credential release and reconnect need an asynchronous generation-bound authority, not a green synthetic flag

- **Claim**: Existing runtime authority carries synthetic GUID/generation/challenge and releases a demo modifier only to the still-active authority; real Tiger/LibVNC credential callbacks exchange actual byte/string buffers, while RFB input messages can be sent independently once a connection exists.
- **Source**: `Sources/DomainCore/SyntheticRuntime.swift:42–85,131–139`; `App/MemoryBoundary.swift`; Tiger `CConnection.h`/`CSecurityPlain`; LibVNC `rfbclient.h`/TLS; RFC §§7.5.4–7.5.5; INTENT SC6/E14–E16/N6.
- **Confidence**: high
- **Why it matters here**: Product contract can reuse generation refusal principles without claiming synthetic proof equals native trust. Bind approved immutable target/profile/trust material, transport instance and generation before issuing a one-attempt credential request; recheck cancellation/current generation after asynchronous user entry and before serialization. Endpoint edits invalidate prior authority. New trust material never silently replaces old pins. DNS/name/port/display name or ServerInit desktop name is not peer identity.

Possible initial credential path is explicit per-attempt secure UI entry in memory, only after peer verification and transport closure approval; no persistence/Keychain integration is necessary to propose SC6. No password in editor models, Codable snapshots, URL/argv/environment, pasteboard, log/interpolation, diagnostics or proof files; no personal Keychain/agent lookup and no username/password chat prompt. Review Swift String/C++ string/C malloc copies, callback ownership and error/crash paths: `free`/scope exit is not a demonstrated zeroization guarantee. Required bounded synthetic-sentinel tests examine **actual** credential serialization/errors/artifacts, not just token counters; never dump packets/keys or generate a secret-bearing crash artifact to claim safety.

Connect/reconnect uses a fresh generation and fresh verified channel; idempotent Connect returns/focuses the owned session instead of duplicating it. Cancel/disconnect invalidates callbacks/queued frames/input, clears pressed state, and attempts remote releases only on the authenticated origin generation. Report undelivered releases; never replay them to a replacement connection. RFB disconnect is not logout/restart, but actual retained target work must later be observed rather than inferred from the RFC. SC6 may trust an explicitly approved existing desktop while lab-style account/GUI witness remains unproven; label it “existing VNC server,” never “verified Padded account domain.”

## Finding: S26 — A separate product app and shared frontend can deliver feedback without changing frozen proof targets

- **Claim**: Current overview is a scenario/control panel with hard-coded synthetic rows; `AppController` directly constructs MemoryBoundary/SyntheticRuntime and `SessionSurface` owns a synthetic-only view. The Xcode PaddedSynthetic target explicitly compiles M001 walkthrough/safety code; Laboratory Safe independently requires its exact source graph, forbids Network/Security/NSEvent and disallows native dependencies.
- **Source**: `App/Overview.swift:30–69`; `App/AppController.swift:5–32,43–87`; `App/Session.swift:8–29,43–82`; `PaddedSynthetic.xcodeproj/project.pbxproj:11–29`; `Laboratory/PaddedLaboratory.xcodeproj/project.pbxproj:25–58`; `Laboratory/Verification/safe_scope.py:14–24,57–107,128–132`; INTENT SC5/N5.
- **Confidence**: high
- **Why it matters here**: Additive separate product app target/source closure avoids turning the proof applications into network clients or weakening Safe's lexical rules. Do not add Network/Security/event code to Safe's reachable graph or globally loosen scanners. Existing sources provide patterns, not a product connection editor, real renderer, transport readiness or native security proof.

Frontend feasibility inputs: one SwiftUI overview/editor and one AppKit session host, selected adapter injected at composition root; a conspicuous Demo mode banner and separately selected “existing VNC server” mode share the same views. Empty/loading/connecting/verified/failed/disconnected states are visible with actionable causes and return navigation. Editor validates immutable target ID, explicit host/port, profile, expected nonsecret trust identity and limits without connecting on edit/launch. Secrets are absent from saved configuration; invalid targets cannot dispatch. Create/import/helper/task/file-sharing controls are unavailable with a reason, not working-looking system actions. Error text must not echo untrusted server strings/credentials verbatim. Sessions are keyed by target identity, not label; editor changes do not retarget an active session silently.

Stable launch is a missing deliverable, not a discovered existing product path: future evidence should retain the actual `.app`, executable hash, source/build closure and exact absolute path used by an ordinary user's Finder launch, without walkthrough flags, fixture injection, terminal environment, root installation or an external viewer. A repo-owned example **proposal** is `/Users/padded/padded-app/build/Product/Padded.app`; it does not exist by this research and no directory was created. The eventual approved path may differ, but must be retained/documented rather than an ephemeral test-only DerivedData artifact. Ordinary UI launch defaults to no unsolicited connection. Build/run instructions need actual target/toolchain evidence later; root SwiftPM `NativeSurfaceProbe` is not the app. Normal launch and relaunch with nonsecret configuration must be demonstrated separately from test launch. No signing/TCC/admin capability is inferred from unsigned proof targets.

## Finding: S27 — Own-window input/fullscreen APIs support an SC6 surface without claiming M004 system-key capture

- **Claim**: AppKit documents `NSResponder.keyDown` for events delivered to the receiver and `NSWindow.toggleFullScreen` for an owned window; current `SessionSurface` already waits for fullscreen delegate completion before synthetic presentation, but its “hold” control only issues model input.
- **Source**: AppKit keyDown/fullscreen register; `App/Session.swift:57–62,71–82,85–108`; `Sources/DomainCore/SyntheticRuntime.swift:88–109`; INTENT SC6 and CHARTER correction:115; ROADMAP M004:165–179.
- **Confidence**: high
- **Confidence limits**: high for interfaces/current source; medium for proposed native behavior
- **Why it matters here**: Product ordinary input can be scoped to its key session window/first-responder viewport using own-view key/up/modifier/mouse handling, with explicit focus/verified-generation gates. It must not request AX, global event monitors/taps, system-key suppression or permission workarounds. This is no guarantee that Command Space/system-reserved chords are delivered; those stay M004. Layout/IME/dead-key coverage must reflect the actually implemented supported mapping, not promise every layout.

Fullscreen and escape are local AppKit actions that must work when transport is dead. Keep window identity through reconnect; settle transitions before presenting the intended profile, map local points/backing pixels/received dimensions explicitly, and do not renegotiate remote size for local overlays. Test success/failure transitions, focus loss with held modifiers, close during connect, transport loss, rapid reconnect and delayed old-generation callbacks. Ordinary mouse/key delivery and actual server response need later controlled live evidence; model mapping and `performClick` do not certify physical keyboard capture, Spaces/hardware quality or M004 acceptance.

## Finding: S28 — Existing own-view evidence patterns need a privacy boundary before real frames enter the same renderer

- **Claim**: Laboratory own-view walkthrough invokes visible owned buttons via hit-testing/target-action, snapshots its own view subtree with `cacheDisplay`, and stores PNGs plus labels/control inventories; this method includes descendants and therefore would also record a real remote framebuffer or a credential editor if placed in that subtree.
- **Source**: `Laboratory/Tests/OwnView/OwnViewWalkthrough.swift:23–80`; `Laboratory/Verification/console.py:24–32,103–133,144–185`; `Laboratory/Verification/readiness.py:31–71,85–99`; AppKit cacheDisplay register; INTENT SC5–SC6/N6.
- **Confidence**: high
- **Why it matters here**: Own-view capture avoids whole-desktop acquisition but is **not** inherently privacy-safe once real frames arrive. Reuse bounded evidence ownership/readiness/source/link/timeout/red-control patterns, not the laboratory's automatic capture policy or native-security claims. UI-only tests can use the actual product views and deterministic demo adapter without a server, while real transport tests remain separately gated.

Evidence-layer inputs, none executed here:

1. **Deterministic UI-only**: same product overview/editor/session renderer, injected nonsecret fixture state and controlled scheduler/events; empty/invalid target with zero adapter start calls, two equal labels/different target IDs, double Connect, editing during connect, visible errors/return, demo labelling, fullscreen settlement/failure, reconnect and stale events. Exercise actual visible controls, retain only synthetic screenshots/allowlisted structural records. Include deliberately broken/refusing controls to ensure checks can fail. Own target-action proves wiring/rendering, not physical events or remote input delivery.
2. **Exact transport closure, isolated no-account-secret negatives before credentials**: in-memory stream fixtures through actual selected parser/auth/bridge, arbitrary read fragmentation/truncation, bounds/overflow/resource budgets, unsolicited codec/clipboard/extension, wrong/changed certificate/hostname/pin, allowed auth list reordered/stripped, anonymous/plain/downgrade refusal, malformed result, cancellation/timeouts and stale frames/credential callbacks. Include valid positive controls. Foreign-code routes need sanitizer/fuzz/ownership evidence for the compiled closure; source review or M001 PM-model receipts cannot substitute. Any later controlled local listener/TLS peer harness requires its own approved effect scope; none is authorized or started by this research. Peer-validation and credential-order/sentinel tests must exercise actual code, with an explicit distinction between nonsecret test sentinels and account credentials.
3. **Normal app launch**: independent retained actual product `.app` path/hash, non-admin user launch/relaunch and declared source/build/link/input/output scope showing no helper/accounts/services/ACL/VM APIs or unsolicited networking. Installed compiler/system frameworks are trusted dependencies, not enumerated whole-OS absence/security proof. Reuse readiness design only under later owned verification; do not rerun proven M001/task Verify or treat a source inventory as runtime absence.
4. **Separately approved live existing target**: record nonsecret server/profile/port, owner/test permission, independently enrolled peer identity, permitted authentication/input and explicitly approved nonpersonal display content before first DNS/contact. Show actual decoded controlled frame/pattern and supported dimensions, focused harmless input with visible controlled response, local fullscreen, disconnect/reconnect retaining a controlled marker, rejected auth/changed identity and loss during connecting where safely permitted. No server install/change, logout/restart or host account/service mutation. This is SC6 evidence only, not M003 GUI-domain identity or M004 physical proof.
5. **Privacy of retained evidence**: real mode defaults to no framebuffer/packet/input/key/credential screenshot or dump, including reconnect caches/error/crash paths. Secure entry and remote-view descendants are excluded from automatic capture; a separate fixture-only capture capability cannot be enabled accidentally by real mode. Live evidence uses allowlisted metadata (target alias, generation, approved profile, dimensions, state/result codes, timestamp, code/config hashes), not raw server names/text/key contents or content hashes asserted to be anonymization. Controlled live pixel checks may inspect approved synthetic content in memory; retaining pixels requires the independently approved nonsecret fixture profile. Sentinel artifact scans cover logs/stdout/stderr/diagnostics/config/receipts/images and error paths over the declared closure. No general guarantee about OS crash reporting or memory is inferred.

## Dead ends (C5/C6 supplement)

- `Sources/DomainCore/SessionClient.swift` and root `Library/` — supplied possible paths do not exist; narrow search/read found the real seam in `Sources/DomainCore/SyntheticRuntime.swift` and current laboratory reference code in `Laboratory/`. No broad home/original/archive search followed.
- LibVNC `src/libvncclient/rfbproto.c` public raw URL — 404; current dispatcher is `rfbclient.c`, opened at the exact SHA. No local clone/install needed.
- “Released/latest means safe” — rejected. Current LibVNC source contains two named guards but advisories' patched-version fields remain stale/contradictory; neither is whole-closure test evidence. Released 0.9.15 remains blocked. No testing of attack examples/advisory commands occurred.
- TigerVNC empty repository advisory API / Linux X.Org advisories — no complete client safety verdict follows. Opened actual x0vncserver advisory and maintainer correction concern server shared memory, not an AppKit client's decoder pass. Search leads without opened primary code were not promoted to claims.
- Raw preference / X509 fingerprint field / TLS label — insufficient policy. Tiger preferred encoding advertises other codecs and clipboard; LibVNC decoder dispatch can retain compiled codecs, its expected fingerprint is fallback after CA failure rather than mandatory continuity, and both libraries expose anonymous TLS. Those defaults cannot be used to bypass exact review/remediation.
- Generic Apple Network TLS as automatic VeNCrypt STARTTLS, or generic VNC as Apple alternate-account/GUID proof — no reliable implementation/compatibility evidence found. Unsupported profiles stop; no server reconfiguration, unsafe fork revival, console fallback or account-domain relabelling.
- Default platform trust as “no personal access/no extra network” — contradicted by opened Apple trust docs; explicit bounded trust configuration and later evidence are required. No trust API/Keychain probe was executed.
- UI-only screenshots or own-target-action as actual remote/physical evidence — retain as UI evidence only. Copying Laboratory's unrestricted own-view PNG path into real-mode product would capture remote/private descendants; no such code was changed or run.
- Applicable exact transitive license/artifact closure, approved existing server profile, independent live trust material, maintained-library security audit, native bridge build, real performance/keyboard layout and credential-artifact negatives remain **unverified**, not implicitly accepted because this comparison exists. No new engine selection, user approval, task assignment or running process results from this report.

## C7 Apple same-host supplement — 2026-11-16

Research-only delta; S01–S28 and all five earlier answers are preserved. Live public web-reading was independently confirmed by opening exact LibVNC `rfbclient.c`; live search then covered native Apple-auth clients and official Apple display-selection documentation. All primary URLs cited below were actually opened in this round, by webfetch or read-only HTTP fetch. Public source inspection is not runtime/security acceptance. No shell, Git, help/script/build/test/Verify, package resolution/install, account/config/Keychain/agent query, target probe/DNS/contact, listener/tunnel, signing/consent or VM operation ran. Only this output file is writable.

Authority: full INTENT including C8 approval of C7, CHARTER C7, RESEARCH final assignment, AGENTS/WORKFLOW, supplied settled codebase map, T005–T008 task contracts, T007 profile/reference reports and same-host-amendment. Program D02 and milestone M2-D07 were statically checked for conflicts. Retained Product was read only at `/Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/task/T005/Product` (hereafter **Retained Product**), never used as a working/execution root. The reference report, not a new original-script inspection, supplies script observations. Landed T001–T004/T006 are not negated by the older inspection baseline.

### Opened C7 primary source register

- **Apple behavior**: [Remote Desktop choose whose display](https://support.apple.com/guide/remote-desktop/choose-how-to-control-and-observe-apd4f46319e/mac); [current Mac Screen Sharing guide](https://support.apple.com/guide/mac-help/share-the-screen-of-another-mac-mh14066/mac). The first unsuccessful guessed account-login URL resolved to the guide index, not an account-auth API; only the substantive pages support behavior claims.
- **Royal provenance**: [main commit API](https://api.github.com/repos/royalapplications/royalvnc/commits/main) resolved `090b96eddeee183e9fec293c5cd881d302a4349d` (2026-09-21), and [exact tree](https://api.github.com/repos/royalapplications/royalvnc/git/trees/090b96eddeee183e9fec293c5cd881d302a4349d?recursive=1) supplied paths. This is an inspection pin, not an accepted dependency. Exact opened files: [README](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/README.md), [manifest](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Package.swift), [resolved pins](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Package.resolved), [MIT license](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/LICENSE).
- **Royal actual auth/transport**: [handshake](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/SDK/Connection/VNCConnection+Handshake.swift), [ARD parser](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/Protocol/SecurityTypes/AppleRemoteDesktop/ARDAuthentication.swift), [credential encryption](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/Protocol/SecurityTypes/AppleRemoteDesktop/ARDAuthenticationImpl.swift), [DH](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/Protocol/SecurityTypes/AppleRemoteDesktop/ARDDiffieHellmanKeyAgreement.swift), [clear TCP construction](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/Network/NWConnection+NetworkConnection.swift).
- **Royal bridge/decoder policy**: [connection](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/SDK/Connection/VNCConnection.swift), [delegate](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/SDK/Connection/VNCConnectionDelegate.swift), [receive](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/SDK/Connection/VNCConnection+Receive.swift), [settings](https://raw.githubusercontent.com/royalapplications/royalvnc/090b96eddeee183e9fec293c5cd881d302a4349d/Sources/RoyalVNCKit/SDK/Connection/Settings.swift); [exact CryptoSwift fork license](https://raw.githubusercontent.com/royalapplications/CryptoSwift/a59b4d91ebb22011656c830f874fe7152e183a57/LICENSE).
- **LibVNC exact observation pin, reopened**: [rfbclient.c / HandleARDAuth](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/src/libvncclient/rfbclient.c), [C header](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/include/rfb/rfbclient.h), [actual common OpenSSL crypto](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/src/common/crypto_openssl.c), [exact CMake](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/CMakeLists.txt), [GPL](https://raw.githubusercontent.com/LibVNC/libvncserver/98aaee0560baa0332339b2ef464ea96ed9b9b28c/COPYING). S23's earlier advisory findings remain historical; no new full advisory or decoder audit is claimed.
- **Unsafe extended-protocol knowledge, not an engine acceptance**: [exact Chapoly tree](https://api.github.com/repos/Chapoly1305/iShareScreen/git/trees/91c0409f7a2dc12d1671e7018fa11cb5296a35f4?recursive=1), [auth](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/auth.py), [negotiation](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py), [Apple messages](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/apple.py), [session](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/session.py), [dependency/license declaration](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/pyproject.toml), [AGPL text](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/LICENSE). Exact selected source regions, not upstream empirical assertions, ground findings below.

## Finding: S29 — Account login and desktop selection are separate even in Apple's own documented UX

- **Claim**: Apple's Remote Desktop guide explicitly distinguishes sharing the logged-in user's display from connecting to the authenticated user's virtual display; the current Screen Sharing guide describes another-Mac operation and Standard/High Performance modes, not an embeddable same-host client API.
- **Source**: Apple behavior register, opened 2026-11-16; `.project/build/T007-profile-gate.md:5–23`; INTENT C7/C8.
- **Confidence**: high
- **Why it matters here**: The supplied facts settle Apple built-in server, macOS-account login and same-host intent, but not the actual OS/build, offered auth mechanism, encryption or safe session selection. The guide's older ARD virtual-display wording and current Mac guide's HP-only adjustable virtual-display wording concern different products/features; neither establishes Standard alternate-account behavior on this exact target. No reliable same-host support/stream-attestation promise was found in these pages. Existing service permissions cannot be inferred or enabled for research.

## Finding: S30 — LibVNC's actual ARD implementation encrypts account fields but does not authenticate the server

- **Claim**: Exact `HandleARDAuth` reads server-provided generator/modulus/public key, computes DH then MD5, AES-128-ECB encrypts two 64-byte credential slots, writes ciphertext/public key and accepts `SecurityResult`; it performs no certificate, independently enrolled key or server-possession verification in that flow.
- **Source**: LibVNC register `rfbclient.c` functions `HandleARDAuth`, `FreeUserCredential`, `InitialiseRFBConnection`; `src/common/crypto_openssl.c`; CMake.
- **Confidence**: high
- **Why it matters here**: An arbitrary endpoint supplying those DH values can receive credential-derived bytes; “ARD supported” does not satisfy verification-before-credentials. The inspected flow also does not implement Apple SessionSelect cmd=2 or prove an account-specific surface. Shared ClientInit is only viewer-sharing policy. CMake can select Libgcrypt before OpenSSL for common crypto, independently of TLS selection; built-in fallback supplies SHA1/D3DES only, not a complete ARD crypto substitute. Closure must name the actual backend/version and group/public-key/randomness/length/error handling, not just the C library SHA. `random_bytes` in this OpenSSL wrapper ignores RAND_bytes' return value; credential stack buffers and derived secrets are not explicitly wiped by HandleARDAuth. These are review/remediation inputs, not tested exploit or blanket backend-security verdicts.

## Finding: S31 — A concrete Swift-native ARD candidate exists outside prior A/B/C, but its defaults violate this profile

- **Claim**: Exact RoyalVNCKit implements ARD DH/MD5/AES credential exchange, exposes async credential/framebuffer delegates, constructs Network.framework TCP with `tls: nil`, and its handshake prefers `.none` over ARD when both are offered.
- **Source**: Royal auth/transport and delegate register at `090b96e…`; especially `decideSecurityType`, `performARDAuthentication`, NWConnection initializer.
- **Confidence**: high
- **Why it matters here**: This is a concrete inspectable in-process Swift alternative, not an opaque binary or external viewer, but cannot be accepted unchanged. Its ARD DH exchange supplies neither independent peer proof nor post-login stream encryption/surface selection; adding TLS to a client does not make the existing Apple server speak TLS-from-first-byte. A reviewed authenticated transport/destination route would need already permitted compatible service topology and separate approval, not a new listener/tunnel or personal SSH fallback. No such route is proven here.

## Finding: S32 — Royal's credential packing has a byte-versus-character defect before any live integration

- **Claim**: Royal `ARDAuthenticationImpl` compares UTF-8 byte length against 63 but truncates using Swift character offset 63, then uses the resulting UTF-8 byte count for unchecked raw copies into fixed 64-byte slots and terminator indexes.
- **Source**: Royal credential encryption register, `Authentication.init(agreement:username:password:)`.
- **Confidence**: high
- **Why it matters here**: A shorter-than-63-character non-ASCII string exceeding 63 bytes can trap at the character offset; longer multibyte strings can still exceed the slot after “truncation,” causing overlap/out-of-bounds access. This is direct static code reasoning, not an executed reproduction or CVE. Account passwords must not be silently truncated or normalized into different credentials. Exact byte-boundary/Unicode/NUL handling and actual negative tests must precede usable secrets. The defect materially raises Swift-candidate remediation cost; Swift source alone is not memory-safety acceptance when it uses unsafe pointers.

## Finding: S33 — The inspected extended Apple source contains session selection, but explicitly omits server proof and has forbidden fallback

- **Claim**: Pinned Chapoly auth `_read_srp_result` discards M2 without verifying it; negotiation `_phase_auth` reconnects to try the other SRP/non-SRP method, and session-choice exception handling defaults to `share_console`, while `_phase_session_select` implements cmd=2 and accepts a received acknowledgement without independent display/stream identity proof.
- **Source**: Extended-protocol register `auth.py`, `negotiation.py` (`_phase_auth`, `_phase_session_select`, `connect_and_negotiate`), `session.py` post-auth key persistence.
- **Confidence**: high
- **Why it matters here**: Unlike legacy ARD-only engines, this source contains protocol knowledge relevant to the actual alternate-account goal, but remains blocked as-is. Its comment calling M2 verification “not security-critical” conflicts with the project's mandatory server-proof gate; source comments cannot waive it. It also documents two TCP connections for alternate selection, making fresh connection/credential/binding authority essential. Its source-level SRP profile assertions (4096/SHA512/PBKDF2, RSA1 envelope and later enc1103 AES-CBC) are reverse-engineering claims, not checked Apple guarantees for the unknown target. Recorder/key-export, auth/console fallback and automatic media/network behavior cannot be imported. No reviewed native SRP implementation, complete message-integrity argument, verified M2 transcript mapping or acceptable independently enrolled bootstrap is supplied by this code review.

## Finding: S34 — Three concrete native approaches trade different engineering costs, with the same unresolved safety blockers

- **Claim**: Opened Royal, LibVNC and extended Apple implementations expose different reusable components, but none provides an accepted end-to-end native same-host account-login plus approved-surface binding closure.
- **Source**: C7 primary register; T007 profile/reference; INTENT SC6/C7; retained Product interfaces in S35–S37.
- **Confidence**: medium
- **Why it matters here**: The table compares plausible integration work, not ready-safe engines or a decision. A/B/C from the generic-server supplement are not exhaustive, and their conditional compatibility is not Apple compatibility.

| Concrete in-process approach; none selected | Reuse and bridge into the same Product frontend | Crypto/server-proof/session closure | Decoder/license/build burden and stop |
| --- | --- | --- | --- |
| **Swift RoyalVNCKit source adapter**, precisely remediated at inspection pin `090b96e…` | Swift delegate adapter can copy framebuffer regions into owned packed BGRA events and map ordinary key/pointer calls; do not embed Royal's ready-made NSView/input interception as a second renderer. Avoids a C++ ABI bridge but still has native C/dependency and Swift concurrency/lifetime boundaries. | Legacy ARD implementation only in inspected handshake; None-first policy, raw TCP and S32 packing require repair. No demonstrated modern Apple session-selection/server-proof path. Separate secure endpoint/transport and actual approved-surface proof remain missing. | Manifest tools 6.0/language mode 5, macOS11 metadata; dynamic SDK plus RoyalVNCKitC/D3DES/system zlib and CryptoSwift fork. Broad compiled codecs/extensions and clipboard parsing require pre-dispatch policy. No built hashes, closed exact transitive audit or local tool readiness. MIT top-level is not dependency clearance. |
| **Remediated LibVNCClient source C adapter**, exact observation `98aaee…`, not released 0.9.15 | C callbacks and malloc framebuffer are direct bridge points; `rfbClientSetClientData` can hold generation-owned context. Convert/copy frames, confine callback lifetimes and keep sync credential callback off MainActor; pre-gated per-attempt borrowing requires reviewed async-to-sync coordination, not blocking UI. | ARD credential crypto exists (S30), but does not solve peer authentication, encrypted whole session or alternate GUI selection. Would require a separately reviewed compatible authenticated route and/or significant Apple extension work; no account-success heuristic can substitute. | GPL-2.0-or-later source; actual OpenSSL/Libgcrypt plus selected TLS/codec/transitive notices, versions and patches. Larger C parser/decoder audit, sanitizer/fuzz/ownership evidence and S23 policy/remediation remain. Raw preference does not eliminate compiled unsolicited decoders. No native build/audit pass. |
| **Narrow native Swift Apple extended-protocol slice**, original implementation of checked behavior or licensed translation of reviewed portions of pinned iShareScreen | New ProductTransport worker/state machine; retain ProductCore/view lifetime and BGRA presentation. This is native source work, not embedding Python, launching a proxy/viewer or retaining the Python/browser/media frontend. Protocol source is knowledge evidence only. | The only compared source with explicit alternate-session cmd=2, but S33 blocks reuse unchanged. Requires independently reviewed real crypto implementation/backend, correct server-proof/M2 and transcript checks, no weaker retry, explicit encrypted credential sequencing, and current-surface binding before publication. No invented CryptoKit SRP API or “implement M2 later.” | Potentially smaller Standard/Raw decoder closure **only if actual Apple profile supports it**, not proven. Extended enc1103/media may instead require new framing/encryption/codec work; HP/UDP/HEVC closure is substantially larger and not implicitly necessary or approved. Source-derived translation retains AGPL provenance/obligations; original-code claim needs honest provenance, not a relabelled translation. No parser/auth/backend/artifact/license closure exists for the proposed native slice. |

Royal dependency evidence is unusually concrete: checked Package.resolved pins CryptoSwift fork `a59b4d91ebb22011656c830f874fe7152e183a57` and Cstb `a47f4ecf3a139ac2f53ed27a984853c9f98097f1`/1.0.6, while manifest requests a moving CryptoSwift branch. Cstb's image product is conditionally selected for Linux/Windows/Android, not macOS, but the resolver/source closure still needs explicit treatment; no package resolution ran. Exact opened CryptoSwift license requires origin acknowledgement, marked alterations and notice retention, not merely “MIT.” D3DES/public-domain and zlib credits are README claims requiring actual included-source/OS-library review. iShareScreen's full manifest includes Python crypto, keyring, browser servers, clipboard, audio, PyAV and VideoToolbox bridges; excluding those from a new native slice must be demonstrated, not inferred from calling it minimal. Personal-only use does not settle copying/modification/conveying or future licensing facts. No licensing choice or acceptance is made.

## Finding: S35 — Retained Product already has the correct additive seam, but not an account-auth composition

- **Claim**: Retained Product exports async ProductSessionTransport and borrowed ProductCredentialProvider, uses one ProductController/shared viewport, selects DemoTransport versus UnavailableTransport at composition, and currently rejects every credentialRequest event.
- **Source**: **Retained Product** `Sources/ProductCore/Wire.swift:3–15,96–154,230–245`, `CredentialScope.swift:3–37`, `Controller.swift:29–55,71–99,151–176`, `App/SharedViews.swift:7–17`; T005 Log:78–86; `.project/tasks/T006-exact-offline-rfb.md:24–37,59–69`.
- **Confidence**: high
- **Why it matters here**: Earlier S19/S26's “missing product” describes historical research, not today's retained draft. None of these approaches requires replacing its overview/editor/window with a new app or mutating M001/Laboratory. Real adapter composition, per-attempt account credential representation/secure entry, policy-backed peer validation and new session binding remain missing; provider bytes are not a defined username/password tuple by themselves. References in JSON do not grant approval. T005 is dormant and unaccepted pending genuine parent launch evidence/authoritative Verify; this static inspection neither lands it nor reuses old acceptance for changed C7 requirements. Landed T006's real bounded parser is valuable evidence but has no Apple auth and must not be fed a changed handshake pretending its old tests cover it.

## Finding: S36 — Retained frontend limits are smaller than T006 and cannot silently carry typical native desktops

- **Claim**: Retained Product `OwnedFrame` and connected event validation cap geometry at 1024×768; its strict JSON/mailbox input caps are 6,000,000 bytes and frames travel as base64, while landed RestrictedRFB permits dimensions up to 4096 with a 4,194,304-pixel total ceiling.
- **Source**: **Retained Product** `Sources/ProductCore/Wire.swift:21–24,156–203`; `Controller.swift:4–26`; current `Product/Protocol/Sources/RestrictedRFB/RestrictedRFB.swift:15–25,50–62`; T006 contract.
- **Confidence**: high
- **Why it matters here**: This is an actual migration constraint common to all candidate engines, not an assumed transport-library defect. A 16,777,216-byte maximal T006 framebuffer becomes 22,369,624 base64 characters before JSON overhead and cannot cross this retained seam. The charter's historical 2940×1912 observation is also outside T006's total pixel budget and is not current target geometry. Owners must reconcile accepted bounded geometry/profile and memory/work budgets or approve an explicit interface/limit change; silent downscale, truncation or remote resize is not quality preservation or permission to alter the server. Same renderer remains reusable; raw/base64/copy/backpressure costs are unmeasured. No giant allocation, benchmark or test ran.

## Finding: S37 — Peer verification alone currently opens Product presentation, so C7 requires a separately enforced surface gate

- **Claim**: Retained Controller sets `verified=true` on peerVerified, accepts connected on matching profile, and then accepts matching-geometry frames; product-wire-v1 contains no explicit approved-surface verification event or attestation payload.
- **Source**: **Retained Product** `Controller.swift:50–55,151–170`; `Wire.swift:165–203`; INTENT SC6 clarification/E17–E18/N7; program SYNTHESIS D03.
- **Confidence**: high
- **Why it matters here**: A correct adapter can withhold connected/frame/input until independently proven current approved-surface binding, but existing event semantics do not themselves prove that happened. Legal owners must specify whether adapter-internal enforcement and a hash-bound evidence reference suffice or an additive authority/event contract is needed; research cannot change frozen ProductCore semantics. Never reinterpret peerVerified as both endpoint and GUI proof, show a first frame for a human to identify, type credentials into an unknown desktop, or treat cmd=2 acknowledgement/username/ServerInit name as stream binding. No reliable complete binding mechanism was found in the compared sources. Even the small C7 experiment stays blocked without it; full M003 adversarial GUID/GUI/display/stream acceptance remains later and is not waived.

## Finding: S38 — C7 changes the dependent work's legal contract, not its effect permissions or proof standard

- **Claim**: INTENT C8/CHARTER C7 approve early bounded Apple same-host research/experiment ordering, while current D02 still schedules Apple work after native lab and T007's route/profile schema admits only A/B/C; T008 lacks C7's explicit current approved-surface gate.
- **Source**: `.project/intent/INTENT.md:135–147,37–41,96–110`; `.project/CHARTER.md:117–125`; `.project/SYNTHESIS.md:29–47`; `.project/research/SYNTHESIS.md` M2-D07; `.project/tasks/T007-reviewed-transport-closure.md:34–43,51`; `.project/tasks/T008-existing-server-acceptance.md:24–32,48–52`; supplied profile/reference/amendment reports.
- **Confidence**: high
- **Why it matters here**: These are conflicts for deciding/program/roadmap/planning owners before replacement-plan approval, not research authority to pick a fourth route or hand-edit settled gates. Historical “proposal/not approved” prose in the amendment and INTENT is superseded for scope by explicit C8 approval, not live permission. Existing C5/C6 generic exception does not by itself express C7. No host/account/service/version, nonpersonal trust bootstrap, new process/listener/tunnel topology or permitted auth/surface/input content is approved.

Evidence requirements for the legal owners, **none executed here**:

1. Freeze the actual selected source/patch/backend/transitive/OS/SDK/artifact/link and license closure; enumerate required and intentionally unreachable auth/codec/clipboard/key-export paths. A source SHA/README feature is not that closure.
2. Before usable account credentials, actual selected-code non-account-secret tests must cover malformed/oversized DH/group/public values and bounded work, byte/Unicode/NUL slots (S32), auth-list stripping/reordering/None/weak fallback, changed independent trust, missing/wrong/replayed M2 where SRP applies, rejected/downgraded session selection, encrypted record corruption/replay/truncation and actual crypto failure. Include valid positive controls; mocks cannot prove server possession or crypto integrity. Password-derived responses count as sensitive, not only plaintext password bytes.
3. Actual chosen parser/bridge receives fragmented/truncated/oversized/unsolicited encodings and extensions with pre-dispatch rejection; compiled mutations, relevant decoder advisory controls, fuzz/sanitizer/foreign lifetime evidence and cancellation/reconnect/late-credential races must exercise that implementation. T006 receipts do not cover Royal, LibVNC or translated Apple code. Listener/peer harness effects, if required, need their own separate approval before execution.
4. Define and prove the actual current approved-surface binding before releasing any frame or input; wrong console/account/port, replay, reconnect and late callbacks must remain hidden/blocked. A witness design merely reporting a GUID or a successful auth/session-command code is insufficient; no ready trustworthy implementation is claimed. If a new witness/process would be needed, it has no permission from public research.
5. Only after exact closure/nonsecret evidence and separate effect approval may the genuine same-host account/surface experiment run with approved nonsensitive content. Preserve real-mode capture denial and borrowed-secret confinement across callbacks, error and retirement paths. No probe/contact now; no server changes, TOFU, personal Keychain/agent, external launcher, clipboard password or console fallback. Source review cannot satisfy native SC6, lab SC1–SC4, full M003 or physical M004.

## Dead ends (C7 supplement)

- `src/libvncclient/rfbproto.c` again returned 404; actual dispatcher is `rfbclient.c`. A guessed `src/libvncclient/crypto_openssl.c` also returned 404; exact CMake resolved `src/common/crypto_openssl.c`, successfully opened. Failed paths are not evidence of missing auth.
- Apple guessed account-login page resolved to a general guide; followed substantive display-selection guide instead. Apple UI documentation is not an embedding SDK, same-host compatibility guarantee or cryptographic surface-proof specification.
- Search results for Rust vnc-rs, community protocol notes and personal custom-client fallback recipes were leads only, not accepted source evidence or routes. No need to broaden the comparison beyond the three source-grounded native approaches; no community fallback was imported.
- Royal's Swift/MIT/ARD labels did not close safety: opened source revealed clear TCP, None-first auth, broad decoders and unsafe credential byte packing. Its source-native character does not clear foreign dependencies or eliminate unsafe pointers.
- iShareScreen's existing alternate-session code is not permission to run/translate it unchanged. Missing M2 verification, auth retry, console fallback and key-export paths remain blockers despite protocol-knowledge value. No public proof API or correct replacement cryptography was invented.
- Actual Apple version/profile, standard-account permission, same-host interoperability, independent endpoint/surface trust, compiled native bridge, backend/license closure, decoder/credential/stream negative receipts and performance remain unknown/unexercised. No approved target/effect, native test pass, T005 acceptance, engine selection or program reconciliation follows from this report.

## C9 Apple same-host view-only supplement — 2026-11-21

Scope: `M002/active/recovery-e7972e55/research-c9`. Only the existing Apple
account-auth assignment reopens, and only for the C9 preview delta. Two
routes checked: OS-provided identity for the actual loopback connection,
and Apple's documented managed Screen Sharing interface. Sources were read
only; no live service/contact, accounts or credentials, capture, builds or
tests, third-party execution, listener/tunnel, or permission/configuration
changes. The installed headers cited below are relative to
`/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk`
(`SDKSettings.json`: `macosx27.2`); the pinned public XNU source is not
asserted to be the kernel source of the installed 26B131 build.

## Finding: S39 — UNIX-domain peer options do not attest the TCP loopback peer

- **Claim**: In the checked public XNU source, `LOCAL_PEERTOKEN` is handled against a connected UNIX-domain peer by `uipc_ctloutput`; IPv4 and IPv6 TCP install `tcp_ctloutput` instead. The installed SDK describes `SOL_LOCAL` as local-domain and its public `tcp_connection_info` exposes TCP state/statistics, not a peer audit token.
- **Source**: Installed `usr/include/sys/un.h:73–93` and `usr/include/netinet/tcp.h:242–295`; Apple XNU `f6217f891ac0bb64f3d375211650a4c1ff8ca1ea` ([UNIX dispatch](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/kern/uipc_proto.c#L75-L101), [peer token](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/kern/uipc_usrreq.c#L900-L920), [IPv4 TCP](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/netinet/in_proto.c#L142-L152), [IPv6 TCP](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/netinet6/in6_proto.c#L189-L204)); [Apple `getpeereid(3)`](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man3/getpeereid.3.html).
- **Confidence**: high
- **Why it matters here**: `localhost` does not make a TCP connection UNIX-domain IPC. These declarations do not supply pre-response identity on the existing TCP Screen Sharing stream. That is narrower than claiming macOS has no way to identify a TCP peer.

## Finding: S40 — Process/socket inspection is not an unprivileged cross-user peer proof

- **Claim**: The checked XNU `PROC_PIDFDSOCKETINFO` path invokes `proc_security_policy` with `CHECK_SAME_USER` before returning socket information; that policy denies differing UIDs absent `PRIV_GLOBAL_PROC_INFO`. The checked FD-list route is also subject to the same-user policy.
- **Source**: Apple XNU `f6217f891ac0bb64f3d375211650a4c1ff8ca1ea` [`proc_info.c` FD list](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/kern/proc_info.c#L2196-L2221), [socket information](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/kern/proc_info.c#L2858-L2894), [policy](https://github.com/apple-oss-distributions/xnu/blob/f6217f891ac0bb64f3d375211650a4c1ff8ca1ea/bsd/kern/proc_info.c#L3161-L3202).
- **Confidence**: high
- **Why it matters here**: Matching a process/socket snapshot is not a supported substitute for binding the actual connection before a sensitive response. The checked alternative cannot assume cross-user access for a standard Padded process, and neither a snapshot nor an on-disk signature proves who handles that stream throughout its lifetime. This is a source observation, not inspection of the live daemon's effective identity or access policy.

## Finding: S41 — Apple's audited XPC sender identity applies to the XPC message

- **Claim**: The macOS 27.2 SDK's `SecCodeCreateWithXPCMessage` uses the audit token associated with a received XPC message, and declares an error for a message without an associated XPC connection.
- **Source**: Installed `System/Library/Frameworks/Security.framework/Headers/SecCode.h:192–211`; SHA-256 `293ccef2de6c872a4f5a4862a74bf96a9ade0f897f898813cd33e8e1d00459c4`.
- **Confidence**: high
- **Why it matters here**: This is a concrete app-facing identity API, but no checked Apple interface supplies an XPC assertion joining that identity to Padded's already connected TCP stream. It cannot be used as evidence of the TCP peer or of authenticated Apple records.

## Finding: S42 — Apple's public managed Screen Sharing schema configures connections, not an embedded trust-and-frame interface

- **Claim**: Apple's `Release-v27.2` Screen Sharing connection declaration exposes a group-scoped connection UUID, display name, host, optional TCP port, virtual display configuration and optional username/password asset reference. The companion group and host schemas expose membership, display/UDP settings and file transfer/high-performance policy, not a peer pin, per-connection alternate-session acceptance, record-authentication receipt or decoder callback.
- **Source**: Apple `device-management` `9e7fdbe23990b2551c4b29b39bc8b0de956805eb` ([connection](https://github.com/apple/device-management/blob/9e7fdbe23990b2551c4b29b39bc8b0de956805eb/declarative/declarations/configurations/screensharing.connection.yaml#L25-L70), [group](https://github.com/apple/device-management/blob/9e7fdbe23990b2551c4b29b39bc8b0de956805eb/declarative/declarations/configurations/screensharing.connection.group.yaml#L25-L47), [host settings](https://github.com/apple/device-management/blob/9e7fdbe23990b2551c4b29b39bc8b0de956805eb/declarative/declarations/configurations/screensharing.host.settings.yaml#L23-L63)); [Apple Developer declaration](https://developer.apple.com/tutorials/data/documentation/devicemanagement/screensharingconnection.json); [Apple Platform Deployment overview](https://support.apple.com/en-us/guide/deployment/dep26ac077b3/web).
- **Confidence**: high
- **Why it matters here**: `ConnectionUUID` is a configuration identifier, not a server identity, and choosing one or two virtual displays is not an observed response accepting an alternate account session. The checked management surface does not give an in-app client the trust, verified records, selection result or bounded receive path required by C9. This does not describe the first-party client's internal security and does not propose applying a declaration.

## Finding: S43 — A Network.framework read cap bounds a callback, not an Apple receiver

- **Claim**: The SDK declares a `maximum_length` for each `nw_connection_receive` call, specifies that TCP has a stream-wide context, and documents that data can accompany errors. The API does not declare Apple record or framebuffer boundaries.
- **Source**: Installed `System/Library/Frameworks/Network.framework/Headers/connection.h:328–410`; SHA-256 `133b5ab70b01c760bd83063e81a0293eecc23b6b8728512c8a4aa54e76b9a328`.
- **Confidence**: high
- **Why it matters here**: This is a local I/O size cap, not proof of authenticated record framing, authenticated acceptance, or bounded accumulation, decode and allocation. Neither checked route supplies a receiver closure for the selected 26B131 stream. The settled synthetic model is not a substitute.

### Qualification of the existing Apple answer

The older “actual target version/profile remains unknown” now splits:
[retained static inventory](../build/T007-macos-26B131-offline-check.md)
identifies macOS **27.2.1 (26B131)** and on-disk Apple components, but the
actual negotiated/configured profile and service availability are not
established. Existing crypto imports are not proof of the server's
authenticated transcript, integrity coverage, or client verification;
[retained selection comparisons](../build/T007-session-result-crosscheck.md)
give structural leads, not a trusted result for that build. C9 removes only
automatic desktop-identity proof **before display in the isolated preview**.
It does not remove the requirement to receive explicit alternate-session
acceptance on that same authenticated connection, or to ensure every
potentially returned desktop is approved and non-sensitive. Production
SC6 and later acceptance remain unchanged.

**C9 delta result: no reliable source found for a qualifying route in the
sources checked; not an impossibility claim.** The missing evidence is a
version-matched, independently grounded non-account-secret reference and
reviewable client closure for one exact 26B131 profile joining (1)
independently anchored identity of the actual peer before any sensitive
response; (2) verified server proof and authenticated coverage of accepted
records; (3) an explicit alternate-session grant on that same authenticated
connection, with ambiguity, denial and loss failing closed; and (4) a
receiver bounded through record accumulation and frame decoding, with no
secondary channels and with actual noncredential positive/negative
evidence. No credential/effect checkpoint, dependency selection or
implementation follows from this supplement. If a profile is later
substantiated, [the approved demo scope](../build/T007-vnc-demo-scope.md)
still requires a separately approved, time-bounded, view-only experiment
with no fallback, automatic reconnect, input or capture.

### Dead ends (C9 supplement)

- UNIX peer credentials, process FD inspection, and XPC sender checks did not establish a supported binding to the existing TCP peer (S39–S41); no extra topology or privileges are proposed.
- The managed `ScreenSharingConnection` name suggested a possible client interface; the pinned declarations are configuration objects, not a transport/receive API (S42). No conclusion about unexamined interfaces follows.

## C10 production SC6 listener-preflight supplement — 2026-11-23

Scope: `M002/active/recovery-fecb8429/research-c10`. Only the sixth canonical
answer (Apple account-auth) is supplemented. [Approved INTENT C10](../intent/INTENT.md#corrections)
and [CHARTER C10](../CHARTER.md#korekce-c10--kontrola-místního-vnc-listeneru-pro-sc6)
replace only the production same-host proof of the receiving process on each TCP
connection. C9 keeps its independent peer gate and isolated view-only exception.
Program D02 and ROADMAP M002 § Scope/U5 and the milestone M2-D08 still describe
the old production peer requirement; their owners must reconcile that narrow
conflict before replacement planning. No change to later milestones.
Source checks were public documentation and offline OS metadata, installed
manpages/plist/SDK and static cache reads only. `sw_vers` independently
reported 27.2.1 (26B131). No fresh launchd or socket-state query, Screen
Sharing process invocation/contact, credentials, capture, configuration change,
build/test, tunnel, listener, Apple outreach or VM.

## Finding: S44 — The installed Apple job declares a passive stream service by alias, not a live bound address

- **Claim**: The installed Apple `com.apple.screensharing` job plist names `screensharingd` and a `Sockets.Listener` with `SockServiceName=vnc-server`, omitting socket type, passive flag, protocol, node and family. The installed manual specifies defaults of stream and passive/listen and describes these keys as address-resolution inputs. The local service table lists that alias for both TCP and UDP 5900; the stream socket context matters.
- **Source**: Installed `/System/Library/LaunchDaemons/com.apple.screensharing.plist:5–36`, `/usr/share/man/man5/launchd.plist.5:684–732`, `/etc/services:11527–11528`; [Apple's port reference](https://support.apple.com/guide/remote-desktop/tcp-and-udp-port-reference-apd0c903fec/mac) also lists TCP 5900 for control/observe (not an exact-build binding receipt).
- **Confidence**: high
- **Why it matters here**: A parser cannot infer a live socket, configured account access, protocol from the alias alone, or address-family/loopback reachability from this plist, its `Disabled` default, PID or Bonjour name. Use the installed declaration and local TCP mapping only to corroborate the exact job's active listener report; never as alternate positives.

## Finding: S45 — The 26B131 launchd diagnostic is a build-specific preflight candidate, not an API or socket-peer receipt

- **Claim**: Installed `launchctl(1)` explicitly says `print` output is not an API and can change without warning. The checked SDK `launch_activate_socket` returns descriptors for the caller's own job only, not an observer API for Apple Screen Sharing.
- **Source**: Installed `/usr/share/man/man1/launchctl.1:261–284,676–684`; macOS 27.2 SDK `usr/include/launch.h:164–197`; `/usr/share/man/man1/dscacheutil.1:32–39,60–74`; `/usr/share/man/man8/lsof.8` SECURITY; S40 for the checked XNU cross-user policy.
- **Confidence**: high
- **Why it matters here**: The parent previously observed `/bin/launchctl print system/com.apple.screensharing` without elevation returning a `Listener` with `active=1`, `passive=1`, `service name=vnc-server` and separately `state=running`, `screensharingd` PID 5247 (root); a local services lookup mapped the alias to TCP 5900 and unprivileged `lsof` returned no socket. Those are supplied historical observations, not re-run here, not an independently checked raw fixture and not a guarantee for every standard app context. `lsof` absence does not contradict the launchd report and cannot be used as proof of absence; `print-disabled`, job state and checking a plist or alias alone cannot be used as positives.

**Bounded 26B131 preflight to validate offline.** The candidate standard-user
observation is `/bin/launchctl print system/com.apple.screensharing`, with
literal arguments, no shell or escalation in the product. Parse a single
unambiguous positive report for that exact system job and its named
`Listener`; require active/passive evidence and corroborate TCP/5900 using
the version-matched stream-listener definition and exact local TCP service
mapping, not a bare `5900`, `vnc-server`, process name or job-running
substring. A services query, if used, is for a local service alias and
protocol, never hostname resolution or an endpoint probe. The sample
diagnostic reports an alias, not a numeric address, port enumeration or a
socket descriptor. Validate that the exact-build output and mapping support
the interpretation from the intended ordinary-user invocation context; if
TCP/5900 cannot be unambiguously established, the check stays blocked. No
stable cross-job listener API was established by the sources checked.

Bound child lifetime and output, require success and recognized shape, and
return specific refusal reasons on denied/missing job, inactive/nonpassive
or duplicate/conflicting listener data, wrong protocol/port, unexpected
format/build, timeout, truncation or failed exit. Scope to a numeric loopback
literal and TCP 5900 only, with no DNS, proxy, redirection, address-family
retry or alternate target. The report does not establish which family
accepts; refused connections stay refused. Run immediately before the first
socket open of **each** attempt, reconnect included; invalidate on expiry,
cancel, generation change or a detected change before login. Recheck attempt
ownership after any async credential entry and before serialization; a
detected contradictory report before login aborts, never blesses an already
open socket. Use typed reasons rather than logging raw diagnostics. This
snapshot has a time-of-check/time-of-use gap and can miss a change between
observation and accept; C10 accepts that residual risk only for the stated
scope. It is neither a cryptographic guarantee nor proof of who accepted
the TCP stream. No restarts, enablement or permission changes follow.

## Finding: S46 — The installed private client has multiple auth-related paths, not evidence of one configured profile

- **Claim**: Static inspection of the exact-build ScreenSharing cache image finds both Kerberos GSS/SRP client imports and a concrete call to `AuthKeyVerificationServerCheckResponse`; it does not establish that this branch or any specific auth mode governs the existing target.
- **Source**: Installed Xcode `dyld_info -uuid -imports` and `-disassemble` on `/System/Library/PrivateFrameworks/ScreenSharing.framework/Versions/A/ScreenSharing` in the local arm64e shared cache, image UUID `DEB32EAA-96FA-3E60-A23A-472E70F41A99`: `gss_init_sec_context`, `gss_wrap`/`gss_unwrap`, `ccsrp_client_start_authentication`, `ccsrp_client_process_challenge`, `ccsrp_client_verify_session`, `chacha20_poly1305_init_64x64`, and the call to `AuthKeyVerificationServerCheckResponse`. The [retained exact-build daemon inventory](../build/T007-macos-26B131-offline-check.md) separately records server SRP/ChaCha20-Poly1305 imports. [Apple's Remote Desktop encryption guide](https://support.apple.com/guide/remote-desktop/encrypt-network-data-apdfe8e386b/mac) distinguishes authentication and control/observe protection and says encryption varies by version.
- **Confidence**: high
- **Why it matters here**: The cache reads corroborate the parent's static observation without running or embedding the framework. Imports/call sites are not the selected transcript, credential-exposure order, accepted proof, record coverage, or a supported public embedding surface. No approved, configured 26B131 login/record path follows.

## Finding: S47 — Alternate-session selection exchanges data with the server; its existence does not bind the surface

- **Claim**: The same cache image's `RFBSelectSession` makes `WriteSocketData` and `ReadSocketData` calls and processes a returned status field. Apple Remote Desktop documentation separately distinguishes sharing the logged-in user's display from viewing the authenticated user's virtual display. Neither establishes that a specific accepted reply proves where subsequent Apple RFB frames and input are routed.
- **Source**: Same UUID's `dyld_info -disassemble` on `RFBSelectSession`; [Apple's control/observe guide](https://support.apple.com/guide/remote-desktop/choose-how-to-control-and-observe-apd4f46319e/mac); [retained SessionSelect cross-check](../build/T007-session-result-crosscheck.md), which found differing public layouts/acceptance rules and no same-stream proof. The guide describes Remote Desktop user-visible behavior, not a 26B131 same-host wire contract.
- **Confidence**: high
- **Why it matters here**: An explicit positive alternate-session grant verified on the same protected connection is its own gate. Neither account-auth success, a generic RFB `SecurityResult`, the shared-client flag, a status-looking value, nor a desktop name is a grant or a surface witness. No inferred status layout, accepted client or console fallback.

## Finding: S48 — The checked public session and capture APIs do not supply the missing stream/input witness

- **Claim**: The checked Core Graphics API exposes a Quartz GUI session dictionary; Security's `SessionGetInfo` returns session identity/attributes given a known ID; ScreenCaptureKit documents a separate filtered capture stream. None of those contracts attaches the selected account and GUI/display identity to Padded's existing Apple RFB frame stream and its input destination.
- **Source**: macOS 27.2 SDK `CoreGraphics.framework/Headers/CGSession.h:19–63`, `Security.framework/Headers/AuthSession.h:127–148`; [Apple Supporting Fast User Switching](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPMultipleUsers/Concepts/FastUserSwitching.html) (archived); Apple [SCShareableContent](https://developer.apple.com/tutorials/data/documentation/screencapturekit/scshareablecontent.json) and [SCStream](https://developer.apple.com/tutorials/data/documentation/screencapturekit/scstream.json); [RFC 6143](https://www.rfc-editor.org/rfc/rfc6143.txt) §§7.3–7.7 (base RFB, not Apple extensions).
- **Confidence**: high
- **Why it matters here**: Local session metadata, even when correct, does not attribute remote pixels or input. No reliable source was found for the required standard-user 26B131 witness, or for invalidation when account, GUI session, display, stream or generation changes. This is a bounded search result, not an impossibility claim or a proposal to start a witness/capture process.

## Finding: S49 — A preflight and Product refusal can be verified independently of the missing Apple interoperability evidence

- **Claim**: Current Product sources already separate a demo transport with its own verifier from a refusing existing-server transport and real-surface verifier. The controller checks separate peer/connection/surface evidence before frames and rejects credential requests at this boundary.
- **Source**: `Product/App/SharedViews.swift:7–20`, `Product/Sources/ProductCore/Controller.swift:70–115`, `Product/Sources/ProductCore/Wire.swift:3–19`, `Product/README.md:36–81`; read-only Git inventory of `fecb8429` includes T005 (`cb2d665`) and T006 (`d2e8926`) files. Older `.project/plan/PLAN.md:30–42,57–67` usefully separates proof layers but its dormant-only T005/primary-tree description is historical. [T007 exact-build check](../build/T007-macos-26B131-offline-check.md) and approved INTENT SC5–SC6/E17–E18 still delimit actual interoperability evidence.
- **Confidence**: high
- **Why it matters here**: In a lawfully approved replacement plan, separate versioned pure parsing/policy with frozen sanitized diagnostics and a stubbed command/connector from live transport. Model the launchd result as distinct preflight authority, not the existing synthetic `peerVerified` event, a fabricated peer digest or a `surfaceVerified` event. Test refusal/ordering in-process: wrong service, protocol or port; absent/inactive/ambiguous report; build drift, command failure, stale result, first connect vs. reconnect, change before serialization, cancellation and late callbacks. Preflight failure emits no socket-open or credential effect; change detected after open stops credential release and retires that attempt. Keep UI error/blocked state, generation/focus and synthetic frame controls separate from a real adapter. No need to reopen T006, require VM or use the retained T005 draft as an active root. Fixture success proves local gate behavior, not a live listener, Apple interoperability, transport security or SC6 acceptance.

### C10 qualification of the sixth assigned answer

For production SC6, the fresh exact-build launchd preflight is now a
separable candidate gate; automatic proof of the specific receiving TCP
process is no longer required there. **The exact permitted Apple profile
and current display/input witness remain unestablished.** The remaining
offline evidence inputs, distinct from the preflight and from later U5
approval, are:

1. **Safe account login:** an independently grounded, non-account-secret
   reference for one exact supported 26B131 profile. Show bounded negotiation,
   proof validation and transcript ordering for that profile, including when
   any sensitive/password-derived response can be exposed, with rejection
   of failed/missing proof, downgrade, fallback and stale attempt. Retain
   the exact reviewed source/backend/bridge/codec/artifact/link/transitive
   and license closure, and sentinel evidence of no credentials in argv,
   environment, clipboard, logs, diagnostics or artifacts; no personal
   Keychain/agent or saved password. C10 does not waive any of these checks.
2. **Authenticated records and bounded receiver:** independently grounded
   actual-code positive controls and negatives showing integrity, not just
   encryption or one proof branch. Cover consumed control/selection and
   framebuffer records and sent input, with failure before dispatch for
   invalid, replayed, truncated or unauthenticated data as applicable.
   Bound accumulation, allocation, dimensions, rectangle count, codec/work
   and queues before decode; reject unsupported paths and ancillary
   channels. Standard RFB framing or callback byte caps alone cannot prove
   this for Apple's profile.
3. **Explicit alternate-session grant:** don't conflate local user intent,
   wire acceptance and display identity. Require an unambiguous grant for
   the requested separate session on the same verified record path and
   generation; denial, pending without grant, ambiguity or loss fails
   closed. No automatic console, other account or other server.
4. **Current display and input:** before first presentation or ordinary
   focused-window input, independently establish the approved account,
   GUI session and display as the actual frame source and input
   destination for this connection. Hide/discard and disarm on ambiguity,
   switch, loss or generation change; never carry old authority to a
   reconnect. No reliable exact-build mechanism/reference found. Injected
   witnesses can test only refusal plumbing, not this missing relation.

Profile/record/selection/receiver fixtures need independent attribution to
the exact profile; invented passing transcripts or a refusal-only audit
cannot qualify it. Separately scoped actual-code, non-secret checks can be
planned without a socket, live effects, installation or VM, but no existing
source here supplies all reference inputs. No credential-bearing adapter
graduation or live contact follows. C9 still requires independent peer
authentication, protected login/records, explicit alternate-session grant
and its separate, time-bounded approval and all-potential-surfaces privacy
conditions; C10's production preflight does not unblock or change it.

### Dead ends (C10 supplement)

- Apple port docs, the installed plist, alias lookup and running PID describe different aspects of the service; none substitutes for a fresh active-listener report or proves the TCP acceptor. `launch_activate_socket` is caller-owned socket check-in, not the needed observer API.
- Cache imports, named verification branches and selection status narrow what exists in the binaries but do not prove a safe configured profile, record coverage or actual routing. Public RFB and Apple first-party UI behavior cannot fill those exact-build gaps.
- Session dictionaries, ScreenCaptureKit and the historical selection comparisons do not join frames and input to the approved current surface on the existing Apple connection. No external witness, capture or new topology was investigated by execution.

## C11 planning supplement — 2026-11-24

**Answer to the sixth assigned question (Apple transport): STOP before contact.** No reviewed client meeting C11 is evidenced in the recorded sources or current Product composition. This is a finding about the available evidence, not a claim that the service cannot return a distinguishable result. The service’s answer remains unknown.

## Finding: S50 — The composed Product transport stops before login

- **Claim**: `standardProductController()` selects a demo transport for demo mode and `AppleListenerAttemptTransport` with a refusing surface verifier for existing-server mode. The default attempt transport has no usable opener; its start path ends in refusal. A borrowed-credential interface exists, but the controller rejects a credential request. None is a client that can report an authenticated separate-session selection result.
- **Source**: `Product/App/SharedViews.swift:7–16`; `Product/Sources/ProductCore/AppleListenerPreflight.swift:290–336,349`; `Product/Sources/ProductCore/Wire.swift:3–23`; `Product/Sources/ProductCore/Controller.swift:98–114`. Compare the earlier synthetic baseline in `evidence-codebase.md`, “Session authority and effects are intentionally synthetic and in memory.”
- **Confidence**: high
- **Why it matters here**: Disabling presentation in the UI would neither authenticate the recipient before a sensitive response nor ensure unsolicited image data stops the transport before decoding. C10’s listener check cannot substitute for either property.

## Finding: S51 — Omitting the viewport reduces scope, not the authentication work

- **Claim**: None of the alternatives compared in S30–S35 has a recorded review covering independent peer verification, protected login and message integrity, and a terminal, unambiguous selection result on the sole connection for build 26B131. RoyalVNCKit avoids a C bridge but lacks the required trust and selection path; LibVNCClient adds a C ownership, dependency and license review without closing that gap. The owned native proof direction avoids importing a full viewer, but still needs exact-profile evidence and independent review; its recorded selection reference permits fallback or another connection. An external viewer supplies no reviewed Padded-only credential or pre-display stop boundary.
- **Source**: This report, S29–S35, S42 and “C10 qualification of the sixth assigned answer”; `.project/research/SYNTHESIS.md`, M2-D07, M2-D08 and M2-D14; `.project/intent/INTENT.md`, Corrections → C11.
- **Confidence**: high
- **Why it matters here**: The lower-cost planning outcome is a documented pre-contact stop. A future metadata-only client could reuse Product’s attempt lifetime and cancellation concepts, but would need evidence of a transport-level stop before image processing, with no image request, input, clipboard, retry or second connection. A decoder, renderer or production surface witness is not needed to record the selection category and cannot establish its authenticity.

## Finding: S52 — The existing program exceptions do not cover the C11 experiment

- **Claim**: D02 and ROADMAP distinguish production SC6 (C10 listener preflight) from the C9 view-only preview; neither records a C11 metadata-only lane. INTENT C11 approves preparation only. The program owner must reconcile any proposed change of program scope or order at the charter, D02 and M002/M003 roadmap gates before an executable plan; the milestone owner must align the transport decision and task dependencies. Research cannot change those gates.
- **Source**: `.project/CHARTER.md`, Corrections → C7, C9 and C10; `.project/SYNTHESIS.md`, “C9 clarification of D02” and “C10 clarification of D02”; `.project/ROADMAP.md`, “Active M002 clarification” (C9 and C10); `.project/research/SYNTHESIS.md`, M2-D13–D14; `.project/intent/INTENT.md`, Corrections → C11.
- **Confidence**: high
- **Why it matters here**: Preserve the T007/T012/T008 production blocks, SC6, C9 and later acceptance. A selection result, even “allowed,” proves neither pixel origin nor input destination.

**Decision boundary for the parent.** Missing a named machine/account (no password in planning), owner authority, independent recipient verification, reviewed credential/integrity and media-refusal path, or separate single-use U5 means STOP before contact. C11’s ceiling is one connection and one login. Selection may create or reattach a GUI session that outlives disconnection; logout is not cleanup. Close at the first selection result (including success), error, unsolicited image data, request for console/additional connection/permission, or 30 seconds from opening, whichever comes first. Retain only build, result category and stop reason. No live effect is approved.

## Finding: S53 — The server declares its RFB version before any client reply

- **Claim**: The server's first `ProtocolVersion` message is exactly 12 ASCII bytes: `RFB xxx.yyy\n`, with three decimal digits per field and one terminal LF. A complete syntactic match permits reporting the declared major and minor version without sending application data. It does not establish a negotiated version, implementation identity or protocol compatibility.
- **Source**: [RFC 6143 §7.1.1, ProtocolVersion Handshake](https://www.rfc-editor.org/rfc/rfc6143#section-7.1.1).
- **Confidence**: high
- **Why it matters here**: C12 can stop before the client version reply. An unfamiliar but syntactically valid version is still just a declaration; a partial greeting yields no version and does not prove RFB is absent.

## Finding: S54 — C12 defines one bounded observation with two kinds of retained result

- **Claim**: C12 specifies one IPv4 TCP connection attempt to numeric `127.0.0.1:5900` on this Mac. A single monotonic five-second deadline starts before connect and includes every partial read; the cumulative application read limit is 12 bytes. Close immediately on a complete greeting, first detectable mismatch, EOF, error or deadline. Retain only the declared version on a match, otherwise only the stop category.
- **Source**: `.project/intent/INTENT.md`, Corrections → C12; [RFC 6143 §7.1.1](https://www.rfc-editor.org/rfc/rfc6143#section-7.1.1).
- **Confidence**: high
- **Why it matters here**: These are actionable plan limits, not evidence of a responding listener. They require no application writes, raw logs, DNS, redirect, fallback, retry, account or credential access, desktop access, input or service changes.

## Finding: S55 — C12 planning approval does not authorize the connection

- **Claim**: INTENT C12 approves preparation and requires scope review and separate single-use consent before contact. The charter, D02 and roadmap C10 clarifications address production SC6 listener preflight; they do not grant C12 execution approval.
- **Source**: `.project/intent/INTENT.md`, Corrections → C12; `.project/CHARTER.md`, correction C10; `.project/SYNTHESIS.md`, “C10 clarification of D02”; `.project/ROADMAP.md`, “Active M002 clarification — C10 loopback listener preflight.”
- **Confidence**: high
- **Why it matters here**: The parent gate can review program alignment independently of RFC feasibility. A greeting cannot identify the peer, establish login or prove a separate session or desktop. No result earns SC6 credit or authorizes continuation into C11.

## Finding: S56 — C13 removes the independent first-contact anchor for one endpoint

- **Claim**: Only for Padded using direct Standard TCP to `127.0.0.1:5900`, the expected public-key fingerprint need not be known independently before first use. The peer must still prove possession of the corresponding stable private key on the newly opened connection. The owner accepts that a different service answering first could enroll its own key. C10 still requires a fresh listener preflight before every connection; the port, PID, process name and listener snapshot do not identify the peer on that connection.
- **Source**: [Approved INTENT correction C13](../intent/INTENT.md#corrections); [program D02, C10 listener preflight](../SYNTHESIS.md#c10-clarification-of-d02--production-same-host-listener-preflight).
- **Confidence**: high
- **Why it matters here**: Subsequent matches establish continuity with the first enrolled key; they cannot establish retrospectively that the first responder was the intended service.

## Finding: S57 — Enrollment and continuity must be settled before the first credential-derived write

- **Claim**: On genuine first use, Padded must obtain current-connection proof and atomically commit the fingerprint to protected per-endpoint pin state before its first credential-derived write. Concurrent first attempts cannot both proceed with different pins. On every later connection, including reconnect, fresh proof and a match to the stored pin precede that write. An unreadable or corrupt record is not first use. Missing or invalid proof, mismatch, or a pin read or commit failure stops the attempt without fallback, automatic replacement or warning override. Changing the pin requires an explicit trust reset outside the refused attempt.
- **Source**: [INTENT C13](../intent/INTENT.md#corrections), first-use ordering, subsequent-match, storage-error and reset clauses. Atomic protected enrollment is the storage obligation implied by those clauses; the correction selects no storage backend.
- **Confidence**: high
- **Why it matters here**: A successful proof followed by a failed save leaves no reliable reference for reconnect. Releasing a password-derived message then would already violate the first-use boundary.

## Finding: S58 — The existing records leave 26B131 proof and refusal ordering unknown

- **Claim**: The public intake maps the release to the OS build but identifies no matching client source revision. The owner’s installed-component report identifies local artifacts and key-mismatch warning text. Neither establishes that the direct Standard connection supplies stable-key possession proof before a credential-derived write, or that failure prevents that write.
- **Source**: [T007 public-source intake](../build/T007-public-source-intake.md), release and manifest rows; [T007 owner-installed evidence](../build/T007-owner-installed-evidence.md), resource row and disposition.
- **Confidence**: high
- **Why it matters here**: Warning text establishes neither safe ordering nor disclosure. Build support remains unknown; C11 stays held, C12 is spent, and SC6 remains unmet.

## Finding: S59 — Program D02 needs a first-use qualification before planning

- **Claim**: D02’s M002/C7 exception requires independently established peer/destination trust. C13 directs the program owner to qualify that prerequisite before planning, solely for initial enrollment on the S56 route. D02’s exact reviewed closure and isolated nonsecret negatives before credentials, separate effect approval, authenticated records, explicit alternate-session grant and bounded decoding remain required.
- **Source**: [Program D02, candidate gate and M002/C7 exception](../SYNTHESIS.md#decisions); [D02 C10 clarification](../SYNTHESIS.md#c10-clarification-of-d02--production-same-host-listener-preflight); [INTENT C13 and SC6](../intent/INTENT.md); [M002 scope and SC6](../ROADMAP.md).
- **Confidence**: high
- **Why it matters here**: Even a matching pin cannot establish the approved account, GUI session, display, pixel source or input destination. Their current-connection binding before display/input and SC6’s operational checks remain open. This finding identifies the parent alignment gate; it neither amends D02 nor authorizes a live attempt.

## Finding: S60 — C14 replaces C13’s pre-M1 possession requirement on one route

- **Claim**: For Padded’s direct Standard TCP connection to numeric `127.0.0.1:5900` only, exact-build proof of private-key possession before M1 is no longer an admission requirement. C10 still requires a fresh listener check before each connection. The owner accepts that a responder can present a copy of the public key: a matching fingerprint does not authenticate the service, even on reconnect.
- **Source**: [Approved INTENT C13 and C14](../intent/INTENT.md#corrections); [program D02’s existing C13 text](../SYNTHESIS.md#c13-clarification-of-d02--direct-loopback-first-use-trust).
- **Confidence**: high
- **Why it matters here**: S56–S59 describe the earlier rule. D02 and T007 still need alignment before implementation; removing the possession prerequisite does not establish a supported profile.

## Finding: S61 — A pin failure stops the attempt before M1

- **Claim**: On genuine first use, Padded must atomically save the fingerprint of the key presented on that connection in protected state for this endpoint before M1. On every later attempt, including reconnect, it must match the stored fingerprint before M1. A missing or invalid key, mismatch, unreadable or corrupt record, failed save, or concurrent enrollment conflict involving different keys means no M1 and no pin overwrite from the refused attempt.
- **Source**: [INTENT C14, enrollment and refusal clauses](../intent/INTENT.md#corrections).
- **Confidence**: high
- **Why it matters here**: An unreadable record cannot count as first use. There is no fallback or warning override; a key change requires explicit trust reset outside the refused attempt.

## Finding: S62 — Login acceptance still depends on M2 from the current exchange

- **Claim**: After M1, Padded must verify M2 for that exchange before accepting login; failure ends the attempt. Even successful login would leave the independent SC6 obligations for message integrity, explicit alternate-session grant, current account/GUI session/display/pixel-source/input-destination binding and operational verification in force.
- **Source**: [INTENT C14 and SC6](../intent/INTENT.md); [D02 retained production gates](../SYNTHESIS.md#c13-clarification-of-d02--direct-loopback-first-use-trust).
- **Confidence**: high
- **Why it matters here**: T007/T012/T008 remain held; no SC6 credit or live permission follows. C11 stays suspended and C12 must not be repeated.

## Finding: S63 — The retained reports do not establish a 26B131 profile

- **Claim**: The public intake links the release to build 26B131 but identifies no matching client revision. The owner-reported secondary description of client behavior is not exact-build execution or source evidence. Reported component hashes and warning text identify artifacts and wording; neither demonstrates which path direct Standard TCP takes, refusal before M1, or verification of the current M2.
- **Source**: [T007 public-source intake, disposition](../build/T007-public-source-intake.md); [owner-installed evidence, resource row and disposition](../build/T007-owner-installed-evidence.md); [INTENT C14, build-support limit](../intent/INTENT.md#corrections).
- **Confidence**: high
- **Why it matters here**: Required behavior can be specified under C14 while support on 26B131 remains unknown. The records establish neither support nor absence.

## Finding: S64 — A separate offline build can exercise the observation order

- **Claim**: A synthetic adapter can supply the test build with independently varied grant, frame and witness outcomes without opening a connection. The model must preserve the real order: fresh C10 before open; C14 protected atomic first-use enrollment or pin match before M1 (failure: no M1 or overwrite); current-exchange M2 before login acceptance; then a protected, explicit positive grant for a separate B session in that exchange before any frame or input. Denial, ambiguity or console sharing stops the run.
- **Source**: [Approved intent, C14–C15](../intent/INTENT.md#corrections); [T016, Context and Approach](../tasks/T016-document-standard-transport-evidence.md).
- **Confidence**: high
- **Why it matters here**: Synthetic outcomes can demonstrate how the build responds, but cannot establish that the Mac supplied those events. The exception belongs only in the separate test build; production has no bypass.

## Finding: S65 — The first B image is a prerequisite for one input

- **Claim**: The operator needs distinct nonpersonal one-run markers on A and B, with B’s expected marker known independently of the stream. After the grant, only a first frame containing the B marker and no A marker can authorize input. Display it in memory with “Experiment — plocha neověřena”; retain no screenshot.
- **Source**: [C15, observation 1](../intent/INTENT.md#corrections).
- **Confidence**: high
- **Why it matters here**: An incorrect or ambiguous frame leaves input disabled. A correct frame establishes only the image observation for that run.

## Finding: S66 — Delivery requires a B-local positive and an A-local negative

- **Claim**: For the single permitted unmodified, inert key, the prepared field running as B in B’s GUI session must acknowledge receipt locally, independently of the stream. The inert A field must be observed to receive nothing. A missing A witness cannot supply that negative.
- **Source**: [C15, observation 2 and stop conditions](../intent/INTENT.md#corrections).
- **Confidence**: high
- **Why it matters here**: A stream echo cannot establish the recipient. A wrong recipient fails the run; a missing observation is indeterminate. Neither allows a retry.

## Finding: S67 — Continuity requires observing the original A session through disconnect

- **Claim**: An observer outside VNC must follow the original A GUI session from a preconnection baseline through disconnect, without logout or replacement. Seeing the same account name at both ends cannot distinguish uninterrupted use from a new session.
- **Source**: [C15, observation 3 and setup constraints](../intent/INTENT.md#corrections).
- **Confidence**: high
- **Why it matters here**: Record image, key delivery and A continuity separately; only three confirmations establish success for that passage. Real setup of markers, fields and witnesses under existing permissions remains unconfirmed. If any cannot be prepared without manual B GUI login, account substitution or permission/service changes, do not start. Do not log accounts out as cleanup.

## Finding: S68 — The protected grant on 26B131 remains unproved

- **Claim**: T016 records no supporting evidence for a protected alternate-session grant on the selected direct Standard connection. The owner additionally reports an Okou example for another build and type 30 in Agent Desktop’s own client, distinct from its relay. Neither report establishes a protected B grant for this build and route.
- **Source**: [T016 evidence register, `standardSelection`, `currentM2`, `authenticatedSelection` and `alternateGrant`](../../docs/standard-transport-evidence.json); owner reports in the C15 research assignment (not independently verified); [C15 scope and U5](../intent/INTENT.md#corrections).
- **Confidence**: high
- **Why it matters here**: An offline pass leaves real transport integrity, authentication, grant and all three on-Mac observations unproved. Any live passage requires the reviewed exact scope, technical prerequisites and separate U5. No result transfers to reconnect, another user or production SC6; C9, suspended C11 and exhausted C12 remain unchanged.
