class_name RoomChallenge
extends CanvasLayer
## Szoba-kihívás (Room._begin_fight, CHANCE eséllyel a rendes harci szobákban): a harc idejére felül egy
## feladat. Ha a harc végéig teljesül, a szoba alap ládája MELLÉ még egy jutalomláda jár (Room._finish_fight),
## így akár kettő is lehet. Fajták: "time" (végezz velük X mp alatt), "hits" (legfeljebb N találat ér),
## "untouched_start" (az első 10 mp-ben ne érjen találat).

const CHANCE := 0.25
const MIN_ENEMIES := 3
const TIME_BASE := 8.0
const TIME_PER_ENEMY := 3.0
const START_SECONDS := 10.0
const OK_COLOR := Color(1.0, 0.85, 0.4)
const FAIL_COLOR := Color(1.0, 0.4, 0.35)
const WIN_COLOR := Color(0.55, 1.0, 0.55)

var kind := "time"
var enemy_count := 3
var _limit := 0.0
var _elapsed := 0.0
var _hits := 0
var _max_hits := 0
var _failed := false
var _done := false
var _label: Label
var _health: Node
var _last_health := -1


static func eligible(room: Room) -> bool:
	return room.enemy_count >= MIN_ENEMIES and not room.has_boss and room.special.is_empty() \
		and room.lord != "drill" and not GameState.tutorial and not NetLobby.is_playing(room.get_tree())


func _ready() -> void:
	layer = 4
	_limit = TIME_BASE + TIME_PER_ENEMY * enemy_count
	_max_hits = 2 + enemy_count / 4
	_label = UiStyle.label("", 20, OK_COLOR, true)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.offset_left = -400
	_label.offset_right = 400
	_label.offset_top = 92
	_label.offset_bottom = 120
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	var player := get_tree().get_first_node_in_group("player")
	if player:
		_health = player.get_node("Health")
		_last_health = int(_health.get("current"))
		_health.connect("changed", _on_health_changed)
	_update_text()
	Audio.play("ui_click")


func _process(delta: float) -> void:
	if _done or GamePause.active(get_tree()):
		return
	_elapsed += delta
	if not _failed:
		if kind == "time" and _elapsed > _limit:
			_fail()
		_update_text()


func _on_health_changed(current: int, _maximum: int) -> void:
	if current < _last_health and not _done and not _failed:
		_hits += 1
		if kind == "hits" and _hits > _max_hits:
			_fail()
		elif kind == "untouched_start" and _elapsed < START_SECONDS:
			_fail()
		_update_text()
	_last_health = current


func _update_text() -> void:
	if _failed or _done:
		return
	match kind:
		"time":
			_label.text = "Kihívás: végezz velük %d mp alatt!  (%d)" % [roundi(_limit), ceili(maxf(0.0, _limit - _elapsed))]
		"hits":
			_label.text = "Kihívás: legfeljebb %d találat érhet!  (%d / %d)" % [_max_hits, _hits, _max_hits]
		"untouched_start":
			var left := START_SECONDS - _elapsed
			_label.text = "Kihívás: az első %d mp-ben ne érjen találat!  (%d)" % [roundi(START_SECONDS), ceili(maxf(0.0, left))] \
				if left > 0.0 else "Kihívás: az első %d mp kibírva — győzd le őket!" % roundi(START_SECONDS)


func _fail() -> void:
	_failed = true
	_label.text = "Kihívás elbukva."
	_label.modulate = FAIL_COLOR
	Audio.play("ui_error")
	_fade(1.5)


## A harc vége (Room._finish_fight): igaz, ha jár a jutalomláda.
func finish() -> bool:
	if _done:
		return false
	_done = true
	if _failed:
		queue_free()
		return false
	_label.text = "Kihívás teljesítve! Jutalomláda jár."
	_label.modulate = WIN_COLOR
	Audio.play("level_up")
	_fade(2.0)
	return true


func _fade(after: float) -> void:
	var tween := create_tween()
	tween.tween_interval(after)
	tween.tween_property(_label, "modulate:a", 0.0, 0.6)
	if _done:
		tween.tween_callback(queue_free)
