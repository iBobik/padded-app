# Padded na Codemagic

Ruční ověření, zda lze na jednorázové VM měřit přihlášení druhého účtu,
obraz, vstup a kontinuitu relací stejně jako v [Limě](padded-vm.md).

## Výběr a uvolnění displejů

Po sestavení `bash scripts/build-padded.sh --adhoc` spustí
`bash scripts/check-padded-offline.sh` i test skutečného dekodéru přes
lokální pár socketů. Syntetický server postupně pošle DisplayInfo a
DisplayInfo2 pro 5880 nebo 8820 × 1912 se třemi displeji. Test ověří
SetDisplay pro ID 42, nepřijetí opožděné dlaždice společné plochy
a publikování úplného snímku vybraného displeje 2940 × 1912.

Samostatná sonda pro jednorázovou VM:

```sh
PADDED_DISPLAY_LAB=1 python3 scripts/codemagic-lab.py run 6b23eb77b136de7a928ac5d6
```

Místo zátěže čtyř domén požádá sonda při prvním spojení s B po ověření
vstupu o tři virtuální displeje. Jen v této testovací binárce je dostupná
zpráva se třemi záznamy. V B se měří `NSScreen.screens` s čerstvou časovou
značkou a auditním ID před požadavkem, za spojení a 2, 10, 30 a 60 s po
odpojení. Výběr vyžaduje `PASS: three displays, primary marker`, návrat
počtu obrazovek z 1 na 3 a zpět `PASS: extra displays released after disconnect`.
Výběr streamu neodstraňuje obrazovky. Pokud server tři nevytvoří, test
uvolnění je neprůkazný. Samotné `PASS: Codemagic A/B session check` tyto
dvě podmínky neověřuje.

Build `6b28fb8a9e05d0a8ecc12056` na `26B123` (181 s, úklid `canceled`):
`PASS: Codemagic A/B session check`. Všechna tři spojení potvrdila značku,
klik a `x` v B, bez vstupu do A a se stejnými auditními ID A 100002 a B
100084. Po žádosti o tři displeje server stále uváděl jeden, snímek měl
2940 × 1912 px. Sonda B viděla při spojení i 2 a 10 s po odpojení ID 3
(1470 × 956), po 30 a 60 s pouze ID 1 (1024 × 768). Původní ID tedy
zmizelo ze seznamu obrazovek v B mezi kontrolami, aniž se uživatel
odhlásil. Nevznikly tři obrazovky, proto výběr hlavní z nich i uvolnění
nadbytečných displejů zůstaly `INCOMPLETE`.

### Měřítko a poloha ukazatele

V sestavení `6b2906fc9e05d0a8ecc125ab` na `26B123` (úklid `canceled`)
B potvrdil obraz, klik a `x` při prvním spojení a prvním reconnectu,
A zůstal bez vstupu a auditní ID zůstala 100002/100081. Druhý reconnect
nepotvrdil obrazovou značku B, přestože B hlásil připravenost. Při měření
Retina byl jediný displej 1470 × 956 bodů při 2×. První pohyb do horní
poloviny nebyl potvrzen (8,8 místo 640,200 v normalizovaných souřadnicích),
dolní polovina souhlasila (640,600). Nejde o reprodukci případu tří displejů.

Syntetický `Tests/PaddedResolution/DisplayStream.c` při stejných pixelech
2940 × 1912 střídá u označeného hlavního displeje 1470 × 956 a 2940 × 1912
bodů. Před opravou selhal na `!padded_display_matches(client, retina, pixels)`,
po zohlednění geometrie vybraného displeje prošel v obou šířkách souhrnné plochy.

V běhu `6b29096f9e05d0a8ecc126eb` (úklid `canceled`) nedorazil první
úplný snímek. Po reconnectu zůstala ID 100002/100087 a značka B souhlasila
při 1280 × 800. Klik nepotvrdilo B ani A, `x` se neposlalo. Sonda ještě
určovala reconnect podle počtu dokončených kliků a přeskočila kontrolu
pohybu. Nově ji vyžaduje i při návratu do relace bez prvního snímku.

`6b290a329e05d0a8ecc12748` (178 s, úklid `canceled`): `PASS: Codemagic A/B session check`.
Při prvním spojení i obou reconnectech v 1280 × 800 souhlasila značka B,
B potvrdil klik a `x`, A nedostal vstup a auditní ID zůstala 100002/100094.
Při druhém reconnectu bylo před klikem potřeba pět pohybů k prvnímu cíli.
Na jediném Retina displeji souhlasily údaje serveru a B (1470 × 956 bodů,
2940 × 1912 px). Po přepnutí se první pohyb nahoru opět nepotvrdil
(8,8), dolů i zpět nahoru poloha souhlasila (640,600 a 640,200).
V Retina režimu sonda měřila pohyb, nikoli klik. Tři displeje nevznikly;
výběr a uvolnění nadbytečných displejů zůstaly `INCOMPLETE`.

Další offline regrese (syntetické zprávy, ne měření ve VM):

- `DisplayStream.c`: po 1101 se třemi displeji a následné 1101 s jedním
  zůstával výběr aktivní (`!padded_display_pending` selhalo). Po opravě
  klient přijme jediný displej a vyžádá nový snímek i bez 1105.
- V samostatném průchodu s původní šířkou 8820 při změně 2× → 1× bez
  změny pixelových rozměrů zůstával započtený starý pixel. Po opravě se
  pokrytí vynuluje a test `padded_received_pixels(client) == 0` prochází.
- `ResolutionChecks.swift`: před opravou chyběla obnova 8820 × 1912 po
  dvou sekundách, po opravě se vyžádá právě jedna obnova obrazu.

Offline kontrola porovnává otisk zdrojů dekodéru se sestavením. Při
chybějící nebo staré knihovně vyžaduje `bash scripts/build-padded.sh --adhoc`.
Při testu se starou knihovnou se kontrola skutečně zastavila.

`6b290cdb9e05d0a8ecc128a3` (170 s, úklid `canceled`): A/B prošlo včetně
dvou reconnectů, vstupu pouze do B a shodných auditních ID 100002/100083.
Po změně na Retina první cíl opět nepotvrzen (8,8), další dva přesné.
Pokus s obnovou pohybu po 500 ms tedy nestačil. Tento běh nezaznamenával,
zda se obnova skutečně odeslala. Sonda v B stále viděla jen jeden displej.

`6b290e2c9e05d0a8ecc1293e` (175 s, `canceled`): `PASS: Codemagic A/B session check`.
Při všech třech spojeních obraz, klik a `x` v B při 1280 × 800, bez vstupu
v A a se stejnými auditními ID 100002/100080. V Retina režimu 1470 × 956
bodů při 2× se potvrdily všechny tři polohy (640,200 → 640,600 → 640,200).
Záznam o opakování pohybu přišel až po všech třech potvrzeních, takže úspěch
nelze připsat dvousekundové prodlevě. Klik v Retina režimu se netestoval.
Vznikl jediný displej; výběr ze tří a jejich uvolnění zůstávají neprůkazné.

### Regrese po hlášení z Mateřídoušky (jeden displej)

Na fotografii hlásí server 1470 × 956 bodů a 2940 × 1912 pixelů, ale
agent není připojený. Údaj o bodech je metadata RFB, nikoli odečet z B.
`PADDED_DISPLAY_LAB=1` nyní ověřuje i dvě skutečná stisknutí uvnitř
značky v B (`PASS: Retina click in B y=800` a `y=1112`), souřadnice
z události v B, nulový počet kliků v A a před prvním odpojením režimy
1× a 2× se stejnými 2940 × 1912 pixely (`PASS: fixed 2940x1912 framebuffer`).
Pohyb se automaticky neopakuje. Běžná sonda kontroluje samostatně
`PASS: agent verified by frame` po ověření značky agenta a odečtu geometrie.
Žádná z těchto dodatečných kontrol se nedá odvodit ze souhrnného PASS A/B.

`bash scripts/check-padded-rsa-srp.sh .build/padded-adhoc` původně ukončil
simulaci tichého serveru po 8 s, dříve než vypršela 15s lhůta klienta.
Po prodloužení limitu simulátoru na 20 s ověřuje, že pouze tichý úvod
je označen pro nový pokus. Při ukončení spojení protistranou ani při
chybě ověření se spojení automaticky neopakuje. Test ověřuje klasifikaci
chyby, nikoli úspěch druhého spojení se skutečnou službou.

`6b29305b9e05d0a8ecc13a3b` (úklid `canceled`): první spojení potvrdilo
obraz, klik a `x` v B, nulový vstup v A i kontinuitu obou relací.
V B se na 1470 × 956 při 2× potvrdily tři pohyby a oba kliky přesně
na (1470,800) a (1470,1112). Reconnect se stejnými ID 100002/100078
nedodal úplný snímek (839550 z 1024000 px), vstup se při něm netestoval.
Zkouška změny režimu se proto přesunula před první odpojení. Druhý běh
`6b2930c59e05d0a8ecc13a99` čekal na SSH a skončil `canceled` bez měření.

Syntetický scénář 1101 → pixel → první 0x51 při stejné pixelové velikosti
před opravou chybně zahodil pixel (`DisplayStream.c`, kontrola pokrytí),
po opravě ho zachová. Přechod mezi dvěma známými měřítky pokrytí stále
resetuje. Přesné pořadí zpráv v neúspěšném reconnectu není doložené.

`6b2933779e05d0a8ecc13c31` (úklid `canceled`): dorazil snímek 1280 × 800,
ale chyběla značka i připravenost B. A mělo fokus, žádný vstup se neposlal.
Log B byl prázdný, spuštění procesu nelze prokázat pouze podle bootstrapu.
Test Retina a změny měřítka se proto neprovedl.

`6b29368b9e05d0a8ecc13dae` (úklid `canceled`): snímek 1280 × 800 a
připravenost B, ale sonda skončila při čekání na agenta před ověřením
vstupu. Agent se spustil v auditní relaci 100087, v logu je i
`receiver inconsistent` bez času, takže souvislost s nedostupností není
prokázaná. Čtyři domény `INCOMPLETE`, A v obou režimech zachovalo ID
100002. Test po výjimce mohl nechat otevřené původní spojení do B.
Nově se při výjimce uzavírá před zátěží a kontrola agenta následuje až
po ověření vstupu. Výsledek agenta se vyhodnocuje zvlášť od A/B.

`6b293a7f9e05d0a8ecc13fde` (304 s, úklid `canceled`): `PASS: Codemagic A/B session check`.
První spojení a dva reconnecty potvrdily obraz B, klik a `x` v B, nulový
vstup do A a shodu auditních ID 100002/100087. Při prvním spojení byla
identita procesu agenta ověřena po 43,6 s, ale značka v obrazu se nepotvrdila.
Oba reconnecty potvrdily i značku agenta a geometrii 1280 × 800 při 1×.
Čtyři domény `INCOMPLETE`: neúplné snímky a chyby přihlášení či konzole,
audit A zachován ve frontě i při paralelním startu. Tento běh neměřil
změnu měřítka při stejném počtu pixelů ani automatické opakování pozdravu.

## Čtyři domény 21. 12. 2026

### Po doplnění pozastavení relace

Poslední měření `6b287dc56ab779f54a44b66b` (`26B123`, 293 s):
`PASS: Codemagic A/B session check`, ale `INCOMPLETE: four-domain resolution and reconnect`.
Při přihlášení i obou reconnectech byla ve snímku značka B, B potvrdil
klik i `x`, A nedostal vstup a zůstala auditní ID 100002 a 100090.
V následné frontě B–E přišlo 2940 × 1912 se zprávou o jednom displeji
u všech čtyř, 1470 × 956 u B–D. E neprokázal 1× do 20 s.
Pět pozastavení u B–D skončilo úplným obrazem 1470 × 956 se stejnými
auditními ID. Sonda v této části neposílala vstup. Při souběžném reconnectu
po odpojení všech čtyř nepřišel včas ani pozdrav serveru. A zůstal shodný.
Test používá `Connection` a frontu, nikoli okna SwiftUI. Neověřuje obnovení
agenta; v logu B je také `Agent: receiver inconsistent`.

Předchozí pokusy:

- `6b2878626ab779f54a44b4b8`: A/B prošlo, B dvakrát obnoven,
  C po pozastavení bez úplného snímku.
- `6b2879f06ab779f54a44b537`: po opravě čtení zpráv již načtených
  do vyrovnávací paměti se obnovily B i C. D oznámil 2940 × 1912,
  ale bez pixelů. Běh vyčerpal limit v paralelní části.
- `6b287b956ab779f54a44b5c9`: chyběla grafická doména běžce při startu.
- `6b287c056ab779f54a44b5ec`: A/B prošlo. Při souběžném reconnectu
  po opakované konfiguraci hlásily C, D a E dva displeje. Šířka 5880
  nebyla pozorována. Následující verze po odeslání konfigurace obnovuje
  jen pixely. Vliv této změny na počet displejů při souběžném reconnectu
  zatím nelze určit, protože poslední běh nedostal odpověď serveru.

U všech pěti VM bylo ověřeno ukončení (`canceled`).

### Výchozí měření

Jednorázová VM `26B123`, build `6b286dec6ab779f54a44b143`, 198 s.
`PASS: Codemagic A/B session check`: při prvním přihlášení i obou
opětovných připojeních souhlasila nová značka B v obrazu 1280 × 800,
B potvrdil klik a klávesu `x`, A nedostal vstup. Po odpojeních zůstala
auditní ID A 100002 a B 100101. Stav VM po úklidu: `canceled`.

`INCOMPLETE: four-domain resolution and reconnect`: samostatná sonda
bez vstupu měří rozměry, nikoli identitu obsahu čtyř ploch. Ve frontě B
přešel z 2940 × 1912 na 1470 × 956. Při přihlášení C přestal macOS
jednoznačně potvrzovat konzoli, takže B zastavil spojení. Po 1,92 s sonda
opět ověřila původní A. Totéž u C při přihlášení E (7,51 s). C nedokončil
1× a E ani jeden režim v limitu 12 s. D a později všechny čtyři souběžné
pokusy selhaly před nabídkou přihlášení. A si zachoval stejné auditní ID.
Pořadí a stav serveru se mezi průchody lišily, příčina selhání nabídky
není prokázána. Zdvojení 5880 × 1912 ani chyby 20/1105 se nezopakovaly.

Předchozí pokus `6b286b5c6ab779f54a44b072` zastavila kontrola konzole
v sondě B po dokončení vstupních testů. Sonda se teď před měřením displejů
ukončuje. `6b286c176ab779f54a44b0a9` vyčerpal čas bez výsledku; průběžný
výpis logu byl doplněn až poté. Obě VM skončily ve stavu `canceled`.

## První pokus 17. 12. 2026

Build `6b23ebba31fc09bae70eca49`, `mac_mini_m2`, macOS 27.2 (`26B123`),
7 CPU, 12 GiB RAM. Čekání 3:43, od přidělení po zrušení 6:19. Prošlo
SSH, přenos lokálního balíčku, sudo, grafická konzole 501, vytvoření
a autentizace B (502), členství ve skupině a restart Screen Sharing.
Log buildu končí chybou Launch Services `-10825`: binárky vyžadovaly
27.3. Lokální příprava nyní cílí na 27.0.

Při ručním opakování přes SSH na stejné VM po nastavení nového hesla
testovacího B se opravený Padded spustil v A. Kontrola přes SSH ukázala
`gui/502` a Setup Assistant v B. SSH nedodalo závěrečný výstup sondy.
Obraz, vstup, kontinuita A a reconnect nejsou ověřené. Build byl zrušen
přes API a stav `canceled` potvrzen.

## Příprava prvního přihlášení B

Před prvním grafickým přihlášením připraví `first-login-B` pro nově
vytvořeného `paddedb` dvě sady předvoleb. `com.apple.SetupAssistant.plist`
obsahuje stav úvodních panelů a `loginwindow.plist` čísla i řetězce verze
a buildu skutečné VM. Podle [pozorování Lume na macOS 27](https://github.com/trycua/cua/pull/4027)
může bez druhého souboru systém při prvním přihlášení znovu naplánovat
průvodce i přes vyplněné předvolby Setup Assistantu. Viz také
[přípravu uživatelských předvoleb v Limě](https://lima-vm.io/docs/usage/guests/macos/#suppressing-first-login-setup-screens).

Toto nastavení patří jen do testovací VM. Testuje přihlášení odhlášené
domény s již připravenými předvolbami, nikoli celý proces prvotního
nastavení uživatelského účtu. Pokud průvodce v B běží i po pěti kontrolách,
sonda v B zkusí přes Zpřístupnění stisknout pojmenovaná tlačítka pro
přeskočení nebo odložení. Pokračování nabízí jen na informačních panelech.
Bez oprávnění nebo rozpoznaného tlačítka skončí s chybou. Sonda čeká
na Finder bez průvodce a klávesu `x` odešle až po ověření značky B.

## Druhý pokus 17. 12. 2026

Build `6b23f23331fc09bae70ecdca`, macOS 27.2 (`26B123`). Po opakování
stažení přístupu SSH na stejné VM prošel přenos. S připravenými předvolbami
se spustil Finder i značka v B bez ručního zásahu. Log hlásil `Starting
marker in B`, nikoli aktivaci záložního proklikávání. Samotné ovládání přes
Zpřístupnění tím není ověřeno.

Při přihlášení odhlášeného B se ověřila značka 1280 × 800, příjem `x`
v B, nula v okně A a kontinuita relací po odpojení. Při dalším připojení
souhlasila auditní ID (A 100002, B 100084) i značka B. Sonda B zaznamenala
za oba pokusy jediný klik a jediný stisk `x`. Druhý vstup nepotvrdila,
test skončil `wrongInput` po 78 s. Příčina není prokázána. VM byla ukončena
přes API (`canceled`), od přidělení do ukončení uplynulo 1:56.

## Změna hesla a opětovné připojení 17. 12. 2026

Build `6b23f79331fc09bae70ed087`, macOS 27.2 (`26B123`), skončil
`PASS: Codemagic A/B session check (87s)`. Stav po úklidu ověřen přes API:
`canceled`. Po vytvoření testovacího účtu B s využitím `sudo` sonda v A
změnila heslo B přes `PasswordChange.change` se současným heslem bez další
autorizace správce. Ověřila nové heslo přes Open Directory a použila ho
pro obě spojení. Heslo dodala testovací příprava, nikoli Touch ID.

Při prvním přihlášení i při reconnectu byla ve snímku 1280 × 800 značka B.
B zaznamenal postupně jeden a dva stisky `x`, okno A žádný. Po obou
odpojeních zůstala auditní ID A 100002 a B 100082. Sonda čekala po odpojení
dvě sekundy. Jediný úspěšný běh nedokazuje příčinu předchozího `wrongInput`.
Registrace agenta ani průchod systémovými dialogy nebyly součástí testu.

## Oddělení kliku a klávesy 17. 12. 2026

Oba běhy použily macOS 27.2 (`26B123`) a skončily po úklidu `canceled`.
V obou prošlo vytvoření B a změna jeho hesla. Sonda už pro každé spojení
vyžaduje novou náhodnou značku v obraze i v potvrzení od B.

- `6b23fde131fc09bae70ed35b` (54 s): první klik a `x` dorazily do B.
  Po odpojení i po reconnectu souhlasila auditní ID A 100002 a B 100082.
  Při reconnectu prošla nová značka i připravenost B. Do pěti sekund
  ale B nepotvrdil další klik, okno A zaznamenalo nulu. Sonda proto
  neposlala druhé `x` (`unconfirmedClick`). Dvousekundová pauza po
  odpojení tedy sama o sobě nezaručuje úspěch.
- `6b24004a31fc09bae70ed484` (76 s): po přihlášení dorazil snímek
  1280 × 800, ale selhala společná kontrola obrazu a fokusu
  (`unconfirmedImageOrFocus`). Neproběhl ani první klik. Měření pohybu
  před klikem po reconnectu se tedy nespustilo. Následně doplněné výpisy
  `Image gate`, `Focus gate` a `B ready seen` zatím nemají živý výsledek.

## Lokální ovládání

Codemagic vyžaduje aplikaci s Git repozitářem. Do kořene samostatného
pomocného repozitáře patří pouze `Tests/Codemagic/codemagic.yaml` pod
názvem `codemagic.yaml`. Připoj tento repozitář jako osobní projekt.
Padded se sestavuje z pracovního adresáře na lokálním Macu, včetně
necommitnutých změn. Do VM se přenášejí jen aplikace, sonda a dva skripty.

Celý test včetně přenosu a ukončení VM:

```sh
python3 scripts/codemagic-lab.py run 6b23eb77b136de7a928ac5d6
```

`run` čeká na SSH nejvýše 10 minut a po odeslání balíčku na výsledek
nejvýše 6 minut. Log kroku uloží do `.build/padded-session-BUILD_ID.log`.
Pokud po výsledku zůstane VM kvůli SSH aktivní, zruší build. Stav
`canceled` v Codemagicu pak vyjadřuje ukončení VM; o úspěchu testu
rozhoduje výsledek kroku a závěrečný `PASS` v logu.

Jednotlivé příkazy pro ladění:

```sh
python3 scripts/codemagic-lab.py prepare
python3 scripts/codemagic-lab.py start APP_ID --branch main
python3 scripts/codemagic-lab.py status BUILD_ID
python3 scripts/codemagic-lab.py send BUILD_ID
python3 scripts/codemagic-lab.py log BUILD_ID
python3 scripts/codemagic-lab.py cancel BUILD_ID
```

`start` vrátí ID buildu. API v3 čte token z místní Klíčenky pod
`padded-codemagic-api`. `send` z odpovědi poskytovatele přečte dočasný
SSH klíč a adresu brány bez spuštění staženého skriptu. Při HTTP 202
ještě není přístup připraven; opakuj `send` pro stejné ID, nikoliv `start`.
Runner čeká na přenos čtyři minuty od začátku kroku. První běh proveď bez
VNC: test restartuje právě službu sdílení obrazovky. `cancel` slouží
k předčasnému ukončení běžícího buildu.

V kroku **Receive local build over SSH and test GUI sessions** najdi poslední `===`
   a `PASS:` nebo `FAIL:`. Log je také v artefaktu `padded-session.log`,
   pokud jeho sběr doběhne. Při timeoutu použij výstup kroku.

Workflow nemá automatické triggery. Používá M2, Xcode 27.2 a limit
15 minut včetně čekání na přenos. Na začátku testu vypíše skutečný build macOS;
shoda s `26B131` není zaručena. Disk, účty a změny služby zaniknou s VM.

## Jak číst výsledek

- `environment`, `sudo`, `console-A`: potřebujeme macOS 27 ve VM,
  neinteraktivní root a přihlášeného uživatele runneru na konzoli.
- `local-build`: ověření podpisů přenesené aplikace a sondy.
- `create-B`, `sharing-access`, `sharing-service`: čerstvý standardní účet
  `paddedb`, ověření náhodného hesla, přístup ke sdílení a restart služby
  přes `launchctl`. Samotný úspěch restartu nedokazuje přístup k obrazu.
- `session-check`: spouští Padded.app a samostatnou sondu nad `Connection`.
  `stage=5 flags=95` znamená nepodporovanou nabídku po autentizaci.
  V Limě pomohlo vypnout a zapnout Sdílení obrazovky v GUI. `Setup Assistant`
  znamená nedokončené první přihlášení B. V obou případech není prokázán
  bezobslužný průchod.
- Po každém připojení sonda pod účtem A volá stejný `AgentLaunch.start`
  jako aplikace. `Agent launch status: 0` je pouze výsledek zavedení úlohy.
  `PASS: agent UID, audit session and code in B` navíc dokládá, že klient
  ověřil protistranu na socketu podle UID, auditního ID a CDHash sondy.
  Sonda vyžaduje také zprávu `hello` od agenta. Tím kontrolu ukončí
  před potvrzením QR a přístupem ke schránce. Záznam `receiver transport`
  po tomto odpojení je očekávaný. Vypršení čekání na socket označuje
  `INCOMPLETE: agent` a test selže.
- `PASS: Codemagic A/B session check` nyní vyžaduje tři průchody (první
  připojení a dvě opakování). Při opakování kontroluje pohyb ukazatele v B
  na dvě místa před klikem. Vždy vyžaduje novou značku B při 1280 × 800,
  potvrzení kliku před odesláním `x`, příjem `x` v B, nulu v okně A a stejná auditní ID po
  odpojení. Pokud je v logu `INCOMPLETE: no full frame`, první obraz dorazil až po
  explicitním opětovném připojení. Pro ověření opakovatelnosti spusť
  stejný balíček znovu na nové VM.

Test nepoužívá Touch ID, neautomatizuje tlačítka aplikace a vynechává
experiment s přetažením souboru z lokálního testu.

### Automatický agent, 20. 12. 2026

Na `26B123` v `6b2849586ab779f54a44a34f` nestačil návratový kód 0
ke spojení do pěti sekund. V `6b2849fb6ab779f54a44a395` se spojení
podařilo po reconnectu, třetí přihlášení ke Sdílení selhalo. Po změně
sondy na souběžné čekání s obrazem a použití standardního plánování
úlohy prošel `6b284aa96ab779f54a44a3fa` (`PASS: Codemagic A/B session
check (71s)`). První ověření agenta trvalo 40,16 s, další 1,15 a 1,13 s.
Příčina prvního zpoždění není doložená. Všechny tři průchody potvrdily
obraz i vstup v B a kontinuitu A. VM byly po zkouškách ukončeny.
