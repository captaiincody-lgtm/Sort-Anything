class_name AquariumRoomController
extends Node3D

## Room 3: THE GRAND MERMAID AQUARIUM GALLERY!
##  - Spacious, open central sea-marble gallery hall decorated with sculpted Mermaid Statues,
##    Giant Mother-of-Pearl Clamshells, Golden Seashell Wall Sconces, and Mermaid Crest Medallions!
##  - Main aquarium (15.2m wide, 9.35m deep) from a cavern two stories below the floor up to 2.5 stories
##    above it: a reef shelf behind the glass, then a rocky underwater cave with coral pillars.
##  - Catwalks with springy diving boards; ladders with collision you climb hand-over-hand and step off at
##    the top; top-rim vaulting; splash, hands-free flutter-kick swimming and a ~5s drip after climbing out.
##  - 10 sculpted, painted 3D fish species (500 fish total) with S-wave tail undulation & 3D Boids schooling AI,
##    sorted into 10 crystal-clear wavy-water Wall Exhibit Aquariums + Doubloon Bait & Dive Shop ([T] / [E])!

signal exit_to_hallway_requested()

# Main aquarium: 15.2m wide, 9.35m deep, from a cavern floor two stories BELOW the gallery
# up to 2.5 stories above it (~3x the old tank). A sandy reef shelf sits behind the front glass,
# then the floor drops away into a rocky underwater cave with coral pillars.
const TANK_MIN_X := -7.60
const TANK_MAX_X :=  7.60
const TANK_MIN_Z := -13.60
const TANK_MAX_Z := -4.25
const TANK_FLOOR_Y := -7.00       # deep cavern floor
const TANK_WATER_Y := 7.82
const TANK_WALL_TOP_Y := 8.16
const SHELF_Y := 0.22             # reef shelf top (the old tank floor height)
const SHELF_BACK_Z := -6.70       # where the shelf drops off into the cave
const SHELF_UNDER_Y := -1.10      # underside of the shelf (cave roof below it)
const ROOM_NORTH_Z := -14.00      # gallery back wall (pushed back for the deeper tank)
const ROOM_CEIL_Y := 14.30        # ceiling raised a full story
const CATWALK_TOP_Y := TANK_WALL_TOP_Y + 0.08
const CATWALK_FRONT_Z := -3.90    # catwalks end here; the outside ladders hang off this edge
const BOARD_Z := -9.10            # diving boards jut in from both catwalks
const DOOR_X := -1.90             # the Water Door (upgrade) in the front glass, between two mullions
const DOOR_W := 1.40
const DOOR_H := 2.45
# Coral-covered rock pillars rising from the cavern floor: (x, z, radius, height)
const PILLARS := [Vector4(-2.20, -10.60, 1.05, 10.6), Vector4(3.70, -11.70, 0.80, 5.2)]
# Half-buried buttresses along the cave walls and boulders on the floor (same layout).
const BUTTRESSES := [Vector4(-7.5, -11.8, 1.1, 6.2), Vector4(-7.6, -8.6, 0.8, 4.0), Vector4(7.5, -10.2, 1.2, 5.5),
	Vector4(7.6, -6.4, 0.9, 3.2), Vector4(-4.4, -13.6, 1.3, 7.6), Vector4(2.8, -13.7, 1.0, 9.2), Vector4(6.4, -13.5, 0.9, 4.6)]
const BOULDERS := [Vector4(-6.3, -12.6, 1.35, 2.6), Vector4(6.2, -8.4, 1.1, 1.7), Vector4(5.9, -12.9, 1.25, 3.4),
	Vector4(-6.5, -7.9, 0.9, 1.3), Vector4(0.9, -13.0, 1.0, 1.9)]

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
var _basket_lbl: Label
var _pellet_lbl: Label
var _toast_panel: PanelContainer
const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
var _ribbon := Ribbon.new()
var _toast_timer: float = 0.0

var _net_vm: Node3D
var _net_weave: ShaderMaterial
# Measure the stroke at the middle of the hoop, in camera space.
const NET_RIM := Vector3(0, .024, -.599)
const NET_REACH := 1.65
const NET_CONTACT := .13
const NET_LIFT := .215
const NET_STOW := .342
const NET_RESET := .425
const NET_REST := Vector3(.30, -.26, -.52)
const NET_ANGLES := Vector3(12, -14, 0)
var _net_time := NET_RESET
var _net_start: Vector3
var _net_start_angles: Vector3
var _scooped_index := -1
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
var _active_ladder: Dictionary = {}
var _frame_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _boards: Array[Dictionary] = []
var _net_stow := 0.0
var _rock_columns: Array[Vector4] = [] # (x, z, avoid radius, top y) for fish
var _air_time := 0.0

const Gallery := preload("res://scripts/aquarium_room/TideGallery.gd")
var _gallery: Gallery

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
	SoundManager.enter_room("aquarium")
	_setup_environment()
	_build_grand_mermaid_gallery_hall()
	_build_giant_back_wall_aquarium_and_ladders()
	_build_ten_crystal_exhibit_aquariums()
	_build_murky_tank()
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
	_show_toast("Welcome to the Mermaid Aquarium Gallery! Climb a ladder to the catwalks and dive into the reef cave! [LMB] Net • [RMB] Pellets • [T] Phone Shop", 5.8)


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
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://assets/shaders/tide_tiles.gdshader")
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.09, 0.19, 0.29)
	wall_mat.roughness = 0.68

	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.06, 0.13, 0.22)
	ceil_mat.roughness = 0.82

	# Vaulted ocean hall, 22m wide, 25m deep, 14.3m tall. The floor leaves a hole for the tank,
	# which goes two stories down into the cavern.
	var south := 11.2
	var north := ROOM_NORTH_Z - 0.2
	var front := TANK_MAX_Z - 0.07
	_make_static_box(Vector3(22.4, 0.24, south - front), Vector3(0.0, -0.12, (south + front) * 0.5), floor_mat)
	for side in [-1.0, 1.0]:
		var inner := absf(TANK_MAX_X) + 0.07
		_make_static_box(Vector3(11.2 - inner, 0.24, front - north), Vector3(side * (inner + 11.2) * 0.5, -0.12, (front + north) * 0.5), floor_mat)
	var depth := south - north
	var mid_z := (south + north) * 0.5
	_make_static_box(Vector3(22.4, 0.24, depth), Vector3(0.0, ROOM_CEIL_Y + 0.12, mid_z), ceil_mat)
	_make_static_box(Vector3(22.4, ROOM_CEIL_Y + 0.1, 0.24), Vector3(0.0, ROOM_CEIL_Y * 0.5, ROOM_NORTH_Z - 0.12), wall_mat) # North back wall
	CaveShop.install(self, CaveShop.Kind.REEF, Vector3(3.95,0,10.88), 22.4, ROOM_CEIL_Y + 0.03, wall_mat)
	_make_static_box(Vector3(0.24, ROOM_CEIL_Y + 0.1, depth), Vector3(-11.0, ROOM_CEIL_Y * 0.5, mid_z), wall_mat) # West exhibit wall
	_make_static_box(Vector3(0.24, ROOM_CEIL_Y + 0.1, depth), Vector3( 11.0, ROOM_CEIL_Y * 0.5, mid_z), wall_mat) # East exhibit wall

	_gallery = Gallery.new()
	_gallery.ceil_y = ROOM_CEIL_Y
	_gallery.north_z = ROOM_NORTH_Z
	add_child(_gallery)

	# --- MERMAID-THEMED GALLERY DECORATIONS (framing the perimeter so the middle stays wide open!) ---
	# 1. Twin Sculpted Mermaid Statues flanking the grand view of the 2.5-story tank & entrance colonnade!
	for mspec in [
		[Vector3(-6.4, 0.0, 8.6),  148.0],
		[Vector3( 6.4, 0.0, 8.6), -148.0],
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
		var statue := Curios.piece("siren", 1)
		st_body.add_child(statue)
		var pearl := Curios.piece("pearl", 4)
		pearl.position = Vector3(0,1.682,.533)
		statue.add_child(pearl)
		add_child(st_body)

		var pl := OmniLight3D.new()
		pl.position = st_pos + Vector3(0.0, 1.95, 0.0)
		pl.light_color = Color(0.78, 0.92, 1.0)
		pl.light_energy = 1.05
		pl.omni_range = 4.8
		add_child(pl)

	# Keep the corner shells clear of the last display cases.
	for side in [-1,1]:
		var at := Vector3(side*8.64,0,9.72)
		_gallery.oyster(at,-135.0*side)
		_spawn_bubble_emitter(at+Vector3.UP*.66,10,.14,1.4)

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


func _bubble_material(surface: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/grotto_bubble.gdshader")
	mat.set_shader_parameter("surface",surface)
	return mat


func _spawn_bubble_emitter(pos: Vector3, amt: int = 28, radius: float = 0.18, life: float = 4.6, bubble_r: float = 0.034, surface := 0.0) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amt
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 3.8 if surface > 0. else 11.
	p.gravity = Vector3(0.,.056 if surface > 0. else .42,0.)
	p.initial_velocity_min = .74 if surface > 0. else .55
	p.initial_velocity_max = 1.11 if surface > 0. else 1.25
	p.scale_amount_min = .43
	p.scale_amount_max = 1.31
	p.preprocess = life
	var sm := SphereMesh.new()
	sm.radius = bubble_r
	sm.height = bubble_r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = _bubble_material(surface if surface>0. else 20.)
	p.mesh = sm
	add_child(p)


func _make_collider(size: Vector3, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	add_child(sb)
	return sb


func _panel_basis(normal: Vector3) -> Basis:
	var up := Vector3.UP if absf(normal.y) < 0.9 else Vector3(0, 0, -1)
	var x := up.cross(normal).normalized()
	return Basis(x, normal.cross(x).normalized(), normal)


func _build_giant_back_wall_aquarium_and_ladders() -> void:
	"""The big tank: glass above the gallery floor, a sandy reef shelf behind the front glass, and
	below it a rocky underwater cave two stories deep with coral pillars. Catwalks with springy
	diving boards run along both sides; ladders hang off the catwalk ends and inside the tank."""
	var cx := (TANK_MIN_X + TANK_MAX_X) * 0.5
	var cz := (TANK_MIN_Z + TANK_MAX_Z) * 0.5
	var tw := TANK_MAX_X - TANK_MIN_X
	var td := TANK_MAX_Z - TANK_MIN_Z
	var th := TANK_WALL_TOP_Y

	var sand_mat := _make_caustic_sand_mat(0.54)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.12, 0.30, 0.40)
	frame_mat.roughness = 0.30
	frame_mat.metallic = 0.52
	var gold_frame := StandardMaterial3D.new()
	gold_frame.albedo_color = Color(0.88, 0.74, 0.42)
	gold_frame.roughness = 0.26
	gold_frame.metallic = 0.78
	var clear_glass := StandardMaterial3D.new()
	clear_glass.albedo_color = Color(0.11, 0.3, 0.46, 0.052)
	clear_glass.roughness = 0.04
	clear_glass.metallic = 0.08
	clear_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_frame_mat = frame_mat
	_gold_mat = gold_frame

	# --- Glass shell above the gallery floor (front + both sides) on a bronze sill ---
	# The front sill and glass are split around the spot for the Water Door (an upgrade), which
	# stays plugged with glass until it's bought.
	var dl := DOOR_X - DOOR_W * 0.5
	var dr := DOOR_X + DOOR_W * 0.5
	var l0 := TANK_MIN_X - 0.24
	var r0 := TANK_MAX_X + 0.24
	_make_static_box(Vector3(dl - l0, 0.22, 0.34), Vector3((l0 + dl) * 0.5, 0.11, TANK_MAX_Z + 0.03), frame_mat)
	_make_static_box(Vector3(r0 - dr, 0.22, 0.34), Vector3((dr + r0) * 0.5, 0.11, TANK_MAX_Z + 0.03), frame_mat)
	_door_sill = _make_static_box(Vector3(DOOR_W, 0.22, 0.34), Vector3(DOOR_X, 0.11, TANK_MAX_Z + 0.03), frame_mat)
	var glass_mi := MeshInstance3D.new()
	var glass_bm := BoxMesh.new()
	glass_bm.size = Vector3(tw + 0.20, th, 0.14)
	glass_bm.material = clear_glass
	glass_mi.mesh = glass_bm
	glass_mi.position = Vector3(cx, th * 0.5, TANK_MAX_Z)
	add_child(glass_mi)
	var gl0 := TANK_MIN_X - 0.10
	var gr0 := TANK_MAX_X + 0.10
	_make_collider(Vector3(dl - gl0, th, 0.14), Vector3((gl0 + dl) * 0.5, th * 0.5, TANK_MAX_Z))
	_make_collider(Vector3(gr0 - dr, th, 0.14), Vector3((dr + gr0) * 0.5, th * 0.5, TANK_MAX_Z))
	_make_collider(Vector3(DOOR_W, th - DOOR_H, 0.14), Vector3(DOOR_X, (th + DOOR_H) * 0.5, TANK_MAX_Z))
	_door_plug = _make_collider(Vector3(DOOR_W, DOOR_H, 0.14), Vector3(DOOR_X, DOOR_H * 0.5, TANK_MAX_Z))
	for side in [-1.0, 1.0]:
		_make_static_box(Vector3(0.14, th, td + 0.20), Vector3(side * TANK_MAX_X, th * 0.5, cz), clear_glass)
	for mx in [TANK_MIN_X, -3.8, 0.0, 3.8, TANK_MAX_X]:
		var mul := MeshInstance3D.new()
		var mbm := BoxMesh.new()
		mbm.size = Vector3(0.16 if absf(mx) < 7.0 else 0.26, th + 0.10, 0.22)
		mbm.material = frame_mat
		mul.mesh = mbm
		mul.position = Vector3(mx, th * 0.5, TANK_MAX_Z)
		add_child(mul)
	_make_static_box(Vector3(tw + 0.42, 0.18, 0.28), Vector3(cx, th + 0.05, TANK_MAX_Z), gold_frame)

	var front_water_wall := MeshInstance3D.new()
	var fwm := QuadMesh.new()
	fwm.size = Vector2(tw - 0.12, TANK_WATER_Y - SHELF_Y)
	fwm.material = _make_water_shader_mat(false, Vector2(tw * 0.5, td * 0.5), 0.0, 0.039, 0.12)
	front_water_wall.mesh = fwm
	front_water_wall.position = Vector3(cx, (TANK_WATER_Y + SHELF_Y) * 0.5, TANK_MAX_Z - 0.09)
	add_child(front_water_wall)

	var wsurf := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(tw - 0.14, td - 0.14)
	wpm.subdivide_width = 56
	wpm.subdivide_depth = 36
	wpm.material = _make_water_shader_mat(true, Vector2(tw * 0.5 - 0.07, td * 0.5 - 0.07), 0.085, 0.22, 0.38)
	wsurf.mesh = wpm
	wsurf.position = Vector3(cx, TANK_WATER_Y, cz)
	add_child(wsurf)

	# --- Reef shelf behind the front glass (sand on top, rock underneath) ---
	var shelf_d := TANK_MAX_Z - SHELF_BACK_Z
	var shelf_z := (TANK_MAX_Z + SHELF_BACK_Z) * 0.5
	_make_collider(Vector3(tw, SHELF_Y - SHELF_UNDER_Y, shelf_d), Vector3(cx, (SHELF_Y + SHELF_UNDER_Y) * 0.5, shelf_z))
	var sand_mi := MeshInstance3D.new()
	var spm := PlaneMesh.new()
	spm.size = Vector2(tw - 0.08, shelf_d - 0.02)
	spm.material = sand_mat
	sand_mi.mesh = spm
	sand_mi.position = Vector3(cx, SHELF_Y + 0.01, shelf_z)
	add_child(sand_mi)

	# --- The cavern: rock walls below the gallery floor, a cliff at the back, rock floor ---
	var cave := Node3D.new()
	cave.name = "Cavern"
	add_child(cave)
	var low_h := 0.25 - TANK_FLOOR_Y + 0.2
	var low_y := (0.25 + TANK_FLOOR_Y - 0.2) * 0.5
	for side in [-1.0, 1.0]:
		var n := Vector3(-side, 0, 0)
		CaveRock.panel(cave, "SideWall%d" % int(side), Transform3D(_panel_basis(n), Vector3(side * TANK_MAX_X, low_y, cz)), Vector2(td, low_h), 1.0, 11 + int(side), 0.36)
		_make_collider(Vector3(0.4, low_h, td + 0.6), Vector3(side * (TANK_MAX_X + 0.25), low_y, cz))
	var under_h := SHELF_UNDER_Y - TANK_FLOOR_Y + 0.3
	CaveRock.panel(cave, "UnderShelfWall", Transform3D(_panel_basis(Vector3(0, 0, -1)), Vector3(cx, (SHELF_UNDER_Y + TANK_FLOOR_Y) * 0.5, TANK_MAX_Z)), Vector2(tw, under_h), 0.9, 21, 0.36)
	_make_collider(Vector3(tw + 0.6, low_h, 0.4), Vector3(cx, low_y, TANK_MAX_Z + 0.25))
	var back_top := th + 0.9
	var back_h := back_top - TANK_FLOOR_Y + 0.2
	CaveRock.panel(cave, "BackCliff", Transform3D(_panel_basis(Vector3(0, 0, 1)), Vector3(cx, (back_top + TANK_FLOOR_Y - 0.2) * 0.5, TANK_MIN_Z)), Vector2(tw + 0.3, back_h), 1.2, 31, 0.4)
	_make_collider(Vector3(tw + 0.6, back_h, 0.4), Vector3(cx, (back_top + TANK_FLOOR_Y - 0.2) * 0.5, TANK_MIN_Z - 0.25))
	CaveRock.panel(cave, "CaveFloor", Transform3D(_panel_basis(Vector3.UP), Vector3(cx, TANK_FLOOR_Y, cz)), Vector2(tw + 0.2, td + 0.2), 0.45, 41, 0.45)
	_make_collider(Vector3(tw + 0.6, 0.4, td + 0.6), Vector3(cx, TANK_FLOOR_Y - 0.2, cz))
	CaveRock.panel(cave, "ShelfDropOff", Transform3D(_panel_basis(Vector3(0, 0, -1)), Vector3(cx, (SHELF_Y + SHELF_UNDER_Y) * 0.5 - 0.12, SHELF_BACK_Z)), Vector2(tw, SHELF_Y - SHELF_UNDER_Y + 0.42), 0.38, 51, 0.3)
	CaveRock.panel(cave, "ShelfUnderside", Transform3D(_panel_basis(Vector3.DOWN), Vector3(cx, SHELF_UNDER_Y, shelf_z)), Vector2(tw, shelf_d), 0.7, 61, 0.32)
	for i in PILLARS.size():
		var pil: Vector4 = PILLARS[i]
		CaveRock.pillar(cave, "CoralPillar%d" % i, Vector3(pil.x, TANK_FLOOR_Y - 0.2, pil.y), pil.w + 0.2, pil.z, 71 + i)
	# Half-buried rock buttresses break up the cave walls.
	for rb in BUTTRESSES:
		CaveRock.pillar(cave, "Buttress", Vector3(rb.x, TANK_FLOOR_Y - 0.2, rb.y), rb.w, rb.z, int(rb.x * 7.0 - rb.y * 3.0))
	for b in BOULDERS:
		CaveRock.pillar(cave, "Boulder", Vector3(b.x, TANK_FLOOR_Y - 0.2, b.y), b.w, b.z, int(b.x * 10.0 + b.y))

	# Light falls off into the deep: brighter reef lights above, dim teal and violet glows below.
	for ly in [2.4, 5.4]:
		for lx in [-4.6, 0.0, 4.6]:
			var tl := OmniLight3D.new()
			tl.position = Vector3(lx, ly, cz)
			tl.light_color = Color(0.46, 0.90, 1.0)
			tl.light_energy = 0.45
			tl.omni_range = 9.0
			add_child(tl)
	for spec in [[Vector3(-4.8, -2.6, -9.8), Color(0.30, 0.85, 0.95)], [Vector3(4.6, -3.2, -9.0), Color(0.55, 0.45, 1.0)],
			[Vector3(-0.6, -5.6, -12.0), Color(0.25, 0.75, 0.85)], [Vector3(0.0, -4.0, -5.6), Color(0.40, 0.95, 0.80)],
			[Vector3(-2.2, 4.2, -10.6), Color(1.0, 0.62, 0.78)]]:
		var gl := OmniLight3D.new()
		gl.position = spec[0]
		gl.light_color = spec[1]
		gl.light_energy = 0.75
		gl.omni_range = 7.5
		add_child(gl)

	_rock_columns.clear()
	for list in [PILLARS, BUTTRESSES, BOULDERS]:
		for c in list:
			var v: Vector4 = c
			_rock_columns.append(Vector4(v.x, v.y, v.z * 1.6 + 0.55, TANK_FLOOR_Y + v.w + 0.4))
	_build_catwalks_boards_and_ladders()

	# Reef decor: the old reef now carpets the cavern floor; the shelf and pillars get their own.
	var deep := preload("res://scripts/aquarium_room/Grotto.gd").new()
	deep.name = "PearlGrotto"
	deep.position = Vector3(0.0, TANK_FLOOR_Y - Grotto.BASE + 0.12, -3.05)
	for pil in PILLARS:
		deep.avoid.append(Vector3(pil.x, pil.y + 3.05, (pil as Vector4).z + 0.35))
	add_child(deep)
	deep.populate(false)
	var reef := preload("res://scripts/aquarium_room/Grotto.gd").new()
	reef.name = "ShelfAndPillarReef"
	add_child(reef)
	reef.populate_cavern(Rect2(TANK_MIN_X + 0.4, SHELF_BACK_Z + 0.3, tw - 0.8, shelf_d - 0.5), SHELF_Y + 0.01, PILLARS, TANK_FLOOR_Y, cave, [Vector2(TANK_MIN_X + 0.2, -5.6), Vector2(TANK_MAX_X - 0.2, -5.6)])
	for vent in [
		Vector3(-4.5, SHELF_Y, -5.3), Vector3(3.6, SHELF_Y, -5.9), Vector3(-1.2, SHELF_Y, -6.2),
		Vector3(-4.2, TANK_FLOOR_Y + 0.4, -9.2), Vector3(1.6, TANK_FLOOR_Y + 0.4, -8.4),
		Vector3(-3.4, TANK_FLOOR_Y + 0.4, -12.6), Vector3(4.6, TANK_FLOOR_Y + 0.4, -10.4),
		Vector3(-0.2, TANK_FLOOR_Y + 0.4, -11.4), Vector3(6.4, TANK_FLOOR_Y + 0.4, -6.0),
	]:
		_spawn_bubble_emitter(vent, 23, .106, (TANK_WATER_Y - vent.y) / .93, .032, TANK_WATER_Y)


func _build_catwalks_boards_and_ladders() -> void:
	var th := TANK_WALL_TOP_Y
	var back := TANK_MIN_Z - 0.2
	var length := CATWALK_FRONT_Z - back
	var mid := (CATWALK_FRONT_Z + back) * 0.5
	var deck_x := TANK_MAX_X + 0.78
	_gallery.place(self,"soundings",Vector3(0,0,ROOM_NORTH_Z+.074))
	for side in [-1.0, 1.0]:
		_make_static_box(Vector3(1.55, 0.16, length), Vector3(side * deck_x, th, mid), _frame_mat)
		var walk := _gallery.place(self,"landing",Vector3(side*deck_x,CATWALK_TOP_Y,CATWALK_FRONT_Z))
		walk.scale.x = side
		walk.scale.z = length/9.9
		# outer handrail + a front rail with a gap where the ladder comes up
		_make_collider(Vector3(0.10, 1.05, length), Vector3(side * (TANK_MAX_X + 1.50), th + 0.6, mid))
		for seg in [Vector2(TANK_MAX_X + 0.02, deck_x - 0.38), Vector2(deck_x + 0.38, TANK_MAX_X + 1.55)]:
			_make_collider(Vector3(seg.y - seg.x, 1.05, 0.08), Vector3(side * (seg.x + seg.y) * 0.5, th + 0.6, CATWALK_FRONT_Z + 0.04))
		_make_collider(Vector3(1.55, 1.05, 0.08), Vector3(side * deck_x, th + 0.6, back + 0.04))
		# under-deck support struts down to the gallery floor
		for z in [back + 0.4, mid, CATWALK_FRONT_Z - 0.4]:
			var strut := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.14, th - 0.1, 0.14)
			sm.material = _frame_mat
			strut.mesh = sm
			strut.position = Vector3(side * (TANK_MAX_X + 1.42), (th - 0.1) * 0.5, z)
			add_child(strut)
		_build_diving_board(side)
		# Outside ladder hangs off the front edge of the catwalk: climb facing the tank, step onto the deck.
		_add_ladder(Vector3(side * deck_x, 0.0, CATWALK_FRONT_Z + 0.07), Vector3(0, 0, -1), 0.0, CATWALK_TOP_Y, "CLIMB TO\nDIVE DECK")
		# Inside ladder on the shelf, against the side glass: climb out over the rim onto the catwalk.
		_add_ladder(Vector3(side * (TANK_MAX_X - 0.13), 0.0, -5.6), Vector3(side, 0, 0), SHELF_Y, CATWALK_TOP_Y, "CLIMB\nOUT")


func _add_ladder(base: Vector3, fwd: Vector3, y_bottom: float, y_top: float, caption: String) -> void:
	"""A climbable ladder whose rails stand on the plane through `base`; the climber faces `fwd`
	and steps off onto whatever is past the top (catwalk deck / tank rim)."""
	var root := Node3D.new()
	root.position = Vector3(base.x, y_bottom, base.z)
	add_child(root)
	var height := y_top + 0.04 - y_bottom
	_gallery.ladder(root, height, fwd, caption)
	var body := StaticBody3D.new()
	body.name = "LadderBody"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.70, y_top - y_bottom, 0.10)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(base.x, (y_top + y_bottom) * 0.5, base.z)
	body.rotation.y = atan2(-fwd.x, -fwd.z)
	add_child(body)
	var f := Vector3(fwd.x, 0, fwd.z).normalized()
	_ladder_zones.append({
		"anchor": Vector3(base.x, 0.0, base.z),
		"fwd": f,
		"right": f.cross(Vector3.UP).normalized(),
		"y_min": y_bottom,
		"y_max": y_top,
		"rung": 0.30 * height / 8.28,
	})


func _build_diving_board(side: float) -> void:
	"""A springy board bolted to the catwalk, reaching 2.3m out over the water."""
	# The collider stays put (stable footing); only the visible plank flexes and wobbles.
	var anchor_x := side * (TANK_MAX_X + 0.55)
	var board_len := 2.85
	var board_w := 0.62
	var body := StaticBody3D.new()
	body.name = "DivingBoard%s" % ("East" if side > 0 else "West")
	body.position = Vector3(anchor_x, CATWALK_TOP_Y + 0.07, BOARD_Z)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(board_len, 0.10, board_w)
	cs.shape = bs
	cs.position = Vector3(-side * board_len * 0.5, 0.0, 0.0)
	body.add_child(cs)
	add_child(body)
	var pivot := Node3D.new()
	pivot.name = "Flex"
	pivot.position = body.position
	add_child(pivot)
	var plank := _gallery.place(pivot,"spring")
	plank.scale.x = -side
	_gallery.place(self,"hinge",Vector3(anchor_x+side*.05,CATWALK_TOP_Y+.07,BOARD_Z))
	var roller := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.06
	rm.bottom_radius = 0.06
	rm.height = board_w + 0.1
	rm.material = _gold_mat
	roller.mesh = rm
	roller.rotation.x = PI * 0.5
	roller.position = Vector3(side * (TANK_MAX_X - 0.02), CATWALK_TOP_Y - 0.02, BOARD_Z)
	add_child(roller)
	_boards.append({
		"pivot": pivot, "side": side, "len": board_len, "half_w": board_w * 0.5,
		"angle": 0.0, "spin": 0.0, "charge": 0.0, "on": false, "air_vy": 0.0, "creak_cd": 0.0,
	})


func _board_under_player(b: Dictionary) -> float:
	"""0..1 position along the board if Alice is standing on it, else -1."""
	var p := _player.global_position
	var pv: Node3D = b["pivot"]
	var along := (pv.global_position.x - p.x) * float(b["side"])
	if along < 0.0 or along > float(b["len"]) + 0.2:
		return -1.0
	if absf(p.z - BOARD_Z) > float(b["half_w"]) + 0.2:
		return -1.0
	if absf(p.y - (pv.global_position.y + 0.05)) > 0.35:
		return -1.0
	return clampf(along / float(b["len"]), 0.0, 1.0)


func _update_diving_boards(delta: float) -> void:
	var air_before := _air_time
	_air_time = 0.0 if _player.is_on_floor() else _air_time + delta
	for b in _boards:
		var u := _board_under_player(b)
		var standing := u >= 0.0 and _player.is_on_floor()
		var was_on: bool = b["on"]
		b["creak_cd"] = maxf(0.0, float(b["creak_cd"]) - delta)
		if standing and not was_on:
			var impact := maxf(0.0, -float(b["air_vy"]))
			if impact > 2.6 and u > 0.45 and air_before > 0.2:
				# Landing on the end of the board bounces you back up, a little higher each time.
				b["charge"] = minf(1.0, float(b["charge"]) + 0.34)
				b["spin"] = float(b["spin"]) + impact * 0.09 * u
				_player.velocity.y = impact * 0.72 + 1.2 * float(b["charge"])
				b["bounced"] = true
				SoundManager.play_sfx("diving_board_boing", lerpf(0.9, 1.25, float(b["charge"])), -4.0)
			elif float(b["creak_cd"]) <= 0.0:
				SoundManager.play_sfx("diving_board_creak", randf_range(0.9, 1.1), -9.0)
				b["creak_cd"] = 0.6
				b["spin"] = float(b["spin"]) + 0.25 * u
		elif was_on and not standing and _player.velocity.y > 1.0 and (not bool(b.get("bounced", false)) or Input.is_action_pressed("jump")):
			# Take-off: jump from the board (or hold jump as you bounce) and it launches her,
			# higher after a few bounces.
			b["bounced"] = false
			var launch := float(_player.jump_velocity) * (1.55 + 0.55 * float(b["charge"])) * lerpf(0.75, 1.0, clampf(u if u >= 0.0 else 1.0, 0.0, 1.0))
			_player.velocity.y = maxf(_player.velocity.y, launch)
			_player.air_push = Vector3(-float(b["side"]) * 1.8, 0.0, 0.0)
			_player.air_push_t = 0.9
			b["spin"] = float(b["spin"]) - 1.6
			SoundManager.play_sfx("diving_board_boing", lerpf(0.95, 1.2, float(b["charge"])), -2.0)
			b["charge"] = 0.0
		if not standing and not was_on:
			pass
		elif was_on and not standing:
			b["bounced"] = false
		if not standing and _player.is_on_floor():
			b["charge"] = 0.0
		b["on"] = standing
		b["air_vy"] = _player.velocity.y if not _player.is_on_floor() else 0.0
		# Damped spring: sags under her weight, wobbles after every bounce.
		var rest := 0.07 * u if standing else 0.0
		var ang := float(b["angle"])
		var spin := float(b["spin"])
		spin += (-(ang - rest) * 150.0 - spin * 5.5) * delta
		ang = clampf(ang + spin * delta, -0.16, 0.2)
		b["angle"] = ang
		b["spin"] = spin
		(b["pivot"] as Node3D).rotation.z = ang * float(b["side"])


func _build_ten_crystal_exhibit_aquariums() -> void:
	"""10 Illuminated Crystal-Clear Subtly-Blue Wall Exhibit Aquariums (5 West wall, 5 East wall)
	with wavy 3D water surface, caustic sandbed, mini coral & kelp decor, hood lighting, and rising micro-bubbles!"""
	_exhibit_tanks.clear()
	var ex_glass := StandardMaterial3D.new()
	ex_glass.albedo_color = Color(0.11, 0.36, 0.53, 0.063)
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

		_gallery.place(tank_root,"exhibit")

		# Caustic sandbed floor inside exhibit tank
		var esand := MeshInstance3D.new()
		var epm := BoxMesh.new()
		epm.size = Vector3(1.78, 0.06, 0.78)
		epm.material = ex_sand_mat
		esand.mesh = epm
		esand.position = Vector3(0.0, 0.94, 0.0)
		tank_root.add_child(esand)

		var garden := preload("res://scripts/aquarium_room/Grotto.gd").new()
		garden.name = "PocketReef"
		tank_root.add_child(garden)
		garden.exhibit(tank_root,i)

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
		elight.light_energy = .38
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
		bsm.radial_segments = 8
		bsm.rings = 5
		bsm.material = _bubble_material(1.98)
		ebub.scale_amount_min = .52
		ebub.scale_amount_max = 1.28
		ebub.preprocess = ebub.lifetime
		ebub.mesh = bsm
		tank_root.add_child(ebub)

		# Species nameplate above hood (starts unclaimed until first fish is deposited!)
		var lbl := Label3D.new()
		lbl.text = "Open exhibit\nDeposit any fish"
		lbl.position = Vector3(0,2.322,.561)
		lbl.font = CuteUI.get_body_font()
		lbl.font_size = 42
		lbl.pixel_size = .00208
		lbl.modulate = Color("fff1bc")
		lbl.outline_size = 0
		lbl.shaded = false
		tank_root.add_child(lbl)

		var fish_holder := Node3D.new()
		fish_holder.position = Vector3(0.0, 1.48, 0.0)
		tank_root.add_child(fish_holder)
		# glows when there's a fish for it in the net basket
		var glow := MatchGlow.make(Vector3(1.88, 1.22, 0.88), 0.09, 0.16)
		glow.position = Vector3(0.0, 1.49, 0.0)
		tank_root.add_child(glow)
		add_child(tank_root)

		_exhibit_tanks.append({
			"species_idx": -1,
			"node": tank_root,
			"label": lbl,
			"fish_holder": fish_holder,
			"count": 0,
			"swimmers": [],
			"glow": glow,
		})


var _glow_t := 0.0


## Lights up the exhibit for each kind of fish in the net basket. A kind with no exhibit yet
## lights the nearest open one.
func update_match_glows() -> void:
	var kinds := {}
	for s in _caught_fish:
		kinds[s] = true
	var open_for := -1
	for s in kinds.keys():
		var claimed := false
		for et in _exhibit_tanks:
			if int(et["species_idx"]) == int(s):
				claimed = true
				break
		if not claimed:
			open_for = int(s)
			break
	var nearest := -1
	if open_for >= 0 and _player:
		var best := INF
		for ti in _exhibit_tanks.size():
			var et: Dictionary = _exhibit_tanks[ti]
			if int(et["species_idx"]) < 0:
				var d := (et["node"] as Node3D).global_position.distance_squared_to(_player.global_position)
				if d < best:
					best = d
					nearest = ti
	for ti in _exhibit_tanks.size():
		var et: Dictionary = _exhibit_tanks[ti]
		var g: MatchGlow = et.get("glow")
		if g == null:
			continue
		var s_idx := int(et["species_idx"])
		if s_idx >= 0 and kinds.has(s_idx) and int(et["count"]) < AquariumCatalog.FISH_PER_SPECIES:
			g.set_on(true, (AquariumCatalog.get_species(s_idx)["color"] as Color).lightened(0.15))
		elif ti == nearest:
			g.set_on(true, (AquariumCatalog.get_species(open_for)["color"] as Color).lightened(0.35), 0.6)
		else:
			g.set_on(false)


## The quarantine tank in the south-west corner (story: Helen's number on a soaked note).
var _murky_tank: MurkyTank


func _build_murky_tank() -> void:
	_murky_tank = MurkyTank.new()
	_murky_tank.name = "MurkyTank"
	_murky_tank.position = Vector3(-10.45, 0.0, 10.25)
	_murky_tank.rotation_degrees.y = 90.0
	_murky_tank.toast = func(msg: String): _show_toast(msg, 3.5)
	add_child(_murky_tank)
	PeripheralHaunt.attach(self, [Vector3(-8.4, 0.0, -2.5), Vector3(8.4, 0.0, -2.5), Vector3(-8.4, 0.0, 6.0), Vector3(8.4, 0.0, 6.0)] as Array[Vector3])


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
			# Replace the pixel materials directly. A second override layer leaves
			# stale material handles when a populated cabinet is unloaded.
			for surface in mi.mesh.get_surface_count():
				mi.set_surface_override_material(surface, smat)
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
			anchor = _open_water(anchor)
			_fish_schools.append({
				"species_idx": s_idx, "pref_y": pref_y, "goal": anchor,
				"goal_t": _rng.randf_range(0.5, 4.0), "center": anchor, "avg_vel": Vector3.ZERO, "n": 0,
			})
		for k in range(n_loose):
			var school := first_school + (k % n_schools)
			var anchor: Vector3 = _fish_schools[school]["goal"]
			var pos := _open_water((anchor + Vector3(_rng.randf_range(-1.1, 1.1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.8, 0.8))).clamp(lo, hi))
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
			if bool(f["caught"]) and fi != _scooped_index:
				for z in range(16):
					buf[o + z] = 0.0
				continue
			var b := Basis.from_euler(_f_rot[fi]).scaled(Vector3.ONE * float(f["scale"]))
			var p := _f_pos[fi]
			if fi == _scooped_index:
				p = _scoop_position(p)
				b = b.scaled(Vector3.ONE * (1. - smoothstep(.234, NET_STOW, _net_time)))
			buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = p.x
			buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = p.y
			buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = p.z
			buf[o + 12] = float(f["stroke"])
			if fi == _scooped_index:
				buf[o + 12] += _net_time * 25.0
			buf[o + 13] = float(f["amp"]); buf[o + 14] = float(f["turn_bend"]); buf[o + 15] = float(f["tint"])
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
	_player.hide_fp_arms = true # the net is held up in first person: no swinging arms under it
	add_child(_player)


func _setup_net_splash_and_drip_fx() -> void:
	_net_vm = Curios.piece("dipnet", 1)
	_net_vm.scale = Vector3.ONE * .91
	var weave := Curios.piece("weave", 5)
	_net_vm.add_child(weave)
	var mesh := weave.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	_net_weave = mesh.material_override as ShaderMaterial
	_net_vm.position = NET_REST
	_net_vm.rotation_degrees = NET_ANGLES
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
	_ribbon.mount(_hud_layer,"fish")
	_prompt_panel = _ribbon.prompt
	_hud_prompt = _ribbon.main
	_hud_sub = _ribbon.sub
	_toast_panel = _ribbon.toast
	_basket_lbl = Ribbon.label(_ribbon.tray,16,_ribbon.accent,true)
	_pellet_lbl = Ribbon.label(_ribbon.tray,15,Ribbon.Art.MILK)
	_ribbon.tray.add_theme_constant_override("separation",20)
	_ribbon.hand.show()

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
	_ribbon.notify(msg)
	_toast_timer = dur


func _sync_pixel_shader() -> void:
	if _pixel_overlay == null:
		return
	_pixel_overlay.visible = GameState.pixel_camera_enabled
	if _pixel_overlay.material is ShaderMaterial:
		(_pixel_overlay.material as ShaderMaterial).set_shader_parameter("pixel_size", GameState.pixel_size)


var _door_plug: StaticBody3D
var _door_sill: StaticBody3D
var _door_open_nodes: Node3D


## The Water Door: once bought, the glass plug and the sill step in that bay give way to a gold
## arch, a shimmering water curtain and a little ramp up onto the reef shelf.
func _sync_water_door() -> void:
	if _door_plug == null:
		return
	var open := GameState.has_aquarium_water_door()
	_door_plug.collision_layer = 0 if open else 1
	_door_sill.collision_layer = 0 if open else 1
	_door_sill.visible = not open
	if not open:
		if _door_open_nodes:
			_door_open_nodes.queue_free()
			_door_open_nodes = null
		return
	if _door_open_nodes:
		return
	var root := Node3D.new()
	root.name = "WaterDoor"
	root.position = Vector3(DOOR_X, 0.0, TANK_MAX_Z)
	add_child(root)
	_door_open_nodes = root
	var gold: Material = _gold_mat
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.14, DOOR_H + 0.1, 0.26)
		pm.material = gold
		post.mesh = pm
		post.position = Vector3(side * (DOOR_W * 0.5 + 0.02), (DOOR_H + 0.1) * 0.5, 0.0)
		root.add_child(post)
	var arch := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = DOOR_W * 0.5 - 0.05
	tm.outer_radius = DOOR_W * 0.5 + 0.09
	tm.rings = 32
	tm.ring_segments = 10
	tm.material = gold
	arch.mesh = tm
	arch.rotation.x = PI * 0.5
	arch.position = Vector3(0.0, DOOR_H - 0.02, 0.0)
	arch.scale = Vector3(1.0, 1.0, 0.55)
	root.add_child(arch)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(DOOR_W + 0.18, 0.12, 0.26)
	lm.material = gold
	lintel.mesh = lm
	lintel.position = Vector3(0.0, DOOR_H, 0.0)
	root.add_child(lintel)
	# the water curtain: you can see the reef through it, and it ripples
	var curtain := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(DOOR_W, DOOR_H - 0.22)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 uv = UV;
	float w = sin(uv.y * 26.0 - TIME * 3.1 + sin(uv.x * 9.0 + TIME) * 1.6) * 0.5 + 0.5;
	float rim = 1.0 - smoothstep(0.0, 0.09, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)));
	ALBEDO = mix(vec3(0.20, 0.70, 0.86), vec3(0.78, 1.0, 0.98), w * 0.55 + rim * 0.45);
	ALPHA = 0.16 + w * 0.10 + rim * 0.30;
}"""
	var cmat := ShaderMaterial.new()
	cmat.shader = sh
	cq.material = cmat
	curtain.mesh = cq
	curtain.position = Vector3(0.0, 0.22 + (DOOR_H - 0.22) * 0.5, 0.02)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(curtain)
	# a gentle ramp up from the gallery floor, then a landing over the tank's footing onto the shelf
	var rise := 0.27
	var run := 0.95
	var ang := atan2(rise, run)
	var land_d := 0.62
	var ramp := StaticBody3D.new()
	ramp.name = "DoorRamp"
	var rlen := run / cos(ang)
	ramp.position = Vector3(0.0, rise * 0.5 - 0.05 / cos(ang), 0.40 + run * 0.5)
	ramp.rotation.x = ang
	var rcs := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(DOOR_W, 0.10, rlen)
	rcs.shape = rbs
	ramp.add_child(rcs)
	var rmi := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = rbs.size
	rbm.material = _frame_mat
	rmi.mesh = rbm
	ramp.add_child(rmi)
	root.add_child(ramp)
	var landing := StaticBody3D.new()
	landing.name = "DoorLanding"
	landing.position = Vector3(0.0, rise - 0.05, 0.40 - land_d * 0.5)
	var lcs := CollisionShape3D.new()
	var lbs := BoxShape3D.new()
	lbs.size = Vector3(DOOR_W, 0.10, land_d)
	lcs.shape = lbs
	landing.add_child(lcs)
	var lmi := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = lbs.size
	lbm.material = gold
	lmi.mesh = lbm
	landing.add_child(lmi)
	root.add_child(landing)
	var sign := Label3D.new()
	sign.text = "Water Door"
	sign.font = CuteUI.get_body_font()
	sign.font_size = 40
	sign.pixel_size = 0.0028
	sign.modulate = Color("fff1bc")
	sign.outline_size = 0
	sign.position = Vector3(0.0, DOOR_H + 0.62, 0.16)
	root.add_child(sign)


func _on_upgrades_changed() -> void:
	_sync_water_door()
	if _phone != null:
		_phone.refresh_badge()
	if _player:
		_player.swim_speed_mult = GameState.get_aquarium_swim_mult()
	_update_hud_counters()


func _update_hud_counters() -> void:
	var sorted := 0
	var filled := 0
	for et in _exhibit_tanks:
		if int(et["count"]) >= AquariumCatalog.FISH_PER_SPECIES:
			filled += 1
		sorted += int(et["count"])
	var total := AquariumCatalog.FISH_SPECIES.size() * AquariumCatalog.FISH_PER_SPECIES
	GameState.aquarium_sorted = sorted
	GameState.aquarium_total = total
	GameState.aquarium_progress_updated.emit(sorted, total)

	_ribbon.balance(GameState.aquarium_doubloons)
	_ribbon.progress(sorted,total,filled,_exhibit_tanks.size(),"tanks")
	if _basket_lbl:
		_basket_lbl.text = "Basket  %d / %d" % [_caught_fish.size(), GameState.get_aquarium_basket_cap()]
	if _pellet_lbl:
		var sp := AquariumCatalog.get_species(_selected_pellet_idx)
		var cnt := GameState.get_pellet_count(str(sp["id"]))
		_pellet_lbl.text = "[Scroll / RMB]  %s pellets  (%d)" % [str(sp["name"]), cnt]

	if sorted >= total and total > 0 and not _room_completed_triggered:
		_room_completed_triggered = true
		var unlocked := GameState.complete_room("aquarium_gallery")
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		if _murky_tank:
			get_tree().create_timer(4.0).timeout.connect(_murky_tank.turn)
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
	_shop_ui.open_shop(not via_phone)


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


func _advance_net(delta: float) -> void:
	if _net_time < NET_RESET and _net_time + delta >= NET_RESET:
		_net_weave.set_shader_parameter("drag", 0.)
	_net_time = minf(_net_time + delta, NET_RESET)
	var t := _net_time
	# Lower the net out of view while both hands are on a ladder.
	_net_stow = move_toward(_net_stow, 1.0 if _player.is_on_ladder else 0.0, delta * 3.5)
	var rest := NET_REST + Vector3.UP * sin(Time.get_ticks_msec() * .003) * .008
	rest += Vector3(0.12, -0.75, 0.15) * smoothstep(0.0, 1.0, _net_stow)
	_net_vm.visible = _net_stow < 0.99
	if t >= NET_RESET:
		_net_vm.position = rest
		_net_vm.rotation_degrees = NET_ANGLES
		_scooped_index = -1
		return

	# Strike below the fish, pass through the aim point, then turn the wrist
	# up and left. Returning on a separate arc keeps the catch clear of the aim.
	var target := Vector3.FORWARD * NET_REACH
	var lifted := Vector3(-.117, .126, -1.411)
	var strike_angles := Vector3(31, 19, 32)
	var lift_angles := Vector3(37, 28, 6)
	var rim: Vector3
	var angles: Vector3
	var drag: float
	if t < NET_CONTACT:
		var u := t / NET_CONTACT
		rim = _net_start.bezier_interpolate(_net_start + Vector3(-.086,-.068,-.15),
			target + Vector3(.132,-.141,.054), target, u)
		angles = _net_start_angles.lerp(strike_angles, u * (2.0 - u))
		drag = sin(u * 2.5)
	elif t < NET_LIFT:
		var u := (t - NET_CONTACT) / (NET_LIFT - NET_CONTACT)
		rim = target.bezier_interpolate(target + Vector3(-.086,.092,-.035),
			Vector3(-.15,.138,-1.58), lifted, u)
		angles = strike_angles.lerp(lift_angles, smoothstep(0.,1.,u))
		drag = lerpf(sin(2.5), -.88, smoothstep(0.,1.,u))
	else:
		var u := (t - NET_LIFT) / (NET_RESET - NET_LIFT)
		var end := rest + Basis.from_euler(NET_ANGLES * (PI / 180.)) * (NET_RIM * _net_vm.scale)
		rim = lifted.bezier_interpolate(Vector3(-.035,.096,-.996),
			end + Vector3(-.03,.036,0), end, u)
		angles = lift_angles.lerp(NET_ANGLES, smoothstep(0.,1.,u))
		drag = -.88 * (1. - u) * (1. - u)
	_net_vm.rotation_degrees = angles
	_net_vm.position = rim - _net_vm.basis * NET_RIM
	_net_weave.set_shader_parameter("drag", drag)
	if t >= NET_STOW:
		_scooped_index = -1


# Scoring stays on click. Keep the caught fish's existing school slot visible
# through contact and draw it into the moving pouch before it goes to the basket.
func _scoop_position(start: Vector3) -> Vector3:
	var depth := smoothstep(NET_CONTACT, NET_LIFT, _net_time)
	var pocket := NET_RIM + Vector3(.01, -.133, -.038) * depth
	return start.lerp(to_local(_net_vm.to_global(pocket)), smoothstep(.069, NET_CONTACT, _net_time))


func _swing_net() -> void:
	if _player.is_on_ladder:
		return
	_net_start = _net_vm.transform * NET_RIM
	_net_start_angles = _net_vm.rotation_degrees
	_net_time = 0.
	_scooped_index = -1
	SoundManager.play_sfx("net_swoosh", randf_range(0.95, 1.12), -4.0)
	var cap := GameState.get_aquarium_basket_cap()
	if _caught_fish.size() >= cap:
		_show_toast("Net basket full (%d/%d)! Deposit fish into their wall Exhibit Aquariums!" % [_caught_fish.size(), cap], 2.2)
		return

	var cam := _player.camera
	var reach_center := cam.global_position + (-cam.global_transform.basis.z) * NET_REACH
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
			_scooped_index = fi
	if not best_f.is_empty():
		best_f["caught"] = true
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


func _ladder_fit(lz: Dictionary, p: Vector3) -> Vector2:
	"""(sideways offset, distance in front of the ladder plane) for Alice relative to a ladder."""
	var rel := p - (lz["anchor"] as Vector3)
	rel.y = 0.0
	return Vector2(rel.dot(lz["right"]), -rel.dot(lz["fwd"]))


func _update_ladder_grab(p: Vector3) -> void:
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var look := -_player.global_basis.z
	look.y = 0.0
	look = look.normalized()
	var keep: Dictionary = {}
	if not _active_ladder.is_empty():
		var lz := _active_ladder
		var fit := _ladder_fit(lz, p)
		var above_top := p.y > float(lz["y_max"]) + 0.25
		var stepped_over := fit.y < -0.2 and p.y > float(lz["y_max"]) - 0.4
		var backed_off := fit.y > 0.95 or absf(fit.x) > 0.6
		var climbed_down := _player.is_on_floor() and p.y < float(lz["y_min"]) + 0.15 and iv.y > 0.2
		if not (above_top or stepped_over or backed_off or climbed_down or p.y < float(lz["y_min"]) - 0.3):
			keep = lz
	if keep.is_empty():
		for lz in _ladder_zones:
			var fit := _ladder_fit(lz, p)
			if absf(fit.x) > 0.45 or fit.y < -0.1 or fit.y > 0.8:
				continue
			if p.y < float(lz["y_min"]) - 0.2 or p.y > float(lz["y_max"]) - 0.3:
				continue
			var facing := look.dot(lz["fwd"]) > 0.35
			if facing and (iv.y < -0.3 or Input.is_action_pressed("jump")):
				keep = lz
				break
	_active_ladder = keep
	_player.is_on_ladder = not keep.is_empty()
	if _player.is_on_ladder:
		_player.ladder_forward = keep["fwd"]
		_player.ladder_anchor = keep["anchor"]
		_player.ladder_bottom_y = keep["y_min"]
		_player.ladder_top_y = keep["y_max"]
		_player.ladder_rung = keep["rung"]


func _update_ladders_water_and_drip(delta: float) -> void:
	var p := _player.global_position

	# 1. Ladders: grab one by walking into it (or pressing Space) while facing it.
	_update_ladder_grab(p)

	# 2. Check if Alice is inside the 2.5-story Main Aquarium water!
	var in_tank_xz := (p.x > TANK_MIN_X + 0.08 and p.x < TANK_MAX_X - 0.08 and p.z > TANK_MIN_Z + 0.08 and p.z < TANK_MAX_Z - 0.08)
	var in_water := in_tank_xz and (p.y < TANK_WATER_Y - 0.22)

	if in_water != _was_in_water:
		var impact_spd := absf(_player.velocity.y) + 2.2
		_was_in_water = in_water
		_player.is_underwater = in_water
		_underwater_tint.visible = in_water
		SoundManager.tone.dive(in_water,0.)
		_trigger_water_splash(p, impact_spd, in_water)
		if in_water and impact_spd > 8.0:
			SoundManager.play_sfx("dive_splash_big", randf_range(0.92, 1.06), -1.0)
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
	if in_water:
		# The cave gets darker and bluer the deeper she swims.
		var deep := clampf((SHELF_Y - _player.camera.global_position.y) / (SHELF_Y - TANK_FLOOR_Y), 0.0, 1.0)
		SoundManager.tone.dive(true,deep)
		_underwater_tint.color = Color(0.06, 0.44, 0.68, 0.22).lerp(Color(0.015, 0.10, 0.26, 0.48), deep)
	if in_water and in_water == _was_in_water:
		_bubble_sfx_cd -= delta
		if _bubble_sfx_cd <= 0.0:
			_bubble_sfx_cd = randf_range(2.0, 4.2)
			SoundManager.play_sfx("bubble_pop_%d" % (randi() % 2), randf_range(0.88, 1.15), -10.0)

		# 3. FOOLPROOF TOP-RIM VAULT / CLIMB-OUT ASSIST:
		# When swimming near the water surface (y > TANK_WATER_Y - 1.15) near ANY rim of the tank and pressing Space (Jump),
		# vault Alice smoothly out onto the nearest catwalk or front gallery deck so she can NEVER get stuck!
		if p.y > TANK_WATER_Y - 1.15 and not _is_paused and not _ui_open and Input.is_action_pressed("jump"):
			var deck_z := clampf(p.z, TANK_MIN_Z + 0.4, CATWALK_FRONT_Z - 0.4)
			if absf(deck_z - BOARD_Z) < 0.8:
				deck_z = BOARD_Z + (0.9 if p.z > BOARD_Z else -0.9)
			if p.x > TANK_MAX_X - 1.35:
				_player.global_position = Vector3(TANK_MAX_X + 0.78, CATWALK_TOP_Y + 0.08, deck_z)
				_player.velocity = Vector3(1.2, 1.5, 0.0)
			elif p.x < TANK_MIN_X + 1.35:
				_player.global_position = Vector3(TANK_MIN_X - 0.78, CATWALK_TOP_Y + 0.08, deck_z)
				_player.velocity = Vector3(-1.2, 1.5, 0.0)
			elif p.z > TANK_MAX_Z - 1.25:
				# Vault over the front rim onto the nearer catwalk.
				var side_x := (TANK_MAX_X + 0.78) if p.x >= 0.0 else (TANK_MIN_X - 0.78)
				_player.global_position = Vector3(side_x, CATWALK_TOP_Y + 0.08, CATWALK_FRONT_Z - 0.6)
				_player.velocity = Vector3(0.0, 1.4, 0.0)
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
			sc["goal"] = _open_water(Vector3(
				_rng.randf_range(TANK_MIN_X + 1.4, TANK_MAX_X - 1.4),
				clampf(float(sc["pref_y"]) + _rng.randf_range(-1.9, 1.9), TANK_FLOOR_Y + 0.9, TANK_WATER_Y - 0.8),
				_rng.randf_range(TANK_MIN_Z + 1.2, TANK_MAX_Z - 1.2)
			))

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

		# Rock: the reef shelf slab and the pillars / buttresses / boulders.
		if pos.z > SHELF_BACK_Z - 0.7 and pos.y > SHELF_UNDER_Y - 0.7 and pos.y < SHELF_Y + 0.6:
			var up_d := SHELF_Y + 0.6 - pos.y
			var down_d := pos.y - (SHELF_UNDER_Y - 0.7)
			var back_d := pos.z - (SHELF_BACK_Z - 0.7)
			if back_d < minf(up_d, down_d):
				steer.z -= back_d * 6.0
			elif up_d < down_d:
				steer.y += up_d * 6.0
			else:
				steer.y -= down_d * 6.0
		for ob in _rock_columns:
			if pos.y > ob.w:
				continue
			var off := Vector2(pos.x - ob.x, pos.z - ob.y)
			var dist := off.length()
			if dist < ob.z and dist > 0.001:
				var push := off / dist * (ob.z - dist) * 5.0
				steer.x += push.x
				steer.z += push.y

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
		# never inside rock
		if pos.z > SHELF_BACK_Z - 0.25 and pos.y > SHELF_UNDER_Y - 0.25 and pos.y < SHELF_Y + 0.25:
			pos.y = SHELF_Y + 0.25 if pos.y > (SHELF_Y + SHELF_UNDER_Y) * 0.5 else SHELF_UNDER_Y - 0.25
		for ob in _rock_columns:
			if pos.y < ob.w:
				var off := Vector2(pos.x - ob.x, pos.z - ob.y)
				var core := ob.z * 0.62
				if off.length() < core:
					off = (off.normalized() if off.length() > 0.001 else Vector2.RIGHT) * core
					pos.x = ob.x + off.x
					pos.z = ob.y + off.y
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


func _open_water(v: Vector3) -> Vector3:
	"""Nudge a point out of the reef shelf and the rock columns."""
	if v.z > SHELF_BACK_Z - 0.6 and v.y > SHELF_UNDER_Y - 0.6 and v.y < SHELF_Y + 0.7:
		v.y = SHELF_Y + 0.8 if v.y > (SHELF_Y + SHELF_UNDER_Y) * 0.5 else SHELF_UNDER_Y - 0.8
	for ob in _rock_columns:
		if v.y < ob.w:
			var off := Vector2(v.x - ob.x, v.z - ob.y)
			if off.length() < ob.z:
				off = (off.normalized() if off.length() > 0.001 else Vector2.RIGHT) * (ob.z + 0.1)
				v.x = clampf(ob.x + off.x, TANK_MIN_X + 0.6, TANK_MAX_X - 0.6)
				v.z = clampf(ob.y + off.y, TANK_MIN_Z + 0.6, TANK_MAX_Z - 0.6)
	return v


func fish_world_position(i: int) -> Vector3:
	return global_transform * _f_pos[i]


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	_update_ladders_water_and_drip(delta)
	_update_diving_boards(delta)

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

	_advance_net(delta)
	_update_boids_fish_ai(delta)
	_glow_t -= delta
	if _glow_t <= 0.0:
		_glow_t = 0.15
		update_match_glows()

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

	if col and col.has_meta("cave_shop"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Captain Clink's Dive Shop"
		_hud_sub.text = "[E / LMB] Browse pellets and dive gear"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			$CaveShop.greet()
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
