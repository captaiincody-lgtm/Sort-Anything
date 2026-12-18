extends Node3D
## All three encounters use the same body. Pose time is local to each sighting.
const PAINT := preload("res://assets/shaders/veil.gdshader")
var _materials: Array[ShaderMaterial] = []
var _head: Node3D
var _eyes: Node3D
var _arms: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _time := 0.
var _pull := 0.
var _mode := ""
var _side := 1.

func _part(parent: Node3D, id: String, pos: Vector3) -> Node3D:
	var packed := load("res://assets/models/veil/"+id+".glb") as PackedScene
	var piece := packed.instantiate() as Node3D
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	paint.set_shader_parameter("hair",id=="head")
	paint.set_shader_parameter("skirt",id=="gown")
	_materials.append(paint)
	for mesh in piece.find_children("*","MeshInstance3D",true,false):
		mesh.set_surface_override_material(0,paint)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	piece.position = pos
	return piece


func _init() -> void:
	visible = false
	_part(self,"gown",Vector3.ZERO)
	_head = _part(self,"head",Vector3(0,1.701,.021))
	_eyes = _part(_head,"glance",Vector3(0,.147,.18))
	for s in [-1.,1.]:
		var arm := _part(self,"sleeve",Vector3(.168*s,1.554,-.028))
		arm.scale.x = s
		_arms.append(arm)
		_hands.append(_part(arm,"hand",Vector3(.072,-.451,-.04)))


func appear(mode: String, side := 1.) -> void:
	_mode = mode
	_side = side
	_time = 0.
	_pull = 0.
	visible = true
	pose(0.)


func pose(delta: float, retreat := 0.) -> void:
	_time += delta
	var porch := _mode=="porch"
	var lurking := _mode=="edge"
	var t := _time
	var start := .12 if porch else (.95 if lurking else .34)
	var tilt := smoothstep(start,start+.093,t)
	var settle := smoothstep(start+.09,start+.28,t)
	var lean := _side*(.075+.37*tilt-.079*settle+.014*sin(t*2.3))
	_head.rotation.z = lean+retreat*.31*_side
	_head.rotation.y = _side*(.28*(1.-tilt)-.07*settle-.53*retreat)
	_head.rotation.x = .21-.18*tilt+.034*sin(1.72*t)
	_head.position.x = -.021*_side-.044*lean
	_eyes.scale.y = maxf(.01,smoothstep(start-.11,start+.04,t)*(1.-smoothstep(.0,.17,retreat)))
	_eyes.visible = _eyes.scale.y > .06
	for i in 2:
		var hook := 1. if i==0 else 0.
		var reach := hook*smoothstep(.045,.36,t) if porch else .08*hook*settle
		_arms[i].rotation.z = .031+hook*.073+.024*sin(t*1.73+3.9*i)+.34*reach+.21*retreat
		_arms[i].rotation.x = -.05-.39*reach
		_hands[i].rotation.x = -.046-.085*hook-1.22*reach-.11*sin(t*1.36+i)
		_hands[i].rotation.z = -.061+.182*hook+.077*sin(t*1.21+i*4.)+.44*reach
	var strength := 1.-smoothstep(.06,.90,retreat)
	if lurking: strength *= smoothstep(0.,.24,t)
	if porch: strength *= 1.-smoothstep(.39,.50,t)
	# Hanging strands lag behind the head and settle back toward gravity.
	_pull = lerpf(_pull,lean*.71,1.-exp(-6.2*delta))
	for mat in _materials:
		mat.set_shader_parameter("pull",_pull)
		mat.set_shader_parameter("weight",strength)
		mat.set_shader_parameter("clock",t)
		mat.set_shader_parameter("trail",_side*retreat)
