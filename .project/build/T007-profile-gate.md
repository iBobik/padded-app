# T007 — G1 supplied existing-server profile

Status: historical profile intake; see the current T007 resume gate below.

## Owner-supplied facts

- Owner selection verbatim: "macOS Sdílení obrazovky".
- Meaning: intended existing server is built-in macOS Screen Sharing. Exact macOS version/build, configured authentication/security profile, encryption and independently established peer/destination binding are not supplied.
- This identifies a desired server family only. It does not approve target discovery, DNS, contact, credentials, configuration changes, new listeners or native/VM effects.
- Follow-up owner answers verbatim: version — "Verzi zatím nevím"; login — "Uživatelský účet macOS".
- Required login is therefore an existing macOS account, not permission to switch to a separate legacy VNC password. Exact account-authentication mechanism, encrypted transport and peer binding remain unknown.

## Selection result

G1 remains incomplete. M2-D07 does not promise Apple compatibility; T007 Approach permits route A only for its exact independently authenticated encrypted-stream/inner-None profile and route B conditionally for compatible X509Plain, with additional requirements for C. Neither a macOS product name nor a VNC password establishes one of these profiles. Do not assume VeNCrypt, a safe Apple type-30 implementation, TLS, anonymous access or an approved tunnel.

Sources: `.project/research/SYNTHESIS.md` M2-D07 and remaining transport question; `.project/tasks/T007-reviewed-transport-closure.md` Context/Approach/AC1; `.project/plan/PLAN.md` G1/G2/closure/U5.

## Missing supplied facts

1. Existing server's macOS version/build: owner currently does not know; obtain later through existing authorized access, not a client probe.
2. Existing permitted login mode is supplied as macOS user account; exact wire security/authentication mechanism remains unresolved. Do not supply usernames/passwords or enable/change settings for this question.
3. Already-known transport encryption and independently established peer/destination trust facts. Unknown stays unknown; no scan/contact to infer them.

If these facts do not fit an approved route, return the dependent branch for bounded decision/planning rather than silently accepting an unsafe fallback or changing the server. T005 ordinary-launch evidence and wave-3 review also remain prerequisites to T007; collecting G1 facts does not bypass them.

## Subsequent supplied reference

Owner: "Viz @padded.sh a jeho volba connect". [Static comparison](T007-same-host-reference.md) identifies its local alternate-account SSH/Apple-client workflow and the current scope/order mismatch. It supplies no installed-version/live profile proof or engine acceptance. Resolve that bounded ruling instead of asking the owner to choose a generic server family again.

## Current T007 resume gate

- The approved [T007 task](../tasks/T007-reviewed-transport-closure.md) supersedes the generic A/B/C route and the old T005 sequencing above. T005 is landed (`cb2d665`); no T005 retest is needed here. An unknown live profile does not itself prohibit independent offline work.
- The [retained T007 review](/Users/padded/.gsd-path/projects/524389d5962fb1bb24f9803bfb06dd6c8a15019b6a8caa8e0bd712e393eef24d/23973938a37de3ffcb9ed594011016bea4d14c663e2f0a6c1c36e0f19926b87b/task/T007/Product/AppleProtocol/Provenance/checked-evidence.md) is static and unaccepted. It establishes neither a reviewed native backend and exact server-proof/record/selection path nor a trustworthy producer binding the approved account, current GUI session and display to the actual authenticated stream. The gap is not a claim of impossibility.
- PLAN wave 3 and the T007 acceptance criteria require actual evidence for both. Do not redispatch the same static work as implementation, rerun its refusal-only audit as acceptance, or advance T012/T008. The retained checkout remains untouched.
- Resume only on new, already-authorized evidence covering those mechanisms, or through evidence-backed contract recovery before selecting any new mechanism or effect. Exact live profile/build/geometry remain separate graduation inputs. No secret request, target contact, native witness, listener, account or configuration change is authorized by this review.
