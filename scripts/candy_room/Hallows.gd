class_name Hallows
extends RefCounted

## Shared paint for the room's Blender meshes. Height and facing are in room coordinates.
static var _paint: ShaderMaterial
static var _surfaces := {}


static func surface(id: int) -> ShaderMaterial:
	if not _surfaces.has(id):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/hallows_finish.gdshader")
		mat.set_shader_parameter("finish",id)
		_surfaces[id] = mat
	return _surfaces[id]


static func piece(id: String, finish: Material = null) -> Node3D:
	if not _paint:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://assets/shaders/hallows_enamel.gdshader")
	# The GLBs are vertex painted. Avoid duplicating texture materials per instance.
	var scene := load("res://assets/models/hallows/%s.glb" % id) as PackedScene
	var obj := scene.instantiate() as Node3D
	for mi in obj.find_children("*","MeshInstance3D",true,false):
		mi.set_surface_override_material(0, finish if finish else _paint)
		if id == "jar":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj


static func glass(mat: Material) -> Node3D:
	var jar := piece("jar", mat)
	put(jar, "jar_gilding", Vector3.ZERO)
	return jar


static func put(parent: Node3D, id: String, pos: Vector3, yaw := 0., size := 1.) -> Node3D:
	var obj := piece(id)
	obj.position = pos
	obj.rotation_degrees.y = yaw
	obj.scale = Vector3.ONE*size
	parent.add_child(obj)
	return obj


static func signboard(parent: Node3D, caption: String, at: Vector3, unit: float, tint := Color("ffdc98")) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 48
	label.pixel_size = unit
	label.position = at
	label.outline_size = 3
	label.modulate = tint
	parent.add_child(label)
	return label


static func glow(parent: Node3D, pos: Vector3, col: String, power: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(col)
	light.light_energy = power
	light.omni_range = radius
	parent.add_child(light)


static func frame(parent: Node3D, pos: Vector3, angles: Vector3, size: Vector2) -> void:
	var mount := Node3D.new()
	parent.add_child(mount)
	mount.position = pos
	mount.rotation_degrees = angles
	for s in [-1,1]:
		for j in 2:
			var mesh := MeshInstance3D.new()
			var bar := BoxMesh.new()
			bar.size = Vector3(size.x+.108,.054,.073) if j==0 else Vector3(.054,size.y,.073)
			mesh.position = Vector3(0,s*(size.y+.054)*.5,-.006) if j==0 else Vector3(s*(size.x+.054)*.5,0,-.006)
			var edge := StandardMaterial3D.new()
			edge.albedo_color = Color("af6b41")
			edge.roughness = .59
			bar.material = edge
			mesh.mesh = bar
			mount.add_child(mesh)


static func furnish(parent: Node3D) -> void:
	put(parent,"north",Vector3(0,0,-6.698))
	put(parent,"south",Vector3(0,0,6.698),180)
	put(parent,"west",Vector3(-7.198,0,0),90)
	put(parent,"east",Vector3(7.198,0,0),-90)
	put(parent,"festoon",Vector3(-7.19,0,0),90)
	put(parent,"festoon",Vector3(7.19,0,0),-90)
	put(parent,"festoon",Vector3(0,0,6.69),180)
	put(parent,"chandelier",Vector3(-.24,4.399,0),0,.86)
	put(parent,"cabinet",Vector3(0,0,-6.12))
	put(parent,"hutch",Vector3(-5.46,0,-6.197),14,1.284)
	put(parent,"plinth",Vector3(-3.84,0,-5.937),13)
	put(parent,"plinth",Vector3(3.84,0,-5.937),-13)
	put(parent,"jack",Vector3(-1.47,.003,6.035),148,.743)
	put(parent,"jack",Vector3(-1.017,.003,5.82),151,.43)
	put(parent,"jack",Vector3(1.346,.003,6.099),-159,.864)
	put(parent,"jack",Vector3(6.616,.003,3.53),-86,.641)
	put(parent,"jack",Vector3(-6.391,.003,-5.157),42,.72)
	for sign in [-1,1]:
		glow(parent,Vector3(sign*3.83,1.53,-5.3),"ff842d",.824,3.508)
		glow(parent,Vector3(sign*1.29,.918,5.806),"ff8627",.86,2.59)
		glow(parent,Vector3(sign*5.76,2.8,.515),"df79a1",1.03,5.63)
	glow(parent,Vector3(-5.183,2.631,-5.27),"ffbe68",1.17,4.821)
	glow(parent,Vector3(0,2.861,5.144),"ed9264",1.05,5.619)
	glow(parent,Vector3(-6.027,2.66,3.25),"ffaf61",1.12,3.98)
