class_name BookshopRoomController
extends Node3D

## Door 6: THE MOON & MOTH BOOKSHOP (Cozy Fantasy Bookshop)
## - Six galleries around a central atrium and a passenger and book lift.
## - 24,000 volumes in 24 genres, including the catchable flying copies.
## - Creative mechanics:
##   1. 48 Runaway Enchanted Flying Books fluttering through the rafters (catch mid-air for +8 Bookmarks).
##   2. Summonable Rolling Wooden Book Cart ([R] summon, [E] load/unload, auto-cascades into nearby bookcases!).
##   3. [Q] Moon-Moth Reading Lantern highlights matching volumes & guides you to their claimed bookcase.
##   4. Owlet Assistants swoop from the rafters to shelve claimed genres automatically.
##   5. Barnaby Quill's Moon & Moth Shop ([E] at counter or [T] on phone) with Bookmarks currency & 6 upgrades.

signal exit_to_hallway_requested()

const REACH := 3.85
const ROOM_HALF_X := 12.6
const ROOM_HALF_Z := 11.6
const Hall := preload("res://scripts/bookshop_room/MoonGalleries.gd")
const Routes := preload("res://scripts/bookshop_room/BookCartRoutes.gd")
const MEZZ_Y := Hall.RISE
enum Lift { IDLE, BOARD, CLOSE, MOVE, OPEN }
var _hall := Hall.new()
var _routes := Routes.new()
var _cart_path: Array[Vector3] = []
var _phase := Lift.IDLE
var _level := 0
var _choice := 1
var _destination := 0
var _elapsed := 0.0
var _rider := false
var _deliver := false
var _delivery_pos := Vector3.ZERO
const FLYING_PER_GENRE := 2
const FORMS := ["grimoire", "scroll", "folio", "pocket"]

# Keep save indices and the Wonderland gap stable across the gallery expansion.
const SHELF_PITCH := .289
## Story: the bookcase and shelf that end up one book short (see ShelfGap).
const STORY_CASE := 2
const STORY_TIER := 4
var _gap: ShelfGap

const BOOKCASE_SPECS: Array[Dictionary] = [
	{"pos": Vector3(-11.55, 0.0, -5.05), "rot_y": PI * 0.5, "floor": "Hearth Hall / West"},
	{"pos": Vector3(-11.55, 2.0 * MEZZ_Y, -5.05), "rot_y": PI * 0.5, "floor": "Star Loft / West"},
	{"pos": Vector3(-11.55, 0.0, 4.0), "rot_y": PI * 0.5, "floor": "Hearth Hall / West"},
	{"pos": Vector3(11.55, 0.0, -5.05), "rot_y": -PI * 0.5, "floor": "Hearth Hall / East"},
	{"pos": Vector3(11.55, 2.0 * MEZZ_Y, -5.05), "rot_y": -PI * 0.5, "floor": "Star Loft / East"},
	{"pos": Vector3(11.55, 0.0, 4.0), "rot_y": -PI * 0.5, "floor": "Hearth Hall / East"},
	{"pos": Vector3(-11.55, MEZZ_Y, -5.05), "rot_y": PI * 0.5, "floor": "Fern Gallery / West"},
	{"pos": Vector3(-11.55, 2.0 * MEZZ_Y, 4.0), "rot_y": PI * 0.5, "floor": "Star Loft / West"},
	{"pos": Vector3(-11.55, MEZZ_Y, 4.0), "rot_y": PI * 0.5, "floor": "Fern Gallery / West"},
	{"pos": Vector3(11.55, MEZZ_Y, -5.05), "rot_y": -PI * 0.5, "floor": "Fern Gallery / East"},
	{"pos": Vector3(11.55, 2.0 * MEZZ_Y, 4.0), "rot_y": -PI * 0.5, "floor": "Star Loft / East"},
	{"pos": Vector3(11.55, MEZZ_Y, 4.0), "rot_y": -PI * 0.5, "floor": "Fern Gallery / East"},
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
var _batches: Array[Dictionary] = []
var _distant_meshes := {}
var _stacks := {}
var _cells := {}
var _available: Array[Dictionary] = []
var _detail_timer := 0.

# Loose books data (arrays indexed by book_id)
# Each dict: {genre, form, form_idx, pos, basis, scale, active}
var _loose_books: Array[Dictionary] = []

# Enchanted flying copies
# Each dict: {genre, node, active}
var _flying_books: Array[Dictionary] = []

# Claimable cases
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
var _cart_target: Vector3 = Vector3(-3.6, 0.0, 5.5)
var _cart_moving := false

# Barnaby Quill & Owlet Assistants
var _shopkeeper := preload("res://scripts/bookshop_room/FinchCounter.gd").new()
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
	_restore_lift()
	_sync_owlets()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.bookmarks_changed.connect(_on_bookmarks_changed)
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	_sync_pixel_shader()

	_completed = GameState.completed_rooms.has("cozy_bookshop")
	_refresh_hud()
	_hud.show_toast(
		"Moon & Moth   /   [R] Cart    [Q] Lantern    [E] Ride the brass lift with your cart",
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
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.28
	e.glow_bloom = 0.07
	env.environment = e
	add_child(env)


func _extract_book_meshes() -> void:
	# Blender exports each cover, page block and fitting as a separate child.
	# Bake their transforms once, batching by finish so only covers take genre dye.
	for form in FORMS:
		var packed := load(BookCatalog.form_glb(form)) as PackedScene
		var model := packed.instantiate() as Node3D
		var parts := model.find_children("*","MeshInstance3D",true,false)
		var bounds := AABB()
		var groups := {}
		for part: MeshInstance3D in parts:
			var box := part.transform * part.mesh.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
		var flat := Basis.IDENTITY if form=="scroll" else Basis(Vector3.BACK,PI/2.)
		var offset := Transform3D(flat,flat*(-bounds.get_center()))
		for part: MeshInstance3D in parts:
			for i in part.mesh.get_surface_count():
				var mat := part.get_active_material(i) as StandardMaterial3D
				if not groups.has(mat):
					groups[mat] = SurfaceTool.new()
				var tool: SurfaceTool = groups[mat]
				tool.append_from(part.mesh,i,offset*part.transform)
		var mesh := ArrayMesh.new()
		for mat: StandardMaterial3D in groups:
			var tool: SurfaceTool = groups[mat]
			var finish := mat.duplicate() as StandardMaterial3D
			finish.vertex_color_use_as_albedo = "Cover" in mat.resource_name or "Tint" in mat.resource_name
			tool.set_material(finish)
			tool.commit(mesh)
		_form_meshes[form] = mesh
		model.free()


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
	add_child(_hall)
	_hall.build()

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
	var table_mat := _make_mat(Color("4a2b1c"), 0.55)
	var stone_mat := _make_mat(Color("443c3c"), 0.88)
	var velvet_mat := _make_mat(Color("682240"), 0.85)
	var brass_mat := _make_mat(Color("ddb45a"), 0.26, 0.85)

	var rug := ShaderMaterial.new()
	rug.shader = preload("res://scripts/bookshop_room/MothRug.gdshader")
	rug.set_shader_parameter("field",Color("21443e"))
	_make_box(Vector3(11.6,.034,13.6),Vector3(0,.017,-1.2),rug,false)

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

	# Cozy Fireplace Reading Nook (Southwest, in the former stair bay)
	_make_box(Vector3(3.4, 2.5, 1.1), Vector3(-7.65, 1.25, 11.25), stone_mat)
	_make_box(Vector3(3.8, 0.22, 1.35), Vector3(-7.65, 2.55, 11.15), table_mat, false)
	_fire_light = OmniLight3D.new()
	_fire_light.position = Vector3(-7.65, 1.0, 10.1)
	_fire_light.light_color = Color("ff9e52")
	_fire_light.light_energy = 2.4
	_fire_light.omni_range = 11.5
	add_child(_fire_light)

	# Plush Velvet Armchairs flanking the Fireplace
	for ax in [-2.35, 2.35]:
		var ap := Vector3(ax - 7.65, 0.0, 9.5)
		_make_box(Vector3(1.05, 0.44, 0.95), ap + Vector3(0.0, 0.22, 0.0), velvet_mat)
		_make_box(Vector3(1.05, 0.85, 0.24), ap + Vector3(0.0, 0.68, 0.38), velvet_mat, false)

	# 3 Hanging Brass Chandeliers down the center nave
	for cz in [-3.0, 0.8, 4.6]:
		_make_box(Vector3(0.043, 3.32, 0.043), Vector3(0.0, Hall.TOP-1.66, cz), brass_mat, false)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.05
		tm.outer_radius = 1.18
		tm.material = brass_mat
		ring.mesh = tm
		ring.position = Vector3(0.0, Hall.TOP-3.32, cz)
		add_child(ring)
		var candle := _make_mat(Color("ffd481"),0.3,0.1,Color("ffbc57"),2.8)
		for j in 12:
			var v := Vector3(cos(j*PI/6),0,sin(j*PI/6))
			_make_box(Vector3(.095,.31,.095),ring.position + v*1.11 + Vector3.UP*.17,candle,false)
			if j%3==0:
				_make_box(Vector3(.05,.05,1.14),ring.position+v*.55,brass_mat,false,Vector3(0,PI/2-j*PI/6,0))
		var clgt := OmniLight3D.new()
		clgt.position = Vector3(0.0, Hall.TOP-3.42, cz)
		clgt.light_color = Color("ffe2b2")
		clgt.light_energy = 1.55
		clgt.omni_range = 17.5
		add_child(clgt)

	# Floating Golden Dust Motes across the Bookshop
	var dust := CPUParticles3D.new()
	dust.position = Vector3(0.0, Hall.TOP*.5, -1.0)
	dust.amount = 190
	dust.lifetime = 8.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(11.0, Hall.TOP*.48, 10.0)
	dust.gravity = Vector3(0.0, 0.02, 0.0)
	dust.initial_velocity_min = 0.04
	dust.initial_velocity_max = 0.14
	var dm := SphereMesh.new()
	dm.radius = 0.028
	dm.height = 0.056
	dm.material = _make_mat(Color("ffe8a6"), 0.2, 0.0, Color("ffd97d"), 1.8)
	dust.mesh = dm
	add_child(dust)

	_shopkeeper.position = Vector3(5.65,0.,11.58)
	_shopkeeper.rotation.y = PI
	add_child(_shopkeeper)
	_shopkeeper.build()


func _case_specs() -> Array[Dictionary]:
	var specs := BOOKCASE_SPECS.duplicate()
	for level in range(3,Hall.LEVELS.size()):
		for side in [-1.,1.]:
			for z in [-5.05,4.]:
				specs.append({"pos":Vector3(side*11.55,level*MEZZ_Y,z), "rot_y":-side*PI/2.,
					"floor":Hall.LEVELS[level]+(" / West" if side<0. else " / East")})
	return specs


func _build_bookcases() -> void:
	var wood_mat := _make_mat(Color("3b2216"), 0.60)
	var back_mat := _make_mat(Color("24150e"), 0.78)
	var brass_mat := _make_mat(Color("d6a84f"), 0.28, 0.85)
	var book_mat := StandardMaterial3D.new()
	book_mat.vertex_color_use_as_albedo = true
	book_mat.roughness = 0.48
	book_mat.metallic = 0.08

	var specs := _case_specs()
	for i in specs.size():
		var spec: Dictionary = specs[i]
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

		# Backboard, sides, top crown, and 10 shelves
		var parts := [
			[Vector3(3.20, 3.16, 0.08), Vector3(0.0, 1.58, -0.28), back_mat],
			[Vector3(0.14, 3.18, 0.62), Vector3(-1.55, 1.59, 0.0), wood_mat],
			[Vector3(0.14, 3.18, 0.62), Vector3(1.55, 1.59, 0.0), wood_mat],
			[Vector3(3.34, 0.16, 0.72), Vector3(0.0, 3.18, 0.02), wood_mat],
			[Vector3(3.28, 0.14, 0.68), Vector3(0.0, 0.07, 0.0), wood_mat],
		]
		for side in [-1.,1.]:
			parts.append([Vector3(.044,3.08,.041),Vector3(1.55*side,1.59,.326),brass_mat])
			for y in [.16,2.99]:
				parts.append([Vector3(.20,.16,.70),Vector3(1.55*side,y,0),wood_mat])
				parts.append([Vector3(.21,.035,.71),Vector3(1.55*side,y+.09,0),brass_mat])
		parts.append([Vector3(3.46,.081,.78),Vector3(0,3.3,.02),wood_mat])
		parts.append([Vector3(3.49,.042,.80),Vector3(0,3.36,.02),brass_mat])
		for tier in range(BookCatalog.TIERS_PER_BOOKCASE):
			var sy := 0.22 + float(tier) * SHELF_PITCH
			parts.append([Vector3(3.04,.017,.029),Vector3(0,sy,.289),brass_mat])
			parts.append([Vector3(3.04, 0.042, 0.56), Vector3(0.0, sy, 0.0), wood_mat])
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

		# MultiMesh for up to 1,000 shelved spines
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.instance_count = BookCatalog.BOOKS_PER_GENRE
		var spine_mesh := BoxMesh.new()
		spine_mesh.size = Vector3(.0265,.222,.18)
		spine_mesh.material = book_mat
		mm.mesh = spine_mesh
		mm.visible_instance_count = 0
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
			_gap.position = Vector3(0.0, 0.22 + float(STORY_TIER) * SHELF_PITCH + 0.021, 0.06)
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
	bs.size = Vector3(0.72, 1.15, 1.15)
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
	cmm.mesh = _form_meshes["grimoire"]
	for i in range(40):
		cmm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))
	_cart_cargo_mmi.multimesh = cmm
	_cart_node.add_child(_cart_cargo_mmi)

	_cart_label = Label3D.new()
	_cart_label.text = "Book Cart (0 / 60)\n[E] Load / Unload  /  [R] Call"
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
		mi.mesh = (_form_meshes[form] as Mesh).duplicate()
		for i in mi.mesh.get_surface_count():
			var finish := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if finish.vertex_color_use_as_albedo:
				mi.mesh.surface_set_material(i,_make_mat(g["color"],0.45,0.1))
		mi.scale = Vector3.ONE * 0.42
		return mi
	add_child(_player)


func _setup_books_and_restore() -> void:
	var state: Dictionary = GameState.bookshop_room_state
	var has_save := typeof(state) == TYPE_DICTIONARY and not state.is_empty() and state.has("bookcases")

	var remaining_per_genre: Array[int] = []
	for _g in range(BookCatalog.GENRES.size()):
		remaining_per_genre.append(BookCatalog.BOOKS_PER_GENRE)

	if GameState.is_room_completed("cozy_bookshop") and not state.has("flying_left"):
		# Preserve earned completion and the original shelf assignments in old saves.
		var prior: Array = state.get("bookcases",[])
		var used := {}
		var restored := []
		for i in _bookcases.size():
			var genre := int(prior[i].get("genre",-1)) if i<prior.size() else -1
			if genre<0 or genre>=_bookcases.size() or used.has(genre):
				genre = 0
				while used.has(genre):
					genre+=1
			used[genre] = true
			restored.append({"genre":genre,"count":BookCatalog.BOOKS_PER_GENRE})
		state = {"bookcases":restored}
		has_save = true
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

	# A caught copy remains a normal unsorted volume through save and reload.
	var airborne: Array = state.get("flying_left",[])
	var flying_per_genre: Array[int] = []
	for g_idx in range(BookCatalog.GENRES.size()):
		var limit := clampi(int(airborne[g_idx]),0,FLYING_PER_GENRE) if g_idx<airborne.size() else FLYING_PER_GENRE
		var fcnt := mini(limit, remaining_per_genre[g_idx])
		flying_per_genre.append(fcnt)
		remaining_per_genre[g_idx] -= fcnt

	_spawn_flying_books(flying_per_genre)
	_spawn_loose_books(remaining_per_genre)
	_recalc_sorted_total()


func _spawn_flying_books(flying_per_genre: Array[int]) -> void:
	var paper := _make_mat(Color("fff1c4"),.7,0.,Color("ffcb81"),.16)
	for genre in flying_per_genre.size():
		var dye := BookCatalog.color(genre)
		var gold := BookCatalog.trim(genre)
		var cover := _make_mat(dye,.53,.04,dye,.16)
		var trim := _make_mat(gold,.3,.38,gold,.68)
		for copy in flying_per_genre[genre]:
			var book := preload("res://scripts/bookshop_room/WingedVolume.gd").new()
			book.build(genre*FLYING_PER_GENRE+copy,cover,trim,paper)
			add_child(book)
			_flying_books.append({"genre":genre,"node":book,"active":true})
	_update_flying_books(0.)


func _batch_for(center: Vector3, form: String, count: int) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _distant_meshes[form]
	mm.instance_count = count
	mm.visible_instance_count = 0
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_batches.append({"node":mmi,"pos":center,"form":form,"close":false})
	return mmi


func _update_bindings() -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	for batch in _batches:
		var d := camera.global_position.distance_squared_to(batch.pos)
		var close := d < (49. if batch.close else 36.)
		if close!=batch.close:
			batch.close = close
			batch.node.multimesh.mesh = _form_meshes[batch.form] if close else _distant_meshes[batch.form]


func _cell(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x/4.),_floor_at(p.y),floori(p.z/4.))


func _index_volume(i: int) -> void:
	var book := _loose_books[i]
	var cell := _cell(book.pos)
	if not _cells.has(cell):
		_cells[cell] = {}
	_cells[cell][i] = true
	_available[book.genre][i] = true
	if book.stack>=0:
		if not _stacks.has(book.stack):
			_stacks[book.stack] = []
		_stacks[book.stack].append(i)


func _nearby(p: Vector3) -> Array:
	var c := _cell(p)
	var result := []
	for x in range(c.x-1,c.x+2):
		for z in range(c.z-1,c.z+2):
			var key := Vector3i(x,c.y,z)
			if _cells.has(key):
				result.append_array(_cells[key].keys())
	return result


func _spawn_loose_books(remaining_per_genre: Array[int]) -> void:
	for genre in remaining_per_genre.size():
		_available.append({})
	for form in FORMS:
		var simplified := BoxMesh.new()
		simplified.size = _form_meshes[form].get_aabb().size
		var binding := ShaderMaterial.new()
		binding.shader = preload("res://scripts/bookshop_room/DistantBook.gdshader")
		binding.set_shader_parameter("span",simplified.size)
		simplified.material = binding
		_distant_meshes[form] = simplified

	# Stacks sit in staggered rows. Heights are measured from each actual binding.
	var clusters: Array[Vector3] = [
		Vector3(-1.35,.035,-3.35),Vector3(1.35,.035,-2.65),
		Vector3(-.2,.035,.4),Vector3(-1.65,.035,3.4),Vector3(1.8,.035,3.6),
		Vector3(-5.,0.,-8.8),
	]
	for side in [-1.,1.]:
		for z in [-4.4,1.4]:
			clusters.append(Vector3(4.*side,.88,z))
		clusters.append(Vector3(6.4,0.,-1.5))
		for z in [-8.9,-5.6,-.4,4.4]:
			clusters.append(Vector3(9.36*side,0.,z))
		for level in range(1,Hall.LEVELS.size()):
			var y := level*MEZZ_Y
			for v in [Vector2(9.4,-2.75),Vector2(9.4,2.),Vector2(5.3,-9.4),Vector2(3.8,9.5),Vector2(9.4,8.25),Vector2(9.4,5.78),Vector2(9.4,-6.2),Vector2(9.4,-9.5),Vector2(1.26,9.5)]:
				clusters.append(Vector3(side*v.x,y+.012 if v.x==9.4 and absf(v.y)<8.8 else y,v.y))
	var stack_heights := {}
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

	# Cull piles independently. Only nearby covers need every clasp and bevel.
	var pools := {}
	var batch_sizes := {}
	for idx in pool.size():
		var pool_key := Vector2i(idx%clusters.size(),FORMS.find(BookCatalog.GENRES[pool[idx]].form))
		batch_sizes[pool_key] = batch_sizes.get(pool_key,0)+1
	for idx in range(pool.size()):
		var g_idx := pool[idx]
		var g := BookCatalog.get_genre(g_idx)
		var form := str(g["form"])
		var pool_key := Vector2i(idx%clusters.size(),FORMS.find(form))
		if not pools.has(pool_key):
			pools[pool_key] = _batch_for(clusters[pool_key.x],form,batch_sizes[pool_key])
		var mmi: MultiMeshInstance3D = pools[pool_key]
		var f_idx := mmi.multimesh.visible_instance_count
		mmi.multimesh.visible_instance_count += 1

		var center := clusters[idx % clusters.size()]
		var n := floori(float(idx)/clusters.size())
		# Leave the banker's lamp standing clear in the center of every desk.
		var slot := n%14
		if slot>=7:
			slot+=1
		var key := (idx%clusters.size())*16 + slot
		var x := float(slot%5-2)*.44
		var z := (floorf(slot/5.)-1.)*.44
		var sc := rng.randf_range(.94,1.06)
		var thickness := (_form_meshes[form] as Mesh).get_aabb().size.y*sc
		var base := float(stack_heights.get(key,0.))
		stack_heights[key] = base+thickness
		var pos := center+Vector3(x+rng.randf_range(-.012,.012),base+thickness*.5,z+rng.randf_range(-.012,.012))
		var basis := Basis(Vector3.UP,sin(key*2.4)*1.4+rng.randf_range(-.22,.22))
		var tf := Transform3D(basis.scaled(Vector3.ONE * sc), pos)

		mmi.multimesh.set_instance_transform(f_idx, tf)
		mmi.multimesh.set_instance_color(f_idx, g["color"])

		_loose_books.append({
			"genre": g_idx,
			"form": form,
			"form_idx": f_idx,
			"batch": mmi,
			"pos": pos,
			"basis": basis,
			"stack": key,
			"thickness": thickness,
			"scale": sc,
			"active": true,
		})

		_index_volume(idx)
	_update_bindings()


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
		if _phase != Lift.IDLE:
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

	if _phase != Lift.IDLE:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if _in_car() and mb.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_select_floor(1 if mb.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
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
	_detail_timer -= delta
	if _detail_timer<=0.:
		_detail_timer = .18
		_update_bindings()
	_sfx_cd = maxf(0.0, _sfx_cd - delta)
	_pull_cd = maxf(0.0, _pull_cd - delta)

	# Continuous hold-LMB pickup for comfy book-stacking
	if not _ui_open and _phase == Lift.IDLE and not _in_car() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _pull_cd <= 0.0:
		if _find_aimed_flying_book()<0 and _try_pickup_aimed_book():
			_pull_cd = 0.14

	_update_flying_books(delta)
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
	_shopkeeper.tend(_time,_player.position)
	if _fire_light:
		_fire_light.light_energy = 2.25 + sin(_time * 9.5) * 0.22 + cos(_time * 14.2) * 0.14


func _update_flying_books(delta: float) -> void:
	var calm := GameState.get_book_quell_level()
	for fb in _flying_books:
		if fb.active:
			fb.node.fly(delta,calm,MEZZ_Y,Hall.LEVELS.size()-1)


func _floor_at(y: float) -> int:
	return clampi(floori((y+.45)/MEZZ_Y),0,Hall.LEVELS.size()-1)


func _in_car() -> bool:
	var p := _player.position
	return absf(p.y - _level*MEZZ_Y) < 0.95 and absf(p.x)<1.94 and p.z < Hall.FRONT - 0.32


func _at_landing() -> bool:
	var p := _player.position
	return absf(p.x)<2.5 and p.z >= Hall.FRONT - 0.32 and p.z < Hall.FRONT + 2.75


func _select_floor(step: int) -> void:
	_choice = posmod(_choice+step,Hall.LEVELS.size())
	if _choice == _level:
		_choice = posmod(_choice+step,Hall.LEVELS.size())
	_hall.select(_level,_choice)
	SoundManager.play_sfx("ui_click",1.15,-7.0)


func _restore_lift() -> void:
	# A pre-lift save may have captured the cart in mid-air over the nave.
	_level = clampi(roundi(_cart_node.position.y/MEZZ_Y),0,Hall.LEVELS.size()-1)
	_cart_node.position.y = _level*MEZZ_Y
	_cart_target = _routes.park(_cart_node.position)
	_cart_node.position = _cart_target
	_hall.car.position.y = _cart_target.y
	_hall.set_open(_level,1.)
	_choice = 1 if _level==0 else 0
	_hall.select(_level,_choice)


func _roll_to(target: Vector3) -> void:
	_cart_path = _routes.route(_cart_node.position,target)
	_cart_target = _cart_path.back()
	_cart_moving = true
	SoundManager.play_sfx("cart_roll",randf_range(0.95,1.08),-4.0)


func _ride(dest: int, passenger: bool) -> void:
	if _phase != Lift.IDLE or dest==_level or dest<0 or dest>=Hall.LEVELS.size():
		return
	_rider = passenger
	_destination = dest
	_phase = Lift.BOARD
	_elapsed = 0.
	_hall.select(_level,dest)
	if passenger:
		# Hold the feet on the deck while keeping free look active.
		_player.velocity = Vector3.ZERO
		_player.set_physics_process(false)
		_player.position.y = _level*MEZZ_Y
		_player.position.z = clampf(_player.position.z,-11.17,-8.83)
		_player.position.x = clampf(_player.position.x,-1.55,1.55)
	var dock_x := -0.94 if passenger and _player.position.x > 0.0 else 0.94
	_roll_to(Vector3(dock_x,_level*MEZZ_Y,-10.25))


func _physics_process(delta: float) -> void:
	if _is_paused or _ui_open:
		return
	_update_cart(delta)
	if _phase==Lift.IDLE:
		_cart_label.visible = not _in_car() and _cart_node.position.distance_to(_player.position)<5.0
		return
	_cart_label.visible = false
	_elapsed += delta
	match _phase:
		Lift.BOARD:
			if _cart_moving:
				return
			_cart_node.rotation.y = 0.
			_phase = Lift.CLOSE
			_elapsed = 0.
			SoundManager.play_sfx("drawer_slide",0.74,-5.)
		Lift.CLOSE:
			_hall.set_open(_level,1.-smoothstep(0.,0.48,_elapsed))
			if _elapsed>=0.48:
				_phase = Lift.MOVE
				_elapsed = 0.
				SoundManager.play_sfx("cart_roll",0.58,-6.)
		Lift.MOVE:
			var duration := 0.9 + absi(_destination-_level)*0.78
			var t := smoothstep(0.,duration,_elapsed)
			var h := lerpf(_level*MEZZ_Y,_destination*MEZZ_Y,t)
			_hall.car.position.y = h
			_cart_node.position.y = h
			if _rider:
				_player.position.y = h
			if _elapsed >= duration:
				_level = _destination
				_choice = 1 if _level==0 else 0
				_cart_target = _cart_node.position
				_hall.select(_level,_choice)
				_phase = Lift.OPEN
				_elapsed = 0.
				SoundManager.play_sfx("idea_ding",0.83+0.1*_level,-6.)
		Lift.OPEN:
			_hall.set_open(_level,smoothstep(0.,0.48,_elapsed))
			if _elapsed>=0.48:
				_phase = Lift.IDLE
				if _rider:
					_player.set_physics_process(true)
				_rider = false
				_hud.show_toast("%02d   /   %s" % [_level+1,Hall.LEVELS[_level]],1.8,Color("ffdb9c"))
				if _deliver:
					_deliver = false
					_roll_to(_delivery_pos)


func _update_cart(delta: float) -> void:
	if not _cart_moving:
		return
	var distance := delta*7.8
	while distance>0.0 and not _cart_path.is_empty():
		var waypoint := _cart_path[0]
		var diff := waypoint-_cart_node.position
		var step := minf(distance,diff.length())
		_cart_node.position = _cart_node.position.move_toward(waypoint,step)
		if diff.length_squared()>0.00001:
			_cart_node.rotation.y = lerp_angle(_cart_node.rotation.y,atan2(diff.x,diff.z),minf(1.,step*6.))
		distance -= step
		if _cart_node.position.is_equal_approx(waypoint):
			_cart_path.pop_front()
	_cart_moving = not _cart_path.is_empty()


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
						var live := _available[g_idx].keys()
						if not live.is_empty():
							found_case = int(bc["idx"])
							found_book = live[randi()%live.size()]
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
			if bi < 0 or bi >= _loose_books.size() or not _loose_books[bi]["active"] or _loose_books[bi].genre!=ow.genre:
				ow["state"] = "idle"
				ow["timer"] = 1.0
				continue
			var tgt: Vector3 = (_loose_books[bi]["pos"] as Vector3) + Vector3(0.0, 0.35, 0.0)
			var waypoint := tgt
			if absf(tgt.y-node.position.y)>2.65:
				waypoint = Vector3(clampf(node.position.x,-5.6,5.6),node.position.y,clampf(node.position.z,-3.7,5.4))
				if node.position.distance_to(waypoint)<.15:
					waypoint.y = tgt.y
			var d := waypoint - node.position
			if node.position.distance_to(tgt) < 0.35:
				_deactivate_loose_book(bi)
				ow["state"] = "deliver"
			else:
				node.position += d.normalized() * minf(d.length(), delta * 7.2)
				node.rotation.y = atan2(d.x, d.z)
		elif st == "deliver":
			var ci: int = ow["target_case"]
			var bc: Dictionary = _bookcases[ci]
			var tgt: Vector3 = (bc["pos"] as Vector3) + Vector3(0.0, 2.0, 0.0)
			var waypoint := tgt
			if absf(tgt.y-node.position.y)>2.65:
				waypoint = Vector3(clampf(node.position.x,-5.6,5.6),node.position.y,clampf(node.position.z,-3.7,5.4))
				if node.position.distance_to(waypoint)<.15:
					waypoint.y = tgt.y
			var d := waypoint - node.position
			if node.position.distance_to(tgt) < 0.55:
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
		var mmi: MultiMeshInstance3D = b.batch
		var col: Color = glow_col if int(b["genre"]) == g_idx else BookCatalog.color(int(b["genre"])).darkened(0.35)
		mmi.multimesh.set_instance_color(int(b["form_idx"]), col)
	for bc in _bookcases:
		(bc["beacon"] as Node3D).visible = (int(bc["genre"]) == g_idx)


func _clear_lantern_highlight() -> void:
	_lantern_genre = -1
	for b in _loose_books:
		if not b["active"]:
			continue
		var mmi: MultiMeshInstance3D = b.batch
		mmi.multimesh.set_instance_color(int(b["form_idx"]), BookCatalog.color(int(b["genre"])))
	for bc in _bookcases:
		(bc["beacon"] as Node3D).visible = false


# ---------------- Aiming & Interactions ----------------

func _same_floor(shelf: Node3D) -> bool:
	return _floor_at(_player.position.y)==_floor_at(shelf.position.y)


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
			var ray := PhysicsRayQueryParameters3D.create(origin,p,1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				continue
			best_score = perp
			best_idx = i
	return best_idx


func _find_aimed_loose_book() -> int:
	var cam: Camera3D = _player.camera
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var best_idx := -1
	var best_metric := 0.42
	for i in _nearby(_player.position):
		var b := _loose_books[i]
		if not b["active"]:
			continue
		var p: Vector3 = b["pos"]
		var to := p - origin
		var dist := to.length()
		if dist > REACH or dist < 0.15 or _floor_at(p.y)!=_floor_at(_player.position.y):
			continue
		var proj := to.dot(fwd)
		if proj <= 0.0:
			continue
		var perp := (to - fwd * proj).length()
		var metric := perp+dist*.036
		if metric < best_metric:
			best_metric = metric
			best_idx = i
	return best_idx


func _update_crosshair_prompt() -> void:
	if _phase!=Lift.IDLE:
		var note := "Boarding cart" if _phase==Lift.BOARD else "Book lift"
		_hud.set_prompt("%s   /   %s" % [note,Hall.LEVELS[_destination]],"%d books on cart" % _get_cart_total(),Color("ffd893"))
		return
	if _in_car():
		_hud.set_prompt("[E] Ride to %s" % Hall.LEVELS[_choice],"Scroll for floor   /   Cart boards automatically",Color("ffd893"))
		return
	if _at_landing():
		if _floor_at(_player.position.y)!=_level:
			_hud.set_prompt("[E] Call the book lift","The cart travels with the lift",Color("ffd893"))
			return
		if -_player.camera.global_basis.z.z < -0.5:
			_hud.set_prompt("Step inside the lift","Scroll to choose a floor, then press [E]",Color("ffd893"))
			return
	var f_idx := _find_aimed_flying_book()
	if f_idx >= 0:
		var g_idx: int = _flying_books[f_idx]["genre"]
		_hud.set_prompt(
			"[LMB] Catch Flying %s!" % BookCatalog.display_name(g_idx),
			"Catch for +8 bookmarks, then shelve it with its genre",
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
			_hud.set_prompt("[E] Miss Finch & Barnaby Quill", "Moon & Moth Upgrades & Owlets", Color("ffd87a"))
			return
		if col.has_meta("book_cart"):
			var ct := _get_cart_total()
			var cap := GameState.get_book_cart_capacity()
			_hud.set_prompt(
				"[E] Load Arms -> Cart (%d / %d)" % [ct, cap],
				"[RMB] Take stack from Cart  /  [R] Summon Cart",
				Color("5be296")
			)
			return
		if col.has_meta("bookcase_idx") and _same_floor(col):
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
	if _in_car():
		var hit_cart := _raycast_interactable()
		if not hit_cart.is_empty() and hit_cart.collider.has_meta("book_cart"):
			load_arms_to_cart()
		return
	# 1. Catch Enchanted Flying Book mid-air!
	var f_idx := _find_aimed_flying_book()
	if f_idx >= 0:
		catch_flying_book(f_idx)
		return

	# 2. Shelve directly into aimed Bookcase!
	var hit := _raycast_interactable()
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col.has_meta("bookcase_idx") and _same_floor(col):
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
	if _phase!=Lift.IDLE:
		return
	if _in_car():
		_ride(_choice,true)
		return
	if _at_landing() and _floor_at(_player.position.y)!=_level:
		_ride(_floor_at(_player.position.y),false)
		return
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
	elif col.has_meta("bookcase_idx") and _same_floor(col):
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
	var taken := _loose_books[bi]
	_cells[_cell(taken.pos)].erase(bi)
	_available[taken.genre].erase(bi)
	if int(taken["stack"])>=0:
		for other in _stacks[taken.stack]:
			var b := _loose_books[other]
			if b["active"] and b["stack"]==taken["stack"] and b["pos"].y>taken["pos"].y:
				var old_cell := _cell(b.pos)
				b["pos"].y -= float(taken["thickness"])
				if old_cell!=_cell(b.pos):
					_cells[old_cell].erase(other)
					if not _cells.has(_cell(b.pos)):
						_cells[_cell(b.pos)]={}
					_cells[_cell(b.pos)][other] = true
				var pile: MultiMeshInstance3D = b.batch
				var tf := Transform3D((b["basis"] as Basis).scaled(Vector3.ONE*float(b["scale"])),b["pos"])
				pile.multimesh.set_instance_transform(int(b["form_idx"]),tf)
	var mmi: MultiMeshInstance3D = taken.batch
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
		for i in _nearby(origin):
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
	if _get_held_total()>=GameState.get_book_hand_capacity() and _get_cart_total()>=GameState.get_book_cart_capacity():
		_hud.show_toast("Both arms and cart are full. Shelve a stack first.",2.)
		return false
	fb["active"] = false
	(fb["node"] as Node3D).visible = false

	# If hands are full, send directly into the Cart if it has room, otherwise leave the book airborne
	if _get_held_total() < GameState.get_book_hand_capacity():
		_add_held_book(g_idx, 1)
	else:
		_cart_books[g_idx] = int(_cart_books.get(g_idx, 0)) + 1
		_refresh_cart_visuals()

	GameState.book_flying_caught += 1
	_snapshot_room()
	GameState.add_bookmarks(8)
	GameState.unlock_badge("flying_tome")
	SoundManager.play_sfx("page_flutter_%d" % (randi() % 2), randf_range(0.95, 1.12), -3.0)
	_hud.show_toast("Caught a runaway %s! +8 Bookmarks!" % BookCatalog.display_name(g_idx), 2.8, Color("ffd87a"))
	_refresh_hud()
	return true


func _drop_one_book() -> void:
	if _in_car() or _at_landing():
		_hud.show_toast("Keep the lift entrance clear",1.4)
		return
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
		# An airborne or restored held book need not have a former pile slot.
		reuse = _loose_books.size()
		var dropped := _batch_for(_player.position,form,1)
		dropped.multimesh.visible_instance_count = 1
		_loose_books.append({"form":form,"batch":dropped,"form_idx":0,"scale":1.,
			"basis":Basis.IDENTITY,"thickness":_form_meshes[form].get_aabb().size.y})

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
	drop_pos.y = _floor_at(_player.position.y)*MEZZ_Y
	drop_pos = _routes.park(drop_pos)
	if absf(drop_pos.x)<2.6:
		drop_pos.z = maxf(drop_pos.z,-7.25)
	var rug := absf(drop_pos.x)<5.8 and absf(drop_pos.z+1.2)<6.8
	drop_pos.y += float(_loose_books[reuse].thickness)*.5 + (.034 if rug else .012)
	var b := _loose_books[reuse]
	b["genre"] = g_idx
	b["stack"] = -1
	b["pos"] = drop_pos
	b["active"] = true
	_index_volume(reuse)
	var tf := Transform3D((b["basis"] as Basis).scaled(Vector3.ONE * float(b["scale"])), drop_pos)
	var mmi: MultiMeshInstance3D = b.batch
	mmi.multimesh.set_instance_transform(int(b["form_idx"]), tf)
	mmi.multimesh.set_instance_color(int(b["form_idx"]), BookCatalog.color(g_idx))
	SoundManager.play_sfx("book_thwack_0", 0.85, -6.0)
	_refresh_hud()


func summon_cart() -> void:
	if _phase != Lift.IDLE:
		return
	var p := _player.position
	var floor_idx := _floor_at(p.y)
	var forward := -_player.camera.global_transform.basis.z
	forward.y = 0.0
	var target := p + forward.normalized()*1.65
	target.y = floor_idx*MEZZ_Y
	if _in_car():
		target = Vector3(-1.0 if p.x>0.0 else 1.0,target.y,-10.25)
	elif absf(target.x)<2.6:
		target.z = maxf(target.z,-7.25)
	if floor_idx != _level:
		_delivery_pos = target
		_deliver = true
		_ride(floor_idx,false)
	else:
		_roll_to(target)
		_hud.show_toast("Cart on its way",1.5,Color("5be296"))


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
	_cart_label.text = "Book Cart (%d / %d)\n[E] Load / Unload  /  [R] Call" % [ct, cap]
	var cmm := _cart_cargo_mmi.multimesh
	var slot := 0
	var keys := _cart_books.keys()
	keys.sort()
	for k in keys:
		var g_idx := int(k)
		var cnt := int(_cart_books[g_idx])
		# Fill both decks with upright books. Beyond 40, sample the mix
		# proportionally while retaining at least one spine of each genre.
		var icons := cnt if ct<=40 else 1 + floori((40.-keys.size())*(cnt-1)/maxf(1.,ct-keys.size()))
		for _i in range(icons):
			if slot >= 40:
				break
			var dims := cmm.mesh.get_aabb().size
			var x := -.135 if (slot%20)<10 else .135
			var z := -.405 + float(slot%10)*.09
			var y := (.70 if slot<20 else .24)*1.15
			var height := .23 + .017*(slot%4)
			var size := Vector3(.247,.081,height)/dims
			var pose := Basis(Vector3.RIGHT,PI/2.) * Basis.from_scale(size)
			cmm.set_instance_transform(slot, Transform3D(pose,Vector3(x,y+height*.5,z)))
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


func _cart_near(p: Vector3) -> bool:
	return absf(p.y-_cart_node.position.y)<0.2 and _cart_node.position.distance_to(p)<=4.5


func shelve_at_bookcase(ci: int) -> int:
	if ci < 0 or ci >= _bookcases.size():
		return 0
	var bc: Dictionary = _bookcases[ci]
	var target_genre: int = int(bc["genre"])

	# If bookcase is unclaimed, claim it using Alice's active held genre (or Cart's first genre if nearby)
	if target_genre < 0:
		var candidate := _active_genre
		if candidate < 0 and _cart_near(bc["pos"]):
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
	if room > 0 and _cart_near(bc["pos"]):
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

	# Bookmark payout: +1 per book, +15 per completed 100-book tier, +100 per completed 1,000-book bookcase!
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

	_snapshot_room()
	GameState.add_bookmarks(bonus)
	GameState.unlock_badge("first_book")

	if GameState.book_sorted >= GameState.book_total and not _completed:
		_completed = true
		var outfit_name := GameState.complete_room("cozy_bookshop")
		if _gap:
			_gap.sync()
			_refresh_bookcase_visuals(STORY_CASE)
		SoundManager.play_sfx("set_complete", 1.08, -1.0)
		var msg := "ALL 24,000 FANTASY VOLUMES SORTED! Barnaby Quill is overjoyed!"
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
	# Only build the new spines, except when opening the Wonderland gap.
	var first := mm.visible_instance_count
	if ci == STORY_CASE and ShelfGap.active():
		first = 0
	for slot in range(first,cnt):
		var tier := floori(float(slot) / BookCatalog.BOOKS_PER_TIER)
		var col_i := slot % BookCatalog.BOOKS_PER_TIER
		var x := (col_i-49.5)*.02935
		if ci == STORY_CASE and tier == STORY_TIER and ShelfGap.active():
			x = (col_i-49.5)*.0284 + (.046 if col_i>=50 else -.046)
		var h_scale := .86 + float((slot*17)%10)*.026
		var y := .241 + tier*SHELF_PITCH + .111*h_scale
		mm.set_instance_transform(slot,Transform3D(Basis.from_scale(Vector3(1.,h_scale,1.)),Vector3(x,y,.153)))
		mm.set_instance_color(slot,trim_col.lerp(base_col,.72) if slot%5==0 else base_col)
	mm.visible_instance_count = cnt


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
	_hud.set_cart_note("Cart: %d / %d [R]  /  Flying Tomes: %d  /  [Q] Lantern" % [_get_cart_total(), GameState.get_book_cart_capacity(), flying_left])

	var cap := GameState.get_book_hand_capacity()
	var total_held := _get_held_total()
	_hud.update_held(_held, _active_genre, total_held, cap)
	_refresh_cart_visuals()

	# The hand renderer caches the complete genre mix, even when the total is unchanged.
	_player.update_held_candy_visual(_active_genre if total_held > 0 else -1, total_held, false, _held)


func _save_room_state() -> void:
	_snapshot_room()
	GameState.save_game()


func _snapshot_room() -> void:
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
	# Resume at a complete landing, never half way up the shaft.
	var parked := _cart_node.position
	if _phase != Lift.IDLE:
		parked = Vector3(1.,_destination*MEZZ_Y,-10.25)
	var flying_left := []
	flying_left.resize(BookCatalog.GENRES.size())
	flying_left.fill(0)
	for fb in _flying_books:
		if fb.active:
			flying_left[fb.genre]+=1
	GameState.bookshop_room_state = {
		"flying_left":flying_left,
		"bookcases": bc_arr,
		"held": held_save,
		"cart": cart_save,
		"cart_pos": [parked.x, parked.y, parked.z],
	}
