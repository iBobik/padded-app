# GSD Path Discussion — Dialogue

<!-- Written by gsd-path-discuss. Append turns; never rewrite prior turns. -->

## Turns

### D001 — 2026-11-09 — build/active — Nezávazný podnět: testování bez VM a fake-door UI

- **Thread**: T001
- **Reply to**: none
- **User (verbatim)**:

> /gsd-path-discuss Ulož předchozí návrh testování bez VM a fake-door UI jako nezávazný podnět pro přeplánování na hranici milníku, nikoli jako povinný follow-up blokující aktuální build. Nákup a ověření cloudové VM odložit do příslušného milníku.

- **Assistant**:

  **Outcome:** Podnět je uložen s `Follow-up: none`; neblokuje aktuální build. Zahrnuje fake-door UI bez systémových změn, pozdější testování proti ručně připravenému účtu a výběr, nákup i ověření cloudové VM až v příslušném milníku. Roadmapa ani stav pipeline se nezměnily.
  
  **Review:** [Podnět a závěr](/Users/padded/padded-app/.project/discuss/ANSWERS.md) · [Diskuse](/Users/padded/padded-app/.project/discuss/DIALOGUE.md).
  
  **Next:** Nyní není potřeba žádná akce. Podnět je určen ke zvážení na hranici milníku; automatické zapracování není garantováno.

- **Evidence checked**: .project/ROADMAP.md M001-M005; .project/intent/INTENT.md SC6 a Scope out; .project/CHARTER.md Constraints a vetoes; .project/SYNTHESIS.md D02/D03/D08; WORKFLOW.md program flow. discussion_records.py prepare potvrdil build/active, threads vrátil prázdný seznam. První append přes /dev/stdin selhal před publikací: append input must be a real file: /dev/stdin. pipeline_diagnose.py diagnose poté status ok, probes ok; pouze informační worktree task-t002-verify, bez zásahu do souběžného buildu.
- **Research**: Nový externí výzkum nebyl potřeba pro uložení podnětu. Kontext předchozího průzkumu, nikoli akceptace: https://nomac.app/docs/session a https://nomac.app/security deklarují samostatnou VM, admin a sudo bez hesla; https://nomac.app/docs/api a https://nomac.app/docs/session/desktop popisují SSH/API/desktop, ale negarantují manipulaci se systémovým VNC bez zásahu správního agenta či ztráty ovládání. NoMac zůstává kandidát: budoucí milník ověří root, druhý standardní účet/GUI, stop/start/reconfiguration VNC a nezávislé SSH/API recovery, síťovou izolaci, verzi OS, heslo v environmentu, automatické souhlasy a sdílenou schránku. Režim prompts ask sám nedokazuje odstranění ostatních problémů. Cena dříve dokumentovaná $0.015/min, minimum 1 minuta a kredit $10; v příslušném milníku znovu ověřit podmínky. Žádný nákup ani praktický cloudový test neproběhl.
- **Thread status**: final
