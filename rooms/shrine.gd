class_name Shrine
extends Node2D
## Szentély (Room.has_shrine; a Dungeon SHRINE_CHANCE eséllyel tesz egyet egy emeletre): harc nélküli szoba,
## közepén egy régi szobor. E-re beszélni lehet vele (DialoguePanel, bizalom-sáv nélkül), és EGY áldozatot fogad el:
##   - vér: a max élet BLOOD_SHARE-ét veszíted el (most, nem véglegesen) → egy kártyaválasztás (LevelUp.offer_shrine_card);
##   - arany: gold_cost() arany → egy legalább ritka tárgy (az emelet mélységéhez igazítva);
##   - átok: egy véletlen kártya hátránya véglegesen (erre a futásra) → egy legalább epikus tárgy.
## Utána a szobor kihűl. Kép: assets/props/shrine_statue.png (0x72 dwarf_m kőszínűre festve, talapzaton).

const STATUE: Texture2D = preload("res://assets/props/shrine_statue.png")
const ID := "shrine"
const NAME := "Az ősi szobor"
const TALK_RANGE := 70.0
const BLOOD_SHARE := 0.35
const GOLD_BASE := 25
const GOLD_PER_DEPTH := 8
## Az átok egy ilyen ritkaságú kártya hátránya.
const CURSE_RARITIES: Array[String] = ["epic", "legendary"]
const GLOW := Color(0.75, 0.5, 1.0)

var depth := 1
var _used := false
var _statue: Sprite2D
var _light: PointLight2D
var _motes: CPUParticles2D
var _prompt: Label
var _dialogue: DialoguePanel
var _player: Node2D


static func gold_cost(at_depth: int) -> int:
	return GOLD_BASE + GOLD_PER_DEPTH * at_depth


func _ready() -> void:
	y_sort_enabled = true
	_statue = Sprite2D.new()
	_statue.texture = STATUE
	_statue.scale = Vector2(3, 3)
	_statue.offset = Vector2(0, -20)
	_statue.modulate = Color(0.72, 0.7, 0.76)
	add_child(_statue)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(64, 26)
	shape.shape = box
	shape.position = Vector2(0, -13)
	body.add_child(shape)
	add_child(body)
	_light = PointLight2D.new()
	var gradient := Gradient.new()
	gradient.set_color(0, GLOW)
	gradient.set_color(1, Color(0, 0, 0, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	_light.texture = texture
	_light.energy = 0.6
	_light.texture_scale = 2.2
	_light.position = Vector2(0, -60)
	add_child(_light)
	_motes = CPUParticles2D.new()
	_motes.amount = 14
	_motes.lifetime = 2.4
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 34.0
	_motes.direction = Vector2.UP
	_motes.spread = 25.0
	_motes.gravity = Vector2(0, -12)
	_motes.initial_velocity_min = 6.0
	_motes.initial_velocity_max = 16.0
	_motes.scale_amount_min = 1.5
	_motes.scale_amount_max = 3.0
	_motes.color = GLOW
	_motes.position = Vector2(0, -70)
	add_child(_motes)
	var sign_label := UiStyle.label("Szentély", 14, Color(0.85, 0.7, 1.0), true)
	sign_label.size = Vector2(120, 18)
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.position = Vector2(-60, -142)
	add_child(sign_label)
	_prompt = UiStyle.label("[E] Áldozat a szobornak", 15, Color(1, 0.9, 0.6), true)
	_prompt.size = Vector2(240, 20)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(-120, 30)
	_prompt.visible = false
	add_child(_prompt)
	_dialogue = DialoguePanel.new()
	_dialogue.name = "ShrineDialogue"
	_dialogue.npc_id = ID
	_dialogue.npc_name = NAME
	_dialogue.portrait = STATUE
	_dialogue.show_trust = false
	_dialogue.greeting = "[i]A kőarc mozdulatlan, de a szemgödrében halvány fény dereng. Mintha várna valamire.[/i]\n\n" \
		+ "A talapzaton kopott írás: „Egyet adj, egyet kapsz. Egyszer.”"
	_dialogue.options_provider = _options
	get_tree().current_scene.add_child.call_deferred(_dialogue)


func _process(_delta: float) -> void:
	_prompt.visible = not _used and _near() and not GamePause.active(get_tree())


func _near() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	return is_instance_valid(_player) and _player.global_position.distance_to(global_position) < TALK_RANGE


func _unhandled_input(event: InputEvent) -> void:
	if _used or not event.is_action_pressed("interact") or GamePause.active(get_tree()) or not _near():
		return
	get_viewport().set_input_as_handled()
	Audio.play("door_unlock")
	_menus().call("open_menu", _dialogue)


func _menus() -> Node:
	return get_tree().current_scene.get_node("Menus")


func _blood_cost() -> int:
	var health := _player.get_node("Health")
	return maxi(1, ceili(int(health.get("max_health")) * BLOOD_SHARE))


func _options() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _used:
		list.append({"id": "leave", "text": "Továbbállok.", "on_choose": _leave})
		return list
	list.append({"id": "blood", "text": "Vért áldozok: most −%d élet a jelenlegiből (a max életed nem csökken) → egy kártya" % _blood_cost(), "on_choose": _offer_blood})
	list.append({"id": "gold", "text": "Aranyat áldozok (%d arany) → egy tárgy" % gold_cost(depth), "on_choose": _offer_gold})
	list.append({"id": "curse", "text": "Átkot fogadok el → egy értékes tárgy", "on_choose": _offer_curse})
	list.append({"id": "leave", "text": "Nem kérek semmit.", "on_choose": _leave})
	return list


func _leave() -> String:
	_menus().call("close_current")
	return ""


func _offer_blood() -> String:
	var health := _player.get_node("Health")
	var cost := _blood_cost()
	if int(health.get("current")) <= cost:
		Audio.play("ui_error")
		return "[i]A szobor nem mozdul.[/i] Ennyi vért most nem adhatsz: belehalnál."
	health.set("current", int(health.get("current")) - cost)
	health.emit_signal("changed", int(health.get("current")), int(health.get("max_health")))
	_spend("A kő beissza a vért.")
	var level := int(_player.get_node("Experience").get("level"))
	_card.call_deferred(level)
	return ""


func _card(level: int) -> void:
	var panel := get_tree().get_first_node_in_group("level_up")
	if panel:
		panel.call("offer_shrine_card", level)


func _offer_gold() -> String:
	var price := gold_cost(depth)
	if not _player.call("spend_gold", price):
		Audio.play("ui_error")
		return "[i]A szobor nem mozdul.[/i] Nincs nálad %d arany." % price
	Audio.play("coin")
	_drop(Items.for_depth(Items.random_item("legendary", "rare", depth), depth))
	_spend("Az arany elolvad, valami megcsillan.")
	return ""


func _offer_curse() -> String:
	var stats: Stats = _player.get_node("Stats")
	var choices: Array[Dictionary] = []
	for card in Upgrades.cards():
		var cost: Dictionary = card.get("cost", {})
		if cost.is_empty() or not CURSE_RARITIES.has(String(card.get("rarity", ""))):
			continue
		if Upgrades._available(stats, {"gain": {}, "cost": cost}):
			choices.append({"gain": {}, "cost": cost})
	if choices.is_empty():
		return "[i]A szobor hallgat.[/i] Úgy tűnik, rád már nem tud átkot mérni."
	var curse: Dictionary = choices.pick_random()
	Upgrades.apply(stats, curse)
	var lines: Array[String] = []
	for line: Array in Upgrades.lines(curse):
		lines.append(String(line[0]))
	_drop(Items.for_depth(Items.random_item("legendary", "epic", depth), depth))
	_spend("Átok: %s" % ", ".join(lines))
	return ""


func _drop(item: Dictionary) -> void:
	var drop = Room.ITEM_DROP.instantiate()
	drop.item = item
	drop.position = position + Vector2(0, 52)
	get_parent().call_deferred("add_child", drop)


## Az áldozat után a szobor kihűl; a választ lebegő szöveg mutatja, a beszélgetés bezárul.
func _spend(text: String) -> void:
	_used = true
	Progress.add_counter("shrine_offerings")
	Audio.play("level_up")
	_menus().call("close_current")
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -150), text, Color(0.85, 0.7, 1.0), 16)
	var tween := create_tween().set_parallel()
	tween.tween_property(_statue, "modulate", Color(0.55, 0.55, 0.6), 1.2)
	tween.tween_property(_light, "energy", 0.0, 1.2)
	_motes.emitting = false
