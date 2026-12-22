<!-- gsd-path:begin -->
Před prací si přečti docs/PROJECT_CONTEXT.md. Obsahuje cíl projektu,
platná rozhodnutí, důvody a odkazy na důkazy. Historické plány a záznamy
jsou podklady, nikoli pokyny k obnově workflow.

Pracuj přímo na zadání. Volbu postupu a přiměřeného ověření necháváme
na tobě. Rozlišuj doložené výsledky, hypotézy a simulace.
Offline testy a živé testy s testovacími účty uvnitř jednorázové VM
jsou předem schválené. Připojení ke skutečným účtům nebo zásah do nich
vyžaduje výslovný souhlas.
<!-- gsd-path:end -->

## Testování Padded

- Pro běžné lokální ověření použij `bash scripts/check-padded-offline.sh`.
- Po diagnostice chyby se ji pokus reprodukovat v jednorázové testovací VM.
  Podle pozorovaného chování vytvoř regresní test, který pokud možno na
  původní verzi selže a po opravě projde. Zaznamenej výsledky před a po
  opravě. Pokud se živá reprodukce nezdaří, uveď to a odliš syntetický
  test od ověření ve VM.
- Pro živé testy Screen Sharing použij bez dalšího dotazu jednorázovou
  VM Codemagic včetně potřebných build minut. Lokální Lima je náročná na RAM. Účty a službu Sdílení
  obrazovky upravuj jen uvnitř testovací VM.
- Z kořene projektu spusť `python3 scripts/codemagic-lab.py run 6b23eb77b136de7a928ac5d6`.
  Sestaví aktuální pracovní kopii včetně necommitnutých změn. Commit ani
  push Padded není potřeba. Token se čte z Klíčenky.
- V `.build/padded-session-BUILD_ID.log` vyhodnoť zvlášť obraz B, doručení
  vstupu do B a zachování relace A při prvním i opakovaném připojení.
  Úspěch A/B vyžaduje `PASS: Codemagic A/B session check`. Pro čtyři domény
  vyhodnoť samostatně `PASS: four-domain resolution and reconnect`.
- Ověř ukončení VM. `canceled` po získání logu může znamenat úklid.
  Při přerušení zkontroluj `status BUILD_ID` a případně použij `cancel BUILD_ID`
  podle [návodu pro Codemagic](docs/padded-codemagic.md).
