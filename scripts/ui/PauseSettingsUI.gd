class_name PauseSettingsUI
extends CanvasLayer

## Cozy Pause, Controls Guide & Settings Menu:
##  - Complete Controls Guide (moved out of HUD for a clean screen!)
##  - Toggle Random Pet Visits, Retro Pixel Shader, Cozy Music, Volume & Mouse Sensitivity
##  - Save & Return to Hallway, Fresh Start, or Quit Desktop (chaos event button removed!)

signal resume_requested()
signal return_hallway_requested()
signal reset_room_requested()

var show_room_actions: bool = true

var _pet_check: CheckButton
var _pixel_check: CheckButton
var _bgm_check: CheckButton
var _vol_slider: HSlider
var _sens_slider: HSlider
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
	dim.color = Color(0.05, 0.02, 0.10, 0.74)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -420
	panel.offset_right = 420
	panel.offset_top = -265
	panel.offset_bottom = 265
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.08, 0.24, 0.97)
	sb.border_color = Color(0.95, 0.62, 0.22)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 12)
	panel.add_child(outer_v)

	var title := Label.new()
	title.text = "SORT ANYTHING! — PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	outer_v.add_child(title)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_v.add_child(cols)

	# --- LEFT COLUMN: Settings & Navigation ---
	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 9)
	cols.add_child(left_v)

	var resume_btn := Button.new()
	resume_btn.text = "Resume Game  [Esc]"
	resume_btn.custom_minimum_size = Vector2(0, 40)
	resume_btn.pressed.connect(func(): resume_requested.emit())
	left_v.add_child(resume_btn)

	_pet_check = CheckButton.new()
	_pet_check.text = "Random Chaos Pet Visits (Dog & Cat)"
	_pet_check.toggled.connect(_on_any_setting_changed)
	left_v.add_child(_pet_check)

	_pixel_check = CheckButton.new()
	_pixel_check.text = "Retro Pixel-Art Camera Shader"
	_pixel_check.toggled.connect(_on_any_setting_changed)
	left_v.add_child(_pixel_check)

	_bgm_check = CheckButton.new()
	_bgm_check.text = "Room Music Soundtrack"
	_bgm_check.toggled.connect(_on_any_setting_changed)
	left_v.add_child(_bgm_check)

	var vol_row := HBoxContainer.new()
	left_v.add_child(vol_row)
	var vol_lbl := Label.new()
	vol_lbl.text = "Master Volume:"
	vol_lbl.custom_minimum_size = Vector2(138, 0)
	vol_row.add_child(vol_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(_on_any_setting_changed)
	vol_row.add_child(_vol_slider)

	var sens_row := HBoxContainer.new()
	left_v.add_child(sens_row)
	var sens_lbl := Label.new()
	sens_lbl.text = "Mouse Look Speed:"
	sens_lbl.custom_minimum_size = Vector2(138, 0)
	sens_row.add_child(sens_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0008
	_sens_slider.max_value = 0.006
	_sens_slider.step = 0.0002
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sens_slider.value_changed.connect(_on_any_setting_changed)
	sens_row.add_child(_sens_slider)

	left_v.add_child(HSeparator.new())

	_hallway_btn = Button.new()
	_hallway_btn.text = "Save & Return to The Hallway"
	_hallway_btn.custom_minimum_size = Vector2(0, 36)
	_hallway_btn.pressed.connect(func(): return_hallway_requested.emit())
	left_v.add_child(_hallway_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "Fresh Start (Re-fill All 10,000 Candies)"
	_reset_btn.custom_minimum_size = Vector2(0, 34)
	_reset_btn.pressed.connect(func(): reset_room_requested.emit())
	left_v.add_child(_reset_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Save & Quit Desktop"
	quit_btn.custom_minimum_size = Vector2(0, 34)
	quit_btn.pressed.connect(func():
		GameState.save_game()
		get_tree().quit()
	)
	left_v.add_child(quit_btn)

	# --- RIGHT COLUMN: Clean Controls Guide ---
	var ctrl_panel := PanelContainer.new()
	ctrl_panel.custom_minimum_size = Vector2(360, 0)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.10, 0.05, 0.18, 0.92)
	csb.border_color = Color(0.62, 0.38, 0.90, 0.75)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(10)
	csb.set_content_margin_all(14)
	ctrl_panel.add_theme_stylebox_override("panel", csb)
	cols.add_child(ctrl_panel)

	var ctrl_v := VBoxContainer.new()
	ctrl_v.add_theme_constant_override("separation", 6)
	ctrl_panel.add_child(ctrl_v)

	var ctrl_title := Label.new()
	ctrl_title.text = "CONTROLS GUIDE"
	ctrl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_title.add_theme_font_size_override("font_size", 18)
	ctrl_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.38))
	ctrl_v.add_child(ctrl_title)

	var ctrl_body := Label.new()
	ctrl_body.text = (
		"MOVEMENT\n"
		+ "  [W A S D] — Walk    [Shift] — Sprint\n"
		+ "  [Space] — Hop    [C / Ctrl] — Kneel / Crouch\n\n"
		+ "FINGER SORTING & PILES\n"
		+ "  [Left-Click] — Pick up candy with fingers\n"
		+ "    (Hold to pull 2–5 matching pcs once upgraded!)\n"
		+ "  [Left-Click on Jar] — Deposit held candy into Jar\n"
		+ "  [Right-Click / F] — Put down held candy into a pile\n"
		+ "  [R / Right-Click] — Scoop PURE same-type pile\n"
		+ "    (Up to 12 pcs, upgradable to 24 pcs!)\n\n"
		+ "BEDROOM & INTERACTIONS\n"
		+ "  [E] — Wall Phone (555-SORT) / Pay & Pat Rat /\n"
		+ "        Carry Full Jar / Window Delivery / CRT TV / Frank\n"
		+ "  [Tab] — Interactive Trinket Binder\n"
		+ "  [U] — Dial Sorting Hotline    [Q] — Candy Radar\n"
		+ "  [Esc] — Pause & Controls"
	)
	ctrl_body.add_theme_font_size_override("font_size", 13)
	ctrl_body.add_theme_color_override("font_color", Color(0.94, 0.90, 1.0))
	ctrl_v.add_child(ctrl_body)


func open_menu(in_room: bool) -> void:
	show_room_actions = in_room
	_hallway_btn.visible = in_room
	_reset_btn.visible = in_room

	_pet_check.set_pressed_no_signal(GameState.pet_chaos_enabled)
	_pixel_check.set_pressed_no_signal(GameState.pixel_camera_enabled)
	_bgm_check.set_pressed_no_signal(GameState.bgm_enabled)
	_vol_slider.set_value_no_signal(GameState.master_volume)
	_sens_slider.set_value_no_signal(GameState.mouse_sensitivity)
	visible = true


func _on_any_setting_changed(_val = null) -> void:
	GameState.update_settings(
		_pet_check.button_pressed,
		_pixel_check.button_pressed,
		GameState.pixel_size,
		_sens_slider.value,
		_vol_slider.value,
		_bgm_check.button_pressed
	)
