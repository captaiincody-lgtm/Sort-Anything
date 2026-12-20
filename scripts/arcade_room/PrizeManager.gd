class_name PrizeManager
extends Node3D

## Loose prizes (one MultiMesh per kind), the Prize Vac, Alice's prize sack, the Sort-O-Tron hopper
## and the sorted tallies. The Prize Toss (TossStation) draws bundles from the hopper.

signal sack_changed()
signal hopper_changed()
signal sorted_changed(type_idx: int, amount: int)
signal shelf_filled(type_idx: int)

enum S { LOOSE, FLY, GONE }

const CELL := 0.5
const FLY_TIME := 0.32
const BURY := 0.1

# Room-supplied layout (set before setup()).
var floor_bounds := Rect2(-7.4, -6.0, 14.8, 14.0)
var blockers: Array[Rect2] = []
var mounds: Array[Vector4] = []        # x, z, radius, height
var surfaces: Array = []               # {rect: Rect2, y: float, count: int}
var spills: Array = []                 # {pos: Vector3, dir: Vector3, count: int}
var scatter_share := 0.12

var p_type := PackedInt32Array()
var p_local := PackedInt32Array()
var p_state := PackedByteArray()
var p_pos := PackedVector3Array()
var p_rot := PackedVector3Array()
var p_hidden := PackedByteArray()     # buried in a heap: not drawn until a prize above it is taken
var _owner: Array[PackedInt32Array] = []   # per kind: multimesh slot -> prize index
var _vis := PackedInt32Array()             # per kind: slots [0, vis) are drawn

var sorted := PackedInt32Array()
var hopper := PackedInt32Array()
var sack := PackedInt32Array()
var sack_total := 0
var hopper_total := 0

var _mm: Array[MultiMeshInstance3D] = []
var _grid := {}
var _fly: Array = []         # [index, start, t]
var _player: Node3D
var _vac_budget := 0.0
var vac_point := Vector3.ZERO
var vac_on := false
var rng := RandomNumberGenerator.new()


func setup(player: Node3D) -> void:
	_player = player
	rng.seed = 9999
	sorted.resize(PrizeCatalog.count())
	hopper.resize(PrizeCatalog.count())
	sack.resize(PrizeCatalog.count())
	_restore(GameState.prize_room_state)
	_build()
	_spawn()


func _restore(st: Dictionary) -> void:
	sorted.fill(0)
	hopper.fill(0)
	sack.fill(0)
	var s: Array = st.get("sorted", [])
	var h: Array = st.get("hopper", [])
	for i in PrizeCatalog.count():
		if i < s.size():
			sorted[i] = clampi(int(s[i]), 0, PrizeCatalog.amount(i))
		if i < h.size() and i < PrizeCatalog.REGULAR:
			hopper[i] = clampi(int(h[i]), 0, PrizeCatalog.amount(i) - sorted[i])
	hopper_total = 0
	for v in hopper:
		hopper_total += v
	sack_total = 0
	GameState.prize_sorted = sorted_total()


func export_state(extra := {}) -> Dictionary:
	var h := Array(hopper)
	for i in PrizeCatalog.REGULAR:
		h[i] += sack[i]  # whatever is in the sack goes back in the hopper for safe keeping
	var st := {"sorted": Array(sorted), "hopper": h}
	st.merge(extra, true)
	return st


func sorted_total() -> int:
	var n := 0
	for v in sorted:
		n += v
	return n


func regular_sorted() -> int:
	var n := 0
	for i in PrizeCatalog.REGULAR:
		n += sorted[i]
	return n


func shelves_full() -> int:
	var n := 0
	for i in PrizeCatalog.REGULAR:
		if sorted[i] >= PrizeCatalog.PER_TYPE:
			n += 1
	return n


func loose_total() -> int:
	var n := 0
	for st in p_state:
		if st == S.LOOSE:
			n += 1
	return n


# ── build & spawn ──────────────────────────────────────────────────────

func _build() -> void:
	for i in PrizeCatalog.REGULAR:
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = PrizeCatalog.mesh_for(i)
		mmi.multimesh = mm
		mmi.material_override = PrizeCatalog.material()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.name = "Prizes_%s" % PrizeCatalog.get_type(i)["id"]
		add_child(mmi)
		_mm.append(mmi)


func _spawn() -> void:
	var ids: Array[int] = []
	var counts := PackedInt32Array()
	counts.resize(PrizeCatalog.REGULAR)
	for i in PrizeCatalog.REGULAR:
		var n := PrizeCatalog.PER_TYPE - sorted[i] - hopper[i]
		counts[i] = maxi(n, 0)
	var total := 0
	for v in counts:
		total += v
	p_type.resize(total)
	p_local.resize(total)
	p_state.resize(total)
	p_pos.resize(total)
	p_rot.resize(total)
	p_hidden.resize(total)
	p_hidden.fill(0)
	var k := 0
	for i in PrizeCatalog.REGULAR:
		_mm[i].multimesh.instance_count = counts[i]
		for j in counts[i]:
			_mm[i].multimesh.set_instance_color(j, Color.WHITE)
		for j in counts[i]:
			p_type[k] = i
			p_local[k] = j
			p_state[k] = S.LOOSE
			ids.append(k)
			k += 1
	# deal them out: scatter, spills, surfaces, then heaps by volume
	for a in range(ids.size() - 1, 0, -1):
		var b := rng.randi_range(0, a)
		var t := ids[a]
		ids[a] = ids[b]
		ids[b] = t
	var cur := 0
	var n_scatter := int(ids.size() * scatter_share)
	for q in n_scatter:
		_place_floor(ids[cur], _free_floor_point())
		cur += 1
	for sp in spills:
		var cnt := mini(int(sp["count"]), ids.size() - cur)
		for q in cnt:
			_place_spill(ids[cur], sp, float(q) / maxf(cnt, 1))
			cur += 1
	for sf in surfaces:
		var cnt := mini(int(sf["count"]), ids.size() - cur)
		var r: Rect2 = sf["rect"]
		for q in cnt:
			var p := Vector3(rng.randf_range(r.position.x, r.end.x), float(sf["y"]), rng.randf_range(r.position.y, r.end.y))
			_place_floor(ids[cur], p)
			cur += 1
	var vols := []
	var vsum := 0.0
	for md in mounds:
		var v: float = md.z * md.z * md.w
		vols.append(v)
		vsum += v
	for q in range(cur, ids.size()):
		var pick := rng.randf() * vsum
		var mi := 0
		while mi < vols.size() - 1 and pick > vols[mi]:
			pick -= vols[mi]
			mi += 1
		_place_mound(ids[q], mounds[mi] if not mounds.is_empty() else Vector4(0, 0, 1, 0.2))
	_assign_slots(counts)


## Drawn prizes take the first slots of each MultiMesh so buried ones cost nothing to render.
func _assign_slots(counts: PackedInt32Array) -> void:
	_owner.clear()
	_vis.resize(PrizeCatalog.REGULAR)
	var lists := []
	for i in PrizeCatalog.REGULAR:
		lists.append([[], []])
	for idx in p_type.size():
		lists[p_type[idx]][1 if p_hidden[idx] else 0].append(idx)
	for i in PrizeCatalog.REGULAR:
		var own := PackedInt32Array()
		own.resize(counts[i])
		var slot := 0
		for part in lists[i]:
			for idx in part:
				own[slot] = idx
				p_local[idx] = slot
				slot += 1
		_owner.append(own)
		_vis[i] = lists[i][0].size()
		_mm[i].multimesh.visible_instance_count = _vis[i]
		for q in _vis[i]:
			_write(own[q])


func visible_count() -> int:
	var n := 0
	for v in _vis:
		n += v
	return n


func _swap_slots(t: int, a: int, b: int) -> void:
	if a == b:
		return
	var own := _owner[t]
	var ia := own[a]
	var ib := own[b]
	own[a] = ib
	own[b] = ia
	p_local[ia] = b
	p_local[ib] = a
	_owner[t] = own


func _hide(idx: int) -> void:
	var t := p_type[idx]
	var slot := p_local[idx]
	var last := _vis[t] - 1
	if slot > last:
		return
	var other := _owner[t][last]
	_swap_slots(t, slot, last)
	_vis[t] -= 1
	_mm[t].multimesh.visible_instance_count = _vis[t]
	if other != idx:
		_write(other)


func _reveal(idx: int) -> void:
	var t := p_type[idx]
	p_hidden[idx] = 0
	if p_local[idx] < _vis[t]:
		return
	_swap_slots(t, p_local[idx], _vis[t])
	_vis[t] += 1
	_mm[t].multimesh.visible_instance_count = _vis[t]
	_write(idx)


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


func _rest_height(t: int) -> float:
	# rough half-height of a tumbled prize so it sits on (not in) the floor
	return PrizeCatalog.center_of(t).y * PrizeCatalog.scale_of(t) * 0.8


func _place_floor(idx: int, p: Vector3) -> void:
	var t := p_type[idx]
	p_rot[idx] = Vector3(rng.randf_range(-0.4, 0.4) + (PI * 0.5 if rng.randf() < 0.35 else 0.0), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
	p.y += _rest_height(t)
	p_pos[idx] = p
	_grid_add(idx)


func _place_mound(idx: int, md: Vector4) -> void:
	var t := p_type[idx]
	var r := md.z * sqrt(rng.randf())
	var a := rng.randf() * TAU
	var top := md.w * (1.0 - (r / md.z) * (r / md.z))
	var y := top * pow(rng.randf(), 0.75)
	p_rot[idx] = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	p_pos[idx] = Vector3(md.x + cos(a) * r, y + _rest_height(t), md.y + sin(a) * r)
	p_hidden[idx] = 1 if top - y > BURY else 0
	_grid_add(idx)


func _place_spill(idx: int, sp: Dictionary, f: float) -> void:
	var t := p_type[idx]
	var dir: Vector3 = sp["dir"]
	var side := Vector3(-dir.z, 0, dir.x)
	var dist := 0.15 + pow(rng.randf(), 0.7) * 1.6
	var spread := rng.randf_range(-1.0, 1.0) * (0.25 + dist * 0.45)
	var p: Vector3 = sp["pos"] + dir * dist + side * spread
	var top := maxf(0.0, 0.35 * (1.0 - dist / 1.8))
	var h := top * pow(rng.randf(), 0.4)
	p_rot[idx] = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	p_pos[idx] = Vector3(p.x, h + _rest_height(t), p.z)
	p_hidden[idx] = 1 if top - h > BURY else 0
	_grid_add(idx)


func _xform(idx: int) -> Transform3D:
	var t := p_type[idx]
	var b := Basis.from_euler(p_rot[idx]).scaled(Vector3.ONE * PrizeCatalog.scale_of(t))
	return Transform3D(b, p_pos[idx] - b * PrizeCatalog.center_of(t))


func _write(idx: int) -> void:
	if p_state[idx] == S.GONE:
		_hide(idx)
		return
	if p_local[idx] >= _vis[p_type[idx]]:
		return
	_mm[p_type[idx]].multimesh.set_instance_transform(p_local[idx], _xform(idx))


func _key(x: float, z: float) -> int:
	return (int(floor(x / CELL)) + 512) * 4096 + (int(floor(z / CELL)) + 512)


func _grid_add(idx: int) -> void:
	var k := _key(p_pos[idx].x, p_pos[idx].z)
	if not _grid.has(k):
		_grid[k] = []
	_grid[k].append(idx)


func _grid_remove(idx: int) -> void:
	var k := _key(p_pos[idx].x, p_pos[idx].z)
	if _grid.has(k):
		_grid[k].erase(idx)


## Loose prizes within radius of a point (closest first), up to max_n.
func loose_near(center: Vector3, radius: float, max_n := 99999) -> Array[int]:
	var out: Array[int] = []
	var d2s := []
	var c0 := int(floor((center.x - radius) / CELL))
	var c1 := int(floor((center.x + radius) / CELL))
	var r0 := int(floor((center.z - radius) / CELL))
	var r1 := int(floor((center.z + radius) / CELL))
	var rr := radius * radius
	for cx in range(c0, c1 + 1):
		for cz in range(r0, r1 + 1):
			var k := (cx + 512) * 4096 + (cz + 512)
			if not _grid.has(k):
				continue
			for idx in _grid[k]:
				var p := p_pos[idx]
				var d := Vector2(p.x - center.x, p.z - center.z).length_squared()
				if d <= rr and absf(p.y - center.y) < 1.6:
					out.append(idx)
					d2s.append(d + (100.0 if p_hidden[idx] else 0.0))
	if out.size() > max_n:
		var order := range(out.size())
		order.sort_custom(func(a, b): return d2s[a] < d2s[b])
		var trimmed: Array[int] = []
		for q in max_n:
			trimmed.append(out[order[q]])
		return trimmed
	return out


func count_near(center: Vector3, radius: float) -> int:
	return loose_near(center, radius).size()


# ── the Prize Vac ──────────────────────────────────────────────────────

func capacity() -> int:
	return GameState.get_prize_sack_capacity()


func room_in_sack() -> int:
	return capacity() - sack_total - _fly.size()


## Called every frame while LMB is held on the floor. Returns how many prizes started flying.
func vacuum(center: Vector3, delta: float) -> int:
	vac_on = true
	vac_point = center
	_vac_budget += GameState.get_prize_vac_rate() * delta
	var want := mini(int(_vac_budget), room_in_sack())
	if want <= 0:
		_vac_budget = minf(_vac_budget, 3.0)
		return 0
	var got := loose_near(center, GameState.get_prize_vac_radius(), want)
	_vac_budget -= got.size()
	if got.is_empty():
		_vac_budget = minf(_vac_budget, 1.0)
	for idx in got:
		_grid_remove(idx)
		if p_hidden[idx]:
			_reveal(idx)
		else:
			_backfill(idx)
		p_state[idx] = S.FLY
		_fly.append([idx, p_pos[idx], 0.0])
	return got.size()


## A buried prize from the same patch of heap slides up into the gap a taken one leaves.
func _backfill(idx: int) -> void:
	var k := _key(p_pos[idx].x, p_pos[idx].z)
	if not _grid.has(k):
		return
	for other in _grid[k]:
		if p_hidden[other] and p_state[other] == S.LOOSE:
			p_pos[other] = p_pos[idx]
			p_rot[other] = p_rot[idx] + Vector3(0.7, 1.3, 0.4)
			_grid[k].erase(other)
			_grid_add(other)
			_reveal(other)
			return


func _process(delta: float) -> void:
	if _fly.is_empty():
		vac_on = false
		return
	var hand: Vector3 = _player.get_bucket_world_position() if _player and _player.has_method("get_bucket_world_position") else Vector3.ZERO
	var keep: Array = []
	var arrived := false
	for f in _fly:
		var idx: int = f[0]
		f[2] += delta / FLY_TIME
		var u: float = minf(f[2], 1.0)
		var e := u * u
		var start: Vector3 = f[1]
		var mid := start.lerp(hand, 0.5) + Vector3(0, 0.25, 0)
		var p := start.lerp(mid, e).lerp(mid.lerp(hand, e), e)
		p_pos[idx] = p
		p_rot[idx] += Vector3(delta * 7.0, delta * 5.0, 0)
		var mm := _mm[p_type[idx]].multimesh
		var x := _xform(idx)
		x.basis = x.basis.scaled(Vector3.ONE * (1.0 - 0.7 * e))
		mm.set_instance_transform(p_local[idx], x)
		if u >= 1.0:
			p_state[idx] = S.GONE
			_write(idx)
			sack[p_type[idx]] += 1
			sack_total += 1
			arrived = true
		else:
			keep.append(f)
	_fly = keep
	if arrived:
		sack_changed.emit()


func sack_by_category() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(PrizeCatalog.CATEGORIES.size())
	for i in PrizeCatalog.REGULAR:
		out[PrizeCatalog.cat_of(i)] += sack[i]
	return out


## Empty the sack into the Sort-O-Tron. Returns how many went in.
func dump_sack() -> int:
	var n := sack_total
	if n <= 0:
		return 0
	for i in PrizeCatalog.REGULAR:
		hopper[i] += sack[i]
		sack[i] = 0
	hopper_total += n
	sack_total = 0
	sack_changed.emit()
	hopper_changed.emit()
	return n


## Take a bundle out of the hopper: a random kind (weighted by how many are in there), up to max_n of it.
func draw_bundle(max_n: int) -> Vector2i:
	if hopper_total <= 0:
		return Vector2i(-1, 0)
	var pick := rng.randi_range(1, hopper_total)
	var t := 0
	while t < PrizeCatalog.REGULAR - 1 and pick > hopper[t]:
		pick -= hopper[t]
		t += 1
	var n := mini(max_n, hopper[t])
	hopper[t] -= n
	hopper_total -= n
	hopper_changed.emit()
	return Vector2i(t, n)


func return_bundle(t: int, n: int) -> void:
	if t < 0 or n <= 0:
		return
	hopper[t] += n
	hopper_total += n
	hopper_changed.emit()


func add_sorted(t: int, n: int) -> void:
	var before := sorted[t]
	sorted[t] = mini(sorted[t] + n, PrizeCatalog.amount(t))
	var added := sorted[t] - before
	if added <= 0:
		return
	GameState.prize_sorted = sorted_total()
	GameState.prize_progress_updated.emit(GameState.prize_sorted, GameState.prize_total)
	sorted_changed.emit(t, added)
	if sorted[t] >= PrizeCatalog.amount(t) and before < PrizeCatalog.amount(t):
		shelf_filled.emit(t)


## Debug/test helper: vacuum instantly (no flight).
func grab_now(center: Vector3, radius: float, max_n: int) -> int:
	var got := loose_near(center, radius, mini(max_n, capacity() - sack_total))
	for idx in got:
		_grid_remove(idx)
		if not p_hidden[idx]:
			_backfill(idx)
		p_state[idx] = S.GONE
		_write(idx)
		sack[p_type[idx]] += 1
		sack_total += 1
	if not got.is_empty():
		sack_changed.emit()
	return got.size()


## TIX-E's helper sweep: pull a few loose prizes straight into the hopper.
func sweep_to_hopper(max_n: int) -> int:
	var n := 0
	for idx in p_state.size():
		if n >= max_n:
			break
		if p_state[idx] == S.LOOSE:
			_grid_remove(idx)
			p_state[idx] = S.GONE
			_write(idx)
			hopper[p_type[idx]] += 1
			hopper_total += 1
			n += 1
	if n > 0:
		hopper_changed.emit()
	return n
