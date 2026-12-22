class_name StoryPieces
extends RefCounted

## Loads the vertex-painted pieces from art_pipeline/garage.py (garage, outside, story props)
## with the garage paint shader, plus their *_glow companions as plain emissive light.
##   StoryPieces.piece("story/med_cabinet"), StoryPieces.piece("garage/workbench"),
##   StoryPieces.item_mesh("wrench") for MultiMesh items.

static var _paint: Dictionary = {}   # grime level -> material
static var _glow: StandardMaterial3D


static func paint(grime := 0.35) -> ShaderMaterial:
	var key := snappedf(grime, 0.05)
	if not _paint.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/garage_paint.gdshader")
		m.set_shader_parameter("grime", key)
		_paint[key] = m
	return _paint[key]


static func glow() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.vertex_color_use_as_albedo = true
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.albedo_color = Color(1.6, 1.5, 1.3)
	return _glow


static func path(id: String) -> String:
	return "res://assets/models/%s.glb" % id


## id like "garage/workbench" or "story/car".
static func piece(id: String, grime := 0.35, shadows := true) -> Node3D:
	var root := Node3D.new()
	root.name = id.get_file()
	var p := path(id)
	if ResourceLoader.exists(p):
		var mi := MeshInstance3D.new()
		mi.mesh = AssetHelper.merged_mesh(p)
		if id == "story/car":
			var enamel := paint(grime).duplicate() as ShaderMaterial
			enamel.set_shader_parameter("gloss", .94)
			mi.material_override = enamel
		else:
			mi.material_override = paint(grime)
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var g := "res://assets/models/%s_glow.glb" % id
	if ResourceLoader.exists(g):
		var gi := MeshInstance3D.new()
		gi.mesh = AssetHelper.merged_mesh(g)
		gi.material_override = glow()
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gi)
	return root


static func item_mesh(kind: String) -> Mesh:
	return AssetHelper.merged_mesh(path("garage/items/" + kind))
