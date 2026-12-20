class_name GarageNotebook
extends CanvasLayer

## Alice's pocket notebook: the ideas she's had in the garage. [T] opens it.
## Ideas show up as she works (see GarageCatalog.IDEAS "when"); thinking one through costs ideas.

signal closed()
signal idea_learned(id: String)

const PAPER := Color("f6efdc")
const INK := Color("2b2433")
const SCRIPT_FONT := preload("res://assets/fonts/alice_script.otf")

var state: Dictionary   # the garage state (GameState.garage_state)
var _list: VBoxContainer
var _bank: Label


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func open() -> void:
	visible = true
	_refresh()
	SoundManager.play_sfx("paper_rustle", 1.0, -6.0)


func close() -> void:
	if not visible:
		return
	visible = false
	SoundManager.play_sfx("paper_rustle", 0.85, -8.0)
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_shop"):
		get_viewport().set_input_as_handled()
		close()


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.06, 0.6)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var pad := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = Color("3a3140")
	sb.border_width_left = 14
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 30
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 16
	pad.add_theme_stylebox_override("panel", sb)
	pad.custom_minimum_size = Vector2(700, 560)
	center.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := Label.new()
	title.text = "Ideas for Dad's garage"
	title.add_theme_font_override("font", SCRIPT_FONT)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_bank = Label.new()
	CuteUI.apply_display_font(_bank, 18, Color("8a5a12"))
	head.add_child(_bank)
	var sub := Label.new()
	sub.text = "Every thing I put away gives me ideas. Better ways to do this occur to me as I go."
	CuteUI.apply_body_font(sub, 13, Color("6a5f70"))
	col.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var close_btn := Button.new()
	close_btn.text = "Put the notebook away  [T / Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	CuteUI.style_pill_button(close_btn, Color("e8dcc0"), Color("8a7a5a"), INK, 13)
	close_btn.pressed.connect(close)
	col.add_child(close_btn)


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var bank := int(state.get("ideas", 0))
	_bank.text = "%d ideas" % bank
	var known: Array = state.get("known", [])
	var avail: Array = state.get("available", [])
	for d in GarageCatalog.IDEAS:
		var id: String = d["id"]
		var row := PanelContainer.new()
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(1, 1, 1, 0.35) if known.has(id) else Color(0, 0, 0, 0.04)
		rs.border_color = Color("c9b88f")
		rs.border_width_bottom = 1
		rs.content_margin_left = 10
		rs.content_margin_right = 10
		rs.content_margin_top = 6
		rs.content_margin_bottom = 6
		row.add_theme_stylebox_override("panel", rs)
		_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 1)
		h.add_child(v)
		var name_l := Label.new()
		var body_l := Label.new()
		body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if known.has(id):
			name_l.text = "✓  " + str(d["name"])
			body_l.text = str(d["desc"])
		elif avail.has(id):
			name_l.text = "★  " + str(d["name"])
			body_l.text = str(d["desc"])
		else:
			name_l.text = "?  ..."
			body_l.text = str(d["hint"])
		name_l.add_theme_font_override("font", SCRIPT_FONT)
		name_l.add_theme_font_size_override("font_size", 24)
		name_l.add_theme_color_override("font_color", INK if (known.has(id) or avail.has(id)) else Color("8d8496"))
		v.add_child(name_l)
		CuteUI.apply_body_font(body_l, 13, Color("4b4352") if (known.has(id) or avail.has(id)) else Color("958c9c"))
		v.add_child(body_l)
		if avail.has(id) and not known.has(id):
			var b := Button.new()
			var cost := int(d["cost"])
			b.text = "Think it through  (%d)" % cost
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = bank < cost
			CuteUI.style_pill_button(b, Color("ffe1a0") if bank >= cost else Color("e3ddd0"), Color("b88a2a"), INK, 13)
			b.pressed.connect(_learn.bind(id))
			h.add_child(b)


func _learn(id: String) -> void:
	var d := GarageCatalog.idea(id)
	var cost := int(d["cost"])
	if int(state.get("ideas", 0)) < cost:
		return
	state["ideas"] = int(state.get("ideas", 0)) - cost
	var known: Array = state.get("known", [])
	known.append(id)
	state["known"] = known
	SoundManager.play_sfx("idea_ding", 1.0, -3.0)
	idea_learned.emit(id)
	_refresh()
