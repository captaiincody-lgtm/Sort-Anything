class_name PotionVial
extends StaticBody3D

## Interactive 3D Layered Glass Apothecary Potion Vial (holds 0..4 glowing liquid layers).
## Pour matching top colors together to purify a vial (4 matching layers = PURIFIED!),
## then dump purified vials into their matching Giant Stylized Collector Vial!

const MAX_LAYERS := 4

var layers: Array[int] = [] # Bottom -> Top potion type indices (0..7)
var home_position: Vector3 = Vector3.ZERO
var is_held: bool = false

var _layer_meshes: Array[MeshInstance3D] = []
var _purified_particles: CPUParticles3D
var _hover_ring: MeshInstance3D
var _visual_root: Node3D


func setup(initial_layers: Array[int], world_pos: Vector3) -> void:
	position = world_pos
	home_position = world_pos
	collision_layer = 4
	collision_mask = 0
	set_meta("potion_vial", self)
	set_meta("footstep_surface", "vial")

	var col := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.085
	cap.height = 0.38
	col.shape = cap
	col.position = Vector3(0.0, 0.19, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var glass := AssetHelper.instantiate_glb("res://assets/models/potions/potion_vial.glb", Vector3.ONE)
	_visual_root.add_child(glass)

	# 4 stacked glowing liquid bands inside the clear glass vial!
	_layer_meshes.clear()
	for i in range(MAX_LAYERS):
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.047
		cyl.bottom_radius = 0.047
		cyl.height = 0.052
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.12
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 0.72
		cyl.material = mat
		mi.mesh = cyl
		mi.position = Vector3(0.0, 0.046 + float(i) * 0.054, 0.0)
		mi.visible = false
		_visual_root.add_child(mi)
		_layer_meshes.append(mi)

	# Shimmering sparkle burst when purified (4 identical layers!)
	_purified_particles = CPUParticles3D.new()
	_purified_particles.position = Vector3(0.0, 0.24, 0.0)
	_purified_particles.amount = 14
	_purified_particles.lifetime = 0.9
	_purified_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_purified_particles.emission_sphere_radius = 0.07
	_purified_particles.direction = Vector3(0.0, 1.0, 0.0)
	_purified_particles.spread = 38.0
	_purified_particles.gravity = Vector3(0.0, 0.35, 0.0)
	_purified_particles.initial_velocity_min = 0.12
	_purified_particles.initial_velocity_max = 0.28
	var spm := SphereMesh.new()
	spm.radius = 0.011
	spm.radial_segments = 6
	spm.rings = 4
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.albedo_color = Color.WHITE
	spm.material = spmat
	_purified_particles.mesh = spm
	_purified_particles.emitting = false
	_visual_root.add_child(_purified_particles)

	# Soft glowing aim ring at base
	_hover_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.058
	tm.outer_radius = 0.078
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.88, 0.55)
	tm.material = rmat
	_hover_ring.mesh = tm
	_hover_ring.position = Vector3(0.0, 0.014, 0.0)
	_hover_ring.visible = false
	_visual_root.add_child(_hover_ring)

	layers = initial_layers.duplicate()
	refresh_visuals()


func is_empty() -> bool:
	return layers.is_empty()


func is_full() -> bool:
	return layers.size() >= MAX_LAYERS


func top_color() -> int:
	return layers[layers.size() - 1] if not layers.is_empty() else -1


func is_purified() -> bool:
	if layers.size() < MAX_LAYERS:
		return false
	var first := layers[0]
	for t in layers:
		if t != first:
			return false
	return true


func can_receive_from(src: PotionVial) -> bool:
	if src == null or src == self or src.is_empty() or is_full():
		return false
	if is_empty():
		return true
	return top_color() == src.top_color()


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


func set_held_state(held: bool) -> void:
	is_held = held
	visible = not held
	collision_layer = 0 if held else 4
	if held:
		set_hovered(false)


func refresh_visuals() -> void:
	for i in range(MAX_LAYERS):
		var mi := _layer_meshes[i]
		if i < layers.size():
			var col := PotionCatalog.get_color(layers[i])
			var mat := mi.mesh.material as StandardMaterial3D
			mat.albedo_color = col
			mat.emission = col
			mat.emission_energy_multiplier = 1.15 if is_purified() else 0.72
			mi.visible = true
		else:
			mi.visible = false

	var pure := is_purified()
	if _purified_particles:
		_purified_particles.emitting = pure
		if pure:
			var pcol := PotionCatalog.get_color(layers[0]).lerp(Color.WHITE, 0.35)
			(_purified_particles.mesh.material as StandardMaterial3D).albedo_color = pcol
