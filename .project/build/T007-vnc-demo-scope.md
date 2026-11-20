# Návrh korekce — jednorázové živé VNC demo bez ověření plochy

**Stav: uživatel schválil rozsah výjimky pro navazující korekci.** Podnět uživatele doslova:

> Chci demo bez tohoto ověření že jde o správný desktop. Pak to uvidím experimentálně. Apple nám neodpoví. Neboj se experimentovat.

Záměr je zobrazit skutečný obraz z vestavěného Sdílení obrazovky na stejném
Macu ve vlastním okně Padded a nechat uživatele rozpoznat výsledek pokusu.
Nejde o náhradní transport, externí Apple klient, syntetické demo ani splnění
produkčního SC6. T005 nemusí měnit pravidla pro produkční zobrazení.

## Jediná výjimka

V odděleném, zřetelně experimentálním sestavení povolit **omezený náhled v
paměti bez automatického důkazu identity plochy**, pouze když se schválený
server bezpečně ověřil, autentizace uspěla a server výslovně přijal požadavek
na oddělenou relaci jiného účtu. Potvrzení výběru není důkaz aktuální
plochy. Okno proto musí od začátku ukazovat „Experiment — plocha neověřena“.
Uživatel porovná obraz s předem připraveným necitlivým rozlišovacím vzorem;
to dokládá jeho pozorování v jednom pokusu, nikoli obecnou vlastnost
protokolu. Při nesouladu, ztrátě či změně spojení, nebo vypršení limitu
náhled okamžitě skrýt; žádné automatické znovupřipojení.

Pokus je pouze pro obraz. Vstup, schránka, přenos souborů, zvuk, záznam,
snímky obrazovky a výpisy rámců nebo přihlašovacích údajů nejsou povoleny.
Než se pokus schválí, musí být v předem odsouhlaseném prostředí necitlivý
nejen očekávaný testovací desktop, ale i každý desktop, který by mohl být
omylem vrácen. Není-li možné tuto podmínku zajistit, náhled se nespustí.
Zakázaný zůstává automatický přechod na konzoli i žádost o její ovládání.

## Co výjimka neřeší

- Ochrana přihlašovacích údajů, nezávislé ověření skutečného serveru před
  citlivou odpovědí, integrita přenosu, výslovný výběr oddělené relace a
  omezení přijímače zůstávají povinné. Samotný `localhost` ani úspěšné
  přihlášení k jejich prokázání nestačí.
- [Offline kontrola 26B131](T007-macos-26B131-offline-check.md) nezaložila
  bezpečný klientský profil pro konkrétní instalaci. [Porovnání veřejných
  klientů](T007-session-result-crosscheck.md) poskytuje vodítka k potvrzení
  výběru, ne schválený postup pro předání hesla. Korekce odstraňuje jednu
  překážku dema, nikoli celý blok.
- Produkční aplikace, stávající SC6 a plná pozdější akceptace musí stále
  odmítnout obraz i vstup bez ověření relace. T007/T012/T008 se tím
  automaticky neuzavírají. Případný demo plán musí mít oddělené důkazy a
  nepřidat do běžného Padded žádný přepínač k obejití ochrany.

## Následující schvalovací krok

Jde o výjimku z formulace [CHARTER C7](../CHARTER.md#navržená-korekce-c7--konkrétní-apple-same-host-klient-před-vm)
a [INTENT C8/SC6](../intent/INTENT.md), protože ty dnes zakazují zobrazení
neověřené plochy i v časném pokusu. Doporučená volba je schválit přípravu
této úzké korekce v Define a navazující samostatný demo plán. Build sám
nemění schválené artefakty. Ponechání současného rozsahu je alternativa;
v něm takový živý náhled není možný.

Ani přijetí korekce není souhlasem s připojením. Před prvním pokusem musí být
samostatně schváleny přesný existující testovací účet a cíl, ověřovací a
přihlašovací postup, obsah všech možných ploch, maximální doba pokusu a
ukončení. Heslo zadává uživatel přímo v aplikaci, nikdy v chatu.

## Rozhodnutí uživatele

`Schválit výjimku (Recommended)`. Schválený rozsah je popsán výše.
Není to přijetí implementace, oslabení produkčního SC6 ani povolení
živého kontaktu, přístupu k účtu nebo jiných účinků.
