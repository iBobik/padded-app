# Research Handoff

Phase: research
Status: complete
Intent: `.project/intent/INTENT.md`

## Dispatch

- `domain` — dispatched → `.project/research/evidence-domain.md` — Podmínky, povolené hranice laboratoře a rozdíl mezi dokumentací a nativním důkazem.
- `stack` — dispatched → `.project/research/evidence-stack.md` — Veřejná rozhraní Apple Virtualization, nástroje, signing a možnosti práce bez provisioningu.
- `pitfalls` — dispatched → `.project/research/evidence-pitfalls.md` — Enrollment, přenos, síťové odmítnutí, úplná obnova a failure/identity hranice proti skutečnému stavu kódu.
- `similar` — skipped → none — Žádná samostatná otázka na srovnatelné produkty; relevantní primární implementační příklady mohou být zdrojem standardních dimenzí.

## Question assignments

- `` [RESEARCH] Skutečný app runner launch/configuration/boot, ověřený enrollment/kanál, host/LAN/inbound IPv4/IPv6 odmítnutí, úplná obnova a podpisová kontinuita; příslušné podmínky před provisioningem; minimum image a peak workload disk/RAM/rezerva, nikoli vymyšlená GB alokace. `` → `domain`, `stack`, `pitfalls`
- `` [RESEARCH] Ověřit skutečnou připravenost nástrojů a host/guest verze v dovoleném prostoru před závislou prací. Samotná cesta nebo deployment target není důkaz a nedává oprávnění k instalaci. `` → `stack`
- `` [RESEARCH] Jakou neprivilegovanou práci lze bezpečně provést před pozdější přípravou při zachování úplných nativních kritérií M002? Žádný dílčí model/dokumentace nenahradí SC1–SC4. `` → `domain`, `stack`, `pitfalls`

## Execution boundary

Owner ruling — 2026-11-09: “Povolit opravu (recommended)” authorizes one additional format-only correction round for assigned-question answer rows across the three reports, followed by full validation. No finding, source, approved criterion or effect permission changes.

VM preparation remains deferred. Research reads current primary sources and committed code/evidence only; no provisioning, allocations, boot, signing/consent mutations, account/service/Keychain access, host substitutes or repeated Verify execution. Native propositions that require the later approved lab remain unverified. The three fix-doc rulings remain an explicit planning queue, not researcher edits.
