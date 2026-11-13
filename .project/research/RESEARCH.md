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

## Execution boundary

Collected supplement: domain D15–D24, stack S18–S28, pitfalls P12–P21. All three child sessions reached terminal completion and their model assignments were released. One bounded format-only correction per report consolidated exact assigned answers and retained all original evidence; stack's confidence qualifications remain under Confidence limits. Standard [RESEARCH] markers now identify both C5 questions without altering their wording, intent criteria or permissions. No engine, target, live permission or native evidence was accepted. Older roadmap/program sequencing conflicts remain explicit owner handoff items, not resolved by research.

Recovery supplement — 2026-11-12: C5/C6 and matching CHARTER order correction are approved; UI and a securely gated existing-server VNC branch now precede VM work. Reuse prior sourced laboratory findings and original question answers without duplicate investigation or new native claims. Researchers preserve existing report content and add cited C5/C6 findings plus exact answers to their new assigned rows. Domain investigates protocol/security/trust/server-profile and consent boundaries; stack compares two or three concrete inspectable transport strategies and fits one product frontend to the actual code; pitfalls checks client/parser/credential/reconnect/privacy failures against the mapped and current sources. No researcher selects an engine, rewrites program decisions/roadmap, or fabricates server approval. Original dispatch rows remain the output mapping; similar remains skipped because no separate comparable-product question exists.

Live public documentation/source web-reading confirmed by parent opening RFC 6143 on rfc-editor.org; every researcher independently checks cited primary sources. Allowed research effects are public-source reading and static local source/retained-evidence inspection only. No test-server DNS/probe/connection, scan, socket listener, credentials, build/test/Verify, package installation, VM or host configuration effects. No live VNC endpoint/profile has been approved. Any conflict between older roadmap/SYNTHESIS gates and the scoped higher user/charter correction must be identified for the deciding/roadmap owners; researchers cannot resolve it themselves. Do not research forbidden fallbacks or grant host/personal-secret access. Existing laboratory and task evidence stays historical and intact.

Owner ruling — 2026-11-09: “Povolit opravu (recommended)” authorizes one additional format-only correction round for assigned-question answer rows across the three reports, followed by full validation. No finding, source, approved criterion or effect permission changes.

VM preparation remains deferred. Research reads current primary sources and committed code/evidence only; no provisioning, allocations, boot, signing/consent mutations, account/service/Keychain access, host substitutes or repeated Verify execution. Native propositions that require the later approved lab remain unverified. The three fix-doc rulings remain an explicit planning queue, not researcher edits.
