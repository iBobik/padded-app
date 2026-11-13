# Intent — Padded M002: odložená bezpečná laboratoř

Status: approved correction C5/C6 — 2026-11-12; SC1–SC4 retained, SC5–SC6 and new scope explicitly approved
Lane: milestone
Review panel: off
Finding skeptics: off
Surfaces: Laboratory runner console, Product overview and connection editor, Product VNC session window

## Summary

M002 podle schválené ROADMAP.md připraví schválenou disposable macOS laboratoř pro izolované nativní experimenty, nikoli novou VM podobu produkčních domén. Její konzole musí doložit skutečnou identitu guestu a běhu, bezpečný přenos artefaktů, úplnou obnovu a oddělení od osobních dat hostitele. Příprava VM je nadále odložená; schválení tohoto zadání není souhlas s alokací, provisioningem, bootem, instalací ani systémovými zásahy. Dokud uživatel později nepotvrdí konkrétní přípravu a konfiguraci, lze dělat pouze povolený výzkum a neprivilegovanou práci bez těchto účinků; nelze však tím označit M002 za splněný.

Schválená korekce C5/C6 rozšiřuje pořadí dodávky: před VM část vložit skutečné produktové UI pro standardního uživatele a následně ohraničené skutečné připojení ke konkrétně schválenému existujícímu VNC serveru. Nezávislé UI nečeká na živý server; VNC experiment čeká na prověřený transport a samostatné schválení cíle, nikoli automaticky na VM. Původní SC1–SC4 a M003 důkaz správné účtové domény zůstávají povinné. Jde o výslovně schválenou programovou změnu proti dosavadnímu vyloučení produktového klienta z M002; nová implementace vyžaduje sladění rozhodnutí a schválení opraveného plánu, živý pokus navíc konkrétní cílový checkpoint. Starší roadmapa se nesmí vydávat za již aktualizovanou ani potichu přepisovat mimo její legální gate.

## Problem

M001 dodal syntetický nativní průchod a ohraničené modelové důkazy. Inspekce potvrzuje, že neexistuje laboratorní runner, ověřené enrollment rozhraní ani důkaz izolace/obnovy. Před skutečnými účty, credentials a privilegovanými integračními experimenty je nutné doložit bezpečné testovací prostředí bez náhrady hostitelskými pokusy.

Uživatel dosud nedostal hodnotitelné produktové UI; laboratorní konzole není jeho náhradou. Obyčejný klient již existujícího schváleného VNC serveru není vytváření účtů ani privilegovaný hostitelský náhradní test. Připravenost VM proto nesmí být plošnou závislostí této nové klientské větve, zatímco kontrola zdrojů/credentials/protistrany a původní laboratorní povinnosti zůstávají.

## Users

Uživatel a vývojář Padded ovládající osobní laboratoř z povoleného vývojového účtu padded. Laboratorní konzole není klient skutečných produkčních domén ani schválení jejich zásahů.

Pro SC5–SC6 také běžný neadministrátorský uživatel, který posoudí produktové UX a připojí se k výslovně povolenému existujícímu VNC cíli. Žádný nový účet nebo server se pro tento průchod nemusí zřizovat.

## Success criteria

1. Laboratory runner console ukáže skutečný podepsaný neadministrátorský launch/configuration/boot, identitu guestu a běhu, allowlist syntetických GUID, konkrétní schválenou konfiguraci a naměřené maximum disk/RAM i rezervu. Chybný guest/běh, zastaralý endpoint, prázdný či neznámý GUID nebo neověřený enrollment odmítne před nativním privilegovaným provedením; shodný zobrazovaný název není identita. Chybějící schválení přípravy, nepodporovaný prostředek nebo nedostatečná kapacita zůstanou viditelně blocked, nikoli úspěšný boot; odhad ani zaokrouhlení nesmějí změnit nedostatek na splnění. Důkazy uvádějí naměřené jednotky a konkrétní běh; nelze je nahradit M001 syntetickým výsledkem ani hostitelským privilegovaným testem.
2. Laboratory runner console zpřístupní schválený kanál pro kód a artefakty a doloží oddělení osobních dat a passthrough. Síťově odpojený režim je výchozí a výslovný; každé zapnutí omezené konektivity vyžaduje konkrétní souhlas a skutečné důkazy odmítnutí host/LAN/inbound v IPv4 i IPv6, nikoli označení NAT. Chybějící či neprovedená důkazní větev znamená unknown/blocked, ne pass. SSH, je-li zvoleno, odmítá nezávisle nezapsané nebo změněné klíče; opakované enrollment nesmí potichu přepsat důvěru. Kontrola deklarované konfigurace runneru/guestu/kanálu a zaznamenaných negativních pokusů musí vypsat nulové osobní mounty, předané secrets, sdílení schránky/složek/USB a neschválená síťová povolení v tomto prověřeném prostoru; nejde o tvrzení o celém macOS. Absolutní programové zákazy tím nejsou omezené.
3. Laboratory runner console obnoví úplný připnutý konzistentně vypnutý základ včetně všech zapisovatelných, pomocných, identitních a konfiguračních částí; samotný diskový overlay či memory save nestačí. Opakovaná obnova dosáhne téhož základu bez záměny identit. Dva souběžné klony mají nezávislé identity a zapisovatelný stav; přerušený běh umožní dohledat uchované redigované výsledky. Chybějící část základu, kolize identity, neúplná či přerušená obnova zůstane viditelným neúspěchem, nesmí potichu zničit předchozí důkazy ani využít cizí klon jako správný.
4. Před provisioningem a nativními suites jsou zaznamenané použitelné podmínky macOS/Xcode/runneru a skutečná kontinuita podpisu a souhlasů pro konkrétní konfiguraci. Nepotvrzená či zamítnutá podmínka/souhlas blokuje závislou operaci; laboratorní podpis ani registrace služby nenahrazují helper/TCC autorizaci a kopie TCC stavu je zakázaná. Kontrola deklarovaných runner/guest konfiguračních, přenosových a podpisových vstupů spolu s izolovanými negativními běhy musí uvést nulové neautorizované operace vůči hostitelským účtům a osobním secrets v tomto ověřovaném prostoru. To není obecný bezpečnostní důkaz OS. Změněný podpis, konfigurace či obnova vyžadují odpovídající obnovení důkazů; nelze převzít blanket consent z předchozího běhu. Všechny nativní výsledky M002 čekají na pozdější výslovné schválení přípravy VM; dokumentace či model se za ně nevydává.

5. Product overview and connection editor je skutečná nativní aplikace běžící bez admin práv, VM nebo hostitelského helperu, se zdokumentovaným sestavením/spuštěním ze stabilní lokální cesty. Uživatel projde přehled, vytvoření/úpravu explicitního VNC cíle, jeho výběr, připojování, chybu a návrat z relace. Prázdný či neplatný cíl ukáže konkrétní chybu a nevyvolá spojení; stejné zobrazované názvy nezamění cíle; opakované kliknutí nevytváří nechtěné duplicitní relace. Stejné produktové obrazovky se připojí k reálnému adaptéru SC6, nikoli druhý testovací renderer nebo launcher externí aplikace. Demo režim a nedostupné systémové funkce jsou zjevné; výsledek má být použitelný pro UX feedback, ne sada technických testovacích tlačítek. V deklarovaném produktovém build/source/linked graphu a záznamu UI průchodu se ověří nulové volání administrátorského helperu, změn účtů/služeb/ACL, VM konstrukcí a nevyžádaných spojení; nejde o tvrzení o celém OS.
6. Product VNC session window po splnění transportní brány a samostatném schválení konkrétního existujícího serveru skutečně zobrazuje přijímaný obraz, povolený běžný vstup v zaměřeném okně, fullscreen, odpojení a nové připojení bez automatického odhlášení/restartu cíle. Zobrazuje skutečný stav spojení, cíl a podporovaný profil/omezení, nikoli fingované připojení nebo tvrzení o neprokázané kvalitě. Neověřená/změněná protistrana, zamítnutá autentizace, neplatná/nepodporovaná zpráva, odpojení během připojování a ztráta spojení vedou k viditelnému fail-closed stavu; stará generace nesmí doručit vstup do jiné relace a nic nepřepíná automaticky na konzoli/hosta/jiný server. Credentials smí dostat jen předem ověřený schválený cíl přes prověřenou cestu; nulové úniky do argv/environment/clipboard/logů/diagnostiky/testovacích artefaktů se ověří v deklarovaném klientském zdrojovém/artefaktovém prostoru a kontrolovaných negativních pokusech se syntetickými sentinely. Automatické obrazové důkazy neukládají osobní obsah; živé testy mají samostatně schválený necitlivý obsah. Celý průchod běží jako standardní uživatel bez VM a bez změn serveru/hostitelských účtů/služeb/ACL. Režim je jasně označen jako existující VNC server, nikoli ověřená účtová doména Padded; M003 GUID/GUI/display/stream a M004 fyzická akceptace se tím nesplní.

Upřesnění navržené C5: věta SC4 o všech nativních výsledcích čekajících na VM se vztahuje na laboratorní SC1–SC4, nikoli na nově přidaný neprivilegovaný klientský průchod SC5–SC6. Jejich zdrojové/transportní a konkrétní cílové brány jsou samostatné. Žádné splnění SC5–SC6 nenahradí laboratorní kritéria a samo neumožní odeslat M002 jako hotový.

## Edge coverage

Interpretace potvrzené uživatelem společně se zadáním, ruling C4.

E11–E16 schválené spolu s korekcí C5/C6 dne 2026-11-12; E1–E10 zůstávají původním schváleným kontraktem.

| Edge | Criterion | Category | Disposition | Detail |
|------|-----------|----------|-------------|--------|
| E1 | SC1 | empty | criterion SC1 | Chybějící souhlas/enrollment či prázdný GUID blokuje závislé provedení. |
| E2 | SC1 | adjacency | criterion SC1 | Stejné jméno neznamená stejný guest/run/GUID. |
| E3 | SC1 | boundary | criterion SC1 | Nedostatečné prostředky a nepodporované konfigurace se nesmějí přeznačit jako připravené. |
| E4 | SC1 | precision | criterion SC1 | Měřené jednotky/rezerva jsou explicitní; zaokrouhlení nesmí zakrýt nedostatek. |
| E5 | SC2 | ordering | criterion SC2 | Souhlas a nezávislý enrollment před konektivitou; chybějící důkaz není pass. |
| E6 | SC2 | idempotency | criterion SC2 | Opakované enrollment tiše nepřepisuje důvěru; změněný klíč odmítnout. |
| E7 | SC3 | idempotency | criterion SC3 | Opakovaná úplná obnova zachová připnutý základ a nezamění identity. |
| E8 | SC3 | concurrency | criterion SC3 | Dva klony nezávislé; přerušení/kolize uchová staré důkazy a přizná neúspěch. |
| E9 | SC4 | ordering | criterion SC4 | Podmínky/podpis/souhlas před provisioningem; odmítnutí blokuje. |
| E10 | SC4 | concurrency | criterion SC4 | Změny konfigurace/podpisu/obnovy nezdědí blanket oprávnění; zopakovat dotčený důkaz. |
| E11 | SC5 | empty | criterion SC5 | Prázdný či neplatný cíl má konkrétní chybu bez spojení. |
| E12 | SC5 | adjacency | criterion SC5 | Stejný název nesloučí různé cíle, výběr používá jejich vlastní identitu. |
| E13 | SC5 | idempotency | criterion SC5 | Opakované Connect nevytvoří nechtěné duplicitní relace. |
| E14 | SC6 | ordering | criterion SC6 | Kontrola přesné transportní closure a schválení/ověření cíle před credentials a živými účinky. |
| E15 | SC6 | concurrency | criterion SC6 | Zrušení, výpadek a reconnect nepředají starý vstup jiné generaci a neodhlásí cíl. |
| E16 | SC6 | boundary | criterion SC6 | Nepodporované či neplatné zprávy/profily mají konkrétní odmítnutí nebo viditelné omezení, ne falešný úspěch. |

## Prohibitions

Kontrolovatelné uplatnění stávajících zákazů pro tento milník potvrzené uživatelem, ruling C4.

N5–N6 schválené spolu s korekcí C5/C6 dne 2026-11-12; N1–N4 zůstávají původním schváleným kontraktem.

| Prohibition | Criterion | Must not | Disposition | Detail |
|-------------|-----------|----------|-------------|--------|
| N1 | SC1 | Vydávat simulaci, odhad prostředků nebo hostitelský privilegovaný test za skutečný schválený guest | criterion SC1 | Konzole rozlišuje blocked a konkrétní nativní důkaz. |
| N2 | SC2 | Předat osobní data/secrets/passthrough nebo vydávat NAT za izolaci | criterion SC2 | Deklarovaný prověřený prostor a negativní důkazy obou IP rodin, nulové zakázané položky. |
| N3 | SC3 | Potichu zničit výsledky při obnově či zaměnit klony | criterion SC3 | Úplný základ, nezávislé identity, zachované důkazy a viditelné chyby. |
| N4 | SC4 | Obejít souhlasy nebo vydávat podpis/registraci za blanket oprávnění | criterion SC4 | Podmínky a konkrétní kontinuita před nativními kroky; VM příprava zůstává odložená. |
| N5 | SC5 | Nahradit produktové UI laboratorní konzolí či externím launcherem nebo předstírat funkční systémový backend | criterion SC5 | Stejné produktové obrazovky mají pravdivě oddělené demo/reálný adaptér a nedostupné systémové funkce. |
| N6 | SC6 | Uvolnit credentials neověřenému cíli, oslabit transport, potichu změnit relaci nebo vydávat VNC za důkaz správné domény | criterion SC6 | Zachovat credential zákazy a nezávislost M003/M004; automatické důkazy bez osobního obsahu. |

## Scope: in

- Přesný rozsah ROADMAP.md M002: po schválení přípravy app-based Apple Virtualization runner pod padded, syntetické guest účty, enrollment běhu/guestu/kanálu/GUID, oddělený přenos, disconnected-first režim, úplná obnova a laboratorní podpisy/Bundle IDs odlišné od osobního vydání.
- Výzkum a návrh konkrétních důkazů podmínek, zdrojů, izolace, přenosu a obnovy před závislými operacemi; výsledek bez nativního důkazu není dokončení SC1–SC4.
- Ruling fix-doc pro tři zastaralé odkazy: docs/candidate-audit.md, docs/foundation-contracts.md a docs/native-proof-gates.md mají odkazovat na existující archiv M001. Zachovat historické piny, hash identity a bezpečnostní brány; nejde o nový upstream audit.
- Schválené C5/C6: produktové UI SC5 a prověřený existující-server VNC adaptér SC6 před nezahájenými VM úkoly; lokální UI/parsers/negativní testy nezávisle na živém serveru. Žádná automatická volba transportní knihovny, osobních vstupů nebo hostitelské konfigurace.

## Scope: out (vetoes)

- Příprava/alokace/provisioning/boot či nákup VM za trvání odkladu „Zatím pracujme bez toho, zařídím později“. Toto zadání tento souhlas neobstarává ani nemění roadmapu na čistě dokumentační milník. Nežádat znovu o přípravu nyní.
- Hostitelské sudo/root daemon, zásahy do skutečných účtů/služeb/helperu bez konkrétního zvláštního schválení, osobní home/Keychain/SSH agent/cloud/klíče a schránka/složky/USB passthrough, neomezené sítě a obcházení TCC/Keychain/FileVault/Secure Token/Secure Input.
- M003 důkaz správné standardní účtové GUI relace a same-host alternativního přihlášení, credential-bearing transportní pokusy před příslušnými branami, fyzická akceptace, produkční helper, migrace/lifecycle/headless služby M005 a vydání/šablony M006/M007 nejsou výstupem M002. Navržená výjimka C5 přidává pouze produktové UI a samostatně ohraničeného klienta schváleného existujícího VNC cíle; nepřesouvá tyto systémové důkazy ani neuvolňuje jejich zákazy.
- Nerozbít existující M001 syntetický přehled, framebuffer, generace, reconnect, čistou vstupní logiku, parsery ani pravdivé červené/invalid proof výsledky. Žádná změna či mazání commitovaného archivu M001; původní INIT_PLAN.md/padded.sh/TODO.md zůstávají lokální, necommitované a nespouštěné.

## Constraints

- Kanonické autority CHARTER.md, program SYNTHESIS.md D01–D09 a schválená ROADMAP.md M002. Swift/macOS, Apple Virtualization podle D08; technické neznámé musí řešit milníkový výzkum/rozhodnutí, nikoli domněnka. Zvolený backend úloh M005 se zde neřeší.
- Jen osobní použití. Podmínky macOS/Xcode/runneru prověřit před provisioningem; podpis laboratorního runneru nezaručuje privilegia, TCC ani bezpečnost kanálu. Žádná automatická instalace nebo přijetí licenčních podmínek.
- M001 je integrovaný na origin/master; nová práce je v gsd-path/M002. Výsledky M001 jsou historické bounded důkazy, nikoli současný VM benchmark či nativní autorizace. SDK target/manifest není důkaz instalované verze nebo kapacity.
- Odklad přípravy VM je tvrdá brána. Nyní lze pokračovat jen povoleným výzkumem a neprivilegovaným vývojem/testy bez nativních účtových/službových/VM účinků; plán nesmí předstírat, že chybějící příprava existuje. Před VM-dependent prací se zastavit do pozdějšího souhlasu, ne nahrazovat hostitelem.
- Každý důkaz uvádí přesný prověřený prostor, revizi/konfiguraci a omezení; žádné všeobecné tvrzení o bezpečnosti OS či upstreamu. Žádný zbytečný celorepozitářový suite pro drobnou opravu dokumentace.
- Návrh C5 vyžaduje výslovné sladění původního M002 scope-out a D02 posloupnosti po schválení programové korekce; nesmí se potichu přepsat roadmapa ani vybrat neschválený engine. Před credentials nadále přesné revize/artefakty/dependencies, licenční uzavření, náprava známých auth/decoder/fallback/key-export vad a skutečné izolované negativní testy příslušné closure. Samotná M001 modelová evidence nestačí.
- Živý VNC server není zatím konkrétně určen ani povolen. Před prvním kontaktem zaznamenat cíl/port/identitu/provenanci důvěry, oprávnění k testu, povolené přihlašovací a vstupní účinky a necitlivý testovací obsah. Žádné skenování, instalace či změny serveru. Hesla se neposílají v chatu ani jako běžná konfigurace. Výpadek této brány neblokuje nezávislé UI.

## Current state

- **What exists**: SwiftUI/AppKit syntetická aplikace s MainActor DomainCore; samostatný striktní legacy parser a bounded původní ProtocolProof model, nikoli upstream RFB/crypto klient. Žádný laboratorní runner, enrollment ani headless runner nebyl v produktovém kódu nalezen. M001 již prošel svými bounded ověřeními; inspekce je neopakovala.
- **Must not break**: Stávající syntetické a parserové kontrakty, oddělení účtu/spojení/operace, odmítání stale generace a nepravdivého proof pass, nedestruktivní reconnect a explicitní limity důkazů podle Scope out.
- **Doc-vs-code rulings**: DOCS-AUDIT queue 1, 2 a 3: uživatel doslova „fix-doc (recommended)“; disposition fix-doc, planned: no. Jde jen o přesun odkazu na archivovaný výzkum, ne změnu chování či revizí. Plán musí tuto frontu explicitně převzít.
- **Ground truth**: `.project/research/evidence-codebase.md`, `.project/research/DOCS-AUDIT.md`.
- **Recovery baseline — 2026-11-10**: T001–T004 prokazatelně landed; původní full recenze první a druhé vlny jsou zachované pod plan/build-recovery-360f8096c0cdc49d16f8f2e1fa9cebfa6753ecef/review. Laboratorní Safe konzole není produktový UX klient. Žádný skutečný VNC adaptér či server nebyl tímto define spuštěn. Historický odstavec What exists popisuje původní inspekční baseline, nikoli popření pozdějších dodávek. Změna INTENT znamená nutnost nového kontraktového review dle runtime; nezneplatňuje samotná zaznamenaná provedení původních Verify ani neopravňuje je automaticky opakovat.

## Risks

- M5/32 GB ani dřívější volné místo či Xcode cesta neprokazují workload fit. Kapacitu, enrollment a izolaci nelze vyvodit z M001 testů.
- Podmínky virtualizace, úplnost baseline a podpis/souhlas kontinuita zůstávají neprokázané. Štítek NAT nebo marker guestu není bezpečnostní hranice.
- Nezávislé identity klonů, úplná obnova a zachování výsledků mohou vyžadovat změnu návrhu; selhání blokuje závislé experimenty, nikoli tiše oslabí kritérium.

## Open questions

- [NEEDS-USER — deferred, before VM-dependent work] Později uživatel potvrdí přípravu, umístění, kapacitu a konkrétní konfiguraci laboratoře. Nyní se na přípravu znovu neptat. Neuzavřené: nesmí se přejít k provisioningu či nativním suites.
- [RESEARCH] Skutečný app runner launch/configuration/boot, ověřený enrollment/kanál, host/LAN/inbound IPv4/IPv6 odmítnutí, úplná obnova a podpisová kontinuita; příslušné podmínky před provisioningem; minimum image a peak workload disk/RAM/rezerva, nikoli vymyšlená GB alokace.
- [RESEARCH] Ověřit skutečnou připravenost nástrojů a host/guest verze v dovoleném prostoru před závislou prací. Samotná cesta nebo deployment target není důkaz a nedává oprávnění k instalaci.
- [RESEARCH] Jakou neprivilegovanou práci lze bezpečně provést před pozdější přípravou při zachování úplných nativních kritérií M002? Žádný dílčí model/dokumentace nenahradí SC1–SC4.
- [RESEARCH] Který přesně prověřitelný klientský transport/auth/decoder pro konkrétní typ existujícího VNC serveru umožní neprivilegovaný macOS provoz, ověřenou protistranu, bezpečné credentials a lokální adversariální testy bez VM? Porovnat dostupné strategie a migraci od syntetické SessionClient hranice; žádný engine dosud přijat není.
- [RESEARCH] Jak dodat jeden skutečný produktový frontend s jasně odděleným demo/reálným adaptérem, normálním lokálním spuštěním bez admin práv a hodnotitelným přehledem/editorovým/relacovým UX; jak testovat reálné frames/input/fullscreen/reconnect a neukládat osobní obsah do důkazů?
- [NEEDS-USER — deferred before live VNC] Konkrétní již existující testovací server, účel/oprávnění, profil ověření protistrany a přihlašování, povolený vstup a necitlivý obsah zatím nejsou určené. Nyní pouze návrh a neefektové práce po příslušném schválení plánu; prvotní kontakt či zjišťování adres není schváleno. Nepožadovat heslo do chatu.

## Corrections

- C1 2026-11-08: „Zatím pracujme bez toho, zařídím později“ — převzato z CHARTER.md; příprava VM je odložená; žádné náhradní hostitelské privilegované experimenty.
- C2 2026-11-09: „Schválit roadmapu (recommended)“ — schválení M005 úloh bez desktopu a M006 regrese; nemění M002 ani odklad VM.
- C3 2026-11-09: „fix-doc (recommended)“ — společný ruling pro DOCS-AUDIT queue 1–3: opravit archivní odkazy, neměnit produkt/důkazy/brány a neopakovat testy kvůli inspekci.
- C4 2026-11-09: „Potvrdit zadání (recommended)“ — schválení zadání M002 včetně 10 hraničních pravidel a 4 zákazů se zachovaným odkladem přípravy VM; povoluje navázat výzkumem, nikoli provisioningem, hostitelskými zásahy či předstíraným dokončením.
- C5 2026-11-10: „/gsd-path Uprav zadání a plán: nejprve produktové UI bez admin práv a skutečné připojení ke schválenému existujícímu VNC serveru, teprve potom VM. Zachovej bezpečnostní brány transportu a credentials.“ Návrh k potvrzení: SC5–SC6/E11–E16/N5–N6 konkretizují požadavek; SC1–SC4 se neruší. Vyžaduje výslovnou programovou korekci rozšíření M002 a sladění původního scope-out/pořadí, nikoli pouhou poznámku Dependency notes. Žádné síťové, účtové či VM účinky tato žádost o úpravu plánu sama neprovádí ani neschvaluje.
- C6 2026-11-12: „Schválit nové zadání (recommended)“ — uživatel po review schválil nové SC5–SC6, E11–E16, N5–N6 a programovou korekci pořadí/rozšíření aktivní práce před VM. Schválení C5/C6 se netýká konkrétního serveru či živého spojení, nemění SC1–SC4 ani bezpečnost transportu/credentials a neznamená schválení neopraveného staršího plánu. Historické označení C5 jako návrhu a navržené texty se tím mění na schválené v uvedeném úzkém rozsahu. Přímé přepsání roadmapy mimo její legální fázi, výběr engine bez evidence a přeznačení generického VNC za důkaz domény nejsou povolené.
