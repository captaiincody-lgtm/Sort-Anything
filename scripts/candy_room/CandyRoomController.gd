class_name CandyRoomController
extends Node3D

## Lived-In Gothic Teenager's Halloween Bedroom Candy Sorting Room!
##  - Cozy teen bedroom: bed with quilt & plushies, nightstand lamp, skateboard, toys, vinyls,
##    6 edgy teen band/horror wall posters, fairy string lights, detailed coffered plank ceiling!
##  - 18 Glass Candy Jars arranged cleanly on a 3-level vertical gothic bookcase shelf (zero overlap!)
##  - 7 bags stuffed solidly from base to overflowing brim + 14 messy floor candy piles (10,000 pcs!)
##  - Tactile finger-pickup, physics drop into pure same-type floor piles (12->24 scoop),
##    hold-to-pull upgrade (2->5 matching pcs), hireable Helper Rats ([E] pay & pat head!),
##    3D rainy moonlit Delivery Window with porch, lightning & peeking kid, and edible Golden Bars!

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
var _carried_jar_prev_pos: Vector3 = Vector3.ZERO
var _carried_jar_prev_rot_y: float = 0.0
var _jar_place_ring: MeshInstance3D = null
var _moving_rat_drop_idx: int = -1
var _phone_handset: Node3D = null
var _on_phone: bool = false # on the wall landline (555-SORT)
var _on_cell_phone: bool = false # ordering from Alice's cell phone via [T]

var _finger_pull_cd: float = 0.0
var _deposit_cd: float = 0.0
var _jar_sfx_cd: float = 0.0
var _radar_cd: float = 0.0
var _pet_spawn_timer: float = 135.0
var _autosave_timer: float = 30.0
var _pickup_streak: int = 0
var _ui_open: bool = false
var _victory_celebrated: bool = false
var _shadow_haunt: ShadowHauntingController = null
var _cat_tree_node: Node3D = null
var _stuffed_goose_node: Node3D = null
var _on_porch: bool = false
var _porch_photo_overlay: CanvasLayer = null

const CAT_TREE_POS := Vector3(4.15, 0.0, 5.25)
const STUFFED_GOOSE_POS := Vector3(-4.65, 0.0, 5.25)


func _ready() -> void:
	SoundManager.play_music("halloween")
	_world_labels = WorldLabelOverlay.new()
	_world_labels.name = "WorldLabelOverlay"
	add_child(_world_labels)

	_setup_environment()
	_build_gothic_bedroom_architecture()
	_build_detailed_coffered_ceiling()
	_build_teen_bedroom_furniture_and_posters()
	_build_pet_distraction_corner()
	_build_vertical_jar_shelves()
	_build_left_delivery_window()
	_build_overflowing_bags()
	_build_shop_cart_and_exit_door()
	_setup_player()
	_build_jar_placement_preview()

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
	_decor.setup(_candy_mgr, _world_labels, _player)
	_decor.rat_moved_candy.connect(_on_rat_moved_candy)
	_decor.rat_hired.connect(_on_rat_hired)

	_pet_event = PetChaosEvent.new()
	_pet_event.name = "PetChaosEvent"
	add_child(_pet_event)
	_pet_event.setup(_candy_mgr, Vector3(0.0, 0.0, 5.7), CAT_TREE_POS, STUFFED_GOOSE_POS)
	GameState.badge_unlocked.connect(func(b: Dictionary):
		if _hud:
			_hud.show_toast("★ Badge Unlocked: %s %s ★" % [str(b.get("icon", "★")), str(b.get("name", ""))], 3.8, CuteUI.GOLD_BORDER)
	)
	_pet_event.pet_arrived.connect(_on_pet_arrived)
	_pet_event.pet_calmed.connect(_on_pet_calmed)
	_pet_event.pet_left.connect(_on_pet_left)

	_shadow_haunt = ShadowHauntingController.new()
	_shadow_haunt.name = "CandyRoomShadowHaunt"
	add_child(_shadow_haunt)
	_shadow_haunt.setup_spots([
		Vector3(5.65, 0.0, -3.85),
		Vector3(-5.85, 0.0, -4.45),
		Vector3(5.20, 0.0, 3.85),
		Vector3(-5.40, 0.0, 4.45),
	], 70.0, 145.0)

	_setup_ui()
	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.coins_changed.connect(func(c): _hud.set_coins(c))
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	GameState.trinkets_changed.connect(_refresh_progress_hud)
	_sync_pixel_shader()
	_sync_pet_distraction_props()
	_refresh_all_hud()

	_hud.show_toast("Happy sorting! Press [T] for Shop or [Esc] for Controls.", 3.0, CuteUI.PINK_BORDER)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.025, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.46, 0.38, 0.60)
	e.ambient_light_energy = 0.46
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	var moon_dir := DirectionalLight3D.new()
	moon_dir.rotation_degrees = Vector3(-56.0, -32.0, 0.0)
	moon_dir.light_color = Color(0.76, 0.80, 1.0)
	moon_dir.light_energy = 0.38
	moon_dir.shadow_enabled = true
	add_child(moon_dir)

	var light_spots := [
		[Vector3(0.0, 3.2, -4.6), Color(1.0, 0.76, 0.42), 2.1, 8.5],     # Shelf reading light
		[Vector3(-2.8, 3.0, -4.6), Color(1.0, 0.68, 0.32), 1.25, 6.0],
		[Vector3(2.8, 3.0, -4.6), Color(1.0, 0.68, 0.32), 1.25, 6.0],
		[Vector3(-0.6, 3.5, 0.4), Color(1.0, 0.72, 0.40), 2.0, 10.0],    # Central bedroom chandelier glow
		[Vector3(-3.8, 2.8, 5.2), Color(0.95, 0.56, 0.30), 1.1, 6.5],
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


func _make_decor_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	add_child(mi)
	return mi


func _build_gothic_bedroom_architecture() -> void:
	var brick_mat := AssetHelper.make_pixel_material("res://assets/textures/props/creepy_brick_floor.png", 0.86, Vector3(9.0, 9.0, 1.0))
	# IMPORTANT: uv1_scale.y = 1.0 so wainscoting sits cleanly along the bottom of every wall with ZERO mid-wall cutoff!
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_wall.png", 0.88, Vector3(6.0, 1.0, 1.0))
	var wall_short_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_wall.png", 0.88, Vector3(2.6, 1.0, 1.0))
	var wall_win_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_wall.png", 0.88, Vector3(1.0, 1.0, 1.0))
	var ceil_mat := AssetHelper.make_pixel_material("res://assets/textures/props/ceiling_planks.png", 0.84, Vector3(7.0, 7.0, 1.0))
	var trim_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72, Vector3(8.0, 1.0, 1.0))

	# Floor & detailed plank ceiling
	_make_static_box(Vector3(14.8, 0.2, 13.8), Vector3(0.0, -0.1, 0.0), brick_mat)
	_make_static_box(Vector3(14.8, 0.2, 13.8), Vector3(0.0, 4.5, 0.0), ceil_mat)

	# East wall (x = 7.3) with real physical Mouse-Hole cutout at z = -2.8 (Bramble's den: z = -2.93..-2.67, y = 0..0.24)!
	_make_static_box(Vector3(0.2, 4.6, 3.97), Vector3(7.3, 2.2, -4.915), wall_short_mat) # z = -6.90 .. -2.93
	_make_static_box(Vector3(0.2, 4.6, 9.57), Vector3(7.3, 2.2,  2.115), wall_mat)       # z = -2.67 .. +6.90
	_make_static_box(Vector3(0.2, 4.26, 0.26), Vector3(7.3, 2.37, -2.80), wall_win_mat) # above Bramble's hole (y = 0.24..4.50)

	# North & South walls
	_make_static_box(Vector3(14.8, 4.6, 0.2), Vector3(0.0, 2.2, -6.8), wall_mat)
	_make_static_box(Vector3(14.8, 4.6, 0.2), Vector3(0.0, 2.2, 6.8), wall_mat)

	# West wall (x = -7.3) with Delivery Window cutout AND real physical Mouse-Hole cutouts at z = -2.5 (Pip) & z = 3.6 (Cheddar)!
	_make_static_box(Vector3(0.2, 4.6, 4.27), Vector3(-7.3, 2.2, -4.765), wall_short_mat) # z = -6.90 .. -2.63
	_make_static_box(Vector3(0.2, 4.26, 0.26), Vector3(-7.3, 2.37, -2.50), wall_win_mat)  # above Pip's hole (y = 0.24..4.50)
	_make_static_box(Vector3(0.2, 4.6, 1.47), Vector3(-7.3, 2.2, -1.635), wall_short_mat) # z = -2.37 .. -0.90
	_make_static_box(Vector3(0.2, 0.96, 2.2), Vector3(-7.3, 0.48, 0.2), wall_win_mat)     # below Delivery Window
	_make_static_box(Vector3(0.2, 1.55, 2.2), Vector3(-7.3, 3.72, 0.2), wall_win_mat)     # above Delivery Window
	_make_static_box(Vector3(0.2, 4.6, 2.17), Vector3(-7.3, 2.2,  2.385), wall_short_mat) # z = +1.30 .. +3.47
	_make_static_box(Vector3(0.2, 4.26, 0.26), Vector3(-7.3, 2.37, 3.60), wall_win_mat)   # above Cheddar's hole (y = 0.24..4.50)
	_make_static_box(Vector3(0.2, 4.6, 3.17), Vector3(-7.3, 2.2,  5.315), wall_short_mat) # z = +3.73 .. +6.90

	# Physical 3D dark-wood Baseboards & Crown Molding (split cleanly around the 3 mouse-holes so every opening is 100% visible!)
	_make_decor_box(Vector3(14.4, 0.16, 0.10), Vector3(0.0, 0.10, -6.66), trim_mat)
	_make_decor_box(Vector3(14.4, 0.16, 0.10), Vector3(0.0, 0.10,  6.66), trim_mat)
	_make_decor_box(Vector3(14.4, 0.16, 0.10), Vector3(0.0, 4.34, -6.66), trim_mat)
	_make_decor_box(Vector3(14.4, 0.16, 0.10), Vector3(0.0, 4.34,  6.66), trim_mat)
	_make_decor_box(Vector3(0.10, 0.16, 13.4), Vector3( 7.16, 4.34, 0.0), trim_mat)
	_make_decor_box(Vector3(0.10, 0.16, 13.4), Vector3(-7.16, 4.34, 0.0), trim_mat)
	# East baseboard split around z = -2.8
	_make_decor_box(Vector3(0.10, 0.16, 3.74), Vector3( 7.16, 0.10, -4.83), trim_mat)
	_make_decor_box(Vector3(0.10, 0.16, 9.32), Vector3( 7.16, 0.10,  2.02), trim_mat)
	# West baseboard split around z = -2.5 and z = +3.6
	_make_decor_box(Vector3(0.10, 0.16, 4.04), Vector3(-7.16, 0.10, -4.68), trim_mat)
	_make_decor_box(Vector3(0.10, 0.16, 5.80), Vector3(-7.16, 0.10,  0.55), trim_mat)
	_make_decor_box(Vector3(0.10, 0.16, 2.94), Vector3(-7.16, 0.10,  5.23), trim_mat)

	# Build 3 tiny connected secret mouse-den rooms behind each mouse-hole (explorable when Alice shrinks with [1]!)
	_build_mouse_hole_secret_rooms(trim_mat, wall_short_mat)

	# Cozy shaggy Halloween bedroom rug in the middle of the brick floor!
	var rug_mat := AssetHelper.make_pixel_material("res://assets/textures/props/halloween_rug.png", 0.95, Vector3(1.0, 1.0, 1.0))
	var rug := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(5.6, 4.2)
	rm.material = rug_mat
	rug.mesh = rm
	rug.position = Vector3(-0.6, 0.008, 1.2)
	add_child(rug)


func _build_mouse_hole_secret_rooms(wood_mat: Material, wall_mat: Material) -> void:
	"""Tiny enclosed mouse-den rooms connected directly behind Pip, Cheddar & Bramble's wall mouse-holes.
	Visible dimly through the open arched holes, and fully walkable once Alice drinks the Shrinking Elixir [1]!"""
	var dens := [
		{"name": "PipDen",     "side": -1.0, "z": -2.5, "scrawl": "she fits in here too"},
		{"name": "CheddarDen", "side": -1.0, "z":  3.6, "scrawl": "dont look behind you"},
		{"name": "BrambleDen", "side":  1.0, "z": -2.8, "scrawl": "i hid the key under the boards"},
	]
	for d in dens:
		var side: float = float(d["side"])
		var dz: float = float(d["z"])
		var cx := side * 8.05
		var rw := 1.30
		var rh := 0.85
		var rd := 1.28

		# Floor, ceiling, back wall & side walls
		_make_static_box(Vector3(rw + 0.3, 0.12, rd + 0.2), Vector3(cx, -0.06, dz), wood_mat)
		_make_static_box(Vector3(rw + 0.3, 0.12, rd + 0.2), Vector3(cx, rh + 0.06, dz), wood_mat)
		_make_static_box(Vector3(0.12, rh + 0.1, rd + 0.2), Vector3(cx + side * (rw * 0.5 + 0.04), rh * 0.5, dz), wall_mat)
		_make_static_box(Vector3(rw + 0.2, rh + 0.1, 0.12), Vector3(cx, rh * 0.5, dz - rd * 0.5), wall_mat)
		_make_static_box(Vector3(rw + 0.2, rh + 0.1, 0.12), Vector3(cx, rh * 0.5, dz + rd * 0.5), wall_mat)

		# Tiny warm candlelit spool table with cheese wedge inside the den
		var spool := AssetHelper.instantiate_glb("res://assets/models/props/mouse_spool_table.glb", Vector3(1.15, 1.15, 1.15))
		spool.position = Vector3(cx + side * 0.18, 0.0, dz - 0.18)
		add_child(spool)

		var den_light := OmniLight3D.new()
		den_light.position = Vector3(cx + side * 0.10, 0.36, dz)
		den_light.light_color = Color(1.0, 0.72, 0.38)
		den_light.light_energy = 0.65
		den_light.omni_range = 1.65
		add_child(den_light)

		# Subtle creepy miniature wall scrawl inside each tiny room for shrunken Alice!
		var lbl := Label3D.new()
		lbl.text = str(d["scrawl"])
		lbl.position = Vector3(cx + side * (rw * 0.44), 0.24, dz + 0.05)
		lbl.rotation_degrees.y = -90.0 if side > 0.0 else 90.0
		lbl.font_size = 20
		lbl.pixel_size = 0.0018
		lbl.modulate = Color(0.72, 0.10, 0.14, 0.90)
		lbl.shaded = false
		add_child(lbl)


func _build_detailed_coffered_ceiling() -> void:
	"""Realistic detailed coffered dark-wood bedroom ceiling:
	Transverse beams at z = -4.2, -1.4, +1.4, +4.2 and cross-joists at x = -3.8, 0.0, +3.8.
	Central vintage gothic bedroom chandelier + glow-in-the-dark teen ceiling stars!
	(Jumping spiders stay strictly inside the open bays between these beams — ZERO clipping!)"""
	var beam_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.78, Vector3(5.0, 1.0, 1.0))
	var iron_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_iron.png", 0.40)

	# Transverse main beams (bottom at Y=4.20)
	for rz in [-4.2, -1.4, 1.4, 4.2]:
		_make_decor_box(Vector3(14.5, 0.20, 0.24), Vector3(0.0, 4.30, rz), beam_mat)
		# Decorative wrought-iron ceiling strap brackets at beam intersections
		for ix in [-3.8, 0.0, 3.8]:
			_make_decor_box(Vector3(0.28, 0.22, 0.28), Vector3(ix, 4.29, rz), iron_mat)

	# Longitudinal cross-joists forming coffered ceiling bays!
	for rx in [-3.8, 0.0, 3.8]:
		_make_decor_box(Vector3(0.20, 0.18, 13.5), Vector3(rx, 4.31, 0.0), beam_mat)

	# Central Vintage Gothic Bedroom Chandelier Fixture at (0, 3.8..4.4, 0)
	_make_decor_box(Vector3(0.08, 0.45, 0.08), Vector3(0.0, 4.05, 0.0), iron_mat)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.50
	tm.material = iron_mat
	ring.mesh = tm
	ring.position = Vector3(0.0, 3.82, 0.0)
	add_child(ring)

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.90, 0.58)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.82, 0.40)
	bulb_mat.emission_energy_multiplier = 2.8
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for bi in range(6):
		var a := (float(bi) / 6.0) * TAU
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.065
		sm.radial_segments = 8
		sm.rings = 6
		sm.material = bulb_mat
		bulb.mesh = sm
		bulb.position = Vector3(cos(a) * 0.46, 3.92, sin(a) * 0.46)
		add_child(bulb)

	# Cute teen-bedroom glow-in-the-dark plastic stars stuck on the ceiling!
	var star_mat := StandardMaterial3D.new()
	star_mat.albedo_color = Color(0.68, 1.0, 0.72)
	star_mat.emission_enabled = true
	star_mat.emission = Color(0.55, 1.0, 0.65)
	star_mat.emission_energy_multiplier = 1.6
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var srng := RandomNumberGenerator.new()
	srng.seed = 40499
	for _i in range(28):
		var st := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := srng.randf_range(0.05, 0.09)
		bm.size = Vector3(sz, 0.01, sz)
		bm.material = star_mat
		st.mesh = bm
		st.position = Vector3(srng.randf_range(-5.5, 5.5), 4.39, srng.randf_range(-5.2, 5.2))
		st.rotation_degrees.y = srng.randf_range(0.0, 90.0)
		add_child(st)


func _build_teen_bedroom_furniture_and_posters() -> void:
	"""Makes the room feel like a genuinely lived-in spooky-cozy teenager's bedroom!
	Bed with quilt & plushies, nightstand skull/lava lamp, dresser with toys, skateboard,
	vinyl crate, 6 edgy teen band/horror posters, and warm draped fairy string lights!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)
	var quilt_mat := AssetHelper.make_pixel_material("res://assets/textures/props/bed_quilt.png", 0.90, Vector3(2.2, 2.6, 1.0))

	# 1. SOFT, ROUNDED, LIVED-IN GOTH BED (East wall, centered at x=5.90, z=0.65 — HOLLOW underneath [0.40m clearance] so Alice can crawl prone under it!)
	var hw_bed := StaticBody3D.new()
	hw_bed.name = "HalloweenPlushGothBed"
	hw_bed.collision_layer = 1
	hw_bed.position = Vector3(5.90, 0.0, 0.65)
	hw_bed.rotation_degrees.y = -90.0
	hw_bed.set_meta("footstep_surface", "bed")
	# Elevated mattress & frame collider (leaves y = 0.00..0.38 completely OPEN underneath for prone crawling!)
	var hcol_mat := CollisionShape3D.new()
	var hbox_mat := BoxShape3D.new()
	hbox_mat.size = Vector3(1.68, 0.44, 2.14)
	hcol_mat.shape = hbox_mat
	hcol_mat.position = Vector3(0.0, 0.60, 0.0)
	hw_bed.add_child(hcol_mat)
	# 4 corner bedpost colliders down to floor
	for px in [-0.82, 0.82]:
		for pz in [-1.06, 1.06]:
			var pcol := CollisionShape3D.new()
			var pbox := BoxShape3D.new()
			pbox.size = Vector3(0.11, 0.78, 0.11)
			pcol.shape = pbox
			pcol.position = Vector3(px, 0.39, pz)
			hw_bed.add_child(pcol)
	# Headboard backstop collider against East wall
	var hcol_hb := CollisionShape3D.new()
	var hbox_hb := BoxShape3D.new()
	hbox_hb.size = Vector3(1.80, 1.05, 0.14)
	hcol_hb.shape = hbox_hb
	hcol_hb.position = Vector3(0.0, 0.92, -1.08)
	hw_bed.add_child(hcol_hb)
	hw_bed.add_child(AssetHelper.instantiate_glb("res://assets/models/props/goth_bed.glb", Vector3.ONE))
	add_child(hw_bed)

	# SUBTLE UNDER-BED HORROR SECRET (Halloween Room): same crimson "HELP" message + EVEN MORE messy scribbled tally marks!
	var hw_help := MeshInstance3D.new()
	hw_help.name = "HalloweenUnderbedHelp"
	var hw_hq := QuadMesh.new()
	hw_hq.size = Vector2(0.76, 0.34)
	var hw_hmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/underbed_help_blood.png"):
		hw_hmat.albedo_texture = load("res://assets/textures/props/underbed_help_blood.png")
	hw_hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hw_hmat.roughness = 0.85
	hw_hmat.albedo_color = Color(0.90, 0.82, 0.84, 0.92)
	hw_hq.material = hw_hmat
	hw_help.mesh = hw_hq
	hw_help.position = Vector3(7.13, 0.22, 0.25)
	hw_help.rotation_degrees.y = -90.0
	add_child(hw_help)

	var hw_tally := MeshInstance3D.new()
	hw_tally.name = "HalloweenUnderbedTallies"
	var hw_tq := QuadMesh.new()
	hw_tq.size = Vector2(0.84, 0.36)
	var hw_tmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/scribbled_tallies_many.png"):
		hw_tmat.albedo_texture = load("res://assets/textures/props/scribbled_tallies_many.png")
	hw_tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hw_tmat.roughness = 0.88
	hw_tmat.albedo_color = Color(0.92, 0.82, 0.84, 0.94)
	hw_tq.material = hw_tmat
	hw_tally.mesh = hw_tq
	hw_tally.position = Vector3(7.13, 0.21, 1.05)
	hw_tally.rotation_degrees.y = -90.0
	add_child(hw_tally)

	var hw_under_light := OmniLight3D.new()
	hw_under_light.position = Vector3(6.55, 0.20, 0.65)
	hw_under_light.light_color = Color(0.76, 0.56, 0.62)
	hw_under_light.light_energy = 0.24
	hw_under_light.omni_range = 1.65
	add_child(hw_under_light)

	# Soft, lived-in Blender-sculpted pillows resting snugly on the rounded mattress!
	var hw_pillows := [
		["res://assets/models/props/pillow_hotpink.glb",  Vector3(6.66, 0.91, 0.30), Vector3(14.0, -82.0, 0.0)],
		["res://assets/models/props/pillow_charcoal.glb", Vector3(6.64, 0.91, 1.00), Vector3(16.0, -98.0, 0.0)],
		["res://assets/models/props/pillow_backrest.glb", Vector3(6.24, 1.00, 1.24), Vector3(0.0, -86.0, -54.0)],
	]
	for hp in hw_pillows:
		var pm := AssetHelper.instantiate_glb(str(hp[0]), Vector3.ONE)
		pm.position = hp[1]
		pm.rotation_degrees = hp[2]
		add_child(pm)

	# Two sculpted Blender edgy-cute teen plushies (spiked pink bunny + horned goth kitty!) on the bed!
	var bunny := AssetHelper.instantiate_glb("res://assets/models/props/edgy_plush_bunny.glb", Vector3(1.15, 1.15, 1.15))
	bunny.position = Vector3(6.02, 0.86, 1.06)
	bunny.rotation_degrees.y = -68.0
	add_child(bunny)

	var kitty := AssetHelper.instantiate_glb("res://assets/models/props/edgy_plush_kitty.glb", Vector3(1.12, 1.12, 1.12))
	kitty.position = Vector3(6.08, 0.86, 0.26)
	kitty.rotation_degrees.y = -112.0
	add_child(kitty)

	var ctrl_mat := StandardMaterial3D.new()
	ctrl_mat.albedo_color = Color(0.18, 0.18, 0.24)
	_make_decor_box(Vector3(0.22, 0.05, 0.14), Vector3(5.32, 0.86, 0.44), ctrl_mat, Vector3(0.0, 22.0, 0.0))

	# 2. BEDSIDE NIGHTSTAND + GLOWING LAVA LAMP (East wall, z=-0.95)
	_make_static_box(Vector3(0.68, 0.62, 0.68), Vector3(6.55, 0.31, -0.95), dark_wood)
	var lava_mat := StandardMaterial3D.new()
	lava_mat.albedo_color = Color(0.95, 0.28, 0.72)
	lava_mat.emission_enabled = true
	lava_mat.emission = Color(0.95, 0.24, 0.68)
	lava_mat.emission_energy_multiplier = 2.6
	var lava := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.055
	lm.bottom_radius = 0.085
	lm.height = 0.34
	lm.material = lava_mat
	lava.mesh = lm
	lava.position = Vector3(6.55, 0.82, -0.95)
	add_child(lava)
	var lava_light := OmniLight3D.new()
	lava_light.position = Vector3(6.25, 0.92, -0.95)
	lava_light.light_color = Color(1.0, 0.36, 0.76)
	lava_light.light_energy = 1.25
	lava_light.omni_range = 4.2
	add_child(lava_light)

	# 3. TEEN SKATEBOARD LEANING AGAINST EAST WALL (x=6.88, z=2.55)
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.92, 0.24, 0.42)
	deck_mat.roughness = 0.45
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.35, 0.95, 0.65)
	_make_decor_box(Vector3(0.04, 0.92, 0.24), Vector3(6.95, 0.46, 2.55), deck_mat, Vector3(0.0, 0.0, -14.0))
	for wy in [0.22, 0.68]:
		for wz in [2.46, 2.64]:
			_make_decor_box(Vector3(0.08, 0.08, 0.06), Vector3(6.87, wy, wz), wheel_mat)

	# 4. SMALL BEDROOM DRESSER WITH TOY BLOCKS, VINYL CRATE & COMIC STACK (West wall South of window)
	_make_static_box(Vector3(0.75, 0.85, 1.55), Vector3(-6.62, 0.425, 3.05), dark_wood)
	# Colorful wooden toy blocks & mini figurines sitting on dresser!
	for bdef in [
		[Vector3(-6.55, 0.93, 2.65), Color(0.95, 0.32, 0.38)],
		[Vector3(-6.45, 0.93, 2.86), Color(0.28, 0.82, 0.98)],
		[Vector3(-6.52, 1.07, 2.75), Color(1.0, 0.84, 0.25)],
		[Vector3(-6.50, 0.94, 3.40), Color(0.68, 0.35, 0.98)],
	]:
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = bdef[1]
		_make_decor_box(Vector3(0.14, 0.14, 0.14), bdef[0], bmat, Vector3(0.0, 18.0, 0.0))

	# Stacked comic books / vinyl crate beside dresser
	_make_decor_box(Vector3(0.45, 0.38, 0.45), Vector3(-6.55, 0.19, 4.35), dark_wood, Vector3(0.0, 12.0, 0.0))
	var vinyl_mat := StandardMaterial3D.new()
	vinyl_mat.albedo_color = Color(0.10, 0.09, 0.13)
	for vi in range(4):
		_make_decor_box(Vector3(0.36, 0.36, 0.03), Vector3(-6.55, 0.32, 4.22 + float(vi) * 0.07), vinyl_mat, Vector3(8.0, 12.0, 0.0))

	# 5. 6 EDGY TEENAGER BAND & HORROR WALL POSTERS (taped slightly crooked around the walls!)
	var posters := [
		["poster_crypt", Vector3(7.12, 2.35, 0.65), Vector3(0.0, -90.0, 2.5), Vector2(1.05, 1.40)],
		["poster_vampire", Vector3(7.12, 2.45, -1.35), Vector3(0.0, -90.0, -3.0), Vector2(0.95, 1.28)],
		["poster_mothman", Vector3(7.12, 2.25, 2.65), Vector3(0.0, -90.0, 1.8), Vector2(0.98, 1.32)],
		["poster_neon", Vector3(-7.12, 2.40, -3.55), Vector3(0.0, 90.0, -2.2), Vector2(1.02, 1.36)],
		["poster_horror", Vector3(-7.12, 2.32, 3.15), Vector3(0.0, 90.0, 3.2), Vector2(1.00, 1.34)],
		["poster_skull", Vector3(3.15, 2.35, 6.62), Vector3(0.0, 180.0, -2.0), Vector2(1.05, 1.40)],
	]
	for p in posters:
		var ppath := "res://assets/textures/posters/%s.png" % p[0]
		var pmat := AssetHelper.make_pixel_material(ppath, 0.72)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = p[3]
		q.material = pmat
		mi.mesh = q
		mi.position = p[1]
		mi.rotation_degrees = p[2]
		add_child(mi)

	# 6. WARM DRAPED TEEN BEDROOM FAIRY STRING LIGHTS along East & West upper walls!
	var fairy_colors := [
		Color(1.0, 0.44, 0.78),
		Color(0.88, 0.42, 1.0),
		Color(1.0, 0.72, 0.86),
		Color(1.0, 0.50, 0.24),
		Color(0.45, 0.95, 0.72),
	]
	for wall_side in [-1.0, 1.0]:
		var wx: float = float(wall_side) * 7.06
		for fi in range(18):
			var u := float(fi) / 17.0
			var wz := lerpf(-5.6, 5.6, u)
			var sag := absf(sin(u * PI * 4.0)) * 0.28
			var bulb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.032
			sm.radial_segments = 6
			sm.rings = 4
			var fm := StandardMaterial3D.new()
			var fc: Color = fairy_colors[fi % fairy_colors.size()]
			fm.albedo_color = fc
			fm.emission_enabled = true
			fm.emission = fc
			fm.emission_energy_multiplier = 3.0
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sm.material = fm
			bulb.mesh = sm
			bulb.position = Vector3(wx, 3.68 - sag, wz)
			add_child(bulb)


func _build_vertical_jar_shelves() -> void:
	"""Tall 3-Level Gothic Wooden Apothecary Shelving Unit against the North wall!
	6 jars cleanly spaced across EACH vertical shelf (Y = 0.68, 1.42, 2.16) -> ZERO overlap,
	super easy to look at and deposit into every single jar!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.68, Vector3(3.0, 1.0, 1.0))

	# Sturdy bookcase upright side panels, dividers & back panel
	_make_static_box(Vector3(6.4, 2.95, 0.10), Vector3(0.0, 1.475, -6.48), dark_wood) # back panel
	for sx in [-3.18, -1.06, 1.06, 3.18]:
		_make_static_box(Vector3(0.14, 2.95, 0.78), Vector3(sx, 1.475, -6.12), dark_wood)
	# Top cornice crown cap & bottom cabinet base
	_make_static_box(Vector3(6.55, 0.14, 0.88), Vector3(0.0, 2.96, -6.10), dark_wood)
	_make_static_box(Vector3(6.40, 0.68, 0.80), Vector3(0.0, 0.34, -6.12), dark_wood)

	# 3 clear vertical shelf planks!
	var shelf_heights := [0.68, 1.44, 2.20]
	for sy in shelf_heights:
		if sy > 0.70:
			_make_static_box(Vector3(6.35, 0.08, 0.78), Vector3(0.0, sy - 0.04, -6.12), dark_wood)

	var sign_anchor := Node3D.new()
	sign_anchor.position = Vector3(0.0, 3.32, -5.85)
	add_child(sign_anchor)
	_world_labels.register_label(
		sign_anchor,
		Vector3.ZERO,
		"★ CANDY JAR SHELVES ★\nFill to 100% → Seal Lid → Carry to Left Window!",
		14,
		Color(1.0, 0.88, 0.45),
		11.0,
		true
	)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9092
	_jars.clear()
	var jar_idx := 0
	for sy in shelf_heights:
		for col in range(6):
			# 2 jars neatly nestled inside each of the 3 bookcase bays (zero overlap!)
			var bay_idx := col / 2
			var in_bay := col % 2
			var bay_center_x := -2.12 + float(bay_idx) * 2.12
			var jx := bay_center_x + (-0.46 if in_bay == 0 else 0.46) + rng.randf_range(-0.04, 0.04)
			var jz := -6.02 + rng.randf_range(-0.05, 0.05)

			var jar := CandyJar.new()
			jar.name = "CandyJar_%02d" % jar_idx
			jar.position = Vector3(jx, sy, jz)
			jar.rotation.y = rng.randf_range(-0.18, 0.18)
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
	# 7 solidly stuffed overflowing Halloween candy bags scattered across the bedroom floor!
	var bag_layout := [
		["bag_pumpkin", Vector3(-2.65, 0.0, -0.55), 0.35],
		["bag_witch", Vector3(1.85, 0.0, -0.45), -0.45],
		["bag_ghost", Vector3(-0.45, 0.0, 0.85), 0.12],
		["bag_stripe", Vector3(-3.35, 0.0, 1.85), 0.80],
		["bag_bat", Vector3(2.55, 0.0, 1.65), -0.70],
		["bag_pumpkin", Vector3(-1.55, 0.0, 3.05), 1.45],
		["bag_witch", Vector3(1.15, 0.0, 2.95), -1.35],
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
	# Retro Wall-Mounted Corded Telephone on the South wall (replaces the old Upgrade Cart!)
	var phone := StaticBody3D.new()
	phone.name = "WallTelephone"
	phone.collision_layer = 1 | 4
	phone.position = Vector3(-2.65, 1.48, 6.68)
	phone.set_meta("wall_phone", true)
	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.55, 0.72, 0.38)
	pcol.shape = pbox
	pcol.position = Vector3(0.0, 0.04, -0.14)
	phone.add_child(pcol)
	var phone_base := AssetHelper.instantiate_glb("res://assets/models/props/wall_phone.glb", Vector3(1.55, 1.55, 1.55))
	phone.add_child(phone_base)
	_phone_handset = AssetHelper.instantiate_glb("res://assets/models/props/wall_phone_handset.glb", Vector3(1.55, 1.55, 1.55))
	_phone_handset.name = "PhoneHandset"
	_phone_handset.position = Vector3(0.0, 0.22, -0.20)
	phone.add_child(_phone_handset)
	add_child(phone)
	_world_labels.register_label(phone, Vector3(0.0, 0.48, -0.18), "☎ 555-SORT\n[E] or [T] Call Shop", 13, Color(1.0, 0.68, 0.88), 7.0, true)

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
	_world_labels.register_label(door, Vector3(0.0, 2.85, -0.22), "← BACK TO THE HALLWAY\n[E] Save & Exit Bedroom", 14, Color(0.98, 0.92, 0.80), 8.5, true)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.initial_outfit = "halloween" # Auto-don Alice's Halloween Goth Corset Costume in Room 1!
	_player.default_floor_surface = "stone"
	_player.footstep_surface_resolver = func(pos: Vector3) -> Dictionary:
		var on_rug := (pos.y < 0.24 and pos.x >= -3.42 and pos.x <= 2.22 and pos.z >= -0.92 and pos.z <= 3.32)
		var on_candy := (_candy_mgr != null and pos.y < 0.28 and _candy_mgr.has_any_candy_near(pos, 0.38))
		return {
			"surface": "rug" if on_rug else "stone",
			"candy": on_candy,
		}
	_player.position = Vector3(-0.3, 0.1, 4.7)
	add_child(_player)


func _build_jar_placement_preview() -> void:
	"""Cute translucent pastel-gold ring showing where a carried Candy Jar will sit when placed down!"""
	_jar_place_ring = MeshInstance3D.new()
	_jar_place_ring.name = "JarPlacementPreview"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.21
	torus.outer_radius = 0.27
	torus.rings = 24
	torus.ring_segments = 12
	_jar_place_ring.mesh = torus
	_jar_place_ring.scale = Vector3(1.0, 0.35, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.85, 0.45, 0.78)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.78, 0.42)
	rmat.emission_energy_multiplier = 1.4
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_jar_place_ring.material_override = rmat
	_jar_place_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jar_place_ring.visible = false
	add_child(_jar_place_ring)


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
			_open_shop(true)
		get_viewport().set_input_as_handled()
		return

	if _ui_open:
		return

	# Mouse wheel switches active candy type when holding a mixed handful!
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and _candy_mgr.bucket_by_type.size() > 1:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_candy_mgr.cycle_active_bucket_type(-1)
				SoundManager.play_sfx("ui_click", 1.18, -10.0)
				get_viewport().set_input_as_handled()
				return
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_candy_mgr.cycle_active_bucket_type(1)
				SoundManager.play_sfx("ui_click", 0.94, -10.0)
				get_viewport().set_input_as_handled()
				return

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
			_hud.show_toast("CANDY RADAR: All loose candies are in your hands or jars!", 2.5)


func _open_binder() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_binder_ui.open_binder()


func _open_shop(via_cell_phone: bool = false) -> void:
	_ui_open = true
	if via_cell_phone:
		# [T] = Alice pulls out her cell phone (same unlock chime in every room)
		_on_cell_phone = true
		CellPhoneHUD.play_unlock()
		_hud.wiggle_phone()
	else:
		# Walked up to the 555-SORT wall landline and picked up the handset
		_on_phone = true
		if _phone_handset != null:
			_phone_handset.visible = false
		SoundManager.play_sfx("phone_dial", 1.0, -2.0)
	_player.pulse_hand("pickup")
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_shop_ui.open_shop()


func _open_pause() -> void:
	_save_room_progress()
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_pause_ui.open_menu(true)


var _pet_bag_lock_cd: float = 0.0


func _close_all_modals() -> void:
	get_tree().paused = false
	if _on_phone:
		_on_phone = false
		if _phone_handset != null:
			_phone_handset.visible = true
		SoundManager.play_sfx("phone_hangup", 1.0, -2.0)
	if _on_cell_phone:
		_on_cell_phone = false
		CellPhoneHUD.play_lock()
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


func _on_reset_room() -> void:
	GameState.reset_halloween_room()
	_close_all_modals()
	get_tree().reload_current_scene()


func _build_pet_distraction_corner() -> void:
	"""Spawns Mochi's goth Cat Tree & Barnaby's floppy Stuffed Goose (visible once Cat Tree & Stuffed Goose upgrade is bought!)."""
	var ct_body := StaticBody3D.new()
	ct_body.name = "MochiCatTree"
	ct_body.position = CAT_TREE_POS
	ct_body.rotation_degrees.y = -155.0
	ct_body.collision_layer = 1
	var ct_col := CollisionShape3D.new()
	var ct_box := BoxShape3D.new()
	ct_box.size = Vector3(0.78, 1.58, 0.68)
	ct_col.shape = ct_box
	ct_col.position = Vector3(0.0, 0.79, 0.0)
	ct_body.add_child(ct_col)
	ct_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/cat_tree.glb", Vector3.ONE))
	add_child(ct_body)
	_cat_tree_node = ct_body

	var g_body := StaticBody3D.new()
	g_body.name = "BarnabyStuffedGoose"
	g_body.position = STUFFED_GOOSE_POS
	g_body.rotation_degrees.y = 32.0
	g_body.collision_layer = 1
	var g_col := CollisionShape3D.new()
	var g_sph := SphereShape3D.new()
	g_sph.radius = 0.34
	g_col.shape = g_sph
	g_col.position = Vector3(0.0, 0.30, 0.0)
	g_body.add_child(g_col)
	g_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/stuffed_goose.glb", Vector3(1.12, 1.12, 1.12)))
	add_child(g_body)
	_stuffed_goose_node = g_body


func _sync_pet_distraction_props() -> void:
	var owned := GameState.has_pet_distraction()
	if _cat_tree_node:
		_cat_tree_node.visible = owned
		if _cat_tree_node is StaticBody3D:
			(_cat_tree_node as StaticBody3D).collision_layer = 1 if owned else 0
	if _stuffed_goose_node:
		_stuffed_goose_node.visible = owned
		if _stuffed_goose_node is StaticBody3D:
			(_stuffed_goose_node as StaticBody3D).collision_layer = 1 if owned else 0


func _process(delta: float) -> void:
	_finger_pull_cd = maxf(0.0, _finger_pull_cd - delta)
	_deposit_cd = maxf(0.0, _deposit_cd - delta)
	_jar_sfx_cd = maxf(0.0, _jar_sfx_cd - delta)
	_radar_cd = maxf(0.0, _radar_cd - delta)
	_pet_bag_lock_cd = maxf(0.0, _pet_bag_lock_cd - delta)

	if _shadow_haunt and _player and _player.camera:
		_shadow_haunt.update_haunting(delta, _player.camera, _ui_open or _on_porch)

	# Post-Completion Window Horror Event: ONLY fires after Halloween room is completed AND player looks at the Left Window!
	if not _ui_open and not _on_porch and _delivery_window and _delivery_window.is_post_completion_horror_ready():
		var win_center := _delivery_window.global_position + Vector3(0.0, 0.85, 0.0)
		var to_win := (win_center - _player.camera.global_position).normalized()
		var cam_fwd := -_player.camera.global_transform.basis.z
		if cam_fwd.dot(to_win) > 0.64:
			_delivery_window.trigger_post_completion_lightning_apparition()

	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = 30.0
		_save_room_progress()

	if not _ui_open and not _pet_event.is_active():
		if GameState.halloween_sorted < _candy_mgr.total_candies - 100:
			_pet_spawn_timer -= delta
			if _pet_spawn_timer <= 0.0:
				_pet_spawn_timer = randf_range(150.0, 220.0)
				_pet_event.trigger_visit()

	if GameState.golden_rush_timer > 0.0:
		GameState.golden_rush_timer = maxf(0.0, GameState.golden_rush_timer - delta)
		_hud.set_golden_rush(GameState.golden_rush_timer)
	else:
		_hud.set_golden_rush(0.0)

	if _ui_open:
		_candy_mgr.update_pile_highlight(false)
		_candy_mgr.set_aimed_candy_highlight(-1)
		if _jar_place_ring:
			_jar_place_ring.visible = false
		return

	_handle_aim_and_interactions()


func _handle_aim_and_interactions() -> void:
	var ray_origin := _player.camera.global_position
	var ray_dir := -_player.camera.global_transform.basis.z
	var hit := _player.get_aim_ray(4.8)

	var collider = hit.get("collider", null) if not hit.is_empty() else null
	var hit_pos: Vector3 = hit.get("position", ray_origin + ray_dir * 3.0) if not hit.is_empty() else (ray_origin + ray_dir * 3.0)
	var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO) if not hit.is_empty() else Vector3.ZERO

	var current_jar: CandyJar = collider.get_meta("candy_jar") if (collider and collider.has_meta("candy_jar")) else null
	if _hovered_jar and _hovered_jar != current_jar:
		_hovered_jar.set_hovered(false)
	_hovered_jar = current_jar
	if _hovered_jar:
		_hovered_jar.set_hovered(true)

	# Hide floor pile ring, aimed candy glow & jar placement preview by default!
	_candy_mgr.update_pile_highlight(false)
	_candy_mgr.set_aimed_candy_highlight(-1)
	if _jar_place_ring:
		_jar_place_ring.visible = false

	# 1. Left-Wall Delivery Window!
	if collider and collider.has_meta("delivery_window"):
		_handle_delivery_window_interaction()
		return

	# 1a. 2nd Creepy Polaroid resting on the rainy wooden porch floor outside the window!
	if collider and collider.has_meta("halloween_porch_photo"):
		_hud.set_prompt("Wet Polaroid Photo", "[E / LMB] Inspect Photo", Color(0.86, 0.80, 0.94))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_porch_photo_overlay()
		return

	# 1a2. Hanging Ceiling Spider Web Candy Bundle (Web-Sorting Spiders upgrade!)
	if collider and collider.has_meta("spider_web_bundle") and _carried_jar == null:
		var bundle: Dictionary = collider.get_meta("spider_web_bundle")
		var bt_idx: int = int(bundle.get("type_idx", 0))
		var b_cids: Array = bundle.get("cids", [])
		var binfo := CandyCatalog.get_by_index(bt_idx)
		_hud.set_prompt("🕷 Web Bundle: %d× %s" % [b_cids.size(), str(binfo.get("name", "Candy"))], "[LMB / R / E] Scoop Bundle!", binfo.get("color", Color.WHITE).lightened(0.22))
		if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("scoop_pile") or Input.is_action_just_pressed("interact"):
			var got := _decor.collect_spider_web_bundle(bundle)
			if got > 0:
				SoundManager.play_sfx("hand_scoop", randf_range(1.02, 1.14), -2.0)
				_player.pulse_hand("scoop")
				_hud.show_toast("🕷 Scooped %d %s from spider web!" % [got, str(binfo.get("name", "Candy"))], 2.0, CuteUI.MINT_BORDER)
			elif got == -2:
				_hud.show_toast("Pour or drop other candies before scooping a web bundle!", 2.0, CuteUI.PEACH_BORDER)
		return

	# Carrying ANY Candy Jar (empty, partially filled, or sealed!) -> place on any horizontal surface or return!
	if _carried_jar != null:
		var can_place := false
		var place_pos := Vector3.ZERO
		if collider != null and hit_normal.y > 0.65:
			var blocked_target: bool = (
				current_jar != null
				or collider.has_meta("candy_bag")
				or collider.has_meta("bedroom_rat")
				or collider.has_meta("chaos_pet")
				or collider.has_meta("delivery_window")
			)
			if not blocked_target and hit_pos.y >= -0.05 and hit_pos.y <= 2.75:
				place_pos = Vector3(
					clampf(hit_pos.x, -6.55, 6.55),
					maxf(0.0, hit_pos.y),
					clampf(hit_pos.z, -6.30, 6.00)
				)
				can_place = true

		if _jar_place_ring:
			_jar_place_ring.visible = can_place
			if can_place:
				_jar_place_ring.position = place_pos + Vector3(0.0, 0.014, 0.0)

		var jar_title := "Empty Jar"
		var prompt_col := Color(0.95, 0.88, 1.0)
		if _carried_jar.is_sealed:
			var cinfo := CandyCatalog.get_by_index(_carried_jar.assigned_type)
			jar_title = "Full %s Jar" % cinfo.get("name", "Candy")
			prompt_col = Color(1.0, 0.90, 0.32)
		elif _carried_jar.assigned_type >= 0:
			var cinfo := CandyCatalog.get_by_index(_carried_jar.assigned_type)
			jar_title = "%s Jar (%d/%d)" % [cinfo.get("name", "Candy"), _carried_jar.filled_count, int(cinfo.get("count", 1))]
			prompt_col = cinfo.get("color", Color.ORANGE).lightened(0.25)

		var sub_hint := "[E/LMB] Place  •  [RMB] Return" if can_place else "[RMB] Return"
		if _carried_jar.is_sealed:
			sub_hint = "[E/LMB] Place / Left Window  •  [RMB] Return" if can_place else "Left Window to deliver  •  [RMB] Return"

		_hud.set_prompt(jar_title, sub_hint, prompt_col)

		if can_place and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action")):
			_place_carried_jar_at(place_pos)
			return
		if Input.is_action_just_pressed("secondary_action"):
			_put_down_carried_jar()
		return

	# 1b. Relocating a Helper Rat's Drop-Off Spot on the floor!
	if _moving_rat_drop_idx >= 0:
		var rname := _decor.get_rat_name(_moving_rat_drop_idx)
		var can_drop := (collider != null and hit_normal.y > 0.75 and hit_pos.y >= -0.05 and hit_pos.y <= 0.12)
		var drop_p := Vector3(clampf(hit_pos.x, -5.6, 5.6), 0.02, clampf(hit_pos.z, -5.15, 4.95))
		if _jar_place_ring:
			_jar_place_ring.visible = can_drop
			if can_drop:
				_jar_place_ring.position = Vector3(drop_p.x, 0.018, drop_p.z)
		_hud.set_prompt("Move %s's Drop Spot" % rname, "[LMB/E] Set Here  •  [F] Reset Front of Jars  •  [RMB] Cancel", Color(0.45, 0.96, 0.78))
		if can_drop and (Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact")):
			_decor.set_rat_drop_spot(_moving_rat_drop_idx, drop_p)
			_hud.show_toast("★ %s will now drop candies here! ★" % rname, 2.5, CuteUI.MINT_BORDER)
			_moving_rat_drop_idx = -1
			if _jar_place_ring:
				_jar_place_ring.visible = false
		elif Input.is_action_just_pressed("drop_candy"):
			_decor.reset_rat_drop_spot(_moving_rat_drop_idx)
			_hud.show_toast("★ Reset %s's drop spot right in front of the Jars! ★" % rname, 2.5, CuteUI.GOLD_BORDER)
			_moving_rat_drop_idx = -1
			if _jar_place_ring:
				_jar_place_ring.visible = false
		elif Input.is_action_just_pressed("secondary_action"):
			_moving_rat_drop_idx = -1
			if _jar_place_ring:
				_jar_place_ring.visible = false
		return

	# 1c. Check if aiming at a Rat's Floor Drop-Off Spot Ring (DO NOT return early so candies on the spot remain 100% scoopable!)
	var aimed_drop_pad_rat_idx: int = -1
	if collider and collider.has_meta("rat_drop_pad"):
		var pmeta: Dictionary = collider.get_meta("rat_drop_pad")
		aimed_drop_pad_rat_idx = int(pmeta["rat_idx"])
		if Input.is_action_just_pressed("interact"):
			var rname := _decor.get_rat_name(aimed_drop_pad_rat_idx)
			_moving_rat_drop_idx = aimed_drop_pad_rat_idx
			_hud.show_toast("Aim anywhere on the floor & click to move %s's drop spot!" % rname, 2.6, CuteUI.MINT_BORDER)
			return

	# 2. Bedroom Helper Rat (Hire, Pat, Assign Held Candy [E])
	if collider and collider.has_meta("bedroom_rat"):
		var rmeta: Dictionary = collider.get_meta("bedroom_rat")
		var r_idx: int = int(rmeta["rat_idx"])
		var status := _decor.get_rat_status_text(r_idx)
		var held_t := _candy_mgr.get_active_bucket_type()
		var sub := ""
		var prompt_col := Color(1.0, 0.72, 0.86)
		if _decor.is_rat_hired(r_idx):
			if held_t >= 0:
				var cname: String = CandyCatalog.get_by_index(held_t).get("name", "Candy")
				sub = "[E] Assign %s" % cname
				prompt_col = CandyCatalog.get_by_index(held_t).get("color", Color(0.45, 0.92, 0.72)).lightened(0.15)
			else:
				sub = "[E] Pat %s ♥" % _decor.get_rat_name(r_idx)
				prompt_col = Color(0.45, 0.92, 0.72)
		elif _decor.has_open_rat_slot():
			sub = "[E] Pat to recruit %s ♥" % _decor.get_rat_name(r_idx)
			prompt_col = Color(0.45, 0.95, 0.76)
		elif GameState.get_helper_rat_count() == 0:
			sub = "[E] Hire & Pat"
			prompt_col = Color(1.0, 0.78, 0.42)
		else:
			sub = "[E] Pat  •  [T] Unlock another rat slot"
			prompt_col = Color(0.84, 0.68, 1.0)
		_hud.set_prompt(status, sub, prompt_col)
		if Input.is_action_just_pressed("interact"):
			var res := _decor.interact_with_rat(r_idx, held_t)
			match res.get("action", ""):
				"assigned":
					_player.pulse_hand("pat")
					_hud.show_toast("♥ %s is now sorting %s! ♥" % [res["name"], res["candy_name"]], 2.8, CandyCatalog.get_by_index(int(res["type_idx"])).get("color", CuteUI.MINT_BORDER))
				"hired":
					_player.pulse_hand("pat")
					_hud.show_toast("♥ %s joined your sorting crew! ♥" % res["name"], 3.0, CuteUI.MINT_BORDER)
					_refresh_progress_hud()
				"patted":
					_player.pulse_hand("pat")
					_hud.show_toast("♥ %s squeaks happily! ♥" % res["name"], 2.0, CuteUI.PINK_BORDER)
				"crew_full":
					_player.pulse_hand("pat")
					var nc: int = int(res.get("next_cost", -1))
					if nc > 0:
						_hud.show_toast("Rat Crew full (%d/%d) — press [T] to unlock slot (%d Sugar Cubes)" % [int(res["active"]), int(res["allowed"]), nc], 3.2, CuteUI.LAVENDER_BORDER)
					else:
						_hud.show_toast("♥ %s squeaks happily! ♥" % res["name"], 2.0, CuteUI.PINK_BORDER)
				"need_coins":
					_hud.show_toast("Need %d Sugar Cubes to hire %s" % [int(res["cost"]), res["name"]], 2.4, CuteUI.PEACH_BORDER)
		return

	# 3. Old Retro CRT TV (Volume Dial — silent unless turned up!)
	if collider and collider.has_meta("crt_tv"):
		var vol_lbl := GothicDecorAndCritters.CRT_VOL_LABELS[_decor.crt_vol_idx]
		_hud.set_prompt("CRT TV (%s)" % vol_lbl, "[E] Volume", Color(0.75, 0.88, 1.0))
		if Input.is_action_just_pressed("interact"):
			var new_lbl := _decor.cycle_crt_volume()
			_hud.show_toast("CRT TV: %s" % new_lbl, 1.8, Color(0.68, 0.86, 1.0))
		return

	# 4. Animatronic Frankenstein!
	if collider and collider.has_meta("animatronic_frank"):
		_hud.set_prompt("Frankenstein", "[E] Try Me!", Color(0.58, 1.0, 0.52))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_decor.trigger_frankenstein()
		return

	# 5. Chaos Pet petting (generous direct hit OR proximity + look cone so you NEVER miss & hit a bag behind them!)
	var pet_zooming: bool = (_pet_event != null and _pet_event.phase == PetChaosEvent.PetPhase.ZOOMIES)
	var pet_pettable: bool = (_pet_event != null and (_pet_event.phase == PetChaosEvent.PetPhase.ZOOMIES or _pet_event.phase == PetChaosEvent.PetPhase.PLAYING_WITH_TOY))
	var direct_pet: PetChaosEvent = collider.get_meta("chaos_pet") if (collider and collider.has_meta("chaos_pet")) else null
	var prox_pet: bool = false
	if pet_zooming and direct_pet == null:
		var pet_center := _pet_event.global_position + Vector3(0.0, 0.45, 0.0)
		var to_pet := pet_center - ray_origin
		if to_pet.length() <= 3.4 and ray_dir.dot(to_pet.normalized()) >= 0.52:
			prox_pet = true
	if (direct_pet != null and pet_pettable) or prox_pet:
		var pet: PetChaosEvent = direct_pet if direct_pet != null else _pet_event
		_hud.set_prompt(pet.pet_name, "[E / LMB] Pet & Give Treat! (+%d★)" % GameState.get_pet_treat_bonus(), Color(1.0, 0.72, 0.88))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_player.pulse_hand("pat")
			pet.pet_and_calm()
			_pet_bag_lock_cd = 0.80
		return

	# 6. Wall Telephone (Sorting Hotline 555-SORT)!
	if collider and collider.has_meta("wall_phone"):
		_hud.set_prompt("555-SORT Hotline", "[E] Call Shop", Color(1.0, 0.68, 0.88))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_shop()
		return

	# 7. Exit Door!
	if collider and collider.has_meta("exit_door"):
		_hud.set_prompt("Hallway Door", "[E] Save & Exit", Color(1.0, 0.94, 0.76))
		if Input.is_action_just_pressed("interact"):
			_save_and_exit_hallway()
		return

	# 8. Glass Candy Jar (on shelves or anywhere you moved it!)
	if current_jar != null:
		_handle_jar_interaction(current_jar)
		return

	# 9. Tactile Floor Candy, Pure Piles, Assorted Finger Pickup & Put-Down!
	var aimed_cid := _candy_mgr.find_aimed_loose_candy(ray_origin, ray_dir, 4.4)
	var aimed_bag: CandyBag = collider.get_meta("candy_bag") if (collider and collider.has_meta("candy_bag")) else null
	var focus_pos := _candy_mgr.c_pos[aimed_cid] if aimed_cid >= 0 else hit_pos

	# Glow highlight around the exact candy piece you're staring at!
	_candy_mgr.set_aimed_candy_highlight(aimed_cid)

	# Inspect floor pile around focus point when looking near floor!
	var pile_info: Dictionary = {}
	if focus_pos.y <= 0.45:
		pile_info = _candy_mgr.inspect_floor_pile(focus_pos)
		if int(pile_info.get("count", 0)) >= 2:
			_candy_mgr.update_pile_highlight(true, pile_info["center"], float(pile_info["radius"]), bool(pile_info["valid"]))

	var f_lim := GameState.get_finger_pull_limit()
	var s_lim := GameState.get_hand_scoop_capacity()
	var holding := _candy_mgr.bucket_total > 0
	var allow_bag_shake: bool = (not pet_zooming) and (_pet_bag_lock_cd <= 0.0)

	# Minimal, unobtrusive crosshair tooltip!
	if pile_info.get("valid", false):
		var pt: int = int(pile_info["type_idx"])
		var pinfo := CandyCatalog.get_by_index(pt)
		var pcnt: int = int(pile_info["count"])
		var hint := "[RMB / R] Scoop (%d/%d)" % [mini(pcnt, s_lim), s_lim] if not holding else "[R] Scoop (%d/%d)  •  [RMB] Drop" % [mini(pcnt, s_lim), s_lim]
		if aimed_drop_pad_rat_idx >= 0:
			hint += "  •  [E] Move Drop Spot"
		_hud.set_prompt("Pure %s Pile (%d)" % [pinfo["name"], pcnt], hint, Color(0.55, 1.0, 0.72))
	elif aimed_cid >= 0:
		var t_idx := _candy_mgr.c_type[aimed_cid]
		var info := CandyCatalog.get_by_index(t_idx)
		var sub := "[E] Shake Bag" if (aimed_bag != null and allow_bag_shake) else ("[E] Move Drop Spot" if aimed_drop_pad_rat_idx >= 0 else "")
		_hud.set_prompt(str(info["name"]), sub, info["color"].lightened(0.25))
	elif aimed_drop_pad_rat_idx >= 0:
		var rname := _decor.get_rat_name(aimed_drop_pad_rat_idx)
		_hud.set_prompt("%s's Drop Spot" % rname, "[E] Move Drop Spot  •  [F] Reset Front of Jars", Color(0.45, 0.96, 0.78))
		if not holding and Input.is_action_just_pressed("drop_candy"):
			_decor.reset_rat_drop_spot(aimed_drop_pad_rat_idx)
			_hud.show_toast("★ Reset %s's drop spot right in front of the Jars! ★" % rname, 2.4, CuteUI.GOLD_BORDER)
			return
	elif aimed_bag != null:
		if allow_bag_shake:
			_hud.set_prompt("Candy Bag", "[E] Shake", Color(1.0, 0.72, 0.25))
		else:
			_hud.set_prompt("Candy Bag", "Calm %s first!" % (_pet_event.pet_name if _pet_event else "Pet"), Color(1.0, 0.72, 0.86))
	else:
		_hud.set_prompt("")

	# Shake overflowing bag [E] (locked while a Chaos Pet is zooming so you never make the mess worse!)
	if aimed_bag != null and allow_bag_shake and Input.is_action_just_pressed("interact"):
		aimed_bag.shake_and_pour()

	# LEFT-CLICK (Tap or Hold): Eat Golden Bar OR Pick up candy (supports Lucky Shot <=3% & Selective Magnet Grab <=½ Scoop!)
	var sel_lim := GameState.get_selective_grab_limit()
	var eff_hand_cap := maxi(f_lim, sel_lim) if sel_lim > 0 else f_lim
	if Input.is_action_just_pressed("primary_action"):
		if _candy_mgr.try_collect_golden_near(focus_pos, 0.95):
			_player.play_eat_golden_bar()
			return
		if aimed_cid >= 0:
			var pflags: Dictionary = {}
			if _candy_mgr.pick_up_single_with_fingers(aimed_cid, pflags):
				_finger_pull_cd = 0.14
				_pickup_streak += 1
				SoundManager.play_pickup(_pickup_streak)
				_player.pulse_hand("pinch")
				if pflags.get("lucky_shot", false):
					var lt_idx: int = int(pflags.get("type_idx", 0))
					var lname: String = str(CandyCatalog.get_by_index(lt_idx).get("name", "Candy"))
					SoundManager.play_sfx("trinket_chime", 1.32, -4.0)
					_hud.show_toast("★ LUCKY SHOT! %s zipped straight into its jar! ★" % lname, 2.2, CuteUI.GOLD_BORDER)
			elif _candy_mgr.held_is_scooped:
				_hud.show_toast("Hands full from scoop! Pour into a Jar [LMB] or drop [RMB].", 2.0, CuteUI.PEACH_BORDER)
			elif _candy_mgr.bucket_total >= eff_hand_cap:
				_hud.show_toast("Fingers full (%d/%d) — press [T] to hold more!" % [_candy_mgr.bucket_total, eff_hand_cap], 2.0, CuteUI.PEACH_BORDER)
	elif Input.is_action_pressed("primary_action") and eff_hand_cap > 1 and _finger_pull_cd <= 0.0:
		if not _candy_mgr.held_is_scooped and _candy_mgr.bucket_total < eff_hand_cap:
			var filter_t := _candy_mgr.active_bucket_type if (sel_lim > 0 and _candy_mgr.active_bucket_type >= 0) else -1
			var pulled := _candy_mgr.pull_matching_to_fingers(focus_pos, filter_t, 1.05)
			if pulled > 0:
				_finger_pull_cd = 0.12
				_pickup_streak += 1
				SoundManager.play_pickup(_pickup_streak)
				_player.pulse_hand("pinch")

	# [R] EXPLICIT PURE-PILE SCOOP!
	if Input.is_action_just_pressed("scoop_pile"):
		_try_scoop_floor_pile(focus_pos)
		return

	# [F] EXPLICIT PUT-DOWN ONTO FLOOR!
	if Input.is_action_just_pressed("drop_candy") and holding:
		var dropped := _candy_mgr.place_held_candies(hit_pos)
		if dropped > 0:
			SoundManager.play_sfx("candy_drop", randf_range(0.92, 1.08), -4.0)
			_player.pulse_hand("drop")
		return

	# RIGHT-CLICK: Smart context — if holding candy -> put down active type into pile; if hands empty -> scoop pure pile!
	if Input.is_action_just_pressed("secondary_action"):
		if holding:
			var dropped := _candy_mgr.place_held_candies(hit_pos)
			if dropped > 0:
				SoundManager.play_sfx("candy_drop", randf_range(0.92, 1.08), -4.0)
				_player.pulse_hand("drop")
		else:
			_try_scoop_floor_pile(focus_pos)


func _try_scoop_floor_pile(center: Vector3) -> void:
	var res := _candy_mgr.scoop_pure_pile(center)
	if res > 0:
		SoundManager.play_sfx("hand_scoop", randf_range(0.96, 1.06), -2.0)
		_player.pulse_hand("scoop")
		var cname: String = CandyCatalog.get_by_index(_candy_mgr.active_bucket_type).get("name", "Candy")
		_hud.show_toast("Scooped %d %s!" % [res, cname], 1.8, CuteUI.MINT_BORDER)
	elif res == -1:
		_hud.show_toast("Mixed pile — separate candy types first to scoop!", 2.2, CuteUI.PEACH_BORDER)
	elif res == -2:
		_hud.show_toast("Pour or drop other candies before scooping a pure pile!", 2.0, CuteUI.PEACH_BORDER)
	else:
		var s_lim := GameState.get_hand_scoop_capacity()
		if _candy_mgr.bucket_total >= s_lim:
			_hud.show_toast("Hands full (%d/%d)!" % [_candy_mgr.bucket_total, s_lim], 1.8, CuteUI.PEACH_BORDER)
		else:
			_hud.show_toast("Group 2+ matching candies to scoop a pure pile!", 2.0, CuteUI.GOLD_BORDER)


func _handle_jar_interaction(jar: CandyJar) -> void:
	if jar.is_delivered:
		return

	if jar.is_sealed:
		var info := CandyCatalog.get_by_index(jar.assigned_type)
		_hud.set_prompt("Full %s Jar" % info["name"], "[E / LMB] Pick Up", Color(1.0, 0.90, 0.28))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_pick_up_jar(jar)
		return

	# Any empty or partially filled jar can be picked up & relocated with [E]!
	if Input.is_action_just_pressed("interact"):
		_pick_up_jar(jar)
		return

	if jar.assigned_type < 0:
		var act := _candy_mgr.get_active_bucket_type()
		if act >= 0:
			var info := CandyCatalog.get_by_index(act)
			var cnt_act: int = (_candy_mgr.bucket_by_type.get(act, []) as Array).size()
			_hud.set_prompt("Empty Jar", "[LMB] Pour %d %s  •  [E] Move" % [cnt_act, info["name"]], Color(1.0, 0.92, 0.45))
		else:
			_hud.set_prompt("Empty Jar", "[E] Move Jar", Color(0.92, 0.88, 0.96))
	else:
		var info := CandyCatalog.get_by_index(jar.assigned_type)
		var held_matching: int = (_candy_mgr.bucket_by_type.get(jar.assigned_type, []) as Array).size()
		if held_matching > 0:
			_hud.set_prompt(
				"%s Jar (%d/%d)" % [info["name"], jar.filled_count, int(info["count"])],
				"[LMB] Pour %d  •  [E] Move" % held_matching,
				info["color"].lightened(0.25)
			)
		else:
			_hud.set_prompt(
				"%s Jar (%d/%d)" % [info["name"], jar.filled_count, int(info["count"])],
				"[E] Move Jar",
				Color(0.90, 0.85, 0.95)
			)

	if Input.is_action_pressed("primary_action") and _deposit_cd <= 0.0:
		var res := _candy_mgr.deposit_into_jar(jar, 24)
		if res > 0:
			_deposit_cd = 0.14
			_player.pulse_hand("drop")
		elif res == -2:
			_deposit_cd = 0.5
			_hud.show_toast("That candy already has a sparkling Jar!", 2.2, CuteUI.PEACH_BORDER)


func _handle_delivery_window_interaction() -> void:
	if _on_porch:
		_hud.set_prompt("Bedroom Window", "[E] Climb Back Inside", Color(0.86, 0.92, 1.0))
		if Input.is_action_just_pressed("interact"):
			_on_porch = false
			_player.is_prone = false
			_player.global_position = Vector3(-6.05, 0.12, 0.20)
			_player.rotation_degrees.y = -90.0
			SoundManager.play_sfx("door_open", 1.10, -5.0)
		return

	if _delivery_window.has_trinket_waiting():
		var tname: String = str(_delivery_window.pending_trinket.get("name", "Trinket"))
		_hud.set_prompt("★ %s ★" % tname, "[E / LMB] Take Trinket", Color(1.0, 0.90, 0.30))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_delivery_window.collect_trinket_from_sill()
	elif _carried_jar != null:
		if not _carried_jar.is_sealed:
			_hud.set_prompt("Delivery Window", "Fill jar to 100%% first  •  [RMB] Return", Color(1.0, 0.78, 0.65))
			if Input.is_action_just_pressed("secondary_action"):
				_put_down_carried_jar()
		elif _delivery_window.can_accept_jar():
			var cinfo := CandyCatalog.get_by_index(_carried_jar.assigned_type)
			_hud.set_prompt("Delivery Window", "[E / LMB] Deliver Full %s Jar" % cinfo["name"], Color(1.0, 0.92, 0.35))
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
			_hud.set_prompt("Delivery Window", "Trick-or-treater busy...", Color(0.85, 0.90, 1.0))
	elif _delivery_window.window_climb_unlocked:
		_hud.set_prompt("Open Window", "[E] Climb Through Window", Color(0.84, 0.90, 1.0))
		if Input.is_action_just_pressed("interact"):
			_on_porch = true
			_player.is_prone = false
			# Place Alice squarely on the rainy wooden porch facing West (-X), so the 2nd Polaroid sits to her LEFT (+Z)!
			_player.global_position = Vector3(-8.45, 0.08, 0.20)
			_player.rotation_degrees.y = 90.0
			SoundManager.play_sfx("door_open", 0.88, -4.0)
	else:
		_hud.set_prompt("Delivery Window", "Bring a 100%% full jar here!", Color(0.80, 0.90, 1.0))


func _open_porch_photo_overlay() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	GameState.record_photo_discovered("halloween_window_polaroid")
	SoundManager.abrupt_stop_music()
	SoundManager.play_sfx("paper_rustle", 0.68, -5.0)
	if _porch_photo_overlay != null and is_instance_valid(_porch_photo_overlay):
		_porch_photo_overlay.queue_free()
	_porch_photo_overlay = CanvasLayer.new()
	_porch_photo_overlay.layer = 30
	add_child(_porch_photo_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.01, 0.04, 0.92)
	_porch_photo_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_porch_photo_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var tr := TextureRect.new()
	if ResourceLoader.exists("res://assets/textures/props/halloween_window_photo.png"):
		tr.texture = load("res://assets/textures/props/halloween_window_photo.png")
	tr.custom_minimum_size = Vector2(360, 480)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(tr)

	var cap := Label.new()
	cap.text = "...When was this taken? That's my bed."
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(cap, 15, Color(0.82, 0.78, 0.86))
	vbox.add_child(cap)

	var close_btn := Button.new()
	close_btn.text = "Put Photo Back Down"
	close_btn.custom_minimum_size = Vector2(220, 42)
	CuteUI.style_jelly_button(close_btn, Color(0.22, 0.14, 0.26), Color(0.58, 0.30, 0.44), 14, false, 16)
	close_btn.pressed.connect(func():
		if _porch_photo_overlay != null and is_instance_valid(_porch_photo_overlay):
			_porch_photo_overlay.queue_free()
			_porch_photo_overlay = null
		_ui_open = false
		_player.input_locked = false
		_player.set_mouse_captured(true)
		SoundManager.fade_in_music(2.8)
	)
	var btn_c := CenterContainer.new()
	btn_c.add_child(close_btn)
	vbox.add_child(btn_c)


func _pick_up_jar(jar: CandyJar) -> void:
	_carried_jar = jar
	_carried_jar_prev_pos = jar.position
	_carried_jar_prev_rot_y = jar.rotation.y
	jar.set_carried(true)
	_candy_mgr.set_jar_candies_visible(jar.jar_index, false)

	var col := Color(0.95, 0.95, 1.0)
	var fill_ratio := 0.0
	if jar.assigned_type >= 0:
		var info := CandyCatalog.get_by_index(jar.assigned_type)
		col = info.get("color", Color.ORANGE)
		var target := maxi(1, int(info.get("count", 1)))
		fill_ratio = clampf(float(jar.filled_count) / float(target), 0.0, 1.0)
	_player.set_carried_jar_visual(true, col, fill_ratio, jar.is_sealed, jar.assigned_type)
	SoundManager.play_sfx("jar_clink", 0.85, -3.0)


func _place_carried_jar_at(world_pos: Vector3) -> void:
	if _carried_jar == null:
		return
	_carried_jar.position = world_pos
	# Face the jar label smoothly toward the player so its candy icon is always easy to read!
	var to_player := _player.position - world_pos
	if Vector2(to_player.x, to_player.z).length_squared() > 0.001:
		_carried_jar.rotation.y = atan2(to_player.x, to_player.z)
	_carried_jar.set_carried(false)
	_candy_mgr.set_jar_candies_visible(_carried_jar.jar_index, true)
	_carried_jar = null
	_player.set_carried_jar_visual(false)
	if _jar_place_ring:
		_jar_place_ring.visible = false
	SoundManager.play_sfx("jar_clink", 0.80, -3.5)
	_save_room_progress()


func _put_down_carried_jar() -> void:
	if _carried_jar == null:
		return
	_carried_jar.position = _carried_jar_prev_pos
	_carried_jar.rotation.y = _carried_jar_prev_rot_y
	_carried_jar.set_carried(false)
	_candy_mgr.set_jar_candies_visible(_carried_jar.jar_index, true)
	_carried_jar = null
	_player.set_carried_jar_visual(false)
	if _jar_place_ring:
		_jar_place_ring.visible = false
	SoundManager.play_sfx("jar_clink", 0.78, -4.0)


func _on_bag_shaken(bag: CandyBag) -> void:
	var poured := _candy_mgr.pour_from_bag(bag)
	if poured > 0:
		_hud.show_toast("WHOOSH! Spilled %d candies out onto your bedroom floor!" % poured, 2.2, Color(1.0, 0.65, 0.18))
	else:
		_hud.show_toast("This bag is empty!", 2.0)


func _on_candy_jarred(_type_idx: int, _jar: CandyJar) -> void:
	# Steady Sugar Cubes earning (doubled during Golden Sugar Rush!)
	var rush_mult := GameState.get_sugar_cube_mult()
	GameState.add_coins(4 * rush_mult)
	if _jar_sfx_cd <= 0.0:
		_jar_sfx_cd = 0.055
		SoundManager.play_candy_jar_drop()
	_refresh_progress_hud()

	if not _victory_celebrated and GameState.halloween_sorted >= _candy_mgr.total_candies:
		_victory_celebrated = true
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		_hud.show_toast("★ ALL 10,000 CANDIES SORTED! Deliver sealed jars at the Left Window! ★", 6.0, CuteUI.GOLD_BORDER)
		_save_room_progress()


func _on_jar_sealed(_jar: CandyJar, type_idx: int) -> void:
	var info := CandyCatalog.get_by_index(type_idx)
	GameState.add_coins(400)
	SoundManager.play_sfx("set_complete", 1.0, -1.0)
	_hud.show_toast("★ %s Jar Sealed! (+400 Sugar Cubes) Deliver at Left Window! ★" % info["name"], 4.0, CuteUI.GOLD_BORDER)
	_refresh_progress_hud()
	_save_room_progress()


func _on_delivery_started(_type_idx: int, kid_name: String, _quote: String) -> void:
	_hud.show_toast("%s spotted their candy jar at the window!" % kid_name, 2.8, CuteUI.SKY_BORDER)


func _on_trinket_left(trinket: Dictionary) -> void:
	_hud.show_toast("★ %s left a %s on the sill! [E] ★" % [trinket.get("kid", "Kid"), trinket.get("name", "Trinket")], 4.0, CuteUI.GOLD_BORDER)


func _on_trinket_picked_up(trinket: Dictionary) -> void:
	GameState.collect_trinket(str(trinket.get("id", "")))
	GameState.add_coins(250)
	_hud.show_toast("★ %s added to Binder! (+250 Sugar Cubes) ★" % trinket.get("name", "Trinket"), 3.6, CuteUI.MINT_BORDER)
	_refresh_progress_hud()


func _on_rat_moved_candy(candy_name: String) -> void:
	_hud.show_toast("Squeak! A rat dragged a %s ([E] to hire!)" % candy_name, 2.0, CuteUI.LAVENDER_BORDER)


func _on_rat_hired(_rat_idx: int, _rat_name: String) -> void:
	_refresh_progress_hud()


func _on_golden_found(total_found: int) -> void:
	_hud.show_toast("⚡ GOLDEN BAR (%d/8)! +500 Sugar Cubes + 45s 2× SUGAR RUSH! ⚡" % total_found, 4.2, CuteUI.GOLD_BORDER)
	_hud.set_golden_rush(GameState.golden_rush_timer)
	_refresh_progress_hud()
	_save_room_progress()


func _on_pet_arrived(pname: String, is_dog: bool) -> void:
	if _pet_event and _pet_event.is_distracted_by_toy():
		var msg := "♥ %s spotted the Stuffed Goose and ran straight to play! ♥" if is_dog else "♥ %s spotted the Cat Tree and hopped right over! ♥"
		_hud.show_toast(msg % pname, 3.4, CuteUI.MINT_BORDER)
	else:
		var action := "WOOF! %s has the zoomies! [E] Pet" if is_dog else "MEOW! %s is batting candy! [E] Pet"
		_hud.show_toast(action % pname, 3.4, CuteUI.PINK_BORDER)


func _on_pet_calmed(pname: String, bonus: int) -> void:
	_hud.show_toast("♥ Calmed %s! (+%d Sugar Cubes) ♥" % [pname, bonus], 2.6, CuteUI.MINT_BORDER)


func _on_pet_left(pname: String) -> void:
	_hud.show_toast("%s trotted back out!" % pname, 2.2, CuteUI.SKY_BORDER)


func _on_upgrades_changed() -> void:
	_sync_pet_distraction_props()
	_refresh_bucket_ui()
	_refresh_progress_hud()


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
	if sealed_cnt >= CandyCatalog.get_variety_count() and not GameState.completed_rooms.has("halloween"):
		var unlocked := GameState.complete_room("halloween")
		if unlocked != "":
			_hud.show_toast("★ ROOM COMPLETE! Permanently unlocked '%s' in Alice's Bedroom Closet! ★" % unlocked, 5.5)
	GameState.check_progress_badges()
	_hud.set_progress(GameState.halloween_sorted, _candy_mgr.total_candies, sealed_cnt, GameState.golden_candies_found, GameState.trinkets_collected.size())


func _refresh_bucket_ui() -> void:
	var sel_lim := GameState.get_selective_grab_limit()
	var non_scoop_cap := maxi(GameState.get_finger_pull_limit(), sel_lim) if sel_lim > 0 else GameState.get_finger_pull_limit()
	var cap := GameState.get_hand_scoop_capacity() if _candy_mgr.held_is_scooped else non_scoop_cap
	_hud.update_bucket(_candy_mgr.bucket_by_type, _candy_mgr.bucket_total, cap, _candy_mgr.active_bucket_type)
	_player.update_held_candy_visual(_candy_mgr.active_bucket_type, _candy_mgr.bucket_total, _candy_mgr.held_is_scooped, _candy_mgr.bucket_by_type)

	# QOL: Sparkle EVERY jar that already holds any candy type currently in your mixed hand!
	for jar in _jars:
		var matches_held := false
		if jar.assigned_type >= 0 and _candy_mgr.bucket_by_type.has(jar.assigned_type):
			if not (_candy_mgr.bucket_by_type[jar.assigned_type] as Array).is_empty():
				matches_held = true
		jar.set_matching_highlight(matches_held)
