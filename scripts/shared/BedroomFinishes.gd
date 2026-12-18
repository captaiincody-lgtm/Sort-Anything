extends RefCounted

## All pieces have one vertex-painted surface. Keep their authored local pivots.
static func piece(id: String, at := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var scene := load("res://assets/models/satin/%s.glb" % id) as PackedScene
	var root := scene.instantiate() as Node3D
	root.name = id
	root.position = at
	root.rotation_degrees.y = yaw
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/wardrobe.gdshader")
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		mesh.set_surface_override_material(0, paint)
	return root


static func dream_catcher() -> Node3D:
	var web := piece("lunar_web")
	for i in range(-2, 3):
		var a := i * PI / 8.0
		var tie := Vector3(.238 * sin(a), -.316 - .238 * cos(a), 0)
		var feather := piece("plume_%d" % (2 - absi(i)), tie, i * 14.)
		feather.name = "Feather%d" % (i + 2)
		web.add_child(feather)
	return web


static func sway(web: Node3D, t: float, amplitude: float) -> void:
	for i in 5:
		var feather := web.get_node("Feather%d" % i) as Node3D
		feather.rotation.z = (i - 2) * .075 + amplitude * sin(2.3 * t + i * .74)
		feather.rotation.x = amplitude * 1.6 * cos(1.9 * t + i * 1.3)
