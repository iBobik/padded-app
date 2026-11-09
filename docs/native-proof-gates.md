# Native proof gates — specifications, NOT runtime results

Authority: [program synthesis D02–D05/D08](../.project/SYNTHESIS.md),
[charter](../.project/CHARTER.md), inherited
[stack research](../.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-stack.md) and
[lab research](../.project/archive/001-synthetic-walkthrough-and-proof-contracts/research/evidence-domain.md).
Status of every native gate below: **outstanding/blocked for dependent work**.
No model result, source review, VM screenshot, requested profile, successful
socket/auth acknowledgement or signed-binary presence substitutes for evidence.
This task implements no native crypto, lab runner, helper, capture or lifecycle.

## Common redacted receipt contract

Each later native gate must retain: gate ID/version; unique run ID/timestamps;
reviewed source revision and exact source/artifact/transitive hashes and notices;
toolchain/SDK/OS build; hardware and approved test environment; user approval
reference/scope; authenticated lab guest/run and network policy if applicable;
synthetic controller/domain GUIDs and account incarnation; fresh connection
generation and challenge lineage; independently enrolled endpoint provenance
bound to the actual connection; exact auth/session/media path; requested profile
and actual received geometry; permission/focus/capture state where relevant;
case IDs, expected/observed outcomes, pass/fail/blocked; artifact paths/hashes;
remaining blockers and explicit dependent-work disposition.

Never retain passwords (even synthetic system-account passwords), transport keys,
raw key events, personal data, secret-bearing URLs/argv/environment/logs/crash
reports or decryptable login captures. Redaction must be checked against the
actual retained artifact set. Missing evidence is blocked, not inferred pass.
No host sudo or implicit services/helper/consent approval. Any concrete host
effects require separate approval; deferred lab work is not replaced on host.

## D02 — Exact remediated interoperability closure

Prerequisites: minimal exact source/artifact inventory; provenance and applicable
license/notices/codec/transitive review; reproducible local toolchain readiness;
bounded isolated **non-secret** parser/decoder negatives first. Specify real auth
and crypto review and independently enrolled server trust before secret exchange.

Required evidence: audited M2/server-proof verification (not result-word success),
strict no-downgrade negotiation, removed console/anonymous/error fallback,
removed recorder key export/secret captures, exact remediation of both Tight
advisories, unsolicited-encoding refusal and bounded malformed/truncated/length/
dimension/overflow/row/output negatives against the actual selected code. Include
valid controls and deliberately failed assertion retention. C-fork patch state
remains unknown until exact reviewed evidence exists. The M001 original model
does not supply these upstream receipts.

**Stop:** no credential-bearing candidate execution, including synthetic system
passwords, until the above closure/remediation gate is satisfied. Engine
acceptance additionally waits for D03–D05 and licensing/approved quality receipts.
On failed interoperability proof stop expansion and revisit D02's bounded design;
do not silently replace the engine or begin broad lifecycle work.

## D03 — Endpoint and actual GUI/stream binding

Prerequisites: D02; prepared approved lab where needed; independently enrolled
endpoint continuity, not localhost/port/PID/name/SSH success or first-contact TOFU.

Required evidence: bind enrollment to the **actual connection**; authenticate
server without downgrade; only then encrypted alternate-session credential
exchange; fresh connection-scoped challenge tying authenticated witness,
controller/domain GUID, current GUI session, selected display and **actual image
stream**. A generic witness saying the right GUID, command-2 ack, ServerInit
name or plausible screenshot is insufficient. Prove selected standard-account
same-host GUI while controller remains logged in. Keep frames hidden/untrusted
and input disabled until all bindings pass.

Cases: bad endpoint/key, occupied/replaced port after preflight, wrong account or
incarnation, unknown/missing proof, wrong display/stream, replayed or reordered
challenge, console/user switch mid-stream, stale generation, transport loss,
new session and existing-session reconnect, target lock/controller lock. Every
reconnect/replacement/switch invalidates old bindings; no stale credentials/input
or releases migrate to a new generation. Lock is distinct from auth failure.

**Stop:** without stream-bound native identity/coexistence/reconnect negatives,
no trusted real display/input, no D02 graduation and no broad lifecycle rewrite.
Failure requires technical redesign, never credential typing into unknown focus,
console fallback, forced logout/restart or destructive recovery. Any manual-unlock
limit needs explicit user acceptance before release; it is not pre-approved here.

## D04 — Physical profile, received geometry and measured outcome

Prerequisites: approved physical displays/test effects, D03 trusted stream,
measured candidate modes/caps and **user-approved** quality/profile/latency
thresholds before pass/fail acceptance. No numeric product target is invented.

Required evidence: actual hardware/display identifiers and OS, notch/safe-area,
monitor origins, local points/backing pixels separately from actual received
framebuffer, refresh/media mode, mapping transform, negotiated profile and caps,
measured sharpness/latency method/results versus approved thresholds. Persist
supported profile before presentation after fullscreen settles. Exercise corners,
negative origins, HiDPI, notch/non-notch, internal/external displays, fullscreen
Space/window reuse and reconnect, overlay/menu stability, genuine profile/display
changes and unplug. Local overlay changes must not renegotiate remote geometry.
Record expected versus accepted dimensions, including refused/unsupported modes.

**Stop:** no physical support/quality acceptance without these receipts; no 4K
stream called 5K/6K, backingScaleFactor called pixel density, requested Retina flag
called received quality or VM/virtual display called physical proof. HP is optional,
not an automatic fallback; caps/degradation require honest visible disposition.

## D05 — Signed native consent, focus, shortcut and escape

Prerequisites: separately approved routing policy for other shortcuts and exact
escape chord; separately approved native effects; D03 generation binding; signed
minimal non-root public event-tap prototype on the target OS. Pure M001 routing
tests do not authorize enabling capture or requesting TCC permissions.

Required evidence: binary identity/designated requirement, OS/SDK/tap configuration
and minimal event mask; actual Accessibility and Input Monitoring preflight,
request, consent/denial/revocation matrix; active app/key window/framebuffer focus,
explicit capture and verified-generation gates. Prove Command Space exclusively
routes to the domain only inside those gates and remains host-owned outside;
Czech/English/dead-key behavior; focus/capture/permission/transport loss,
disabled/timeout taps, held modifiers, delayed releases and reconnect generation.
Clear local keys immediately; release only to still-authenticated original
generation and report undelivered releases. Test local disengage and
transport-independent fullscreen exit under failure. Observe foreground/background
Secure Input refusal and safe recovery without capturing raw keystrokes.

**Stop:** no native capture before policy/consent approval; no UX input acceptance
without signed native/physical evidence. Secure Input unavailable means blocked
capability, never bypass/disable another app's protection. Root is not consent;
VZVirtualMachineView.capturesSystemKeys and a global NSEvent monitor are not proof
of this account-domain routing contract.

## D08 — Deferred authenticated disconnected-first lab

Prerequisites: user later confirms VM preparation, location, capacity, configuration,
applicable macOS/runner terms and synthetic-only identities. No request or VM
allocation/setup is made now. No host-privileged substitute is permitted.

Required evidence: actual non-admin app-based runner/entitlements; pinned consistent
shutdown golden base plus complete per-run writable disks, auxiliary storage,
machine identifier and configuration. Authenticate runner-owned guest/run/control
endpoint before any privileged suite, with allowlisted synthetic GUIDs and strict
VM-bound enrollment (not a marker, IP, shared hardware identifier or accept-new).
Prove allowlisted code/artifact transfer without personal host mounts/Keychain/
SSH agent/clipboard/USB/cloud/production keys or secret recordings. First boot is
network-device-free. If connectivity becomes necessary, require separately audited
app-managed restricted path with observed host/LAN/inbound IPv4 **and** IPv6 denial,
not NAT/host-only labels. Record interface configuration and negative reachability
evidence using approved synthetic targets, not personal services.

Recovery/capacity evidence must restore the **complete** shutdown-state set after
crash, prove clone isolation, configuration/base compatibility and all external
resource recovery. Live runtime snapshots or disk overlay alone are insufficient.
Measure restore image minimums, actual peak workload RAM/disk, retained artifacts
and headroom; 32 GB host RAM or free-space observation is not capacity proof.
Record stable lab signing separately from release identity and actual subsystem
consent; signing grants no blanket permissions. First-boot provisioning is not an
existing-account repair API.

**Stop:** all VM-dependent/privileged suites and helper/lifecycle rollout remain
blocked until authenticated identity, network denial, artifact channel, complete
recovery/capacity and user preparation gates pass. Lab graphics/input do not
graduate D04/D05 physical claims. Any proposed host services/helper installation
still needs its own explicit effects approval.
