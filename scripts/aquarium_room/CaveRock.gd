class_name CaveRock
extends RefCounted
## Procedural underwater rock for the big aquarium cavern: displaced wall panels, pillars and
## overhang slabs with painted vertex colours (basalt, teal moss, coralline pink, sandy tops).
## Every piece gets an exact trimesh collider so swimmers slide along the rock they see.

const BASALT := Color(0.13, 0.16, 0.21)
const SLATE := Color(0.22, 0.29, 0.35)
const MOSS := Color(0.10, 0.37, 0.36)
const CORALLINE := Color(0.66, 0.30, 0.44)
const SAND := Color(0.55, 0.50, 0.40)

static var _material: ShaderMaterial

static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://assets/shaders/trench.gdshader")
	return _material


static func _noise(seed: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	n.frequency = freq
	return n


static func _paint(world: Vector3, normal: Vector3, tint: FastNoiseLite, cavity := 0.5) -> Color:
	var a := tint.get_noise_3dv(world) * 0.5 + 0.5
	var b := tint.get_noise_3dv(world * 2.3 + Vector3(17, 3, 9)) * 0.5 + 0.5
	var c := BASALT.lerp(SLATE, a)
	c = c.lerp(MOSS, smoothstep(0.55, 0.78, b) * 0.85)
	c = c.lerp(CORALLINE, smoothstep(0.80, 0.92, a * 0.6 + b * 0.5) * 0.9)
	c = c.lerp(SAND, smoothstep(0.55, 0.9, normal.y) * 0.7)
	return c * lerpf(0.45, 1.15, cavity) # crevices darker, knobs catch the light


static func _tri(st: SurfaceTool, tri: Array, outward: Vector3, tint: FastNoiseLite, paint_n: Vector3, cav := [0.5, 0.5, 0.5]) -> void:
	## Emit with Godot's clockwise-front winding so the face looks toward `outward`.
	var n := ((tri[2] as Vector3) - (tri[0] as Vector3)).cross((tri[1] as Vector3) - (tri[0] as Vector3))
	if n.dot(outward) < 0.0:
		tri = [tri[0], tri[2], tri[1]]
		cav = [cav[0], cav[2], cav[1]]
	for i in 3:
		st.set_color(_paint(tri[i], paint_n, tint, cav[i]))
		st.add_vertex(tri[i])


## Rock meshes are the same on every visit, so they (and their collision) are built once and kept.
static var _built := {}


static func _reuse(key: String, parent: Node3D, name: String, collide: bool) -> MeshInstance3D:
	if not _built.has(key):
		return null
	var e: Array = _built[key]
	return _place(e[0], e[1], parent, name, collide)


static func _finish(st: SurfaceTool, parent: Node3D, name: String, collide: bool, key := "") -> MeshInstance3D:
	st.generate_normals()
	var mesh := st.commit()
	var shape: Shape3D = mesh.create_trimesh_shape() if collide else null
	if key != "":
		_built[key] = [mesh, shape]
	return _place(mesh, shape, parent, name, collide)


static func _place(mesh: Mesh, shape: Shape3D, parent: Node3D, name: String, collide: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.name = name + "Body"
		var cs := CollisionShape3D.new()
		cs.shape = shape if shape != null else mesh.create_trimesh_shape()
		body.add_child(cs)
		mi.add_child(body)
	return mi


static func panel(parent: Node3D, name: String, xf: Transform3D, size: Vector2, amp: float, seed: int, step := 0.42, collide := true) -> MeshInstance3D:
	## A rock wall in local XY, bulging toward local +Z (into the water) by 0..amp.
	## Edges stay flat so neighbouring panels meet without gaps.
	var key := "p|%s|%s|%s|%s|%s|%s" % [xf, size, amp, seed, step, collide]
	var hit := _reuse(key, parent, name, collide)
	if hit:
		return hit
	var nx := maxi(2, int(ceil(size.x / step)))
	var ny := maxi(2, int(ceil(size.y / step)))
	var shape := _noise(seed, 0.42)
	var detail := _noise(seed + 101, 1.7)
	detail.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var tint := _noise(seed + 7, 0.45)
	var pts := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			var p := Vector3((u - 0.5) * size.x, (v - 0.5) * size.y, 0.0)
			var w := xf * p
			var edge := smoothstep(0.0, 0.08, minf(minf(u, 1.0 - u), minf(v, 1.0 - v)))
			var h := (shape.get_noise_3dv(w) * 0.5 + 0.5) * 0.8 + (detail.get_noise_3dv(w) * 0.5 + 0.5) * 0.2
			h = clampf(pow(clampf(h, 0.0, 1.0), 1.4) * 1.25, 0.0, 1.0)
			p.z = amp * h * edge
			row.append(p)
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bz := xf.basis.z.normalized()
	for j in ny:
		for i in nx:
			var a: Vector3 = xf * (pts[j][i] as Vector3)
			var b: Vector3 = xf * (pts[j][i + 1] as Vector3)
			var c: Vector3 = xf * (pts[j + 1][i] as Vector3)
			var d: Vector3 = xf * (pts[j + 1][i + 1] as Vector3)
			var ha := (pts[j][i] as Vector3).z / maxf(amp, 0.01)
			var hb := (pts[j][i + 1] as Vector3).z / maxf(amp, 0.01)
			var hc := (pts[j + 1][i] as Vector3).z / maxf(amp, 0.01)
			var hd := (pts[j + 1][i + 1] as Vector3).z / maxf(amp, 0.01)
			_tri(st, [a, c, b], bz, tint, bz, [ha, hc, hb])
			_tri(st, [b, c, d], bz, tint, bz, [hb, hc, hd])
	return _finish(st, parent, name, collide, key)


static func pillar(parent: Node3D, name: String, base: Vector3, height: float, radius: float, seed: int) -> MeshInstance3D:
	## A knobbly column, thicker at the foot, with a rounded broken-off crown.
	var key := "c|%s|%s|%s|%s" % [base, height, radius, seed]
	var hit := _reuse(key, parent, name, true)
	if hit:
		return hit
	var shape := _noise(seed, 0.75)
	var tint := _noise(seed + 7, 0.6)
	var cav := []
	var segs := 22
	var rings := maxi(4, int(height / 0.35))
	var grid := []
	for r in rings + 1:
		var v := float(r) / rings
		var y := v * height
		var row := []
		for k in segs:
			var ang := TAU * k / segs
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var flare := 1.0 + 0.45 * pow(1.0 - v, 3.0)
			var crown := sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, (v - 0.9) / 0.1), 2.0))) if v > 0.9 else 1.0
			var nz := shape.get_noise_3dv(dir * 2.0 + Vector3(0, y * 0.8, 0)) * 0.5 + 0.5
			var rr := radius * flare * crown * (0.66 + 0.7 * nz)
			row.append(base + dir * rr + Vector3(0, y, 0))
			cav.append(nz)
		grid.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		for k in segs:
			var k2 := (k + 1) % segs
			var a: Vector3 = grid[r][k]
			var b: Vector3 = grid[r][k2]
			var c: Vector3 = grid[r + 1][k]
			var d: Vector3 = grid[r + 1][k2]
			var mid := (a + b + c + d) * 0.25
			var out := Vector3(mid.x - base.x, 0.0, mid.z - base.z).normalized()
			var pn := out if r < rings - 1 else Vector3.UP
			var ca: float = cav[r * segs + k]
			var cb: float = cav[r * segs + k2]
			var cc: float = cav[(r + 1) * segs + k]
			var cd: float = cav[(r + 1) * segs + k2]
			_tri(st, [a, c, b], out, tint, pn, [ca, cc, cb])
			_tri(st, [b, c, d], out, tint, pn, [cb, cc, cd])
	# cap
	var top := base + Vector3(0, height, 0)
	for k in segs:
		var a: Vector3 = grid[rings][k]
		var b: Vector3 = grid[rings][(k + 1) % segs]
		_tri(st, [a, top, b], Vector3.UP, tint, Vector3.UP)
	return _finish(st, parent, name, true, key)
