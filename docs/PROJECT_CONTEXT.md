# Padded — kontext projektu

## Cíl

Aktuální aplikace se jmenuje **Padded**. Vyvíjí se v `Padded/`; sestavení a spuštění: `bash scripts/build-padded.sh --run`.

Na čistém checkoutu nebo po změně dekodéru spusť před `bash scripts/check-padded-offline.sh`
nejprve `bash scripts/build-padded.sh --adhoc`. Test obrazového proudu vyžaduje
aktuální sestavenou knihovnu. Release workflow testuje přímo svou kopii přes
`bash scripts/check-padded-offline.sh .build/padded-release`.

Uživatel vybere doménu (běžný účet macOS) a otevře její plochu ve vlastním fullscreen Space bez ručního kopírování hesla. Obraz i vstup mají patřit zvolenému účtu B a místní relace A má zůstat zachovaná. Podrobnosti o rozsahu produktu zachycuje [původní zadání](../.project/CHARTER.md).

## Proč padla klíčová rozhodnutí

- Domény zůstávají účty na sdíleném hostiteli. VM slouží jako testovací prostředí; přesun domén do VM by změnil produkt.
- Nativní rozhraní má vlastní plochu klienta. Oddělení rozhraní od transportu umožňuje ověřovat výběr cíle, zrušení připojení a návrat z relace v označeném demo režimu.
- C15 hodnotí obraz, příjem klávesy a kontinuitu relace A odděleně: správný obrázek sám neříká, kam doputoval vstup ani zda původní relace přežila odpojení.
- [Architektura Domain Agentu](domain-agent.md) určuje, jak přidávat funkce vyžadující přístup do grafické relace domény. Prvními jsou schránka a přenos souborů; návrh odděluje lokální ověřené spojení od transportu obrazu a vstupu.

## Co je skutečně ověřené

- [Čtyři domény na Codemagic](padded-codemagic.md) na `26B123`, build `6b287dc56ab779f54a44b66b`: A/B prošlo včetně dvou reconnectů. Při nejednoznačné konzoli se klient na nejvýše 15 s pozastaví a vyžaduje shodné relace a nový úplný snímek. Sonda ověřila pět obnovení obrazu při přihlašování dalších domén. Čtyři domény ve frontě dodaly 2×, pouze tři i 1×; souběžný reconnect selhal před přihlášením. Přesné zdvojení 5880 × 1912 z fotografie se zatím ve VM nezopakovalo.

- [Codemagic](padded-codemagic.md) `6b284aa96ab779f54a44a3fa` na `26B123`: sonda po prvním přihlášení B i dvou reconnectech bez další interakce ověřila agenta v B, obraz B, klik a `x` v B, nulový vstup v A a zachování obou auditních ID po odpojení. Ověření agenta trvalo 40,16 s, 1,15 s a 1,13 s. Sonda používá vlastní binárku se stejnou cestou spuštění; neměří Touch ID, registraci starší verze ani přenos schránky v běžné aplikaci.

- [Diagnostika opětovného připojení](padded-codemagic.md) na `26B123`: při `6b23fde131fc09bae70ed35b` po reconnectu souhlasila nová značka B i auditní ID, B ale nepotvrdil klik a sonda `x` neposlala. V `6b24004a31fc09bae70ed484` selhala už kontrola obrazu nebo fokusu před prvním klikem. Stabilita vstupu po reconnectu není doložená.
- [Codemagic](padded-codemagic.md) na `26B123`: build `6b23f79331fc09bae70ed087` ověřil změnu hesla předpřipraveného B pomocí jeho současného hesla bez další autorizace správce. Při prvním připojení i po reconnectu sonda ověřila obraz B, příjem `x` v B, nulu v okně A a kontinuitu obou relací. Předchozí pokus skončil při druhém vstupu `wrongInput`, příčina není prokázána. Touch ID, registrace agenta ani přidání účtu přes rozhraní aplikace nebyly součástí živého testu.
- [Testovací VM Lima](padded-vm.md) na `26B131`: `bash scripts/check-padded-vm.sh` ověřil `sudo`, heslové odemčení dočasné souborové klíčenky, podpis přenesené aplikace, spuštění agenta bez lístku a vypnutí VM. VM má 4 vCPU, 4 GiB RAM a disk 48 GiB. Režim `--gui` ověřil automatické přihlášení A, okno Padded a autentizaci B. Po aktivaci přes `launchctl` klient odmítl nabídku `flags=95`. Po vypnutí a zapnutí Sdílení obrazovky v GUI VM vznikla samostatná relace B, A po odpojení zůstal `OnConsole`. S běžícím Setup Assistantem v B nedorazil úplný snímek. Touch ID VM nepokrývá.
- V navazujícím `--gui` bez Setup Assistantu první přihlášení B opět nedalo úplný obraz. Po explicitním opětovném připojení sonda dvakrát ověřila náhodnou značku B ve snímku 1280 × 800, příjem `x` v B po kliknutí, nulu stisků v okně A a shodu obou auditních ID po odpojení. V běžné `Padded.app` jsme ve VM prošli čtyřkrokový průvodce včetně otevření Sdílení a kontroly členství. Přenos testuje samostatná sonda přes `Connection`.
- Na `26B131` po ověření přes RSA/SRP výběr relace v1 pro dva odhlášené účty vedl ke stejnému systémovému `loginwindow`. Při připojení k `test` byl na obraze název jiného účtu a výzva k zadání hesla. Experiment s v2 sice vytvořil grafickou relaci, ale nepotvrdil použitelný obraz. Během zkoušek zamrzlo místní GUI a vlastník `/dev/console` neodpovídal relaci označené `OnConsole`. Příčinná souvislost není prokázána.
- Po restartu se vlastník `/dev/console` opět lišil od účtu `OnConsole`. `ConsoleSession` proto ověřuje fyzickou relaci volajícího pomocí `OnConsole`, UID a auditního ID. Pro existující plochu používá klient v1. Jen po volbě **Přihlásit a připojit** pro odhlášený účet požádá přes v2 o novou relaci. Před zobrazením vyžaduje přihlášenou relaci cílového UID a nezměněnou relaci hostitele. Obě větve pokrývají syntetické testy.
- Po vydání `17d454a` vlastník potvrdil úspěšné připojení k předtím odhlášené doméně přes **Přihlásit a připojit**. Jde o jeden živý pokus. Identita obrazu, příjem vstupu, opakované připojení a stabilita při přepínání Spaces vyžadují samostatné ověření.
- Na displeji s výřezem vlastník potvrdil zobrazení přes celý panel po doplnění `DesktopStrip`. AppKit vyhradil nad fullscreen oknem 33 bodů. Obojí vykresluje stejný snímek se společným mapováním vstupu; velikost doplňku určuje skutečná mezera. Virtuálnímu displeji se předává rozlišení, nikoliv geometrie výřezu. Vlastník hlásí nižší polohu nabídek a odlišné chování fullscreen aplikací v doméně. Příčina uvnitř vzdálené relace není ověřená.

- [Záznam ověření nativního rozhraní a C15](../.project/review/wave-3.cycle1.md) dokládá průchod demo aplikací a 44 offline scénářů C15 s 388 kontrolovanými stavy okna. C15 funguje v simulaci; výsledky nejsou měřením na skutečných účtech.
- Podle [pozorování vlastníka](../.project/build/T016-owner-type-offer.md) na macOS `26B131` server nabídl mimo jiné typ 33. Pozorování skončilo u nabídky: žádný typ nebyl vybrán, přihlašovací údaje nebyly odeslány a režim Standard klienta Apple nebyl vyzkoušen.
- Navazující živá zkouška na macOS 27.2.1 (`26B131`) použila funkci klienta pro načtení klíče: dvě samostatná spojení na `127.0.0.1:5900` v typu 33 vrátila shodný otisk SHA-256 veřejného RSA klíče. Při dalším měření byl otisk shodný i před restartem služby Screen Sharing a po něm. Zkouška skončila před odesláním jména, použitím hesla a výběrem relace. Restart celého Macu zkoušen nebyl.
- Aktuální klient vyžaduje typ 33 a před načtením hesla porovnává otisk předloženého veřejného klíče, pokud už byl uložen. První otisk ukládá až po ověření `M2` a úspěchu autentizace; typ 30 se nepoužívá. Přijetí správného `M2`, odmítnutí chybného a přechod k výběru relace na stejném socketu ověřuje syntetický test. Stabilita skutečného klíče, kompatibilita přesného buildu macOS a izolace relace nejsou tímto testem doložené.
- Dřívější varianta s přihlašovací klíčenkou v testu přečetla smyšlené heslo v prvním buildu; druhý build se stejným lokálním podpisovým pravidlem dostal `errSecAuthFailed`. Přístupová pravidla položky obsahovala `cdhash` prvního buildu. Pokus s Data Protection Keychain skončil `errSecMissingEntitlement`.
- Běžný build nyní používá šifrované soubory v `Application Support/Padded/EncryptedCredentials` a Secure Enclave s `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` a `.biometryCurrentSet`. Původní položky klíčenky a soubory `TestCredentials` se automaticky nepřesouvají; heslo domény lze zadat znovu. [Test se dvěma podepsanými buildy](../scripts/check-padded-keychain.sh) na tomto Macu bez registrovaného otisku ověřil, že se při odmítnutém uložení nevytvoří žádné úložiště. Odemčení druhým buildem, zrušení výzvy a chování při zamčeném Macu zůstávají k ověření na Macu s Touch ID.
- Stejný test v režimu `mock` prošel bez registrovaného otisku: druhý podepsaný build přečetl smyšlené heslo po simulovaném schválení, odmítl simulované zrušení, zamčení i čtení bez interakce a pak položku odstranil. Mock nahrazuje správu klíče a Touch ID jen v testovacích binárkách; šifrování hesla a souborové úložiště používají běžný `LoginStore`.
- [Screen Sharing na `26B131`: klient, server a meze důkazů](apple-screen-sharing-26B131.md) shrnuje identitu komponent, privátní API, implementace RSA/SRP, výběr relace a návrh měření obrazu, vstupu a kontinuity A. Rozlišuje místní pozorování od kódu třetích stran a návrhu testu.

## Lokální sestavení po `17d454a`

- **Diagnostika → Logy** otevře `~/Library/Logs/Padded/`. Klient střídá
  `sessions.log` a `sessions.previous.log` (každý nejvýše 2 MiB). Spojení
  odlišuje náhodné ID v informacích o obrazu. Časy jsou UTC a `ms` od
  vytvoření spojení. Log neobsahuje jména účtů, soubory, obraz, obsah
  schránky, souřadnice, klávesy ani přihlašovací údaje.
- Při zpoždění porovnej `queued` → `opening` (fronta domén),
  `auth_confirmed` → `connected` (otevření relace) a `frame_ready`.
  `sample` shrnuje přibližně 10 s: maxima `max_queue_ms` (vstup čekající
  v klientovi), `max_send_ms`, `max_read_ms` (čekání i dekódování dávky)
  a `max_copy_ms` (kopie obrazu). `backlog_bytes` je okamžitý počet
  nepřečtených bajtů, `poll_gap` prodleva mimo čtení od 500 ms.
  `frame_after_drag` je první zpracovaný obraz po odeslání uvolnění myši,
  nikoli doklad převzetí souboru nebo měření odezvy serveru.

- **Diagnostika…** v přehledu ověřuje místní záznam účtu a stav relace bez připojení. Uložený otisk či existence šifrovaného souboru nejsou důkazem aktuální dostupnosti serveru nebo platnosti hesla. Export používá předem definované položky bez jmen účtů a bez obsahu plochy.
- **Rozlišení celé obrazovky** se ukládá pro každou doménu. Při prvním úplném snímku klient vyžádá cílové rozlišení; po odeslání čeká na shodu nejvýše dvě sekundy, pokud má úplný obraz. Odlišné rozměry oznámí. **Informace o obrazu** rozlišují požadované a přijaté pixely. Počet změn za sekundu může na nehybné ploše klesnout na nulu.
- Zaměřená plocha se pokouší zachytit ⌘Tab, ⌘Mezerník a ⌃↑/↓. Čtyři prsty dolů ve fullscreen vyvolají ⌃↑, pokud AppKit dodá dotyky. ⌃←/→ slouží hostiteli, ⌘. nebo ⌃⌥Esc uvolní vstup. Testy pokrývají směrování a rozpoznání gesta, nikoliv souběh se systémovými zkratkami macOS.
- [Agent](domain-agent.md) se po ověření připojení spouští automaticky pod účtem domény přes `su` a dočasnou úlohu `launchd` v grafické relaci. Použije už odemčené heslo domény. Ruční registraci v doméně nahrazuje kontrola dvojice relací, identit účtů a podepsaného sestavení.
- Převzetí účtu, svázání UUID, dokončení a zrušení rozpracované domény a odebrání profilu používají při dostupné biometrii místní potvrzení Touch ID bez heslové alternativy. Na Macu bez biometrie zůstává potvrzení v aplikaci. Toto potvrzení neopravňuje ke správě macOS. Vytvoření účtu a nastavení Sdílení autorizuje systém.
- Syntetický server ověřil návaznost zpráv RFB 32 a 31 bez rozbalování nabídek souborů. Při chybě čtení klient zobrazí poslední typy zpráv. Pád při přetažení uvnitř domény zůstává otevřený.
- Rozpracované vytvoření účtu má záznam v `Application Support/Padded/Provisioning`. **Dokončit** vyžaduje předchozí ověření a shodu UID i UUID. Zrušení rozpracování nemaže účet. Testy simulují přerušení před a po ověření, kolizi a opakované převzetí šifrovaného záznamu. Klient znovu kontroluje identitu i po čekání na heslo a před jeho změnou.

## Co zůstává otevřené

**Přidat doménu** rozliší nový a existující místní účet. Převzetí uživatel potvrzuje; Padded zaznamená UUID účtu a před připojením ho znovu ověří. Pro nový standardní účet Padded předá náhodné heslo přes soukromou rouru a terminál programu `sysadminctl interactive`, po vytvoření ho ověří přes Open Directory. Administrátorské ověření obsluhuje macOS. Ověřená je pouze validace jmen a simulovaná výzva, skutečné založení účtu, přístup ke Sdílení obrazovky a první přihlášení zbývá ověřit. Odebrání z Padded nemaže účet ani domovskou složku.

Barvu a název ikony ukládá klient na hostiteli. Změny popisku se nepřebírají z obrazu ani ze zpráv agenta. Překryv je důvěryhodný jen za předpokladu, že doména nemůže přepisovat hostitelskou aplikaci ani její nastavení.

Lokální změny rozhraní: barva profilu a první dva znaky zobrazovaného jména označují doménu. Při výpadku obrazu se zobrazí rozmazaný náhled (nejvýše 64 px na delší straně), uložený v uživatelské cache. Náhled se nepoužívá jako živý snímek. Test pokrývá uložení, oddělení profilů a odstranění.

Ruční zadání hesla se nabízí při chybějícím či nedostupném záznamu nebo uzavření spojení při čekání na důkaz SRP (samo o sobě nedokazuje špatné heslo). Změna hesla používá Open Directory a vyžaduje současné heslo účtu. U svázané domény ho lze odemknout z úložiště přes Touch ID nebo zadat ručně. Po změně se klient pokusí uložit nové heslo ještě před připojením. Není to administrátorský reset.

[Přehled důkazů k transportu](standard-transport-evidence.json) nedokládá, že na `26B131` klient ověří protistranu včas, obdrží chráněné udělení oddělené relace B a sváže s ní obraz i vstup. Chybí také živý důkaz kontinuity A. Offline testy a živé testy s testovacími účty uvnitř jednorázové VM Codemagic jsou předem schválené podle `AGENTS.md`. Připojení ke skutečným účtům nebo zásah do nich vyžaduje výslovný souhlas.

Původní plány, rozhodnutí a úplné záznamy jsou v Git tagu `archive/gsd-path-final` (např. `git show archive/gsd-path-final:.project/STATE.md`). Slouží k dohledání historie.
