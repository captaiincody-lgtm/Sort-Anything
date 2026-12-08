class_name StartMenuUI
extends CanvasLayer

## Cozy, colorful, non-Halloween Start Menu overlaid seamlessly on top of the live 3D Player Bedroom!
## Clicking New Game or Load Game fades the overlay away so you immediately assume control in your room!

signal new_game_requested()
signal load_game_requested()
signal settings_requested()
signal exit_requested()

var _root: Control
var _title_box: Control
var _load_btn: Button
var _anim_t: float = 0.0


func _ready() -> void:
	layer = 25
	_build_ui()


func _make_btn_style(bg: Color, border: Color, shadow: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(18)
	sb.shadow_color = shadow
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _style_cozy_button(btn: Button, bg: Color, border: Color) -> void:
	btn.custom_minimum_size = Vector2(260, 52)
	btn.add_theme_font_size_override("font_size", 21)
	btn.add_theme_color_override("font_color", Color(0.16, 0.09, 0.22))
	btn.add_theme_color_override("font_hover_color", Color(0.08, 0.04, 0.14))
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.38, 0.48, 0.72))
	btn.add_theme_stylebox_override("normal", _make_btn_style(bg, border, Color(0.12, 0.06, 0.18, 0.35)))
	btn.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.10), Color.WHITE, Color(0.12, 0.06, 0.18, 0.45)))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(bg.darkened(0.08), border, Color(0.12, 0.06, 0.18, 0.2)))
	btn.add_theme_stylebox_override("disabled", _make_btn_style(Color(0.55, 0.52, 0.60, 0.62), Color(0.68, 0.65, 0.72, 0.65), Color(0, 0, 0, 0.15)))


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Very soft warm cozy vignette tint (keeps your live 3D bedroom bright & clearly visible!)
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.12, 0.06, 0.16, 0.22)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tint)

	# Left-of-center cozy floating title & menu stack so you can see your bedroom behind & beside it!
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	# Colorful Bouncy Cozy Title Card ("Sort Anything!")
	_title_box = PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.99, 0.95, 0.90, 0.94)
	tsb.border_color = Color(1.0, 0.58, 0.78)
	tsb.set_border_width_all(5)
	tsb.set_corner_radius_all(26)
	tsb.shadow_color = Color(0.16, 0.07, 0.22, 0.42)
	tsb.shadow_size = 12
	tsb.shadow_offset = Vector2(0, 6)
	tsb.content_margin_left = 34
	tsb.content_margin_right = 34
	tsb.content_margin_top = 18
	tsb.content_margin_bottom = 18
	_title_box.add_theme_stylebox_override("panel", tsb)
	vbox.add_child(_title_box)

	var title_v := VBoxContainer.new()
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 4)
	_title_box.add_child(title_v)

	# Rainbow cozy letters row for "Sort Anything!"
	var letters_row := HBoxContainer.new()
	letters_row.alignment = BoxContainer.ALIGNMENT_CENTER
	letters_row.add_theme_constant_override("separation", 1)
	title_v.add_child(letters_row)

	var palette := [
		Color(0.96, 0.38, 0.58), # cozy berry pink
		Color(1.00, 0.58, 0.28), # warm peach
		Color(0.95, 0.76, 0.20), # sunny butter
		Color(0.32, 0.78, 0.56), # soft mint
		Color(0.34, 0.68, 0.95), # sky blue
		Color(0.68, 0.46, 0.94), # cozy lavender
	]
	var title_str := "Sort Anything!"
	for i in range(title_str.length()):
		var ch := title_str.substr(i, 1)
		var l := Label.new()
		l.text = ch
		l.add_theme_font_size_override("font_size", 52)
		l.add_theme_color_override("font_color", palette[i % palette.size()])
		l.add_theme_color_override("font_outline_color", Color(0.22, 0.12, 0.30))
		l.add_theme_constant_override("outline_size", 8)
		letters_row.add_child(l)

	var sub := Label.new()
	sub.text = "A Cozy Little Sorting Adventure"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.45, 0.32, 0.56))
	title_v.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	# 4 Colorful Cozy Buttons!
	var new_btn := Button.new()
	new_btn.text = "✦  New Game  ✦"
	_style_cozy_button(new_btn, Color(0.58, 0.94, 0.76), Color(0.26, 0.72, 0.52)) # Mint green!
	new_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_btn.pressed.connect(func(): new_game_requested.emit())
	vbox.add_child(new_btn)

	_load_btn = Button.new()
	_load_btn.text = "★  Load Game  ★"
	_style_cozy_button(_load_btn, Color(1.00, 0.88, 0.52), Color(0.88, 0.62, 0.18)) # Butter yellow!
	_load_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_load_btn.pressed.connect(func(): load_game_requested.emit())
	vbox.add_child(_load_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙  Settings  ⚙"
	_style_cozy_button(set_btn, Color(0.76, 0.88, 1.00), Color(0.38, 0.60, 0.90)) # Pastel sky blue!
	set_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	set_btn.pressed.connect(func(): settings_requested.emit())
	vbox.add_child(set_btn)

	var exit_btn := Button.new()
	exit_btn.text = "Exit"
	_style_cozy_button(exit_btn, Color(1.00, 0.72, 0.84), Color(0.86, 0.38, 0.60)) # Soft cozy pink!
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
		_title_box.rotation = sin(_anim_t * 1.4) * 0.015
