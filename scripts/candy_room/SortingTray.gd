class_name SortingTray
extends StaticBody3D

## Interactive wooden sorting tray that claims a candy variety on first drop,
## stacks candies neatly layer-by-layer, displays a 3D pixel icon & counter,
## and celebrates with confetti sparkles when a variety is 100% complete!

signal set_completed(tray: SortingTray, type_idx: int)

var tray_index: int = 0
var assigned_type: int = -1
var stacked_count: int = 0
var is_completed: bool = false

var _tray_visual: Node3D
var _label_3d: Label3D
var _icon_sprite: Sprite3D
var _glow_mesh: MeshInstance3D
var _confetti: CPUParticles3D
var _tray_surface_y: float = 0.044


func setup(idx: int) -> void:
	tray_index = idx
	collision_layer = 1 | 4 # World + Interactable layer
	collision_mask = 0
	set_meta("sorting_tray", self)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.16, 0.36, 0.92)
	col.shape = box
	col.position = Vector3(0.0, 0.16, 0.0)
	add_child(col)

	_tray_visual = AssetHelper.instantiate_glb("res://assets/models/props/sorting_tray.glb", Vector3.ONE)
	add_child(_tray_visual)

	# Subtle highlight border pad inside tray
	_glow_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.04, 0.80)
	_glow_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.65, 0.14)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.35)
	mat.emission_energy_multiplier = 0.25
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mesh.material_override = mat
	_glow_mesh.position = Vector3(0.0, 0.043, 0.0)
	add_child(_glow_mesh)

	# Floating 3D candy pixel icon above the back edge of the tray
	_icon_sprite = Sprite3D.new()
	_icon_sprite.pixel_size = 0.0052
	_icon_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_icon_sprite.position = Vector3(0.0, 0.66, -0.34)
	_icon_sprite.visible = false
	add_child(_icon_sprite)

	# Crisp 3D Label showing candy name & stack count
	_label_3d = Label3D.new()
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.font_size = 26
	_label_3d.outline_size = 8
	_label_3d.outline_modulate = Color(0.14, 0.06, 0.20)
	_label_3d.modulate = Color(1.0, 0.96, 0.86)
	_label_3d.pixel_size = 0.0034
	_label_3d.position = Vector3(0.0, 0.44, -0.34)
	_label_3d.text = "Empty Tray\nClick to start pile!"
	add_child(_label_3d)

	# Celebration confetti burst particles!
	_confetti = CPUParticles3D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 48
	_confetti.lifetime = 1.6
	_confetti.explosiveness = 0.92
	_confetti.direction = Vector3(0.0, 1.0, 0.0)
	_confetti.spread = 52.0
	_confetti.initial_velocity_min = 2.6
	_confetti.initial_velocity_max = 4.8
	_confetti.gravity = Vector3(0.0, -6.5, 0.0)
	_confetti.position = Vector3(0.0, 0.35, 0.0)
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.045, 0.045, 0.015)
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmesh.material = pmat
	_confetti.mesh = pmesh
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.28, 0.62),
		Color(1.0, 0.86, 0.22),
		Color(0.28, 0.95, 0.98),
		Color(0.45, 1.0, 0.38),
	])
	_confetti.color_initial_ramp = grad
	add_child(_confetti)


func assign_type(type_idx: int) -> void:
	if assigned_type == type_idx:
		return
	assigned_type = type_idx
	var info := CandyCatalog.get_by_index(type_idx)
	if info.is_empty():
		return
	var icon_path := CandyCatalog.get_icon_path(info["id"])
	if ResourceLoader.exists(icon_path):
		_icon_sprite.texture = load(icon_path)
		_icon_sprite.visible = true
	var mat := _glow_mesh.material_override as StandardMaterial3D
	if mat:
		var c: Color = info["color"]
		mat.albedo_color = Color(c.r, c.g, c.b, 0.22)
		mat.emission = c
		mat.emission_energy_multiplier = 0.55
	_refresh_label()


func get_slot_world_transform(slot_idx: int, type_idx: int) -> Transform3D:
	var info := CandyCatalog.get_by_index(type_idx)
	var cols: int = max(1, int(info.get("cols", 5)))
	var rows: int = max(1, int(info.get("rows", 4)))
	var dx: float = float(info.get("dx", 0.14))
	var dz: float = float(info.get("dz", 0.12))
	var dy: float = float(info.get("dy", 0.038))

	var per_layer := cols * rows
	var layer := slot_idx / per_layer
	var rem := slot_idx % per_layer
	var r := rem / cols
	var c := rem % cols

	# Gentle cozy pyramid taper on higher layers for extra visual delight, while keeping plenty of room
	var x := (float(c) - (float(cols) - 1.0) * 0.5) * dx
	var z := (float(r) - (float(rows) - 1.0) * 0.5) * dz
	# Slight brick-style micro-shift on alternating layers makes stacked candy look extra neat & realistic!
	if layer % 2 == 1:
		x += dx * 0.06
		z -= dz * 0.05
	var y := _tray_surface_y + float(layer) * dy

	# Crisp tiny organic yaw so stacks look lovingly hand-arranged instead of robotic
	var micro_yaw := sin(float(slot_idx) * 1.7) * 0.045
	var local_basis := Basis(Vector3.UP, micro_yaw)
	var local_xform := Transform3D(local_basis, Vector3(x, y, z))
	return global_transform * local_xform


func register_stacked_candy() -> void:
	stacked_count += 1
	_refresh_label()
	var info := CandyCatalog.get_by_index(assigned_type)
	var target := int(info.get("count", 140))
	if not is_completed and stacked_count >= target:
		is_completed = true
		_celebrate_complete()
		set_completed.emit(self, assigned_type)


func _celebrate_complete() -> void:
	_confetti.restart()
	_confetti.emitting = true
	var mat := _glow_mesh.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color = Color(1.0, 0.86, 0.22, 0.42)
		mat.emission = Color(1.0, 0.84, 0.20)
		mat.emission_energy_multiplier = 1.4
	_refresh_label()


func _refresh_label() -> void:
	if assigned_type < 0:
		_label_3d.text = "Empty Tray\nClick to start pile!"
		_label_3d.modulate = Color(1.0, 0.96, 0.86)
		return
	var info := CandyCatalog.get_by_index(assigned_type)
	var target := int(info.get("count", 140))
	# Lift label smoothly above taller stacks so it's always readable!
	var cols: int = max(1, int(info.get("cols", 5)))
	var rows: int = max(1, int(info.get("rows", 4)))
	var dy: float = float(info.get("dy", 0.038))
	var top_h := _tray_surface_y + float(stacked_count / max(1, cols * rows) + 1) * dy
	_label_3d.position.y = maxf(0.46, top_h + 0.26)
	_icon_sprite.position.y = _label_3d.position.y + 0.24

	if is_completed:
		_label_3d.text = "★ %s ★\nCOMPLETE! (%d/%d)" % [info["name"], stacked_count, target]
		_label_3d.modulate = Color(1.0, 0.92, 0.30)
	else:
		_label_3d.text = "%s\n%d / %d" % [info["name"], stacked_count, target]
		_label_3d.modulate = Color(1.0, 0.98, 0.92)


func set_hovered(hovered: bool) -> void:
	var mat := _glow_mesh.material_override as StandardMaterial3D
	if not mat:
		return
	if is_completed:
		mat.emission_energy_multiplier = 1.8 if hovered else 1.3
	elif assigned_type >= 0:
		mat.emission_energy_multiplier = 1.25 if hovered else 0.55
	else:
		mat.emission_energy_multiplier = 1.1 if hovered else 0.25
