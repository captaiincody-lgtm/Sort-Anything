class_name AquariumRoomController
extends Node3D

## Room 3: THE GRAND MERMAID AQUARIUM GALLERY!
##  - Spacious, open central sea-marble gallery hall decorated with sculpted Mermaid Statues,
##    Giant Mother-of-Pearl Clamshells, Golden Seashell Wall Sconces, and Mermaid Crest Medallions!
##  - Panoramic 2.5-Story Giant Main Aquarium (~8.15m tall x 15.2m wide) spanning the North back wall,
##    with realistic 3D rolling wavy water, caustic sandbed, 14 rising bubble columns, towering kelp & coral reefs!
##  - Twin Exterior & Interior Climbable Ladders + automatic top-rim vaulting so Alice climbs up easily,
##    dives in with a delightful multi-ring water splash, swims with her full-body breaststroke animation,
##    climbs out effortlessly (never gets stuck!), and drips water droplets for ~5 seconds after exiting!
##  - 10 sculpted, painted 3D fish species (500 fish total) with S-wave tail undulation & 3D Boids schooling AI,
##    sorted into 10 crystal-clear wavy-water Wall Exhibit Aquariums + Doubloon Bait & Dive Shop ([T] / [E])!

signal exit_to_hallway_requested()

# 2.5-Story Panoramic Back-Wall Main Aquarium bounds (North end of the grand 22m x 22m x 10.6m hall!)
const TANK_MIN_X := -7.60
const TANK_MAX_X :=  7.60
const TANK_MIN_Z := -10.45
const TANK_MAX_Z := -4.25
const TANK_FLOOR_Y := 0.22
const TANK_WATER_Y := 7.82
const TANK_WALL_TOP_Y := 8.16

const WATER_SHADER_PATH := "res://assets/shaders/aquarium_water.gdshader"
const CAUSTICS_SHADER_PATH := "res://assets/shaders/aquarium_caustics.gdshader"
const FISH_SHADER_PATH := "res://assets/shaders/fish_swim.gdshader"
const FISH_MULTI_SHADER_PATH := "res://assets/shaders/fish_swim_multi.gdshader"
const FISH_SCALE := 1.08          # schooling fish size (each fish varies ±16%)
const FISH_PER_SCHOOL := 10       # each species swims as a few small schools
const SEP_CELL := 0.8             # spatial-grid cell for separation lookups
const SEP_RADIUS := 0.72          # personal space between fish
const FISH_SHY_RADIUS := 1.15     # fish ease away from Alice's head when she swims close
const EXHIBIT_VISIBLE_MAX := 12   # fish actually drawn per wall exhibit (the count still goes to 50)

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
var _splash_droplets: CPUParticles3D
var _splash_foam: CPUParticles3D
var _active_ripples: Array[Dictionary] = []
var _alice_drip_particles: CPUParticles3D
var _view_drip_particles: CPUParticles3D
var _alice_drip_timer: float = 0.0
var _drip_sfx_cd: float = 0.0
var _was_in_water: bool = false
var _bubble_sfx_cd: float = 2.6
var _ladder_zones: Array[Dictionary] = []
var _pearl_nodes: Array[Node3D] = []

var _fish_shader: Shader = null
var _fish_multi_shader: Shader = null
var _fish_list: Array[Dictionary] = []
# Hot per-fish state for the big tank lives in packed arrays (indexed like _fish_list).
var _f_pos := PackedVector3Array()
var _f_vel := PackedVector3Array()
var _f_rot := PackedVector3Array()
var _f_sep := PackedVector3Array()
var _fish_schools: Array[Dictionary] = []
var _species_mm: Array[Dictionary] = []
var _grid_head := PackedInt32Array()
var _grid_next := PackedInt32Array()
var _fish_frame := 0
var _exhibit_tanks: Array[Dictionary] = []
var _active_pellets: Array[Dictionary] = []
var _caught_fish: Array[int] = []
var _selected_pellet_idx: int = 0

var _is_paused: bool = false
var _ui_open: bool = false
var _room_completed_triggered: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 20260704
	if ResourceLoader.exists(FISH_SHADER_PATH):
		_fish_shader = load(FISH_SHADER_PATH)
	if ResourceLoader.exists(FISH_MULTI_SHADER_PATH):
		_fish_multi_shader = load(FISH_MULTI_SHADER_PATH)
	SoundManager.play_music("hallway")
	_setup_environment()
	_build_grand_mermaid_gallery_hall()
	_build_giant_back_wall_aquarium_and_ladders()
	_build_ten_crystal_exhibit_aquariums()
	_restore_saved_state()
	_spawn_schooling_fish()
	_setup_player()
	_setup_net_splash_and_drip_fx()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.doubloons_changed.connect(func(_d): _update_hud_counters(); if _phone != null: _phone.refresh_badge())
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	_sync_pixel_shader()
	_on_upgrades_changed()
	_update_hud_counters()
	_show_toast("Welcome to the Mermaid Aquarium Gallery! Climb either side ladder to dive into the 2.5-story reef! [LMB] Net • [RMB] Pellets • [T] Phone Shop", 5.8)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.16, 0.26)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.74, 0.93, 1.0)
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.12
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


func _make_water_shader_mat(is_surface: bool, half_extents: Vector2, wave_h: float = 0.075, shallow_a: float = 0.20, deep_a: float = 0.34) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	if ResourceLoader.exists(WATER_SHADER_PATH):
		sm.shader = load(WATER_SHADER_PATH)
	sm.set_shader_parameter("is_surface_plane", 1.0 if is_surface else 0.0)
	sm.set_shader_parameter("tank_half_extents", half_extents)
	sm.set_shader_parameter("wave_height", wave_h)
	sm.set_shader_parameter("shallow_color", Color(0.58, 0.90, 1.0, shallow_a))
	sm.set_shader_parameter("deep_color", Color(0.16, 0.58, 0.88, deep_a))
	return sm


func _make_caustic_sand_mat(strength: float = 0.48) -> Material:
	if ResourceLoader.exists(CAUSTICS_SHADER_PATH):
		var sm := ShaderMaterial.new()
		sm.shader = load(CAUSTICS_SHADER_PATH)
		sm.set_shader_parameter("caustic_strength", strength)
		return sm
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.86, 0.80, 0.62)
	return fallback


func _build_grand_mermaid_gallery_hall() -> void:
	# Sea-marble polished gallery floor (completely open & airy across the middle!)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.16, 0.25, 0.33)
	floor_mat.roughness = 0.30
	floor_mat.metallic = 0.08

	var inlay_mat := StandardMaterial3D.new()
	inlay_mat.albedo_color = Color(0.24, 0.44, 0.54)
	inlay_mat.roughness = 0.24
	inlay_mat.metallic = 0.18

	var gold_trim := StandardMaterial3D.new()
	gold_trim.albedo_color = Color(0.92, 0.76, 0.44)
	gold_trim.roughness = 0.26
	gold_trim.metallic = 0.78

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.09, 0.19, 0.29)
	wall_mat.roughness = 0.68

	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.06, 0.13, 0.22)
	ceil_mat.roughness = 0.82

	# Grand 22.0m x 22.0m x 10.6m Vaulted Ocean Hall!
	_make_static_box(Vector3(22.4, 0.24, 22.4), Vector3(0.0, -0.12, 0.0), floor_mat)
	_make_static_box(Vector3(22.4, 0.24, 22.4), Vector3(0.0, 10.72, 0.0), ceil_mat)
	_make_static_box(Vector3(22.4, 10.8, 0.24), Vector3(0.0, 5.35, -11.0), wall_mat) # North back wall
	_make_static_box(Vector3(22.4, 10.8, 0.24), Vector3(0.0, 5.35,  11.0), wall_mat) # South entrance wall
	_make_static_box(Vector3(0.24, 10.8, 22.4), Vector3(-11.0, 5.35, 0.0), wall_mat) # West exhibit wall
	_make_static_box(Vector3(0.24, 10.8, 22.4), Vector3( 11.0, 5.35, 0.0), wall_mat) # East exhibit wall

	# Flush sea-pearl & gold compass floor inlay in the wide-open central promenade (0 height step -> completely unobstructed walking!)
	var center_disc := MeshInstance3D.new()
	var cd_cyl := CylinderMesh.new()
	cd_cyl.top_radius = 3.2
	cd_cyl.bottom_radius = 3.2
	cd_cyl.height = 0.012
	cd_cyl.material = inlay_mat
	center_disc.mesh = cd_cyl
	center_disc.position = Vector3(0.0, 0.006, 2.8)
	add_child(center_disc)

	var center_ring := MeshInstance3D.new()
	var cr_tor := TorusMesh.new()
	cr_tor.inner_radius = 3.14
	cr_tor.outer_radius = 3.28
	cr_tor.material = gold_trim
	center_ring.mesh = cr_tor
	center_ring.position = Vector3(0.0, 0.008, 2.8)
	add_child(center_ring)

	# Glowing sunlit ocean skylights across the high 10.6m ceiling + vaulted ribs
	var sky_mat := StandardMaterial3D.new()
	sky_mat.albedo_color = Color(0.52, 0.92, 1.0)
	sky_mat.emission_enabled = true
	sky_mat.emission = Color(0.38, 0.84, 0.98)
	sky_mat.emission_energy_multiplier = 1.6
	for sz in [-7.2, -1.5, 4.5]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(21.6, 0.28, 0.42)
		bm.material = inlay_mat
		beam.mesh = bm
		beam.position = Vector3(0.0, 10.45, sz)
		add_child(beam)

	for sx in [-4.8, 0.0, 4.8]:
		for sz in [-1.5, 4.5]:
			var sp := MeshInstance3D.new()
			var spm := BoxMesh.new()
			spm.size = Vector3(3.2, 0.06, 3.6)
			spm.material = sky_mat
			sp.mesh = spm
			sp.position = Vector3(sx, 10.56, sz)
			add_child(sp)

			var ol := OmniLight3D.new()
			ol.position = Vector3(sx, 9.6, sz)
			ol.light_color = Color(0.72, 0.95, 1.0)
			ol.light_energy = 2.1
			ol.omni_range = 16.5
			add_child(ol)

	# --- MERMAID-THEMED GALLERY DECORATIONS (framing the perimeter so the middle stays wide open!) ---
	# 1. Twin Sculpted Mermaid Statues flanking the grand view of the 2.5-story tank & entrance colonnade!
	for mspec in [
		[Vector3(-6.4, 0.0, 8.6),  28.0],
		[Vector3( 6.4, 0.0, 8.6), -28.0],
		[Vector3(-9.3, 0.0, -3.1), 55.0],
		[Vector3( 9.3, 0.0, -3.1), -55.0],
	]:
		var st_pos: Vector3 = mspec[0]
		var st_rot: float = float(mspec[1])
		var st_body := StaticBody3D.new()
		st_body.collision_layer = 1
		st_body.position = st_pos
		st_body.rotation_degrees.y = st_rot
		var scol := CollisionShape3D.new()
		var scyl := CylinderShape3D.new()
		scyl.radius = 0.56
		scyl.height = 1.85
		scol.shape = scyl
		scol.position = Vector3(0.0, 0.92, 0.0)
		st_body.add_child(scol)
		var st_mesh := AssetHelper.instantiate_glb("res://assets/models/aquarium/mermaid_statue.glb", Vector3(1.18, 1.18, 1.18))
		st_body.add_child(st_mesh)
		add_child(st_body)

		var pl := OmniLight3D.new()
		pl.position = st_pos + Vector3(0.0, 1.95, 0.0)
		pl.light_color = Color(0.78, 0.92, 1.0)
		pl.light_energy = 1.05
		pl.omni_range = 4.8
		add_child(pl)

	# 2. Giant Mother-of-Pearl Clamshells with levitating pearls tucked neatly into corners & alcoves!
	for cspec in [
		[Vector3(-9.5, 0.0, 9.4), 135.0],
		[Vector3( 9.5, 0.0, 9.4), -135.0],
	]:
		var clam := AssetHelper.instantiate_glb("res://assets/models/aquarium/giant_pearl_clam.glb", Vector3(1.15, 1.15, 1.15))
		clam.position = cspec[0]
		clam.rotation_degrees.y = float(cspec[1])
		add_child(clam)
		_pearl_nodes.append(clam)
		_spawn_bubble_emitter((cspec[0] as Vector3) + Vector3(0.0, 0.35, 0.0), 10, 0.14, 1.4)

	# 3. Golden Seashell Wall Sconces casting warm-aqua mermaid ambiance around the gallery walls!
	var sconce_spots := [
		[Vector3(-10.85, 3.35, -1.6),  90.0],
		[Vector3(-10.85, 3.35,  3.6),  90.0],
		[Vector3(-10.85, 3.35,  8.6),  90.0],
		[Vector3( 10.85, 3.35, -1.6), -90.0],
		[Vector3( 10.85, 3.35,  3.6), -90.0],
		[Vector3( 10.85, 3.35,  8.6), -90.0],
		[Vector3(-3.4,   3.35, 10.85), 180.0],
		[Vector3( 3.4,   3.35, 10.85), 180.0],
	]
	for ss in sconce_spots:
		var sc := AssetHelper.instantiate_glb("res://assets/models/aquarium/seashell_sconce.glb", Vector3(1.25, 1.25, 1.25))
		sc.position = ss[0]
		sc.rotation_degrees.y = float(ss[1])
		add_child(sc)
		var sl := OmniLight3D.new()
		sl.position = (ss[0] as Vector3) + Vector3(0.0, 0.18, 0.0).rotated(Vector3.UP, deg_to_rad(float(ss[1]))) + Vector3(0.0, 0.0, 0.25).rotated(Vector3.UP, deg_to_rad(float(ss[1])))
		sl.light_color = Color(1.0, 0.88, 0.78)
		sl.light_energy = 0.95
		sl.omni_range = 6.2
		add_child(sl)

	# 4. Mermaid-Tail & Starfish Medallion Crests crowning the 2.5-story Main Aquarium & South Entrance!
	var north_crest := AssetHelper.instantiate_glb("res://assets/models/aquarium/mermaid_arch_relief.glb", Vector3(1.65, 1.65, 1.65))
	north_crest.position = Vector3(0.0, 9.35, -4.18)
	add_child(north_crest)

	var south_crest := AssetHelper.instantiate_glb("res://assets/models/aquarium/mermaid_arch_relief.glb", Vector3(1.25, 1.25, 1.25))
	south_crest.position = Vector3(0.0, 4.15, 10.84)
	south_crest.rotation_degrees.y = 180.0
	add_child(south_crest)

	# Exit Hallway Door on South Wall
	var door := StaticBody3D.new()
	door.collision_layer = 1 | 4
	door.position = Vector3(0.0, 0.0, 10.78)
	door.rotation.y = PI
	door.set_meta("hallway_exit", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.6, 2.6, 0.38)
	dcol.shape = dbox
	dcol.position = Vector3(0.0, 1.3, 0.0)
	door.add_child(dcol)
	DoorDesign.mount(door, "aquarium_gallery", "BACK TO THE HALLWAY", "", Color("37deed"))
	add_child(door)

	# Doubloon Bait & Dive Shop Counter tucked neatly beside the South-East entrance!
	var wood_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.65)
	var shop_c := _make_static_box(Vector3(2.1, 0.98, 0.84), Vector3(3.45, 0.49, 9.75), wood_mat, 0.0, 1 | 4)
	shop_c.set_meta("aquarium_shop", true)
	var slbl := Label3D.new()
	slbl.text = "🪙 DOUBLOON BAIT & DIVE SHOP\n[E / T] Buy Species Fish Pellets & Dive Gear"
	slbl.position = Vector3(3.45, 1.56, 9.75)
	slbl.rotation_degrees.y = 180.0
	slbl.font_size = 20
	slbl.pixel_size = 0.0038
	slbl.modulate = Color(1.0, 0.90, 0.44)
	slbl.outline_modulate = Color(0.06, 0.14, 0.22)
	slbl.outline_size = 6
	slbl.shaded = false
	add_child(slbl)


func _spawn_bubble_emitter(pos: Vector3, amt: int = 28, radius: float = 0.18, life: float = 4.6, bubble_r: float = 0.034) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amt
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 11.0
	p.gravity = Vector3(0.0, 0.42, 0.0)
	p.initial_velocity_min = 0.55
	p.initial_velocity_max = 1.25
	var sm := SphereMesh.new()
	sm.radius = bubble_r
	sm.height = bubble_r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.86, 0.98, 1.0, 0.48)
	smat.roughness = 0.04
	smat.metallic = 0.15
	smat.emission_enabled = true
	smat.emission = Color(0.62, 0.94, 1.0)
	smat.emission_energy_multiplier = 0.65
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	p.mesh = sm
	add_child(p)


func _build_ladder_visual_and_zone(center_x: float, rung_z: float, y_bottom: float, y_top: float, climb_fwd: Vector3, label_text: String, zone_z_offset: float) -> void:
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.92, 0.78, 0.44)
	rail_mat.metallic = 0.82
	rail_mat.roughness = 0.24

	var glow_rung_mat := StandardMaterial3D.new()
	glow_rung_mat.albedo_color = Color(0.68, 0.96, 1.0)
	glow_rung_mat.metallic = 0.45
	glow_rung_mat.roughness = 0.20
	glow_rung_mat.emission_enabled = true
	glow_rung_mat.emission = Color(0.32, 0.88, 1.0)
	glow_rung_mat.emission_energy_multiplier = 0.85

	var h := y_top - y_bottom
	var ladder_root := Node3D.new()
	ladder_root.position = Vector3(center_x, y_bottom, rung_z)
	add_child(ladder_root)

	# Twin vertical brass rails + top curved grab loops!
	for sx in [-0.30, 0.30]:
		var rail := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = 0.028
		rc.bottom_radius = 0.028
		rc.height = h + 0.55
		rc.material = rail_mat
		rail.mesh = rc
		rail.position = Vector3(sx, (h + 0.55) * 0.5, 0.0)
		ladder_root.add_child(rail)

	# Illuminated anti-slip rungs every 0.30m!
	var n_rungs := int(floor(h / 0.30))
	for ri in range(1, n_rungs + 1):
		var ry := float(ri) * 0.30
		var rung := MeshInstance3D.new()
		var rgc := CylinderMesh.new()
		rgc.top_radius = 0.020
		rgc.bottom_radius = 0.020
		rgc.height = 0.60
		rgc.material = glow_rung_mat if (ri % 3 == 0) else rail_mat
		rung.mesh = rgc
		rung.rotation_degrees.z = 90.0
		rung.position = Vector3(0.0, ry, 0.0)
		ladder_root.add_child(rung)

	if label_text != "":
		var ll := Label3D.new()
		ll.text = label_text
		ll.position = Vector3(0.0, 2.05, zone_z_offset * 0.65)
		if zone_z_offset < 0.0:
			ll.rotation_degrees.y = 180.0
		ll.font_size = 19
		ll.pixel_size = 0.0038
		ll.modulate = Color(0.80, 0.98, 1.0)
		ll.outline_modulate = Color(0.04, 0.12, 0.20)
		ll.outline_size = 6
		ll.shaded = false
		ladder_root.add_child(ll)

	_ladder_zones.append({
		"x": center_x,
		"z": rung_z + zone_z_offset,
		"half_x": 0.75,
		"half_z": 0.72,
		"y_min": y_bottom - 0.1,
		"y_max": y_top + 0.22,
		"fwd": climb_fwd.normalized(),
	})


func _build_giant_back_wall_aquarium_and_ladders() -> void:
	"""Builds the monumental 2.5-Story (~8.16m tall x 15.2m wide x 6.2m deep) Main Aquarium along the North back wall,
	with clear subtly-blue wavy water, caustic sandbed, 2 exterior climbable ladders to the top diving catwalks,
	AND 2 interior lit exit ladders inside the tank!"""
	var cx := (TANK_MIN_X + TANK_MAX_X) * 0.5 # 0.0
	var cz := (TANK_MIN_Z + TANK_MAX_Z) * 0.5 # -7.35
	var tw := TANK_MAX_X - TANK_MIN_X         # 15.20m
	var td := TANK_MAX_Z - TANK_MIN_Z         # 6.20m
	var th := TANK_WALL_TOP_Y                 # 8.16m (~2.55 stories!)

	var sand_mat := _make_caustic_sand_mat(0.54)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.12, 0.30, 0.40)
	frame_mat.roughness = 0.30
	frame_mat.metallic = 0.52

	var gold_frame := StandardMaterial3D.new()
	gold_frame.albedo_color = Color(0.88, 0.74, 0.42)
	gold_frame.roughness = 0.26
	gold_frame.metallic = 0.78

	# Crystal-clear subtly-blue outer aquarium glass!
	var clear_glass := StandardMaterial3D.new()
	clear_glass.albedo_color = Color(0.56, 0.88, 0.99, 0.14)
	clear_glass.roughness = 0.04
	clear_glass.metallic = 0.08
	clear_glass.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	clear_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	# Base plinth & sunlit caustic sandbed floor inside the 2.5-story tank
	_make_static_box(Vector3(tw + 0.48, 0.22, td + 0.48), Vector3(cx, 0.11, cz), frame_mat)
	var sand_mi := MeshInstance3D.new()
	var spm := PlaneMesh.new()
	spm.size = Vector2(tw - 0.08, td - 0.08)
	spm.material = sand_mat
	sand_mi.mesh = spm
	sand_mi.position = Vector3(cx, TANK_FLOOR_Y + 0.01, cz)
	add_child(sand_mi)

	# 4 Structural Glass Walls (8.16m tall!)
	_make_static_box(Vector3(tw + 0.20, th, 0.14), Vector3(cx, th * 0.5, TANK_MIN_Z), clear_glass) # North
	_make_static_box(Vector3(tw + 0.20, th, 0.14), Vector3(cx, th * 0.5, TANK_MAX_Z), clear_glass) # South panoramic front!
	_make_static_box(Vector3(0.14, th, td + 0.20), Vector3(TANK_MIN_X, th * 0.5, cz), clear_glass) # West
	_make_static_box(Vector3(0.14, th, td + 0.20), Vector3(TANK_MAX_X, th * 0.5, cz), clear_glass) # East

	# Subtle architectural vertical sea-bronze mullions along the 2.5-story front window + top crown molding
	for mx in [TANK_MIN_X, -3.8, 0.0, 3.8, TANK_MAX_X]:
		var mul := MeshInstance3D.new()
		var mbm := BoxMesh.new()
		mbm.size = Vector3(0.16 if absf(mx) < 7.0 else 0.26, th + 0.10, 0.22)
		mbm.material = frame_mat
		mul.mesh = mbm
		mul.position = Vector3(mx, th * 0.5, TANK_MAX_Z)
		add_child(mul)
	_make_static_box(Vector3(tw + 0.42, 0.18, 0.28), Vector3(cx, th + 0.05, TANK_MAX_Z), gold_frame)

	# Subtly-blue shimmering vertical water volume sheen inside the front & side glass walls
	var front_water_wall := MeshInstance3D.new()
	var fwm := QuadMesh.new()
	fwm.size = Vector2(tw - 0.12, TANK_WATER_Y - TANK_FLOOR_Y)
	fwm.material = _make_water_shader_mat(false, Vector2(tw * 0.5, td * 0.5), 0.0, 0.11, 0.22)
	front_water_wall.mesh = fwm
	front_water_wall.position = Vector3(cx, (TANK_WATER_Y + TANK_FLOOR_Y) * 0.5, TANK_MAX_Z - 0.09)
	add_child(front_water_wall)

	# Realistic 3D Wavy Water Surface Plane at Y = TANK_WATER_Y (7.82m — 2.5 stories up!)
	var wsurf := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(tw - 0.14, td - 0.14)
	wpm.subdivide_width = 56
	wpm.subdivide_depth = 28
	wpm.material = _make_water_shader_mat(true, Vector2(tw * 0.5 - 0.07, td * 0.5 - 0.07), 0.085, 0.22, 0.38)
	wsurf.mesh = wpm
	wsurf.position = Vector3(cx, TANK_WATER_Y, cz)
	add_child(wsurf)

	# Deep Volumetric Aqua Interior Tank Lights (multi-story reef illumination!)
	for ly in [2.2, 5.2, 7.4]:
		for lx in [-4.6, 0.0, 4.6]:
			var tl := OmniLight3D.new()
			tl.position = Vector3(lx, ly, cz)
			tl.light_color = Color(0.46, 0.90, 1.0)
			tl.light_energy = 1.55
			tl.omni_range = 8.5
			add_child(tl)

	# --- TOP DIVING CATWALK DECKS & TWIN EXTERIOR + INTERIOR LADDERS (East & West sides!) ---
	# East & West Side Catwalks at Y = 8.16m + Diving Boards jutting out over the water!
	_make_static_box(Vector3(1.55, 0.16, td + 1.35), Vector3(TANK_MAX_X + 0.78, th, cz + 0.55), frame_mat)
	_make_static_box(Vector3(1.55, 0.16, td + 1.35), Vector3(TANK_MIN_X - 0.78, th, cz + 0.55), frame_mat)
	# Outer safety handrails on top catwalks (leaving inner tank side & ladder entry completely open!)
	_make_static_box(Vector3(0.10, 1.05, td + 0.4), Vector3(TANK_MAX_X + 1.48, th + 0.55, cz + 0.1), gold_frame)
	_make_static_box(Vector3(0.10, 1.05, td + 0.4), Vector3(TANK_MIN_X - 1.48, th + 0.55, cz + 0.1), gold_frame)
	# Twin springy Diving Boards extending 1.4m out over the crystal water!
	_make_static_box(Vector3(1.90, 0.12, 0.85), Vector3(TANK_MAX_X - 0.85, th + 0.06, -6.2), gold_frame)
	_make_static_box(Vector3(1.90, 0.12, 0.85), Vector3(TANK_MIN_X + 0.85, th + 0.06, -6.2), gold_frame)

	# 2 Exterior Climbable Ladders (East x=+8.38 & West x=-8.38, South face z=-3.55) to climb 2.5 stories onto the top catwalks!
	_build_ladder_visual_and_zone(TANK_MAX_X + 0.78, TANK_MAX_Z + 0.68, 0.0, th + 0.12, Vector3(0, 0, -1), "↑ CLIMB TO TOP\nDIVING DECK", 0.44)
	_build_ladder_visual_and_zone(TANK_MIN_X - 0.78, TANK_MAX_Z + 0.68, 0.0, th + 0.12, Vector3(0, 0, -1), "↑ CLIMB TO TOP\nDIVING DECK", 0.44)

	# 2 Interior Illuminated Exit Ladders INSIDE the tank (East & West side walls at z=-5.15) so Alice climbs right out onto the catwalks!
	_build_ladder_visual_and_zone(TANK_MAX_X - 0.14, -5.15, TANK_FLOOR_Y, th + 0.18, Vector3(1, 0, 0), "↑ EXIT LADDER", -0.02)
	# Adjust interior East/West ladder trigger zones inward along X so swimming up against the rungs catches smoothly!
	_ladder_zones[_ladder_zones.size() - 1]["x"] = TANK_MAX_X - 0.52
	_ladder_zones[_ladder_zones.size() - 1]["z"] = -5.15
	_ladder_zones[_ladder_zones.size() - 1]["half_x"] = 0.68
	_ladder_zones[_ladder_zones.size() - 1]["half_z"] = 0.78

	_build_ladder_visual_and_zone(TANK_MIN_X + 0.14, -5.15, TANK_FLOOR_Y, th + 0.18, Vector3(-1, 0, 0), "↑ EXIT LADDER", -0.02)
	_ladder_zones[_ladder_zones.size() - 1]["x"] = TANK_MIN_X + 0.52
	_ladder_zones[_ladder_zones.size() - 1]["z"] = -5.15
	_ladder_zones[_ladder_zones.size() - 1]["half_x"] = 0.68
	_ladder_zones[_ladder_zones.size() - 1]["half_z"] = 0.78

	# Rotate interior ladders to face inward (-X on East wall, +X on West wall)
	# (Note: _build_ladder_visual_and_zone placed rungs along X; let's also add a center-front underwater exit ladder at x=+5.6, z=TANK_MAX_Z-0.14!)
	_build_ladder_visual_and_zone(5.40, TANK_MAX_Z - 0.14, TANK_FLOOR_Y, th + 0.18, Vector3(0, 0, 1), "↑ CLIMB OUT\n[Space / W]", -0.44)

	# --- RICH MULTI-LEVEL REEF DECORATIONS & 14 BUBBLE STREAMS INSIDE THE 2.5-STORY TANK! ---
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.24, 0.28, 0.34)
	rock_mat.roughness = 0.88

	# Sculpted stepped reef rock ledges rising 2.0m - 4.6m high along the back wall so the 2.5-story verticality feels lush!
	for ledge in [
		[Vector3(3.6, 2.2, 2.2), Vector3(-4.8, 1.1, -9.1)],
		[Vector3(2.4, 4.2, 1.8), Vector3(-5.4, 2.1, -9.3)],
		[Vector3(4.0, 2.8, 2.2), Vector3( 4.6, 1.4, -9.0)],
		[Vector3(2.5, 4.8, 1.7), Vector3( 5.3, 2.4, -9.3)],
	]:
		_make_static_box(ledge[0], ledge[1], rock_mat)

	var chest1 := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_treasure_chest.glb", Vector3(1.55, 1.55, 1.55))
	chest1.position = Vector3(-2.6, TANK_FLOOR_Y, -6.8)
	chest1.rotation_degrees.y = 32.0
	add_child(chest1)
	_spawn_bubble_emitter(Vector3(-2.6, TANK_FLOOR_Y + 0.45, -6.8), 42, 0.22, 5.4, 0.038)

	var castle := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_sunken_castle.glb", Vector3(1.85, 1.95, 1.85))
	castle.position = Vector3(4.6, 2.80, -8.9)
	castle.rotation_degrees.y = -22.0
	add_child(castle)
	_spawn_bubble_emitter(Vector3(4.6, 3.45, -8.9), 30, 0.24, 3.8, 0.034)

	var reef_clam := AssetHelper.instantiate_glb("res://assets/models/aquarium/giant_pearl_clam.glb", Vector3(1.35, 1.35, 1.35))
	reef_clam.position = Vector3(-5.3, 4.20, -9.1)
	reef_clam.rotation_degrees.y = 18.0
	add_child(reef_clam)
	_pearl_nodes.append(reef_clam)
	_spawn_bubble_emitter(Vector3(-5.3, 4.55, -9.1), 28, 0.18, 3.2, 0.036)

	var arch := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_driftwood_arch.glb", Vector3(2.15, 2.15, 2.15))
	arch.position = Vector3(0.2, TANK_FLOOR_Y, -7.4)
	arch.rotation_degrees.y = 12.0
	add_child(arch)

	var helmet := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_diver_helmet.glb", Vector3(1.75, 1.75, 1.75))
	helmet.position = Vector3(2.8, TANK_FLOOR_Y, -5.8)
	helmet.rotation_degrees.y = -138.0
	add_child(helmet)
	_spawn_bubble_emitter(Vector3(2.8, TANK_FLOOR_Y + 0.35, -5.8), 28, 0.16, 5.2, 0.032)

	# Lush Coral Reefs across the sandbed AND elevated reef shelves!
	var coral_spots := [
		Vector3(-6.1, TANK_FLOOR_Y, -5.8), Vector3(-3.8, 2.20, -8.6),
		Vector3(-1.2, TANK_FLOOR_Y, -8.8), Vector3( 1.6, TANK_FLOOR_Y, -8.7),
		Vector3( 3.4, 2.80, -8.4),         Vector3( 6.1, TANK_FLOOR_Y, -6.2),
		Vector3(-0.9, TANK_FLOOR_Y, -5.5), Vector3( 4.4, TANK_FLOOR_Y, -6.6),
	]
	for cpos in coral_spots:
		var coral := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_coral_reef.glb", Vector3(1.55, 1.55, 1.55))
		coral.position = cpos
		coral.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		add_child(coral)

	# Towering Multi-Story Giant Kelp Forests rising 5–7m through the water!
	var kelp_spots := [
		Vector3(-6.8, TANK_FLOOR_Y, -9.5), Vector3(-6.6, TANK_FLOOR_Y, -7.2),
		Vector3(-2.4, TANK_FLOOR_Y, -9.6), Vector3( 0.0, TANK_FLOOR_Y, -9.6),
		Vector3( 2.4, TANK_FLOOR_Y, -9.5), Vector3( 6.7, TANK_FLOOR_Y, -9.4),
		Vector3( 6.6, TANK_FLOOR_Y, -7.4), Vector3(-4.2, TANK_FLOOR_Y, -5.6),
	]
	for kpos in kelp_spots:
		var h_scale := _rng.randf_range(2.6, 3.8)
		var kelp := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_kelp_cluster.glb", Vector3(1.6, h_scale, 1.6))
		kelp.position = kpos
		kelp.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		add_child(kelp)
		_spawn_bubble_emitter(kpos + Vector3(0.0, 0.35, 0.0), 22, 0.22, 5.2, 0.030)


func _build_ten_crystal_exhibit_aquariums() -> void:
	"""10 Illuminated Crystal-Clear Subtly-Blue Wall Exhibit Aquariums (5 West wall, 5 East wall)
	with wavy 3D water surface, caustic sandbed, mini coral & kelp decor, hood lighting, and rising micro-bubbles!"""
	_exhibit_tanks.clear()
	var cab_mat := StandardMaterial3D.new()
	cab_mat.albedo_color = Color(0.11, 0.20, 0.29)
	cab_mat.roughness = 0.45
	cab_mat.metallic = 0.22

	var gold_trim := StandardMaterial3D.new()
	gold_trim.albedo_color = Color(0.90, 0.76, 0.44)
	gold_trim.roughness = 0.26
	gold_trim.metallic = 0.76

	var ex_glass := StandardMaterial3D.new()
	ex_glass.albedo_color = Color(0.58, 0.90, 1.0, 0.16)
	ex_glass.roughness = 0.04
	ex_glass.metallic = 0.06
	ex_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var ex_water_surf_mat := _make_water_shader_mat(true, Vector2(0.86, 0.38), 0.022, 0.20, 0.34)
	var ex_sand_mat := _make_caustic_sand_mat(0.42)

	for i in range(AquariumCatalog.FISH_SPECIES.size()):
		var sp := AquariumCatalog.get_species(i)
		var is_west := (i < 5)
		var slot_i := i if is_west else (i - 5)
		var x_pos := -10.12 if is_west else 10.12
		var z_pos := -1.85 + float(slot_i) * 2.55
		var rot_y := 90.0 if is_west else -90.0

		var tank_root := StaticBody3D.new()
		tank_root.name = "ExhibitTank_%s" % str(sp["id"])
		tank_root.collision_layer = 1 | 4
		tank_root.position = Vector3(x_pos, 0.0, z_pos)
		tank_root.rotation_degrees.y = rot_y
		tank_root.set_meta("exhibit_tank", i)

		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.92, 2.15, 0.96)
		col.shape = bs
		col.position = Vector3(0.0, 1.075, 0.0)
		tank_root.add_child(col)

		# Sea-marble & gold trim cabinet stand + illuminated top hood
		var stand := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.92, 0.88, 0.90)
		sm.material = cab_mat
		stand.mesh = sm
		stand.position = Vector3(0.0, 0.44, 0.0)
		tank_root.add_child(stand)

		var trim_bar := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(1.96, 0.05, 0.94)
		tbm.material = gold_trim
		trim_bar.mesh = tbm
		trim_bar.position = Vector3(0.0, 0.89, 0.0)
		tank_root.add_child(trim_bar)

		var hood := MeshInstance3D.new()
		var hbm := BoxMesh.new()
		hbm.size = Vector3(1.94, 0.10, 0.92)
		hbm.material = cab_mat
		hood.mesh = hbm
		hood.position = Vector3(0.0, 2.12, 0.0)
		tank_root.add_child(hood)

		# Caustic sandbed floor inside exhibit tank
		var esand := MeshInstance3D.new()
		var epm := BoxMesh.new()
		epm.size = Vector3(1.78, 0.06, 0.78)
		epm.material = ex_sand_mat
		esand.mesh = epm
		esand.position = Vector3(0.0, 0.94, 0.0)
		tank_root.add_child(esand)

		# Mini coral & swaying kelp decor inside every exhibit aquarium!
		var mini_coral := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_coral_reef.glb", Vector3(0.36, 0.36, 0.36))
		mini_coral.position = Vector3(-0.48, 0.97, -0.14)
		mini_coral.rotation_degrees.y = float(i * 47)
		tank_root.add_child(mini_coral)

		var mini_kelp := AssetHelper.instantiate_glb("res://assets/models/aquarium/decor_kelp_cluster.glb", Vector3(0.38, 0.48, 0.38))
		mini_kelp.position = Vector3(0.54, 0.97, -0.16)
		tank_root.add_child(mini_kelp)

		# Wavy 3D subtly-blue water surface inside the exhibit tank!
		var ews := MeshInstance3D.new()
		var ewpm := PlaneMesh.new()
		ewpm.size = Vector2(1.76, 0.76)
		ewpm.subdivide_width = 16
		ewpm.subdivide_depth = 8
		ewpm.material = ex_water_surf_mat
		ews.mesh = ewpm
		ews.position = Vector3(0.0, 1.98, 0.0)
		tank_root.add_child(ews)

		# Crystal-clear subtly-blue outer glass enclosure
		var gbox := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(1.82, 1.16, 0.82)
		gm.material = ex_glass
		gbox.mesh = gm
		gbox.position = Vector3(0.0, 1.49, 0.0)
		tank_root.add_child(gbox)

		# Warm-aqua interior hood light & gentle aerator bubble stream!
		var elight := OmniLight3D.new()
		elight.position = Vector3(0.0, 1.95, 0.0)
		elight.light_color = Color(0.58, 0.93, 1.0)
		elight.light_energy = 0.82
		elight.omni_range = 2.6
		tank_root.add_child(elight)

		var ebub := CPUParticles3D.new()
		ebub.position = Vector3(0.56, 1.02, -0.14)
		ebub.amount = 10
		ebub.lifetime = 1.45
		ebub.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		ebub.emission_sphere_radius = 0.05
		ebub.direction = Vector3(0.0, 1.0, 0.0)
		ebub.spread = 8.0
		ebub.gravity = Vector3(0.0, 0.25, 0.0)
		ebub.initial_velocity_min = 0.28
		ebub.initial_velocity_max = 0.52
		var bsm := SphereMesh.new()
		bsm.radius = 0.014
		bsm.height = 0.028
		var bsmat := StandardMaterial3D.new()
		bsmat.albedo_color = Color(0.86, 0.98, 1.0, 0.52)
		bsmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bsm.material = bsmat
		ebub.mesh = bsm
		tank_root.add_child(ebub)

		# Species nameplate above hood (starts unclaimed until first fish is deposited!)
		var lbl := Label3D.new()
		lbl.text = "Empty Exhibit\nDeposit any fish!"
		lbl.position = Vector3(0.0, 2.40, 0.42)
		lbl.font_size = 20
		lbl.pixel_size = 0.0036
		lbl.modulate = Color(0.82, 0.94, 1.0)
		lbl.outline_modulate = Color(0.04, 0.10, 0.16)
		lbl.outline_size = 6
		lbl.shaded = false
		tank_root.add_child(lbl)

		var fish_holder := Node3D.new()
		fish_holder.position = Vector3(0.0, 1.48, 0.0)
		tank_root.add_child(fish_holder)
		add_child(tank_root)

		_exhibit_tanks.append({
			"species_idx": -1,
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
			for _k in range(int(et["count"])):
				_spawn_exhibit_swimmer(et)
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


func _spawn_exhibit_swimmer(et: Dictionary) -> void:
	if (et["swimmers"] as Array).size() >= EXHIBIT_VISIBLE_MAX:
		return # the little wall tank already looks full; the label tracks the real count
	var s_idx: int = int(et["species_idx"])
	var inst := _instantiate_animated_fish(s_idx, Vector3(0.76, 0.76, 0.76))
	var fn: Node3D = inst["node"]
	var species := AquariumCatalog.get_species(s_idx)
	if inst["mat"] != null:
		inst["mat"].set_shader_parameter("tint_shift", _fish_tint(et["swimmers"].size()))
	fn.position = Vector3(_rng.randf_range(-0.52, 0.52), _rng.randf_range(-0.22, 0.24), _rng.randf_range(-0.16, 0.16))
	(et["fish_holder"] as Node3D).add_child(fn)
	(et["swimmers"] as Array).append({
		"node": fn,
		"mat": inst["mat"],
		"beat": species["beat"],
		"sweep": species["sweep"],
		"phase": _rng.randf() * TAU,
		"orbit_t": _rng.randf() * TAU,
		"speed": _rng.randf_range(0.85, 1.25),
		"radius_x": _rng.randf_range(0.46, 0.64),
		"radius_z": _rng.randf_range(0.12, 0.22),
		"y_base": _rng.randf_range(-0.22, 0.22),
	})


func _fish_tint(slot: int) -> float:
	# Stable colour variation without consuming the seeded school RNG.
	return float((slot * 7) % 11 - 5) * 0.028


func _instantiate_animated_fish(s_idx: int, scale_vec: Vector3) -> Dictionary:
	var sp := AquariumCatalog.get_species(s_idx)
	var sid := str(sp["id"])
	var fn := AssetHelper.instantiate_glb(str(sp["glb"]), scale_vec)
	var smat: ShaderMaterial = null
	if _fish_shader != null:
		smat = ShaderMaterial.new()
		smat.shader = _fish_shader
		var tex_path := "res://assets/textures/aquarium/fish_%s.png" % sid
		if ResourceLoader.exists(tex_path):
			smat.set_shader_parameter("albedo_tex", load(tex_path))
		if sid == "neon_tetra":
			smat.set_shader_parameter("glow_boost", 0.55)
			smat.set_shader_parameter("glow_tint", Color(0.12, 0.96, 1.0))
		elif sid == "phantom_koi":
			smat.set_shader_parameter("glow_boost", 0.48)
			smat.set_shader_parameter("glow_tint", Color(0.76, 0.36, 1.0))
		_apply_fish_body_shader_only(fn, smat)
	return {"node": fn, "mat": smat}


func _apply_fish_body_shader_only(node: Node, smat: ShaderMaterial) -> void:
	# Keep the glossy eye domes rigid. The shader reads fin weights from the body atlas.
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if "Eyes" not in String(mi.name):
			mi.material_override = smat
	for c in node.get_children():
		_apply_fish_body_shader_only(c, smat)


func _spawn_schooling_fish() -> void:
	"""500 fish (50 per species) drawn as one MultiMesh per species, swimming in small schools."""
	_fish_list.clear()
	_fish_schools.clear()
	for sp_mm in _species_mm:
		for k in ["body", "eyes"]:
			if is_instance_valid(sp_mm[k]):
				(sp_mm[k] as Node).queue_free()
	_species_mm.clear()
	_f_pos = PackedVector3Array()
	_f_vel = PackedVector3Array()
	_f_rot = PackedVector3Array()
	_f_sep = PackedVector3Array()
	var lo := Vector3(TANK_MIN_X + 0.8, TANK_FLOOR_Y + 0.65, TANK_MIN_Z + 0.8)
	var hi := Vector3(TANK_MAX_X - 0.8, TANK_WATER_Y - 0.55, TANK_MAX_Z - 0.8)
	var tank_aabb := AABB(Vector3(TANK_MIN_X, TANK_FLOOR_Y, TANK_MIN_Z) - Vector3.ONE, Vector3(TANK_MAX_X - TANK_MIN_X, TANK_WATER_Y - TANK_FLOOR_Y, TANK_MAX_Z - TANK_MIN_Z) + Vector3.ONE * 2.0)
	for s_idx in range(AquariumCatalog.FISH_SPECIES.size()):
		var sp := AquariumCatalog.get_species(s_idx)
		var n_loose := _fish_remaining_for(s_idx)
		# Each species keeps a preferred depth band so the whole 7.8m water column is alive.
		var pref_y := lerpf(TANK_FLOOR_Y + 1.1, TANK_WATER_Y - 1.0, float(s_idx) / 9.0)
		var members := PackedInt32Array()
		var mm_entry := _build_species_multimesh(s_idx, n_loose, tank_aabb)
		var n_schools := maxi(1, int(ceil(float(n_loose) / float(FISH_PER_SCHOOL))))
		var first_school := _fish_schools.size()
		for _sc in range(n_schools):
			var anchor := Vector3(
				_rng.randf_range(lo.x + 0.8, hi.x - 0.8),
				clampf(pref_y + _rng.randf_range(-1.2, 1.2), lo.y, hi.y),
				_rng.randf_range(lo.z + 0.5, hi.z - 0.5)
			)
			_fish_schools.append({
				"species_idx": s_idx, "pref_y": pref_y, "goal": anchor,
				"goal_t": _rng.randf_range(0.5, 4.0), "center": anchor, "avg_vel": Vector3.ZERO, "n": 0,
			})
		for k in range(n_loose):
			var school := first_school + (k % n_schools)
			var anchor: Vector3 = _fish_schools[school]["goal"]
			var pos := (anchor + Vector3(_rng.randf_range(-1.1, 1.1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.8, 0.8))).clamp(lo, hi)
			var init_vel := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-1.0, 1.0)).normalized() * float(sp["speed"])
			var fi := _fish_list.size()
			_f_pos.append(pos)
			_f_vel.append(init_vel)
			_f_rot.append(Vector3(0.0, atan2(-init_vel.x, -init_vel.z), 0.0))
			_f_sep.append(Vector3.ZERO)
			members.append(fi)
			_fish_list.append({
				"species_idx": s_idx,
				"slot": k,
				"school": school,
				"caught": false,
				"scale": FISH_SCALE * _rng.randf_range(0.84, 1.16),
				"base_speed": float(sp["speed"]) * _rng.randf_range(0.90, 1.14),
				"offset": Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.7, 0.7)),
				"burst_t": _rng.randf_range(1.5, 5.0),
				"burst_mult": 1.0,
				"phase": _rng.randf() * 4.0 * PI,
				"beat": sp["beat"],
				"sweep": sp["sweep"],
				"tint": _fish_tint(k),
				"turn_bend": 0.0,
				"amp": 0.03,
			})
			# Cosmetic tail cadence must never alter the phase used for pellet steering.
			_fish_list[fi]["stroke"] = _fish_list[fi]["phase"]
		mm_entry["members"] = members
		_species_mm.append(mm_entry)
	_write_fish_buffers()


func _build_species_multimesh(s_idx: int, count: int, aabb: AABB) -> Dictionary:
	var sp := AquariumCatalog.get_species(s_idx)
	var sid := str(sp["id"])
	var src := AssetHelper.instantiate_glb(str(sp["glb"]))
	var body_mesh: Mesh = null
	var eyes_mesh: Mesh = null
	for mi_node in src.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_node as MeshInstance3D
		if mi.mesh == null:
			continue
		if "Eyes" in String(mi.name):
			# Bake the (nearest-filtered) surface materials into a copy, since a MultiMesh has no per-surface overrides.
			var em := mi.mesh.duplicate() as Mesh
			if em is ArrayMesh:
				for si in range(em.get_surface_count()):
					var m := mi.get_active_material(si)
					if m != null:
						(em as ArrayMesh).surface_set_material(si, m)
			eyes_mesh = em
		else:
			body_mesh = mi.mesh
	src.free()
	var entry := {"species_idx": s_idx, "body": null, "eyes": null, "buf": PackedFloat32Array()}
	if count <= 0:
		return entry
	var mat: ShaderMaterial = null
	if _fish_multi_shader != null:
		mat = ShaderMaterial.new()
		mat.shader = _fish_multi_shader
		var tex_path := "res://assets/textures/aquarium/fish_%s.png" % sid
		if ResourceLoader.exists(tex_path):
			mat.set_shader_parameter("albedo_tex", load(tex_path))
		if sid == "neon_tetra":
			mat.set_shader_parameter("glow_boost", 0.55)
			mat.set_shader_parameter("glow_tint", Color(0.12, 0.96, 1.0))
		elif sid == "phantom_koi":
			mat.set_shader_parameter("glow_boost", 0.48)
			mat.set_shader_parameter("glow_tint", Color(0.76, 0.36, 1.0))
	for part in ["body", "eyes"]:
		var mesh: Mesh = body_mesh if part == "body" else eyes_mesh
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true # same buffer layout for body & eyes, so one buffer feeds both
		mm.mesh = mesh
		mm.instance_count = count
		mm.custom_aabb = aabb
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "School_%s_%s" % [sid, part]
		mmi.multimesh = mm
		if part == "body" and mat != null:
			mmi.material_override = mat
		add_child(mmi)
		entry[part] = mmi
	var buf := PackedFloat32Array()
	buf.resize(count * 16)
	entry["buf"] = buf
	return entry


func _write_fish_buffers() -> void:
	"""Pack every loose fish's transform + swim state into its species MultiMesh buffer."""
	for entry in _species_mm:
		if entry["body"] == null:
			continue
		var buf: PackedFloat32Array = entry["buf"]
		var members: PackedInt32Array = entry["members"]
		for k in range(members.size()):
			var fi := members[k]
			var f: Dictionary = _fish_list[fi]
			var o := k * 16
			if bool(f["caught"]):
				for z in range(16):
					buf[o + z] = 0.0
				continue
			var b := Basis.from_euler(_f_rot[fi]).scaled(Vector3.ONE * float(f["scale"]))
			var p := _f_pos[fi]
			buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = p.x
			buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = p.y
			buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = p.z
			buf[o + 12] = float(f["stroke"]); buf[o + 13] = float(f["amp"]); buf[o + 14] = float(f["turn_bend"]); buf[o + 15] = float(f["tint"])
		entry["buf"] = buf
		for part in ["body", "eyes"]:
			var mmi: MultiMeshInstance3D = entry[part]
			if mmi != null:
				RenderingServer.multimesh_set_buffer(mmi.multimesh.get_rid(), buf)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.initial_outfit = "mermaid_diver"
	_player.default_floor_surface = "stone"
	_player.position = Vector3(0.0, 0.1, 6.8)
	add_child(_player)


func _setup_net_splash_and_drip_fx() -> void:
	_net_vm = AssetHelper.instantiate_glb("res://assets/models/aquarium/aquarium_net.glb", Vector3(0.92, 0.92, 0.92))
	_net_vm.position = Vector3(0.30, -0.26, -0.52)
	_net_vm.rotation_degrees = Vector3(12.0, -14.0, 0.0)
	_player.camera.add_child(_net_vm)

	# 1. High Sparkling Droplet Crown on Diving In!
	_splash_droplets = CPUParticles3D.new()
	_splash_droplets.emitting = false
	_splash_droplets.one_shot = true
	_splash_droplets.amount = 68
	_splash_droplets.lifetime = 0.95
	_splash_droplets.explosiveness = 0.92
	_splash_droplets.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_splash_droplets.emission_ring_axis = Vector3.UP
	_splash_droplets.emission_ring_radius = 0.42
	_splash_droplets.emission_ring_inner_radius = 0.16
	_splash_droplets.emission_ring_height = 0.06
	_splash_droplets.direction = Vector3(0.0, 1.0, 0.0)
	_splash_droplets.spread = 48.0
	_splash_droplets.initial_velocity_min = 2.6
	_splash_droplets.initial_velocity_max = 6.2
	_splash_droplets.gravity = Vector3(0.0, -10.5, 0.0)
	var d_sm := SphereMesh.new()
	d_sm.radius = 0.042
	d_sm.height = 0.084
	var d_mat := StandardMaterial3D.new()
	d_mat.albedo_color = Color(0.82, 0.97, 1.0, 0.86)
	d_mat.roughness = 0.05
	d_mat.emission_enabled = true
	d_mat.emission = Color(0.55, 0.92, 1.0)
	d_mat.emission_energy_multiplier = 0.65
	d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	d_sm.material = d_mat
	_splash_droplets.mesh = d_sm
	add_child(_splash_droplets)

	# 2. Billowing White Sea-Foam Mist Burst on Splash!
	_splash_foam = CPUParticles3D.new()
	_splash_foam.emitting = false
	_splash_foam.one_shot = true
	_splash_foam.amount = 36
	_splash_foam.lifetime = 0.68
	_splash_foam.explosiveness = 0.88
	_splash_foam.direction = Vector3(0.0, 1.0, 0.0)
	_splash_foam.spread = 72.0
	_splash_foam.initial_velocity_min = 1.0
	_splash_foam.initial_velocity_max = 2.8
	_splash_foam.gravity = Vector3(0.0, -3.5, 0.0)
	var f_sm := SphereMesh.new()
	f_sm.radius = 0.085
	f_sm.height = 0.17
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.94, 0.99, 1.0, 0.58)
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_sm.material = f_mat
	_splash_foam.mesh = f_sm
	add_child(_splash_foam)

	# 3. ~5-Second Post-Swim Water Drip from Alice (world-space body droplets + subtle first-person edge droplets!)
	_alice_drip_particles = CPUParticles3D.new()
	_alice_drip_particles.name = "AlicePostSwimDrip"
	_alice_drip_particles.position = Vector3(0.0, 0.95, 0.0)
	_alice_drip_particles.emitting = false
	_alice_drip_particles.amount = 28
	_alice_drip_particles.lifetime = 0.72
	_alice_drip_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_alice_drip_particles.emission_ring_axis = Vector3.UP
	_alice_drip_particles.emission_ring_radius = 0.28
	_alice_drip_particles.emission_ring_inner_radius = 0.08
	_alice_drip_particles.emission_ring_height = 0.75
	_alice_drip_particles.direction = Vector3(0.0, -1.0, 0.0)
	_alice_drip_particles.spread = 14.0
	_alice_drip_particles.initial_velocity_min = 0.15
	_alice_drip_particles.initial_velocity_max = 0.45
	_alice_drip_particles.gravity = Vector3(0.0, -9.2, 0.0)
	var drip_mesh := SphereMesh.new()
	drip_mesh.radius = 0.015
	drip_mesh.height = 0.042 # Elongated teardrop water bead!
	var drip_mat := StandardMaterial3D.new()
	drip_mat.albedo_color = Color(0.76, 0.95, 1.0, 0.80)
	drip_mat.roughness = 0.04
	drip_mat.emission_enabled = true
	drip_mat.emission = Color(0.45, 0.88, 1.0)
	drip_mat.emission_energy_multiplier = 0.45
	drip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drip_mesh.material = drip_mat
	_alice_drip_particles.mesh = drip_mesh
	_player.add_child(_alice_drip_particles)

	# Subtle camera-peripheral hair/visor water beads so Alice sees herself dripping in 1st-person too!
	_view_drip_particles = CPUParticles3D.new()
	_view_drip_particles.position = Vector3(0.0, 0.18, -0.26)
	_view_drip_particles.emitting = false
	_view_drip_particles.amount = 10
	_view_drip_particles.lifetime = 0.55
	_view_drip_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_view_drip_particles.emission_box_extents = Vector3(0.24, 0.02, 0.04)
	_view_drip_particles.direction = Vector3(0.0, -1.0, 0.0)
	_view_drip_particles.spread = 8.0
	_view_drip_particles.initial_velocity_min = 0.25
	_view_drip_particles.initial_velocity_max = 0.55
	_view_drip_particles.gravity = Vector3(0.0, -4.8, 0.0)
	var vd_mesh := SphereMesh.new()
	vd_mesh.radius = 0.0045
	vd_mesh.height = 0.013
	vd_mesh.material = drip_mat
	_view_drip_particles.mesh = vd_mesh
	_player.camera.add_child(_view_drip_particles)


func _trigger_water_splash(world_xz: Vector3, impact_speed: float, entering: bool) -> void:
	var sp_pos := Vector3(
		clampf(world_xz.x, TANK_MIN_X + 0.35, TANK_MAX_X - 0.35),
		TANK_WATER_Y + 0.03,
		clampf(world_xz.z, TANK_MIN_Z + 0.35, TANK_MAX_Z - 0.35)
	)
	var boost := clampf(impact_speed / 5.5, 0.65, 1.85) if entering else 0.72
	_splash_droplets.position = sp_pos
	_splash_droplets.initial_velocity_min = 2.4 * boost
	_splash_droplets.initial_velocity_max = 5.8 * boost
	_splash_droplets.restart()
	_splash_droplets.emitting = true

	_splash_foam.position = sp_pos
	_splash_foam.restart()
	_splash_foam.emitting = true

	# Spawn 3 concentric expanding 3D water ripple rings across the water surface!
	var n_rings := 3 if entering else 2
	for ri in range(n_rings):
		var ring_mi := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.24
		tor.outer_radius = 0.31
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.86, 0.98, 1.0, 0.72)
		rmat.emission_enabled = true
		rmat.emission = Color(0.55, 0.94, 1.0)
		rmat.emission_energy_multiplier = 0.75
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tor.material = rmat
		ring_mi.mesh = tor
		ring_mi.position = sp_pos + Vector3(0.0, 0.02, 0.0)
		ring_mi.scale = Vector3(0.4, 0.25, 0.4)
		add_child(ring_mi)
		_active_ripples.append({
			"node": ring_mi,
			"mat": rmat,
			"delay": float(ri) * 0.14,
			"age": 0.0,
			"max_scale": (3.8 + float(ri) * 1.4) * boost,
		})

	SoundManager.play_sfx("water_splash_in" if entering else "water_splash_out", randf_range(0.94, 1.08), -1.5 if entering else -3.0)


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
	_underwater_tint.color = Color(0.06, 0.44, 0.68, 0.22)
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
	_save_room_state(false)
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
	var drop_pos := cam.global_position + (-cam.global_transform.basis.z) * 2.1
	drop_pos.x = clampf(drop_pos.x, TANK_MIN_X + 0.6, TANK_MAX_X - 0.6)
	drop_pos.z = clampf(drop_pos.z, TANK_MIN_Z + 0.6, TANK_MAX_Z - 0.6)
	drop_pos.y = clampf(drop_pos.y, TANK_FLOOR_Y + 0.45, TANK_WATER_Y - 0.20)

	var pmesh := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.065
	var pmat := StandardMaterial3D.new()
	var fcol: Color = sp["color"]
	pmat.albedo_color = fcol
	pmat.emission_enabled = true
	pmat.emission = fcol
	pmat.emission_energy_multiplier = 1.8
	sph.material = pmat
	pmesh.mesh = sph
	pmesh.position = drop_pos
	add_child(pmesh)

	SoundManager.play_sfx("pellet_plop", randf_range(0.92, 1.12), -3.0)
	_active_pellets.append({
		"species_idx": _selected_pellet_idx,
		"node": pmesh,
		"life": 15.0,
	})
	_show_toast("Tossed %s Pellet! Watch the whole school converge on it!" % str(sp["name"]), 2.3)
	_update_hud_counters()


func _swing_net() -> void:
	_net_swing_t = 1.0
	SoundManager.play_sfx("net_swoosh", randf_range(0.95, 1.12), -4.0)
	var cap := GameState.get_aquarium_basket_cap()
	if _caught_fish.size() >= cap:
		_show_toast("Net basket full (%d/%d)! Deposit fish into their wall Exhibit Aquariums!" % [_caught_fish.size(), cap], 2.2)
		return

	var cam := _player.camera
	var reach_center := cam.global_position + (-cam.global_transform.basis.z) * 1.65
	var rad := GameState.get_aquarium_net_radius() + 0.22
	var best_f: Dictionary = {}
	var best_d := rad
	var reach_local := global_transform.affine_inverse() * reach_center
	for fi in range(_fish_list.size()):
		var f: Dictionary = _fish_list[fi]
		if bool(f["caught"]):
			continue
		var d := _f_pos[fi].distance_to(reach_local)
		if d < best_d:
			best_d = d
			best_f = f
	if not best_f.is_empty():
		best_f["caught"] = true # its MultiMesh slot is zeroed on the next buffer write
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
	lbl.modulate = (sp["color"] as Color).lightened(0.30)
	lbl.text = "%s\n%d / %d" % [str(sp["name"]), int(et["count"]), AquariumCatalog.FISH_PER_SPECIES]


func _deposit_into_exhibit(tank_idx: int) -> void:
	var et: Dictionary = _exhibit_tanks[tank_idx]
	if _caught_fish.is_empty():
		SoundManager.play_sfx("door_knock", 0.9, -8.0)
		_show_toast("Your net basket is empty! Catch some fish from the 2.5-story Main Aquarium first!", 2.0)
		return

	var s_idx: int = int(et["species_idx"])
	if s_idx < 0:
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
			_spawn_exhibit_swimmer(et)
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
			_show_toast("No %s in your basket! Catch some from the 2.5-story Main Aquarium first!" % str(sp["name"]), 2.0)


func _update_ladders_water_and_drip(delta: float) -> void:
	var p := _player.global_position

	# 1. Check exterior & interior climbable ladder zones!
	var active_ladder: Dictionary = {}
	for lz in _ladder_zones:
		if absf(p.x - float(lz["x"])) <= float(lz["half_x"]) and absf(p.z - float(lz["z"])) <= float(lz["half_z"]) and p.y >= float(lz["y_min"]) and p.y <= float(lz["y_max"]):
			active_ladder = lz
			break
	_player.is_on_ladder = not active_ladder.is_empty()
	if _player.is_on_ladder:
		_player.ladder_forward = active_ladder["fwd"]

	# 2. Check if Alice is inside the 2.5-story Main Aquarium water!
	var in_tank_xz := (p.x > TANK_MIN_X + 0.08 and p.x < TANK_MAX_X - 0.08 and p.z > TANK_MIN_Z + 0.08 and p.z < TANK_MAX_Z - 0.08)
	var in_water := in_tank_xz and (p.y < TANK_WATER_Y - 0.22)

	if in_water != _was_in_water:
		var impact_spd := absf(_player.velocity.y) + 2.2
		_was_in_water = in_water
		_player.is_underwater = in_water
		_underwater_tint.visible = in_water
		_trigger_water_splash(p, impact_spd, in_water)
		if in_water:
			# Stop post-swim drip while submerged!
			_alice_drip_timer = 0.0
			_alice_drip_particles.emitting = false
			_view_drip_particles.emitting = false
		else:
			# Alice just climbed/vaulted out of the aquarium -> drip water for ~5.2 seconds!
			_alice_drip_timer = 5.2
			_drip_sfx_cd = 0.22
			_alice_drip_particles.emitting = true
			_view_drip_particles.emitting = true
	elif in_water:
		_bubble_sfx_cd -= delta
		if _bubble_sfx_cd <= 0.0:
			_bubble_sfx_cd = randf_range(2.0, 4.2)
			SoundManager.play_sfx("bubble_pop_%d" % (randi() % 2), randf_range(0.88, 1.15), -10.0)

		# 3. FOOLPROOF TOP-RIM VAULT / CLIMB-OUT ASSIST:
		# When swimming near the water surface (y > TANK_WATER_Y - 1.15) near ANY rim of the tank and pressing Space (Jump),
		# vault Alice smoothly out onto the nearest catwalk or front gallery deck so she can NEVER get stuck!
		if p.y > TANK_WATER_Y - 1.15 and not _is_paused and not _ui_open and Input.is_action_pressed("jump"):
			if p.x > TANK_MAX_X - 1.35:
				_player.global_position = Vector3(TANK_MAX_X + 0.68, TANK_WALL_TOP_Y + 0.14, clampf(p.z, TANK_MIN_Z + 0.8, TANK_MAX_Z - 0.2))
				_player.velocity = Vector3(1.2, 1.5, 0.0)
			elif p.x < TANK_MIN_X + 1.35:
				_player.global_position = Vector3(TANK_MIN_X - 0.68, TANK_WALL_TOP_Y + 0.14, clampf(p.z, TANK_MIN_Z + 0.8, TANK_MAX_Z - 0.2))
				_player.velocity = Vector3(-1.2, 1.5, 0.0)
			elif p.z > TANK_MAX_Z - 1.25:
				# Vault cleanly over the front crown molding -> land safely or grab exterior ladder/catwalk!
				var side_x := (TANK_MAX_X + 0.68) if p.x >= 0.0 else (TANK_MIN_X - 0.68)
				_player.global_position = Vector3(side_x, TANK_WALL_TOP_Y + 0.14, TANK_MAX_Z - 0.45)
				_player.velocity = Vector3(0.0, 1.4, 0.6)
				_show_toast("Climbed out onto the top diving catwalk!", 2.0)

	# 4. Update ~5-Second Post-Swim Water Drip FX & Droplet Plink Audio!
	if _alice_drip_timer > 0.0:
		_alice_drip_timer -= delta
		if _alice_drip_timer <= 0.0:
			_alice_drip_particles.emitting = false
			_view_drip_particles.emitting = false
		else:
			_drip_sfx_cd -= delta
			if _drip_sfx_cd <= 0.0:
				# Drips start briskly right after climbing out and gradually slow down over 5 seconds!
				var prog := 1.0 - clampf(_alice_drip_timer / 5.2, 0.0, 1.0)
				_drip_sfx_cd = lerpf(0.34, 0.92, prog) + randf_range(0.0, 0.18)
				SoundManager.play_sfx("water_drip_%d" % (randi() % 3), randf_range(0.92, 1.14), lerpf(-7.5, -13.5, prog))

	# 5. Animate expanding 3D splash ripple rings on the water surface
	var ri := _active_ripples.size() - 1
	while ri >= 0:
		var rp: Dictionary = _active_ripples[ri]
		if float(rp["delay"]) > 0.0:
			rp["delay"] = float(rp["delay"]) - delta
		else:
			rp["age"] = float(rp["age"]) + delta
			var u := clampf(float(rp["age"]) / 1.05, 0.0, 1.0)
			var rnode: MeshInstance3D = rp["node"]
			var sc := lerpf(0.45, float(rp["max_scale"]), 1.0 - pow(1.0 - u, 2.2))
			rnode.scale = Vector3(sc, 0.25, sc)
			(rp["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - u) * 0.68
			if u >= 1.0:
				rnode.queue_free()
				_active_ripples.remove_at(ri)
		ri -= 1


func _update_boids_fish_ai(delta: float) -> void:
	"""Schooling for ~500 fish: per-school cohesion/alignment (O(n)) + spatial-grid separation,
	then one MultiMesh buffer upload per species."""
	var n_fish := _fish_list.size()
	if n_fish == 0:
		return
	_fish_frame += 1

	# 1. School centroids, headings & shared wander goals
	for sc in _fish_schools:
		sc["center"] = Vector3.ZERO
		sc["avg_vel"] = Vector3.ZERO
		sc["n"] = 0
	for i in range(n_fish):
		var f: Dictionary = _fish_list[i]
		if bool(f["caught"]):
			continue
		var sc: Dictionary = _fish_schools[int(f["school"])]
		sc["center"] = (sc["center"] as Vector3) + _f_pos[i]
		sc["avg_vel"] = (sc["avg_vel"] as Vector3) + _f_vel[i]
		sc["n"] = int(sc["n"]) + 1
	for sc in _fish_schools:
		var n := int(sc["n"])
		if n == 0:
			continue
		sc["center"] = (sc["center"] as Vector3) / float(n)
		sc["avg_vel"] = (sc["avg_vel"] as Vector3) / float(n)
		sc["goal_t"] = float(sc["goal_t"]) - delta
		if float(sc["goal_t"]) <= 0.0 or (sc["center"] as Vector3).distance_to(sc["goal"]) < 1.2:
			sc["goal_t"] = _rng.randf_range(4.0, 9.0)
			sc["goal"] = Vector3(
				_rng.randf_range(TANK_MIN_X + 1.4, TANK_MAX_X - 1.4),
				clampf(float(sc["pref_y"]) + _rng.randf_range(-1.9, 1.9), TANK_FLOOR_Y + 0.9, TANK_WATER_Y - 0.8),
				_rng.randf_range(TANK_MIN_Z + 1.2, TANK_MAX_Z - 1.2)
			)

	# 2. Separation via a uniform grid (linked lists in packed arrays). Half the fish refresh per frame.
	var cs := SEP_CELL
	var gx := int(ceil((TANK_MAX_X - TANK_MIN_X) / cs)) + 1
	var gy := int(ceil((TANK_WATER_Y - TANK_FLOOR_Y) / cs)) + 1
	var gz := int(ceil((TANK_MAX_Z - TANK_MIN_Z) / cs)) + 1
	if _grid_head.size() != gx * gy * gz:
		_grid_head.resize(gx * gy * gz)
	_grid_head.fill(-1)
	if _grid_next.size() != n_fish:
		_grid_next.resize(n_fish)
	var origin := Vector3(TANK_MIN_X, TANK_FLOOR_Y, TANK_MIN_Z)
	var cell_of := PackedInt32Array()
	cell_of.resize(n_fish)
	for i in range(n_fish):
		if bool(_fish_list[i]["caught"]):
			cell_of[i] = -1
			continue
		var c := (_f_pos[i] - origin) / cs
		var cx := clampi(int(c.x), 0, gx - 1)
		var cy := clampi(int(c.y), 0, gy - 1)
		var cz := clampi(int(c.z), 0, gz - 1)
		var cell := (cz * gy + cy) * gx + cx
		cell_of[i] = cell
		_grid_next[i] = _grid_head[cell]
		_grid_head[cell] = i
	var r2 := SEP_RADIUS * SEP_RADIUS
	var parity := _fish_frame & 1
	for i in range(n_fish):
		if (i & 1) != parity or cell_of[i] < 0:
			continue
		var pos := _f_pos[i]
		var c := (pos - origin) / cs
		var cx := clampi(int(c.x), 0, gx - 1)
		var cy := clampi(int(c.y), 0, gy - 1)
		var cz := clampi(int(c.z), 0, gz - 1)
		var sep := Vector3.ZERO
		for zz in range(maxi(0, cz - 1), mini(gz, cz + 2)):
			for yy in range(maxi(0, cy - 1), mini(gy, cy + 2)):
				var row := (zz * gy + yy) * gx
				for xx in range(maxi(0, cx - 1), mini(gx, cx + 2)):
					var j := _grid_head[row + xx]
					while j >= 0:
						if j != i:
							var diff := pos - _f_pos[j]
							var d2 := diff.length_squared()
							if d2 < r2 and d2 > 0.0004:
								var d := sqrt(d2)
								sep += diff / d * ((SEP_RADIUS - d) * 2.4)
						j = _grid_next[j]
		_f_sep[i] = sep

	# 3. Active pellet lures (one per species at most)
	var lure := PackedVector3Array()
	lure.resize(AquariumCatalog.FISH_SPECIES.size())
	lure.fill(Vector3.INF)
	for pel in _active_pellets:
		var ps := int(pel["species_idx"])
		if ps >= 0 and ps < lure.size() and lure[ps] == Vector3.INF:
			lure[ps] = (pel["node"] as Node3D).position

	# 4. Steer, move & orient every fish
	var margin := 0.9
	var k_turn := clampf(delta * 4.8, 0.0, 1.0)
	var k_pitch := clampf(delta * 5.0, 0.0, 1.0)
	var k_bank := clampf(delta * 6.0, 0.0, 1.0)
	var k_bend := clampf(delta * 7.0, 0.0, 1.0)
	var lo := Vector3(TANK_MIN_X + 0.42, TANK_FLOOR_Y + 0.35, TANK_MIN_Z + 0.42)
	var hi := Vector3(TANK_MAX_X - 0.42, TANK_WATER_Y - 0.32, TANK_MAX_Z - 0.42)
	# Fish give Alice a little personal space (and don't swim through the camera).
	var alice_local := Vector3(1e6, 1e6, 1e6)
	if _player != null and _player.is_underwater:
		alice_local = global_transform.affine_inverse() * _player.camera.global_position
	var shy2 := FISH_SHY_RADIUS * FISH_SHY_RADIUS
	for i in range(n_fish):
		var f: Dictionary = _fish_list[i]
		if bool(f["caught"]):
			continue
		var pos := _f_pos[i]
		var vel := _f_vel[i]
		var s_idx: int = int(f["species_idx"])
		var sc: Dictionary = _fish_schools[int(f["school"])]

		# Occasional playful speed burst / hover cadence
		var bt := float(f["burst_t"]) - delta
		if bt <= 0.0:
			bt = _rng.randf_range(1.8, 4.8)
			f["burst_mult"] = _rng.randf_range(0.76, 1.38)
		f["burst_t"] = bt
		var cur_mult := lerpf(1.0, float(f["burst_mult"]), 0.65)

		var steer := _f_sep[i] * 1.45
		var lured_pos := lure[s_idx]
		var phase := float(f["phase"])
		if lured_pos != Vector3.INF:
			# Excited circling feeding swarm around the tossed pellet!
			var orbit := Vector3(cos(phase * 0.35 + float(i)) * 0.38, sin(phase * 0.45) * 0.16, sin(phase * 0.35 + float(i)) * 0.38)
			steer += ((lured_pos + orbit) - pos).normalized() * 3.8
			cur_mult = 1.55
		else:
			var center: Vector3 = sc["center"]
			var avg_vel: Vector3 = sc["avg_vel"]
			steer += (center - pos).limit_length(1.0) * 0.75
			if avg_vel.length_squared() > 0.0001:
				steer += avg_vel.normalized() * 0.8
			steer += (((sc["goal"] as Vector3) + (f["offset"] as Vector3)) - pos).limit_length(1.0) * 1.1

		var away := pos - alice_local
		var ad2 := away.length_squared()
		if ad2 < shy2 and ad2 > 0.0001:
			var ad := sqrt(ad2)
			steer += away / ad * ((FISH_SHY_RADIUS - ad) * 6.0)
			cur_mult = maxf(cur_mult, 1.35)

		# Soft tank-wall & surface/floor avoidance
		if pos.x < TANK_MIN_X + margin:
			steer.x += (TANK_MIN_X + margin - pos.x) * 4.2
		elif pos.x > TANK_MAX_X - margin:
			steer.x -= (pos.x - (TANK_MAX_X - margin)) * 4.2
		if pos.z < TANK_MIN_Z + margin:
			steer.z += (TANK_MIN_Z + margin - pos.z) * 4.2
		elif pos.z > TANK_MAX_Z - margin:
			steer.z -= (pos.z - (TANK_MAX_Z - margin)) * 4.2
		if pos.y < TANK_FLOOR_Y + 0.75:
			steer.y += (TANK_FLOOR_Y + 0.75 - pos.y) * 4.5
		elif pos.y > TANK_WATER_Y - 0.65:
			steer.y -= (pos.y - (TANK_WATER_Y - 0.65)) * 4.5

		# Dampen steep dives so fish cruise mostly horizontally
		steer.y *= 0.68
		var target_spd := float(f["base_speed"]) * cur_mult
		vel = (vel + steer * delta * 2.6).limit_length(target_spd * 1.25)
		var spd := vel.length()
		if spd < target_spd * 0.55:
			vel = vel / spd * (target_spd * 0.55) if spd > 0.03 else Vector3(0, 0, -target_spd)
		pos = (pos + vel * delta).clamp(lo, hi)
		_f_pos[i] = pos
		_f_vel[i] = vel

		# Yaw, pitch & turn-banking + S-wave tail undulation (fed to the shader via custom data)
		var spd_now := vel.length()
		var step_phase := delta * (4.6 + spd_now * 4.2)
		phase = fposmod(phase + step_phase, 4.0 * PI)
		f["phase"] = phase
		f["stroke"] = fposmod(float(f["stroke"]) + step_phase * float(f["beat"]), 4.0 * PI)
		var dir := vel / maxf(0.01, spd_now)
		var rot := _f_rot[i]
		var tyaw := atan2(-dir.x, -dir.z)
		var yaw_err := angle_difference(rot.y, tyaw)
		rot.y = lerp_angle(rot.y, tyaw, k_turn)
		var horiz_l := maxf(0.05, Vector2(dir.x, dir.z).length())
		rot.x = lerpf(rot.x, clampf(atan2(dir.y, horiz_l), -0.46, 0.46), k_pitch)
		rot.z = lerpf(rot.z, clampf(-yaw_err * 0.52, -0.38, 0.38), k_bank)
		_f_rot[i] = rot
		f["turn_bend"] = lerpf(float(f["turn_bend"]), clampf(yaw_err * 0.9, -1.0, 1.0), k_bend)
		f["amp"] = (0.028 + clampf(spd_now * 0.012, 0.0, 0.032)) * float(f["sweep"])

	_write_fish_buffers()


func fish_world_position(i: int) -> Vector3:
	return global_transform * _f_pos[i]


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	_update_ladders_water_and_drip(delta)

	# Update sinking fish pellets
	var pi := _active_pellets.size() - 1
	while pi >= 0:
		var pel: Dictionary = _active_pellets[pi]
		pel["life"] = float(pel["life"]) - delta
		var pn: Node3D = pel["node"]
		pn.position.y = maxf(TANK_FLOOR_Y + 0.14, pn.position.y - delta * 0.24)
		if float(pel["life"]) <= 0.0:
			pn.queue_free()
			_active_pellets.remove_at(pi)
		pi -= 1

	_update_boids_fish_ai(delta)

	# Smooth elliptical 3D swimming + S-wave tail undulation inside the 10 Wall Exhibit Aquariums!
	for et in _exhibit_tanks:
		for sw in et["swimmers"]:
			var spd_e: float = float(sw["speed"])
			sw["orbit_t"] = float(sw["orbit_t"]) + delta * 0.72 * spd_e
			sw["phase"] = float(sw["phase"]) + delta * 6.8 * spd_e * float(sw["beat"])
			var ot: float = float(sw["orbit_t"])
			var rx: float = float(sw["radius_x"])
			var rz: float = float(sw["radius_z"])
			var sn: Node3D = sw["node"]
			var new_pos := Vector3(
				cos(ot) * rx,
				float(sw["y_base"]) + sin(ot * 2.0 + float(sw["phase"]) * 0.15) * 0.11,
				sin(ot) * rz
			)
			var tangent := Vector3(-sin(ot) * rx, 0.0, cos(ot) * rz).normalized()
			sn.position = new_pos
			var tyaw := atan2(-tangent.x, -tangent.z)
			sn.rotation.y = lerp_angle(sn.rotation.y, tyaw, clampf(delta * 8.0, 0.0, 1.0))
			var emat: ShaderMaterial = sw["mat"]
			if emat != null:
				emat.set_shader_parameter("swim_phase", float(sw["phase"]))
				emat.set_shader_parameter("swim_amp", 0.032 * float(sw["sweep"]))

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

	var hit := _player.get_aim_ray(4.4, 1 | 4)
	var col = hit.get("collider", null) if not hit.is_empty() else null

	if col and col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Return to Hallway"
		_hud_sub.text = "[E / LMB] Exit Mermaid Aquarium Gallery"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_save_room_state()
			SoundManager.play_sfx("door_open", 1.0, -2.0)
			exit_to_hallway_requested.emit()
		return

	if col and col.has_meta("aquarium_shop"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Doubloon Bait & Dive Shop"
		_hud_sub.text = "[E / T] Buy Species Fish Pellets & Dive Gear"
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

	if _player.is_on_ladder:
		_prompt_panel.visible = true
		_hud_prompt.text = "Aquarium Ladder"
		_hud_sub.text = "[W / Space] Climb Up  •  [S / C] Climb Down"
	elif _was_in_water and _player.global_position.y > TANK_WATER_Y - 1.15:
		_prompt_panel.visible = true
		_hud_prompt.text = "Water Surface Rim"
		_hud_sub.text = "[Hold Space] Vault Out Onto Catwalk  •  Or Use Lit Exit Ladders"
	else:
		_prompt_panel.visible = false

	if Input.is_action_just_pressed("primary_action"):
		_swing_net()
	elif Input.is_action_just_pressed("secondary_action"):
		_toss_fish_pellet()
