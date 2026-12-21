class_name MomsHouseController
extends Node3D

## Final Mission — Mom's House
## Section 1: 7-room suburban ranch shell, overcast autumn neighborhood exterior, and Helen NPC.
## Section 2: Trash bagging, indoor trash cans, tied bag -> green dumpster runs,
##            cardboard box breakdown, broom sweeping, wet mop scrubbing & mop bucket rinsing.

signal exit_to_hallway_requested()

const REACH := 3.25

enum ToolMode { TRASH_BAG = 0, BROOM = 1, WET_MOP = 2 }

var layout: MomsHouseLayout
var neighborhood: NeighborhoodExterior
var helen: HelenNPC
var cleaning: MomsHouseCleaning

var active_tool: int = ToolMode.TRASH_BAG
var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _room_label: Label
var _progress_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer := 0.0
var _tool_slots: Array[PanelContainer] = []
var _tool_labels: Array[Label] = []

var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_lines: Array[String] = []
var _dialogue_idx := 0

# First-person held tool visuals attached to Alice's camera
var _tool_pivot: Node3D
var _vis_bag: Node3D
var _vis_broom: Node3D
var _vis_mop: Node3D
var _tool_swing := 0.0
var _action_cd := 0.0

var _is_paused := false
var _in_dialogue := false
var _last_room_name := ""


func _ready() -> void:
	_setup_environment()

	neighborhood = NeighborhoodExterior.new()
	add_child(neighborhood)
	neighborhood.build()

	layout = MomsHouseLayout.new()
	add_child(layout)
	layout.build()

	helen = HelenNPC.new()
	helen.position = layout.helen_spawn_pos
	helen.rotation.y = 0.25
	helen.dialogue_requested.connect(_start_dialogue)
	add_child(helen)

	cleaning = MomsHouseCleaning.new()
	cleaning.progress_changed.connect(_refresh_cleaning_hud)
	cleaning.toast_requested.connect(show_toast)
	cleaning.first_bag_dumped.connect(func():
		show_toast("Helen watches from the front window, quietly nodding as the first bag hits the dumpster.", 4.5)
	)
	add_child(cleaning)
	cleaning.build(neighborhood.dumpster_node)

	_setup_player()
	_setup_held_tools()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()
	_refresh_cleaning_hud()
	_update_tool_visuals()


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color("7b8690")
	smat.sky_horizon_color = Color("b5b4ae")
	smat.ground_bottom_color = Color("4b5240")
	smat.ground_horizon_color = Color("8f9089")
	smat.sun_angle_max = 18.0
	sky.sky_material = smat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd4d6")
	e.ambient_light_energy = 0.56
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("b2b5b2")
	e.fog_density = 0.0085
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("e8e2d5")
	sun.light_energy = 0.72
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	add_child(sun)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.default_floor_surface = "stone"
	_player.position = Vector3(3.8, 0.1, 14.4)
	_player.rotation.y = 0.42
	add_child(_player)


func _setup_held_tools() -> void:
	_tool_pivot = Node3D.new()
	_tool_pivot.position = Vector3(0.32, -0.34, -0.58)
	_player.camera.add_child(_tool_pivot)

	if ResourceLoader.exists("res://assets/models/moms_house/trash_bag.glb"):
		_vis_bag = AssetHelper.instantiate_glb("res://assets/models/moms_house/trash_bag.glb", Vector3.ONE * 0.62)
		_vis_bag.position = Vector3(0.02, -0.14, -0.08)
		_tool_pivot.add_child(_vis_bag)

	if ResourceLoader.exists("res://assets/models/moms_house/broom.glb"):
		_vis_broom = AssetHelper.instantiate_glb("res://assets/models/moms_house/broom.glb", Vector3.ONE * 0.72)
		_vis_broom.position = Vector3(0.05, -0.42, -0.10)
		_vis_broom.rotation_degrees = Vector3(18.0, 0.0, 12.0)
		_tool_pivot.add_child(_vis_broom)

	if ResourceLoader.exists("res://assets/models/moms_house/mop.glb"):
		_vis_mop = AssetHelper.instantiate_glb("res://assets/models/moms_house/mop.glb", Vector3.ONE * 0.72)
		_vis_mop.position = Vector3(0.05, -0.42, -0.10)
		_vis_mop.rotation_degrees = Vector3(18.0, 0.0, 12.0)
		_tool_pivot.add_child(_vis_mop)


func set_tool(mode: int) -> void:
	active_tool = clampi(mode, ToolMode.TRASH_BAG, ToolMode.WET_MOP)
	_update_tool_visuals()
	_refresh_cleaning_hud()


func _update_tool_visuals() -> void:
	if _vis_bag:
		_vis_bag.visible = (active_tool == ToolMode.TRASH_BAG and (cleaning.carrying_tied_bag or cleaning.bag_fill > 0))
		var sc := 0.72 if cleaning.carrying_tied_bag else lerpf(0.32, 0.64, float(cleaning.bag_fill) / float(MomsHouseCleaning.BAG_CAPACITY))
		_vis_bag.scale = Vector3.ONE * sc
	if _vis_broom:
		_vis_broom.visible = (active_tool == ToolMode.BROOM)
	if _vis_mop:
		_vis_mop.visible = (active_tool == ToolMode.WET_MOP)


func _setup_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.11, 0.12, 0.13, 0.78)
	rsb.border_color = Color(0.76, 0.78, 0.74, 0.45)
	rsb.set_border_width_all(1)
	rsb.set_corner_radius_all(8)
	rsb.content_margin_left = 14
	rsb.content_margin_right = 14
	rsb.content_margin_top = 7
	rsb.content_margin_bottom = 7

	# Top-left room & cleaning progress card
	var room_panel := PanelContainer.new()
	room_panel.position = Vector2(20, 18)
	room_panel.add_theme_stylebox_override("panel", rsb)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 3)
	room_panel.add_child(rv)
	_room_label = Label.new()
	CuteUI.apply_display_font(_room_label, 15, Color("ebe9e2"))
	_room_label.text = "Mom's House — Driveway & Street"
	rv.add_child(_room_label)
	_progress_label = Label.new()
	CuteUI.apply_body_font(_progress_label, 13, Color("bfc6be"))
	rv.add_child(_progress_label)
	_hud_layer.add_child(room_panel)

	# Top-center quiet toast banner
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -280
	_toast_panel.offset_right = 280
	_toast_panel.offset_top = 18
	_toast_panel.offset_bottom = 54
	_toast_panel.add_theme_stylebox_override("panel", rsb.duplicate())
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_toast_label, 14, Color("f2efe6"))
	_toast_panel.add_child(_toast_label)
	_toast_panel.visible = false
	_hud_layer.add_child(_toast_panel)

	# Crosshair
	var aim := CuteUI.make_cute_crosshair()
	CuteUI.set_crosshair_accent(aim, Color("d8d5cc"))
	_hud_layer.add_child(aim)

	# Center-bottom interaction prompt
	_prompt_panel = PanelContainer.new()
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 0.5
	_prompt_panel.anchor_bottom = 0.5
	_prompt_panel.offset_left = -220
	_prompt_panel.offset_right = 220
	_prompt_panel.offset_top = 28
	_prompt_panel.offset_bottom = 64
	_prompt_panel.add_theme_stylebox_override("panel", rsb.duplicate())
	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_prompt_label, 15, Color("f4f2eb"))
	_prompt_panel.add_child(_prompt_label)
	_prompt_panel.visible = false
	_hud_layer.add_child(_prompt_panel)

	# Bottom-center 3-slot real-world cleaning hotbar ([1] Trash Bag | [2] Broom | [3] Wet Mop)
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -310
	bar.offset_right = 310
	bar.offset_top = -62
	bar.offset_bottom = -16
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 10)
	_hud_layer.add_child(bar)

	_tool_slots.clear()
	_tool_labels.clear()
	for i in range(3):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(190, 40)
		slot.add_theme_stylebox_override("panel", rsb.duplicate())
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		CuteUI.apply_body_font(lbl, 14, Color("eceae2"))
		slot.add_child(lbl)
		bar.add_child(slot)
		_tool_slots.append(slot)
		_tool_labels.append(lbl)

	# Grounded dialogue box at bottom of screen for talking with Helen
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = -360
	_dialogue_panel.offset_right = 360
	_dialogue_panel.offset_top = -196
	_dialogue_panel.offset_bottom = -70
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.10, 0.11, 0.12, 0.90)
	dsb.border_color = Color("9ab09e")
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(12)
	dsb.content_margin_left = 22
	dsb.content_margin_right = 22
	dsb.content_margin_top = 14
	dsb.content_margin_bottom = 14
	_dialogue_panel.add_theme_stylebox_override("panel", dsb)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	_dialogue_panel.add_child(dv)
	_dialogue_speaker = Label.new()
	CuteUI.apply_display_font(_dialogue_speaker, 17, Color("b4cbb8"))
	dv.add_child(_dialogue_speaker)
	_dialogue_text = Label.new()
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_dialogue_text, 16, Color("f0eee8"))
	dv.add_child(_dialogue_text)
	var hint := Label.new()
	hint.text = "[E / Space / Click] Continue"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CuteUI.apply_body_font(hint, 12, Color("9da49e"))
	dv.add_child(hint)
	_dialogue_panel.visible = false
	_hud_layer.add_child(_dialogue_panel)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_on_pause_resumed)
	_pause_ui.return_hallway_requested.connect(func():
		get_tree().paused = false
		exit_to_hallway_requested.emit()
	)
	add_child(_pause_ui)

	var post_layer := CanvasLayer.new()
	post_layer.layer = 5
	add_child(post_layer)
	_pixel_overlay = ColorRect.new()
	_pixel_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pixel_size : hint_range(1.0, 6.0) = 2.0;
void fragment() {
	vec2 sz = vec2(textureSize(screen_tex, 0));
	vec2 uv = floor(SCREEN_UV * sz / pixel_size) * pixel_size / sz;
	COLOR = texture(screen_tex, uv);
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	_pixel_overlay.material = smat
	post_layer.add_child(_pixel_overlay)


func _refresh_cleaning_hud() -> void:
	if _progress_label:
		_progress_label.text = cleaning.get_summary_text()
	if _tool_labels.size() == 3:
		if cleaning.carrying_tied_bag:
			_tool_labels[0].text = "[1] Tied Bag (Dumpster!)"
		elif cleaning.bag_fill > 0:
			_tool_labels[0].text = "[1] Trash Bag (%d/%d) [G]" % [cleaning.bag_fill, MomsHouseCleaning.BAG_CAPACITY]
		else:
			_tool_labels[0].text = "[1] Trash Bag (0/%d)" % MomsHouseCleaning.BAG_CAPACITY
		_tool_labels[1].text = "[2] Broom"
		_tool_labels[2].text = "[3] Wet Mop (%d%%)" % int(round(cleaning.mop_cleanliness))
		for i in range(3):
			var sb := _tool_slots[i].get_theme_stylebox("panel") as StyleBoxFlat
			if sb:
				sb.border_color = Color("9fd6aa") if i == active_tool else Color(0.76, 0.78, 0.74, 0.35)
				sb.set_border_width_all(2 if i == active_tool else 1)
				sb.bg_color = Color(0.16, 0.21, 0.18, 0.90) if i == active_tool else Color(0.11, 0.12, 0.13, 0.72)
	_update_tool_visuals()


func show_toast(msg: String, duration := 3.0) -> void:
	if _toast_label and _toast_panel:
		_toast_label.text = msg
		_toast_panel.visible = true
		_toast_timer = duration


func _sync_pixel_shader() -> void:
	if _pixel_overlay:
		_pixel_overlay.visible = GameState.pixel_camera_enabled
		var sm := _pixel_overlay.material as ShaderMaterial
		if sm:
			sm.set_shader_parameter("pixel_size", GameState.pixel_size)


func _on_pause_resumed() -> void:
	_is_paused = false
	get_tree().paused = false
	_pause_ui.visible = false
	_player.input_locked = _in_dialogue
	_player.set_mouse_captured(true)


func _start_dialogue(speaker: String, lines: Array[String]) -> void:
	if lines.is_empty():
		return
	_in_dialogue = true
	_dialogue_lines = lines
	_dialogue_idx = 0
	_dialogue_speaker.text = speaker
	_dialogue_text.text = _dialogue_lines[0]
	_dialogue_panel.visible = true
	_prompt_panel.visible = false
	_player.input_locked = true


func advance_dialogue() -> void:
	if not _in_dialogue:
		return
	_dialogue_idx += 1
	if _dialogue_idx >= _dialogue_lines.size():
		_in_dialogue = false
		_dialogue_panel.visible = false
		_player.input_locked = false
	else:
		_dialogue_text.text = _dialogue_lines[_dialogue_idx]


func _raycast() -> Dictionary:
	var cam: Camera3D = _player.camera
	var origin := cam.global_position
	var end := origin - cam.global_transform.basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(origin, end)
	q.collision_mask = 4
	q.exclude = [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if _in_dialogue:
				_in_dialogue = false
				_dialogue_panel.visible = false
				_player.input_locked = false
			elif not _is_paused:
				_is_paused = true
				_player.input_locked = true
				_player.set_mouse_captured(false)
				_pause_ui.open_menu(true, false)
			else:
				_on_pause_resumed()
			get_viewport().set_input_as_handled()
			return
		if _is_paused:
			return
		if _in_dialogue and (kc == KEY_E or kc == KEY_SPACE or kc == KEY_ENTER):
			advance_dialogue()
			get_viewport().set_input_as_handled()
			return
		if not _in_dialogue:
			if kc == KEY_1:
				set_tool(ToolMode.TRASH_BAG)
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_2:
				set_tool(ToolMode.BROOM)
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_3:
				set_tool(ToolMode.WET_MOP)
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_G:
				cleaning.tie_current_bag()
				get_viewport().set_input_as_handled()
				return
			if kc == KEY_E:
				_handle_interact()
				get_viewport().set_input_as_handled()
				return

	if _is_paused:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if _in_dialogue:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				advance_dialogue()
				get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_tool((active_tool + 2) % 3)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_tool((active_tool + 1) % 3)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_primary_action()


func _handle_primary_action() -> void:
	_tool_swing = 1.0
	var hit := _raycast()
	var col: Object = hit["collider"] if not hit.is_empty() else null

	if active_tool == ToolMode.TRASH_BAG:
		if col != null:
			if col.has_meta("moms_dumpster"):
				cleaning.dump_bag_in_dumpster()
				return
			if col.has_meta("moms_trash_can"):
				cleaning.interact_trash_can(str(col.get_meta("moms_trash_can")))
				return
			if col.has_meta("moms_box_idx"):
				cleaning.break_down_box(int(col.get_meta("moms_box_idx")))
				return
		var cam: Camera3D = _player.camera
		var ti := cleaning.find_aimed_trash(cam.global_position, -cam.global_transform.basis.z, REACH)
		if ti >= 0:
			cleaning.bag_trash_item(ti)
		return

	if active_tool == ToolMode.BROOM:
		if col != null and col.has_meta("moms_dust_idx"):
			cleaning.sweep_dust_pile(int(col.get_meta("moms_dust_idx")))
		return

	if active_tool == ToolMode.WET_MOP:
		if col != null:
			if col.has_meta("moms_mop_bucket"):
				cleaning.rinse_mop()
				return
			if col.has_meta("moms_stain_idx"):
				cleaning.scrub_floor_stain(int(col.get_meta("moms_stain_idx")), 0.55)
				return


func _handle_interact() -> void:
	var hit := _raycast()
	if hit.is_empty():
		return
	var col: Object = hit["collider"]
	if col.has_meta("moms_door_id"):
		layout.toggle_door(str(col.get_meta("moms_door_id")))
	elif col.has_meta("helen_npc"):
		(col.get_meta("helen_npc") as HelenNPC).interact()
	elif col.has_meta("moms_dumpster"):
		if cleaning.carrying_tied_bag or cleaning.bag_fill > 0:
			cleaning.dump_bag_in_dumpster()
		else:
			_start_dialogue("Alice", ["The rental dumpster. Fill a trash bag inside, then haul it out here."])
	elif col.has_meta("moms_trash_can"):
		cleaning.interact_trash_can(str(col.get_meta("moms_trash_can")))
	elif col.has_meta("moms_mop_bucket"):
		cleaning.rinse_mop()
	elif col.has_meta("alice_car"):
		_start_dialogue("Alice", ["My car. I told Mom I'd help her get started today."])


func _process(delta: float) -> void:
	if _is_paused:
		return
	helen.update_presence(delta, _player.camera.global_position)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel:
			_toast_panel.visible = false

	# Smooth first-person tool swing feedback
	if _tool_swing > 0.0:
		_tool_swing = maxf(0.0, _tool_swing - delta * 5.5)
	if _tool_pivot:
		var s := sin(_tool_swing * PI)
		_tool_pivot.rotation.x = -s * 0.32
		_tool_pivot.position.z = -0.58 - s * 0.08

	# Hold-LMB continuous bagging / sweeping / scrubbing
	_action_cd = maxf(0.0, _action_cd - delta)
	if not _in_dialogue and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _action_cd <= 0.0:
		_handle_primary_action()
		_action_cd = 0.22

	var room_name := layout.get_room_name_at(_player.global_position)
	if room_name != _last_room_name:
		_last_room_name = room_name
		_room_label.text = "Mom's House — " + room_name

	if _in_dialogue:
		_prompt_panel.visible = false
		return

	_update_crosshair_prompt()


func _update_crosshair_prompt() -> void:
	var hit := _raycast()
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col.has_meta("moms_door_id"):
			var d := layout.get_door_info(str(col.get_meta("moms_door_id")))
			_prompt_label.text = "[E] %s %s" % ["Close" if d.get("is_open", false) else "Open", str(d.get("name", "Door"))]
			_prompt_panel.visible = true
			return
		if col.has_meta("helen_npc"):
			_prompt_label.text = "[E] Talk to Mom (Helen)"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_dumpster"):
			_prompt_label.text = "[LMB / E] Toss Trash Bag into Dumpster" if (cleaning.carrying_tied_bag or cleaning.bag_fill > 0) else "[E] Rental Dumpster"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_trash_can"):
			_prompt_label.text = "[LMB / E] Use Trash Can (Empty / Pull Bag)"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_mop_bucket"):
			_prompt_label.text = "[E / LMB] Rinse Mop in Soapy Water (%d%%)" % int(round(cleaning.mop_cleanliness))
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_box_idx"):
			_prompt_label.text = "[LMB] Flatten Cardboard Box" if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag to flatten box"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_dust_idx"):
			_prompt_label.text = "[LMB] Sweep Dust Pile" if active_tool == ToolMode.BROOM else "Equip [2] Broom to sweep"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_stain_idx"):
			_prompt_label.text = "[LMB] Scrub Floor Stain" if active_tool == ToolMode.WET_MOP else "Equip [3] Wet Mop to scrub"
			_prompt_panel.visible = true
			return
		if col.has_meta("alice_car"):
			_prompt_label.text = "[E] Alice's Car"
			_prompt_panel.visible = true
			return

	if active_tool == ToolMode.TRASH_BAG:
		var cam: Camera3D = _player.camera
		if cleaning.find_aimed_trash(cam.global_position, -cam.global_transform.basis.z, REACH) >= 0:
			_prompt_label.text = "[LMB] Bag Trash"
			_prompt_panel.visible = true
			return

	_prompt_panel.visible = false
