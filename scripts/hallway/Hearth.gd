class_name Hearth
extends RefCounted

## Shared materials and placement for the hall and parlor.
enum { GALLERY, PARLOR, FLOOR, RUNNER, RUG, CEILING }


static func finish(style: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/hearth.gdshader")
	mat.set_shader_parameter("finish", style)
	return mat


static func place(parent: Node3D, asset: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var model := AssetHelper.instantiate_glb("res://assets/models/hearth/%s.glb" % asset)
	model.name = asset.to_pascal_case()
	model.position = pos
	model.rotation_degrees.y = yaw
	parent.add_child(model)
	return model


static func ground(parent: Node3D, center: Vector3, size: Vector2, style := -1) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	if style < 0:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/soft_shadow.gdshader")
		plane.material = mat
	else:
		plane.material = finish(style)
	var patch := MeshInstance3D.new()
	patch.mesh = plane
	patch.position = center
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)


static func solid(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.position = pos
	body.add_child(col)
	parent.add_child(body)


static func pane(parent: Node3D, pos: Vector3, size: Vector2, mat: Material, yaw := 0.) -> void:
	var panel := MeshInstance3D.new()
	var rect := QuadMesh.new()
	rect.size = size
	rect.material = mat
	panel.mesh = rect
	panel.position = pos
	panel.rotation_degrees.y = yaw
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)


static func pendant(parent: Node3D, pos: Vector3) -> void:
	place(parent, "gaslight", pos)
	var light := OmniLight3D.new()
	light.position = pos + Vector3.DOWN * .81
	light.light_color = Color("ffcca1")
	light.light_energy = 1.35
	light.omni_range = 5.35
	light.omni_attenuation = 1.14
	parent.add_child(light)


static func hall(parent: Node3D) -> void:
	ground(parent, Vector3(0,.012,-5.5), Vector2(2.3,16.8), RUNNER)
	place(parent, "gallery_left", Vector3(-2.698,0,-5.5), 90.)
	place(parent, "gallery", Vector3(2.698,0,-5.5), -90.)
	place(parent, "bed_surround", Vector3(0,0,3.598), 180.)
	for z in [.12,-4.71,-9.21,-14.015]:
		place(parent,"rib",Vector3(0,0,z))
	for z in [2.52,-1.5,-6.,-10.5]:
		pendant(parent,Vector3(0,3.6,z))
	for side in [-1,1]:
		place(parent, "cheek", Vector3(side*2.,0,-14.594))
	place(parent, "portal", Vector3(0,0,-14.7))
	place(parent, "lintel", Vector3(0,0,-14.594))
	place(parent, "title", Vector3(0,3.154,-14.551))


static func parlor(parent: Node3D) -> void:
	place(parent, "west", Vector3(-6.597,0,-18.85),90.)
	place(parent, "entry_wall", Vector3(6.597,0,-18.85),-90.)
	place(parent, "north", Vector3(-3.3,0,-22.895))
	place(parent, "east_end", Vector3(5.,0,-22.895))
	for side in [-1,1]:
		place(parent,"south",Vector3(side*3.95,0,-14.804),180.)
	place(parent, "portal", Vector3(0,0,-14.897),180.)
	place(parent, "lintel", Vector3(0,0,-14.804),180.)
	place(parent, "flourish",Vector3(0,3.135,-14.844),180.)
	place(parent, "moth", Vector3(6.553,2.11,-15.867),-90.)
	var bench := place(parent,"bench",Vector3(6.191,0,-15.869),-90.)
	solid(bench, Vector3(0,.293,0),Vector3(1.451,.582,.49))
	ground(bench,Vector3(0,.006,0),Vector2(1.949,.861))
	var palm := place(parent,"palm",Vector3(5.228,0,-15.378),-132.)
	solid(palm,Vector3(0,.226,0),Vector3(.382,.451,.38))
	ground(palm,Vector3(0,.006,0),Vector2(.84,.84))
	place(parent, "prints", Vector3(-3.67,2.171,-14.875),180.)
	place(parent, "pair", Vector3(-1.52,2.06,-22.868))
	place(parent, "pair", Vector3(6.56,2.058,-19.578),-90.)
	ground(parent,Vector3(-3.3,.02,-19.6),Vector2(3.6,2.8),RUG)
	pendant(parent,Vector3(4.15,3.6,-18.67))
	place(parent,"drapes",Vector3(-6.535,1.954,-19.6),90.)
	var rain := ShaderMaterial.new()
	rain.shader = preload("res://assets/shaders/alice_window.gdshader")
	rain.set_shader_parameter("skyline",preload("res://assets/textures/alice_room/midnight.png"))
	rain.set_shader_parameter("village",preload("res://assets/textures/alice_room/roofs.png"))
	rain.set_shader_parameter("trees",preload("res://assets/textures/alice_room/pines.png"))
	pane(parent,Vector3(-6.501,1.954,-19.6),Vector2(2.143,2.021),rain,90.)


static func tv(parent: Node3D) -> void:
	var console := place(parent,"console",Vector3(-3.3,0,-22.482))
	console.name = "LivingRoomTV"
	solid(console,Vector3(0,.304,0),Vector3(2.1,.604,.624))
	ground(console,Vector3(0,.005,.084),Vector2(2.52,1.26))
	var screen := ShaderMaterial.new()
	screen.shader = preload("res://assets/shaders/after_hours.gdshader")
	pane(console,Vector3(-.109,1.14,.399),Vector2(.947,.702),screen)
	for line in [["MIDNIGHT  TV",.208,.031],["50%",.029,.105],["OFF",-.065,.058]]:
		var caption := Label3D.new()
		caption.text = line[0]
		caption.font_size = 64
		caption.pixel_size = line[2]/64.
		caption.modulate = Color("fff1ac")
		caption.outline_modulate = Color("321339")
		caption.outline_size = 8
		caption.shaded = false
		caption.position = Vector3(-.109,1.14+line[1],.402)
		console.add_child(caption)
