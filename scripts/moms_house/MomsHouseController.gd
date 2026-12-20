class_name MomsHouseController
extends Node3D

## Final Mission — Mom's House (Section 1: House Shell, Overcast Neighborhood & Helen NPC)
## Grounded, realistic walkthrough of Helen's home before clutter & cleaning mechanics roll out
## room-by-room in Sections 2-6.

signal exit_to_hallway_requested()

const REACH := 3.2

var layout: MomsHouseLayout
var neighborhood: NeighborhoodExterior
var helen: HelenNPC

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _room_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_lines: Array[String] = []
var _dialogue_idx := 0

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

	_setup_player()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	# Overcast late-afternoon autumn sky — quiet, grounded, realistic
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

	# Soft diffused overcast sun
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("e8e2d5")
	sun.light_energy = 0.72
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	add_child(sun)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.default_floor_surface = "stone"
	# Alice arrives beside her parked car in Helen's driveway, facing the front porch
	_player.position = Vector3(3.8, 0.1, 14.4)
	_player.rotation.y = 0.42
	add_child(_player)


func _setup_ui() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)

	# Quiet grounded location pill (top-left)
	var room_panel := PanelContainer.new()
	room_panel.position = Vector2(20, 18)
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.11, 0.12, 0.13, 0.76)
	rsb.border_color = Color(0.76, 0.78, 0.74, 0.45)
	rsb.set_border_width_all(1)
	rsb.set_corner_radius_all(8)
	rsb.content_margin_left = 14
	rsb.content_margin_right = 14
	rsb.content_margin_top = 7
	rsb.content_margin_bottom = 7
	room_panel.add_theme_stylebox_override("panel", rsb)
	_room_label = Label.new()
	CuteUI.apply_body_font(_room_label, 15, Color("ebe9e2"))
	_room_label.text = "Mom's House — Driveway & Street"
	room_panel.add_child(_room_label)
	_hud_layer.add_child(room_panel)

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
	_prompt_panel.offset_left = -180
	_prompt_panel.offset_right = 180
	_prompt_panel.offset_top = 28
	_prompt_panel.offset_bottom = 64
	_prompt_panel.add_theme_stylebox_override("panel", rsb.duplicate())
	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_prompt_label, 15, Color("f4f2eb"))
	_prompt_panel.add_child(_prompt_label)
	_prompt_panel.visible = false
	_hud_layer.add_child(_prompt_panel)

	# Grounded dialogue box at bottom of screen for talking with Helen
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_panel.offset_left = -360
	_dialogue_panel.offset_right = 360
	_dialogue_panel.offset_top = -152
	_dialogue_panel.offset_bottom = -22
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.10, 0.11, 0.12, 0.88)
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
		if not _in_dialogue and kc == KEY_E:
			_handle_interact()
			get_viewport().set_input_as_handled()
			return

	if not _is_paused and _in_dialogue and event is InputEventMouseButton and event.pressed:
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			advance_dialogue()
			get_viewport().set_input_as_handled()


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
		_start_dialogue("Alice", ["The rental dumpster. Once we start bagging up trash inside, I can haul it out here."])
	elif col.has_meta("alice_car"):
		_start_dialogue("Alice", ["My car. I told Mom I'd help her get started today."])


func _process(delta: float) -> void:
	if _is_paused:
		return
	helen.update_presence(delta, _player.camera.global_position)

	var room_name := layout.get_room_name_at(_player.global_position)
	if room_name != _last_room_name:
		_last_room_name = room_name
		_room_label.text = "Mom's House — " + room_name

	if _in_dialogue:
		_prompt_panel.visible = false
		return

	var hit := _raycast()
	if hit.is_empty():
		_prompt_panel.visible = false
		return
	var col: Object = hit["collider"]
	if col.has_meta("moms_door_id"):
		var d := layout.get_door_info(str(col.get_meta("moms_door_id")))
		_prompt_label.text = "[E] %s %s" % ["Close" if d.get("is_open", false) else "Open", str(d.get("name", "Door"))]
		_prompt_panel.visible = true
	elif col.has_meta("helen_npc"):
		_prompt_label.text = "[E] Talk to Mom (Helen)"
		_prompt_panel.visible = true
	elif col.has_meta("moms_dumpster"):
		_prompt_label.text = "[E] Rental Dumpster"
		_prompt_panel.visible = true
	elif col.has_meta("alice_car"):
		_prompt_label.text = "[E] Alice's Car"
		_prompt_panel.visible = true
	else:
		_prompt_panel.visible = false
