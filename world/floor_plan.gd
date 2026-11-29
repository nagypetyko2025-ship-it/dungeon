class_name FloorPlan
## Emeletválasztás: a lépcsőn (Dungeon._go_deeper) a következő emeletre 3 ajánlat közül választhatsz
## (ui/floor_choice_panel.gd). Mind ugyanarra a mélységre visz, de másfajta emelet: fajta (KINDS), a gyakoribb
## szörnycsalád (Bestiary.CATEGORIES), van-e bolt / szentély, a mérete, és becsült szörnyszám. Egyes adatokat nem
## tudsz ("???", HIDE_CHANCE). A választott terv a GameState.floor_plan-ben (a "depth" kulcs mondja meg, melyik
## emeleté); a Dungeon / Room / EnemyTypes / Elite ebből olvas (current()).
## Nincs választás: főellenség- és nagy főellenség-emelet előtt, gyakorláson, próbatételben / történet-futásban,
## közös játékban (ott mindenkinek ugyanaz az emelet kell).

## Hány lejárat közül választhatsz (szerencse): 1 / 2 / 3 ilyen súllyal.
const OPTION_WEIGHTS := [1, 2, 2]
const HIDE_CHANCE := 0.3
## A gyakoribb szörnycsalád típusai ennyiszeres súllyal jönnek.
const CATEGORY_WEIGHT := 4
## A rejthető adatok.
const HIDEABLE: Array[String] = ["category", "shop", "shrine", "size", "monsters"]
## Emeletfajták: id -> {name, text, enemies (szörnyszám-szorzó), chests (ládaesély-szorzó), weight, icon (kártyaikon),
## from (ettől az emelettől), family (csak ha ebből a családból legalább 2 fajta jöhet), effects (Challenge-hatások
## az emelet idejére: Challenge._effects olvassa)}.
const KINDS := {
	"normal": {"name": "Átlagos emelet", "text": "Semmi különös.", "enemies": 1.0, "chests": 1.0, "weight": 4,
		"icon": "w_sword001"},
	"treasure": {"name": "Kincses emelet", "text": "Több láda, kevesebb szörny.", "enemies": 0.8, "chests": 1.8, "weight": 2,
		"icon": "i_chest01"},
	"elite": {"name": "Elit emelet", "text": "Sokkal több elit szörny.", "enemies": 1.0, "chests": 1.0, "weight": 2,
		"icon": "s_buff01"},
	"horde": {"name": "Horda", "text": "Sok szörny, sok tapasztalat.", "enemies": 1.4, "chests": 1.1, "weight": 2,
		"icon": "w_axe001"},
	"quiet": {"name": "Csendes emelet", "text": "Kevés szörny, kevés zsákmány.", "enemies": 0.65, "chests": 0.6, "weight": 2,
		"icon": "s_shadow01"},
	"organized": {"name": "Szervezett emelet", "text": "A szörnyek gyakran csapatban harcolnak.", "enemies": 1.0, "chests": 1.0,
		"weight": 1, "icon": "s_buff09"},
	"dark": {"name": "Sötét emelet", "text": "Kialudtak a fáklyák: alig látsz. Több láda, és ha tárgy van bennük, legalább ritka.",
		"enemies": 1.0, "chests": 1.4, "weight": 2, "icon": "s_light03", "from": 5, "effects": {"darkness": 1}},
	"cursed": {"name": "Átkozott emelet", "text": "Egy átok ül az emeleten az aljáig (megérkezéskor tudod meg, melyik). "
		+ "A lépcső szobájában egy biztos, legalább epikus tárgy.", "enemies": 1.0, "chests": 1.0, "weight": 2,
		"icon": "s_shadow16", "from": 8},
	"labyrinth": {"name": "Labirintus", "text": "Sok kicsi szoba, zsákutcák; a térkép nem mutatja a lépcsőt. A zsákutcák végén láda.",
		"enemies": 0.6, "chests": 1.0, "weight": 2, "icon": "i_map", "from": 4},
	"graveyard": {"name": "Elátkozott temető", "text": "Csak élőholtak, kicsit szívósabbak, és egyszer feltámadnak. Csontok, sírok.",
		"enemies": 1.0, "chests": 1.0, "weight": 2, "icon": "e_bones02", "from": 4, "family": "Élőholtak",
		"effects": {"enemy_health": 1.2}},
	"swarm": {"name": "Rajzás", "text": "Benőtte a moha és a gaz; bogarak rajzanak mindenfelé (más szörny is akad, de kevés).",
		"enemies": 1.25, "chests": 1.0, "weight": 2, "icon": "i_scorpionclaw", "from": 3, "family": "Bogarak",
		"effects": {"enemy_health": 0.85}},
}
## Az Átkozott emelet lehetséges átkai (Challenge.BANES; csak azok, amelyek emeletenként is hatnak).
const CURSES: Array[String] = ["hordes", "stubborn", "bloodthirst", "swift", "dull_mind", "lean", "watered", "traps",
	"from_below", "darkness", "drought"]
## A Rajzásban szörnyenként ekkora eséllyel biztosan bogár jön (a többi vegyes); a temetőben mindig a család.
const SWARM_SHARE := 0.75
const SIZE_NAMES := {-2: "kicsi", 0: "közepes", 2: "nagy"}
## A térkép ikonjai ("496 pixel art icons", CC0, assets/cards/icons): a rögzített (főellenség) és a mostani emelet.
const BOSS_ICON := "e_bones03"
const FIXED_ICON := "i_key01"
const HERE_ICON := "i_torch01"


static func icon(name: String) -> Texture2D:
	return ResourceWarmer.fetch("res://assets/cards/icons/%s.png" % name) as Texture2D


## Egy terv ikonja a térképen.
static func plan_icon(plan: Dictionary) -> Texture2D:
	if plan.get("fixed", false):
		return icon(BOSS_ICON if plan.get("boss", false) else FIXED_ICON)
	return icon(String(KINDS[plan["kind"]]["icon"]))


## A `at_depth` emelet lépcsőjén hány lejárat lesz: 0 = nincs választás (rögzített kártya).
static func branches_after(at_depth: int, tree: SceneTree) -> int:
	return _option_count() if offered_for(at_depth + 1, tree) else 0


## A választott terv után: a következő lépcső lejáratainak száma már a térképen látszott, ez marad.
static func remember_branches(plan: Dictionary) -> void:
	GameState.next_branches = {"depth": int(plan["depth"]), "count": int(plan.get("branches", 0))}


static func current() -> Dictionary:
	var plan := GameState.floor_plan
	return plan if int(plan.get("depth", -1)) == GameState.depth and not GameState.hell else {}


static func kind() -> String:
	return String(current().get("kind", "normal"))


static func kind_value(key: String) -> float:
	return float(KINDS[kind()][key])


static func category() -> String:
	return String(current().get("category", ""))


## Az emelet fajtájának hatásai (+ az Átkozott emelet átka), a Challenge-hatások mellé.
static func effects() -> Dictionary:
	var plan := current()
	if plan.is_empty():
		return {}
	var result: Dictionary = (KINDS[kind()].get("effects", {}) as Dictionary).duplicate()
	var curse := String(plan.get("curse", ""))
	if not curse.is_empty():
		for key: String in Challenge.BANES[curse]["effects"]:
			result[key] = Challenge.BANES[curse]["effects"][key]
	return result


## Ebből a családból jöjjön a következő szörny (EnemyTypes.pick): temető mindig, Rajzás SWARM_SHARE eséllyel.
static func only_family() -> Array:
	var id := kind()
	if id == "graveyard" or (id == "swarm" and randf() < SWARM_SHARE):
		return category_types(String(KINDS[id]["family"]))
	return []

## Van-e választás a `next_depth` emeletre.
static func offered_for(next_depth: int, tree: SceneTree) -> bool:
	if GameState.tutorial or Challenge.active() or NetLobby.is_playing(tree) or GameState.hell:
		return false
	if next_depth % 3 == 0 or next_depth >= Hell.DEPTH:
		return false
	return not next_depth in [20, 40, 60, 80]


## Ha nincs választás (főellenség előtt, próbatételben): egyetlen, rögzített kártya, hogy tudd, hová mész.
static func fixed_option(next_depth: int, tree: SceneTree) -> Dictionary:
	var name := "Következő emelet"
	var text := "Csak ez az egy út vezet lefelé."
	if Challenge.active():
		name = "A próbatétel következő emelete"
		text = "A régi tárnák mélyebbre vezetnek."
	elif next_depth >= Hell.DEPTH:
		name = "A mélység alja"
		text = "Valami ősi és hatalmas vár odalent."
	elif next_depth in [20, 40, 60, 80]:
		name = "Nagy főellenség"
		text = "Lent egy nagy főellenség terme vár. Nincs más út."
	elif next_depth % 3 == 0:
		name = "Főellenség emelete"
		text = "Lent egy főellenség vár. Nincs más út."
	return {"depth": next_depth, "fixed": true, "boss": name != "Következő emelet" and not Challenge.active(),
		"name": name, "text": text, "branches": branches_after(next_depth, tree)}


static func options(next_depth: int, tree: SceneTree) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var kinds_used: Array[String] = []
	# Ha az előző térképen már látszott, hány lejárat lesz itt, annyi lesz.
	var count := _option_count()
	if int(GameState.next_branches.get("depth", -1)) == next_depth - 1 and int(GameState.next_branches.get("count", 0)) > 0:
		count = int(GameState.next_branches["count"])
	for i in count:
		var plan := {"depth": next_depth, "seed": randi(), "branches": branches_after(next_depth, tree)}
		plan["kind"] = _pick_kind(kinds_used, next_depth)
		kinds_used.append(String(plan["kind"]))
		var categories := _categories(next_depth)
		plan["category"] = categories.pick_random() if not categories.is_empty() and randf() < 0.75 else ""
		var family := String(KINDS[plan["kind"]].get("family", ""))
		if not family.is_empty():
			plan["category"] = family
		if plan["kind"] == "cursed":
			plan["curse"] = CURSES.pick_random()
		plan["shop"] = randf() < 0.6
		plan["shrine"] = randf() < 0.2
		plan["size"] = [-2, 0, 0, 2].pick_random()
		var hidden: Array[String] = []
		for field in HIDEABLE:
			if randf() < HIDE_CHANCE:
				hidden.append(field)
		plan["hidden"] = hidden
		list.append(plan)
	return list


static func _option_count() -> int:
	var ticket := randi_range(1, 5)
	for i in OPTION_WEIGHTS.size():
		ticket -= int(OPTION_WEIGHTS[i])
		if ticket <= 0:
			return i + 1
	return OPTION_WEIGHTS.size()


static func _pick_kind(used: Array[String], at_depth: int) -> String:
	var total := 0
	for id: String in KINDS:
		if _kind_allowed(id, used, at_depth):
			total += int(KINDS[id]["weight"])
	var ticket := randi_range(1, total)
	for id: String in KINDS:
		if not _kind_allowed(id, used, at_depth):
			continue
		ticket -= int(KINDS[id]["weight"])
		if ticket <= 0:
			return id
	return "normal"


static func _kind_allowed(id: String, used: Array[String], at_depth: int) -> bool:
	var entry: Dictionary = KINDS[id]
	if used.has(id) and id != "normal":
		return false
	if at_depth < int(entry.get("from", 1)):
		return false
	var family := String(entry.get("family", ""))
	return family.is_empty() or _categories(at_depth).has(family)


## A szörnycsaládok, amelyekből legalább 2 fajta jöhet ezen az emeleten.
static func _categories(at_depth: int) -> Array[String]:
	var result: Array[String] = []
	for entry: Array in Bestiary.CATEGORIES:
		var count := 0
		for type in EnemyTypes.TYPES:
			if (entry[1] as Array).has(type["name"]) and int(type["min_depth"]) <= at_depth \
					and int(type.get("max_depth", 9999)) >= at_depth:
				count += 1
		if count >= 2:
			result.append(String(entry[0]))
	return result


## A család típusai (EnemyTypes.pick súlyozza őket).
static func category_types(name: String) -> Array:
	for entry: Array in Bestiary.CATEGORIES:
		if entry[0] == name:
			return entry[1]
	return []


## Hány szoba lesz (a Dungeon is ezt használja).
static func room_count(at_depth: int, base: int, maximum: int, size: int) -> int:
	return maxi(4, mini(base + at_depth - 1, maximum) + size)


## Becsült szörnyszám (tól-ig).
static func estimate(plan: Dictionary) -> Vector2i:
	var at_depth := int(plan["depth"])
	var rooms := room_count(at_depth, 6, 12, int(plan["size"]))
	var fight_rooms := rooms - 1 - (1 if plan["shop"] else 0) - (1 if plan["shrine"] else 0)
	var per_room := 2 + rooms / 6 + at_depth - 1
	if at_depth >= 21:
		per_room = mini(per_room + 7, 20)
	elif at_depth >= 5:
		per_room = mini(per_room + 3, 14)
	else:
		per_room = mini(per_room, 8)
	var total := fight_rooms * per_room * float(KINDS[plan["kind"]]["enemies"])
	return Vector2i(roundi(total * 0.8 / 5.0) * 5, maxi(5, roundi(total * 1.2 / 5.0) * 5))
