class_name PauseSettingsUI
extends CanvasLayer

## Cozy Pause & Settings Menu:
##  - Toggle Pet Chaos Events ON/OFF + "Summon Chaos Pet Now!" fun button
##  - Toggle Retro Pixel Camera Shader ON/OFF + Pixel Size slider
##  - Audio Volume & Cozy Music-Box BGM toggle
##  - Mouse Sensitivity slider
##  - Save Progress, Reset Room, or Return to The Hallway!

signal resume_requested()
signal return_hallway_requested()
signal summon_pet_requested()
signal reset_room_requested()

var show_room_actions: bool = true

var _pet_check: CheckButton
var _pixel_check: CheckButton
var _bgm_check: CheckButton
var _vol_slider: HSlider
var _sens_slider: HSlider
var _hallway_btn: Button
var _summon_btn: Button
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
	dim.color = Color(0.05, 0.02, 0.10, 0.72)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -255
	panel.offset_bottom = 255
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.08, 0.25, 0.97)
	sb.border_color = Color(0.95, 0.62, 0.22)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "SORT ANYTHING! — PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "Resume Game  [Esc]"
	resume_btn.custom_minimum_size = Vector2(0, 42)
	resume_btn.pressed.connect(func(): resume_requested.emit())
	vbox.add_child(resume_btn)

	_pet_check = CheckButton.new()
	_pet_check.text = "Random Chaos Pet Visits (Dog & Cat!)"
	_pet_check.toggled.connect(_on_any_setting_changed)
	vbox.add_child(_pet_check)

	_pixel_check = CheckButton.new()
	_pixel_check.text = "Retro Pixel-Art Camera Shader"
	_pixel_check.toggled.connect(_on_any_setting_changed)
	vbox.add_child(_pixel_check)

	_bgm_check = CheckButton.new()
	_bgm_check.text = "Cozy Candy-Shop Music Box"
	_bgm_check.toggled.connect(_on_any_setting_changed)
	vbox.add_child(_bgm_check)

	var vol_row := HBoxContainer.new()
	vbox.add_child(vol_row)
	var vol_lbl := Label.new()
	vol_lbl.text = "Master Volume:"
	vol_lbl.custom_minimum_size = Vector2(150, 0)
	vol_row.add_child(vol_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(_on_any_setting_changed)
	vol_row.add_child(_vol_slider)

	var sens_row := HBoxContainer.new()
	vbox.add_child(sens_row)
	var sens_lbl := Label.new()
	sens_lbl.text = "Mouse Look Speed:"
	sens_lbl.custom_minimum_size = Vector2(150, 0)
	sens_row.add_child(sens_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0008
	_sens_slider.max_value = 0.006
	_sens_slider.step = 0.0002
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sens_slider.value_changed.connect(_on_any_setting_changed)
	sens_row.add_child(_sens_slider)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	_summon_btn = Button.new()
	_summon_btn.text = "Summon Barnaby / Mochi Now! (Chaos Event)"
	_summon_btn.custom_minimum_size = Vector2(0, 38)
	_summon_btn.pressed.connect(func():
		visible = false
		summon_pet_requested.emit()
	)
	vbox.add_child(_summon_btn)

	_hallway_btn = Button.new()
	_hallway_btn.text = "Save & Return to The Hallway"
	_hallway_btn.custom_minimum_size = Vector2(0, 38)
	_hallway_btn.pressed.connect(func(): return_hallway_requested.emit())
	vbox.add_child(_hallway_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "Fresh Start (Re-fill All 10,000 Candies)"
	_reset_btn.custom_minimum_size = Vector2(0, 36)
	_reset_btn.pressed.connect(func(): reset_room_requested.emit())
	vbox.add_child(_reset_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Save & Quit Desktop"
	quit_btn.custom_minimum_size = Vector2(0, 36)
	quit_btn.pressed.connect(func():
		GameState.save_game()
		get_tree().quit()
	)
	vbox.add_child(quit_btn)


func open_menu(in_room: bool) -> void:
	show_room_actions = in_room
	_summon_btn.visible = in_room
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
