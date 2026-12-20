class_name ArcadePieces
extends RefCounted

## Loads the vertex-painted arcade GLBs (art_pipeline/arcade.py) with the toy-plastic shader,
## plus their *_glow companions with the neon shader.

static var _paint: ShaderMaterial
static var _neon: ShaderMaterial
static var _glass: StandardMaterial3D


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://assets/shaders/arcade_prize.gdshader")
		_paint.set_shader_parameter("glow", 0.08)
		_paint.set_shader_parameter("gloss", 0.45)
	return _paint


static func neon() -> ShaderMaterial:
	if _neon == null:
		_neon = ShaderMaterial.new()
		_neon.shader = preload("res://assets/shaders/arcade_neon.gdshader")
	return _neon


static func glass(tint := Color(0.75, 0.9, 1.0, 0.16)) -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = tint
		_glass.metallic = 0.2
		_glass.roughness = 0.05
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return _glass


static func piece(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id
	var path := "res://assets/models/arcade/%s.glb" % id
	if ResourceLoader.exists(path):
		var n: Node3D = (load(path) as PackedScene).instantiate()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = paint()
		root.add_child(n)
	var gpath := "res://assets/models/arcade/%s_glow.glb" % id
	if ResourceLoader.exists(gpath):
		var g: Node3D = (load(gpath) as PackedScene).instantiate()
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = neon()
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(g)
	return root


static func pane(size: Vector2, at: Vector3, yaw_deg := 0.0, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = glass()
	mi.position = at
	mi.rotation_degrees.y = yaw_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent:
		parent.add_child(mi)
	return mi


static func label(text: String, size: int, color: Color, at: Vector3, parent: Node3D, outline := 14, glow := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = CuteUI.get_display_font()
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color * (Color(1.6, 1.6, 1.6, 1) if glow else Color.WHITE)
	l.outline_size = outline
	l.outline_modulate = Color("150b26")
	l.position = at
	l.double_sided = false
	parent.add_child(l)
	return l
