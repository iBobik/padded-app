# Research Handoff

Phase: research
Status: complete
Intent: `.project/CHARTER.md`

## Dispatch

- `domain` — dispatched → `.project/research/evidence-domain.md` — laboratorní prostředí, hranice a proveditelnost VM runneru v rámci celého programu.
- `stack` — dispatched → `.project/research/evidence-stack.md` — přenos, autentizace, GUI relace, obraz a vstup; kandidáti a licence pro osobní použití.
- `pitfalls` — dispatched → `.project/research/evidence-pitfalls.md` — bezpečnostní důkazy, oddělení relací, TCC a selhání transportu/vstupu.
- `similar` — skipped → none — žádná samostatná otázka o konkurenčních produktech; přenosové kandidáty zkoumá stack.
- `capability-map` — dispatched → `.project/research/evidence-capability-map.md` — statické zmapování existujícího skriptu, chybějících schopností a hranic oblastí pro programovou roadmapu.

## Question assignments

- `` [RESEARCH] Transport a posloupnost ověření endpointu, autentizace a ověření GUI relace; prokázat fail-closed chování, same-host relace a zamčení, ne pouze existenci RFB autentizačního typu. `` → `stack`, `pitfalls`
- `` [RESEARCH] Technická a licenční vhodnost přesných verzí kandidátů, bezpečnost a kompatibilita s vybranou distribuční politikou; žádná závislost ještě není vybrána. `` → `stack`
- `` [RESEARCH] Veřejná rozhraní pro klávesnici, potřebné souhlasy, Secure Input, geometrie/HiDPI a skutečné limity přenosu. capturesSystemKeys pro VM není důkaz pro klienta účtové domény. `` → `stack`, `pitfalls`
- `` [RESEARCH] VM runner z účtu padded, ověřitelná identita guestu, síťová izolace, konzistentní obnova a laboratorní podpisový workflow; potřebné RAM a místo. `` → `domain`
- `` [RESEARCH] Statická inspekce padded.sh 0.4.11, přesné formáty metadat/credentials a regresní fixture; starší verze neslibovat jako ověřené bez zdrojů nebo vzorků. `` → `capability-map`, `pitfalls`
- `` [RESEARCH] Podmínky závislostí pro nynější osobní použití; před případnou veřejnou distribucí vyžádat novou volbu licence a distribučního modelu. `` → `stack`
