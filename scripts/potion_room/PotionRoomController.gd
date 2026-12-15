class_name PotionRoomController
extends Node3D

## Room 2: THE COZY ALCHEMIST'S POTION LIBRARY (Expanded Edition)!
##  - ~4× MORE Potions: 1,040 colorful mixed vials across 5 distinct apothecary bottle shapes + 16 empty work flasks
##    (160 doses × 8 Giant Vessels = 1,280 total doses to complete room & permanently unlock Alice's Shrinking Elixir [1]!)
##  - Two-Hand Vial Holding: hold TWO different vials at once (Right Hand & Left Hand)!
##      [Mouse Wheel] Swap Left ↔ Right hand   |   [LMB] Pour from RIGHT hand only (or pick up!)
##      [E] Pick up into Left hand / Pour Right → Left   |   [RMB] Place Right hand / Return
##      [Z] Undo   |   [T] Crystal Apothecary Shop   |   [Tab] Binder   |   [Esc] Pause
##  - Seamless sloshing liquid shader inside every vial + gravity/tipping physics!
##  - Cute table-pet Mochi the Cat (pet [E] for purrs & hearts; occasionally bats a vial off the table!)
##  - Evil Wizard chaos event (summons a potion-scrambling tornado — unless you bought the Pack of Cigarettes!)

signal exit_to_hallway_requested()

const PetMotion = preload("res://scripts/candy_room/PetMotion.gd")
const DOSES_PER_GIANT_VIAL := 160 # 160 doses × 8 Giant Vessels = 1,280 total doses!
const MIXED_VIAL_COUNT := 1040    # ~4× more potions than before!
const EMPTY_WORK_VIALS := 16
const DOOR_TABLE_POS := Vector3(1.55, 0.0, 7.62)

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _binder_ui: TrinketBinderUI
var _phone: CellPhoneHUD
var _shop_ui: PotionShopUI
var _wizard_event: EvilWizardEvent
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _hud_prompt: Label
var _hud_sub: Label
var _hand_status_panel: PanelContainer
var _hand_status_lbl: Label
var _progress_lbl: Label
var _crystals_lbl: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _vials: Array[PotionVial] = []
var _giant_vials: Array[GiantCollectorVial] = []
var _shelf_slots_by_bay: Array = []
var _worktable_slots: Array[Vector3] = []
var _hearth_light: OmniLight3D = null
var _candle_lights: Array[OmniLight3D] = []
var _cig_pack_node: Node3D = null

# Mochi the Cat (table companion!)
var _mochi_body: StaticBody3D = null
var _mochi_hearts: CPUParticles3D = null
var _mochi_purr_cd: float = 18.0
var _mochi_bat_cd: float = 34.0
var _mochi_motion: PetMotion
var _mochi_home: Transform3D
var _mochi_target: PotionVial
var _mochi_bat_t := 0.0
var _mochi_reach: Transform3D

# Two-Hand Vial Holding + Real-Time Sloshing Viewmodels!
var _right_vial: PotionVial = null
var _left_vial: PotionVial = null
var _vm_right_root: Node3D
var _vm_left_root: Node3D
var _vm_right_shapes: Array[Node3D] = []
var _vm_left_shapes: Array[Node3D] = []
var _vm_right_mats: Array[ShaderMaterial] = []
var _vm_left_mats: Array[ShaderMaterial] = []
var _place_ring: MeshInstance3D = null
var _pour_anim_t: float = 0.0
var _swap_anim_t: float = 0.0
var _slosh_tilt: Vector2 = Vector2.ZERO
var _slosh_vel: Vector2 = Vector2.ZERO
var _prev_cam_yaw: float = 0.0
var _prev_player_pos: Vector3 = Vector3.ZERO
var _wave_t: float = 0.0
var _undo_stack: Array[Dictionary] = []

var _last_hovered_vial: PotionVial = null
var _is_paused: bool = false
var _ui_open: bool = false
var _room_completed_triggered: bool = false
var _state_dirty: bool = false
var _autosave_t: float = 0.0
const AUTOSAVE_INTERVAL := 15.0
var _wizard_timer: float = 135.0
var _floor_vial_spots: Array[Vector3] = []


func _ready() -> void:
	SoundManager.play_music("potion_pantry")
	_setup_environment()
	_build_cozy_library_architecture()
	_build_wall_island_shelves_and_tables()
	_build_door_cigarette_table_and_mochi()
	_spawn_mixed_and_empty_vials()
	_build_giant_collector_vials()
	_restore_saved_state()
	_setup_player()
	_setup_held_vial_viewmodels()
	_setup_evil_wizard()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.potion_crystals_changed.connect(func(_c): _update_hud_counters(); _phone.refresh_badge())
	GameState.upgrades_changed.connect(_on_upgrades_changed)
	GameState.badge_unlocked.connect(func(b: Dictionary):
		_show_toast("★ Badge Unlocked: %s %s ★" % [str(b.get("icon", "★")), str(b.get("name", ""))], 3.8)
	)
	_sync_pixel_shader()
	_on_upgrades_changed()
	_update_hud_counters()
	_refresh_held_viewmodels()
	_show_toast("Welcome to the Potion Library! Hold 2 vials ([Mouse Wheel] Swap) • [LMB] Pour Right Hand • [T] Phone Shop!", 5.2)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.11, 0.07, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1.0, 0.86, 0.68)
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
	var floor_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(9.0, 9.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/potion_wall.png", 0.82, Vector3(8.0, 2.0, 1.0))
	var oak_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72, Vector3(6.0, 6.0, 1.0))

	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, 4.9, 0.0), oak_mat)
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4, -8.4), wall_mat)
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4,  8.4), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3(-8.4, 2.4, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3( 8.4, 2.4, 0.0), wall_mat)

	for bz in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(16.8, 0.24, 0.26)
		bm.material = oak_mat
		beam.mesh = bm
		beam.position = Vector3(0.0, 4.68, bz)
		add_child(beam)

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
		for side in [-1.0, 1.0]:
			var strip := MeshInstance3D.new()
			var sm := PlaneMesh.new()
			sm.size = Vector2(0.09, rlen - 0.2)
			sm.material = trim_mat
			strip.mesh = sm
			strip.position = Vector3(rx + side * (rwid * 0.45), 0.014, 0.4)
			add_child(strip)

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

	for hx in [-6.0, -2.0, 2.0, 6.0]:
		for hz in [-3.0, 0.0, 3.0]:
			var herb := AssetHelper.instantiate_glb("res://assets/models/potions/hanging_herbs.glb", Vector3(1.25, 1.25, 1.25))
			herb.position = Vector3(hx, 4.56, hz)
			herb.rotation_degrees.y = fmod(absf(hx * 37.0 + hz * 53.0), 360.0)
			add_child(herb)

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

	# Exit Hallway Door on South Wall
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
	"""Apothecary shelf packed tightly with 10 columns × 4 tiers (both sides on islands = 80 slots/island!)"""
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
	var books := AssetHelper.instantiate_glb("res://assets/models/potions/book_stack.glb", Vector3(1.15, 1.15, 1.15))
	books.position = Vector3(-0.72 if is_island else 0.68, 2.51, 0.0)
	books.rotation_degrees.y = 18.0 if is_island else -22.0
	sb.add_child(books)
	add_child(sb)

	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	var bay_slots: Array[Vector3] = []
	for ty in [0.17, 0.81, 1.41, 2.01]:
		for sx in [-1.02, -0.79, -0.57, -0.34, -0.11, 0.11, 0.34, 0.57, 0.79, 1.02]:
			if is_island:
				bay_slots.append(pos + basis * Vector3(sx, ty, -0.17))
				bay_slots.append(pos + basis * Vector3(sx, ty,  0.17))
			else:
				bay_slots.append(pos + basis * Vector3(sx, ty, -0.10))
				bay_slots.append(pos + basis * Vector3(sx, ty,  0.14))
	_shelf_slots_by_bay.append(bay_slots)


func _place_alchemist_worktable(pos: Vector3, rot_y_deg: float, reserve_cat_spot: bool = false) -> void:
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

	var tl := OmniLight3D.new()
	tl.position = pos + Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Vector3(0.86, 1.18, -0.28)
	tl.light_color = Color(1.0, 0.72, 0.34)
	tl.light_energy = 1.15
	tl.omni_range = 4.6
	add_child(tl)
	_candle_lights.append(tl)

	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	for sx in [-0.72, -0.44, -0.16, 0.16, 0.44]:
		for sz in [-0.20, 0.20]:
			# Keep right-hand side of front table completely clear for Mochi the Cat (ZERO clipping!)
			if reserve_cat_spot and sx > 0.05:
				continue
			_worktable_slots.append(pos + basis * Vector3(sx, 0.88, sz))


func _build_wall_island_shelves_and_tables() -> void:
	_shelf_slots_by_bay.clear()
	_worktable_slots.clear()

	# West & East Wall Shelves (5 tall bays each = 10 wall bays -> 800 slots!)
	for sz in [-5.2, -2.6, 0.0, 2.6, 5.2]:
		_place_apothecary_shelf(Vector3(-7.95, 0.0, sz), 90.0, false)
		_place_apothecary_shelf(Vector3( 7.95, 0.0, sz), -90.0, false)

	# West & East Island Aisles (3 double-sided bays each = 6 island bays -> 480 slots!)
	for sz in [-3.4, 0.0, 3.4]:
		_place_apothecary_shelf(Vector3(-3.65, 0.0, sz),  90.0, true)
		_place_apothecary_shelf(Vector3( 3.65, 0.0, sz), -90.0, true)

	# 2 Cozy Central Oak Alchemist Worktables (South table has Mochi the Cat!)
	_place_alchemist_worktable(Vector3(0.0, 0.0, -2.2), 0.0, false)
	_place_alchemist_worktable(Vector3(0.0, 0.0,  2.0), 180.0, true)


func _build_door_cigarette_table_and_mochi() -> void:
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)

	# Little Wooden Table right by the South Exit Door (holds Pack of Cigarettes for the Evil Wizard + Crystal Shop ledger!)
	var dtable := _make_static_box(Vector3(0.76, 0.74, 0.56), DOOR_TABLE_POS + Vector3(0.0, 0.37, 0.0), dark_wood)
	dtable.collision_layer = 1 | 4
	dtable.set_meta("potion_shop_table", true)

	_cig_pack_node = AssetHelper.instantiate_glb("res://assets/models/potions/cigarette_pack.glb", Vector3(1.45, 1.45, 1.45))
	_cig_pack_node.name = "WizardCigarettePack"
	_cig_pack_node.position = DOOR_TABLE_POS + Vector3(-0.14, 0.74, 0.0)
	_cig_pack_node.rotation_degrees.y = 24.0
	_cig_pack_node.visible = GameState.has_wizard_cigarettes()
	add_child(_cig_pack_node)

	var tlbl := Label3D.new()
	tlbl.text = "💎 CRYSTAL SHOP [E / T]"
	tlbl.position = DOOR_TABLE_POS + Vector3(0.0, 1.06, -0.05)
	tlbl.rotation_degrees.y = 180.0
	tlbl.font_size = 18
	tlbl.pixel_size = 0.0032
	tlbl.modulate = Color(0.72, 0.90, 1.0)
	tlbl.outline_modulate = Color(0.10, 0.06, 0.16)
	tlbl.outline_size = 5
	tlbl.shaded = false
	add_child(tlbl)

	# MOCHI THE CAT — cute pet sitting cleanly on the South oak Alchemist Worktable (Y=0.88, ZERO clipping!)
	_mochi_body = StaticBody3D.new()
	_mochi_body.name = "MochiPotionCat"
	_mochi_body.collision_layer = 4
	_mochi_body.position = Vector3(-0.56, 0.88, 2.0) # On South table (rot 180, so local +X is world -X!)
	_mochi_body.rotation_degrees.y = 32.0
	_mochi_body.set_meta("mochi_cat", true)
	var mcol := CollisionShape3D.new()
	var mbox := BoxShape3D.new()
	mbox.size = Vector3(0.46, 0.44, 0.56)
	mcol.shape = mbox
	mcol.position = Vector3(0.0, 0.22, 0.0)
	_mochi_body.add_child(mcol)
	var cat_mesh := AssetHelper.instantiate_glb("res://assets/models/pets/chaos_cat.glb", Vector3(0.72, 0.72, 0.72))
	_mochi_body.add_child(cat_mesh)

	_mochi_motion = PetMotion.new(cat_mesh, false)
	_mochi_home = _mochi_body.transform
	_mochi_hearts = PetMotion.hearts(0.72)
	_mochi_body.add_child(_mochi_hearts)
	add_child(_mochi_body)


func _spawn_mixed_and_empty_vials() -> void:
	_vials.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261214

	var vial_shapes: Array[int] = []
	var total_doses_needed := 0
	for i in range(MIXED_VIAL_COUNT):
		var s_idx := i % PotionCatalog.VIAL_SHAPES.size()
		vial_shapes.append(s_idx)
		var cap: int = int(PotionCatalog.get_shape_def(s_idx)["capacity"])
		var fill_n := cap - (1 if (i % 7 == 0 and cap >= 3) else 0)
		total_doses_needed += fill_n

	var pool: Array[int] = []
	for k in range(total_doses_needed):
		pool.append(k % PotionCatalog.POTIONS.size())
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
		if arr.size() >= 2:
			var all_same := true
			for t in arr:
				if t != arr[0]:
					all_same = false
					break
			if all_same:
				arr[arr.size() - 1] = (arr[0] + 1 + (i % 6)) % PotionCatalog.POTIONS.size()
		mixed_specs.append({"shape": s_idx, "layers": arr})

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

	var n_mixed := mini(mixed_specs.size(), ordered_slots.size())
	for idx in range(n_mixed):
		var spec: Dictionary = mixed_specs[idx]
		var v := PotionVial.new()
		v.setup(spec["layers"], ordered_slots[idx], int(spec["shape"]), false)
		add_child(v)
		_vials.append(v)

	# Empty work flasks + a few colorful table vials near Mochi!
	for e_i in range(mini(EMPTY_WORK_VIALS, _worktable_slots.size())):
		var v := PotionVial.new()
		var init_l: Array[int] = []
		if e_i >= 10:
			init_l = [e_i % 8, (e_i + 3) % 8]
		v.setup(init_l, _worktable_slots[e_i], e_i % PotionCatalog.VIAL_SHAPES.size(), true)
		add_child(v)
		_vials.append(v)


func _build_giant_collector_vials() -> void:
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


func _restore_saved_state() -> void:
	"""Re-applies saved vessel claims/fills and every vial's contents & resting spot from GameState."""
	var st: Dictionary = GameState.potion_room_state
	var vessels = st.get("vessels", [])
	if typeof(vessels) == TYPE_ARRAY:
		for gi in range(mini((vessels as Array).size(), _giant_vials.size())):
			var entry = vessels[gi]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var gv := _giant_vials[gi]
			var p_type := int(entry.get("type", -1))
			if p_type >= 0 and p_type < PotionCatalog.POTIONS.size() and not _is_color_claimed_by_other_vessel(p_type, gv):
				gv.assign_type(p_type)
				gv.add_purified_potion(clampi(int(entry.get("filled", 0)), 0, gv.target_count))
	var vials = st.get("vials", [])
	# Vials spawn deterministically, so saved entries line up by index. Skip if the layout changed.
	if typeof(vials) == TYPE_ARRAY and (vials as Array).size() == _vials.size():
		for vi in range(_vials.size()):
			var entry = vials[vi]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var v := _vials[vi]
			var ls = entry.get("layers", [])
			if typeof(ls) == TYPE_ARRAY:
				v.layers.clear()
				for c in ls:
					var ci := int(c)
					if ci >= 0 and ci < PotionCatalog.POTIONS.size() and v.layers.size() < v.max_layers:
						v.layers.append(ci)
				v.refresh_visuals()
			var hp = entry.get("home", null)
			if typeof(hp) == TYPE_ARRAY and (hp as Array).size() >= 3:
				var pos := Vector3(float(hp[0]), float(hp[1]), float(hp[2]))
				v.home_position = pos
				v.stand_upright_at(pos)
	_room_completed_triggered = GameState.completed_rooms.has("potion_pantry")


func _save_room_state(write_to_disk: bool = true) -> void:
	var vessels: Array = []
	for gv in _giant_vials:
		vessels.append({"type": gv.potion_type, "filled": gv.filled_count})
	var vials: Array = []
	for v in _vials:
		if not is_instance_valid(v):
			vials.append({})
			continue
		var hp := v.home_position
		vials.append({"layers": Array(v.layers), "home": [snappedf(hp.x, 0.001), snappedf(hp.y, 0.001), snappedf(hp.z, 0.001)]})
	GameState.potion_room_state = {"vessels": vessels, "vials": vials}
	_state_dirty = false
	_autosave_t = 0.0
	if write_to_disk:
		GameState.save_game()


func _spawn_scattered_floor_vials() -> void:
	_floor_vial_spots.clear()
	var spots := [
		Vector3(-2.35, 0.0,  2.85), Vector3( 2.30, 0.0,  2.75),
		Vector3( 2.45, 0.0, -0.45), Vector3(-2.40, 0.0, -0.95),
		Vector3(-5.20, 0.0,  1.65), Vector3( 5.15, 0.0, -1.85),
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
				if Vector2(pos.x - sp.x, pos.z - sp.z).length_squared() <= 0.42 * 0.42:
					on_vial = true
					break
		return {"surface": "rug" if on_rug else "wood", "vial": on_vial}
	_player.position = Vector3(0.0, 0.1, 6.4)
	add_child(_player)
	_prev_player_pos = _player.position
	_prev_cam_yaw = _player.rotation.y


func _build_hand_vm_rig(parent: Node3D, out_shapes: Array[Node3D], out_mats: Array[ShaderMaterial]) -> void:
	out_shapes.clear()
	out_mats.clear()
	var sh: Shader = load(PotionVial.LIQUID_SHADER_PATH) if ResourceLoader.exists(PotionVial.LIQUID_SHADER_PATH) else null
	for s_idx in range(PotionCatalog.VIAL_SHAPES.size()):
		var sdef := PotionCatalog.get_shape_def(s_idx)
		var sn := Node3D.new()
		sn.name = "VM_%s" % str(sdef["id"])
		sn.visible = false
		parent.add_child(sn)
		sn.add_child(AssetHelper.instantiate_glb(str(sdef["glb"]), Vector3(0.88, 0.88, 0.88)))

		var lmat := ShaderMaterial.new()
		if sh:
			lmat.shader = sh
		lmat.set_shader_parameter("max_layers", int(sdef["capacity"]))
		lmat.set_shader_parameter("y_min", float(sdef.get("liq_y_min", 0.015)))
		lmat.set_shader_parameter("y_max", float(sdef.get("liq_y_max", 0.24)))
		var lpath := str(sdef.get("liquid_glb", ""))
		if lpath != "" and ResourceLoader.exists(lpath):
			var lnode := AssetHelper.instantiate_glb(lpath, Vector3(0.88, 0.88, 0.88))
			_apply_shader_rec(lnode, lmat)
			sn.add_child(lnode)

		out_shapes.append(sn)
		out_mats.append(lmat)


func _apply_shader_rec(node: Node, smat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = smat
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_apply_shader_rec(c, smat)


func _setup_held_vial_viewmodels() -> void:
	"""Dual-hand viewmodels: Right Hand (active pouring hand!) + Left Hand (secondary holding hand!)."""
	_vm_right_root = Node3D.new()
	_vm_right_root.name = "RightHandVialVM"
	_vm_right_root.position = Vector3(0.24, -0.24, -0.45)
	_vm_right_root.rotation_degrees = Vector3(10.0, -14.0, 6.0)
	_vm_right_root.visible = false
	_player.camera.add_child(_vm_right_root)
	_build_hand_vm_rig(_vm_right_root, _vm_right_shapes, _vm_right_mats)

	_vm_left_root = Node3D.new()
	_vm_left_root.name = "LeftHandVialVM"
	_vm_left_root.position = Vector3(-0.25, -0.27, -0.49)
	_vm_left_root.rotation_degrees = Vector3(8.0, 14.0, -6.0)
	_vm_left_root.visible = false
	_player.camera.add_child(_vm_left_root)
	_build_hand_vm_rig(_vm_left_root, _vm_left_shapes, _vm_left_mats)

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


func _setup_evil_wizard() -> void:
	_wizard_event = EvilWizardEvent.new()
	_wizard_event.name = "EvilWizardEvent"
	add_child(_wizard_event)
	_wizard_event.setup(_vials, DOOR_TABLE_POS)
	_wizard_event.wizard_arrived.connect(func(smoked: bool):
		if smoked:
			_show_toast("The Evil Wizard spotted your Pack of Cigarettes by the door and walked over for a smoke!", 4.2)
		else:
			_show_toast("⚡ THE EVIL WIZARD APPEARED! He's summoning a potion-scrambling tornado! (Buy Cigarettes in [T] Shop!)", 4.8)
	)
	_wizard_event.wizard_tornado_finished.connect(func(cnt: int):
		_show_toast("The Evil Wizard's tornado scrambled & tossed %d potions across the library!" % cnt, 3.8)
	)
	_wizard_event.wizard_left.connect(func(peaceful: bool):
		if peaceful:
			_show_toast("The Evil Wizard finished his cigarette and left peacefully. \"...Needed that.\"", 3.4)
	)


func _sync_hand_vm(vial: PotionVial, root_node: Node3D, shapes: Array[Node3D], mats: Array[ShaderMaterial]) -> void:
	if vial == null:
		root_node.visible = false
		return
	root_node.visible = true
	for s_idx in range(shapes.size()):
		var active := (s_idx == vial.shape_idx)
		shapes[s_idx].visible = active
		if active and s_idx < mats.size():
			var lmat := mats[s_idx]
			var fill := float(vial.layers.size()) / float(maxi(1, vial.max_layers))
			lmat.set_shader_parameter("fill_fraction", fill)
			lmat.set_shader_parameter("layer_count", vial.layers.size())
			lmat.set_shader_parameter("glow_strength", 1.25 if vial.is_purified() else 0.78)
			for i in range(6):
				var c := PotionCatalog.get_color(vial.layers[mini(i, vial.layers.size() - 1)]) if not vial.layers.is_empty() else Color.WHITE
				lmat.set_shader_parameter("col%d" % i, c)


func _refresh_held_viewmodels() -> void:
	_sync_hand_vm(_right_vial, _vm_right_root, _vm_right_shapes, _vm_right_mats)
	_sync_hand_vm(_left_vial, _vm_left_root, _vm_left_shapes, _vm_left_mats)

	# Highlight every vessel either hand's purified potion can go into (its claimed vessel,
	# or any empty vessel if that color hasn't claimed one yet).
	var held_pure: Array[int] = []
	for hv in [_right_vial, _left_vial]:
		if hv != null and hv.is_purified():
			held_pure.append(hv.top_color())
	for gv in _giant_vials:
		var lit := false
		for pc in held_pure:
			if _vessel_accepts_color(gv, pc):
				lit = true
				break
		gv.set_match_highlight(lit)

	_refresh_valid_pour_hints()

	if _hand_status_panel and _hand_status_lbl:
		if _right_vial == null and _left_vial == null:
			_hand_status_panel.visible = false
		else:
			_hand_status_panel.visible = true
			var r_txt := "Empty" if _right_vial == null else "%s [%s]" % [_right_vial.shape_name, _right_vial.format_dose_pips()]
			var l_txt := "Empty" if _left_vial == null else "%s [%s]" % [_left_vial.shape_name, _left_vial.format_dose_pips()]
			var swap_hint := "  •  [Scroll] Swap Hands" if (_right_vial != null or _left_vial != null) else ""
			var pour_lr := "  •  [E] Pour R→L" if (_right_vial != null and _left_vial != null) else ""
			var undo_h := "  •  [Z] Undo" if not _undo_stack.is_empty() else ""
			_hand_status_lbl.text = "LEFT: %s   |   RIGHT (Pour): %s%s%s%s" % [l_txt, r_txt, swap_hint, pour_lr, undo_h]


func _refresh_valid_pour_hints() -> void:
	if _right_vial == null or _right_vial.is_empty():
		for v in _vials:
			if is_instance_valid(v):
				v.set_valid_target_hint(false)
		return
	var ppos := _player.global_position if _player else Vector3.ZERO
	var sight_r := GameState.get_potion_sight_range()
	var sight_r2 := sight_r * sight_r
	var hcol := PotionCatalog.get_color(_right_vial.top_color()).lerp(Color.WHITE, 0.25)
	for v in _vials:
		if not is_instance_valid(v) or v == _right_vial or v == _left_vial or v.is_held:
			continue
		var near := v.global_position.distance_squared_to(ppos) <= sight_r2
		v.set_valid_target_hint(near and v.can_receive_from(_right_vial), Color(hcol.r, hcol.g, hcol.b, 0.85))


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

	var tl := PanelContainer.new()
	tl.position = Vector2(14, 14)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.18, 0.11, 0.08, 0.84)
	tsb.border_color = Color(0.60, 0.82, 1.0, 0.90)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(12)
	tsb.content_margin_left = 10; tsb.content_margin_right = 12
	tsb.content_margin_top = 5; tsb.content_margin_bottom = 5
	tl.add_theme_stylebox_override("panel", tsb)
	root.add_child(tl)

	var tlh := HBoxContainer.new()
	tlh.add_theme_constant_override("separation", 10)
	tlh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(tlh)

	if ResourceLoader.exists("res://assets/textures/ui/icon_crystal.png"):
		var ico := TextureRect.new()
		ico.texture = load("res://assets/textures/ui/icon_crystal.png")
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlh.add_child(ico)

	_crystals_lbl = Label.new()
	_crystals_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_crystals_lbl, 14, Color(0.76, 0.92, 1.0))
	tlh.add_child(_crystals_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_progress_lbl, 13, Color(1.0, 0.86, 0.58))
	tlh.add_child(_progress_lbl)

	var prompt_center := CenterContainer.new()
	prompt_center.anchor_left = 0.0; prompt_center.anchor_right = 1.0
	prompt_center.anchor_top = 0.5; prompt_center.anchor_bottom = 0.5
	prompt_center.offset_top = 24; prompt_center.offset_bottom = 84
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.18, 0.11, 0.08, 0.88)
	psb.border_color = Color(0.94, 0.72, 0.34)
	psb.set_border_width_all(2); psb.set_corner_radius_all(12)
	psb.content_margin_left = 12; psb.content_margin_right = 12
	psb.content_margin_top = 4; psb.content_margin_bottom = 4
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

	var hand_center := CenterContainer.new()
	hand_center.anchor_left = 0.0; hand_center.anchor_right = 1.0
	hand_center.anchor_top = 1.0; hand_center.anchor_bottom = 1.0
	hand_center.offset_top = -46; hand_center.offset_bottom = -12
	hand_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hand_center)

	_hand_status_panel = PanelContainer.new()
	_hand_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.16, 0.10, 0.08, 0.88)
	hsb.border_color = Color(0.96, 0.72, 0.34, 0.92)
	hsb.set_border_width_all(2); hsb.set_corner_radius_all(12)
	hsb.content_margin_left = 14; hsb.content_margin_right = 14
	hsb.content_margin_top = 4; hsb.content_margin_bottom = 4
	_hand_status_panel.add_theme_stylebox_override("panel", hsb)
	_hand_status_panel.visible = false
	hand_center.add_child(_hand_status_panel)

	_hand_status_lbl = Label.new()
	_hand_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hand_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_hand_status_lbl, 12, Color(1.0, 0.94, 0.84))
	_hand_status_panel.add_child(_hand_status_lbl)

	var toast_center := CenterContainer.new()
	toast_center.anchor_left = 0.0; toast_center.anchor_right = 1.0
	toast_center.offset_top = 12; toast_center.offset_bottom = 48
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tosb := StyleBoxFlat.new()
	tosb.bg_color = Color(0.22, 0.13, 0.09, 0.92)
	tosb.border_color = Color(1.0, 0.76, 0.36)
	tosb.set_border_width_all(2); tosb.set_corner_radius_all(14)
	tosb.content_margin_left = 12; tosb.content_margin_right = 12
	tosb.content_margin_top = 4; tosb.content_margin_bottom = 4
	_toast_panel.add_theme_stylebox_override("panel", tosb)
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_toast_label, 12, Color(1.0, 0.95, 0.86))
	_toast_panel.add_child(_toast_label)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_modals)
	add_child(_binder_ui)

	# Alice's cell phone: [T] pulls it out to order from this room's shop anywhere!
	_phone = CellPhoneHUD.new()
	_phone.accent = Color(0.68, 0.32, 0.98)
	_phone.can_afford_fn = func() -> bool:
		for k in GameState.POTION_UPGRADE_DEFS.keys():
			var cost := GameState.get_potion_upgrade_cost(k)
			if cost >= 0 and GameState.potion_crystals >= cost:
				return true
		return false
	add_child(_phone)

	_shop_ui = PotionShopUI.new()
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
	if _cig_pack_node:
		_cig_pack_node.visible = GameState.has_wizard_cigarettes()
	if _player:
		_player.base_walk_speed = 4.6 * GameState.get_potion_walk_mult()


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

	if _crystals_lbl:
		_crystals_lbl.text = "%d Crystals" % GameState.potion_crystals
	if _progress_lbl:
		_progress_lbl.text = "•  Vessels: %d/8 (%d/%d doses)  •  [T] Shop  •  [Tab] Binder" % [vessels_done, total_filled, total_target]

	if total_filled >= total_target and total_target > 0 and not _room_completed_triggered:
		_room_completed_triggered = true
		var unlocked := GameState.complete_room("potion_pantry")
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		_show_toast("★ POTION LIBRARY COMPLETE! Unlocked Alice's Shrinking Elixir [1] & %s! ★" % (unlocked if unlocked != "" else "Witch Dress"), 6.5)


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


func _swap_hands() -> void:
	if _right_vial == null and _left_vial == null:
		return
	var tmp := _right_vial
	_right_vial = _left_vial
	_left_vial = tmp
	_swap_anim_t = 1.0
	SoundManager.play_sfx("jar_clink", randf_range(1.10, 1.26), -7.0)
	_refresh_held_viewmodels()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not _is_paused and not _ui_open:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_swap_hands()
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
		elif kc == KEY_Z and not _is_paused and not _ui_open:
			_undo_last_pour()
			get_viewport().set_input_as_handled()


func _pick_up_vial(v: PotionVial, prefer_left: bool = false) -> void:
	if v == null or v.is_held:
		return
	if prefer_left:
		if _left_vial == null:
			_left_vial = v
		elif _right_vial == null:
			_right_vial = v
		else:
			return
	else:
		if _right_vial == null:
			_right_vial = v
		elif _left_vial == null:
			_left_vial = v
		else:
			return
	v.set_held_state(true)
	SoundManager.play_sfx("jar_clink", randf_range(1.06, 1.24), -5.0)
	_refresh_held_viewmodels()


func _return_right_vial_home() -> void:
	if _right_vial == null:
		return
	_right_vial.stand_upright_at(_right_vial.home_position)
	_right_vial.set_held_state(false)
	_right_vial = null
	SoundManager.play_sfx("jar_clink", 0.90, -7.0)
	_refresh_held_viewmodels()


func _place_right_vial_at(pos: Vector3) -> void:
	if _right_vial == null:
		return
	_right_vial.home_position = pos
	_right_vial.stand_upright_at(pos)
	_state_dirty = true
	_right_vial.set_held_state(false)
	_right_vial = null
	SoundManager.play_sfx("jar_clink", 0.94, -6.0)
	_refresh_held_viewmodels()


func _pour_right_into_vial(target: PotionVial) -> void:
	if _right_vial == null or target == null or target == _right_vial:
		return
	var color_poured := _right_vial.top_color()
	var moved := target.pour_from(_right_vial)
	if moved > 0:
		_state_dirty = true
		_pour_anim_t = 1.0
		_undo_stack.append({"src": _right_vial, "dst": target, "count": moved, "color": color_poured})
		if _undo_stack.size() > 25:
			_undo_stack.pop_front()
		GameState.potions_doses_poured += moved
		SoundManager.play_sfx("potion_pour", randf_range(0.95, 1.12), -3.5)
		if target.is_purified():
			GameState.record_potion_shape_purified(target.shape_id)
			var bonus_c := int(round(12.0 * GameState.get_potion_crystal_mult()))
			GameState.add_potion_crystals(bonus_c)
			SoundManager.play_sfx("potion_purify", 1.12, -3.5)
			_show_toast("★ PURIFIED %s (+%d Crystals)! Pour into its Giant Vessel! ★" % [
				PotionCatalog.get_potion_name(target.top_color()), bonus_c
			], 3.2)
		elif _right_vial.is_purified():
			GameState.record_potion_shape_purified(_right_vial.shape_id)
			SoundManager.play_sfx("potion_purify", 1.12, -3.5)
		_refresh_held_viewmodels()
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
	_state_dirty = true
	src.refresh_visuals()
	dst.refresh_visuals()
	SoundManager.play_sfx("potion_pour", 0.82, -5.0)
	_show_toast("Undid last pour (%d doses)!" % cnt, 1.6)
	_refresh_held_viewmodels()


func _is_color_claimed_by_other_vessel(color_idx: int, exclude: GiantCollectorVial) -> bool:
	for other in _giant_vials:
		if other != exclude and other.potion_type == color_idx:
			return true
	return false


func _vessel_accepts_color(gv: GiantCollectorVial, color_idx: int) -> bool:
	if gv == null or color_idx < 0 or gv.is_complete():
		return false
	if gv.is_assigned():
		return gv.potion_type == color_idx
	return not _is_color_claimed_by_other_vessel(color_idx, gv)


func _pick_vial_for_vessel(gv: GiantCollectorVial) -> PotionVial:
	"""Returns whichever held vial (Right first, then Left) is purified and can go into this vessel."""
	for hv in [_right_vial, _left_vial]:
		if hv != null and hv.is_purified() and _vessel_accepts_color(gv, hv.top_color()):
			return hv
	return null


func _dump_into_giant_vessel(gv: GiantCollectorVial) -> void:
	if gv == null or (_right_vial == null and _left_vial == null):
		return
	if gv.is_complete():
		_show_toast("%s Vessel is already 100%% complete!" % PotionCatalog.get_potion_name(gv.potion_type), 2.2)
		return
	var src := _pick_vial_for_vessel(gv)
	if src == null:
		SoundManager.play_sfx("door_knock", 0.85, -8.0)
		var any_pure := false
		for hv in [_right_vial, _left_vial]:
			if hv != null and hv.is_purified():
				any_pure = true
		if not any_pure:
			var hv: PotionVial = _right_vial if _right_vial != null else _left_vial
			_show_toast("Fill your %s completely (%d/%d) with one color first!" % [hv.shape_name, hv.layers.size(), hv.max_layers], 2.5)
		elif gv.is_assigned():
			_show_toast("This vessel holds %s! Bring your potion to its own vessel or an empty one." % PotionCatalog.get_potion_name(gv.potion_type), 2.6)
		else:
			_show_toast("That potion already has its own vessel! Pour it there instead.", 2.4)
		return
	if not gv.is_assigned():
		gv.assign_type(src.top_color())
	var doses := src.layers.size()
	var added := gv.add_purified_potion(doses)
	if added <= 0:
		return
	_pour_anim_t = 1.0
	GameState.record_potion_shape_purified(src.shape_id)
	src.empty_all()
	_undo_stack.clear()
	var reward := int(round(float(25 * added) * GameState.get_potion_crystal_mult()))
	GameState.add_potion_crystals(reward)
	SoundManager.play_sfx("potion_pour", 0.90, -2.5)
	SoundManager.play_sfx("potion_purify", 1.18, -2.5)
	_show_toast("★ Poured %d doses of %s! (+%d Crystals) ★" % [added, PotionCatalog.get_potion_name(gv.potion_type), reward], 3.0)
	_refresh_held_viewmodels()
	_update_hud_counters()
	_save_room_state()


func _update_mochi(delta: float) -> void:
	if _mochi_body == null:
		return
	var walk_speed := 0.0
	if _mochi_bat_t > 0.0:
		walk_speed = _step_mochi_swipe(delta)
	_mochi_motion.pose(delta, walk_speed)
	# Occasional soft cozy purr when player is nearby
	_mochi_purr_cd -= delta
	if _mochi_purr_cd <= 0.0:
		_mochi_purr_cd = randf_range(22.0, 42.0)
		if _player and _player.global_position.distance_to(_mochi_body.global_position) < 6.5:
			SoundManager.play_cat_purr(-11.5)

	# Occasionally bat a nearby vial right off the table under gravity!
	_mochi_bat_cd -= delta
	if _mochi_bat_cd <= 0.0:
		_mochi_bat_cd = randf_range(38.0, 62.0)
		var best_v: PotionVial = null
		var best_d := 1.45
		for v in _vials:
			if is_instance_valid(v) and not v.is_held and v.freeze and v.global_position.y > 0.78 and v.global_position.y < 1.10:
				var d := v.global_position.distance_to(_mochi_body.global_position)
				if d < best_d:
					best_d = d
					best_v = v
		if best_v != null:
			# Face the nearest reachable vial and pad over before striking.
			_mochi_target = best_v
			var flat := best_v.position - _mochi_home.origin
			flat.y = 0.0
			var yaw := atan2(flat.x, flat.z) - 0.10
			var reach := _mochi_home.origin + flat.normalized() * maxf(0.0, flat.length() - 0.34)
			# Keep both pairs of paws on the south worktable.
			reach.x = clampf(reach.x, -0.86, 0.86)
			reach.z = clampf(reach.z, 1.75, 2.25)
			_mochi_reach = Transform3D(Basis(Vector3.UP, yaw), reach)
			_mochi_bat_t = 0.001


func _step_mochi_swipe(delta: float) -> float:
	const WINDUP := 0.52
	const CONTACT := WINDUP + PetMotion.SWIPE_CONTACT
	var before := _mochi_bat_t
	_mochi_bat_t += delta
	var t := _mochi_bat_t
	var blend := smoothstep(0.0, WINDUP, t) * (1.0 - smoothstep(1.28, 2.04, t))
	var previous := _mochi_body.position
	_mochi_body.transform = _mochi_home.interpolate_with(_mochi_reach, blend)
	if before < WINDUP and t >= WINDUP:
		_mochi_motion.swipe()
	if before < CONTACT and t >= CONTACT:
		# The player can pick the vial up during the wind-up.
		var v := _mochi_target
		if is_instance_valid(v) and v.freeze and not v.is_held and v.global_position.distance_to(_mochi_body.global_position) < 0.48:
			var push := v.global_position - _mochi_body.global_position
			push.y = 0.0
			v.knock_over(push.normalized() * 1.15 + Vector3.UP * 0.35)
			SoundManager.play_sfx("cat_meow", randf_range(1.05, 1.20), -8.0)
			_show_toast("Mochi mischievously batted a %s off the worktable!" % v.shape_name, 2.4)
	if t >= 2.04:
		_mochi_bat_t = 0.0
		_mochi_target = null
		_mochi_body.transform = _mochi_home
	return previous.distance_to(_mochi_body.position) / maxf(delta, 0.0001)


func _process(delta: float) -> void:
	_wave_t += delta
	if _state_dirty:
		_autosave_t += delta
		if _autosave_t >= AUTOSAVE_INTERVAL:
			_save_room_state()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	var t := Time.get_ticks_msec() * 0.006
	if _hearth_light:
		_hearth_light.light_energy = 3.1 + sin(t * 2.1) * 0.35 + sin(t * 5.7) * 0.18
	for i in range(_candle_lights.size()):
		var cl := _candle_lights[i]
		if cl:
			cl.light_energy = (1.15 if i >= 9 else 1.92) + sin(t * 1.4 + float(i) * 1.7) * 0.10

	# Update Mochi & Evil Wizard timer
	if not _is_paused:
		_update_mochi(delta)
		if not _ui_open and _wizard_event and not _wizard_event.is_active():
			_wizard_timer -= delta
			if _wizard_timer <= 0.0:
				_wizard_timer = randf_range(145.0, 210.0)
				_wizard_event.trigger_visit()

	# Drive real-time spring-damped sloshing inside BOTH held vials from player motion & turning!
	if _player:
		var vel_local := _player.global_basis.inverse() * ((_player.global_position - _prev_player_pos) / maxf(delta, 0.001))
		var yaw_vel := wrapf(_player.rotation.y - _prev_cam_yaw, -PI, PI) / maxf(delta, 0.001)
		_prev_player_pos = _player.global_position
		_prev_cam_yaw = _player.rotation.y
		var target_slosh := Vector2(-vel_local.x * 0.12 - yaw_vel * 0.14, -vel_local.z * 0.12).limit_length(0.55)
		if _pour_anim_t > 0.0:
			target_slosh.x += sin(_pour_anim_t * PI) * 0.45
		var accel := (target_slosh - _slosh_tilt) * 48.0 - _slosh_vel * 7.2
		_slosh_vel += accel * delta
		_slosh_tilt += _slosh_vel * delta
		for m in _vm_right_mats:
			m.set_shader_parameter("slosh_tilt", _slosh_tilt)
			m.set_shader_parameter("wave_time", _wave_t)
		for m in _vm_left_mats:
			m.set_shader_parameter("slosh_tilt", _slosh_tilt * 0.9)
			m.set_shader_parameter("wave_time", _wave_t + 1.3)

	# Smooth pour & swap animations on both hands
	var pour_spd := 3.4 * GameState.get_potion_pour_speed_mult()
	if _swap_anim_t > 0.0:
		_swap_anim_t = maxf(0.0, _swap_anim_t - delta * 6.0 * GameState.get_potion_pour_speed_mult())
	var sw_dip := sin(_swap_anim_t * PI) * 0.09
	if _vm_right_root and _vm_right_root.visible:
		if _pour_anim_t > 0.0:
			_pour_anim_t = maxf(0.0, _pour_anim_t - delta * pour_spd)
			var s := sin(_pour_anim_t * PI)
			_vm_right_root.position = Vector3(0.24 - s * 0.14, -0.24 + s * 0.08 - sw_dip, -0.45 - s * 0.08)
			_vm_right_root.rotation_degrees = Vector3(10.0 - s * 22.0, -14.0, 6.0 + s * 68.0)
		else:
			var sway := sin(t * 0.45) * 0.008
			_vm_right_root.position = _vm_right_root.position.lerp(Vector3(0.24, -0.24 + sway - sw_dip, -0.45), clampf(delta * 14.0, 0.0, 1.0))
			_vm_right_root.rotation_degrees = _vm_right_root.rotation_degrees.lerp(Vector3(10.0, -14.0, 6.0), clampf(delta * 14.0, 0.0, 1.0))
	if _vm_left_root and _vm_left_root.visible:
		var sway_l := cos(t * 0.45) * 0.007
		_vm_left_root.position = _vm_left_root.position.lerp(Vector3(-0.25, -0.27 + sway_l - sw_dip, -0.49), clampf(delta * 14.0, 0.0, 1.0))

	if _is_paused or _ui_open:
		return

	if _last_hovered_vial != null and is_instance_valid(_last_hovered_vial):
		_last_hovered_vial.set_hovered(false)
		_last_hovered_vial = null
	if _place_ring:
		_place_ring.visible = false

	var hit := _player.get_aim_ray(GameState.get_potion_reach(), 1 | 4)
	var col = hit.get("collider", null) if not hit.is_empty() else null

	# 1. Exit Hallway Door
	if col and col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Return to Hallway"
		_hud_sub.text = "[E / LMB] Exit Alchemist's Potion Library"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_save_room_state()
			SoundManager.play_sfx("door_open", 1.0, -2.0)
			exit_to_hallway_requested.emit()
		return

	# 1b. Crystal Shop / Cigarette Table by Door
	if col and col.has_meta("potion_shop_table"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alchemist's Crystal Shop"
		_hud_sub.text = "[E / T] Open Shop" + ("  •  Cigarettes Ready ★" if GameState.has_wizard_cigarettes() else "")
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_shop()
		return

	# 1c. Pet Mochi the Cat on the Worktable!
	if col and col.has_meta("mochi_cat"):
		_prompt_panel.visible = true
		_hud_prompt.text = "♥ Mochi ♥"
		_hud_sub.text = "[E] Pet Mochi"
		if Input.is_action_just_pressed("interact"):
			_mochi_motion.pat()
			SoundManager.play_cat_purr(-3.5)
			if _mochi_hearts:
				_mochi_hearts.restart()
				_mochi_hearts.emitting = true
			_show_toast("♥ Mochi purrs warmly against your hand! ♥", 2.0)
		return

	# 2. Aiming at a Shelf/Table/Floor Potion Vial!
	if col and col.has_meta("potion_vial"):
		var v: PotionVial = col.get_meta("potion_vial")
		_last_hovered_vial = v
		_prompt_panel.visible = true
		var pips := v.format_dose_pips()

		if _right_vial == null:
			v.set_hovered(true, Color(1.0, 0.90, 0.56))
			_hud_prompt.text = "%s  [%s %d/%d]" % [v.shape_name, pips, v.layers.size(), v.max_layers]
			_hud_sub.text = "[LMB / E] Pick Up (Right Hand)"
			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				_pick_up_vial(v, false)
		else:
			var pour_cnt := v.preview_pour_count(_right_vial)
			if pour_cnt > 0:
				v.set_hovered(true, Color(0.40, 0.98, 0.62))
				_hud_prompt.text = "%s  [%s %d/%d]" % [v.shape_name, pips, v.layers.size(), v.max_layers]
				var e_hint := "  •  [E] Pick Up (Left Hand)" if _left_vial == null else "  •  [Scroll] Swap"
				_hud_sub.text = "[LMB] Pour %d× %s (Right Hand)%s" % [pour_cnt, PotionCatalog.get_potion_name(_right_vial.top_color()), e_hint]
				if Input.is_action_just_pressed("primary_action"):
					_pour_right_into_vial(v)
				elif Input.is_action_just_pressed("interact") and _left_vial == null:
					_pick_up_vial(v, true)
			else:
				v.set_hovered(true, Color(1.0, 0.72, 0.42) if _left_vial == null else Color(1.0, 0.42, 0.48))
				_hud_prompt.text = "%s  [%s %d/%d]" % [v.shape_name, pips, v.layers.size(), v.max_layers]
				if _left_vial == null:
					_hud_sub.text = "[LMB / E] Pick Up into Left Hand  •  [RMB] Put Right Down"
					if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
						_pick_up_vial(v, true)
				else:
					_hud_sub.text = "Can't pour Right Hand here  •  [Scroll] Swap  •  [RMB] Put Right Down"
					if Input.is_action_just_pressed("primary_action"):
						_pour_right_into_vial(v)
			if Input.is_action_just_pressed("secondary_action") or Input.is_action_just_pressed("drop_candy"):
				_return_right_vial_home()
		return

	# 3. Aiming at one of the 8 Giant Collector Vessels!
	if col and col.has_meta("giant_vial"):
		var gv: GiantCollectorVial = col.get_meta("giant_vial")
		var pname := PotionCatalog.get_potion_name(gv.potion_type) if gv.is_assigned() else "Empty Vessel"
		var usable := _pick_vial_for_vessel(gv)
		_prompt_panel.visible = true
		_hud_prompt.text = "%s (%d/%d doses)" % [pname, gv.filled_count, gv.target_count]
		if gv.is_complete():
			_hud_sub.text = "★ Vessel 100% Complete! ★"
		elif usable != null:
			var hand_name := "Right" if usable == _right_vial else "Left"
			var verb := "Dump" if gv.is_assigned() else "Claim with"
			_hud_sub.text = "[LMB] %s Pure %s from %s Hand (+%d doses)!" % [verb, PotionCatalog.get_potion_name(usable.top_color()), hand_name, usable.layers.size()]
		elif not gv.is_assigned():
			_hud_sub.text = "Pour any purified potion here to claim this vessel!"
		elif _right_vial != null or _left_vial != null:
			_hud_sub.text = "Hold a purified %s vial in either hand" % pname
		else:
			_hud_sub.text = "Purify a full vial of %s and pour it here!" % pname

		if _right_vial != null or _left_vial != null:
			if Input.is_action_just_pressed("primary_action"):
				_dump_into_giant_vessel(gv)
			elif Input.is_action_just_pressed("secondary_action") or Input.is_action_just_pressed("drop_candy"):
				_return_right_vial_home()
		return

	# 4. Holding BOTH vials in air -> [E] pours directly from Right Hand into Left Hand!
	if _right_vial != null and _left_vial != null and Input.is_action_just_pressed("interact"):
		_pour_right_into_vial(_left_vial)
		return

	# 5. Placing Right Hand vial down on shelf/table (or returning home)
	if _right_vial != null:
		var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO) if not hit.is_empty() else Vector3.ZERO
		var hit_pos: Vector3 = hit.get("position", Vector3.ZERO) if not hit.is_empty() else Vector3.ZERO
		var can_place := (col != null and hit_normal.y > 0.72 and hit_pos.y >= 0.0 and hit_pos.y <= 2.35)
		if can_place and _place_ring:
			_place_ring.visible = true
			_place_ring.position = hit_pos + Vector3(0.0, 0.012, 0.0)
		_prompt_panel.visible = can_place
		if can_place:
			_hud_prompt.text = "Set Down %s (Right Hand)" % _right_vial.shape_name
			_hud_sub.text = "[RMB / F] Place Here" + ("  •  [E] Pour Right → Left" if _left_vial != null else "")
		if Input.is_action_just_pressed("secondary_action") or Input.is_action_just_pressed("drop_candy"):
			if can_place:
				_place_right_vial_at(hit_pos + Vector3(0.0, 0.005, 0.0))
			else:
				_return_right_vial_home()
		return

	_prompt_panel.visible = false
