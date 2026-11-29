# Padded — kontext projektu

## Cíl

Uživatel vybere doménu (běžný účet macOS) a otevře její plochu ve vlastním fullscreen Space bez ručního kopírování hesla. Obraz i vstup mají patřit zvolenému účtu B a místní relace A má zůstat zachovaná. Podrobnosti o rozsahu produktu zachycuje [původní zadání](../.project/CHARTER.md).

## Proč padla klíčová rozhodnutí

- Domény zůstávají účty na sdíleném hostiteli. VM slouží jako testovací prostředí; přesun domén do VM by změnil produkt.
- Nativní rozhraní má vlastní plochu klienta. Oddělení rozhraní od transportu umožňuje ověřovat výběr cíle, zrušení připojení a návrat z relace v označeném demo režimu.
- C15 hodnotí obraz, příjem klávesy a kontinuitu relace A odděleně: správný obrázek sám neříká, kam doputoval vstup ani zda původní relace přežila odpojení.

## Co je skutečně ověřené

- [Záznam ověření nativního rozhraní a C15](../.project/review/wave-3.cycle1.md) dokládá průchod demo aplikací a 44 offline scénářů C15 s 388 kontrolovanými stavy okna. C15 funguje v simulaci; výsledky nejsou měřením na skutečných účtech.
- Podle [pozorování vlastníka](../.project/build/T016-owner-type-offer.md) na macOS `26B131` server nabídl mimo jiné typ 33. Pozorování skončilo u nabídky: žádný typ nebyl vybrán, přihlašovací údaje nebyly odeslány a režim Standard klienta Apple nebyl vyzkoušen.

## Co zůstává otevřené

[Přehled důkazů k transportu](standard-transport-evidence.json) nedokládá, že na `26B131` klient ověří protistranu včas, obdrží chráněné udělení oddělené relace B a sváže s ní obraz i vstup. Chybí také živý důkaz kontinuity A. Offline práce na aplikaci, simulaci a testech může pokračovat. Živé připojení nebo zásah do skutečných účtů vyžaduje výslovný souhlas.

Původní plány, rozhodnutí a úplné záznamy jsou v Git tagu `archive/gsd-path-final` (např. `git show archive/gsd-path-final:.project/STATE.md`). Slouží k dohledání historie.
