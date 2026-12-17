class_name PauseSettingsUI
extends CanvasLayer

## Super-Cute Bubbly Pastel Pause, Controls Notebook & Settings Planner:
##  - Complete Controls Guide inside a cozy buttercream notebook page
##  - Toggle Random Pet Visits, Retro Pixel Shader, Cozy Music, Volume & Mouse Sensitivity
##  - Color Vision (colorblind) filter: type, strength meter & simulate preview (ColorVision autoload)
##  - Save & Return to Hallway, Fresh Start, or Quit Desktop

signal resume_requested()
signal return_hallway_requested()
signal reset_room_requested()

var show_room_actions: bool = true

var _pixel_check: CheckButton
var _bgm_check: CheckButton
var _vol_slider: HSlider
var _sens_slider: HSlider
var _cv_name: Label
var _cv_desc: Label
var _cv_slider: HSlider
var _cv_pct: Label
var _cv_preview: CheckButton
var _hallway_btn: Button
var _reset_btn: Button


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.24, 0.10, 0.28, 0.56)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -445
	panel.offset_right = 445
	panel.offset_top = -322
	panel.offset_bottom = 322
	panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.LAVENDER_BORDER, 30, 5, 9, 24, 20))
	root.add_child(panel)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 14)
	panel.add_child(outer_v)

	var title := Label.new()
	title.text = "✦  Sort Anything! — Paused  ✦"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(title, 28, CuteUI.INK_ACCENT)
	outer_v.add_child(title)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_v.add_child(cols)

	# --- LEFT COLUMN: Cozy Settings & Navigation ---
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 9)
	cols.add_child(left_v)

	var resume_btn := Button.new()
	resume_btn.text = "♥  Resume Game  [Esc]"
	resume_btn.custom_minimum_size = Vector2(0, 44)
	CuteUI.style_jelly_button(resume_btn, Color(0.64, 0.96, 0.80), CuteUI.MINT_BORDER, 18, true, 20)
	resume_btn.pressed.connect(func():
		get_tree().paused = false
		resume_requested.emit()
	)
	left_v.add_child(resume_btn)

	_pixel_check = CheckButton.new()
	_pixel_check.text = "Retro Pixel-Art Camera Shader"
	CuteUI.style_cozy_check(_pixel_check, 14)
	_pixel_check.toggled.connect(_on_any_setting_changed)
	left_v.add_child(_pixel_check)

	_bgm_check = CheckButton.new()
	_bgm_check.text = "Room Music Soundtrack"
	CuteUI.style_cozy_check(_bgm_check, 14)
	_bgm_check.toggled.connect(_on_any_setting_changed)
	left_v.add_child(_bgm_check)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 8)
	left_v.add_child(vol_row)
	var vol_lbl := Label.new()
	vol_lbl.text = "Master Volume:"
	vol_lbl.custom_minimum_size = Vector2(142, 0)
	CuteUI.apply_body_font(vol_lbl, 14, CuteUI.INK_DARK)
	vol_row.add_child(vol_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.style_cozy_slider(_vol_slider)
	_vol_slider.value_changed.connect(_on_any_setting_changed)
	vol_row.add_child(_vol_slider)

	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 8)
	left_v.add_child(sens_row)
	var sens_lbl := Label.new()
	sens_lbl.text = "Mouse Look Speed:"
	sens_lbl.custom_minimum_size = Vector2(142, 0)
	CuteUI.apply_body_font(sens_lbl, 14, CuteUI.INK_DARK)
	sens_row.add_child(sens_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0008
	_sens_slider.max_value = 0.006
	_sens_slider.step = 0.0002
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.style_cozy_slider(_sens_slider)
	_sens_slider.value_changed.connect(_on_any_setting_changed)
	sens_row.add_child(_sens_slider)

	_build_color_vision(left_v)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	left_v.add_child(spacer)

	_hallway_btn = Button.new()
	_hallway_btn.text = "← Save & Return to The Hallway"
	_hallway_btn.custom_minimum_size = Vector2(0, 40)
	CuteUI.style_jelly_button(_hallway_btn, Color(0.80, 0.90, 1.00), CuteUI.SKY_BORDER, 15, true, 18)
	_hallway_btn.pressed.connect(func():
		get_tree().paused = false
		return_hallway_requested.emit()
	)
	left_v.add_child(_hallway_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "↻ Fresh Start (Re-fill All 10,000 Candies)"
	_reset_btn.custom_minimum_size = Vector2(0, 38)
	CuteUI.style_jelly_button(_reset_btn, Color(1.00, 0.90, 0.62), CuteUI.GOLD_BORDER, 14, true, 18)
	_reset_btn.pressed.connect(func():
		get_tree().paused = false
		reset_room_requested.emit()
	)
	left_v.add_child(_reset_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Save & Quit Desktop"
	quit_btn.custom_minimum_size = Vector2(0, 38)
	CuteUI.style_jelly_button(quit_btn, Color(1.00, 0.78, 0.88), CuteUI.PINK_BORDER, 15, true, 18)
	quit_btn.pressed.connect(func():
		GameState.save_game()
		get_tree().quit()
	)
	left_v.add_child(quit_btn)

	# --- RIGHT COLUMN: Cozy Buttercream Controls Notebook ---
	var ctrl_panel := PanelContainer.new()
	ctrl_panel.custom_minimum_size = Vector2(390, 0)
	ctrl_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.BUTTER_BG, CuteUI.PEACH_BORDER, 24, 3, 6, 18, 14))
	cols.add_child(ctrl_panel)

	var ctrl_v := VBoxContainer.new()
	ctrl_v.add_theme_constant_override("separation", 8)
	ctrl_panel.add_child(ctrl_v)

	var ctrl_title := Label.new()
	ctrl_title.text = "★ Controls Guide ★"
	ctrl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(ctrl_title, 20, CuteUI.INK_GOLD)
	ctrl_v.add_child(ctrl_title)

	var ctrl_body := Label.new()
	ctrl_body.text = (
		"MOVEMENT\n"
		+ "  [W A S D] — Walk    [Shift] — Sprint\n"
		+ "  [Space] — Hop    [C / Ctrl] — Crouch (2×C Prone)\n\n"
		+ "FINGER SORTING & PILES\n"
		+ "  [Left-Click] — Pick up ANY candy you look at\n"
		+ "    (Starts at 1 pc — upgrade to hold 2–8 assorted!)\n"
		+ "  [Mouse Wheel] — Switch active candy in mixed hand\n"
		+ "  [Left-Click on Jar] — Pour matching candy into Jar\n"
		+ "  [Right-Click / F] — Put down active candy into a pile\n"
		+ "  [R / Right-Click] — Scoop PURE same-type pile\n\n"
		+ "JARS, RATS & BEDROOM\n"
		+ "  [E] — Move Jar / Move Rat Drop Spot / Pat Rat\n"
		+ "        Wall Phone / Window / TV / Frank\n"
		+ "  [T] — Call Shop Hotline (555-SORT)\n"
		+ "  [Tab] — Trinket Binder    [Q] — Candy Radar\n"
		+ "  [Esc] — Pause & Controls"
	)
	CuteUI.apply_body_font(ctrl_body, 13, CuteUI.INK_DARK)
	ctrl_v.add_child(ctrl_body)


func _build_color_vision(parent: VBoxContainer) -> void:
	## Colorblind support: vision type (◀ ▶), filter strength meter, and a simulate-preview toggle.
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(0.93, 0.95, 1.0), CuteUI.SKY_BORDER, 16, 2, 4, 10, 7))
	parent.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)

	var type_row := HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 6)
	v.add_child(type_row)
	var lbl := Label.new()
	lbl.text = "Color Vision:"
	lbl.custom_minimum_size = Vector2(122, 0)
	CuteUI.apply_body_font(lbl, 14, CuteUI.INK_DARK)
	type_row.add_child(lbl)
	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.tooltip_text = "Previous color vision type"
	CuteUI.style_pill_button(prev_btn, Color(0.80, 0.90, 1.00), CuteUI.SKY_BORDER, CuteUI.INK_DARK, 13)
	prev_btn.pressed.connect(func(): _cycle_color_vision(-1))
	type_row.add_child(prev_btn)
	_cv_name = Label.new()
	_cv_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cv_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_body_font(_cv_name, 14, CuteUI.INK_ACCENT)
	type_row.add_child(_cv_name)
	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.tooltip_text = "Next color vision type"
	CuteUI.style_pill_button(next_btn, Color(0.80, 0.90, 1.00), CuteUI.SKY_BORDER, CuteUI.INK_DARK, 13)
	next_btn.pressed.connect(func(): _cycle_color_vision(1))
	type_row.add_child(next_btn)

	_cv_desc = Label.new()
	_cv_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cv_desc.custom_minimum_size = Vector2(0, 30)
	CuteUI.apply_body_font(_cv_desc, 11, CuteUI.INK_DARK)
	v.add_child(_cv_desc)

	var str_row := HBoxContainer.new()
	str_row.add_theme_constant_override("separation", 8)
	v.add_child(str_row)
	var str_lbl := Label.new()
	str_lbl.text = "Filter Strength:"
	str_lbl.custom_minimum_size = Vector2(122, 0)
	CuteUI.apply_body_font(str_lbl, 14, CuteUI.INK_DARK)
	str_row.add_child(str_lbl)
	_cv_slider = HSlider.new()
	_cv_slider.min_value = 0.0
	_cv_slider.max_value = 2.0
	_cv_slider.step = 0.05
	_cv_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cv_slider.tooltip_text = "0% = no change, 100% = recommended, up to 200% for a stronger shift"
	CuteUI.style_cozy_slider(_cv_slider)
	_cv_slider.value_changed.connect(func(val: float):
		GameState.set_color_vision(GameState.colorblind_mode, val)
		_refresh_color_vision()
	)
	str_row.add_child(_cv_slider)
	_cv_pct = Label.new()
	_cv_pct.custom_minimum_size = Vector2(46, 0)
	_cv_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CuteUI.apply_body_font(_cv_pct, 13, CuteUI.INK_DARK)
	str_row.add_child(_cv_pct)

	_cv_preview = CheckButton.new()
	_cv_preview.text = "Preview: simulate this color vision"
	_cv_preview.tooltip_text = "Shows roughly what a player with this color vision sees (not saved).\nSet Filter Strength to 0% for the uncorrected view."
	CuteUI.style_cozy_check(_cv_preview, 12)
	_cv_preview.toggled.connect(func(on: bool):
		ColorVision.set_preview(on)
	)
	v.add_child(_cv_preview)


func _cycle_color_vision(step: int) -> void:
	GameState.set_color_vision(ColorVision.cycle(GameState.colorblind_mode, step), GameState.colorblind_strength)
	_refresh_color_vision()


func _refresh_color_vision() -> void:
	var info: Dictionary = ColorVision.type_info(GameState.colorblind_mode)
	var is_off: bool = int(info["axis"]) == 0
	_cv_name.text = str(info["name"])
	_cv_desc.text = str(info["desc"])
	_cv_slider.set_value_no_signal(GameState.colorblind_strength)
	_cv_slider.editable = not is_off
	_cv_pct.text = "%d%%" % roundi(GameState.colorblind_strength * 100.0)
	_cv_preview.disabled = is_off
	_cv_preview.set_pressed_no_signal(ColorVision.preview and not is_off)
	if is_off and ColorVision.preview:
		ColorVision.set_preview(false)


var _open_frame: int = -1


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") and Engine.get_process_frames() > _open_frame:
		get_tree().paused = false
		resume_requested.emit()
		get_viewport().set_input_as_handled()


func open_menu(in_room: bool, show_reset: bool = true) -> void:
	_open_frame = Engine.get_process_frames()
	show_room_actions = in_room
	_hallway_btn.visible = in_room
	_reset_btn.visible = in_room and show_reset

	_pixel_check.set_pressed_no_signal(GameState.pixel_camera_enabled)
	_bgm_check.set_pressed_no_signal(GameState.bgm_enabled)
	_vol_slider.set_value_no_signal(GameState.master_volume)
	_sens_slider.set_value_no_signal(GameState.mouse_sensitivity)
	_refresh_color_vision()
	visible = true
	get_tree().paused = true


func _on_any_setting_changed(_val = null) -> void:
	GameState.update_settings(
		true,
		_pixel_check.button_pressed,
		GameState.pixel_size,
		_sens_slider.value,
		_vol_slider.value,
		_bgm_check.button_pressed
	)
