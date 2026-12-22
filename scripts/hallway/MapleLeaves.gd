extends MultiMeshInstance3D
## A folded maple blade shared by the crown, the drifting leaves and the ground litter.
const WIND := preload("res://assets/shaders/maple.gdshader")
const GOLD := ["ffc044","e88732","bd4220","fa9f31","d44f24","ef792c","ffc355"]
const GREEN := ["70974c","517236","829453","3d714e","729763","96ab56"]
const COUNT := 88
var _blade: ArrayMesh
var _clock := 0.0
var _releases: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 1019
	_blade = _make_maple()
	name = "OctoberWind"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_maple() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Half-outline, from the stalk to the tip. Each wedge catches a slightly different light.
	var edge: Array[Vector2] = [Vector2(0,.31), Vector2(.26,.38), Vector2(.23,.255),
		Vector2(.468,.176), Vector2(.414,.102), Vector2(.552,-.115),
		Vector2(.396,-.087), Vector2(.36,-.194), Vector2(.178,-.096),
		Vector2(.251,-.412), Vector2(.127,-.355), Vector2(0,-.622)]
	for side in [-1.,1.]:
		var center := Vector3(0,.066,.094)
		for i in edge.size()-1:
			var a := edge[i]
			var b := edge[i+1]
			var p := Vector3(a.x*side,.013+.046*a.x+.026*sin(i*2.62),a.y)
			var q := Vector3(b.x*side,.013+.046*b.x+.026*sin((i+1)*2.62),b.y)
			var shade := .81+.14*cos(i*1.49+side)
			_triangle(surface,center,p,q,.61,shade,1.)
			if i in [3,5,9]:
				var tip := center.lerp(p,.869)
				_triangle(surface, center+Vector3(0,.007,-.017),tip+Vector3.UP*.006,center+Vector3(0,.007,.017),1.,1.,1.)
		_triangle(surface, Vector3(side*.012,.079,.12),Vector3(0,.034,-.616),Vector3(0,.079,.12),1.,1.,1.)
		_triangle(surface, Vector3(side*.014,.079,.114),Vector3(.018,.011,.582),Vector3(0,.079,.114),.65,.41,.81)
	return surface.commit()


func _triangle(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3, ca: float,cb: float,cc: float) -> void:
	var n := (b-a).cross(c-a).normalized()
	st.set_normal(n if n.y>0. else -n)
	st.set_color(Color(ca,ca,ca))
	st.add_vertex(a)
	st.set_color(Color(cb,cb,cb))
	st.add_vertex(b)
	st.set_color(Color(cc,cc,cc))
	st.add_vertex(c)


func _batch(count: int, sway: float, falling := false) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = _blade
	batch.instance_count = count
	var mat := ShaderMaterial.new()
	mat.shader = WIND
	mat.set_shader_parameter("sway",sway)
	if falling:
		material_override = mat
	else:
		var branch := MultiMeshInstance3D.new()
		branch.multimesh = batch
		branch.material_override = mat
		branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(branch)
	return batch


func crown(frame: Transform3D, tips: Array[Vector3], autumn: bool, near: bool) -> void:
	var palette := GOLD if autumn else GREEN
	var count := 99 if near else 39
	var batch := _batch(count*tips.size(),1.)
	for j in tips.size():
		var tip := tips[j]
		var hue := _rng.randi()%palette.size()
		for k in count:
			var a := 2.4*k+j
			var v := (k+.5)*2./count-1.
			var r := sqrt(1.-v*v)
			var offset := Vector3(cos(a)*r, v*.77, sin(a)*r)*_rng.randf_range(.607,.957)
			var place := frame*(tip+offset)
			var pitch := acos(v)+_rng.randf_range(-.57,.57)
			var spin := _rng.randf_range(0.,TAU)
			var axes := Basis.from_euler(Vector3(pitch,PI*.5-a,0))*Basis(Vector3.UP,spin)
			var size := _rng.randf_range(.257,.468) if near else _rng.randf_range(.365,.627)
			var xf := Transform3D(axes.scaled(Vector3.ONE*size),place)
			var i := j*count+k
			batch.set_instance_transform(i,xf)
			var color := Color(palette[(hue+_rng.randi_range(0,2))%palette.size()])
			batch.set_instance_color(i,color.darkened(.11-.10*v))
			if near and autumn and k%7==0 and offset.y<.14:
				_releases.append(place)


func litter(points: Array[Transform3D]) -> void:
	var batch := _batch(points.size(),0.)
	for i in points.size():
		batch.set_instance_transform(i,points[i])
		batch.set_instance_color(i,Color(GOLD[i%GOLD.size()]))


func start() -> void:
	multimesh = _batch(COUNT,0.,true)
	for i in COUNT:
		multimesh.set_instance_color(i,Color(GOLD[i%GOLD.size()]))
	_process(0.)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _releases.is_empty() or not multimesh:
		return
	_clock += delta
	for i in COUNT:
		multimesh.set_instance_transform(i, leaf_pose(i))


func leaf_pose(i: int) -> Transform3D:
	var seed := i*2.39996
	var seconds := 8.2 + 1.76*sin(seed)
	var phase := fposmod(_clock/seconds+i*.618034,1.)
	var u := minf(phase/.828,1.)
	var p := _releases[(i*47)%_releases.size()]
	var gust := sin(_clock*1.4 + p.z*.39)
	var glide := sin(seed+u*12.3)
	var travel := smoothstep(.0,.99,u)
	var drift := Vector2(-2.38-1.96*cos(seed),1.54*sin(seed*.57))
	if p.z < -21.:
		drift.x *= .39
		drift.y = absf(drift.y)+1.23
	var wave := sin(PI*u)
	var x := p.x+drift.x*travel+wave*(glide*.44+.45*gust)
	var z := p.z+drift.y*travel+wave*.56*cos(seed+u*10.)
	# Land on the lawn, clear of the parked car and garage.
	var edge := 13.67 if p.z < -21. else 11.32 - 2.59*smoothstep(-14.25,-13.35,z)
	x = maxf(x,edge)
	var ground := .025 if x<11.8 and z > -23.2 else -.014
	var y := lerpf(p.y,ground,u)+wave*.128*glide
	var flutter := 1.-smoothstep(.85,1.,u)
	var b := Basis.from_euler(Vector3((.68+glide*.96)*flutter,seed+u*8.4,flutter*1.16*sin(seed+u*18.)))
	var size := (.135+.045*cos(seed))*smoothstep(0.,.042,phase)*(1.-smoothstep(.92,1.,phase))
	return Transform3D(b.scaled(Vector3.ONE*size),Vector3(x,y,z))
