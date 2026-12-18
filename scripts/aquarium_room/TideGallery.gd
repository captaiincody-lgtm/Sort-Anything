extends Node3D
## All ornament stays separate from the room's collision surfaces and climb triggers.
var _enamel := ShaderMaterial.new()
var _lights: Array[Node3D] = []
var _clock := 0.0


func place(parent: Node3D, id: String, at := Vector3.ZERO, yaw := 0.) -> Node3D:
	var scene := load("res://assets/models/tides/%s.glb" % id) as PackedScene
	var piece := scene.instantiate() as Node3D
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _enamel
	parent.add_child(piece)
	piece.position = at
	piece.rotation_degrees.y = yaw
	return piece


## Set before adding to the tree: the hall's ceiling height and north wall (the room grew taller
## and deeper for the big cavern tank; ornaments keep their spacing from the ceiling).
var ceil_y := 10.72
var north_z := -11.0


func _ready() -> void:
	_enamel.shader = preload("res://assets/shaders/gallery.gdshader")
	var lift := ceil_y - 10.72
	var k := ceil_y / 10.72
	place(self,"compass",Vector3(0,.007,2.8))
	place(self,"arcade",Vector3(0,0,-4.108))
	var south := place(self,"south",Vector3(0,0,10.823),180)
	south.scale.y = k
	var first := -9.5
	while first - 2.55 - 1.275 > north_z:
		first -= 2.55
	for side in [-1,1]:
		var i := 0
		var z := first
		while z < 9.0:
			var bay := place(self,"bay",Vector3(side*10.83,0,z),-90.*side)
			bay.scale.y = k
			var port := place(bay,"port%d" % ((i+1+side)%3),Vector3(0,8.034,.207))
			port.scale.y = 1.0 / k
			if z > -2.0:
				lantern(bay,Vector3(0,3.245/k,.09))
				(bay.get_child(bay.get_child_count() - 1) as Node3D).scale.y = 1.0 / k
			i += 1
			z += 2.55
	for x in [-7.38,-4.42,-1.6,7.38]:
		lantern(self,Vector3(x,3.13,10.88),180)
	var rib_z := [-8.4,-4.5,1.5,7.5,10.46]
	if north_z < -12.0:
		rib_z.push_front(-12.3)
	for z in rib_z:
		place(self,"rib",Vector3(0,lift,z))
	for z in [-1.5,4.5]:
		for x in [-4.8,0.,4.8]:
			place(self,"rose",Vector3(x,10.53+lift,z))
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x,9.6+lift,z)
			lamp.light_color = Color("a0e9fc")
			lamp.light_energy = 1.81
			lamp.omni_range = 16.5 + lift
			add_child(lamp)
			if x != 0.:
				_lights.append(place(self,"jelly",Vector3(x,10.507+lift,z)))
				Hallows.glow(self,Vector3(x,8.248+lift,z),"ffc18e",1.05,4.8)


func lantern(parent: Node3D, at: Vector3, yaw := 0.) -> void:
	var lamp := place(parent,"lantern",at,yaw)
	Hallows.glow(lamp,Vector3(0,.12,.57),"ffdfa5",.86,4.4)


func oyster(at: Vector3, yaw: float) -> void:
	var shell := place(self,"oyster",at,yaw)
	var pearl := Curios.piece("pearl",4)
	pearl.position = Vector3(0,.716,.02)
	pearl.scale = Vector3.ONE * 1.44
	shell.add_child(pearl)
	Hallows.glow(shell,Vector3(0,.74,.11),"92f8ff",1.24,2.6)


func ladder(parent: Node3D, height: float, facing: Vector3, caption: String) -> void:
	var ladder_mesh := place(parent,"ladder")
	ladder_mesh.rotation.y = atan2(-facing.x,-facing.z)
	ladder_mesh.scale.y = height/8.28
	var sign_box := place(ladder_mesh,"sign",Vector3(0,2.15,.119))
	var label := Label3D.new()
	label.text = caption
	label.font = CuteUI.get_body_font()
	label.font_size = 36
	label.pixel_size = .00255
	label.modulate = Color("fff1bc")
	label.outline_size = 0
	label.position.z = .071
	sign_box.add_child(label)


func _process(delta: float) -> void:
	_clock += delta
	for i in _lights.size():
		_lights[i].rotation.z = .046*sin(.71*_clock + 2.3*i)
		_lights[i].rotation.y = .16*cos(.43*_clock + 1.7*i)
