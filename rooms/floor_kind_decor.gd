class_name FloorKindDecor
extends Node2D
## A választott emelet fajtájának díszlete (RoomDecor teszi a szobába, FloorPlan.kind() szerint):
##   - "graveyard" (Elátkozott temető): szanaszét csontok és koponyák, néhány sír (Kenney RPG, CC0); egy részükön
##     rövid, név nélküli felirat (EPITAPHS), ami közelről olvasható.
##   - "swarm" (Rajzás): mohafoltok a padlón (pixeles foltok, _draw), növények és bokrok (Kenney RPG, CC0).

const RPG: Texture2D = preload("res://assets/shop/kenney_rpg.png")
const BONES: Texture2D = preload("res://assets/decor/bones.png")
const SHEET: Texture2D = preload("res://assets/0x72_dungeon/0x72_DungeonTilesetII_v1.7.png")
const SKULL := Rect2(288, 432, 16, 16)
## Kenney RPG sírkövek / táblák (a tábori temető is ezeket használja).
const GRAVES: Array[Vector2i] = [Vector2i(51, 9), Vector2i(52, 9), Vector2i(53, 9), Vector2i(51, 10), Vector2i(52, 10),
	Vector2i(53, 10), Vector2i(51, 11), Vector2i(52, 11), Vector2i(53, 11)]
## Kenney RPG növények, bokrok, virágok.
const PLANTS: Array[Vector2i] = [Vector2i(22, 10), Vector2i(22, 11), Vector2i(24, 9), Vector2i(25, 9), Vector2i(25, 10),
	Vector2i(26, 10), Vector2i(28, 9), Vector2i(29, 9), Vector2i(28, 11), Vector2i(23, 10), Vector2i(24, 11)]
const EPITAPHS: Array[String] = [
	"Itt nyugszik, aki nem fordult vissza.",
	"Elment előre. Nem várt meg.",
	"Nevét elvitte a sötét.",
	"Csak egy fáklyát kért.",
	"Három lépésre volt a lépcsőtől.",
	"Nem hitt a csapdákban.",
	"Aki itt fekszik, már nem fél.",
	"Pihenj. Fent már nem várnak.",
	"Jobb kardot érdemelt volna.",
	"„Visszajövök” — írta. Nem jött.",
	"A kincs megvolt. Ő nem.",
	"Ne ásd ki. Már próbálták.",
	"Halkan járj, alszik.",
	"Utolsó szava: „még egy szoba”.",
	"Itt ér véget a térkép.",
]
const GRAVE_COUNT := Vector2i(3, 5)
const EPITAPH_CHANCE := 0.5
const BONE_COUNT := Vector2i(7, 12)
const PLANT_COUNT := Vector2i(12, 18)
const MOSS_PATCHES := Vector2i(7, 11)
const MOSS_COLORS: Array[Color] = [Color(0.3, 0.5, 0.18, 0.7), Color(0.2, 0.38, 0.13, 0.75), Color(0.42, 0.58, 0.22, 0.6)]
const FLOOR_Z := -7

var room: Room
var _moss: Array[Rect2] = []
var _moss_colors: Array[Color] = []


func _ready() -> void:
	y_sort_enabled = true
	match FloorPlan.kind():
		"graveyard":
			_place_bones()
			_place_graves()
		"swarm":
			_place_moss()
			_place_plants()


func _free_tile(inner_grow := -1) -> Vector2i:
	var inner := room.rect.grow(inner_grow)
	for attempt in 20:
		var tile := Vector2i(randi_range(inner.position.x, inner.end.x - 1), randi_range(inner.position.y, inner.end.y - 1))
		if not room.is_tile_used(tile) and tile != room.anchor and room.is_away_from_doors(tile):
			return tile
	return Vector2i(-99999, -99999)


func _rpg_sprite(coords: Vector2i, tile: Vector2i, z: int) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = RPG
	atlas.region = Rect2(Vector2(coords) * 17.0, Vector2(16, 16))
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.scale = Vector2(2, 2)
	sprite.position = room.local_pos(tile)
	sprite.z_index = z
	add_child(sprite)
	return sprite


func _place_bones() -> void:
	for i in randi_range(BONE_COUNT.x, BONE_COUNT.y):
		var tile := _free_tile()
		if tile.x == -99999:
			continue
		var sprite := Sprite2D.new()
		if randf() < 0.35:
			sprite.texture = SHEET
			sprite.region_enabled = true
			sprite.region_rect = SKULL
		else:
			sprite.texture = BONES
		sprite.scale = Vector2(2, 2) * randf_range(0.75, 1.0)
		sprite.position = room.local_pos(tile) + Vector2(randf_range(-10, 10), randf_range(-10, 10))
		sprite.rotation = randf_range(-0.5, 0.5)
		sprite.flip_h = randf() < 0.5
		sprite.z_index = FLOOR_Z
		add_child(sprite)


func _place_graves() -> void:
	for i in randi_range(GRAVE_COUNT.x, GRAVE_COUNT.y):
		var tile := _free_tile(-2)
		if tile.x == -99999:
			continue
		room.mark_tile_used(tile)
		var grave := GraveStone.new()
		grave.position = room.local_pos(tile)
		grave.texture_region = Rect2(Vector2(GRAVES.pick_random()) * 17.0, Vector2(16, 16))
		grave.epitaph = EPITAPHS.pick_random() if randf() < EPITAPH_CHANCE else ""
		add_child(grave)


func _place_plants() -> void:
	for i in randi_range(PLANT_COUNT.x, PLANT_COUNT.y):
		var tile := _free_tile()
		if tile.x == -99999:
			continue
		var plant := _rpg_sprite(PLANTS.pick_random(), tile, 0)
		plant.position += Vector2(randf_range(-6, 6), randf_range(-6, 6))
		plant.flip_h = randf() < 0.5
		plant.modulate = Color(0.85, 0.9, 0.8)


## Mohafoltok: egy-egy középpont körül 4 px-es "pixelek", kifelé ritkulva.
func _place_moss() -> void:
	var inner := room.rect.grow(-1)
	for i in randi_range(MOSS_PATCHES.x, MOSS_PATCHES.y):
		var tile := Vector2i(randi_range(inner.position.x, inner.end.x - 1), randi_range(inner.position.y, inner.end.y - 1))
		var center := room.local_pos(tile)
		var radius := randf_range(1.2, 2.8) * Room.TILE
		var step := 4.0
		var color: Color = MOSS_COLORS.pick_random()
		var bounds := Rect2(room.local_pos(inner.position) - Vector2.ONE * Room.TILE / 2.0, Vector2(inner.size) * Room.TILE)
		var x := -radius
		while x <= radius:
			var y := -radius
			while y <= radius:
				var distance := Vector2(x, y).length() / radius
				if distance < 1.0 and randf() > distance * distance:
					var at := center + Vector2(x, y)
					if bounds.has_point(at):
						_moss.append(Rect2(at.snapped(Vector2.ONE * step), Vector2.ONE * step))
						_moss_colors.append(color.darkened(randf_range(0.0, 0.25)))
				y += step
			x += step
	var layer := MossLayer.new()
	layer.rects = _moss
	layer.colors = _moss_colors
	layer.z_index = FLOOR_Z - 1
	add_child(layer)


class MossLayer extends Node2D:
	var rects: Array[Rect2] = []
	var colors: Array[Color] = []

	func _draw() -> void:
		for i in rects.size():
			draw_rect(rects[i], colors[i])


## Sír: szilárd kő; ha van felirata, a játékos közelében kiírja.
class GraveStone extends Node2D:
	const READ_RANGE := 60.0
	var texture_region := Rect2()
	var epitaph := ""
	var _label: Label
	var _player: Node2D

	func _ready() -> void:
		var atlas := AtlasTexture.new()
		atlas.atlas = RPG
		atlas.region = texture_region
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		sprite.scale = Vector2(2, 2)
		sprite.offset = Vector2(0, -4)
		sprite.modulate = Color(0.8, 0.8, 0.85)
		add_child(sprite)
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(26, 18)
		shape.shape = box
		shape.position = Vector2(0, 4)
		body.add_child(shape)
		add_child(body)
		if epitaph.is_empty():
			set_process(false)
			return
		_label = UiStyle.label(epitaph, 13, Color(0.85, 0.85, 0.78), true)
		_label.size = Vector2(260, 18)
		_label.position = Vector2(-130, -46)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.z_index = 6
		_label.visible = false
		add_child(_label)

	func _process(_delta: float) -> void:
		if not is_instance_valid(_player):
			_player = get_tree().get_first_node_in_group("player") as Node2D
		_label.visible = is_instance_valid(_player) and _player.global_position.distance_to(global_position) < READ_RANGE
