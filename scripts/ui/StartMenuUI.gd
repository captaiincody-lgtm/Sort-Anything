class_name StartMenuUI
extends CanvasLayer

## Ultra-Bubbly, Cutesy, Colorful Cozy Start Menu overlaid seamlessly on top of the live 3D Player Bedroom!
## Clicking New Game or Load Game fades the overlay away so you immediately assume control in your room!

signal new_game_requested()
signal load_game_requested()
signal settings_requested()
signal exit_requested()

var _root: Control
var _title_box: Control
var _letter_labels: Array[Label] = []
var _load_btn: Button
var _anim_t: float = 0.0


func _ready() -> void:
	layer = 25
	_build_ui()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Very soft warm strawberry-milk mist tint (keeps your live 3D bedroom bright & clearly visible!)
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.24, 0.10, 0.24, 0.16)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tint)

	var center := CenterContainer.new()
	center.anchor_left = 0.44
	center.anchor_right = 0.98
	center.anchor_top = 0.0
	center.anchor_bottom = 1.0
	_root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 15)
	center.add_child(vbox)

	# Extra-Bubbly Marshmallow-Cream Title Cloud Card ("Sort Anything!")
	_title_box = PanelContainer.new()
	_title_box.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PINK_BORDER, 34, 5, 10, 38, 20))
	vbox.add_child(_title_box)

	var title_v := VBoxContainer.new()
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 6)
	_title_box.add_child(title_v)

	var top_sparkles := Label.new()
	top_sparkles.text = "✦   ♥   ★   ♥   ✦"
	top_sparkles.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(top_sparkles, 16, CuteUI.PINK_BORDER)
	title_v.add_child(top_sparkles)

	# Bouncing Rainbow Bubbly Sniglet Letters for "Sort Anything!"
	var letters_row := HBoxContainer.new()
	letters_row.alignment = BoxContainer.ALIGNMENT_CENTER
	letters_row.add_theme_constant_override("separation", 2)
	title_v.add_child(letters_row)

	var palette := [
		Color(1.00, 0.42, 0.66), # strawberry pink
		Color(1.00, 0.62, 0.34), # peachy coral
		Color(0.98, 0.78, 0.22), # sunny butter
		Color(0.32, 0.82, 0.62), # pastel mint
		Color(0.38, 0.72, 0.98), # baby sky
		Color(0.72, 0.48, 0.96), # dreamy lavender
	]
	_letter_labels.clear()
	var title_str := "Sort Anything!"
	for i in range(title_str.length()):
		var ch := title_str.substr(i, 1)
		var l := Label.new()
		l.text = ch
		CuteUI.apply_display_font(l, 58, palette[i % palette.size()], Color(0.32, 0.14, 0.32), 10)
		letters_row.add_child(l)
		_letter_labels.append(l)

	var sub_pill := PanelContainer.new()
	sub_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sub_pill.add_theme_stylebox_override("panel", CuteUI.make_pill_box(Color(1.0, 0.92, 0.96), Color(1.0, 0.72, 0.86), 16, 2, 16, 4))
	title_v.add_child(sub_pill)

	var sub := Label.new()
	sub.text = "♥  A Cozy, Bubbly Little Sorting Adventure  ♥"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(sub, 15, CuteUI.INK_MID)
	sub_pill.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	# 4 Plump Pastel Jelly Buttons!
	var new_btn := Button.new()
	new_btn.text = "✦  New Game  ✦"
	new_btn.custom_minimum_size = Vector2(276, 56)
	CuteUI.style_jelly_button(new_btn, Color(0.64, 0.96, 0.80), CuteUI.MINT_BORDER, 22, true, 26)
	new_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_btn.pressed.connect(func(): new_game_requested.emit())
	vbox.add_child(new_btn)

	_load_btn = Button.new()
	_load_btn.text = "★  Load Game  ★"
	_load_btn.custom_minimum_size = Vector2(276, 56)
	CuteUI.style_jelly_button(_load_btn, Color(1.00, 0.90, 0.56), CuteUI.GOLD_BORDER, 22, true, 26)
	_load_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_load_btn.pressed.connect(func(): load_game_requested.emit())
	vbox.add_child(_load_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙  Settings  ⚙"
	set_btn.custom_minimum_size = Vector2(276, 54)
	CuteUI.style_jelly_button(set_btn, Color(0.78, 0.90, 1.00), CuteUI.SKY_BORDER, 21, true, 26)
	set_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	set_btn.pressed.connect(func(): settings_requested.emit())
	vbox.add_child(set_btn)

	var exit_btn := Button.new()
	exit_btn.text = "♥  Exit  ♥"
	exit_btn.custom_minimum_size = Vector2(276, 54)
	CuteUI.style_jelly_button(exit_btn, Color(1.00, 0.76, 0.88), CuteUI.PINK_BORDER, 21, true, 26)
	exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	exit_btn.pressed.connect(func(): exit_requested.emit())
	vbox.add_child(exit_btn)

	refresh_load_state()


func refresh_load_state() -> void:
	if _load_btn:
		var has_save := GameState.has_save_file()
		_load_btn.disabled = not has_save
		_load_btn.tooltip_text = "Continue your saved sorting progress!" if has_save else "No save file yet — start a New Game!"


func fade_out_and_hide() -> void:
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	await tw.finished
	visible = false
	_root.modulate.a = 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	if _title_box:
		_title_box.pivot_offset = _title_box.size * 0.5
		_title_box.rotation = sin(_anim_t * 1.4) * 0.012
	for i in range(_letter_labels.size()):
		var l: Label = _letter_labels[i]
		l.pivot_offset = l.size * 0.5
		l.rotation = sin(_anim_t * 2.6 + float(i) * 0.45) * 0.055
