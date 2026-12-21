class_name BookshopRoomController
extends Node3D

## Door 6: THE MOON & MOTH BOOKSHOP (Cozy Fantasy Bookshop)
## - Giant 2-story fantasy bookshop (26m x 24m x 9.6m) with wrap-around upper mezzanine balcony,
##   twin oak staircases, stained-glass rose window, crackling fireplace nook, and brass chandeliers.
## - 2,400 fantasy volumes across 12 genres (Grimoires, Ancient Scrolls, Witchcraft, Fairy Tales,
##   Star Charts, Alchemy, Dragon Lore, Gothic Verse, Feywild Botany, Clockwork, Sea Legends, Apocrypha).
## - Creative mechanics:
##   1. 24 Runaway Enchanted Flying Books fluttering through the rafters (catch mid-air for +8 Bookmarks).
##   2. Summonable Rolling Wooden Book Cart ([R] summon, [E] load/unload, auto-cascades into nearby bookcases!).
##   3. [Q] Moon-Moth Reading Lantern highlights matching volumes & guides you to their claimed bookcase.
##   4. Owlet Assistants swoop from the rafters to shelve claimed genres automatically.
##   5. Barnaby Quill's Moon & Moth Shop ([E] at counter or [T] on phone) with Bookmarks currency & 6 upgrades.

signal exit_to_hallway_requested()

const REACH := 3.85
const ROOM_HALF_X := 12.6
const ROOM_HALF_Z := 11.6
const MEZZ_Y := 4.15
const FLYING_COUNT := 24
const FORMS := ["grimoire", "scroll", "folio", "pocket"]

# 12 Bookcases: 6 Ground Floor + 6 Upper Mezzanine
## Story: the bookcase and shelf that end up one book short (see ShelfGap).
const STORY_CASE := 2
const STORY_TIER := 2
var _gap: ShelfGap

const BOOKCASE_SPECS: Array[Dictionary] = [
	{"pos": Vector3(-11.55, 0.0, -6.2), "rot_y": PI * 0.5, "floor": "Ground West"},
	{"pos": Vector3(-11.55, 0.0, -1.6), "rot_y": PI * 0.5, "floor": "Ground West"},
	{"pos": Vector3(-11.55, 0.0, 3.0), "rot_y": PI * 0.5, "floor": "Ground West"},
	{"pos": Vector3(11.55, 0.0, -6.2), "rot_y": -PI * 0.5, "floor": "Ground East"},
	{"pos": Vector3(11.55, 0.0, -1.6), "rot_y": -PI * 0.5, "floor": "Ground East"},
	{"pos": Vector3(11.55, 0.0, 3.0), "rot_y": -PI * 0.5, "floor": "Ground East"},
	{"pos": Vector3(-11.55, MEZZ_Y, -6.2), "rot_y": PI * 0.5, "floor": "Balcony West"},
	{"pos": Vector3(-11.55, MEZZ_Y, -1.6), "rot_y": PI * 0.5, "floor": "Balcony West"},
	{"pos": Vector3(-11.55, MEZZ_Y, 3.0), "rot_y": PI * 0.5, "floor": "Balcony West"},
	{"pos": Vector3(11.55, MEZZ_Y, -6.2), "rot_y": -PI * 0.5, "floor": "Balcony East"},
	{"pos": Vector3(11.55, MEZZ_Y, -1.6), "rot_y": -PI * 0.5, "floor": "Balcony East"},
	{"pos": Vector3(11.55, MEZZ_Y, 3.0), "rot_y": -PI * 0.5, "floor": "Balcony East"},
]

var _player: FirstPersonController
var _hud: BookHUD
var _shop_ui: BookshopShopUI
var _phone: CellPhoneHUD
var _binder_ui: TrinketBinderUI
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect

var _ui_open := false
var _is_paused := false
var _completed := false
var _time := 0.0
var _save_timer := 0.0
var _sfx_cd := 0.0
var _pull_cd := 0.0

# Book meshes extracted from Blender GLBs
var _form_meshes: Dictionary = {}  # form -> Mesh
var _loose_mmis: Dictionary = {}   # form -> MultiMeshInstance3D
var _loose_counts: Dictionary = {} # form -> int (capacity)

# Loose books data (arrays indexed by book_id)
# Each dict: {genre, form, form_idx, pos, basis, scale, active}
var _loose_books: Array[Dictionary] = []

# 24 Enchanted Flying Books
# Each dict: {genre, node, wing_phase, center, rx, rz, base_y, speed, angle, active}
var _flying_books: Array[Dictionary] = []

# 12 Bookcases
# Each dict: {idx, root, pos, rot_y, floor, genre, count, plaque, mmi, beacon}
var _bookcases: Array[Dictionary] = []

# Player held books & Rolling Cart
var _held: Dictionary = {} # genre_idx -> int
var _active_genre: int = -1

var _cart_node: Node3D
var _cart_body: StaticBody3D
var _cart_cargo_mmi: MultiMeshInstance3D
var _cart_label: Label3D
var _cart_books: Dictionary = {} # genre_idx -> int
var _cart_target: Vector3 = Vector3(-2.4, 0.0, 4.8)
var _cart_moving := false

# Barnaby Quill & Owlet Assistants
var _barnaby_owl: Node3D
var _fire_light: OmniLight3D
var _owlets: Array[Dictionary] = [] # {node, state, timer, target_book, target_case, genre, pos, start_pos}

# Moon-Moth Reading Lantern [Q]
var _lantern_timer := 0.0
var _lantern_genre := -1


func _ready() -> void:
	SoundManager.enter_room("bookshop", "parlour")
	_setup_environment()
	_extract_book_meshes()
	_build_architecture()
	_build_decorations()
	_build_bookcases()
	_build_cart()
	_setup_player()
	PeripheralHaunt.attach(self, [Vector3(-9.5, 0.0, -8.0), Vector3(9.5, 0.0, -8.0), Vector3(-9.5, 0.0, 7.5), Vector3(9.5, 0.0, 7.5), Vector3(0.0, 0.0, -9.5)] as Array[Vector3])
	_setup_books_and_restore()
	_sync_owlets()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.bookmarks_changed.connect(_on_bookmarks_changed)
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	_sync_pixel_shader()

	_completed = GameState.completed_rooms.has("cozy_bookshop")
	_refresh_hud()
	_hud.show_toast(
		"Welcome to The Moon & Moth Bookshop! [LMB] Grab books & catch flying tomes • [R] Call Book Cart • [Q] Lantern • [T] Shop",
		5.8,
		Color("5be296")
	)


func _on_bookmarks_changed(_val: int) -> void:
	_refresh_hud()
	if _phone != null:
		_phone.refresh_badge()


func _on_upgrades_changed() -> void:
	_sync_owlets()
	_refresh_hud()


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("101918")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("f6e8d2")
	e.ambient_light_energy = 0.46
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.38
	e.glow_bloom = 0.07
	env.environment = e
	add_child(env)


func _extract_book_meshes() -> void:
	for form in FORMS:
		var path := BookCatalog.form_glb(form)
		var mesh: Mesh = null
		if ResourceLoader.exists(path):
			var packed := load(path) as PackedScene
			if packed:
				var inst := packed.instantiate()
				mesh = _find_first_mesh(inst)
				inst.queue_free()
		if mesh == null:
			var bm := BoxMesh.new()
			bm.size = Vector3(0.18, 0.26, 0.06)
			mesh = bm
		_form_meshes[form] = mesh


func _find_first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for ch in node.get_children():
		var m := _find_first_mesh(ch)
		if m != null:
			return m
	return null


func _make_mat(col: Color, rough := 0.72, metal := 0.0, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _make_box(size: Vector3, pos: Vector3, mat: Material, collide := true, rot := Vector3.ZERO) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	if not collide:
		mi.position = pos
		mi.rotation = rot
		add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation = rot
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	sb.add_child(mi)
	add_child(sb)
	return sb


func _build_architecture() -> void:
	var floor_mat := _make_mat(Color("3c2419"), 0.58)
	var wall_mat := _make_mat(Color("1c3129"), 0.80)
	var wainscot_mat := _make_mat(Color("341e15"), 0.62)
	var ceil_mat := _make_mat(Color("221712"), 0.86)
	var beam_mat := _make_mat(Color("2c1911"), 0.68)
	var brass_mat := _make_mat(Color("d6ab54"), 0.28, 0.82)

	# Main Floor & Ceiling
	_make_box(Vector3(26.4, 0.24, 24.4), Vector3(0.0, -0.12, 0.0), floor_mat)
	_make_box(Vector3(26.4, 0.24, 24.4), Vector3(0.0, 9.72, 0.0), ceil_mat)

	# Four Outer Walls
	_make_box(Vector3(0.3, 9.8, 24.4), Vector3(-13.0, 4.9, 0.0), wall_mat)
	_make_box(Vector3(0.3, 9.8, 24.4), Vector3(13.0, 4.9, 0.0), wall_mat)
	_make_box(Vector3(26.4, 9.8, 0.3), Vector3(0.0, 4.9, -12.0), wall_mat)
	_make_box(Vector3(26.4, 9.8, 0.3), Vector3(0.0, 4.9, 12.0), wall_mat)

	# Dark Mahogany Wainscoting Trim
	_make_box(Vector3(0.12, 1.35, 23.8), Vector3(-12.82, 0.675, 0.0), wainscot_mat, false)
	_make_box(Vector3(0.12, 1.35, 23.8), Vector3(12.82, 0.675, 0.0), wainscot_mat, false)
	_make_box(Vector3(25.8, 1.35, 0.12), Vector3(0.0, 0.675, -11.82), wainscot_mat, false)

	# Vaulted Timber Ceiling Beams
	for z_b in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		_make_box(Vector3(25.8, 0.38, 0.36), Vector3(0.0, 9.42, z_b), beam_mat, false)

	# Wrap-around Upper Mezzanine Balcony (y = MEZZ_Y = 4.15m)
	# West Balcony Deck (x in [-12.9, -7.8], z in [-11.9, 6.2])
	_make_box(Vector3(5.2, 0.24, 18.2), Vector3(-10.35, MEZZ_Y - 0.12, -2.8), floor_mat)
	# East Balcony Deck (x in [7.8, 12.9], z in [-11.9, 6.2])
	_make_box(Vector3(5.2, 0.24, 18.2), Vector3(10.35, MEZZ_Y - 0.12, -2.8), floor_mat)
	# North Gallery Bridge (x in [-7.8, 7.8], z in [-11.9, -7.4])
	_make_box(Vector3(16.0, 0.24, 4.6), Vector3(0.0, MEZZ_Y - 0.12, -9.65), floor_mat)

	# Support Pillars under Mezzanine
	for px in [-8.0, 8.0]:
		for pz in [-7.6, -2.2, 3.2, 5.8]:
			_make_box(Vector3(0.32, MEZZ_Y, 0.32), Vector3(px, MEZZ_Y * 0.5, pz), beam_mat)

	# Balcony Railings (with gaps at the top of the twin staircases z in [3.2, 6.2])
	# West & East inner railings (z from -7.4 to 3.4)
	_make_box(Vector3(0.14, 0.96, 10.8), Vector3(-7.82, MEZZ_Y + 0.48, -2.0), wainscot_mat)
	_make_box(Vector3(0.18, 0.08, 10.8), Vector3(-7.82, MEZZ_Y + 0.98, -2.0), brass_mat, false)
	_make_box(Vector3(0.14, 0.96, 10.8), Vector3(7.82, MEZZ_Y + 0.48, -2.0), wainscot_mat)
	_make_box(Vector3(0.18, 0.08, 10.8), Vector3(7.82, MEZZ_Y + 0.98, -2.0), brass_mat, false)
	# North Bridge railing
	_make_box(Vector3(15.6, 0.96, 0.14), Vector3(0.0, MEZZ_Y + 0.48, -7.42), wainscot_mat)
	_make_box(Vector3(15.6, 0.08, 0.18), Vector3(0.0, MEZZ_Y + 0.98, -7.42), brass_mat, false)

	# Twin Climbable Oak Staircases leading up to West & East Mezzanine (from z=10.6 up to z=5.8)
	for sx in [-9.6, 9.6]:
		var num_steps := 16
		var z_start := 10.6
		var z_end := 5.8
		var step_depth := (z_start - z_end) / float(num_steps)
		var step_h := MEZZ_Y / float(num_steps)
		for s in range(num_steps):
			var sy := (float(s) + 0.5) * step_h
			var sz := z_start - (float(s) + 0.5) * step_depth
			_make_box(Vector3(2.2, step_h, step_depth + 0.04), Vector3(sx, sy, sz), wainscot_mat, false)
		# Smooth ramp collider so Alice walks effortlessly up & down
		var run_len := z_start - z_end
		var hyp := sqrt(run_len * run_len + MEZZ_Y * MEZZ_Y)
		var slope := atan2(MEZZ_Y, run_len)
		var ramp := StaticBody3D.new()
		ramp.collision_layer = 1
		ramp.position = Vector3(sx, MEZZ_Y * 0.5 - 0.10, (z_start + z_end) * 0.5)
		ramp.rotation.x = slope
		var rcol := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(2.2, 0.22, hyp + 0.25)
		rcol.shape = rbs
		ramp.add_child(rcol)
		add_child(ramp)

	# South Exit Door back to Sorting Hallway
	var door_root := StaticBody3D.new()
	door_root.collision_layer = 1 | 4
	door_root.position = Vector3(0.0, 0.0, 11.82)
	door_root.rotation.y = PI
	door_root.set_meta("bookshop_exit", true)
	var dcol := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(1.8, 2.7, 0.45)
	dcol.shape = dbs
	dcol.position = Vector3(0.0, 1.35, 0.0)
	door_root.add_child(dcol)
	DoorDesign.mount(door_root, "cozy_bookshop", "BACK TO THE HALLWAY", "", Color("5be296"))
	add_child(door_root)


func _build_decorations() -> void:
	var rug_red := _make_mat(Color("5d1b28"), 0.92)
	var rug_gold := _make_mat(Color("c99a44"), 0.85)
	var rug_green := _make_mat(Color("1c4b3a"), 0.90)
	var table_mat := _make_mat(Color("4a2b1c"), 0.55)
	var stone_mat := _make_mat(Color("443c3c"), 0.88)
	var velvet_mat := _make_mat(Color("682240"), 0.85)
	var brass_mat := _make_mat(Color("ddb45a"), 0.26, 0.85)

	# Central Persian Rug + Trim
	_make_box(Vector3(11.6, 0.025, 13.6), Vector3(0.0, 0.012, -1.2), rug_gold, false)
	_make_box(Vector3(10.9, 0.030, 12.9), Vector3(0.0, 0.015, -1.2), rug_red, false)
	_make_box(Vector3(7.6, 0.034, 9.2), Vector3(0.0, 0.017, -1.2), rug_green, false)

	# 4 Oak Reading Tables on Ground Floor
	var table_positions := [
		Vector3(-4.0, 0.0, -4.4),
		Vector3(4.0, 0.0, -4.4),
		Vector3(-4.0, 0.0, 1.4),
		Vector3(4.0, 0.0, 1.4),
	]
	for tp in table_positions:
		_make_box(Vector3(2.8, 0.12, 1.6), tp + Vector3(0.0, 0.82, 0.0), table_mat)
		for lx in [-1.2, 1.2]:
			for lz in [-0.62, 0.62]:
				_make_box(Vector3(0.14, 0.80, 0.14), tp + Vector3(lx, 0.40, lz), table_mat, false)
		# Emerald banker's reading lamp on each table
		var lamp_base := _make_box(Vector3(0.22, 0.06, 0.22), tp + Vector3(0.0, 0.91, 0.0), brass_mat, false)
		var lamp_stem := _make_box(Vector3(0.05, 0.34, 0.05), tp + Vector3(0.0, 1.08, 0.0), brass_mat, false)
		var shade_mat := _make_mat(Color("26a868"), 0.25, 0.0, Color("5be296"), 1.35)
		_make_box(Vector3(0.32, 0.14, 0.20), tp + Vector3(0.0, 1.26, 0.0), shade_mat, false)
		var lgt := OmniLight3D.new()
		lgt.position = tp + Vector3(0.0, 1.18, 0.0)
		lgt.light_color = Color("ffe6b0")
		lgt.light_energy = 1.05
		lgt.omni_range = 6.2
		add_child(lgt)
		var _unused := [lamp_base, lamp_stem]

	# Towering Stained-Glass Rose Window on North Wall (z = -11.82, y = 6.7)
	var rose_frame := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.05
	torus.outer_radius = 2.38
	torus.material = _make_mat(Color("281a18"), 0.65)
	rose_frame.mesh = torus
	rose_frame.position = Vector3(0.0, 6.75, -11.82)
	rose_frame.rotation.x = PI * 0.5
	add_child(rose_frame)

	var rose_glass := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.08
	cyl.bottom_radius = 2.08
	cyl.height = 0.08
	cyl.material = _make_mat(Color("4ec898"), 0.15, 0.1, Color("66e0b8"), 1.45)
	rose_glass.mesh = cyl
	rose_glass.position = Vector3(0.0, 6.75, -11.85)
	rose_glass.rotation.x = PI * 0.5
	add_child(rose_glass)

	var moon_light := OmniLight3D.new()
	moon_light.position = Vector3(0.0, 6.6, -10.4)
	moon_light.light_color = Color("a6f0df")
	moon_light.light_energy = 1.9
	moon_light.omni_range = 16.0
	add_child(moon_light)

	# Cozy Fireplace Reading Nook (North-Center Ground Floor, z = -11.35)
	_make_box(Vector3(3.4, 2.5, 1.1), Vector3(0.0, 1.25, -11.35), stone_mat)
	_make_box(Vector3(3.8, 0.22, 1.35), Vector3(0.0, 2.55, -11.25), table_mat, false)
	var hearth_glow := _make_mat(Color("ff7a2a"), 0.4, 0.0, Color("ff8c34"), 2.6)
	_make_box(Vector3(1.5, 0.95, 0.35), Vector3(0.0, 0.58, -10.82), hearth_glow, false)
	_fire_light = OmniLight3D.new()
	_fire_light.position = Vector3(0.0, 1.0, -10.1)
	_fire_light.light_color = Color("ff9e52")
	_fire_light.light_energy = 2.4
	_fire_light.omni_range = 11.5
	add_child(_fire_light)

	# Plush Velvet Armchairs flanking the Fireplace
	for ax in [-2.6, 2.6]:
		var ap := Vector3(ax, 0.0, -9.2)
		_make_box(Vector3(1.05, 0.44, 0.95), ap + Vector3(0.0, 0.22, 0.0), velvet_mat)
		_make_box(Vector3(1.05, 0.85, 0.24), ap + Vector3(0.0, 0.68, -0.38), velvet_mat, false)

	# 3 Hanging Brass Chandeliers down the center nave
	for cz in [-5.5, 0.5, 6.5]:
		_make_box(Vector3(0.06, 2.3, 0.06), Vector3(0.0, 8.45, cz), brass_mat, false)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.05
		tm.outer_radius = 1.18
		tm.material = brass_mat
		ring.mesh = tm
		ring.position = Vector3(0.0, 7.25, cz)
		add_child(ring)
		var clgt := OmniLight3D.new()
		clgt.position = Vector3(0.0, 7.0, cz)
		clgt.light_color = Color("ffe2b2")
		clgt.light_energy = 2.5
		clgt.omni_range = 17.5
		add_child(clgt)

	# Floating Golden Dust Motes across the Bookshop
	var dust := CPUParticles3D.new()
	dust.position = Vector3(0.0, 4.4, -1.0)
	dust.amount = 90
	dust.lifetime = 8.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(11.0, 3.6, 10.0)
	dust.gravity = Vector3(0.0, 0.02, 0.0)
	dust.initial_velocity_min = 0.04
	dust.initial_velocity_max = 0.14
	var dm := SphereMesh.new()
	dm.radius = 0.028
	dm.height = 0.056
	dm.material = _make_mat(Color("ffe8a6"), 0.2, 0.0, Color("ffd97d"), 1.8)
	dust.mesh = dm
	add_child(dust)

	# Barnaby Quill's Moon & Moth Shop Counter (Southeast alcove, near entrance)
	var counter_pos := Vector3(5.2, 0.0, 8.6)
	var counter := _make_box(Vector3(2.8, 1.04, 1.15), counter_pos + Vector3(0.0, 0.52, 0.0), table_mat)
	counter.collision_layer = 1 | 4
	counter.set_meta("bookshop_counter", true)
	_make_box(Vector3(2.94, 0.09, 1.28), counter_pos + Vector3(0.0, 1.06, 0.0), brass_mat, false)

	# Barnaby Quill 3D Owl perched behind the counter
	if ResourceLoader.exists("res://assets/models/bookshop/bookshop_owl.glb"):
		_barnaby_owl = AssetHelper.instantiate_glb("res://assets/models/bookshop/bookshop_owl.glb", Vector3.ONE * 1.45)
	else:
		_barnaby_owl = Node3D.new()
	_barnaby_owl.position = counter_pos + Vector3(0.0, 1.11, -0.15)
	_barnaby_owl.rotation.y = PI
	add_child(_barnaby_owl)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "BARNABY'S MOON & MOTH\n[E] Upgrades & Owlets"
	sign_lbl.font_size = 34
	sign_lbl.pixel_size = 0.0042
	sign_lbl.modulate = Color("ffd87a")
	sign_lbl.outline_modulate = Color("16241f")
	sign_lbl.outline_size = 7
	sign_lbl.position = counter_pos + Vector3(0.0, 2.22, 0.0)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign_lbl)


func _build_bookcases() -> void:
	var wood_mat := _make_mat(Color("3b2216"), 0.60)
	var back_mat := _make_mat(Color("24150e"), 0.78)
	var brass_mat := _make_mat(Color("d6a84f"), 0.28, 0.85)
	var book_mat := StandardMaterial3D.new()
	book_mat.vertex_color_use_as_albedo = true
	book_mat.roughness = 0.48
	book_mat.metallic = 0.08

	for i in range(BOOKCASE_SPECS.size()):
		var spec: Dictionary = BOOKCASE_SPECS[i]
		var root := StaticBody3D.new()
		root.collision_layer = 1 | 4
		root.position = spec["pos"]
		root.rotation.y = spec["rot_y"]
		root.set_meta("bookcase_idx", i)
		add_child(root)

		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(3.25, 3.25, 0.68)
		col.shape = bs
		col.position = Vector3(0.0, 1.625, 0.0)
		root.add_child(col)

		# Backboard, sides, top crown, and 5 shelves
		var parts := [
			[Vector3(3.20, 3.16, 0.08), Vector3(0.0, 1.58, -0.28), back_mat],
			[Vector3(0.14, 3.18, 0.62), Vector3(-1.55, 1.59, 0.0), wood_mat],
			[Vector3(0.14, 3.18, 0.62), Vector3(1.55, 1.59, 0.0), wood_mat],
			[Vector3(3.34, 0.16, 0.72), Vector3(0.0, 3.18, 0.02), wood_mat],
			[Vector3(3.28, 0.14, 0.68), Vector3(0.0, 0.07, 0.0), wood_mat],
		]
		for tier in range(BookCatalog.TIERS_PER_BOOKCASE):
			var sy := 0.22 + float(tier) * 0.58
			parts.append([Vector3(3.04, 0.07, 0.56), Vector3(0.0, sy, 0.0), wood_mat])
		for p in parts:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = p[0]
			bm.material = p[2]
			mi.mesh = bm
			mi.position = p[1]
			root.add_child(mi)

		# Brass Genre Plaque on Top Crown
		var plaque_bg := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(1.65, 0.28, 0.04)
		pbm.material = brass_mat
		plaque_bg.mesh = pbm
		plaque_bg.position = Vector3(0.0, 3.20, 0.39)
		root.add_child(plaque_bg)

		var plaque := Label3D.new()
		plaque.text = "Empty Bookcase\nShelve any genre!"
		plaque.font_size = 28
		plaque.pixel_size = 0.0038
		plaque.modulate = Color("fff2d4")
		plaque.outline_modulate = Color("1f120b")
		plaque.outline_size = 7
		plaque.position = Vector3(0.0, 3.22, 0.43)
		root.add_child(plaque)

		# MultiMesh for up to 200 shelved spines (5 tiers x 40 books)
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.instance_count = BookCatalog.BOOKS_PER_GENRE
		var spine_mesh := BoxMesh.new()
		spine_mesh.size = Vector3(0.064, 0.38, 0.24)
		spine_mesh.material = book_mat
		mm.mesh = spine_mesh
		for slot_i in range(BookCatalog.BOOKS_PER_GENRE):
			mm.set_instance_transform(slot_i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0)))
			mm.set_instance_color(slot_i, Color.WHITE)
		mmi.multimesh = mm
		root.add_child(mmi)

		# Guiding Lantern Beacon (hidden unless [Q] Reading Lantern highlights this bookcase)
		var beacon := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		sm.material = _make_mat(Color("5be296"), 0.1, 0.0, Color("8cffc4"), 3.2)
		beacon.mesh = sm
		beacon.position = Vector3(0.0, 3.72, 0.45)
		beacon.visible = false
		root.add_child(beacon)

		_bookcases.append({
			"idx": i,
			"root": root,
			"pos": spec["pos"],
			"rot_y": spec["rot_y"],
			"floor": spec["floor"],
			"genre": -1,
			"count": 0,
			"plaque": plaque,
			"mmi": mmi,
			"beacon": beacon,
		})
		if i == STORY_CASE:
			_gap = ShelfGap.new()
			_gap.name = "ShelfGap"
			_gap.position = Vector3(0.0, 0.22 + float(STORY_TIER) * 0.58 + 0.035, 0.06)
			_gap.toast = func(msg: String): _hud.show_toast(msg, 4.0, Color("ffd87a"))
			_gap.shelved.connect(func():
				_refresh_bookcase_visuals(STORY_CASE)
				_refresh_hud())
			root.add_child(_gap)


func _build_cart() -> void:
	_cart_node = Node3D.new()
	_cart_node.position = _cart_target
	add_child(_cart_node)

	if ResourceLoader.exists("res://assets/models/bookshop/book_cart.glb"):
		var vis := AssetHelper.instantiate_glb("res://assets/models/bookshop/book_cart.glb", Vector3.ONE * 1.15)
		_cart_node.add_child(vis)
	else:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.9, 0.55)
		bm.material = _make_mat(Color("522d1b"))
		m.mesh = bm
		m.position = Vector3(0.0, 0.45, 0.0)
		_cart_node.add_child(m)

	_cart_body = StaticBody3D.new()
	_cart_body.collision_layer = 4 # Interactable without blocking Alice's feet awkwardly
	_cart_body.set_meta("book_cart", true)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.15, 1.15, 0.72)
	col.shape = bs
	col.position = Vector3(0.0, 0.58, 0.0)
	_cart_body.add_child(col)
	_cart_node.add_child(_cart_body)

	# Visual mini book-stacks riding on the Cart's 2 shelves (up to 40 visible cargo pieces)
	_cart_cargo_mmi = MultiMeshInstance3D.new()
	var cmm := MultiMesh.new()
	cmm.transform_format = MultiMesh.TRANSFORM_3D
	cmm.use_colors = true
	cmm.instance_count = 40
	var bmat := StandardMaterial3D.new()
	bmat.vertex_color_use_as_albedo = true
	bmat.roughness = 0.5
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(0.08, 0.20, 0.16)
	cmesh.material = bmat
	cmm.mesh = cmesh
	for i in range(40):
		cmm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))
	_cart_cargo_mmi.multimesh = cmm
	_cart_node.add_child(_cart_cargo_mmi)

	_cart_label = Label3D.new()
	_cart_label.text = "Book Cart (0 / 60)\n[E] Load / Unload  •  [R] Call"
	_cart_label.font_size = 24
	_cart_label.pixel_size = 0.0038
	_cart_label.modulate = Color("ffe6a8")
	_cart_label.outline_modulate = Color("19120e")
	_cart_label.outline_size = 6
	_cart_label.position = Vector3(0.0, 1.38, 0.0)
	_cart_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cart_node.add_child(_cart_label)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.default_floor_surface = "wood"
	_player.position = Vector3(0.0, 0.1, 9.6)
	_player.held_visual_factory = func(genre_idx: int) -> Node3D:
		var g := BookCatalog.get_genre(genre_idx)
		var form := str(g["form"])
		var mi := MeshInstance3D.new()
		mi.mesh = _form_meshes.get(form, _form_meshes["grimoire"])
		mi.material_override = _make_mat(g["color"], 0.45, 0.1)
		mi.scale = Vector3.ONE * 0.42
		return mi
	add_child(_player)


func _setup_books_and_restore() -> void:
	var state: Dictionary = GameState.bookshop_room_state
	var has_save := typeof(state) == TYPE_DICTIONARY and not state.is_empty() and state.has("bookcases")

	var remaining_per_genre: Array[int] = []
	for _g in range(BookCatalog.GENRES.size()):
		remaining_per_genre.append(BookCatalog.BOOKS_PER_GENRE)

	if has_save:
		var bc_arr: Array = state.get("bookcases", [])
		for i in range(mini(bc_arr.size(), _bookcases.size())):
			var entry: Dictionary = bc_arr[i]
			var g_idx := int(entry.get("genre", -1))
			var cnt := clampi(int(entry.get("count", 0)), 0, BookCatalog.BOOKS_PER_GENRE)
			if g_idx >= 0 and g_idx < BookCatalog.GENRES.size() and cnt > 0:
				_bookcases[i]["genre"] = g_idx
				_bookcases[i]["count"] = cnt
				remaining_per_genre[g_idx] = maxi(0, remaining_per_genre[g_idx] - cnt)
				_refresh_bookcase_visuals(i)
		var held_d = state.get("held", {})
		if typeof(held_d) == TYPE_DICTIONARY:
			for k in held_d.keys():
				var g_idx := int(k)
				var cnt := int(held_d[k])
				if g_idx >= 0 and g_idx < BookCatalog.GENRES.size() and cnt > 0:
					_held[g_idx] = cnt
					remaining_per_genre[g_idx] = maxi(0, remaining_per_genre[g_idx] - cnt)
					if _active_genre < 0:
						_active_genre = g_idx
		var cart_d = state.get("cart", {})
		if typeof(cart_d) == TYPE_DICTIONARY:
			for k in cart_d.keys():
				var g_idx := int(k)
				var cnt := int(cart_d[k])
				if g_idx >= 0 and g_idx < BookCatalog.GENRES.size() and cnt > 0:
					_cart_books[g_idx] = cnt
					remaining_per_genre[g_idx] = maxi(0, remaining_per_genre[g_idx] - cnt)
		var cpos = state.get("cart_pos", null)
		if typeof(cpos) == TYPE_ARRAY and cpos.size() >= 3:
			_cart_target = Vector3(float(cpos[0]), float(cpos[1]), float(cpos[2]))
			_cart_node.position = _cart_target
		_refresh_cart_visuals()

	# Spawn up to 24 Enchanted Flying Books (2 per genre if available)
	var flying_per_genre: Array[int] = []
	for g_idx in range(BookCatalog.GENRES.size()):
		var fcnt := mini(2, remaining_per_genre[g_idx])
		flying_per_genre.append(fcnt)
		remaining_per_genre[g_idx] -= fcnt

	_spawn_flying_books(flying_per_genre)
	_spawn_loose_books(remaining_per_genre)
	_recalc_sorted_total()


func _spawn_flying_books(flying_per_genre: Array[int]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60624
	# Each book uses a solid genre tint, so skip the per-surface texture overrides.
	var flying_scene := load("res://assets/models/bookshop/book_flying.glb") as PackedScene if ResourceLoader.exists("res://assets/models/bookshop/book_flying.glb") else null
	var flying_idx := 0
	for g_idx in range(flying_per_genre.size()):
		var cnt := flying_per_genre[g_idx]
		var g := BookCatalog.get_genre(g_idx)
		for _k in range(cnt):
			var holder := Node3D.new()
			var vis: Node3D
			if flying_scene:
				vis = flying_scene.instantiate()
				vis.scale = Vector3.ONE * 1.15
			else:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.32, 0.08, 0.22)
				mi.mesh = bm
				vis = mi
			_tint_node(vis, g["color"], g["trim"])
			holder.add_child(vis)

			# Sparkle aura particle trail
			var sp := CPUParticles3D.new()
			sp.amount = 10
			sp.lifetime = 0.85
			sp.gravity = Vector3(0.0, -0.15, 0.0)
			sp.initial_velocity_min = 0.1
			sp.initial_velocity_max = 0.35
			var sm := SphereMesh.new()
			sm.radius = 0.024
			sm.height = 0.048
			sm.material = _make_mat(g["trim"], 0.1, 0.0, g["trim"], 2.4)
			sp.mesh = sm
			holder.add_child(sp)

			var center := Vector3(rng.randf_range(-5.5, 5.5), 0.0, rng.randf_range(-6.0, 5.5))
			var base_y := rng.randf_range(2.2, 5.8)
			var rx := rng.randf_range(1.6, 3.6)
			var rz := rng.randf_range(1.4, 3.2)
			var angle := float(flying_idx) * 0.72
			var speed := rng.randf_range(0.55, 0.95)
			holder.position = Vector3(center.x + cos(angle) * rx, base_y, center.z + sin(angle) * rz)
			add_child(holder)

			_flying_books.append({
				"genre": g_idx,
				"node": holder,
				"vis": vis,
				"center": center,
				"rx": rx,
				"rz": rz,
				"base_y": base_y,
				"angle": angle,
				"speed": speed,
				"wing_phase": rng.randf_range(0.0, TAU),
				"active": true,
			})
			flying_idx += 1


func _tint_node(node: Node, col: Color, emit: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mat := _make_mat(col, 0.42, 0.12, emit, 0.32)
		mi.material_override = mat
	for ch in node.get_children():
		_tint_node(ch, col, emit)


func _spawn_loose_books(remaining_per_genre: Array[int]) -> void:
	# Count how many of each physical form we need
	var form_totals := {}
	for f in FORMS:
		form_totals[f] = 0
	for g_idx in range(remaining_per_genre.size()):
		var f := str(BookCatalog.get_genre(g_idx)["form"])
		form_totals[f] = int(form_totals[f]) + remaining_per_genre[g_idx]

	# Build 4 MultiMeshInstance3D pools (one per form) with vertex-color tinting
	var book_mat := StandardMaterial3D.new()
	book_mat.vertex_color_use_as_albedo = true
	book_mat.roughness = 0.48
	book_mat.metallic = 0.08

	var form_cursors := {}
	for f in FORMS:
		var cap := maxi(1, int(form_totals[f]))
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.instance_count = cap
		var mesh: Mesh = (_form_meshes[f] as Mesh).duplicate()
		if mesh is ArrayMesh:
			for s_i in range((mesh as ArrayMesh).get_surface_count()):
				(mesh as ArrayMesh).surface_set_material(s_i, book_mat)
		mm.mesh = mesh
		for idx in range(cap):
			mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))
			mm.set_instance_color(idx, Color.WHITE)
		mmi.multimesh = mm
		add_child(mmi)
		_loose_mmis[f] = mmi
		_loose_counts[f] = cap
		form_cursors[f] = 0

	# Curated spawn clusters: central rug towers, 4 reading tables, fireplace nook, & mezzanine balcony heaps!
	var clusters: Array[Dictionary] = [
		# Central Persian Rug Book Heaps & Towers
		{"pos": Vector3(-1.4, 0.04, -3.2), "rad": 1.7, "max_h": 0.95},
		{"pos": Vector3(1.5, 0.04, -2.6), "rad": 1.6, "max_h": 0.90},
		{"pos": Vector3(-0.2, 0.04, 0.4), "rad": 1.8, "max_h": 1.05},
		{"pos": Vector3(-1.6, 0.04, 3.4), "rad": 1.5, "max_h": 0.85},
		{"pos": Vector3(1.8, 0.04, 3.6), "rad": 1.5, "max_h": 0.85},
		{"pos": Vector3(0.0, 0.04, -6.4), "rad": 1.6, "max_h": 0.80},
		# 4 Oak Reading Table Tops (y = 0.88)
		{"pos": Vector3(-4.0, 0.88, -4.4), "rad": 0.95, "max_h": 0.48},
		{"pos": Vector3(4.0, 0.88, -4.4), "rad": 0.95, "max_h": 0.48},
		{"pos": Vector3(-4.0, 0.88, 1.4), "rad": 0.95, "max_h": 0.48},
		{"pos": Vector3(4.0, 0.88, 1.4), "rad": 0.95, "max_h": 0.48},
		# Side Aisles
		{"pos": Vector3(-6.4, 0.04, -1.5), "rad": 1.2, "max_h": 0.72},
		{"pos": Vector3(6.4, 0.04, -1.5), "rad": 1.2, "max_h": 0.72},
		# Mezzanine Balcony Heaps (y = MEZZ_Y + 0.02)
		{"pos": Vector3(-9.4, MEZZ_Y + 0.02, -4.0), "rad": 1.0, "max_h": 0.65},
		{"pos": Vector3(-9.4, MEZZ_Y + 0.02, 0.8), "rad": 1.0, "max_h": 0.65},
		{"pos": Vector3(9.4, MEZZ_Y + 0.02, -4.0), "rad": 1.0, "max_h": 0.65},
		{"pos": Vector3(9.4, MEZZ_Y + 0.02, 0.8), "rad": 1.0, "max_h": 0.65},
		{"pos": Vector3(-3.2, MEZZ_Y + 0.02, -9.4), "rad": 1.2, "max_h": 0.68},
		{"pos": Vector3(3.2, MEZZ_Y + 0.02, -9.4), "rad": 1.2, "max_h": 0.68},
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 24006

	# Build a flat list of (genre_idx) and shuffle so piles look wonderfully mixed & colorful
	var pool: Array[int] = []
	for g_idx in range(remaining_per_genre.size()):
		for _n in range(remaining_per_genre[g_idx]):
			pool.append(g_idx)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	for idx in range(pool.size()):
		var g_idx := pool[idx]
		var g := BookCatalog.get_genre(g_idx)
		var form := str(g["form"])
		var f_idx := int(form_cursors[form])
		form_cursors[form] = f_idx + 1

		var cl: Dictionary = clusters[idx % clusters.size()]
		var ang := rng.randf_range(0.0, TAU)
		var dist := sqrt(rng.randf()) * float(cl["rad"])
		var mound_h := (1.0 - (dist / maxf(0.1, float(cl["rad"])))) * float(cl["max_h"])
		var y_off := rng.randf_range(0.03, maxf(0.06, mound_h))
		var pos: Vector3 = (cl["pos"] as Vector3) + Vector3(cos(ang) * dist, y_off, sin(ang) * dist)

		# Mix flat-stacked books and slightly tilted volumes for cozy organic bookshop piles
		var rot := Vector3(
			PI * 0.5 + rng.randf_range(-0.18, 0.18) if form != "scroll" else rng.randf_range(-0.15, 0.15),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.14, 0.14)
		)
		var basis := Basis.from_euler(rot)
		var sc := rng.randf_range(0.88, 1.12)
		var tf := Transform3D(basis.scaled(Vector3.ONE * sc), pos)

		var mmi: MultiMeshInstance3D = _loose_mmis[form]
		mmi.multimesh.set_instance_transform(f_idx, tf)
		mmi.multimesh.set_instance_color(f_idx, g["color"])

		_loose_books.append({
			"genre": g_idx,
			"form": form,
			"form_idx": f_idx,
			"pos": pos,
			"basis": basis,
			"scale": sc,
			"active": true,
		})


func _setup_ui() -> void:
	_hud = BookHUD.new()
	add_child(_hud)

	_shop_ui = BookshopShopUI.new()
	_shop_ui.shop_closed.connect(_on_modal_closed)
	add_child(_shop_ui)

	_phone = CellPhoneHUD.new()
	_phone.accent = Color("5be296")
	_phone.can_afford_fn = func() -> bool:
		for k in GameState.BOOKSHOP_UPGRADE_DEFS.keys():
			var c := GameState.get_bookshop_upgrade_cost(k)
			if c >= 0 and GameState.book_bookmarks >= c:
				return true
		return false
	add_child(_phone)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_on_modal_closed)
	add_child(_binder_ui)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_on_pause_resumed)
	_pause_ui.return_hallway_requested.connect(_exit_to_hallway)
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


func _open_shop(at_counter := false) -> void:
	if _ui_open or _is_paused:
		return
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	if not at_counter and _phone != null:
		_phone.pull_out()
	_shop_ui.open_shop(at_counter)
	if at_counter:
		SoundManager.play_sfx("owl_hoot", 1.0, -4.0)


func _open_binder() -> void:
	if _ui_open or _is_paused:
		return
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_binder_ui.open_binder()


func _on_modal_closed() -> void:
	_ui_open = false
	if _phone != null:
		_phone.put_away()
	_player.input_locked = false
	_player.set_mouse_captured(true)
	_refresh_hud()


func _on_pause_resumed() -> void:
	_pause_ui.hide()
	_is_paused = false
	get_tree().paused = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _exit_to_hallway() -> void:
	_save_room_state()
	get_tree().paused = false
	exit_to_hallway_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if _shop_ui.visible:
				_shop_ui.close_shop()
				get_viewport().set_input_as_handled()
				return
			if _binder_ui.visible:
				_binder_ui.close_binder()
				get_viewport().set_input_as_handled()
				return
			if not _is_paused:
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
		if kc == KEY_TAB:
			if _binder_ui.visible:
				_binder_ui.close_binder()
			elif not _ui_open:
				_open_binder()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_T:
			if _shop_ui.visible:
				_shop_ui.close_shop()
			elif not _ui_open:
				_open_shop(false)
			get_viewport().set_input_as_handled()
			return
		if _ui_open:
			return
		if kc == KEY_R:
			summon_cart()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_Q:
			activate_reading_lantern()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_F:
			_drop_one_book()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_E:
			_handle_interact()
			get_viewport().set_input_as_handled()
			return

	if _ui_open or _is_paused:
		return

	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_active_genre(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_active_genre(-1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_handle_primary_action()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_handle_secondary_action()


func _process(delta: float) -> void:
	if _is_paused:
		return
	_time += delta
	_sfx_cd = maxf(0.0, _sfx_cd - delta)
	_pull_cd = maxf(0.0, _pull_cd - delta)

	# Continuous hold-LMB pickup for comfy book-stacking
	if not _ui_open and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _pull_cd <= 0.0:
		if _try_pickup_aimed_book():
			_pull_cd = 0.14

	_update_flying_books(delta)
	_update_cart(delta)
	_update_owlets(delta)
	_update_lantern(delta)
	_update_ambient_life()
	if not _ui_open:
		_update_crosshair_prompt()

	_save_timer += delta
	if _save_timer >= 18.0:
		_save_timer = 0.0
		_save_room_state()


func _update_ambient_life() -> void:
	if _barnaby_owl:
		_barnaby_owl.position.y = 1.11 + sin(_time * 2.2) * 0.025
		_barnaby_owl.rotation.y = PI + sin(_time * 0.85) * 0.22
	if _fire_light:
		_fire_light.light_energy = 2.25 + sin(_time * 9.5) * 0.22 + cos(_time * 14.2) * 0.14


func _update_flying_books(delta: float) -> void:
	var quell := GameState.get_book_quell_level()
	var speed_mult: float = [1.0, 0.62, 0.38][quell]
	var alt_drop: float = [0.0, 1.35, 2.25][quell]

	for fb in _flying_books:
		if not fb["active"]:
			continue
		fb["angle"] = float(fb["angle"]) + delta * float(fb["speed"]) * speed_mult
		fb["wing_phase"] = float(fb["wing_phase"]) + delta * 8.5 * speed_mult
		var ang: float = fb["angle"]
		var c: Vector3 = fb["center"]
		var rx: float = fb["rx"]
		var rz: float = fb["rz"]
		var target_y := maxf(1.45, float(fb["base_y"]) - alt_drop) + sin(ang * 2.0) * 0.42
		var nx := clampf(c.x + cos(ang) * rx, -9.8, 9.8)
		var nz := clampf(c.z + sin(ang * 1.5) * rz, -9.5, 8.5)
		var node: Node3D = fb["node"]
		var prev := node.position
		node.position = Vector3(nx, target_y, nz)
		var dir := node.position - prev
		if dir.length_squared() > 0.00001:
			node.rotation.y = atan2(dir.x, dir.z)
		var vis: Node3D = fb["vis"]
		vis.rotation.z = sin(float(fb["wing_phase"])) * 0.22


func _update_cart(delta: float) -> void:
	if not _cart_moving:
		return
	var diff := _cart_target - _cart_node.position
	if diff.length() < 0.08:
		_cart_node.position = _cart_target
		_cart_moving = false
		return
	var step := minf(diff.length(), delta * 7.8)
	_cart_node.position += diff.normalized() * step
	if Vector2(diff.x, diff.z).length() > 0.05:
		_cart_node.rotation.y = lerp_angle(_cart_node.rotation.y, atan2(diff.x, diff.z), minf(1.0, delta * 9.0))


func _sync_owlets() -> void:
	var want := GameState.get_book_owl_count()
	while _owlets.size() < want:
		var idx := _owlets.size()
		var node := Node3D.new()
		if ResourceLoader.exists("res://assets/models/bookshop/bookshop_owl.glb"):
			var vis := AssetHelper.instantiate_glb("res://assets/models/bookshop/bookshop_owl.glb", Vector3.ONE * 0.72)
			node.add_child(vis)
		else:
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.22
			mi.mesh = sm
			node.add_child(mi)
		var perch := Vector3(-4.5 + float(idx) * 4.5, 6.2, -3.5)
		node.position = perch
		add_child(node)
		_owlets.append({
			"node": node,
			"state": "idle",
			"timer": 1.2 + float(idx) * 0.7,
			"target_book": -1,
			"target_case": -1,
			"genre": -1,
			"perch": perch,
		})


func _update_owlets(delta: float) -> void:
	for ow in _owlets:
		var node: Node3D = ow["node"]
		var st: String = ow["state"]
		if st == "idle":
			ow["timer"] = float(ow["timer"]) - delta
			node.position.y = (ow["perch"] as Vector3).y + sin(_time * 3.0 + node.position.x) * 0.12
			if float(ow["timer"]) <= 0.0:
				# Pick a claimed, non-full bookcase and a matching loose book
				var found_case := -1
				var found_book := -1
				for bc in _bookcases:
					var g_idx: int = bc["genre"]
					if g_idx >= 0 and int(bc["count"]) < BookCatalog.BOOKS_PER_GENRE:
						for bi in range(_loose_books.size()):
							if _loose_books[bi]["active"] and int(_loose_books[bi]["genre"]) == g_idx:
								found_case = int(bc["idx"])
								found_book = bi
								break
					if found_book >= 0:
						break
				if found_book >= 0:
					ow["target_book"] = found_book
					ow["target_case"] = found_case
					ow["genre"] = int(_loose_books[found_book]["genre"])
					ow["state"] = "fetch"
				else:
					ow["timer"] = 2.5
		elif st == "fetch":
			var bi: int = ow["target_book"]
			if bi < 0 or bi >= _loose_books.size() or not _loose_books[bi]["active"]:
				ow["state"] = "idle"
				ow["timer"] = 1.0
				continue
			var tgt: Vector3 = (_loose_books[bi]["pos"] as Vector3) + Vector3(0.0, 0.35, 0.0)
			var d := tgt - node.position
			if d.length() < 0.35:
				_deactivate_loose_book(bi)
				ow["state"] = "deliver"
			else:
				node.position += d.normalized() * minf(d.length(), delta * 7.2)
				node.rotation.y = atan2(d.x, d.z)
		elif st == "deliver":
			var ci: int = ow["target_case"]
			var bc: Dictionary = _bookcases[ci]
			var tgt: Vector3 = (bc["pos"] as Vector3) + Vector3(0.0, 2.0, 0.0)
			var d := tgt - node.position
			if d.length() < 0.55:
				_shelve_direct(ci, int(ow["genre"]), 1, true)
				ow["state"] = "idle"
				ow["timer"] = 1.6
			else:
				node.position += d.normalized() * minf(d.length(), delta * 7.8)
				node.rotation.y = atan2(d.x, d.z)


func _update_lantern(delta: float) -> void:
	if _lantern_timer <= 0.0:
		return
	_lantern_timer -= delta
	if _lantern_timer <= 0.0:
		_clear_lantern_highlight()


func activate_reading_lantern() -> void:
	var g_idx := _active_genre
	if g_idx < 0:
		var bi := _find_aimed_loose_book()
		if bi >= 0:
			g_idx = int(_loose_books[bi]["genre"])
	if g_idx < 0:
		_hud.show_toast("Hold or look at a book first to attune the Moon-Moth Lantern!", 2.4)
		return
	_lantern_genre = g_idx
	_lantern_timer = GameState.get_book_lantern_duration()
	SoundManager.play_sfx("radar_ping", 1.12, -5.0)
	_apply_lantern_highlight(g_idx)
	var claimed_case := _find_bookcase_for_genre(g_idx)
	var loc_note := (" -> %s Bookcase!" % str(_bookcases[claimed_case]["floor"])) if claimed_case >= 0 else " (claim any empty bookcase!)"
	_hud.show_toast("Moon-Moth Lantern lit for %s%s" % [BookCatalog.display_name(g_idx), loc_note], 3.2, Color("5be296"))


func _apply_lantern_highlight(g_idx: int) -> void:
	var glow_col := Color("b8ffe0")
	for b in _loose_books:
		if not b["active"]:
			continue
		var mmi: MultiMeshInstance3D = _loose_mmis[b["form"]]
		var col: Color = glow_col if int(b["genre"]) == g_idx else BookCatalog.color(int(b["genre"])).darkened(0.35)
		mmi.multimesh.set_instance_color(int(b["form_idx"]), col)
	for bc in _bookcases:
		(bc["beacon"] as Node3D).visible = (int(bc["genre"]) == g_idx)


func _clear_lantern_highlight() -> void:
	_lantern_genre = -1
	for b in _loose_books:
		if not b["active"]:
			continue
		var mmi: MultiMeshInstance3D = _loose_mmis[b["form"]]
		mmi.multimesh.set_instance_color(int(b["form_idx"]), BookCatalog.color(int(b["genre"])))
	for bc in _bookcases:
		(bc["beacon"] as Node3D).visible = false


# ---------------- Aiming & Interactions ----------------

func _raycast_interactable() -> Dictionary:
	var cam: Camera3D = _player.camera
	var origin := cam.global_position
	var end := origin - cam.global_transform.basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(origin, end)
	q.collision_mask = 4
	q.exclude = [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


func _find_aimed_flying_book() -> int:
	var cam: Camera3D = _player.camera
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var best_idx := -1
	var best_score := 0.58
	for i in range(_flying_books.size()):
		var fb := _flying_books[i]
		if not fb["active"]:
			continue
		var p: Vector3 = (fb["node"] as Node3D).global_position
		var to := p - origin
		var dist := to.length()
		if dist > REACH + 1.2 or dist < 0.25:
			continue
		var proj := to.dot(fwd)
		if proj <= 0.0:
			continue
		var perp := (to - fwd * proj).length()
		if perp < best_score:
			best_score = perp
			best_idx = i
	return best_idx


func _find_aimed_loose_book() -> int:
	var cam: Camera3D = _player.camera
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var best_idx := -1
	var best_metric := 0.42
	for i in range(_loose_books.size()):
		var b := _loose_books[i]
		if not b["active"]:
			continue
		var p: Vector3 = b["pos"]
		var to := p - origin
		var dist := to.length()
		if dist > REACH or dist < 0.15:
			continue
		var proj := to.dot(fwd)
		if proj <= 0.0:
			continue
		var perp := (to - fwd * proj).length()
		if perp < best_metric:
			best_metric = perp
			best_idx = i
	return best_idx


func _update_crosshair_prompt() -> void:
	var f_idx := _find_aimed_flying_book()
	if f_idx >= 0:
		var g_idx: int = _flying_books[f_idx]["genre"]
		_hud.set_prompt(
			"[LMB] Catch Flying %s!" % BookCatalog.display_name(g_idx),
			"+8 Bonus Bookmarks!",
			Color("ffd87a")
		)
		return

	var hit := _raycast_interactable()
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col.has_meta("bookshop_exit"):
			_hud.set_prompt("[E] Return to Sorting Hallway", "", Color("5be296"))
			return
		if col.has_meta("bookshop_counter"):
			_hud.set_prompt("[E] Talk to Barnaby Quill", "Moon & Moth Upgrades & Owlets", Color("ffd87a"))
			return
		if col.has_meta("book_cart"):
			var ct := _get_cart_total()
			var cap := GameState.get_book_cart_capacity()
			_hud.set_prompt(
				"[E] Load Arms -> Cart (%d / %d)" % [ct, cap],
				"[RMB] Take stack from Cart  •  [R] Summon Cart",
				Color("5be296")
			)
			return
		if col.has_meta("bookcase_idx"):
			var ci: int = int(col.get_meta("bookcase_idx"))
			var bc: Dictionary = _bookcases[ci]
			var g_idx: int = bc["genre"]
			if g_idx < 0:
				var hold_txt := "Hold a book & press [LMB / E] to claim!" if _active_genre < 0 else "[LMB / E] Claim for %s" % BookCatalog.display_name(_active_genre)
				_hud.set_prompt("Empty Bookcase (%s)" % str(bc["floor"]), hold_txt, Color("ffd87a"))
			else:
				_hud.set_prompt(
					"%s  (%d / %d)" % [BookCatalog.display_name(g_idx), int(bc["count"]), BookCatalog.BOOKS_PER_GENRE],
					"[LMB / E] Shelve matching books (arms + nearby cart!)",
					BookCatalog.trim(g_idx)
				)
			return

	var b_idx := _find_aimed_loose_book()
	if b_idx >= 0:
		var g_idx: int = _loose_books[b_idx]["genre"]
		var g := BookCatalog.get_genre(g_idx)
		_hud.set_prompt(
			"[LMB] Pick up %s" % str(g["name"]),
			"\"%s\"" % str(g["sample"]),
			g["trim"]
		)
		return

	_hud.set_prompt("")


func _handle_primary_action() -> void:
	# 1. Catch Enchanted Flying Book mid-air!
	var f_idx := _find_aimed_flying_book()
	if f_idx >= 0:
		catch_flying_book(f_idx)
		return

	# 2. Shelve directly into aimed Bookcase!
	var hit := _raycast_interactable()
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col.has_meta("bookcase_idx"):
			shelve_at_bookcase(int(col.get_meta("bookcase_idx")))
			return

	# 3. Pick up loose book (+ magnetic matching neighbors)
	_try_pickup_aimed_book()


func _handle_secondary_action() -> void:
	var hit := _raycast_interactable()
	if not hit.is_empty() and hit["collider"].has_meta("book_cart"):
		unload_cart_to_arms()
		return
	_drop_one_book()


func _handle_interact() -> void:
	var hit := _raycast_interactable()
	if hit.is_empty():
		return
	var col: Object = hit["collider"]
	if col.has_meta("bookshop_exit"):
		SoundManager.play_sfx("door_open", 1.0, -3.0)
		_exit_to_hallway()
	elif col.has_meta("bookshop_counter"):
		_open_shop(true)
	elif col.has_meta("book_cart"):
		if _get_held_total() > 0:
			load_arms_to_cart()
		else:
			unload_cart_to_arms()
	elif col.has_meta("bookcase_idx"):
		shelve_at_bookcase(int(col.get_meta("bookcase_idx")))


# ---------------- Core Book Mechanics ----------------

func _get_held_total() -> int:
	var total := 0
	for k in _held.keys():
		total += int(_held[k])
	return total


func _get_cart_total() -> int:
	var total := 0
	for k in _cart_books.keys():
		total += int(_cart_books[k])
	return total


func _add_held_book(g_idx: int, amount: int = 1) -> int:
	var cap := GameState.get_book_hand_capacity()
	var room := cap - _get_held_total()
	if room <= 0:
		return 0
	var take := mini(amount, room)
	_held[g_idx] = int(_held.get(g_idx, 0)) + take
	if _active_genre < 0 or int(_held.get(_active_genre, 0)) <= 0:
		_active_genre = g_idx
	_refresh_hud()
	return take


func _cycle_active_genre(step: int) -> void:
	var keys: Array[int] = []
	for k in _held.keys():
		if int(_held[k]) > 0:
			keys.append(int(k))
	keys.sort()
	if keys.size() <= 1:
		return
	var idx := keys.find(_active_genre)
	if idx < 0:
		_active_genre = keys[0]
	else:
		_active_genre = keys[(idx + step + keys.size()) % keys.size()]
	_refresh_hud()


func _deactivate_loose_book(bi: int) -> void:
	if bi < 0 or bi >= _loose_books.size() or not _loose_books[bi]["active"]:
		return
	_loose_books[bi]["active"] = false
	var mmi: MultiMeshInstance3D = _loose_mmis[_loose_books[bi]["form"]]
	mmi.multimesh.set_instance_transform(
		int(_loose_books[bi]["form_idx"]),
		Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0))
	)


func _try_pickup_aimed_book() -> bool:
	var bi := _find_aimed_loose_book()
	if bi < 0:
		return false
	return pickup_loose_book(bi) > 0


func pickup_loose_book(bi: int) -> int:
	if bi < 0 or bi >= _loose_books.size() or not _loose_books[bi]["active"]:
		return 0
	var cap := GameState.get_book_hand_capacity()
	if _get_held_total() >= cap:
		_hud.show_toast("Arms full (%d / %d)! Load your Book Cart [E] or shelve at a bookcase." % [_get_held_total(), cap], 2.2)
		return 0

	var g_idx: int = int(_loose_books[bi]["genre"])
	var origin: Vector3 = _loose_books[bi]["pos"]
	var pull_limit := mini(GameState.get_book_pull_count(), cap - _get_held_total())
	var pull_rad := GameState.get_book_pull_radius()

	_deactivate_loose_book(bi)
	var picked := 1

	if pull_limit > 1:
		for i in range(_loose_books.size()):
			if picked >= pull_limit:
				break
			var b := _loose_books[i]
			if not b["active"] or int(b["genre"]) != g_idx:
				continue
			if (b["pos"] as Vector3).distance_to(origin) <= pull_rad:
				_deactivate_loose_book(i)
				picked += 1

	_add_held_book(g_idx, picked)
	if _sfx_cd <= 0.0:
		SoundManager.play_sfx("book_thwack_%d" % (randi() % 3), randf_range(0.95, 1.15), -6.0)
		_sfx_cd = 0.07
	return picked


func catch_flying_book(f_idx: int) -> bool:
	if f_idx < 0 or f_idx >= _flying_books.size():
		return false
	var fb := _flying_books[f_idx]
	if not fb["active"]:
		return false
	var g_idx: int = int(fb["genre"])
	fb["active"] = false
	(fb["node"] as Node3D).visible = false

	# If hands are full, send directly into the Cart if it has room, otherwise still add to held
	if _get_held_total() < GameState.get_book_hand_capacity():
		_add_held_book(g_idx, 1)
	else:
		_cart_books[g_idx] = int(_cart_books.get(g_idx, 0)) + 1
		_refresh_cart_visuals()

	GameState.book_flying_caught += 1
	GameState.add_bookmarks(8)
	GameState.unlock_badge("flying_tome")
	SoundManager.play_sfx("page_flutter_%d" % (randi() % 2), randf_range(0.95, 1.12), -3.0)
	_hud.show_toast("Caught a runaway %s! +8 Bookmarks!" % BookCatalog.display_name(g_idx), 2.8, Color("ffd87a"))
	_refresh_hud()
	return true


func _drop_one_book() -> void:
	if _active_genre < 0 or int(_held.get(_active_genre, 0)) <= 0:
		return
	var g_idx := _active_genre
	var form := str(BookCatalog.get_genre(g_idx)["form"])
	# Reuse an inactive loose book slot of the same form if available
	var reuse := -1
	for i in range(_loose_books.size()):
		if not _loose_books[i]["active"] and str(_loose_books[i]["form"]) == form:
			reuse = i
			break
	if reuse < 0:
		return

	_held[g_idx] = int(_held[g_idx]) - 1
	if int(_held[g_idx]) <= 0:
		_held.erase(g_idx)
		_active_genre = -1
		for k in _held.keys():
			if int(_held[k]) > 0:
				_active_genre = int(k)
				break

	var cam: Camera3D = _player.camera
	var drop_pos := _player.global_position + (-cam.global_transform.basis.z * 1.15)
	drop_pos.y = _player.global_position.y + 0.08
	var b := _loose_books[reuse]
	b["genre"] = g_idx
	b["pos"] = drop_pos
	b["active"] = true
	var tf := Transform3D((b["basis"] as Basis).scaled(Vector3.ONE * float(b["scale"])), drop_pos)
	var mmi: MultiMeshInstance3D = _loose_mmis[form]
	mmi.multimesh.set_instance_transform(int(b["form_idx"]), tf)
	mmi.multimesh.set_instance_color(int(b["form_idx"]), BookCatalog.color(g_idx))
	SoundManager.play_sfx("book_thwack_0", 0.85, -6.0)
	_refresh_hud()


func summon_cart() -> void:
	var cam: Camera3D = _player.camera
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.01:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var target := _player.global_position + fwd * 1.85
	target.x = clampf(target.x, -10.5, 10.5)
	target.z = clampf(target.z, -9.8, 9.8)
	target.y = MEZZ_Y if _player.global_position.y > 2.5 else 0.0
	_cart_target = target
	_cart_moving = true
	SoundManager.play_sfx("cart_roll", randf_range(0.95, 1.08), -4.0)
	_hud.show_toast("Rolling Book Cart summoned!", 1.8, Color("5be296"))


func load_arms_to_cart() -> int:
	var cap := GameState.get_book_cart_capacity()
	var room := cap - _get_cart_total()
	if room <= 0:
		_hud.show_toast("Book Cart is full (%d / %d)!" % [_get_cart_total(), cap], 2.2)
		return 0
	var moved := 0
	var keys := _held.keys().duplicate()
	for k in keys:
		if room <= 0:
			break
		var g_idx := int(k)
		var amt := mini(int(_held[g_idx]), room)
		if amt > 0:
			_cart_books[g_idx] = int(_cart_books.get(g_idx, 0)) + amt
			_held[g_idx] = int(_held[g_idx]) - amt
			if int(_held[g_idx]) <= 0:
				_held.erase(g_idx)
			moved += amt
			room -= amt
	if _active_genre >= 0 and int(_held.get(_active_genre, 0)) <= 0:
		_active_genre = -1
		for k in _held.keys():
			if int(_held[k]) > 0:
				_active_genre = int(k)
				break
	if moved > 0:
		SoundManager.play_sfx("book_thwack_1", 1.05, -4.0)
		_refresh_cart_visuals()
		_refresh_hud()
		_hud.show_toast("Loaded %d volume(s) onto the Book Cart!" % moved, 2.0, Color("5be296"))
	return moved


func unload_cart_to_arms() -> int:
	var cap := GameState.get_book_hand_capacity()
	var room := cap - _get_held_total()
	if room <= 0 or _get_cart_total() <= 0:
		return 0
	var moved := 0
	var keys := _cart_books.keys().duplicate()
	keys.sort()
	for k in keys:
		if room <= 0:
			break
		var g_idx := int(k)
		var amt := mini(int(_cart_books[g_idx]), room)
		if amt > 0:
			_add_held_book(g_idx, amt)
			_cart_books[g_idx] = int(_cart_books[g_idx]) - amt
			if int(_cart_books[g_idx]) <= 0:
				_cart_books.erase(g_idx)
			moved += amt
			room -= amt
	if moved > 0:
		SoundManager.play_sfx("book_thwack_2", 1.10, -4.0)
		_refresh_cart_visuals()
		_refresh_hud()
	return moved


func _refresh_cart_visuals() -> void:
	var ct := _get_cart_total()
	var cap := GameState.get_book_cart_capacity()
	_cart_label.text = "Book Cart (%d / %d)\n[E] Load / Unload  •  [R] Call" % [ct, cap]
	var cmm := _cart_cargo_mmi.multimesh
	var slot := 0
	var keys := _cart_books.keys()
	keys.sort()
	for k in keys:
		var g_idx := int(k)
		var cnt := int(_cart_books[g_idx])
		var icons := clampi(int(ceil(float(cnt) / 4.0)), 0, 12)
		for _i in range(icons):
			if slot >= 40:
				break
			var shelf := 0 if slot < 20 else 1
			var col_i := slot % 20
			var x := -0.34 + float(col_i % 10) * 0.075
			var z := -0.10 + float(int(col_i / 10)) * 0.20
			var y := (0.34 if shelf == 0 else 0.72)
			cmm.set_instance_transform(slot, Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
			cmm.set_instance_color(slot, BookCatalog.color(g_idx))
			slot += 1
	while slot < 40:
		cmm.set_instance_transform(slot, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))
		slot += 1


func _find_bookcase_for_genre(g_idx: int) -> int:
	for bc in _bookcases:
		if int(bc["genre"]) == g_idx:
			return int(bc["idx"])
	return -1


func shelve_at_bookcase(ci: int) -> int:
	if ci < 0 or ci >= _bookcases.size():
		return 0
	var bc: Dictionary = _bookcases[ci]
	var target_genre: int = int(bc["genre"])

	# If bookcase is unclaimed, claim it using Alice's active held genre (or Cart's first genre if nearby)
	if target_genre < 0:
		var candidate := _active_genre
		if candidate < 0 and _cart_node.position.distance_to(bc["pos"]) <= 4.5:
			for k in _cart_books.keys():
				if int(_cart_books[k]) > 0:
					candidate = int(k)
					break
		if candidate < 0:
			_hud.show_toast("Pick up a book first to claim this empty bookcase!", 2.4)
			return 0
		var existing := _find_bookcase_for_genre(candidate)
		if existing >= 0 and existing != ci:
			_hud.show_toast(
				"%s already has a bookcase on %s!" % [BookCatalog.display_name(candidate), str(_bookcases[existing]["floor"])],
				3.0
			)
			return 0
		bc["genre"] = candidate
		target_genre = candidate
		_refresh_bookcase_visuals(ci)
		_hud.show_toast("Claimed bookcase for %s!" % BookCatalog.display_name(target_genre), 2.6, BookCatalog.trim(target_genre))

	var room := BookCatalog.BOOKS_PER_GENRE - int(bc["count"])
	if room <= 0:
		_hud.show_toast("%s bookcase is already complete!" % BookCatalog.display_name(target_genre), 2.2)
		return 0

	var shelved := 0
	# 1. Shelve matching books from Alice's arms
	var in_arms := int(_held.get(target_genre, 0))
	if in_arms > 0:
		var take := mini(in_arms, room)
		_held[target_genre] = in_arms - take
		if int(_held[target_genre]) <= 0:
			_held.erase(target_genre)
		shelved += take
		room -= take

	# 2. Cascade matching books automatically from the Rolling Book Cart if parked nearby!
	var from_cart := 0
	if room > 0 and _cart_node.position.distance_to(bc["pos"]) <= 4.5:
		var in_cart := int(_cart_books.get(target_genre, 0))
		if in_cart > 0:
			from_cart = mini(in_cart, room)
			_cart_books[target_genre] = in_cart - from_cart
			if int(_cart_books[target_genre]) <= 0:
				_cart_books.erase(target_genre)
			shelved += from_cart
			room -= from_cart
			_refresh_cart_visuals()

	if shelved <= 0:
		_hud.show_toast("You aren't carrying any %s (and none on a nearby cart)." % BookCatalog.display_name(target_genre), 2.4)
		return 0

	if _active_genre >= 0 and int(_held.get(_active_genre, 0)) <= 0:
		_active_genre = -1
		for k in _held.keys():
			if int(_held[k]) > 0:
				_active_genre = int(k)
				break

	_shelve_direct(ci, target_genre, shelved, false)
	if from_cart > 0:
		_hud.show_toast("Shelved %d %s (%d cascaded from Cart)!" % [shelved, BookCatalog.display_name(target_genre), from_cart], 2.4, Color("5be296"))
	return shelved


func _shelve_direct(ci: int, g_idx: int, amount: int, by_owl: bool) -> void:
	var bc: Dictionary = _bookcases[ci]
	var prev_count := int(bc["count"])
	var prev_tier := int(prev_count / BookCatalog.BOOKS_PER_TIER)
	bc["count"] = mini(BookCatalog.BOOKS_PER_GENRE, prev_count + amount)
	var new_count := int(bc["count"])
	var new_tier := int(new_count / BookCatalog.BOOKS_PER_TIER)

	_refresh_bookcase_visuals(ci)
	_recalc_sorted_total()

	# Bookmark payout: +1 per book, +15 per completed 40-book tier, +100 per completed 200-book bookcase!
	var bonus := amount
	if new_tier > prev_tier:
		bonus += (new_tier - prev_tier) * 15
		SoundManager.play_sfx("trinket_chime", 1.05, -4.0)
	if new_count >= BookCatalog.BOOKS_PER_GENRE and prev_count < BookCatalog.BOOKS_PER_GENRE:
		bonus += 100
		GameState.unlock_badge("first_bookcase")
		SoundManager.play_sfx("set_complete", 1.0, -2.0)
		_hud.show_toast("BOOKCASE COMPLETE: %s! +100 Bookmarks!" % BookCatalog.display_name(g_idx), 4.0, Color("ffd87a"))
	elif not by_owl:
		SoundManager.play_sfx("book_thwack_%d" % (randi() % 3), randf_range(0.92, 1.14), -4.0)

	GameState.add_bookmarks(bonus)
	GameState.unlock_badge("first_book")

	if GameState.book_sorted >= GameState.book_total and not _completed:
		_completed = true
		var outfit_name := GameState.complete_room("cozy_bookshop")
		if _gap:
			_gap.sync()
			_refresh_bookcase_visuals(STORY_CASE)
		SoundManager.play_sfx("set_complete", 1.08, -1.0)
		var msg := "ALL 2,400 FANTASY VOLUMES SORTED! Barnaby Quill is overjoyed!"
		if outfit_name != "":
			msg += " Unlocked %s!" % outfit_name
		_hud.show_toast(msg, 6.5, Color("ffd87a"))

	_refresh_hud()


func _refresh_bookcase_visuals(ci: int) -> void:
	var bc: Dictionary = _bookcases[ci]
	var g_idx: int = int(bc["genre"])
	var cnt: int = int(bc["count"])
	var plaque: Label3D = bc["plaque"]
	if g_idx < 0:
		plaque.text = "Empty Bookcase\nShelve any genre!"
		plaque.modulate = Color("fff2d4")
		return
	var g := BookCatalog.get_genre(g_idx)
	var shown := cnt + (1 if ci == STORY_CASE and ShelfGap.filled() else 0)
	plaque.text = "%s\n%d / %d" % [str(g["name"]), shown, BookCatalog.BOOKS_PER_GENRE]
	plaque.modulate = g["trim"]

	var mm := (bc["mmi"] as MultiMeshInstance3D).multimesh
	var base_col: Color = g["color"]
	var trim_col: Color = g["trim"]
	for slot in range(BookCatalog.BOOKS_PER_GENRE):
		if slot < cnt:
			var tier := int(slot / BookCatalog.BOOKS_PER_TIER)
			var col_i := slot % BookCatalog.BOOKS_PER_TIER
			var x := -1.42 + float(col_i) * 0.0728
			if ci == STORY_CASE and tier == STORY_TIER and ShelfGap.active():
				# squeeze this shelf a little so there's room for exactly one more book
				x = -1.42 + float(col_i) * 0.071 + (0.071 if col_i >= 20 else 0.0)
			var y := 0.255 + float(tier) * 0.58 + 0.19
			var h_scale := 0.88 + float((slot * 17) % 10) * 0.028
			var lean := (float((slot * 13) % 7) - 3.0) * 0.012
			var b := Basis.from_euler(Vector3(0.0, 0.0, lean)).scaled(Vector3(1.0, h_scale, 1.0))
			mm.set_instance_transform(slot, Transform3D(b, Vector3(x, y, 0.06)))
			mm.set_instance_color(slot, trim_col.lerp(base_col, 0.72) if (slot % 5 == 0) else base_col)
		else:
			mm.set_instance_transform(slot, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))


func _recalc_sorted_total() -> void:
	var total := 0
	for bc in _bookcases:
		total += int(bc["count"])
	GameState.book_sorted = total
	GameState.bookshop_progress_updated.emit(total, GameState.book_total)


func _refresh_hud() -> void:
	var done_cases := 0
	for bc in _bookcases:
		if int(bc["count"]) >= BookCatalog.BOOKS_PER_GENRE:
			done_cases += 1
	_hud.set_progress(GameState.book_sorted + (1 if ShelfGap.filled() else 0), GameState.book_total, done_cases, _bookcases.size())
	_hud.set_bookmarks(GameState.book_bookmarks)

	var flying_left := 0
	for fb in _flying_books:
		if fb["active"]:
			flying_left += 1
	_hud.set_cart_note("Cart: %d / %d [R]  •  Flying Tomes: %d  •  [Q] Lantern" % [_get_cart_total(), GameState.get_book_cart_capacity(), flying_left])

	var cap := GameState.get_book_hand_capacity()
	var total_held := _get_held_total()
	_hud.update_held(_held, _active_genre, total_held, cap)
	_refresh_cart_visuals()

	# The hand renderer caches the complete genre mix, even when the total is unchanged.
	_player.update_held_candy_visual(_active_genre if total_held > 0 else -1, total_held, false, _held)


func _save_room_state() -> void:
	var bc_arr: Array = []
	for bc in _bookcases:
		bc_arr.append({"genre": int(bc["genre"]), "count": int(bc["count"])})
	var held_save := {}
	for k in _held.keys():
		if int(_held[k]) > 0:
			held_save[str(k)] = int(_held[k])
	var cart_save := {}
	for k in _cart_books.keys():
		if int(_cart_books[k]) > 0:
			cart_save[str(k)] = int(_cart_books[k])
	GameState.bookshop_room_state = {
		"bookcases": bc_arr,
		"held": held_save,
		"cart": cart_save,
		"cart_pos": [_cart_node.position.x, _cart_node.position.y, _cart_node.position.z],
	}
	GameState.save_game()
