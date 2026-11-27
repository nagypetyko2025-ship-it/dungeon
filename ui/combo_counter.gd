class_name ComboCounter
extends CanvasLayer
## Kombó-számláló a kazamatában (a Dungeon teszi be; Room._on_enemy_died → "combo" csoport → on_kill): ha a
## következő ölés WINDOW mp-en belül jön, nő a kombó. Jobb oldalt "×N" és egy fogyó csík; ha lejár és legalább
## MIN_REWARD volt, kis jutalom: arany (N × (1 + emelet / DEPTH_DIVISOR); mérve 2026-11-27: a / 4 a mélyben a ládák aranyát is túlnőtte).

const WINDOW := 2.5
const MIN_SHOW := 2
const MIN_REWARD := 5
const DEPTH_DIVISOR := 12
const COLOR := Color(1.0, 0.75, 0.3)

var _count := 0
var _left := 0.0
var _label: Label
var _bar: ColorRect
var _box: Control


func _ready() -> void:
	add_to_group("combo")
	layer = 4
	_box = Control.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_box.offset_left = -300
	_box.offset_right = -40
	_box.offset_top = -40
	_box.offset_bottom = 20
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_label = UiStyle.label("", 30, COLOR, true)
	_label.size = Vector2(260, 40)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_box.add_child(_label)
	_bar = ColorRect.new()
	_bar.color = COLOR
	_bar.position = Vector2(0, 44)
	_bar.size = Vector2(260, 5)
	_box.add_child(_bar)
	_box.visible = false


func on_kill() -> void:
	_count += 1
	_left = WINDOW
	Progress.best_counter("best_combo", _count)
	if _count >= MIN_SHOW:
		_box.visible = true
		_label.text = "×%d kombó" % _count
		_label.scale = Vector2.ONE * 1.25
		_label.pivot_offset = _label.size / 2.0
		create_tween().tween_property(_label, "scale", Vector2.ONE, 0.15)


func _process(delta: float) -> void:
	if _count == 0:
		return
	_left -= delta
	_bar.size.x = 260.0 * clampf(_left / WINDOW, 0.0, 1.0)
	_bar.position.x = 260.0 - _bar.size.x
	if _left <= 0.0:
		_end()


func _end() -> void:
	var count := _count
	_count = 0
	_box.visible = false
	if count < MIN_REWARD:
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var gold := count * (1 + GameState.depth / DEPTH_DIVISOR)
	player.call("add_gold", gold)
	Audio.play("coin")
	FloatingText.spawn(player.get_parent(), player.global_position + Vector2(0, -50),
		"Kombó ×%d: +%d arany" % [count, gold], COLOR, 18)
