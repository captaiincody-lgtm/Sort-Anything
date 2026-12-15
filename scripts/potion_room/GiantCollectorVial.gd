class_name GiantCollectorVial
extends StaticBody3D

## Giant Stylized Apothecary Collector Vessel (Heart, Serpent, Crescent, Spire, Sunburst, Chalice, Prism, Skull)!
## Starts EMPTY & unclaimed: the first purified potion poured in claims the vessel for that color
## (just like the Candy Jars!). After that it only accepts its claimed color, rises with glowing
## arcane liquid, and sparkles whenever Alice holds a matching purified vial!

const UNASSIGNED_COLOR := Color(0.82, 0.78, 0.92)

var potion_type: int = -1 # -1 = unclaimed; set by the first purified potion poured in
var shape_idx: int = 0 # which ornate vessel model this pedestal uses (cosmetic only)
var filled_count: int = 0
var target_count: int = 4

var _fill_mesh: MeshInstance3D
var _glow_ring: MeshInstance3D
var _sparkle_particles: CPUParticles3D
var _label_3d: Label3D
var _fill_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _sparkle_mat: StandardMaterial3D
var _highlight_active: bool = false


func setup(p_shape_idx: int, world_pos: Vector3, rot_y_deg: float = 0.0, target: int = 4) -> void:
	shape_idx = p_shape_idx
	potion_type = -1
	target_count = target
	position = world_pos
	rotation_degrees.y = rot_y_deg
	collision_layer = 1 | 4
	set_meta("giant_vial", self)

	var info := PotionCatalog.get_by_index(p_shape_idx)
	var pcol := UNASSIGNED_COLOR

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.34
	cyl.height = 1.08
	col.shape = cyl
	col.position = Vector3(0.0, 0.54, 0.0)
	add_child(col)

	# Ornate uniquely shaped Giant Stylized Glass Vessel!
	var vessel := AssetHelper.instantiate_glb(str(info["vial_glb"]), Vector3(1.18, 1.18, 1.18))
	add_child(vessel)

	# Glowing interior rising liquid core
	_fill_mesh = MeshInstance3D.new()
	var fcyl := CylinderMesh.new()
	fcyl.top_radius = 0.165
	fcyl.bottom_radius = 0.145
	fcyl.height = 0.56
	_fill_mat = StandardMaterial3D.new()
	_fill_mat.albedo_color = pcol
	_fill_mat.emission_enabled = true
	_fill_mat.emission = pcol
	_fill_mat.emission_energy_multiplier = 1.35
	_fill_mat.roughness = 0.12
	fcyl.material = _fill_mat
	_fill_mesh.mesh = fcyl
	_fill_mesh.position = Vector3(0.0, 0.14, 0.0)
	_fill_mesh.visible = false
	add_child(_fill_mesh)

	# Color-coded glowing highlight ring at pedestal base (pulses when holding a matching purified vial!)
	_glow_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.36
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = pcol.lerp(Color.WHITE, 0.25)
	tm.material = _ring_mat
	_glow_ring.mesh = tm
	_glow_ring.position = Vector3(0.0, 0.025, 0.0)
	_glow_ring.visible = false
	add_child(_glow_ring)

	# Matching color glitter sparkles!
	_sparkle_particles = CPUParticles3D.new()
	_sparkle_particles.position = Vector3(0.0, 0.55, 0.0)
	_sparkle_particles.amount = 24
	_sparkle_particles.lifetime = 1.15
	_sparkle_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkle_particles.emission_sphere_radius = 0.30
	_sparkle_particles.direction = Vector3(0.0, 1.0, 0.0)
	_sparkle_particles.spread = 48.0
	_sparkle_particles.gravity = Vector3(0.0, 0.28, 0.0)
	_sparkle_particles.initial_velocity_min = 0.22
	_sparkle_particles.initial_velocity_max = 0.55
	var sm := SphereMesh.new()
	sm.radius = 0.018
	sm.radial_segments = 6
	sm.rings = 4
	_sparkle_mat = StandardMaterial3D.new()
	_sparkle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sparkle_mat.albedo_color = pcol.lerp(Color.WHITE, 0.30)
	sm.material = _sparkle_mat
	_sparkle_particles.mesh = sm
	_sparkle_particles.emitting = false
	add_child(_sparkle_particles)

	# Crisp floating potion name & progress counter right above the vessel!
	_label_3d = Label3D.new()
	_label_3d.position = Vector3(0.0, 1.14, 0.0)
	_label_3d.font_size = 20
	_label_3d.pixel_size = 0.0036
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.modulate = pcol.lerp(Color.WHITE, 0.45)
	_label_3d.outline_modulate = Color(0.08, 0.04, 0.14)
	_label_3d.outline_size = 6
	_label_3d.shaded = false
	add_child(_label_3d)

	_refresh_visuals()


func is_complete() -> bool:
	return filled_count >= target_count


func is_assigned() -> bool:
	return potion_type >= 0


func assign_type(p_type: int) -> void:
	"""Claims this vessel for a potion color and recolors its liquid, ring, sparkles & label."""
	if potion_type == p_type:
		return
	potion_type = p_type
	var pcol := PotionCatalog.get_color(p_type) if p_type >= 0 else UNASSIGNED_COLOR
	_fill_mat.albedo_color = pcol
	_fill_mat.emission = pcol
	_ring_mat.albedo_color = pcol.lerp(Color.WHITE, 0.25)
	_sparkle_mat.albedo_color = pcol.lerp(Color.WHITE, 0.30)
	_label_3d.modulate = pcol.lerp(Color.WHITE, 0.45)
	_refresh_visuals()


func add_purified_potion(doses: int = 4) -> int:
	if is_complete() or doses <= 0 or potion_type < 0:
		return 0
	var added := mini(doses, target_count - filled_count)
	filled_count += added
	_refresh_visuals()
	return added


func set_match_highlight(active: bool) -> void:
	_highlight_active = active and not is_complete()
	if _glow_ring:
		_glow_ring.visible = _highlight_active
	if _sparkle_particles:
		_sparkle_particles.emitting = _highlight_active or is_complete()


func _process(delta: float) -> void:
	if _highlight_active and _glow_ring:
		var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.12
		_glow_ring.scale = Vector3(pulse, 1.0, pulse)
		_glow_ring.rotation.y += delta * 1.8


func _refresh_visuals() -> void:
	if potion_type < 0:
		_label_3d.text = "Empty Vessel\nPour any purified potion!"
		_fill_mesh.visible = false
		if _sparkle_particles:
			_sparkle_particles.emitting = _highlight_active
		return
	var info := PotionCatalog.get_by_index(potion_type)
	if is_complete():
		_label_3d.text = "★ %s ★\nCOMPLETE!" % info["name"]
	else:
		_label_3d.text = "%s\n%d / %d doses" % [info["name"], filled_count, target_count]

	if filled_count > 0:
		var frac := clampf(float(filled_count) / float(target_count), 0.12, 1.0)
		_fill_mesh.visible = true
		_fill_mesh.scale = Vector3(1.0, frac, 1.0)
		_fill_mesh.position.y = 0.12 + 0.28 * frac
	else:
		_fill_mesh.visible = false
	if _sparkle_particles:
		_sparkle_particles.emitting = _highlight_active or is_complete()
