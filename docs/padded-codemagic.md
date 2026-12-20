# Padded na Codemagic

Ruční ověření, zda lze na jednorázové VM měřit přihlášení druhého účtu,
obraz, vstup a kontinuitu relací stejně jako v [Limě](padded-vm.md).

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
