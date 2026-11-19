# T005 — authoritative retry failed; owner ruling required

Status: build blocked; allowed failed-implementation retry exhausted.
No product landing or task acceptance.

## Checked evidence

- Retry recorded base: `70d74505770d97b12662551fc2f9a946f0467fe6`.
- Parent finish receipt: `/Users/padded/padded-app/.git/gsd-path/dispatch/gsd-path-M002/9ac430999d0944fb7340ccfb5a3faca7a98cff5e/T005/manual-2026-11-18T234421+0000/verify.json`.
- Evidence root: `/private/var/folders/44/hzrd8v4j0dz9p1f0s728tf0r0000gs/T/opencode/padded-product-ui-rk4li_al`.
- `command-007.log`: all37 actual Core cases pass, zero failures.
- `command-026.log`: input-queue-bound mutation compiles. Intended assertion at LifetimeTests.swift:108 fires: actual65 versus expected64. The same process subsequently traps at ProductCore/SurfaceResources.swift:19 (`precondition(inputJobs.count < 64)`) and exits with signal5.
- The verifier returns nonzero: `mutation not rejected at intended runtime assertion: input-queue-bound`. A runtime assertion followed by a process crash is not accepted as a clean intended negative control. No reason to weaken that rejection rule has been established.
- This differs from the first authoritative failure, whose initial frame-readiness test now passes. It does not retroactively turn that first failure green.
- Forensics diagnose returned ok with retained-worktree information only. Parallel T005 dispatch was deactivated before blocked bookkeeping. Current candidate, deployed bundle, source snapshots, prior observations and failure artifacts remain preserved.

## Narrow proposed continuation

Authorize exactly **one additional bounded repair attempt** beyond the default
retry cap, limited to diagnosing and correcting this mutation-control execution
and cleanup. Root-cause evidence must distinguish the deliberately widened
primary admission from the independent retained-input safety bound; do not
assume the process trap proves a healthy negative test.

No dropping/skipping assertions, suppressing unexpected crashes, resetting
production counters, relaxing the real64-input limit, weakening surface
revocation, removing the secondary production safeguard or accepting compile/
timeout/crash as negative evidence. No new product feature, live VNC, account/
credential/service/VM effect, capture allowance or acceptance waiver.

Follow ordinary preservation/clean-retry workflow, produce focused positive and
intended-runtime-failure evidence, recheck relevant observation binding and run
authoritative default Verify through the normal finish workflow. Another failure
stops for the owner again. This proposal authorizes nothing until the owner
chooses it.

Alternatives: retain the blocked candidate without further work, or request an
independent static diagnostic review before deciding. No third attempt or new
coder has been launched.

## Owner decision

User selected `Nejprve nezávislá diagnóza`.
Authorize only a fresh independent **static** diagnostic assessment of the
retained failure/source. No implementation, mutation execution, test/Verify
rerun, retry-cap increase, acceptance or effect is authorized by this decision.
The build remains blocked until the diagnostic is reviewed and the owner rules
on any proposed next action.

## Ruling after independent diagnosis

After the interrupted question was explicitly presented again, user selected
`Bezpečně ukončit test (Recommended)`.

This authorizes exactly one additional bounded clean repair attempt beyond the
default retry cap, limited to option1 of
[the independent diagnosis](T005-input-queue-diagnosis.md): test failure/unwind
design and cleanup. Preserve healthy cross-controller64-input behavior, refusal
after cancellation, origin-only/undelivered releases, zero final actual work and
stale-write refusal. Any intended mutation failure remains an actual failed
test with safe fixture unwinding, not a skip, success, suppressed crash or
production-counter reset.

No coupled-mutant redesign, production64-limit/secondary-safeguard change,
verifier acceptance of signals, unrelated implementation, extra capture,
credential/live/server/VM effect or acceptance waiver is authorized. Require
focused executed positive/negative evidence and normal authoritative default
Verify with current binding. Another failure stops for the owner; this is not
an unlimited retry grant.
