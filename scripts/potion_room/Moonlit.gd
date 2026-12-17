class_name Moonlit
extends RefCounted

## Static props have a shared vertex palette. The shelf, table and vessel collision
## surfaces are owned by PotionRoomController, independently of this dressing.
static var _paints := {}
static var _finishes := {}


static func surface(kind: int) -> ShaderMaterial:
	if not _finishes.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/moonlit_finish.gdshader")
		mat.set_shader_parameter("finish", kind)
		_finishes[kind] = mat
	return _finishes[kind]


static func put(parent: Node3D, id: String, pos := Vector3.ZERO, yaw := 0., style := 0) -> Node3D:
	if not _paints.has(style):
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://assets/shaders/moonlit.gdshader")
		paint.set_shader_parameter("style", style)
		_paints[style] = paint
	var source := load("res://assets/models/moonlit/%s.glb" % id) as PackedScene
	var prop := source.instantiate() as Node3D
	for mi in prop.find_children("*", "MeshInstance3D", true, false):
		mi.set_surface_override_material(0, _paints[style])
	prop.position = pos
	prop.rotation_degrees.y = yaw
	parent.add_child(prop)
	return prop


static func furnish(parent: Node3D) -> void:
	for z in [-6., -3., 0., 3., 6.]:
		put(parent, "truss", Vector3(0, 0, z))
	for s in [-1., 1.]:
		put(parent, "panels", Vector3(8.295*s, 0, 0), -90*s)
	put(parent, "panels", Vector3(0, 0, 8.295), 180)
	put(parent, "panels", Vector3(0, 0, -8.295))
	put(parent, "reredos", Vector3(0, 0, -8.294))
	for x in [-6., -2., 2., 6.]:
		for z in [-3., 0., 3.]:
			put(parent, "herbs", Vector3(x, 4.56, z), 21.*x+45.*z)
	for x in [-5.6, 0., 5.6]:
		var runner := MeshInstance3D.new()
		var rug := PlaneMesh.new()
		rug.size = Vector2(2.52,13.6) if x==0 else Vector2(1.62,11.)
		rug.material = surface(3)
		runner.mesh = rug
		runner.position = Vector3(x, .012, .4)
		parent.add_child(runner)


static func stained_glass(parent: Node3D, point: Vector3, angle: float) -> void:
	var pane := put(parent, "window", point, angle, 1)
	var light := OmniLight3D.new()
	light.position = Vector3(0, .485, .73)
	light.light_color = Color("71cff5")
	light.light_energy = 1.73
	light.omni_range = 4.46
	pane.add_child(light)
