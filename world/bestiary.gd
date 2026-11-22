class_name Bestiary
## A Szörnyek könyve (a táborban, a lépcsőhöz vezető ösvény mellett, egy állványon): minden
## szörny, amiből legalább egyet megöltél (Progress.kills), kategóriánként, névvel, rövid
## leírással és azzal, hányat öltél meg belőle. A főellenségek a saját nevükkel szerepelnek
## (Boss.BOSSES, a vérfarkas), a többiek az EnemyTypes nevével.

const BOSS_SCRIPT := preload("res://enemies/boss.gd")
const WEREWOLF_SCRIPT := preload("res://enemies/werewolf_boss.gd")

## A hét szörnykirály (a 3. emelettől minden 3. emeleten), és a Mélység Ura.
const KINGS := ["Ogrekirály", "Orkhadúr", "Gyíkkirály", "Démonúr", "Nekromanta-főpap", "Jégóriás", "Zombikirály"]
const LORD := "Vérfarkas, a Mélység Ura"
## A 21. emelet utáni új főellenségek (24., 27., 30., 33., 36. emelet).
const DEEP_BOSSES := ["Kalózkirály", "Lánggólem", "A Mélység Szeme", "Nyálkakirály", "Skorpiókirály", "Jégkirálynő"]
## A 40. emelet nagy főellensége.
const CHAOS_LORD := "Ürességfaló, a Káosz Ura"
const CHAOS_SCRIPT := preload("res://enemies/chaos_lord_boss.gd")
## A 60. emelet nagy főellensége.
const ENGINE := "Az Ősgépezet"
const ENGINE_SCRIPT := preload("res://enemies/ancient_engine_boss.gd")
## A 80. emelet nagy főellensége.
const GATE := "A Pokolkapu Őre"
const GATE_SCRIPT := preload("res://enemies/hell_gate_boss.gd")
## Az utolsó főellenség, a pokolban.
const LUCIFER := "Azazel, a Halálangyal és Démonkirály"
## Kategóriák sorrendben: [cím, szörnyek].
const CATEGORIES := [
	["Élőholtak", ["tiny_zombie", "zombie", "ice_zombie", "big_zombie", "skelet", "skeleton_legionary",
		"giant_skeleton", "necromancer", "lich", "blood_wraith", "mummy", "flame_skull", "ghost", "ancient_lich", "death_knight"]],
	["Zöldbőrűek", ["goblin", "farmer_goblin", "club_goblin", "archer_goblin", "spear_goblin", "kamikaze_goblin", "orc_warrior",
		"masked_orc", "orc_raider", "orc_shaman", "orc_mage", "ogre"]],
	["Démonok", ["imp", "wogol", "chort", "big_demon", "armored_demon", "red_demon", "purple_demon", "gargoyle"]],
	["Nyálkák", ["tiny_slug", "slug", "green_slime", "frost_slime", "muddy", "swampy"]],
	["Népek", ["archer", "huntress", "dark_mage", "fire_witch", "fallen_knight", "dwarf", "dwarf_berserker",
		"plague_doctor", "lizard", "lizard_scout", "barbarian", "fire_ninja", "renegade_monk", "crazy_clown"]],
	["Kalózok", ["pirate_grunt", "pirate_gunner", "pirate_captain"]],
	["Fenevadak", ["rat", "cave_bat", "grey_wolf", "minotaur", "yeti", "wendigo", "mammoth", "giant_crab", "frost_giant"]],
	["Sárkányok", ["fire_dragon", "frost_dragon", "gold_dragon", "shadow_dragon"]],
	["Bogarak", ["fly", "spider", "fire_ant", "blue_beetle", "soldier_ant", "hornet", "scorpion"]],
	["Káosz", ["chaos_spawn", "chaos_hound", "chaos_maw", "chaos_shard", "chaos_weaver"]],
	["Fagyott lények", ["frost_wraith", "ice_spider", "snow_golem", "frozen_knight"]],
	["A pokol démonjai", ["hell_hound", "hell_beast", "nightmare", "hell_demon"]],
	["Különös lények", ["mimic", "pumpkin_dude", "angel", "toadstool", "wisp"]],
	["Főellenségek", KINGS + [LORD] + DEEP_BOSSES + [CHAOS_LORD, ENGINE, GATE, LUCIFER]],
]
## A képességek neve a könyvben (EnemyAbilities, és a típus "dash" / "ranged" jelzője).
const ABILITY_NAMES := {
	"zigzag": "cikázás", "teleport": "teleport", "summon": "idézés", "heal": "gyógyítás",
	"war_cry": "harci kiáltás", "berserk": "dühöngés", "death_burst": "halálrobbanás",
	"regenerate": "regeneráció", "poison": "méreg", "frost": "fagy", "plunder": "fosztogatás",
	"shield": "pajzs", "explode": "kamikaze robbanás", "dash": "roham", "ranged": "távolsági", "phase": "falon át",
}

## szörny -> [név, rövid leírás]
const ENTRIES := {
	"mummy": ["Múmia", "Régi királyi sírok lakója, sárgult pólyákba tekerve. Lassan csoszog feléd kinyújtott karral, az érintése mérgez, és ha megsebzed, dühödten rád veti magát."],
	"wisp": ["Lidércfény", "Zöldeskék, lobogó fénygömb, ami a sötét folyosókon táncol. Cikázik, a semmiből terem melletted, és ha eltalálod, hideg lánggal pukkan szét."],
	"gargoyle": ["Vízköpő", "Szárnyas kőszobor a régi templomok ereszéről, amit a Mélység életre keltett. Nekiront, kőpajzsot von maga köré, és alig lehet hátralökni."],
	"tiny_zombie": ["Kis zombi", "Lassú, de sosem fárad el. Csapatostul jön, és a nyakadba liheg."],
	"zombie": ["Zombi", "Rothadó test, ami újra összeforr: ha nem végzel vele gyorsan, visszagyógyul."],
	"ice_zombie": ["Jégzombi", "A mélység hidegében fagyott meg. Halálakor jégszilánkokká robban."],
	"big_zombie": ["Óriászombi", "Egy hústorony, amit alig lehet hátralökni. Lassan, de folyton gyógyul."],
	"skelet": ["Csontváz", "Régi kalandorok maradványa. Gyenge, de mindig van belőle még egy."],
	"club_goblin": ["Bunkós goblin", "Egy nagy bottal rohan feléd, és ha megsebzed, csak még dühösebb lesz."],
	"archer_goblin": ["Íjász goblin", "Cikázva lő, és a nyilai valahogy mindig az erszényedet találják el."],
	"orc_mage": ["Orkmágus", "Varázslövedékeket szór, pajzsot von maga köré, és gyógyítja a társait."],
	"red_demon": ["Vörös démon", "Lángoló bőrű démon: a semmiből terem melletted, és halálakor szétrobban."],
	"gold_dragon": ["Aranysárkány", "Kincseken alszik; ha eltalál, a te aranyadat is a halmára gyűjti."],
	"frost_wraith": ["Jégszellem", "Cián fényű, lebegő lepel a Fagykő termeiből. Eltűnik, és a hátad mögött bukkan fel, az érintése pedig jéghideg: lelassít."],
	"ice_spider": ["Jégpók", "Áttetsző, jégkék pók, ami a fagyott falakon fészkel. Villámgyorsan cikázik, és a csípése megdermeszti a tagjaidat."],
	"snow_golem": ["Hógólem", "Összefagyott kő- és jégtömb, amit valami ősi hideg tart egyben. Lassú, de alig lehet megsebezni, és ha megsérül, dühbe gurul."],
	"frozen_knight": ["Fagyott lovag", "A régi királyi őrség egyik lovagja, aki a Mélységben fagyott meg, és jégként kelt fel újra. Jégpajzsot von maga köré, a csapása dermeszt."],
	"hell_hound": ["Pokolkutya", "Izzó csontú fekete eb a Vérkő mélyéről. Falkában vadászik, cikázva ront rád, és minden sebtől csak vadabb lesz."],
	"hell_beast": ["Pokolfajzat", "Szarvas, parázsló bőrű démon. Messziről tűzgolyó-legyezőt szór, a sebei maguktól beforrnak, és halálakor lángokban robban szét."],
	"nightmare": ["Lidércló", "Lángsörényű fekete paripa, aminek a patája alatt megolvad a kő. Nekivágtat a csapatodnak, alig lehet megállítani, és a nyerítése felszítja a többi démont."],
	"hell_demon": ["Pokolúr", "Denevérszárnyú, csuklyás démonúr, a Démonkirály hadának egyik vezére. A semmiből terem melletted, pokolkutyákat hív, pajzsot von maga köré, és gyógyítja a démonokat."],
	"chaos_spawn": ["Káoszivadék", "Fekete-lila, folyton alakot váltó csápgomolyag egyetlen vörös szemmel. A Mélység legaljáról tör fel, ahol a világ szabályai már nem érvényesek: eltűnik, cikázik, és ha elpusztul, szétrobban."],
	"chaos_hound": ["Káoszkopó", "Fekete-lila árnyékfenevad, a szeme ibolyán izzik. A 25. emelet alól tör fel: nekiront, a semmin át melletted terem, és minél jobban megsebzed, annál vadabb."],
	"chaos_maw": ["Káosztorok", "Lebegő, féloldalas fekete tömeg, oldalán egy ferde, fogakkal szegett hasíték nyílik és csukódik. A 25. emelet alól tör fel: messziről a semmit köpi rád, megdermeszt, és ha közel érsz, egyszerre melletted terem."],
	"chaos_shard": ["Hasadékszilánk", "Obszidiánszilánkok egy izzó repedés körül, a repedésben egyetlen vörös szem pislog. Lassú, de alig lehet megsebezni: pajzsot von maga köré, a sebei összeforrnak, és ha szétzúzod, szilánkokká robban."],
	"chaos_weaver": ["Káoszszövő", "Szemekkel teleszórt, csavart fonaloszlop, fölötte törött glória forog. Káoszivadékot szakít fel a semmiből, gyógyítja a társait, és a semmin át melletted terem. Vele kezdd!"],
	"grey_wolf": ["Szürke farkas", "Sovány, szürke bundájú farkas, amelyik a felszínről tévedt le, és már nem talál vissza. Gyors, cikázva közelít, aztán hirtelen nekiront, mint a vadászó falka."],
	"ancient_lich": ["Ősi lich", "Egykor király volt, a koronáját a halál sem vette le. Ötösével szórja a jeges varázslövedékeket, a csontjaiból légiósokat támaszt, és mire odaérsz, már máshol áll."],
	"death_knight": ["Halállovag", "Fekete páncél, üres szemgödör, zöldes derengés. Egyszer felesküdött valamire, és a halál sem oldotta fel: rohamra indul, pajzsot von maga köré, és sebesülten csak dühösebb."],
	"frost_giant": ["Fagyóriás", "A Fagykő mélyén ébredt óriás, a bőre maga a jég. Lassan jár, de az ütése csontig fagyaszt, és ha felordít, a körülötte lévők is nekilódulnak."],
	"ghost": ["Kísértet", "Csuklyás, lebegő árny, a kámzsája alatt kéken izzó koponya. Nem ismer falat: átsuhan a köveken, egyenesen feléd, és az érintése jéghideg."],
	"flame_skull": ["Lángkoponya", "Egy elégett varázsló koponyája, ami azóta is lángol. Cikázva száguld feléd, nekiront, és ha szétvered, tüzes szilánkokra robban szét."],
	"cave_bat": ["Barlangi denevér", "Barna szárnyú denevér a kazamata mennyezetéről. Gyenge, de gyors, és ide-oda cikázva csap le: nehéz eltalálni."],
	"toadstool": ["Mérges gombaszörny", "Vöröskalapú, lábra kelt gomba a nyirkos termekből. Lassú és szívós, a csípése mérgez, és ha elpusztul, mérges spórafelhővé robban szét."],
	"blood_wraith": ["Vérszellem", "Vörös leplű szellem a Mélység középső szintjeiről. Hirtelen eltűnik és máshol bukkan fel, az érintése pedig jéghideg: lelassít."],
	"rat": ["Patkány", "Szürke kazamatapatkány hosszú, csupasz farokkal. Kicsi és gyenge, de villámgyors, szinte lehetetlen eltalálni, és a harapása mérgez."],
	"spider": ["Kazamatapók", "Fekete, vörös szemű pók a sötét sarkokból. Gyorsan cikázik, és a csípése mérgez: ne hagyd, hogy sokáig rajtad lógjon."],
	"farmer_goblin": ["Gyűjtögető goblin", "Kosárral a hátán járja a kazamatát, és mindent összeszed, ami csillog. A te aranyadat is, ha közel engeded."],
	"orc_raider": ["Ork martalóc", "Nagydarab, zöld bőrű fosztogató. Ha megsebzik, csak még dühösebb lesz."],
	"barbarian": ["Barbár harcos", "Szarvas sisakos, rettenthetetlen harcos a hegyekből. Harci kiáltással bátorítja a többieket, és nekiront annak, aki útjába áll."],
	"fire_ninja": ["Lángnindzsa", "Narancs ruhás orgyilkos. Eltűnik, és a hátad mögött bukkan fel; szinte lehetetlen eltalálni."],
	"renegade_monk": ["Hitehagyott szerzetes", "Egykor a kápolnákban szolgált, most a Mélységnek. Gyógyítja és pajzzsal védi a társait, és a puszta kezével is veszélyes."],
	"fly": ["Légy", "Zümmögő, dögevő légy a kazamata mélyéről. Gyenge, de gyors, és kiszámíthatatlanul cikázik."],
	"fire_ant": ["Tűzhangya", "Vörös, rozsdaszínű hangya, akkora, mint egy macska. Egyedül nem sokat ér, de sosem jár egyedül, és fürgébb, mint gondolnád."],
	"blue_beetle": ["Dongóbogár", "Kék páncélú, zúgó szárnyú bogár. A páncélja lepattintja a gyenge ütéseket, és ha rád szegezi a szemét, egyenesen nekedrepül."],
	"soldier_ant": ["Katonahangya", "Fekete, acélos páncélú hangya a boly őrségéből. Pajzsot von maga köré, és ha megsebzik, csak még vadabbul harap."],
	"hornet": ["Óriás lódarázs", "Vörös szemű, sárga páncélú darázs, akkora, mint egy kutya. Cikázva zúg feléd, aztán hirtelen lecsap, és a fullánkja mérgez."],
	"scorpion": ["Barlangi skorpió", "Kékesszürke páncélú skorpió a mély járatokból. Lassan lépked, de alig lehet megsebezni, és ha elég közel ér, nekiront: a fullánkja mérgez."],
	"giant_skeleton": ["Óriás csontváz", "Egy ősi óriás csontjai, amiket valami újra összerakott. Lassú, de alig lehet kidönteni; csontvázakat hív maga mellé, és ha elesik, a csontjai szétrepülnek."],
	"skeleton_legionary": ["Csontlégiós", "Egy elesett hadsereg katonája; halála után is sorban menetel."],
	"necromancer": ["Nekromanta", "Halottakat idéz maga mellé. Őt öld meg először, különben sosem fogy el a sereg."],
	"lich": ["Lich", "Halhatatlanságot keresett, és megtalálta. Hideg varázslövedékeket szór legyezőben."],
	"goblin": ["Goblin", "Fürge kis tolvaj, cikázva rohan feléd. Sosem jár egyedül."],
	"orc_warrior": ["Orkharcos", "Ha megsebzed, csak dühösebb lesz: sérülten gyorsabban és erősebben üt."],
	"masked_orc": ["Álarcos ork", "Az orkok elit harcosa. A maszk mögött nincs félelem, csak düh."],
	"orc_shaman": ["Orksámán", "Csatakiáltásával feltüzeli a körülötte állókat."],
	"ogre": ["Ogre", "Hatalmas és buta, de egy ütése egy fát is kidönt. Üvöltése erőt ad társainak."],
	"imp": ["Kisördög", "Pimasz ördögfióka, aki a semmiből tűnik fel melletted."],
	"wogol": ["Wogol", "Patás kis démon, aki kiszámíthatatlanul cikázik a teremben."],
	"chort": ["Csort", "Teleportál és cikázik: mire odacsapnál, már máshol van."],
	"big_demon": ["Nagy démon", "Lángoló izomhegy. Halálakor szétrobban, ne állj túl közel."],
	"armored_demon": ["Páncélos démon", "Fekete vértbe zárt démon, ami tűzgömböket lő."],
	"purple_demon": ["Bíbor démon", "A mélység mélyéről jött; a levegő is szikrázik körülötte."],
	"tiny_slug": ["Kis csiga", "Ártalmatlannak tűnik, de nyálkás nyomot hagy maga után."],
	"slug": ["Csiga", "Nagy, nyálkás csiga. Ha szétvágod, kisebb csigákra esik szét."],
	"muddy": ["Sárlény", "Élő sárkupac. A sebei gyorsan begyógyulnak."],
	"swampy": ["Mocsárlény", "A mocsár mélyéről mászott elő; szívós és makacs, folyton gyógyul."],
	"archer": ["Erdei íjász", "Távolról lő, és igyekszik távol is maradni tőled."],
	"huntress": ["Vadásznő", "Egyszerre több nyilat lő legyezőben. Mozgásban maradj!"],
	"dark_mage": ["Sötét mágus", "Varázslövedékeket szór, amik átsuhannak a termen."],
	"fire_witch": ["Tűzboszorkány", "Egyszerre öt tűzgolyót lő legyezőben."],
	"fallen_knight": ["Elesett lovag", "Egykor a király szolgálatában állt. Most villámgyorsan rohan rád."],
	"dwarf": ["Törpe harcos", "Alacsony, de szikla szilárd. Sérülten feldühödik."],
	"crazy_clown": ["Őrült bohóc", "Vihogva ugrál feléd, és mielőtt felocsúdnál, már újra nekirontott. "
		+ "Gyengén üt, de nagyon sűrűn; a 14. emelettől."],
	"dwarf_berserker": ["Törpe berzerker", "Csatabárdos őrült; minél több sebet kap, annál vadabb."],
	"plague_doctor": ["Pestisdoktor", "Csőrös maszkja mögül halálos ködöt fúj, amikor elesik."],
	"lizard": ["Gyíkharcos", "Rövid felvillanás után villámgyorsan nekiront a prédájának."],
	"lizard_scout": ["Gyíkfelderítő", "A gyíknép kémje: gyors és kiszámíthatatlan."],
	"minotaur": ["Minotaurusz", "Bikafejű óriás, aki a kazamata útvesztőit őrzi."],
	"yeti": ["Jeti", "A fagyos mélység bundás óriása. Ritkán látni, és ritkán élik túl."],
	"wendigo": ["Vendigó", "Csontsovány, éhes szellemlény. Az éhsége sosem csillapodik."],
	"mammoth": ["Mamut", "Ősi agyaras óriás, ami eltaposhat, ha elé állsz."],
	"giant_crab": ["Óriásrák", "Páncélja alig enged, az ollói egy kardot is kettétörnek."],
	"fire_dragon": ["Tűzsárkány", "A mélység ura alatti szintek réme. Tűzzáport lövell."],
	"frost_dragon": ["Jégsárkány", "Jeges lehelete lelassít. Ha eltalál, alig tudsz elmenekülni előle."],
	"shadow_dragon": ["Éjsárkány", "A legmélyebb termek ura: mérgező lángot köp, és pajzsot von maga köré."],
	"green_slime": ["Zöld nyálka", "Ugráló, savas kocsonya. Ha hozzád ér, megmérgez."],
	"frost_slime": ["Jégnyálka", "Hideg, kékes nyálka. Az érintése lelassít, és a sebei lassan begyógyulnak."],
	"spear_goblin": ["Lándzsás goblin", "Mérgezett hegyű lándzsával ront rád. Ne hagyd, hogy nekifusson."],
	"kamikaze_goblin": ["Kamikaze goblin", "Hordónyi puskaporral rohan feléd. Ha közel ér, felrobban."],
	"pirate_grunt": ["Kalózmatróz", "Egy elsüllyedt hajó legénységéből. Minden ütésével aranyat lop."],
	"pirate_gunner": ["Kalóz puskás", "Távolról lő, és a golyója az erszényedet is megcsapolja."],
	"pirate_captain": ["Kalózkapitány", "A legénység feje: pajzsot von maga köré, és rohamra hívja az embereit."],
	"mimic": ["Mimik", "Ládának álcázza magát. Ha közel mész, kitátja a fogas száját."],
	"pumpkin_dude": ["Töklámpás", "Vigyorgó tökfej, ami halálakor szétrobban."],
	"angel": ["Bukott angyal", "A többi szörnyet gyógyítja. Vele kezdd!"],
	"Ogrekirály": ["Ogrekirály", "Az első emeletek ura: egy hatalmas ogre, aki trónját senkinek sem adja át."],
	"Orkhadúr": ["Orkhadúr", "A zöldbőrű hordák vezére; csatakiáltására az egész terem megremeg."],
	"Gyíkkirály": ["Gyíkkirály", "A gyíknép uralkodója. Fürgébb, mint amilyennek látszik."],
	"Démonúr": ["Démonúr", "A pokoli seregek parancsnoka, lángoló haraggal."],
	"Nekromanta-főpap": ["Nekromanta-főpap", "A halottidézők főpapja: holtak hada kíséri."],
	"Jégóriás": ["Jégóriás", "Hideg és könyörtelen óriás a fagyott mélységből."],
	"Zombikirály": ["Zombikirály", "A rothadás koronás ura; a halál nem tudja megállítani."],
	"Vérfarkas, a Mélység Ura": ["Vérfarkas, a Mélység Ura", "A 20. emelet ura, aki Gáspár embereit legyilkolta. " \
		+ "Ha elesik, fel is kel."],
	"Kalózkirály": ["Kalózkirály", "Egy földalatti tengeren elsüllyedt flotta ura. Ágyútüzet zúdít rád, " \
		+ "és minden ütésével kifosztja az erszényed."],
	"Lánggólem": ["Lánggólem", "Élő láva és izzó kő. Ahová lép, kitör alóla a föld."],
	"A Mélység Szeme": ["A Mélység Szeme", "Lebegő, pislogás nélküli szem. Jeges tekintete lelassít, " \
		+ "és egy pillanat alatt melletted terem."],
	"Nyálkakirály": ["Nyálkakirály", "Hatalmas, remegő kocsonya. Mérgező tócsákat hagy maga után, " \
		+ "és kisebb nyálkákat szül."],
	"Skorpiókirály": ["Skorpiókirály", "A 36. emelet ura: bíbor páncélú, arany fullánkú óriásskorpió. " \
		+ "Méregfröccsöt köp, mérges tócsákat hagy, nekiront, és a fiait hívja segítségül."],
	"Jégkirálynő": ["Jégkirálynő", "A Fagykő úrnője az 51. emeleten. Jégleheletet fúj, fagyos tócsákat hagy, " \
		+ "eltűnik és máshol bukkan fel, és jégszellemeket hív. Az érintése megdermeszt."],
	"Ürességfaló, a Káosz Ura": ["Ürességfaló, a Káosz Ura", "A 40. emelet ura: fogas torkú csápgomolyag a " \
		+ "valóság szélén túlról. Hasadékokat nyit a földön, lövedékörvényt szór, és ha félholtra vered, " \
		+ "széthasad körülötte a világ."],
	"Azazel, a Halálangyal és Démonkirály": ["Azazel, a Halálangyal és Démonkirály", "A pokol ura, a 100. emelet kapuja mögött, a tüzes út végén, "
		+ "a trónja előtt vár. Szarvas koponyáján izzó arany korona, szárnyai a boltozatot súrolják. Meteorokat hív "
		+ "le, lelkek spirálját szórja, láncokat csap végig a termen, tűzoszlopokat küld ki magából, és a mélység "
		+ "örvényébe ránt. A felénél feldühödik. Harmincmillió életereje van."],
	"A Pokolkapu Őre": ["A Pokolkapu Őre", "A 80. emelet ura: háromfejű, láncra vert pokolkutya, ő őrzi a lejáratot "
		+ "a Vérkő démonjaihoz. A középső feje lángcsóvát fúj, az alsó mérget köp, a felső sötét gömböket küld utánad; "
		+ "a láncát végigcsapja a termen, a padlót lávarepedésekkel hasítja fel, és ha felvonyít, jön a falka. "
		+ "Huszonötmillió életereje van."],
	"Az Ősgépezet": ["Az Ősgépezet", "A 60. emelet ura: ősrégi, sárgaréz lépegető gép, ki tudja, ki építette " 		+ "a jég alá. Forró gőzt fúj, fogaskerék-fűrészeket hajít, rengéssort döngöl a földbe, villámot hív le, " 		+ "és mágnesével magához ránt. Nem dühödik fel — csak megy, mint egy óramű, tízmillió életerővel."],
}


## A szörny neve a könyvből (ha nincs bejegyzése, az azonosítója).
static func display_name(monster: String) -> String:
	return String(ENTRIES[monster][0]) if ENTRIES.has(monster) else monster


static func kills(monster: String) -> int:
	return int(Progress.kills.get(monster, 0))


## A kategória szörnyei, amelyekből már legalább egyet megöltél.
static func discovered(category: int) -> Array[String]:
	var result: Array[String] = []
	for monster: String in CATEGORIES[category][1]:
		if kills(monster) > 0:
			result.append(monster)
	return result


## Honnan jöhet (pl. "a 4. emelettől", "a 41–80. emeleten", főellenségnél az emelete); "" ha nem tudni.
static func depth_text(monster: String) -> String:
	var type := EnemyTypes.by_name(monster)
	if type["name"] == monster:
		var low := int(type.get("min_depth", 1))
		if type.has("max_depth"):
			return "%s %d–%d. emeleten" % [article(low), low, int(type["max_depth"])]
		return "%s %d. emelettől" % [article(low), low]
	# A szörnykirályok sora a 3. emelettől minden 3. emeleten (Boss.BOSSES), a 20. a Mélység Ura.
	for i in BOSS_SCRIPT.BOSSES.size():
		if BOSS_SCRIPT.BOSSES[i]["name"] == monster:
			return "%s %d. emeleten (főellenség)" % [article(3 * (i + 1)), 3 * (i + 1)]
	var fixed := {LORD: 20, CHAOS_LORD: 40, ENGINE: 60, GATE: 80, BOSS_SCRIPT.FROST_QUEEN["name"]: BOSS_SCRIPT.FROST_QUEEN_DEPTH}
	if fixed.has(monster):
		return "%s %d. emeleten (főellenség)" % [article(int(fixed[monster])), int(fixed[monster])]
	if monster == LUCIFER:
		return "a 100. emelet alatt, a pokolban"
	return ""


## Névelő a szám elé: "az" ha magánhangzóval kezdődik (1, 5, 50-59, 500-599, 1000-1999), különben "a".
static func article(n: int) -> String:
	var digits := str(n)
	if n == 1 or digits.begins_with("5") or (n >= 1000 and n < 2000):
		return "az"
	return "a"


## A szörny képességei olvashatóan (pl. "méreg, pajzs"); "" ha nincs (vagy főellenség).
static func abilities_text(monster: String) -> String:
	var type := EnemyTypes.by_name(monster)
	if type["name"] != monster:
		return ""
	var names: Array[String] = []
	for ability: String in type.get("abilities", []):
		names.append(ABILITY_NAMES.get(ability, ability))
	for flag: String in ["dash", "ranged", "phase"]:
		if type.get(flag, false):
			names.append(ABILITY_NAMES[flag])
	return ", ".join(names)


## A szörny képe (az álló animáció első kockája) és a színezése.
static func icon(monster: String) -> Array:
	var type := EnemyTypes.by_name(monster)
	if type["name"] != monster:
		for boss: Dictionary in BOSS_SCRIPT.BOSSES:
			if boss["name"] == monster:
				if boss.has("sheet"):
					var own := AtlasTexture.new()
					own.atlas = ResourceWarmer.fetch(boss["sheet"]) as Texture2D
					own.region = boss["rect"]
					return [own, boss.get("tint", Color.WHITE)]
				return [SpriteSheet.region(boss["rect"]), boss.get("tint", Color.WHITE)]
		if monster == LUCIFER:
			var lucifer := AtlasTexture.new()
			lucifer.atlas = ResourceWarmer.fetch(LuciferBoss.SHEET) as Texture2D
			lucifer.region = LuciferBoss.LUCIFER["rect"]
			return [lucifer, Color.WHITE]
		if monster == GATE:
			var gate := AtlasTexture.new()
			gate.atlas = ResourceWarmer.fetch(GATE_SCRIPT.SHEET) as Texture2D
			gate.region = GATE_SCRIPT.GATE["rect"]
			return [gate, Color.WHITE]
		if monster == ENGINE:
			var engine := AtlasTexture.new()
			engine.atlas = ResourceWarmer.fetch(ENGINE_SCRIPT.SHEET) as Texture2D
			engine.region = ENGINE_SCRIPT.ENGINE["rect"]
			return [engine, Color.WHITE]
		if monster == CHAOS_LORD:
			var chaos := AtlasTexture.new()
			chaos.atlas = ResourceWarmer.fetch(CHAOS_SCRIPT.SHEET) as Texture2D
			chaos.region = CHAOS_SCRIPT.LORD["rect"]
			return [chaos, Color.WHITE]
		var sheet := AtlasTexture.new()
		sheet.atlas = ResourceWarmer.fetch(WEREWOLF_SCRIPT.SHEET) as Texture2D
		sheet.region = WEREWOLF_SCRIPT.BODY
		return [sheet, Color.WHITE]
	if type.has("sheet"):
		var texture := AtlasTexture.new()
		texture.atlas = ResourceWarmer.fetch(type["sheet"]) as Texture2D
		texture.region = type["rect"]
		return [texture, type.get("tint", Color.WHITE)]
	return [SpriteSheet.region(type["rect"]), type.get("tint", Color.WHITE)]
