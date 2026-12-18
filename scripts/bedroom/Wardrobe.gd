extends Node3D
## Coordinates relative to the cabinet center. Local +Z faces the room.
const FABRIC := preload("res://assets/shaders/wardrobe.gdshader")
const ORDER := ["pajamas","casual_goth","halloween","potion_witch","mermaid_diver"]
var _hooks: Array[Node3D] = []
var _paints: Array[ShaderMaterial] = []
var _lamp := OmniLight3D.new()
var _age := 5.
var _was_open := false
var focus := ""

func piece(id: String) -> Node3D:
	var resource := load("res://assets/models/veil/"+id+".glb") as PackedScene
	var part := resource.instantiate() as Node3D
	var paint := ShaderMaterial.new()
	paint.shader = FABRIC
	for mesh in part.find_children("*","MeshInstance3D",true,false):
		mesh.set_surface_override_material(0,paint)
	if id in ORDER: _paints.append(paint)
	return part


func _solid(parent: Node3D, at: Vector3, size: Vector3, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.position = at
	col.shape = box
	body.add_child(col)
	parent.add_child(body)
	return body


func _ready() -> void:
	add_child(piece("case"))
	for s in [-1,1]:
		_solid(self,Vector3(.62*s,1.22,0),Vector3(.08,2.44,.68),1)
	_solid(self,Vector3(0,.29,0),Vector3(1.16,.58,.64),1)
	_solid(self,Vector3(0,2.372,0),Vector3(1.16,.31,.68),1)
	_lamp.position = Vector3(0,2.12,.172)
	_lamp.light_color = Color("ffd1ac")
	_lamp.light_energy = 0.
	_lamp.omni_range = 1.87
	add_child(_lamp)
	for i in ORDER.size():
		var oid: String = ORDER[i]
		var height: float = [1.02,.899,.899,1.15,.695][i]
		var body := _solid(self,Vector3(0,-height*.5-.067,0),Vector3(.221,height,.178),4)
		body.name = "ClosetOutfit_"+oid
		body.set_meta("closet_outfit",oid)
		body.position = Vector3((i-2)*.23,2.08,-.063)
		var model := piece(oid)
		body.add_child(model)
		_hooks.append(model)


func door(pivot: Node3D, south: bool) -> void:
	var leaf := _solid(pivot,Vector3(.29,1.196,0),Vector3(.582,2.32,.08),1|4)
	leaf.name = "ClosetDoorSouth" if south else "ClosetDoorNorth"
	leaf.set_meta("closet_door",true)
	leaf.add_child(piece("south" if south else "north"))


func advance(delta: float, opened: bool) -> void:
	if opened != _was_open:
		_was_open = opened
		_age = 0.
	if not opened and _age>1.5:
		focus = ""
		return
	_age += delta
	var ease := 1.-exp(-10.*delta)
	_lamp.light_energy = lerpf(_lamp.light_energy,.89 if opened else 0.,ease)
	for i in _hooks.size():
		var model := _hooks[i]
		var selected: bool = opened and focus==ORDER[i]
		var tilt := lerpf(-model.rotation.x,.161 if selected else 0.,ease)
		# The hook stays on the brass rod as the lower hem swings toward Alice.
		model.rotation.x = -tilt
		model.rotation.y = .024*(i-2)+.056*exp(-3.*_age)*sin(8.*_age+i*.53)
		_paints[i].set_shader_parameter("focus",tilt/.161)
	focus = ""
