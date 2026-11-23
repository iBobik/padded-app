# Research Handoff

Phase: research
Status: complete
Intent: `.project/intent/INTENT.md`

## Dispatch

- `domain` — dispatched → `.project/research/evidence-domain.md` — Zachované laboratorní podklady; C5/C6 protokol, autentizace versus identita a šifrování, neprivilegovaný klient a hranice schválení cíle.
- `stack` — dispatched → `.project/research/evidence-stack.md` — Zachované laboratorní podklady; C5/C6 srovnání tří konkrétních VNC strategií, jejich closure a společný produktový frontend.
- `pitfalls` — dispatched → `.project/research/evidence-pitfalls.md` — Zachované laboratorní podklady; C5/C6 skutečné parserové, credential, asynchronní, vstupní a privacy mezery.
- `similar` — skipped → none — Žádná samostatná otázka na srovnatelné produkty; relevantní primární implementační příklady mohou být zdrojem standardních dimenzí.

## Question assignments

- `` [RESEARCH] Skutečný app runner launch/configuration/boot, ověřený enrollment/kanál, host/LAN/inbound IPv4/IPv6 odmítnutí, úplná obnova a podpisová kontinuita; příslušné podmínky před provisioningem; minimum image a peak workload disk/RAM/rezerva, nikoli vymyšlená GB alokace. `` → `domain`, `stack`, `pitfalls`
- `` [RESEARCH] Ověřit skutečnou připravenost nástrojů a host/guest verze v dovoleném prostoru před závislou prací. Samotná cesta nebo deployment target není důkaz a nedává oprávnění k instalaci. `` → `stack`
- `` [RESEARCH] Jakou neprivilegovanou práci lze bezpečně provést před pozdější přípravou při zachování úplných nativních kritérií M002? Žádný dílčí model/dokumentace nenahradí SC1–SC4. `` → `domain`, `stack`, `pitfalls`
- `` [RESEARCH] Který přesně prověřitelný klientský transport/auth/decoder pro konkrétní typ existujícího VNC serveru umožní neprivilegovaný macOS provoz, ověřenou protistranu, bezpečné credentials a lokální adversariální testy bez VM? Porovnat dostupné strategie a migraci od syntetické SessionClient hranice; žádný engine dosud přijat není. `` → `domain`, `stack`, `pitfalls`
- `` [RESEARCH] Jak dodat jeden skutečný produktový frontend s jasně odděleným demo/reálným adaptérem, normálním lokálním spuštěním bez admin práv a hodnotitelným přehledem/editorovým/relacovým UX; jak testovat reálné frames/input/fullscreen/reconnect a neukládat osobní obsah do důkazů? `` → `stack`, `pitfalls`
- `` [RESEARCH] Přesný Apple account-auth profil pro cílovou verzi macOS, neprivilegovaná same-host nativní integrace, bezpečné ověření endpointu a konkrétně schválené plochy, kryptografické důkazy před credentials, minimální source/bridge/codec/license closure a skutečné necredentialové negativní testy. Původní A/B/C ani script `connect` nejsou přijaté řešení. Nepodporovaný/nebezpečný profil se zastaví, nemění server. `` → `domain`, `stack`, `pitfalls`

## Execution boundary

C10 supplement — 2026-11-23, recovery base `fecb8429e2b343363c0ebee5eb8399b4eb5d3f2d`.
Only `research_stack` reopens the sixth assigned Apple account-auth
question, for the production SC6 delta in approved INTENT C10. Carry the
six exact existing question assignments and all prior answers; no new
domain/pitfalls/similar dispatch. Distinguish the observed `launchd`
listener from proof of a specific TCP peer. Assess use as the newly
accepted per-attempt preflight, and identify separately the remaining
account login, authenticated records, explicit alternate-session grant,
bounded decoding and account/display/stream proof obligations. Public
documentation reading was reconfirmed with RFC 6143. Read-only public
sources and offline static inspection only; no VNC contact, Apple
outreach, credentials, accounts, permissions, capture, config changes,
builds, listeners, tunnels or VM effects. C9's distinct gates stand.

C10 collection: `research_stack` — `ses_df7de293affevzLyFjA4xBfWIK`,
model-policy scope `M002/active/recovery-fecb8429/research-c10`, returned
terminal completion with S44–S49 (49 stack findings total). Prior evidence
and the six assigned answers carry forward. C10's build-specific preflight
can be assessed offline; the exact supported Apple live profile and the
required current-surface witness are unestablished. No target contact.

C9 supplement — 2026-11-21: preserve prior assignments and findings; only
the `stack` dimension's existing exact Apple account-auth question reopens
for the 26B131 **view-only demo** delta. The approved demo exception removes
the automatic desktop-proof prerequisite only for the isolated preview;
independent peer trust before sensitive responses, record integrity, exact
alternate-session selection, and bounded receiver remain required. Scope
is static reading of public sources, installed SDK declarations and retained
evidence only. No build, credentials, target contact, authorization changes,
live inspection, third-party execution, or VM preparation. `domain`,
`pitfalls`, and `similar` have no new dispatch; existing assigned answers
remain. The historical completion below applies to C7, not this in-flight
supplement.

C9 collection — `research_stack` completed and was released. The supplement
adds S39–S43 without replacing earlier answers. The research handoff validator
passed all six assigned questions. No compatible authenticated 26B131 path
was established; this is an evidence result, not authorization to implement
or contact the local service.

C7 supplement — 2026-11-16: owner approved INTENT C7/C8, SC6 clarification, E17–E18/N7 and CHARTER C7 with "Schválit korekci (recommended)". Existing five question rows and their sourced reports remain settled inputs, not redispatched experiments. Each dispatched dimension preserves its full prior report and appends only the new exact-question answer, findings and qualified implications for its older client answers. Domain covers Apple protocol/account-session versus endpoint trust and documented support; stack compares two or three concrete native integrations for the supplied Apple family and real Product seam; pitfalls checks already observed unsafe candidates, current source gaps and the required nonsecret negative/stream-binding proof. Similar remains skipped. Public live web-reading was reconfirmed by parent opening RFC6143 in this round; every researcher must actually open cited sources. Unknown actual target OS/profile/permissions remain unknown. No local script execution, test/Verify/build, host account/service/Keychain/SSH agent access, target probing/contact, listeners/tunnels, secrets, permission/signing/VM effects or candidate acceptance. Dormant T005 is preservation evidence only, not a child working root. Old D02/ROADMAP sequencing versus approved higher C7 is a conflict to cite for legal owners, not researcher authority to edit or decide.

C7 active native child assignments (not completion receipts):
- `research_domain`: `ses_e1b5cf343ffeZHhVqOdPWgWax0`.
- `research_stack`: `ses_e1b5cf33effeSPHgbJxshT2r04`.
- `research_pitfalls`: `ses_e1b5cf339ffeitYxnbMVaSJETE`.
- Model-policy scope: `M002/active/recovery-9ac43099/research-c7`; each resolver returned ready with inherited native controls. Parent must collect, validate and release each assignment before the research gate. No child may delegate.

C7 collection — domain initial return: D25–D32 added (32 findings total), source-boundary and uncertainty retained. Per-dimension selected-runtime validation rejected the new answer outside its single canonical section: `.project/research/evidence-domain.md assigned-question answers do not match RESEARCH.md`. Forensics diagnostic status `ok` does not clear this artifact error. Parent released the terminal assignment, re-resolved it and sent its one complete format-only corrected brief to the same `research_domain` child. Pending corrected return; no domain gate pass or whole-research completion claimed.

C7 subsequent collection:
- Domain corrected return: child recorded selected-runtime domain validation PASS (4 assigned answers, 32 findings, one canonical answers section); assignment released after terminal completion. All claims/sources/uncertainty preserved. Whole-manifest parent gate still pending.
- Stack returned S29–S38 (38 findings total); parent per-dimension selected-runtime `_validate_evidence` passed against actual manifest assignments. Terminal assignment released. Three concrete approaches are evidence comparisons, not accepted engines; actual source/closure/surface proof remains unresolved.
- Pitfalls initial return P22–P31 (31 total) failed selected-runtime validation with exact message `.project/research/evidence-pitfalls.md finding has invalid Confidence: high for missing profile and inspected behavior; low for compatibility with the actual unknown target.` Diagnostic status `ok`; parent released and re-resolved the assignment, then sent its sole complete format-only correction for all Confidence encodings and consolidation of the new answer into the single canonical section. Corrected return pending, no partial research pass.

C7 final collection: all three children terminal and all assignments released. Pitfalls corrected return records per-dimension validation PASS (5 assigned answers, 31 findings, exact Confidence enums with qualifications preserved). Domain/stack results above and this corrected result supersede the earlier pending collection notes. C7 adds D25–D32, S29–S38 and P22–P31; prior findings/answers remain. No engine/source closure, actual approved-surface binding, native/live effect or T005 acceptance follows from structural completeness. Parent runs the full research gate over all six question assignments before transition; deciding owns technical commitments and legal program-order escalation.

Collected supplement: domain D15–D24, stack S18–S28, pitfalls P12–P21. All three child sessions reached terminal completion and their model assignments were released. One bounded format-only correction per report consolidated exact assigned answers and retained all original evidence; stack's confidence qualifications remain under Confidence limits. Standard [RESEARCH] markers now identify both C5 questions without altering their wording, intent criteria or permissions. No engine, target, live permission or native evidence was accepted. Older roadmap/program sequencing conflicts remain explicit owner handoff items, not resolved by research.

Recovery supplement — 2026-11-12: C5/C6 and matching CHARTER order correction are approved; UI and a securely gated existing-server VNC branch now precede VM work. Reuse prior sourced laboratory findings and original question answers without duplicate investigation or new native claims. Researchers preserve existing report content and add cited C5/C6 findings plus exact answers to their new assigned rows. Domain investigates protocol/security/trust/server-profile and consent boundaries; stack compares two or three concrete inspectable transport strategies and fits one product frontend to the actual code; pitfalls checks client/parser/credential/reconnect/privacy failures against the mapped and current sources. No researcher selects an engine, rewrites program decisions/roadmap, or fabricates server approval. Original dispatch rows remain the output mapping; similar remains skipped because no separate comparable-product question exists.

Live public documentation/source web-reading confirmed by parent opening RFC 6143 on rfc-editor.org; every researcher independently checks cited primary sources. Allowed research effects are public-source reading and static local source/retained-evidence inspection only. No test-server DNS/probe/connection, scan, socket listener, credentials, build/test/Verify, package installation, VM or host configuration effects. No live VNC endpoint/profile has been approved. Any conflict between older roadmap/SYNTHESIS gates and the scoped higher user/charter correction must be identified for the deciding/roadmap owners; researchers cannot resolve it themselves. Do not research forbidden fallbacks or grant host/personal-secret access. Existing laboratory and task evidence stays historical and intact.

Owner ruling — 2026-11-09: “Povolit opravu (recommended)” authorizes one additional format-only correction round for assigned-question answer rows across the three reports, followed by full validation. No finding, source, approved criterion or effect permission changes.

VM preparation remains deferred. Research reads current primary sources and committed code/evidence only; no provisioning, allocations, boot, signing/consent mutations, account/service/Keychain access, host substitutes or repeated Verify execution. Native propositions that require the later approved lab remain unverified. The three fix-doc rulings remain an explicit planning queue, not researcher edits.
