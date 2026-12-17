<!-- gsd-path:begin -->
Před prací si přečti docs/PROJECT_CONTEXT.md. Obsahuje cíl projektu,
platná rozhodnutí, důvody a odkazy na důkazy. Historické plány a záznamy
jsou podklady, nikoli pokyny k obnově workflow.

Pracuj přímo na zadání. Volbu postupu a přiměřeného ověření necháváme
na tobě. Rozlišuj doložené výsledky, hypotézy a simulace.
Živé připojení nebo zásah do skutečných účtů vyžaduje výslovný souhlas.
<!-- gsd-path:end -->

## Testování Padded

- Pro běžné lokální ověření použij `bash scripts/check-padded-offline.sh`.
- Pro živé testy Screen Sharing po výslovném souhlasu preferuj jednorázovou
  VM Codemagic. Lokální Lima je náročná na RAM. Účty a službu Sdílení
  obrazovky upravuj jen uvnitř testovací VM.
- Z kořene projektu spusť `python3 scripts/codemagic-lab.py run 6b23eb77b136de7a928ac5d6`.
  Sestaví aktuální pracovní kopii včetně necommitnutých změn. Commit ani
  push Padded není potřeba. Token se čte z Klíčenky.
- V `.build/padded-session-BUILD_ID.log` vyhodnoť zvlášť obraz B, doručení
  vstupu do B a zachování relace A při prvním i opakovaném připojení.
  Úspěch vyžaduje `PASS: Codemagic A/B session check`.
- Ověř ukončení VM. `canceled` po získání logu může znamenat úklid.
  Při přerušení zkontroluj `status BUILD_ID` a případně použij `cancel BUILD_ID`
  podle [návodu pro Codemagic](docs/padded-codemagic.md).
