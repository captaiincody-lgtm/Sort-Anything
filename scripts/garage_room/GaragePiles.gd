extends RefCounted
## Loose pieces stay in MultiMeshes. Cache intersections on the horizontal plane so
## removing a support only needs a bottom-up height pass. No sleeping physics bodies.

# Rectangles occupied by the fixed furniture and props, in floor X/Z.
const BLOCKED := [
	Rect2(-2.97, -2.09, .44, .7), Rect2(-2.56, -.69, .71, .66),
	Rect2(-1.61, -1.18, .84, .95), Rect2(1.19, .51, .98, .98),
	Rect2(1.82, -.59, .46, .47), Rect2(2.34, 1.52, .86, .86),
	Rect2(.43, 1.8, .92, .69), Rect2(-2.98, 2.02, 1.14, .94),
	Rect2(-1.29, 3.28, .8, .57), Rect2(1.45, 2.88, 1.02, 1.02),
	Rect2(2.39, 3.01, .85, .6), Rect2(-2.88, 3.02, 1.35, .82),
	Rect2(2.78, .55, .46, .8),
]
const FLOOR := Rect2(-2.72, -3.076, 5.76, 6.78)
# Leave room for the vise, cord coil and the pegboard.
const TOP := Rect2(-.78, -3.86, 1.985, .56)

class Piece:
	var center: Vector2
	var axis: Vector2
	var across: Vector2
	var half: Vector2
	var bounds: Rect2
	var bottom: float
	var height: float
	var surface: float
	var below: Array[int] = []
	var rest: float
	var speed := 0.0

	func span(direction: Vector2) -> float:
		return absf(axis.dot(direction)) * half.x + absf(across.dot(direction)) * half.y

	func overlaps(other: Piece) -> bool:
		var d := other.center - center
		return bounds.intersects(other.bounds) \
			and absf(d.dot(axis)) < half.x + other.span(axis) \
			and absf(d.dot(across)) < half.y + other.span(across) \
			and absf(d.dot(other.axis)) < other.half.x + span(other.axis) \
			and absf(d.dot(other.across)) < other.half.y + span(other.across)

var pieces: Array[Piece] = []
var order: Array[int] = []
var falling: Array[int] = []
var moved: Array[int] = []


func setup(transforms: Array[Transform3D], boxes: Array[AABB], ids: PackedInt32Array) -> void:
	pieces.resize(ids.size())
	# Wide flat pieces go underneath the hand tools, small hardware scatters last.
	order.assign(range(ids.size()))
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa := boxes[ids[a]].size
		var sb := boxes[ids[b]].size
		var area_a := sa.x * sa.z
		var area_b := sb.x * sb.z
		return a < b if area_a == area_b else area_a > area_b)
	var sequence := order.duplicate()
	order.clear()
	for i in sequence:
		transforms[i] = _place(i, transforms[i], boxes[ids[i]])


func _place(i: int, t: Transform3D, box: AABB, restore := false, state := PackedInt32Array()) -> Transform3D:
	var p := Piece.new()
	var offset := t.basis.orthonormalized() * box.get_center()
	var want := Vector2(t.origin.x + offset.x, t.origin.z + offset.z)
	p.surface = t.origin.y
	p.bottom = box.position.y
	p.height = box.size.y
	p.axis = Vector2(t.basis.x.x, t.basis.x.z).normalized()
	p.across = p.axis.orthogonal()
	p.half = Vector2(box.size.x, box.size.z) * .5
	var extent := p.axis.abs() * p.half.x + p.across.abs() * p.half.y
	var area := TOP if p.surface > 0.0 else FLOOR
	var best := INF
	want = want.clamp(area.position + extent, area.end - extent)
	var chosen := area.get_center()
	# Look locally first. Prefer a wider resting place over a stack on a bottle cap.
	for attempt in (1 if restore else 160):
		var distance := sqrt(float(attempt)) * (.048 if attempt < 20 else .102)
		var candidate := want + Vector2.from_angle(attempt * 2.4 + i) * distance
		p.center = candidate.clamp(area.position + extent, area.end - extent)
		p.bounds = Rect2(p.center - extent, extent * 2.0)
		if p.surface == 0.0 and _blocked(p.bounds):
			continue
		var rise := 0.0
		var overhang := 0.0
		for j in order:
			if not state.is_empty() and state[j] != 0:
				continue
			var q := pieces[j]
			if q.surface != p.surface or not p.overlaps(q):
				continue
			if q.rest + q.height > rise:
				rise = q.rest + q.height
				overhang = 0.0 if q.bounds.has_point(p.center) else rise
		var score := rise + overhang + candidate.distance_to(want) * .23
		if score < best:
			best = score
			chosen = p.center
		if best < .014 or distance * .23 > best:
			break
	p.center = chosen
	p.bounds = Rect2(chosen - extent, extent * 2.0)
	p.rest = 0.0
	for j in order:
		var q := pieces[j]
		if q.surface == p.surface and p.overlaps(q):
			p.below.append(j)
			p.rest = maxf(p.rest, q.rest + q.height)
	pieces[i] = p
	order.append(i)
	t.origin = Vector3(chosen.x - offset.x, p.surface + p.rest - p.bottom, chosen.y - offset.z)
	return t


func _blocked(rect: Rect2) -> bool:
	for obstacle: Rect2 in BLOCKED:
		if rect.intersects(obstacle):
			return true
	return false


func drop(i: int, t: Transform3D, box: AABB, restore: bool, state: PackedInt32Array) -> Transform3D:
	order.erase(i)
	for j in order:
		pieces[j].below.erase(i)
	moved.erase(i)
	moved.append(i)
	return _place(i, t, box, restore, state)


func settle(state: PackedInt32Array, transforms: Array[Transform3D], instant := false) -> void:
	falling.clear()
	for i in order:
		if state[i] != 0:
			continue
		var p := pieces[i]
		p.rest = 0.0
		for j in p.below:
			if state[j] == 0:
				p.rest = maxf(p.rest, pieces[j].rest + pieces[j].height)
		var target := p.surface + p.rest - p.bottom
		# Vector3 components round to float32. Ignore sub-micron differences.
		if instant or target >= transforms[i].origin.y - .000001:
			transforms[i].origin.y = target
			p.speed = 0.0
		else:
			falling.append(i)


func advance(dt: float, transforms: Array[Transform3D], refresh: Callable) -> void:
	for n in range(falling.size() - 1, -1, -1):
		var i := falling[n]
		var p := pieces[i]
		var target := p.surface + p.rest - p.bottom
		var y := transforms[i].origin.y - (p.speed + 4.9 * dt) * dt
		p.speed += 9.8 * dt
		if y <= target:
			y = target
			p.speed = 0.0
			falling.remove_at(n)
		transforms[i].origin.y = y
		refresh.call(i)
