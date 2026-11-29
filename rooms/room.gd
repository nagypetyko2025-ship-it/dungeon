class_name Room
extends Node2D
## Egy szoba a dungeonban. A padlót és a falakat a Dungeon rajzolja ki;
## a szoba felel az ajtókért, az oszlopokért, a csapdákért, az ellenségekért
## és a lépcsőért. Belépéskor bezárja az ajtókat és ellenségeket spawnol;
## ha mind meghalt, kinyitja az ajtókat és `cleared`-et jelez.

signal cleared
signal stairs_used
## A játékos nekiment a bolt bejáratának.
signal shop_entered(return_position: Vector2)
## Főellenség-harc kezdete / vége (a Dungeon a HUD-ot és a zenét intézi).
signal boss_fight_started(boss: Node2D)
signal boss_defeated(boss: Node2D)
## Hadgyakorlat (lord "drill", lásd Drill): új hullám indult.
signal wave_started(wave: int)

const TILE := 32
## Teszthez: minden harci szobában kihívás / minden szörny elit.
static var test_challenge := false
static var test_elite := false
const MIN_SPAWN_DISTANCE := 200.0
const MAX_PILLAR_GROUPS := 2
## Csapdák ennyi csempénél nem lehetnek közelebb az ajtókhoz.
const TRAP_DOOR_DISTANCE := 3
## Harc közben ilyen gyakran ellenőrzi, hogy minden ellenség a szobában van-e.
const CHECK_INTERVAL := 0.5
## A bolt bal szélének távolsága a cella közepétől (csempében).
const SHOP_OFFSET := 3
## A tárgylift jobb oldali csempéje ennyivel van a középső oszloptól balra.
const LIFT_OFFSET := 2
const ITEM_LIFT := preload("res://rooms/obstacles/item_lift.gd")
## Az osztódáskor keletkező ellenségek ennyire kerülnek a szülőtől.
const SPLIT_SPREAD := 18.0
## A főellenség-terem mögötti fülke mélysége (csempe); a végén a lépcső.
const ALCOVE_DEPTH := 3
## Főellenség jutalma: arany (+ emeletenként), és egy legalább ilyen ritka tárgy.
const BOSS_GOLD := 40
const BOSS_GOLD_PER_DEPTH := 10
const BOSS_ITEM_MIN_RARITY := "epic"
## A gyakorló pálya főellenségének élete.
const TUTORIAL_BOSS_HEALTH := 50
const COIN := preload("res://pickups/coin.tscn")
const WEREWOLF := preload("res://enemies/werewolf_boss.gd")
const CHAOS_LORD := preload("res://enemies/chaos_lord_boss.gd")
const ANCIENT_ENGINE := preload("res://enemies/ancient_engine_boss.gd")
const HELL_GATE := preload("res://enemies/hell_gate_boss.gd")
const LUCIFER := preload("res://enemies/lucifer_boss.gd")
## A nagy főellenség (Vérfarkas, 20. emelet) jutalma: sok arany és két tárgy.
const FINAL_BOSS_GOLD := 400
## A Káosz Uráé (40. emelet) még több arany (és szintén két tárgy).
const CHAOS_LORD_GOLD := 2500
const ITEM_DROP := preload("res://pickups/item_drop.tscn")

@export var enemy_scene: PackedScene
@export var pillar_scene: PackedScene
@export var trap_scene: PackedScene
@export var stairs_scene: PackedScene
@export var chest_scene: PackedScene
@export var shop_scene: PackedScene
@export var boss_scene: PackedScene

# Ezeket a Dungeon állítja be, mielőtt a szoba a fába kerül.
## A rácscella közepe (csempe-koordináta). A folyosók ennek sora/oszlopa mentén futnak.
var anchor := Vector2i.ZERO
## A szoba padlója csempe-koordinátákban.
var rect := Rect2i()
## Melyik irányokban van szomszédos szoba.
var connections: Array[Vector2i] = []
var enemy_count := 0
## Gyakorló pálya: ezek a szörnyek jönnek (sorban, körbe) a véletlenszerűek helyett.
var forced_enemies: Array[String] = []
var trap_count := 0
var depth := 1
var has_stairs := false
## Elátkozott temető: a feltámadt szörnyek színe.
const RISEN_TINT := Color(0.7, 0.95, 0.75)
var has_chest := false
## A szoba ládáinak legkisebb tárgy-ritkasága (Chest.min_rarity; a választott emelet fajtája adja).
var chest_min_rarity := ""
## Bolt van a szoba északi falában (ilyenkor nincs harc a szobában).
var has_shop := false
## A 10. emelet liftszobája (Bertalan, a mérnök; lásd LiftRoom): nincs benne szörny, csapda, láda.
var has_lift_room := false
## Szentély (Shrine): harc nélküli szoba, középen szobor; áldozatért kártya / tárgy / átok + jutalom.
var has_shrine := false
## A lift helye a szoba közepéhez képest (csempében; a nagy főellenség emeletén a kezdőszoba bal oldala).
var lift_offset := Vector2i.ZERO
## Járt-e már itt a játékos (a térképhez).
var visited := false
## Főellenség-terem: a lépcső a fülkében van (lcove_dir irányban), rács mögött.
var has_boss := false
## Hol kel fel Azazel (a terem közepéhez képest; start_lucifer állítja).
var _lucifer_at := Vector2.ZERO
## Ennyi elesett királyi őr csontváza fekszik a szobában (a 20. emeleten: Gáspár emberei).
var fallen_guards := 0
## A pokol útján: ennyi elesett harcos (csontváz, mellette a fegyvere: balta, buzogány, lándzsa, íj...),
## és körülöttük sok szétszórt csont és koponya (lásd RoomDecor._place_fallen_warriors).
var fallen_warriors := 0
## A nagy főellenség terme (20. emelet: Vérfarkas, 40. emelet: a Káosz Ura): nincs fülke és lépcső,
## győzelem után a portálon át a táborba mehetsz (vége a futásnak), vagy a lépcsőn tovább.
var final_boss := false
## Melyik nagy főellenség vár itt: "werewolf" (20. emelet), "chaos" (a Káosz Ura, 40. emelet), "engine" (60.) vagy "gate" (80.)
## (az Ősgépezet, 60. emelet).
var lord := "werewolf"
## Különleges szoba (SpecialRoom): "" (nincs), "library", "prison", "frozen". A Dungeon sorsolja.
var special := ""
var _special: SpecialRoom
## A tárgylift jobb oldali csempéjének x-e (csak a bolt szobájában; a fáklyák kikerülik).
var lift_x := -99999
## A szoba lépcsője (ha van): a harc végéig rács van rajta.
var _stairs: Node2D
var alcove_dir := Vector2i.ZERO

var _fought := false
var _cleared := false
var _alive_enemies: Array[Node2D] = []
## A még pályára nem került (megjelenésre váró) szörnyek: képkockánként csak SPAWNS_PER_FRAME jön be,
## mert a mély emeleteken egyszerre 14-20 szörny (a vendégnél a bábjaik) egy pillanatra megakasztotta
## a játékot. A harc szempontjából már élnek (benne vannak az _alive_enemies-ben).
var _spawn_queue: Array[Node2D] = []
const SPAWNS_PER_FRAME := 3
var _player: Node2D
var _check_left := 0.0
## Ha nem üres: a véletlen szörnyhelyek csak ezekre a csempékre eshetnek (a gyakorlótér szabálytalan padlója).
var allowed_cells := {}
## Hadgyakorlat: a szünet állomása (sátor + kar, DrillArena.Station).
var _station: Node2D
## Szoba-kihívás a harc idejére (RoomChallenge; teljesítve jutalomláda az alap mellé).
var _challenge: RoomChallenge
## Hadgyakorlat: az aktuális hullám (0 = még nem kezdődött), és hogy épp szünet van-e két hullám közt.
var _wave := 0
var _wave_pending := false
## Foglalt csempék (oszlop, csapda, lépcső), hogy ne kerüljön semmi egymásra.
var _used_tiles := {}
var _doors: Array[Door] = []
var _gate: Door

@onready var _pillars: Node2D = $Pillars
@onready var _traps: Node2D = $Traps
@onready var _enemies: Node2D = $Enemies


## Egy csempe közepének világ-koordinátája.
static func tile_center(tile: Vector2i) -> Vector2:
	return Vector2(tile) * TILE + Vector2(TILE, TILE) / 2.0


func _ready() -> void:
	position = tile_center(anchor)
	_used_tiles[anchor] = true
	if has_stairs:
		_stairs = _add_at_tile(stairs_scene, _traps, anchor)
		_stairs.connect("used", stairs_used.emit)
		# Rács a lépcsőn, amíg a szoba szörnyei élnek.
		if enemy_count > 0:
			_stairs.call("set_locked", true)
	if has_shop:
		_place_shop()
	if has_lift_room:
		_place_lift_room()
	if has_shrine:
		var shrine := Shrine.new()
		shrine.depth = depth
		shrine.position = Vector2.ZERO
		add_child(shrine)
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				_used_tiles[anchor + Vector2i(dx, dy)] = true
	if has_boss and not final_boss:
		_create_alcove()
	_create_doors()
	_create_trigger()
	_place_pillars()
	_place_traps()
	if not special.is_empty():
		_special = SpecialRoom.new()
		_special.room = self
		add_child(_special)
	# A gyakorlótér (DrillArena) a szabad ég alatt van: se fáklya, se pókháló.
	if lord != "drill":
		var decor := RoomDecor.new()
		decor.room = self
		add_child(decor)


func _to_local_pos(tile: Vector2i) -> Vector2:
	return tile_center(tile) - position


## Van-e nyílás a falon ebben az irányban (folyosó vagy a főellenség-fülke).
func has_opening(dir: Vector2i) -> bool:
	return connections.has(dir) or (has_boss and alcove_dir == dir)


## A fülke csempéi: [a rács helye (3 csempe), a lépcső csempéje].
func _alcove_tiles() -> Array:
	var gate: Array[Vector2i] = []
	var stairs := Vector2i.ZERO
	for i in range(-1, 2):
		match alcove_dir:
			Vector2i.UP: gate.append(Vector2i(anchor.x + i, rect.position.y - 1))
			Vector2i.DOWN: gate.append(Vector2i(anchor.x + i, rect.end.y))
			Vector2i.LEFT: gate.append(Vector2i(rect.position.x - 1, anchor.y + i))
			Vector2i.RIGHT: gate.append(Vector2i(rect.end.x, anchor.y + i))
	match alcove_dir:
		Vector2i.UP: stairs = Vector2i(anchor.x, rect.position.y - ALCOVE_DEPTH)
		Vector2i.DOWN: stairs = Vector2i(anchor.x, rect.end.y + ALCOVE_DEPTH - 1)
		Vector2i.LEFT: stairs = Vector2i(rect.position.x - ALCOVE_DEPTH, anchor.y)
		Vector2i.RIGHT: stairs = Vector2i(rect.end.x + ALCOVE_DEPTH - 1, anchor.y)
	return [gate, stairs]


## A főellenség mögötti fülke: lépcső a végén, lezárt rács a száján.
func _create_alcove() -> void:
	var tiles := _alcove_tiles()
	_add_at_tile(stairs_scene, _traps, tiles[1]).connect("used", stairs_used.emit)
	_gate = Door.new()
	$Doors.add_child(_gate)
	var points: Array[Vector2] = []
	for tile: Vector2i in tiles[0]:
		points.append(_to_local_pos(tile))
	_gate.setup(points, TILE)
	_gate.set_blocked(true)


# A berendezéshez (RoomDecor) használt segédek.
func local_pos(tile: Vector2i) -> Vector2:
	return _to_local_pos(tile)


func is_tile_used(tile: Vector2i) -> bool:
	return _used_tiles.has(tile)


func mark_tile_used(tile: Vector2i) -> void:
	_used_tiles[tile] = true


func is_away_from_doors(tile: Vector2i) -> bool:
	return _is_away_from_doors(tile)


## Kitakarítottnak számít-e (a térképhez): harc nélküli szoba mindig az.
func is_cleared() -> bool:
	return enemy_count <= 0 or _cleared


## Visszatérés a pihenőből (lásd Dungeon.break_snapshot): a már kitisztított szoba harc nélkül áll
## vissza, nyitott lépcsővel (a főellenség termében is). `with_chest`: a ládája még nem volt kinyitva.
func restore_cleared(with_chest: bool) -> void:
	visited = true
	_fought = true
	_cleared = true
	if is_instance_valid(_stairs) and _stairs.call("is_locked"):
		_stairs.call("set_locked", false)
	if has_boss and not final_boss:
		if is_instance_valid(_gate):
			_gate.set_blocked(false)
		elif alcove_dir == Vector2i.ZERO:
			_add_at_tile.call_deferred(stairs_scene, _traps, anchor)
			_connect_center_stairs.call_deferred()
	if with_chest:
		_spawn_chest.call_deferred()


## Áll-e a szobában ki nem nyitott láda (a harc végén jelent meg).
func has_closed_chest() -> bool:
	for child in _pillars.get_children():
		if child.scene_file_path == chest_scene.resource_path and not bool(child.get("_opened")):
			return true
	return false


## A bolt az északi falba kerül, a középső folyosótól jobbra (két csempe széles),
## így akkor sem takar el ajtót, ha felfelé is van folyosó.
func _place_shop() -> void:
	var left_tile := Vector2i(anchor.x + SHOP_OFFSET, rect.position.y)
	var shop: Node2D = shop_scene.instantiate()
	shop.position = Vector2(left_tile.x + 1, left_tile.y) * TILE - position
	add_child(shop)
	shop.connect("entered", shop_entered.emit)
	for dx in 2:
		for dy in 2:
			_used_tiles[left_tile + Vector2i(dx, dy)] = true
	# A bolt előtti hely (ide jössz ki a boltból) is szabad marad: se oszlop, se csapda.
	for dx in range(-1, 3):
		for dy in range(2, 5):
			_used_tiles[left_tile + Vector2i(dx, dy)] = true
	_place_item_lift()


## A liftszoba: a fülke a hátsó fal előtt, a szoba közepén; körülötte nem lesz oszlop.
func _place_lift_room() -> void:
	# A lift a szoba közepén áll (a bakállvány magasra nyúlik: fölötte is szabadon marad a hely).
	var center := anchor + lift_offset
	var lift_room := LiftRoom.new()
	lift_room.position = tile_center(center) - position
	add_child(lift_room)
	for dx in range(-3, 4):
		for dy in range(-4, 3):
			_used_tiles[center + Vector2i(dx, dy)] = true


## Tárgylift ugyanebben a falban, a középső folyosó bal oldalán (két csempe széles,
## mellette a kar): ezzel lehet egy tárgyat felküldeni a táborba.
func _place_item_lift() -> void:
	var right_tile := Vector2i(anchor.x - LIFT_OFFSET, rect.position.y)
	lift_x = right_tile.x
	var lift: Node2D = ITEM_LIFT.new()
	lift.position = Vector2(right_tile.x, right_tile.y) * TILE - position
	add_child(lift)
	for dx in range(-2, 1):
		for dy in 2:
			_used_tiles[right_tile + Vector2i(dx, dy)] = true


func _add_at_tile(scene: PackedScene, parent: Node, tile: Vector2i) -> Node2D:
	var node: Node2D = scene.instantiate()
	node.position = _to_local_pos(tile)
	parent.add_child(node)
	_used_tiles[tile] = true
	return node


## Ajtó minden folyosó szájánál, közvetlenül a szoba padlóján kívül.
func _create_doors() -> void:
	for dir in connections:
		var tiles: Array[Vector2i] = []
		for i in range(-1, 2):
			match dir:
				Vector2i.LEFT: tiles.append(Vector2i(rect.position.x - 1, anchor.y + i))
				Vector2i.RIGHT: tiles.append(Vector2i(rect.end.x, anchor.y + i))
				Vector2i.UP: tiles.append(Vector2i(anchor.x + i, rect.position.y - 1))
				Vector2i.DOWN: tiles.append(Vector2i(anchor.x + i, rect.end.y))
		var door := Door.new()
		$Doors.add_child(door)
		var points: Array[Vector2] = []
		for tile in tiles:
			points.append(_to_local_pos(tile))
		door.setup(points, TILE)
		door.set_blocked(false)
		_doors.append(door)


## A belépést érzékelő terület: a padló egy csempével beljebb,
## így az ajtó biztosan nem a játékosra záródik.
func _create_trigger() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitorable = false
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(rect.size - Vector2i(2, 2)) * TILE
	shape.shape = rectangle
	area.position = (Vector2(rect.position) + Vector2(rect.size) / 2.0) * TILE - position
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_trigger_body_entered)


## Oszlopok tükrözve a cella középpontjára; a középső sor és oszlop
## szabadon marad, hogy minden ajtó elérhető legyen.
func _place_pillars() -> void:
	if has_boss or lord == "drill":
		return  # a főellenség-terem és a gyakorlótér nyitott aréna
	var inner := rect.grow(-2)
	for i in randi_range(0, MAX_PILLAR_GROUPS):
		var offset := Vector2i(randi_range(3, 5), randi_range(2, 3))
		for mirror in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var tile: Vector2i = anchor + offset * mirror
			if inner.has_point(tile) and not _used_tiles.has(tile):
				var pillar := _add_at_tile(pillar_scene, _pillars, tile)
				DungeonTheme.retheme(pillar.get_node("Sprite2D"), depth)


func _place_traps() -> void:
	var inner := rect.grow(-1)
	for i in trap_count:
		for attempt in 20:
			var tile := Vector2i(
				randi_range(inner.position.x, inner.end.x - 1),
				randi_range(inner.position.y, inner.end.y - 1))
			if _is_free(tile) and _is_away_from_doors(tile):
				_add_at_tile(trap_scene, _traps, tile)
				break


func _is_free(tile: Vector2i) -> bool:
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if _used_tiles.has(tile + Vector2i(dx, dy)):
				return false
	return true


func _is_away_from_doors(tile: Vector2i) -> bool:
	for door in _doors:
		for point in door.points:
			if tile_center(tile).distance_to(point + position) < TRAP_DOOR_DISTANCE * TILE:
				return false
	return true


func _on_trigger_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	visited = true
	if _fought or enemy_count <= 0:
		return
	# Közös játékban (vendégként) a gazda indítja a harcot, a szörnyek tőle jönnek (NetEnemies).
	var net := NetEnemies.active(get_tree())
	if net != null and net.request_room(self, body.global_position):
		return
	_begin_fight(body.global_position, body)


## Közös játék, gazda: egy vendég lépett be ebbe a szobába (nálunk is itt kezdődik a harc).
func remote_enter(at: Vector2) -> void:
	visited = true
	if _fought or enemy_count <= 0:
		return
	_begin_fight(at, null)


func _begin_fight(at: Vector2, body: Node2D) -> void:
	_fought = true
	_player = body
	_set_doors_locked(true)
	if has_boss:
		_spawn_boss()
		return
	if lord == "drill":
		# A gyakorlótéren rögtön kezdődik: egy pillanat a felkészülésre, aztán jön az első hullám.
		_wave_pending = true
		FloatingText.spawn(self, global_position + Vector2(0, -60), "Készülj!", Color(1, 0.85, 0.4), 26)
		await get_tree().create_timer(Drill.START_DELAY, false).timeout
		_wave_pending = false
		if is_inside_tree():
			_next_wave()
		return
	if _special != null and _special.begin_fight():
		return
	var taken := {}
	# A szörnyek egy része néha csapat (MonsterTeams), a többi véletlen; néhányuk elit (Elite).
	var composition: Array = MonsterTeams.compose(depth, enemy_count) if forced_enemies.is_empty() else ["", []]
	if not String(composition[0]).is_empty():
		FloatingText.spawn(self, global_position + Vector2(0, -70), "Csapat: " + String(composition[0]), Color(1, 0.7, 0.4), 20)
	for i in enemy_count:
		if not forced_enemies.is_empty():
			_add_enemy(EnemyTypes.by_name(forced_enemies[i % forced_enemies.size()]), _random_spawn_point(at, taken), taken)
		else:
			_add_enemy(composition[1][i], _random_spawn_point(at, taken), taken, true)
	if RoomChallenge.eligible(self) and (randf() < RoomChallenge.CHANCE or test_challenge):
		_challenge = RoomChallenge.new()
		_challenge.kind = ["time", "hits", "untouched_start"].pick_random()
		_challenge.enemy_count = enemy_count
		add_child(_challenge)


## Közös játék, vendég: a gazda egy szörnye itt jelent meg (báb; lásd NetEnemies).
func add_puppet(type_name: String, at: Vector2, stats: Dictionary, id: int, boss_kind: String) -> Node2D:
	if not _fought:
		_fought = true
		visited = true
		_set_doors_locked(true)
	var enemy: Node2D = boss_scene.instantiate() if boss_kind != "" else enemy_scene.instantiate()
	enemy.set("net_id", id)
	enemy.set("net_puppet", true)
	if boss_kind == "werewolf":
		enemy.set_script(WEREWOLF)
		enemy.set("net_id", id)
		enemy.set("net_puppet", true)
		enemy.call("setup_werewolf", depth)
		enemy.connect("final_died", _on_enemy_died.bind(enemy))
	elif boss_kind == "chaos":
		enemy.set_script(CHAOS_LORD)
		enemy.set("net_id", id)
		enemy.set("net_puppet", true)
		enemy.call("setup_chaos", depth)
		enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	elif boss_kind == "engine":
		enemy.set_script(ANCIENT_ENGINE)
		enemy.set("net_id", id)
		enemy.set("net_puppet", true)
		enemy.call("setup_engine", depth)
		enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	elif boss_kind == "lucifer":
		enemy.set_script(LUCIFER)
		enemy.set("net_id", id)
		enemy.set("net_puppet", true)
		enemy.call("setup_lucifer", depth)
		enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	elif boss_kind == "gate":
		enemy.set_script(HELL_GATE)
		enemy.set("net_id", id)
		enemy.set("net_puppet", true)
		enemy.call("setup_gate", depth)
		enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	elif boss_kind != "":
		enemy.call("setup_boss", depth)
		enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	else:
		enemy.call("setup", EnemyTypes.by_name(type_name), depth)
		enemy.set("stats", stats)
		enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	enemy.position = at
	_alive_enemies.append(enemy)
	if boss_kind != "":
		_enemies.add_child.call_deferred(enemy)
		Audio.play("boss_roar")
		boss_fight_started.emit(enemy)
	else:
		_queue_spawn(enemy)
	return enemy


## A pokol trónterme: a Azazellel folytatott beszélgetés hatodik opciója indítja a harcot (Hell.Throne).
func start_lucifer(at: Vector2, body: Node2D) -> void:
	has_boss = true
	final_boss = true
	lord = "lucifer"
	enemy_count = 1
	_lucifer_at = at
	_begin_fight(body.global_position if is_instance_valid(body) else global_position, body)


## A főellenség a terem fülke felőli felén jelenik meg (a lépcső "mögötte" van).
func _spawn_boss() -> void:
	var net := NetEnemies.active(get_tree())
	if net != null and net.is_client_mode():
		return
	var boss = boss_scene.instantiate()
	if final_boss and LakeCrypt.is_story_lord(lord):
		# A történet-futás főellensége (a Kopogó: Knocking, a Tófenék Ura: LakeCrypt): a terem túlsó felén vár.
		boss.setup_boss(depth, LakeCrypt.story_boss(lord))
		boss.position = Vector2(rect.size.x * 0.25, 0) * TILE
		boss.get_node("Health").died.connect(_on_enemy_died.bind(boss))
	elif final_boss and lord == "lucifer":
		# Azazel ott kel fel, ahol a trónja előtt állt (Hell.Throne).
		boss.set_script(LUCIFER)
		boss.setup_lucifer(depth)
		boss.position = _lucifer_at
		boss.get_node("Health").died.connect(_on_enemy_died.bind(boss))
	elif final_boss and lord == "gate":
		# A Pokolkapu Őre is a terem túlsó (keleti) felén vár.
		boss.set_script(HELL_GATE)
		boss.setup_gate(depth)
		boss.position = Vector2(rect.size.x * 0.25, 0) * TILE
		boss.get_node("Health").died.connect(_on_enemy_died.bind(boss))
	elif final_boss and lord == "engine":
		# Az Ősgépezet is a terem túlsó (keleti) felén vár.
		boss.set_script(ANCIENT_ENGINE)
		boss.setup_engine(depth)
		boss.position = Vector2(rect.size.x * 0.25, 0) * TILE
		boss.get_node("Health").died.connect(_on_enemy_died.bind(boss))
	elif final_boss and lord == "chaos":
		# A Káosz Ura is a terem túlsó (keleti) felén vár.
		boss.set_script(CHAOS_LORD)
		boss.setup_chaos(depth)
		boss.position = Vector2(rect.size.x * 0.25, 0) * TILE
		boss.get_node("Health").died.connect(_on_enemy_died.bind(boss))
	elif final_boss:
		# A Vérfarkas a terem közepén vár (ott változik át, amikor a játékos rálát); csak az igazi halála számít.
		boss.set_script(WEREWOLF)
		boss.setup_werewolf(depth)
		boss.position = tile_center(anchor) - position
		boss.connect("final_died", _on_enemy_died.bind(boss))
	else:
		boss.setup_boss(depth)
		# A gyakorló pálya főellensége ugyanúgy mozog és támad, csak hamar elfogy az élete.
		if GameState.tutorial:
			boss.stats["health"] = TUTORIAL_BOSS_HEALTH
			boss.stats["damage"] = 1
		var toward_alcove := Vector2(alcove_dir) * Vector2(rect.size) * 0.25
		boss.position = toward_alcove * TILE
		boss.get_node("Health").died.connect(_on_enemy_died.bind(boss))
	_alive_enemies.append(boss)
	_enemies.add_child.call_deferred(boss)
	if net != null:
		net.register(boss, self, lord if final_boss else "boss")
	# A Vérfarkas emberként jelenik meg: az átváltozásakor üvölt.
	if not (final_boss and lord == "werewolf"):
		Audio.play("boss_roar")
	boss_fight_started.emit(boss)


## A főellenség (vagy egy idéző ellenség) hívja: segítők jelennek meg körülötte.
func summon_minions(type_name: String, count: int, around: Vector2) -> void:
	var taken := {}
	for i in count:
		var offset := Vector2.from_angle(TAU * i / count + randf()) * 70.0
		_add_enemy(EnemyTypes.by_name(type_name), around + offset, taken)


## Biztonságos hely egy ellenségnek a kért pont közelében: ha a pont szabad padlón
## van (nem falban, oszlopban, berendezésben, és más nem kapta meg ezt a csempét),
## akkor maga a pont; különben a legközelebbi ilyen csempe közepe.
## `taken`: az ebben a körben már kiosztott csempék (bele is írja a választottat).
func safe_spawn_position(world_position: Vector2, taken := {}) -> Vector2:
	var wanted := Vector2i((world_position / TILE).floor())
	if _can_spawn_at(wanted, taken) and _point_free(world_position):
		taken[wanted] = true
		return world_position
	var inner := rect.grow(-1)
	var best := anchor
	var best_distance := INF
	for x in range(inner.position.x, inner.end.x):
		for y in range(inner.position.y, inner.end.y):
			var tile := Vector2i(x, y)
			var distance := tile_center(tile).distance_squared_to(world_position)
			if distance < best_distance and _can_spawn_at(tile, taken) and _point_free(tile_center(tile)):
				best = tile
				best_distance = distance
	taken[best] = true
	return tile_center(best)


func _can_spawn_at(tile: Vector2i, taken: Dictionary) -> bool:
	return rect.grow(-1).has_point(tile) and not _used_tiles.has(tile) and not taken.has(tile)


## Nincs-e ott szilárd test (fal, oszlop, láda, hordó, zárt ajtó).
func _point_free(world_position: Vector2) -> bool:
	if not is_inside_tree():
		return true
	var query := PhysicsPointQueryParameters2D.new()
	query.position = world_position
	query.collision_mask = 1
	# A "ward" csoport (pl. a Vérfarkas védőköre) csak a játékost állítja meg, nem számít falnak: különben a
	# biztonsági háló (_physics_process) a körben álló főellenséget "beszorultnak" látná, és odébb tenné.
	for hit in get_world_2d().direct_space_state.intersect_point(query, 4):
		if not (hit["collider"] as Node).is_in_group("ward"):
			return false
	return true


func _on_boss_defeated(boss: Node2D) -> void:
	Quests.notify("boss")
	# Minden főellenség után jár egy HP bájital (Q-val iszod meg, lásd PotionBadge).
	GameState.potions += 1
	if is_instance_valid(_player):
		FloatingText.spawn(get_parent(), _player.global_position + Vector2(-60, -80),
			"+1 HP bájital (%d)" % GameState.potions, Color(1, 0.45, 0.5), 20)
	if final_boss:
		pass  # nincs lépcső: a Dungeon nyit portált a táborba
	elif is_instance_valid(_gate):
		_gate.set_blocked(false)
	elif alcove_dir == Vector2i.ZERO:
		# Nem fért el fülke (minden oldalon szomszéd van): a lépcső most jelenik meg középen.
		_add_at_tile.call_deferred(stairs_scene, _traps, anchor)
		_connect_center_stairs.call_deferred()
	Audio.play("door_unlock")
	_drop_boss_loot.call_deferred(boss.position)
	boss_defeated.emit(boss)


## Lépcső lefelé a megadott csempén (pl. a Vérfarkas után, ha Gáspár küldetése mélyebbre visz).
func open_stairs(tile: Vector2i) -> void:
	var stairs := _add_at_tile(stairs_scene, _traps, tile)
	stairs.connect("used", stairs_used.emit)
	Audio.play("door_unlock")


func _connect_center_stairs() -> void:
	var stairs := _traps.get_child(_traps.get_child_count() - 1)
	stairs.connect("used", stairs_used.emit)


## Sok arany és egy biztosan legalább epikus tárgy (mítikusat csak a nagy főellenség dobhat, ritkán).
func _drop_boss_loot(at: Vector2) -> void:
	# A Kopogó (a régi tárnák alján) rendes főellenségnyi zsákmányt hagy, nem a nagy főellenségekét.
	var lord_loot := final_boss and not LakeCrypt.is_story_lord(lord)
	var total := (CHAOS_LORD_GOLD if lord in ["chaos", "engine", "gate", "lucifer"] else FINAL_BOSS_GOLD) if lord_loot 		else BOSS_GOLD + depth * BOSS_GOLD_PER_DEPTH
	var coins := (30 if lord in ["chaos", "engine", "gate", "lucifer"] else 20) if lord_loot else 10
	for i in coins:
		var coin = COIN.instantiate()
		coin.value = total / coins + (total % coins if i == 0 else 0)
		coin.position = at + Vector2(0, -20)
		_enemies.add_child(coin)
	var drop = ITEM_DROP.instantiate()
	drop.item = Items.random_item("legendary", BOSS_ITEM_MIN_RARITY, depth)
	if lord_loot and randf() < Items.MYTHIC_LORD_CHANCE:
		drop.item = Items.random_item("mythic", "mythic", depth)
	drop.position = at + Vector2(0, -20)
	_enemies.add_child(drop)
	if lord_loot:
		# A nagy főellenség (Vérfarkas, Káosz Ura) egy biztos legendás tárgyat is hagy.
		var legendary = ITEM_DROP.instantiate()
		legendary.item = Items.random_item("legendary", "legendary")
		legendary.position = at + Vector2(40, -20)
		_enemies.add_child(legendary)


## `taken`: az ebben a körben már kiosztott csempék, hogy két ellenség
## ne kerüljön egymásra (az egymásba lógó testeket a fizika szétlökné,
## akár a falon át is).
func _spawn_enemy(player_pos: Vector2, taken: Dictionary) -> void:
	_add_enemy(EnemyTypes.pick(depth), _random_spawn_point(player_pos, taken), taken)


## Minden új ellenség (spawn, osztódás, idézés) biztonságos helyre kerül, hogy ne
## jelenhessen meg falban, oszlopban vagy egy másik ellenségen.
func _add_enemy(type: Dictionary, world_position: Vector2, taken := {}, allow_elite := false) -> void:
	# Közös játékban a vendég nem spawnol: a gazda szörnyei bábként jönnek (add_puppet).
	var net := NetEnemies.active(get_tree())
	if net != null and net.is_client_mode():
		return
	var enemy := spawn_enemy_at(type, world_position, taken)
	# Elit szörny (Elite): közös játékban nem (a báb nem tudná), a gyakorló pályán sem.
	if allow_elite and net == null and not GameState.tutorial and (randf() < Elite.chance(depth) or test_elite):
		enemy.set("elite", Elite.roll(type, depth))
	_alive_enemies.append(enemy)
	if net != null:
		# A statok már most dőlnek el, hogy a vendégek bábja ugyanilyen legyen.
		enemy.set("stats", EnemyTypes.roll(type, depth))
		net.register(enemy, self)


## Szörny a megadott helyen (biztonságos csempén), de a harc listáján NINCS rajta (track_enemy teszi rá): a
## különleges szobák (SpecialRoom) így tartják bezárva / jégben a még nem harcolókat.
func spawn_enemy_at(type: Dictionary, world_position: Vector2, taken := {}) -> Node2D:
	var enemy: Node2D = enemy_scene.instantiate()
	enemy.call("setup", type, depth)
	enemy.position = safe_spawn_position(world_position, taken) - position
	enemy.get_node("Health").died.connect(_on_enemy_died.bind(enemy))
	_queue_spawn(enemy)
	return enemy


## A szörny a harc listájára kerül (amíg él, a szoba zárva marad).
func track_enemy(enemy: Node2D) -> void:
	if not _alive_enemies.has(enemy):
		_alive_enemies.append(enemy)


## A szörny a következő képkockák egyikén kerül pályára (lásd _spawn_queue).
func _queue_spawn(enemy: Node2D) -> void:
	_spawn_queue.append(enemy)
	if _spawn_queue.size() == 1:
		_drain_spawn_queue.call_deferred()


func _drain_spawn_queue() -> void:
	while not _spawn_queue.is_empty():
		for i in mini(SPAWNS_PER_FRAME, _spawn_queue.size()):
			var enemy: Node2D = _spawn_queue.pop_front()
			if is_instance_valid(enemy):
				_enemies.add_child(enemy)
		if _spawn_queue.is_empty():
			return
		# (A process_frame megállított játék alatt is jön: közös játékban a gazda szörnyei menü alatt is élnek.)
		await get_tree().process_frame


func _exit_tree() -> void:
	# Emeletváltáskor a még várakozók nincsenek a fában, maguktól nem szabadulnának fel.
	for enemy in _spawn_queue:
		if is_instance_valid(enemy):
			enemy.free()
	_spawn_queue.clear()


## Osztódó ellenség (pl. csiga) halálakor a kisebbek a helyén jelennek meg.
func _spawn_splits(enemy: Node2D) -> void:
	var type: Dictionary = enemy.get("_type")
	if not type.has("splits_into"):
		return
	var child_type: Dictionary = EnemyTypes.by_name(type["splits_into"])
	var taken := {}
	for i in type.get("split_count", 2):
		var offset := Vector2.from_angle(TAU * i / type.get("split_count", 2) + randf()) * SPLIT_SPREAD
		_add_enemy(child_type, enemy.global_position + offset, taken)


## Elátkozott temető (FloorPlan "graveyard"): minden szörny egyszer feltámad (a főellenség és a magától felrobbant nem).
func _raise_dead(enemy: Node2D) -> void:
	if FloorPlan.kind() != "graveyard" or enemy.is_in_group("boss") or enemy.has_meta("risen") \
			or enemy.has_meta("self_destruct") or NetEnemies.active(get_tree()) != null:
		return
	var type: Variant = enemy.get("_type")
	if not (type is Dictionary):
		return
	var risen := spawn_enemy_at(type, enemy.global_position)
	risen.set_meta("risen", true)
	risen.modulate = RISEN_TINT
	track_enemy(risen)
	FloatingText.spawn(get_parent(), enemy.global_position + Vector2(0, -36), "Feltámad!", RISEN_TINT, 14)


func _random_spawn_point(avoid: Vector2, taken := {}) -> Vector2:
	var inner := rect.grow(-2)
	var tile := Vector2i.ZERO
	for attempt in 40:
		tile = Vector2i(
			randi_range(inner.position.x, inner.end.x - 1),
			randi_range(inner.position.y, inner.end.y - 1))
		if not _used_tiles.has(tile) and not taken.has(tile) \
				and (allowed_cells.is_empty() or allowed_cells.has(tile)) \
				and tile_center(tile).distance_to(avoid) >= MIN_SPAWN_DISTANCE:
			break
	return tile_center(tile)


func _on_enemy_died(enemy: Node2D) -> void:
	GameState.kills += 1
	var type: Variant = enemy.get("_type")
	# A magától felrobbant robbanó goblint nem te győzted le: se a küldetésekbe, se a Szörnyek könyvébe nem számít.
	if not enemy.has_meta("self_destruct"):
		Quests.notify("kill", type["name"] if type is Dictionary else "")
		# A Szörnyek könyvébe a főellenségek a saját nevükkel kerülnek.
		var monster := RunSummary.monster_key(enemy)
		Progress.add_kill(monster)
		if not monster.is_empty():
			GameState.kill_counts[monster] = int(GameState.kill_counts.get(monster, 0)) + 1
	if not enemy.has_meta("self_destruct"):
		get_tree().call_group("combo", "on_kill")
		var elite: Variant = enemy.get("elite")
		if elite is Array and not (elite as Array).is_empty():
			Progress.add_counter("elite_kills")
	if enemy.is_in_group("boss"):
		_on_boss_defeated(enemy)
	# Előbb az osztódás (és a temető feltámadása), hogy a harc ne érjen véget, mielőtt az újak megjelennek.
	_spawn_splits(enemy)
	_raise_dead(enemy)
	_alive_enemies.erase(enemy)
	if _alive_enemies.is_empty():
		_finish_fight()


## Biztonsági háló harc közben: ha egy ellenség valahogy kikerült a szobából,
## visszarakjuk; ha már nincs élő ellenség, mindenképp véget ér a harc.
func _physics_process(delta: float) -> void:
	if not _fighting():
		return
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var bounds := Rect2(Vector2(rect.position) * TILE, Vector2(rect.size) * TILE)
	# A már törölt vagy halott ellenségeket kiszűrjük (törölt példányt nem lehet erase-elni).
	# A még fába sem került (épp megjelenő) ellenség életereje 0, de ő még nem halott.
	_alive_enemies = _alive_enemies.filter(func(enemy: Node2D) -> bool:
		return is_instance_valid(enemy) and (not enemy.is_inside_tree() or not enemy.get_node("Health").is_dead()))
	# Közös játékban az ajtók nyitva vannak: a szörnyek kijöhetnek a szobából utánad (a főellenség
	# nem, ő a termében marad).
	var roaming := NetLobby.is_playing(get_tree())
	for enemy in _alive_enemies:
		# (A báb helyét a gazda adja, azt nem igazítjuk.)
		if not enemy.is_inside_tree() or enemy.get("net_puppet"):
			continue
		if not bounds.has_point(enemy.global_position) and not (roaming and not enemy.is_in_group("boss")):
			enemy.global_position = safe_spawn_position(
				_random_spawn_point(_player.global_position if is_instance_valid(_player) else position))
		elif not _point_free(enemy.global_position):
			# Beszorult (falba, oszlopba): a legközelebbi szabad csempére kerül.
			enemy.global_position = safe_spawn_position(enemy.global_position)
	if _alive_enemies.is_empty():
		_finish_fight()


func _fighting() -> bool:
	return _fought and not _cleared


func _finish_fight() -> void:
	if _cleared or _wave_pending:
		return
	if lord == "drill" and _wave > 0:
		_wave_done()
		return
	_cleared = true
	Quests.notify("room")
	_set_doors_locked(false)
	if is_instance_valid(_stairs) and _stairs.call("is_locked"):
		_stairs.call("set_locked", false)
	if has_chest:
		_spawn_chest.call_deferred()
	# Teljesített szoba-kihívás: még egy láda (az alap mellé).
	if _challenge != null and is_instance_valid(_challenge) and _challenge.finish():
		_spawn_chest.call_deferred()
		Progress.add_counter("room_challenges")
	cleared.emit()


## A láda a szoba közepéhez legközelebbi szabad csempén jelenik meg.
func _spawn_chest() -> void:
	for radius in range(0, 4):
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				var tile := anchor + Vector2i(dx, dy)
				if not _used_tiles.has(tile) and rect.grow(-1).has_point(tile):
					var chest := _add_at_tile(chest_scene, _pillars, tile)
					chest.set("depth", depth)
					chest.set("min_rarity", chest_min_rarity)
					return


## Gyakorló pálya: a szoba ajtói zárva maradnak, amíg a vezető nem engedi tovább (lásd TutorialGuide);
## harc közben nem nyúl hozzájuk.
func set_gate(blocked: bool) -> void:
	if _fighting():
		return
	for door in _doors:
		door.set_blocked(blocked)


func _set_doors_locked(locked: bool) -> void:
	# Közös játékban a szobák nem záródnak be: a társ bármikor utánad jöhet (és ki is futhatsz).
	# A szörnyek ilyenkor is a szobájukban maradnak (lásd _physics_process).
	if NetLobby.is_playing(get_tree()):
		return
	if not _doors.is_empty():
		Audio.play("door_lock" if locked else "door_unlock")
	for door in _doors:
		door.set_blocked(locked)


# ---------------------------------------------------------------- Hadgyakorlat (Drill)

## A következő hullám: Drill.wave_count szörny a Drill.wave_depth emeletről, távol a játékostól.
func _next_wave() -> void:
	_wave += 1
	depth = Drill.wave_depth(_wave)
	wave_started.emit(_wave)
	Audio.play("door_lock")
	var at := _player.global_position if is_instance_valid(_player) else global_position
	var taken := {}
	for i in Drill.wave_count(_wave):
		_spawn_enemy(at, taken)


## Egy hullám elfogyott: arany a futásba (Drill.wave_gold: lent elkölthető, fel nem hozható), aztán szünet: a
## közepén sátor a boltossal és egy kar (DrillArena.Station); a kar meghúzására jön a következő. A Drill.MAX_WAVES.
## után a pálya szélén kinyílik a lépcső (kilépés a jutalommal, Dungeon._challenge_won), de a hullámok mennek tovább.
func _wave_done() -> void:
	GameState.challenge["waves_cleared"] = _wave
	_wave_pending = true
	var gold := Drill.wave_gold(_wave)
	if is_instance_valid(_player):
		_player.call("add_gold", gold)
	if _wave == Drill.MAX_WAVES:
		open_stairs(Drill.EXIT_TILE)
		FloatingText.spawn(self, global_position + Vector2(0, -90), Drill.WON_TEXT % Drill.MAX_WAVES, Color(1, 0.85, 0.4), 22)
	FloatingText.spawn(self, global_position + Vector2(0, -60),
		"Hullám kész! +%d arany — vásárolj, aztán húzd meg a kart." % gold, Color(0.6, 1, 0.6), 20)
	# A bolt áruja a következő hullám erejéhez igazodik, és ingyen cserélődik.
	get_tree().call_group("shop_interior", "drill_restock", Drill.wave_depth(_wave + 1))
	_station = DrillArena.Station.new()
	_station.connect("shop_entered", shop_entered.emit)
	add_child(_station)
	await _station.pulled
	if is_instance_valid(_station):
		_station.queue_free()
	_wave_pending = false
	if not is_inside_tree() or (is_instance_valid(_player) and _player.get_node("Health").is_dead()):
		return
	_next_wave()
