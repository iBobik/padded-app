# Synthesis — M001 synthetic-walkthrough-and-proof-contracts

## Settled

- Rozsah M001 je schválený syntetický průchod s ohraničeným auditem a skutečně provedeným izolovaným testovacím prostředím bez credentials; nejde o nativní interoperabilitu. (ROADMAP.md M001, INTENT.md SC1–SC6)
- Modulární nativní Swift architektura, paměťové adaptéry a nahraditelná hranice SessionClient jsou převzaté, nikoli znovu rozhodované. (Program SYNTHESIS.md D01)
- Žádný kandidát není přijat beze změn; audit/provenance a negativní testy přesně označeného prověřeného výřezu mají předcházet jakémukoliv secret-bearing použití. Kompletní remediation a reálný přenos jsou pozdější branou. (Program SYNTHESIS.md D02, ROADMAP.md M001 SC5/M003)
- Endpoint, GUI/stream a generace se v tomto milníku modelují fail-closed; skutečný důkaz identity zůstává M003/M004. (Program SYNTHESIS.md D03)
- Geometrie a profil jsou oddělené od vzdáleného rozlišení, vstup je čistá podmíněná logika; žádný skutečný event tap nebo systémové souhlasy. (Program SYNTHESIS.md D04–D05, INTENT.md SC2–SC3/SC6)
- Pozorované legacy formáty a GUID vazby dostanou typované syntetické fixture; neprovádí se živá adopce, přístup ke Keychain ani širší přepis operací. (Program SYNTHESIS.md D06–D07, INTENT.md SC4)
- VM je výslovně odložená, nepovoluje se hostitelská náhrada privilegovaných testů. (CHARTER.md Corrections, program SYNTHESIS.md D08)
- Osobní použití, žádná veřejná distribuce ani šablony v M001. (Program SYNTHESIS.md D09)
- Všech 14 edge pravidel a 6 zákazů je potvrzených; plán mapuje všech šest SC a všechny tři deklarované uživatelské plochy. (INTENT.md C2, Edge coverage, Prohibitions)
- INIT_PLAN.md a padded.sh jsou pouze lokální necommitované vstupy, nejsou automaticky v čerstvém worktree. Použít committed evidence nebo výslovně zprostředkovaný hash-ověřený read-only vstup; nic nepředstírat ani skrytě nekopírovat do Gitu. (INTENT.md C1, Constraints)

## For the planner

- **Wave-1 blockers**: Ověřit bez instalací připravenost nástrojů; zpracovat riskantní formáty, protokolové/refusal kontrakty a izolovaný neautentizující harness. Důkazy patří jen přesně spuštěnému kódu. Žádné odložené nativní nejistoty neprohlašovat za vyřešené.
- **Walking skeleton**: Jasně označený přehled fixture → GUID výběr → fake endpoint/auth/GUI → syntetický framebuffer s profilem a překryvy → čistá vstupní rozhodnutí → odpojení/reconnect s čerstvou generací a zachovanou ukázkovou prací; viditelná bezpečnostní diagnostika včetně výsledků izolovaných testů.
- **Pitfalls → tasks**: Duplicity/jiné GUID a raw plist typy → typovaný importer; stale generace a falešný GUI důkaz → model bezpečného odmítnutí; změny rozměrů/překryvů → viewport a pointer testy; ztráta fokusu/stisky → čistá vstupní logika; M2/downgrade/console fallback/key export/decoder vady → bounded audit a negativní harness bez skutečných připojení; fake-pass jako nativní důkaz → jasné UI a přesné rozsahy receiptů.
