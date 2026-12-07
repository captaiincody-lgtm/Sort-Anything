class_name CandyRoomController
extends Node3D

## Gothic-Cozy Halloween Candy Sorting Room!
## - Creepy mossy brick floor, dark Victorian walls with spiderwebs, moody candlelight & moonlight!
## - ALL 18 Glass Candy Jars clustered conveniently on a stepped double-row apothecary counter!
## - Fill a jar to 100% -> brass/cork lid snaps shut -> press [E] to carry it to the Left Window!
## - A smiling Trick-or-Treater Kid arrives outside ("Thank you!"), grabs their favorite candy jar,
##   and leaves a gleaming Halloween Trinket on the sill -> pick it up & open your Binder with [Tab]!
## - Includes: Retro CRT Static TV (SILENT by default; [E] turns volume dial), Animatronic Frankenstein,
##   real crawling/rappelling Spiders, candy-relocating Rats, Upgrade Cart [U], and Chaos Pets [P]!

signal exit_to_hallway_requested()

var _player: FirstPersonController
var _candy_mgr: CandyManager
var _pet_event: PetChaosEvent
var _delivery_window: DeliveryWindow
var _decor: GothicDecorAndCritters
var _world_labels: WorldLabelOverlay
var _hud: RoomHUD
var _binder_ui: TrinketBinderUI
var _shop_ui: UpgradeShopUI
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect

var _jars: Array[CandyJar] = []
var _bags: Array[CandyBag] = []
var _hovered_jar: CandyJar = null
var _carried_jar: CandyJar = null

var _combo_count: int = 0
var _combo_timer: float = 0.0
var _scoop_cd: float = 0.0
var _deposit_cd: float = 0.0
var _jar_sfx_cd: float = 0.0
var _radar_cd: float = 0.0
var _pet_spawn_timer: float = 125.0
var _autosave_timer: float = 30.0
var _pickup_streak: int = 0
var _ui_open: bool = false
var _victory_celebrated: bool = false


func _ready() -> void:
	SoundManager.play_music("halloween")
	_world_labels = WorldLabelOverlay.new()
	_world_labels.name = "WorldLabelOverlay"
	add_child(_world_labels)

	_setup_environment()
	_build_gothic_room_architecture()
	_build_clustered_jar_counter()
	_build_left_delivery_window()
	_build_overflowing_bags()
	_build_shop_cart_and_exit_door()
	_setup_player()

	_candy_mgr = CandyManager.new()
	_candy_mgr.name = "CandyManager"
	add_child(_candy_mgr)
	_candy_mgr.initialize(_player, _jars, _bags)
	_candy_mgr.candy_jarred.connect(_on_candy_jarred)
	_candy_mgr.golden_candy_found.connect(_on_golden_found)
	_candy_mgr.bucket_changed.connect(_refresh_bucket_ui)

	_decor = GothicDecorAndCritters.new()
	_decor.name = "GothicDecorAndCritters"
	add_child(_decor)
	_decor.setup(_candy_mgr, _world_labels)
	_decor.rat_moved_candy.connect(_on_rat_moved_candy)

	_pet_event = PetChaosEvent.new()
	_pet_event.name = "PetChaosEvent"
	add_child(_pet_event)
	_pet_event.setup(_candy_mgr, Vector3(0.0, 0.0, 5.7))
	_pet_event.pet_arrived.connect(_on_pet_arrived)
	_pet_event.pet_calmed.connect(_on_pet_calmed)
	_pet_event.pet_left.connect(_on_pet_left)

	_setup_ui()
	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.coins_changed.connect(func(c): _hud.set_coins(c))
	GameState.upgrades_changed.connect(_refresh_bucket_ui)
	GameState.trinkets_changed.connect(_refresh_progress_hud)
	_sync_pixel_shader()
	_refresh_all_hud()

	_hud.show_toast("Fill the 18 Glass Candy Jars, seal them, and deliver to the Left Window! Press [Tab] for your Trinket Binder!", 5.2, Color(1.0, 0.65, 0.20))


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.03, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.46, 0.38, 0.60)
	e.ambient_light_energy = 0.44
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	var moon_dir := DirectionalLight3D.new()
	moon_dir.rotation_degrees = Vector3(-56.0, -32.0, 0.0)
	moon_dir.light_color = Color(0.76, 0.80, 1.0)
	moon_dir.light_energy = 0.42
	moon_dir.shadow_enabled = true
	add_child(moon_dir)

	var light_spots := [
		[Vector3(0.0, 3.3, -3.4), Color(1.0, 0.72, 0.36), 2.2, 9.0],
		[Vector3(-2.6, 3.1, -3.6), Color(1.0, 0.66, 0.28), 1.35, 6.2],
		[Vector3(2.6, 3.1, -3.6), Color(1.0, 0.66, 0.28), 1.35, 6.2],
		[Vector3(0.0, 3.4, 1.2), Color(1.0, 0.68, 0.34), 1.9, 9.2],
		[Vector3(-3.8, 2.8, 5.2), Color(0.95, 0.52, 0.26), 1.1, 6.5],
	]
	for ls in light_spots:
		var ol := OmniLight3D.new()
		ol.position = ls[0]
		ol.light_color = ls[1]
		ol.light_energy = ls[2]
		ol.omni_range = ls[3]
		add_child(ol)


func _make_static_box(size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	sb.add_child(mi)
	add_child(sb)
	return sb


func _build_gothic_room_architecture() -> void:
	var brick_mat := AssetHelper.make_pixel_material("res://assets/textures/props/creepy_brick_floor.png", 0.86, Vector3(9.0, 9.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_wall.png", 0.88, Vector3(6.0, 1.6, 1.0))
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.09, 0.06, 0.14)
	var beam_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.8, Vector3(4.0, 1.0, 1.0))

	_make_static_box(Vector3(14.8, 0.2, 13.8), Vector3(0.0, -0.1, 0.0), brick_mat)
	_make_static_box(Vector3(14.8, 0.2, 13.8), Vector3(0.0, 4.5, 0.0), ceil_mat)

	_make_static_box(Vector3(0.2, 4.6, 13.8), Vector3(7.3, 2.2, 0.0), wall_mat)
	_make_static_box(Vector3(14.8, 4.6, 0.2), Vector3(0.0, 2.2, -6.8), wall_mat)
	_make_static_box(Vector3(14.8, 4.6, 0.2), Vector3(0.0, 2.2, 6.8), wall_mat)

	_make_static_box(Vector3(0.2, 4.6, 5.95), Vector3(-7.3, 2.2, -3.82), wall_mat)
	_make_static_box(Vector3(0.2, 4.6, 5.55), Vector3(-7.3, 2.2, 4.02), wall_mat)
	_make_static_box(Vector3(0.2, 0.96, 2.2), Vector3(-7.3, 0.48, 0.2), wall_mat)
	_make_static_box(Vector3(0.2, 1.55, 2.2), Vector3(-7.3, 3.72, 0.2), wall_mat)

	for rz in [-4.5, -1.5, 1.5, 4.5]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(14.6, 0.24, 0.26)
		bm.material = beam_mat
		beam.mesh = bm
		beam.position = Vector3(0.0, 4.30, rz)
		add_child(beam)

	for corner in [Vector3(-6.2, 0.0, -5.8), Vector3(-6.2, 0.0, 5.8)]:
		var jack := AssetHelper.instantiate_glb("res://assets/models/props/jack_o_lantern.glb", Vector3(1.05, 1.05, 1.05))
		jack.position = corner
		add_child(jack)
		jack.look_at(Vector3(0.0, 0.3, 0.0), Vector3.UP)


func _build_clustered_jar_counter() -> void:
	"""3 organic, slightly curved/staggered tiers of 6 Glass Candy Jars (18 total)!
	Looks like a charming, lived-in crescent apothecary display rather than a rigid rectangle!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.68, Vector3(3.0, 1.0, 1.0))

	# Gently crescent-curved 3-tier apothecary counter (center + softly angled left & right wings!)
	# Tier 1 (Front, Y = 0.76), Tier 2 (Middle, Y = 1.08), Tier 3 (Back, Y = 1.40)
	_make_static_box(Vector3(3.2, 0.76, 2.35), Vector3(0.0, 0.38, -4.95), dark_wood, 0.0)
	_make_static_box(Vector3(2.4, 0.76, 2.15), Vector3(-2.35, 0.38, -4.55), dark_wood, 0.26)
	_make_static_box(Vector3(2.4, 0.76, 2.15), Vector3(2.35, 0.38, -4.55), dark_wood, -0.26)

	# Middle riser steps (organic staggered heights & curve!)
	_make_static_box(Vector3(3.0, 0.32, 1.45), Vector3(0.0, 0.92, -5.35), dark_wood, 0.0)
	_make_static_box(Vector3(2.1, 0.32, 1.35), Vector3(-2.20, 0.92, -5.00), dark_wood, 0.26)
	_make_static_box(Vector3(2.1, 0.32, 1.35), Vector3(2.20, 0.92, -5.00), dark_wood, -0.26)

	# Top rear apothecary shelf riser!
	_make_static_box(Vector3(2.8, 0.32, 0.76), Vector3(0.0, 1.24, -5.72), dark_wood, 0.0)
	_make_static_box(Vector3(1.9, 0.32, 0.72), Vector3(-2.05, 1.24, -5.42), dark_wood, 0.26)
	_make_static_box(Vector3(1.9, 0.32, 0.72), Vector3(2.05, 1.24, -5.42), dark_wood, -0.26)

	var sign_anchor := Node3D.new()
	sign_anchor.position = Vector3(0.0, 2.58, -5.70)
	add_child(sign_anchor)
	_world_labels.register_label(
		sign_anchor,
		Vector3.ZERO,
		"★ APOTHECARY CANDY JARS ★\nFill to 100% → Seal Lid → Carry to Left Window!",
		15,
		Color(1.0, 0.88, 0.45),
		12.5,
		true
	)

	# Organic crescent placement: 3 curved rows x 6 jars with subtle hand-placed stagger & tilt!
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	var row_defs := [
		{"y": 0.76, "base_z": -4.22, "arc_z": 0.48, "span_x": 2.45}, # Front row (6 jars)
		{"y": 1.08, "base_z": -4.96, "arc_z": 0.42, "span_x": 2.38}, # Middle row (6 jars)
		{"y": 1.40, "base_z": -5.66, "arc_z": 0.36, "span_x": 2.22}, # Top back row (6 jars)
	]

	_jars.clear()
	var jar_idx := 0
	for r_i in range(row_defs.size()):
		var rd: Dictionary = row_defs[r_i]
		for col in range(6):
			var u := (float(col) / 5.0) * 2.0 - 1.0 # -1.0 .. +1.0
			# Slight alternating row stagger so jars nestle naturally between the row in front!
			var stagger_x := (0.14 if r_i == 1 else (-0.08 if r_i == 2 else 0.0)) + rng.randf_range(-0.09, 0.09)
			var jx := u * float(rd["span_x"]) + stagger_x
			# Curved horseshoe bend forward on the wings + cozy organic depth jitter!
			var jz := float(rd["base_z"]) + (u * u) * float(rd["arc_z"]) + rng.randf_range(-0.10, 0.10)
			var jy: float = float(rd["y"])

			var jar := CandyJar.new()
			jar.name = "CandyJar_%02d" % jar_idx
			jar.position = Vector3(jx, jy, jz)
			jar.rotation.y = -u * 0.28 + rng.randf_range(-0.18, 0.18)
			var sc := rng.randf_range(0.94, 1.05)
			jar.scale = Vector3(sc, sc, sc)
			add_child(jar)
			jar.setup(jar_idx, _world_labels)
			jar.jar_sealed.connect(_on_jar_sealed)
			_jars.append(jar)
			jar_idx += 1


func _build_left_delivery_window() -> void:
	_delivery_window = DeliveryWindow.new()
	_delivery_window.name = "DeliveryWindow"
	_delivery_window.position = Vector3(-7.12, 0.96, 0.2)
	_delivery_window.rotation.y = PI * 0.5
	add_child(_delivery_window)
	_delivery_window.setup(_world_labels)
	_delivery_window.delivery_started.connect(_on_delivery_started)
	_delivery_window.trinket_left_on_sill.connect(_on_trinket_left)
	_delivery_window.trinket_picked_up.connect(_on_trinket_picked_up)


func _build_overflowing_bags() -> void:
	var bag_layout := [
		["bag_pumpkin", Vector3(-2.35, 0.0, -0.15), 0.35],
		["bag_witch", Vector3(2.35, 0.0, -0.25), -0.45],
		["bag_ghost", Vector3(0.0, 0.0, 0.75), 0.12],
		["bag_stripe", Vector3(-3.05, 0.0, 1.95), 0.80],
		["bag_bat", Vector3(3.05, 0.0, 1.85), -0.70],
		["bag_pumpkin", Vector3(-1.15, 0.0, 2.95), 1.45],
		["bag_witch", Vector3(1.25, 0.0, 2.90), -1.35],
	]
	_bags.clear()
	for i in range(bag_layout.size()):
		var bag := CandyBag.new()
		bag.name = "CandyBag_%d" % i
		bag.position = bag_layout[i][1]
		bag.rotation.y = bag_layout[i][2]
		add_child(bag)
		bag.setup(i, bag_layout[i][0])
		bag.bag_shaken.connect(_on_bag_shaken)
		_bags.append(bag)


func _build_shop_cart_and_exit_door() -> void:
	var cart := StaticBody3D.new()
	cart.collision_layer = 1 | 4
	cart.position = Vector3(-4.0, 0.0, 5.75)
	cart.rotation.y = PI
	cart.set_meta("upgrade_cart", true)
	var ccol := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.7, 2.2, 1.0)
	ccol.shape = cbox
	ccol.position = Vector3(0.0, 1.1, 0.0)
	cart.add_child(ccol)
	cart.add_child(AssetHelper.instantiate_glb("res://assets/models/props/candy_cart.glb", Vector3.ONE))
	add_child(cart)
	_world_labels.register_label(cart, Vector3(0.0, 2.65, 0.0), "★ UPGRADE CART ★\n[E] or [U] Spend Sugar Coins", 14, Color(1.0, 0.88, 0.35), 9.0, true)

	var door := StaticBody3D.new()
	door.collision_layer = 1 | 4
	door.position = Vector3(0.0, 0.0, 6.62)
	door.set_meta("exit_door", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.5, 2.5, 0.35)
	dcol.shape = dbox
	dcol.position = Vector3(0.0, 1.25, 0.0)
	door.add_child(dcol)
	door.add_child(AssetHelper.instantiate_glb("res://assets/models/props/halloween_candy_door.glb", Vector3.ONE))
	add_child(door)
	_world_labels.register_label(door, Vector3(0.0, 2.85, -0.22), "← BACK TO THE HALLWAY\n[E] Save & Exit Room", 14, Color(0.98, 0.92, 0.80), 9.5, true)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.position = Vector3(0.0, 0.1, 4.6)
	add_child(_player)


func _setup_ui() -> void:
	var px_layer := CanvasLayer.new()
	px_layer.layer = 5
	add_child(px_layer)
	_pixel_overlay = ColorRect.new()
	_pixel_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/shaders/pixel_retro.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/pixel_retro.gdshader")
		_pixel_overlay.material = sm
	px_layer.add_child(_pixel_overlay)

	_hud = RoomHUD.new()
	add_child(_hud)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_all_modals)
	add_child(_binder_ui)

	_shop_ui = UpgradeShopUI.new()
	_shop_ui.shop_closed.connect(_close_all_modals)
	add_child(_shop_ui)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_close_all_modals)
	_pause_ui.return_hallway_requested.connect(_save_and_exit_hallway)
	_pause_ui.summon_pet_requested.connect(_on_summon_pet_now)
	_pause_ui.reset_room_requested.connect(_on_reset_room)
	add_child(_pause_ui)


func _sync_pixel_shader() -> void:
	if _pixel_overlay and _pixel_overlay.material is ShaderMaterial:
		var sm := _pixel_overlay.material as ShaderMaterial
		sm.set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		sm.set_shader_parameter("pixel_size", GameState.pixel_size)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _binder_ui.visible or _shop_ui.visible or _pause_ui.visible:
			_close_all_modals()
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_binder"):
		if _binder_ui.visible:
			_close_all_modals()
		elif not _pause_ui.visible and not _shop_ui.visible:
			_open_binder()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_shop"):
		if _shop_ui.visible:
			_close_all_modals()
		elif not _pause_ui.visible and not _binder_ui.visible:
			_open_shop()
		get_viewport().set_input_as_handled()
		return

	if _ui_open:
		return

	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_candy_mgr.cycle_active_bucket_type(-1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_candy_mgr.cycle_active_bucket_type(1)

	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc >= KEY_1 and kc <= KEY_9:
			_candy_mgr.set_active_bucket_slot(kc - KEY_1)

	if event.is_action_pressed("radar_ping") and _radar_cd <= 0.0:
		_radar_cd = 1.5
		var filter_t := _candy_mgr.get_active_bucket_type()
		var found := _candy_mgr.trigger_radar_ping(filter_t)
		if filter_t >= 0 and found == 0:
			found = _candy_mgr.trigger_radar_ping(-1)
		if found > 0:
			var label := "matching" if filter_t >= 0 else "stray"
			_hud.show_toast("CANDY RADAR! Highlighted %d %s candies!" % [found, label], 2.5, Color(1.0, 0.92, 0.30))
		else:
			_hud.show_toast("CANDY RADAR: All loose candies are in your bucket or jars!", 2.5)

	if event.is_action_pressed("trigger_pet"):
		_on_summon_pet_now()


func _open_binder() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_binder_ui.open_binder()


func _open_shop() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_shop_ui.open_shop()


func _open_pause() -> void:
	_save_room_progress()
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_pause_ui.open_menu(true)


func _close_all_modals() -> void:
	_binder_ui.visible = false
	_shop_ui.visible = false
	_pause_ui.visible = false
	_ui_open = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _save_room_progress() -> void:
	GameState.saved_room_state = _candy_mgr.export_save_state()
	GameState.save_game()


func _save_and_exit_hallway() -> void:
	if _carried_jar != null:
		_put_down_carried_jar()
	_save_room_progress()
	_close_all_modals()
	SoundManager.play_sfx("door_open", 0.92, -2.0)
	exit_to_hallway_requested.emit()


func _on_summon_pet_now() -> void:
	_close_all_modals()
	if _pet_event.is_active():
		_hud.show_toast("%s is already zooming around the room!" % _pet_event.pet_name, 2.5)
	else:
		_pet_event.trigger_visit()


func _on_reset_room() -> void:
	GameState.reset_halloween_room()
	_close_all_modals()
	get_tree().reload_current_scene()


func _process(delta: float) -> void:
	_scoop_cd = maxf(0.0, _scoop_cd - delta)
	_deposit_cd = maxf(0.0, _deposit_cd - delta)
	_jar_sfx_cd = maxf(0.0, _jar_sfx_cd - delta)
	_radar_cd = maxf(0.0, _radar_cd - delta)

	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0
			_hud.set_combo(0, 1)

	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = 30.0
		_save_room_progress()

	if not _ui_open and GameState.pet_chaos_enabled and not _pet_event.is_active():
		if GameState.halloween_sorted < _candy_mgr.total_candies - 100:
			_pet_spawn_timer -= delta
			if _pet_spawn_timer <= 0.0:
				_pet_spawn_timer = randf_range(140.0, 210.0)
				_pet_event.trigger_visit()

	if _ui_open:
		return

	_handle_aim_and_interactions()


func _handle_aim_and_interactions() -> void:
	var ray_origin := _player.camera.global_position
	var ray_dir := -_player.camera.global_transform.basis.z
	var hit := _player.get_aim_ray(4.8)

	var collider = hit.get("collider", null) if not hit.is_empty() else null
	var hit_pos: Vector3 = hit.get("position", ray_origin + ray_dir * 3.0) if not hit.is_empty() else (ray_origin + ray_dir * 3.0)

	var current_jar: CandyJar = collider.get_meta("candy_jar") if (collider and collider.has_meta("candy_jar")) else null
	if _hovered_jar and _hovered_jar != current_jar:
		_hovered_jar.set_hovered(false)
	_hovered_jar = current_jar
	if _hovered_jar:
		_hovered_jar.set_hovered(true)

	# 1. Left-Wall Delivery Window!
	if collider and collider.has_meta("delivery_window"):
		_handle_delivery_window_interaction()
		return

	# 2. Old Retro CRT TV (Volume Dial — silent unless turned up!)
	if collider and collider.has_meta("crt_tv"):
		var vol_lbl := GothicDecorAndCritters.CRT_VOL_LABELS[_decor.crt_vol_idx]
		_hud.set_prompt("Old Static CRT TV (Volume: %s)" % vol_lbl, "[E] Turn Volume Dial", Color(0.75, 0.88, 1.0))
		if Input.is_action_just_pressed("interact"):
			var new_lbl := _decor.cycle_crt_volume()
			_hud.show_toast("CRT TV Static Volume: %s" % new_lbl, 2.0, Color(0.68, 0.86, 1.0))
		return

	# 3. Animatronic Frankenstein!
	if collider and collider.has_meta("animatronic_frank"):
		_hud.set_prompt("Animatronic Frankenstein", "[E] Press Spooky Try-Me Button!", Color(0.58, 1.0, 0.52))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_decor.trigger_frankenstein()
		return

	# 4. Chaos Pet petting!
	if collider and collider.has_meta("chaos_pet"):
		var pet: PetChaosEvent = collider.get_meta("chaos_pet")
		_hud.set_prompt(pet.pet_name, "[E] Pet & Give Golden Treat! (+%d Coins)" % GameState.get_pet_treat_bonus(), Color(1.0, 0.72, 0.88))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			pet.pet_and_calm()
		return

	# 5. Upgrade Cart!
	if collider and collider.has_meta("upgrade_cart"):
		_hud.set_prompt("Candy Shop Upgrade Cart", "[E] or [U] Open Upgrades (★ %d Coins)" % GameState.sugar_coins, Color(1.0, 0.88, 0.35))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_shop()
		return

	# 6. Exit Door!
	if collider and collider.has_meta("exit_door"):
		_hud.set_prompt("Gothic Hallway Door", "[E] Save Progress & Return to The Hallway", Color(1.0, 0.94, 0.76))
		if Input.is_action_just_pressed("interact"):
			_save_and_exit_hallway()
		return

	# If currently carrying a sealed full Candy Jar, guide player to the Left Window!
	if _carried_jar != null:
		var cinfo := CandyCatalog.get_by_index(_carried_jar.assigned_type)
		_hud.set_prompt(
			"Carrying Full %s Jar!" % cinfo.get("name", "Candy"),
			"Walk to the Left-Wall Window Sill to hand it to a Trick-or-Treater!  •  [Right-Click] Set Jar Back Down",
			Color(1.0, 0.90, 0.32)
		)
		if Input.is_action_just_pressed("secondary_action"):
			_put_down_carried_jar()
		return

	# 7. Glass Candy Jar interaction!
	if current_jar != null:
		_handle_jar_interaction(current_jar)
		return

	# 8. Loose Candy & Overflowing Bags!
	var aimed_cid := _candy_mgr.find_aimed_loose_candy(ray_origin, ray_dir, 4.4)
	var aimed_bag: CandyBag = collider.get_meta("candy_bag") if (collider and collider.has_meta("candy_bag")) else null

	if aimed_cid >= 0:
		var t_idx := _candy_mgr.c_type[aimed_cid]
		var info := CandyCatalog.get_by_index(t_idx)
		var loose_rem := _candy_mgr.get_loose_count_for_type(t_idx)
		var sub := "[Hold LMB] Scoop  •  [Hold RMB] Magnet Only %s (%d left)" % [info["name"], loose_rem]
		if aimed_bag:
			sub += "  •  [E] Shake Bag"
		_hud.set_prompt("%s — %s" % [info["name"], info["tagline"]], sub, info["color"].lightened(0.25))
	elif aimed_bag != null:
		_hud.set_prompt("Overflowing Halloween Candy Bag", "[E] Shake & Pour Candy Waterfall!  •  [Hold LMB] Scoop", Color(1.0, 0.72, 0.25))
	else:
		_hud.set_prompt("")

	if aimed_bag != null and Input.is_action_just_pressed("interact"):
		aimed_bag.shake_and_pour()

	if Input.is_action_pressed("primary_action") and _scoop_cd <= 0.0:
		var scoop_center := _candy_mgr.c_pos[aimed_cid] if aimed_cid >= 0 else hit_pos
		if _candy_mgr.try_collect_golden_near(scoop_center, 0.95):
			_scoop_cd = 0.25
			return
		var pick_batch := GameState.get_scoop_batch()
		var picked := _candy_mgr.scoop_candies(scoop_center, GameState.get_scoop_radius(), -1, pick_batch)
		if picked > 0:
			_scoop_cd = GameState.get_scoop_interval()
			_pickup_streak += 1
			SoundManager.play_pickup(_pickup_streak)
			_player.pulse_bucket(0.65)
		elif _candy_mgr.bucket_total >= GameState.get_bucket_capacity():
			_scoop_cd = 0.45
			_hud.show_toast("Pumpkin Bucket FULL (%d/%d)! Pour candies into the Glass Candy Jars!" % [_candy_mgr.bucket_total, GameState.get_bucket_capacity()], 2.0, Color(1.0, 0.55, 0.20))

	if Input.is_action_pressed("secondary_action") and _scoop_cd <= 0.0:
		var magnet_type := _candy_mgr.c_type[aimed_cid] if aimed_cid >= 0 else _candy_mgr.get_active_bucket_type()
		if magnet_type >= 0:
			var center := _candy_mgr.c_pos[aimed_cid] if aimed_cid >= 0 else hit_pos
			var batch := GameState.get_magnet_batch()
			var picked := _candy_mgr.scoop_candies(center, GameState.get_magnet_radius(), magnet_type, batch)
			if picked > 0:
				_scoop_cd = GameState.get_scoop_interval() * 0.85
				_pickup_streak += 1
				SoundManager.play_pickup(_pickup_streak)
				_player.pulse_bucket(0.8)


func _handle_jar_interaction(jar: CandyJar) -> void:
	if jar.is_sealed and not jar.is_delivered:
		var info := CandyCatalog.get_by_index(jar.assigned_type)
		_hud.set_prompt("★ Sealed %s Jar (100%% FULL!) ★" % info["name"], "[E] or [LMB] Pick up & carry to the Left Delivery Window!", Color(1.0, 0.90, 0.28))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_pick_up_sealed_jar(jar)
		return

	if jar.assigned_type < 0:
		var act := _candy_mgr.get_active_bucket_type()
		if act >= 0:
			var info := CandyCatalog.get_by_index(act)
			_hud.set_prompt("Empty Glass Candy Jar", "[Hold LMB] Fill this jar with %s! (Scroll to change candy)" % info["name"], Color(1.0, 0.92, 0.45))
		else:
			_hud.set_prompt("Empty Glass Candy Jar", "Scoop candy from the bags first, then pour it inside!", Color(0.92, 0.88, 0.96))
	else:
		var info := CandyCatalog.get_by_index(jar.assigned_type)
		var held_matching: int = (_candy_mgr.bucket_by_type.get(jar.assigned_type, []) as Array).size()
		if held_matching > 0:
			_hud.set_prompt("%s Jar (%d / %d)" % [info["name"], jar.filled_count, int(info["count"])], "[Hold LMB] Pour %d from your bucket into jar!" % held_matching, info["color"].lightened(0.25))
		else:
			_hud.set_prompt("%s Jar (%d / %d)" % [info["name"], jar.filled_count, int(info["count"])], "No %s in bucket right now — scoop more!" % info["name"], Color(0.90, 0.85, 0.95))

	if Input.is_action_pressed("primary_action") and _deposit_cd <= 0.0:
		var batch := GameState.get_deposit_batch()
		var res := _candy_mgr.deposit_into_jar(jar, batch)
		if res > 0:
			_deposit_cd = GameState.get_stack_interval()
			_player.pulse_bucket(0.75)
		elif res == -2:
			_deposit_cd = 0.5
			var act := _candy_mgr.get_active_bucket_type()
			var cname: String = CandyCatalog.get_by_index(act).get("name", "This candy")
			_hud.show_toast("%s already has a jar on the counter! Look for its matching icon." % cname, 2.6, Color(1.0, 0.55, 0.25))


func _handle_delivery_window_interaction() -> void:
	if _delivery_window.has_trinket_waiting():
		var tname: String = str(_delivery_window.pending_trinket.get("name", "Halloween Trinket"))
		_hud.set_prompt("★ %s ★" % tname, "[E] or [LMB] Pick up Trinket & add to your Binder [Tab]!", Color(1.0, 0.90, 0.30))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_delivery_window.collect_trinket_from_sill()
	elif _carried_jar != null:
		if _delivery_window.can_accept_jar():
			var cinfo := CandyCatalog.get_by_index(_carried_jar.assigned_type)
			_hud.set_prompt("Trick-or-Treat Window Sill", "[E] or [LMB] Place Full %s Jar on Window Sill!" % cinfo["name"], Color(1.0, 0.92, 0.35))
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
				var type_idx := _carried_jar.assigned_type
				_carried_jar.mark_delivered()
				_candy_mgr.set_jar_candies_visible(_carried_jar.jar_index, false)
				GameState.mark_jar_delivered(type_idx)
				_carried_jar = null
				_player.set_carried_jar_visual(false)
				_delivery_window.place_jar_on_sill(type_idx)
				_save_room_progress()
		else:
			_hud.set_prompt("Trick-or-Treat Window Sill", "Wait for the current trick-or-treater to finish!", Color(0.85, 0.90, 1.0))
	else:
		_hud.set_prompt("Trick-or-Treat Delivery Window", "Fill any Candy Jar to 100%, then carry the sealed jar here!", Color(0.80, 0.90, 1.0))


func _pick_up_sealed_jar(jar: CandyJar) -> void:
	_carried_jar = jar
	jar.set_carried(true)
	_candy_mgr.set_jar_candies_visible(jar.jar_index, false)
	var col: Color = CandyCatalog.get_by_index(jar.assigned_type).get("color", Color.ORANGE)
	_player.set_carried_jar_visual(true, col)
	SoundManager.play_sfx("jar_clink", 0.85, -3.0)
	_hud.show_toast("Picked up Full %s Jar! Carry it to the Left-Wall Window!" % CandyCatalog.get_by_index(jar.assigned_type)["name"], 3.2, Color(1.0, 0.88, 0.30))


func _put_down_carried_jar() -> void:
	if _carried_jar == null:
		return
	_carried_jar.set_carried(false)
	_candy_mgr.set_jar_candies_visible(_carried_jar.jar_index, true)
	_carried_jar = null
	_player.set_carried_jar_visual(false)
	SoundManager.play_sfx("jar_clink", 0.78, -4.0)


func _on_bag_shaken(bag: CandyBag) -> void:
	var poured := _candy_mgr.pour_from_bag(bag)
	if poured > 0:
		_hud.show_toast("WHOOSH! Spilled %d candies out onto the brick floor!" % poured, 2.2, Color(1.0, 0.65, 0.18))
	else:
		_hud.show_toast("This bag's top mound is already spilled out!", 2.0)


func _on_candy_jarred(_type_idx: int, _jar: CandyJar) -> void:
	_combo_count += 1
	_combo_timer = 2.8
	if _combo_count > GameState.best_combo:
		GameState.best_combo = _combo_count

	var mult := clampi(1 + (_combo_count / 15), 1, 8)
	GameState.add_coins(1 * mult)
	if _jar_sfx_cd <= 0.0:
		_jar_sfx_cd = 0.035
		SoundManager.play_jar_combo(_combo_count - 1)
	_hud.set_combo(_combo_count, mult)
	_refresh_progress_hud()

	if not _victory_celebrated and GameState.halloween_sorted >= _candy_mgr.total_candies:
		_victory_celebrated = true
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		_hud.show_toast("★ AMAZING!! ALL 10,000 CANDIES SORTED INTO JARS!! Deliver any sealed jars at the Window! ★", 8.0, Color(1.0, 0.90, 0.22))
		_save_room_progress()


func _on_jar_sealed(_jar: CandyJar, type_idx: int) -> void:
	var info := CandyCatalog.get_by_index(type_idx)
	GameState.add_coins(400)
	SoundManager.play_sfx("set_complete", 1.0, -1.0)
	_hud.show_toast("★ %s JAR SEALED (100%%)! Press [E] to carry it to the Left Window! (+400 Coins) ★" % info["name"], 4.8, Color(1.0, 0.90, 0.25))
	_refresh_progress_hud()
	_save_room_progress()


func _on_delivery_started(_type_idx: int, kid_name: String, _quote: String) -> void:
	_hud.show_toast("%s spotted their favorite candy jar at the window!" % kid_name, 3.2, Color(0.75, 0.92, 1.0))


func _on_trinket_left(trinket: Dictionary) -> void:
	_hud.show_toast("★ %s left you a %s on the Window Sill! Pick it up [E]! ★" % [trinket.get("kid", "Kid"), trinket.get("name", "Trinket")], 4.8, Color(1.0, 0.88, 0.28))


func _on_trinket_picked_up(trinket: Dictionary) -> void:
	GameState.collect_trinket(str(trinket.get("id", "")))
	GameState.add_coins(250)
	_hud.show_toast("★ Added %s to your Trinket Binder! (+250 Coins) Press [Tab] to inspect & swing it! ★" % trinket.get("name", "Trinket"), 4.6, Color(0.65, 1.0, 0.72))
	_refresh_progress_hud()


func _on_rat_moved_candy(candy_name: String) -> void:
	var first := candy_name.left(1).to_lower()
	var article := "an" if first in ["a", "e", "i", "o", "u"] else "a"
	_hud.show_toast("Squeak! A mischievous rat just dragged %s %s across the brick floor!" % [article, candy_name], 2.8, Color(0.78, 0.72, 0.92))


func _on_golden_found(total_found: int) -> void:
	_hud.show_toast("★ GOLDEN KING-SIZE BAR FOUND! (%d/8) +350 Sugar Coins! ★" % total_found, 4.5, Color(1.0, 0.88, 0.20))
	_refresh_progress_hud()
	_save_room_progress()


func _on_pet_arrived(pname: String, is_dog: bool) -> void:
	var action := "WOOF!! %s busted in with the zoomies! Press [E] to pet!" if is_dog else "MEOW!! %s is batting the loose candy everywhere! Press [E] to give a treat!"
	_hud.show_toast(action % pname, 5.0, Color(1.0, 0.42, 0.72))


func _on_pet_calmed(pname: String, bonus: int) -> void:
	_hud.show_toast("♥ You calmed %s with a treat! (+%d Sugar Coins!) ♥" % [pname, bonus], 4.0, Color(1.0, 0.55, 0.82))


func _on_pet_left(pname: String) -> void:
	_hud.show_toast("%s trotted happily back out! (Your Candy Jars are safe!)" % pname, 3.0, Color(0.75, 0.95, 1.0))


func _refresh_all_hud() -> void:
	_refresh_progress_hud()
	_hud.set_coins(GameState.sugar_coins)
	_refresh_bucket_ui()


func _refresh_progress_hud() -> void:
	var sealed_cnt := 0
	for j in _jars:
		if j.is_sealed:
			sealed_cnt += 1
	GameState.halloween_sets_completed = sealed_cnt
	_hud.set_progress(GameState.halloween_sorted, _candy_mgr.total_candies, sealed_cnt, GameState.golden_candies_found, GameState.trinkets_collected.size())


func _refresh_bucket_ui() -> void:
	var cap := GameState.get_bucket_capacity()
	var act := _candy_mgr.get_active_bucket_type()
	_hud.update_bucket(_candy_mgr.bucket_by_type, _candy_mgr.bucket_total, cap, act)
	var accent := Color(1.0, 0.55, 0.20)
	if act >= 0:
		accent = CandyCatalog.get_by_index(act).get("color", accent)
	_player.update_bucket_visual(float(_candy_mgr.bucket_total) / maxf(1.0, float(cap)), accent)
