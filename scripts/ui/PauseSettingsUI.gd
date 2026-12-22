class_name PauseSettingsUI
extends CanvasLayer

## Two-page spiral planner shared by the title screen and all rooms.
signal resume_requested()
signal return_hallway_requested()
signal reset_room_requested()

const Art := preload("res://scripts/ui/RibbonArt.gd")
var _heading: Label
var _resume: Button
var _guide: VBoxContainer
var show_room_actions: bool = true

var _pixel_check: CheckButton
var _gq_name: Label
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
	for button in find_children("*","BaseButton",true,false):
		button.add_theme_color_override("font_focus_color",Art.INK)
		button.add_theme_color_override("font_disabled_color",Color("76637b"))
	visible = false


const Planner := preload("res://scripts/ui/Planner.gd")
var _sheets: Array[VBoxContainer] = []
var _tabs: Array[Button] = []
var _mix := {}
var _chapter: Label
var _how_btn: Button
var _how_room := ""
var _buttons: VBoxContainer

func _caption(parent: Control, title: String, pt: int, color: Color) -> Label:
	var l := Label.new()
	l.text = title
	CuteUI.apply_display_font(l,pt,color)
	parent.add_child(l)
	return l

func _action(parent: Control, title: String, tint: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 40
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CuteUI.apply_display_font(b,16,Art.INK)
	for state in ["font_hover_color","font_pressed_color"]: b.add_theme_color_override(state,Art.INK)
	b.add_theme_stylebox_override("normal",Art.box(tint,tint.darkened(.27),12,2))
	b.add_theme_stylebox_override("hover",Art.box(tint.lightened(.23),Art.BERRY,12,2))
	b.add_theme_stylebox_override("pressed",Art.box(tint.darkened(.12),Art.PLUM,12,2))
	b.add_theme_stylebox_override("focus",Art.box(Color.TRANSPARENT,Art.PLUM,12,2))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _slider(v: VBoxContainer, title: String, low: float, high: float, step: float) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	row.custom_minimum_size.y = 30
	v.add_child(row)
	var label := Label.new()
	label.custom_minimum_size.x = 126
	label.text = title
	CuteUI.apply_body_font(label,16,Art.INK)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.style_cozy_slider(slider)
	row.add_child(slider)
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = 51
	CuteUI.apply_body_font(value,15,Art.PLUM)
	row.add_child(value)
	slider.value_changed.connect(func(_n): value.text = "%d%%" % roundi(slider.ratio*100))
	return slider

func _show_sheet(idx: int) -> void:
	for i in _tabs.size():
		_sheets[i].visible = i==idx
		_tabs[i].add_theme_stylebox_override("normal",Art.box(Art.GOLD if i==idx else Color("eddcda"),Art.PLUM if i==idx else Color("d9b7c7"),9,2))
		_tabs[i].set_pressed_no_signal(i==idx)
	if visible: SoundManager.play_sfx("paper_rustle",1.15,-14.)

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color("150e25c0")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Planner.new()
	panel.size = Vector2(1028,662)
	dim.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	_heading = _caption(panel,"",29,Art.PLUM)
	_heading.position = Vector2(145,32)
	_chapter = _caption(panel,"Controls",26,Art.MILK)
	_chapter.position = Vector2(571,35)
	_how_btn = Button.new()
	_how_btn.text = "How this room works"
	CuteUI.style_pill_button(_how_btn, Color("ffd98a"), CuteUI.GOLD_BORDER, CuteUI.INK_DARK, 14)
	_how_btn.position = Vector2(571, 72)
	_how_btn.visible = false
	_how_btn.pressed.connect(func(): RoomGuide.open(self, _how_room))
	panel.add_child(_how_btn)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(52,111)
	tabs.size.x = 414
	tabs.add_theme_constant_override("separation",9)
	panel.add_child(tabs)
	for i in 2:
		_tabs.append(_action(tabs,["Game & display","Sound mixer"][i],Art.GOLD,_show_sheet.bind(i)))
		var page := VBoxContainer.new()
		panel.add_child(page)
		page.position = Vector2(52,168)
		page.size = Vector2(414,255)
		page.add_theme_constant_override("separation",13)
		_sheets.append(page)
	_pixel_check = CheckButton.new()
	_pixel_check.text = "Retro pixel filter"
	CuteUI.style_cozy_check(_pixel_check,16)
	_pixel_check.toggled.connect(_on_any_setting_changed)
	# pixel filter and graphics quality share a line, so the sheet stays the same height
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	_sheets[0].add_child(top)
	_pixel_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_pixel_check)
	var gq_lbl := Label.new()
	gq_lbl.text = "Graphics"
	CuteUI.apply_body_font(gq_lbl, 15, CuteUI.INK_DARK)
	top.add_child(gq_lbl)
	for step in [-1, 1]:
		var b := Button.new()
		b.text = "◀" if step < 0 else "▶"
		b.tooltip_text = "Lower graphics quality" if step < 0 else "Higher graphics quality"
		CuteUI.style_pill_button(b, Color(0.80, 0.90, 1.00), CuteUI.SKY_BORDER, CuteUI.INK_DARK, 13)
		b.pressed.connect(_cycle_graphics.bind(step))
		top.add_child(b)
		if step < 0:
			_gq_name = Label.new()
			_gq_name.custom_minimum_size.x = 66
			_gq_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_gq_name.mouse_filter = Control.MOUSE_FILTER_PASS
			CuteUI.apply_body_font(_gq_name, 15, Art.PLUM)
			top.add_child(_gq_name)
	_sens_slider = _slider(_sheets[0],"Mouse speed",.0008,.006,.0002)
	_sens_slider.value_changed.connect(_on_any_setting_changed)
	_build_color_vision(_sheets[0])
	_bgm_check = CheckButton.new()
	_bgm_check.text = "Background music"
	CuteUI.style_cozy_check(_bgm_check,16)
	_bgm_check.toggled.connect(_on_any_setting_changed)
	_sheets[1].add_child(_bgm_check)
	_vol_slider = _slider(_sheets[1],"Master",0.,1.,.05)
	_vol_slider.value_changed.connect(_on_any_setting_changed)
	for key in ["Music","Effects","Ambience"]:
		var slider := _slider(_sheets[1],key,0.,1.,.05)
		_mix[key] = slider
		slider.value_changed.connect(_on_any_setting_changed)
	_buttons = VBoxContainer.new()
	panel.add_child(_buttons)
	_buttons.position = Vector2(52,420)
	_buttons.size = Vector2(414,193)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	_buttons.add_theme_constant_override("separation",9)
	_resume = _action(_buttons,"Resume",Art.TEAL,func():
		get_tree().paused = false
		resume_requested.emit()
	)
	_hallway_btn = _action(_buttons,"Save & return to hallway",Color("bddefe"),func():
		get_tree().paused = false
		return_hallway_requested.emit()
	)
	_reset_btn = _action(_buttons,"Refill all 10,000 candies",Art.GOLD,func():
		if _reset_btn.text.begins_with("Refill"):
			_reset_btn.text = "Confirm fresh start?"
			return
		get_tree().paused = false
		reset_room_requested.emit()
	)
	_action(_buttons,"Save & quit to desktop",Art.PINK,func():
		GameState.save_game()
		get_tree().quit()
	)
	_guide = VBoxContainer.new()
	panel.add_child(_guide)
	_guide.position = Vector2(571,104)
	_guide.size = Vector2(407,510)
	_guide.add_theme_constant_override("separation",7)
	_guide.alignment = BoxContainer.ALIGNMENT_CENTER

func _section(title: String, rows: Array) -> void:
	var nameplate := Label.new()
	nameplate.text = title
	CuteUI.apply_display_font(nameplate,18,Art.PINK)
	_guide.add_child(nameplate)
	for row in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",12)
		_guide.add_child(line)
		var key := Label.new()
		key.text = row[0]
		key.custom_minimum_size.x = 104
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_stylebox_override("normal",Art.box(Color("54334f"),Art.PLUM,7,0,6,3))
		CuteUI.apply_body_font(key,15,Art.GOLD)
		line.add_child(key)
		var action := Label.new()
		action.text = row[1]
		CuteUI.apply_body_font(action,16,Art.MILK)
		line.add_child(action)


func _controls() -> void:
	for child in _guide.get_children():
		_guide.remove_child(child)
		child.queue_free()
	var room := get_parent().scene_file_path.get_file().get_basename()
	_how_room = room
	_how_btn.visible = RoomGuide.has_guide(room)
	_section("Movement", [["W A S D","Walk"],["Shift","Sprint"],["Space","Jump"],["C / Ctrl","Crouch / double C for prone"]])
	var actions := [["Tab","Open trinket binder"],["Esc","Pause or go back"]]
	match room:
		"AquariumRoom":
			_section("Aquarium", [["Left click","Swing net or deposit fish"],["Right click","Throw pellets"],["Scroll","Choose pellet type"],["W / Space","Climb up a ladder"],["S / C","Climb down a ladder"]])
		"PotionRoom":
			_section("Potion library", [["Left click","Pick up or pour a vial"],["Right click","Set down the right vial"],["Scroll","Swap hands"],["E","Pour from right to left"],["Z","Undo a pour"]])
		"ButtonRoom":
			_section("Button parlour", [["Left click","Pick up or file buttons"],["Scroll","Switch button type"],["E","Interact or tip the tin"],["Q","Ping nearby buttons"]])
		"CandyRoom":
			_section("Candy sorting", [["Left click","Pick up or fill a jar"],["Scroll","Switch candy type"],["F / RMB","Put down, or take one from a jar"],["R","Scoop a matching pile"],["E","Move a jar, pick for a rat or spider"],["Q","Ping nearby candy"]])
		"ArcadeRoom":
			_section("Prize Vault", [["Hold LMB","Collect prizes with the vac"],["Left click","Toss into a matching hoop"],["E","Use a claw machine"]])
		"BookshopRoom":
			_section("Moon & Moth", [["Left click","Pick up or shelve books"],["R","Summon the cart"],["E","Transfer books"],["Q","Use the reading lantern"]])
		"GarageRoom":
			_section("Dad's garage", [["LMB / E","Pick up, put away, throw out"],["Hold E","Clean a stain"],["RMB","Put something down"],["T","Idea notebook"]])
		"Hallway":
			_section("Sorting hallway", [["E / Click","Open a door or look closer"],["E","Knock on a locked door"]])
		_:
			_section("At home", [["E / Click","Interact or open a door"],["R","Lie down on the bed"],["E / Space","Stand up from bed"],["R","Rotate a held plush"],["Left click","Squeeze a rotating plush"]])
	if room in ["CandyRoom","ButtonRoom","AquariumRoom","PotionRoom","BookshopRoom","ArcadeRoom"]:
		actions.push_front(["T","Call the shop"])
	_section("Shortcuts",actions)


func _build_color_vision(parent: VBoxContainer) -> void:
	## Colorblind support: vision type (◀ ▶), filter strength meter, and a simulate-preview toggle.
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Art.box(Color("f2e4f4"),Color("d4b0d7"),14,2,13,9))
	parent.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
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
	CuteUI.apply_body_font(_cv_name, 15, Art.PLUM)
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
	CuteUI.apply_body_font(_cv_desc, 14, CuteUI.INK_DARK)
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
	CuteUI.style_cozy_check(_cv_preview, 14)
	_cv_preview.toggled.connect(func(on: bool):
		ColorVision.set_preview(on)
	)
	v.add_child(_cv_preview)


func _cycle_graphics(step: int) -> void:
	var lv := GraphicsQuality.cycle(GameState.graphics_quality, step)
	if step > 0 and lv == "low":
		lv = "high"   # ▶ stops at High rather than wrapping to Low
	elif step < 0 and lv == "high":
		lv = "low"
	GameState.set_graphics_quality(lv)
	_refresh_graphics()
	SoundManager.play_sfx("paper_rustle", 1.3, -16.)


func _refresh_graphics() -> void:
	_gq_name.text = GraphicsQuality.NAMES.get(GameState.graphics_quality, "High")
	_gq_name.tooltip_text = GraphicsQuality.HINTS.get(GameState.graphics_quality, "")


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


func open_menu(in_room: bool, show_reset: bool = true, from_title := false) -> void:
	_heading.text = "Settings" if from_title else "Game paused"
	_resume.text = "Back to menu   [Esc]" if from_title else "Resume   [Esc]"
	_controls()
	_open_frame = Engine.get_process_frames()
	show_room_actions = in_room
	_hallway_btn.visible = in_room
	_reset_btn.visible = in_room and show_reset

	_reset_btn.text = "Refill all 10,000 candies"
	_show_sheet(0)
	_pixel_check.set_pressed_no_signal(GameState.pixel_camera_enabled)
	_bgm_check.set_pressed_no_signal(GameState.bgm_enabled)
	_load_level(_vol_slider,GameState.master_volume)
	_load_level(_sens_slider,GameState.mouse_sensitivity)
	for key in _mix: _load_level(_mix[key],GameState.mix_levels[key])
	_refresh_color_vision()
	_refresh_graphics()
	visible = true
	get_tree().paused = true
	_resume.grab_focus()


func _load_level(slider: HSlider, value: float) -> void:
	slider.set_value_no_signal(value)
	slider.get_parent().get_child(2).text = "%d%%" % roundi(slider.ratio*100)

func _on_any_setting_changed(_val = null) -> void:
	for key in _mix: GameState.mix_levels[key] = _mix[key].value
	GameState.update_settings(
		true,
		_pixel_check.button_pressed,
		GameState.pixel_size,
		_sens_slider.value,
		_vol_slider.value,
		_bgm_check.button_pressed
	)
