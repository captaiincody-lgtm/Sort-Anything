class_name StartMenuUI
extends CanvasLayer

signal new_game_requested()
signal load_game_requested()
signal settings_requested()
signal exit_requested()

const Art := preload("res://scripts/ui/RibbonArt.gd")
var _root: Control
var _stage: Control
var _load_btn: Button
var _new_btn: Button
var _stack: VBoxContainer
var _confirm: PanelContainer
var _cancel: Button
var _leaving := false


class Logo extends Control:
	var clock := 0.

	func _process(delta: float) -> void:
		if not is_visible_in_tree(): return
		clock += delta
		queue_redraw()

	func word(title: String, origin: Vector2, font_size: int, width: float, colors: Array) -> void:
		var font := CuteUI.get_display_font()
		var advance := 0.
		var centers: Array[float] = []
		for letter in title:
			var w := font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
			centers.append(advance + w / 2.)
			advance += w - 2.
		var factor := minf(1.,width/advance)
		# Paint all outer edges first so neighbouring letters form one sticker.
		for pass_id in 5:
			var offset: int = [10, 4, 4, 0, 0][pass_id]
			var border: int = [22, 22, 15, 11, 0][pass_id]
			for i in title.length():
				var x := (centers[i]-advance*.5)*factor
				var y := 14.*pow(x/(width*.5),2.) + sin(clock*2.+i*.83)*1.8
				draw_set_transform(origin + Vector2(x,y+offset), x*.00047 + .032*sin(i*4.7), Vector2(factor,1))
				var ch := title[i]
				var pos := Vector2(-font.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*.5,0)
				if border:
					var ink: Color = [Art.INK,Art.MILK,Art.INK,Art.INK][pass_id]
					draw_string_outline(font,pos,ch,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,border,ink)
				else:
					draw_string(font,pos,ch,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,colors[i%colors.size()])
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		word("Sort",Vector2(245,124),124,312,[Art.MILK])
		word("Anything!",Vector2(280,211),91,506,[Art.PINK,Color("ffad94"),Art.GOLD,Art.TEAL,Color("b3ccff"),Color("daa6fc"),Art.PINK,Color("ffad94"),Art.GOLD])
		draw_set_transform(Vector2(454,91+sin(clock*2.)*2.),.13,Vector2.ONE*.91)
		Art.cat(self,fmod(clock,4.4)>4.23)
		draw_set_transform(Vector2.ZERO)
		for i in 7:
			var p: Vector2 = [Vector2(54,100),Vector2(92,62),Vector2(516,124),Vector2(198,30),Vector2(392,34),Vector2(47,256),Vector2(531,244)][i]
			Art.gem(self,p,(11. if i%2==0 else 6.)+sin(clock*3.+i)*2.4,Art.GOLD if i%2==0 else Art.MILK)
		Art.icon(self,"candy",Vector2(58,139),1.18,Art.PINK)
		draw_line(Vector2(142,274),Vector2(418,274),Color("ffccae"),1.5,true)
		for s in [-1,1]: Art.gem(self,Vector2(280+s*147,274),6.,Art.GOLD)
		draw_circle(Vector2(280,274),13.,Art.INK)
		Art.gem(self,Vector2(280,274),9.,Art.GOLD)


class Choice extends Button:
	var mark: String
	var primary := false
	var hover := 0.

	func _process(delta: float) -> void:
		if not is_visible_in_tree(): return
		var next := move_toward(hover, 1. if not disabled and (has_focus() or is_hovered()) else 0., delta*8.)
		if next != hover:
			hover = next
			pivot_offset = size*.5
			scale = Vector2.ONE*(1.+hover*.036)
			queue_redraw()

	func _draw() -> void:
		var h := size.y*.5
		var ink := Color("735b74") if disabled else Art.INK
		Art.icon(self,"locked" if disabled else mark,Vector2(32,h-1),.84,ink)
		if disabled: return
		var x := size.x-31
		Art.gem(self, Vector2(x,h), 6.+hover*4., Art.BERRY if not primary else Art.PLUM)
		if hover > .05:
			for s in [-1,1]:
				Art.gem(self,Vector2(size.x*.5+s*(size.x*.5+17),h),10.*hover,Art.GOLD)

	func skin(is_primary: bool) -> void:
		primary = is_primary
		var fill := Art.PINK if primary else Art.MILK
		for state in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
			var color := fill
			if state == "disabled": color = Color("c8b7c7")
			elif state == "hover" or state == "focus": color = fill.lerp(Color.WHITE,.38)
			elif "pressed" in state: color = Art.GOLD
			var panel := Art.box(color,Art.INK,24,4,52,4)
			panel.border_width_bottom = 7
			panel.shadow_color = Color("250f2c80")
			panel.shadow_size = 4
			panel.shadow_offset = Vector2(0,4)
			if state == "focus":
				panel = Art.box(Color.TRANSPARENT,Art.GOLD,27,3)
				panel.set_expand_margin_all(3)
			add_theme_stylebox_override(state,panel)
		queue_redraw()


func _choice(parent: Control, title: String, icon_id: String, action: Callable) -> Choice:
	var button := Choice.new()
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	button.name = title.replace(" ","")
	button.mark = icon_id
	button.text = title
	button.custom_minimum_size = Vector2(340,61)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CuteUI.apply_display_font(button,22,Art.INK)
	for state in ["focus","hover","pressed","hover_pressed","disabled"]:
		button.add_theme_color_override("font_"+state+"_color",Color("735b74") if state=="disabled" else Art.INK)
	button.pressed.connect(action)
	parent.add_child(button)
	button.skin(false)
	return button


func _ready() -> void:
	layer = 25
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("230c2b00"),Color("260e2d34"),Color("210922b2")])
	fade.gradient.offsets = PackedFloat32Array([0.,.42,1.])
	fade.fill_to = Vector2.RIGHT
	fade.width = 512
	wash.texture = fade
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_root.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.size = Vector2(560,620)
	_root.add_child(_stage)
	var logo := Logo.new()
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.size = Vector2(560,295)
	logo.pivot_offset = Vector2(280,155)
	logo.rotation = -.055
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(logo)
	_stack = VBoxContainer.new()
	_stack.position = Vector2(110,310)
	_stack.add_theme_constant_override("separation",12)
	_stage.add_child(_stack)
	_new_btn = _choice(_stack,"New Game","new",_request_new)
	_load_btn = _choice(_stack,"Continue","load",func(): _start(true))
	_choice(_stack,"Settings","settings",func(): settings_requested.emit())
	_choice(_stack,"Exit","exit",func(): exit_requested.emit())
	_build_confirmation()
	_root.resized.connect(_layout)
	_layout()
	refresh_load_state()


func _layout() -> void:
	var screen := _root.size
	var factor := minf(screen.x*.48/_stage.size.x, screen.y*.94/_stage.size.y)
	_stage.scale = Vector2.ONE * factor
	_stage.position = (Vector2(screen.x*.734,screen.y*.5) - _stage.size*factor*.5).round()


func _build_confirmation() -> void:
	_confirm = PanelContainer.new()
	_confirm.position = Vector2(82,308)
	_confirm.add_theme_stylebox_override("panel",Art.box(Art.INK,Art.PINK,26,3,28,20))
	_stage.add_child(_confirm)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	_confirm.add_child(col)
	var title := Label.new()
	title.text = "Start over?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(title,24,Art.MILK)
	col.add_child(title)
	var note := Label.new()
	note.text = "This will replace your saved progress."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(note,16,Art.MILK)
	col.add_child(note)
	_cancel = _choice(col,"Keep Save","load",_back)
	_choice(col,"Start Over","new",func(): _start(false)).skin(true)
	_confirm.hide()


func refresh_load_state() -> void:
	var saved := GameState.has_save_file()
	_load_btn.disabled = not saved
	_load_btn.focus_mode = Control.FOCUS_ALL if saved else Control.FOCUS_NONE
	_load_btn.tooltip_text = "" if saved else "No saved game yet"
	_load_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if saved else Control.CURSOR_ARROW
	_stack.move_child(_load_btn,0 if saved else 1)
	_load_btn.skin(saved)
	_new_btn.skin(not saved)


func _request_new() -> void:
	if _leaving: return
	if GameState.has_save_file():
		_stack.hide()
		_confirm.show()
		_cancel.grab_focus()
	else:
		_start(false)


func _back() -> void:
	_confirm.hide()
	_stack.show()
	_new_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _leaving: return
	if _confirm.visible and event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
	elif not get_viewport().gui_get_focus_owner() and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_accept")):
		_stack.get_child(0).grab_focus()
		get_viewport().set_input_as_handled()


func _start(resume: bool) -> void:
	if _leaving: return
	_leaving = true
	if resume: load_game_requested.emit()
	else: new_game_requested.emit()


func fade_out_and_hide() -> void:
	# Disable input without changing button styling during the camera transition.
	_stage.process_mode = Node.PROCESS_MODE_DISABLED
	_confirm.hide()
	var tw := create_tween()
	tw.tween_property(_root,"modulate:a",0.,.35)
	await tw.finished
	visible = false
	_root.modulate.a = 1.
	_stage.process_mode = Node.PROCESS_MODE_INHERIT
	_stack.show()
	_leaving = false
