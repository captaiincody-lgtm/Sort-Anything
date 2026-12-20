extends SceneTree
## After reimporting the prize GLBs, run with --headless --script res://art_pipeline/prize_contacts.gd.
## Bake vertical depth intervals in metres. Keep the runtime free of mesh reads.
const STEP := 0.032
const STRIDE := 1024
const COUNT := 20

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
		var samples := {}
		var v := mesh.get_faces()
		var center := mesh.get_aabb().get_center()
		for i in range(0, v.size(), 3):
			var a := (v[i] - center) * size
			var b := (v[i+1] - center) * size
			var c := (v[i+2] - center) * size
			var divisions := maxi(1, ceili(maxf(a.distance_to(b), maxf(a.distance_to(c), b.distance_to(c))) / (STEP * 0.40)))
			for j in divisions + 1:
				for k in divisions + 1 - j:
					var sample := a + (b - a) * (float(j) / divisions) + (c - a) * (float(k) / divisions)
					samples[sample.snapped(Vector3.ONE * 0.003)] = sample
		var shapes := []
		var points := PackedVector3Array(samples.values())
		for n in COUNT:
			var laid := t in [5, 8, 10, 13, 14, 20, 22, 24, 25, 26]
			var pitch := -PI/2 if laid else 0.0
			var roll := 0.0
			if n >= COUNT / 2:
				if t < PrizeCatalog.REGULAR and n % 3 == 0:
					pitch = 0.0 if laid else -PI/2
				pitch += rng.randf_range(-0.45, 0.45)
				roll = rng.randf_range(-0.52, 0.52)
			var rot := Vector3(pitch, n * 2.39996, roll)
			var basis := Basis.from_euler(rot)
			var bins := {}
			var low := INF
			var high := -INF
			for pt in points:
				var p := basis * pt
				low = minf(low,p.y)
				high = maxf(high,p.y)
				var cell := roundi(p.x / STEP) * STRIDE + roundi(p.z / STEP)
				var span: Vector2 = bins.get(cell, Vector2(INF,-INF))
				bins[cell] = Vector2(minf(span.x,p.y),maxf(span.y,p.y))
			shapes.append([rot, -low, high, PackedInt32Array(bins.keys()), PackedVector2Array(bins.values())])
		poses.append(shapes)
	library.set_meta("shapes", poses)
	library.set_meta("step", STEP)
	library.set_meta("stride", STRIDE)
	quit(ResourceSaver.save(library,"res://assets/arcade_contacts.res",ResourceSaver.FLAG_COMPRESS))
