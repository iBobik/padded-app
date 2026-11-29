# Charter — Padded

Status: approved — 2026-11-08
Review panel: off

## Vision

Padded nahradí ruční používání padded.sh a Apple Screen Sharing nativní macOS aplikací. Po jednorázovém nastavení uživatel vybere doménu a otevře její ověřenou vlastní plochu v samostatném fullscreen Space, v ostré kvalitě, bez schránky s heslem a s předvídatelným vstupem. Domény zůstávají standardními macOS účty sdílejícími hostitelský systém, nikoli VM ani úplnou bezpečnostní izolací.

Zdroj zadání: [INIT_PLAN.md](../INIT_PLAN.md), verze 0.1, 2026-11-04. Podrobné produktové a bezpečnostní požadavky tohoto dokumentu jsou vstupem pro roadmapu a jednotlivé INTENT.md; technické návrhy a tvrzení o externích implementacích nejsou ověřenými rozhodnutími. [padded.sh](../padded.sh) deklaruje verzi 0.4.11; jeho chování musí teprve doložit statická inspekce a izolované testy.

## Full scope: in

- Technická proveditelnost před plošným přepisem: prokázat vlastní GUI relaci standardního účtu za přihlášeného řídicího účtu, ověření identity endpointu i cílové relace, autentizaci bez schránky, same-host transport, obraz, fullscreen, klávesnici a reconnect. Zaznamenat důkazy, licenci a podporované prostředí. Selhání vyžaduje nový návrh nebo explicitní změnu rozsahu, ne přeznačení launcheru na hotové MVP.
- Vlastní klient a každodenní UX01–UX09: připojení jednou akcí, uložená plná kvalita před zobrazením plochy, konzistentní fullscreen Space, stabilní geometrie, Command Space do zaměřené domény, bezpečné uvolnění vstupu a konkrétní diagnostika. Omezení kvality či rozlišení se oznamují, nikoli skrývají.
- Životní cyklus: bezpečné převzetí existujících domén, create standardního účtu s náhodným heslem, přehled, onboarding, doctor, obnova po pádu, idempotentní transakce, zámky operací, reconciliation a odstranění s uchováním home v privátní karanténě. Odpojení, zamčení, odhlášení a odstranění jsou odlišné operace.
- Credentials a oprávnění: systémový Keychain, GUID identity, obnovitelné pending transakce bez resetu živého hesla, respektování souhlasů; úzce vymezený broker s ověřeným IPC klientem a autorizací konkrétní operace. Zachovat uživatelské home ACL, chránit interní metadata, zámky a karanténu.
- Bezpečná laboratoř: neprivilegovaný backend, disposable macOS VM se syntetickými účty a kontrolované fyzické testy. Oddělit produkční a laboratorní podpisy. Testovat skutečné systémové chování; fake backend ani VM samy nepotvrzují fyzický displej či High Performance.
- První verze pro osobní použití: UX01–UX09, bezpečnostní revize, migrace, podpis potřebný pro schválený lokální provoz a testování oprávnění, aktualizace a odinstalace helperu se zachováním domén. Zdokumentovat podporovaný hardware, OS, limity odemykání a naměřené profily. Veřejná distribuce a její notarizační workflow vyžadují nové schválení.
- Následná, odděleně schvalovaná etapa šablon: soukromý konzistentní draft, allowlist export, kontrola secrets a vytvoření z pevné verze s novou identitou. Není podmínkou prvního vydání. Veřejný katalog není nyní schváleným výstupem programu.

## Full scope: out (vetoes)

- „Nevratné mazání dat, vzdálený přístup z internetu a obecné spouštění příkazů jako root nejsou součástí MVP.“
- „Virtuální stroje jsou v tomto návrhu především bezpečné vývojové a testovací prostředí, nikoli neodsouhlasená změna všech domén na VM.“
- „Nikdy automaticky nepřejít na sdílení Bobikovy konzole ani na anonymního hosta, a to ani po chybě autentizace.“ Při neověřené relaci neodesílat vstup ani ji prezentovat jako správnou doménu; credentials předávat jen ověřenému cíli podle bezpečně prokázané autentizační posloupnosti.
- „Heslo se nesmí objevit v URL, argumentech procesu, environment proměnné, logu, crash reportu, testovacím záznamu ani systémové schránce.“ Administrátorské heslo se neukládá.
- „Aplikace nesmí obcházet Secure Input ani předpokládat, že oprávnění root tyto souhlasy nahrazuje.“ Neobcházet TCC, Keychain, FileVault, Secure Token ani odmítnutý přístup; nekopírovat TCC databáze.
- Žádné nevyžádané síťové služby, otevření Screen Sharing do sítě, přepsání existujících home ACL či nastavení starých účtů, reset funkčního hesla, globální zásahy do loginwindow/WindowServer ani destruktivní reconnect.
- „Agent nedostane sudo do skutečného hostitele, Bobikovu Keychain ani produkční podpisové klíče.“ Hostitelské služby a instalaci helperu schvaluje uživatel zvlášť podle konkrétních důsledků.
- „Nepřipojovat do VM Bobikův home, Keychain, SSH agent, hesla, produkční certifikáty ani osobní cloudové účty.“ Sdílení schránky, složek, USB a další passthrough jsou standardně vypnuté; NAT sám není izolace od hostitele/LAN.
- Nevratný purge ani veřejný katalog se neplánují v nyní schváleném rozsahu. Neprovádět komunitní recepty automaticky jako root, neexportovat celý home místo allowlistu.

## Constraints

- Nativní Swift; navržené AppKit/SwiftUI, DomainCore, SessionClient, CredentialStore a malý PrivilegedBroker. Přesný transport, oprávnění, integrace SMAppService/XPC a případný DomainAgent vyžadují výzkum a důkazy. Licence knihovny sama neprokazuje technickou vhodnost.
- Počáteční cíl Apple silicon / macOS 27; podporovaný rozsah uzavřít po prototypu. Apple High Performance není sám o sobě podmínkou vydání: rozhoduje prokázaná bezpečnost, ostrý obraz a použitelná odezva. Měřitelné prahy je nutné schválit před akceptací prototypu.
- Vývojový účet `padded` je uživatelem povolen pro Xcode a vývoj. To nepovoluje hostitelské sudo, přístup k cizím credentials ani instalaci root služby.
- Read-only zjištění 2026-11-08: Apple M5, 32 GB RAM, macOS 27.0.1 (26A434); `xcode-select -p` ukazuje `/Applications/Xcode.app/Contents/Developer` (nepotvrzuje dokončený onboarding ani úspěšný build). Přibližně 30 GiB volného místa; dostupnost prostoru pro VM není potvrzená. Aktivní displej je hlášen jako virtuální, 2940×1912 pixelů / 1470×956 bodů při 60 Hz; fyzický displej a notch neověřeny.
- VM ani její konfigurace a přidělení zdrojů dosud nejsou potvrzené. Uživatel její přípravu odložil: nyní pouze výzkum, statická inspekce a neprivilegovaný vývoj/testy bez zásahů do účtů a služeb. Úlohy vyžadující VM zůstávají zablokované do její přípravy, nikoli nahrazené privilegovaným testem na hostiteli. Privilegované testy až po ověření identity guestu, syntetických cílů a síťového omezení; žádné destruktivní pokusy na skutečných doménách.
- Repozitář `https://github.com/iBobik/padded-app.git`, výchozí větev `master`, první pracovní větev `gsd-path/M001`. Instalovaný runtime GSD Path 1.7.1 s připnutým digestem v `.gsd-path/runtime.json`. „Oncode“ znamená aktuální OpenCode; konkrétní schopnosti GUI automatizace nejsou tímto potvrzené.
- Termín a rozpočet nebyly stanoveny; odhad až po ověření technického základu. Nyní pouze osobní použití, bez rozhodnutí o veřejné licenci či zveřejnění zdrojů. Před převzetím závislosti prověřit její podmínky pro zvolený způsob použití; veřejná distribuce vyžaduje nové licenční rozhodnutí.
- Výchozí sdílení schránky a souborů mezi účty vypnuté; případné povolení zvlášť pro relaci, nikdy pro přihlašovací hesla.
- INIT_PLAN.md se nepřepisuje na seznam hotových funkcí. Kanonický programový kontrakt je po schválení tento CHARTER.md, milníkové kontrakty jsou INTENT.md; změny mají datum, důvod, důkaz a explicitní ruling, nejde o paralelní neřízené kopie plánu.

## Program success criteria

1. Před plošným vývojem existuje reprodukovatelný důkaz bezpečné same-host relace správného standardního účtu při přihlášeném řídicím účtu, autentizace bez schránky, obrazu, fullscreen, Command Space a reconnectu; rozhodnutí uvádí transport, licenci, hardware a OS.
2. V první vydané verzi připravená doména splní UX01–UX09 z INIT_PLAN.md. Uživatel z přehledu jednou akcí vstoupí do ověřené vlastní plochy v ostrém uloženém profilu a samostatném Space, bez ručního přepínání kvality a bez posunu obrazu při zobrazení lokálních lišt.
3. Negativní scénáře prokážou, že chyba autentizace, podvržený endpoint či nejistá GUI identita nevedou k předání credentials neověřenému cíli, zobrazení cizí plochy jako správné domény ani přenosu vstupu do cizí relace. Redigované artefakty neobsahují secrets.
4. Command Space funguje v doméně jen za předepsaných podmínek fokusu a ověření; mimo ni zůstává hostiteli. Ztráta fokusu, spojení či oprávnění bezpečně uvolní zachycení a modifikátory; lokální únik funguje i při poruše.
5. Odpojení a reconnect zachovají práci bez automatického odhlášení či restartu. Zámek má vlastní stav a poctivě uvedenou, ověřenou cestu odemčení; případný limit ručního odemčení je výslovně schválen před vydáním.
6. Izolované nativní testy doloží import identit, create, pending Keychain transakce, opakování po pádu, zámky, změnu GUID/UID, home ACL, symlinky, reconciliation a odmítnutí neoprávněných XPC požadavků podle scénářů INIT_PLAN.md; bez resetu živého hesla či zásahu do neznámých dat.
7. Odstranění ověří přesný neaktivní cíl a prokazatelně uchová home v privátní karanténě před odstraněním účtového záznamu. Přerušení je obnovitelné a stav dat i credential úklidu viditelný; odinstalace aplikace domény zachová.
8. Fyzický smoke test doloží schválené displeje, HiDPI, notch, Spaces, focus a českou/anglickou klávesnici; profil zaznamená body, backing pixely, přijatý framebuffer, obnovování a latenci. Nepodporovaný režim ani 4K stream se nevydává za pixelové 5K/6K.
9. Verze pro osobní použití má ověřené licenční podmínky použitých závislostí, podpis potřebný pro schválený lokální provoz, helper lifecycle, bezpečnostní revizi, popsané souhlasy a limity. Laboratorní testy doloží oddělení hostitelských účtů a secrets od testovacích guestů. Veřejné vydání ani notarizace nejsou pro nynější osobní rozsah vydávací branou.
10. Pokud bude samostatně schválena následná etapa šablon, její dokončení vyžaduje konzistentní nedotčený zdroj, allowlist export s blokováním nevyřešených nálezů a vytvoření z pevné verze s novým GUID/UID a heslem. Není to brána prvního vydání; veřejný katalog není součástí tohoto kritéria.

## Open questions

- [RESEARCH] Transport a posloupnost ověření endpointu, autentizace a ověření GUI relace; prokázat fail-closed chování, same-host relace a zamčení, ne pouze existenci RFB autentizačního typu.
- [RESEARCH] Technická a licenční vhodnost přesných verzí kandidátů, bezpečnost a kompatibilita s vybranou distribuční politikou; žádná závislost ještě není vybrána.
- [RESEARCH] Veřejná rozhraní pro klávesnici, potřebné souhlasy, Secure Input, geometrie/HiDPI a skutečné limity přenosu. capturesSystemKeys pro VM není důkaz pro klienta účtové domény.
- [RESEARCH] VM runner z účtu padded, ověřitelná identita guestu, síťová izolace, konzistentní obnova a laboratorní podpisový workflow; potřebné RAM a místo.
- [RESEARCH] Statická inspekce padded.sh 0.4.11, přesné formáty metadat/credentials a regresní fixture; starší verze neslibovat jako ověřené bez zdrojů nebo vzorků.
- [RESEARCH] Podmínky závislostí pro nynější osobní použití; před případnou veřejnou distribucí vyžádat novou volbu licence a distribučního modelu.
- [NEEDS-USER — deferred until VM-dependent work] Uživatel později připraví VM a kapacitu; před příslušnými úlohami potvrdit umístění, zdroje a laboratorní konfiguraci. Do té doby žádné privilegované integrační testy ani tvrzení o jejich splnění.
- [NEEDS-USER — before physical validation] Dostupné fyzické displeje a schválení konkrétních fyzických testů; virtuální aktivní displej tuto podmínku nenahrazuje.
- [NEEDS-USER] Konkrétní profil a prahy kvality/latence, politika ostatních systémových zkratek, úniková zkratka a případné limity odemykání — uzavřít před příslušným implementačním/vydávacím checkpointem.

## Corrections

- 2026-11-08 — High Performance, odpověď na přijatelnost prvního vydání bez něj při prokázané bezpečné relaci, ostrosti a odezvě: „Ano, rozhoduje výsledek“.
- 2026-11-08 — vývojový účet: „Ano, jsi na účtu který můžeme používat pro xcode apod“.
- 2026-11-08 — dostupnost skriptu: „Přidal jsem jej teď zde“. Ověřená cesta v repozitáři: `padded.sh`, deklarovaná verze 0.4.11; skript nebyl spuštěn.
- 2026-11-08 — zamýšlená distribuce: „Zatím jen osobní použití“.
- 2026-11-08 — příprava VM a kapacity: „Zatím pracujme bez toho, zařídím později“. Odklad nepovoluje privilegované náhradní testy na hostiteli a neruší VM ověřovací brány.
- 2026-11-08 — upřesnění názvu Oncode: „Ano, OpenCode“.
- 2026-11-08 — schválení programového zadání s odkladem VM a zachovanými bezpečnostními branami: „Schválit (recommended)“.

### Doplnění A001 — pracovní soubory mezi účty

Status: approved — 2026-11-10. Uživatel po přečtení návrhu a českém shrnutí zvolil doslova „Schválit doplnění (recommended)“. Tato korekce doplňuje programový rozsah a budoucí produktovou akceptaci; nemění kritéria M002 ani nepovoluje současné systémové zásahy. Zdroj: [A001](discuss/ANSWERS.md), [původní diskuse](discuss/DIALOGUE.md) a upřesnění uživatele při řízené obnově define z M002 build/blocked.

Uživatelské odpovědi, doslova:
- „Upřesnit zadání (recommended)“
- „Pracovní složky (recommended)“
- „Určitě by se hodilo mít možnost jednotlivé soubory a složky přenášet přes drag&drop. Pokud by to šlo, tak by bylo super kdyby tot nabídlo buď zkopírování nebo vytvoření linku. S linkem by pak adresář nebo soubor být otevřený na obou účtech, ale bez problémů s tím že nový soubor v adresáři má ACL jen toho kdo ho vytvořil. Nebo to řešit přes mounted volume?“

Schválené doplnění Full scope: in:
- Uživatelem iniciované drag & drop jednotlivých pracovních souborů a složek mezi konkrétním řídicím/správcovským účtem a ověřenou standardní účtovou doménou. Před operací je vidět zdroj, cílová doména a cílové umístění. Zkopírovat znamená vytvořit samostatnou kopii bez odstranění původních dat; konflikty se nesmějí tiše přepisovat.
- Po ověření technické proveditelnosti nabídnout také sdílení bez duplikace: oba konkrétní účty pracují se stejným souborem či adresářem a běžné doménové aplikace dokážou pracovní data číst a upravovat i po vytvoření nového souboru druhým účtem. Název akce může být odkaz/sdílení; pouhý symlink bez vyřešení práv není splnění. Nepodporované sdílení je výslovně nedostupné s důvodem, nikoli falešně úspěšné nebo potichu změněné na kopii. Uživatel technický mechanismus dosud nevybral.

Schválené doplnění Constraints a ochrany dat:
- Pouze výslovně zvolené pracovní soubory/složky a konkrétní dvojice ověřených identit. Žádné plošné zpřístupnění celého home či skupině všech administrátorů; Keychain, SSH/produkční klíče, osobní secrets, interní metadata, zámky a karanténa zůstávají mimo. Zachovat existující home ACL a nesouvisející práva; žádná rekurzivní normalizace, chmod 777 nebo obcházení TCC/sandboxových odmítnutí.
- Sdílení souborů zůstává ve výchozím stavu vypnuté; konkrétní drag & drop/volba sdílení je samostatná explicitní operace, ne blanket oprávnění jiné doméně ani síťové službě. Týká se standardních macOS účtů, nikoli VM passthrough. Schválení požadavku neopravňuje agenta ke změnám skutečných oprávnění, mountům, hostitelskému sudo, instalaci helperu, přípravě VM ani přístupu k osobním datům.

Schválená pozorovatelná akceptace pro budoucí produktovou etapu:
- V reálném produktovém UI uživatel přetáhne jednotlivý soubor i složku, zvolí kopii a doménová aplikace výsledek skutečně přečte/upraví; originál zůstane zachovaný. Je-li sdílení pro dané prostředí ověřené a nabídnuté, oba účty otevřou tatáž data a soubor nově vytvořený kterýmkoli z nich zůstane čitelný/upravitelný druhým. Prokáže se také uložení editorem přes dočasný soubor/nahrazení a vložení existujícího souboru, ne pouze vytvoření adresáře. Změněná identita, nepovolený cíl, konflikt názvu nebo odmítnutý přístup mají konkrétní viditelný výsledek bez ztráty dat či tichého rozšíření práv. Feedback uživatele se týká skutečného produktového postupu, nikoli technické laboratorní konzole.

Otevřené technické otázky — RESEARCH, nikoli rozhodnutí:
- Ověřit vytvoření/import pod identitou domény oproti omezené sdílené pracovní složce s děděním práv pro oba účty; zjistit chování kopie, přesunu, nových potomků a atomického uložení editoru. Přímá práce ve Finderu/editoru není prokázaná pouhou položkou ACL na rodiči.
- Porovnat bezpečné sdílení/odkaz a případný lokální připojený svazek: přístup k cíli, vyhodnocení identit a práv, symlinky/záměna cíle, souběh, životnost a odpojení/odebrání sdílení bez smazání dat. Odkaz ani mount sám nezaručuje správné oprávnění; žádný konkrétní filesystem, mount postup ani obcházení vlastnictví se nyní neschvaluje.
- Při příští legální úpravě roadmapy přiřadit schválený produktový požadavek konkrétní etapě a regresím. M005 je kandidát podle odpovědnosti za import/lifecycle, nikoli nyní potichu změněný schválený milník. M002 a jeho SC1–SC4, hotové T001–T004, nativní brány a odklad VM se tímto doplněním nemění; žádný nový produktový úkol se nyní nespouští.

### Korekce pořadí — produktové UI a existující VNC před VM

Status: approved — 2026-11-12. Po review celého návrhu SC5–SC6/E11–E16/N5–N6 a výslovném upozornění na změnu dosavadního rozdělení a pořadí programu uživatel zvolil „Schválit nové zadání (recommended)“. Výslovný původní požadavek: „/gsd-path Uprav zadání a plán: nejprve produktové UI bez admin práv a skutečné připojení ke schválenému existujícímu VNC serveru, teprve potom VM. Zachovej bezpečnostní brány transportu a credentials.“ Následující původně navržené body jsou tímto schválenou programovou korekcí. Rozšiřují M002 proti původnímu roadmapovému scope-out pouze o tuto klientskou větev; nerozšiřují oprávnění k živému kontaktu ani systémovým zásahům. Roadmapu ani staré gated decisions define ručně nepřepisuje: navazující vlastníci musejí uvést tuto výslovnou vyšší user/charter korekci a před novým plánem sladit dotčené kontrakty; nesmějí hlásit, že nezměněná starší roadmapa již toto pořadí obsahovala.

- Navržená výslovná změna dosavadního programového pořadí: rozšířit aktivní M002 o hodnotitelné produktové UI a ohraničeného skutečného VNC klienta k již existujícímu, konkrétně schválenému serveru. Tyto nové práce se plánují před dosud nezahájené VM úkoly. Nejde jen o poznámku pro vzdálený M005. Identita M002, hotové T001–T004 a povinné nativní laboratorní SC1–SC4 se zachovají. Původní roadmapové vyloučení produktového klienta z M002 a obecná posloupnost „lab před jakýmkoli skutečným připojením“ jsou předmětem této úzké změny, nikoli potichu zrušené bezpečnostní brány. Před implementací je nutné získat schválení této programové korekce a sladit dotčené smlouvy legálními phase gates; define sám nepřepisuje roadmapu ani rozhodnutí.
- Dodávka UI je normální nativní aplikace spustitelná standardním uživatelem ze zdokumentované stabilní lokální cesty, ne laboratorní konzole ani launcher externího prohlížeče. První hodnotitelný průchod zahrnuje přehled, výběr/úpravu cíle připojení, okno relace a srozumitelné stavy/chyby. Bude použit stejný frontend a vyměnitelná transportní hranice jako při skutečném VNC připojení. Demo data jsou jasně označená; neimplementované create/import/helper/sdílení se nevydává za skutečnou operaci. Lokální UI/testy nemusí čekat na VM ani na schválení konkrétního živého serveru.
- Samostatný režim „existující VNC server“ vyžaduje před živým pokusem konkrétní schválení cíle, vlastníka/testovacího oprávnění, transportu a způsobu ověření protistrany, přihlašovací cesty a povolených účinků, včetně případného vstupu. Žádné skenování sítě, změny serveru/služeb/účtů, zřízení hostitelského helperu, přístup k osobním klíčům či VM příprava z toho nevyplývá. Zobrazení konkrétně schválené existující plochy není zakázaný automatický console fallback; záměna cíle či fallback zůstávají zakázané. Citlivý obsah se nesmí automaticky nahrávat do testovacích snímků či diagnostiky; automatizované obrazové důkazy používají výslovně schválený necitlivý obsah.
- Zachovat D02 bránu přesně prověřeného kódu, artefaktů, licencí, autentizace/kryptografie a parserových negativních testů před použitím credentials včetně syntetických hesel. Žádná neprověřená knihovna, neověřený klíč/certifikát, degradace zabezpečení nebo předávání hesla přes clipboard/argv/environment/logy. Technické řešení transportu se musí znovu podložit výzkumem pro skutečný typ serveru; Apple interoperabilitní kandidát není automaticky zvolený nebo přijatý generický VNC engine.
- Rozlišovat tři tvrzení: reálné produktové UI, ověřené připojení ke konkrétnímu existujícímu VNC serveru a prokázaná správná macOS účtová doména. První dvě mohou být před VM; třetí nadále vyžaduje původní nezávislý GUID/GUI/display/stream důkaz M003. Označení VNC cíle jako domény, same-host alternativní přihlášení, fyzická akceptace M004 a systémový lifecycle M005 se tím neprokazují ani neuvolňují. Uvolňuje se pouze pořadí běžného neprivilegovaného klientského experimentu, ne tyto akceptační podmínky.
- VM příprava zůstává odložená. Tato korekce nepovoluje sudo, instalaci, přijetí podmínek, změnu ACL/účtů/služeb, systémové zachycování kláves ani souhlasové workaroundy. Backend sdílení drag & drop z A001 se nestává hotovým ani povoleným pouhým vykreslením jeho UI. Neschválené nebo neprokazatelně bezpečné živé připojení se zastaví, ale neblokuje nezávislou práci na UI.

### Navržená korekce C7 — konkrétní Apple same-host klient před VM

Status: approved — 2026-11-16. Po review INTENT C7/SC6/E17–E18/N7 a této programové korekce uživatel zvolil doslova „Schválit korekci (recommended)“. Následující původně navržené body jsou tímto schválenou vyšší user/charter korekcí pořadí; dřívější gated decisions a roadmapa nejsou tímto Define editovány a musejí se legálně sladit před náhradním plánem. Podnět uživatele doslova „Viz @padded.sh a jeho volba connect“ a přípravné volby „Připravit změnu (recommended)“, „Uchovat a pokračovat (recommended)“ samy povolovaly jen přípravu a uchování rozpracovaného T005; teprve toto nové schválení přijímá korekci. Žádná z těchto voleb nepřijímá engine ani nepovoluje přístup k účtům nebo živé účinky.

- Navrhuje se konkretizovat před-VM klientskou větev M002 na vlastní nativní připojení k již existujícímu macOS Screen Sharing a výslovně schválenému standardnímu účtu na témže Macu za přihlášeného řídicího účtu. Přesný ohraničený výsledek a navržené edge/prohibition rulings uvádí INTENT C7/SC6/E17–E18/N7. Cílem není hypotetický jiný server ani launcher Apple klienta.
- Před VM se nejprve znovu podloží přesná Apple kompatibilita, auditovaný source/artifact/dependency/license/auth/crypto/decoder closure a skutečné necredentialové negativní důkazy. Malý skutečný experiment smí následovat jen po samostatném schválení konkrétního existujícího host/account/service profilu, nezávislé důvěry a spojení ke schválené ploše, povoleného přihlášení/vstupu a necitlivého obsahu. Neznámá identita nebo plochové svázání blokuje zobrazení/vstup už v tomto experimentu; neodkládá se jako bezpečnostní dluh do M003.
- Tím by se výslovně změnil dosavadní odklad veškerého Apple alternate-account klientského experimentu do M003 po nativním M002. Úplná laboratorní GUID/GUI/display/stream akceptace M003 a fyzické M004, M002 laboratorní SC1–SC4 a VM odklad zůstávají povinné. Časný experiment je nenahrazuje a nepovoluje plošný lifecycle vývoj.
- Žádné shellové `accept-new`, osobní Keychain/agent vstupy, clipboard heslo, console/anonymous fallback, neověřená kryptografie, host sudo, účtové/ACL/service změny ani souhlasové workaroundy. Potřebný nový tunel/listener/proces vyžaduje vlastní předem schválenou topologii, rozsah, životnost a cleanup. Odkaz na původní skript není jeho spuštění ani schválení jeho security modelu.
- Po případném schválení této vyšší user/charter korekce musejí navazující vlastníci legálně sladit program SYNTHESIS D02, milníkové Apple transportní rozhodnutí a ROADMAP M002/M003 před náhradním plánem. Define nyní nemění staré gated decisions ani roadmapu; dřívější C01 výjimka na devět konkrétních replacements se nepřenáší. Dokud nebude rozpor legálně vyřešen, nevznikne souhlas s buildem.

### Korekce C9 — jednorázový experimentální VNC náhled

2026-11-21 — „Schválit výjimku (Recommended)“ k [rozsahu dema](build/T007-vnc-demo-scope.md).
Výjimka z požadavku C7 na ověření plochy před zobrazením platí výhradně pro
samostatný, viditelně označený experimentální náhled v paměti. Podmínkami
jsou bezpečně ověřený vestavěný server na stejném Macu, bezpečné přihlášení
schváleného druhého standardního účtu a výslovné přijetí požadavku na
oddělenou relaci. Obsah všech potenciálně vrácených ploch musí být předem
schválený a necitlivý. Není povolen vstup, automatické nové připojení,
fallback na konzoli, žádost o její ovládání, záznam ani vedlejší datové kanály.
Plán, přesný časově omezený pokus a jeho účinky se schvalují samostatně.

C9 nemění požadavky na produkční SC6, ověření protistrany, ochranu hesla,
integritu záznamů přenosu ani pozdější akceptace. Ruční pozorování je
důkaz jediného experimentu, ne průkaz totožnosti plochy pro produkci.

### Korekce C10 — kontrola místního VNC listeneru pro SC6

Rozhodnutí vlastníka: „Myslím že tato ochrana stačí i pro produkci. Sniž
tu pojistku a implementuj to takto.“ Potvrzeno: „Schvaluji změnu“.
Přesné znění korekce schváleno v Define 2026-11-23 volbou
„Potvrdit znění (recommended)“.

Pouze pro klientský průchod M002/SC6 k existujícímu vestavěnému Sdílení
obrazovky na stejném Macu nahrazuje předchozí požadavek na ověření
protistrany konkrétního TCP spojení kladná kontrola, že `launchd`
bezprostředně před každým připojením eviduje aktivní listener TCP 5900
pro systémovou službu `com.apple.screensharing`. Je to přijetí zbytkového
rizika změny mezi kontrolou a připojením, nikoli důkaz identity protistrany.
Při chybě nebo nejednoznačném výsledku klient nepokračuje.

Ostatní požadavky na prověřený profil, bezpečné přihlášení, integritu
přenosu, výslovný výběr oddělené relace a ověření správné plochy před
zobrazením či vstupem zůstávají. C10 nepovoluje živý pokus, nemění C9,
vzdálené cíle, SC1–SC5 ani pozdější akceptaci. Starší rozhodnutí a roadmapu
musí před náhradním plánem sladit jejich vlastníci.

### C12 — CHARTER correction (2026-11-25)

M002 may prepare a separate, one-attempt, pre-authentication observation of the server-declared RFB version on this Mac, solely within INTENT C12. Contact requires prior scope review and separate single-use consent.

### C15 — separate offline observation test

M002 may prepare a separate offline synthetic test build under INTENT C15. For that test alone, after C10, C14, valid current-exchange M2 and a protected explicit grant of a separate B session, substitute the three C15 observations (B image, B input delivery, original A session continuity) for automatic grant-to-image/input binding. No production override or SC6 credit. A live passage requires review of the exact scope and technical prerequisites and separate U5 approval.
