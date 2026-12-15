class_name AquariumRoomController
extends Node3D

## Room 3: THE SUNLIT AQUARIUM GALLERY!
##  - Giant central open-top Main Aquarium Tank with classic decorations (sunken pirate chest,
##    sunken castle, coral reefs, swaying kelp, diver helmet, driftwood arch & rising bubble streams!)
##  - Jump right in for smooth 3D underwater swimming (WASD + Space up + C dive) with water splash FX!
##  - 10 distinct 3D fish species (50 fish total) -> catch with [LMB] Net & deposit into the 10 wall Exhibit Aquariums!
##    Exhibits start empty: the first fish you deposit claims that tank for its species (just like the Candy Jars!).
##  - Doubloon Bait & Dive Shop ([T] or shop counter [E]): buy Fish Pellets for each of the 10 species,
##    select with [Mouse Wheel], toss into the tank with [RMB] to lure that species right to you!

signal exit_to_hallway_requested()

const TANK_MIN_X := -3.5
const TANK_MAX_X :=  3.5
const TANK_MIN_Z := -4.0
const TANK_MAX_Z :=  3.2
const TANK_FLOOR_Y := 0.18
const TANK_WATER_Y := 2.95

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _binder_ui: TrinketBinderUI
var _phone: CellPhoneHUD
var _shop_ui: AquariumShopUI
var _pixel_overlay: ColorRect
var _underwater_tint: ColorRect
var _hud_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _hud_prompt: Label
var _hud_sub: Label
var _doubloons_lbl: Label
var _progress_lbl: Label
var _basket_lbl: Label
var _pellet_lbl: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _net_vm: Node3D
var _net_swing_t: float = 0.0
var _splash_fx: CPUParticles3D
var _was_in_water: bool = false
var _bubble_sfx_cd: float = 3.0

var _fish_list: Array[Dictionary] = []
var _exhibit_tanks: Array[Dictionary] = []
var _active_pellets: Array[Dictionary] = []
var _caught_fish: Array[int] = [] # species indices currently held in Alice's net basket!
var _selected_pellet_idx: int = 0

var _is_paused: bool = false
var _ui_open: bool = false
var _room_completed_triggered: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20260704
	SoundManager.play_music("hallway")
	_setup_environment()
	_build_aquarium_gallery_architecture()
	_build_giant_central_tank_and_decor()
	_build_ten_exhibit_aquariums()
	_restore_saved_state()
	_spawn_fifty_fish()
	_setup_player()
	_setup_net_viewmodel_and_splash()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.doubloons_changed.connect(func(_d): _update_hud_counters(); _phone.refresh_badge())
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	_sync_pixel_shader()
	_on_upgrades_changed()
	_update_hud_counters()
	_show_toast("Welcome to the Aquarium Gallery! Climb the steps & dive in! [LMB] Catch Fish • [RMB] Toss Pellets • [T] Phone Shop!", 5.5)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.18, 0.28)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.94, 1.0)
	e.ambient_light_energy = 0.78
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)


func _make_static_box(size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0, col_layer: int = 1) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = col_layer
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


func _build_aquarium_gallery_architecture() -> void:
	var tile_mat := StandardMaterial3D.new()
	tile_mat.albedo_color = Color(0.18, 0.28, 0.36)
	tile_mat.roughness = 0.45
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.10, 0.22, 0.32)
	wall_mat.roughness = 0.72
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.08, 0.16, 0.24)
	ceil_mat.roughness = 0.85

	# Gallery Hall: 17.6m x 17.6m x 5.8m tall!
	_make_static_box(Vector3(18.0, 0.2, 18.0), Vector3(0.0, -0.1, 0.0), tile_mat)
	_make_static_box(Vector3(18.0, 0.2, 18.0), Vector3(0.0, 5.9, 0.0), ceil_mat)
	_make_static_box(Vector3(18.0, 6.0, 0.2), Vector3(0.0, 2.9, -8.8), wall_mat)
	_make_static_box(Vector3(18.0, 6.0, 0.2), Vector3(0.0, 2.9,  8.8), wall_mat)
	_make_static_box(Vector3(0.2, 6.0, 18.0), Vector3(-8.8, 2.9, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 6.0, 18.0), Vector3( 8.8, 2.9, 0.0), wall_mat)

	# Overhead sunlit ocean skylights!
	for lx in [-4.5, 0.0, 4.5]:
		for lz in [-4.5, 0.0, 4.5]:
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx, 4.9, lz)
			ol.light_color = Color(0.68, 0.94, 1.0)
			ol.light_energy = 2.0
			ol.omni_range = 12.5
			add_child(ol)

	# Exit Hallway Door on South Wall
	var door := StaticBody3D.new()
	door.collision_layer = 1 | 4
	door.position = Vector3(0.0, 0.0, 8.62)
	door.rotation.y = PI
	door.set_meta("hallway_exit", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.6, 2.6, 0.38)
	dcol.shape = dbox
	dcol.position = Vector3(0.0, 1.3, 0.0)
	door.add_child(dcol)
	door.add_child(AssetHelper.instantiate_glb("res://assets/models/props/aquarium_door.glb", Vector3.ONE))
	var dlbl := Label3D.new()
	dlbl.text = "← BACK TO HALLWAY"
	dlbl.position = Vector3(0.0, 2.84, 0.18)
	dlbl.font_size = 22
	dlbl.pixel_size = 0.0042
	dlbl.modulate = Color(0.75, 0.98, 1.0)
	dlbl.outline_modulate = Color(0.04, 0.12, 0.18)
	dlbl.outline_size = 6
	dlbl.shaded = false
	door.add_child(dlbl)
	add_child(door)

	# Doubloon Bait & Dive Shop Counter near South-East entrance!
	var wood_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.65)
	var shop_c := _make_static_box(Vector3(1.9, 0.96, 0.78), Vector3(3.2, 0.48, 7.6), wood_mat, 0.0, 1 | 4)
	shop_c.set_meta("aquarium_shop", true)
	var slbl := Label3D.new()
	slbl.text = "🪙 DOUBLOON BAIT & DIVE SHOP\n[E / T] Buy Fish Pellets & Gear"
	slbl.position = Vector3(3.2, 1.48, 7.6)
	slbl.rotation_degrees.y = 180.0
	slbl.font_size = 20
	slbl.pixel_size = 0.0038
	slbl.modulate = Color(1.0, 0.90, 0.42)
	slbl.outline_modulate = Color(0.06, 0.14, 0.22)
	slbl.outline_size = 6
	slbl.shaded = false
	add_child(slbl)


func _spawn_bubble_emitter(pos: Vector3, amt: int = 24, radius: float = 0.16) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amt
	p.lifetime = 2.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 14.0
	p.gravity = Vector3(0.0, 0.45, 0.0)
	p.initial_velocity_min = 0.42
	p.initial_velocity_max = 0.95
	var sm := SphereMesh.new()
	sm.radius = 0.032
	sm.radial_segments = 8
	sm.rings = 6
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.84, 0.98, 1.0, 0.55)
	smat.emission_enabled = true
	smat.emission = Color(0.65, 0.96, 1.0)
	smat.emission_energy_multiplier = 0.7
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	p.mesh = sm
	add_child(p)


func _build_giant_central_tank_and_decor() -> void:
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_color = Color(0.86, 0.78, 0.56)
	sand_mat.roughness = 0.92
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.45, 0.88, 0.98, 0.22)
	glass_mat.roughness = 0.06
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.14, 0.34, 0.44)
	frame_mat.roughness = 0.35
	frame_mat.metallic = 0.4

	var cx := (TANK_MIN_X + TANK_MAX_X) * 0.5
	var cz := (TANK_MIN_Z + TANK_MAX_Z) * 0.5
	var tw := TANK_MAX_X - TANK_MIN_X # 7.0
	var td := TANK_MAX_Z - TANK_MIN_Z # 7.2
	var th := 3.15

	# Sandbed floor inside tank
	_make_static_box(Vector3(tw, 0.18, td), Vector3(cx, 0.09, cz), sand_mat)

	# 4 Clear Glass Tank Walls (solid so you walk up the steps to dive in from the top!)
	_make_static_box(Vector3(tw + 0.16, th, 0.14), Vector3(cx, th * 0.5, TANK_MIN_Z), glass_mat)
	_make_static_box(Vector3(tw + 0.16, th, 0.14), Vector3(cx, th * 0.5, TANK_MAX_Z), glass_mat)
	_make_static_box(Vector3(0.14, th, td + 0.16), Vector3(TANK_MIN_X, th * 0.5, cz), glass_mat)
	_make_static_box(Vector3(0.14, th, td + 0.16), Vector3(TANK_MAX_X, th * 0.5, cz), glass_mat)

	# Top rim walkway lip around South side + cozy staircase up to the diving platform!
	_make_static_box(Vector3(tw + 0.32, 0.12, 0.92), Vector3(cx, th + 0.02, TANK_MAX_Z + 0.42), frame_mat)
	for step_i in range(10):
		var sy := 0.16 + float(step_i) * 0.31
		var sz := TANK_MAX_Z + 3.45 - float(step_i) * 0.28
		_make_static_box(Vector3(1.85, 0.30, 0.30), Vector3(cx, sy, sz), frame_mat)

	# Translucent shimmering water surface plane at Y = TANK_WATER_Y
	var wsurf := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(tw - 0.12, td - 0.12)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.18, 0.78, 0.94, 0.36)
	wmat.roughness = 0.08
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wpm.material = wmat
	wsurf.mesh = wpm
	wsurf.position = Vector3(cx, TANK_WATER_Y, cz)
	add_child(wsurf)

	# Classic Aquarium Decorations inside the giant tank!
	var chest := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_treasure_chest.glb", Vector3(1.35, 1.35, 1.35))
	chest.position = Vector3(-1.85, 0.18, -1.65)
	chest.rotation_degrees.y = 38.0
	add_child(chest)
	_spawn_bubble_emitter(Vector3(-1.85, 0.58, -1.65), 32, 0.18)

	var castle := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_sunken_castle.glb", Vector3(1.45, 1.45, 1.45))
	castle.position = Vector3(1.75, 0.18, -2.05)
	castle.rotation_degrees.y = -28.0
	add_child(castle)
	_spawn_bubble_emitter(Vector3(1.75, 0.65, -2.05), 22, 0.22)

	var arch := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_driftwood_arch.glb", Vector3(1.65, 1.65, 1.65))
	arch.position = Vector3(0.0, 0.18, -0.35)
	arch.rotation_degrees.y = 14.0
	add_child(arch)

	var helmet := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_diver_helmet.glb", Vector3(1.5, 1.5, 1.5))
	helmet.position = Vector3(1.95, 0.18, 1.55)
	helmet.rotation_degrees.y = -135.0
	add_child(helmet)
	_spawn_bubble_emitter(Vector3(1.95, 0.45, 1.55), 20, 0.14)

	for cpos in [Vector3(-2.35, 0.18, 1.45), Vector3(2.45, 0.18, -0.15), Vector3(-0.35, 0.18, -2.75), Vector3(-1.10, 0.18, 2.05)]:
		var coral := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_coral_reef.glb", Vector3(1.35, 1.35, 1.35))
		coral.position = cpos
		coral.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		add_child(coral)

	for kpos in [Vector3(-2.75, 0.18, -2.85), Vector3(2.75, 0.18, -2.95), Vector3(-2.85, 0.18, 2.25), Vector3(2.80, 0.18, 2.15), Vector3(0.85, 0.18, -2.90)]:
		var kelp := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_kelp_cluster.glb", Vector3(1.3, 1.5, 1.3))
		kelp.position = kpos
		kelp.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		add_child(kelp)
		_spawn_bubble_emitter(kpos + Vector3(0.0, 0.25, 0.0), 14, 0.18)


func _build_ten_exhibit_aquariums() -> void:
	"""10 smaller illuminated Exhibit Aquariums (5 West wall, 5 East wall). Each starts unclaimed and
	becomes the home of whichever species is deposited into it first!"""
	_exhibit_tanks.clear()
	var cab_mat := StandardMaterial3D.new()
	cab_mat.albedo_color = Color(0.12, 0.20, 0.28)
	cab_mat.roughness = 0.55
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.32, 0.86, 0.98, 0.30)
	glass_mat.roughness = 0.08
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in range(AquariumCatalog.FISH_SPECIES.size()):
		var is_west := (i < 5)
		var slot_i := i if is_west else (i - 5)
		var x_pos := -7.85 if is_west else 7.85
		var z_pos := -5.4 + float(slot_i) * 2.55
		var rot_y := 90.0 if is_west else -90.0

		var tank_root := StaticBody3D.new()
		tank_root.name = "ExhibitTank_%d" % i
		tank_root.collision_layer = 1 | 4
		tank_root.position = Vector3(x_pos, 0.0, z_pos)
		tank_root.rotation_degrees.y = rot_y
		tank_root.set_meta("exhibit_tank", i)

		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.85, 2.05, 0.92)
		col.shape = bs
		col.position = Vector3(0.0, 1.025, 0.0)
		tank_root.add_child(col)

		# Stand cabinet
		var stand := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.85, 0.88, 0.86)
		sm.material = cab_mat
		stand.mesh = sm
		stand.position = Vector3(0.0, 0.44, 0.0)
		tank_root.add_child(stand)

		# Glowing exhibit glass box
		var gbox := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(1.78, 1.10, 0.80)
		gm.material = glass_mat
		gbox.mesh = gm
		gbox.position = Vector3(0.0, 1.43, 0.0)
		tank_root.add_child(gbox)

		# Species nameplate above tank
		var lbl := Label3D.new()
		lbl.text = "Empty Exhibit\nDeposit any fish!"
		lbl.position = Vector3(0.0, 2.24, 0.36)
		lbl.font_size = 20
		lbl.pixel_size = 0.0036
		lbl.modulate = Color(0.82, 0.94, 1.0)
		lbl.outline_modulate = Color(0.04, 0.10, 0.16)
		lbl.outline_size = 6
		lbl.shaded = false
		tank_root.add_child(lbl)

		var fish_holder := Node3D.new()
		fish_holder.position = Vector3(0.0, 1.38, 0.0)
		tank_root.add_child(fish_holder)
		add_child(tank_root)

		_exhibit_tanks.append({
			"species_idx": -1, # unclaimed until the first fish is deposited
			"node": tank_root,
			"label": lbl,
			"fish_holder": fish_holder,
			"count": 0,
			"swimmers": [],
		})


func _restore_saved_state() -> void:
	"""Re-applies saved exhibit claims, exhibit fish & the net basket from GameState."""
	var st: Dictionary = GameState.aquarium_room_state
	var n_species := AquariumCatalog.FISH_SPECIES.size()
	var tanks = st.get("tanks", [])
	if typeof(tanks) == TYPE_ARRAY:
		for ti in range(mini((tanks as Array).size(), _exhibit_tanks.size())):
			var entry = tanks[ti]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var s_idx := int(entry.get("species", -1))
			if s_idx < 0 or s_idx >= n_species or _is_species_claimed_by_other_tank(s_idx, ti):
				continue
			var et: Dictionary = _exhibit_tanks[ti]
			et["count"] = clampi(int(entry.get("count", 0)), 0, AquariumCatalog.FISH_PER_SPECIES)
			_assign_exhibit_species(ti, s_idx)
			for k in range(int(et["count"])):
				_spawn_exhibit_swimmer(et, k)
	_caught_fish.clear()
	var basket = st.get("basket", [])
	if typeof(basket) == TYPE_ARRAY:
		for b in basket:
			var bi := int(b)
			if bi >= 0 and bi < n_species and _fish_remaining_for(bi) > 0:
				_caught_fish.append(bi)
	_room_completed_triggered = GameState.completed_rooms.has("aquarium_gallery")


func _fish_remaining_for(s_idx: int) -> int:
	"""How many of this species are still swimming loose (not in an exhibit or the basket)."""
	var used := _count_caught(s_idx)
	for et in _exhibit_tanks:
		if int(et["species_idx"]) == s_idx:
			used += int(et["count"])
	return maxi(0, AquariumCatalog.FISH_PER_SPECIES - used)


func _save_room_state(write_to_disk: bool = true) -> void:
	var tanks: Array = []
	for et in _exhibit_tanks:
		tanks.append({"species": int(et["species_idx"]), "count": int(et["count"])})
	GameState.aquarium_room_state = {"tanks": tanks, "basket": Array(_caught_fish)}
	if write_to_disk:
		GameState.save_game()


func _spawn_exhibit_swimmer(et: Dictionary, n: int) -> void:
	var sp := AquariumCatalog.get_species(int(et["species_idx"]))
	var fn := AssetHelper.instantiate_glb(str(sp["glb"]), Vector3(0.85, 0.85, 0.85))
	fn.position = Vector3(_rng.randf_range(-0.55, 0.55), _rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.18, 0.18))
	(et["fish_holder"] as Node3D).add_child(fn)
	(et["swimmers"] as Array).append({"node": fn, "phase": _rng.randf() * TAU, "dir": 1.0 if (n % 2 == 0) else -1.0})


func _spawn_fifty_fish() -> void:
	_fish_list.clear()
	for s_idx in range(AquariumCatalog.FISH_SPECIES.size()):
		var sp := AquariumCatalog.get_species(s_idx)
		for _k in range(_fish_remaining_for(s_idx)):
			var fn := AssetHelper.instantiate_glb(str(sp["glb"]), Vector3(1.25, 1.25, 1.25))
			var pos := Vector3(
				_rng.randf_range(TANK_MIN_X + 0.65, TANK_MAX_X - 0.65),
				_rng.randf_range(TANK_FLOOR_Y + 0.45, TANK_WATER_Y - 0.35),
				_rng.randf_range(TANK_MIN_Z + 0.65, TANK_MAX_Z - 0.65)
			)
			fn.position = pos
			add_child(fn)
			_fish_list.append({
				"species_idx": s_idx,
				"node": fn,
				"caught": false,
				"speed": float(sp["speed"]) * _rng.randf_range(0.88, 1.15),
				"target": pos,
				"phase": _rng.randf() * TAU,
				"retarget_t": _rng.randf_range(0.5, 3.0),
			})


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.initial_outfit = "mermaid_diver"
	_player.default_floor_surface = "stone"
	_player.position = Vector3(0.0, 0.1, 7.2)
	add_child(_player)


func _setup_net_viewmodel_and_splash() -> void:
	_net_vm = AssetHelper.instantiate_glb("res://assets/models/aquarium/aquarium_net.glb", Vector3(0.92, 0.92, 0.92))
	_net_vm.position = Vector3(0.30, -0.26, -0.52)
	_net_vm.rotation_degrees = Vector3(12.0, -14.0, 0.0)
	_player.camera.add_child(_net_vm)

	_splash_fx = CPUParticles3D.new()
	_splash_fx.emitting = false
	_splash_fx.one_shot = true
	_splash_fx.amount = 34
	_splash_fx.lifetime = 0.75
	_splash_fx.explosiveness = 0.90
	_splash_fx.direction = Vector3(0.0, 1.0, 0.0)
	_splash_fx.spread = 65.0
	_splash_fx.initial_velocity_min = 1.6
	_splash_fx.initial_velocity_max = 3.8
	_splash_fx.gravity = Vector3(0.0, -8.5, 0.0)
	var sm := SphereMesh.new()
	sm.radius = 0.045
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.84, 0.98, 1.0, 0.80)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_splash_fx.mesh = sm
	add_child(_splash_fx)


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

	var uw_layer := CanvasLayer.new()
	uw_layer.layer = 6
	add_child(uw_layer)
	_underwater_tint = ColorRect.new()
	_underwater_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_underwater_tint.color = Color(0.05, 0.42, 0.58, 0.30)
	_underwater_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_underwater_tint.visible = false
	uw_layer.add_child(_underwater_tint)

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)
	root.add_child(CuteUI.make_cute_crosshair())

	var tl := PanelContainer.new()
	tl.position = Vector2(14, 14)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.06, 0.18, 0.26, 0.86)
	tsb.border_color = Color(0.24, 0.86, 0.94)
	tsb.set_border_width_all(2); tsb.set_corner_radius_all(12)
	tsb.content_margin_left = 10; tsb.content_margin_right = 12
	tsb.content_margin_top = 5; tsb.content_margin_bottom = 5
	tl.add_theme_stylebox_override("panel", tsb)
	root.add_child(tl)

	var tlh := HBoxContainer.new()
	tlh.add_theme_constant_override("separation", 10)
	tlh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(tlh)

	if ResourceLoader.exists("res://assets/textures/ui/icon_doubloon.png"):
		var ico := TextureRect.new()
		ico.texture = load("res://assets/textures/ui/icon_doubloon.png")
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlh.add_child(ico)

	_doubloons_lbl = Label.new()
	CuteUI.apply_display_font(_doubloons_lbl, 14, Color(1.0, 0.90, 0.44))
	tlh.add_child(_doubloons_lbl)

	_progress_lbl = Label.new()
	CuteUI.apply_body_font(_progress_lbl, 13, Color(0.76, 0.98, 1.0))
	tlh.add_child(_progress_lbl)

	# Bottom status bar for Net Basket & Active Fish Pellet
	var bot := CenterContainer.new()
	bot.anchor_left = 0.0; bot.anchor_right = 1.0
	bot.anchor_top = 1.0; bot.anchor_bottom = 1.0
	bot.offset_top = -54; bot.offset_bottom = -12
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot)

	var bp := PanelContainer.new()
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bp.add_theme_stylebox_override("panel", tsb.duplicate())
	bot.add_child(bp)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 16)
	bp.add_child(bh)
	_basket_lbl = Label.new()
	CuteUI.apply_display_font(_basket_lbl, 13, Color(0.75, 1.0, 0.88))
	bh.add_child(_basket_lbl)
	_pellet_lbl = Label.new()
	CuteUI.apply_body_font(_pellet_lbl, 12, Color(1.0, 0.92, 0.62))
	bh.add_child(_pellet_lbl)

	# Crosshair prompt
	var pc := CenterContainer.new()
	pc.anchor_left = 0.0; pc.anchor_right = 1.0
	pc.anchor_top = 0.5; pc.anchor_bottom = 0.5
	pc.offset_top = 24; pc.offset_bottom = 84
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pc)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", tsb.duplicate())
	_prompt_panel.visible = false
	pc.add_child(_prompt_panel)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_panel.add_child(pv)
	_hud_prompt = Label.new()
	_hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_hud_prompt, 13, Color(0.95, 1.0, 1.0))
	pv.add_child(_hud_prompt)
	_hud_sub = Label.new()
	_hud_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_hud_sub, 11, Color(0.75, 0.96, 1.0))
	pv.add_child(_hud_sub)

	# Toast
	var tc := CenterContainer.new()
	tc.anchor_left = 0.0; tc.anchor_right = 1.0
	tc.offset_top = 12; tc.offset_bottom = 48
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tc)
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", tsb.duplicate())
	_toast_panel.visible = false
	tc.add_child(_toast_panel)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_toast_label, 12, Color(1.0, 0.98, 0.88))
	_toast_panel.add_child(_toast_label)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_modals)
	add_child(_binder_ui)

	# Alice's cell phone: [T] pulls it out to order from this room's shop anywhere!
	_phone = CellPhoneHUD.new()
	_phone.accent = Color(0.14, 0.86, 0.92)
	_phone.can_afford_fn = func() -> bool:
		for k in GameState.AQUARIUM_UPGRADE_DEFS.keys():
			var cost := GameState.get_aquarium_upgrade_cost(k)
			if cost >= 0 and GameState.aquarium_doubloons >= cost:
				return true
		return false
	add_child(_phone)

	_shop_ui = AquariumShopUI.new()
	_shop_ui.shop_closed.connect(_close_modals)
	add_child(_shop_ui)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_close_pause)
	_pause_ui.return_hallway_requested.connect(func():
		_close_pause()
		_save_room_state()
		SoundManager.play_sfx("door_open", 0.92, -2.0)
		exit_to_hallway_requested.emit()
	)
	add_child(_pause_ui)


func _show_toast(msg: String, dur: float = 2.8) -> void:
	_toast_label.text = "✦ %s ✦" % msg
	_toast_panel.visible = true
	_toast_timer = dur


func _sync_pixel_shader() -> void:
	if _pixel_overlay == null:
		return
	_pixel_overlay.visible = GameState.pixel_camera_enabled
	if _pixel_overlay.material is ShaderMaterial:
		(_pixel_overlay.material as ShaderMaterial).set_shader_parameter("pixel_size", GameState.pixel_size)


func _on_upgrades_changed() -> void:
	if _phone != null:
		_phone.refresh_badge()
	if _player:
		_player.swim_speed_mult = GameState.get_aquarium_swim_mult()
	_update_hud_counters()


func _update_hud_counters() -> void:
	var sorted := 0
	for et in _exhibit_tanks:
		sorted += int(et["count"])
	var total := AquariumCatalog.FISH_SPECIES.size() * AquariumCatalog.FISH_PER_SPECIES
	GameState.aquarium_sorted = sorted
	GameState.aquarium_total = total
	GameState.aquarium_progress_updated.emit(sorted, total)

	if _doubloons_lbl:
		_doubloons_lbl.text = "%d Doubloons" % GameState.aquarium_doubloons
	if _progress_lbl:
		_progress_lbl.text = "•  Fish Sorted: %d / %d  •  [T] Shop  •  [Tab] Binder" % [sorted, total]
	if _basket_lbl:
		_basket_lbl.text = "Net Basket: %d/%d" % [_caught_fish.size(), GameState.get_aquarium_basket_cap()]
	if _pellet_lbl:
		var sp := AquariumCatalog.get_species(_selected_pellet_idx)
		var cnt := GameState.get_pellet_count(str(sp["id"]))
		_pellet_lbl.text = "Pellet [Scroll / RMB]: %s (%d)" % [str(sp["name"]), cnt]

	if sorted >= total and total > 0 and not _room_completed_triggered:
		_room_completed_triggered = true
		var unlocked := GameState.complete_room("aquarium_gallery")
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		_show_toast("★ AQUARIUM GALLERY COMPLETE! Permanently unlocked '%s' in Alice's Bedroom Closet! ★" % (unlocked if unlocked != "" else "Mermaid Diving Suit"), 6.2)


func _close_modals() -> void:
	if _phone != null:
		_phone.put_away()
	_ui_open = false
	_binder_ui.visible = false
	_shop_ui.visible = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _open_shop(via_phone: bool = false) -> void:
	if via_phone and _phone != null:
		_phone.pull_out()
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_shop_ui.open_shop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		_save_room_state()


func _open_pause() -> void:
	_save_room_state(false) # fresh snapshot so "Save & Quit Desktop" keeps this room's progress
	_is_paused = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_pause_ui.open_menu(true, false)


func _close_pause() -> void:
	_is_paused = false
	get_tree().paused = false
	_pause_ui.visible = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not _is_paused and not _ui_open:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_selected_pellet_idx = (_selected_pellet_idx - 1 + AquariumCatalog.FISH_SPECIES.size()) % AquariumCatalog.FISH_SPECIES.size()
				_update_hud_counters()
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_selected_pellet_idx = (_selected_pellet_idx + 1) % AquariumCatalog.FISH_SPECIES.size()
				_update_hud_counters()
				get_viewport().set_input_as_handled()
				return

	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_ESCAPE:
			if _ui_open:
				_close_modals()
			elif not _is_paused:
				_open_pause()
			get_viewport().set_input_as_handled()
		elif kc == KEY_T and not _is_paused:
			if _shop_ui.visible:
				_close_modals()
			elif not _ui_open:
				_open_shop(true)
			get_viewport().set_input_as_handled()
		elif kc == KEY_TAB and not _is_paused:
			if _binder_ui.visible:
				_close_modals()
			elif not _ui_open:
				_ui_open = true
				_player.input_locked = true
				_player.set_mouse_captured(false)
				_binder_ui.open_binder()
			get_viewport().set_input_as_handled()


func _toss_fish_pellet() -> void:
	var sp := AquariumCatalog.get_species(_selected_pellet_idx)
	var fid := str(sp["id"])
	if not GameState.consume_fish_pellet(fid):
		_show_toast("No %s Pellets left! Press [T] to buy some with Doubloons!" % str(sp["name"]), 2.2)
		SoundManager.play_sfx("door_knock", 0.9, -8.0)
		return
	var cam := _player.camera
	var drop_pos := cam.global_position + (-cam.global_transform.basis.z) * 1.6
	drop_pos.x = clampf(drop_pos.x, TANK_MIN_X + 0.5, TANK_MAX_X - 0.5)
	drop_pos.z = clampf(drop_pos.z, TANK_MIN_Z + 0.5, TANK_MAX_Z - 0.5)
	drop_pos.y = clampf(drop_pos.y, TANK_FLOOR_Y + 0.35, TANK_WATER_Y - 0.15)

	var pmesh := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.055
	var pmat := StandardMaterial3D.new()
	var fcol: Color = sp["color"]
	pmat.albedo_color = fcol
	pmat.emission_enabled = true
	pmat.emission = fcol
	pmat.emission_energy_multiplier = 1.6
	sph.material = pmat
	pmesh.mesh = sph
	pmesh.position = drop_pos
	add_child(pmesh)

	SoundManager.play_sfx("pellet_plop", randf_range(0.92, 1.12), -3.0)
	_active_pellets.append({
		"species_idx": _selected_pellet_idx,
		"node": pmesh,
		"life": 12.0,
	})
	_show_toast("Tossed %s Pellet! Watch them swim right toward it!" % str(sp["name"]), 2.2)
	_update_hud_counters()


func _swing_net() -> void:
	_net_swing_t = 1.0
	SoundManager.play_sfx("net_swoosh", randf_range(0.95, 1.12), -4.0)
	var cap := GameState.get_aquarium_basket_cap()
	if _caught_fish.size() >= cap:
		_show_toast("Net basket full (%d/%d)! Deposit fish into their wall Exhibit Tanks!" % [_caught_fish.size(), cap], 2.2)
		return

	var cam := _player.camera
	var reach_center := cam.global_position + (-cam.global_transform.basis.z) * 1.45
	var rad := GameState.get_aquarium_net_radius()
	var best_f: Dictionary = {}
	var best_d := rad
	for f in _fish_list:
		if bool(f["caught"]):
			continue
		var fn: Node3D = f["node"]
		var d := fn.global_position.distance_to(reach_center)
		if d < best_d:
			best_d = d
			best_f = f
	if not best_f.is_empty():
		best_f["caught"] = true
		(best_f["node"] as Node3D).visible = false
		var s_idx: int = int(best_f["species_idx"])
		_caught_fish.append(s_idx)
		SoundManager.play_sfx("fish_catch", randf_range(0.96, 1.14), -2.5)
		_show_toast("Caught a %s! (%d/%d in basket)" % [str(AquariumCatalog.get_species(s_idx)["name"]), _caught_fish.size(), cap], 2.0)
		_update_hud_counters()
		_save_room_state(false)


func _is_species_claimed_by_other_tank(s_idx: int, exclude_idx: int) -> bool:
	for ti in range(_exhibit_tanks.size()):
		if ti != exclude_idx and int(_exhibit_tanks[ti]["species_idx"]) == s_idx:
			return true
	return false


func _count_caught(s_idx: int) -> int:
	var n := 0
	for c in _caught_fish:
		if c == s_idx:
			n += 1
	return n


func _assign_exhibit_species(tank_idx: int, s_idx: int) -> void:
	var et: Dictionary = _exhibit_tanks[tank_idx]
	et["species_idx"] = s_idx
	var sp := AquariumCatalog.get_species(s_idx)
	var lbl := et["label"] as Label3D
	lbl.modulate = (sp["color"] as Color).lightened(0.28)
	lbl.text = "%s\n%d / %d" % [str(sp["name"]), int(et["count"]), AquariumCatalog.FISH_PER_SPECIES]


func _deposit_into_exhibit(tank_idx: int) -> void:
	var et: Dictionary = _exhibit_tanks[tank_idx]
	if _caught_fish.is_empty():
		SoundManager.play_sfx("door_knock", 0.9, -8.0)
		_show_toast("Your net basket is empty! Catch some fish from the main tank first!", 2.0)
		return

	var s_idx: int = int(et["species_idx"])
	if s_idx < 0:
		# Unclaimed exhibit: claim it for the most recently caught species that doesn't have a tank yet.
		var bi := _caught_fish.size() - 1
		while bi >= 0:
			if not _is_species_claimed_by_other_tank(_caught_fish[bi], tank_idx):
				s_idx = _caught_fish[bi]
				break
			bi -= 1
		if s_idx < 0:
			SoundManager.play_sfx("door_knock", 0.9, -8.0)
			_show_toast("Every fish in your basket already has its own exhibit!", 2.2)
			return
		_assign_exhibit_species(tank_idx, s_idx)

	var sp := AquariumCatalog.get_species(s_idx)
	var deposited := 0
	var i := _caught_fish.size() - 1
	while i >= 0:
		if _caught_fish[i] == s_idx and int(et["count"]) < AquariumCatalog.FISH_PER_SPECIES:
			_caught_fish.remove_at(i)
			et["count"] = int(et["count"]) + 1
			deposited += 1
			# Spawn live fish swimming inside the exhibit tank!
			_spawn_exhibit_swimmer(et, deposited)
		i -= 1

	if deposited > 0:
		var earn := deposited * int(sp["reward"])
		GameState.add_doubloons(earn)
		SoundManager.play_sfx("water_splash_out", 1.15, -5.0)
		SoundManager.play_sfx("fish_catch", 1.25, -4.0)
		(et["label"] as Label3D).text = "%s\n%d / %d" % [str(sp["name"]), int(et["count"]), AquariumCatalog.FISH_PER_SPECIES]
		_show_toast("★ Placed %d× %s into Exhibit! (+%d Doubloons) ★" % [deposited, str(sp["name"]), earn], 2.6)
		_update_hud_counters()
		_save_room_state()
	else:
		SoundManager.play_sfx("door_knock", 0.9, -8.0)
		if int(et["count"]) >= AquariumCatalog.FISH_PER_SPECIES:
			_show_toast("The %s Exhibit is already full!" % str(sp["name"]), 2.0)
		else:
			_show_toast("No %s in your basket! Catch some from the main tank first!" % str(sp["name"]), 2.0)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	# Check if Alice is inside the giant central tank water!
	var p := _player.global_position
	var in_tank_xz := (p.x > TANK_MIN_X + 0.08 and p.x < TANK_MAX_X - 0.08 and p.z > TANK_MIN_Z + 0.08 and p.z < TANK_MAX_Z - 0.08)
	var in_water := in_tank_xz and (p.y < TANK_WATER_Y - 0.18)
	if in_water != _was_in_water:
		_was_in_water = in_water
		_player.is_underwater = in_water
		_underwater_tint.visible = in_water
		_splash_fx.position = Vector3(p.x, TANK_WATER_Y, p.z)
		_splash_fx.restart()
		_splash_fx.emitting = true
		SoundManager.play_sfx("water_splash_in" if in_water else "water_splash_out", randf_range(0.94, 1.08), -2.5)
	elif in_water:
		_bubble_sfx_cd -= delta
		if _bubble_sfx_cd <= 0.0:
			_bubble_sfx_cd = randf_range(2.2, 4.5)
			SoundManager.play_sfx("bubble_pop_%d" % (randi() % 2), randf_range(0.88, 1.15), -10.0)

	# Update sinking fish pellets
	var pi := _active_pellets.size() - 1
	while pi >= 0:
		var pel: Dictionary = _active_pellets[pi]
		pel["life"] = float(pel["life"]) - delta
		var pn: Node3D = pel["node"]
		pn.position.y = maxf(TANK_FLOOR_Y + 0.12, pn.position.y - delta * 0.22)
		if float(pel["life"]) <= 0.0:
			pn.queue_free()
			_active_pellets.remove_at(pi)
		pi -= 1

	# Update all 50 swimming fish in the giant central tank!
	for f in _fish_list:
		if bool(f["caught"]):
			continue
		var fn: Node3D = f["node"]
		f["phase"] = float(f["phase"]) + delta * 6.5
		var s_idx: int = int(f["species_idx"])

		# Check if there is an active pellet for THIS species -> swim right to it!
		var lured_pos := Vector3.INF
		for pel in _active_pellets:
			if int(pel["species_idx"]) == s_idx:
				lured_pos = (pel["node"] as Node3D).position
				break

		if lured_pos != Vector3.INF:
			f["target"] = lured_pos + Vector3(cos(float(f["phase"]) * 0.4) * 0.28, sin(float(f["phase"]) * 0.5) * 0.14, sin(float(f["phase"]) * 0.4) * 0.28)
		else:
			f["retarget_t"] = float(f["retarget_t"]) - delta
			if float(f["retarget_t"]) <= 0.0 or fn.position.distance_to(f["target"]) < 0.35:
				f["retarget_t"] = _rng.randf_range(2.0, 4.8)
				f["target"] = Vector3(
					_rng.randf_range(TANK_MIN_X + 0.55, TANK_MAX_X - 0.55),
					_rng.randf_range(TANK_FLOOR_Y + 0.35, TANK_WATER_Y - 0.28),
					_rng.randf_range(TANK_MIN_Z + 0.55, TANK_MAX_Z - 0.55)
				)

		var to_t: Vector3 = (f["target"] as Vector3) - fn.position
		if to_t.length_squared() > 0.002:
			var dir := to_t.normalized()
			var spd := float(f["speed"]) * (1.35 if lured_pos != Vector3.INF else 1.0)
			fn.position += dir * spd * delta
			var tyaw := atan2(-dir.x, -dir.z)
			fn.rotation.y = lerp_angle(fn.rotation.y, tyaw, clampf(delta * 5.0, 0.0, 1.0))
			fn.rotation.z = sin(float(f["phase"])) * 0.14

	# Animate fish already deposited inside the 10 wall Exhibit Tanks!
	for et in _exhibit_tanks:
		for sw in et["swimmers"]:
			sw["phase"] = float(sw["phase"]) + delta * 3.8
			var sn: Node3D = sw["node"]
			var d: float = float(sw["dir"])
			sn.position.x += d * 0.32 * delta
			if sn.position.x > 0.62:
				sw["dir"] = -1.0
			elif sn.position.x < -0.62:
				sw["dir"] = 1.0
			sn.rotation.y = -PI * 0.5 if float(sw["dir"]) > 0.0 else PI * 0.5
			sn.position.y += sin(float(sw["phase"])) * 0.06 * delta

	# Animate Net viewmodel swing
	if _net_vm:
		if _net_swing_t > 0.0:
			_net_swing_t = maxf(0.0, _net_swing_t - delta * 4.5)
			var s := sin(_net_swing_t * PI)
			_net_vm.position = Vector3(0.30 - s * 0.22, -0.26 + s * 0.06, -0.52 - s * 0.14)
			_net_vm.rotation_degrees = Vector3(12.0 - s * 28.0, -14.0 + s * 52.0, s * 22.0)
		else:
			_net_vm.position = Vector3(0.30, -0.26 + sin(Time.get_ticks_msec() * 0.003) * 0.008, -0.52)
			_net_vm.rotation_degrees = Vector3(12.0, -14.0, 0.0)

	if _is_paused or _ui_open:
		return

	var hit := _player.get_aim_ray(4.2, 1 | 4)
	var col = hit.get("collider", null) if not hit.is_empty() else null

	if col and col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Return to Hallway"
		_hud_sub.text = "[E / LMB] Exit Aquarium Gallery"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_save_room_state()
			SoundManager.play_sfx("door_open", 1.0, -2.0)
			exit_to_hallway_requested.emit()
		return

	if col and col.has_meta("aquarium_shop"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Doubloon Bait & Dive Shop"
		_hud_sub.text = "[E / T] Buy Fish Pellets & Gear"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_shop()
		return

	if col and col.has_meta("exhibit_tank"):
		var tidx: int = int(col.get_meta("exhibit_tank"))
		var et: Dictionary = _exhibit_tanks[tidx]
		var t_sp_idx: int = int(et["species_idx"])
		_prompt_panel.visible = true
		if t_sp_idx < 0:
			_hud_prompt.text = "Empty Exhibit"
			_hud_sub.text = "[LMB / E] Deposit Any Fish to Claim This Tank"
		else:
			var sp := AquariumCatalog.get_species(t_sp_idx)
			_hud_prompt.text = "%s Exhibit (%d/%d)" % [str(sp["name"]), int(et["count"]), AquariumCatalog.FISH_PER_SPECIES]
			var held := _count_caught(t_sp_idx)
			_hud_sub.text = ("[LMB / E] Deposit %d× %s" % [held, str(sp["name"])]) if held > 0 else "No matching fish in your basket"
		if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
			_deposit_into_exhibit(tidx)
		return

	_prompt_panel.visible = false
	if Input.is_action_just_pressed("primary_action"):
		_swing_net()
	elif Input.is_action_just_pressed("secondary_action"):
		_toss_fish_pellet()
