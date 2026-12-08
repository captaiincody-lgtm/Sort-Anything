class_name CandyJar
extends StaticBody3D

## Clear glass apothecary Candy Jar!
## - Claims the first candy variety deposited into it
## - Candies physically fill up inside the glass cylinder from bottom to neck
## - When 100% full, a vintage brass/cork lid drops & seals onto the jar!
## - Sealed full jars can be picked up [E] and carried to the Left Delivery Window!

signal jar_sealed(jar: CandyJar, type_idx: int)

var jar_index: int = 0
var assigned_type: int = -1
var filled_count: int = 0
var is_sealed: bool = false
var is_carried: bool = false
var is_delivered: bool = false

var _jar_visual: Node3D
var _lid_visual: Node3D
var _fill_core: MeshInstance3D
var _glass_mat: StandardMaterial3D
var _label_sticker: Node3D
var _label_border_mesh: MeshInstance3D
var _icon_sprite: Sprite3D
var _confetti: CPUParticles3D
var _match_sparkles: CPUParticles3D
var _match_halo_mesh: MeshInstance3D
var _match_base_ring: MeshInstance3D
var _match_outline_mat: StandardMaterial3D
var _match_color: Color = Color(1.0, 0.88, 0.42)
var _collider: CollisionShape3D

var _world_labels: WorldLabelOverlay = null
var _label_id: int = -1
var _lid_anim_t: float = -1.0
var _lid_rest_y: float = 0.54
var _is_hovered: bool = false
var _is_matching_held: bool = false
var _sparkle_t: float = 0.0


func setup(idx: int, world_labels: WorldLabelOverlay = null) -> void:
	jar_index = idx
	_world_labels = world_labels
	collision_layer = 1 | 4
	collision_mask = 0
	set_meta("candy_jar", self)

	_collider = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.26
	cyl.height = 0.72
	_collider.shape = cyl
	_collider.position = Vector3(0.0, 0.36, 0.0)
	add_child(_collider)

	# Clear shiny glass apothecary jar from Blender!
	_jar_visual = AssetHelper.instantiate_glb("res://assets/models/props/candy_jar.glb", Vector3.ONE)
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.24)
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.roughness = 0.08
	_glass_mat.metallic = 0.06
	_glass_mat.rim_enabled = true
	_glass_mat.rim = 0.7
	_glass_mat.rim_tint = 0.4
	_glass_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_apply_glass_recursive(_jar_visual)
	add_child(_jar_visual)

	# Subtle colored core cylinder inside jar that rises gently with fill level so jars look lush & overflowing!
	_fill_core = MeshInstance3D.new()
	var fmesh := CylinderMesh.new()
	fmesh.top_radius = 0.145
	fmesh.bottom_radius = 0.145
	fmesh.height = 0.44
	fmesh.radial_segments = 12
	_fill_core.mesh = fmesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.55, 0.20)
	fmat.roughness = 0.55
	_fill_core.material_override = fmat
	_fill_core.position = Vector3(0.0, 0.04, 0.0)
	_fill_core.scale = Vector3(1.0, 0.01, 1.0)
	_fill_core.visible = false
	add_child(_fill_core)

	# Vintage Brass & Cork Lid (hidden until 100% full!)
	_lid_visual = AssetHelper.instantiate_glb("res://assets/models/props/jar_lid.glb", Vector3.ONE)
	_lid_visual.position = Vector3(0.0, _lid_rest_y + 0.4, 0.0)
	_lid_visual.visible = false
	add_child(_lid_visual)

	# Tactile vintage cream paper sticker label glued right onto the front of the glass jar!
	_label_sticker = Node3D.new()
	_label_sticker.name = "JarPaperLabel"
	_label_sticker.position = Vector3(0.0, 0.27, 0.212)
	_label_sticker.visible = false
	add_child(_label_sticker)

	# Accent pastel/kraft outer label trim
	_label_border_mesh = MeshInstance3D.new()
	var b_quad := BoxMesh.new()
	b_quad.size = Vector3(0.20, 0.165, 0.004)
	_label_border_mesh.mesh = b_quad
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(0.84, 0.62, 0.46)
	b_mat.roughness = 0.88
	_label_border_mesh.material_override = b_mat
	_label_border_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_label_sticker.add_child(_label_border_mesh)

	# Warm cream parchment label face
	var paper_mesh := MeshInstance3D.new()
	var p_quad := BoxMesh.new()
	p_quad.size = Vector3(0.182, 0.146, 0.005)
	paper_mesh.mesh = p_quad
	paper_mesh.position = Vector3(0.0, 0.0, 0.0015)
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.99, 0.96, 0.89)
	p_mat.roughness = 0.92
	paper_mesh.material_override = p_mat
	paper_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_label_sticker.add_child(paper_mesh)

	# Crisp pixel candy icon printed flat on the paper label (NOT a floating billboard!)
	_icon_sprite = Sprite3D.new()
	_icon_sprite.pixel_size = 0.0034
	_icon_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_icon_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_icon_sprite.position = Vector3(0.0, 0.0, 0.006)
	_icon_sprite.shaded = false
	_label_sticker.add_child(_icon_sprite)

	# Crisp un-pixelated 2D screen-space counter badge neatly above jar neck (clear of shelf above!)
	if _world_labels != null:
		_label_id = _world_labels.register_label(self, Vector3(0.0, 0.61, 0.22), "Empty", 11, Color(0.92, 0.88, 0.82), 5.6, true)

	# Bold color-coded glowing outline sleeve + base ring around jar when player holds matching candy!
	_match_outline_mat = StandardMaterial3D.new()
	_match_outline_mat.albedo_color = Color(1.0, 0.88, 0.42, 0.34)
	_match_outline_mat.emission_enabled = true
	_match_outline_mat.emission = Color(1.0, 0.88, 0.42)
	_match_outline_mat.emission_energy_multiplier = 2.4
	_match_outline_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_match_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_match_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT

	_match_halo_mesh = MeshInstance3D.new()
	_match_halo_mesh.name = "MatchHighlightSleeve"
	var hcyl := CylinderMesh.new()
	hcyl.top_radius = 0.255
	hcyl.bottom_radius = 0.255
	hcyl.height = 0.60
	hcyl.radial_segments = 16
	_match_halo_mesh.mesh = hcyl
	_match_halo_mesh.material_override = _match_outline_mat
	_match_halo_mesh.position = Vector3(0.0, 0.31, 0.0)
	_match_halo_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_match_halo_mesh.visible = false
	add_child(_match_halo_mesh)

	_match_base_ring = MeshInstance3D.new()
	_match_base_ring.name = "MatchBaseRing"
	var ring := TorusMesh.new()
	ring.inner_radius = 0.22
	ring.outer_radius = 0.275
	ring.rings = 20
	ring.ring_segments = 8
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.88, 0.42, 0.88)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.88, 0.42)
	rmat.emission_energy_multiplier = 2.8
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_match_base_ring.mesh = ring
	_match_base_ring.material_override = rmat
	_match_base_ring.position = Vector3(0.0, 0.025, 0.0)
	_match_base_ring.scale = Vector3(1.0, 0.35, 1.0)
	_match_base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_match_base_ring.visible = false
	add_child(_match_base_ring)

	# Bold color-coded twinkling glitter particles matching the candy's exact hotbar color!
	_match_sparkles = CPUParticles3D.new()
	_match_sparkles.name = "MatchSparkles"
	_match_sparkles.emitting = false
	_match_sparkles.one_shot = false
	_match_sparkles.amount = 26
	_match_sparkles.lifetime = 0.95
	_match_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_match_sparkles.emission_box_extents = Vector3(0.29, 0.34, 0.29)
	_match_sparkles.direction = Vector3(0.0, 1.0, 0.0)
	_match_sparkles.spread = 36.0
	_match_sparkles.initial_velocity_min = 0.22
	_match_sparkles.initial_velocity_max = 0.58
	_match_sparkles.gravity = Vector3(0.0, 0.10, 0.0)
	_match_sparkles.position = Vector3(0.0, 0.34, 0.04)
	var sm := BoxMesh.new()
	sm.size = Vector3(0.040, 0.040, 0.040)
	var smat := StandardMaterial3D.new()
	smat.vertex_color_use_as_albedo = true
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_match_sparkles.mesh = sm
	_set_match_color(Color(1.0, 0.86, 0.28))
	add_child(_match_sparkles)

	# Celebration sparkles when lid snaps shut!
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 36
	_confetti.lifetime = 1.4
	_confetti.explosiveness = 0.9
	_confetti.direction = Vector3(0.0, 1.0, 0.0)
	_confetti.spread = 48.0
	_confetti.initial_velocity_min = 2.0
	_confetti.initial_velocity_max = 3.8
	_confetti.gravity = Vector3(0.0, -5.8, 0.0)
	_confetti.position = Vector3(0.0, 0.58, 0.0)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.035, 0.035, 0.015)
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = pmat
	_confetti.mesh = pm
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.85, 0.22),
		Color(1.0, 0.45, 0.15),
		Color(0.75, 0.35, 1.0),
		Color(0.42, 1.0, 0.55),
	])
	_confetti.color_initial_ramp = grad
	add_child(_confetti)


func _set_match_color(col: Color) -> void:
	_match_color = col
	var bright := col.lightened(0.22)
	var crisp := col.lightened(0.68)
	if _match_sparkles:
		var sgrad := Gradient.new()
		sgrad.colors = PackedColorArray([crisp, bright, col])
		_match_sparkles.color_initial_ramp = sgrad
	if _match_outline_mat:
		_match_outline_mat.albedo_color = Color(bright.r, bright.g, bright.b, 0.36)
		_match_outline_mat.emission = bright
	if _match_base_ring and _match_base_ring.material_override is StandardMaterial3D:
		var rm := _match_base_ring.material_override as StandardMaterial3D
		rm.albedo_color = Color(bright.r, bright.g, bright.b, 0.90)
		rm.emission = bright


func _apply_glass_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = _glass_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_apply_glass_recursive(c)


func assign_type(type_idx: int) -> void:
	if assigned_type == type_idx:
		return
	assigned_type = type_idx
	var info := CandyCatalog.get_by_index(type_idx)
	if info.is_empty():
		return
	var ipath := CandyCatalog.get_icon_path(info["id"])
	if ResourceLoader.exists(ipath):
		_icon_sprite.texture = load(ipath)
	var ccol: Color = info["color"]
	_set_match_color(ccol)
	if _label_border_mesh and _label_border_mesh.material_override is StandardMaterial3D:
		(_label_border_mesh.material_override as StandardMaterial3D).albedo_color = ccol
	var fmat := _fill_core.material_override as StandardMaterial3D
	if fmat:
		fmat.albedo_color = ccol.darkened(0.12)
	_refresh_visuals()


func get_slot_world_transform(slot_idx: int, type_idx: int) -> Transform3D:
	"""Packs candies tightly inside the glass apothecary jar cylinder in a golden-angle spiral!"""
	var info := CandyCatalog.get_by_index(type_idx)
	var target: int = max(1, int(info.get("count", 140)))
	var progress := clampf(float(slot_idx) / float(target), 0.0, 0.98)

	# Spiral rings near outer glass wall so colorful candies are super visible through the glass!
	var golden := 2.3999632
	var ang := float(slot_idx) * golden
	var radial_band := 0.145 if (slot_idx % 3 != 0) else 0.065
	var r := radial_band * (0.90 if progress > 0.85 else 1.0)
	var y := 0.045 + progress * 0.415

	var local_pos := Vector3(cos(ang) * r, y, sin(ang) * r)
	var local_rot := Vector3(
		sin(float(slot_idx) * 2.1) * 0.45,
		ang + float(slot_idx) * 0.7,
		cos(float(slot_idx) * 1.9) * 0.45
	)
	var b := Basis.from_euler(local_rot).scaled(Vector3.ONE * 0.66)
	return global_transform * Transform3D(b, local_pos)


func register_candy_added(silent_restore: bool = false) -> void:
	filled_count += 1
	var info := CandyCatalog.get_by_index(assigned_type)
	var target := int(info.get("count", 140))
	if not is_sealed and filled_count >= target:
		is_sealed = true
		_lid_visual.visible = true
		if silent_restore:
			_lid_visual.position.y = _lid_rest_y
		else:
			_lid_anim_t = 0.0
			_lid_visual.position.y = _lid_rest_y + 0.42
			_confetti.restart()
			_confetti.emitting = true
			SoundManager.play_sfx("lid_pop", 1.0, -1.0)
			jar_sealed.emit(self, assigned_type)
	_refresh_visuals()


func set_carried(carried: bool) -> void:
	is_carried = carried
	_jar_visual.visible = not carried and not is_delivered
	_lid_visual.visible = is_sealed and not carried and not is_delivered
	_fill_core.visible = (filled_count > 6) and not carried and not is_delivered
	if _label_sticker:
		_label_sticker.visible = (assigned_type >= 0) and not carried and not is_delivered
	_collider.disabled = carried or is_delivered
	_refresh_visuals()


func mark_delivered() -> void:
	is_delivered = true
	is_carried = false
	is_sealed = true
	_jar_visual.visible = false
	_lid_visual.visible = false
	_fill_core.visible = false
	if _label_sticker:
		_label_sticker.visible = false
	_collider.disabled = true
	_refresh_visuals()


func set_hovered(hovered: bool) -> void:
	_is_hovered = hovered
	_apply_glass_glow()


func set_matching_highlight(active: bool) -> void:
	var should_sparkle := active and assigned_type >= 0 and not is_sealed and not is_carried and not is_delivered
	_is_matching_held = should_sparkle
	if _match_sparkles:
		_match_sparkles.emitting = should_sparkle
	if _match_halo_mesh:
		_match_halo_mesh.visible = should_sparkle
	if _match_base_ring:
		_match_base_ring.visible = should_sparkle
	_apply_glass_glow()


func _apply_glass_glow() -> void:
	if not _glass_mat:
		return
	if is_sealed and not is_delivered:
		_glass_mat.emission_enabled = true
		_glass_mat.emission = Color(1.0, 0.82, 0.25)
		_glass_mat.emission_energy_multiplier = 0.65 if _is_hovered else 0.28
	elif _is_matching_held:
		var pulse := 0.5 + 0.5 * sin(_sparkle_t * 5.6)
		_glass_mat.emission_enabled = true
		_glass_mat.emission = _match_color.lightened(0.20)
		_glass_mat.emission_energy_multiplier = 0.55 + 0.45 * pulse
		if _match_outline_mat:
			_match_outline_mat.albedo_color.a = 0.26 + 0.20 * pulse
			_match_outline_mat.emission_energy_multiplier = 1.8 + 1.4 * pulse
		if _match_base_ring:
			var sc := 1.0 + 0.08 * pulse
			_match_base_ring.scale = Vector3(sc, 0.35, sc)
	elif _is_hovered:
		_glass_mat.emission_enabled = true
		_glass_mat.emission = Color(0.85, 0.92, 1.0)
		_glass_mat.emission_energy_multiplier = 0.42
	else:
		_glass_mat.emission_enabled = false


func _refresh_visuals() -> void:
	if _label_sticker:
		_label_sticker.visible = (assigned_type >= 0) and not is_carried and not is_delivered

	if assigned_type < 0:
		_fill_core.visible = false
		if _world_labels != null and _label_id >= 0:
			if is_carried or is_delivered:
				_world_labels.update_label(_label_id, "", Color(-1, -1, -1), false)
			else:
				_world_labels.update_label(_label_id, "Empty", Color(0.90, 0.86, 0.82), true)
		return

	var info := CandyCatalog.get_by_index(assigned_type)
	var target := int(info.get("count", 140))
	var ratio := clampf(float(filled_count) / maxf(1.0, float(target)), 0.0, 1.0)

	if not is_carried and not is_delivered and filled_count > 6:
		_fill_core.visible = true
		var h_scale := maxf(0.05, ratio * 0.92)
		_fill_core.scale = Vector3(1.0, h_scale, 1.0)
		_fill_core.position.y = 0.04 + 0.22 * h_scale

	if _world_labels != null and _label_id >= 0:
		if is_delivered:
			_world_labels.update_label(_label_id, "★ DELIVERED ★", Color(0.55, 1.0, 0.65), true)
		elif is_carried:
			_world_labels.update_label(_label_id, "", Color(-1, -1, -1), false)
		elif is_sealed:
			_world_labels.update_label(_label_id, "★ FULL! [E] ★", Color(1.0, 0.90, 0.28), true)
		else:
			_world_labels.update_label(_label_id, "%d / %d" % [filled_count, target], Color(0.98, 0.95, 0.88), true)

	if is_sealed or is_carried or is_delivered:
		set_matching_highlight(false)


func _process(delta: float) -> void:
	if _is_matching_held:
		_sparkle_t += delta
		_apply_glass_glow()
	if _lid_anim_t >= 0.0 and _lid_anim_t < 1.0:
		_lid_anim_t = minf(1.0, _lid_anim_t + delta * 3.4)
		var u := ease(_lid_anim_t, 0.35)
		_lid_visual.position.y = lerpf(_lid_rest_y + 0.42, _lid_rest_y, u)
		_lid_visual.rotation.y = (1.0 - u) * PI * 1.5
