class_name PotionRoomController
extends Node3D

## Room 2: THE POTION PANTRY!
##  - Candlelit gothic apothecary hall (16.8m x 16.8m, 4.8m vaulted ceiling)!
##  - Wall & double-sided island shelves packed full of 112 interactable layered & empty glass vials
##    with open-bay plank/post colliders so EVERY vial on EVERY tier is 100% raycast-interactable!
##  - Dual-Hand Vial Carrying: pick up UP TO TWO vials at once (Right Hand + Left Hand) and pour them
##    directly into each other in your hands (or pour into shelf vials & the 8 sculpted Giant Vessels)!
##  - Auto-equips Alice's Gothic Witch Dress on entry, and permanently unlocks it for her bedroom closet on completion!

signal exit_to_hallway_requested()

const POURS_PER_GIANT_VIAL := 6
const MIXED_SETS_PER_COLOR := 10 # 80 mixed vials (10 sets x 8 colors) + 32 empty work vials = 112 interactable vials!
const EMPTY_WORK_VIALS := 32

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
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
var _shelf_slots_by_bay: Array = [] # Array of Array[Vector3] so every shelf bay is packed evenly!

# Dual-Hand Vial System (hold up to TWO vials at once: Right Hand & Left Hand!)
var _held_r: PotionVial = null
var _held_l: PotionVial = null
var _vm_r: Node3D
var _vm_r_layers: Array[MeshInstance3D] = []
var _vm_l: Node3D
var _vm_l_layers: Array[MeshInstance3D] = []
var _pour_anim_t: float = 0.0
var _pour_anim_mode: int = 0 # 1 = R->L, -1 = L->R, 2 = R->world, -2 = L->world

var _last_hovered_vial: PotionVial = null
var _is_paused: bool = false
var _room_completed_triggered: bool = false
var _floor_vial_spots: Array[Vector3] = []


func _ready() -> void:
	SoundManager.play_music("potion_pantry")
	_setup_environment()
	_build_apothecary_architecture()
	_build_wall_and_island_shelves()
	_spawn_mixed_and_empty_vials()
	_build_giant_collector_vials()
	_setup_player()
	_setup_dual_hand_viewmodels()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()
	_update_hud_counters()
	_refresh_held_viewmodels()
	_show_toast("Welcome to the Potion Pantry! Pick up 2 vials [E] & pour matching colors [LMB / RMB] to purify!", 4.8)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.05, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.84, 0.76, 0.96)
	e.ambient_light_energy = 0.66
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


func _build_apothecary_architecture() -> void:
	"""Expansive 16.8m x 16.8m candlelit gothic apothecary hall with hanging iron lanterns!"""
	var floor_mat := AssetHelper.make_pixel_material("res://assets/textures/props/potion_stone_floor.png", 0.78, Vector3(9.0, 9.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/potion_wall.png", 0.84, Vector3(8.0, 2.0, 1.0))
	var ceil_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.80, Vector3(6.0, 6.0, 1.0))

	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, 4.9, 0.0), ceil_mat)

	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4, -8.4), wall_mat)
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4,  8.4), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3(-8.4, 2.4, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3( 8.4, 2.4, 0.0), wall_mat)

	for lx in [-4.4, 0.0, 4.4]:
		for lz in [-4.8, 0.0, 4.8]:
			var lant := AssetHelper.instantiate_glb("res://assets/models/potions/apothecary_lantern.glb", Vector3(1.15, 1.15, 1.15))
			lant.position = Vector3(lx, 4.25, lz)
			add_child(lant)
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx, 3.65, lz)
			ol.light_color = Color(0.95, 0.80, 1.0) if int(absf(lx + lz)) % 2 == 0 else Color(1.0, 0.86, 0.68)
			ol.light_energy = 1.68
			ol.omni_range = 10.5
			add_child(ol)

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
	dlbl.modulate = Color(0.92, 0.78, 1.0)
	dlbl.outline_modulate = Color(0.10, 0.05, 0.18)
	dlbl.outline_size = 6
	dlbl.shaded = false
	door.add_child(dlbl)
	add_child(door)


func _place_apothecary_shelf(pos: Vector3, rot_y_deg: float, is_island: bool = false) -> void:
	"""Places an apothecary shelf with INDIVIDUAL thin plank & side-post colliders (NOT one enclosing box!)
	so the player cannot walk through the shelf while every open shelf bay is 100% open to raycasts!"""
	var sb := StaticBody3D.new()
	sb.name = "ApothecaryShelf"
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation_degrees.y = rot_y_deg
	sb.set_meta("shelf_surface", true)

	# Left & Right vertical wooden posts
	for sx in [-1.16, 1.16]:
		var pcol := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3(0.09, 2.52, 0.56)
		pcol.shape = pbox
		pcol.position = Vector3(sx, 1.26, 0.0)
		sb.add_child(pcol)

	# 5 thin horizontal shelf planks matching apothecary_shelf.glb exactly (leaves open shelf bays raycast-clear!)
	for ty in [0.14, 0.78, 1.38, 1.98, 2.48]:
		var tcol := CollisionShape3D.new()
		var tbox := BoxShape3D.new()
		tbox.size = Vector3(2.36, 0.06, 0.54)
		tcol.shape = tbox
		tcol.position = Vector3(0.0, ty, 0.0)
		sb.add_child(tcol)

	sb.add_child(AssetHelper.instantiate_glb("res://assets/models/potions/apothecary_shelf.glb", Vector3.ONE))
	add_child(sb)

	# Register accessible vial slots across ALL 4 open shelf tiers (y = 0.17, 0.81, 1.41, 2.01) & 5-6 columns!
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	var bay_slots: Array[Vector3] = []
	for ty in [0.17, 0.81, 1.41, 2.01]:
		for sx in [-0.90, -0.54, -0.18, 0.18, 0.54, 0.90]:
			if is_island:
				bay_slots.append(pos + basis * Vector3(sx, ty, -0.15))
				bay_slots.append(pos + basis * Vector3(sx, ty,  0.15))
			else:
				bay_slots.append(pos + basis * Vector3(sx, ty, 0.04))
	_shelf_slots_by_bay.append(bay_slots)


func _build_wall_and_island_shelves() -> void:
	"""Walls lined with tall apothecary shelves PLUS 2 central aisles of double-sided island shelves!"""
	_shelf_slots_by_bay.clear()

	# West Wall Shelves (4 bays lining the full wall!)
	for sz in [-4.5, -1.5, 1.5, 4.5]:
		_place_apothecary_shelf(Vector3(-7.95, 0.0, sz), 90.0, false)

	# East Wall Shelves (4 bays lining the full wall!)
	for sz in [-4.5, -1.5, 1.5, 4.5]:
		_place_apothecary_shelf(Vector3(7.95, 0.0, sz), -90.0, false)

	# West Island Aisle (double-sided bays)
	_place_apothecary_shelf(Vector3(-3.4, 0.0, -0.8), 90.0, true)
	_place_apothecary_shelf(Vector3(-3.4, 0.0,  2.4), 90.0, true)

	# East Island Aisle (double-sided bays)
	_place_apothecary_shelf(Vector3(3.4, 0.0, -0.8), -90.0, true)
	_place_apothecary_shelf(Vector3(3.4, 0.0,  2.4), -90.0, true)


func _spawn_mixed_and_empty_vials() -> void:
	"""Packs EVERY shelf bay & tier lushly with 80 mixed layered vials (10 sets x 8 colors = 320 layers,
	100% solvable with generous surplus!) + 32 empty work flasks = 112 real interactable vials!"""
	_vials.clear()

	# Build exact pool of 320 layers (40 layers of each of the 8 potion colors!)
	var pool: Array[int] = []
	for p_type in range(PotionCatalog.POTIONS.size()):
		for _k in range(MIXED_SETS_PER_COLOR * PotionVial.MAX_LAYERS):
			pool.append(p_type)
	pool.shuffle()

	var total_mixed := MIXED_SETS_PER_COLOR * PotionCatalog.POTIONS.size()
	var mixed_lists: Array = []
	for vi in range(total_mixed):
		var arr: Array[int] = [pool[vi * 4], pool[vi * 4 + 1], pool[vi * 4 + 2], pool[vi * 4 + 3]]
		mixed_lists.append(arr)
	# Ensure no vial starts accidentally pre-purified so every vial is fun to un-mix!
	for vi in range(mixed_lists.size()):
		var a: Array = mixed_lists[vi]
		if a[0] == a[1] and a[1] == a[2] and a[2] == a[3]:
			var other: Array = mixed_lists[(vi + 1) % mixed_lists.size()]
			var tmp: int = a[3]
			a[3] = other[0]
			other[0] = tmp

	# Round-robin pick slots across all 12 shelf bays so EVERY shelf bay & tier looks generously stocked!
	var ordered_slots: Array[Vector3] = []
	var bay_shuffled: Array = []
	for b in _shelf_slots_by_bay:
		var copy: Array = (b as Array).duplicate()
		copy.shuffle()
		bay_shuffled.append(copy)

	var max_len := 0
	for b in bay_shuffled:
		max_len = maxi(max_len, (b as Array).size())
	for k in range(max_len):
		for b in bay_shuffled:
			var arr: Array = b
			if k < arr.size():
				ordered_slots.append(arr[k])

	# Interleave mixed vials and empty work flasks so empty flasks are always handy in every aisle!
	var spawn_specs: Array = []
	for ml in mixed_lists:
		spawn_specs.append(ml)
	for _e in range(EMPTY_WORK_VIALS):
		var empty_arr: Array[int] = []
		spawn_specs.append(empty_arr)
	spawn_specs.shuffle()

	for idx in range(mini(spawn_specs.size(), ordered_slots.size())):
		var v := PotionVial.new()
		var layers_arg: Array[int] = []
		for c in spawn_specs[idx]:
			layers_arg.append(int(c))
		v.setup(layers_arg, ordered_slots[idx])
		add_child(v)
		_vials.append(v)


func _build_giant_collector_vials() -> void:
	"""Arranges all 8 sculpted Giant Collector Vials on dark-wood pedestals along the North gallery!"""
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
		gv.setup(i, Vector3(sp.x, 0.82, sp.z), ry, POURS_PER_GIANT_VIAL)
		add_child(gv)
		_giant_vials.append(gv)

	var banner := Label3D.new()
	banner.text = "✦ GRAND COLLECTOR VESSELS — DUMP PURIFIED POTIONS HERE ✦"
	banner.position = Vector3(0.0, 3.15, -8.20)
	banner.font_size = 24
	banner.pixel_size = 0.0046
	banner.modulate = Color(0.96, 0.84, 1.0)
	banner.outline_modulate = Color(0.14, 0.06, 0.24)
	banner.outline_size = 6
	banner.shaded = false
	add_child(banner)


func _spawn_scattered_floor_vials() -> void:
	"""Lived-in clusters of empty glass apothecary vials on the stone floor that clink underfoot."""
	_floor_vial_spots.clear()
	var spots := [
		Vector3(-2.35, 0.0,  2.85),
		Vector3(-2.15, 0.0,  2.65),
		Vector3( 2.30, 0.0,  2.75),
		Vector3( 2.45, 0.0, -0.45),
		Vector3(-2.40, 0.0, -0.95),
		Vector3(-1.10, 0.0,  4.40),
		Vector3( 1.25, 0.0,  4.10),
		Vector3(-5.20, 0.0,  1.65),
		Vector3( 5.15, 0.0, -1.85),
		Vector3( 0.35, 0.0, -3.95),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77713
	for sp in spots:
		_floor_vial_spots.append(sp)
		var count := rng.randi_range(2, 3)
		for _i in range(count):
			var vm := AssetHelper.instantiate_glb("res://assets/models/potions/potion_vial.glb", Vector3(0.88, 0.88, 0.88))
			var off := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.18, 0.18))
			var tipped := rng.randf() < 0.65
			vm.position = sp + off + Vector3(0.0, 0.055 if tipped else 0.0, 0.0)
			if tipped:
				vm.rotation_degrees = Vector3(88.0, rng.randf_range(0.0, 360.0), 0.0)
			else:
				vm.rotation_degrees = Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
			add_child(vm)


func _setup_player() -> void:
	_spawn_scattered_floor_vials()
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.initial_outfit = "potion_witch"
	_player.default_floor_surface = "stone"
	_player.footstep_surface_resolver = func(pos: Vector3) -> Dictionary:
		var on_vial := false
		if pos.y < 0.34:
			for sp in _floor_vial_spots:
				var dx := pos.x - sp.x
				var dz := pos.z - sp.z
				if dx * dx + dz * dz <= 0.46 * 0.46:
					on_vial = true
					break
		if not on_vial:
			for v in _vials:
				if not is_instance_valid(v) or v.is_held:
					continue
				if absf(pos.y - v.global_position.y) < 0.42:
					var dx := pos.x - v.global_position.x
					var dz := pos.z - v.global_position.z
					if dx * dx + dz * dz <= 0.40 * 0.40:
						on_vial = true
						break
		return {
			"surface": "stone",
			"vial": on_vial,
		}
	_player.position = Vector3(0.0, 0.1, 6.4)
	add_child(_player)


func _build_vial_viewmodel(vm_name: String, base_pos: Vector3, base_rot: Vector3, layers_out: Array[MeshInstance3D]) -> Node3D:
	var vm := Node3D.new()
	vm.name = vm_name
	vm.position = base_pos
	vm.rotation_degrees = base_rot
	vm.visible = false
	_player.camera.add_child(vm)

	var glass := AssetHelper.instantiate_glb("res://assets/models/potions/potion_vial.glb", Vector3(0.92, 0.92, 0.92))
	vm.add_child(glass)

	layers_out.clear()
	for i in range(PotionVial.MAX_LAYERS):
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.042
		cyl.bottom_radius = 0.042
		cyl.height = 0.047
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.12
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 0.88
		cyl.material = mat
		mi.mesh = cyl
		mi.position = Vector3(0.0, 0.042 + float(i) * 0.049, 0.0)
		mi.visible = false
		vm.add_child(mi)
		layers_out.append(mi)
	return vm


func _setup_dual_hand_viewmodels() -> void:
	_vm_r = _build_vial_viewmodel("HeldVialRight", Vector3( 0.25, -0.25, -0.46), Vector3(10.0, -14.0,  8.0), _vm_r_layers)
	_vm_l = _build_vial_viewmodel("HeldVialLeft",  Vector3(-0.25, -0.25, -0.46), Vector3(10.0,  14.0, -8.0), _vm_l_layers)


func _sync_single_viewmodel(vm: Node3D, vm_layers: Array[MeshInstance3D], vial: PotionVial) -> void:
	if vial == null:
		vm.visible = false
		return
	vm.visible = true
	for i in range(PotionVial.MAX_LAYERS):
		var mi := vm_layers[i]
		if i < vial.layers.size():
			var col := PotionCatalog.get_color(vial.layers[i])
			var mat := mi.mesh.material as StandardMaterial3D
			mat.albedo_color = col
			mat.emission = col
			mat.emission_energy_multiplier = 1.25 if vial.is_purified() else 0.85
			mi.visible = true
		else:
			mi.visible = false


func _refresh_held_viewmodels() -> void:
	_sync_single_viewmodel(_vm_r, _vm_r_layers, _held_r)
	_sync_single_viewmodel(_vm_l, _vm_l_layers, _held_l)

	# Sparkle-highlight matching Giant Collector Vessel(s) for ANY purified vial currently in Left or Right hand!
	var pure_r := _held_r.top_color() if (_held_r != null and _held_r.is_purified()) else -1
	var pure_l := _held_l.top_color() if (_held_l != null and _held_l.is_purified()) else -1
	for gv in _giant_vials:
		gv.set_match_highlight((pure_r >= 0 and gv.potion_type == pure_r) or (pure_l >= 0 and gv.potion_type == pure_l))

	# Update bottom-center compact dual-hand status pill whenever holding 1 or 2 vials!
	if _hand_status_panel and _hand_status_lbl:
		if _held_r == null and _held_l == null:
			_hand_status_panel.visible = false
		else:
			_hand_status_panel.visible = true
			var l_txt := _short_vial_desc(_held_l) if _held_l != null else "Empty Hand"
			var r_txt := _short_vial_desc(_held_r) if _held_r != null else "Empty Hand"
			if _held_r != null and _held_l != null:
				_hand_status_lbl.text = "Left: %s   |   Right: %s   •   [LMB] Pour R→L  •  [RMB] Pour L→R  •  [R] Swap  •  [F] Place" % [l_txt, r_txt]
			else:
				_hand_status_lbl.text = "Left: %s   |   Right: %s   •   Pick up 2nd vial [E] to mix in hands  •  [F] Place" % [l_txt, r_txt]


func _short_vial_desc(v: PotionVial) -> String:
	if v == null:
		return "—"
	if v.is_empty():
		return "Empty (0/4)"
	if v.is_purified():
		return "★ %s (4/4)" % PotionCatalog.get_potion_name(v.top_color())
	return "%s (%d/4)" % [PotionCatalog.get_potion_name(v.top_color()), v.layers.size()]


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

	# Minimalist top-left Potion Pantry progress & Moon Drops badge!
	var tl := PanelContainer.new()
	tl.position = Vector2(14, 14)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.14, 0.08, 0.24, 0.80)
	tsb.border_color = Color(0.76, 0.44, 1.0, 0.85)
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
	CuteUI.apply_display_font(_moondrops_lbl, 14, Color(0.92, 0.82, 1.0))
	tlh.add_child(_moondrops_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_progress_lbl, 13, Color(1.0, 0.88, 0.65))
	tlh.add_child(_progress_lbl)

	# Compact center aim prompt
	var prompt_center := CenterContainer.new()
	prompt_center.anchor_left = 0.0
	prompt_center.anchor_right = 1.0
	prompt_center.anchor_top = 0.5
	prompt_center.anchor_bottom = 0.5
	prompt_center.offset_top = 24
	prompt_center.offset_bottom = 78
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.14, 0.08, 0.24, 0.86)
	psb.border_color = Color(0.76, 0.44, 1.0)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(12)
	psb.content_margin_left = 10
	psb.content_margin_right = 10
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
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
	CuteUI.apply_display_font(_hud_prompt, 13, Color(1.0, 0.94, 1.0))
	pv.add_child(_hud_prompt)

	_hud_sub = Label.new()
	_hud_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_hud_sub, 11, Color(0.84, 0.72, 1.0))
	pv.add_child(_hud_sub)

	# Bottom-center Dual-Hand Status Pill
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
	hsb.bg_color = Color(0.12, 0.06, 0.22, 0.86)
	hsb.border_color = Color(0.96, 0.42, 0.80, 0.9)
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
	CuteUI.apply_body_font(_hand_status_lbl, 12, Color(1.0, 0.92, 1.0))
	_hand_status_panel.add_child(_hand_status_lbl)

	# Compact top toast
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
	tosb.bg_color = Color(0.18, 0.10, 0.30, 0.90)
	tosb.border_color = Color(1.0, 0.48, 0.82)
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
	CuteUI.apply_body_font(_toast_label, 12, Color(1.0, 0.94, 1.0))
	_toast_panel.add_child(_toast_label)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_toggle_pause)
	add_child(_pause_ui)


func _show_toast(msg: String, dur: float = 2.8) -> void:
	_toast_label.text = "✦ %s ✦" % msg
	_toast_panel.visible = true
	_toast_timer = dur


func _sync_pixel_shader() -> void:
	if _pixel_overlay and _pixel_overlay.material is ShaderMaterial:
		var sm := _pixel_overlay.material as ShaderMaterial
		sm.set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		sm.set_shader_parameter("pixel_size", GameState.pixel_size)


func _update_hud_counters() -> void:
	var total_filled := 0
	var total_needed := 0
	for gv in _giant_vials:
		total_filled += gv.filled_count
		total_needed += gv.target_count
	GameState.potions_purified = total_filled
	GameState.potions_total = total_needed
	GameState.potion_progress_updated.emit(total_filled, total_needed)
	if _moondrops_lbl:
		_moondrops_lbl.text = "%d Moon Drops" % GameState.moon_drops
	if _progress_lbl:
		_progress_lbl.text = "•  %d / %d Purified" % [total_filled, total_needed]

	if total_needed > 0 and total_filled >= total_needed and not _room_completed_triggered:
		_room_completed_triggered = true
		var unlocked_outfit := GameState.complete_room("potion_pantry")
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		if unlocked_outfit != "":
			_show_toast("★ POTION PANTRY COMPLETE! Permanently unlocked '%s' in Alice's Bedroom Closet! ★" % unlocked_outfit, 6.0)
		else:
			_show_toast("★ POTION PANTRY COMPLETE! All 8 Giant Collector Vessels are brimming! ★", 5.0)


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	_player.input_locked = _is_paused
	_player.set_mouse_captured(not _is_paused)
	if _is_paused:
		_pause_ui.open_menu(false)
	else:
		get_tree().paused = false
		_pause_ui.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


# ---------------- Dual-Hand Pickup, Swap, Pour & Place ----------------

func _held_count() -> int:
	return (1 if _held_r != null else 0) + (1 if _held_l != null else 0)


func _pick_up_vial(v: PotionVial) -> bool:
	if _held_r == null:
		_held_r = v
		_held_r.set_held_state(true)
	elif _held_l == null:
		_held_l = v
		_held_l.set_held_state(true)
	else:
		return false
	_refresh_held_viewmodels()
	SoundManager.play_sfx("jar_clink", 1.18 if _held_l == null else 1.28, -5.0)
	return true


func _swap_hands() -> void:
	if _held_r == null and _held_l == null:
		return
	var tmp := _held_r
	_held_r = _held_l
	_held_l = tmp
	_refresh_held_viewmodels()
	SoundManager.play_sfx("candy_pickup", 1.15, -7.0)


func _place_one_vial(hit: Dictionary = {}) -> bool:
	var target_vial: PotionVial = _held_r if _held_r != null else _held_l
	if target_vial == null:
		return false
	var place_pos := target_vial.home_position
	# Allow placing neatly on ANY aimed flat shelf plank or pedestal surface too!
	if not hit.is_empty():
		var col = hit.get("collider", null)
		var nrm: Vector3 = hit.get("normal", Vector3.ZERO)
		var pt: Vector3 = hit.get("position", Vector3.ZERO)
		if col != null and nrm.y > 0.72 and pt.y > 0.10 and pt.y < 2.25 and col.has_meta("shelf_surface"):
			place_pos = pt + Vector3(0.0, 0.004, 0.0)
	target_vial.global_position = place_pos
	target_vial.home_position = place_pos
	target_vial.set_held_state(false)
	if target_vial == _held_r:
		_held_r = null
	else:
		_held_l = null
	_refresh_held_viewmodels()
	SoundManager.play_sfx("jar_clink", 0.92, -6.0)
	return true


func _pour_between_hands(right_to_left: bool) -> bool:
	if _held_r == null or _held_l == null:
		return false
	var src: PotionVial = _held_r if right_to_left else _held_l
	var dst: PotionVial = _held_l if right_to_left else _held_r
	var anim_mode := 1 if right_to_left else -1
	# Smart fallback: if the requested direction can't pour, check the reverse direction automatically!
	if not dst.can_receive_from(src):
		if src.can_receive_from(dst):
			var t := src
			src = dst
			dst = t
			anim_mode = -anim_mode
		else:
			SoundManager.play_sfx("jar_clink", 0.78, -8.0)
			_show_toast("Top colors must match (or pour into an empty vial)!", 1.8)
			return false
	var poured := dst.pour_from(src)
	if poured > 0:
		_pour_anim_mode = anim_mode
		_pour_anim_t = 1.0
		_refresh_held_viewmodels()
		SoundManager.play_sfx("potion_pour", randf_range(0.95, 1.14), -2.5)
		if dst.is_purified():
			SoundManager.play_sfx("potion_purify", 1.0, -2.0)
			_show_toast("★ Purified %s! Walk to its matching Giant Vessel to dump! ★" % PotionCatalog.get_potion_name(dst.top_color()), 3.0)
		return true
	return false


func _pour_into_shelf_vial(target: PotionVial) -> bool:
	var src: PotionVial = null
	var mode := 2
	if _held_r != null and target.can_receive_from(_held_r):
		src = _held_r
		mode = 2
	elif _held_l != null and target.can_receive_from(_held_l):
		src = _held_l
		mode = -2
	if src == null:
		return false
	var poured := target.pour_from(src)
	if poured > 0:
		_pour_anim_mode = mode
		_pour_anim_t = 1.0
		_refresh_held_viewmodels()
		SoundManager.play_sfx("potion_pour", randf_range(0.95, 1.12), -3.0)
		if target.is_purified():
			SoundManager.play_sfx("potion_purify", 1.0, -2.0)
			_show_toast("★ Purified %s! Pick it up and dump it into the matching Giant Vessel!" % PotionCatalog.get_potion_name(target.top_color()), 3.0)
		return true
	return false


func _find_matching_purified_hand(potion_type: int) -> PotionVial:
	if _held_r != null and _held_r.is_purified() and _held_r.top_color() == potion_type:
		return _held_r
	if _held_l != null and _held_l.is_purified() and _held_l.top_color() == potion_type:
		return _held_l
	return null


func _describe_vial(v: PotionVial) -> String:
	if v.is_empty():
		return "Empty Glass Vial (0/4)"
	if v.is_purified():
		return "★ Purified %s (4/4)" % PotionCatalog.get_potion_name(v.top_color())
	return "%s Top (%d/4)" % [PotionCatalog.get_potion_name(v.top_color()), v.layers.size()]


func _animate_hand_viewmodels(delta: float) -> void:
	var base_r_pos := Vector3( 0.25, -0.25, -0.46)
	var base_r_rot := Vector3(10.0, -14.0,  8.0)
	var base_l_pos := Vector3(-0.25, -0.25, -0.46)
	var base_l_rot := Vector3(10.0,  14.0, -8.0)

	if _pour_anim_t > 0.0:
		_pour_anim_t = maxf(0.0, _pour_anim_t - delta * 2.8)
		var arc := sin(_pour_anim_t * PI)
		if _pour_anim_mode == 1: # Right pours into Left!
			_vm_r.position = base_r_pos.lerp(Vector3(-0.04, -0.10, -0.46), arc)
			_vm_r.rotation_degrees = base_r_rot.lerp(Vector3(10.0, -10.0, 74.0), arc)
			_vm_l.position = base_l_pos.lerp(Vector3(-0.14, -0.29, -0.46), arc)
			_vm_l.rotation_degrees = base_l_rot
		elif _pour_anim_mode == -1: # Left pours into Right!
			_vm_l.position = base_l_pos.lerp(Vector3( 0.04, -0.10, -0.46), arc)
			_vm_l.rotation_degrees = base_l_rot.lerp(Vector3(10.0,  10.0, -74.0), arc)
			_vm_r.position = base_r_pos.lerp(Vector3( 0.14, -0.29, -0.46), arc)
			_vm_r.rotation_degrees = base_r_rot
		elif _pour_anim_mode == 2: # Right pours forward into shelf/giant vessel!
			_vm_r.position = base_r_pos.lerp(Vector3(0.14, -0.18, -0.56), arc)
			_vm_r.rotation_degrees = base_r_rot.lerp(Vector3(-62.0, -14.0, 26.0), arc)
			_vm_l.position = base_l_pos
			_vm_l.rotation_degrees = base_l_rot
		elif _pour_anim_mode == -2: # Left pours forward!
			_vm_l.position = base_l_pos.lerp(Vector3(-0.14, -0.18, -0.56), arc)
			_vm_l.rotation_degrees = base_l_rot.lerp(Vector3(-62.0, 14.0, -26.0), arc)
			_vm_r.position = base_r_pos
			_vm_r.rotation_degrees = base_r_rot
	else:
		_vm_r.position = _vm_r.position.lerp(base_r_pos, clampf(delta * 14.0, 0.0, 1.0))
		_vm_r.rotation_degrees = _vm_r.rotation_degrees.lerp(base_r_rot, clampf(delta * 14.0, 0.0, 1.0))
		_vm_l.position = _vm_l.position.lerp(base_l_pos, clampf(delta * 14.0, 0.0, 1.0))
		_vm_l.rotation_degrees = _vm_l.rotation_degrees.lerp(base_l_rot, clampf(delta * 14.0, 0.0, 1.0))


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _is_paused:
		return

	_animate_hand_viewmodels(delta)

	if _last_hovered_vial and is_instance_valid(_last_hovered_vial):
		_last_hovered_vial.set_hovered(false)
		_last_hovered_vial = null

	var hit := _player.get_aim_ray(4.8)
	var col = hit.get("collider", null) if not hit.is_empty() else null

	# Quick hand management keys anytime!
	if _held_count() > 0:
		if Input.is_action_just_pressed("scoop_pile"): # [R] Swap Left & Right hands!
			_swap_hands()
			return
		if Input.is_action_just_pressed("drop_candy"): # [F] Place one vial back down (onto aimed shelf or home spot!)
			_place_one_vial(hit)
			return
		if _held_count() == 1 and Input.is_action_just_pressed("secondary_action"):
			_place_one_vial(hit)
			return

	# Check world targets under crosshair first!
	if col != null and col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Potion Pantry Door"
		_hud_sub.text = "[E] Return to The Sorting Hallway"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("door_open", 0.96, -2.0)
			exit_to_hallway_requested.emit()
		return

	if col != null and col.has_meta("giant_vial"):
		var gv: GiantCollectorVial = col.get_meta("giant_vial")
		var info := PotionCatalog.get_by_index(gv.potion_type)
		_prompt_panel.visible = true
		_hud_prompt.text = "%s (%s — %d/%d)" % [info["name"], info["shape_label"], gv.filled_count, gv.target_count]
		var pure_hand := _find_matching_purified_hand(gv.potion_type)
		if gv.is_complete():
			_hud_sub.text = "★ Brimming & Complete! ★"
		elif pure_hand != null:
			_hud_sub.text = "[LMB / E] Dump Purified %s! (+75 Moon Drops)" % info["name"]
			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				if gv.add_purified_potion():
					pure_hand.empty_all()
					_pour_anim_mode = 2 if pure_hand == _held_r else -2
					_pour_anim_t = 1.0
					_refresh_held_viewmodels()
					GameState.add_moon_drops(75)
					SoundManager.play_sfx("potion_pour", 0.85, -2.0)
					SoundManager.play_sfx("potion_purify", 1.12, -2.0)
					_update_hud_counters()
					if not _room_completed_triggered:
						_show_toast("+75 Moon Drops! %s (%d/%d)" % [info["name"], gv.filled_count, gv.target_count], 2.4)
		elif _held_count() > 0:
			_hud_sub.text = "Purify a vial to 4 matching layers of %s first!" % info["name"]
		else:
			_hud_sub.text = "Needs Purified %s" % info["name"]
		return

	if col != null and col.has_meta("potion_vial"):
		var v: PotionVial = col.get_meta("potion_vial")
		_last_hovered_vial = v
		_prompt_panel.visible = true
		_hud_prompt.text = _describe_vial(v)
		var can_pour_r := (_held_r != null and v.can_receive_from(_held_r))
		var can_pour_l := (_held_l != null and v.can_receive_from(_held_l))

		if _held_count() == 0:
			v.set_hovered(true, Color(1.0, 0.92, 0.56))
			_hud_sub.text = "[E / LMB] Pick Up Vial"
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
				_pick_up_vial(v)
		elif _held_count() == 1:
			if can_pour_r or can_pour_l:
				var src_v := _held_r if can_pour_r else _held_l
				v.set_hovered(true, PotionCatalog.get_color(src_v.top_color()))
				_hud_sub.text = "[E] Pick Up 2nd Vial  •  [LMB] Pour %s Into Shelf Vial" % PotionCatalog.get_potion_name(src_v.top_color())
				if Input.is_action_just_pressed("interact"):
					_pick_up_vial(v)
				elif Input.is_action_just_pressed("primary_action"):
					_pour_into_shelf_vial(v)
			else:
				v.set_hovered(true, Color(1.0, 0.92, 0.56))
				_hud_sub.text = "[E / LMB] Pick Up 2nd Vial (Hold Two to Mix!)"
				if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
					_pick_up_vial(v)
		else:
			# Holding 2 vials while aiming at a 3rd shelf vial: allow pouring into shelf vial OR hand-to-hand pouring!
			if can_pour_r or can_pour_l:
				var src_v := _held_r if can_pour_r else _held_l
				v.set_hovered(true, PotionCatalog.get_color(src_v.top_color()))
				_hud_sub.text = "[E] Pour %s Into Shelf Vial  •  [LMB/RMB] Pour Between Hands  •  [F] Place" % PotionCatalog.get_potion_name(src_v.top_color())
				if Input.is_action_just_pressed("interact"):
					_pour_into_shelf_vial(v)
				elif Input.is_action_just_pressed("primary_action"):
					_pour_between_hands(true)
				elif Input.is_action_just_pressed("secondary_action"):
					_pour_between_hands(false)
			else:
				v.set_hovered(true, Color(0.86, 0.72, 1.0))
				_hud_sub.text = "Hands Full (2/2)  •  [LMB/RMB] Pour Between Hands  •  [F] Place Vial"
				if Input.is_action_just_pressed("primary_action"):
					_pour_between_hands(true)
				elif Input.is_action_just_pressed("secondary_action"):
					_pour_between_hands(false)
		return

	# Not aiming at any interactive world object: if holding 2 vials, allow effortless hand-to-hand pouring anywhere!
	if _held_count() == 2:
		var r_to_l := _held_l.can_receive_from(_held_r)
		var l_to_r := _held_r.can_receive_from(_held_l)
		if r_to_l or l_to_r:
			_prompt_panel.visible = true
			_hud_prompt.text = "Mix Held Potions"
			if r_to_l and l_to_r:
				_hud_sub.text = "[LMB] Pour Right → Left  •  [RMB] Pour Left → Right  •  [F] Place"
			elif r_to_l:
				_hud_sub.text = "[LMB] Pour %s (Right → Left)  •  [F] Place" % PotionCatalog.get_potion_name(_held_r.top_color())
			else:
				_hud_sub.text = "[RMB / LMB] Pour %s (Left → Right)  •  [F] Place" % PotionCatalog.get_potion_name(_held_l.top_color())
		else:
			_prompt_panel.visible = false
		if Input.is_action_just_pressed("primary_action"):
			_pour_between_hands(true)
		elif Input.is_action_just_pressed("secondary_action"):
			_pour_between_hands(false)
		return

	_prompt_panel.visible = false
