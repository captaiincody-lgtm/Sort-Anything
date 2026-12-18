class_name ButtonShapes
extends RefCounted

## Low-poly button meshes built from 2D outlines (also used for the HUD icons).
## A flat button: bevelled edge, raised rim, dished face with sewing holes.
## Domes are lathed with a shank loop; toggles are little barrels.
## Units: the outline fits a 1 x 1 square; meshes are scaled to the button's diameter.

static var _cache := {}


static func outline(shape: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		"round", "dome":
			for i in 16:
				var a := TAU * i / 16.0
				pts.append(Vector2(cos(a), sin(a)) * 0.5)
		"oval":
			for i in 16:
				var a := TAU * i / 16.0
				pts.append(Vector2(cos(a) * 0.5, sin(a) * 0.37))
		"square":
			var r := 0.13
			for c in 4:
				var cx := 0.5 - r if c in [0, 3] else -0.5 + r
				var cy := 0.5 - r if c < 2 else -0.5 + r
				for k in 4:
					var a := PI * 0.5 * c + PI * 0.5 * k / 3.0
					pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
		"hex":
			for i in 6:
				var a := TAU * i / 6.0 + PI / 6.0
				pts.append(Vector2(cos(a), sin(a)) * 0.5)
		"star":
			for i in 10:
				var a := TAU * i / 10.0 - PI * 0.5
				pts.append(Vector2(cos(a), sin(a)) * (0.5 if i % 2 == 0 else 0.23))
		"flower":
			for i in 24:
				var a := TAU * i / 24.0
				var r := 0.36 + 0.14 * pow(absf(cos(a * 3.0)), 0.6)
				pts.append(Vector2(cos(a), sin(a)) * r)
		"rosette":
			for i in 36:
				var a := TAU * i / 36.0
				pts.append(Vector2(cos(a), sin(a)) * (0.47 + 0.03 * cos(a * 9.0)))
		"heart":
			for i in 22:
				var t := TAU * i / 22.0
				var x := 16.0 * pow(sin(t), 3.0)
				var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
				pts.append(Vector2(x, -y) / 34.0 + Vector2(0, -0.03))
		"teardrop":
			for i in 18:
				var t := TAU * i / 18.0
				var x := 0.5 * sin(t) * pow(sin(t * 0.5), 1.0)
				pts.append(Vector2(x * 0.95, 0.5 * cos(t)))
		"diamond":
			pts = PackedVector2Array([Vector2(0, -0.5), Vector2(0.36, 0), Vector2(0, 0.5), Vector2(-0.36, 0)])
		"spade":
			var heart := outline("heart")
			var flipped := PackedVector2Array()
			for q in heart:
				flipped.append(-q * 0.86 + Vector2(0, -0.07))
			var stem := PackedVector2Array([Vector2(-0.05, 0.1), Vector2(0.05, 0.1), Vector2(0.15, 0.5), Vector2(-0.15, 0.5)])
			pts = _union(flipped, stem)
		"club":
			var blob := PackedVector2Array()
			var first := true
			for c in [Vector2(0, -0.24), Vector2(-0.22, 0.05), Vector2(0.22, 0.05)]:
				var circ := PackedVector2Array()
				for i in 12:
					var a := TAU * i / 12.0
					circ.append(c + Vector2(cos(a), sin(a)) * 0.2)
				blob = circ if first else _union(blob, circ)
				first = false
			blob = _union(blob, PackedVector2Array([Vector2(-0.08, -0.05), Vector2(0.08, -0.05), Vector2(0.08, 0.1), Vector2(-0.08, 0.1)]))
			pts = _union(blob, PackedVector2Array([Vector2(-0.05, 0.1), Vector2(0.05, 0.1), Vector2(0.14, 0.5), Vector2(-0.14, 0.5)]))
		"toggle":
			for i in 16:
				var a := TAU * i / 16.0
				pts.append(Vector2(cos(a) * 0.5, sin(a) * 0.17))
	return _sort_ccw(pts)


static func _sort_ccw(p: PackedVector2Array) -> PackedVector2Array:
	var area := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		p.reverse()
	return p


static func _union(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var res := Geometry2D.merge_polygons(a, b)
	var best := PackedVector2Array()
	for poly in res:
		if not Geometry2D.is_polygon_clockwise(poly) or best.is_empty():
			if (poly as PackedVector2Array).size() > best.size():
				best = poly
	return best


static func _hull_sorted(p: PackedVector2Array) -> PackedVector2Array:
	return Geometry2D.convex_hull(p)


static func _outer_ring(p: PackedVector2Array, n: int) -> PackedVector2Array:
	## Star-shaped silhouette of a blob of points: furthest point in each angular bin.
	var c := Vector2.ZERO
	for q in p:
		c += q
	c /= float(p.size())
	var best := []
	best.resize(n)
	for q in p:
		var d := q - c
		var bin := int(floor(fposmod(d.angle(), TAU) / TAU * n)) % n
		if best[bin] == null or (best[bin] as Vector2).distance_to(c) < q.distance_to(c):
			best[bin] = q
	var out := PackedVector2Array()
	for q in best:
		if q != null:
			out.append(q)
	return out


static func hole_positions(holes: int, shape: String) -> PackedVector2Array:
	var s := 0.1 if shape != "toggle" else 0.0
	match holes:
		2:
			return PackedVector2Array([Vector2(-s, 0), Vector2(s, 0)])
		4:
			return PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s), Vector2(-s, s)])
	return PackedVector2Array()


static func mesh_for(type_idx: int) -> ArrayMesh:
	if _cache.has(type_idx):
		return _cache[type_idx]
	var info := ButtonCatalog.get_type(type_idx)
	var m: ArrayMesh
	match str(info["shape"]):
		"dome":
			m = _dome(info)
		"toggle":
			m = _toggle(info)
		_:
			m = _flat(info)
	_cache[type_idx] = m
	return m


static func _shade(c: Color, k: float) -> Color:
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1))


static func _tint(info: Dictionary, p: Vector2, base: Color) -> Color:
	if info.get("mottle", false):
		var n := sin(p.x * 31.0 + p.y * 17.0) * 0.5 + sin(p.x * 13.0 - p.y * 29.0) * 0.5
		return base.lerp(Color("d99a4a"), clampf(n * 0.6 + 0.35, 0.0, 1.0))
	if info.get("grain", false):
		var g := sin((p.x * 0.6 + p.y) * 70.0) * 0.5 + 0.5
		return _shade(base, 0.88 + 0.22 * g)
	if info.get("pearl", false):
		var a := atan2(p.y, p.x)
		return base.lerp(Color(0.86, 0.92, 1.0) if sin(a * 3.0) > 0.0 else Color(1.0, 0.9, 0.95), 0.35 * absf(sin(a * 3.0)))
	return base


static func _flat(info: Dictionary) -> ArrayMesh:
	var shape := str(info["shape"])
	var o := outline(shape)
	var n := o.size()
	var h := 0.16 # thickness relative to diameter
	var base: Color = info["color"]
	var rimc: Color = info["rim"]
	var eye: Color = info.get("eye", base)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# rings: (scale, height, colour fn)
	var rings := [
		[0.94, 0.0, _shade(base, 0.62)],
		[1.0, h * 0.62, _shade(base, 0.82)],
		[0.93, h, rimc],
		[0.74, h * 0.74, _shade(base, 0.96)],
	]
	var c := Vector2.ZERO
	for p in o:
		c += p
	c /= float(n)
	var ring_pts := []
	for r in rings:
		var row := []
		for p in o:
			var q := c + (p - c) * float(r[0])
			row.append(Vector3(q.x, float(r[1]), q.y))
		ring_pts.append(row)
	for ri in rings.size() - 1:
		var a_row: Array = ring_pts[ri]
		var b_row: Array = ring_pts[ri + 1]
		var ca: Color = rings[ri][2]
		var cb: Color = rings[ri + 1][2]
		for i in n:
			var j := (i + 1) % n
			_quad(st, a_row[i], a_row[j], b_row[j], b_row[i], [_tint(info, Vector2(a_row[i].x, a_row[i].z), ca), _tint(info, Vector2(a_row[j].x, a_row[j].z), ca), _tint(info, Vector2(b_row[j].x, b_row[j].z), cb), _tint(info, Vector2(b_row[i].x, b_row[i].z), cb)])
	# dish (top) fan, slightly sunk
	var top_c := Vector3(c.x, h * 0.70, c.y)
	var dish: Array = ring_pts[3]
	for i in n:
		var j := (i + 1) % n
		var cc := eye if info.has("eye") else _tint(info, c, base)
		_tri(st, dish[i], dish[j], top_c, [_tint(info, Vector2(dish[i].x, dish[i].z), base), _tint(info, Vector2(dish[j].x, dish[j].z), base), cc])
	# bottom fan
	var bot: Array = ring_pts[0]
	var bot_c := Vector3(c.x, 0.0, c.y)
	for i in n:
		var j := (i + 1) % n
		var dc := _shade(base, 0.5)
		_tri(st, bot[j], bot[i], bot_c, [dc, dc, dc])
	# sewing holes: little dark octagons just above the dish
	var holes := hole_positions(int(info.get("holes", 0)), shape)
	var hole_c := _shade(base, 0.28) if base.get_luminance() > 0.25 else Color(0.02, 0.02, 0.03)
	if info.has("eye"):
		hole_c = _shade(eye, 0.4)
	for hp in holes:
		var ctr := Vector3(c.x + hp.x, h * 0.715, c.y + hp.y)
		for k in 6:
			var a0 := TAU * k / 6.0
			var a1 := TAU * (k + 1) / 6.0
			var r := 0.046
			_tri(st, ctr + Vector3(cos(a0) * r, 0, sin(a0) * r), ctr + Vector3(cos(a1) * r, 0, sin(a1) * r), ctr, [hole_c, hole_c, hole_c])
	if info.get("ring", false):
		# an engraved ring just inside the rim
		var rr: Array = []
		for p in o:
			var q := c + (p - c) * 0.80
			rr.append(Vector3(q.x, h * 0.80, q.y))
		var r2: Array = []
		for p in o:
			var q := c + (p - c) * 0.86
			r2.append(Vector3(q.x, h * 0.86, q.y))
		var gc := _shade(rimc, 0.7)
		for i in n:
			var j := (i + 1) % n
			_quad(st, rr[i], rr[j], r2[j], r2[i], [gc, gc, gc, gc])
	st.generate_normals()
	return st.commit()


static func _dome(info: Dictionary) -> ArrayMesh:
	var base: Color = info["color"]
	var rimc: Color = info["rim"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var prof := [[0.47, 0.0], [0.50, 0.05], [0.48, 0.12], [0.40, 0.21], [0.27, 0.27], [0.12, 0.30], [0.0, 0.31]]
	var cols := [_shade(base, 0.55), _shade(base, 0.8), base, base.lerp(rimc, 0.25), base.lerp(rimc, 0.55), rimc, rimc]
	for k in prof.size() - 1:
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var r0: float = prof[k][0]
			var r1: float = prof[k + 1][0]
			var y0: float = prof[k][1]
			var y1: float = prof[k + 1][1]
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p10 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var p01 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var ca: Color = cols[k]
			var cb: Color = cols[k + 1]
			if r1 < 0.001:
				_tri(st, p00, p10, p11, [ca, ca, cb])
			else:
				_quad(st, p00, p10, p11, p01, [ca, ca, cb, cb])
	if info.get("ring", false):
		# embossed star on the crown
		var sc := _shade(rimc, 1.0)
		for i in 5:
			var a := TAU * i / 5.0 - PI * 0.5
			var tip := Vector3(cos(a) * 0.17, 0.305, sin(a) * 0.17)
			var l := Vector3(cos(a - 0.6) * 0.06, 0.312, sin(a - 0.6) * 0.06)
			var r := Vector3(cos(a + 0.6) * 0.06, 0.312, sin(a + 0.6) * 0.06)
			_tri(st, l, tip, r, [sc, sc, sc])
	var bc := _shade(base, 0.45)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		_tri(st, Vector3(cos(a1) * 0.47, 0, sin(a1) * 0.47), Vector3(cos(a0) * 0.47, 0, sin(a0) * 0.47), Vector3.ZERO, [bc, bc, bc])
	st.generate_normals()
	return st.commit()


static func _toggle(info: Dictionary) -> ArrayMesh:
	var base: Color = info["color"]
	var rimc: Color = info["rim"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	var prof := [[-0.5, 0.0], [-0.46, 0.09], [-0.36, 0.14], [-0.06, 0.15], [-0.03, 0.12], [0.03, 0.12], [0.06, 0.15], [0.36, 0.14], [0.46, 0.09], [0.5, 0.0]]
	for k in prof.size() - 1:
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var x0: float = prof[k][0]
			var x1: float = prof[k + 1][0]
			var r0: float = prof[k][1]
			var r1: float = prof[k + 1][1]
			var p00 := Vector3(x0, r0 * (sin(a0) + 1.0), r0 * cos(a0))
			var p10 := Vector3(x0, r0 * (sin(a1) + 1.0), r0 * cos(a1))
			var p11 := Vector3(x1, r1 * (sin(a1) + 1.0), r1 * cos(a1))
			var p01 := Vector3(x1, r1 * (sin(a0) + 1.0), r1 * cos(a0))
			var ring := absf(x0) < 0.07 and absf(x1) < 0.07
			var g0 := sin(x0 * 60.0) * 0.5 + 0.5
			var ca := _shade(base, 0.85 + 0.25 * g0) if not ring else _shade(base, 0.55)
			var cb := ca.lerp(rimc, 0.25 * maxf(0.0, sin(a0)))
			if r0 < 0.001:
				_tri(st, p00, p11, p01, [ca, cb, cb])
			elif r1 < 0.001:
				_tri(st, p00, p10, p11, [ca, ca, cb])
			else:
				_quad(st, p00, p10, p11, p01, [ca, ca, cb, cb])
	st.generate_normals()
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cols: Array) -> void:
	_tri(st, a, b, c, [cols[0], cols[1], cols[2]])
	_tri(st, a, c, d, [cols[0], cols[2], cols[3]])


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cols: Array) -> void:
	# Godot's front faces are clockwise from the viewer: orient every triangle to face outward-ish.
	var n := (c - a).cross(b - a)
	var mid := (a + b + c) / 3.0
	var out := Vector3(mid.x, mid.y - 0.06, mid.z)
	if absf(n.y) > 0.6 * n.length():
		out = Vector3(0, 1 if mid.y > 0.03 else -1, 0)
	if n.dot(out) < 0.0:
		var t := b
		b = c
		c = t
		var tc = cols[1]
		cols[1] = cols[2]
		cols[2] = tc
	st.set_color(cols[0])
	st.add_vertex(a)
	st.set_color(cols[1])
	st.add_vertex(b)
	st.set_color(cols[2])
	st.add_vertex(c)


static func material_for(type_idx: int) -> StandardMaterial3D:
	var info := ButtonCatalog.get_type(type_idx)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.42
	if info.get("metal", false):
		mat.metallic = 0.75
		mat.roughness = 0.28
	elif info.get("gloss", false) or info.get("pearl", false):
		mat.roughness = 0.18
		mat.metallic_specular = 0.8
	mat.rim_enabled = true
	mat.rim = 0.25
	return mat


static func draw_icon(ci: CanvasItem, center: Vector2, size: float, type_idx: int) -> void:
	## 2D icon for the HUD: the same silhouette as the 3D button.
	var info := ButtonCatalog.get_type(type_idx)
	var shape := str(info["shape"])
	var base: Color = info["color"]
	var rimc: Color = info["rim"]
	var o := outline("round" if shape == "dome" else shape)
	var pts := PackedVector2Array()
	for p in o:
		pts.append(center + p * size)
	var outline_col := Color(0.16, 0.08, 0.14)
	var thick := PackedVector2Array()
	for p in o:
		thick.append(center + p * size * 1.12)
	ci.draw_colored_polygon(thick, outline_col)
	ci.draw_colored_polygon(pts, rimc)
	var inner := PackedVector2Array()
	for p in o:
		inner.append(center + p * size * 0.8)
	ci.draw_colored_polygon(inner, base)
	if info.has("eye"):
		ci.draw_circle(center, size * 0.14, info["eye"])
	if shape == "dome":
		ci.draw_circle(center + Vector2(-0.12, -0.12) * size, size * 0.11, rimc)
	for hp in hole_positions(int(info.get("holes", 0)), shape):
		ci.draw_circle(center + hp * size, size * 0.045, outline_col)
