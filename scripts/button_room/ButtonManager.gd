class_name ButtonManager
extends Node3D

## All 18,650 buttons: one MultiMesh per kind, an XZ grid for aiming and grabbing, little flight
## arcs between the floor, Alice's hand and the drawers, Grandma's cookie tins and the rabbit's help.

signal held_changed()
signal button_jarred(type_idx: int, jar: ButtonJar)
signal jar_filled(jar: ButtonJar)

enum S { LOOSE, FLY, HELD, JARRED, IN_TIN, AIR }

const CELL := 0.35
const FLY_TIME := 0.26
const MAX_FLIGHTS := 260

var total := 0
var b_type := PackedInt32Array()
var b_local := PackedInt32Array()
# Drawn buttons occupy slots [0, _vis[t]) of their kind's MultiMesh; buttons in jars or deep in a tin
# sit past the end and cost the GPU nothing (a zero-scaled instance still runs its vertices).
var _owner: Array[PackedInt32Array] = []
var b_buried := PackedByteArray()   # deep in a heap: loose but not drawn until the ones above are taken
const BURY := 0.04
var _vis := PackedInt32Array()
var b_state := PackedInt32Array()
var b_pos := PackedVector3Array()
var b_rot := PackedVector3Array()
var b_scale := PackedFloat32Array()
var b_tin := PackedInt32Array()

var held: Dictionary = {}            # type -> Array[int]
var held_total := 0
var active_type := -1

var jars: Array[ButtonJar] = []
var tins: Array[ButtonTin] = []
var floor_bounds := Rect2(-6.5, -5.8, 13.0, 11.4)
var blockers: Array[Rect2] = []      # furniture footprints the floor piles avoid
var surfaces: Array[Dictionary] = [] # {"rect": Rect2, "y": float, "count": int}
var _tea_spots: Array[Vector2] = []
var mounds: Array[Vector4] = []      # (x, z, radius, height)

var _mm: Array[MultiMeshInstance3D] = []
var _grid := {}
var _in_grid := PackedByteArray()
var _cell_of := PackedInt32Array()
var _flights: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _player: FirstPersonController
var _beams: MultiMeshInstance3D
var _beam_t := 0.0
var _rabbit_t := 0.0
var _loose_by_type := PackedInt32Array()


func setup(player: FirstPersonController) -> void:
	_player = player
	_rng.seed = 18650
	total = ButtonCatalog.total()
	b_type.resize(total); b_local.resize(total); b_state.resize(total); b_tin.resize(total)
	b_buried.resize(total); b_buried.fill(0)
	b_pos.resize(total)
	b_rot.resize(total)
	b_scale.resize(total)
	_in_grid.resize(total)
	_in_grid.fill(0)
	_cell_of.resize(total)
	_loose_by_type.resize(ButtonCatalog.count())
	_loose_by_type.fill(0)
	_build_multimeshes()
	_build_beams()
	_spawn_all()


# ── layout ────────────────────────────────────────────────────────────────

func _build_multimeshes() -> void:
	_vis.resize(ButtonCatalog.count())
	_vis.fill(0)
	for t in ButtonCatalog.count():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ButtonShapes.mesh_for(t)
		mm.instance_count = ButtonCatalog.PER_TYPE
		mm.visible_instance_count = 0
		var own := PackedInt32Array()
		own.resize(ButtonCatalog.PER_TYPE)
		_owner.append(own)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Buttons_%s" % ButtonCatalog.get_type(t)["id"]
		mi.multimesh = mm
		mi.material_override = ButtonShapes.material_for(t)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mm.custom_aabb = AABB(Vector3(-8, -0.5, -8), Vector3(16, 4, 16))
		add_child(mi)
		_mm.append(mi)


func _build_beams() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.004
	cyl.bottom_radius = 0.022
	cyl.height = 0.55
	cyl.radial_segments = 6
	cyl.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.85, 0.5, 0.55)
	cyl.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cyl
	mm.instance_count = 220
	mm.visible_instance_count = 0
	mat.vertex_color_use_as_albedo = true
	_beams = MultiMeshInstance3D.new()
	_beams.multimesh = mm
	_beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beams)


func _free_floor_point(margin := 0.0) -> Vector2:
	for _try in 60:
		var p := Vector2(_rng.randf_range(floor_bounds.position.x, floor_bounds.end.x), _rng.randf_range(floor_bounds.position.y, floor_bounds.end.y))
		var ok := true
		for r in blockers:
			if r.grow(margin).has_point(p):
				ok = false
				break
		if ok:
			return p
	return Vector2.ZERO


func _spawn_all() -> void:
	# Saved jar contents first: the first N buttons of a kind are the ones in its jar.
	var saved: Dictionary = GameState.button_room_state
	var jar_counts := {}
	var jar_of_type := {}
	for entry in saved.get("jars", []):
		var ji := int(entry.get("jar", -1))
		var tp := int(entry.get("type", -1))
		if ji >= 0 and ji < jars.size() and tp >= 0 and tp < ButtonCatalog.count():
			jars[ji].assign_type(tp)
			jar_of_type[tp] = ji
			jar_counts[tp] = clampi(int(entry.get("count", 0)), 0, ButtonCatalog.PER_TYPE)
	var poured: Array = saved.get("poured_tins", [])
	for ti in tins.size():
		tins[ti].poured = poured.has(ti)
		tins[ti].refresh()

	# Who goes where: shuffle all loose buttons, then deal them out to tins, furniture and floor heaps.
	var order := PackedInt32Array()
	var i := 0
	var sorted_total := 0
	for t in ButtonCatalog.count():
		for li in ButtonCatalog.PER_TYPE:
			b_type[i] = t
			b_local[i] = li
			_owner[t][li] = i
			b_tin[i] = -1
			b_scale[i] = float(ButtonCatalog.get_type(t)["size"]) * _rng.randf_range(0.9, 1.1)
			if li < int(jar_counts.get(t, 0)):
				b_state[i] = S.JARRED
				jars[int(jar_of_type[t])].count += 1
				sorted_total += 1
				_hide(i)
			else:
				order.append(i)
			i += 1
	for j in range(order.size() - 1, 0, -1):
		var k := _rng.randi_range(0, j)
		var tmp := order[j]
		order[j] = order[k]
		order[k] = tmp
	var cursor := 0
	# tins
	for ti in tins.size():
		var tin := tins[ti]
		var n := mini(tin.capacity, order.size() - cursor)
		for k in n:
			var bi := order[cursor]
			cursor += 1
			b_tin[bi] = ti
			if tin.poured:
				_place_loose(bi, tin.spill_point(_rng), 0.0, true)
			elif k < tin.visible_top:
				_place_loose(bi, tin.top_point(_rng, k), 0.0, true)
			else:
				b_state[bi] = S.IN_TIN
				_hide(bi)
	# Staggered placement avoids the crockery and keeps the largest buttons clear.
	_tea_spots.clear()
	for row in 15:
		for col in 53:
			var spot := Vector2((col - 26) * 0.058 + (row % 2) * 0.024, Parlour.TABLE_POS.z + (row - 7) * 0.058)
			spot += Vector2(_rng.randf_range(-0.006, 0.006), _rng.randf_range(-0.006, 0.006))
			if Parlour.tea_clear(spot, 0.055):
				_tea_spots.append(spot)
	for j in range(_tea_spots.size() - 1, 0, -1):
		var k := _rng.randi_range(0, j)
		var tmp := _tea_spots[j]
		_tea_spots[j] = _tea_spots[k]
		_tea_spots[k] = tmp
	# furniture tops (tea table, sofa, armchairs…)
	for srf in surfaces:
		var rect: Rect2 = srf["rect"]
		for k in int(srf["count"]):
			if cursor >= order.size():
				break
			var bi := order[cursor]
			cursor += 1
			var p := Vector2(_rng.randf_range(rect.position.x, rect.end.x), _rng.randf_range(rect.position.y, rect.end.y))
			if srf.get("tea", false):
				p = _tea_spots[k % _tea_spots.size()]
			_place_loose(bi, Vector3(p.x, float(srf["y"]), p.y), 0.0, false)
	# scattered singles: a fifth of what is left
	var scatter := int((order.size() - cursor) * 0.11)
	for k in scatter:
		var bi := order[cursor]
		cursor += 1
		var p := _free_floor_point(0.05)
		_place_loose(bi, Vector3(p.x, 0.0, p.y), 0.0, false)
	# heaps
	var remaining := order.size() - cursor
	var vol_total := 0.0
	for m in mounds:
		vol_total += m.z * m.z * m.w
	for mi in mounds.size():
		var m: Vector4 = mounds[mi]
		var share := int(round(remaining * (m.z * m.z * m.w) / vol_total)) if mi < mounds.size() - 1 else order.size() - cursor
		for k in share:
			if cursor >= order.size():
				break
			var bi := order[cursor]
			cursor += 1
			# uniform in the paraboloid's volume: area-weighted radius, height under the surface
			var r := m.z * sqrt(_rng.randf())
			var a := _rng.randf() * TAU
			var top := m.w * (1.0 - (r / m.z) * (r / m.z))
			var y := top * pow(_rng.randf(), 0.55)
			_place_loose(bi, Vector3(m.x + cos(a) * r, y, m.y + sin(a) * r), 0.55, false, top - y > BURY)
	GameState.button_sorted = sorted_total
	GameState.button_progress_updated.emit(sorted_total, total)
	for jar in jars:
		jar.refresh()


func _place_loose(bi: int, at: Vector3, tilt: float, tin_top: bool, buried := false) -> void:
	b_state[bi] = S.LOOSE
	b_pos[bi] = at
	var tilt_amt := tilt if not tin_top else 0.5
	b_rot[bi] = Vector3(_rng.randf_range(-tilt_amt, tilt_amt), _rng.randf() * TAU, _rng.randf_range(-tilt_amt, tilt_amt))
	if _rng.randf() < 0.08 and tilt > 0.0:
		b_rot[bi].x += PI # a few lie face-down in the heaps
	b_buried[bi] = 1 if buried else 0
	if not buried:
		_show(bi)
	_grid_add(bi)
	_loose_by_type[b_type[bi]] += 1


func _xform(bi: int) -> Transform3D:
	var r := b_rot[bi]
	var b := Basis.from_euler(Vector3(r.x, r.y, r.z)).scaled(Vector3.ONE * b_scale[bi])
	return Transform3D(b, b_pos[bi])


func _swap_slots(t: int, a: int, b: int) -> void:
	if a == b:
		return
	var own := _owner[t]
	var ia := own[a]
	var ib := own[b]
	own[a] = ib
	own[b] = ia
	b_local[ia] = b
	b_local[ib] = a


func _show(bi: int) -> void:
	var t := b_type[bi]
	var mm := _mm[t].multimesh
	if b_local[bi] >= _vis[t]:
		_swap_slots(t, b_local[bi], _vis[t])
		_vis[t] += 1
		mm.visible_instance_count = _vis[t]
	mm.set_instance_transform(b_local[bi], _xform(bi))


func _hide(bi: int) -> void:
	var t := b_type[bi]
	if b_local[bi] >= _vis[t]:
		return
	var last := _vis[t] - 1
	var other := _owner[t][last]
	_swap_slots(t, b_local[bi], last)
	_vis[t] = last
	var mm := _mm[t].multimesh
	mm.visible_instance_count = last
	if other != bi:
		mm.set_instance_transform(b_local[other], _xform(other))


# ── grid ──────────────────────────────────────────────────────────────────

func _cell_key(x: float, z: float) -> int:
	return (int(floor(x / CELL)) + 512) * 4096 + (int(floor(z / CELL)) + 512)


func _grid_add(bi: int) -> void:
	if _in_grid[bi] == 1:
		return
	var k := _cell_key(b_pos[bi].x, b_pos[bi].z)
	if not _grid.has(k):
		_grid[k] = PackedInt32Array()
	var arr: PackedInt32Array = _grid[k]
	arr.append(bi)
	_grid[k] = arr
	_in_grid[bi] = 1
	_cell_of[bi] = k


func _grid_remove(bi: int) -> void:
	if _in_grid[bi] == 0:
		return
	var k := _cell_of[bi]
	var arr: PackedInt32Array = _grid.get(k, PackedInt32Array())
	var at := arr.find(bi)
	if at >= 0:
		arr.remove_at(at)
		_grid[k] = arr
	_in_grid[bi] = 0
	if b_buried[bi]:
		b_buried[bi] = 0
		return
	# A buried button from the same patch of heap slides up into the gap.
	for other in arr:
		if b_buried[other] and b_state[other] == S.LOOSE:
			b_buried[other] = 0
			b_pos[other] = b_pos[bi]
			b_rot[other] = b_rot[bi] + Vector3(0.0, 1.7, 0.0)
			_show(other)
			return


func buttons_near(center: Vector3, radius: float, type_filter := -1, max_dy := 0.8) -> Array:
	## Loose buttons within radius (XZ) of center, nearest first.
	var out := []
	var c0 := int(floor((center.x - radius) / CELL))
	var c1 := int(floor((center.x + radius) / CELL))
	var r0 := int(floor((center.z - radius) / CELL))
	var r1 := int(floor((center.z + radius) / CELL))
	for cx in range(c0, c1 + 1):
		for cz in range(r0, r1 + 1):
			var arr: PackedInt32Array = _grid.get((cx + 512) * 4096 + (cz + 512), PackedInt32Array())
			for bi in arr:
				if type_filter >= 0 and b_type[bi] != type_filter:
					continue
				var p := b_pos[bi]
				if absf(p.y - center.y) > max_dy:
					continue
				var d := Vector2(p.x - center.x, p.z - center.z).length()
				if d <= radius:
					out.append([d, bi])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(e): return e[1])


func find_aimed(origin: Vector3, dir: Vector3, hit_t: float) -> int:
	## The loose button the crosshair is on: first one along the ray, near the surface it hits.
	var best := -1
	var best_t := INF
	var seen := {}
	var t0 := maxf(0.2, hit_t - 1.0)
	var t := t0
	while t <= hit_t + 0.06:
		var p := origin + dir * t
		for ox in [-CELL * 0.5, CELL * 0.5]:
			for oz in [-CELL * 0.5, CELL * 0.5]:
				var k := _cell_key(p.x + ox, p.z + oz)
				if seen.has(k):
					continue
				seen[k] = true
				var arr: PackedInt32Array = _grid.get(k, PackedInt32Array())
				for bi in arr:
					var q := b_pos[bi] - origin
					var along := q.dot(dir)
					if along < 0.2 or along > hit_t + 0.12 or along >= best_t:
						continue
					var off := (q - dir * along).length()
					if off < b_scale[bi] * 0.62 + 0.012:
						best_t = along
						best = bi
		t += CELL * 0.45
	return best


# ── hand ──────────────────────────────────────────────────────────────────

func capacity() -> int:
	return GameState.get_button_hand_capacity()


func pick(bi: int, pull := 0, pull_radius := 0.5) -> int:
	## Take an aimed button, plus up to `pull` matching ones nearby. Returns how many.
	if bi < 0 or b_state[bi] != S.LOOSE:
		return 0
	var room := capacity() - held_total
	if room <= 0:
		return 0
	var got := [bi]
	if pull > 0:
		for other in buttons_near(b_pos[bi], pull_radius, b_type[bi]):
			if got.size() > pull or got.size() >= room:
				break
			if other != bi:
				got.append(other)
	for g in got:
		_to_hand(g)
	active_type = b_type[bi]
	held_changed.emit()
	return got.size()


func scoop(center: Vector3, type_idx: int, radius: float, cap: int) -> int:
	var room := mini(cap, capacity() - held_total)
	if room <= 0 or type_idx < 0:
		return 0
	var got := 0
	for bi in buttons_near(center, radius, type_idx, 0.6):
		if got >= room:
			break
		_to_hand(bi)
		got += 1
	if got > 0:
		active_type = type_idx
		held_changed.emit()
	return got


func _to_hand(bi: int) -> void:
	_grid_remove(bi)
	_loose_by_type[b_type[bi]] -= 1
	b_state[bi] = S.FLY
	var t: int = b_type[bi]
	if not held.has(t):
		held[t] = []
	(held[t] as Array).append(bi)
	held_total += 1
	_fly(bi, b_pos[bi], func() -> Vector3: return _player.get_bucket_world_position(), S.HELD, null, 0.0)


func drop_active(at: Vector3, bounds := Rect2(), tea := false) -> int:
	## Put the active kind down as a tidy little heap at `at`.
	if active_type < 0 or not held.has(active_type):
		return 0
	var arr: Array = held[active_type]
	var n := arr.size()
	var hand := _player.get_bucket_world_position()
	var r_max := clampf(0.05 + sqrt(float(n)) * 0.022, 0.08, 0.6)
	if bounds.has_area():
		# Keep the entire pile on the rug, clear of the counter and arch.
		var inside := bounds.grow(-r_max)
		at.x = clampf(at.x, inside.position.x, inside.end.x)
		at.z = clampf(at.z, inside.position.y, inside.end.y)
	for k in n:
		var bi: int = arr[k]
		var r := r_max * sqrt(_rng.randf())
		var a := _rng.randf() * TAU
		var h := (0.04 + 0.002 * n) * (1.0 - (r / r_max) * (r / r_max)) * _rng.randf()
		var dest := at + Vector3(cos(a) * r, minf(h, 0.18), sin(a) * r)
		if tea:
			var flat := Vector2(dest.x, dest.z)
			var centre := Vector2(Parlour.TABLE_POS.x, Parlour.TABLE_POS.z)
			if not Rect2(centre - Vector2(1.58, 0.45), Vector2(3.16, 0.9)).has_point(flat) or not Parlour.tea_clear(flat, 0.05):
				var closest := _tea_spots[0]
				for spot in _tea_spots:
					if spot.distance_squared_to(flat) < closest.distance_squared_to(flat):
						closest = spot
				dest.x = closest.x
				dest.z = closest.y
		b_pos[bi] = hand
		b_rot[bi] = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4))
		_fly(bi, hand, dest, S.LOOSE, null, k * 0.004)
	held.erase(active_type)
	held_total -= n
	_pick_next_active()
	held_changed.emit()
	return n


func deposit(jar: ButtonJar) -> int:
	## Pour every held button of the jar's kind into it (an empty jar takes the kind in hand).
	if jar.full():
		return 0
	var t := jar.type_idx
	if t < 0:
		if active_type < 0 or type_claimed(active_type):
			return 0
		jar.assign_type(active_type)
		t = active_type
	if not held.has(t):
		return 0
	var arr: Array = held[t]
	var n := mini(arr.size(), ButtonCatalog.PER_TYPE - jar.count - jar.incoming)
	var hand := _player.get_bucket_world_position()
	for k in n:
		var bi: int = arr[k]
		jar.incoming += 1
		_fly(bi, hand, jar.mouth_world, S.JARRED, jar, k * 0.006)
	arr = arr.slice(n)
	if arr.is_empty():
		held.erase(t)
	else:
		held[t] = arr
	held_total -= n
	if not held.has(active_type):
		_pick_next_active()
	held_changed.emit()
	return n


func type_claimed(t: int) -> bool:
	for j in jars:
		if j.type_idx == t:
			return true
	return false


func jar_for_type(t: int) -> ButtonJar:
	for j in jars:
		if j.type_idx == t:
			return j
	return null


func cycle_active(step: int) -> void:
	var keys := held_types()
	if keys.is_empty():
		active_type = -1
		return
	var i := keys.find(active_type)
	active_type = keys[posmod(i + step, keys.size())]
	held_changed.emit()


func held_types() -> Array:
	var keys := []
	for k in held.keys():
		if not (held[k] as Array).is_empty():
			keys.append(int(k))
	keys.sort()
	return keys


func held_count(t: int) -> int:
	return (held[t] as Array).size() if held.has(t) else 0


func _pick_next_active() -> void:
	var keys := held_types()
	active_type = keys[0] if not keys.is_empty() else -1


# ── tins ──────────────────────────────────────────────────────────────────

func pour_tin(tin: ButtonTin) -> int:
	if tin.poured:
		return 0
	var ti := tins.find(tin)
	var n := 0
	var mouth := tin.global_position + Vector3(0, 0.22, 0)
	for bi in total:
		if b_tin[bi] != ti:
			continue
		if b_state[bi] == S.IN_TIN or (b_state[bi] == S.LOOSE and _near_tin(bi, tin)):
			if b_state[bi] == S.LOOSE:
				_grid_remove(bi)
				_loose_by_type[b_type[bi]] -= 1
			var dest := tin.spill_point(_rng)
			b_rot[bi] = Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf() * TAU, _rng.randf_range(-0.6, 0.6))
			_fly(bi, mouth, dest, S.LOOSE, null, _rng.randf() * 0.7, 0.55)
			n += 1
	tin.poured = true
	tin.tip()
	return n


func _near_tin(bi: int, tin: ButtonTin) -> bool:
	return Vector2(b_pos[bi].x - tin.global_position.x, b_pos[bi].z - tin.global_position.z).length() < 0.3 and b_pos[bi].y > 0.025


# ── flights ───────────────────────────────────────────────────────────────

func _fly(bi: int, from: Vector3, to, end_state: int, jar: ButtonJar, delay: float, dur := FLY_TIME) -> void:
	b_state[bi] = S.FLY
	b_pos[bi] = from
	_flights.append({"bi": bi, "from": from, "to": to, "end": end_state, "jar": jar, "t": -delay, "dur": dur})


func _process(delta: float) -> void:
	var i := _flights.size() - 1
	var budget := MAX_FLIGHTS
	while i >= 0:
		var f: Dictionary = _flights[i]
		f["t"] = float(f["t"]) + delta
		var u := clampf(float(f["t"]) / float(f["dur"]), 0.0, 1.0)
		var bi: int = f["bi"]
		var to_v = f["to"]
		var dest: Vector3 = to_v.call() if to_v is Callable else to_v
		if u >= 1.0:
			_land(f, dest)
			_flights.remove_at(i)
		elif float(f["t"]) >= 0.0 and budget > 0:
			budget -= 1
			var from: Vector3 = f["from"]
			var p := from.lerp(dest, u)
			p.y += sin(u * PI) * (0.18 + 0.1 * from.distance_to(dest))
			b_pos[bi] = p
			b_rot[bi].y += delta * 9.0
			b_rot[bi].x += delta * 6.0
			_show(bi)
		i -= 1
	_update_beams(delta)
	_rabbit_helper(delta)


func _land(f: Dictionary, dest: Vector3) -> void:
	var bi: int = f["bi"]
	var end: int = f["end"]
	b_state[bi] = end
	match end:
		S.HELD:
			_hide(bi)
		S.LOOSE:
			b_pos[bi] = dest
			b_rot[bi].x = clampf(wrapf(b_rot[bi].x, -PI, PI), -0.45, 0.45)
			_show(bi)
			_grid_add(bi)
			_loose_by_type[b_type[bi]] += 1
		S.JARRED:
			_hide(bi)
			var jar: ButtonJar = f["jar"]
			jar.incoming -= 1
			jar.count += 1
			jar.refresh()
			GameState.button_sorted += 1
			GameState.add_thimbles(1)
			GameState.button_progress_updated.emit(GameState.button_sorted, total)
			button_jarred.emit(b_type[bi], jar)
			if jar.count >= ButtonCatalog.PER_TYPE:
				jar_filled.emit(jar)


# ── Grandma's spectacles & the rabbit ────────────────────────────────────

func ping(type_idx: int, seconds: float) -> int:
	if type_idx < 0:
		return 0
	var mm := _beams.multimesh
	var near := []
	var eye := _player.camera.global_position
	for bi in total:
		if b_state[bi] == S.LOOSE and b_type[bi] == type_idx:
			near.append([b_pos[bi].distance_squared_to(eye), bi])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var n := mini(near.size(), mm.instance_count)
	var col: Color = ButtonCatalog.color(type_idx).lightened(0.3)
	for k in n:
		var bi: int = near[k][1]
		mm.set_instance_transform(k, Transform3D(Basis(), b_pos[bi] + Vector3(0, 0.29, 0)))
		mm.set_instance_color(k, Color(col.r, col.g, col.b, 0.75))
	mm.visible_instance_count = n
	_beam_t = seconds
	return near.size()


func _update_beams(delta: float) -> void:
	if _beam_t <= 0.0:
		return
	_beam_t -= delta
	if _beam_t <= 0.0:
		_beams.multimesh.visible_instance_count = 0


func _rabbit_helper(delta: float) -> void:
	var interval := GameState.get_button_rabbit_interval()
	if interval <= 0.0:
		return
	_rabbit_t += delta
	if _rabbit_t < interval:
		return
	_rabbit_t = 0.0
	# A button of a kind that already has a jar (and room in it) hops home.
	var open := []
	for j in jars:
		if j.type_idx >= 0 and not j.full() and _loose_by_type[j.type_idx] > 0:
			open.append(j)
	if open.is_empty():
		return
	var jar: ButtonJar = open[_rng.randi_range(0, open.size() - 1)]
	var start := _rng.randi_range(0, total - 1)
	for k in total:
		var bi := (start + k * 7919) % total
		if b_state[bi] == S.LOOSE and b_type[bi] == jar.type_idx:
			_grid_remove(bi)
			_loose_by_type[b_type[bi]] -= 1
			jar.incoming += 1
			_fly(bi, b_pos[bi], jar.mouth_world, S.JARRED, jar, 0.0, 0.9)
			return


func loose_count(t: int) -> int:
	return _loose_by_type[t]


func export_state() -> Dictionary:
	var arr := []
	for i in jars.size():
		if jars[i].type_idx >= 0:
			arr.append({"jar": i, "type": jars[i].type_idx, "count": jars[i].count + jars[i].incoming})
	var poured := []
	for i in tins.size():
		if tins[i].poured:
			poured.append(i)
	return {"jars": arr, "poured_tins": poured}
