class_name PotionVial
extends StaticBody3D

## Interactive 3D Layered Glass Apothecary Potion Vial!
## Supports all 5 sculpted glass silhouettes (2, 3, 4, 5, or 6 doses),
## displays a crisp dose indicator right above the cork up close,
## allows cross-vial pouring between ANY shapes, and glows softly when it's a valid pour destination!

const MAX_LAYERS := 6 # Upper bound across all 5 vial shapes (each instance uses max_layers = 2..6!)

var shape_idx: int = 2
var shape_id: String = "cylinder"
var shape_name: String = "Apothecary Tube"
var max_layers: int = 4
var layers: Array[int] = [] # Bottom -> Top potion type indices (0..7)
var home_position: Vector3 = Vector3.ZERO
var is_held: bool = false

var _layer_meshes: Array[MeshInstance3D] = []
var _purified_particles: CPUParticles3D
var _hover_ring: MeshInstance3D
var _hint_ring: MeshInstance3D
var _dose_label: Label3D
var _visual_root: Node3D


func setup(initial_layers: Array[int], world_pos: Vector3, p_shape_idx: int = 2) -> void:
	shape_idx = clampi(p_shape_idx, 0, PotionCatalog.VIAL_SHAPES.size() - 1)
	var sdef := PotionCatalog.get_shape_def(shape_idx)
	shape_id = str(sdef["id"])
	shape_name = str(sdef["name"])
	max_layers = int(sdef["capacity"])

	position = world_pos
	home_position = world_pos
	collision_layer = 4
	collision_mask = 0
	set_meta("potion_vial", self)
	set_meta("footstep_surface", "vial")

	var col_h: float = float(sdef["col_h"])
	var col_r: float = float(sdef["col_r"])
	var col := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = col_r
	cap.height = col_h
	col.shape = cap
	col.position = Vector3(0.0, col_h * 0.5, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var glb_path: String = str(sdef["glb"])
	if not ResourceLoader.exists(glb_path):
		glb_path = "res://assets/models/potions/potion_vial.glb"
	var glass := AssetHelper.instantiate_glb(glb_path, Vector3.ONE)
	_visual_root.add_child(glass)

	# Shape-accurate stacked glowing liquid bands inside the clear glass vial!
	_layer_meshes.clear()
	var ly_arr: Array = sdef["layer_y"]
	var lr_arr: Array = sdef["layer_r"]
	var lh: float = float(sdef["layer_h"])
	var rsegs: int = int(sdef.get("radial_segs", 16))
	var taper: float = float(sdef.get("taper", 1.0))
	var rot_y_deg: float = float(sdef.get("rot_y_deg", 0.0))
	for i in range(max_layers):
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		var r: float = float(lr_arr[mini(i, lr_arr.size() - 1)])
		cyl.bottom_radius = r
		cyl.top_radius = r * taper
		cyl.height = lh
		cyl.radial_segments = rsegs
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.12
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 0.78
		cyl.material = mat
		mi.mesh = cyl
		mi.position = Vector3(0.0, float(ly_arr[mini(i, ly_arr.size() - 1)]), 0.0)
		mi.rotation_degrees.y = rot_y_deg
		mi.visible = false
		_visual_root.add_child(mi)
		_layer_meshes.append(mi)

	# Shimmering sparkle burst when purified (full of 1 single color!)
	_purified_particles = CPUParticles3D.new()
	_purified_particles.position = Vector3(0.0, col_h * 0.72, 0.0)
	_purified_particles.amount = 10
	_purified_particles.lifetime = 0.9
	_purified_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_purified_particles.emission_sphere_radius = 0.065
	_purified_particles.direction = Vector3(0.0, 1.0, 0.0)
	_purified_particles.spread = 36.0
	_purified_particles.gravity = Vector3(0.0, 0.32, 0.0)
	_purified_particles.initial_velocity_min = 0.10
	_purified_particles.initial_velocity_max = 0.24
	var spm := SphereMesh.new()
	spm.radius = 0.010
	spm.radial_segments = 6
	spm.rings = 4
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.albedo_color = Color.WHITE
	spm.material = spmat
	_purified_particles.mesh = spm
	_purified_particles.emitting = false
	_visual_root.add_child(_purified_particles)

	# Crisp Aim Hover Ring at base
	_hover_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.062
	tm.outer_radius = 0.084
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.88, 0.55)
	tm.material = rmat
	_hover_ring.mesh = tm
	_hover_ring.position = Vector3(0.0, 0.014, 0.0)
	_hover_ring.visible = false
	_visual_root.add_child(_hover_ring)

	# Subtle Matching-Destination Hint Ring (lights up softly on compatible vials while holding a vial!)
	_hint_ring = MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.056
	hm.outer_radius = 0.072
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color(0.42, 0.96, 0.64, 0.85)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.material = hmat
	_hint_ring.mesh = hm
	_hint_ring.position = Vector3(0.0, 0.010, 0.0)
	_hint_ring.visible = false
	_visual_root.add_child(_hint_ring)

	# QOL Dose Capacity Indicator right above the cork (cleanly visible at close inspection range <= 3.0m!)
	_dose_label = Label3D.new()
	_dose_label.position = Vector3(0.0, float(sdef["badge_y"]), 0.0)
	_dose_label.font_size = 18
	_dose_label.pixel_size = 0.0022
	_dose_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dose_label.modulate = Color(1.0, 0.94, 0.80)
	_dose_label.outline_modulate = Color(0.14, 0.07, 0.04)
	_dose_label.outline_size = 6
	_dose_label.shaded = false
	_dose_label.visibility_range_end = 3.2
	_dose_label.visibility_range_end_margin = 0.6
	_visual_root.add_child(_dose_label)

	layers.clear()
	for i in range(mini(initial_layers.size(), max_layers)):
		layers.append(initial_layers[i])
	refresh_visuals()


func is_empty() -> bool:
	return layers.is_empty()


func is_full() -> bool:
	return layers.size() >= max_layers


func free_space() -> int:
	return maxi(0, max_layers - layers.size())


func top_color() -> int:
	return layers[layers.size() - 1] if not layers.is_empty() else -1


func top_run_count() -> int:
	if layers.is_empty():
		return 0
	var c := top_color()
	var n := 0
	for i in range(layers.size() - 1, -1, -1):
		if layers[i] == c:
			n += 1
		else:
			break
	return n


func is_single_color() -> bool:
	if layers.is_empty():
		return false
	var first := layers[0]
	for t in layers:
		if t != first:
			return false
	return true


func is_purified() -> bool:
	return layers.size() >= max_layers and is_single_color()


func can_receive_from(src: PotionVial) -> bool:
	if src == null or src == self or src.is_empty() or is_full():
		return false
	if is_empty():
		return true
	return top_color() == src.top_color()


func preview_pour_count(src: PotionVial) -> int:
	if not can_receive_from(src):
		return 0
	return mini(src.top_run_count(), free_space())


func pour_from(src: PotionVial) -> int:
	if not can_receive_from(src):
		return 0
	var c := src.top_color()
	var poured := 0
	while not src.is_empty() and src.top_color() == c and not is_full():
		src.layers.pop_back()
		layers.append(c)
		poured += 1
	src.refresh_visuals()
	refresh_visuals()
	return poured


func empty_all() -> void:
	layers.clear()
	refresh_visuals()


func set_hovered(active: bool, ring_color: Color = Color(1.0, 0.90, 0.58)) -> void:
	if _hover_ring:
		_hover_ring.visible = active
		if active and _hover_ring.mesh and _hover_ring.mesh.material is StandardMaterial3D:
			(_hover_ring.mesh.material as StandardMaterial3D).albedo_color = ring_color


func set_valid_target_hint(active: bool, hint_color: Color = Color(0.45, 0.98, 0.66, 0.85)) -> void:
	if _hint_ring:
		_hint_ring.visible = active and not is_held
		if active and _hint_ring.mesh and _hint_ring.mesh.material is StandardMaterial3D:
			(_hint_ring.mesh.material as StandardMaterial3D).albedo_color = hint_color


func set_held_state(held: bool) -> void:
	is_held = held
	visible = not held
	collision_layer = 0 if held else 4
	if held:
		set_hovered(false)
		set_valid_target_hint(false)


func format_dose_pips() -> String:
	var s := ""
	for i in range(max_layers):
		s += "●" if i < layers.size() else "○"
	return s


func refresh_visuals() -> void:
	var pure := is_purified()
	for i in range(max_layers):
		var mi := _layer_meshes[i]
		if i < layers.size():
			var col := PotionCatalog.get_color(layers[i])
			var mat := mi.mesh.material as StandardMaterial3D
			mat.albedo_color = col
			mat.emission = col
			mat.emission_energy_multiplier = 1.25 if pure else 0.78
			mi.visible = true
		else:
			mi.visible = false

	if _dose_label:
		if pure:
			_dose_label.text = "★ %d/%d" % [layers.size(), max_layers]
			_dose_label.modulate = PotionCatalog.get_color(layers[0]).lerp(Color.WHITE, 0.45)
		elif is_empty():
			_dose_label.text = "0/%d" % max_layers
			_dose_label.modulate = Color(0.84, 0.80, 0.74, 0.85)
		else:
			_dose_label.text = "%d/%d" % [layers.size(), max_layers]
			_dose_label.modulate = Color(1.0, 0.94, 0.80)

	if _purified_particles:
		_purified_particles.emitting = pure
		if pure:
			var pcol := PotionCatalog.get_color(layers[0]).lerp(Color.WHITE, 0.35)
			(_purified_particles.mesh.material as StandardMaterial3D).albedo_color = pcol
