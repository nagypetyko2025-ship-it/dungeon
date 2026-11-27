class_name FloorChoicePanel
extends CanvasLayer
## Emeletválasztó a lépcsőn (Dungeon._go_deeper, FloorPlan.options): 3 kártya, mindegyik a következő emelet
## egy változata, néhány adat "???". Kattintás vagy 1-3: oda mész; Esc / "Maradok": bezárul, a lépcső marad.

signal chosen(plan: Dictionary)

const CARD_SIZE := Vector2(330, 360)
const UNKNOWN := "???"
const GOLD := Color(1.0, 0.85, 0.4)
const TEXT := Color(0.92, 0.88, 0.8)
const DIM := Color(0.6, 0.58, 0.55)

var options: Array[Dictionary] = []
var _ready_for_input := false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	GamePause.set_paused(get_tree(), true)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var title := MenuStyle.title_label("Merre tovább? — %d. emelet" % int(options[0]["depth"]), 34, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var fixed: bool = options[0].get("fixed", false)
	var hint_text := "Csak egy út vezet lefelé." if fixed \
		else "Csak egy lejáratot találtál." if options.size() == 1 \
		else "%s lejárat vezet lefelé." % ["", "", "Két", "Három"][options.size()]
	if not fixed:
		hint_text += " Amit nem tudsz, az „???”."
	hint_text += " (%s vagy kattintás)" % ("1" if options.size() == 1 else "1-%d" % options.size())
	var hint := UiStyle.label(hint_text, 16, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for i in options.size():
		row.add_child(_card(i, options[i]))
	var stay := MenuStyle.button("Maradok (Esc)")
	stay.custom_minimum_size = Vector2(260, 50)
	stay.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stay.pressed.connect(_close)
	box.add_child(stay)
	Audio.play("ui_click")
	await get_tree().create_timer(0.35, true).timeout
	_ready_for_input = true


func _card(index: int, plan: Dictionary) -> Button:
	var card := Button.new()
	card.custom_minimum_size = CARD_SIZE
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_stylebox_override("normal", _style(Color(0.55, 0.42, 0.22)))
	card.add_theme_stylebox_override("hover", _style(GOLD))
	card.add_theme_stylebox_override("pressed", _style(GOLD))
	card.pressed.connect(_choose.bind(index))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(box)
	_line(box, "[%d]" % (index + 1), 15, DIM)
	if plan.get("fixed", false):
		card.custom_minimum_size.y = 170
		_line(box, String(plan["name"]), 24, GOLD)
		_line(box, String(plan["text"]), 15, Color(0.75, 0.9, 0.75))
		return card
	var kind: Dictionary = FloorPlan.KINDS[plan["kind"]]
	_line(box, String(kind["name"]), 24, GOLD)
	_line(box, String(kind["text"]), 15, Color(0.75, 0.9, 0.75))
	var hidden: Array = plan["hidden"]
	var category := String(plan["category"])
	_line(box, "Szörnyek: " + (UNKNOWN if hidden.has("category") else (category + " gyakoribbak") if not category.is_empty() else "vegyesen"), 16, TEXT)
	var range_ := FloorPlan.estimate(plan)
	_line(box, "Szörnyek száma: " + (UNKNOWN if hidden.has("monsters") else "kb. %d–%d" % [range_.x, range_.y]), 16, TEXT)
	_line(box, "Méret: " + (UNKNOWN if hidden.has("size") else String(FloorPlan.SIZE_NAMES[int(plan["size"])])), 16, TEXT)
	_line(box, "Bolt: " + (UNKNOWN if hidden.has("shop") else "van" if plan["shop"] else "nincs"), 16, TEXT)
	_line(box, "Szentély: " + (UNKNOWN if hidden.has("shrine") else "van" if plan["shrine"] else "nincs"), 16, TEXT)
	return card


func _style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.11, 0.1, 0.97)
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(6)
	return style


func _line(box: VBoxContainer, text: String, font_size: int, color: Color) -> void:
	var label := UiStyle.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = CARD_SIZE.x - 44
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)


func _choose(index: int) -> void:
	if not _ready_for_input:
		return
	Audio.play("door_unlock")
	GamePause.set_paused(get_tree(), false)
	chosen.emit(options[index])
	queue_free()


func _close() -> void:
	GamePause.set_paused(get_tree(), false)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input or not (event is InputEventKey) or not event.pressed:
		return
	var key := (event as InputEventKey).keycode
	if key >= KEY_1 and key < KEY_1 + options.size():
		get_viewport().set_input_as_handled()
		_choose(key - KEY_1)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
