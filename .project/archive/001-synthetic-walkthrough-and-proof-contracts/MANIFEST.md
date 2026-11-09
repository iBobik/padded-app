# Archive — 001-synthetic-walkthrough-and-proof-contracts

Milestone: synthetic-walkthrough-and-proof-contracts
Shipped: 2026-11-09
Final verdict: all criteria met; project verify passed
Waves: 3  Tasks: 4 done / 4 total  Review cycles used: 2/1
Carried forward: none

## Success criteria at ship

| Criterion | Verdict | Evidence |
|-----------|---------|----------|
| V Synthetic domain overview jsou ukázkové domény i výsledky zřetelně označené jako syntetické. Výběr podle GUID vede přes falešné ověření endpointu, autentizace a GUI do vlastní umělé relace; stav účtu, připojení a operace je oddělený. Prázdný seznam nabízí srozumitelný prázdný stav a neumožní připojit nevybranou doménu. Opakované Připojit pro stejnou aktivní ukázku nezaloží souběžné připojení; dvě identity se stejným zobrazovaným jménem zůstávají odlišené GUID. | met | W/native/walkthrough-index.json` steps 0000–0012 and 0095–0099, actual action records; visually inspected `W/native/0000-initial-no-selection.png`, `0002-empty.png`, `0004-malformedFixture.png`, `0012-first-detail-frame.png`; `Tests/NativeWalkthrough/NativeWalkthrough.swift:149–180,236–240`; `App/AppController.swift:69–87`. |
| Synthetic session viewport použije uložený umělý profil před prvním zobrazením a místní překryvy nezmění rozměry ani posun umělého framebufferu. Převody souřadnic mají ověřené rohy a záporný počátek monitoru; vstup mimo zobrazený obsah se nepřesměruje dovnitř. Neplatné nebo nulové rozměry vedou k vysvětlenému odmítnutí. Opětovné připojení zachová ukázkovou práci a použije novou generaci, opakuje všechny ověřovací brány a znovu využije relaci/okno bez záplavy oken. Zde pozorovaný fullscreen není důkaz fyzických displejů ani podpory produktu. | met | W/native/walkthrough-index.json` steps 0007–0039,0070–0074, firstFrames/frameBounds/frameTransform/window inventories; visually inspected `0012-first-detail-frame.png`, `0013-overlay-visible.png`, `0030-fullscreen-exit-completed.png` under `W/native/`; `F/tests.log` RuntimeTests geometry/profile/reconnect passes; `App/AppController.swift:89–99`; `Tests/NativeWalkthrough/NativeWalkthrough.swift:172–207`. |
| Synthetic safety diagnostics ukáže konkrétní blokující příčinu pro chybný endpoint, odmítnutou autentizaci, neznámé či opakované GUI důkazy, změnu GUID a zastaralou generaci. Zprávy přijaté opožděně nebo v nesprávném pořadí nepřepnou novou relaci na ověřenou a nepovolí zobrazení/vstup či výdej falešného credential tokenu přes neúspěšnou bránu. Čistá vstupní logika při ztrátě fokusu, zachycení nebo modelovaného oprávnění vyčistí místní stisky; vzdálené uvolnění smí poslat jen původní stále ověřené generaci. Nedoručené uvolnění uvede jako nedoručené, ne jako úspěch. | met | W/native/walkthrough-index.json` refusal steps 0042,0046,0051,0056,0061,0066,0069; loss steps 0079,0084,0089 and race 0094; visually inspected `W/native/0066-refusal-staleGeneration.png` and `0094-undelivered-release-race.png`; `F/tests.log` RuntimeTests evidence/order/input-origin methods; `Tests/NativeWalkthrough/NativeWalkthrough.swift:208–235`. |
| Typované fixture pokryjí šest pozorovaných stavů původních metadat, žurnály, potvrzení a dluh credential úklidu, XML i explicitně testovaný binární ekvivalent. Chybějící/duplicitní/nesprávně typovaná pole, neznámá verze a nejednoznačné identity/pending vazby mají výslovný neúspěšný či nepodporovaný výsledek, ne domyšlenou připravenost. Zamčeno/odmítnuto/chyba není totéž co chybějící credential. Původní fixture se nemění ani při opakovaném čtení; zobrazované jméno s českým textem nesmí změnit identitu podle GUID. Hypotetické historické fixture nejsou důkaz skutečné kompatibility se starými verzemi. | met | A/foundation-evidence-location.json`; `F/foundation-result.json`, `F/executed-test-inventory.json`, `F/tests.log`, `F/fixture-input-hashes.json`; `Tests/DomainCoreTests/FixtureMatrixTests.swift:45–93,111–239`; `Fixtures/Legacy/manifest.json`; `A/no-effects.json` foundationOutputs and source inventories. Accepted T001 log-only evidence is located by the manifest command above, not inferred from a missing ledger row. |
| Statický audit uvádí přesné piny, původ kódu a známé nebezpečné cesty kandidátů, včetně neuzavřených povinností. Synthetic safety diagnostics zpřístupní skutečné výsledky izolovaného testovacího prostředí bez credentials pro vadné, zkrácené a nadměrné protokolové vstupy, nevyžádaná kódování, neplatné serverové/auth výsledky, downgrade a zakázaný fallback. Každý záznam označí přesně spuštěný kód/revizi, artefakty, případ a výsledek; opakované spuštění musí uchovat rozlišitelnost běhů. Test modelu nebo prověřeného výřezu se nevydává za test neprovedené upstream implementace. Nevyřešené vady a neprovedené cesty zůstávají blokery; žádný kandidát není přijat beze změn ani prohlášen za kompletně bezpečný. Pro každý rizikový nativní kontrakt existuje požadovaný důkaz a podmínka zastavení před návaznou prací. | met | W/native/walkthrough-index.json` steps 0100–0215; `W/checked-receipts.json`; `A/receipt-paths.json`; `P/retention.json`; main/repeat/red receipts under R and `R/repeat-retention.json`, `R/validator-checks.json`; visually inspected `W/native/0102-receipt-0-page-0.png`, `0141-receipt-1-page-0.png`, `0186-receipt-2-page-7.png`, `0189-invalid-receipt-5.png`, `0203-native-gates-page-0.png`; `docs/candidate-audit.md:14–89`, `docs/native-proof-gates.md`, `docs/proof-provenance.json`; `App/AppController.swift:125–179`; `Tests/NativeWalkthrough/NativeWalkthrough.swift:241–269`. |
| Sestavení, demonstrace a izolované testy používají jen paměťové adaptéry, fixture, umělé snímky a neautentizující tokeny. V kontrolovaném prostoru nového kódu M001, jeho konfigurace, deklarovaných závislostí, testovacích adaptérů, walkthrough a zaznamenaných výstupů musí statická kontrola a negativní běhy doložit: žádné skutečné účty, čtení/zápisy Keychain, skutečná hesla včetně hesel syntetických systémových účtů, změny služeb, helper registraci, TCC/Accessibility/Input Monitoring výzvy, event tap, VM, spojení k živému endpointu, schránku ani záznam skutečných kláves. Výsledek kontroly vypíše prověřený prostor a nulové zakázané operace; to není obecné tvrzení o celém macOS ani bezpečnosti upstream kódu, který neběžel. Do testů vstoupí jen prověřený minimální kód/závislosti. Model se nerozšíří na plošnou implementaci pozdějšího životního cyklu. | met | A/source-scan.json`, `A/no-effects.json`, `A/compiled-products.json`, `A/artifact-inventory.json`, six compiled link/symbol logs; `W/preflight.json`, `W/review-checks.json`, `W/native/adapter-negative-runs.json`, `W/native/walkthrough-index.json`; `docs/m001-safety-scope.json`; `App/MemoryBoundary.swift:4–25`; `scripts/check-no-effects.py:13–25,33–98,101–200`; `Tests/NativeWalkthrough/verify.py:101–106,156–205`; `Tests/NativeWalkthrough/NativeWalkthrough.swift:27–82,149–152,271–286`. |

## Contents

- build/evidence.json
- build/evidence/retained-T003.json
- build/evidence/retained-T004.json
- build/verify-ledger.jsonl
- discuss/ANSWERS.md
- discuss/DIALOGUE.md
- intent/INTENT.md
- plan/PLAN.md
- research/RESEARCH.md
- research/SYNTHESIS.md
- research/evidence-capability-map.md
- research/evidence-domain.md
- research/evidence-pitfalls.md
- research/evidence-stack.md
- review/FINAL.md
- review/final-gap-1.md
- review/final-gap-2.md
- review/wave-1.cycle1.md
- review/wave-1.cycle1.repair-T004.json
- review/wave-1.cycle2.md
- review/wave-2.cycle1.md
- tasks/T001-native-foundation.md
- tasks/T002-bounded-protocol-proofs.md
- tasks/T003-rendered-synthetic-walkthrough.md
- tasks/T004-fix-wave-1-cycle-1.md

## Notes

- none
