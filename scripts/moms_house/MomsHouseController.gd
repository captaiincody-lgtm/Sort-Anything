class_name MomsHouseController
extends Node3D

## Final Mission — Mom's House
## Section 1: 7-room suburban ranch shell, overcast autumn neighborhood exterior, and Helen NPC.
## Section 2: Trash bagging, indoor trash cans, tied bag -> green dumpster runs,
##            cardboard box breakdown, broom sweeping, wet mop scrubbing & mop bucket rinsing.

signal exit_to_hallway_requested()

const REACH := 3.25
const SAVE_PATH := "user://moms_house_save.json"

enum ToolMode { TRASH_BAG = 0, BROOM = 1, WET_MOP = 2, SPONGE = 3 }

var layout: MomsHouseLayout
var neighborhood: NeighborhoodExterior
var helen: HelenNPC
var cleaning: MomsHouseCleaning
var hoard: MomsHouseHoard
var living_room: MomsHouseLivingRoom
var kitchen: MomsHouseKitchen
var back_rooms: MomsHouseBackRooms
var finale: MomsHouseFinale

var _amb_outside: AudioStreamPlayer
var _amb_inside: AudioStreamPlayer
var _amb_porch_motif: AudioStreamPlayer
var _sfx_dumpster: AudioStreamPlayer
var _is_outside_audio := true

var active_tool: int = ToolMode.TRASH_BAG
var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _room_label: Label
var _progress_label: Label
var _checklist_panel: PanelContainer
var _checklist_body: Label
var _checklist_open := false
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer := 0.0
var _save_timer := 0.0
var _tool_slots: Array[PanelContainer] = []
var _tool_labels: Array[Label] = []

var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_turns: Array = []
var _dialogue_idx := 0

# Collaborative Keep / Donate / Toss Decision Modal with Helen
var _decision_panel: PanelContainer
var _decision_title: Label
var _decision_photo: TextureRect
var _decision_desc: Label
var _decision_helen_lbl: Label
var _active_decision_id := ""
var _in_decision := false

# Quiet Ending Card & Sky references
var _sky_mat: ProceduralSkyMaterial
var _sun_light: DirectionalLight3D
var _ending_panel: PanelContainer
var _ending_summary: Label
var _in_ending := false
var _pending_ending_card := false

# First-person held tool visuals attached to Alice's camera
var _tool_pivot: Node3D
var _vis_bag: Node3D
var _vis_broom: Node3D
var _vis_mop: Node3D
var _vis_sponge: Node3D
var _tool_swing := 0.0
var _action_cd := 0.0

var _is_paused := false
var _in_dialogue := false
var _last_room_name := ""


func _ready() -> void:
	SoundManager.abrupt_stop_music()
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

	hoard = MomsHouseHoard.new()
	hoard.progress_changed.connect(_on_any_progress)
	hoard.toast_requested.connect(show_toast)
	hoard.note_inspected.connect(_start_dialogue)
	add_child(hoard)
	hoard.build(cleaning)

	living_room = MomsHouseLivingRoom.new()
	living_room.progress_changed.connect(_refresh_cleaning_hud)
	living_room.toast_requested.connect(show_toast)
	living_room.living_room_cleared.connect(func():
		_start_dialogue("Helen", [
			"...I can actually see the carpet again.",
			"I didn't think we'd even make a dent in this room today. Thank you, Alice."
		])
	)
	add_child(living_room)
	living_room.build(cleaning)

	kitchen = MomsHouseKitchen.new()
	kitchen.progress_changed.connect(_refresh_cleaning_hud)
	kitchen.toast_requested.connect(show_toast)
	kitchen.kitchen_cleared.connect(func():
		_start_dialogue("Helen", [
			"The whole kitchen smells like dish soap instead of old takeout...",
			"I forgot what these counters even looked like. Thank you, Alice."
		])
	)
	add_child(kitchen)
	kitchen.build(cleaning)

	back_rooms = MomsHouseBackRooms.new()
	back_rooms.progress_changed.connect(_refresh_cleaning_hud)
	back_rooms.toast_requested.connect(show_toast)
	back_rooms.thought_requested.connect(_start_dialogue)
	back_rooms.bathroom_cleared.connect(func():
		show_toast("The bathroom is spotless — hasn't looked this clean in years.", 4.2)
	)
	back_rooms.alice_room_cleared.connect(func():
		_start_dialogue("Helen", [
			"I never knew what to do with your room after you stayed at your dad's...",
			"It looks like yours again, Alice."
		])
	)
	add_child(back_rooms)
	back_rooms.build(cleaning)

	finale = MomsHouseFinale.new()
	finale.progress_changed.connect(_on_any_progress)
	finale.toast_requested.connect(show_toast)
	finale.master_bedroom_cleared.connect(func():
		if not is_whole_house_complete():
			show_toast("Mom's bedroom is clean. Press [Tab] to check any remaining rooms.", 4.5)
		_check_whole_house_completion()
	)
	add_child(finale)
	finale.build(cleaning)

	# Re-route subsystem progress signals through _on_any_progress for whole-house gating
	cleaning.progress_changed.connect(_check_whole_house_completion)
	living_room.progress_changed.connect(_check_whole_house_completion)
	kitchen.progress_changed.connect(_check_whole_house_completion)
	back_rooms.progress_changed.connect(_check_whole_house_completion)

	_setup_player()
	_setup_held_tools()
	_setup_ui()
	_setup_ambient_audio()

	load_progress()

	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()
	_refresh_cleaning_hud()
	_update_tool_visuals()


func _on_any_progress() -> void:
	_refresh_cleaning_hud()
	_check_whole_house_completion()


func get_completed_areas_count() -> int:
	var n := 0
	if cleaning.is_complete() and hoard.is_complete(): n += 1
	if living_room.is_complete(): n += 1
	if kitchen.is_complete(): n += 1
	if back_rooms.is_bathroom_complete(): n += 1
	if back_rooms.is_alice_room_complete(): n += 1
	if finale.is_master_complete(): n += 1
	return n


func is_whole_house_complete() -> bool:
	return get_completed_areas_count() >= 6


func _check_whole_house_completion() -> void:
	if finale.porch_ready:
		return
	if is_whole_house_complete():
		finale.porch_ready = true
		_trigger_porch_transition(false)
		save_progress()


func _trigger_porch_transition(instant := false) -> void:
	if not instant and not layout.get_door_info("front_door")["is_open"]:
		layout.toggle_door("front_door")
	helen.move_to_zone("porch", Vector3(-3.1, MomsHouseLayout.FLOOR_Y, 8.35), 0.15, instant)
	if _amb_porch_motif and _amb_porch_motif.stream:
		if not _amb_porch_motif.playing:
			_amb_porch_motif.play()
		if instant:
			_amb_porch_motif.volume_db = -12.0
		else:
			var ptw := create_tween()
			ptw.tween_property(_amb_porch_motif, "volume_db", -12.0, 3.0)
	if _sky_mat:
		if instant:
			_sky_mat.sky_horizon_color = Color("cbb79f")
			_sky_mat.sky_top_color = Color("7a8796")
			if _sun_light:
				_sun_light.light_energy = 1.44
				_sun_light.light_color = Color("f4dec0")
		else:
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(_sky_mat, "sky_horizon_color", Color("cbb79f"), 2.4)
			tw.tween_property(_sky_mat, "sky_top_color", Color("7a8796"), 2.4)
			if _sun_light:
				tw.tween_property(_sun_light, "light_energy", 1.44, 2.4)
				tw.tween_property(_sun_light, "light_color", Color("f4dec0"), 2.4)
	if not instant:
		show_toast("The whole house is clear. Mom stepped out onto the Front Porch.", 5.5)
	_refresh_cleaning_hud()


func save_progress() -> void:
	var payload := {
		"cleaning": cleaning.serialize(),
		"hoard": hoard.serialize(),
		"living_room": living_room.serialize(),
		"kitchen": kitchen.serialize(),
		"back_rooms": back_rooms.serialize(),
		"finale": finale.serialize(),
		"helen_zone": helen.current_zone,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload))
		f.close()


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	cleaning.deserialize(parsed.get("cleaning", {}))
	hoard.deserialize(parsed.get("hoard", {}))
	living_room.deserialize(parsed.get("living_room", {}))
	kitchen.deserialize(parsed.get("kitchen", {}))
	back_rooms.deserialize(parsed.get("back_rooms", {}))
	finale.deserialize(parsed.get("finale", {}))
	if finale.porch_ready:
		_trigger_porch_transition(true)
	else:
		var hz := str(parsed.get("helen_zone", "living"))
		_move_helen_for_zone(hz, true)


func _load_loop_wav(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st := load(path) as AudioStream
	if st is AudioStreamWAV:
		var wav := st as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
	return st


func _setup_ambient_audio() -> void:
	_amb_outside = AudioStreamPlayer.new()
	_amb_outside.stream = _load_loop_wav("res://assets/audio/moms_house/moms_exterior_wind.wav")
	_amb_outside.volume_db = -14.0
	add_child(_amb_outside)
	if _amb_outside.stream:
		_amb_outside.play()

	_amb_inside = AudioStreamPlayer.new()
	_amb_inside.stream = _load_loop_wav("res://assets/audio/moms_house/moms_interior_stillness.wav")
	_amb_inside.volume_db = -48.0
	add_child(_amb_inside)
	if _amb_inside.stream:
		_amb_inside.play()

	_amb_porch_motif = AudioStreamPlayer.new()
	_amb_porch_motif.stream = _load_loop_wav("res://assets/audio/moms_house/moms_porch_motif.wav")
	_amb_porch_motif.volume_db = -48.0
	add_child(_amb_porch_motif)

	_sfx_dumpster = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/moms_house/dumpster_thud.wav"):
		_sfx_dumpster.stream = load("res://assets/audio/moms_house/dumpster_thud.wav") as AudioStream
	_sfx_dumpster.volume_db = -3.0
	add_child(_sfx_dumpster)


func _update_ambient_audio(room_name: String) -> void:
	var outside_now := room_name in ["Driveway & Street", "Front Porch", "Outside Yard"]
	if outside_now == _is_outside_audio:
		return
	_is_outside_audio = outside_now
	var tw := create_tween()
	tw.set_parallel(true)
	if _amb_outside:
		tw.tween_property(_amb_outside, "volume_db", -14.0 if outside_now else -44.0, 1.1)
	if _amb_inside:
		tw.tween_property(_amb_inside, "volume_db", -44.0 if outside_now else -16.0, 1.1)


func _dump_bag_with_feedback() -> bool:
	if cleaning.dump_bag_in_dumpster():
		neighborhood.animate_dumpster_lid()
		if _sfx_dumpster and _sfx_dumpster.stream:
			_sfx_dumpster.play()
		return true
	return false


static func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _move_helen_for_zone(zone_key: String, instant := false) -> void:
	if finale.porch_ready:
		return
	var y := MomsHouseLayout.FLOOR_Y
	match zone_key:
		"kitchen":
			helen.move_to_zone("kitchen", Vector3(1.65, y, 4.25), 1.4, instant)
		"hallway":
			helen.move_to_zone("hallway", Vector3(-0.5, y, -2.55), -1.5, instant)
		"master":
			helen.move_to_zone("master", Vector3(3.35, y, -3.1), 1.5, instant)
		_:
			helen.move_to_zone("living", layout.helen_spawn_pos, 0.25, instant)


func _update_helen_for_alice_room(room_name: String) -> void:
	if finale.porch_ready:
		return
	if room_name in ["Kitchen & Dining", "Back Utility Porch"]:
		if helen.current_zone != "kitchen":
			_move_helen_for_zone("kitchen")
	elif room_name in ["Hallway", "Bathroom", "Alice's Old Bedroom"]:
		if helen.current_zone != "hallway":
			_move_helen_for_zone("hallway")
	elif room_name == "Mom's Bedroom":
		if helen.current_zone != "master":
			_move_helen_for_zone("master")
	elif room_name == "Living Room":
		if helen.current_zone != "living":
			_move_helen_for_zone("living")


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color("7b8690")
	_sky_mat.sky_horizon_color = Color("b5b4ae")
	_sky_mat.ground_bottom_color = Color("4b5240")
	_sky_mat.ground_horizon_color = Color("8f9089")
	_sky_mat.sun_angle_max = 18.0
	sky.sky_material = _sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd4d6")
	e.ambient_light_energy = 0.26
	e.ssao_enabled = true
	e.ssao_radius = .67
	e.ssao_intensity = 3.3
	e.ssao_light_affect = .62
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.065
	e.adjustment_saturation = 1.08
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("b2b5b2")
	e.fog_density = 0.004
	env.environment = e
	add_child(env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.light_color = Color("e8e2d5")
	_sun_light.light_energy = 1.12
	_sun_light.rotation_degrees = Vector3(-28.0, 34.0, 0.0)
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_max_distance = 48.0
	_sun_light.shadow_blur = 1.45
	add_child(_sun_light)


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

	if ResourceLoader.exists("res://assets/models/moms_house/sponge.glb"):
		_vis_sponge = AssetHelper.instantiate_glb("res://assets/models/moms_house/sponge.glb", Vector3.ONE * 1.45)
		_vis_sponge.position = Vector3(-0.02, 0.04, 0.02)
		_vis_sponge.rotation_degrees = Vector3(24.0, -20.0, 10.0)
		_tool_pivot.add_child(_vis_sponge)


func set_tool(mode: int) -> void:
	active_tool = clampi(mode, ToolMode.TRASH_BAG, ToolMode.SPONGE)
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
	if _vis_sponge:
		_vis_sponge.visible = (active_tool == ToolMode.SPONGE)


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

	# Collapsible [Tab] Room-by-Room Checklist Panel (top-left, below room pill)
	_checklist_panel = PanelContainer.new()
	_checklist_panel.position = Vector2(20, 86)
	var csb := rsb.duplicate()
	csb.bg_color = Color(0.09, 0.10, 0.11, 0.88)
	csb.border_color = Color("9ab09e")
	csb.content_margin_left = 16
	csb.content_margin_right = 16
	csb.content_margin_top = 12
	csb.content_margin_bottom = 12
	_checklist_panel.add_theme_stylebox_override("panel", csb)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	_checklist_panel.add_child(cv)
	var chdr := Label.new()
	chdr.text = "Mom's House — Room Checklist  [Tab to close]"
	CuteUI.apply_display_font(chdr, 15, Color("b4cbb8"))
	cv.add_child(chdr)
	_checklist_body = Label.new()
	CuteUI.apply_body_font(_checklist_body, 13, Color("e6e4dc"))
	cv.add_child(_checklist_body)
	_checklist_panel.visible = false
	_hud_layer.add_child(_checklist_panel)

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

	# Bottom-center 4-slot real-world cleaning hotbar ([1] Trash Bag | [2] Broom | [3] Wet Mop | [4] Scrub Sponge)
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -395
	bar.offset_right = 395
	bar.offset_top = -62
	bar.offset_bottom = -16
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 10)
	_hud_layer.add_child(bar)

	_tool_slots.clear()
	_tool_labels.clear()
	for i in range(4):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(180, 40)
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

	# Collaborative Keep / Donate / Toss Decision Modal with Helen
	_decision_panel = PanelContainer.new()
	_decision_panel.anchor_left = 0.5
	_decision_panel.anchor_right = 0.5
	_decision_panel.anchor_top = 0.5
	_decision_panel.anchor_bottom = 0.5
	_decision_panel.offset_left = -290
	_decision_panel.offset_right = 290
	_decision_panel.offset_top = -155
	_decision_panel.offset_bottom = 155
	var dec_sb := dsb.duplicate()
	_decision_panel.add_theme_stylebox_override("panel", dec_sb)
	var dec_v := VBoxContainer.new()
	dec_v.add_theme_constant_override("separation", 10)
	_decision_panel.add_child(dec_v)
	_decision_title = Label.new()
	CuteUI.apply_display_font(_decision_title, 20, Color("f0eee8"))
	dec_v.add_child(_decision_title)
	_decision_photo = TextureRect.new()
	_decision_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_decision_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_decision_photo.custom_minimum_size.y = 274
	dec_v.add_child(_decision_photo)
	_decision_desc = Label.new()
	_decision_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_decision_desc, 14, Color("c4c8c2"))
	dec_v.add_child(_decision_desc)
	_decision_helen_lbl = Label.new()
	_decision_helen_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_decision_helen_lbl, 15, Color("d8c4a6"))
	dec_v.add_child(_decision_helen_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	dec_v.add_child(btn_row)
	for spec in [["Keep", "keep", Color("45684d")], ["Donate", "donate", Color("3f5b72")], ["Toss", "toss", Color("734440")]]:
		var btn := Button.new()
		btn.text = str(spec[0])
		btn.custom_minimum_size = Vector2(130, 42)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = spec[2]
		bsb.border_color = Color("d8ddd6")
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", bsb)
		var choice_key: String = str(spec[1])
		btn.pressed.connect(func(): choose_decision(choice_key))
		btn_row.add_child(btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Leave it for now  [Esc]"
	cancel_btn.pressed.connect(close_decision_modal)
	dec_v.add_child(cancel_btn)
	_decision_panel.visible = false
	_hud_layer.add_child(_decision_panel)

	# Quiet, grounded Ending Card Overlay
	_ending_panel = PanelContainer.new()
	_ending_panel.anchor_left = 0.5
	_ending_panel.anchor_right = 0.5
	_ending_panel.anchor_top = 0.5
	_ending_panel.anchor_bottom = 0.5
	_ending_panel.offset_left = -310
	_ending_panel.offset_right = 310
	_ending_panel.offset_top = -175
	_ending_panel.offset_bottom = 175
	_ending_panel.add_theme_stylebox_override("panel", dsb.duplicate())
	var end_v := VBoxContainer.new()
	end_v.add_theme_constant_override("separation", 12)
	_ending_panel.add_child(end_v)
	var end_title := Label.new()
	end_title.text = "Sort Anything!"
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(end_title, 26, Color("f0eee8"))
	end_v.add_child(end_title)
	var end_sub := Label.new()
	end_sub.text = "I put Sunday in my calendar before I could change my mind."
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(end_sub, 15, Color("c4cec2"))
	end_v.add_child(end_sub)
	_ending_summary = Label.new()
	_ending_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_ending_summary, 14, Color("d8d6ce"))
	end_v.add_child(_ending_summary)
	var end_row := HBoxContainer.new()
	end_row.alignment = BoxContainer.ALIGNMENT_CENTER
	end_row.add_theme_constant_override("separation", 14)
	end_v.add_child(end_row)
	var stay_btn := Button.new()
	stay_btn.text = "Keep Exploring"
	stay_btn.custom_minimum_size = Vector2(170, 42)
	stay_btn.pressed.connect(close_ending_card)
	end_row.add_child(stay_btn)
	var home_btn := Button.new()
	home_btn.text = "Drive Home"
	home_btn.custom_minimum_size = Vector2(170, 42)
	home_btn.pressed.connect(func():
		save_progress()
		close_ending_card()
		exit_to_hallway_requested.emit()
	)
	end_row.add_child(home_btn)
	_ending_panel.visible = false
	_hud_layer.add_child(_ending_panel)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_on_pause_resumed)
	_pause_ui.return_hallway_requested.connect(func():
		save_progress()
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


func toggle_checklist() -> void:
	_checklist_open = not _checklist_open
	if _checklist_panel:
		_checklist_panel.visible = _checklist_open
	_refresh_cleaning_hud()


func _refresh_cleaning_hud() -> void:
	var done := get_completed_areas_count()
	if layout:
		layout.set_warmth_ratio(float(done) / 6.0)
	if _progress_label:
		if finale and finale.porch_ready:
			_progress_label.text = "6 / 6 Areas Complete  •  Talk to Mom on the Front Porch"
		else:
			_progress_label.text = "House Progress: %d / 6 Areas Complete   •   [Tab] Checklist" % done
	if _checklist_body and cleaning and hoard and living_room and kitchen and back_rooms and finale:
		var mark := func(ok: bool) -> String: return "[✓]" if ok else "[ ]"
		_checklist_body.text = "%s General Cleaning & Hoard — %s  •  %s\n%s Living Room — %s\n%s Kitchen & Freezer — %s\n%s Bathroom — Fixtures %d/3 • Expired Rx %d/5\n%s Alice's Old Room — Tank %s • Keepsakes %d/4\n%s Mom's Bedroom — %s" % [
			mark.call(cleaning.is_complete() and hoard.is_complete()), cleaning.get_summary_text(), hoard.get_summary_text(),
			mark.call(living_room.is_complete()), living_room.get_summary_text(),
			mark.call(kitchen.is_complete()), kitchen.get_summary_text(),
			mark.call(back_rooms.is_bathroom_complete()), back_rooms.bath_scrubbed_total, back_rooms.bottles_cleared_total,
			mark.call(back_rooms.is_alice_room_complete()), ("Clean" if back_rooms.aquarium_cleaned else "Dusty"), back_rooms.keepsakes_tidied_total,
			mark.call(finale.is_master_complete()), finale.get_summary_text(),
		]
	if _tool_labels.size() == 4:
		if cleaning.carrying_tied_bag:
			_tool_labels[0].text = "[1] Tied Bag (Dumpster!)"
		elif cleaning.bag_fill > 0:
			_tool_labels[0].text = "[1] Trash Bag (%d/%d) [G]" % [cleaning.bag_fill, MomsHouseCleaning.BAG_CAPACITY]
		else:
			_tool_labels[0].text = "[1] Trash Bag (0/%d)" % MomsHouseCleaning.BAG_CAPACITY
		_tool_labels[1].text = "[2] Broom"
		_tool_labels[2].text = "[3] Wet Mop (%d%%)" % int(round(cleaning.mop_cleanliness))
		_tool_labels[3].text = "[4] Scrub Sponge"
		for i in range(4):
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
	_player.input_locked = _in_dialogue or _in_decision or _in_ending
	_player.set_mouse_captured(not _in_decision and not _in_ending)


func open_ending_card() -> void:
	_in_ending = true
	_ending_summary.text = "Bags hauled to the dumpster: %d\nItems decided together with Mom: %d / %d (Keep %d, Donate %d)\nKitchen cleared: %d/10 fridge • %d/10 freezer • %d/8 dishes\nBathroom & Alice's old room tidied, and Mom's curtains opened.\n\nThank you for playing." % [
		cleaning.bags_dumped_total,
		living_room.sentimental_resolved_total, living_room.sentimental_items.size(),
		living_room.keep_count, living_room.donate_count,
		kitchen.fridge_cleared_total, kitchen.freezer_cleared_total, kitchen.dishes_washed_total,
	]
	_ending_panel.visible = true
	_prompt_panel.visible = false
	_player.input_locked = true
	_player.set_mouse_captured(false)


func close_ending_card() -> void:
	_in_ending = false
	_ending_panel.visible = false
	_player.input_locked = _in_dialogue or _in_decision
	_player.set_mouse_captured(not _in_decision)


func open_decision_modal(item_id: String) -> bool:
	var it := living_room.get_sentimental_item(item_id)
	if it.is_empty() or it["resolved"]:
		return false
	_active_decision_id = item_id
	_in_decision = true
	_decision_title.text = str(it["name"])
	_decision_photo.texture = it.get("photo")
	_decision_photo.visible = _decision_photo.texture != null
	_decision_panel.offset_top = -278 if _decision_photo.visible else -155
	_decision_panel.offset_bottom = -_decision_panel.offset_top
	_decision_desc.text = str(it["desc"])
	_decision_helen_lbl.text = "Helen: \"What do you think we should do with this one, Alice?\""
	_decision_panel.visible = true
	_prompt_panel.visible = false
	_player.input_locked = true
	_player.set_mouse_captured(false)
	return true


func choose_decision(choice: String) -> Dictionary:
	if not _in_decision or _active_decision_id == "":
		return {"accepted": false, "helen_line": ""}
	var res := living_room.evaluate_decision(_active_decision_id, choice)
	var line := str(res.get("helen_line", ""))
	if bool(res.get("accepted", false)):
		close_decision_modal()
		if line != "":
			_start_dialogue("Helen", [line])
	else:
		_decision_helen_lbl.text = "Helen: \"%s\"" % line
	return res


func close_decision_modal() -> void:
	_in_decision = false
	_active_decision_id = ""
	_decision_panel.visible = false
	_player.input_locked = _in_dialogue
	_player.set_mouse_captured(true)


func _start_dialogue(speaker: String, lines: Array[String]) -> void:
	var turns := []
	for line in lines:
		turns.append([speaker, line])
	_start_exchange(turns)


func _show_turn() -> void:
	var turn: Array = _dialogue_turns[_dialogue_idx]
	_dialogue_speaker.text = turn[0]
	_dialogue_speaker.add_theme_color_override("font_color", Color("9fd9ff") if turn[0] == "Alice" else Color("b4cbb8"))
	_dialogue_text.text = turn[1]
	helen.dialogue_line(turn[0],turn[1])


func _start_exchange(turns: Array, ending := false) -> void:
	if turns.is_empty():
		return
	_pending_ending_card = ending
	_in_dialogue = true
	_dialogue_turns = turns
	_dialogue_idx = 0
	_show_turn()
	_dialogue_panel.visible = true
	_prompt_panel.visible = false
	_player.input_locked = true


func advance_dialogue() -> void:
	if not _in_dialogue:
		return
	_dialogue_idx += 1
	if _dialogue_idx >= _dialogue_turns.size():
		_in_dialogue = false
		helen.dialogue_line("", "")
		_dialogue_panel.visible = false
		_player.input_locked = false
		if _pending_ending_card:
			_pending_ending_card = false
			open_ending_card()
	else:
		_show_turn()


func _raycast() -> Dictionary:
	var cam: Camera3D = _player.camera
	var origin := cam.global_position
	var end := origin - cam.global_transform.basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(origin, end)
	q.collision_mask = 4
	q.exclude = [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func trigger_porch_ending() -> void:
	_start_exchange(finale.get_porch_ending_lines(), true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if _in_ending:
				close_ending_card()
			elif _in_decision:
				close_decision_modal()
			elif _in_dialogue:
				_pending_ending_card = false
				_in_dialogue = false
				helen.dialogue_line("", "")
				_dialogue_panel.visible = false
				_player.input_locked = false
			elif not _is_paused:
				save_progress()
				_is_paused = true
				_player.input_locked = true
				_player.set_mouse_captured(false)
				_pause_ui.open_menu(true, false)
			else:
				_on_pause_resumed()
			get_viewport().set_input_as_handled()
			return
		if _is_paused or _in_decision or _in_ending:
			return
		if _in_dialogue and (kc == KEY_E or kc == KEY_SPACE or kc == KEY_ENTER):
			advance_dialogue()
			get_viewport().set_input_as_handled()
			return
		if not _in_dialogue:
			if kc == KEY_TAB:
				toggle_checklist()
				get_viewport().set_input_as_handled()
				return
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
			if kc == KEY_4:
				set_tool(ToolMode.SPONGE)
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

	if _is_paused or _in_decision or _in_ending:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if _in_dialogue:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				advance_dialogue()
				get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_tool((active_tool + 3) % 4)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_tool((active_tool + 1) % 4)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_primary_action()


func _handle_primary_action() -> void:
	_tool_swing = 1.0
	var hit := _raycast()
	var col: Object = hit["collider"] if not hit.is_empty() else null

	if col != null and col.has_meta("moms_sentimental_id"):
		open_decision_modal(str(col.get_meta("moms_sentimental_id")))
		return
	if col != null and col.has_meta("moms_story_note_id"):
		hoard.inspect_story_note(str(col.get_meta("moms_story_note_id")))
		return

	if active_tool == ToolMode.TRASH_BAG:
		if col != null:
			if col.has_meta("moms_dumpster"):
				_dump_bag_with_feedback()
				return
			if col.has_meta("moms_hoard_idx"):
				hoard.clear_mound_layer(int(col.get_meta("moms_hoard_idx")))
				return
			if col.has_meta("moms_trash_can"):
				cleaning.interact_trash_can(str(col.get_meta("moms_trash_can")))
				return
			if col.has_meta("moms_box_idx"):
				cleaning.break_down_box(int(col.get_meta("moms_box_idx")))
				return
			if col.has_meta("moms_mail_idx"):
				living_room.clear_mail_stack(int(col.get_meta("moms_mail_idx")))
				return
			if col.has_meta("moms_book_idx"):
				living_room.reshelve_book(int(col.get_meta("moms_book_idx")))
				return
			if col.has_meta("moms_fridge_item_idx"):
				kitchen.clear_fridge_item(int(col.get_meta("moms_fridge_item_idx")))
				return
			if col.has_meta("moms_freezer_item_idx"):
				kitchen.clear_freezer_item(int(col.get_meta("moms_freezer_item_idx")))
				return
			if col.has_meta("moms_pantry_idx"):
				kitchen.clear_pantry_item(int(col.get_meta("moms_pantry_idx")))
				return
			if col.has_meta("moms_expired_rx_idx"):
				back_rooms.clear_expired_bottle(int(col.get_meta("moms_expired_rx_idx")))
				return
			if col.has_meta("moms_active_rx"):
				back_rooms.inspect_active_prescription()
				return
			if col.has_meta("moms_laundry_idx"):
				back_rooms.clear_laundry_pile(int(col.get_meta("moms_laundry_idx")))
				return
			if col.has_meta("moms_keepsake_idx"):
				back_rooms.tidy_keepsake(int(col.get_meta("moms_keepsake_idx")))
				return
			if col.has_meta("moms_master_pile_idx"):
				finale.clear_bedroom_pile(int(col.get_meta("moms_master_pile_idx")))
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
			if col.has_meta("moms_hidden_stain_idx"):
				hoard.clean_hidden_stain(int(col.get_meta("moms_hidden_stain_idx")))
				return

	if active_tool == ToolMode.SPONGE:
		if col != null:
			if col.has_meta("moms_dish_idx"):
				kitchen.wash_dish_stack(int(col.get_meta("moms_dish_idx")))
				return
			if col.has_meta("moms_spill_idx"):
				kitchen.wipe_sticky_spill(int(col.get_meta("moms_spill_idx")))
				return
			if col.has_meta("moms_bath_fixture_id"):
				back_rooms.scrub_bathroom_fixture(str(col.get_meta("moms_bath_fixture_id")))
				return
			if col.has_meta("moms_old_aquarium"):
				back_rooms.wipe_old_aquarium()
				return


func _handle_interact() -> void:
	var hit := _raycast()
	if hit.is_empty():
		return
	var col: Object = hit["collider"]
	if col.has_meta("moms_sentimental_id"):
		open_decision_modal(str(col.get_meta("moms_sentimental_id")))
	elif col.has_meta("moms_story_note_id"):
		hoard.inspect_story_note(str(col.get_meta("moms_story_note_id")))
	elif col.has_meta("moms_master_curtains"):
		finale.open_curtains()
	elif col.has_meta("moms_master_bed"):
		finale.make_master_bed()
	elif col.has_meta("moms_clinic_referral"):
		finale.place_clinic_referral()
	elif col.has_meta("moms_facedown_photo"):
		finale.tuck_facedown_photo()
	elif col.has_meta("moms_master_pile_idx"):
		finale.clear_bedroom_pile(int(col.get_meta("moms_master_pile_idx")))
	elif col.has_meta("moms_fridge"):
		kitchen.toggle_fridge()
	elif col.has_meta("moms_freezer"):
		kitchen.toggle_freezer()
	elif col.has_meta("moms_med_cabinet"):
		back_rooms.toggle_med_cabinet()
	elif col.has_meta("moms_active_rx"):
		back_rooms.inspect_active_prescription()
	elif col.has_meta("moms_laundry_idx"):
		back_rooms.clear_laundry_pile(int(col.get_meta("moms_laundry_idx")))
	elif col.has_meta("moms_keepsake_idx"):
		back_rooms.tidy_keepsake(int(col.get_meta("moms_keepsake_idx")))
	elif col.has_meta("moms_dish_idx"):
		kitchen.wash_dish_stack(int(col.get_meta("moms_dish_idx")))
	elif col.has_meta("moms_door_id"):
		layout.toggle_door(str(col.get_meta("moms_door_id")))
	elif col.has_meta("helen_npc"):
		if finale.porch_ready:
			trigger_porch_ending()
		else:
			(col.get_meta("helen_npc") as HelenNPC).interact()
	elif col.has_meta("moms_dumpster"):
		if cleaning.carrying_tied_bag or cleaning.bag_fill > 0:
			_dump_bag_with_feedback()
		else:
			_start_dialogue("Alice", ["The rental dumpster. Fill a trash bag inside, then haul it out here."])
	elif col.has_meta("moms_trash_can"):
		cleaning.interact_trash_can(str(col.get_meta("moms_trash_can")))
	elif col.has_meta("moms_mop_bucket"):
		cleaning.rinse_mop()
	elif col.has_meta("moms_book_idx"):
		living_room.reshelve_book(int(col.get_meta("moms_book_idx")))
	elif col.has_meta("alice_car"):
		save_progress()
		exit_to_hallway_requested.emit()


func _process(delta: float) -> void:
	if _is_paused:
		return
	helen.update_presence(delta, _player.camera.global_position)

	_save_timer += delta
	if _save_timer >= 15.0:
		_save_timer = 0.0
		save_progress()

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
	if not _in_dialogue and not _in_decision and not _in_ending and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _action_cd <= 0.0:
		_handle_primary_action()
		_action_cd = 0.22

	var room_name := layout.get_room_name_at(_player.global_position)
	if room_name != _last_room_name:
		_last_room_name = room_name
		_room_label.text = "Mom's House — " + room_name
		_update_helen_for_alice_room(room_name)
		_update_ambient_audio(room_name)

	if _in_dialogue or _in_decision or _in_ending:
		_prompt_panel.visible = false
		return

	_update_crosshair_prompt()


func _update_crosshair_prompt() -> void:
	var hit := _raycast()
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col.has_meta("moms_sentimental_id"):
			var it := living_room.get_sentimental_item(str(col.get_meta("moms_sentimental_id")))
			_prompt_label.text = "[E / LMB] Decide with Mom: %s" % str(it.get("name", "Item"))
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_story_note_id"):
			var nid := str(col.get_meta("moms_story_note_id"))
			var ntitle := str(hoard.story_notes.get(nid, {}).get("title", "Note"))
			_prompt_label.text = "[E / LMB] Look at %s" % ntitle
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_hoard_idx"):
			var hidx := int(col.get_meta("moms_hoard_idx"))
			var layers := int(hoard.mounds[hidx]["layers_left"])
			_prompt_label.text = "[LMB] Bag Hoard Mound Layer (%d left)" % layers if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag to clear mound"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_hidden_stain_idx"):
			_prompt_label.text = "[LMB] Mop Hidden Floor Stain" if active_tool == ToolMode.WET_MOP else "Equip [3] Wet Mop to scrub hidden stain"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_master_curtains"):
			_prompt_label.text = "[E] Open Heavy Curtains"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_master_bed"):
			_prompt_label.text = "[E] Make Mom's Bed"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_clinic_referral"):
			_prompt_label.text = "[E] Set Clinic Referral Card on Dresser"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_facedown_photo"):
			_prompt_label.text = "[E] Tuck Old Photo Gently in Drawer"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_master_pile_idx"):
			_prompt_label.text = "[LMB / E] Clear Bedroom Pile"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_med_cabinet"):
			_prompt_label.text = "[E] %s Medicine Cabinet" % ("Close" if back_rooms.med_cabinet_open else "Open")
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_expired_rx_idx"):
			_prompt_label.text = "[LMB] Bag Expired Empty Bottle" if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_active_rx"):
			_prompt_label.text = "[E / LMB] Helen's Current Prescription"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_bath_fixture_id"):
			_prompt_label.text = "[LMB] Scrub Bathroom Fixture" if active_tool == ToolMode.SPONGE else "Equip [4] Scrub Sponge to scrub"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_old_aquarium"):
			_prompt_label.text = "[LMB] Wipe Dusty Aquarium Glass" if active_tool == ToolMode.SPONGE else "Equip [4] Scrub Sponge to clean glass"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_laundry_idx"):
			_prompt_label.text = "[LMB / E] Clear Laundry / Overflow Pile"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_keepsake_idx"):
			_prompt_label.text = "[LMB / E] Tidy Childhood Keepsake"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_fridge"):
			_prompt_label.text = "[E] %s Refrigerator" % ("Close" if kitchen.fridge_open else "Open")
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_freezer"):
			_prompt_label.text = "[E] %s Chest Deep Freezer" % ("Close" if kitchen.freezer_open else "Lift Lid on")
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_fridge_item_idx"):
			_prompt_label.text = "[LMB] Bag Expired Fridge Food" if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag to toss expired food"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_freezer_item_idx"):
			_prompt_label.text = "[LMB] Bag Freezer-Burned Package" if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag to clear freezer"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_pantry_idx"):
			_prompt_label.text = "[LMB] Bag Expired Pantry Item" if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag to toss pantry item"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_dish_idx"):
			_prompt_label.text = "[LMB / E] Wash Dirty Dishes at Sink"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_spill_idx"):
			_prompt_label.text = "[LMB] Wipe Sticky Spill" if active_tool == ToolMode.SPONGE else "Equip [4] Scrub Sponge to wipe spill"
			_prompt_panel.visible = true
			return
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
		if col.has_meta("moms_mail_idx"):
			_prompt_label.text = "[LMB] Bag Old Mail / Magazine Stack" if active_tool == ToolMode.TRASH_BAG else "Switch to [1] Trash Bag to clear mail"
			_prompt_panel.visible = true
			return
		if col.has_meta("moms_book_idx"):
			_prompt_label.text = "[LMB / E] Return Book to Oak Bookshelf"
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
			_prompt_label.text = "[E] Drive Home"
			_prompt_panel.visible = true
			return

	if active_tool == ToolMode.TRASH_BAG:
		var cam: Camera3D = _player.camera
		if cleaning.find_aimed_trash(cam.global_position, -cam.global_transform.basis.z, REACH) >= 0:
			_prompt_label.text = "[LMB] Bag Trash"
			_prompt_panel.visible = true
			return

	_prompt_panel.visible = false
