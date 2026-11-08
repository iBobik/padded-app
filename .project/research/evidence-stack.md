# Evidence — stack

<!-- Written by one researcher role. Consumed by the decider. -->

Dimension: stack
Questions assigned: Transport a posloupnost ověření endpointu, autentizace a ověření GUI relace; prokázat fail-closed chování, same-host relace a zamčení, ne pouze existenci RFB autentizačního typu.; Technická a licenční vhodnost přesných verzí kandidátů, bezpečnost a kompatibilita s vybranou distribuční politikou; žádná závislost ještě není vybrána.; Veřejná rozhraní pro klávesnici, potřebné souhlasy, Secure Input, geometrie/HiDPI a skutečné limity přenosu. capturesSystemKeys pro VM není důkaz pro klienta účtové domény.; Podmínky závislostí pro nynější osobní použití; před případnou veřejnou distribucí vyžádat novou volbu licence a distribučního modelu.

Research date: 2026-11-08. Live web search and HTTP reading were available and used. Inputs read: root AGENTS.md, WORKFLOW.md, INIT_PLAN.md, approved .project/CHARTER.md, research manifest, installed researcher role and evidence template. No evidence-codebase.md exists at the supplied root; the parallel capability-map is not assumed complete. This is documentary/static upstream-source evidence, not native execution evidence. No candidate was installed, built, run, connected, or selected; no accounts, services, permissions, credentials, VM, or product code were changed. Confidence describes the stated finding, not proof that Padded works on macOS 27.

## Finding: S01 — Released LibVNCClient documents ARD authentication, not independent GUI sessions

- **Claim**: LibVNCServer/LibVNCClient release 0.9.15 resolves to commit `9b54b1ec32731bd23158ca014dc18014db4194c3`; its README lists client Apple ARD security type 30, but does not claim Apple's virtual-display/session-selection or High Performance media implementation.
- **Source**: [release API](https://api.github.com/repos/LibVNC/libvncserver/releases/latest), [tag resolution](https://api.github.com/repos/LibVNC/libvncserver/commits/LibVNCServer-0.9.15), [pinned README](https://raw.githubusercontent.com/LibVNC/libvncserver/9b54b1ec32731bd23158ca014dc18014db4194c3/README.md).
- **Confidence**: high
- **Why it matters here**: A Swift client over this C core is a baseline research approach, not evidence of CHARTER success criterion 1 or permission to show an authenticated socket as the selected domain.

## Finding: S02 — LibVNCClient exposes in-process credentials and framebuffer/input callbacks

- **Claim**: The pinned 0.9.15 public header exposes `GetCredential`, `MallocFrameBuffer`, `SetClientAuthSchemes`, `SendKeyEvent`, and `SendPointerEvent`, allowing a native wrapper to supply credentials and own presentation without a password URL or subprocess argument.
- **Source**: [pinned rfbclient.h](https://raw.githubusercontent.com/LibVNC/libvncserver/9b54b1ec32731bd23158ca014dc18014db4194c3/include/rfb/rfbclient.h), especially credential/callback declarations and auth/input functions.
- **Confidence**: high
- **Why it matters here**: This fits SessionClient's proposed ownership better than GUI scripting, but callback existence proves neither endpoint authentication nor GUI identity, Keychain safety, Czech keyboard behavior, or session unlock.

## Finding: S03 — The released baseline has documented client decoder vulnerabilities

- **Claim**: Upstream advisory GHSA-v9pm-47h4-jcq8 explicitly includes LibVNCClient 0.9.12 through 0.9.15/current master at its report revision in an attacker-controlled Tight decoder heap overwrite; a second advisory describes Tight Gradient out-of-bounds writes. Thus 0.9.15 cannot be accepted merely because it is the latest release returned by GitHub.
- **Source**: [upstream advisory API, heap overwrite](https://api.github.com/repos/LibVNC/libvncserver/security-advisories/GHSA-v9pm-47h4-jcq8), [upstream advisory API, gradient](https://api.github.com/repos/LibVNC/libvncserver/security-advisories/GHSA-jcc5-8wj4-7c58), [advisory inventory](https://api.github.com/repos/LibVNC/libvncserver/security-advisories). Both client write advisories report CVSS 8.8. The first distinguishes its missing row-count bound from the separate May 2026 gradient-width fix.
- **Confidence**: high
- **Why it matters here**: Endpoint spoofing and hostile frames are explicit negative scenarios. Any eventual C-core selection needs exact patched-source review and isolated malformed-frame evidence; disabling an advertised encoding alone is not demonstrated protection against unsolicited encodings. Advisory reproduction claims are upstream evidence, not tests run here, and later master/fork patch status remains unverified.

## Finding: S04 — Issue 696 is active experimental work, not merged HP support

- **Claim**: At inspection, upstream issue 696 remains open with backport unchecked, and PR 698 remains open/unmerged with head `b16271e95d53aae7a93c3d5bc9b86f6072ab3a56`; the PR adds authentication branches rather than constituting proof of all display/media/session behavior.
- **Source**: [issue 696 API](https://api.github.com/repos/LibVNC/libvncserver/issues/696), [all issue comments](https://api.github.com/repos/LibVNC/libvncserver/issues/696/comments), [PR 698 API](https://api.github.com/repos/LibVNC/libvncserver/pulls/698). The related experimental C fork branch `applevnchp-dev` resolves to [21307a4013bdcca569a9112b138d7d94ac3426a1](https://api.github.com/repos/Chapoly1305/libvncserver/commits/applevnchp-dev); its [pinned README](https://raw.githubusercontent.com/Chapoly1305/libvncserver/21307a4013bdcca569a9112b138d7d94ac3426a1/README.md) still contains the baseline feature table.
- **Confidence**: high
- **Why it matters here**: A C fork may reduce Swift integration friction compared with Python, but its full feature coverage, decoder patches and security cannot be inferred from issue checkboxes or a stale README. No fork audit or dependency adoption is complete.

## Finding: S05 — iShareScreen has two distinguishable, precisely identifiable candidates

- **Claim**: Original `renegadelink/iShareScreen` main resolves to `9ab40d3a3151524f954cff9d6239d891197c1705`; `Chapoly1305/iShareScreen` myMain resolves to `91c0409f7a2dc12d1671e7018fa11cb5296a35f4`. Both describe a Python High Performance client using HEVC 4:4:4 over UDP/SRTP and a wgpu viewer, not an embeddable native Swift session SDK.
- **Source**: [original commit](https://api.github.com/repos/renegadelink/iShareScreen/commits/main), [fork commit](https://api.github.com/repos/Chapoly1305/iShareScreen/commits/myMain), [fork/parent metadata](https://api.github.com/repos/Chapoly1305/iShareScreen), [original pinned README](https://raw.githubusercontent.com/renegadelink/iShareScreen/9ab40d3a3151524f954cff9d6239d891197c1705/README.md), [fork pinned README](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/README.md), [fork pyproject](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/pyproject.toml).
- **Confidence**: high
- **Why it matters here**: The fork adds protocol documentation and credential-store/Kerberos work, but integration means an audited engine boundary or substantial port, not a drop-in Swift package. Version metadata `0.1.0` is insufficient to distinguish these revisions.

## Finding: S06 — Both inspected iShareScreen revisions skip SRP server-proof verification

- **Claim**: `_read_srp_result` in both pinned iShareScreen auth.py files reads and discards M2 and accepts the server's result word; its own comment explicitly says M2 is not verified. The fork's `_phase_auth` also retries non-SRP authentication after an SRP `AuthError`.
- **Source**: [fork auth.py, lines 329–359](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/auth.py), [original auth.py](https://raw.githubusercontent.com/renegadelink/iShareScreen/9ab40d3a3151524f954cff9d6239d891197c1705/src/isharescreen/proxy/protocol/auth.py), [fork negotiation.py, _phase_auth](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py).
- **Confidence**: high
- **Why it matters here**: These revisions are not safe as-is for stored domain credentials under the charter's verified-endpoint and fail-closed rules; the upstream comment's dismissal of security importance is not accepted as a security conclusion. No exploit or complete cryptographic audit was performed here.

## Finding: S07 — Separate-session protocol logic exists, but includes forbidden fallback behavior

- **Claim**: The pinned fork implements post-ServerInit `SessionSelect` command 2 with encrypted username/password for an alternate user session, distinct from command 0 console sharing; its automatic choice defaults to console sharing and explicitly falls back to sharing if the choice callback throws. `_phase_session_select` treats any nonempty acknowledgement as enough to proceed rather than proving the resulting account GUID.
- **Source**: [pinned negotiation.py](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py), `_build_ss_cmd2_body`, `_phase_session_select`, `connect_and_negotiate` (approximately lines 336–520 and 751–815).
- **Confidence**: high
- **Why it matters here**: This is a valuable implementation lead for own-account GUI creation beyond ARD type 30, but the defaults violate the no-console-fallback veto. Requesting command 2, observing a prompt, or receiving an ack is not proof that images/input belong to the selected domain; GUID/session/display binding still requires independent evidence.

## Finding: S08 — Authentication must precede session credentials, but does not itself prove GUI identity

- **Claim**: The experimental pinned protocol specification separates authentication, ServerInit, record-layer setup and display/media negotiation; it explicitly says High Performance is a session property independent of authentication type and that a fetched RSA public key has no certificate chain. Its security section calls for pinning/TOFU, while only type 33 has byte-confirmed capture coverage at that revision.
- **Source**: [pinned experimental protocol document](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/docs/apple_vnc_rfc.md), status, §§3–6, 4.2.7, 13.1–13.4; [negotiation implementation](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py).
- **Confidence**: medium
- **Why it matters here**: Evidence supports separate trust gates, not a completed safe sequence: trusted endpoint provenance before any secret-bearing exchange; audited non-downgrading authentication and server proof; only then encrypted session-login credentials; independently verify account GUID/GUI-session/display binding before presenting the desktop or enabling input. First-contact TOFU over an unverified local port does not satisfy the charter. No established public cryptographic GUID attestation for Apple's framebuffer was found.

## Finding: S09 — The upstream session-description and source comments contradict each other

- **Claim**: The fork's protocol document labels display descriptor offset +0x96 as rotation and explicitly rejects it as an alternate-user-login selector, whereas negotiation.py comments still call the 0x07 value at +0x99 an alt-user hint preventing console capture.
- **Source**: [pinned protocol document §7.1](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/docs/apple_vnc_rfc.md), [pinned negotiation.py, alternate-session display branch](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py).
- **Confidence**: high
- **Why it matters here**: This exact contradiction makes a source-to-native session-routing probe essential; copying a magic field cannot be accepted as UX02 proof. Neither account selection nor console safety can be closed by documentation alone.

## Finding: S10 — Official HP limits are 4K and one active HP session per Mac

- **Claim**: Apple documents High Performance for Apple silicon/macOS 14+, UDP 5900–5902, one active HP session per Mac, and a maximum virtual-display size of 3840×2160 pixels or 1920×1080 HiDPI; authenticating as the currently logged-in user blanks hardware displays and prevents local use during HP sharing.
- **Source**: [Apple screen sharing type options, opened current macOS 27 guide](https://support.apple.com/guide/mac-help/screen-sharing-type-options-on-mac-mchl1883115d/mac).
- **Confidence**: high
- **Why it matters here**: HP cannot be assumed to deliver native 5K/6K or multiple simultaneous domain viewers; the currently logged-in-account behavior is particularly risky for same-host use. CHARTER makes HP optional if safety, sharpness and responsiveness are proven, so Standard/full-quality remains a legitimate research baseline, not a silent degraded fallback.

## Finding: S11 — TCP-only research observations were superseded by a UDP media implementation

- **Claim**: Issue 696's author first associated type 33 with HP and later corrected this to authentication-independent session behavior; a March comment reported no UDP observed, while the inspected iShareScreen README and protocol document describe TCP control plus SRTP/UDP media. These are different observations/modes, not evidence that a TCP SSH tunnel transports full HP media.
- **Source**: [issue 696 comment history](https://api.github.com/repos/LibVNC/libvncserver/issues/696/comments), comments 4078118191, 4095739761, 4671676745 and 4713275479; [pinned fork README, firewall](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/README.md); [pinned protocol §§3.4,10](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/docs/apple_vnc_rfc.md).
- **Confidence**: high
- **Why it matters here**: The existing TCP tunnel must not be relabeled HP. Exact active media paths, port ownership and same-host UDP behavior need later observation; Apple documents 5900–5902 while the candidate README describes flows on 5900/5901, so do not narrow service/network policy from the README alone.

## Finding: S12 — Apple documents another-Mac operation, not the required same-host topology

- **Claim**: The opened Apple Screen Sharing guide describes connecting to another Mac on the network, choosing Standard/HP and disconnecting; it does not establish concurrent same-host standard-account GUI creation, GUID binding, safe lock/unlock or reconnect preservation on macOS 27.
- **Source**: [Apple Share the screen of another Mac](https://support.apple.com/guide/mac-help/share-the-screen-of-another-mac-mh14066/mac), [Apple mode limits](https://support.apple.com/guide/mac-help/screen-sharing-type-options-on-mac-mchl1883115d/mac); [candidate session implementation](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py).
- **Confidence**: high
- **Why it matters here**: Same-host remains RESEARCH/native-proof-required, not documented support and not disproven. A native lab must distinguish new login, reconnect to existing GUI, target lock, controller lock and user switch; an in-session identity witness may be necessary but is not yet a chosen design. No unlock guarantee or destructive recovery is justified.

## Finding: S13 — Public session event taps are a candidate for shortcut routing, not a demonstrated solution

- **Claim**: Apple's public `CGEvent.tapCreate` supports active filters and can return null/strip unavailable event-mask bits; `.cgSessionEventTap` is documented at the entry of a login session. `tapEnable` documents disabled-tap callbacks when unresponsive or disabled by the user.
- **Source**: Opened Apple documentation JSON: [tapCreate](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgevent/tapcreate(tap:place:options:eventsofinterest:callback:userinfo:).json), [cgSessionEventTap](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgeventtaplocation/cgsessioneventtap.json), [tapEnable](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgevent/tapenable(tap:enable:).json).
- **Confidence**: high
- **Why it matters here**: A non-root focused-session capture prototype can investigate Command Space interception and remote RFB forwarding; keyDown alone is not sufficient proof. Focus, verified GUI identity, capture mode, lost permissions, disabled taps, held modifiers and a local escape must gate forwarding. The tapCreate text includes historical OS X/root guidance and is not a reliable current TCC permission matrix.

## Finding: S14 — Accessibility and listening permission checks are distinct public surfaces

- **Claim**: Apple exposes `AXIsProcessTrustedWithOptions` with an asynchronous prompt option that does not change its immediate trust result, and separate Boolean `CGPreflightListenEventAccess`/`CGRequestListenEventAccess` APIs; these do not document that one approval universally substitutes for the other.
- **Source**: Opened Apple documentation JSON: [AX trust](https://developer.apple.com/tutorials/data/documentation/applicationservices/1459186-axisprocesstrustedwithoptions.json), [listen preflight](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgpreflightlisteneventaccess().json), [listen request](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgrequestlisteneventaccess().json).
- **Confidence**: high
- **Why it matters here**: Onboarding should distinguish actual capability from a requested prompt; exact Accessibility/Input Monitoring requirements for the selected tap configuration, binary identity and macOS 27 must be measured in a signed native prototype, not granted or bypassed during this research.

## Finding: S15 — Secure Input deliberately blocks keyboard interception

- **Claim**: Apple's archived TN2150 states Secure Event Input prevents keyboard events reaching intercept processes, including event taps, and documents `IsSecureEventInputEnabled`; `VZVirtualMachineView.capturesSystemKeys` separately addresses sending shortcuts to a VM guest and defaults false.
- **Source**: [Apple TN2150](https://developer.apple.com/library/archive/technotes/tn2150/_index.html), [Apple capturesSystemKeys documentation JSON](https://developer.apple.com/tutorials/data/documentation/virtualization/vzvirtualmachineview/capturessystemkeys.json).
- **Confidence**: high
- **Why it matters here**: Never disable another application's Secure Input or treat root/VM APIs as a VNC shortcut solution. The note is archival (2007), so current denial/recovery behavior still needs native evidence; when capture cannot work, report it and preserve an escape path rather than claiming Command Space passed.

## Finding: S16 — AppKit separates local backing geometry and safe-area fullscreen

- **Claim**: Apple supplies `NSWindow.toggleFullScreen`, `NSScreen.safeAreaInsets` and `NSView.convertToBacking`; it says system fullscreen positions content within the safe area and warns that `backingScaleFactor` is not physical pixel density/native resolution and should normally not be used directly for layout.
- **Source**: Opened Apple documentation JSON: [toggleFullScreen](https://developer.apple.com/tutorials/data/documentation/appkit/nswindow/togglefullscreen(_:).json), [safeAreaInsets](https://developer.apple.com/tutorials/data/documentation/appkit/nsscreen/safeareainsets.json), [convertToBacking size overload](https://developer.apple.com/tutorials/data/documentation/appkit/nsview/converttobacking(_:)-4ra9y.json), [backingScaleFactor](https://developer.apple.com/tutorials/data/documentation/appkit/nswindow/backingscalefactor.json).
- **Confidence**: high
- **Why it matters here**: Public APIs support a native viewport/Space implementation without private window-server calls, but do not promise stable remote resolution or Space reuse. Record local points, backing size, received pixels and mapping separately; keep toolbar/menu overlays from renegotiating the remote display. Physical notch/monitor behavior remains untested.

## Finding: S17 — Candidate display metadata can differ from requested HiDPI geometry

- **Claim**: The pinned experimental protocol document distinguishes logical/scaled and backing geometry and directs clients to accept authoritative `AppleDisplayLayout` updates, including an observed reduction from 3840×2160 to 1920×1080; Apple separately documents dynamic resolution following the viewer window and limiting it to one HP virtual display.
- **Source**: [pinned experimental protocol §§7.2–7.5,8.4](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/docs/apple_vnc_rfc.md), [Apple guide, dynamic resolution and scaling](https://support.apple.com/guide/mac-help/share-the-screen-of-another-mac-mh14066/mac).
- **Confidence**: medium
- **Why it matters here**: A requested Retina/full-quality flag cannot count as UX03/UX05 evidence. Negotiate an approved fixed profile before presenting content, validate actual accepted dimensions, notify caps, and test pointer corners and overlays. Candidate dynamic-resize defaults may need removal rather than reuse.

## Finding: S18 — Candidate diagnostics can export decryption keys

- **Claim**: The pinned fork's session.py writes the post-auth transport key to a sibling `.key` file when its optional recorder is enabled, explicitly to decrypt captured session traffic.
- **Source**: [pinned session.py, _negotiate_and_burst](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/session.py), approximately lines 1359–1363; [negotiation.py recorder description](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/src/isharescreen/proxy/protocol/negotiation.py).
- **Confidence**: high
- **Why it matters here**: Synthetic packet research may be useful later, but production bug reports cannot inherit this path unchecked: transport keys and decryptable session-login credentials violate secret-free diagnostic requirements. Neither password masking nor Keychain use alone establishes safe artifacts.

## Finding: S19 — A per-domain capture agent is a larger alternative, not a login mechanism

- **Claim**: Apple describes ScreenCaptureKit as selecting/capturing screen content and audio into CMSampleBuffers with screen-recording permission; that opened public interface does not provide creation or unlocking of another user's GUI session.
- **Source**: [Apple ScreenCaptureKit documentation JSON](https://developer.apple.com/tutorials/data/documentation/screencapturekit.json), [screen-capture permission API](https://developer.apple.com/tutorials/data/documentation/coregraphics/cgpreflightscreencaptureaccess().json).
- **Confidence**: high
- **Why it matters here**: A Swift DomainAgent with authenticated IPC plus a custom media/input path remains a third research approach if Apple-client interoperability fails, but requires an already established correct GUI, per-session permissions and lock/background proof. It cannot silently solve first login, cross-account capture, Secure Input or unlock; no implementation revision exists to audit yet.

## Finding: S20 — Personal use does not automatically require public source release

- **Claim**: The pinned LibVNC README/header grant GPL-2.0-or-later, while both iShareScreen READMEs and the fork pyproject declare AGPL-3.0-or-later. GNU permits private GPL modifications without public release; AGPL §13 separately requires a corresponding-source offer to users interacting remotely with a modified version, not merely whenever the program opens a network socket.
- **Source**: [LibVNC pinned README, license/commercial FAQ](https://raw.githubusercontent.com/LibVNC/libvncserver/9b54b1ec32731bd23158ca014dc18014db4194c3/README.md), [LibVNC COPYING](https://raw.githubusercontent.com/LibVNC/libvncserver/9b54b1ec32731bd23158ca014dc18014db4194c3/COPYING), [original iShareScreen README](https://raw.githubusercontent.com/renegadelink/iShareScreen/9ab40d3a3151524f954cff9d6239d891197c1705/README.md), [fork LICENSE](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/LICENSE), [fork project declaration](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/pyproject.toml), [GNU GPL FAQ](https://www.gnu.org/licenses/gpl-faq.html#GPLRequireSourcePostedPublic), [AGPL full text §§2,5,6,13](https://www.gnu.org/licenses/agpl-3.0.html).
- **Confidence**: high
- **Why it matters here**: GPL/AGPL are not reasons to reject a personal-use experiment outright, nor permissive licenses for a future proprietary release. Keep license/notices and modification provenance; a Swift translation of covered source is not automatically a license escape. Review network-user and conveying facts before use; public distribution, source model and obligations need a new explicit decision. This is source-based license analysis, not legal advice.

## Finding: S21 — A repository SHA is not yet a reproducible, license-audited dependency closure

- **Claim**: The fork's pinned pyproject uses dependency ranges (including cryptography, pycryptodome, PyAV, wgpu, GLFW, pyperclip and PyObjC frameworks) rather than a complete exact artifact closure, and enables clipboard-capable dependencies and browser-proxy components outside the minimal native viewer need.
- **Source**: [pinned fork pyproject.toml](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/pyproject.toml), [pinned README](https://raw.githubusercontent.com/Chapoly1305/iShareScreen/91c0409f7a2dc12d1671e7018fa11cb5296a35f4/README.md).
- **Confidence**: high
- **Why it matters here**: Neither AGPL top-level metadata nor the claimed hardware decode path clears FFmpeg/PyAV build options, native wheels, codec terms or transitives. Before adoption, select only required components, pin artifacts, inspect their licenses/security and force clipboard/files off; no complete bill of materials or vulnerability-free claim exists here.

## Assigned questions — answers

- Transport a posloupnost ověření endpointu, autentizace a ověření GUI relace; prokázat fail-closed chování, same-host relace a zamčení, ne pouze existenci RFB autentizačního typu. → **Partial documentary answer; native proof outstanding.** S01–S12 distinguish ARD authentication, session selection and media. The iShareScreen command-2 implementation is a concrete own-user-session lead but both server-proof omission and console fallback are blockers as-is (S06–S09). A defensible proof sequence must establish trustworthy endpoint provenance before secret-bearing exchanges, verify the authenticated server without downgrade, send session-login credentials only on that verified path, then bind GUID/GUI-session/display before showing the domain or enabling input. A localhost address, RSA key fetched from that address, ServerInit name, command-2 ack or framebuffer appearance alone is insufficient. No reliable opened primary source proves safe same-host operation, GUID attestation or automatic unlocking on macOS 27. Reconnect, lock and user-switch need renewed identity gates and native negative scenarios, not credential typing into an unknown focus. References: S06–S12 sources; approved CHARTER vetoes and SC1/SC3/SC5.

- Technická a licenční vhodnost přesných verzí kandidátů, bezpečnost a kompatibilita s vybranou distribuční politikou; žádná závislost ještě není vybrána. → **Three approaches compared, none selected or accepted.** (A) Native Swift/AppKit wrapper over LibVNCClient 0.9.15 `9b54b1ec32731bd23158ca014dc18014db4194c3`: smallest C/Swift bridge and direct credential/frame ownership, GPL-2.0-or-later, but no session proof and known decoder advisories; exact patch baseline required (S01–S03). (B) Audited Apple-extension interoperability engine/port: compare original iShareScreen `9ab40d3a3151524f954cff9d6239d891197c1705` with Chapoly fork `91c0409f7a2dc12d1671e7018fa11cb5296a35f4`, both AGPL-3.0-or-later; most concrete media/alternate-session leads, but Python stack/Swift port cost, server-proof omission, downgrade, console defaults, key-export diagnostics and contradictory session comments require resolution (S05–S09/S18/S21). Experimental GPL C fork `21307a4013bdcca569a9112b138d7d94ac3426a1` is another implementation of approach B, not a fourth proven solution; PR 698 is unmerged and fork security/feature audit incomplete (S04). (C) Native per-domain ScreenCaptureKit agent plus custom authenticated transport: public capture surface and potential stronger explicit domain witness, no third-party implementation chosen, largest implementation/TCC burden and no provided GUI-start/unlock mechanism (S19). Apple Screen Sharing is only a manual diagnostic/comparison reference: opened documentation gives UI controls but no embedded-view/credential/session-attestation SDK proving it can replace the required own client. Native quality/latency thresholds remain unapproved and unmeasured. Personal-use license facts are S20; no public distribution policy was selected.

- Veřejná rozhraní pro klávesnici, potřebné souhlasy, Secure Input, geometrie/HiDPI a skutečné limity přenosu. capturesSystemKeys pro VM není důkaz pro klienta účtové domény. → **Public interface inventory established, behavior not proven.** Candidate host interception uses active session `CGEvent.tapCreate`, permission preflight/request and AX trust checks, plus disabled-tap handling; forwarding uses SessionClient key/pointer messages only after focus and GUI verification. Secure Input is a supported refusal boundary, not an obstacle to bypass. VM-only capturesSystemKeys does not transfer to this client (S13–S15). Native fullscreen/safe-area and backing conversions are public AppKit surfaces (S16); remote geometry is separately negotiated and confirmed, not inferred from backingScaleFactor or a Retina label (S17). Apple documents 4K/one active HP session/UDP 5900–5902 and Standard full-quality controls (S10–S11). Required proof still includes signed macOS 27 permission matrix, Command Space inside/outside focus, Czech/English/dead keys, modifier reconciliation, local escape under failure, actual framebuffer/sharpness/latency and physical notch/Space tests. HP itself is optional under CHARTER correction; full-quality outcome and honest caps are not optional.

- Podmínky závislostí pro nynější osobní použití; před případnou veřejnou distribucí vyžádat novou volbu licence a distribučního modelu. → **Personal-only research is compatible in principle with private use of these copyleft candidates, not a completed dependency clearance.** LibVNC GPL-2.0-or-later and iShareScreen AGPL-3.0-or-later terms are supported by pinned project declarations and opened license texts (S20). Private GPL modifications do not require public posting; modified AGPL network-user interaction and any conveying must be evaluated on actual architecture, not dismissed by the phrase personal use. Preserve upstream notices/source provenance; inspect the final native/transitive artifacts, codec terms and modifications before adoption (S21). No application license, public publication, proprietary carve-out, notarization/distribution workflow or complete dependency bill of materials is decided by this report. Future distribution requires a fresh explicit license/model ruling and compatibility review.

## Dead ends

- Treating ARD type 30 or successful account authentication as virtual GUI identity — baseline README only establishes an auth capability; experimental documentation explicitly separates session class. Dropped as proof, not treated as disproof of feasibility.
- Treating issue 696 checkboxes or its early comments as a settled protocol specification — later comments correct authentication/UDP assumptions; the pinned RFC calls itself experimental and contains revision gaps. Its session-field interpretation also conflicts with pinned code comments (S09).
- Adopting iShareScreen unchanged — static source has skipped M2 verification, authentication retry, console-sharing defaults and recorder key export. No build or live test was needed to identify these acceptance blockers; their full remediation has not been assessed.
- Inferring HP from an established TCP tunnel — opened Apple docs and candidate media implementation require UDP for the media path; framebuffer-only experiments do not establish streaming-mode equivalence.
- Finding an Apple public embedded Screen Sharing client SDK or a public same-host/GUID-attestation/unlock contract — no reliable source found in the opened Apple guides/API documentation and targeted search. This is a bounded null result, not proof no such interface can ever exist.
- Using capturesSystemKeys or ScreenCaptureKit as a shortcut to account-session creation — the former is guest-view-specific; the latter documents capture and consent, not another account's login or unlock.
- Assuming latest release means secure — upstream client advisories specifically cover the returned LibVNC 0.9.15 baseline; later fork/master fixes were not exhaustively audited. Server HTTP advisory findings were not conflated with the client attack surface.
- Apple documentation slug guesses for AX and overloaded convertToBacking returned 404; resolved official identifiers were then opened successfully and cited above. No unsupported content was filled from memory.
- Native interoperability, same-host sockets/UDP, first login, lock/reconnect, TCC prompts, physical display performance and full dependency licensing — intentionally not exercised. VM preparation and privileged lab work remain deferred by the charter; no host substitute tests or claims were made.
