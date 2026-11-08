# Intent — Padded M001: bezpečný syntetický průchod

Status: approved — 2026-11-08
Lane: milestone
Review panel: off
Finding skeptics: off
Surfaces: Synthetic domain overview, Synthetic session viewport, Synthetic safety diagnostics

## Summary

První milník vytvoří nejtenčí nativní průchod aplikací od výběru ukázkové domény po její umělou plochu, odpojení a opětovné připojení. Vše bude viditelně syntetické, bez skutečných účtů a hesel. Současně vznikne typovaný import ukázkových metadat, bezpečnostní model a ohraničené izolované testy vadných protokolových vstupů. Výsledek ověří zapojení aplikace a přesně testovaný kód, nikoli skutečné připojení, oprávnění macOS či bezpečnost celého cizího jádra. Odvozeno ze schválené ROADMAP.md, M001 `synthetic-walkthrough-and-proof-contracts`, a rozhodnutí SYNTHESIS.md D01–D09; jejich rozsah se tím nemění.

## Problem

Samotné grafické obalení původního skriptu nedoloží správnou GUI relaci ani bezpečný přenos. Nejdříve potřebujeme viditelný průchod a kontrolovatelné odmítání nebezpečných stavů. VM uživatel připraví později, takže tento milník nesmí záviset na skutečných správních operacích ani jejich náhradním provedení na hostiteli.

## Users

Uživatel Padded a vývojář/reviewer, kteří procházejí demonstraci a čtou její výsledky. Jde o osobní vývojovou verzi, nikoli hotový klient skutečných domén.

## Success criteria

1. V Synthetic domain overview jsou ukázkové domény i výsledky zřetelně označené jako syntetické. Výběr podle GUID vede přes falešné ověření endpointu, autentizace a GUI do vlastní umělé relace; stav účtu, připojení a operace je oddělený. Prázdný seznam nabízí srozumitelný prázdný stav a neumožní připojit nevybranou doménu. Opakované Připojit pro stejnou aktivní ukázku nezaloží souběžné připojení; dvě identity se stejným zobrazovaným jménem zůstávají odlišené GUID.
2. Synthetic session viewport použije uložený umělý profil před prvním zobrazením a místní překryvy nezmění rozměry ani posun umělého framebufferu. Převody souřadnic mají ověřené rohy a záporný počátek monitoru; vstup mimo zobrazený obsah se nepřesměruje dovnitř. Neplatné nebo nulové rozměry vedou k vysvětlenému odmítnutí. Opětovné připojení zachová ukázkovou práci a použije novou generaci, opakuje všechny ověřovací brány a znovu využije relaci/okno bez záplavy oken. Zde pozorovaný fullscreen není důkaz fyzických displejů ani podpory produktu.
3. Synthetic safety diagnostics ukáže konkrétní blokující příčinu pro chybný endpoint, odmítnutou autentizaci, neznámé či opakované GUI důkazy, změnu GUID a zastaralou generaci. Zprávy přijaté opožděně nebo v nesprávném pořadí nepřepnou novou relaci na ověřenou a nepovolí zobrazení/vstup či výdej falešného credential tokenu přes neúspěšnou bránu. Čistá vstupní logika při ztrátě fokusu, zachycení nebo modelovaného oprávnění vyčistí místní stisky; vzdálené uvolnění smí poslat jen původní stále ověřené generaci. Nedoručené uvolnění uvede jako nedoručené, ne jako úspěch.
4. Typované fixture pokryjí šest pozorovaných stavů původních metadat, žurnály, potvrzení a dluh credential úklidu, XML i explicitně testovaný binární ekvivalent. Chybějící/duplicitní/nesprávně typovaná pole, neznámá verze a nejednoznačné identity/pending vazby mají výslovný neúspěšný či nepodporovaný výsledek, ne domyšlenou připravenost. Zamčeno/odmítnuto/chyba není totéž co chybějící credential. Původní fixture se nemění ani při opakovaném čtení; zobrazované jméno s českým textem nesmí změnit identitu podle GUID. Hypotetické historické fixture nejsou důkaz skutečné kompatibility se starými verzemi.
5. Statický audit uvádí přesné piny, původ kódu a známé nebezpečné cesty kandidátů, včetně neuzavřených povinností. Synthetic safety diagnostics zpřístupní skutečné výsledky izolovaného testovacího prostředí bez credentials pro vadné, zkrácené a nadměrné protokolové vstupy, nevyžádaná kódování, neplatné serverové/auth výsledky, downgrade a zakázaný fallback. Každý záznam označí přesně spuštěný kód/revizi, artefakty, případ a výsledek; opakované spuštění musí uchovat rozlišitelnost běhů. Test modelu nebo prověřeného výřezu se nevydává za test neprovedené upstream implementace. Nevyřešené vady a neprovedené cesty zůstávají blokery; žádný kandidát není přijat beze změn ani prohlášen za kompletně bezpečný. Pro každý rizikový nativní kontrakt existuje požadovaný důkaz a podmínka zastavení před návaznou prací.
6. Sestavení, demonstrace a izolované testy používají jen paměťové adaptéry, fixture, umělé snímky a neautentizující tokeny. V kontrolovaném prostoru nového kódu M001, jeho konfigurace, deklarovaných závislostí, testovacích adaptérů, walkthrough a zaznamenaných výstupů musí statická kontrola a negativní běhy doložit: žádné skutečné účty, čtení/zápisy Keychain, skutečná hesla včetně hesel syntetických systémových účtů, změny služeb, helper registraci, TCC/Accessibility/Input Monitoring výzvy, event tap, VM, spojení k živému endpointu, schránku ani záznam skutečných kláves. Výsledek kontroly vypíše prověřený prostor a nulové zakázané operace; to není obecné tvrzení o celém macOS ani bezpečnosti upstream kódu, který neběžel. Do testů vstoupí jen prověřený minimální kód/závislosti. Model se nerozšíří na plošnou implementaci pozdějšího životního cyklu.

## Edge coverage

Pravidla potvrzená uživatelem společně s tímto milníkem dne 2026-11-08, ruling C2.

| Edge | Criterion | Category | Disposition | Detail |
|------|-----------|----------|-------------|--------|
| E1 | SC1 | empty | criterion SC1 | Prázdný seznam a chybějící výběr mají viditelný bezpečný stav. |
| E2 | SC1 | adjacency | criterion SC1 | Stejné zobrazované jméno neznamená stejný GUID. |
| E3 | SC1 | idempotency | criterion SC1 | Opakované připojení nezaloží souběžnou operaci. |
| E4 | SC2 | boundary | criterion SC2 | Nulové/neplatné rozměry odmítnout; rohy mapovat a oblast mimo obsah neodesílat. |
| E5 | SC2 | precision | criterion SC2 | Ověřit převody souřadnic na rozích a záporném počátku bez vydávání škálování za fyzickou ostrost. |
| E6 | SC2 | idempotency | criterion SC2 | Reconnect zachová ukázkovou práci, znovu ověří brány a obnoví generaci bez záplavy oken. |
| E7 | SC3 | ordering | criterion SC3 | Opožděné a nesprávně seřazené důkazy neověří jinou/novou generaci. |
| E8 | SC3 | concurrency | criterion SC3 | Při souběhu odpojení a ztráty fokusu neposílat uvolnění do jiné relace; nedoručení přiznat. |
| E9 | SC4 | empty | criterion SC4 | Chybějící pole/credential má vlastní výsledek, ne záměnu za zamčeno či připraveno. |
| E10 | SC4 | encoding | criterion SC4 | XML a binární ekvivalent ověřit zvlášť; české zobrazované jméno nemění GUID vazbu. |
| E11 | SC4 | idempotency | criterion SC4 | Opakované parsování nemění původní fixture ani předchozí výsledek identity. |
| E12 | SC5 | boundary | criterion SC5 | Vadné, zkrácené a nadměrné vstupy odmítat v přesně označeném testovaném výřezu. |
| E13 | SC5 | idempotency | criterion SC5 | Opakované běhy mají rozlišitelné důkazy; nepřepsat neúspěch tvrzením o neprovedeném kódu. |
| E14 | SC6 | concurrency | criterion SC6 | Kontrola zakázaných operací zahrnuje i chybové a přerušené běhy deklarovaných adaptérů. |

## Prohibitions

Uplatnění programových zákazů a hranice jejich ověření potvrzené uživatelem dne 2026-11-08, ruling C2.

| Prohibition | Criterion | Must not | Disposition | Detail |
|-------------|-----------|----------|-------------|--------|
| N1 | SC1 | Vydávat umělou doménu za skutečnou a úspěšnou demonstraci za důkaz nativního přenosu | criterion SC1 | Viditelné syntetické označení, význam demonstrace podle SC2 a SC5. |
| N2 | SC3 | Při chybě identity potichu přejít na cizí či konzolovou plochu nebo směrovat vstup do jiné generace | criterion SC3 | Viditelné odmítnutí a negativní scénáře v modelu; nativní důkaz zůstává budoucí branou. |
| N3 | SC6 | Kvůli pohodlí demonstrace použít skutečné účty, hesla, souhlasy či osobní data nebo nahradit odloženou VM hostitelským testem | criterion SC6 | Ohraničený prostor statické i běhové kontroly je uveden v SC6; programové zákazy zůstávají neomezené. |
| N4 | SC2 | Vydávat umělý framebuffer a zde pozorovaný fullscreen za fyzickou ostrost či podporu displejů | criterion SC2 | Nativní a fyzické důkazy jsou vyhrazené pozdějším milníkům. |
| N5 | SC4 | Vydávat hypotetickou historickou fixture za ověřenou kompatibilitu staršího skriptu | criterion SC4 | Ověřený formát a neověřená historie musí být odlišitelné. |
| N6 | SC5 | Rozšířit úspěch testovaného modelu/výřezu na bezpečnost neprovedené upstream implementace | criterion SC5 | Důkaz uvádí přesný spuštěný kód a otevřené blokery. |

## Scope: in

- Rozsah přesně podle M001: nativní ukázkový přehled a AppKit okno, nezávislé stavové osy, nahraditelná hranice SessionClient a paměťové adaptéry.
- Syntetický průchod, čistá logika geometrie/vstupu a fail-closed připojení, typované pozorované fixture.
- Ohraničený statický audit a skutečně provedené izolované testy bez credentials, s přesným vymezením spuštěného kódu.
- Specifikace budoucích nativních důkazů a podmínek zastavení, nikoli výsledky, které dosud neexistují.

## Scope: out (vetoes)

- Skutečné credentials, přístup ke skutečným účtům a Keychain, změny služeb, helper registrace, systémové výzvy, skutečný event tap, VM a fyzická certifikace.
- Credential-bearing spuštění kandidátů i se syntetickými systémovými hesly; přijetí celé dependency closure či skutečný důkaz autentizace/GUI patří M003.
- Plošný přepis životního cyklu, živá migrace, produkční broker, veřejná distribuce a šablony.
- Necommitovat ani spouštět dodané INIT_PLAN.md a padded.sh; žádná skrytá úplná kopie v commitovaném artefaktu jako obcházení uživatelovy volby.
- Všechny programové zákazy CHARTER.md platí beze změny: žádné hostitelské sudo agenta, cizí credentials, tajné fallbacky, ztráta práce, purge ani obcházení souhlasů.

## Constraints

- Kanonické vstupy: CHARTER.md, SYNTHESIS.md, ROADMAP.md M001 a manifest RESEARCH.md se čtyřmi evidence soubory. Lane milestone a Review panel off jsou převzaté ze schváleného programu.
- Swift, SwiftUI správa a AppKit obrazová plocha podle D01/D04; engine je nahraditelný a žádná nebezpečná upstream závislost není přijatá. Výsledky uvádějí původ a rozsah přesně prověřeného výřezu.
- Osobní použití. VM je odložená; tento milník ji nevyžaduje. Cesta k Xcode není úspěšný build receipt; plán musí ověřit skutečnou připravenost bez instalací a zásahů vyžadujících nové oprávnění.
- Lokální INIT_PLAN.md a padded.sh jsou vyloučeny jen pomocí .git/info/exclude a nejsou ve schvalovacím commitu e1cd33a. V čerstvém worktree/klonu automaticky neexistují; nesmí se předstírat jejich inspekce. Statická evidence ve výzkumu je dostupná v Gitu. Vyžaduje-li izolovaná analýza originál, orchestrátor jej musí dodat jako ověřený lokální read-only vstup, ne potichu commitovat.
- Identita lokálních vstupů při schválení: INIT_PLAN.md SHA-256 `3eaad273326a68f837acb2b99a71a80dc6e426a01db6851cc73ad67fb6b7f825`; padded.sh SHA-256 `4b2d703d78985953738a50b7953325d30f61e97b9e1030f5f5c3b1486903f854`. Hash není záloha obsahu. Pomocný lokální záznam je .git/SOURCE-INPUTS.md, nikoli přenositelná součást projektu.
- Žádné zbytečné celorepozitářové testy pro drobnou změnu; task Verify musí dokazovat vlastní smlouvu a patřit k deklarovaným souborům. Časový odhad technického produktu až po skutečném prototypu.

## Risks

- Pěkná syntetická demonstrace může skrýt neproveditelnou vazbu na skutečnou GUI relaci; M003/M004 proto zůstávají povinné před plošným přepisem.
- Statický audit a ohraničený harness nepotvrzují bezpečnost celé upstream implementace, kryptografie, decoderu nebo provozního prostředí.
- Lokální podklady nejsou zálohované Gitem ani automaticky dostupné izolovaným agentům; jejich absence nesmí vést k vymyšlenému zdroji.

## Open questions

- None. Nativní technické neznámé a budoucí schválení vlastní pozdější milníky podle ROADMAP.md; nejsou podmínkou tohoto omezeného syntetického výsledku. Edge/prohibition rulings jsou potvrzené prostřednictvím C2.

## Corrections

- C1 2026-11-08: „Schvaluju“ — schválení roadmapy. „Ale snad není nutné commitovat @INIT_PLAN.md a @padded.sh“ — podklady zůstávají lokální a necommitované, bez změny obsahu a bez spuštění skriptu.
- C2 2026-11-08: „Potvrdit (recommended)“ — potvrzení zadání M001 včetně 14 edge pravidel a 6 zákazů, shrnutých před otázkou; povoluje přípravu plánu, nikoli zahájení implementace.
