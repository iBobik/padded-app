# Padded Domain Agent

## Architektura

Padded používá VNC pro obraz a vstup. Funkce, které potřebují přístup k AppKitu nebo souborům účtu domény, obsluhuje malý `PaddedDomainAgent` v jeho grafické relaci. Prvními funkcemi jsou schránka a výslovný přenos souborů. Agent je běžný uživatelský proces; Padded ani agent kvůli přenosu nemění oprávnění domovských adresářů.

### Automatické spuštění při připojení

Po úspěšném připojení Padded automaticky spouští agenta pro nové i existující domény. Oba účty potřebují přístup ke stejné aplikaci, typicky v `/Applications`. Stav ukazuje nabídka štítku domény. Při nedostupnosti agenta zůstává plocha použitelná.

Lokální balíček vytvoří `bash scripts/package-padded-local.sh`. Po ukončení
Padded přetáhni `Padded Lab.app` z `.build/padded-adhoc/Padded-Lab.dmg`
do `/Applications` a spusť nainstalovanou kopii. Doména před spuštěním
agenta zkontroluje spustitelnost stejné binárky ve své relaci. Stav 126
může znamenat například nepřístupný nadřazený adresář vývojového sestavení.

Hostitel znovu ověří místní účet a dvojici relací a použije heslo domény už odemčené pro připojení. Předá ho soukromou rourou a pseudoterminálem programu `su` bez další výzvy uživateli. Heslo není v argumentech, prostředí ani v manifestu. Touch ID slouží k původnímu odemčení v Padded. Administrátorskou autorizaci vytvoření účtu dál zajišťuje macOS.

Pod UID domény zavede `launchctl bootstrap` do `gui/UID` dočasnou úlohu pro Aqua. Po načtení se manifest smaže. Název úlohy obsahuje auditní ID obou relací a hash sestavení. Při opakovaném připojení se existující úloha aktivuje přes `kickstart`. Odpojení obrazu neznamená odhlášení. Při odhlášení domény úloha zaniká; další připojení ji vytvoří znovu. Původní manifest `SMAppService` zůstává v balíčku pro odstranění starších registrací.

## Experimentální zvuk

Po připojení agenta lze zapnout **Přehrávat zvuk domény**. Agent požádá ScreenCaptureKit o zvuk aplikací běžících v jeho grafické relaci a sleduje změny jejich seznamu. **Oprávnění zvuku v doméně…** otevírá nastavení záznamu obrazovky a systémového zvuku pod účtem domény. Zpřístupnění na hostiteli je samostatné oprávnění pro zkratky. Mikrofon ani obraz se z tohoto streamu neposílají. Při opuštění Space se zastaví přehrávání a agent po zprávě `pause` ukončí zachytávání.

Stereo PCM (48 kHz, Float32) putuje v odpovědích na dotazy po ověřeném spojení. Změny schránky mají přednost. Fronta zachytávání drží nejvýše 100 ms zvuku. Offline test používá syntetická data a socketpair. Oprávnění, izolaci zvuku jednotlivých relací, skutečný výstup a latenci je nutné ověřit na Macu.

## Lokální spojení a rozšíření

- Unix stream socket na krátké cestě v adresáři pro konkrétní dvojici účtů. Nastavení přidělí jen potřebná práva k průchodu a spojení; pouze vlastník listeneru může vytvářet a odstraňovat jeho položku. Do tohoto adresáře se neukládá obsah přenosů. Cesta není důkazem identity.
- Před zprávami s daty obě strany ověří očekávané UID a identitu podpisu procesu pomocí peer audit tokenu od jádra (`LOCAL_PEERTOKEN`). Hostitel musí navíc důvěryhodně svázat grafickou relaci agenta s grafickou relací **konkrétního** spojení VNC. Samotné UID, název domény, PID sdělené protistranou ani hodnota ID v aplikační zprávě nestačí. Relace bez prokázané vazby nemá přístup k funkcím agenta.
- Nová funkce dostane vlastní pojmenovanou schopnost a zprávy s vymezeným směrem, daty, limity a okamžikem uživatelského souhlasu. Verzovaný protokol vyjedná pouze společné schopnosti; neznámou nebo nepovolenou operaci odmítne. Pro odpovědi a zrušení se používají identifikátory požadavků v rámci spojení. Odpojení ruší požadavky i dočasné oprávnění pro danou relaci. Neukládat obsah do logů.
- Rozlišovat příkazy hostitele, události agenta a dokončení operace. Agent nesmí získat obecné čtení schránky hostitele, otevření zadané hostitelské cesty ani spouštění příkazů. Nové funkce sdílejí ověřené spojení a jeho životní cyklus; souhlas se schránkou sám neopravňuje k jiné funkci.

## Schránka

Sdílení se naváže automaticky pro otevřenou relaci. Směr doména → hostitel sleduje změny `NSPasteboard.changeCount` pouze během aktivního Space příslušné domény. V režimu okna rozhoduje zaměřené okno, protože na jednom Space může být více domén. Při aktivaci se zaznamená výchozí stav, starší obsah se nedohání. Hostitel ověří stejnou aktivaci Space také bezprostředně před zápisem, aby opožděné zprávy nepřepsaly schránku po odchodu a návratu. Změny vyvolané vlastním zápisem se nevracejí.

Směr hostitel → doména čte hostitelskou schránku až při `⌘V` v zaměřené vzdálené ploše. Agent potvrdí zápis vybraných dat a teprve poté Padded předá vzdálené `⌘V`; po neúspěchu, ztrátě fokusu či změně relace zkratku neodešle. Hesla spravovaná aplikací nikdy nevstupují do protokolu schránky.

Přenáší se uspořádaný seznam položek, každá s podporovanými reprezentacemi (typ a data). Přenášet přenositelné formáty bez převodu; procesové reference, přístupové tokeny a cizí souborové cesty se nepřebírají. Limity počtu a velikosti platí před alokací i před publikací. Nepřenositelná položka nesmí vést ke smazání cílové schránky ani k vložení jejího starého obsahu. Zbývá ověřit, jak macOS vyhodnocuje programové čtení agenta a `⌘V` ve vzdálené ploše.

## Soubory a adresáře

Po připojení agenta nevyžadují soubory další přepínač. Z hostitele je vyžádá až ⌘V v zaměřené ploše. Opačným směrem se automaticky přenese nový výběr Finderu v aktivním Space. Přes hranici účtů je to kopie. Odesílatel otevírá pouze soubory z konkrétního výběru pod svými oprávněními a vytvoří soukromý snímek (ideálně APFS klon). Unix socket přes `SCM_RIGHTS` předává pouze čtecí deskriptory těchto snímků, ne originál, cestu do cizího home ani adresářový deskriptor. Obsah a popis celé sady patří ke stejnému požadavku.

Příjemce vytváří položky s novými jmény ve svém soukromém adresáři. Pro klon mezi účty přidělí odesílatel právě ověřenému UID pouze `ACL_READ_ATTRIBUTES`, `ACL_READ_EXTATTRIBUTES` a `ACL_READ_SECURITY` **na dočasném snímku**. Snímek zůstane za soukromým nadřazeným adresářem; originál ani adresář nedostanou dodatečná oprávnění. Přijatý čtecí deskriptor už pokrývá čtení dat. [Zdroj XNU](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/vfs/vfs_syscalls.c) vysvětluje, proč `fclonefileat` i tak kontroluje čtení metadat pod identitou příjemce.

Příjemce zkusí `fclonefileat` s `CLONE_NOOWNERCOPY`, bez `CLONE_ACL`; sám určuje výsledný režim a kontroluje zděděná ACL před zveřejněním. Při nepodporovaném klonu se autorizovaný obsah zkopíruje z čtecího deskriptoru. Snímek i jeho dočasné oprávnění zaniknou při úklidu přenosu. Rozdílné svazky nesdílejí bloky. Nejde o hardlinky ani trvalý přístup ke zdroji.

Adresáře představuje manifest relativních položek. Příjemce vytváří vlastní strom, odmítá únik mimo něj, nevstupuje do symbolických odkazů a nic nepřepisuje. Při chybě nebo zrušení uklidí nedokončenou sadu. Až po dokončení se do schránky vloží **místní** URL příjemce. Dokončená sada musí přežít odpojení tak dlouho, jak ji příjemce potřebuje pro vložení; nedokončené přenosy z předchozí aktivace Space se nesmějí dodatečně publikovat.

Limity jedné sady: 10 000 položek, 64 úrovní, 16 GiB. Typ obsahu souboru se nevyhodnocuje. Symbolické odkazy a speciální soubory se odmítají. Při vložení přes schránku provádí poslední operaci Finder; sdílení bloků finální kopie se musí ověřit zvlášť. Přetažení není implementované.

## Stav ověření

Zámek v soukromém dočasném adresáři domény omezuje agenta na jednu instanci pro konkrétní sestavení a cílovou relaci. Registrovaný agent čeká na schválené UID a UUID hostitele. Po ukončení spojení zastaví zvuk a obsluhu schránky. Nové spojení musí znovu projít kontrolou protistrany, ověřením obrazu a potvrzením výchozího stavu schránky.

`ClipboardChannel` ověřuje UID, auditní relaci a CDHash protistrany. Socket v `/Users/Shared` má ACL pro připojení hostitele a po navázání se odstraní. `ClipboardSharing` ověřuje náhodný QR kód v obrazu konkrétního spojení VNC. Hostitelská schránka se čte jen na ⌘V.

Vlastník potvrdil obousměrný přenos textu a vložení PNG souboru z hostitele do domény v předchozí verzi. Nový obousměrný přenos souborů a adresářů ověřuje test na pojmenovaných schránkách se stejným UID, včetně prázdných složek, více položek a odmítnutí úniku z cílového adresáře. Živé vložení ve Finderu mezi účty vyžaduje samostatné ověření.

Offline testy používají pojmenované schránky, syntetický QR kód a `socketpair`. Kontrolují odmítnutí záměny UID a auditních relací. Živá sonda v Codemagic kontroluje identitu agenta přes socket odděleně od obrazu a vstupu. Neověřuje Touch ID, migraci staré registrace ani aktualizaci aplikace.

13. 12. 2026: Jednorázová zkouška `ClipboardChannel` a `DomainClipboard` mezi skutečnými grafickými relacemi `padded` a `test` na pojmenovaných schránkách prošla. Oba konce ověřily UID, auditní ID a CDHash. Přenos textu s emoji a HTML do `test` byl potvrzen bez zpětné kopie, opačným směrem prošel bajtově shodný PNG. Oba procesy spouštěly stejnou binárku ve sdíleném umístění; s kopií v soukromém adresáři protistrany selhalo vyhledání jejího kódu. Zkouška měla explicitní dvojici relací a nepoužívala VNC, QR vazbu ani skutečné ⌘V.

[`ClipboardPayload`](../Padded/ClipboardPayload.swift) už převádí podporované položky AppKitu na omezený binární payload a zpět. Zachovává pořadí položek a všechny podporované reprezentace; při čtení i příjmu odděluje souborové URL od běžných odkazů. Dosavadní typy zahrnují text, HTML, RTF/RTFD, běžné obrázky, PDF a odkazy. Vlastní typy aplikací vyžadují doplnit pravidlo pro jejich přenos. `bash scripts/check-padded-offline.sh` ověřuje formáty a limity na pojmenovaných schránkách, takže nepřepisuje systémovou schránku.

Offline ověření lze pustit přes `bash scripts/check-padded-domain-agent-files.sh [adresář-na-APFS]`. Dva procesy pod stejným UID si předají čtecí deskriptor syntetického snímku. Test ověří vlastníka a režim, různé inody se shodným `ATTR_CMNEXT_CLONEID` a nezávislé změny obsahu. Nepoužívá schránku ani VNC.

Varianta `bash scripts/check-padded-domain-agent-files.sh --account test` používá stávající živý VNC test a uložené údaje účtu `test`. V jeho grafické relaci spustí jednorázového příjemce. Ověří odlišné UID na obou koncích, nepřístupnost originálu a rozliší úspěšný APFS klon od kopie čtením deskriptoru. Zdroj i socket jsou v dočasném adresáři se zvlášť přiděleným průchodem pro `test`. Oba testovací procesy ověřují kód protistrany pomocí `LOCAL_PEERTOKEN` a porovnávají hash své testovací binárky. Příjemce ověří přístup ke grafické relaci přes `SessionGetInfo`, vypíše jednorázový kód přijatý přes ověřený socket a test hledá stejný kód v obrazu VNC. Jde o pozorování jednoho průchodu, nikoli produkční vazbu nebo souhlas se sdílením. Test nepoužívá skutečnou schránku.

Grafickou cestu klienta lze spustit příkazem `bash scripts/build-padded.sh --test-run`. Ten vytvoří zvláštní `Padded Test.app` a s uloženými testovacími přihlašovacími údaji otevře jedinou doménu `test`. Nepřebírá produkční profily, obnovu otevřených domén ani soubor s otiskem serveru. Po výběru virtuální relace vyžádá 960 × 600 bodů při 2×, při neúplném obrazu zkusí ještě 1080 × 660 bodů při 2×. Úspěšnou velikost ponechá po dobu testu a první snímek nebo chybu hlásí do terminálu. Vstup dál čeká na úplný obraz. Testovací sestavení je určené jen pro připravený účet `test`. Pro následný příkazový test nad stejným buildem použít `PADDED_LIVE_BUILD_DIR="$PWD/.build/padded-adhoc" bash scripts/check-padded-domain-agent-files.sh --account test`.

Při živých pokusech 8.–9. 12. 2026 se testovací VNC klient připojil, ale ani po vyžádání obnovy nedostal úplný snímek. Příjemce se v grafické relaci nespustil.

Dne 9. 12. 2026 potvrdil grafický klient při výchozím rozměru 2940 × 1912 pouze dílčí aktualizace. Volba zlib místo ZRLE na tom nic nezměnila. Výslovný požadavek na konfiguraci virtuálního displeje 1920 × 1200 po připojení jednou přinesl celé plátno v jedné aktualizaci, ale opakovaný start grafického klienta zůstal bez úplného snímku. Test vlastníka dostal úplný snímek a rozpoznal výzvu k zadání hesla v grafické relaci. Ukončil se před vzdáleným vstupem; autenticita VNC protistrany ještě nedokládá, komu patří zobrazená výzva.

Srovnání s [vydáním na GitHubu `50463f7`](https://github.com/iBobik/padded-app/releases/tag/build-50463f7ddae70d5b0bd103e18c917f4224a627d3): obě verze používají stejný patch výběru virtuální relace a příkaz 2 ve verzi 1. Vydání se autentizuje přes ARD typ 30; lokální commit `c86a347` přechází na RSA/SRP typ 33. Domněnka, že problém zavinila změna verze příkazu, proto neplatí. Syntetický test typu 33 ověřuje celou zprávu výběru i odmítnutí relace bez dalšího provozu. Nedokládá, zda se skutečný server po typu 33 připojí ke stejnému stavu grafického přihlášení jako po typu 30. [Pozorování Marionette](https://github.com/TuringSoftware/Marionette/blob/main/Docs/protocol/apple-screen-sharing.md#session-select) popisuje verzi 2 pro založení nové relace; ta není součástí žádné ze srovnávaných verzí Padded.

Po restartu hostitele 12. 12. 2026 vlastník uvedl, že se na účet `test` znovu připojí. Samostatný pokus aktuálním `Padded Test` se zastavil dřív než prosincové pokusy s neúplným obrazem: po přečtení výzvy a odeslání klientského důkazu nedočetl odpověď s důkazem serveru. `M2` se neověřilo a klient nepřešel k výběru relace. Diagnostika nevypisuje obsah autentizačních rámců; výsledek neurčuje, proč odpověď nedorazila.

Při dalším měření 12. 12. zaznamenal `screensharingd` ve 21:26:52 neshodu klientského důkazu SRP a následně prodlevu přibližně 370 sekund. U předchozích pokusů server zaznamenal dvě po sobě jdoucí prodlevy. Samotný timeout klienta tedy nedokazuje nesprávné heslo. V 21:31:05 server ukončil spojení už před úvodní zprávou RFB. `TERMINAL_MAC_VNC_DIAGNOSTICS=1` rozlišuje uzavření, neúplné čtení a vypršení časového limitu. Režim `--test-run --prompt-password` vyžaduje ruční zadání bez automatického načtení uloženého hesla při prázdném poli.

Ve dvou vzorcích při vysokém vytížení serveru v 21:24 bylo vlákno aktualizací obrazu (kodek 16, ZRLE) v `deflate` v 1893 z 2294 a 1775 z 2177 vzorků. Neprokazuje to příčinu odmítnutí přihlášení. Pro srovnání lze sestavit `PADDED_TEST_RAW=1 bash scripts/build-padded.sh --test-run`. Nastavení platí jen pro nově sestaveného testovacího klienta a má vliv až po přihlášení, nikoli na již běžící spojení ostatních klientů.

Samostatný místní test na `26B131` spustil příjemce pod UID účtu `test` přes `su`, bez grafické relace. Mezi UID fungovalo oboustranné ověření kódu protistrany z audit tokenu. Čtecí deskriptor bez ACL pro metadata umožnil kopii bajtů; volání `fclonefileat` vrátilo `EACCES`. Po přidání tří výše uvedených oprávnění jen na snímku klon mezi UID prošel se shodným clone ID. Příjemce nemohl otevřít originál. Výsledný soubor měl vlastníka `test`, režim `0600`, žádný zdrojový ACL a samostatný obsah při zápisu. Test používal syntetický originál v neprůchozím podadresáři, nikoli domovskou složku.

Při záporné zkoušce se příjemce se správným UID, ale jinak podepsanou binárkou odmítl ještě před vytvořením snímku. Tato zkouška dokládá odmítnutí přenosu, ne konkrétní větev odmítnutí při porovnání podpisu.

## Lokální verze 15. 12. 2026

Starší varianta žádala o oprávnění správce nejvýše jednou za spojení.

Ověřovací QR má 33 × 33 bodů uprostřed horní hrany virtuální plochy. Na displeji s výřezem o výšce 33 bodů při odpovídajícím fullscreen rozlišení vychází pod kameru. V okně nebo bez výřezu může být krátce vidět. Offline test čte výzvu ze syntetických snímků při 1× a 2×, nikoliv z živé relace.

Vlastník potvrdil v dřívějším Preview obousměrný text a soubor PNG z hostitele do Finderu domény. Novější přenos více souborů a adresářů v obou směrech prošel offline přes pojmenované schránky a `socketpair`. Zbývá ověřit dokončení ve Finderu mezi dvěma účty a clone ID finální kopie.

Přetažení z Finderu hostitele ukládá jednotlivý soubor nebo složku přímo na plochu domény. Při kolizi jmen nebo více položkách se na ploše vytvoří samostatná složka `Padded XXXXXXXX`. Test ověřuje obsah kolekce, zachování existujícího souboru a nezměněnou schránku. Změna Space zruší čekající požadavek; již odeslaný přenos se může dokončit.

Přetažení uvnitř vzdáleného Finderu ovládají události myši. Klient čte a zahazuje doprovodné zprávy Apple ServerDragEvent (typ 32), bez přenosu dat na hostitele. Test `check-padded-rsa-srp.sh` ověřuje pokračování spojení po syntetických zprávách s prázdným i vícedílným obsahem.

`PADDED_DRAG_LAB=1 python3 scripts/codemagic-lab.py run 6b23eb77b136de7a928ac5d6`
testuje přetažení souboru mezi zdrojem a cílem AppKit v jedné doméně B.
`PASS: internal file drag accepted in B` vyžaduje převzetí správného souboru
a dokončení operace kopírování. Zvlášť se ověřuje doručení `x` přes totéž
spojení po uvolnění myši. Při prvním spojení se žádá ZRLE, při druhém RAW.
Jde o požadavek na kódování; skutečný formát jednotlivých obdélníků vybírá
server. Test nekopíruje data do A a nepoužívá doménového agenta.

22. 12. 2026: Uživatel potvrdil soubor v cíli a odpojení při puštění.
Běhy `6b2a57e89e05d0a8ecc1c033` a `6b2a5d699e05d0a8ecc1c310` zůstaly
ve frontě bez SSH (oba `canceled`). Živá reprodukce tedy chybí.
Syntetický test prošel před i po rozšíření diagnostiky: po zprávách
32 → 31 → 32 klient přečetl RAW a ZRLE snímek, požádal o další aktualizace
a odmítl nadlimitní zprávu. Příčina odpojení tím prokázána není.
Také běh `6b2a61dd9e05d0a8ecc1c56a` s dávkováním obrazu a logováním
zůstal ve frontě bez SSH. Stav `canceled` potvrzen samostatným dotazem.

Volitelný zvuk používá ScreenCaptureKit a přenáší stereo PCM 48 kHz. Agent vybírá běžící aplikace své relace s odpovídajícím UID, vynechá sebe a při změně seznamu upraví filtr. Offline testy ověřují pravidla výběru, frontu a přenos syntetických vzorků. Oprávnění, slyšitelnost a izolace mezi účty vyžadují živou zkoušku z fyzické konzole se souhlasem vlastníka; viz [kontext projektu](PROJECT_CONTEXT.md).
