# Dungeon (Godot 4.7.2) — munkajegyzet Claude-nak

Rövid, hogy ne kelljen minden munkamenetben újra kinyomozni. A felhasználóval **magyarul** beszélünk.

## Eszközök (Windows)
- Godot: `C:\Users\Peti\Desktop\Godot_v4.7.2-stable_win64.exe` (nincs a PATH-on)
- Git: `C:\Program Files\Git\cmd\git.exe` (PowerShellben nincs a PATH-on; Bash-ben is ezt hívd)
- Python + PIL elérhető (képek kivágása, átszínezése). ogg-kódoló nincs: hangot .wav-ban tegyél be (az Audio kezeli).
- Pythonból GDScript-et szerkesztve a `\n` és a `\` + sortörés heredocban könnyen valódi sortöréssé válik: a Python-szkriptet
  fájlba írd (Write), és azt futtasd.
- Bash heredocban a `\` + sortörés és a hosszú, idézőjeles szövegek elromlanak: GDScript-et **Edit/Write** eszközzel szerkessz, ne Pythonnal a shellből.

## Szokások (a felhasználó kérései)
- Kész munka után **azonnal commit + push** a GitHubra (`main`). Commit üzenet fájlból: `git commit -F <fájl>`.
- Grafika kell → **CC0** letöltés (opengameart / Kenney), és a mappa `LICENSE.txt`-jébe beírni a forrást.
  Már letöltött, újrahasználható CC0 csomagok: 0x72 DungeonTileset II (`assets/0x72_dungeon`, lista: `tile_list.txt`),
  Kenney RPG (`assets/shop/kenney_rpg.png`, 16 px + 1 px hézag → régió = `Vector2(coords) * 17`),
  "496 pixel art icons" (tárgyikonok, 34×34), MiniWorld Sprites (szörnyek, 16×16).
- A kód és a megjegyzések magyarul, statikus típusokkal (a figyelmeztetések hibának számítanak: nincs Variant-következtetés).

## Tesztelés
1. Import/fordítás ellenőrzés: `Godot --headless --path . --import` (stderr üres = jó).
2. Funkcióteszt: ideiglenes `_shot.gd` a projekt gyökerében (`extends SceneTree`, `_initialize`-ban jelenetváltás,
   `await process_frame`, képernyőkép: `root.get_texture().get_image().save_png(...)` a scratchpadbe), futtatás:
   `Godot --path . --script res://_shot.gd` (nem headless, hogy legyen kép). Utána `_shot.gd*` törlése.
3. **Mindig** mentsd el és állítsd vissza a mentést: `Progress.path()` (profilonként: save.cfg, save_2.cfg, save_3.cfg; lásd `world/profiles.gd`) tartalmát a teszt elején
   olvasd be, a végén írd vissza, és ellenőrizd ("mentés változatlan: true").
   **Ezen felül shellből is**: futtatás előtt `cp "$APPDATA/Godot/app_userdata/dungeon/save.cfg" <scratchpad>/save_backup.cfg`,
   utána *feltétel nélkül* vissza (ha a szkript elszáll, a GDScript-es visszaállítás nem fut le — egyszer már így
   íródott felül a felhasználó mentése). A tesztben ne írj a felhasználó táskájának foglalt helyére.
4. Push előtt: `Godot --headless --path . --script res://tools/check_all.gd` → "checked N, bad: 0" (a --import nem mutatja a parse hibákat).
5. A végén a "2 RID allocations ... leaked" és a RenderingServer hibák ártalmatlanok.
5. Játszó robot (nem a repóban; 2026-11-01): fej nélkül, valódi bemenettel játszik (mozgás `Dungeon.nav_path`-szal, célzás
   `InputEventMouseMotion`-nel, `Engine.time_scale` 4-6). Fej nélkül a viewport egérhelye ≈ az esemény helye × 20: két ponttal
   kalibráld (esemény → `root.get_mouse_position()`), különben mellé céloz. Az út első pontja a saját csempe közepe (fal mellett
   elérhetetlen): hagyd ki. Mérő mód: `Health.cannot_die`, és 1 HP-n "virtuális halál" (feltöltés). Több példány párhuzamosan:
   profilonként (`Profiles._current`), egyetlen mentés/visszaállítással körülöttük.
- Képernyő: 1280×720 alap (canvas_items, expand); az ablakoknak ebbe bele kell férniük.

## Felépítés (fő fájlok)
- `world/dungeon.gd` emelet-generálás (boss minden 3. emeleten, 20. emelet: Vérfarkas + győzelem; 40. emelet (`CHAOS_DEPTH`): ugyanígy
  aréna, benne a Káosz Ura — `enemies/chaos_lord_boss.gd`, 1 000 000 HP, hasadékok/káoszörvény/káoszalak, `Room.lord` = "werewolf" / "chaos"), `world/camp.gd` tábor
  (város keletre: `world/town.gd`, 68 csempe széles, a keleti fele (OLD_END_X-től) üres rét, kovács: `world/smithy.gd`, veterán + sáros ösvény nyugatra, a végén a romos ház:
  `world/ruin.gd`, benne a tolvaj rejtekszobája: `world/thief.gd`), `world/shop_interior.gd` bolt.
- Félbehagyott futás: `world/run_save.gd` (a főellenség utáni pihenőnél kilépve a futás profilonként user://run*.cfg-be mentődik; a főmenü Folytatás gombja onnan indít; a kazamatába visszatéréskor / feladáskor / új játéknál törlődik; multiban nincs).
- Állapot: `world/game_state.gd` (futás; `reset()`), `world/progress.gd` (mentett tábor: arany, láda, fejlesztések, küldetések; `deepest` = a valaha elért legmélyebb emelet, az emeletes küldetések ezt is nézik).
- A mélység kinézete: `world/dungeon_theme.gd` (`DungeonTheme`, `RANGES`): 1-20. a régi kő; 21-40. "Káoszkő"
  (`abyss_sheet.png`), 41-80. "Fagykő" (`frost_sheet.png`, jégkék, hulló hó), 81.-től "Vérkő" (`depths_sheet.png`):
  a 0x72 lap bal felső 128x128-as része átszínezve (falak, padló izzó repedésekkel, zászlók, kutak, oszlop). `band()` a
  kinézet indexe (0 régi, 1 Vérkő, 2 Káoszkő, 3 Fagykő), sávonként CanvasModulate (a sávon belül emeletről emeletre sötétebb),
  háttérszín, fáklyaláng és -fény, szálló részecskék (`add_motes`), izzó repedések a padlón (`add_rift`, RoomDecor),
  több csont és vér. A zene a mélység szerint megy (`Dungeon._music_place`), nem a kinézet szerint.
- Ellenségek útkeresése: `Dungeon.nav_path` (AStarGrid2D a padlón, oszlopok szilárdak), `Enemy._chase_direction`.
- Ellenségek: `enemies/enemy_types.gd` (statok, 10. emeleti ugrás; a kikerülés a végén ×0.25, `DODGE_FACTOR`; Káosz kategória: chaos_spawn 16.-tól,
  chaos_hound 26.-tól, és a 25. emelet utáni saját rajzúak: chaos_maw (Káosztorok, lő) 26.-tól, chaos_shard
  (Hasadékszilánk, pajzs + gyógyulás) 27.-től, chaos_weaver (Káoszszövő, káoszivadékot idéz a típus "summon" kulcsával)
  28.-tól; a rajzoló szkript nincs a repóban, a lapok: 8 kocka, 4 álló + 4 futás; Bogarak: fire_ant (1.-től), blue_beetle (3.),
  soldier_ant (6.), hornet (10.), scorpion (13.), CC0 képekből), `enemy.gd`, `boss.gd`, `werewolf_boss.gd`, `chaos_lord_boss.gd`;
  képességek: `enemies/enemy_abilities.gd` (méreg/fagy/fosztogatás a `Player.apply_poison/apply_slow/lose_gold`-on át).
  Főellenségek: az első 3 (3., 6., 9. emelet) változatlan; a 12.-től `Boss.LATER_BOSS_GROWTH` (×1.3 élet) és
  `LATER_BOSS_DAMAGE_STEP` (+6% sebzés) főellenségenként (30. emelet: ~110 000, 39.: ~170 000 élet). A Káosz Ura után (`DEEP_BOSS_FROM` 40) a ×1.3 elszállna (72.: 13 millió, 99.: 158 millió, több a nagy főellenségeknél), ezért ott legfeljebb `DEEP_BOSS_SHARE` (240) átlagos szörnynyi élet (`EnemyTypes.average_health(depth)`): 45.: 360 000, 60.: 480 000, 81.: 1,8 millió, 99.: 4 millió. A sor (`Boss.BOSSES`)
  a 36. emeleten a Skorpiókirállyal zárul (bogár-főellenség, `scorpion_king.png`), utána elölről (39.: Ogrekirály). Vérfarkas:
  `LORD_HEALTH` ×40 = 128 000 (+ feltámadás), `LORD_DAMAGE` ×2 = 32; Káosz Ura: 1 000 000 élet, 120 sebzés.
  Figyelmeztető jelek: `effects/danger_mark.gd` (`DangerMark.cross` a teleport / blink célján — a cél a felvillanás ELŐTT dől el:
  `EnemyAbilities._teleport_target`, `Boss._blink_target`; `DangerMark.line` a roham irányába, a játékost követi: Enemy dash, Boss charge).
  Mellé / kikerülés: a szörny `_on_hurt`-ja `hitbox.missed = true`-t állít, a Hurtbox ilyenkor nem hívja az `on_hit`-et,
  a lövedék továbbrepül (az átütést sem fogyasztja; ugyanazt a célt a `skips` miatt nem találja el újra).
  Sebezhetetlenség találat után: a játékosé közös (0.8 mp, bármi találja), a szörnyeké forrásonként (`Hurtbox.per_source`,
  enemy.tscn / boss.tscn: ugyanaz a Hitbox 0.2 mp-ig nem sebez újra, egy másik igen). Régen közös volt: egy főellenséget mp-enként
  legfeljebb 5 találat ért, akárhány nyíl / varázslat, a Többlövés ott elveszett (az íjász 8 perc alatt sem ölte meg a Vérfarkast).
  A többlövés sorozatának többi nyila ugyanazt a szörnyet fele erővel sebzi (`PlayerArrow.volley` / `VOLLEY_SHARE`), egy varázslás
  földtüskéi együtt csak egyszer (`EarthSpike.struck`). Vérfarkas életlopása: a sebzés 8×-a, legalább a max élet 0,2%-a
  (`LIFESTEAL_MIN`; az 1% a ×40-es élettel találatonként 1280 lett, közelharcban legyőzhetetlen volt).
  A Vérfarkas képe (2026-11-04): Mattz Art "Werewolf 2D Pixel Art" (Sim megvette, nem CC0; a zip-ben `outline` és
  `without_outline`, ez utóbbi van bent), `assets/enemies/werewolf.png`: soronként egy mozdulat, 158×88-as kockák, a test a kocka
  közepén (`WerewolfBoss.POSES`: idle, run, swipe, slam, death, rise = death visszafelé, transform, human; kockánkénti időtartam:
  a lecsapó kocka a felvillanás végére esik). "scale" 2/3: egy rajzpixel pont 2 képernyőpixel (az 1 Sim szerint túl nagy volt; a régi
  24×32-es rajz ×3 volt: 9 képernyőpixel / rajzpixel), az ütközők a testhez (`BODY`, a Szörnyek könyve képe is), nem a kockához.
  Saját `_own_frames`; a mozdulat alatt (`_posing`) a `Boss._play_walk` nem írja felül, és a lecsapás után a mozdulat végéig
  `_busy` marad (`_finish_pose`; a báb nem vár) — különben állva csúszott a padlón (a mozgó kockák 14%-án). A `Boss._physics_process`
  a támadás indulásának kockájában már nem lép (dir = 0, ha az `_attack` `_busy`-t állított). A terem közepén jelenik meg
  (`Room._spawn_boss`), emberként, védőkörrel (`WerewolfBoss.Ward`: StaticBody2D az 1-es rétegen, megállítja a játékost és a
  lövedékeit; "ward" csoport, a `Room._point_free` nem számolja falnak — különben a biztonsági háló "beszorultnak" látta és
  fél mp-enként odébb tette), sebezhetetlenül (Hurtbox / Hitbox ki), amíg a játékos nem látja (`_seen`: a kamera képén az
  egész teste, vagy a célpontja a kör közelében), onnan `INTRO_HUMAN` mp, és átváltozik (`_transform`, üvölt; a terem a
  megjelenéskor nála nem üvölt); a gazda "transform" támadásként szól a bábnak. Az első "halál" a death mozdulat (régen 90°-os forgatás),
  az igazi halál után a tetem fekszik, aztán elhalványul (`Enemy._vanish` felülírva). A NetEnemies ANIMATIONS-ában nincsenek
  ezek a mozdulatok: a gazda közben üreset küld, a báb a saját `_attack`-jával játssza.
- Találati esély: KIKAPCSOLVA (`Stats.ACCURACY_ENABLED` = false; visszakapcsolás: true). Ilyenkor `Player.hit_chance` = 1, és elrejtve:
  Pontosság kártya (`Upgrades._available`), Céllövölde (camp_upgrades / witch_panel), Tab-statok, HUD, tárgyleírás és összevetés.
- Láda: `pickups/chest.gd` — `NEVER_EMPTY_UNTIL` (15) emeletig sosem üres, utána `EMPTY_CHANCE`.
- Tárgyak: `items/items.gd` (DEFINITIONS; a bolti áru emeletenként erősebb: `Items.for_depth`; a kezdőfegyverek (rozsdás kard, régi íj) skálázása 0.7, a többi átlagosénál kisebb: 1.0-val közepes sebzés-stat mellett az epikusig minden kardot / íjat vertek); statok: `components/stats.gd`; szintlépés-kártyák: `components/upgrades.gd`.
- Kártyák (a felhasználó "kártya"-ként hivatkozik rájuk): `Upgrades.ALL` elemei `gain` / `cost` (stat -> érték; a cost levonás;
  a `simple_*` kártyák (Sim kérésére, 2026-11-02): kis bónusz, üres vagy apró cost, hogy az elején ne kelljen mindig veszíteni —
  mérve a felkínált kártyák ~50%-a hátrány nélküli, a szintlépések ~87%-án van ilyen; `roll` íjjal a "damage", íj nélkül a
  "ranged_damage" kártyát nem adja; `COMMON_ONLY_BELOW` (10) alatti karakterszinten csak átlagos jön — a `roll` `level`
  paramétere, a LevelUp adja; újradobás: `LevelUp.REROLL_BASE` 3, `REROLL_GROWTH` 1.1 futásonként),
  `rarity` (Items.RARITY_ORDER; kártyahelyenként előbb ritkaság a `RARITY_WEIGHTS` szerint mind az ötből — ha abból nincs választható, közönségesebb jön, nem ritkább; szintlépésenként legfeljebb egy `HIGH_RARITIES`; mérve: legendás ~4,5%, mítikus ~1% szintlépésenként —, azon belül "weight"), `icon`
  (`assets/cards/icons/<név>.png`, mind a 496 CC0 ikon). Szöveg: `Upgrades.lines` / `STAT_INFO`; a stat saját jele (Tab-statok,
  tábori fejlesztések): `Upgrades.stat_icon` (`STAT_ICONS`). Nem jön a kártya, ha a gain stat maxon van, vagy a cost a stat
  alapértékét `Stats.LIMITS` minimuma alá vinné. Megjelenés: `ui/upgrade_card.gd` (`UpgradeCard.build`, ritkaság-szín, a
  legendás/mítikus izzik). Kártya-szerkesztő: főmenü bal felső ✎ (alig látható) → `ui/card_editor.gd` (`CardEditor.open`, a lista alján a beépítettek is megnézhetők,
  saját CanvasLayer), a felhasználó kártyái a `data/custom_cards.json`-ba (`Upgrades.CUSTOM_PATH`, res://), a beépítettek
  átírásai a `data/card_overrides.json`-ba (`OVERRIDES_PATH`, id -> kártya; `Upgrades.builtin_cards()` alkalmazza; "Összes beépített visszaállítása" = üres {}; a "weight"
  az eredetié) — **ezeket is commitold és pushold**, mintha te csináltad volna. Kivehetőségi korlát: a kártya "max_picks"
  (0 = végtelen), a futásban kivettek `GameState.card_picks` (RunSave is menti), `Upgrades.picks_left`; elérve nem jön.
- Futás végi összesítő: `ui/run_summary.gd` (RunSummary). `build()` panel a halálképernyő statjai mellé
  (DeathScreen._add_summary), `overlay()` győzelemkor (VictoryPanel._go_to_camp a "Tovább"-ra vár). Adatok:
  `GameState.kill_counts` (Room._on_enemy_died, RunSave is menti), `GameState.killer` (Player._on_hurt: utolsó támadó),
  `card_picks`, felszerelés. `RunSummary.monster_key(node)` = a Szörnyek könyve kulcsa (főellenség: boss_name).
  Nem szörny gyilkos: `RunSummary.HAZARDS` ("trap": a tüskecsapda Hitboxán `hazard` meta; "poison": a méreg-tick, ha
  megöl). Új csapdafajtánál a Hitboxra `set_meta("hazard", ...)` + HAZARDS-bejegyzés (név, kép, régió).
  Ritkaságok: common → rare → epic → legendary → mythic (Mítikus, piros: 17 saját tárgy, fegyverfajtánként / helyenként
  egy, a DEFINITIONS végén). Mítikus csak két helyről jön: a nagy főellenség (Vérfarkas, Káosz Ura) fő dobása
  `MYTHIC_LORD_CHANCE` (1%) eséllyel, és a bolt a `MYTHIC_SHOP_DEPTH` (21.) emelettől, áruhelyenként `MYTHIC_SHOP_CHANCE`
  (1.5%) eséllyel, legalább `MYTHIC_SHOP_PRICE` (1000) aranyért; a `random_item` alapból legfeljebb legendásat dob. Minden tárgynak minden ritkaságra van változata (`Items.variant`), de esni / a boltban
  jönni csak a saját ritkaságában tud (`available_rarities`); a többi változat a csalómenü tárgylapján. `Items.random_item(max, min, depth, style)`: mélyebben
  több a ritkább (`rarity_weight`, RARITIES "per_floor"); a boltban (`random_shop_item`) a fegyverek közül a karakter
  harcmódjához illők gyakoribbak (`weapon_style`, `STYLE_MATCH` / `STYLE_MISMATCH`), a szörnyek és ládák dobásában nem. Íjfajták: bow, shortbow (gyors,
  rövid), warbow (lassú, átütő nyíl: `PlayerArrow.pierce`, a Hurtbox `skips`-szel kérdezi), crossbow (`Player.WEAPON_TYPES`).
  Átütés stat (`Stats.pierce`, max `MAX_PIERCE` = 1): csak a legendás "Átütés" kártya adja (íjjal, a
  Nyílzápornál 3× ritkább: "weight"), a fegyver saját átütéséhez adódik.
- Zene: `audio/audio.gd` (`Audio.music`): főmenü "menu" (halk ambient), főellenség "boss"; a tábor és a kazamata
  helyszínenként saját listát játszik (`PLACE_TRACKS`: camp, town, cave, dungeon (1-20.), depths (21-40.), abyss (41.-től),
  trial), mindegyikben ott vannak a mindenhol szólók is (`GENERAL_TRACKS`); keverve egymás után, ismétlés nélkül.
  Helyváltáskor a szóló szám marad, ha az új helyen is szólhat. A táborban a helyet `Camp.music_place(pozíció)` adja
  (fél mp-enként), a kazamatában `Dungeon._music_place()`; "epic" = az utoljára kért hely. Synthwave rock kiegészítés
  (2026-10-31, Sim kérésére a régiek mellé, lehet, hogy később csak ezek maradnak): `SYNTH_PLACE_TRACKS` / `SYNTH_GENERAL_TRACKS`
  (9 CC0 szám, a `place_songs` fűzi össze; a régiek kivételéhez elég a PLACE_TRACKS listáit és a GENERAL_TRACKS-et üríteni),
  a zeneválasztóban "Synthwave rock" kategória. `PLAYLIST_TRACKS`: 23 CC0
  szám hangereje (dB-igazítás kb. -20 dBFS-re, mérve) (a Lights at Night néma 9 mp-es elejét kivágtuk a fájlból). Hangerő: Beállítások "Zene" csúszka (Music busz). Új szám: mérd meg a hangosságát.
  Zeneválasztó: a szünet menüben jobb oldalt "♪ Zene" (`ui/music_panel.gd`, `Audio.music_categories / play_song / current_song`): kategóriánként (bárhol szól, helyszínek, egyéb) bármelyik szám lejátszható; a kiválasztott szám (`Audio._pinned`, `pinned_song`) ismétlődik helyváltáskor és főellenség után is, újra rákattintva `stop_song` → a hely listája folytatódik.
  Bal alul (az XP-sáv fölött) kiírja, mi szól (`MUSIC_TITLES`, a főmenüben nem). Áttűnés lejátszónként (`_fade`): a
  régit le kell állítani újrahasználat előtt, különben egy elhalkítás vége az új számot is leállítja.
- HP bájital: `ui/potion_badge.gd` (`PotionBadge`, Q gomb; a kazamatában a HP-csík mellett, a táborban bal fent). Gyorstár nincs.
- UI: minden ablak CanvasLayer `open()/close()`-zal, a `ui/menus.gd` kezeli (KEYS: I, Tab, M, J). Stílus: `UiStyle`, `MenuStyle`.
  Bezáró X: a Menus minden megnyíló ablakra kitesz egy `CloseButton`-t (`ui/close_button.gd`), az ablak jobb felső
  sarkába (a legnagyobb nem teljes képernyős panelhez igazodik; egy ablak `close_anchor()`-ral megadhatja, pl. a
  Szörnyek könyve és a szünet menü).
- Kovács (a tábor jobb alsó sarkában, `world/smithy.gd`): Ambrus (`Smithy.SMITH_*`), E-re beszélgetés (`Camp._smith_dialogue`:
  első opció a műhely → `Camp._open_smith_panel`, utána 4 történet `SMITH_STORIES`); a műhely `ui/smith_panel.gd` (SmithPanel). Szabályok:
  `items/smithing.gd` — fejlesztés a következő ritkaságba 4 porért abból a ritkaságból, 65% eséllyel (ha nem sikerül,
  a por elvész; `Smithing.upgraded` a statokat a tartományukban ugyanott tartja), szétszedés: 1 (30%: 2) por a tárgy
  ritkaságából (a rajtad lévő tárgyat nem lehet beolvasztani, csak fejleszteni). Mítikus tárgy: nem lép feljebb, hanem
  `MYTHIC_UPGRADE_COST` (3) mítikus porért legfeljebb 5-ször fejleszthető (`Smithing.improved`): fejlesztésenként az eredeti
  statok 10%-ával nő ("unupgraded" kulcs), a név mögé kerül: "(kétszer fejlesztett)" ("upgrades", "base_name"). Porok: `Progress.dust` (ritkaság -> db,
  mentődik; mindig a `Smithing.dust_of / add_dust`-on át, mert a gyakorló pályán külön porok vannak). Tárgycsere a
  helyén: `Inventory.replace`. A főellenség utáni pihenőnél (BossReturnPanel) is csak a táskából lehet felküldeni.
  Megállítás: `GamePause.set_paused(tree, on)` / `GamePause.active(tree)` (`ui/game_pause.gd`) a `get_tree().paused` helyett —
  egyjátékosban a fa áll meg, közös játékban semmi (szintlépés, halál, Esc-menü alatt sem), csak a karakter nem irányítható és a világ nem fogad E-t.
- Nyugati tisztás: romos ház + tolvaj (`world/ruin.gd`, `world/thief.gd`), kút + Lőrinc (`world/stranger.gd`), a kút alja: `world/well_cave.gd`.
  Alján (a tisztás 26 csempe magas) a boszorkánykunyhó: `world/witch_hut.gd` (`WitchHut`, sáros út `path_tiles()`, belül
  `INTERIOR` x 570-től: üst (`cauldron.png`) tűzön, Holló Margit `WITCH_STORIES` 4 történet; `WitchHut.options`: FANG_QUEST
  → küldetéslánc `CHAIN` (5): Vámpírfog a táskából, 6 Tűzboszorkány, 3 ritka por, 12 Barlangi denevér, 5 Vérszellem
  (`KILL_QUESTS`: az elvállalás óta, "<id>_base"; szövegek `ASK / WAIT / TURN_IN`, jutalom `GOLD`; J könyv "Boszorkány" fül =
  `QuestBook.WITCH_TAB`, a fülsor két soros, haladás: `WitchHut.doing_text`), mindegyik után 3 történet (`AFTER_STORIES`);
  a `UNLOCK_QUEST` (3. küldetés) után nyílik a "Test manipulálása" → `ui/witch_panel.gd` (a `camp_upgrades.gd`-t örökli: `_title/_header_text/_header_extra`;
  `Progress.witch_levels` (mentve: camp/witch_levels), `witch_cost` (`WITCH_COSTS` 7 szint, utána `WITCH_LATE_COST` 1000 + 3 legendás por),
  `witch_bonus` = szint × per_level × `WITCH_FACTOR` 1.5 (nyíl lefelé kerekítve), végtelen szint, kivéve a `WITCH_CAPPED`
  statokat: `witch_maxed(id, base)` = a karakter base_<stat> + sátor + boszorkány ≥ Stats.LIMITS max → "Max"; a `permanent_bonuses` adja hozzá)). Kettős tábla a tábor nyugati szélén:
  `Camp._build_witch_sign` (`WITCH_SIGN_TILE`): "Boszorkány kunyhó" + kopott "L kóh z". A Camp-nek nincs class_name-je.
- A tábor jobb felső sarkából rejtett ösvény északra: `world/hidden_grave.gd` (tisztás: Borbás Márton sírja, elhalt fa
  Ilona kitűzött levelével, egyszer nyitható láda: 150 tábori arany, Görbe kés, Ismétlő számszeríj; jelző: hidden_grave_chest).
- A tó titka: `world/lake_crypt.gd` (`LakeCrypt`). Ábel (`Fisherman`): az átlagos tárgy után KEY_QUEST (8 kalóz a küldetés óta,
  `Progress.kills` bázissal), utána CRYPT_QUEST: a tó déli részén, a móló mellett Ábel csónakja (`Lake`, `rowboat.png`;
  a mólón a `BOARD_CELL`-nél E: beszáll, a csónak a `ROUTE` mentén átevez (`Lake._row`, a játékos fizikája közben ki van
  kapcsolva), kiszáll az `ISLAND_LANDING`-re; vissza ugyanígy), a rácsos lépcsőnél E: történet-futás ("story": "crypt", 4 emelet, Fagykő-kinézet,
  a végén aréna a Tófenék Urával: `LakeCrypt.BOSS`); jutalom `trinket_lake_pearl`, Ábelnél +300 arany és 3 történet.
  A történet-futások közös elosztója: `LakeCrypt.story_boss / story_reward / story_*_text` (a Dungeon, a Room és a
  ChallengePanel már nem csak a "knocker"-t ismeri; új történetnél ide kell felvenni).
- Saját rajzú szörnyek (8 kocka): wisp (Lidércfény, Különös lények, 4.-től), mummy (Múmia, Élőholtak, 7.-től), gargoyle (Vízköpő, Démonok, 11.-től);
  Gothicvania (CC0) képekből: grey_wolf (Szürke farkas, Fenevadak, 7.-től), flame_skull (Lángkoponya, Élőholtak, 17.-től; a csomag a régi
  scratchpad gv/g.zip-jében, a Ghost még nincs felhasználva). Új szörny: EnemyTypes.TYPES + Bestiary CATEGORIES és leírás, más nem kell;
  a rajzoló szkript nincs a repóban.
- Őrült bohóc (crazy_clown, Népek, 14.-től): az EnemyTypes "dash_cooldown" / "dash_windup" kulcsa sűrű rohamot ad.
- A Fagykő lakói (41-80.): frost_wraith, ice_spider, snow_golem, frozen_knight (`"max_depth"` az EnemyTypes-ban: eddig az
  emeletig jön); a 60. emeleten `Boss.FROST_QUEEN` (Jégkirálynő) a sor helyett.
- A Vérkő lakói (81.-től): hell_hound, hell_beast, nightmare, hell_demon (Gothicvania CC0, nagy súllyal: a sor ~45%-a;
  a régi gyenge démonok is jönnek még). Az Ősgépezet (enemies/ancient_engine_boss.gd, room.lord "engine", Dungeon.ENGINE_DEPTH = 60): nagy
  főellenség-aréna, mint a 20./40.; 10M élet, nincs fázisa, támadásai steam/gears/pistons/tesla/magnet (+charge),
  saját hangok (engine_*), saját zene (Audio "engine", ONLY_IN_FIGHT: nincs a zeneválasztóban; Boss.music_track).
  A Jégkirálynő ezért az 51. emeletre került. A Pokolkapu Őre (enemies/hell_gate_boss.gd, room.lord "gate", Dungeon.GATE_DEPTH = 80):
  háromfejű pokolkutya (gate_hound.png: a hell_hound fejeiből összerakva), 25M élet, nincs fázisa; fire/spit/shadow/chain/lava/summon
  (hell_hound falka, max 4) + charge, hangok gate_*, zene Audio "gate" (ONLY_IN_FIGHT). A 100. emelet és a pokol: `world/hell.gd` (`Hell`):
  a 100.-on (Dungeon portal_floor) a nagy terem közepén `Hell.Gate` (szöveg + E) → `GameState.hell` = true, ugyanaz az emelet
  `Hell.CELLS` (5 szoba egy sorban, nyitott út, `Hell.add_fires`), a végén `Hell.Throne` (Azazel, DialoguePanel `page_size` = 6:
  5 történet + harc → `Room.start_lucifer`). A pokol ura: Azazel, a Halálangyal és Démonkirály (régen Lucifer; a kódban maradtak a lucifer_* azonosítók,
  a régi nevű győzelmet a `Progress.load_game` átírja). A harc: `enemies/lucifer_boss.gd` (`LuciferBoss`, room.lord "lucifer", 30M élet, 50%-nál
  feldühödik; hellfire/souls/chains/pillars/abyss/summon + slam/blink/nova; hangok lucifer_*, zene Audio "lucifer"). Győzelem: portál,
  győzelmi ablak, nincs lépcső. A hell jelzőt a `GameState.reset`, a `go_to_floor` és a csalós teleport törli.
  A kapu képe: `assets/props/hell_gate.png` (5 kocka, `Hell.Gate`), belépési hang lucifer_portal.wav. A pokol zenéje Audio "hell"
  (`Dungeon._music_place`, ONLY_IN_FIGHT-ban: nincs a zeneválasztóban). Az úton `room.fallen_warriors` (`Hell.ROAD_WARRIORS` /
  `THRONE_WARRIORS`) → `RoomDecor._place_fallen_warriors` (csontváz + `WARRIOR_WEAPONS` ikon + csontok).
  Befejező kisfilm: a győzelmi ablak "Vissza a táborba" gombja Azazel után a `ui/ending_story.tscn`-t indítja
  (`ui/ending_story.gd`, az `intro_story.gd`-t örökli, annak `_slide_count/_slide_text/_draw_slide/_next_scene/_music`
  függvényeit írja felül; `EndingStory.character` = Progress.character): karakterenként 6 kép (`ENDINGS`, rajz: `_<id>_<n>`,
  a 0. közös: `_fall`), saját zene Audio "end_<id>" (`Audio.ENDING_TRACKS`, a zeneválasztóban "Befejezések"), utána a tábor.
  Rossz befejezés: ha Azazel él, amikor meghalsz (`DeathScreen._azazel_alive` a show_for-ban), a halálképernyő gombja
  előbb a `ui/bad_ending.tscn`-t indítja (`ui/bad_ending.gd`, az ending_story-t örökli, 9 kép `_bad_<n>`, zene Audio "bad_ending";
  `BadEnding.next_scene` = a tábor vagy a főmenü).
- A király szála a Káosz Ura után (`King._deep_quest_options`): ENGINE_QUEST (60.) → GATE_QUEST (80., az alapító I. Aurél
  egyezsége a tekercsben) → LUCIFER_QUEST (a harminc ember volt az ár; Azazel köszöntése tudja: `Hell.greeting`), a jelentés
  a Szörnyek könyve szerint (Bestiary.kills). Jutalom: arany + `trinket_thirty_names` (a király gyűrűje); utána ENGINE_STORIES,
  GATE_STORIES, EPILOGUE. Vigyázat: `Progress.add_to_stash` / `add_camp_gold` újratölti a mentést — előbb hívd, aztán a többi változást.
  Csalómenü: teleport 1–100, `GameState.one_hit` (végtelen sebzés, az `Enemy._on_hurt` nézi; a futás csaltnak számít). Hangjuk: a típus "voice" kulcsa ("hound" stb.) → Enemy._growl 5–10 mp-enként
  "<voice>_growl", haláskor "<voice>_die" (Audio.VARIANTS).
- A tábor könyvei egy földfolton (`Camp.BOOKS_PATCH`): Szörnyek, Tárgyak (`ItemCodex.MILESTONES`: fülenként 25/50/100%
  jutalom) és Eredmények könyve (`world/achievements.gd` LIST, ablak `ui/achievement_book.gd`; `Achievements.grant`
  a közös jutalomkiosztó). Az átvett jutalmak: `Progress.rewards_claimed`.
- A város keleti rétjén tó (`world/lake.gd`: sziget lezárt, rácsos lépcsővel, móló), a partján az öreg horgász (`world/fisherman.gd`, sétál és horgászik; E: 3 történet, küldetés: a táska leggyengébb tárgya, döntetlennél "hozz kevesebbet" (fisherman_item), utána +3 történet).
- Temető a kocsma alatt: `world/graveyard.gd`; mellette (keletre) a régi kápolna: `world/chapel.gd` (létra a harangtoronyba, kötél: harang, `bell.wav`). A sírásó (Vendel):
  `world/gravedigger.gd` (küldetései: 50 csontváz → Szent kereszt → 20 zombi → legendás talizmán, köztük 2-2 történet; utána
  a kocsmába költözik, játszható "gravedigger" karakter; J könyv: "Csontváz sírásó" fül).
- Félretett képek (NINCS a játékban, a kripta/rituálé kikerült): `assets/props/crypt` (Dungeon Crawl CC0: oltár, csuklyás alak, Orsolya,
  szobor, kriptapadló, lépcső, kőív) és a drágakő-ikonok `assets/items/gem_*.png` (496 icons). A régi kód a git történetben: 8c88d71, 50b1f1b.
- A kórháztól jobbra a poros raktár: `world/warehouse.gd` (belül ládák, hordók, polcok, por, asztal székekkel; a széken alszik Kormos Gyula, a bányász: közel érve felriad, felveszi a csákányát, 3 történet + "Ki az a robbantómester?": Puskás Döme, a kocsma hátsó szobáiban lakik).
- A kocsmától jobbra a kalandorok kórháza: `world/hospital.gd` (betegágyak, Kálmán doktor, Rozi nővér; a régi lakóház helyén).
- Utak a városban: minden ház ajtajához földút vezet (a `path_tiles()` statikus függvényekből a tábor rajzolja ki);
  az egyajtós házakhoz (kórház, raktár) és a mólóhoz keskeny, 1 csempés ösvény (`Camp.NARROW`: vége, közepe,
  torkolat), a kápolnához a keleti oldala mellett le, a déli ajtajáig. Útjelző táblák (`Camp._branch_sign`):
  "Királyi palota" a vár útján, "Bánya" és "Tó" a leágazásoknál, "Város" a tábor keleti szélén.
- Bánya: `world/mine.gd` — a raktár és a tó között félúton (2 oszlop) földút fel északra, az erdőn át egy tisztásig;
  ott hegy (`assets/props/mountain.png`: három füves sziklaterasz, havas csúcs, ácsolt bányabejárat sínnel). A tisztáson
  a kamera feljebb néz (`Mine.LOOK_UP`), különben a nagyítás miatt nem látszana a csúcs. A bejáratnál E-re be lehet menni
  (belső tér: `Mine.BOUNDS`, x 598-tól): alagút (sín, érces kocsi, támfák fáklyával), barlangterem, keresztben szakadék,
  a deszkahíd közepe leszakadt (a déli csonkra ráállhatsz, E: lenézel; a túlparton tovább megy a járat, egyelőre
  elérhetetlen, Döme robbantásáig). Csempék: `assets/props/mine_tiles.png` (16 px; a föld és a fal az Adventure Awaits csomagból).
  A doktor kérdései és küldetései: `world/doctor.gd` (J könyv "Doktor" fül; 1.: Vérgömb, 2.: A tudós szeme, 3.: Fűrészpenge, utána 3 történet;
  4.: A fekete csőrök (11 pestisdoktor a küldetés óta, `BEAKS_BASE`), utána 2 történet; 5.: Rozi köhögése (Főnixtoll), utána 2 történet).
- Kocsma (`world/town.gd`): a kocsmáros (Tóbiás) E-re beszélget (`BARKEEP_STORIES`: 3 történet + a szobák; a "munka"
  opció nyitja a küldetések ablakát). A hátsó fal jobb sarkában ajtó (`BACK_DOOR`) a szobák folyosójára (`CORRIDOR`,
  y 30-tól): fent 5 ajtó (`ROOMS`: kopogásra szöveg; 2: Puskás Döme, a robbantómester; 4: kiadó).
  A négyes kibérelhető a kocsmárostól (`ROOM_PRICE` 500 tábori arany, egyszer; `ROOM_FLAG`): belül (`MY_ROOM`, y 40-től)
  ágy (alvás → `RESTED_FLAG`, a következő futás elején +1 HP-bájital: `Town.take_rest_bonus`, a Camp `_enter_dungeon_now`-ja),
  láda (a tábori láda ablaka), trófeafal (E: `ui/trophy_panel.gd`, a keretre kattintva a karakter véleménye: `world/trophy_notes.gd`
  `TrophyNotes.NOTES` főellenség -> {default, karakter id}; `Town.trophies()`: 18 főellenség, annyi sorban, ahány kell (most 2×9), a le nem győzöttek sötét árnyékként).
  Az ülő karakterek (a kocsmában): E-re beszélgetés (`Town._talk`, `TavernTalk`: üdvözlés, történetek; a régi NPC-k a saját
  opcióikat hozzák ugyanazzal az npc_id-vel, Lőrinc `Stranger.tavern_options`; a lovag és az íjász történetei a TavernTalk-ban),
  az első opció ("Indulunk?") vált karaktert.
- Próbatétel (random kazamata): `world/challenge.gd` (`Challenge`). A bánya túlpartján a régi tárna (`Mine.DEEP_DOOR`,
  csak a híd után) → lyukas terem (`Mine.DEEP_ROOM`, x 640-től), a lépcsőnél E: `ui/challenge_panel.gd` (ajánlat / eredmény).
  1-20 emelet, 1-3 könnyítés (`BOONS`, 15) és 1-3 nehezítés (`BANES`, 15), ütköző hatás nem jön együtt, a súlyok
  különbsége ≤ `MAX_IMBALANCE`; a nehézség (score → `DIFFICULTIES`, 6 fokozat) adja a jutalmat és a mítikus esélyt. Valós
  időben 10 percenként (és győzelem után) újrasorsolódik (`Progress.npc_quests` challenge_seed / challenge_until);
  csalómenü: "Új random kazamata". Futás közben `GameState.challenge`; a hatások `Challenge.mult/add/flag`-gel
  vannak bekötve (EnemyTypes.roll, Boss, dungeon szobák, Player arany/regen, bolt, bájital, ejtés). Szabályok: nincs
  tárgylift és pihenő-portál, a levitt és lent szerzett tárgyak lent maradnak, arany csak győzelemkor (100%), az
  eredménytáblába és az emelet-küldetésekbe nem számít; győzelem = az utolsó emelet lépcsője (`Dungeon._challenge_won`).
- A kopogás titka: `world/knocking.gd` (`Knocking`, J könyv "Bányász" fül; Döme hídja után Kormos Gyulától).
  1. A lyuk hangja: a lyukas teremben a lyuk keleti szélén fülelni (`Mine.DEEP_LISTEN`), a brigád jele szól.
  2. Pókselyem kötél: 12 kazamatapók a küldetés óta. 3. A Kopogó: a lyuk nyugati szélén a kötél (`Mine.DEEP_ROPE`),
  a régi tárnák = 5 emeletes próbatétel (`GameState.challenge` "story": "knocker", `Challenge.story()`), az utolsó
  emelet aréna (`room.lord` "knocker"), a főellenség `Knocking.BOSS` (`Boss.setup_boss(depth, special)`, kép:
  `assets/enemies/knocker.png`). Jutalom: A huszonhét lámpása (`trinket_miners_lamp`, egyedi). Utána Gyula a bányában
  áll (`Knocking.moved()`), a raktárból eltűnik. A történet a 100. emeletig fog tartani (a 40. után nincs ünnepség).
- Főmenü "Újdonságok" (jobb oldalt): `ui/news.gd` (`News.ENTRIES`, a legújabb felül). Minden változtatásnál írj
  bele egy rövid, játékosnak szóló sort a mai dátum alá.
- Puskás Döme, a robbantómester: `world/blaster.gd` (J könyv "Robbantómester" fül). Első kopogásra kijön, a kettes ajtó
  előtt áll; küldetései: Goblinpor (8 robbanó goblin), Lassú kanóc (5 kalózpuskás), Híd a szakadék fölött (a bányába megy,
  ott E: robbantás, `Mine._blast`: a szikla beékelődik, deszka rá; `Blaster.bridge_fixed()` után a túlpart járható).
  A híd és Lőrinc megmentése után a bányában: `WELL_QUEST` (6 tűzhangya a küldetés óta) → "ready": Döme a kút alján vár
  (`Blaster.at_well()`, `away()` = nincs a folyosón), ott "Robbants!" → `WellCave._blast` → "done" (`well_open()`):
  `WellCave.TUNNEL` + `WORKSHOP` (Lőrinc régi műhelye: jegyzetek, láda `CHEST_FLAG`: `trinket_lorinc_compass` + 250 arany,
  rácsos lépcső `GRATE_TILE` → `world/old_entrance.gd` (`OldEntrance`): Lőrinc küldetése `QUEST` ("" → active → slain → done,
  Stranger: `_ask_entrance` / `_finish_entrance`, utána `ENTRANCE_STORIES`; ha Lőrinc a kocsmában van (`lorinc_away`), a műhely asztala adja és veszi vissza a kulcsot:
  `OldEntrance.desk_letter`), a rácsnál `WellCave._use_grate` → 5 emeletes
  történet-futás ("story": "entrance", a LakeCrypt elosztóban), főellenség `OldEntrance.BOSS` (Az Őrző), jutalom `trinket_keeper_key`), `OPEN_BOUNDS`; Lőrincnél `Stranger.WELL_STORIES`.
- Város északi része: `world/castle.gd` ( út, királyi vár, őrök, trónterem; király: `world/king.gd`; a
  "Király" fül a J könyvben az első látogatás után; engedély: `deep_30` jelző, a 30. emelet után a táborban "done").
  A hét király jelentése után: "Mi lesz most, felség?" → új küldetés, a Káosz kapuja (`King.CHAOS_QUEST`: győzd le
  a Káosz Urát a 40. emeleten, a Szörnyek könyve szerint; 3000 tábori arany), és 4 új történet (`King.STORIES`).
- Szörnyek könyve: állvány a táborban (`BESTIARY_TILE`), adatok: `world/bestiary.gd`, ablak: `ui/bestiary_book.gd`
  (bejegyzésenként "Megjelenik:" sor: `Bestiary.depth_text` az EnemyTypes min/max_depth-ből, főellenségnél az emelete; `Bestiary.article` = a/az);
  a megölt szörnyek száma `Progress.kills` (a `room.gd` írja, főellenség a saját nevével; csalt futásban és a magától felrobbant
  robbanó goblinnál (`self_destruct` meta, EnemyAbilities) nem számít — az NPC-k ölős küldetései ebből számolnak).
- Tárgyak könyve: második állvány mellette (`Camp.ITEM_BOOK_TILE`), adatok: `world/item_codex.gd` (`ItemCodex.TABS`:
  közelharci / távolsági fegyver + helyenként), ablak: `ui/item_book.gd` (ikonrács, a meg nem szerzett sötét árnyék;
  jobb lap: statok a saját ritkaságban + leírás). Felfedezett: `Progress.seen_items` (az `Inventory.changed` jegyzi be a
  táskát és a felszerelést; megnyitáskor a tábori láda és a mentett felszerelések is: `note_stored`).
- Általános küldetések (a kocsmárostól, `world/quests.gd`): 100 db nehézséggel (`Quests.TIERS`: easy / medium / hard).
  A J könyv általános fülén szűrők (állapot, nehézség); ha van leadható, azzal a szűréssel nyílik.
- NPC-beszélgetés: `ui/dialogue_panel.gd` (bizalom -100..+100, oldalanként 5 opció, lapozható ← →, 1-5 gomb), szövegek: `world/dialogues.gd`;
  bizalom és feltett kérdések: `Progress.trust` / `Progress.asked` (mentve).
- Karakterek: `world/characters.gd` (lovag, íjász, Bence/"thief" a levél-küldetés után, Gáspár/"veteran" — utóbbi az "unlock" jelzővel, a 30. emelet
  után; Ctrl: íjász suhanás, Gáspár hadi kiáltás, Bence árnyéklépés a `player.gd`-ben; Lőrinc/"wizard" varázsló a küldetései után ("lorinc_tavern"): `player/spells.gd`; Vendel/"gravedigger" (ásó magától üt; bal klikk: csontváz-idézés, `player/skeleton_minion.gd`; 5 szintenként a stat-kártyák helyett
  idézés-fejlesztés: `player/necromancy.gd` (4 véletlen kártya) — +1 csontváz (max 12, MINDEN fajta együtt számít), +2 mp élet (max 60),
  +1 sebzés, csontváz-erősítés, gyors idézés, jobb klikkre a másodlagos idézés: 3 íjász VAGY óriás csontváz (kizárják egymást); idézéskor szabad helyre kelnek (`_free_spawn_spot`); a csontvázak statjai és a töltési idők a
  szinttel / Vendel statjaival NEM nőnek (a sebzésük az emelettel igen: `Necromancy.DEPTH_DAMAGE`, 12% / emelet; nélküle a 9. után egy emelet
  8 perc alatt sem lett kész); a szörnyek (a főellenség nem) a közelebbi csontvázra is rátámadnak, a csontváz `hits`
  találatot bír ki (saját Hurtbox); `GameState.necromancy`; Tab-ban "Idézés" oldal), választó: `ui/spell_picker.gd`). Kocsmai székek: `world/town.gd`.
- Főmenü zenéje: Audio "main_menu" (main_menu_theme.ogg, csak a főmenü kéri; a zeneválasztóban "Egyéb"). A bevezető
  történet a régi "menu" (menu_ambience) zenét használja.
- Teljesítmény: `world/resource_warmer.gd` (ResourceWarmer): `fetch(path)` gyorsítótár (tárgyikonok `Items.icon`, a Szörnyek
  könyve képei, a szörnylapok `Enemy._own_frames`), `warm(paths)` háttérbetöltés (`Items.warm_icons` a főmenüben / táborban /
  kazamatában, `EnemyTypes.warm_sheets(depth)`; a camp.tscn és dungeon.tscn a főmenüben, és egymást is melegítik — a
  tábor szkriptjeinek betöltése ~0,8 mp volt). A tábor díszerdeje (~8500 fa) `world/forest_batch.gd` (ForestBatch: csempesoronként
  16 csempés darab egy node, _draw-val; `Camp._forest_tree`, HiddenGrave is) — ne tegyél vissza fánként node-ot. A DialoguePanel
  az első `open()`-kor épül fel (`_build`). Gyakori apró mentés: `Progress.save_soon()`
  (add_kill, reached_depth, `Quests.notify` — ölés / pénzfelvétel; 1 mp után egyben, `flush()` újratöltés / profilváltás / bezárás előtt).
  Egyenletes mozgás: `world/frame_pacing.gd` (`FramePacing.apply`, főmenü / tábor / kazamata / teljes képernyő váltás): a fizika
  annyiszor fut mp-enként, ahányszor a monitor frissít (max 165; Sim monitora 160 Hz). 60 Hz-es fizikával 160 Hz-en a képkockák
  62%-án állt a karakter, aztán ugrott (rángás). A logika delta-alapú legyen (ne képkockánkénti szorzó / számláló)!
  Physics interpolation NINCS (sok tween és _process mozgat Node2D-t, azokat elrontaná). Hangok: az effektek az `Audio._init`-ben
  háttérben töltődnek (`_warm_effects`), a lejátszási lista következő száma előre (`_next_song`), a boss-zene a boss-emeleteken
  (`Audio.warm_music`); az `_load` a ResourceWarmer-en át. Képkockánként NEM: minitérkép (30/mp), küldetéskövető (0,25 mp),
  kocsmáros "?" (0,5 mp), HUD képesség-felirat (csak ha változik); a szörny-képesség, aminek épp nincs értelme (gyógyítás
  sebesült nélkül stb.), `RECHECK_DELAY`-enként néz újra; a csontváz-minionok útkeresése `PATH_RETRY`-onként; `Enemy.MAX_ORBS` 6.
  Mérőrobot (a scratchpadben volt): vsync nélkül képkockaidő-statisztika + vsync mellett "álló képkockák aránya" séta közben. A csalómenü tárgyrácsa csak
  ritkaságváltáskor épül újra (`_built_rarity`), a fajta-szűrő csak elrejt.
- Csalómenü: [0], kód nélkül (`ui/cheat_menu.gd`): teleport a 10. / 20. vagy a beírt emeletre (1–99; `cheat_teleport` a Dungeon/Camp jeleneten),
  halhatatlanság (`GameState.god_mode`), karakterváltás a táborban (zároltakra is; `cheat_select_character` a Camp-en →
  `Town.cheat_switch_to`), tárgylap (bármelyik tárgy bármelyik ritkaságban a táskába). Teszteléshez is hasznos.
- Lift: a táborban a lépcső mellett (`world/camp_lift.gd`, "Lefelé utazás"); a 10. emeleten kék liftszoba (`world/lift_room.gd`,
  `Room.has_lift_room`) Bertalan mérnökkel (`world/engineer.gd`): 500 kazamatai aranyért megjavítja (J könyv "Mérnök" fül), felmegy a lifttel, és a táborban a lift mellett áll (2 új történet); a lift a 10. emeletre is visz.
  Mély aknák (a táborban, `Engineer.camp_options`): `LIFT_FLOORS` 20-80, egyszerre a soron következő (`next_floor`);
  "lift_<n>" küldetés: "" → active (elvállalod) → reached (`Engineer.note_depth`, a Dungeon hívja; csalás és próbatétel nem
  számít; a `Progress.deepest` is: elvállaláskor és a `camp_options`-ban `note_depth(deepest, true)`) → done (fizetés tábori aranyból, `LIFT_PRICES`; szövegek: `CHAPTERS`). A lift ablaka (`CampLift.LiftPanel`): 2 oszlop,
  `Engineer.floor_open`, a zártak lakattal (`assets/ui/lock.png`). A 80. alá nem visz lift. Főellenség utáni pihenő alatt (`GameState.on_break`) a tábori lift zárva. Lent a nyitott mély aknák emeletein is
  liftszoba van (`Dungeon` deep_lift; nagy főellenség emeletén a kezdőszobában, `Room.lift_offset` = `FINAL_LIFT_OFFSET`), Bertalan nélkül.
  Kilépés a lifttel: a működő lift ketrecénél (`LiftRoom._near_cage`, nem próbatétel / gyakorlás / pokol / közös játék) E →
  `Dungeon.open_lift_exit` → VictoryPanel `lord` = "lift" (100% pénz, 2 tárgy, `GameState.won_lord` "lift").
  Mindkét helyen ugyanaz a lift: `LiftRoom.LiftRig` (pixelrácsra rajzolt bakállvány, láncon lógó ketrec, a gerenda végén
  forgó fogaskerék: `assets/props/lift_gear.png`, 8 kocka); lent a szoba közepén, a táborban a kőpadló mellett egy akna fölött (`CampLift.Shaft`).
- Pihenő a főellenség után (`ui/boss_return_panel.gd`): a kék portál a táborból ugyanoda hoz vissza — `GameState.break_floor`
  (`Dungeon.break_snapshot`: mag (`_floor_seed`, egyjátékosban is rögzítve), kitisztított/bejárt szobák, zárt ládák, hely),
  visszatéréskor `Room.restore_cleared`; a RunSave is menti. Új portál nem nyílik újra (egy pihenő főellenségenként).
- Egyensúly-robot: `tools/balance_robot.gd` (`Godot --path . --headless --script res://tools/balance_robot.gd`, a 9-es
  profillal, a végén törli), jelentés: `tools/balance_report.md`. Szintgörbe a valódi emelet-generálással (minden / fele
  szoba), a szintes / emeletes küldetések becsült teljesülése, kártya- és tárgy-kilógók (fegyverek nélkül), szörnyek
  XP / szívósság aránya. A "Could not resolve class boss.gd / enemy.gd" sorok az indulásnál zajok (a futás jó).
  Kalibráció (`CALIBRATION_FLOOR/LEVEL`): a felhasználó szerint ügyes játékkal a 15. emeleten ~30. szint → egy valódi
  futás a teljes XP ~18%-át szerzi. Valós görbe: 10.→18., 20.→37., 30.→65., 50.→102., 70.→133. szint. Új szintes
  küldetésnél ehhez igazodj (easy < 6. emelet, medium ~6-15, hard ~20-30, elite 45+), és futtasd le a robotot.
- Kísértet (`ghost`, 12. emelettől, Élőholtak): "phase" kulcs az EnemyTypes-ban = félig átlátszó, nem ütközik a
  világgal (collision_mask 4), egyenesen jön (Enemy._phase). Kép: Gothicvania Ghost (CC0), assets/enemies/ghost.png.
- Mély emeleti szörnyek (2026-11-07, Dungeon Crawl Stone Soup CC0, 32×32 állókép → 8 kockás lap 34×33, lélegzés / ringás;
  a zip a scratchpad dcss_dl/d.zip-jében): ancient_lich (33-80., Élőholtak), death_knight (36-80., Élőholtak), frost_giant
  (52-80., Fenevadak). A régi "lich" és "frost_dragon" már foglalt név.
- Kártyák ritkasági rendje (robot, 2026-11-07): medián erősség common 0.6 < rare 1.1 < epic 2.0 < legendary 4.6 < mythic 8.5.
  Cost-ként ne adj alapból 0 statot (defense, dodge stb.): a kártya akkor soha nem jön (Viharúr így nem jött).
- Hadgyakorlat: `world/drill.gd` (`Drill`), Vas Szilárd "Hadgyakorlat" opciója (`Lieutenant.options(open_orders, open_drill)`,
  `Barracks._open_drill` → ChallengePanel). Történet-futás "story": "drill", 1 emelet, de NEM kazamata: a Dungeon egyetlen
  cellát rak, a padlót a `DrillArena.carve` adja (szabálytalan folt), `_paint_tiles` helyett `rooms/drill_arena.gd`
  (`DrillArena`: nappali, Kenney fű + kitaposott föld, körben fa cölöpsor ütközővel; CanvasModulate fehér). A Room
  ("drill", `allowed_cells` = a padló) díszlet és oszlop nélkül; a játékos benne kezd, így rögtön indul (`START_DELAY`).
  Hullám vége (`Room._wave_done`): `Drill.wave_gold` arany a futásba (lent elkölthető, a győzelemkor sem jön fel:
  `_challenge_won`), a bolt ingyen frissül a következő hullám mélységére (`ShopInterior.drill_restock`, "shop_interior"
  csoport), középen `DrillArena.Station` (sátor + boltos: nekimenve a bolt belsejébe visz; kar: E → következő hullám).
  A bolt belsejét itt a `_paint_tiles(shop_cells)` rajzolja (csak a bolt csempéi + fal), körülötte sötét ColorRect
  (különben a zöld háttérszín látszik); a gyakorlótér padlója `arena_cells` (bolt nélkül).
  A `MAX_WAVES` (15.) után `Drill.EXIT_TILE`-on lépcső (kilépés = legendás + a tábori arany `gold_for`: 30 + 2w
  hullámonként), a hullámok végtelenek, a szörnyek a `wave_depth` (2w-1, max 99) emeletéről. A felszerelés a táborban
  marad (`Camp._enter_dungeon_now` nem üríti a camp_inventory-t); kidőlve `DeathScreen` → `Drill.finish` (csak arany, rekord
  `BEST_FLAG`).
- Fagykő tárgyak (2026-11-16, DCSS CC0 ikonok): 8 db "min_depth": 41 kulccsal; a `random_item` a min_depth > depth tárgyat
  kihagyja (a mélység nélküli hívások, pl. jutalmak, így sosem adják).
- Különleges szobák (2026-11-20): `rooms/special_room.gd` (`SpecialRoom`, `Room.special`), a Dungeon sorsolja
  (`SPECIAL_CHANCES`, `_pick_special`; fajtánként emeletenként egy, a lépcső szobájában, közös játékban és a gyakorló
  pályán nem; `Dungeon.test_special` teszthez). "library": Kenney RPG polcok (CC0, a projektben), olvasópult, könyvek,
  rendes harc. "prison" (3.-tól): cellák a hátsó fal tövében, a lakók process kikapcsolva; belépéskor `_opened_count`
  rács nyílik, csak azok kerülnek a harc listájára (`Room.track_enemy`; `Room.spawn_enemy_at` nem teszi rá).
  "frozen" (csak band 3 = Fagykő): jégpadló, `Player.on_ice` (csúszás, `ICE_GRIP`), a szörnyek process nélkül,
  jégfehéren, fagyos köddel (`_frost`), `THAW_RANGE`-en belül kiolvadnak; befagyott kalandor → a harc végén tárgy.
  Kikapcsolt process mellett a szörny megjelenési animációja nem fut: a `_spawn` a ready-nél teljes méretre állítja.
  A felhasználó a téglalap alakú jégtömböt csúnyának találta: ne tegyél vissza ilyet.
- Szentély (2026-11-22): `rooms/shrine.gd` (`Shrine`, `Room.has_shrine`, a Dungeon `SHRINE_CHANCE` 0.2, nem a kezdő / lépcsős /
  bolt / lift szoba; `Dungeon.test_shrine` teszthez; térképen lila). Harc nélküli; a szobor (assets/props/shrine_statue.png: 0x72 dwarf_m kőszínűre festve, talapzaton)
  DialoguePanel-t nyit (`show_trust` = false), egy áldozat: vér (`BLOOD_SHARE` a max életből → `LevelUp.offer_shrine_card`,
  "level_up" csoport), arany (`gold_cost`: 25 + 8 × emelet → legalább ritka tárgy), átok (egy epikus/legendás kártya
  cost-ja `Upgrades.apply`-jal → legalább epikus tárgy).
- Harc (2026-11-22): elit szörnyek `enemies/elite.gd` (`Elite`; `Enemy.elite` tulajdonság-lista, a Room `_add_enemy(..., allow_elite)`
  dönti el, `CHANCE` a `FROM`. emelettől, közös játékban / gyakorláson nem; a tulajdonságok nagy része meglévő EnemyAbilities-képesség,
  saját: swift / brute / vampire). Csapatok: `enemies/monster_teams.gd` (`MonsterTeams.compose`: a szoba szörnyeinek legfeljebb
  `MAX_SHARE`-e csapat a meglévő fajtákból, a többi `EnemyTypes.pick`). Szoba-kihívás: `rooms/room_challenge.gd` (`RoomChallenge`,
  time / hits / untouched_start; teljesítve a `_finish_fight` még egy `_spawn_chest`-et hív). Kombó: `ui/combo_counter.gd`
  (`ComboCounter`, "combo" csoport, a Room `_on_enemy_died` hívja). Teszt: `Room.test_challenge / test_elite`.
- Emeletválasztás (2026-11-22): `world/floor_plan.gd` (`FloorPlan`: `offered_for` (nincs főellenség-emelet előtt, gyakorláson,
  próbatételben, közös játékban), `options` 1-3 terv (`OPTION_WEIGHTS` 1:2:2); ha nincs választás, `fixed_option` (egy rögzített kártya, "fixed": a terv {} lesz) — a lépcső mindig megerősítést kér, `KINDS`, `estimate`), ablak `ui/floor_choice_panel.gd`; a választott terv
  `GameState.floor_plan` ("depth" kulccsal; `FloorPlan.current()`): szobaszám (`room_count`), bolt / szentély kényszer, szörny- és
  ládaszorzó (Dungeon), kedvelt szörnycsalád (`EnemyTypes._pick_weight`), elit-esély ("elite"), csapat-esély ("organized").
  Az ablak térkép (2026-11-27): mostani emelet → lejáratok (ikon: KINDS "icon", `plan_icon`, a CC0 kártyaikonokból) → "?"-ek;
  egérrel rávive jobb oldalt az adatok, kattintás / 1-3 → "Biztosan?" (Igen / Nem). A terv "branches" kulcsa (`branches_after`)
  = a következő lépcső lejáratainak száma; választáskor `remember_branches` → `GameState.next_branches`, az `options` ezt használja.
  Tervek: `docs/tervek.md` — ereklyék (TARTALÉKBAN: a felhasználó maga gondol ki jobbat, ne csináld meg) és emeletötletek.
  Új fajták (2026-11-29; KINDS "from" / "family" / "effects"): "dark" (`Challenge.flag("darkness")` → `DARK_FLOOR`, ládák
  `Room.chest_min_rarity` "rare"), "cursed" (a terv "curse" = egy `FloorPlan.CURSES` átok a Challenge.BANES-ből; a lépcső
  szobájában `chest_min_rarity` "epic" = biztos, sosem üres láda), "labyrinth" (`Dungeon._maze`: `MAZE_CELL`, kis szobák,
  `_maze_links` feszítőfa → `_linked`; zsákutcában láda; a minitérkép a lépcsőt csak bejárva mutatja), "graveyard"
  (`only_family`: csak Élőholtak, `Room._raise_dead`: egyszer feltámadnak), "swarm" (`SWARM_SHARE` eséllyel bogár).
  A fajták hatásai a `FloorPlan.effects()`-ből a `Challenge._effects`-be kerülnek (ezért az EnemyTypes.roll és a Dungeon
  szörny-/csapdaszorzói már próbatétel nélkül is futnak; nélküle 1.0). Díszlet: `rooms/floor_kind_decor.gd` (`FloorKindDecor`:
  csontok, Kenney sírok `EPITAPHS` 15 felirattal, mohafoltok `MossLayer`, Kenney növények); a temető / Rajzás CanvasModulate-tónusa a Dungeonban.
- Eredmény-számlálók (2026-11-27): `Progress.counters` (`add_counter` / `best_counter`; elite_kills, best_combo, room_challenges,
  shrine_offerings), az Achievements "counter" fajtája. Elit-feliratok: "elite_label" csoport, `Elite._declutter` egymás fölé rakja.
  Arany-mérés (2026-11-27): az elit-arany (`GOLD_BASE` + emelet / 2) és a kombó (× (1 + emelet / 12)) a ládák aranya alatt marad.
- Elveszett lapok (2026-11-20): `world/lost_pages.gd` (`LostPages.PAGES`, 10 lap: Vidor bányaírnok naplója, a király
  szálának előzménye — Aurél, az egyezség, a láda, az első harminc). "camp" lapok: a romos ház, a raktár, a kápolna és a
  barakk belsejében (`place_camp`, a Camp hívja); "depth" lapok: ettől az emelettől, emeletenként legfeljebb egy, a
  legkisebb sorszámú, `PAGE_CHANCE` (a Dungeon `place_in_dungeon`, saját RNG a padló magjából). Jelző: npc_quests
  "lost_page_<n>". Felvehető: `LostPages.PagePickup` (izzik, lebeg, szikrázik; a "Pickup" név foglalt). Olvasó:
  `ui/lost_pages_panel.gd` (`LostPagesPanel.show_page`), a J könyv címe mellett "Elveszett lapok (x / 10)" gomb.
  Új lapnál a szöveg ne mondjon ellent a King / Hell lore-nak. Teszt: a belső terek kamerahatára csak ajtón át vált.
- Tábori térkép: `ui/camp_map.gd` (`CampMap`, a táborban "HUD/Minimap", így a Menus M-re nyitja). Betöltéskor egyszer
  lefényképezi a külső világot (SubViewport a tábor World2D-jével, SCALE 0.25, CanvasModulate / játékos / HiddenGrave
  rejtve), a titkos sír tisztását a jobbra lévő erdősávval takarja (`_cover_secret`). Kicsiben jobb alul a játékos körül
  (`SMALL_VIEW_TILES`), nagyban EGY szabadon húzható / görgővel nagyítható térkép (oldalak nincsenek, a felhasználó
  kérése), alul jelmagyarázat (`CampMap.LEGEND`, a színek `*_COLOR`). Helyszínek (`Camp._build_map`) {name, pos, color, does, text, left?};
  új helyszínnél ide kell felvenni. A titkos sírt SOHA ne jelöld (a felhasználó kérése).
- Katonai barakk: `world/barracks.gd` (`Barracks`), a vár tisztásán az úttól balra (`TENT_BASE` (70, 0), kétsávos földút (`_dirt`) a vár útjáig; a Kenney RPG zöld
  sátra 5× nagyítva, zöld hadi zászlók). Belül `INTERIOR` (690, 0, 16×10): Kenney Indoor
  (`assets/shop/kenney_indoor.png`, a kocsma és a bolt is ezt használja) zöld fémpriccsek alvó őrökkel, zöld csíkos vászonfal, pajzsok; asztal, őrök,
  lándzsák. Az asztalfőn Vas Szilárd hadnagy: `world/lieutenant.gd` (kemény, szigorú veterán, nem sebesült; Gáspár
  alatt kezdett, tiszteli; kép: `assets/characters/officer.png`, átszínezett 0x72 knight_m). FEJLESZTÉST NEM AD (a
  felhasználó kérése: elég a 2 fejlődési mód). Küldetései a `Quests.ALL`-ban "giver": "lieutenant" (lt_*, "hard" és új
  "elite" fokozat), ugyanúgy futnak, mint a kocsmárosé; `Quests.ids_of / ready_ids(giver) / GIVERS`; a QuestPanel `giver`
  változója (a barakk "lieutenant"-tal hozza létre). 24 parancs (lt_*; a szintes: 95. és 130. szint, a robot valós görbéje szerint), mindegyik leadása után 2 történet (`Lieutenant.AFTER_STORIES`),
  plusz 3 alap (`STORIES`). Fölötte zöld "?" ha van leadható (csak az első beszélgetés után). J könyv: "Hadnagy" fül
  (`QuestBook.LIEUTENANT_TAB`, az első beszélgetés után; ugyanolyan szűrős lista, mint az Általános, ami most csak a kocsmárosé).
- A hordágyas bejátszás (stretcher_scene) a felhasználó kérésére törölve (2026-11-05); a kórházi hordágy kellék és a doktor
  "ablak melletti ágy" kérdése maradt.
- "!" az NPC-k feje fölött: `world/talk_mark.gd` (`TalkMark.attach(sprite_vagy_tartó, npc_id)`), amíg először nem beszéltél
  vele (`Progress.talked` / `has_talked`: a régi mentésnél a trust / asked is számít; a `DialoguePanel.open` jegyzi fel).
  Bencénél (Thief.ID) szándékosan nincs (az ajtaját nem árulja el). A kocsmárosnak saját !/? jele van, Zoltánnak (árus) nincs.
  Új NPC-nél: a sprite létrehozása után `TalkMark.attach(...)`.
- Bertalan liftszintenkénti történetei: `Engineer.FLOOR_STORIES` (10-80, szintenként 1-3), a táborban a nyitott szintekéi
  (`floor_open`) jönnek, a legmélyebbtől. Emelet-témák a szövegekhez: 1-20 régi kő, 21-40 Káoszkő, 41-80 Fagykő, 81- Vérkő.
- Többjátékos: `network/` — `net_session.gd` (beállítások, fix név: user://player.cfg, kód), `net_lobby.gd` (/root/NetLobby:
  váró, LAN-bejelentés UDP-n (kód + a gazda neve); a csatlakozó listázza a várókat (`browse` → `games`, `join_game`),
  kódot nem kell beírni; ENet, RPC-k, indítás → mindenki a táborba), `net_avatars.gd` (a többiek a táborban
  és a kazamata ugyanazon emeletén; menü alatt is küld). Közös kazamata: a gazda magot sorsol (`GameState.net_seed`), a
  táborban lévők együtt mennek le (`request_descent`), a lépcső mindenkit visz (`request_floor`). Szörnyek:
  `network/net_enemies.gd` — a gazdánál élnek (a legközelebbi játékost üldözik, menü alatt is mennek), a vendégeknél
  bábok (`net_puppet` az enemy.gd-ben, `Room.add_puppet`); a vendég ütését a gazda vonja le; ha a gazda nincs az
  emeleten, a vendég önálló lesz (local_mode). Szintén a NetEnemies-ben (net_event): a felvehetőket a gazda dobja
  (XP-t a felvételkor mindenki megkapja), közös arany (`Player.add_gold`), ládák (a helyükkel azonosítva), a szörnyek
  lövései; halál után néző mód (`Player.become_spectator`, `GameState.net_dead`), amíg valaki él; a lépcsőn mindenki
  bevárja a többieket (`start_waiting`, a pózban "r"; mozgásgombra lelép: `stop_waiting` — a rálépéskor nyomva tartott gomb nem számít,
  csak egy új lenyomás; aki lelépett, de a lépcsőn megállt, újra vár: `Player.wants_to_wait_again`, Stairs). A terem és a tereptárgyak a közös magból, a bolt áruja saját.
  Szinkron részletei: a póz (20 Hz, 1-es csatorna) és a szörny-pillanatkép (20 Hz, tömör PackedFloat32Array, 2-es csatorna)
  sebességet is visz, a fogadó `network/net_smooth.gd`-vel előre számol; az ENet-fojtás ki van kapcsolva (`_no_throttle`).
  Felvehető: a vendég a gazdától kéri ("claim"), a gazda dönti el, ki kapja ("taken") — kettős felvétel nincs. A közös arany
  összegét a gazda vezeti (NetLobby "közös arany", sorszámozott változások). A más emeletre szóló üzeneteket a NetLobby
  megőrzi (`_pending`), amíg az emelet be nem töltődik. A támadások látszata (fegyver, lövedék) a társaknál is lejátszódik
  (`Player.share_effect` → `NetAvatars._on_effect`; ott nem sebez). A lövedék mása nem a szörnyekbe csapódva tűnik el,
  hanem ahol a lövőnél eltűnt (`PlayerArrow.net_id`, "shot_end"; falat és távot magától tudja). Közös játékban a szobák ajtajai nem záródnak be
  (`Room._set_doors_locked`). Élesztés: az elesett társ a halála helyén fekszik (pózban "g" = `Player.net_death_at`);
  mellette 3 mp-ig nyomva tartott E → `NetLobby.send_revive` → az ő gépén `Player.revive_from_net` (fél HP).
  Tárgyátadás: a táska ablakban a táska tárgyát egy társ nevére húzva (`ui/give_slot.gd`, `InventoryScreen._give_from_bag`)
  → `NetLobby.send_item` → nála `NetAvatars._on_item_received` a táskába; ha tele, visszajön (`item_returned`; ha a
  küldőnél sincs hely / épp jelenetet vált, a tábori ládába). A küldő azonnal kiveszi, így nem kettőződik.
  Közös játékban a szintlépés nem nyílik fel magától: alul gomb / L (`ui/level_up.gd`, `GameState.pending_level_ups`);
  a szörnyek kijöhetnek a szobájukból (a főellenség nem); a láda üres-e: a közös magból és a helyéből (mindenkinél ugyanaz).
  Emeletváltáskor (`Dungeon.go_to_floor`) a nyitott ablak bezárul és a szünet feloldódik (menü alatt is jöhet a lépcső).
  Akadás ellen: a szoba szörnyei képkockánként 3-asával kerülnek pályára (`Room._spawn_queue`, a vendég bábjai is), az
  útkereső háló betöltés után épül (`_prebuild_nav`), elfogyott útnál 0,15 mp-enként tervez újra (`Enemy.PATH_RETRY`),
  a pillanatkép 32 szörnyenként külön csomag (`SNAPSHOT_MAX_ENEMIES`, a darabolt csomag wifin könnyen elveszik).
  Teszt: két példány (_host.gd / _client.gd, közös _mp_common.gd). Közös játék alatt `Profiles.multiplayer`: külön mentés profilonként (user://save_mp_<profil>.cfg),
  a gazda a váróban "új kezdés"-t is választhat.
  Menü: `ui/multiplayer_panel.gd`. Teszt: két példány (_host.gd / _client.gd) egyszerre fut.
- Gyakorló pálya (GameState.tutorial): 7 szoba egy sorban (`Dungeon.TUTORIAL_CELLS` / `TUTORIAL_ROOMS`: kezdő, harc + láda,
  csapdák + képesség, bolt + tárgylift, gyakorló üllő (`world/tutorial_anvil.gd`, SmithPanel gyakorló porokkal:
  `GameState.tutorial_dust`, a fejlesztés mindig sikerül), különleges szörnyek, főellenség (gyenge:
  `Room.TUTORIAL_BOSS_HEALTH`)). A vezető: `ui/tutorial_guide.gd` — feladat- és Enteres magyarázó lépések, a következő
  szoba ajtaja zárva, amíg a lecke nincs kész (`Room.set_gate`), sárga nyíl a célra, villogó keret a HUD-on, H = átugrás,
  a játékos nem halhat meg (`Health.cannot_die`). A pálya lépcsője a valódi TÁBORBA visz (GameState.tutorial marad):
  ott a vezető (`setup_camp`, a tábor hozza létre) végigvisz a tábor dolgain (arany, kiképzősátor + vásárlás, láda +
  kivétel, halál és biztonság, kovács, Szörnyek könyve, küldetések, vándorárus, lakók, út a városba, lépcső), a végén
  rövid "kész" ablak (`TutorialManual.FINISH_TEXT`). Nyitott ablak idején a fenti pergamen alatta van: a képernyő
  alján, az ablakok fölött egy sáv mutatja a teendőt röviden (lépésenként "short", ha a lépés saját ablaka ("window")
  van nyitva; különben "csukd be ezt az ablakot"). Homokozó: a gyakorlás tiszta lappal indul (`Progress.begin_tutorial`:
  mint egy új játék, csak a memóriában; a mentés arany/fejlesztés/tárgy/küldetés stb. nem látszik), közben
  `Progress.save_game` / `save_soon` nem ír (a `GameState.tutorial` ÉS a `Progress._in_tutorial` is tiltja; 2026-11-01-ig csak az
  előbbi tiltotta, egy teszt így felülírta Sim mentését), és a főmenübe lépve (`Progress.discard_tutorial_changes`) visszatöltődik a mentés. Szövegek:
  `ui/tutorial_manual.gd` (CHAPTERS a főmenüben, az irányítás a Beállítások fülön is). A karakterek történetét nem
  árulja el. Teszt: robot, ami minden karakterrel végigjátssza a pályát és a tábort (lépésenként elvégzi a feladatot).
- Automatikus frissítés: `ui/updater.gd` (a főmenü teszi be, indításonként egyszer; headless és exportált játékban nem fut).
  GitHub compare API a helyi main-fej és az origin main között; ha a helyi mögötte van: felül az újdonságok, 6 mp múlva
  magától frissít (git-es mappában `git pull --ff-only`, de commitolatlan változásnál csak gombra; git nélküli mappában
  a main ZIP-je, `.update_version` / `.update_manifest`), utána `--headless --import`, és újraindul. Ha a helyi előrébb
  jár (fel nem töltött commit) vagy más ágon van, nem nyúl semmihez. A főmenü jobb alsó sarkában a commit rövid azonosítója.
