# T007 — G1 supplied existing-server profile

Status: incomplete; no route selected, isolation/dispatch forbidden.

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
