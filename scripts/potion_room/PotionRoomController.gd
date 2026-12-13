class_name PotionRoomController
extends Node3D

## Room 2: THE COZY ALCHEMIST'S POTION LIBRARY!
##  - Warm golden-amber candlelit apothecary library with crackling hearth fireplace, glowing stained-glass
##    windows, brass candelabras, hanging dried herbs, plush burgundy aisle rugs, stacked grimoires,
##    drifting golden dust motes & 3 central oak Alchemist Sorting Worktables!
##  - ~4x MORE Potions: 312 colorful mixed vials spanning 5 distinct sculpted glass shapes (2..6 doses each)
##    with crisp QOL dose indicators, plus just 10 empty work flasks on the worktables!
##  - Effortless 2-Button "Pick & Pour" Controls:
##      [LMB / E] on vial -> Pick Up   |   [LMB / E] on another vial -> Pour matching top color!
##      [LMB / E] on matching Giant Vessel -> Dump purified vial!
##      [RMB] on shelf/table -> Place there   |   [RMB] elsewhere -> Return cleanly to shelf!
##      [Z] Undo last pour   |   [Tab] Open Binder (Trinkets, Badges & Stats)!

signal exit_to_hallway_requested()

const DOSES_PER_GIANT_VIAL := 40 # 40 doses x 8 Giant Vessels = 320 total doses to complete room!
const MIXED_VIAL_COUNT := 312    # ~4x more potions than before!
const EMPTY_WORK_VIALS := 10     # Just a few handy empty flasks on worktables & aisle ends!

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _binder_ui: TrinketBinderUI
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _hud_prompt: Label
var _hud_sub: Label
var _hand_status_panel: PanelContainer
var _hand_status_lbl: Label
var _progress_lbl: Label
var _moondrops_lbl: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _vials: Array[PotionVial] = []
var _giant_vials: Array[GiantCollectorVial] = []
var _shelf_slots_by_bay: Array = []
var _worktable_slots: Array[Vector3] = []
var _hearth_light: OmniLight3D = null
var _candle_lights: Array[OmniLight3D] = []

# Effortless 1-Hand Pick & Pour System + Undo Stack!
var _held_vial: PotionVial = null
var _vm_root: Node3D
var _vm_shape_nodes: Array[Node3D] = []
var _vm_shape_layers: Array = [] # Array of Array[MeshInstance3D] per shape 0..4!
var _place_ring: MeshInstance3D = null
var _pour_anim_t: float = 0.0
var _undo_stack: Array[Dictionary] = [] # [{src, dst, count, color}]

var _last_hovered_vial: PotionVial = null
var _is_paused: bool = false
var _ui_open: bool = false
var _room_completed_triggered: bool = false
var _floor_vial_spots: Array[Vector3] = []


func _ready() -> void:
	SoundManager.play_music("potion_pantry")
	_setup_environment()
	_build_cozy_library_architecture()
	_build_wall_island_shelves_and_tables()
	_spawn_mixed_and_empty_vials()
	_build_giant_collector_vials()
	_setup_player()
	_setup_held_vial_viewmodel()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.badge_unlocked.connect(func(b: Dictionary):
		_show_toast("★ Badge Unlocked: %s %s ★" % [str(b.get("icon", "★")), str(b.get("name", ""))], 3.8)
	)
	_sync_pixel_shader()
	_update_hud_counters()
	_refresh_held_viewmodel()
	_show_toast("Welcome to the Alchemist's Potion Library! [LMB] Pick up vial → [LMB] Pour into matching vial → [RMB] Put down!", 5.2)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.11, 0.07, 0.06) # Warm dark mahogany hearth tone!
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.86, 0.68) # Warm honey-amber candlelight ambient!
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)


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


func _build_cozy_library_architecture() -> void:
	"""Warm, golden-amber candlelit Alchemist's Potion Library (16.8m x 16.8m) with timber ceiling beams,
	crackling stone hearth fireplace, glowing stained-glass library windows, brass candelabras,
	plush burgundy aisle rugs, hanging dried herbs, and floating golden dust motes!"""
	var floor_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(9.0, 9.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/potion_wall.png", 0.82, Vector3(8.0, 2.0, 1.0))
	var oak_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72, Vector3(6.0, 6.0, 1.0))

	# Warm honey-oak floorboards + vaulted dark-oak ceiling + cozy stone/oak walls
	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, 4.9, 0.0), oak_mat)
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4, -8.4), wall_mat)
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4,  8.4), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3(-8.4, 2.4, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3( 8.4, 2.4, 0.0), wall_mat)

	# Exposed cozy oak ceiling rafters & wall wainscoting trim
	for bz in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(16.8, 0.24, 0.26)
		bm.material = oak_mat
		beam.mesh = bm
		beam.position = Vector3(0.0, 4.68, bz)
		add_child(beam)

	# Plush Burgundy & Gold Velvet Library Runners down the main center & side aisles!
	var rug_mat := StandardMaterial3D.new()
	rug_mat.albedo_color = Color(0.46, 0.10, 0.16)
	rug_mat.roughness = 0.94
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.84, 0.64, 0.24)
	trim_mat.roughness = 0.70
	for rx in [-5.6, 0.0, 5.6]:
		var rlen := 13.6 if rx == 0.0 else 11.0
		var rwid := 2.4 if rx == 0.0 else 1.6
		var rug := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(rwid, rlen)
		pm.material = rug_mat
		rug.mesh = pm
		rug.position = Vector3(rx, 0.012, 0.4)
		add_child(rug)
		# Golden woven border strips
		for side in [-1.0, 1.0]:
			var strip := MeshInstance3D.new()
			var sm := PlaneMesh.new()
			sm.size = Vector2(0.09, rlen - 0.2)
			sm.material = trim_mat
			strip.mesh = sm
			strip.position = Vector3(rx + side * (rwid * 0.45), 0.014, 0.4)
			add_child(strip)

	# Hanging Brass Candelabra Chandeliers casting warm honey-amber candlelight!
	_candle_lights.clear()
	for lx in [-4.8, 0.0, 4.8]:
		for lz in [-4.5, 0.5, 5.2]:
			var chand := AssetHelper.instantiate_glb("res://assets/models/potions/candelabra.glb", Vector3(1.10, 1.10, 1.10))
			chand.position = Vector3(lx, 4.78, lz)
			add_child(chand)
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx, 3.72, lz)
			ol.light_color = Color(1.0, 0.80, 0.50) if (int(absf(lx + lz)) % 2 == 0) else Color(1.0, 0.74, 0.42)
			ol.light_energy = 1.95
			ol.omni_range = 11.2
			add_child(ol)
			_candle_lights.append(ol)

	# Hanging Dried Lavender, Sage & Marigold Herb Bundles dangling along the ceiling beams!
	for hx in [-6.0, -2.0, 2.0, 6.0]:
		for hz in [-3.0, 0.0, 3.0]:
			var herb := AssetHelper.instantiate_glb("res://assets/models/potions/hanging_herbs.glb", Vector3(1.25, 1.25, 1.25))
			herb.position = Vector3(hx, 4.56, hz)
			herb.rotation_degrees.y = fmod(absf(hx * 37.0 + hz * 53.0), 360.0)
			add_child(herb)

	# Cozy Crackling Stone & Oak Library Hearth Fireplace on the South-West Wall!
	var hearth := StaticBody3D.new()
	hearth.name = "AlchemistHearth"
	hearth.collision_layer = 1
	hearth.position = Vector3(-4.6, 0.0, 7.95)
	hearth.rotation_degrees.y = 180.0
	var hcol := CollisionShape3D.new()
	var hbox := BoxShape3D.new()
	hbox.size = Vector3(2.55, 2.2, 0.92)
	hcol.shape = hbox
	hcol.position = Vector3(0.0, 1.1, 0.0)
	hearth.add_child(hcol)
	hearth.add_child(AssetHelper.instantiate_glb("res://assets/models/potions/hearth_fireplace.glb", Vector3.ONE))
	add_child(hearth)

	_hearth_light = OmniLight3D.new()
	_hearth_light.position = Vector3(-4.6, 0.85, 7.15)
	_hearth_light.light_color = Color(1.0, 0.56, 0.18)
	_hearth_light.light_energy = 3.2
	_hearth_light.omni_range = 9.5
	add_child(_hearth_light)

	# Rising glowing fireplace embers
	var embers := CPUParticles3D.new()
	embers.position = Vector3(-4.6, 0.45, 7.75)
	embers.amount = 18
	embers.lifetime = 1.6
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.42, 0.08, 0.18)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.gravity = Vector3(0.0, 0.25, 0.0)
	embers.initial_velocity_min = 0.25
	embers.initial_velocity_max = 0.55
	var em := SphereMesh.new()
	em.radius = 0.014
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = Color(1.0, 0.66, 0.22)
	em.material = emat
	embers.mesh = em
	add_child(embers)

	# 4 Warm Amber Stained-Glass Gothic Library Windows mounted high along West, East & South walls!
	for wspec in [
		[Vector3(-8.26, 2.05, -6.7),  90.0],
		[Vector3( 8.26, 2.05, -6.7), -90.0],
		[Vector3(-8.26, 2.05,  6.5),  90.0],
		[Vector3( 8.26, 2.05,  6.5), -90.0],
		[Vector3( 4.60, 1.55,  8.26), 180.0],
	]:
		var win := AssetHelper.instantiate_glb("res://assets/models/potions/stained_window.glb", Vector3(1.05, 1.05, 1.05))
		win.position = wspec[0]
		win.rotation_degrees.y = float(wspec[1])
		add_child(win)

	# Gently Drifting Warm Golden Dust Motes floating through the library air!
	var motes := CPUParticles3D.new()
	motes.position = Vector3(0.0, 2.3, 0.0)
	motes.amount = 75
	motes.lifetime = 6.5
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(7.0, 1.8, 7.0)
	motes.direction = Vector3(0.0, 0.15, 0.0)
	motes.spread = 180.0
	motes.gravity = Vector3(0.0, 0.02, 0.0)
	motes.initial_velocity_min = 0.02
	motes.initial_velocity_max = 0.08
	var mm := SphereMesh.new()
	mm.radius = 0.012
	mm.radial_segments = 6
	mm.rings = 4
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_color = Color(1.0, 0.88, 0.56, 0.72)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.material = mmat
	motes.mesh = mm
	add_child(motes)

	# Exit Hallway Door on South Wall!
	var door := StaticBody3D.new()
	door.collision_layer = 1 | 4
	door.position = Vector3(0.0, 0.0, 8.22)
	door.rotation.y = PI
	door.set_meta("hallway_exit", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.6, 2.6, 0.38)
	dcol.shape = dbox
	dcol.position = Vector3(0.0, 1.3, 0.0)
	door.add_child(dcol)
	door.add_child(AssetHelper.instantiate_glb("res://assets/models/props/potion_pantry_door.glb", Vector3.ONE))

	var dlbl := Label3D.new()
	dlbl.text = "← BACK TO HALLWAY"
	dlbl.position = Vector3(0.0, 2.84, 0.18)
	dlbl.font_size = 22
	dlbl.pixel_size = 0.0042
	dlbl.modulate = Color(1.0, 0.90, 0.72)
	dlbl.outline_modulate = Color(0.14, 0.07, 0.04)
	dlbl.outline_size = 6
	dlbl.shaded = false
	door.add_child(dlbl)
	add_child(door)


func _place_apothecary_shelf(pos: Vector3, rot_y_deg: float, is_island: bool = false) -> void:
	"""Places an apothecary shelf with INDIVIDUAL thin plank & side-post colliders (NOT one enclosing box!)
	so every open shelf bay is 100% open to raycasts, densely packed with 8 columns x 4 tiers!"""
	var sb := StaticBody3D.new()
	sb.name = "ApothecaryShelf"
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation_degrees.y = rot_y_deg
	sb.set_meta("shelf_surface", true)

	for sx in [-1.16, 1.16]:
		var pcol := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3(0.09, 2.52, 0.56)
		pcol.shape = pbox
		pcol.position = Vector3(sx, 1.26, 0.0)
		sb.add_child(pcol)

	for ty in [0.14, 0.78, 1.38, 1.98, 2.48]:
		var tcol := CollisionShape3D.new()
		var tbox := BoxShape3D.new()
		tbox.size = Vector3(2.36, 0.06, 0.54)
		tcol.shape = tbox
		tcol.position = Vector3(0.0, ty, 0.0)
		sb.add_child(tcol)

	sb.add_child(AssetHelper.instantiate_glb("res://assets/models/potions/apothecary_shelf.glb", Vector3.ONE))
	# Cozy stack of antique leather alchemy grimoires resting on top of each shelf cornice!
	var books := AssetHelper.instantiate_glb("res://assets/models/potions/book_stack.glb", Vector3(1.15, 1.15, 1.15))
	books.position = Vector3(-0.72 if is_island else 0.68, 2.51, 0.0)
	books.rotation_degrees.y = 18.0 if is_island else -22.0
	sb.add_child(books)
	add_child(sb)

	# Register lushly stocked vial slots across ALL 4 open shelf tiers (8 columns per plank!)
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	var bay_slots: Array[Vector3] = []
	for ty in [0.17, 0.81, 1.41, 2.01]:
		for sx in [-0.96, -0.69, -0.42, -0.14, 0.14, 0.42, 0.69, 0.96]:
			if is_island:
				bay_slots.append(pos + basis * Vector3(sx, ty, -0.15))
				bay_slots.append(pos + basis * Vector3(sx, ty,  0.15))
			else:
				bay_slots.append(pos + basis * Vector3(sx, ty, 0.04))
	_shelf_slots_by_bay.append(bay_slots)


func _place_alchemist_worktable(pos: Vector3, rot_y_deg: float) -> void:
	"""Cozy central Oak Alchemist Worktable w/ open tabletop workspace for sorting & setting down vials!"""
	var tb := StaticBody3D.new()
	tb.name = "AlchemistWorktable"
	tb.collision_layer = 1
	tb.position = pos
	tb.rotation_degrees.y = rot_y_deg
	tb.set_meta("shelf_surface", true)

	var tcol := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(2.22, 0.88, 1.06)
	tcol.shape = tbox
	tcol.position = Vector3(0.0, 0.44, 0.0)
	tb.add_child(tcol)

	tb.add_child(AssetHelper.instantiate_glb("res://assets/models/potions/alchemist_worktable.glb", Vector3.ONE))
	add_child(tb)

	# Warm table candle glow
	var tl := OmniLight3D.new()
	tl.position = pos + Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Vector3(0.86, 1.18, -0.28)
	tl.light_color = Color(1.0, 0.72, 0.34)
	tl.light_energy = 1.15
	tl.omni_range = 4.6
	add_child(tl)
	_candle_lights.append(tl)

	# Register tidy open tabletop vial slots right in front of the player!
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	for sx in [-0.42, -0.14, 0.14, 0.42]:
		for sz in [-0.18, 0.18]:
			_worktable_slots.append(pos + basis * Vector3(sx, 0.88, sz))


func _build_wall_island_shelves_and_tables() -> void:
	_shelf_slots_by_bay.clear()
	_worktable_slots.clear()

	# West Wall Shelves (4 tall bays)
	for sz in [-4.5, -1.5, 1.5, 4.5]:
		_place_apothecary_shelf(Vector3(-7.95, 0.0, sz), 90.0, false)

	# East Wall Shelves (4 tall bays)
	for sz in [-4.5, -1.5, 1.5, 4.5]:
		_place_apothecary_shelf(Vector3(7.95, 0.0, sz), -90.0, false)

	# West Island Aisle (2 double-sided bays)
	_place_apothecary_shelf(Vector3(-3.65, 0.0, -1.4), 90.0, true)
	_place_apothecary_shelf(Vector3(-3.65, 0.0,  2.2), 90.0, true)

	# East Island Aisle (2 double-sided bays)
	_place_apothecary_shelf(Vector3(3.65, 0.0, -1.4), -90.0, true)
	_place_apothecary_shelf(Vector3(3.65, 0.0,  2.2), -90.0, true)

	# 2 Cozy Central Oak Alchemist Worktables down the middle library nave!
	_place_alchemist_worktable(Vector3(0.0, 0.0, -2.2), 0.0)
	_place_alchemist_worktable(Vector3(0.0, 0.0,  2.0), 180.0)


func _spawn_mixed_and_empty_vials() -> void:
	"""Packs the library shelves lushly with 312 mixed potion vials (~4x more potions!) spanning ALL 5
	sculpted vial shapes (2..6 doses), plus ONLY 10 empty work flasks on the central oak worktables!"""
	_vials.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213

	# 1. Assign shapes evenly across all 312 mixed vials (Teardrop 2, Round 3, Tube 4, Diamond 5, Urn 6)
	var vial_shapes: Array[int] = []
	var total_doses_needed := 0
	for i in range(MIXED_VIAL_COUNT):
		var s_idx := i % PotionCatalog.VIAL_SHAPES.size()
		vial_shapes.append(s_idx)
		var cap: int = int(PotionCatalog.get_shape_def(s_idx)["capacity"])
		# Leave ~15% of mixed vials 1 dose short of full so you can start pouring right away on shelves!
		var fill_n := cap - (1 if (i % 7 == 0 and cap >= 3) else 0)
		total_doses_needed += fill_n

	# 2. Build balanced pool of all 8 potion colors (exact equal share across all 8 colors!)
	var pool: Array[int] = []
	for k in range(total_doses_needed):
		pool.append(k % PotionCatalog.POTIONS.size())
	# Deterministic shuffle
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var mixed_specs: Array = []
	var cursor := 0
	for i in range(MIXED_VIAL_COUNT):
		var s_idx := vial_shapes[i]
		var cap: int = int(PotionCatalog.get_shape_def(s_idx)["capacity"])
		var fill_n := cap - (1 if (i % 7 == 0 and cap >= 3) else 0)
		var arr: Array[int] = []
		for _d in range(fill_n):
			arr.append(pool[cursor])
			cursor += 1
		# Ensure mixed vials start genuinely mixed (not accidentally pre-purified!)
		if arr.size() >= 2:
			var all_same := true
			for t in arr:
				if t != arr[0]:
					all_same = false
					break
			if all_same:
				arr[arr.size() - 1] = (arr[0] + 1 + (i % 6)) % PotionCatalog.POTIONS.size()
		mixed_specs.append({"shape": s_idx, "layers": arr})

	# Round-robin distribute across all 12 shelf bays so every aisle & tier looks gloriously packed!
	var ordered_slots: Array[Vector3] = []
	var bay_shuffled: Array = []
	for b in _shelf_slots_by_bay:
		var copy: Array = (b as Array).duplicate()
		for i in range(copy.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = copy[i]
			copy[i] = copy[j]
			copy[j] = tmp
		bay_shuffled.append(copy)

	var max_len := 0
	for b in bay_shuffled:
		max_len = maxi(max_len, (b as Array).size())
	for k in range(max_len):
		for b in bay_shuffled:
			var arr: Array = b
			if k < arr.size():
				ordered_slots.append(arr[k])

	# Spawn all 312 colorful mixed potion vials across the shelves!
	var n_mixed := mini(mixed_specs.size(), ordered_slots.size())
	for idx in range(n_mixed):
		var spec: Dictionary = mixed_specs[idx]
		var v := PotionVial.new()
		v.setup(spec["layers"], ordered_slots[idx], int(spec["shape"]))
		add_child(v)
		_vials.append(v)

	# Spawn ONLY 10 empty work flasks neatly on the central Oak Alchemist Worktables (2 of each shape!)
	for e_i in range(mini(EMPTY_WORK_VIALS, _worktable_slots.size())):
		var v := PotionVial.new()
		var empty_layers: Array[int] = []
		v.setup(empty_layers, _worktable_slots[e_i], e_i % PotionCatalog.VIAL_SHAPES.size())
		add_child(v)
		_vials.append(v)


func _build_giant_collector_vials() -> void:
	"""Arranges all 8 sculpted Giant Collector Vessels on oak pedestals along the North gallery!"""
	_giant_vials.clear()
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.65)

	var spots := [
		[Vector3(-5.6, 0.0, -6.6),   18.0],
		[Vector3(-4.0, 0.0, -7.2),   10.0],
		[Vector3(-2.4, 0.0, -7.4),    5.0],
		[Vector3(-0.8, 0.0, -7.5),    0.0],
		[Vector3( 0.8, 0.0, -7.5),    0.0],
		[Vector3( 2.4, 0.0, -7.4),   -5.0],
		[Vector3( 4.0, 0.0, -7.2),  -10.0],
		[Vector3( 5.6, 0.0, -6.6),  -18.0],
	]

	for i in range(PotionCatalog.POTIONS.size()):
		var sp: Vector3 = spots[i][0]
		var ry: float = spots[i][1]
		_make_static_box(Vector3(0.92, 0.82, 0.92), Vector3(sp.x, 0.41, sp.z), dark_wood, deg_to_rad(ry))
		var gv := GiantCollectorVial.new()
		gv.setup(i, Vector3(sp.x, 0.82, sp.z), ry, DOSES_PER_GIANT_VIAL)
		add_child(gv)
		_giant_vials.append(gv)

	var banner := Label3D.new()
	banner.text = "✦ GRAND ALCHEMIST VESSELS — POUR PURIFIED POTIONS HERE ✦"
	banner.position = Vector3(0.0, 3.15, -8.20)
	banner.font_size = 24
	banner.pixel_size = 0.0046
	banner.modulate = Color(1.0, 0.90, 0.68)
	banner.outline_modulate = Color(0.16, 0.08, 0.04)
	banner.outline_size = 6
	banner.shaded = false
	add_child(banner)


func _spawn_scattered_floor_vials() -> void:
	"""A few lived-in glass vials near shelf corners that clink softly underfoot."""
	_floor_vial_spots.clear()
	var spots := [
		Vector3(-2.35, 0.0,  2.85),
		Vector3( 2.30, 0.0,  2.75),
		Vector3( 2.45, 0.0, -0.45),
		Vector3(-2.40, 0.0, -0.95),
		Vector3(-5.20, 0.0,  1.65),
		Vector3( 5.15, 0.0, -1.85),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77713
	for idx in range(spots.size()):
		var sp: Vector3 = spots[idx]
		_floor_vial_spots.append(sp)
		var sdef := PotionCatalog.get_shape_def(idx % PotionCatalog.VIAL_SHAPES.size())
		var vm := AssetHelper.instantiate_glb(str(sdef["glb"]), Vector3(0.86, 0.86, 0.86))
		vm.position = sp + Vector3(0.0, 0.055, 0.0)
		vm.rotation_degrees = Vector3(88.0, rng.randf_range(0.0, 360.0), 0.0)
		add_child(vm)


func _setup_player() -> void:
	_spawn_scattered_floor_vials()
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.initial_outfit = "potion_witch"
	_player.default_floor_surface = "wood"
	_player.footstep_surface_resolver = func(pos: Vector3) -> Dictionary:
		var on_rug := (pos.y < 0.24 and (
			(absf(pos.x) <= 1.22 and absf(pos.z - 0.4) <= 6.8)
			or (absf(pos.x + 5.6) <= 0.82 and absf(pos.z - 0.4) <= 5.5)
			or (absf(pos.x - 5.6) <= 0.82 and absf(pos.z - 0.4) <= 5.5)
		))
		var on_vial := false
		if pos.y < 0.34:
			for sp in _floor_vial_spots:
				var dx := pos.x - sp.x
				var dz := pos.z - sp.z
				if dx * dx + dz * dz <= 0.42 * 0.42:
					on_vial = true
					break
		return {
			"surface": "rug" if on_rug else "wood",
			"vial": on_vial,
		}
	_player.position = Vector3(0.0, 0.1, 6.4)
	add_child(_player)


func _setup_held_vial_viewmodel() -> void:
	"""Single-hand right-hand held vial viewmodel supporting all 5 distinct glass silhouettes!"""
	_vm_root = Node3D.new()
	_vm_root.name = "HeldVialViewmodel"
	_vm_root.position = Vector3(0.24, -0.24, -0.46)
	_vm_root.rotation_degrees = Vector3(10.0, -14.0, 6.0)
	_vm_root.visible = false
	_player.camera.add_child(_vm_root)

	_vm_shape_nodes.clear()
	_vm_shape_layers.clear()
	for s_idx in range(PotionCatalog.VIAL_SHAPES.size()):
		var sdef := PotionCatalog.get_shape_def(s_idx)
		var sn := Node3D.new()
		sn.name = "VM_%s" % str(sdef["id"])
		sn.visible = false
		_vm_root.add_child(sn)
		var glb_path: String = str(sdef["glb"])
		if not ResourceLoader.exists(glb_path):
			glb_path = "res://assets/models/potions/potion_vial.glb"
		sn.add_child(AssetHelper.instantiate_glb(glb_path, Vector3(0.92, 0.92, 0.92)))

		var layer_arr: Array[MeshInstance3D] = []
		var cap: int = int(sdef["capacity"])
		var ly_arr: Array = sdef["layer_y"]
		var lr_arr: Array = sdef["layer_r"]
		var lh: float = float(sdef["layer_h"]) * 0.92
		for i in range(cap):
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			var r: float = float(lr_arr[mini(i, lr_arr.size() - 1)]) * 0.92
			cyl.top_radius = r
			cyl.bottom_radius = r
			cyl.height = lh
			cyl.radial_segments = 14 if s_idx != 3 else 8
			var mat := StandardMaterial3D.new()
			mat.roughness = 0.12
			mat.emission_enabled = true
			mat.emission_energy_multiplier = 0.92
			cyl.material = mat
			mi.mesh = cyl
			mi.position = Vector3(0.0, float(ly_arr[mini(i, ly_arr.size() - 1)]) * 0.92, 0.0)
			mi.visible = false
			sn.add_child(mi)
			layer_arr.append(mi)

		_vm_shape_nodes.append(sn)
		_vm_shape_layers.append(layer_arr)

	# Glowing shelf/table placement ring when aiming at open plank/table!
	_place_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.062
	tm.outer_radius = 0.082
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.86, 0.44)
	tm.material = rmat
	_place_ring.mesh = tm
	_place_ring.visible = false
	add_child(_place_ring)


func _refresh_held_viewmodel() -> void:
	if _held_vial == null:
		_vm_root.visible = false
	else:
		_vm_root.visible = true
		for s_idx in range(_vm_shape_nodes.size()):
			var active := (s_idx == _held_vial.shape_idx)
			_vm_shape_nodes[s_idx].visible = active
			if active:
				var layer_arr: Array = _vm_shape_layers[s_idx]
				for i in range(layer_arr.size()):
					var mi: MeshInstance3D = layer_arr[i]
					if i < _held_vial.layers.size():
						var col := PotionCatalog.get_color(_held_vial.layers[i])
						var mat := mi.mesh.material as StandardMaterial3D
						mat.albedo_color = col
						mat.emission = col
						mat.emission_energy_multiplier = 1.30 if _held_vial.is_purified() else 0.88
						mi.visible = true
					else:
						mi.visible = false

	# Highlight matching Giant Collector Vessel when holding a purified (or pure single-color!) vial!
	var pure_col := _held_vial.top_color() if (_held_vial != null and _held_vial.is_purified()) else -1
	for gv in _giant_vials:
		gv.set_match_highlight(pure_col >= 0 and gv.potion_type == pure_col)

	# Highlight valid nearby pour-destination vials so sorting feels effortless & cozy!
	_refresh_valid_pour_hints()

	# Crisp bottom-center status pill showing exactly what's in your hand & the 2-button controls!
	if _hand_status_panel and _hand_status_lbl:
		if _held_vial == null:
			_hand_status_panel.visible = false
		else:
			_hand_status_panel.visible = true
			var pips := _held_vial.format_dose_pips()
			var desc := ""
			if _held_vial.is_empty():
				desc = "Empty %s [%s 0/%d]" % [_held_vial.shape_name, pips, _held_vial.max_layers]
			elif _held_vial.is_purified():
				desc = "★ PURE %s — %s [%s %d/%d] (Dump into matching Giant Vessel!)" % [
					PotionCatalog.get_potion_name(_held_vial.top_color()), _held_vial.shape_name, pips, _held_vial.layers.size(), _held_vial.max_layers
				]
			else:
				desc = "%s [%s %d/%d] • Top: %s" % [
					_held_vial.shape_name, pips, _held_vial.layers.size(), _held_vial.max_layers, PotionCatalog.get_potion_name(_held_vial.top_color())
				]
			var undo_hint := "  •  [Z] Undo" if not _undo_stack.is_empty() else ""
			_hand_status_lbl.text = "%s   |   [LMB] Pour into Vial  •  [RMB] Place / Return%s" % [desc, undo_hint]


func _refresh_valid_pour_hints() -> void:
	if _held_vial == null or _held_vial.is_empty():
		for v in _vials:
			if is_instance_valid(v):
				v.set_valid_target_hint(false)
		return
	var ppos := _player.global_position if _player else Vector3.ZERO
	var hcol := PotionCatalog.get_color(_held_vial.top_color()).lerp(Color.WHITE, 0.25)
	for v in _vials:
		if not is_instance_valid(v) or v == _held_vial or v.is_held:
			continue
		var near := v.global_position.distance_squared_to(ppos) <= 36.0
		v.set_valid_target_hint(near and v.can_receive_from(_held_vial), Color(hcol.r, hcol.g, hcol.b, 0.85))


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

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	root.add_child(CuteUI.make_cute_crosshair())

	# Warm Alchemist's Library top-left HUD pill
	var tl := PanelContainer.new()
	tl.position = Vector2(14, 14)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.18, 0.11, 0.08, 0.84)
	tsb.border_color = Color(0.92, 0.68, 0.30, 0.90)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(12)
	tsb.content_margin_left = 10
	tsb.content_margin_right = 12
	tsb.content_margin_top = 5
	tsb.content_margin_bottom = 5
	tl.add_theme_stylebox_override("panel", tsb)
	root.add_child(tl)

	var tlh := HBoxContainer.new()
	tlh.add_theme_constant_override("separation", 10)
	tlh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(tlh)

	if ResourceLoader.exists("res://assets/textures/ui/icon_moon_drop.png"):
		var ico := TextureRect.new()
		ico.texture = load("res://assets/textures/ui/icon_moon_drop.png")
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlh.add_child(ico)

	_moondrops_lbl = Label.new()
	_moondrops_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_moondrops_lbl, 14, Color(1.0, 0.92, 0.72))
	tlh.add_child(_moondrops_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_progress_lbl, 13, Color(1.0, 0.84, 0.56))
	tlh.add_child(_progress_lbl)

	# Compact center aim prompt
	var prompt_center := CenterContainer.new()
	prompt_center.anchor_left = 0.0
	prompt_center.anchor_right = 1.0
	prompt_center.anchor_top = 0.5
	prompt_center.anchor_bottom = 0.5
	prompt_center.offset_top = 24
	prompt_center.offset_bottom = 84
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.18, 0.11, 0.08, 0.88)
	psb.border_color = Color(0.94, 0.72, 0.34)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(12)
	psb.content_margin_left = 12
	psb.content_margin_right = 12
	psb.content_margin_top = 4
	psb.content_margin_bottom = 4
	_prompt_panel.add_theme_stylebox_override("panel", psb)
	_prompt_panel.visible = false
	prompt_center.add_child(_prompt_panel)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(pv)

	_hud_prompt = Label.new()
	_hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_hud_prompt, 13, Color(1.0, 0.96, 0.88))
	pv.add_child(_hud_prompt)

	_hud_sub = Label.new()
	_hud_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_hud_sub, 11, Color(1.0, 0.86, 0.62))
	pv.add_child(_hud_sub)

	# Bottom-center Held Vial Status Pill
	var hand_center := CenterContainer.new()
	hand_center.anchor_left = 0.0
	hand_center.anchor_right = 1.0
	hand_center.anchor_top = 1.0
	hand_center.anchor_bottom = 1.0
	hand_center.offset_top = -46
	hand_center.offset_bottom = -12
	hand_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hand_center)

	_hand_status_panel = PanelContainer.new()
	_hand_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.16, 0.10, 0.08, 0.88)
	hsb.border_color = Color(0.96, 0.72, 0.34, 0.92)
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(12)
	hsb.content_margin_left = 14
	hsb.content_margin_right = 14
	hsb.content_margin_top = 4
	hsb.content_margin_bottom = 4
	_hand_status_panel.add_theme_stylebox_override("panel", hsb)
	_hand_status_panel.visible = false
	hand_center.add_child(_hand_status_panel)

	_hand_status_lbl = Label.new()
	_hand_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_hand_status_lbl, 12, Color(1.0, 0.94, 0.84))
	_hand_status_panel.add_child(_hand_status_lbl)

	# Top Toast
	var toast_center := CenterContainer.new()
	toast_center.anchor_left = 0.0
	toast_center.anchor_right = 1.0
	toast_center.offset_top = 12
	toast_center.offset_bottom = 48
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tosb := StyleBoxFlat.new()
	tosb.bg_color = Color(0.22, 0.13, 0.09, 0.92)
	tosb.border_color = Color(1.0, 0.76, 0.36)
	tosb.set_border_width_all(2)
	tosb.set_corner_radius_all(14)
	tosb.content_margin_left = 12
	tosb.content_margin_right = 12
	tosb.content_margin_top = 4
	tosb.content_margin_bottom = 4
	_toast_panel.add_theme_stylebox_override("panel", tosb)
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_toast_label, 12, Color(1.0, 0.95, 0.86))
	_toast_panel.add_child(_toast_label)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(func():
		_ui_open = false
		_player.input_locked = false
		_player.set_mouse_captured(true)
	)
	add_child(_binder_ui)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_toggle_pause)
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


func _update_hud_counters() -> void:
	var total_filled := 0
	var total_target := 0
	var vessels_done := 0
	for gv in _giant_vials:
		total_filled += gv.filled_count
		total_target += gv.target_count
		if gv.is_complete():
			vessels_done += 1
	GameState.potions_purified = total_filled
	GameState.potions_total = total_target
	GameState.vessels_filled_count = vessels_done
	GameState.potion_progress_updated.emit(total_filled, total_target)
	GameState.check_progress_badges()

	if _moondrops_lbl:
		_moondrops_lbl.text = "%d Moon Drops" % GameState.moon_drops
	if _progress_lbl:
		_progress_lbl.text = "•  Vessels: %d/8 (%d/%d doses)  •  [Tab] Binder" % [vessels_done, total_filled, total_target]

	if total_filled >= total_target and total_target > 0 and not _room_completed_triggered:
		_room_completed_triggered = true
		var unlocked := GameState.complete_room("potion_pantry")
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		if unlocked != "":
			_show_toast("★ POTION LIBRARY COMPLETE! Permanently unlocked '%s' in Alice's Bedroom Closet! ★" % unlocked, 6.0)
		else:
			_show_toast("★ ALL 8 GRAND ALCHEMIST VESSELS FILLED! ★", 5.5)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_ESCAPE:
			if _ui_open:
				_binder_ui.close_binder()
			else:
				_toggle_pause()
			get_viewport().set_input_as_handled()
		elif kc == KEY_TAB and not _is_paused:
			if _ui_open:
				_binder_ui.close_binder()
			else:
				_ui_open = true
				_player.input_locked = true
				_player.set_mouse_captured(false)
				_binder_ui.open_binder()
			get_viewport().set_input_as_handled()
		elif kc == KEY_Z and not _is_paused and not _ui_open:
			_undo_last_pour()
			get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	get_tree().paused = _is_paused
	_player.input_locked = _is_paused
	if _is_paused:
		_player.set_mouse_captured(false)
		_pause_ui.open_pause()
	else:
		_pause_ui.close_pause()
		_player.set_mouse_captured(true)


func _pick_up_vial(v: PotionVial) -> void:
	if v == null or _held_vial != null:
		return
	_held_vial = v
	v.set_held_state(true)
	SoundManager.play_sfx("jar_clink", randf_range(1.06, 1.24), -5.0)
	_refresh_held_viewmodel()


func _return_held_vial_home() -> void:
	if _held_vial == null:
		return
	_held_vial.position = _held_vial.home_position
	_held_vial.set_held_state(false)
	_held_vial = null
	SoundManager.play_sfx("jar_clink", 0.90, -7.0)
	_refresh_held_viewmodel()


func _place_held_vial_at(pos: Vector3) -> void:
	if _held_vial == null:
		return
	_held_vial.position = pos
	_held_vial.home_position = pos
	_held_vial.set_held_state(false)
	_held_vial = null
	SoundManager.play_sfx("jar_clink", 0.94, -6.0)
	_refresh_held_viewmodel()


func _pour_held_into_vial(target: PotionVial) -> void:
	if _held_vial == null or target == null:
		return
	var color_poured := _held_vial.top_color()
	var moved := target.pour_from(_held_vial)
	if moved > 0:
		_pour_anim_t = 1.0
		_undo_stack.append({"src": _held_vial, "dst": target, "count": moved, "color": color_poured})
		if _undo_stack.size() > 25:
			_undo_stack.pop_front()
		GameState.potions_doses_poured += moved
		SoundManager.play_sfx("potion_pour", randf_range(0.95, 1.12), -3.5)
		if target.is_purified():
			GameState.record_potion_shape_purified(target.shape_id)
			SoundManager.play_sfx("sparkle_chime", 1.15, -3.5)
			_show_toast("★ PURIFIED %s (%d/%d %s)! Pick up & dump into its Giant Vessel! ★" % [
				PotionCatalog.get_potion_name(target.top_color()), target.layers.size(), target.max_layers, target.shape_name
			], 3.4)
		elif _held_vial.is_purified():
			GameState.record_potion_shape_purified(_held_vial.shape_id)
			SoundManager.play_sfx("sparkle_chime", 1.15, -3.5)
		_refresh_held_viewmodel()
	else:
		SoundManager.play_sfx("door_knock", 0.85, -8.0)
		if target.is_full():
			_show_toast("%s is full (%d/%d doses)!" % [target.shape_name, target.layers.size(), target.max_layers], 1.8)
		else:
			_show_toast("Top colors must match (or pour into an empty flask)!", 2.0)


func _undo_last_pour() -> void:
	if _undo_stack.is_empty():
		_show_toast("Nothing to undo!", 1.4)
		return
	var rec: Dictionary = _undo_stack.pop_back()
	var src: PotionVial = rec["src"]
	var dst: PotionVial = rec["dst"]
	var cnt: int = int(rec["count"])
	var col: int = int(rec["color"])
	if not is_instance_valid(src) or not is_instance_valid(dst):
		return
	for _k in range(cnt):
		if not dst.layers.is_empty() and dst.layers[dst.layers.size() - 1] == col and src.layers.size() < src.max_layers:
			dst.layers.pop_back()
			src.layers.append(col)
	src.refresh_visuals()
	dst.refresh_visuals()
	SoundManager.play_sfx("potion_pour", 0.82, -5.0)
	_show_toast("Undid last pour (%d doses)!" % cnt, 1.6)
	_refresh_held_viewmodel()


func _dump_held_into_giant_vessel(gv: GiantCollectorVial) -> void:
	if _held_vial == null or gv == null:
		return
	if not _held_vial.is_purified():
		SoundManager.play_sfx("door_knock", 0.85, -8.0)
		_show_toast("Fill this %s completely (%d/%d) with one color to purify it first!" % [_held_vial.shape_name, _held_vial.layers.size(), _held_vial.max_layers], 2.5)
		return
	if _held_vial.top_color() != gv.potion_type:
		SoundManager.play_sfx("door_knock", 0.85, -8.0)
		_show_toast("Wrong Giant Vessel! Bring %s to its matching glowing vessel." % PotionCatalog.get_potion_name(_held_vial.top_color()), 2.4)
		return
	var doses := _held_vial.layers.size()
	var added := gv.add_purified_potion(doses)
	if added <= 0:
		_show_toast("%s Vessel is already 100% complete!" % PotionCatalog.get_potion_name(gv.potion_type), 2.2)
		return
	_pour_anim_t = 1.0
	GameState.record_potion_shape_purified(_held_vial.shape_id)
	_held_vial.empty_all()
	_undo_stack.clear()
	var reward := 35 * added
	GameState.add_moon_drops(reward)
	SoundManager.play_sfx("potion_pour", 0.90, -2.5)
	SoundManager.play_sfx("sparkle_chime", 1.20, -2.5)
	_show_toast("★ Poured %d doses of %s! (+%d Moon Drops) ★" % [added, PotionCatalog.get_potion_name(gv.potion_type), reward], 3.0)
	_refresh_held_viewmodel()
	_update_hud_counters()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	# Warm living hearth firelight & subtle candle flicker!
	var t := Time.get_ticks_msec() * 0.006
	if _hearth_light:
		_hearth_light.light_energy = 3.1 + sin(t * 2.1) * 0.35 + sin(t * 5.7) * 0.18
	for i in range(_candle_lights.size()):
		var cl := _candle_lights[i]
		if cl:
			cl.light_energy = (1.15 if i >= 9 else 1.92) + sin(t * 1.4 + float(i) * 1.7) * 0.10

	# Smooth pour tilt animation on held vial viewmodel
	if _vm_root and _vm_root.visible:
		if _pour_anim_t > 0.0:
			_pour_anim_t = maxf(0.0, _pour_anim_t - delta * 3.4)
			var s := sin(_pour_anim_t * PI)
			_vm_root.position = Vector3(0.24 - s * 0.14, -0.24 + s * 0.08, -0.46 - s * 0.08)
			_vm_root.rotation_degrees = Vector3(10.0 - s * 22.0, -14.0, 6.0 + s * 68.0)
		else:
			var sway := sin(t * 0.45) * 0.008
			_vm_root.position = _vm_root.position.lerp(Vector3(0.24, -0.24 + sway, -0.46), clampf(delta * 14.0, 0.0, 1.0))
			_vm_root.rotation_degrees = _vm_root.rotation_degrees.lerp(Vector3(10.0, -14.0, 6.0), clampf(delta * 14.0, 0.0, 1.0))

	if _is_paused or _ui_open:
		return

	if _last_hovered_vial != null and is_instance_valid(_last_hovered_vial):
		_last_hovered_vial.set_hovered(false)
		_last_hovered_vial = null
	if _place_ring:
		_place_ring.visible = false

	var hit := _player.get_aim_ray(4.5, 1 | 4)
	var col = hit.get("collider", null) if not hit.is_empty() else null

	# 1. Exit Hallway Door
	if col and col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Return to Hallway"
		_hud_sub.text = "[E / LMB] Exit Alchemist's Potion Library"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("door_open", 1.0, -2.0)
			exit_to_hallway_requested.emit()
		return

	# 2. Aiming at a Shelf/Table Potion Vial!
	if col and col.has_meta("potion_vial"):
		var v: PotionVial = col.get_meta("potion_vial")
		_last_hovered_vial = v
		_prompt_panel.visible = true
		var pips := v.format_dose_pips()

		if _held_vial == null:
			v.set_hovered(true, Color(1.0, 0.90, 0.56))
			if v.is_empty():
				_hud_prompt.text = "Empty %s  [%s 0/%d]" % [v.shape_name, pips, v.max_layers]
			elif v.is_purified():
				_hud_prompt.text = "★ Pure %s — %s  [%s %d/%d]" % [PotionCatalog.get_potion_name(v.top_color()), v.shape_name, pips, v.layers.size(), v.max_layers]
			else:
				_hud_prompt.text = "%s  [%s %d/%d] • Top: %s" % [v.shape_name, pips, v.layers.size(), v.max_layers, PotionCatalog.get_potion_name(v.top_color())]
			_hud_sub.text = "[LMB / E] Pick Up"
			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				_pick_up_vial(v)
		else:
			var pour_cnt := v.preview_pour_count(_held_vial)
			if pour_cnt > 0:
				v.set_hovered(true, Color(0.40, 0.98, 0.62))
				_hud_prompt.text = "%s  [%s %d/%d]" % [v.shape_name, pips, v.layers.size(), v.max_layers]
				_hud_sub.text = "[LMB / E] Pour %d× %s  •  [RMB] Return Held Vial" % [pour_cnt, PotionCatalog.get_potion_name(_held_vial.top_color())]
			else:
				v.set_hovered(true, Color(1.0, 0.42, 0.48))
				_hud_prompt.text = "%s  [%s %d/%d]" % [v.shape_name, pips, v.layers.size(), v.max_layers]
				if _held_vial.is_empty():
					_hud_sub.text = "Held vial is empty! [RMB] Put Down to pick up this one"
				elif v.is_full():
					_hud_sub.text = "Vial is full (%d/%d)  •  [RMB] Put Held Vial Down" % [v.layers.size(), v.max_layers]
				else:
					_hud_sub.text = "Top color is %s (must match)  •  [RMB] Put Down" % PotionCatalog.get_potion_name(v.top_color())

			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				_pour_held_into_vial(v)
			elif Input.is_action_just_pressed("secondary_action") or Input.is_action_just_pressed("drop_candy"):
				_return_held_vial_home()
		return

	# 3. Aiming at one of the 8 Giant Stylized Collector Vessels!
	if col and col.has_meta("giant_vial"):
		var gv: GiantCollectorVial = col.get_meta("giant_vial")
		var pname := PotionCatalog.get_potion_name(gv.potion_type)
		_prompt_panel.visible = true
		_hud_prompt.text = "%s (%d/%d doses)" % [pname, gv.filled_count, gv.target_count]
		if gv.is_complete():
			_hud_sub.text = "★ Vessel 100% Complete! ★"
		elif _held_vial != null and _held_vial.is_purified() and _held_vial.top_color() == gv.potion_type:
			_hud_sub.text = "[LMB / E] Dump Pure %s (+%d doses)!" % [pname, _held_vial.layers.size()]
		elif _held_vial != null:
			_hud_sub.text = "Fill a vial 100%% with %s first!  •  [RMB] Put Down" % pname
		else:
			_hud_sub.text = "Purify a full vial of %s and pour it here!" % pname

		if _held_vial != null:
			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				_dump_held_into_giant_vessel(gv)
			elif Input.is_action_just_pressed("secondary_action") or Input.is_action_just_pressed("drop_candy"):
				_return_held_vial_home()
		return

	# 4. Holding a vial while aiming at an open shelf plank / worktable (or empty air -> RMB returns cleanly!)
	if _held_vial != null:
		var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO) if not hit.is_empty() else Vector3.ZERO
		var hit_pos: Vector3 = hit.get("position", Vector3.ZERO) if not hit.is_empty() else Vector3.ZERO
		var can_place := (col != null and hit_normal.y > 0.72 and hit_pos.y >= 0.0 and hit_pos.y <= 2.35)
		if can_place and _place_ring:
			_place_ring.visible = true
			_place_ring.position = hit_pos + Vector3(0.0, 0.012, 0.0)
		_prompt_panel.visible = can_place
		if can_place:
			_hud_prompt.text = "Set Down %s" % _held_vial.shape_name
			_hud_sub.text = "[RMB / F] Place Here"
		if Input.is_action_just_pressed("secondary_action") or Input.is_action_just_pressed("drop_candy"):
			if can_place:
				_place_held_vial_at(hit_pos + Vector3(0.0, 0.005, 0.0))
			else:
				_return_held_vial_home()
		return

	_prompt_panel.visible = false
