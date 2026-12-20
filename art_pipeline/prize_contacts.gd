extends SceneTree
## After reimporting the prize GLBs, run with --headless --script res://art_pipeline/prize_contacts.gd.
## Bake vertical depth intervals in metres. Keep the runtime free of mesh reads.
const STEP := 0.016
const STRIDE := 1280
const COUNT := 20


## Intersect each vertical probe with the actual triangles. Rounding every
## vertex into the nearest column used to inflate both sides of a contact.
func _rasterize(bins: Dictionary, a: Vector3, b: Vector3, c: Vector3) -> void:
	var u := b - a
	var v := c - a
	var det := u.x * v.z - u.z * v.x
	if absf(det) < 0.000000001:
		return
	var left := ceili(minf(a.x, minf(b.x, c.x)) / STEP)
	var right := floori(maxf(a.x, maxf(b.x, c.x)) / STEP)
	var back := ceili(minf(a.z, minf(b.z, c.z)) / STEP)
	var front := floori(maxf(a.z, maxf(b.z, c.z)) / STEP)
	for ix in range(left, right + 1):
		var x := ix * STEP - a.x
		for iz in range(back, front + 1):
			var z := iz * STEP - a.z
			var s := (x * v.z - z * v.x) / det
			var t := (z * u.x - x * u.z) / det
			if s < -0.00001 or t < -0.00001 or s + t > 1.00001:
				continue
			var h := a.y + u.y * s + v.y * t
			var key := ix * STRIDE + iz
			var limits: Vector2 = bins.get(key, Vector2(INF, -INF))
			bins[key] = Vector2(minf(limits.x, h), maxf(limits.y, h))


## Keep solid parts of the model load-bearing. A stray tag, thread or tip
## should never prop up a bear. Preserve narrow parts on the smallest toys.
func _body(bins: Dictionary) -> Dictionary:
	var body := {}
	for key in bins:
		var span: Vector2 = bins[key]
		if span.y - span.x < 0.009:
			continue
		var neighbours := 0
		var low := INF
		var high := -INF
		for offset in [-1, 1, STRIDE, -STRIDE]:
			var other: Vector2 = bins.get(key + offset, Vector2(INF, -INF))
			if other.y - other.x < 0.009:
				continue
			neighbours += 1
			low = minf(low, other.x)
			high = maxf(high, other.y)
		if neighbours < 2:
			continue
		# Trim isolated spikes without widening the silhouette or filling holes.
		span.x = maxf(span.x, low - 0.007)
		span.y = minf(span.y, high + 0.007)
		if span.y - span.x > 0.008:
			body[key] = span
	return body if body.size() >= 5 else bins


func _initialize() -> void:
	var library := Resource.new()
	var poses := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7629
	for t in PrizeCatalog.count():
		var mesh := PrizeCatalog.mesh_for(t)
		var size := PrizeCatalog.scale_of(t)
		if t >= PrizeCatalog.REGULAR:
			size *= PrizeCatalog.crane_scale(t)
		print(t, " ", mesh.get_aabb().size * size)
		var faces := mesh.get_faces()
		var center := mesh.get_aabb().get_center()
		for i in faces.size():
			faces[i] = (faces[i] - center) * size
		var shapes := []
		for n in COUNT:
			var laid := t in [5, 8, 10, 13, 14, 20, 22, 24, 25, 26]
			var pitch := -PI/2 if laid else 0.0
			var roll := 0.0
			if n >= COUNT / 2:
				if t in [0, 1, 3, 6, 7, 11, 21, 28] and n % 3 != 0:
					pitch = -PI/2
				pitch += rng.randf_range(-0.31, 0.31)
				roll = rng.randf_range(-0.36, 0.36)
			var rot := Vector3(pitch, n * 2.39996, roll)
			var basis := Basis.from_euler(rot)
			var bins := {}
			var low := INF
			var high := -INF
			var rotated := Transform3D(basis, Vector3.ZERO) * faces
			for pt in rotated:
				low = minf(low, pt.y)
				high = maxf(high, pt.y)
			for j in range(0, rotated.size(), 3):
				_rasterize(bins, rotated[j], rotated[j+1], rotated[j+2])
			bins = _body(bins)
			assert(not bins.is_empty())
			shapes.append([rot, -low, high, PackedInt32Array(bins.keys()), PackedVector2Array(bins.values())])
		poses.append(shapes)
	library.set_meta("shapes", poses)
	library.set_meta("step", STEP)
	library.set_meta("stride", STRIDE)
	quit(ResourceSaver.save(library,"res://assets/arcade_contacts.res",ResourceSaver.FLAG_COMPRESS))
