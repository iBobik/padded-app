# T007 — comparison with padded.sh connect

Status: NEEDS-USER — scope/order clarification, not transport acceptance.

## Input

Owner reference verbatim: "Viz @padded.sh a jeho volba connect".

Read only `/Users/padded/padded-app/padded.sh`, version `0.4.12`, SHA256 `7e9c4b5cc3e30dbaf90a9a0c50bfe83c3ef0728ff18c7b9c81e28d3105aaf777`. Script was not executed, sourced, modified or committed. No live configuration, account, Keychain, listener, service or network probe was read/run.

## Observed source behavior

| Source | Observation |
|---|---|
| `padded.sh:3437–3442` | Domain short name argument; default SSH transport, default local forwarding port 15900. |
| `padded.sh:3467–3485` | Managed local domain identity/access and stored hardening checks before connect. These are source requirements, not checked host facts. |
| `padded.sh:3307–3309,3333–3359` | SSH authenticates the invoking controller at 127.0.0.1, forwarding 127.0.0.1:15900 to 127.0.0.1:5900. This is a same-host workaround requiring existing Remote Login, not an arbitrary remote server. |
| `padded.sh:3354` | First-use SSH key acceptance uses `StrictHostKeyChecking=accept-new`; it is not independent enrollment. |
| `padded.sh:3487–3495` | Direct loopback mode is an explicitly unverified compatibility alternative, not a proven supported path. |
| `padded.sh:3499–3520` | Optional password copy reads the controller's login Keychain and uses the pasteboard. Current app credential rules prohibit importing that recipe. |
| `padded.sh:3524–3541` | Opens `vnc://<domain>@<loopback endpoint>` in external Apple Screen Sharing. Apple owns authentication/rendering/input; the script does not supply an embeddable VNC engine or prove the selected GUI stream. |

This is useful evidence about the intended workflow, not proof that a specific installed host/service/profile is currently configured, approved, compatible or safe.

## Comparison with current authorities

- CHARTER Summary and goals already name the eventual replacement of padded.sh plus Apple Screen Sharing with an owned native account-domain session. We should not treat the user's original product goal as an unknown generic remote-server product.
- CHARTER correction at lines 111–114 and INTENT SC5/SC6 distinguish owned UI, a specific existing-server client and later independent account-domain proof. The same shared frontend is mandatory; an external-viewer launcher does not satisfy it.
- Program SYNTHESIS D02 explicitly places the Apple alternate-account interoperability prototype in M003 after required M002 native laboratory acceptance. Its candidate security gate is mandatory before secrets. D03 rejects localhost/root-listener/SSH-success heuristics as proof of the eventual domain GUI stream.
- Milestone SYNTHESIS M2-D07 does not select an Apple-compatible engine. T007's conditional A/B/C profiles cannot be declared a match from this shell recipe: its Apple account authentication is delegated to Apple's client; account password auth is not implemented by T006's inner-None parser.
- Milestone SYNTHESIS M2-D08 forbids persistent/personal Keychain access and clipboard/argv/environment credential transfer. An SSH outer stream would need separate exact review, independent peer/destination binding and nonpersonal inputs; the shell's default is not approved by reference.
- The owner's supplied facts remain macOS Screen Sharing and macOS-account login, with version unknown. The reference clarifies a same-host alternate-account workflow, but does not silently grant a milestone-order change, candidate acceptance, Remote Login/listener effects, account access or live U5.

## Boundary and proposed next ruling

No product, INTENT, synthesis, roadmap or task contract changed. T005 repaired UI remains retained/unaccepted pending genuine independent ordinary-launch evidence; T006 remains landed. T007 was not isolated/dispatched.

To deliver the full `connect <domain>` outcome now rather than merely keep it as the eventual reference, the legal owners must explicitly reconcile the current M002/M003 ordering and decide the exact same-host transport under the unchanged security constraints. Build cannot copy the script or label a generic RFB connection as an authenticated domain session.

Recommended next action: **prepare a controlled scope/order amendment for review**, because the concrete supplied reference concerns the product's original same-host account workflow, while the current pre-VM task contract does not establish that capability. This authorizes only preparing a correction through legal recovery, preserving retained work, landed contracts and safety gates. It is not approval of the future amendment/plan or of live/system/VM effects. Do not request another generic server choice.

Alternatives:

1. Keep current M002/M003 order: complete current UI evidence and only implement T007 if a genuinely compatible approved existing profile is supplied; the shell's alternate-account result remains M003.
2. Request an external Apple Screen Sharing launcher instead: this changes the owned-frontend success criterion and requires explicit Define approval; it cannot pass current SC5/SC6.

Before any recovery transition, preserve retained T005 work through the owning supported workflow, settle task/child/sidecar bookkeeping, and require the clean primary and recovery preconditions. Never discard the draft or repair metadata by hand merely to enter a phase.

## Preparation disposition

Owner selected verbatim "Připravit změnu (recommended)". [The prepared scope/order proposal](../plan/same-host-amendment.md) keeps owned UI, concrete same-host Apple client feasibility and exact credential/effect gates distinct from later full domain/lab proof. No canonical upstream contract was changed. The proposal also exposes the retained-started-T005 recovery precondition and a narrow preservation ruling; do not silently call that draft unstarted merely because canonical metadata is pending/null.
