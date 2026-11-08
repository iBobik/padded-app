# Evidence — domain

<!-- Written by one researcher role. Consumed by the decider. -->

Dimension: domain
Questions assigned: VM runner z účtu padded, ověřitelná identita guestu, síťová izolace, konzistentní obnova a laboratorní podpisový workflow; potřebné RAM a místo.

Research date: 2026-11-08. Scope: program-wide laboratory feasibility and boundaries, not a runner selection or implementation plan. Approved intent input: `/Users/padded/padded-app/.project/CHARTER.md`; no milestone INTENT was supplied or required by this dispatch. Read `AGENTS.md`, `WORKFLOW.md`, `INIT_PLAN.md`, `RESEARCH.md`, the researcher role and evidence template. `evidence-codebase.md` was absent from the research directory; no application implementation or verified runner is inferred.

Live capability confirmed: web search returned Apple documentation and WWDC sources; live HTTP reading opened their contents. Apple documentation's initial HTML fetch returned no readable body, so its official DocC JSON representations were opened instead. URLs below identify the actual representations read. No VM, build, test, help command, service registration, account operation, Keychain access, installation, host sudo or passthrough was performed. Host facts below are inherited observations from CHARTER.md, not new measurements.

## Finding: Apple supplies the components for a user-session runner, not proof on this host

- **Claim**: Apple's macOS VM sample launches an app from a VM bundle in the user's home with code signing and the Virtualization entitlement; this establishes a documented app-based route without requiring a host root daemon in that workflow, but does not demonstrate operation under the actual `padded` account.
- **Source**: [Apple macOS VM sample, official DocC content](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [Adding the Virtualization entitlement](https://developer.apple.com/tutorials/data/documentation/virtualization/adding-the-virtualization-entitlement-to-your-project.json); [Virtualization entitlement](https://developer.apple.com/tutorials/data/documentation/bundleresources/entitlements/com.apple.security.virtualization.json).
- **Confidence**: medium
- **Why it matters here**: CHARTER constraints permit Xcode work as `padded`, not a root host runner; signed launch, `isSupported`, configuration validation, actual guest boot and absence of host elevation remain native proof obligations after the VM deferral ends.

## Finding: macOS 27 adds supported first-boot guest provisioning

- **Claim**: `VZMacGuestProvisioningOptions` supports guest account setup on the first boot after restore for macOS 27 or later; an already-provisioned guest ignores subsequent provisioning, so this API is not a reset or repair mechanism for existing accounts.
- **Source**: [Guest provisioning options](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacguestprovisioningoptions.json); [Apple WWDC26, guest provisioning chapter at 1:04](https://developer.apple.com/videos/play/wwdc2026/224/).
- **Confidence**: high
- **Why it matters here**: Synthetic laboratory setup has a documented option beyond private Setup Assistant preferences; it proves neither standard-domain lifecycle behavior nor password recovery, and the talk's example enabling SSH/auto-login or suggesting environment/config-file passwords does not override the charter's service and secret restrictions.

## Finding: Virtual hardware identity must be unique, but is not endpoint authentication

- **Claim**: `VZMacMachineIdentifier` is serializable and must not be shared by concurrently running VMs; its documented role is identifying virtual hardware, not cryptographically authenticating a TCP peer or proving the GUI account displayed by that peer.
- **Source**: [VZMacMachineIdentifier](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacmachineidentifier.json); [Apple sample, unique per-VM machine identifier, auxiliary storage and network device](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [INIT_PLAN.md, laboratory isolation and UX02](../../INIT_PLAN.md).
- **Confidence**: high
- **Why it matters here**: A name, private IP, UID, machine-ID string or lab marker alone cannot authorize privileged tests; native evidence must bind the runner-owned VM instance and its approved configuration to an authenticated control endpoint, current run and allowlisted synthetic account GUIDs. No completed binding or guest attestation mechanism was found in the repository inputs.

## Finding: SSH offers host-key verification primitives, not automatic safe lab enrollment

- **Claim**: OpenSSH documents strict known-host verification, a separate `HostKeyAlias` for tunneled/multiple endpoints, and disabling agent use/forwarding; none of those options independently establishes the trustworthy initial association between a newly cloned VM and its host key.
- **Source**: [OpenSSH ssh_config manual](https://man.openbsd.org/ssh_config), sections `StrictHostKeyChecking`, `HostKeyAlias`, `UserKnownHostsFile`, `IdentityAgent`, `ForwardAgent` and `NoHostAuthenticationForLocalhost`.
- **Confidence**: high
- **Why it matters here**: If SSH is later selected as a lab control channel, identity enrollment must come from a trusted VM-bound channel rather than accepting a key from the target IP; cloned host keys, stale forwarded ports, a wrong VM and key mismatch need fail-closed evidence before guest privilege. This is a feasibility primitive, not a choice of SSH or proof for the product transport; the installed macOS client version and enrollment path remain unverified.

## Finding: NAT and host-only networking do not meet the isolation claim by themselves

- **Claim**: Apple's vmnet documentation explicitly permits shared-mode traffic to the Internet, native host and other shared interfaces, and host-mode traffic to the native host and other host-mode interfaces; VZNAT routes guest packets through the host to outside networks.
- **Source**: [vmnet overview](https://developer.apple.com/tutorials/data/documentation/vmnet.json); [VZNATNetworkDeviceAttachment](https://developer.apple.com/tutorials/data/documentation/virtualization/vznatnetworkdeviceattachment.json).
- **Confidence**: high
- **Why it matters here**: Neither NAT nor the label host-only demonstrates denial of access to real SSH, Screen Sharing or LAN services. A future network claim needs observed denial of host/LAN routes and exposure, including IPv4/IPv6, DNS-resolved local addresses and unsolicited inbound access, while any approved package/Git/API egress remains constrained; none was tested here.

## Finding: Public APIs expose network-free and app-managed packet boundaries

- **Claim**: A VM configuration defaults to no network devices, while `VZFileHandleNetworkDeviceAttachment` delegates a connected datagram socket and raw frame transfers to the application without the vm.networking entitlement; these are documented control surfaces, not built-in egress-filter guarantees.
- **Source**: [networkDevices](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineconfiguration/networkdevices.json); [File-handle attachment](https://developer.apple.com/tutorials/data/documentation/virtualization/vzfilehandlenetworkdeviceattachment.json); [WWDC26 advanced networking, 8:26](https://developer.apple.com/videos/play/wwdc2026/224/).
- **Confidence**: high
- **Why it matters here**: Desk research supports investigating restricted connectivity without changing host firewall rules with sudo. A disconnected guest needs a separately validated code/artifact channel; an app-managed network needs an audited policy implementation. New vmnet topology/port-forward APIs do not alone prove a destination allowlist, persistent policy or denied host access; the talk says vmnet networks disappear when their last reference is released.

## Finding: Reusable disk layers do not constitute a complete VM recovery point

- **Claim**: Apple's macOS 27 sample opens a read-only base with independent writable overlays and per-VM auxiliary storage and machine identity; changing the base can make existing overlays incompatible.
- **Source**: [Apple sample, sharedBaseImageSampleApp and incompatible-overlay handling](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [WWDC26 DiskImageKit, 11:35](https://developer.apple.com/videos/play/wwdc2026/224/); [INIT_PLAN.md, golden image requirements](../../INIT_PLAN.md).
- **Confidence**: high
- **Why it matters here**: Recovery evidence must cover the pinned base, writable state, auxiliary storage, identity and configuration together, with per-clone separation. The approved conservative baseline remains a consistent shutdown-state golden image until richer recovery is proven; overlays do not establish guest Keychain/pending-transaction or quarantine consistency and are unrelated to the later, separately approved account-template export feature.

## Finding: Runtime save/restore has configuration, resource and portability limits

- **Claim**: Apple requires pausing before saving runtime state and separately copying external disk/auxiliary resources; saved state is hardware-encrypted for its originating Mac/user, may become incompatible, and not every VM configuration supports saving/restoring.
- **Source**: [WWDC23 save/restore chapter, 2:33–7:01](https://developer.apple.com/videos/play/wwdc2023/10007/); [validateSaveRestoreSupport](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineconfiguration/validatesaverestoresupport().json).
- **Confidence**: high
- **Why it matters here**: A memory save alone is not a portable golden image or crash-safe backup. OS/configuration changes, runner-account changes and failed restores must not silently erase useful test evidence. The talk's cold-boot fallback concerns VM runtime state, not permission to restart a user's live domain session or discard its work.

## Finding: Guest memory requirements are image-specific, not an inferred share of 32 GB

- **Claim**: Apple's restore-image configuration reports minimum supported CPU count and memory for that image/hardware model; running below its memory requirement has undefined behavior, and those requirements do not benchmark Xcode plus Padded integration workloads.
- **Source**: [WWDC22 restore image and compatible configuration, 9:16–10:10](https://developer.apple.com/videos/play/wwdc2022/10002/); [Configuration requirements](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacosconfigurationrequirements.json); [minimumSupportedMemorySize](https://developer.apple.com/tutorials/data/documentation/virtualization/vzmacosconfigurationrequirements/minimumsupportedmemorysize.json); [CHARTER.md constraints](../CHARTER.md).
- **Confidence**: high
- **Why it matters here**: The observed M5/32 GB host is a plausible Apple-silicon platform, not proof of adequate concurrent host Xcode, guest macOS/Xcode and graphics capacity. No reliable source found for a Padded-specific RAM minimum or safe VM concurrency; later measurements must include host/guest memory pressure, swap, actual workload and responsiveness without treating an example allocation as a minimum.

## Finding: Approximately 30 GiB free does not establish a viable VM disk budget

- **Claim**: Apple's current sample uses a 128 GB virtual disk example, while macOS 27 DiskImageKit supports sparse ASIF overlays; neither a virtual capacity nor sparsity establishes the physical storage needed for a restore image, installed guest, development tools, writable test data and retained recovery artifacts.
- **Source**: [Apple sample, disk creation and bundle contents](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [WWDC26 raw images, sparsity and overlays, 11:35–15:57](https://developer.apple.com/videos/play/wwdc2026/224/); [CHARTER.md observed free space](../CHARTER.md).
- **Confidence**: high
- **Why it matters here**: Roughly 30 GiB free is an unresolved capacity risk, not a validated allocation. Peak demand includes IPSW, installed OS/Xcode/SDKs, base plus diverging overlays, build caches, xcresult/redacted logs, optional runtime save and temporary copy/update growth, alongside host headroom. No Padded-specific disk minimum or measured fit was found; 128 GB is an example, not a mandatory minimum, and sparse/CoW storage cannot be budgeted as permanently free.

## Finding: Stable signing supports identity continuity but does not grant all permissions

- **Claim**: Apple documents designated requirements as the identity mechanism for updates and Keychain access tracking, while each subsystem applies its own acceptance policy; a valid self-signed identity is not equivalent to universal subsystem trust.
- **Source**: [Apple TN2206, Trust and Code Signing; Code Designated Requirement; Self-signed Identities](https://developer.apple.com/library/archive/technotes/tn2206/_index.html); [Apple sample signing configuration](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [INIT_PLAN.md, lab signing and TCC boundaries](../../INIT_PLAN.md).
- **Confidence**: high
- **Why it matters here**: Stable lab Bundle IDs/signing requirements are relevant to reproducible permission and Keychain tests, but exact macOS 27 TCC/helper acceptance and rebuild continuity remain native obligations. TN2206 is archived, so it is not evidence that an arbitrary lab certificate satisfies every current API. Lab and production keys/build identities stay separate; no production private key, personal Keychain, copied TCC database or host-wide trust change is authorized. Personal-use signing requirements still need proof, while public notarization is outside the approved release gate.

## Finding: VM graphics and keyboard APIs cannot certify physical product behavior

- **Claim**: Apple demonstrates a virtual Mac graphics device and VZVirtualMachineView, including automatic guest-resolution changes when its view resizes; this evidence concerns virtual hardware and the VM viewer, not the product's same-host account-domain client on physical displays.
- **Source**: [WWDC22 virtual Mac graphics, 10:58](https://developer.apple.com/videos/play/wwdc2022/10002/); [WWDC23 resizable display, 1:38](https://developer.apple.com/videos/play/wwdc2023/10007/); [Apple sample, capturesSystemKeys and automaticallyReconfiguresDisplay](https://developer.apple.com/tutorials/data/documentation/virtualization/running-macos-in-a-virtual-machine-on-apple-silicon.json); [CHARTER.md SC8 and constraints](../CHARTER.md).
- **Confidence**: high
- **Why it matters here**: Lab tests can exercise native account/Keychain/broker operations, identity rejection and recovery using synthetic targets, but cannot close physical notch/HiDPI/Spaces/focus/keyboard or High Performance acceptance. The observed active virtual display is not physical evidence. No nested virtualization is implied: Padded manages accounts inside one macOS guest; the production domains remain shared-host standard accounts, not VMs.

## Finding: Applicable macOS virtualization license terms remain unconfirmed

- **Claim**: Apple's license index lists a macOS 27 agreement and warns that the applicable supplied agreement can differ from its online version; this research did not obtain readable text of the macOS 27 PDF and therefore cannot establish the permitted VM copy count or other precise virtualization terms.
- **Source**: [Apple Software License Agreements](https://www.apple.com/legal/sla/); [Apple index data, macOS 27 entry](https://www.apple.com/legal/sla/index/hierarchyv2/dataV2.json); [macOS27.pdf, opened but reader rejected application/pdf](https://www.apple.com/legal/sla/docs/macOS27.pdf).
- **Confidence**: high
- **Why it matters here**: Public API availability is not license authorization. Exact applicable host/guest terms, Xcode terms and any chosen runner/dependency license remain review inputs before provisioning; no older macOS copy allowance is silently carried forward, and no commercial runner has been selected or installed.

## Assigned questions — answers

- VM runner z účtu padded, ověřitelná identita guestu, síťová izolace, konzistentní obnova a laboratorní podpisový workflow; potřebné RAM a místo. → **Partially answered; source-backed feasibility, native proof deferred.** Apple's signed app/sample and Virtualization entitlement support investigation of a user-session runner; actual standard-account launch on M5/macOS 27.0.1 is unverified (finding 1). macOS 27 first-boot provisioning can bootstrap synthetic lab accounts but cannot repair existing accounts (2). Unique VM hardware identity plus trustworthy endpoint enrollment/run binding are separate claims; SSH supplies verification primitives but not an already-proven bootstrap, and no reliable source found for a complete Padded-specific authenticated guest/GUI proof (3–4). NAT/host-only are insufficient; disconnected or app-managed networking supplies boundaries to investigate, not a tested allowlist (5–6). Complete consistent VM state includes more than a disk or memory save; immutable bases and separate writable/identity state are documented, live-save compatibility and portability have limits (7–8). Image-specific resource APIs exist, but **no reliable source found for Padded-specific RAM or disk minima**; 32 GB RAM and approximately 30 GiB free do not prove workload capacity (9–10). Stable lab signing has a documented identity basis, not blanket consent; exact helper/TCC/Keychain behavior on the selected OS remains unverified (11). Physical acceptance stays separate (12); exact applicable license text remains unread (13). Sources are the opened primary documents in those findings; none is a native test receipt.

## Program boundary

Program boundary carried forward from the approved charter: VM preparation was postponed — “Zatím pracujme bez toho, zařídím později”. VM-dependent privileged account/service/Keychain, interrupted-operation, quarantine/reconciliation and unauthorized-IPC scenarios remain blocked until a prepared guest, synthetic targets, authenticated identity and tested network restrictions exist. No real secrets, Bobik home/Keychain/SSH agent, production signing material, personal cloud account, clipboard/directory/USB passthrough or replacement host-privileged test is authorized. Future physical tests and host helper/service installation require their separate approvals. The later account-template stage is separately approved and does not become a whole-home export or VM-domain redesign through this lab research.

## Dead ends

- Direct Apple documentation HTML fetch — returned no readable body; official DocC JSON and WWDC transcripts supplied readable primary evidence instead. Search snippets alone were not treated as opened-source proof.
- Generic web search for virtualization license wording — returned unrelated support discussions; not evidence of current license terms. Apple's live index identified the exact macOS 27 PDF, but the web reader rejected its content type. No terms or copy count inferred from memory or older releases.
- Guessed DocC `vzvirtualmachine/savemachinestate(to:completionhandler:)` URL — HTTP 404; WWDC23 supplied the actual save/restore workflow and `validateSaveRestoreSupport` supplied the configuration limit. No unsupported API signature retained as evidence.
- Treating a saved runtime-state file as a portable golden-image backup — contradicted by Apple's hardware/user encryption and separate external-resource requirements.
- Treating NAT, host-only, a private IP, a lab account name or serialized machine identifier as complete isolation/guest authentication — insufficient according to the opened networking and identity API scope; no native negative-path proof exists yet.
- Inferring workload minimum RAM/disk from WWDC example allocations, or declaring the approximately 30 GiB free sufficient because an image is sparse — no supporting benchmark found. Capacity and installed SDK/toolchain readiness remain unmeasured.
- Replacing physical evidence with VM capturesSystemKeys, Metal availability or the host's active virtual display — tests the wrong boundary; physical and product-client claims remain open.
