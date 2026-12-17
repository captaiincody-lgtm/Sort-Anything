class_name CaveShop
extends Node3D

## The room controller owns purchases, the inventory and all modal input.
## This side of the counter handles only staging, ray targets and greetings.
enum Kind { CANDY, POTION, REEF }
const IDS := ["patch", "vesper", "clink"]
const TITLES := ["PATCH'S SWEET SHOP", "VESPER'S REMEDIES", "CLINK'S DIVE SHOP"]
const LIGHTS := ["ffbb73","b3a1ff","7ee6ff"]
const HALF_OPENING := 1.82
const LINTEL := 3.24
var kind: Kind
var keeper: Node3D
var head: Node3D
var eyes: Node3D
var left: Node3D
var right: Node3D
var _time := 0.0
var _wave := 0.0
var _bow := 0.0
var _near := false
var _paint: ShaderMaterial


static func install(room: Node3D, style: Kind, at: Vector3, width: float, top: float, wall: Material) -> CaveShop:
	var shop := CaveShop.new()
	shop.name = "CaveShop"
	shop.kind = style
	shop.position = at
	shop.rotation.y = PI
	room.add_child(shop)
	# Three solid sections replace the unbroken south wall.
	var depth := .24 if style == Kind.REEF else .20
	var center := at.z + depth*.5
	for span in [Vector2(-width*.5, at.x-HALF_OPENING),Vector2(at.x+HALF_OPENING, width*.5)]:
		room._make_static_box(Vector3(span.y-span.x,top+.1,depth),Vector3((span.x+span.y)*.5,(top-.1)*.5,center),wall)
	room._make_static_box(Vector3(HALF_OPENING*2.,top-LINTEL,depth),Vector3(at.x,(top+LINTEL)*.5,center),wall)
	shop._build()
	return shop


func _part(parent: Node3D, id: String, at := Vector3.ZERO) -> Node3D:
	var scene := load("res://assets/models/cave_shops/%s.glb" % id) as PackedScene
	var node := scene.instantiate() as Node3D
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		mesh.set_surface_override_material(0, _paint)
	node.position = at
	parent.add_child(node)
	return node


func _box(at: Vector3, size: Vector3, target := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 5 if target else 1
	if target:
		body.set_meta("cave_shop", true)
	body.position = at
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _build() -> void:
	var id: String = IDS[kind]
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://assets/shaders/cave_shop.gdshader")
	_part(self, id+"_cave")
	if kind != Kind.REEF:
		_part(self, id+"_trim", Vector3(position.x,0,.005))
	if kind == Kind.POTION:
		_part(self,"side_table",Vector3(3.05,0,.68))
	_box(Vector3(0,-.105,-1.61), Vector3(3.84,.21,2.82))
	_box(Vector3(0,3.04,-1.24), Vector3(3.76,.69,2.88))
	for s in [-1.,1.]:
		_box(Vector3(s*1.72,1.4,-1.2), Vector3(.53,2.88,2.96))
		_box(Vector3(s*1.48,.42,.143),Vector3(.47,.84,.712))
	_box(Vector3(0,.513,-2.72),Vector3(3.68,1.026,.88),true).name = "Counter"
	_box(Vector3(0,1.79,-3.17), Vector3(3.68,1.53,1.18),true).name = "Shopkeeper"
	_box(Vector3(0,2.82,-2.77),Vector3(3.7,.62,1.28))
	var sign := Label3D.new()
	sign.text = TITLES[kind]
	sign.font_size = 72
	sign.pixel_size = .00246
	sign.position = Vector3(0,3.021,.516)
	sign.outline_size = 7
	sign.modulate = Color("fff2bd")
	sign.outline_modulate = Color("211028")
	add_child(sign)
	Hallows.glow(self,Vector3(0,2.063,-1.633),"ffe0be",1.26,3.89)
	for s in [-1.,1.]:
		Hallows.glow(self,Vector3(s*1.363,1.831,.619),LIGHTS[kind],1.13,2.61)
		Hallows.glow(self,Vector3(s*1.12,2.133,-3.56),LIGHTS[kind],1.09,2.39)
	keeper = _part(self,id+"_body",Vector3(0,0,-3.145))
	head = _part(keeper,id+"_head",Vector3(0,1.619,0))
	eyes = _part(head,id+"_eyes",Vector3(0,[.015,-.019,.165][kind],0))
	left = _part(keeper,id+"_left",Vector3(-.254,1.21,.044))
	right = _part(keeper,id+"_right",Vector3(.254,1.21,.044))


func greet() -> void:
	_bow = .84


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var p := to_local(camera.global_position)
	var nearby := p.z < 1.76 and absf(p.x) < 1.91
	if nearby and not _near:
		_near = true
		_wave = 2.06
	elif _near and (p.z > 2.67 or absf(p.x)>2.41):
		_near = false
	_time += delta
	_wave = maxf(_wave-delta,0.)
	_bow = maxf(_bow-delta,0.)
	var wave := smoothstep(0.,.42,_wave)*smoothstep(0.,.36,2.06-_wave)
	var bow := sin(_bow*PI/.84)
	var t: float = _time * [3.62,2.17,4.33][kind]
	var speed := minf(1.,delta*6.)
	var blink := fmod(_time,3.53+kind*.343)
	eyes.scale.y = .065+.935*smoothstep(0.,.096,absf(blink-1.63))
	keeper.position.y = .019*sin(t) - .079*bow
	head.rotation.y = lerp_angle(head.rotation.y,clampf(atan2(p.x,p.z+3.15),-.49,.49),speed)
	head.rotation.x = .041*sin(t+.4)+bow*.244+clampf((1.56-p.y)*.28,-.16,.253)
	head.rotation.z = .048*cos(t*.63) + wave*.105
	left.rotation.x = -.055*cos(t)-wave*.75
	left.rotation.z = -.095 + wave*(sin(_time*10.)*.29-.105)
	right.rotation.x = -.093*sin(t)-.25*bow
	right.rotation.z = .112*sin(t*.97)+.08
	if kind == Kind.REEF:
		left.rotation.z += .49*wave
		right.rotation.x -= wave*.67
		right.rotation.z += wave*(-.075+.183*cos(t*2.5))
		keeper.position.x = .099*sin(t*1.26)*wave
	elif kind == Kind.POTION:
		right.rotation.x -= .35*wave
		head.rotation.z -= .28*bow
