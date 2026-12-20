extends SceneTree
## Regenerate after prize_contacts.gd or a change in the arcade layout.
## Choose the best of several landing sites offline. Only the deal order, pose
## and XZ locations are stored. Each save gets its own gravity simulation.
const PrizeGravity := preload("res://scripts/arcade_room/PrizeGravity.gd")
var gravity: PrizeGravity
var rng := RandomNumberGenerator.new()
var p_type := PackedInt32Array()
var deal := PackedVector4Array()
const MOUNDS := [Vector4(-2.3, 3.5, 2.1, 1.05), Vector4(2.2, 2.7, 1.8, 0.85), Vector4(0.3, 5.7, 1.4, 0.6),
	Vector4(-4.6, 0.6, 1.1, 0.4), Vector4(3.9, 6.2, 1.1, 0.4), Vector4(-0.8, 1.6, 0.9, 0.3)]
var floor_bounds := Rect2(-7.3, -0.6, 14.6, 9.0)
var blockers: Array[Rect2] = []
var spills: Array = []                 # {pos: Vector3, dir: Vector3, count: int}
var scatter_share := 0.085


func _initialize() -> void:
	rng.seed = 9999
	for r in [Rect2(-8, 1.6, 1.5, 4.5), Rect2(4.9, 2.0, 3.1, 4.0), Rect2(-1.6, 8.0, 3.2, 1.0), Rect2(-7.2, 7.5, 4.4, 1.5),
			Rect2(2.8, 7.55, 5.2, 1.45), Rect2(6.0, 6.6, 2.0, 1.1), Rect2(-7.9, 6.45, 1.3, 1.3), Rect2(-7.3, 0.2, 1.85, 1.4), Rect2(-6.2, -1.2, 1.6, 1.6), Rect2(-4.3, -1.1, 1.1, 1.1),
			Rect2(-3.3, -1.4, 6.6, 0.5), Rect2(3.4, -1.1, 0.8, 0.8), Rect2(-5.2, 6.1, 1.2, 1.1), Rect2(4.4, 0.1, 1.2, 1.1)]:
		blockers.append(r)
	spills = [{"pos": Vector3(-4.1, 0, 6.8), "dir": Vector3(0.94, 0, 0.34), "count": 450},
		{"pos": Vector3(4.5, 0, 0.8), "dir": Vector3(-0.94, 0, -0.34), "count": 450}]
	var ids: Array[int] = []
	for t in PrizeCatalog.REGULAR:
		for j in PrizeCatalog.PER_TYPE:
			ids.append(p_type.size())
			p_type.append(t)
	var total := ids.size()
	gravity = PrizeGravity.new(total)
	for a in range(ids.size() - 1, 0, -1):
		var b := rng.randi_range(0, a)
		var t := ids[a]
		ids[a] = ids[b]
		ids[b] = t
	var cur := 0
	var n_scatter := int(ids.size() * scatter_share)
	for q in n_scatter:
		_place(ids[cur], _free_floor_point(), 0.64, true)
		cur += 1
	for sp in spills:
		var cnt := mini(int(sp["count"]), ids.size() - cur)
		for q in cnt:
			_place_spill(ids[cur], sp)
			cur += 1
	var vols := []
	var vsum := 0.0
	for md in MOUNDS:
		var v: float = md.z * md.z * md.w
		vols.append(v)
		vsum += v
	for q in range(cur, ids.size()):
		var pick := rng.randf() * vsum
		var mi := 0
		while mi < vols.size() - 1 and pick > vols[mi]:
			pick -= vols[mi]
			mi += 1
		_place_mound(ids[q], MOUNDS[mi])
	var result := Resource.new()
	result.set_meta("deal", deal)
	print("Baked ",deal.size()," prize positions")
	quit(ResourceSaver.save(result,"res://assets/arcade_deal.res",ResourceSaver.FLAG_COMPRESS))


func _free_floor_point() -> Vector3:
	for attempt in 40:
		var x := rng.randf_range(floor_bounds.position.x, floor_bounds.end.x)
		var z := rng.randf_range(floor_bounds.position.y, floor_bounds.end.y)
		if not _blocked(x, z):
			return Vector3(x, 0.0, z)
	return Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(2, 5))


func _blocked(x: float, z: float) -> bool:
	for r in blockers:
		if r.has_point(Vector2(x, z)):
			return true
	return false


func _place(idx: int, target: Vector3, spread: float, scatter := false) -> void:
	var poses: Array = gravity.shapes[p_type[idx]]
	var half := poses.size() >> 1
	var pose := rng.randi_range(0, half - 1) + (0 if scatter or rng.randf() < 0.42 else half)
	var shape: Array = poses[pose]
	var best := INF
	var spot := target
	# Try a few neighbouring hollows to keep the heaps broad and reachable.
	for attempt in 18:
		var p := target
		if attempt > 0:
			var r := spread * sqrt(rng.randf()) * (1.0 if attempt < 8 else 1.8)
			var angle := TAU * rng.randf()
			p += Vector3(cos(angle) * r, 0, sin(angle) * r)
		p = gravity.snap(p)
		if not floor_bounds.has_point(Vector2(p.x, p.z)) or _blocked(p.x, p.z):
			continue
		var h := gravity.landing(p, shape, best)
		if h < best:
			best = h
			spot = p
		if best <= shape[PrizeGravity.BASE] or (attempt >= 7 and best < 1.21):
			break
	# Two short downhill passes nest pieces in the hollows alongside them.
	# Bake these adjustments once, keeping in-game gravity local and vertical.
	for step in [3, 1]:
		if best == INF or best <= shape[PrizeGravity.BASE]:
			break
		var center := spot
		for dir in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var p: Vector3 = gravity.snap(center + dir * gravity.spacing * step)
			if not floor_bounds.has_point(Vector2(p.x, p.z)) or _blocked(p.x, p.z):
				continue
			var h := gravity.landing(p, shape, best)
			if h < best:
				best = h
				spot = p
	if best > 1.29:
		for attempt in 12:
			var p := gravity.snap(_free_floor_point())
			var h := gravity.landing(p, shape, best)
			if h < best:
				best = h
				spot = p
			if best < 0.6:
				break
	gravity.add(idx, spot, shape, best)
	deal.append(Vector4(spot.x, spot.z, p_type[idx], pose))


func _place_mound(idx: int, md: Vector4) -> void:
	var r := md.z * 0.86 * sqrt(rng.randf())
	var a := rng.randf() * TAU
	_place(idx, Vector3(md.x + cos(a) * r, 0, md.y + sin(a) * r), 0.64)


func _place_spill(idx: int, sp: Dictionary) -> void:
	var dir: Vector3 = sp["dir"]
	var side := Vector3(-dir.z, 0, dir.x)
	var dist := 0.15 + pow(rng.randf(), 0.7) * 1.6
	var spread := rng.randf_range(-1.0, 1.0) * (0.25 + dist * 0.45)
	_place(idx, sp["pos"] + dir * dist + side * spread, 0.52)
