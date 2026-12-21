class_name HelenCall
extends CanvasLayer

## Mom's call. Lives under Main, so it can ring in whatever room Alice is in.
## It waits until every memory is found (GameState.helen_call_due()), nothing else is on screen
## and the game isn't paused, then rings. Answering plays the call line by line; afterwards
## GameState flags helen_called and Mom's House counts as unlocked.

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
const RING_DELAY := 2.2

## [speaker, line]. "" = narration.
const CALL := [
	["Helen", "...Alice? Baby, is that you?"],
	["Alice", "...Mom?"],
	["Helen", "I had your number written down. I kept picking up the phone and putting it back."],
	["Alice", "Mom, what's wrong?"],
	["Helen", "It's the house. I tried to clear a path to the kitchen today. There's nowhere left to put anything."],
	["Helen", "Could you come over? Please, Alice. I need help."],
	["Alice", "...Okay. I can come over."],
	["Helen", "Will you ask me before you throw things away? Even if it looks like junk?"],
	["Alice", "I'll ask. Give me a minute to find my keys."],
]

var main: Node
var _wait := 0.0
var _state := "idle"   # idle, ringing, talking, after
var _line := 0
var _ring_cd := 0.0
var _was_mouse := Input.MOUSE_MODE_CAPTURED
var _root: Control
var _phone: PanelContainer
var _caller: Label
var _status: Label
var _hint: Label
var _bubble: PanelContainer
var _speaker: Label
var _text: Label
var _route: Label
var _age := 0.0


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _blocked() -> bool:
	if MemoryViewer.is_open() or get_tree().paused:
		return true
	if main and bool(main.get("_transitioning")):
		return true
	return false


func _process(delta: float) -> void:
	_age += delta
	match _state:
		"idle":
			if not GameState.helen_call_due() or _blocked():
				_wait = 0.0
				return
			_wait += delta
			if _wait >= RING_DELAY:
				_start_ringing()
		"ringing":
			_ring_cd -= delta
			if _ring_cd <= 0.0:
				_ring_cd = 2.6
				SoundManager.play_sfx("phone_ring", 1.0, -2.0)
			_phone.rotation = sin(_age * 40.0) * 0.02 if fmod(_age, 1.3) < 0.4 else 0.0


## Starts the call straight away (tests, or a debug key).
func ring_now() -> void:
	if _state == "idle":
		_start_ringing()


func _start_ringing() -> void:
	_state = "ringing"
	_ring_cd = 0.0
	_was_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_bubble.visible = false
	_route.hide()
	_caller.text = GameState.HELEN_NUMBER
	_status.text = "Incoming call"
	_hint.text = "[E] Answer"
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.4)


func _input(event: InputEvent) -> void:
	if _state != "ringing" and _state != "talking" and _state != "after":
		return
	if not (event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") or event.is_action_pressed("primary_action") or event.is_action_pressed("ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if _age < 0.35:
		return
	_age = 0.0
	match _state:
		"ringing":
			_answer()
		"talking":
			_next_line()
		"after":
			_hang_up()


func _answer() -> void:
	_state = "talking"
	_phone.rotation = 0.0
	SoundManager.play_sfx("phone_answer", 1.0, -4.0)
	SoundManager.abrupt_stop_music()
	_status.text = "Mom"
	_line = -1
	_bubble.visible = true
	_next_line()


func _next_line() -> void:
	_line += 1
	if _line >= CALL.size():
		_end_call()
		return
	var spk := str(CALL[_line][0])
	_speaker.text = spk
	_speaker.add_theme_color_override("font_color", Color("ff9fb4") if spk == "Helen" else Color("9fd9ff"))
	_text.text = str(CALL[_line][1])
	_hint.text = "[E] Continue"
	_bubble.modulate.a = 0.0
	create_tween().tween_property(_bubble, "modulate:a", 1.0, 0.3)


func _end_call() -> void:
	_state = "after"
	SoundManager.play_sfx("phone_end", 1.0, -4.0)
	_status.text = "Call ended"
	_speaker.text = "Mom (text)"
	_speaker.add_theme_color_override("font_color", Color("ff9fb4"))
	_text.text = "thank you. same house. i'll leave the porch light on"
	_route.show()
	_hint.text = "[E] Put the phone away"
	get_tree().create_timer(0.6, true, false, true).timeout.connect(func(): SoundManager.play_sfx("text_chime", 1.0, -4.0))
	GameState.story_flags["helen_call_due"] = false
	GameState.set_story_flag("helen_called", true)


func _hang_up() -> void:
	_state = "closing"
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_interval(0.15)
	tw.tween_callback(func():
		visible = false
		get_tree().paused = false
		Input.mouse_mode = _was_mouse
		if GameState.bgm_enabled:
			SoundManager.fade_in_music(2.0)
		_state = "idle")


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.05, 0.72)
	_root.add_child(dim)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.add_theme_constant_override("separation", 28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	center.add_child(row)

	# the phone
	_phone = PanelContainer.new()
	_phone.custom_minimum_size = Vector2(250, 470)
	_phone.pivot_offset = Vector2(125, 235)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("120c1a")
	sb.border_color = Color("3a2b48")
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(34)
	sb.content_margin_top = 54
	sb.content_margin_bottom = 30
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	_phone.add_theme_stylebox_override("panel", sb)
	row.add_child(_phone)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_phone.add_child(col)
	_status = Ribbon.label(col, 14, Color("b9a7c9"))
	var avatar := Label.new()
	avatar.text = "?"
	avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.custom_minimum_size = Vector2(0, 120)
	CuteUI.apply_display_font(avatar, 64, Color("6d5a80"))
	col.add_child(avatar)
	_caller = Ribbon.label(col, 26, Color("fff1d8"), true)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	_hint = Ribbon.label(col, 15, Color("8be0a8"), true)

	# what's said
	_bubble = PanelContainer.new()
	_bubble.custom_minimum_size = Vector2(440, 0)
	_bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bubble.add_theme_stylebox_override("panel", Ribbon.panel_style(Color("ff9fb4"), 22, 16))
	row.add_child(_bubble)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	_bubble.add_child(bcol)
	_speaker = Label.new()
	CuteUI.apply_display_font(_speaker, 16, Color("ff9fb4"))
	bcol.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(400, 0)
	CuteUI.apply_body_font(_text, 19, Color("fff1f6"))
	bcol.add_child(_text)

	_route = Label.new()
	_route.text = "To visit Mom's house, go out the front door and take the car in the driveway."
	_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_route, 15, Color("8be0a8"))
	bcol.add_child(_route)
	_route.hide()
