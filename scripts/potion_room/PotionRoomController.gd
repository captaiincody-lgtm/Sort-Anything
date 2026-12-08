class_name PotionRoomController
extends Node3D

## Room 2: THE POTION PANTRY!
##  - Larger candlelit gothic apothecary hall (16.8m x 16.8m, 4.8m vaulted ceiling)!
##  - Walls lined with tall apothecary shelves of mixed layered vials + 2 double-sided "island" shelf aisles!
##  - 8 Giant Stylized Collector Vials (Heart, Serpent, Crescent, Spire, Sunburst, Chalice, Prism, Skull)!
##  - Un-mix layered potions by pouring matching top colors into flasks to PURIFY them (4 matching layers),
##    then dump purified vials into their matching Giant Stylized Collector Vessel to earn Moon Drops!
##  - Auto-equips Alice's Gothic Witch Dress on entry, and permanently unlocks it for her bedroom closet on completion!

signal exit_to_hallway_requested()

const POURS_PER_GIANT_VIAL := 4

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _hud_prompt: Label
var _hud_sub: Label
var _progress_lbl: Label
var _moondrops_lbl: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _vials: Array[PotionVial] = []
var _giant_vials: Array[GiantCollectorVial] = []
var _shelf_slots: Array[Vector3] = []
var _held_vial: PotionVial = null
var _held_viewmodel: Node3D
var _held_vm_layers: Array[MeshInstance3D] = []
var _last_hovered_vial: PotionVial = null

var _is_paused: bool = false
var _room_completed_triggered: bool = false


func _ready() -> void:
	SoundManager.play_music("potion_pantry")
	_setup_environment()
	_build_apothecary_architecture()
	_build_wall_and_island_shelves()
	_spawn_mixed_and_empty_vials()
	_build_giant_collector_vials()
	_setup_player()
	_setup_held_vial_viewmodel()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()
	_update_hud_counters()
	_show_toast("Welcome to the Potion Pantry! Pour matching top colors to purify vials, then fill the 8 Giant Vessels!", 4.6)


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.05, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.84, 0.76, 0.96)
	e.ambient_light_energy = 0.64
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

	# Floor & tall 4.8m vaulted ceiling
	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(17.2, 0.2, 17.2), Vector3(0.0, 4.9, 0.0), ceil_mat)

	# 4 Tall Stone & Timber Walls (x in [-8.4, 8.4], z in [-8.4, 8.4])
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4, -8.4), wall_mat)
	_make_static_box(Vector3(17.2, 5.0, 0.2), Vector3(0.0, 2.4,  8.4), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3(-8.4, 2.4, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 5.0, 17.2), Vector3( 8.4, 2.4, 0.0), wall_mat)

	# Mystical hanging wrought-iron lanterns illuminating every aisle!
	for lx in [-4.4, 0.0, 4.4]:
		for lz in [-4.8, 0.0, 4.8]:
			var lant := AssetHelper.instantiate_glb("res://assets/models/potions/apothecary_lantern.glb", Vector3(1.15, 1.15, 1.15))
			lant.position = Vector3(lx, 4.25, lz)
			add_child(lant)
			var ol := OmniLight3D.new()
			ol.position = Vector3(lx, 3.65, lz)
			ol.light_color = Color(0.95, 0.80, 1.0) if int(absf(lx + lz)) % 2 == 0 else Color(1.0, 0.86, 0.68)
			ol.light_energy = 1.65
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
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation_degrees.y = rot_y_deg
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.38, 2.52, 0.56)
	col.shape = bs
	col.position = Vector3(0.0, 1.26, 0.0)
	sb.add_child(col)
	sb.add_child(AssetHelper.instantiate_glb("res://assets/models/potions/apothecary_shelf.glb", Vector3.ONE))
	add_child(sb)

	# Register accessible vial slots along waist- & eye-height shelves (y = 0.81 and y = 1.41)!
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	for ty in [0.81, 1.41]:
		for sx in [-0.88, -0.44, 0.0, 0.44, 0.88]:
			if is_island:
				_shelf_slots.append(pos + basis * Vector3(sx, ty, -0.14))
				_shelf_slots.append(pos + basis * Vector3(sx, ty,  0.14))
			else:
				_shelf_slots.append(pos + basis * Vector3(sx, ty, 0.0))


func _build_wall_and_island_shelves() -> void:
	"""Walls lined with tall apothecary shelves PLUS 2 central aisles of double-sided island shelves!"""
	_shelf_slots.clear()

	# West Wall Shelves (4 bays lining the full wall!)
	for sz in [-4.5, -1.5, 1.5, 4.5]:
		_place_apothecary_shelf(Vector3(-7.95, 0.0, sz), 90.0, false)

	# East Wall Shelves (4 bays lining the full wall!)
	for sz in [-4.5, -1.5, 1.5, 4.5]:
		_place_apothecary_shelf(Vector3(7.95, 0.0, sz), -90.0, false)

	# TWO CENTRAL AISLES OF ISLAND SHELVES sticking out into the room!
	# West Island Aisle (x = -3.4, two connected double-sided bays at z = -0.8 and z = 2.4)
	_place_apothecary_shelf(Vector3(-3.4, 0.0, -0.8), 90.0, true)
	_place_apothecary_shelf(Vector3(-3.4, 0.0,  2.4), 90.0, true)

	# East Island Aisle (x = +3.4, two connected double-sided bays at z = -0.8 and z = 2.4)
	_place_apothecary_shelf(Vector3(3.4, 0.0, -0.8), -90.0, true)
	_place_apothecary_shelf(Vector3(3.4, 0.0,  2.4), -90.0, true)


func _spawn_mixed_and_empty_vials() -> void:
	"""Spawns 32 mixed layered vials (exact 4 purified sets x 8 colors = 128 layers) + 12 empty work vials
	spread organically across the wall shelves & island aisles! 100% mathematically solvable!"""
	_vials.clear()

	# Build exact pool of 128 layers (16 layers of each of the 8 potion colors!)
	var pool: Array[int] = []
	for p_type in range(PotionCatalog.POTIONS.size()):
		for _k in range(POURS_PER_GIANT_VIAL * PotionVial.MAX_LAYERS):
			pool.append(p_type)
	pool.shuffle()

	# Make sure no vial starts already accidentally purified so every vial is fun to un-mix!
	var mixed_lists: Array = []
	for vi in range(32):
		var arr: Array[int] = [pool[vi * 4], pool[vi * 4 + 1], pool[vi * 4 + 2], pool[vi * 4 + 3]]
		mixed_lists.append(arr)
	for vi in range(mixed_lists.size()):
		var a: Array = mixed_lists[vi]
		if a[0] == a[1] and a[1] == a[2] and a[2] == a[3]:
			var other: Array = mixed_lists[(vi + 1) % mixed_lists.size()]
			var tmp: int = a[3]
			a[3] = other[0]
			other[0] = tmp

	# Spread 32 mixed vials + 12 empty work vials cleanly across our shelf slots!
	var slots := _shelf_slots.duplicate()
	slots.shuffle()
	var slot_idx := 0

	for ml in mixed_lists:
		if slot_idx >= slots.size():
			break
		var v := PotionVial.new()
		v.setup(ml, slots[slot_idx])
		add_child(v)
		_vials.append(v)
		slot_idx += 1

	# 12 Empty Work Flasks placed conveniently across island & wall shelves for easy un-mixing!
	for _e in range(12):
		if slot_idx >= slots.size():
			break
		var ev := PotionVial.new()
		var empty_arr: Array[int] = []
		ev.setup(empty_arr, slots[slot_idx])
		add_child(ev)
		_vials.append(ev)
		slot_idx += 1


func _build_giant_collector_vials() -> void:
	"""Arranges all 8 Giant Stylized Collector Vials on grand dark-wood apothecary pedestals along the North gallery!"""
	_giant_vials.clear()
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.65)

	# Curved grand collector gallery across the North half of the room (easy walking access from every aisle!)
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
		# Dark wood alchemical pedestal
		_make_static_box(Vector3(0.92, 0.82, 0.92), Vector3(sp.x, 0.41, sp.z), dark_wood, deg_to_rad(ry))
		var gv := GiantCollectorVial.new()
		gv.setup(i, Vector3(sp.x, 0.82, sp.z), ry, POURS_PER_GIANT_VIAL)
		add_child(gv)
		_giant_vials.append(gv)

	# Glowing banner sign above the 8 Giant Collector Vessels!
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


var _floor_vial_spots: Array[Vector3] = []


func _spawn_scattered_floor_vials() -> void:
	"""Adds lived-in clusters of empty glass apothecary vials resting on the stone floor near shelves
	so walking across them makes a crisp glassy clink underfoot!"""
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
	_player.initial_outfit = "potion_witch" # Alice automatically dons her Gothic Witch Dress in the Potion Pantry!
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


func _setup_held_vial_viewmodel() -> void:
	_held_viewmodel = Node3D.new()
	_held_viewmodel.name = "HeldPotionVialViewmodel"
	_held_viewmodel.position = Vector3(0.24, -0.26, -0.46)
	_held_viewmodel.rotation_degrees = Vector3(10.0, -14.0, 8.0)
	_held_viewmodel.visible = false
	_player.camera.add_child(_held_viewmodel)

	var glass := AssetHelper.instantiate_glb("res://assets/models/potions/potion_vial.glb", Vector3(0.95, 0.95, 0.95))
	_held_viewmodel.add_child(glass)

	_held_vm_layers.clear()
	for i in range(PotionVial.MAX_LAYERS):
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.044
		cyl.bottom_radius = 0.044
		cyl.height = 0.049
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.12
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 0.85
		cyl.material = mat
		mi.mesh = cyl
		mi.position = Vector3(0.0, 0.044 + float(i) * 0.051, 0.0)
		mi.visible = false
		_held_viewmodel.add_child(mi)
		_held_vm_layers.append(mi)


func _refresh_held_viewmodel() -> void:
	if _held_vial == null:
		_held_viewmodel.visible = false
		for gv in _giant_vials:
			gv.set_match_highlight(false)
		return
	_held_viewmodel.visible = true
	for i in range(PotionVial.MAX_LAYERS):
		var mi := _held_vm_layers[i]
		if i < _held_vial.layers.size():
			var col := PotionCatalog.get_color(_held_vial.layers[i])
			var mat := mi.mesh.material as StandardMaterial3D
			mat.albedo_color = col
			mat.emission = col
			mi.visible = true
		else:
			mi.visible = false

	# Sparkle-highlight the matching Giant Collector Vial when holding a PURIFIED vial!
	var pure_type := _held_vial.top_color() if _held_vial.is_purified() else -1
	for gv in _giant_vials:
		gv.set_match_highlight(pure_type >= 0 and gv.potion_type == pure_type)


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


func _pick_up_vial(v: PotionVial) -> void:
	_held_vial = v
	_held_vial.set_held_state(true)
	_refresh_held_viewmodel()
	SoundManager.play_sfx("jar_clink", 1.18, -5.0)


func _place_held_vial_back(custom_pos: Vector3 = Vector3.INF) -> void:
	if _held_vial == null:
		return
	if custom_pos != Vector3.INF:
		_held_vial.global_position = custom_pos
	else:
		_held_vial.global_position = _held_vial.home_position
	_held_vial.set_held_state(false)
	_held_vial = null
	_refresh_held_viewmodel()
	SoundManager.play_sfx("jar_clink", 0.92, -6.0)


func _describe_vial(v: PotionVial) -> String:
	if v.is_empty():
		return "Empty Glass Vial (0/4)"
	if v.is_purified():
		return "★ Purified %s (4/4)" % PotionCatalog.get_name(v.top_color())
	return "%s Top (%d/4)" % [PotionCatalog.get_name(v.top_color()), v.layers.size()]


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _is_paused:
		return

	# Set held vial back onto its home shelf spot anytime with [F] or [RMB]!
	if _held_vial != null and (Input.is_action_just_pressed("drop_candy") or Input.is_action_just_pressed("secondary_action")):
		_place_held_vial_back()
		return

	if _last_hovered_vial and is_instance_valid(_last_hovered_vial):
		_last_hovered_vial.set_hovered(false)
		_last_hovered_vial = null

	var hit := _player.get_aim_ray(4.8)
	var col = hit.get("collider", null) if not hit.is_empty() else null
	if col == null:
		_prompt_panel.visible = false
		return

	if col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Potion Pantry Door"
		_hud_sub.text = "[E] Return to The Sorting Hallway"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("door_open", 0.96, -2.0)
			exit_to_hallway_requested.emit()
	elif col.has_meta("potion_vial"):
		var v: PotionVial = col.get_meta("potion_vial")
		_last_hovered_vial = v
		_prompt_panel.visible = true
		_hud_prompt.text = _describe_vial(v)
		if _held_vial == null:
			v.set_hovered(true, Color(1.0, 0.92, 0.56))
			_hud_sub.text = "[LMB / E] Pick Up Vial"
			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				_pick_up_vial(v)
		else:
			if v.can_receive_from(_held_vial):
				v.set_hovered(true, PotionCatalog.get_color(_held_vial.top_color()))
				_hud_sub.text = "[LMB / E] Pour %s Into Vial  •  [RMB / F] Return" % PotionCatalog.get_name(_held_vial.top_color())
				if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
					var poured := v.pour_from(_held_vial)
					if poured > 0:
						_refresh_held_viewmodel()
						SoundManager.play_sfx("potion_pour", randf_range(0.95, 1.12), -3.0)
						if v.is_purified():
							SoundManager.play_sfx("potion_purify", 1.0, -2.0)
							_show_toast("★ Purified %s! Pick it up and dump it into the matching Giant Vessel!" % PotionCatalog.get_name(v.top_color()), 3.0)
			else:
				v.set_hovered(true, Color(0.95, 0.32, 0.38))
				_hud_sub.text = "Top colors must match to pour!  •  [RMB / F] Return Held Vial"
	elif col.has_meta("giant_vial"):
		var gv: GiantCollectorVial = col.get_meta("giant_vial")
		var info := PotionCatalog.get_by_index(gv.potion_type)
		_prompt_panel.visible = true
		_hud_prompt.text = "%s (%s — %d/%d)" % [info["name"], info["shape_label"], gv.filled_count, gv.target_count]
		if gv.is_complete():
			_hud_sub.text = "★ Brimming & Complete! ★"
		elif _held_vial != null and _held_vial.is_purified() and _held_vial.top_color() == gv.potion_type:
			_hud_sub.text = "[LMB / E] Dump Purified %s! (+75 Moon Drops)" % info["name"]
			if Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact"):
				if gv.add_purified_potion():
					_held_vial.empty_all()
					_refresh_held_viewmodel()
					GameState.add_moon_drops(75)
					SoundManager.play_sfx("potion_pour", 0.85, -2.0)
					SoundManager.play_sfx("potion_purify", 1.12, -2.0)
					_update_hud_counters()
					if not _room_completed_triggered:
						_show_toast("+75 Moon Drops! %s (%d/%d)" % [info["name"], gv.filled_count, gv.target_count], 2.4)
		elif _held_vial != null and not _held_vial.is_purified():
			_hud_sub.text = "Purify a vial to 4 matching layers of %s first!" % info["name"]
		else:
			_hud_sub.text = "Needs Purified %s" % info["name"]
	else:
		_prompt_panel.visible = false
