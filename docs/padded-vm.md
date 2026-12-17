# Historické testy v lokální VM Lima

Lokální instance `padded` byla 17. 12. 2026 odstraněna. Pro živé ověření
používej [jednorázovou VM Codemagic](padded-codemagic.md) podle `AGENTS.md`.
Níže uvedený skript by lokální VM znovu vytvořil.

Na Apple Silicon s macOS 27.2.1 nebo novějším, Limou 2.3.1 a běžnými
nástroji pro sestavení Padded spusť z kořene projektu:

```sh
bash scripts/check-padded-vm.sh
```

První běh stáhne instalační obraz Apple (23,84 GiB) a vytvoří samostatnou
instanci `padded` v `~/.padded-lima`. [Konfigurace](../scripts/padded-vm.yaml)
používá macOS 27.2.1 (`26B131`), VZ, 4 vCPU, 4 GiB RAM a dynamický disk
ASIF s kapacitou 48 GiB. Kapacita disku nezahrnuje cache stažených souborů
na hostiteli. Změny YAML se na již vytvořenou instanci automaticky nepřenášejí.

Skript vyžaduje normální tlak na paměť a alespoň 180 GiB volného místa pro
instalaci, 100 GiB pro další běhy. Při nedostatku prostředků skončí s kódem
75. Spouští jen předem vypnutou VM. Po testu nebo chybě požádá o vypnutí
a ověří stav. Po násilném ukončení procesu lze stav ověřit a VM vypnout takto:

```sh
LIMA_HOME="$HOME/.padded-lima" limactl list padded
LIMA_HOME="$HOME/.padded-lima" limactl stop padded
```

## Rozsah kontroly

- Hostitel sestaví `Padded.app` s podpisem ad hoc. Do VM se přes SSH přenáší
  jen aplikace do dočasného adresáře. VM nemá připojené složky hostitele,
  předávání SSH agenta ani přístup přes `host.lima.internal` k loopbacku hostitele.
  Běžné síťové připojení Limy není úplná izolace od sítě.
- Účet `labadmin` existuje uvnitř VM. Test ověří `sudo` příkazem `id -u`.
  Náhodné heslo Limy se čte pouze uvnitř VM. V samostatné souborové klíčence
  se ověřuje zamčení a odemčení heslem a přečtení smyšlené položky.
- Ve VM se ověří podpis a spustí se vstupní bod agenta bez lístku relace.
  Základní test neotevírá spojení Screen Sharing.

## Grafický integrační test

```sh
bash scripts/check-padded-vm.sh --gui
```

Tento režim trvale připraví ve stejné VM dva standardní účty, automatické
přihlášení `paddeda` (A), službu Screen Sharing a členství `paddedb` (B)
ve skupině povolených uživatelů. Při dalším běhu kontroluje GUID i hesla.
Hesla vznikají v domácím adresáři `labadmin` ve VM. Na dobu testu dostane
A kopii testovacího hesla B s právy `0400`. Touch ID se nepoužívá.
Při prvním přihlášení může být potřeba dokončit průvodce macOS v okně Limy.
Ukončení průvodce signálem během prvního přihlášení vedlo k odhlášení A.

Hostitel sestaví také `SessionCheck`. V A se spustí běžná `Padded.app`;
samotné spojení otevírá samostatná sonda přes `Connection` ze zdrojů aplikace.
Nejde o automatizaci tlačítek. Sonda v B zobrazí náhodnou 32bitovou značku,
A její negativ. Test čeká na značku B ve snímku 1280 × 800 a na potvrzení
fokusu před odesláním `x`. Počet stisků a auditní ID hlásí B souborem
mimo obrazový přenos. Po odpojení se kontrolují obě relace a počet stisků
v A i B. Následuje opětovné připojení ke stejné relaci. Rozlišení je
požadavek na plochu B; konzole Limy má 1920 × 1200 bodů.

### Výsledek na 26B131

Po restartu se A přihlásil automaticky, na snímku konzole bylo vidět okno
Padded i značku sondy. `screensharingd` zaznamenal `good authentication`
pro spojení typu 33, konzoli UID 502 a klienta UID 503. Dvakrát, včetně
běhu `--gui` po vypnutí VM, sonda ohlásila `stage=5 flags=95 allowed=4294967295`.
Příznak `0x08` v `0x5f` zastaví `tm_select_virtual_session` ještě před
čtením `SessionInfo`. `allowed` je tedy výchozí `UINT32_MAX`, nikoli seznam
povolených akcí. Test skončil kódem 1 a VM se vypnula. Obraz B, vstup,
kontinuita po odpojení ani opětovné spojení zatím nejsou ověřené.

Při spuštění služby přes `launchctl` hlásil agent `screenCaptureFlag 0`
a `postEventFlag 0`. V okně **Lima: padded** už byl přepínač Screen Sharing
zapnutý a mezi povolenými byli Administrators a `paddedb`. V detailu ⓘ
v Nastavení systému → Obecné → Sdílení jsme službu vypnuli, potvrdili
správcem VM a znovu zapnuli. Oba příznaky se změnily na 1. Přesný význam
bitu `0x08` to nedokládá. Pro Padded nebylo třeba zapnout heslo VNC ani
žádosti o ovládání. Vypnutí sdílení přeruší případná existující spojení.

Následující pokus přihlásil B (audit 100102) vedle A (100002). Po odpojení
byl A stále `OnConsole`, ačkoli `/dev/console` patřila B. B byl v Setup
Assistant, klient nedostal úplný snímek a test neposlal klávesu. Při prvním
nastavení dokonči průvodce obou testovacích účtů v grafickém prostředí VM.

Po restartu běžel v B Finder bez Setup Assistantu. Ani tehdy při přihlášení
odhlášeného B nedorazil úplný snímek. Sonda v takovém případě po 15 sekundách
vypíše `INCOMPLETE`, odpojí se bez vstupu a jednou zkusí spojení s již
přihlášeným B. Kontroluje shodu obou původních auditních ID. Toto opakování
je součást testu, v aplikaci uživatel volí **Znovu připojit**.

Při běhu `--gui` z vypnuté VM po tomto opakování dvakrát dorazila značka B
v 1280 × 800. Po kliknutí a odeslání `x` se počítadlo v B změnilo z 0 na 1
a pak na 2, v A zůstalo 0. Relace A (100002) a B (100063) zůstaly stejné
i po odpojení. Samostatný pokus bez kliknutí a bez prodlevy mezi stiskem
a uvolněním klávesy nepotvrdil její příjem. Vliv těchto dvou změn nebyl
měřen odděleně. Test neposuzuje všechny systémové zkratky.

V běžné aplikaci ve VM jsme klávesnicí prošli čtyři kroky **Průvodce
nastavením**, otevřeli panel Sdílení, po návratu ověřili členství `paddedb`
a přeskočili volitelné Zpřístupnění. Dočasnému účtu `vmhelper` po potvrzení
změny služby macOS odebral členství v admin a smazal domovskou složku,
ale odmítl smazání záznamu přes SSH. Účet je zakázaný, ověřeno `pwpolicy`.

Pokud Lima 2.3.1 po ukončení VZ neukončí proces okna, skript ověřuje zprávu
o zastavení VZ i stav `Broken` s chybějícím ovladačem. Pouze při shodě obou
uklidí zbývající proces přes `limactl stop --force`.
