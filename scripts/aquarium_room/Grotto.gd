class_name Grotto
extends Node3D

## Each atlas-free Blender asset is one vertex-painted mesh. Collect repeats into a
## MultiMesh per asset, with independent sway phases based on the model origins.
const BASE := .23
const WALL := .972
const GARDENS := ["coral_reef","lilac_reef","sun_reef"]
const SOFT := ["orchid","lagoon","eelgrass"]
const STONES := ["starfish","cockle","urchin"]
var _groups := {}
var _shadows: Array[Transform3D] = []
var _materials := {}
var _rng := RandomNumberGenerator.new()
## (x, z, radius) circles in local space where nothing is placed (e.g. around rock pillars).
var avoid: Array = []


func _place(id: String, at: Vector3, size: Vector3, angle := 0.) -> void:
	for c in avoid:
		if Vector2(at.x - c.x, at.z - c.y).length() < c.z:
			return
	_place_xf(id, Transform3D(Basis(Vector3.UP,deg_to_rad(angle)).scaled_local(size),at))


func _place_xf(id: String, xf: Transform3D) -> void:
	if not _groups.has(id):
		_groups[id] = []
	_groups[id].append(xf)


func _grow_on(id: String, at: Vector3, outward: Vector3, size: float, spin: float) -> void:
	## A piece growing off a rock face: its up axis leans out of the surface.
	var up := (outward.normalized() + Vector3.UP * 0.55).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var b := Basis(side, up, side.cross(up)).rotated(up, spin).orthonormalized()
	_place_xf(id, Transform3D(b.scaled_local(Vector3.ONE * size), at))


func _shade(at: Vector3, w: float, d: float) -> void:
	_shadows.append(Transform3D(Basis.IDENTITY.scaled(Vector3(w,1.,d)),at+Vector3.UP*.006))


func _batch(id: String, mesh: Mesh, material: Material, poses: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i,poses[i])
	var node := MultiMeshInstance3D.new()
	node.name = id.to_pascal_case()
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = .35
	add_child(node)


func _finish() -> void:
	for id in _groups:
		var path := "res://assets/models/tides/%s.glb" if id.begins_with("petal_") else "res://assets/models/aquarium/decor_%s.glb"
		var mesh := AssetHelper.extract_first_mesh(path % id)
		var flow := 0.
		if id in ["kelp_cluster","amber_kelp","mini_kelp"]: flow = 1.
		elif id in SOFT: flow = .69
		elif id in GARDENS: flow = .097
		if not _materials.has(flow):
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://assets/shaders/grotto.gdshader")
			mat.set_shader_parameter("current",flow)
			_materials[flow] = mat
		_batch(id,mesh,_materials[flow],_groups[id])
	var dark := ShaderMaterial.new()
	dark.shader = preload("res://assets/shaders/grotto_shade.gdshader")
	_batch("reef_shadows",PlaneMesh.new(),dark,_shadows)
	_groups.clear()
	_shadows.clear()


func _vista(parent: Node3D, pos: Vector3, size: Vector2) -> void:
	var backdrop := MeshInstance3D.new()
	backdrop.name = "BeyondTheReef"
	var quad := QuadMesh.new()
	quad.size = size
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/grotto_depth.gdshader")
	quad.material = mat
	backdrop.mesh = quad
	backdrop.position = pos
	parent.add_child(backdrop)


func _ledge(pos: Vector3, size: Vector3, high := false) -> void:
	_place("reef_crown" if high else "reef_ledge",pos,size)
	var rock := StaticBody3D.new()
	rock.position = pos
	var hull := ConvexPolygonShape3D.new()
	var vertices := PackedVector3Array()
	for i in 12:
		var t := i*TAU/12.
		for h in [0.,.76,1.]:
			var radius := .933 if h<1. else .729
			vertices.append(Vector3(cos(t)*radius,h,sin(t)*radius)*size)
	hull.points = vertices
	var collision := CollisionShape3D.new()
	collision.shape = hull
	rock.add_child(collision)
	add_child(rock)
	if not high: _shade(pos,size.x*1.31,size.z*1.48)


func _cluster(at: Vector3, width: float, n: int, angle: float) -> void:
	_place(GARDENS[n%3],at,Vector3.ONE*width,angle)
	_place(SOFT[n%3],at+Vector3(.331,0,.365)*width,Vector3.ONE*width*.84,angle)
	if is_equal_approx(at.y,BASE):
		_place("shingle",at+Vector3(-.22,0,.29)*width,Vector3.ONE*width*.66,angle)
		_shade(at,width*.99,width*.81)


func populate(vista := true) -> void:
	_rng.seed = 45232
	if vista:
		_vista(self,Vector3(0,4.085,-10.359),Vector2(15.11,7.99))
	_ledge(Vector3(-4.79,BASE,-9.126),Vector3(1.94,1.97,1.107))
	_ledge(Vector3(-5.41,2.131,-9.245),Vector3(1.27,2.069,.934),true)
	_ledge(Vector3(4.836,BASE,-9.08),Vector3(2.095,2.57,1.083))
	_ledge(Vector3(6.086,2.711,-9.37),Vector3(.719,2.087,.783),true)
	_place("treasure_chest",Vector3(-2.6,BASE,-6.8),Vector3.ONE*1.06,13.)
	_place("sunken_castle",Vector3(4.515,2.772,-8.944),Vector3.ONE*1.11,-12.)
	_place("nacre",Vector3(-5.298,4.174,-9.147),Vector3.ONE*1.12,16.)
	_place("driftwood_arch",Vector3(.17,BASE,-7.44),Vector3.ONE,6.)
	_place("diver_helmet",Vector3(2.8,BASE,-5.979),Vector3.ONE*.94,-19.)
	_shade(Vector3(-2.6,BASE,-6.8),1.22,.821)
	_shade(Vector3(2.8,BASE,-5.979),.837,.756)
	for x in [-1.21,1.55]: _shade(Vector3(x,BASE,-7.44),.71,.642)
	# Keep the foreground lanes and the two exit ladders clear.
	for spec in [
		[-5.91,-6.52,1.53,0,17.],[-4.34,-7.27,1.21,1,16.],[-3.31,-7.79,1.1,2,-20.],
		[-1.319,-7.148,.743,2,33.],[1.696,-7.37,.84,1,-12.],[2.866,-7.745,1.175,0,-41.],
		[4.36,-6.886,1.586,2,-25.],[5.91,-6.62,1.23,1,-31.],[6.76,-5.79,.81,0,-18.],
		[-.853,-5.567,.678,0,5.],[1.51,-5.243,.52,1,14.],[-4.17,-5.627,.721,2,43.],
		[-1.37,-9.243,1.31,1,14.],[1.41,-9.132,1.2,2,-13.]
	]:
		_cluster(Vector3(spec[0],BASE,spec[1]),spec[2],spec[3],spec[4])
	_cluster(Vector3(-3.827,2.136,-8.887),.973,2,13.)
	_cluster(Vector3(-5.987,4.125,-9.017),.679,1,30.)
	_cluster(Vector3(3.521,2.719,-8.989),.851,1,-36.)
	_cluster(Vector3(6.03,4.765,-9.36),.893,0,-11.)
	for patch in [
		[-6.79,-9.38,5.26],[-6.62,-7.612,4.53],[-3.428,-9.63,5.921],[-2.02,-9.44,4.015],
		[-.652,-9.699,2.08],[.58,-9.669,2.75],[2.25,-9.52,5.243],[3.417,-9.721,5.84],
		[6.81,-9.444,5.98],[6.61,-7.696,4.814],[-5.42,-7.827,2.924],[4.735,-7.818,2.457],
		[-4.852,-6.044,1.752],[4.205,-6.108,1.213],[-1.941,-7.776,2.028],[1.982,-7.879,1.862]
	]:
		var pos := Vector3(patch[0],BASE,patch[1])
		var large: bool = patch[2]>2.6
		var w := 1.124 if large else .926
		_place("kelp_cluster" if _rng.randf()<.64 else "amber_kelp",pos,Vector3(w,patch[2],w),_rng.randf_range(-35.,35.))
		_place("eelgrass",pos,Vector3.ONE*w,47.)
		_shade(pos,.812,.672)
	# A ragged tide line of shell fragments, starfish, sea urchins and low plants.
	for i in 99:
		var p := Vector3(_rng.randf_range(-6.99,6.99),BASE,_rng.randf_range(-8.01,-4.854))
		if absf(p.x)>4.86 and p.z> -5.63: continue
		if absf(p.x+2.6)<.94 and absf(p.z+6.8)<.82: continue
		if absf(p.x-2.8)<.643 and absf(p.z+5.979)<.621: continue
		var size := _rng.randf_range(.42,1.04)
		var id: String = STONES[i%3] if i%5<3 else ("shingle" if i%5==3 else "eelgrass")
		if absf(p.x)<.803 or p.z> -5.23:
			id = "cockle" if i%3 else "starfish"
		_place(id,p,Vector3.ONE*size,_rng.randf_range(-180.,180.))
		_shade(p,(.64 if id in ["shingle","eelgrass"] else .226)*size,.247*size)
	for item in [[-3.146,-6.018,1.17],[-.24,-6.529,.914],[2.384,-5.376,1.1],[4.016,-5.763,1.04]]:
		_place("starfish",Vector3(item[0],BASE,item[1]),Vector3.ONE*item[2],42.)
	_finish()


func populate_cavern(shelf: Rect2, shelf_y: float, pillars: Array, floor_y: float, cave: Node3D, keep_clear: Array) -> void:
	## Reef for the big cave tank: a planted sand shelf behind the front glass, corals climbing
	## the rock pillars and a few growths on the cave walls.
	_rng.seed = 90817
	var tw := shelf.size.x
	var x0 := shelf.position.x
	var z0 := shelf.position.y
	var clear := func(p: Vector3) -> bool:
		for c in keep_clear:
			if Vector2(p.x - c.x, p.z - c.y).length() < 1.1:
				return false
		return true
	# Shelf: coral clusters toward the drop-off, kelp along it, shells in the front.
	var n := 0
	var x := x0 + 0.4
	while x < x0 + tw - 0.3:
		var p := Vector3(x, shelf_y, z0 + _rng.randf_range(0.05, 0.75))
		if clear.call(p):
			_cluster(p, _rng.randf_range(0.7, 1.25), n, _rng.randf_range(-40., 40.))
		x += _rng.randf_range(1.2, 2.0)
		n += 1
	for i in 9:
		var p := Vector3(_rng.randf_range(x0, x0 + tw), shelf_y, z0 + _rng.randf_range(0.0, 0.5))
		if not clear.call(p): continue
		var w := _rng.randf_range(.85, 1.1)
		_place("kelp_cluster" if i % 3 else "amber_kelp", p, Vector3(w, _rng.randf_range(3.0, 6.0), w), _rng.randf_range(-35., 35.))
		_shade(p, .8, .66)
	for i in 46:
		var p := Vector3(_rng.randf_range(x0, x0 + tw), shelf_y, _rng.randf_range(z0 + 0.6, z0 + shelf.size.y))
		if not clear.call(p): continue
		var size := _rng.randf_range(.42, 1.0)
		var id: String = STONES[i % 3] if i % 4 else ("shingle" if i % 8 else "eelgrass")
		_place(id, p, Vector3.ONE * size, _rng.randf_range(-180., 180.))
		_shade(p, (.64 if id in ["shingle","eelgrass"] else .226) * size, .247 * size)
	_place("treasure_chest", Vector3(x0 + tw * 0.28, shelf_y, z0 + shelf.size.y * 0.55), Vector3.ONE * .9, 18.)
	_place("diver_helmet", Vector3(x0 + tw * 0.74, shelf_y, z0 + shelf.size.y * 0.45), Vector3.ONE * .9, -24.)
	# Pillars: rings of coral and soft growths spiralling up, a crown of reef on top, kelp at the foot.
	for pi in pillars.size():
		var pil: Vector4 = pillars[pi]
		var base := Vector3(pil.x, floor_y, pil.y)
		var h := 0.9
		var k := 0
		while h < pil.w - 0.5:
			for j in 5:
				var a := TAU * (j / 5.0) + h * 0.9 + pi
				var out := Vector3(cos(a), 0, sin(a))
				var r := pil.z * (1.0 + 0.45 * pow(1.0 - h / pil.w, 3.0)) * 0.92
				var id: String = (GARDENS if (k + j) % 3 else SOFT)[(k + j) % 3]
				_grow_on(id, base + out * r + Vector3.UP * (h + _rng.randf_range(-0.2, 0.2)), out, _rng.randf_range(0.45, 0.8), _rng.randf_range(0, TAU))
			h += _rng.randf_range(0.8, 1.15)
			k += 1
		_place_xf(GARDENS[pi % 3], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * pil.z * 1.15), base + Vector3.UP * (pil.w - 0.15)))
		_place_xf(SOFT[(pi + 1) % 3], Transform3D(Basis(Vector3.UP, 1.2).scaled(Vector3.ONE * pil.z * 0.8), base + Vector3(0.3, pil.w - 0.25, 0.2)))
		for j in 4:
			var a := TAU * j / 4.0 + 0.5
			var p := base + Vector3(cos(a), 0, sin(a)) * pil.z * 1.6
			_place("kelp_cluster" if j % 2 else "amber_kelp", p, Vector3(1.0, _rng.randf_range(2.5, 4.5), 1.0), _rng.randf_range(-35., 35.))
	# Attach colonies to actual displaced rock vertices, well away from the ladders.
	for rock in cave.get_children():
		if not rock is MeshInstance3D: continue
		var amount := 0
		match str(rock.name):
			"BackCliff": amount = 88
			"UnderShelfWall": amount = 35
			"SideWall-1","SideWall1": amount = 28
			"ShelfDropOff": amount = 18
			"CoralPillar0","CoralPillar1": amount = 14
		if amount==0: continue
		var data: Array = rock.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var anchors: Array[Vector3] = []
		for trial in amount*6:
			if anchors.size()>=amount: break
			var pick := _rng.randi_range(0,points.size()-1)
			var at := points[pick]
			var out := normals[pick].normalized()
			if at.y>7.5 or at.y<floor_y+.22 or not clear.call(at) or out.y<-.62: continue
			var near := false
			for anchor in anchors:
				if anchor.distance_squared_to(at)<.52:
					near = true
					break
			if near: continue
			anchors.append(at)
			var k := anchors.size()
			var size := _rng.randf_range(.32,.95)
			var id := "petal_"+str(k%3)
			if k%4==0: id = SOFT[k%3]
			elif k%5==0: id = GARDENS[k%3]
			_grow_on(id,at-out*.046,out,size,_rng.randf_range(-.5,.5))
			if k%3==1:
				_grow_on("orchid" if k%2 else "lagoon",at,out,size*.59,.7)
	_finish()


func exhibit(parent: Node3D, idx: int) -> void:
	_vista(parent,Vector3(0,1.508,-.382),Vector2(1.776,1.119))
	var side := 1. if idx%2==0 else -1.
	var a := Vector3(-side*.516,WALL,-.128)
	var b := Vector3(side*.576,WALL,-.169)
	_place(GARDENS[idx%3],a,Vector3.ONE*(.407+.037*(idx%4)),side*16.)
	_place("mini_kelp" if idx%4 else "amber_kelp",b,Vector3(.389,.72+.049*(idx%3),.332),side*12.)
	_place(SOFT[(idx+1)%3],Vector3(.39*side,WALL,.015),Vector3.ONE*.534)
	_place("shingle",Vector3(-.235*side,WALL,.035),Vector3.ONE*.431)
	_place(STONES[idx%3],Vector3(.176*side,WALL,.126),Vector3.ONE*.572,31.*idx)
	_place("eelgrass",Vector3(-side*.709,WALL,.046),Vector3.ONE*.368,32.)
	_place("cockle",Vector3(-side*.067,WALL,.23),Vector3.ONE*.567,-14.)
	_place("shingle",Vector3(.603*side,WALL,-.054),Vector3.ONE*.416)
	if idx%3==1:
		_place("urchin",Vector3(-.299*side,WALL,.173),Vector3.ONE*.467)
	if idx%3==2:
		_place("starfish",Vector3(-.294*side,WALL,.206),Vector3.ONE*.361)
	_shade(a,.365,.266)
	_shade(b,.33,.26)
	_finish()
