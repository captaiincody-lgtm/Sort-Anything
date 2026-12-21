class_name GarageRoomController
extends Node3D

## Dad's garage: the one room that isn't a fantasy. No shopkeeper, no magic helpers.
## 628 real things to put away or throw out, 8 stains and drifts to clean, and ideas instead of
## money: Alice earns ideas by working and thinks up better ways to sort as she struggles.
## When the garage is spotless, the folder under the big heap is the last memory.
##
## [LMB]/[E] pick up, put away, throw out    hold [E] clean    [RMB] put down    [T] notebook
## Destinations: pegboard (tools), parts organizer (fasteners), three shelves (car & paint,
## sports & fun, yard & garden), the trash can and the KEEP box.

signal exit_to_hallway_requested()
signal exit_to_house_requested()

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
const HX := 3.6
const HZ := 4.0
const CEIL := 3.0
const REACH := 3.1
const SEED := 504
const BENCH_Y := 0.905
const PEG_CENTER := Vector3(0.4, 1.7, -3.975)
const PEG_SIZE := Vector2(2.4, 1.3)
const ORGANIZER_POS := Vector3(2.3, 1.0, -3.86)
const SHELF_Z := [-2.7, -1.35, 0.0]
const SHELF_X := 3.33
const SHELF_LEVELS := [0.12, 0.6, 1.08, 1.56]
const TRASH_POS := Vector3(-2.95, 0.0, 3.25)
const KEEP_POS := Vector3(-1.95, 0.0, 3.4)
const FOLDER_POS := Vector3(-0.65, 0.012, 0.35)
const HOUSE_DOOR_POS := Vector3(-3.58, 0.0, -2.6)

## Where the mess lies. [center x, z, radius, y (floor or bench), {category: weight}]
const ZONES := [
	[-0.6, 0.35, 0.95, 0.0, {"tools": 1.0, "fasteners": 0.6, "auto": 1.0, "yard": 1.0, "sports": 1.0, "trash": 1.6, "keep": 1.0}],
	[0.4, -3.62, 0.0, BENCH_Y, {"tools": 2.0, "fasteners": 1.6, "trash": 0.6}],
	[0.5, -2.75, 0.75, 0.0, {"tools": 1.0, "fasteners": 1.4, "trash": 0.8}],
	[-2.35, -2.55, 0.65, 0.0, {"tools": 1.2, "auto": 0.6, "trash": 0.6, "keep": 0.6}],
	[2.25, -1.1, 0.75, 0.0, {"auto": 1.6, "sports": 1.2, "trash": 0.7}],
	[1.75, 2.35, 0.8, 0.0, {"yard": 1.6, "sports": 0.8, "trash": 1.0}],
	[-2.5, 1.35, 0.7, 0.0, {"trash": 1.6, "keep": 1.0, "sports": 0.5}],
	[1.25, -2.0, 0.32, 0.0, {"fasteners": 3.0}],
]
## [kind (0 oil, 1 dust), x, z, radius]
const MESSES := [
	[0, 0.3, 1.0, 0.55], [0, -0.25, 2.65, 0.4], [0, 1.35, 0.05, 0.36], [0, -1.65, -1.05, 0.3],
	[0, 0.9, -2.8, 0.3], [1, -0.9, -3.0, 0.42], [1, 2.6, -0.55, 0.36], [1, -2.7, 2.35, 0.34],
]

var kinds: Array[String] = []
var _kind_of := PackedInt32Array()
var _slot_of := PackedInt32Array()
var _state := PackedInt32Array()     # 0 loose, 1 held, 2 placed
var _dest_of := PackedInt32Array()   # placed: destination index
var _xf: Array[Transform3D] = []     # loose transform
var _piles := preload("res://scripts/garage_room/GaragePiles.gd").new()
var _boxes: Array[AABB] = []
var _contacts: MultiMesh
var _mm: Array[MultiMesh] = []
var _mmi: Array[MultiMeshInstance3D] = []
var _size: Array[Vector3] = []       # per kind: scaled AABB size
var _dests: Array[Dictionary] = []
var _messes: Array[Dictionary] = []
var _hand: Array[int] = []
var _st: Dictionary                  # GameState.garage_state
var _player: FirstPersonController
var _ribbon
var _notebook: GarageNotebook
var _binder_ui: TrinketBinderUI
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _ui_open := false
var _is_paused := false
var _toast_t := 0.0
var _save_t := 0.0
var _aim_item := -1
var _aim_dest := -1
var _aim_mess := -1
var _cleaning_sfx := 0.0
var _folder: Node3D
var _folder_spot: StoryHotspot
var _flicker: OmniLight3D
var _flicker_mat: StandardMaterial3D
var _flicker_t := 3.0
var _peg_mat: ShaderMaterial
var _labels: Array[Label3D] = []
var _completed := false


# ═════════════════════════════════════════════════════════════════════════
func _ready() -> void:
	SoundManager.enter_room("garage", "garage")
	SoundManager.abrupt_stop_music()
	_st = GameState.garage_state
	for k in ["ideas", "known", "available", "counters", "claims", "state", "dest", "messes", "fractions", "kept_seen"]:
		if not _st.has(k):
			_st[k] = {} if k in ["counters", "claims", "fractions"] else ([] if k in ["known", "available", "state", "dest", "messes", "kept_seen"] else 0)
	_setup_environment()
	_build_shell()
	_build_furniture()
	_build_destinations()
	_build_messes()
	_spawn_items()
	_restore()
	_piles.settle(_state, _xf, true)
	_setup_player()
	_setup_ui()
	_build_story_spots()
	_refresh_all()
	_completed = GameState.is_room_completed("dads_garage")
	_sync_folder()
	_toast("Dad's garage. It's... a lot. [LMB] Pick up  [E] Put away  [T] Ideas", 6.0)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.03, 0.035)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("adbfda")
	e.ambient_light_energy = 0.135
	e.ssao_enabled = true
	e.ssao_radius = 0.6
	e.ssao_intensity = 1.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	env.environment = e
	add_child(env)


# ── shell ────────────────────────────────────────────────────────────────
func _mat(col: Color, rough := 0.85, tex_noise := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if tex_noise:
		var nt := NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.frequency = 0.06
		nt.noise = fn
		nt.seamless = true
		nt.width = 256
		nt.height = 256
		m.albedo_texture = nt
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.5, 0.5, 0.5)
		m.albedo_color = col * Color(1.25, 1.25, 1.25)
	return m


func _solid(size: Vector3, at: Vector3, mat: Material = null, yaw := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = at
	sb.rotation_degrees.y = yaw
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	if mat:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		sb.add_child(mi)
	add_child(sb)
	return sb


func _put(id: String, at: Vector3, yaw := 0.0, grime := 0.45) -> Node3D:
	var p := StoryPieces.piece(id, grime)
	p.position = at
	p.rotation_degrees.y = yaw
	add_child(p)
	return p


func _build_shell() -> void:
	var concrete := ShaderMaterial.new()
	concrete.shader = preload("res://assets/shaders/outdoor.gdshader")
	concrete.set_shader_parameter("kind", 2)
	concrete.set_shader_parameter("tint", Vector3(0.56, 0.56, 0.55))
	var floor := _solid(Vector3(HX * 2 + 0.4, 0.2, HZ * 2 + 0.4), Vector3(0, -0.1, 0), concrete)
	floor.name = "Floor"
	var drywall := ShaderMaterial.new()
	drywall.shader = preload("res://assets/shaders/garage_wall.gdshader")
	var ceiling := ShaderMaterial.new()
	ceiling.shader = preload("res://assets/shaders/garage_wall.gdshader")
	ceiling.set_shader_parameter("board", Vector3(0.5, 0.49, 0.46))
	_solid(Vector3(HX * 2 + 0.4, 0.2, HZ * 2 + 0.4), Vector3(0, CEIL + 0.1, 0), ceiling)
	# walls: bare drywall above a painted block band (the shader draws both)
	for side in [-1.0, 1.0]:
		_solid(Vector3(0.2, CEIL, HZ * 2), Vector3(side * (HX + 0.1), CEIL * 0.5, 0), drywall)
	_solid(Vector3(HX * 2 + 0.4, CEIL, 0.2), Vector3(0, CEIL * 0.5, -HZ - 0.1), drywall)
	# south wall around the big door
	var dw := 2.9
	var seg := (HX * 2 - dw) * 0.5
	for side in [-1.0, 1.0]:
		_solid(Vector3(seg, CEIL, 0.2), Vector3(side * (dw * 0.5 + seg * 0.5), CEIL * 0.5, HZ + 0.1), drywall)
	_solid(Vector3(dw, CEIL - 2.3, 0.2), Vector3(0, 2.3 + (CEIL - 2.3) * 0.5, HZ + 0.1), drywall)
	_solid(Vector3(dw, 2.3, 0.1), Vector3(0, 1.15, HZ + 0.06))
	_put("garage/big_door_inside", Vector3(0, 0, HZ - 0.01), 180.0, 0.3)
	# opener rail + motor
	_solid(Vector3(0.08, 0.06, 3.0), Vector3(0, CEIL - 0.12, HZ - 1.7), _mat(Color("4b4f55"), 0.5, false))
	_solid(Vector3(0.45, 0.22, 0.5), Vector3(0, CEIL - 0.22, HZ - 3.3), _mat(Color("d8d4cc"), 0.6, false))
	# lights: two shop lights (one flickers) and a shaded bench light
	_put("garage/fluorescent", Vector3(-1.1, CEIL - 0.03, -0.7), 0.0, 0.2)
	var f2 := _put("garage/fluorescent", Vector3(1.2, CEIL - 0.03, 1.6), 90.0, 0.2)
	_light(Vector3(-1.1, CEIL - 0.25, -0.7), Color("d2e5ff"), 0.89, 7.5, true)
	_flicker = _light(Vector3(1.2, CEIL - 0.25, 1.6), Color("c1dcff"), 0.73, 7.0, false)
	for mi in f2.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override == StoryPieces.glow():
			_flicker_mat = StoryPieces.glow().duplicate()
			(mi as MeshInstance3D).material_override = _flicker_mat
	_put("garage/fittings", Vector3.ZERO)
	_workshop_notes()
	_light(Vector3(0.4, 2.34, -3.12), Color("ffcc83"), .81, 3.9, true)
	_light(Vector3(-2.1, 1.87, -2.41), Color("ffd096"), .26, 2.5, false)
	_light(Vector3(0, 1.95, 3.56), Color("a6ceff"), .35, 2.9, false)


func _workshop_notes() -> void:
	var plates := ["BVR  402", "AUG  91", "GRN  228", "MAY  04", "HLY  873", "JUN  08"]
	for i in plates.size():
		var plate := _label(plates[i], Vector3(-1.1 + i * .44, 2.713, 3.933), 180, 64)
		plate.font = preload("res://assets/fonts/VarelaRound-Regular.ttf")
		plate.pixel_size = .00094
		plate.modulate = Color("212533") if i in [1, 3] else Color("ffeeca")
		plate.visible = true
	for i in SHELF_Z.size():
		var tag := _label(["AUTO", "SPORT", "GARDEN"][i], Vector3(3.066, 1.87, SHELF_Z[i]), -90, 64)
		tag.font = preload("res://assets/fonts/Sniglet-ExtraBold.ttf")
		tag.pixel_size = .0016
		tag.modulate = Color("ffedc7")
		tag.visible = true
	var sign := _label("MOTOR  SERVICE", Vector3(.4, 2.66, -3.903), 0, 64)
	sign.font = preload("res://assets/fonts/Sniglet-ExtraBold.ttf")
	sign.pixel_size = .00164
	sign.modulate = Color("ffe9ab")
	sign.visible = true
	var notes := ["Alice's bike\n26 in tubes", "Pick her up\nat four!", "oil + filter\nat 92,000", "Save the tin\nfor screws"]
	for i in notes.size():
		var note := _label(notes[i], Vector3(-1.056, 2.074 - i * .264, -3.905), 0, 48)
		note.pixel_size = .00076
		note.rotation.z = .04 * sin(i * 7.0)
		note.visible = true
	var heights := [1.03, 1.19, 1.34, 1.52, 1.663]
	var ages := ["Alice 4", "Alice 6", "Alice 9", "Alice 12", "Alice 16"]
	for i in ages.size():
		var mark := _label(ages[i], Vector3(-3.489, heights[i] + .027, -2.0), 90, 48)
		mark.pixel_size = .00071
		mark.modulate = Color("253352")
		mark.visible = true


func _light(at: Vector3, col: Color, energy: float, rng: float, shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	add_child(l)
	return l


func _build_furniture() -> void:
	# north wall: bench, pegboard, tool chest, organizer
	_put("garage/workbench", Vector3(0.4, 0, -3.62))
	_solid(Vector3(2.4, 0.9, 0.7), Vector3(0.4, 0.45, -3.62))
	_put("garage/tool_chest", Vector3(-1.55, 0, -3.68), 0.0, 0.3)
	_solid(Vector3(0.72, 1.05, 0.5), Vector3(-1.55, 0.52, -3.68))
	var peg := MeshInstance3D.new()
	var pm := QuadMesh.new()
	pm.size = PEG_SIZE
	peg.mesh = pm
	_peg_mat = ShaderMaterial.new()
	_peg_mat.shader = preload("res://assets/shaders/pegboard.gdshader")
	peg.material_override = _peg_mat
	peg.position = PEG_CENTER
	add_child(peg)
	_put("garage/parts_organizer", ORGANIZER_POS, 0.0, 0.2)
	# east wall: three shelves, the yard rack, mower, bike
	for z in SHELF_Z:
		_put("garage/metal_shelf", Vector3(SHELF_X, 0, z), -90.0, 0.3)
		for sx in [-1.0, 1.0]:
			_solid(Vector3(0.45, 1.85, 0.04), Vector3(SHELF_X, 0.92, z + sx * 0.6))
	_put("garage/yard_rack", Vector3(HX - 0.02, 0, 1.75), -90.0, 0.4)
	_put("garage/lawn_mower", Vector3(2.75, 0, 1.95), -100.0, 0.5)
	_solid(Vector3(0.7, 0.6, 0.7), Vector3(2.75, 0.3, 1.95))
	_put("garage/soil_bags", Vector3(3.15, 0, 0.95), -90.0, 0.5)
	_put("garage/kid_bike", Vector3(2.9, 0, 3.3), 5.0, 0.3)
	_solid(Vector3(0.9, 0.7, 0.4), Vector3(2.9, 0.35, 3.3))
	_put("garage/tires", Vector3(3.05, 0, -3.5), 0.0, 0.5)
	_solid(Vector3(0.7, 0.65, 0.7), Vector3(3.05, 0.33, -3.5))
	_put("garage/paint_stack", Vector3(2.35, 0, -3.5), 20.0, 0.4)
	# west wall: house door, water heater, fridge, boxes, trash and keep box
	_put("garage/house_door", HOUSE_DOOR_POS, 90.0, 0.25)
	_solid(Vector3(0.6, 0.16, 1.1), Vector3(-3.3, 0.08, HOUSE_DOOR_POS.z))
	_put("garage/water_heater", Vector3(-3.2, 0, -0.95), 0.0, 0.3)
	_solid(Vector3(0.6, 1.5, 0.6), Vector3(-3.2, 0.75, -0.95))
	_put("garage/old_fridge", Vector3(-3.2, 0, 0.25), 90.0, 0.25)
	_solid(Vector3(0.72, 1.7, 0.72), Vector3(-3.2, 0.85, 0.25))
	_put("garage/boxes_2", Vector3(-3.15, 0, 1.25), 85.0, 0.25)
	_put("garage/boxes_1", Vector3(-3.1, 0, 2.15), 95.0, 0.25)
	_solid(Vector3(0.7, 1.4, 1.8), Vector3(-3.15, 0.7, 1.7))
	_put("garage/step_ladder", Vector3(-3.3, 0, -3.55), 60.0, 0.3)
	_put("garage/shop_vac", Vector3(-2.85, 0, -1.75), 30.0, 0.4)
	_solid(Vector3(0.5, 0.6, 0.5), Vector3(-2.85, 0.3, -1.75))
	_put("garage/broom", Vector3(-3.45, 0, 2.85), -90.0, 0.3)
	_put("garage/boxes_0", Vector3(-2.6, 0, -3.55), 10.0, 0.25)
	_solid(Vector3(0.65, 1.1, 0.5), Vector3(-2.6, 0.55, -3.55))
	_put("garage/cord_coil", Vector3(1.397, BENCH_Y, -3.79), 0.0, 0.2)
	_put("garage/cooler", Vector3(-0.9, 0, 3.55), 0.0, 0.3)
	_solid(Vector3(0.62, 0.42, 0.4), Vector3(-0.9, 0.21, 3.55))
	# more junk: bags nobody took out, a tipped box, papers, offcuts, a bucket
	_put("garage/junk_bags", Vector3(-2.45, 0, 2.55), 30.0, 0.2)
	_solid(Vector3(0.9, 0.5, 0.8), Vector3(-2.35, 0.25, 2.5))
	_put("garage/junk_bags", Vector3(1.9, 0, 3.4), -70.0, 0.2)
	_solid(Vector3(0.8, 0.5, 0.7), Vector3(1.95, 0.25, 3.35))
	_put("garage/open_box", Vector3(-1.2, 0, -0.6), 140.0, 0.3)
	_put("garage/open_box", Vector3(1.65, 0, 0.9), -30.0, 0.3)
	_put("garage/newspapers", Vector3(-2.2, 0, -0.35), 20.0, 0.3)
	_put("garage/newspapers", Vector3(-2.15, 0.2, -0.3), 75.0, 0.3)
	_put("garage/lumber", Vector3(3.3, 0, -3.75), -45.0, 0.3)
	_put("garage/bucket", Vector3(2.05, 0, -0.35), 0.0, 0.5)
	_put("garage/boxes_0", Vector3(-3.2, 1.7, 0.25), 80.0, 0.25)    # on the fridge
	_put("garage/boxes_2", Vector3(-1.55, 1.05, -3.68), -6.0, 0.25)  # on the tool chest
	_put("garage/tote", Vector3(-3.15, 1.45, -0.95), 90.0, 0.3)       # on the water heater
	_put("garage/soil_bags", Vector3(0.9, 0, 2.15), 160.0, 0.5)


# ── destinations ─────────────────────────────────────────────────────────
func _dest_body(size: Vector3, at: Vector3, idx: int) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1 | 4
	sb.position = at
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.set_meta("garage_dest", idx)
	add_child(sb)
	return sb


func _label(text: String, at: Vector3, yaw := 0.0, size := 26) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = preload("res://assets/fonts/dad_handwriting.ttf")
	l.font_size = size
	l.pixel_size = 0.0022
	l.modulate = Color("1c1a1e")
	l.outline_size = 0
	l.position = at
	l.rotation_degrees.y = yaw
	l.visible = false
	add_child(l)
	_labels.append(l)
	return l


func _add_dest(d: Dictionary) -> int:
	d["idx"] = _dests.size()
	if not d.has("claim"):
		d["claim"] = ""
	d["count"] = 0
	_dests.append(d)
	return d["idx"]


func _build_destinations() -> void:
	# pegboard: 2 columns x 3 rows of zones, 12 hooks each, tools hang vertically
	var zw := PEG_SIZE.x * 0.5
	var zh := PEG_SIZE.y / 3.0
	var left := PEG_CENTER.x - PEG_SIZE.x * 0.5
	var top := PEG_CENTER.y + PEG_SIZE.y * 0.5
	for row in 3:
		for col in 2:
			var spots: Array[Transform3D] = []
			for j in 12:
				var x := left + col * zw + 0.05 + j * 0.095 + 0.0475
				var y := top - row * zh - zh * 0.5
				spots.append(Transform3D(Basis(), Vector3(x, y, PEG_CENTER.z + 0.03)))
			var i := _add_dest({"type": "peg", "cat": "tools", "spots": spots, "zone": [row, col]})
			_dest_body(Vector3(zw, zh, 0.12), Vector3(left + col * zw + zw * 0.5, top - row * zh - zh * 0.5, PEG_CENTER.z + 0.06), i)
			_dests[i]["label"] = _label("", Vector3(left + col * zw + zw * 0.5, top - row * zh - 0.03, PEG_CENTER.z + 0.012))
	# parts organizer: five drawers, fasteners pile inside behind the clear fronts
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 7
	for r in 5:
		var y := ORGANIZER_POS.y + 0.01 + r * 0.146 + 0.073
		var front := StoryPieces.piece("garage/organizer_drawer", 0.05)
		front.position = Vector3(ORGANIZER_POS.x, y, ORGANIZER_POS.z + 0.135)
		add_child(front)
		var spots: Array[Transform3D] = []
		for j in 60:
			var p := Vector3(ORGANIZER_POS.x + rng.randf_range(-0.38, 0.38), y - 0.055 + float(j / 20) * 0.012, ORGANIZER_POS.z + rng.randf_range(-0.08, 0.1))
			spots.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)), p))
		var i := _add_dest({"type": "drawer", "cat": "fasteners", "spots": spots})
		_dest_body(Vector3(0.88, 0.14, 0.3), Vector3(ORGANIZER_POS.x, y, ORGANIZER_POS.z + 0.02), i)
		_dests[i]["label"] = _label("", Vector3(ORGANIZER_POS.x + 0.3, y + 0.01, ORGANIZER_POS.z + 0.146), 0.0, 22)
	# shelves: auto, fun, yard. Each level holds one kind, two rows of four (or three).
	var cats := ["auto", "sports", "yard"]
	for s in 3:
		var z0: float = SHELF_Z[s]
		for lv in 4:
			var y: float = SHELF_LEVELS[lv] + 0.0125
			var spots: Array[Transform3D] = []
			for j in 8:
				var col := j % 4
				var row := j / 4
				spots.append(Transform3D(Basis.from_euler(Vector3(0, -PI * 0.5 + (0.2 if row == 1 else -0.1), 0)),
					Vector3(SHELF_X + (-0.1 if row == 0 else 0.1), y, z0 - 0.42 + col * 0.28)))
			var i := _add_dest({"type": "level", "cat": cats[s], "spots": spots, "shelf": s})
			_dest_body(Vector3(0.45, 0.44 if lv < 3 else 0.3, 1.18), Vector3(SHELF_X, y + 0.2, z0), i)
			_dests[i]["label"] = _label("", Vector3(SHELF_X - 0.252, y - 0.03, z0), -90.0, 20)
	# trash and keep
	var trash_can := _put("garage/trash_can", TRASH_POS, 20.0, 0.5)
	trash_can.name = "TrashCan"
	var ti := _add_dest({"type": "trash", "cat": "trash", "spots": []})
	_dest_body(Vector3(0.66, 1.1, 0.66), TRASH_POS + Vector3(0, 0.55, 0), ti)
	_put("garage/keep_box", KEEP_POS, -8.0, 0.1)
	var kspots: Array[Transform3D] = []
	for j in 12:
		kspots.append(Transform3D(Basis.from_euler(Vector3(0, j * 0.9, 0)), KEEP_POS + Vector3(-0.2 + (j % 4) * 0.13, 0.03 + (j / 4) * 0.08, -0.12 + ((j / 2) % 2) * 0.2)))
	var ki := _add_dest({"type": "keep", "cat": "keep", "spots": kspots})
	_dest_body(Vector3(0.64, 0.45, 0.5), KEEP_POS + Vector3(0, 0.22, 0), ki)


# ── messes ───────────────────────────────────────────────────────────────
func _build_messes() -> void:
	for i in MESSES.size():
		var m: Array = MESSES[i]
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(m[3] * 2.2, m[3] * 2.2)
		mi.mesh = q
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/floor_mess.gdshader")
		mat.set_shader_parameter("kind", int(m[0]))
		mat.set_shader_parameter("seed", float(i) * 3.7)
		mi.material_override = mat
		mi.position = Vector3(m[1], 0.004 + i * 0.0005, m[2])
		mi.rotation.y = i * 1.3
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_messes.append({"kind": int(m[0]), "pos": Vector3(m[1], 0, m[2]), "r": float(m[3]), "progress": 0.0, "mat": mat})


# ── items ────────────────────────────────────────────────────────────────
func _spawn_items() -> void:
	kinds.clear()
	for k in GarageCatalog.KINDS:
		kinds.append(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var spills: Array[Vector3] = []
	for n in 16:
		var z := _pick_zone(rng, "fasteners")
		var zone: Array = ZONES[z]
		if float(zone[2]) == 0.0:
			spills.append(Vector3(float(zone[0]) + rng.randf_range(-1.0, 1.0), float(zone[3]), float(zone[1]) + rng.randf_range(-0.15, 0.2)))
		else:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * float(zone[2])
			spills.append(Vector3(float(zone[0]) + cos(a) * r, float(zone[3]), float(zone[1]) + sin(a) * r))
	for ki in kinds.size():
		var kind := kinds[ki]
		var def: Dictionary = GarageCatalog.KINDS[kind]
		var mesh := StoryPieces.item_mesh(kind)
		var sc := float(def["scale"])
		var aabb := mesh.get_aabb()
		_size.append(aabb.size * sc)
		_boxes.append(AABB(aabb.position * sc, aabb.size * sc))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = int(def["count"])
		for li in mm.instance_count:
			mm.set_instance_color(li, Color.WHITE)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = StoryPieces.paint(0.25)
		mmi.name = "Items_" + kind
		add_child(mmi)
		_mm.append(mm)
		_mmi.append(mmi)
		var cat := str(def["cat"])
		for li in int(def["count"]):
			var z := _pick_zone(rng, cat)
			var zone: Array = ZONES[z]
			var p: Vector3
			if cat == "fasteners":
				# screws and bolts lie in spills: a knocked-over coffee can here, a handful there
				var sp: Vector3 = spills[rng.randi() % spills.size()]
				var a2 := rng.randf() * TAU
				var r2 := sqrt(rng.randf()) * 0.16
				p = sp + Vector3(cos(a2) * r2, 0, sin(a2) * r2)
			elif float(zone[2]) == 0.0:
				p = Vector3(float(zone[0]) + rng.randf_range(-1.1, 1.1), float(zone[3]), float(zone[1]) + rng.randf_range(-0.22, 0.25))
			else:
				var a := rng.randf() * TAU
				var r := sqrt(rng.randf()) * float(zone[2])
				p = Vector3(float(zone[0]) + cos(a) * r, float(zone[3]), float(zone[1]) + sin(a) * r)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
			_kind_of.append(ki)
			_slot_of.append(li)
			_state.append(0)
			_dest_of.append(-1)
			_xf.append(Transform3D(b, p))
	_piles.setup(_xf, _boxes, _kind_of)
	# Contact shade for small objects below the resolution of the ceiling shadow maps.
	var shade := MultiMeshInstance3D.new()
	_contacts = MultiMesh.new()
	_contacts.transform_format = MultiMesh.TRANSFORM_3D
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_contacts.mesh = plane
	_contacts.instance_count = _state.size()
	shade.multimesh = _contacts
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/garage_contact.gdshader")
	shade.material_override = material
	add_child(shade)


func _pick_zone(rng: RandomNumberGenerator, cat: String) -> int:
	var total := 0.0
	for z in ZONES:
		total += float((z[4] as Dictionary).get(cat, 0.0))
	var r := rng.randf() * total
	for i in ZONES.size():
		r -= float((ZONES[i][4] as Dictionary).get(cat, 0.0))
		if r <= 0.0:
			return i
	return 0


func _item_xf(i: int) -> Transform3D:
	match _state[i]:
		0:
			return _xf[i]
		2:
			var d: Dictionary = _dests[_dest_of[i]]
			var spots: Array = d["spots"]
			if spots.is_empty():
				return Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -20, 0))
			var n := _spot_index(i)
			var t: Transform3D = spots[n % spots.size()]
			var kind := kinds[_kind_of[i]]
			var sc := float(GarageCatalog.KINDS[kind]["scale"])
			var b := t.basis
			if d["type"] == "peg":
				# hang it: the item's length (X) points down, its face toward the room
				b = Basis(Vector3(0, 0, 1), -PI * 0.5) * Basis(Vector3(1, 0, 0), PI * 0.5)
				var box := _boxes[_kind_of[i]]
				var center := t.origin + Vector3(0, PEG_SIZE.y / 6.0 - .067 - box.size.x * .5, 0)
				return Transform3D(b.scaled(Vector3.ONE * sc), center - b * box.get_center())
			return Transform3D(b.scaled(Vector3.ONE * sc), t.origin)
	return Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -20, 0))


## Placed items keep their order inside a destination (computed once per refresh).
var _spot_cache := PackedInt32Array()


func _spot_index(i: int) -> int:
	return _spot_cache[i] if i < _spot_cache.size() else 0


func _refresh_items() -> void:
	_spot_cache.resize(_state.size())
	var order := {}
	for d in _dests:
		d["count"] = 0
	var placed_order: Array = _st.get("order", [])
	# items placed earlier keep their spot; use the saved placement order when there is one
	var seen := {}
	for v in placed_order:
		var i := int(v)
		if i >= 0 and i < _state.size() and _state[i] == 2 and not seen.has(i):
			seen[i] = true
			var di := _dest_of[i]
			_spot_cache[i] = int(order.get(di, 0))
			order[di] = int(order.get(di, 0)) + 1
	for i in _state.size():
		if _state[i] == 2 and not seen.has(i):
			var di := _dest_of[i]
			_spot_cache[i] = int(order.get(di, 0))
			order[di] = int(order.get(di, 0)) + 1
	for di in order:
		_dests[di]["count"] = order[di]
	var light_kinds := {}
	if _known("work_light"):
		for h in _hand:
			light_kinds[_kind_of[h]] = true
	for i in _state.size():
		var mm := _mm[_kind_of[i]]
		var li := _slot_of[i]
		_refresh_item(i)
		var glow := 1.0 if (_state[i] == 0 and light_kinds.has(_kind_of[i])) else 0.0
		mm.set_instance_custom_data(li, Color(glow, 0, 0, 0))


func _refresh_item(i: int) -> void:
	_mm[_kind_of[i]].set_instance_transform(_slot_of[i], _item_xf(i))
	var piece := _piles.pieces[i]
	if _state[i] != 0 or _xf[i].origin.y + piece.bottom > piece.surface + .07:
		_contacts.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -10, 0)))
		return
	var width := piece.half * 3.2 + Vector2(.019, .019)
	var axes := _xf[i].basis.orthonormalized().scaled_local(Vector3(width.x, 1, width.y))
	var at := Vector3(piece.center.x, piece.surface + .002, piece.center.y)
	_contacts.set_instance_transform(i, Transform3D(axes, at))


# ── save / restore ───────────────────────────────────────────────────────
func _restore() -> void:
	var st: Array = _st["state"]
	var de: Array = _st["dest"]
	if st.size() == _state.size():
		for i in _state.size():
			_state[i] = 2 if int(st[i]) == 2 else 0
			_dest_of[i] = int(de[i]) if i < de.size() else -1
			if _state[i] == 2 and (_dest_of[i] < 0 or _dest_of[i] >= _dests.size()):
				_state[i] = 0
		for row in _st.get("drops", []):
			if not row is Array or row.size() != 5:
				continue
			var idx := int(row[0])
			if idx < 0 or idx >= _state.size() or _state[idx] == 2:
				continue
			var pos := Vector3(float(row[1]), BENCH_Y if row[2] else 0.0, float(row[3]))
			_drop_at(idx, pos, float(row[4]), false)
	var claims: Dictionary = _st["claims"]
	for k in claims:
		var di := int(k)
		if di >= 0 and di < _dests.size():
			_dests[di]["claim"] = str(claims[k])
	var ms: Array = _st["messes"]
	for i in mini(ms.size(), _messes.size()):
		_messes[i]["progress"] = float(ms[i])


func _save(write := true) -> void:
	var st: Array = []
	var de: Array = []
	for i in _state.size():
		st.append(2 if _state[i] == 2 else 0)
		de.append(_dest_of[i] if _state[i] == 2 else -1)
	_st["state"] = st
	_st["dest"] = de
	var drops := []
	for i in _piles.moved:
		if _state[i] != 2:
			var t := _xf[i]
			drops.append([i, t.origin.x, _piles.pieces[i].surface > 0.0, t.origin.z, atan2(-t.basis.x.z, t.basis.x.x)])
	_st["drops"] = drops
	var claims := {}
	for d in _dests:
		if str(d["claim"]) != "":
			claims[str(d["idx"])] = d["claim"]
	_st["claims"] = claims
	var ms: Array = []
	for m in _messes:
		ms.append(m["progress"])
	_st["messes"] = ms
	GameState.garage_state = _st
	if write:
		GameState.save_game()


# ── player & UI ──────────────────────────────────────────────────────────
func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.default_floor_surface = "stone"
	_player.position = Vector3(0, 0.1, HZ - 0.9)
	_player.held_visual_factory = func(t: int) -> Node3D:
		var mi := MeshInstance3D.new()
		mi.mesh = StoryPieces.item_mesh(kinds[t])
		mi.material_override = StoryPieces.paint(0.15)
		var longest := maxf(_size[t].x, maxf(_size[t].y, _size[t].z)) / float(GarageCatalog.KINDS[kinds[t]]["scale"])
		mi.scale = Vector3.ONE * clampf(0.1 / maxf(longest, 0.01), 0.3, 2.6)
		return mi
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
	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	_ribbon = Ribbon.new()
	_ribbon.mount(hud, "garage")
	_notebook = GarageNotebook.new()
	_notebook.state = _st
	_notebook.closed.connect(_close_modals)
	_notebook.idea_learned.connect(_on_idea_learned)
	add_child(_notebook)
	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_modals)
	add_child(_binder_ui)
	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_close_pause)
	_pause_ui.return_hallway_requested.connect(func():
		_close_pause()
		_leave_outside())
	add_child(_pause_ui)


func _sync_pixel_shader() -> void:
	if _pixel_overlay == null:
		return
	_pixel_overlay.visible = GameState.pixel_camera_enabled
	if _pixel_overlay.material is ShaderMaterial:
		(_pixel_overlay.material as ShaderMaterial).set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		(_pixel_overlay.material as ShaderMaterial).set_shader_parameter("pixel_size", GameState.pixel_size)


func _toast(msg: String, dur := 3.0, tint := Color("f0a85a")) -> void:
	_ribbon.notify(msg, tint)
	_toast_t = dur


# ── story spots: doors, the calendar, the folder ─────────────────────────
func _build_story_spots() -> void:
	var out := StoryHotspot.make(Vector3(2.9, 2.2, 0.3), func(): return [] if not _hand.is_empty() else ["The Big Door", "[E] Go back outside"], _leave_outside)
	out.position = Vector3(0, 1.1, HZ - 0.1)
	add_child(out)
	var house := StoryHotspot.make(Vector3(0.3, 2.1, 1.0), _house_door_prompt, _leave_to_house)
	house.position = HOUSE_DOOR_POS + Vector3(0.12, 1.05, 0)
	add_child(house)
	# Dad's calendar: every Saturday says CLEAN GARAGE, crossed out
	var cal := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(0.42, 0.56)
	cal.mesh = cq
	var cm := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/story/garage_calendar.png"):
		cm.albedo_texture = load("res://assets/textures/story/garage_calendar.png")
	cm.roughness = 0.9
	cal.material_override = cm
	cal.position = Vector3(-2.75, 1.65, -HZ + 0.012)
	add_child(cal)
	var cs := StoryHotspot.make(Vector3(0.5, 0.6, 0.1), func(): return ["Dad's Calendar", "[E] Look"],
		func(): MemoryViewer.show_pages(self, [{"texture": "res://assets/textures/story/garage_calendar.png", "title": "Dad's Calendar",
			"text": "Two years old. Every Saturday says CLEAN GARAGE, and every one is crossed out.", "button": "Close  [E]"}]))
	cs.position = cal.position + Vector3(0, 0, 0.05)
	add_child(cs)
	# the folder, under where the big heap was
	_folder = StoryPieces.piece("story/manila_folder", 0.6)
	_folder.position = FOLDER_POS
	_folder.rotation_degrees.y = 23.0
	add_child(_folder)
	var glint := OmniLight3D.new()
	glint.light_color = Color("ffe9b0")
	glint.light_energy = 0.6
	glint.omni_range = 1.0
	glint.position = Vector3(0, 0.35, 0)
	_folder.add_child(glint)
	_folder_spot = StoryHotspot.make(Vector3(0.45, 0.25, 0.4), _folder_prompt, _take_folder)
	_folder_spot.position = FOLDER_POS + Vector3(0, 0.1, 0)
	add_child(_folder_spot)


func _house_door_prompt() -> Array:
	if not _hand.is_empty():
		return []
	if GameState.story_flag("garage_house_door"):
		return ["Door to the House", "[E] Go inside"]
	return ["Door to the House", "[E] Unlock it and go inside"]


func _folder_prompt() -> Array:
	if not _folder.visible:
		return []
	return ["A Folder", "[E] Pick it up"]


func _take_folder() -> void:
	if not _folder.visible:
		return
	_folder.visible = false
	GameState.record_memory("divorce_folder")
	MemoryViewer.show_memory(self, "divorce_folder")


func _sync_folder() -> void:
	_folder.visible = _completed and not GameState.has_discovered_photo("divorce_folder")


func _leave_outside() -> void:
	_save()
	SoundManager.play_sfx("garage_door", 1.15, -6.0)
	_player.input_locked = true
	exit_to_hallway_requested.emit()


func _leave_to_house() -> void:
	_save()
	GameState.set_story_flag("garage_house_door", true)
	SoundManager.play_sfx("key_turn", 1.0, -4.0)
	_player.input_locked = true
	exit_to_house_requested.emit()


# ── modals ───────────────────────────────────────────────────────────────
func _close_modals() -> void:
	_ui_open = false
	if _binder_ui.visible:
		_binder_ui.visible = false
	if _notebook.visible:
		_notebook.visible = false
	get_tree().paused = false
	_player.input_locked = false
	_player.set_mouse_captured(true)
	_refresh_all()


func _open_notebook() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	get_tree().paused = true
	_notebook.open()


func _open_pause() -> void:
	_save(false)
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _st != null and not _state.is_empty():
			_save(what == NOTIFICATION_WM_CLOSE_REQUEST)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _ui_open:
			_close_modals()
		elif not _is_paused:
			_open_pause()
		get_viewport().set_input_as_handled()
		return
	if _is_paused:
		return
	if event.is_action_pressed("toggle_shop"):
		if not _ui_open:
			_open_notebook()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_binder"):
		if _binder_ui.visible:
			_close_modals()
		elif not _ui_open:
			_ui_open = true
			_player.input_locked = true
			_player.set_mouse_captured(false)
			_binder_ui.open_binder()
		get_viewport().set_input_as_handled()
		return
	if _ui_open:
		return
	if event.is_action_pressed("secondary_action") and not _hand.is_empty():
		_put_down()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_player.set_mouse_captured(true)


# ═════════════════════════════════════════════════════════════════════════
# The work
# ═════════════════════════════════════════════════════════════════════════
func _known(id: String) -> bool:
	return (_st["known"] as Array).has(id)


func _count(key: String, n := 1) -> void:
	var c: Dictionary = _st["counters"]
	c[key] = int(c.get(key, 0)) + n
	_check_ideas()


func _check_ideas() -> void:
	var c: Dictionary = _st["counters"]
	var avail: Array = _st["available"]
	for d in GarageCatalog.IDEAS:
		var id: String = d["id"]
		if avail.has(id):
			continue
		var when: Array = d["when"]
		if int(c.get(when[0], 0)) >= int(when[1]):
			avail.append(id)
			SoundManager.play_sfx("idea_ding", 1.0, -5.0)
			_toast("An idea: %s.  [T] Open the notebook" % str(d["name"]).to_lower(), 4.5, Color("ffe08a"))
			_ribbon.note.text = "\"%s\"" % d["thought"]
			_ribbon.note.show()
			_note_t = 7.0


var _note_t := 0.0


func _earn(points: float) -> void:
	var f: Dictionary = _st["fractions"]
	var acc := float(f.get("ideas", 0.0)) + points
	var whole := floori(acc)
	f["ideas"] = acc - whole
	_st["ideas"] = int(_st["ideas"]) + whole


func _on_idea_learned(id: String) -> void:
	var d := GarageCatalog.idea(id)
	_ribbon.note.text = "\"%s\"" % d["thought"]
	_ribbon.note.show()
	_note_t = 6.0
	if id == "shadow_board" or id == "labels":
		_sync_board()
	_refresh_all()


func _sync_board() -> void:
	var tools := PackedInt32Array()
	for d in _dests:
		if d["type"] == "peg":
			tools.append(["wrench", "screwdriver", "hammer", "pliers", "tape_measure", "handsaw"].find(str(d["claim"])))
	_peg_mat.set_shader_parameter("tools", tools)
	_peg_mat.set_shader_parameter("outlines", 1.0 if _known("shadow_board") else 0.0)
	for d in _dests:
		if not d.has("label"):
			continue
		var l: Label3D = d["label"]
		var claim := str(d["claim"])
		l.visible = _known("labels") and claim != ""
		if claim != "":
			l.text = str(GarageCatalog.KINDS[claim]["name"]).to_upper()


func _hand_cat() -> String:
	return "" if _hand.is_empty() else GarageCatalog.cat_of(kinds[_kind_of[_hand[0]]])


func _cap(cat: String) -> int:
	var two := _known("two_hands")
	match cat:
		"fasteners":
			return 6 + (6 if two else 0) + (12 if _known("muffin_tin") else 0) + (24 if _known("magnet") else 0)
		"trash":
			return 12 if _known("bags") else (3 if two else 2)
		_:
			return 3 if two else 1


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_ribbon.toast.hide()
	if _note_t > 0.0:
		_note_t -= delta
		if _note_t <= 0.0:
			_ribbon.note.hide()
	_flicker_light(delta)
	_save_t += delta
	if _save_t > 20.0:
		_save_t = 0.0
		_save()
	if _is_paused or _ui_open or _player.input_locked or MemoryViewer.is_open():
		return
	_piles.advance(delta, _xf, _refresh_item)
	_aim(delta)


func _flicker_light(delta: float) -> void:
	_flicker_t -= delta
	if _flicker_t <= 0.0:
		_flicker_t = randf_range(4.0, 11.0)
		SoundManager.play_sfx("flicker_hum", randf_range(0.95, 1.05), -16.0)
	var on := 1.0
	if _flicker_t < 0.5:
		on = 1.0 if fmod(_flicker_t * 23.0, 1.0) > 0.45 else 0.15
	_flicker.light_energy = 0.73 * on
	if _flicker_mat:
		_flicker_mat.albedo_color = Color(1.6, 1.5, 1.3) * maxf(on, 0.25)


func _aim(delta: float) -> void:
	var o := _player.camera.global_position
	var d := -_player.camera.global_transform.basis.z
	var hit := _player.get_aim_ray(REACH)
	var wall := REACH
	var col: Object = null
	if not hit.is_empty():
		wall = o.distance_to(hit["position"])
		col = hit.get("collider")
	if col and (col as Node).has_meta("story_hotspot"):
		_set_hint("", "")
		_aim_item = -1
		return
	_aim_dest = int((col as Node).get_meta("garage_dest")) if col and (col as Node).has_meta("garage_dest") else -1
	_aim_item = _find_item(o, d, wall + 0.25)
	_aim_mess = -1
	if not hit.is_empty() and _aim_item < 0 and _aim_dest < 0:
		var p: Vector3 = hit["position"]
		if p.y < 0.05:
			for i in _messes.size():
				var m: Dictionary = _messes[i]
				if float(m["progress"]) < 1.0 and Vector2(p.x - m["pos"].x, p.z - m["pos"].z).length() < float(m["r"]):
					_aim_mess = i
					break
	var use := Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact")
	# put away first when aiming at somewhere things go
	if not _hand.is_empty() and _aim_dest >= 0:
		var dd: Dictionary = _dests[_aim_dest]
		_set_hint(_dest_title(dd), "[E] " + ("Throw it out" if dd["type"] == "trash" else "Put it here"))
		if use:
			_deposit(_aim_dest)
		return
	if _aim_item >= 0:
		var k := kinds[_kind_of[_aim_item]]
		var cat := GarageCatalog.cat_of(k)
		var can := _hand.is_empty() or _can_add(cat, k)
		var name := str(GarageCatalog.KINDS[k]["name"])
		_set_hint(name, ("[LMB] Pick up" if can else "Hands full  ·  put away what you're holding"))
		if use and can:
			_pick(_aim_item)
		return
	if _aim_mess >= 0:
		var m: Dictionary = _messes[_aim_mess]
		var verb := "scrub the oil" if m["kind"] == 0 else "sweep it up"
		_set_hint("Oil stain" if m["kind"] == 0 else "Sawdust", "Hold [E] to " + verb)
		if Input.is_action_pressed("interact") or Input.is_action_pressed("primary_action"):
			_clean(_aim_mess, delta)
		return
	if not _hand.is_empty():
		_set_hint(_hand_title(), "[RMB] Put it down")
	else:
		_set_hint("", "")


func _set_hint(title: String, action: String) -> void:
	_ribbon.hint(title, action, Color("f0a85a"))


func _dest_title(d: Dictionary) -> String:
	match str(d["type"]):
		"peg": return "Pegboard"
		"drawer": return "Parts organizer"
		"level": return ["Car & paint shelf", "Sports shelf", "Garden shelf"][int(d["shelf"])]
		"trash": return "Trash can"
		"keep": return "KEEP box"
	return ""


func _hand_title() -> String:
	if _hand.is_empty():
		return ""
	var c := _hand_cat()
	return "Holding %d  ·  %s" % [_hand.size(), str(GarageCatalog.CATEGORIES[c]["name"]).to_lower()]


func _find_item(o: Vector3, d: Vector3, max_t: float) -> int:
	var best := -1
	var nearest := INF
	for i in _state.size():
		if _state[i] != 0:
			continue
		var t := _xf[i]
		var box := _boxes[_kind_of[i]]
		var inv := t.basis.orthonormalized().transposed()
		var ray := inv * (o - t.origin)
		var dir := inv * d
		var along := (box.get_center() - ray).dot(dir)
		if along < .15 or along > max_t:
			continue
		var pad := .042 if box.size.length() < .105 else .019
		if (ray + dir * along).distance_squared_to(box.get_center()) > pow(box.size.length() * .5 + pad * 1.74, 2):
			continue
		# Direct hits take precedence over the forgiving margin around tiny objects.
		var hit = box.intersects_ray(ray, dir)
		var penalty := 0.0
		if hit == null:
			hit = box.grow(pad).intersects_ray(ray, dir)
			penalty = .14
		if hit != null:
			var score := ray.distance_to(hit) + penalty
			if score < nearest:
				nearest = score
				best = i
	return best


func _can_add(cat: String, kind: String) -> bool:
	if _hand.is_empty():
		return true
	var hc := _hand_cat()
	if hc != cat:
		return false
	if _hand.size() >= _cap(cat):
		return false
	if cat in ["fasteners", "trash", "keep"]:
		return true
	return kinds[_kind_of[_hand[0]]] == kind


func _pick(i: int) -> void:
	var k := kinds[_kind_of[i]]
	var cat := GarageCatalog.cat_of(k)
	var picked: Array[int] = []
	if cat == "fasteners" or (cat == "trash" and _known("bags")):
		var radius := 0.14
		if cat == "fasteners":
			radius = 0.26 if _known("muffin_tin") else 0.18
			if _known("magnet"):
				radius = 0.5
		else:
			radius = 0.7
		var near: Array = []
		for j in _state.size():
			if _state[j] != 0:
				continue
			var kj := kinds[_kind_of[j]]
			if GarageCatalog.cat_of(kj) != cat:
				continue
			if cat == "fasteners" and _known("muffin_tin") and kj != k:
				continue
			var dist := _xf[j].origin.distance_to(_xf[i].origin)
			if dist <= radius:
				near.append([dist, j])
		near.sort_custom(func(a, b): return a[0] < b[0])
		var room := _cap(cat) - _hand.size()
		for e in near:
			if picked.size() >= room:
				break
			picked.append(int(e[1]))
		if not picked.has(i) and room > 0:
			picked.push_front(i)
			if picked.size() > room:
				picked.pop_back()
	else:
		picked.append(i)
	for j in picked:
		_state[j] = 1
		_hand.append(j)
		_refresh_item(j)
	_piles.settle(_state, _xf)
	if cat == "fasteners":
		SoundManager.play_sfx("screw_rattle", randf_range(0.95, 1.1), -6.0)
		if not _known("magnet"):
			_count("fasteners_by_hand", picked.size())
	elif cat == "trash":
		SoundManager.play_sfx("paper_rustle", randf_range(0.9, 1.1), -8.0)
	else:
		SoundManager.play_sfx("tool_clank_%d" % (randi() % 3), randf_range(0.95, 1.1), -9.0)
	_count("picked", picked.size())
	_refresh_hand()


func _drop_at(i: int, pos: Vector3, yaw: float, animate: bool) -> void:
	var sc := float(GarageCatalog.KINDS[kinds[_kind_of[i]]]["scale"])
	var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), pos)
	_xf[i] = _piles.drop(i, t, _boxes[_kind_of[i]], not animate, _state)
	if animate:
		_xf[i].origin.y += .28


func _put_down() -> void:
	var o := _player.global_position
	var fwd := -_player.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var base := o + fwd * 0.7
	for j in _hand:
		var p := base + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		p.y = BENCH_Y if p.z < -3.23 and p.x > -.8 and p.x < 1.6 else 0.0
		_drop_at(j, p, randf() * TAU, true)
		_state[j] = 0
		_refresh_item(j)
	_piles.settle(_state, _xf)
	_hand.clear()
	SoundManager.play_sfx("tool_clank_0", 0.8, -10.0)
	_refresh_hand()


func _deposit(di: int) -> void:
	var d: Dictionary = _dests[di]
	var cat := _hand_cat()
	var type := str(d["type"])
	if type == "trash":
		if cat != "trash":
			_toast("No, that's still good. It has a place in here somewhere.", 2.6)
			_count("wrong_spot")
			return
		_place_all(_hand.duplicate(), di)
		SoundManager.play_sfx("trash_bag", randf_range(0.95, 1.05), -4.0)
		return
	if type == "keep":
		if cat != "keep":
			_toast("That's not a keepsake. Just stuff.", 2.4)
			_count("wrong_spot")
			return
		var seen: Array = _st["kept_seen"]
		for j in _hand:
			var k := kinds[_kind_of[j]]
			if not seen.has(k):
				seen.append(k)
				_ribbon.note.text = "\"%s\"" % GarageCatalog.KEEP_LINES.get(k, "")
				_ribbon.note.show()
				_note_t = 7.0
		_place_all(_hand.duplicate(), di)
		SoundManager.play_sfx("paper_sleeve", 1.0, -6.0)
		return
	if str(d["cat"]) != cat:
		var want := str(GarageCatalog.CATEGORIES[cat]["name"]).to_lower() if cat != "" else ""
		_toast("That's not where %s go." % want, 2.4)
		_count("wrong_spot")
		return
	if type == "drawer":
		_deposit_fasteners(di)
		return
	# one kind per peg zone / shelf level
	var kind := kinds[_kind_of[_hand[0]]]
	var target := di
	var home := _home_for(kind, str(d["cat"]), type)
	if (type == "peg" and _known("shadow_board")) or (type == "level" and _known("labels")):
		if home >= 0:
			target = home
	var td: Dictionary = _dests[target]
	if str(td["claim"]) != "" and str(td["claim"]) != kind:
		_toast("That spot's for the %s." % str(GarageCatalog.KINDS[str(td["claim"])]["name"]).to_lower(), 2.4)
		_count("wrong_spot")
		return
	if str(td["claim"]) == "" and home >= 0 and home != target:
		_toast("The %s already have a spot." % str(GarageCatalog.KINDS[kind]["name"]).to_lower(), 2.4)
		_count("wrong_spot")
		return
	td["claim"] = kind
	_place_all(_hand.duplicate(), target)
	if type == "peg":
		_count("hung", 1)
		if _known("shadow_board"):
			_earn(1.0)
		SoundManager.play_sfx("tool_clank_%d" % (randi() % 3), 1.2, -6.0)
	else:
		SoundManager.play_sfx("jar_clink", randf_range(0.7, 0.9), -8.0)
	_sync_board()


func _home_for(kind: String, cat: String, type: String) -> int:
	for d in _dests:
		if str(d["type"]) == type and str(d["cat"]) == cat and str(d["claim"]) == kind:
			return int(d["idx"])
	return -1


func _deposit_fasteners(di: int) -> void:
	var d: Dictionary = _dests[di]
	var by_kind := {}
	for j in _hand:
		var k := kinds[_kind_of[j]]
		if not by_kind.has(k):
			by_kind[k] = []
		by_kind[k].append(j)
	var filed := 0
	if _known("labels"):
		for k in by_kind:
			var home := _home_for(k, "fasteners", "drawer")
			if home < 0:
				home = _first_free("drawer", "fasteners")
			if home < 0:
				continue
			_dests[home]["claim"] = k
			_place_all(by_kind[k], home)
			filed += (by_kind[k] as Array).size()
	else:
		var claim := str(d["claim"])
		if claim == "":
			# an empty drawer takes the kind there's most of that doesn't have a drawer yet
			var best := ""
			for k in by_kind:
				if _home_for(k, "fasteners", "drawer") < 0 and (best == "" or (by_kind[k] as Array).size() > (by_kind[best] as Array).size()):
					best = k
			if best == "":
				_toast("Everything in my hand already has a drawer. Which one was it?", 2.6)
				_count("wrong_spot")
				return
			d["claim"] = best
			claim = best
		if not by_kind.has(claim):
			_toast("That drawer's the %s." % str(GarageCatalog.KINDS[claim]["name"]).to_lower(), 2.4)
			_count("wrong_spot")
			return
		_place_all(by_kind[claim], di)
		filed = (by_kind[claim] as Array).size()
		if _hand.size() > 0:
			_toast("The rest are mixed in. They need their own drawers.", 2.4)
	if filed > 0:
		SoundManager.play_sfx("screw_rattle", 0.8, -5.0)
	_sync_board()


func _first_free(type: String, cat: String) -> int:
	for d in _dests:
		if str(d["type"]) == type and str(d["cat"]) == cat and str(d["claim"]) == "":
			return int(d["idx"])
	return -1


func _place_all(items: Array, di: int) -> void:
	var order: Array = _st.get("order", [])
	for v in items:
		var j := int(v)
		_state[j] = 2
		_dest_of[j] = di
		_hand.erase(j)
		order.append(j)
		var k := kinds[_kind_of[j]]
		var worth := float(GarageCatalog.KINDS[k]["worth"])
		if GarageCatalog.cat_of(k) == "fasteners":
			worth = 0.25
		_earn(worth)
		if GarageCatalog.cat_of(k) == "trash":
			_count("trashed")
	_st["order"] = order
	_refresh_all()


func _clean(mi: int, delta: float) -> void:
	var m: Dictionary = _messes[mi]
	var secs := float(GarageCatalog.MESS_SECONDS["oil" if m["kind"] == 0 else "dust"])
	if m["kind"] == 0 and _known("kitty_litter"):
		secs /= 3.0
	m["progress"] = minf(1.0, float(m["progress"]) + delta / secs)
	(m["mat"] as ShaderMaterial).set_shader_parameter("clean", m["progress"])
	_cleaning_sfx -= delta
	if _cleaning_sfx <= 0.0:
		_cleaning_sfx = 0.45
		SoundManager.play_sfx("broom_sweep", randf_range(0.9, 1.15), -8.0)
	if float(m["progress"]) >= 1.0:
		_earn(4.0)
		if m["kind"] == 0:
			_count("scrubbed")
		SoundManager.play_sfx("set_complete", 1.3, -10.0)
		_refresh_all()


# ── HUD and completion ───────────────────────────────────────────────────
func _refresh_hand() -> void:
	_ribbon.clear_hand()
	if _hand.is_empty():
		_player.update_held_candy_visual(-1, 0)
	else:
		var counts := {}
		for j in _hand:
			counts[_kind_of[j]] = int(counts.get(_kind_of[j], 0)) + 1
		for k in counts:
			var col: VBoxContainer = _ribbon.slot(true, GarageCatalog.CATEGORIES[GarageCatalog.cat_of(kinds[k])]["color"], counts[k])
			var l := Ribbon.label(col, 11, Ribbon.Art.INK)
			l.text = str(GarageCatalog.KINDS[kinds[k]]["name"])
		_player.update_held_candy_visual(_kind_of[_hand[0]], _hand.size(), false, counts)
	_refresh_items()


func _refresh_all() -> void:
	_refresh_items()
	_sync_board()
	var done := 0
	for i in _state.size():
		if _state[i] == 2:
			done += 1
	var clean := 0
	for m in _messes:
		if float(m["progress"]) >= 1.0:
			clean += 1
		(m["mat"] as ShaderMaterial).set_shader_parameter("clean", m["progress"])
	_ribbon.progress(done, _state.size(), clean, _messes.size(), "spots")
	_ribbon.balance(int(_st["ideas"]))
	if done >= _state.size() and clean >= _messes.size() and not _completed:
		_complete()


func _complete() -> void:
	_completed = true
	GameState.complete_room("dads_garage")
	SoundManager.play_sfx("set_complete", 1.0, -2.0)
	_toast("The garage is clean. Dad's going to walk in and not recognize it.", 6.0, Color("ffe08a"))
	_ribbon.note.text = "\"Huh. There's something on the floor where the big pile was.\""
	_ribbon.note.show()
	_note_t = 8.0
	_save()
	_sync_folder()


## Test helper: put everything away and clean every spot.
func debug_finish() -> void:
	for i in _state.size():
		if _state[i] != 2:
			var k := kinds[_kind_of[i]]
			var cat := GarageCatalog.cat_of(k)
			var di := -1
			for d in _dests:
				if str(d["cat"]) == cat and (str(d["claim"]) == k or (str(d["claim"]) == "" and _home_for(k, cat, str(d["type"])) < 0) or str(d["type"]) in ["trash", "keep"]):
					di = int(d["idx"])
					break
			if di < 0:
				continue
			_dests[di]["claim"] = k if str(_dests[di]["type"]) not in ["trash", "keep"] else ""
			_state[i] = 2
			_dest_of[i] = di
	_hand.clear()
	for m in _messes:
		m["progress"] = 1.0
	_refresh_all()
