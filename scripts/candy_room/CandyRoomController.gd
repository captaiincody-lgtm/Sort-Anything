class_name CandyRoomController
extends Node3D

## Main Halloween Candy Sorting Parlor Controller!
## Coordinates the warm candy-shop room, 5 giant overflowing bags, 2,500 candies across 18 varieties,
## 18 auto-claiming Sorting Trays, Upgrade Cart, Sorting Combos, Candy Radar, and Chaos Pet Events!

signal exit_to_hallway_requested()

var _player: FirstPersonController
var _candy_mgr: CandyManager
var _pet_event: PetChaosEvent
var _hud: RoomHUD
var _shop_ui: UpgradeShopUI
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect

var _trays: Array[SortingTray] = []
var _bags: Array[CandyBag] = []
var _hovered_tray: SortingTray = null

# Sorting combo & timers
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _scoop_cd: float = 0.0
var _stack_cd: float = 0.0
var _radar_cd: float = 0.0
var _pet_spawn_timer: float = 115.0
var _autosave_timer: float = 30.0
var _pickup_streak: int = 0
var _ui_open: bool = false
var _victory_celebrated: bool = false


func _ready() -> void:
	_setup_environment()
	_build_room_architecture()
	_build_tables_and_trays()
	_build_overflowing_bags()
	_build_shop_cart_and_exit_door()
	_setup_player()

	_candy_mgr = CandyManager.new()
	_candy_mgr.name = "CandyManager"
	add_child(_candy_mgr)
	_candy_mgr.initialize(_player, _trays, _bags)
	_candy_mgr.candy_picked_up.connect(_on_candy_picked_up)
	_candy_mgr.candy_stacked.connect(_on_candy_stacked)
	_candy_mgr.golden_candy_found.connect(_on_golden_found)
	_candy_mgr.bucket_changed.connect(_refresh_bucket_ui)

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
	_sync_pixel_shader()
	_refresh_all_hud()

	_hud.show_toast("Welcome to Halloween Candy Sort! 2,500 pieces across 18 tasty varieties!", 4.5, Color(1.0, 0.62, 0.16))


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.14, 0.07, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.90, 0.84)
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	# Warm candy-shop overhead lighting!
	var main_light := DirectionalLight3D.new()
	main_light.rotation_degrees = Vector3(-62.0, 28.0, 0.0)
	main_light.light_color = Color(1.0, 0.95, 0.88)
	main_light.light_energy = 0.85
	main_light.shadow_enabled = true
	add_child(main_light)

	# Cozy colorful candy-shop warm/magical ceiling pools
	var light_spots := [
		[Vector3(0.0, 3.6, 0.0), Color(1.0, 0.88, 0.72), 2.1, 11.0],
		[Vector3(-4.8, 3.2, -3.5), Color(1.0, 0.72, 0.42), 1.4, 8.5],
		[Vector3(4.8, 3.2, -3.5), Color(0.95, 0.65, 1.0), 1.4, 8.5],
		[Vector3(-4.8, 3.2, 3.2), Color(1.0, 0.78, 0.50), 1.3, 8.0],
		[Vector3(4.8, 3.2, 3.2), Color(1.0, 0.75, 0.45), 1.3, 8.0],
	]
	for ls in light_spots:
		var ol := OmniLight3D.new()
		ol.position = ls[0]
		ol.light_color = ls[1]
		ol.light_energy = ls[2]
		ol.omni_range = ls[3]
		add_child(ol)


func _make_static_box(size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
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


func _build_room_architecture() -> void:
	# Room dimensions: 14.4m wide (X: -7.2..7.2) x 13.4m deep (Z: -6.7..6.7) x 4.4m tall
	var floor_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(7.0, 7.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/candy_wallpaper.png", 0.84, Vector3(6.0, 2.0, 1.0))
	var rug_mat := AssetHelper.make_pixel_material("res://assets/textures/props/halloween_rug.png", 0.92, Vector3(3.0, 3.0, 1.0))
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.20, 0.11, 0.30)

	_make_static_box(Vector3(14.8, 0.2, 13.8), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(14.8, 0.2, 13.8), Vector3(0.0, 4.5, 0.0), ceil_mat)
	_make_static_box(Vector3(0.2, 4.6, 13.8), Vector3(-7.3, 2.2, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 4.6, 13.8), Vector3(7.3, 2.2, 0.0), wall_mat)
	_make_static_box(Vector3(14.8, 4.6, 0.2), Vector3(0.0, 2.2, -6.8), wall_mat)
	_make_static_box(Vector3(14.8, 4.6, 0.2), Vector3(0.0, 2.2, 6.8), wall_mat)

	# Giant central cozy Halloween checkered rug!
	var rug := MeshInstance3D.new()
	var rmesh := PlaneMesh.new()
	rmesh.size = Vector2(7.8, 6.6)
	rmesh.material = rug_mat
	rug.mesh = rmesh
	rug.position = Vector3(0.0, 0.012, -0.2)
	add_child(rug)

	# Festive Jack-o'-Lanterns in room corners!
	for corner in [Vector3(-6.4, 0.0, -5.8), Vector3(6.4, 0.0, -5.8), Vector3(-6.4, 0.0, 5.8), Vector3(6.4, 0.0, 5.8)]:
		var jack := AssetHelper.instantiate_glb("res://assets/models/props/jack_o_lantern.glb", Vector3(1.15, 1.15, 1.15))
		jack.position = corner
		add_child(jack)
		jack.look_at(Vector3(0.0, 0.3, 0.0), Vector3.UP)

	# Playful colorful paper bunting flags strung overhead across the ceiling!
	var flag_colors := [
		Color(1.0, 0.48, 0.12),
		Color(0.72, 0.24, 0.96),
		Color(0.32, 0.95, 0.42),
		Color(1.0, 0.28, 0.62),
		Color(1.0, 0.88, 0.22),
	]
	for row_z in [-3.4, 0.0, 3.4]:
		for i in range(13):
			var u := float(i) / 12.0
			var fx := lerpf(-6.6, 6.6, u)
			var sag := sin(u * PI) * 0.55
			var flag := MeshInstance3D.new()
			var fm := PrismMesh.new()
			fm.size = Vector3(0.34, 0.42, 0.04)
			var fmat := StandardMaterial3D.new()
			fmat.albedo_color = flag_colors[(i + int(absf(row_z))) % flag_colors.size()]
			fmat.emission_enabled = true
			fmat.emission = fmat.albedo_color
			fmat.emission_energy_multiplier = 0.28
			fm.material = fmat
			flag.mesh = fm
			flag.position = Vector3(fx, 3.72 - sag, row_z)
			flag.rotation_degrees.z = 180.0
			add_child(flag)


func _build_tables_and_trays() -> void:
	"""Creates 3 wide perimeter candy-shop sorting counters holding all 18 Sorting Trays!
	6 on Left Wall, 6 on Back (North) Wall, 6 on Right Wall — spacious, clean, and joyful!"""
	var table_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.65, Vector3(3.0, 1.0, 1.0))
	var table_h := 0.78

	# Back (North) long sorting counter (6 trays: X = -3.75 .. +3.75)
	_make_static_box(Vector3(9.4, table_h, 1.25), Vector3(0.0, table_h * 0.5, -5.9), table_mat)
	# Left (West) long sorting counter (6 trays: Z = -4.2 .. +3.3)
	_make_static_box(Vector3(1.25, table_h, 9.4), Vector3(-6.35, table_h * 0.5, -0.45), table_mat)
	# Right (East) long sorting counter (6 trays: Z = -4.2 .. +3.3)
	_make_static_box(Vector3(1.25, table_h, 9.4), Vector3(6.35, table_h * 0.5, -0.45), table_mat)

	var tray_configs: Array[Array] = []
	# 6 Back Wall trays (facing +Z toward player)
	for i in range(6):
		var tx := -3.75 + float(i) * 1.50
		tray_configs.append([Vector3(tx, table_h, -5.85), 0.0])
	# 6 Left Wall trays (facing +X toward room center)
	for i in range(6):
		var tz := -4.2 + float(i) * 1.50
		tray_configs.append([Vector3(-6.30, table_h, tz), PI * 0.5])
	# 6 Right Wall trays (facing -X toward room center)
	for i in range(6):
		var tz := -4.2 + float(i) * 1.50
		tray_configs.append([Vector3(6.30, table_h, tz), -PI * 0.5])

	_trays.clear()
	for idx in range(tray_configs.size()):
		var tray := SortingTray.new()
		tray.name = "SortingTray_%02d" % idx
		tray.position = tray_configs[idx][0]
		tray.rotation.y = tray_configs[idx][1]
		add_child(tray)
		tray.setup(idx)
		tray.set_completed.connect(_on_tray_set_completed)
		_trays.append(tray)


func _build_overflowing_bags() -> void:
	"""5 giant colorful overflowing Halloween trick-or-treat bags on the central checkered rug!"""
	var bag_layout := [
		["bag_pumpkin", Vector3(-1.55, 0.0, -0.85), 0.3],
		["bag_witch", Vector3(1.60, 0.0, -0.95), -0.45],
		["bag_ghost", Vector3(0.0, 0.0, 0.15), 0.12],
		["bag_stripe", Vector3(-1.75, 0.0, 1.25), 0.8],
		["bag_bat", Vector3(1.75, 0.0, 1.15), -0.7],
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
	# Striped Candy Shop Upgrade Kiosk near South-West corner!
	var cart := StaticBody3D.new()
	cart.collision_layer = 1 | 4
	cart.position = Vector3(-3.8, 0.0, 5.75)
	cart.rotation.y = PI
	cart.set_meta("upgrade_cart", true)
	var ccol := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.7, 2.2, 1.0)
	ccol.shape = cbox
	ccol.position = Vector3(0.0, 1.1, 0.0)
	cart.add_child(ccol)
	cart.add_child(AssetHelper.instantiate_glb("res://assets/models/props/candy_cart.glb", Vector3.ONE))
	var clbl := Label3D.new()
	clbl.text = "★ UPGRADE SHOP ★\n[E] or [Tab] to Spend Coins!"
	clbl.font_size = 26
	clbl.outline_size = 8
	clbl.outline_modulate = Color(0.18, 0.05, 0.25)
	clbl.modulate = Color(1.0, 0.90, 0.35)
	clbl.pixel_size = 0.0036
	clbl.position = Vector3(0.0, 2.75, 0.0)
	clbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cart.add_child(clbl)
	add_child(cart)

	# Return-to-Hallway Door on South Wall!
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
	door.add_child(AssetHelper.instantiate_glb("res://assets/models/props/hallway_door.glb", Vector3.ONE))
	var dlbl := Label3D.new()
	dlbl.text = "← BACK TO THE HALLWAY\n[E] Save & Exit Room"
	dlbl.font_size = 24
	dlbl.outline_size = 8
	dlbl.outline_modulate = Color(0.14, 0.05, 0.20)
	dlbl.modulate = Color(1.0, 0.94, 0.78)
	dlbl.pixel_size = 0.0034
	dlbl.position = Vector3(0.0, 2.75, -0.25)
	dlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	door.add_child(dlbl)
	add_child(door)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.position = Vector3(0.0, 0.1, 4.6)
	add_child(_player)
	_player.set_mouse_captured(true)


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
		if _shop_ui.visible or _pause_ui.visible:
			_close_all_modals()
		else:
			_open_pause()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_shop"):
		if _shop_ui.visible:
			_close_all_modals()
		elif not _pause_ui.visible:
			_open_shop()
		get_viewport().set_input_as_handled()
		return

	if _ui_open:
		return

	# Re-capture mouse if user clicked window
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			_player.set_mouse_captured(true)
			return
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
			# Fallback to pinging ANY remaining candy!
			found = _candy_mgr.trigger_radar_ping(-1)
		if found > 0:
			var label := "matching" if filter_t >= 0 else "stray"
			_hud.show_toast("CANDY RADAR! Highlighted %d %s candies!" % [found, label], 2.5, Color(1.0, 0.92, 0.30))
		else:
			_hud.show_toast("CANDY RADAR: All loose candies are in your bucket or sorted!", 2.5)

	if event.is_action_pressed("trigger_pet"):
		_on_summon_pet_now()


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
	_shop_ui.visible = false
	_pause_ui.visible = false
	_ui_open = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _save_room_progress() -> void:
	GameState.saved_room_state = _candy_mgr.export_save_state()
	GameState.save_game()


func _save_and_exit_hallway() -> void:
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
	_stack_cd = maxf(0.0, _stack_cd - delta)
	_radar_cd = maxf(0.0, _radar_cd - delta)

	# Combo decay timer
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0
			_hud.set_combo(0, 1)

	# Autosave every 30s
	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = 30.0
		_save_room_progress()

	# Random Chaos Pet Event timer!
	if not _ui_open and GameState.pet_chaos_enabled and not _pet_event.is_active():
		if GameState.halloween_sorted < _candy_mgr.total_candies - 40:
			_pet_spawn_timer -= delta
			if _pet_spawn_timer <= 0.0:
				_pet_spawn_timer = randf_range(135.0, 210.0)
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

	# Reset previous hovered tray glow
	var current_tray: SortingTray = null
	if collider and collider.has_meta("sorting_tray"):
		current_tray = collider.get_meta("sorting_tray")
	if _hovered_tray and _hovered_tray != current_tray:
		_hovered_tray.set_hovered(false)
	_hovered_tray = current_tray
	if _hovered_tray:
		_hovered_tray.set_hovered(true)

	# 1. Check Chaos Pet petting!
	if collider and collider.has_meta("chaos_pet"):
		var pet: PetChaosEvent = collider.get_meta("chaos_pet")
		_hud.set_prompt(pet.pet_name, "[E] Pet & Give Golden Treat! (+%d Coins)" % GameState.get_pet_treat_bonus(), Color(1.0, 0.72, 0.88))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			pet.pet_and_calm()
		return

	# 2. Check Upgrade Cart!
	if collider and collider.has_meta("upgrade_cart"):
		_hud.set_prompt("Candy Shop Upgrade Cart", "[E] or [Tab] Open Upgrades (★ %d Coins)" % GameState.sugar_coins, Color(1.0, 0.88, 0.35))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_shop()
		return

	# 3. Check Exit Door!
	if collider and collider.has_meta("exit_door"):
		_hud.set_prompt("Hallway Door", "[E] Save Progress & Return to The Hallway", Color(1.0, 0.94, 0.76))
		if Input.is_action_just_pressed("interact"):
			_save_and_exit_hallway()
		return

	# 4. Check Sorting Tray!
	if current_tray != null:
		_handle_tray_interaction(current_tray)
		return

	# 5. Check Aimed Loose Candy (even on top of bags!) & Bags!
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

	# Shake bag with E
	if aimed_bag != null and Input.is_action_just_pressed("interact"):
		aimed_bag.shake_and_pour()

	# Left-Click (Hold) -> Scoop candies under aim!
	if Input.is_action_pressed("primary_action") and _scoop_cd <= 0.0:
		var scoop_center := _candy_mgr.c_pos[aimed_cid] if aimed_cid >= 0 else hit_pos
		if _candy_mgr.try_collect_golden_near(scoop_center, 0.95):
			_scoop_cd = 0.25
			return
		var pick_batch := 1 + int(GameState.upgrades.get("scoop", 0))
		var picked := _candy_mgr.scoop_candies(scoop_center, GameState.get_scoop_radius(), -1, pick_batch)
		if picked > 0:
			_scoop_cd = GameState.get_scoop_interval()
			_pickup_streak += 1
			SoundManager.play_pickup(_pickup_streak)
			_player.pulse_bucket(0.65)
		elif _candy_mgr.bucket_total >= GameState.get_bucket_capacity():
			_scoop_cd = 0.45
			_hud.show_toast("Pumpkin Bucket FULL (%d/%d)! Drop candies onto a Sorting Tray!" % [_candy_mgr.bucket_total, GameState.get_bucket_capacity()], 2.0, Color(1.0, 0.55, 0.20))

	# Right-Click (Hold) -> Smart Same-Type Magnet!
	if Input.is_action_pressed("secondary_action") and _scoop_cd <= 0.0:
		var magnet_type := _candy_mgr.c_type[aimed_cid] if aimed_cid >= 0 else _candy_mgr.get_active_bucket_type()
		if magnet_type >= 0:
			var center := _candy_mgr.c_pos[aimed_cid] if aimed_cid >= 0 else hit_pos
			var batch := 2 + int(GameState.upgrades.get("magnet", 0))
			var picked := _candy_mgr.scoop_candies(center, GameState.get_magnet_radius(), magnet_type, batch)
			if picked > 0:
				_scoop_cd = GameState.get_scoop_interval() * 0.85
				_pickup_streak += 1
				SoundManager.play_pickup(_pickup_streak)
				_player.pulse_bucket(0.8)


func _handle_tray_interaction(tray: SortingTray) -> void:
	if tray.assigned_type < 0:
		var act := _candy_mgr.get_active_bucket_type()
		if act >= 0:
			var info := CandyCatalog.get_by_index(act)
			_hud.set_prompt("Empty Sorting Tray", "[Hold LMB] Start neat %s stack! (Scroll to change active candy)" % info["name"], Color(1.0, 0.92, 0.45))
		else:
			_hud.set_prompt("Empty Sorting Tray", "Scoop candies from the overflowing bags first!", Color(0.92, 0.88, 0.96))
	else:
		var info := CandyCatalog.get_by_index(tray.assigned_type)
		var held_matching: int = (_candy_mgr.bucket_by_type.get(tray.assigned_type, []) as Array).size()
		if tray.is_completed:
			_hud.set_prompt("★ %s — COMPLETE! ★" % info["name"], "Every piece neatly stacked! (%d/%d)" % [tray.stacked_count, int(info["count"])], Color(1.0, 0.90, 0.28))
		elif held_matching > 0:
			_hud.set_prompt("%s Tray (%d / %d)" % [info["name"], tray.stacked_count, int(info["count"])], "[Hold LMB] Stack %d from your bucket!" % held_matching, info["color"].lightened(0.25))
		else:
			_hud.set_prompt("%s Tray (%d / %d)" % [info["name"], tray.stacked_count, int(info["count"])], "No %s in bucket right now — scoop more!" % info["name"], Color(0.90, 0.85, 0.95))

	if Input.is_action_pressed("primary_action") and _stack_cd <= 0.0:
		var batch := 1 + int(GameState.upgrades.get("scoop", 0)) / 2
		var res := _candy_mgr.deposit_onto_tray(tray, batch)
		if res > 0:
			_stack_cd = GameState.get_stack_interval()
			_player.pulse_bucket(0.75)
		elif res == -2:
			_stack_cd = 0.5
			var act := _candy_mgr.get_active_bucket_type()
			var cname: String = CandyCatalog.get_by_index(act).get("name", "This candy")
			_hud.show_toast("%s already has a tray! Scroll to pick another candy or find its pile." % cname, 2.8, Color(1.0, 0.55, 0.25))


func _on_bag_shaken(bag: CandyBag) -> void:
	var poured := _candy_mgr.pour_from_bag(bag)
	if poured > 0:
		_hud.show_toast("WHOOSH! Spilled %d candies out onto the rug!" % poured, 2.2, Color(1.0, 0.65, 0.18))
	else:
		_hud.show_toast("This bag's top mound is already spilled out — check the rug!", 2.2)


func _on_candy_picked_up(_type_idx: int) -> void:
	pass


func _on_candy_stacked(_type_idx: int, _tray: SortingTray) -> void:
	_combo_count += 1
	_combo_timer = 2.6
	if _combo_count > GameState.best_combo:
		GameState.best_combo = _combo_count

	var mult := clampi(1 + (_combo_count / 10), 1, 5)
	GameState.add_coins(1 * mult)
	SoundManager.play_stack_combo(_combo_count - 1)
	_hud.set_combo(_combo_count, mult)
	_refresh_progress_hud()

	if not _victory_celebrated and GameState.halloween_sorted >= _candy_mgr.total_candies:
		_victory_celebrated = true
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		_hud.show_toast("★ INCREDIBLE!! ALL 2,500 HALLOWEEN CANDIES SORTED!! ★", 8.0, Color(1.0, 0.90, 0.22))
		_save_room_progress()


func _on_tray_set_completed(_tray: SortingTray, type_idx: int) -> void:
	var info := CandyCatalog.get_by_index(type_idx)
	GameState.halloween_sets_completed += 1
	GameState.add_coins(120)
	SoundManager.play_sfx("set_complete", 1.0, -1.0)
	_hud.show_toast("★ SET COMPLETE: %s! (+120 Sugar Coins!) ★" % info["name"], 4.2, Color(1.0, 0.90, 0.25))
	_refresh_progress_hud()
	_save_room_progress()


func _on_golden_found(total_found: int) -> void:
	_hud.show_toast("★ GOLDEN KING-SIZE BAR FOUND! (%d/5) +150 Sugar Coins! ★" % total_found, 4.5, Color(1.0, 0.88, 0.20))
	_refresh_progress_hud()
	_save_room_progress()


func _on_pet_arrived(pname: String, is_dog: bool) -> void:
	var action := "WOOF!! %s busted in with the zoomies! Scatter alert — press [E] to pet!" if is_dog else "MEOW!! %s is batting the loose candy everywhere! Press [E] to give a treat!"
	_hud.show_toast(action % pname, 5.0, Color(1.0, 0.42, 0.72))


func _on_pet_calmed(pname: String, bonus: int) -> void:
	_hud.show_toast("♥ You calmed %s with a treat! (+%d Sugar Coins!) ♥" % [pname, bonus], 4.0, Color(1.0, 0.55, 0.82))


func _on_pet_left(pname: String) -> void:
	_hud.show_toast("%s trotted happily back into the hallway! (Your sorted trays are safe!)" % pname, 3.2, Color(0.75, 0.95, 1.0))


func _refresh_all_hud() -> void:
	_refresh_progress_hud()
	_hud.set_coins(GameState.sugar_coins)
	_refresh_bucket_ui()


func _refresh_progress_hud() -> void:
	var sets_done := 0
	for t in _trays:
		if t.is_completed:
			sets_done += 1
	GameState.halloween_sets_completed = sets_done
	_hud.set_progress(GameState.halloween_sorted, _candy_mgr.total_candies, sets_done, GameState.golden_candies_found)


func _refresh_bucket_ui() -> void:
	var cap := GameState.get_bucket_capacity()
	var act := _candy_mgr.get_active_bucket_type()
	_hud.update_bucket(_candy_mgr.bucket_by_type, _candy_mgr.bucket_total, cap, act)
	var accent := Color(1.0, 0.55, 0.20)
	if act >= 0:
		accent = CandyCatalog.get_by_index(act).get("color", accent)
	_player.update_bucket_visual(float(_candy_mgr.bucket_total) / maxf(1.0, float(cap)), accent)
