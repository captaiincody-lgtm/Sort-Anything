class_name KeypadUI
extends CanvasLayer

## Four-digit keypad. Click the keys or type digits; [Enter] tries the code, [Backspace] clears,
## [Esc] steps away. Emits `accepted` and frees itself on the right code.

signal accepted()
signal cancelled()

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
const LEN := 4

var code := "0000"
var _entry := ""
var _display: Label
var _note: Label
var _mouse := Input.MOUSE_MODE_CAPTURED
var _was_paused := false
var _done := false


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mouse = Input.mouse_mode
	_was_paused = get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.55)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var body := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("2f3238")
	sb.border_color = Color("1a1c20")
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	body.add_theme_stylebox_override("panel", sb)
	center.add_child(body)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	body.add_child(col)
	var screen := PanelContainer.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color("0f1f19")
	ss.set_corner_radius_all(6)
	ss.content_margin_top = 6
	ss.content_margin_bottom = 6
	screen.add_theme_stylebox_override("panel", ss)
	col.add_child(screen)
	_display = Label.new()
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_display.custom_minimum_size = Vector2(200, 0)
	CuteUI.apply_display_font(_display, 30, Color("8ff0c8"))
	screen.add_child(_display)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for key in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "CLR", "0", "ENT"]:
		var b := Button.new()
		b.text = key
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(62, 52)
		var face := Color("c9ced4") if key.is_valid_int() else (Color("e8b45c") if key == "ENT" else Color("9aa0a8"))
		CuteUI.style_pill_button(b, face, face.darkened(0.35), Color("1d1f24"), 18)
		b.pressed.connect(_press.bind(key))
		grid.add_child(b)
	_note = Ribbon.label(col, 12, Color("b8bcc4"))
	_note.text = "[0-9] type   [Enter] try   [Esc] step away"
	_refresh()


func _refresh() -> void:
	var s := ""
	for i in LEN:
		s += (_entry[i] if i < _entry.length() else "_") + (" " if i < LEN - 1 else "")
	_display.text = s


func _press(key: String) -> void:
	if _done:
		return
	match key:
		"CLR":
			_entry = ""
			SoundManager.play_sfx("keypad_beep", 0.8, -8.0)
		"ENT":
			_try()
			return
		_:
			if _entry.length() < LEN:
				_entry += key
				SoundManager.play_sfx("keypad_beep", 1.0, -8.0)
			if _entry.length() == LEN:
				_refresh()
				_try()
				return
	_refresh()


func _try() -> void:
	if _entry == code:
		_done = true
		_display.add_theme_color_override("font_color", Color("b8ffcf"))
		_display.text = "OPEN"
		SoundManager.play_sfx("keypad_ok", 1.0, -4.0)
		get_tree().create_timer(0.7, true, false, true).timeout.connect(func():
			_close()
			accepted.emit())
	else:
		SoundManager.play_sfx("keypad_no", 1.0, -6.0)
		_display.text = "WRONG"
		_entry = ""
		get_tree().create_timer(0.6, true, false, true).timeout.connect(func():
			if not _done:
				_refresh())


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		var ch := ""
		if k.keycode >= KEY_0 and k.keycode <= KEY_9:
			ch = str(k.keycode - KEY_0)
		elif k.keycode >= KEY_KP_0 and k.keycode <= KEY_KP_9:
			ch = str(k.keycode - KEY_KP_0)
		if ch != "":
			_press(ch)
			get_viewport().set_input_as_handled()
			return
		if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
			_try()
			get_viewport().set_input_as_handled()
			return
		if k.keycode == KEY_BACKSPACE:
			_press("CLR")
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
		cancelled.emit()


func _close() -> void:
	if not is_inside_tree():
		return
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse
	queue_free()
