# T007 — offline recovery proposal

Status: reviewable proposal, not an approved plan or a transport decision.
No change to CHARTER, INTENT, PLAN, the landed T005/T006, or the retained T007
checkout. No target contact, system effect, test execution or new capture.

## What can be reused

- The landed Product already has the consumer boundary needed by either proof
  direction. `Product/Sources/ProductCore/Controller.swift:81–110` distinguishes
  peer verification, connection, and surface verification; it calls a
  separate verifier before allowing a frame and aborts on invalidation. This
  can consume a proven mechanism without another UI rewrite. Matching fields
  in that interface are deliberately not treated as proof.
- T006 remains independent offline RFB evidence, not Apple account-auth
  evidence. M2-D07 allows reuse only if a genuinely compatible post-auth byte
  boundary is established. Do not rerun T005/T006 to decide this.
- The [current gate](T007-profile-gate.md#current-t007-resume-gate) and the
  retained T007 review show that the approved source set already used by T007
  has neither a defensible exact native transport closure nor a current-stream
  proof producer. More tests of the refusal stub cannot close either gap.

## Recommended: one bounded expansion of offline source evidence

Keep the owned Apple same-host goal and pre-VM order. Open a bounded
evidence/plan recovery to admit **new public documentation, inspectable public
source and installed SDK documentation** for the two missing mechanisms.
Use source and documentation only in this tranche: no external code execution,
dependency installation, target/profile probes, credentials, host witness or
process setup, VM or capture. Do not treat a public repository as an approved
dependency. Record exact revisions, supported platform/version ranges, known
limits and provenance/licensing for any candidate.

| Evidence track | Exit needed before proposing implementation |
| --- | --- |
| Native transport | One identifiable native backend and versioned source/transcript evidence for independently trusted peer, server proof, authenticated records, terminal failure and explicit alternate-session selection. No protocol invention or weaker fallback. |
| Current-surface producer | One supported mechanism with evidence tying account, GUI session and display to the **same authenticated current stream**; identify its trust origin, invalidation contract, and what would be needed for a meaningful offline positive and switched/replayed-stream refusals. Account identity or desktop selection alone do not pass. |

Review the tracks independently, starting with the surface producer because it
can invalidate the approach even if transport is solved. If either track
lacks a concrete candidate, return one evidence-backed no-go for the checked
options, not another implementation retry or an impossibility claim. If both
have candidates, produce one reviewable plan delta with pinned inputs, exact
offline verification and stop conditions. Compatibility and all live effects
remain separate later gates. Keep T012/T008 stopped until T007 graduates.

## Alternatives

1. **Recommended — expand offline evidence only.** This addresses the known
   source-set gap without changing the approved goal, pre-VM order or security
   obligations.
2. **Open the fallback decision now.** Program SYNTHESIS D02 already identifies
   per-domain capture/transport with explicit login/lock design as a possible
   decision after failed interoperability. It is not selected or implemented;
   it would change the current built-in Apple transport scope and may require
   new native effects. Use the owning correction gates rather than changing
   T007 in Build.
3. **Hold.** Keep the landed UI useful in demo mode and preserve T007; neither
   T012 nor T008 becomes unblocked.

Sources: [approved plan](../plan/PLAN.md) wave 3 and early T007/graduate gates;
[milestone synthesis](../research/SYNTHESIS.md) M2-D07/D08/D11/D12;
[program synthesis](../SYNTHESIS.md) D02; [T007 task](../tasks/T007-reviewed-transport-closure.md)
AC1–AC5; [domain evidence](../research/evidence-domain.md) D31.

## Owner ruling

`Rozšířit rešerši (Recommended)`. Admits the bounded source/documentation
tranche above only. No transport selection, implementation, target access,
new system effects, or acceptance waiver.
