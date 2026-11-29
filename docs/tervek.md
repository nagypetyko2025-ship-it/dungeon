# Tervek

## 1. Ereklyék — TARTALÉKBAN (2026-11-29)

A felhasználó szerint az ötlet jó, de a kivitelezés még nem elég jó; később kigondol valamit. Addig ne csináld meg.

Futásonként gyűjthető, különleges hatású tárgyak. Nem a táskába mennek és nem felszerelés: a futás végéig maradnak,
és a HUD-on egy sorban látszanak (ikon, egérrel rávive a leírás). Halálkor / győzelemkor elvesznek, a táborba nem jönnek
fel. Cél: minden futás kicsit másképp alakuljon, és legyen miért döntéseket hozni (melyik emeletre, melyik áldozat).

### Honnan jönnek
- **Főellenség:** minden legyőzött főellenség után 3 ereklye közül választhatsz egyet (a kártyaválasztóhoz hasonló ablak).
- **Szentély:** új, negyedik áldozat: „Ereklyét kérek” → egy véletlen ereklye, cserébe egy meglévő ereklyét veszítesz
  el (ha nincs, akkor a max életed 20%-át erre a futásra).
- **Kincses emelet:** a lépcső szobájának ládájában kis eséllyel (10%) egy ereklye.
- **Elit szörny:** nagyon kis eséllyel (1%).
- Nem jön boltból (különben pénzzel megvehető lenne a változatosság).

### Szabályok
- Legfeljebb 8 ereklye egyszerre; a 9.-nél választanod kell, melyiket dobod el.
- Ugyanaz az ereklye nem jön kétszer egy futásban.
- Ritkaság: közönséges / ritka / legendás (a meglévő ritkaság-színekkel); mélyebben több a ritkább.
- Közös játékban: mindenkinek saját ereklyéi; a főellenség után mindenki maga választ.
- Próbatételben nincs (ott a könnyítések / nehezítések adják a változatosságot).
- Ikonok: a meglévő CC0 „496 pixel art icons” csomagból (amit még nem használ semmi), vagy új CC0 csomag.

### Első ereklyék (24 db ötlet)
Harc:
1. **Vérszomjas penge** — minden 10. ölés 1 életet gyógyít.
2. **Kettős húr** (íjjal) — 15% eséllyel még egy nyíl repül.
3. **Vihar szíve** — kritikus találatnál villám csap a közelben álló második szörnybe.
4. **Tüskés páncél** — aki közelről eltalál, a sebzés 30%-át visszakapja.
5. **Hidegvér** — ha 3 mp-ig nem ért találat, a következő ütésed kétszeres.
6. **Utolsó szó** — ha 1 életre esnél, egyszer emeletenként 1 életen maradsz.
7. **Kombómester** — a kombó ideje 2,5 helyett 4 mp, és ×10-től +10% sebzés a kombó végéig.
8. **Fejvadász jel** — az elitek ellen +40% sebzés.
9. **Csapatbontó** — a csapatban harcoló szörnyek (Falka, Íjászfedezet, Vezérrel) ellen +25% sebzés; a vezér meghal → a
   kísérete 3 mp-re lelassul.

Zsákmány és arany:
10. **Aranyfog** — +25% arany mindenből.
11. **Kincskereső bot** — a térképen látszik, melyik szobában van láda.
12. **Szerencsepatkó** — a ládák sosem üresek.
13. **Elit vadászjog** — az elitek tárgydobás-esélye 30% → 50%.
14. **Alkusz gyűrűje** — a boltban 20% kedvezmény.

Emeletválasztás és szoba-kihívás:
15. **Felderítő látcsöve** — az emelettérképen nincs „???”.
16. **Térképész tolla** — eggyel több lejárat (legfeljebb 3) minden választásnál.
17. **Kihívó kesztyűje** — minden harci szobában van kihívás, és a kihívás ládája legalább ritka tárgyat ad.
18. **Zarándok olvasója** — minden emeleten van szentély.

Kockázat / jutalom:
19. **Átkozott korona** — +50% arany és XP, de −30% max élet.
20. **Üvegágyú** — +60% sebzés, de minden találat +50% sebzést okoz neked.
21. **Démoni alku** — szintlépéskor 4 kártya közül választhatsz, de minden kártya hátránya +50%.
22. **Halálos tánc** — +30% gyorsaság, de a bájital fele annyit gyógyít.

Különleges:
23. **Csontváz-kísérő** — minden szoba elején egy csontváz harcol melletted (nem Vendellel: ott +1 csontváz-hely).
24. **Főnixtoll** — egyszer a futásban halál helyett fél élettel feltámadsz (utána elég).

### Megvalósítás vázlata
- `items/relics.gd` (`Relics`): LIST (id, név, leírás, ritkaság, ikon, hatás-kulcsok), `roll(depth, count)`.
- `GameState.relics: Array[String]` (a `reset` törli, a RunSave menti).
- A hatások a meglévő helyeken kérdezik: `Relics.has("x")` / `Relics.value("gold_mult")` (Player.add_gold, Room._finish_fight,
  ComboCounter, Elite, FloorPlan, Chest…), mint a próbatétel `Challenge.mult`-ja.
- Ablak: `ui/relic_picker.gd` (a LevelUp kártyáihoz hasonló 3 kártya), HUD-sor: `ui/relic_bar.gd`.
- Tárgyak könyve mellett új fül vagy külön „Ereklyék” oldal: melyiket találtad már meg.

## 2. Új emeletfajták

**Elkészült (2026-11-29):** Sötét emelet, Átkozott emelet, Labirintus, Elátkozott temető (a felhasználó változata: csak
élőholtak, egyszer feltámadnak, kicsit szívósabbak, csontok és sírok rövid, név nélküli felirattal — 15 féle), Rajzás
(a temetőhöz hasonló, de bogarakkal; más szörny is jön, kevesebb; moha, növények, mohás padló). A többi ötlet lent
megmaradt, de nincs eldöntve.

Most: Átlagos, Kincses, Elit, Horda, Csendes, Szervezett. A térképen mindegyiknek saját ikonja van, és egérrel rávive
a leírása. Az alábbiakat ezekhez lehet hozzávenni (a meglévőkből egyik sem esik ki). Mindegyiknél: mitől más, mit ad,
mi a kockázat, és mettől jön.

1. **Sötét emelet** (5.-től) — a fáklyák kialudtak: kicsi a látótáv a játékos körül, a szörnyek csak közelről
   látszanak. Cserébe +50% láda, és a ládák legalább ritka tárgyat adnak.
2. **Átkozott emelet** (8.-tól) — belépéskor egy véletlen nehezítés az emelet végéig (pl. nincs életregeneráció,
   gyorsabb szörnyek, a bájital nem működik). A lépcső szobájában egy biztos epikus tárgy.
3. **Labirintus** (4.-től) — sok kis szoba, sok zsákutca, a minitérkép nem mutatja a lépcsőt. Kevés szörny szobánként,
   de sok szoba; a zsákutcák végén ládák.
4. **Bajnok emelete** (7.-től) — kevés rendes szörny, de egy szobában egy „bajnok”: erős, 3 elit tulajdonságú szörny
   saját felirattal. Legyőzve legendás tárgy és sok arany.
5. **Vándorvásár** (3.-tól, ritka) — nincs harc; több bolt egy emeleten (fegyver, páncél, bájital), olcsóbb árak.
   Ha sokáig maradsz, „bezár a vásár” (időkorlát).
6. **Kincsestár** (10.-től, ritka) — egyetlen nagy terem tele ládákkal, de amíg bent vagy, hullámokban jönnek a
   szörnyek; bármikor kiléphetsz a lépcsőn (minél tovább maradsz, annál több láda nyílik ki).
7. **Elátkozott temető** (6.-tól, csak Élőholt családdal) — az élőholtak egyszer feltámadnak, ha nem öld meg őket
   gyorsan újra. +50% XP.
8. **Árnyék-emelet** (15.-től) — a szörnyek egy része láthatatlan, amíg nincs közel; minden szobában szoba-kihívás.
9. **Pihenő** (bármikor, ritka, főellenség előtt gyakoribb) — 3 szoba: szentély, bolt és egy kút, ami teljesen
   meggyógyít. Nincs harc, nincs XP.
10. **Felfordult emelet** (20.-tól) — a szörnyek egy mélyebb emeletről jönnek (+5 emelet nehézség), de a ládák és az
    XP is a mélyebb emeletnek megfelelő.
11. **Csapdás emelet** (5.-től) — minden szobában sok tüskecsapda és nyílcsapda; kevesebb szörny, de +30% arany.
12. **Rajzás** (9.-től, csak Bogarak családdal) — sok gyenge, gyors bogár egyszerre; a kombó-jutalom kétszeres.

### Hogyan illeszkedik a térképhez
- A `FloorPlan.KINDS`-ba új bejegyzések (név, leírás, ikon, súly, min. emelet, esetleg szörnycsalád-feltétel).
- A ritka fajták (Vándorvásár, Kincsestár, Pihenő) kis súllyal, és egy választásnál legfeljebb egy.
- A különleges szabályok a meglévő bekötéseken át mennek: `FloorPlan.kind()` a Dungeon / Room / EnemyTypes / Player
  helyein (mint az „elite” és „organized” most).
- Az ikonok a CC0 „496 pixel art icons” csomagból.
