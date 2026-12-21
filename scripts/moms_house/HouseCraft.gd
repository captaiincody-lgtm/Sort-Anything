extends RefCounted

## Small details are batched per room. Only the original fixtures own collision and input.
const FINISH := preload("res://scripts/moms_house/HouseSurface.gdshader")
const PRINTS := preload("res://assets/textures/story/helen_prints.png")
const Y := 0.24
const OAK := "805139"
const DARK := "40292a"
const GOLD := "c18e52"
const IVORY := "eed8af"
const GREEN := "42645c"

var host: Node3D
var frame := Transform3D.IDENTITY
var groups := {}
var rng := RandomNumberGenerator.new()


static func surface(kind: int, tint: String, pitch := 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.set_shader_parameter("swatches", PRINTS)
	mat.set_shader_parameter("finish", kind)
	mat.set_shader_parameter("tint", Color(tint))
	mat.set_shader_parameter("pitch", pitch)
	return mat


func _init(parent: Node3D) -> void:
	host = parent
	rng.seed = 10310504


# Place details on the XY plane, with +Z facing the viewer.
func at(x: float, y: float, z: float, yaw := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), Vector3(x,y,z))


func part(kind: String, pos: Vector3, size: Vector3, color: String, rot := Vector3.ZERO) -> void:
	if not groups.has(kind):
		groups[kind] = []
	var xf := frame * Transform3D(Basis.from_euler(rot).scaled_local(size),pos)
	groups[kind].append([xf,Color(color)])


func box(x: float,y: float,z: float,w: float,h: float,d: float,c: String,roll := 0.0) -> void:
	part("block",Vector3(x,y,z),Vector3(w,h,d),c,Vector3(0,0,roll))


func oval(x: float,y: float,z: float,w: float,h: float,d: float,c: String,roll := 0.0) -> void:
	part("oval",Vector3(x,y,z),Vector3(w,h,d),c,Vector3(0,0,roll))


func tube(x: float,y: float,z: float,w: float,h: float,c: String,roll := 0.0) -> void:
	part("tube",Vector3(x,y,z),Vector3(w,h,w),c,Vector3(0,0,roll))


func panel(x: float,y: float,z: float,w: float,h: float,d: float,mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w,h,d)
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = frame * Transform3D(Basis.IDENTITY,Vector3(x,y,z))
	host.add_child(node)


func flush() -> void:
	for kind in groups:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		var mesh: PrimitiveMesh
		match kind:
			"oval":
				var ball := SphereMesh.new()
				ball.radial_segments = 10
				ball.rings = 6
				mesh = ball
			"tube", "shade":
				var cyl := CylinderMesh.new()
				cyl.height = 1.0
				cyl.radial_segments = 12
				cyl.top_radius = 0.30 if kind == "shade" else 0.5
				mesh = cyl
			_:
				mesh = BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .8
		mat.metallic_specular = .2
		mesh.material = mat
		batch.mesh = mesh
		var items: Array = groups[kind]
		batch.instance_count = items.size()
		for i in items.size():
			batch.set_instance_transform(i, items[i][0])
			batch.set_instance_color(i, items[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		host.add_child(node)
	groups.clear()


func lamp(pos: Vector3, color: String, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = frame * pos
	light.light_color = Color(color)
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.5
	host.add_child(light)


func glow(c: String, energy := 1.5) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(c)
	mat.emission_enabled = true
	mat.emission = Color(c)
	mat.emission_energy_multiplier = energy
	return mat


func border(x: float,y: float,z: float,w: float,h: float,rail: float,depth: float,col: String) -> void:
	for s in [-1.0,1.0]:
		box(x+s*(w-rail)*.5,y,z,rail,h,depth,col)
		box(x,y+s*(h-rail)*.5,z,w-rail*2,rail,depth,col)


func vase(x: float,y: float,z: float,sz: float,col: String) -> void:
	tube(x,y+sz*.25,z,sz*.44,sz*.50,col)
	tube(x,y+sz*.46,z,sz*.51,sz*.09,col)
	tube(x,y+sz*.51,z,sz*.40,sz*.02,DARK)
	for i in 9:
		var a := i*2.4
		var r := sz*(.16+.15*sin(a*3.0))
		oval(x+r*cos(a),y+sz*(.8+.21*sin(a*3.0)),z+r*sin(a),sz*.16,sz*.67,sz*.24,["495b3e","69734f","9b9f62"][i%3],-cos(a)*.8)


func curtain(x: float,y: float,z: float,w: float,h: float,col: String,folds: int) -> void:
	var step := w/folds
	for i in folds:
		var mid := x-w*.5 + (i+.5)*step
		var hem := .012*cos(i*1.63)
		box(mid,y+hem,z,step+.002,h,.054,col)
		part("tube",Vector3(mid,y+hem,z+.023),Vector3(step*1.04,h,.094),col)
		box(mid,y-h*.5+.065+hem,z+.07,step,.018,.01,GOLD)
		tube(mid,y+h*.5+.035,z,.019,.09,GOLD)
