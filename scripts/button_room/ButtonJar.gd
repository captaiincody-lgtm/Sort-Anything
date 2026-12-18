class_name ButtonJar
extends StaticBody3D

## A glass jam jar in Grandma's button hutch. The first kind poured in claims it.
## Fill rises inside the glass, topped with real buttons; a sample button is pinned to the cloth cap.

const RADIUS := 0.115
const HEIGHT := 0.30

var index := 0
var type_idx := -1
var count := 0
var incoming := 0

var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D
var _top: MultiMeshInstance3D
var _badge: MeshInstance3D
var _label: Label3D
var _glass_mat: StandardMaterial3D
var _glow := 0.0


func build(cap: Node3D) -> void:
	collision_layer = 1 | 4
	set_meta("button_jar", true)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS + 0.01
	cyl.height = HEIGHT + 0.06
	cs.shape = cyl
	cs.position.y = (HEIGHT + 0.06) * 0.5
	add_child(cs)
	var glass := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = RADIUS * 0.92
	gm.bottom_radius = RADIUS
	gm.height = HEIGHT
	gm.radial_segments = 20
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.86, 0.95, 1.0, 0.16)
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.roughness = 0.05
	_glass_mat.metallic_specular = 0.9
	_glass_mat.rim_enabled = true
	_glass_mat.rim = 0.6
	_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.material = _glass_mat
	glass.mesh = gm
	glass.position.y = HEIGHT * 0.5
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	_fill = MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = RADIUS * 0.86
	fm.bottom_radius = RADIUS * 0.9
	fm.height = 1.0
	fm.radial_segments = 16
	_fill_mat = StandardMaterial3D.new()
	_fill_mat.roughness = 0.6
	fm.material = _fill_mat
	_fill.mesh = fm
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fill)
	_top = MultiMeshInstance3D.new()
	_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_top)
	if cap:
		cap.position.y = HEIGHT
		add_child(cap)
	_badge = MeshInstance3D.new()
	_badge.position = Vector3(0, HEIGHT + 0.07, RADIUS * 0.55)
	_badge.rotation = Vector3(-1.1, 0, 0)
	add_child(_badge)
	_label = Label3D.new()
	_label.font = CuteUI.get_body_font()
	_label.font_size = 30
	_label.pixel_size = 0.0016
	_label.outline_size = 8
	_label.modulate = Color("fff4de")
	_label.outline_modulate = Color("3a1d2b")
	_label.position = Vector3(0, HEIGHT * 0.42, RADIUS + 0.012)
	_label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(_label)
	refresh()


func assign_type(t: int) -> void:
	type_idx = t
	_fill_mat.albedo_color = ButtonCatalog.color(t).darkened(0.18)
	_badge.mesh = ButtonShapes.mesh_for(t)
	_badge.material_override = ButtonShapes.material_for(t)
	_badge.scale = Vector3.ONE * 0.075 / maxf(0.04, float(ButtonCatalog.get_type(t)["size"])) * float(ButtonCatalog.get_type(t)["size"]) * 1.0
	_badge.scale = Vector3.ONE * minf(0.085, float(ButtonCatalog.get_type(t)["size"]) * 1.2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ButtonShapes.mesh_for(t)
	mm.instance_count = 11
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + t
	var s := float(ButtonCatalog.get_type(t)["size"])
	for k in 11:
		var r := RADIUS * 0.7 * sqrt(rng.randf())
		var a := rng.randf() * TAU
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * s)
		mm.set_instance_transform(k, Transform3D(b, Vector3(cos(a) * r, rng.randf_range(-0.01, 0.012), sin(a) * r)))
	_top.multimesh = mm
	_top.material_override = ButtonShapes.material_for(t)
	refresh()


func full() -> bool:
	return type_idx >= 0 and count + incoming >= ButtonCatalog.PER_TYPE


func mouth_world() -> Vector3:
	return global_transform * Vector3(0, HEIGHT + 0.02, 0)


func pulse() -> void:
	_glow = 1.0


func refresh() -> void:
	var f := clampf(float(count) / ButtonCatalog.PER_TYPE, 0.0, 1.0)
	var h := maxf(0.004, f * (HEIGHT - 0.03))
	_fill.visible = type_idx >= 0 and count > 0
	_fill.scale = Vector3(1, h, 1)
	_fill.position.y = 0.012 + h * 0.5
	_top.visible = type_idx >= 0 and count > 0
	_top.position.y = 0.012 + h
	_badge.visible = type_idx >= 0
	if type_idx < 0:
		_label.text = "empty jar"
	elif count >= ButtonCatalog.PER_TYPE:
		_label.text = "%s ★" % ButtonCatalog.display_name(type_idx)
	else:
		_label.text = "%s\n%d / %d" % [ButtonCatalog.display_name(type_idx), count, ButtonCatalog.PER_TYPE]


func _process(delta: float) -> void:
	if _glow > 0.0:
		_glow = maxf(0.0, _glow - delta * 2.2)
		_glass_mat.emission_enabled = true
		_glass_mat.emission = ButtonCatalog.color(maxi(type_idx, 0)) * _glow
	elif _glass_mat.emission_enabled:
		_glass_mat.emission_enabled = false
