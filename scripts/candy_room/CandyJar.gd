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
var _label_3d: Label3D
var _icon_sprite: Sprite3D
var _confetti: CPUParticles3D
var _collider: CollisionShape3D

var _lid_anim_t: float = -1.0
var _lid_rest_y: float = 0.54


func setup(idx: int) -> void:
	jar_index = idx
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

	# Crisp pixel candy icon badge on the front of the jar!
	_icon_sprite = Sprite3D.new()
	_icon_sprite.pixel_size = 0.0036
	_icon_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_icon_sprite.position = Vector3(0.0, 0.88, 0.0)
	_icon_sprite.visible = false
	add_child(_icon_sprite)

	# Compact gothic parchment label above jar
	_label_3d = Label3D.new()
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.font_size = 20
	_label_3d.outline_size = 7
	_label_3d.outline_modulate = Color(0.10, 0.05, 0.16)
	_label_3d.modulate = Color(0.95, 0.90, 0.80)
	_label_3d.pixel_size = 0.0028
	_label_3d.position = Vector3(0.0, 0.72, 0.0)
	_label_3d.text = "Empty Jar"
	add_child(_label_3d)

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
		_icon_sprite.visible = true
	var fmat := _fill_core.material_override as StandardMaterial3D
	if fmat:
		fmat.albedo_color = (info["color"] as Color).darkened(0.12)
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
	var b := Basis.from_euler(local_rot).scaled(Vector3.ONE * 0.82)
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
	_collider.disabled = carried or is_delivered
	_refresh_visuals()


func mark_delivered() -> void:
	is_delivered = true
	is_carried = false
	is_sealed = true
	_jar_visual.visible = false
	_lid_visual.visible = false
	_fill_core.visible = false
	_collider.disabled = true
	_refresh_visuals()


func set_hovered(hovered: bool) -> void:
	if not _glass_mat:
		return
	if is_sealed and not is_delivered:
		_glass_mat.emission_enabled = true
		_glass_mat.emission = Color(1.0, 0.82, 0.25)
		_glass_mat.emission_energy_multiplier = 0.55 if hovered else 0.22
	elif hovered:
		_glass_mat.emission_enabled = true
		_glass_mat.emission = Color(0.85, 0.92, 1.0)
		_glass_mat.emission_energy_multiplier = 0.35
	else:
		_glass_mat.emission_enabled = false


func _refresh_visuals() -> void:
	if assigned_type < 0:
		_label_3d.text = "Empty Jar"
		_label_3d.modulate = Color(0.92, 0.88, 0.82)
		_fill_core.visible = false
		return

	var info := CandyCatalog.get_by_index(assigned_type)
	var target := int(info.get("count", 140))
	var ratio := clampf(float(filled_count) / maxf(1.0, float(target)), 0.0, 1.0)

	if not is_carried and not is_delivered and filled_count > 6:
		_fill_core.visible = true
		var h_scale := maxf(0.05, ratio * 0.92)
		_fill_core.scale = Vector3(1.0, h_scale, 1.0)
		_fill_core.position.y = 0.04 + 0.22 * h_scale

	if is_delivered:
		_label_3d.text = "★ %s ★\nDELIVERED!" % info["name"]
		_label_3d.modulate = Color(0.55, 1.0, 0.65)
		_label_3d.position.y = 0.34
		_icon_sprite.position.y = 0.52
	elif is_carried:
		_label_3d.text = "(Carrying %s Jar)" % info["name"]
		_label_3d.modulate = Color(1.0, 0.86, 0.42)
	elif is_sealed:
		_label_3d.text = "★ %s FULL! ★\n[E] Carry to Window!" % info["name"]
		_label_3d.modulate = Color(1.0, 0.90, 0.28)
		_label_3d.position.y = 0.82
		_icon_sprite.position.y = 0.98
	else:
		_label_3d.text = "%s\n%d / %d" % [info["name"], filled_count, target]
		_label_3d.modulate = Color(0.98, 0.94, 0.86)
		_label_3d.position.y = 0.72
		_icon_sprite.position.y = 0.88


func _process(delta: float) -> void:
	if _lid_anim_t >= 0.0 and _lid_anim_t < 1.0:
		_lid_anim_t = minf(1.0, _lid_anim_t + delta * 3.4)
		var u := ease(_lid_anim_t, 0.35)
		_lid_visual.position.y = lerpf(_lid_rest_y + 0.42, _lid_rest_y, u)
		_lid_visual.rotation.y = (1.0 - u) * PI * 1.5
