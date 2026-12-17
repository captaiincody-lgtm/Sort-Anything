class_name Curios
extends RefCounted

## The physical collectibles and their binder portraits share meshes and enamel.
static func piece(id: String, finish := 0) -> Node3D:
	var resource := load("res://assets/models/curios/%s.glb" % id) as PackedScene
	var node := resource.instantiate() as Node3D
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://assets/shaders/curios.gdshader")
	paint.set_shader_parameter("finish",finish)
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = paint
	return node


static func display(id: String, size: float) -> Node3D:
	var stand := piece("mount")
	stand.scale = Vector3.ONE * size
	var charm := piece(id)
	charm.name = "Keepsake"
	charm.position.y = .716
	stand.add_child(charm)
	return stand
