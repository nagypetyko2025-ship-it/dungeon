class_name FloorChoicePanel
extends CanvasLayer
## Emelettérkép a lépcsőn (Dungeon._go_deeper, FloorPlan.options / fixed_option): balra a mostani emelet, középen a
## következő emelet lejáratai (1-3, ikonnal; rögzített esetben egy), jobbra mindegyik mögött annyi "?", ahány
## irányba onnan tovább mehetsz (a "branches" kulcs; hogy milyenek, nem tudod). Egérrel rávive jobb oldalt a
## lejárat adatai (néhány "???"), kattintásra (vagy 1-3) megkérdezi, biztos-e; Igen → oda mész.
## Esc / "Maradok": bezárul, a lépcső marad.

signal chosen(plan: Dictionary)

const BOX := Vector2(1180, 640)
const MAP_RECT := Rect2(0, 84, 740, 470)
const INFO_RECT := Rect2(760, 84, 420, 470)
const COLUMNS := [90.0, 370.0, 640.0]
const MAP_TOP := 34.0
const HERE_SIZE := 64.0
const NODE_SIZE := 84.0
const AFTER_SIZE := 40.0
const ICON_SIZE := 51.0
const UNKNOWN := "???"
const GOLD := Color(1.0, 0.85, 0.4)
const TEXT := Color(0.92, 0.88, 0.8)
const DIM := Color(0.6, 0.58, 0.55)
const GREEN := Color(0.75, 0.9, 0.75)
const PANEL_BG := Color(0.15, 0.11, 0.1, 0.97)
const EDGE := Color(0.55, 0.42, 0.22)

var options: Array[Dictionary] = []
var _ready_for_input := false
var _info: VBoxContainer
var _confirm: Control
var _confirm_text: Label
var _asking := -1


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	GamePause.set_paused(get_tree(), true)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := Control.new()
	box.custom_minimum_size = BOX
	center.add_child(box)
	var fixed: bool = options[0].get("fixed", false)
	var title := MenuStyle.title_label("Merre tovább? — %d. emelet" % int(options[0]["depth"]), 34, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(BOX.x, 44)
	box.add_child(title)
	var hint_text := "Csak egy út vezet lefelé." if fixed \
		else "Csak egy lejáratot találtál." if options.size() == 1 \
		else "%s lejárat vezet lefelé." % ["", "", "Két", "Három"][options.size()]
	hint_text += " Vidd rá az egeret az adatokért, kattints (vagy %s), ha oda mennél." \
		% ("1" if options.size() == 1 else "1-%d" % options.size())
	var hint := UiStyle.label(hint_text, 16, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 48)
	hint.size = Vector2(BOX.x, 22)
	box.add_child(hint)
	box.add_child(_build_map())
	box.add_child(_build_info())
	var stay := MenuStyle.button("Maradok (Esc)")
	stay.size = Vector2(260, 50)
	stay.position = Vector2(MAP_RECT.position.x + (MAP_RECT.size.x - 260) / 2.0, MAP_RECT.end.y + 24)
	stay.pressed.connect(_close)
	box.add_child(stay)
	_build_confirm(box)
	Audio.play("ui_click")
	await get_tree().create_timer(0.35, true).timeout
	_ready_for_input = true


func _build_map() -> Control:
	var map := Panel.new()
	map.position = MAP_RECT.position
	map.size = MAP_RECT.size
	map.add_theme_stylebox_override("panel", _style(EDGE, 6))
	var lines := MapLines.new()
	lines.size = MAP_RECT.size
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(lines)
	var here := Vector2(COLUMNS[0], MAP_TOP + (MAP_RECT.size.y - MAP_TOP - 10.0) / 2.0)
	var here_node := _circle(HERE_SIZE, Color(0.5, 0.45, 0.4))
	here_node.position = here - Vector2.ONE * HERE_SIZE / 2.0
	_add_icon(here_node, FloorPlan.icon(FloorPlan.HERE_ICON), HERE_SIZE)
	map.add_child(here_node)
	_caption(map, "Most: %d." % GameState.depth, here + Vector2(0, HERE_SIZE / 2.0 + 4), DIM)
	# A felső sávban az oszlopok címe; alatta a csomópontok.
	var band := (MAP_RECT.size.y - MAP_TOP - 10.0) / options.size()
	for i in options.size():
		var plan := options[i]
		var at := Vector2(COLUMNS[1], MAP_TOP + band * (i + 0.5))
		lines.lines.append([here, at, GOLD.darkened(0.2), 3.0])
		var node := _option_node(i, plan)
		node.position = at - Vector2.ONE * NODE_SIZE / 2.0
		map.add_child(node)
		var number := UiStyle.label("[%d]" % (i + 1), 14, DIM)
		number.position = at + Vector2(-NODE_SIZE / 2.0 - 30, -NODE_SIZE / 2.0)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map.add_child(number)
		_caption(map, _plan_name(plan), at + Vector2(0, NODE_SIZE / 2.0 + 2), GOLD)
		# A következő utáni irányok: csak a számuk látszik.
		var after := maxi(1, int(plan.get("branches", 0)))
		for j in after:
			var spot := Vector2(COLUMNS[2], MAP_TOP + band * i + band * (j + 0.5) / after)
			lines.lines.append([at, spot, DIM.darkened(0.3), 2.0])
			var unknown := _circle(AFTER_SIZE, DIM.darkened(0.2))
			unknown.position = spot - Vector2.ONE * AFTER_SIZE / 2.0
			var mark := UiStyle.label("?", 20, DIM, true)
			mark.size = Vector2.ONE * AFTER_SIZE
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			unknown.add_child(mark)
			map.add_child(unknown)
	_caption(map, "%d. emelet" % int(options[0]["depth"]), Vector2(COLUMNS[1], 6), DIM)
	_caption(map, "%d. emelet" % (int(options[0]["depth"]) + 1), Vector2(COLUMNS[2], 6), DIM)
	return map


func _option_node(index: int, plan: Dictionary) -> Button:
	var node := Button.new()
	node.size = Vector2.ONE * NODE_SIZE
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_stylebox_override("normal", _style(EDGE, NODE_SIZE / 2.0))
	node.add_theme_stylebox_override("hover", _style(GOLD, NODE_SIZE / 2.0))
	node.add_theme_stylebox_override("pressed", _style(GOLD, NODE_SIZE / 2.0))
	_add_icon(node, FloorPlan.plan_icon(plan), NODE_SIZE)
	node.mouse_entered.connect(_show_info.bind(index))
	node.pressed.connect(_ask.bind(index))
	return node


func _circle(diameter: float, border: Color) -> Panel:
	var panel := Panel.new()
	panel.size = Vector2.ONE * diameter
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(border, diameter / 2.0))
	return panel


func _add_icon(parent: Control, texture: Texture2D, diameter: float) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side := minf(ICON_SIZE, diameter * 0.7)
	icon.size = Vector2.ONE * side
	icon.position = Vector2.ONE * (diameter - side) / 2.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)


func _caption(parent: Control, text: String, top_center: Vector2, color: Color) -> void:
	var label := UiStyle.label(text, 14, color, true)
	label.size = Vector2(240, 20)
	label.position = top_center - Vector2(120, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)


func _build_info() -> Control:
	var panel := PanelContainer.new()
	panel.position = INFO_RECT.position
	panel.custom_minimum_size = INFO_RECT.size
	panel.size = INFO_RECT.size
	var style := _style(EDGE, 6)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 8)
	panel.add_child(_info)
	if options.size() == 1:
		_show_info(0)
	else:
		_line("Vidd az egeret egy lejáratra, és itt látod, mit tudsz róla.", 16, DIM)
	return panel


func _show_info(index: int) -> void:
	for child in _info.get_children():
		child.queue_free()
	var plan := options[index]
	_line("[%d] %s" % [index + 1, _plan_name(plan)], 24, GOLD)
	if plan.get("fixed", false):
		_line(String(plan["text"]), 16, GREEN)
	else:
		_line(String(FloorPlan.KINDS[plan["kind"]]["text"]), 16, GREEN)
		var hidden: Array = plan["hidden"]
		var category := String(plan["category"])
		var monsters := "vegyesen"
		if plan["kind"] == "graveyard":
			monsters = "csak élőholtak"
		elif plan["kind"] == "swarm":
			monsters = "főleg bogarak"
		elif hidden.has("category"):
			monsters = UNKNOWN
		elif not category.is_empty():
			monsters = category + " gyakoribbak"
		_line("Szörnyek: " + monsters, 17, TEXT)
		if plan.has("curse"):
			_line("Átok: ??? (megérkezéskor kiderül)", 17, Color(0.85, 0.6, 0.95))
		var range_ := FloorPlan.estimate(plan)
		_line("Szörnyek száma: " + (UNKNOWN if hidden.has("monsters") else "kb. %d–%d" % [range_.x, range_.y]), 17, TEXT)
		_line("Méret: " + (UNKNOWN if hidden.has("size") else String(FloorPlan.SIZE_NAMES[int(plan["size"])])), 17, TEXT)
		_line("Bolt: " + (UNKNOWN if hidden.has("shop") else "van" if plan["shop"] else "nincs"), 17, TEXT)
		_line("Szentély: " + (UNKNOWN if hidden.has("shrine") else "van" if plan["shrine"] else "nincs"), 17, TEXT)
	var after := int(plan.get("branches", 0))
	_line("Utána: " + ("egy út (nincs választás)" if after <= 1 else "%d irányba mehetsz tovább" % after), 17, DIM)


func _line(text: String, font_size: int, color: Color) -> void:
	var label := UiStyle.label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = INFO_RECT.size.x - 44
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_child(label)


func _plan_name(plan: Dictionary) -> String:
	return String(plan["name"]) if plan.get("fixed", false) else String(FloorPlan.KINDS[plan["kind"]]["name"])


func _build_confirm(box: Control) -> void:
	_confirm = Control.new()
	_confirm.size = BOX
	_confirm.visible = false
	box.add_child(_confirm)
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.5)
	veil.size = BOX
	_confirm.add_child(veil)
	var panel := PanelContainer.new()
	var style := _style(GOLD, 8)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(520, 0)
	panel.position = Vector2((BOX.x - 520) / 2.0, 220)
	_confirm.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	_confirm_text = UiStyle.label("", 22, TEXT)
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_confirm_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var yes := MenuStyle.button("Igen (Enter)")
	yes.custom_minimum_size = Vector2(200, 50)
	yes.pressed.connect(func() -> void: _choose(_asking))
	row.add_child(yes)
	var no := MenuStyle.button("Nem (Esc)")
	no.custom_minimum_size = Vector2(200, 50)
	no.pressed.connect(_cancel_ask)
	row.add_child(no)


func _ask(index: int) -> void:
	if not _ready_for_input:
		return
	_show_info(index)
	_asking = index
	_confirm_text.text = "Biztosan ide mész?\n%s — %d. emelet" % [_plan_name(options[index]), int(options[index]["depth"])]
	_confirm.visible = true
	Audio.play("ui_click")


func _cancel_ask() -> void:
	_asking = -1
	_confirm.visible = false


func _style(border: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(int(radius))
	return style


func _choose(index: int) -> void:
	if not _ready_for_input or index < 0:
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
	if _asking >= 0:
		if event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_choose(_asking)
		elif event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_cancel_ask()
		return
	if key >= KEY_1 and key < KEY_1 + options.size():
		get_viewport().set_input_as_handled()
		_ask(key - KEY_1)
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


## A térkép vonalai: [from, to, szín, vastagság].
class MapLines extends Control:
	var lines: Array = []

	func _draw() -> void:
		for line: Array in lines:
			draw_line(line[0], line[1], line[2], line[3], true)
