extends Node3D
## Run with an empty profile: --headless --fixed-fps 60 res://tests/prize_gravity.tscn
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1


func verify(m: PrizeManager) -> void:
	var visible := 0
	var invalid := 0
	for idx in m.p_state.size():
		if m.p_state[idx] != PrizeManager.S.LOOSE:
			continue
		var p := m.p_pos[idx]
		if p.y < m.gravity.base[idx] - 0.00002 or absf(p.y - m.gravity.support(idx)) > 0.00002:
			invalid += 1
		if m.p_hidden[idx] == 0:
			visible += 1
			var support := m.gravity.bearing(idx)
			if support >= 0 and m.p_hidden[support]:
				invalid += 1
			if m.p_local[idx] >= m._vis[m.p_type[idx]]:
				invalid += 1
		elif not m.gravity.buried(idx):
			invalid += 1
	check(m.gravity.awake.is_empty(), "Stationary stacks should sleep")
	check(invalid == 0, "%d prizes missing support or assigned to incorrect slots" % invalid)
	check(visible == m.visible_count(), "Visible instance count")
	check(m.loose_total() + m.sack_total + m.hopper_total + m.regular_sorted() == 9900, "Prize conservation")


# Catch stale contact data if a model or its display scale changes.
func check_profiles(m: PrizeManager) -> void:
	for t in PrizeCatalog.count():
		var scale_factor := PrizeCatalog.scale_of(t)
		if t >= PrizeCatalog.REGULAR:
			scale_factor *= PrizeCatalog.crane_scale(t)
		var center := PrizeCatalog.center_of(t)
		var mesh := PrizeCatalog.mesh_for(t)
		var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for pose in m.gravity.shapes[t]:
			var basis := Basis.from_euler(pose[0]).scaled(Vector3.ONE * scale_factor)
			var bottom := INF
			var top := -INF
			var bounds := Rect2()
			var first := true
			for v in verts:
				var point := basis * (v - center)
				var h := point.y
				var xz := Vector2(point.x, point.z)
				if first:
					bounds.position = xz
					first = false
				bounds = bounds.expand(xz)
				bottom = minf(bottom, h)
				top = maxf(top, h)
			# A rounded-up silhouette can bridge open space between two prizes.
			var keys: PackedInt32Array = pose[3]
			var spans: PackedVector2Array = pose[4]
			var tight := not keys.is_empty() and keys.size() == spans.size()
			for j in keys.size():
				var x := roundi(float(keys[j]) / m.gravity.stride)
				var z := keys[j] - x * m.gravity.stride
				var probe := Vector2(x, z) * m.gravity.spacing
				if not bounds.grow(0.0001).has_point(probe) or spans[j].x < bottom - 0.0001 or spans[j].y > top + 0.0001:
					tight = false
					break
			check(tight, "Contacts extend outside " + PrizeCatalog.display_name(t))
			check(absf(pose[1] + bottom) < 0.005 and absf(pose[2] - top) < 0.005,
					"Stale contact profile for " + PrizeCatalog.display_name(t))


func _ready() -> void:
	var m := PrizeManager.new()
	add_child(m)
	GameState.prize_room_state = {}
	m.setup(null)
	check_profiles(m)
	verify(m)
	var before := m.p_pos.duplicate()
	check(m.sweep_to_hopper(2600) == 2600, "Remove buried and exposed supports together")
	check(not m.gravity.awake.is_empty(), "Removing supports should wake neighbours")
	m._process(1.0/60)
	var moving := 0
	for idx in m.p_state.size():
		var fall := before[idx].y - m.p_pos[idx].y
		if fall > 0.0:
			moving += 1
		check(fall >= 0.0 and fall < 0.0014, "First frame must accelerate from rest")
	print("Prizes falling on first frame: ",moving)
	check(moving > 0, "Stack should fall over time")
	for j in 100:
		m._process(1.0/60)
	verify(m)
	var point := Vector3(-2.3,0,3.5)
	check(m.vacuum(point, 0.5) > 0, "Vac engages")
	m.sweep_to_hopper(4200)
	for j in 100:
		m._process(1.0/30)
	verify(m)
	m.dump_sack()
	m.sweep_to_hopper(m.loose_total() - 5)
	for j in 80:
		m._process(1.0/60)
	verify(m)
	GameState.prize_room_state = m.export_state()
	var last := PrizeManager.new()
	add_child(last)
	last.setup(null)
	verify(last)
	check(last.loose_total() == 5, "Restore last five")
	last.grab_now(Vector3.ZERO, 20, 5)
	verify(last)
	check(last.visible_count() == 0, "Empty floor")
	for kind in range(30, 33):
		var machine := ClawMachine.new()
		add_child(machine)
		machine.build(kind, kind - 30, 33)
		var toy := machine._prizes.back() as Node3D
		machine._prizes.erase(toy)
		machine._held = toy
		machine._heap.remove(32)
		toy.position.y = ClawMachine.TOP - 0.15
		machine._release_to_heap()
		for j in 80:
			machine._update_falls(1.0/60)
		for k in 33:
			var p := machine._holders[k].position
			check(absf(p.y - machine._heap.support(k)) < 0.00002, "No hovering after a claw slip")
			check(p.y < ClawMachine.TOP, "Clearance for the claw")
	print("Prize gravity checks finished with ",failures," failures")
	get_tree().quit(1 if failures else 0)
