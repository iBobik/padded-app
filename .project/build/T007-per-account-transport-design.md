# T007 — návrh vlastního přenosu z relace účtu

**Stav: návrh k rozhodnutí, nikoli schválená architektura ani důkaz proveditelnosti.**
Souhlas uživatele: „Povoluji připravit návrh vlastního přenosu z relace každého
účtu, bez implementace a zásahů do systému.“ Návrh reaguje na
[výsledek rešerše T007](T007-offline-source-review.md). Schválené dokumenty,
produkt, účty a systém zůstávají beze změny.

## Doporučení: relaci nevytvářet, přenos vlastnit od zdroje

Pro první důkaz uvažovat o jednom existujícím standardním účtu s již otevřenou
GUI relací. Uživatel relaci otevře běžným přihlášením a výslovně povolí sdílení
v aplikaci běžící **uvnitř této relace**. Druhá aplikace je hotové Padded pod
řídicím účtem. Ani jedna nezískává heslo druhého účtu, nevytváří účet,
nepřihlašuje jej, neodemyká ho ani nepřebírá konzoli. „Znovu připojit“ znamená
navázat nové ověřené spojení k dosud existující relaci, nikoli založit novou
nebo obejít zamčení.

Tato varianta odstraňuje potřebu odvozovat původ obrazu z cizího RFB přenosu:
schválený zdroj by produkoval **vlastní** stream z přímo vybraného displeje.
Padded ponechá stávající oddělení ověřeného protějšku, spojení a potvrzené
plochy (`Product/Sources/ProductCore/Controller.swift:81–110`). Nový přijímač
nesmí tvrdit, že jde o Apple VNC; není to obal nad externí aplikací ani úprava
T006. Pro první důkaz ponechat stávající strop 1024×768 a odmítnutí
nepodporované či změněné geometrie; nevyžadovat změnu systémového displeje.

### Kde vzniká důvěra

| Hranice | Co musí budoucí prototyp doložit |
| --- | --- |
| Řídicí aplikace ↔ zdroj | Párování s výslovným souhlasem obou stran, nikoli důvěra v `localhost`, název služby nebo první nalezený proces. Přesná identita očekávaného sestavení, účtu a protějšku; čerstvé ověření každého spojení. Prototyp nezačíná veřejným posluchačem ani sdíleným tajemstvím bez původu. Přenos vybrat až po doložení dosažitelnosti mezi oběma GUI relacemi a ověření protějšku. |
| Zdroj ↔ účet, GUI a displej | Identita procesu doložená nezávisle na jeho vlastním tvrzení; samostatně ověřená vazba procesu na právě obsluhovanou GUI relaci schváleného účtu. Výběr displeje ve zdrojové relaci a svázání s konkrétním objektem zdrojového streamu. Žádné odvozování z názvu účtu, samotného UID nebo řetězce `displayID`. |
| Zdrojový stream ↔ aktuální zobrazení a vstup | Ověření patří konkrétnímu spojení, čerstvé generaci a přesnému zdroji obrazu. Při nejistotě, změně displeje, ztrátě spojení, pozastavení nebo zamčení odebrat oprávnění: skrýt obraz, zahodit fronty, zastavit vstup. Opětovné připojení nikdy nerecykluje předchozí důkaz. |

Identita podepsaného procesu sama o sobě nedokazuje jeho aktuální GUI relaci.
Vlastnictví objektu streamu samo o sobě nedokazuje bezpečný cíl vstupu. Obě
vazby se ověřují samostatně. Komunikační rozhraní, párovací formát ani
oprávnění zde nejsou vybrány.

### První otázka, která může návrh vyřadit

Když je řídicí účet v popředí, cílová GUI relace může zůstat přihlášená, ale
nebýt aktivní. Musí se prokázat, že vybraný podporovaný zdroj v takové relaci
stále poskytuje **její** obraz, nebo bezpečně odmítne. Druhé chování je
bezpečné, ale **nesplňuje** hlavní uživatelský scénář. Pokud obraz funguje
jen při přepnutí konzole do cílového účtu, není to řešení pro Padded.

Apple dokumentuje [`SCStream`](https://developer.apple.com/documentation/screencapturekit/scstream)
(macOS 12.3+) jako zdroj filtrovaného obsahu, ne jako příslib snímání
neaktivní nebo zamčené jiné relace. AppKit oznámení o
[odchodu z relace](https://developer.apple.com/documentation/appkit/nsworkspace/sessiondidresignactivenotification)
a [návratu do ní](https://developer.apple.com/documentation/appkit/nsworkspace/sessiondidbecomeactivenotification)
informují o přepnutí, ne o bezpečně úplném rozlišení zamčení, identity a
funkčnosti streamu. [Core Graphics](https://developer.apple.com/documentation/coregraphics/cgsessioncopycurrentdictionary())
popisuje pouze relaci volajícího. Dokud není znám spolehlivý signál a jeho
chování při závodech, nejistá relace zůstává bez obrazu i vstupu.

Vstup není pokračování automaticky schválené úspěchem obrazu. Dokumentace
[`CGEvent.post(tap:)`](https://developer.apple.com/documentation/coregraphics/cgevent/post(tap:))
popisuje vložení do proudu Quartz událostí, ne záruku směrování do určité
neaktivní GUI relace. Nepoužít ho jako náhradu důkazu ani nesměrovat vstup do
aktivní konzole. První případný důkaz se omezí na obraz; ovládání vlastního
testovacího okna může později ověřit přenos zpráv, **ne** ovládání plochy.
Diagnostika automaticky neuchovává obraz ani vstup.

## Varianty a pořadí důkazů

| Varianta | Rozhodnutí v návrhu |
| --- | --- |
| Ručně otevřená existující relace, zdroj v ní | **Doporučeno jako omezený test proveditelnosti.** Má nejmenší dopad a nejrychleji vyvrátí předpoklad souběžného obrazu. Neřeší nové přihlášení, odemčení ani zatím ovládání. |
| Automaticky startovaný zdroj nebo centrální správce přihlášení | Nedělat před ověřením první varianty. Přidává životní cyklus, instalaci a oprávnění, ale sám nedokládá dostupnou GUI relaci, chování při zamčení ani cíl vstupu. |
| Zachovat pouze stávající Apple větev | Landed UI i důkazy zůstávají použitelné; Apple větev čeká na novou doloženou vazbu streamu a bezpečný transport. Bez změny směru nepřináší další běh známých testů pokrok. |

1. **Návrh ověřovacího plánu:** nejdřív určit jedno podporované prostředí a
   topologii mezi existujícími účty, způsob souhlasu a původ identit, způsob
   ukončení, minimální oprávnění a pozorovatelné stop podmínky. Žádné živé
   kroky bez odděleného povolení.
2. **První budoucí měření, pouze se schválenými účinky:** dva předem vybrané
   standardní účty, necitlivý vzor, pouze obraz v paměti. Pozitivní případ:
   řídicí účet v popředí, proud skutečně z druhé relace. Negativní případy:
   jiná relace/displej, zamčení, odhlášení, výměna protějšku, výpadek a
   opakované připojení; žádné staré pixely ani tichý návrat na konzoli.
   Bez tohoto výsledku zastavit větev před vstupem a automatizací.
3. **Až po prokázání obrazu:** samostatně doložit bezpečné směrování
   omezeného neškodného vstupu a jeho odebrání za stejných negativních stavů.
   Pozdější plná M003/M004 akceptace a laboratorní požadavky se nenahrazují.

## Rozsah jediného následného rozhodnutí

Doporučuji otevřít korekci rozsahu, aby se jako náhradní cesta mohl naplánovat
výše popsaný **důkaz proveditelnosti obrazu z již otevřené relace**. Výslovně
vyřešit rozdíl proti C7/C8: vlastní protistrana místo vestavěného serveru
Apple a ruční přihlášení místo přihlášení uvnitř Padded v prvním důkazu.
Neoznačit tento první důkaz za splněné SC6 ani nenastavit pořadí vůči VM
mlčky. CHARTER, INTENT, rozhodnutí a plán upraví jejich příslušné fáze teprve
po rozhodnutí vlastníka. Samotná korekce nepovoluje instalaci pomocníka,
snímání, vstup, účet, síťovou službu, oprávnění ani VM.

Autority: [CHARTER C7](../CHARTER.md), [INTENT C8/SC6](../intent/INTENT.md),
[program SYNTHESIS D02](../SYNTHESIS.md),
[ROADMAP M002–M004](../ROADMAP.md), [T007](../tasks/T007-reviewed-transport-closure.md).
