extends RefCounted
## Sleeping vertical stacks shared by the floor and the cranes. Each pose has a
## sampled lower and upper surface. Pins in each XZ column form a linked list,
## so removing a support only wakes prizes immediately above its footprint.
const CONTACTS := preload("res://assets/arcade_contacts.res")
const GRAVITY := 9.81
const SOFTNESS := 0.006
enum { ROTATION, BASE, PEAK, CELLS, SPANS }
var shapes: Array = CONTACTS.get_meta("shapes")
var spacing: float = CONTACTS.get_meta("step")
var stride: int = CONTACTS.get_meta("stride")
var y := PackedFloat32Array()
var base := PackedFloat32Array()
var exposed := PackedInt32Array()
var awake := {}
var _speed := PackedFloat32Array()
var _bearing := PackedInt32Array()
var _first := PackedInt32Array()
var _size := PackedInt32Array()
var _head := PackedInt32Array()
var _offset: int
var _cell := PackedInt32Array()
var _item := PackedInt32Array()
var _over := PackedInt32Array()
var _under := PackedInt32Array()
var _span := PackedVector2Array()


func _init(count: int, crane := false) -> void:
	# Include the footprint beyond the furthest possible centre.
	var extent := 0.75 if crane else 9.0
	_offset = ceili(extent / spacing) * stride
	_head.resize(2 * _offset)
	_head.fill(-1)
	y.resize(count)
	base.resize(count)
	exposed.resize(count)
	_speed.resize(count)
	_bearing.resize(count)
	_first.resize(count)
	_size.resize(count)


func snap(p: Vector3) -> Vector3:
	return Vector3(snappedf(p.x, spacing), p.y, snappedf(p.z, spacing))


func _origin(p: Vector3) -> int:
	return _offset + roundi(p.x / spacing) * stride + roundi(p.z / spacing)


## Test an unoccupied location against the current top surface.
func landing(p: Vector3, shape: Array, cutoff := INF) -> float:
	var h: float = p.y + shape[BASE]
	var cells: PackedInt32Array = shape[CELLS]
	var spans: PackedVector2Array = shape[SPANS]
	var start := _origin(p)
	for j in cells.size():
		var pin: int = _head[start + cells[j]]
		if pin >= 0:
			h = maxf(h, y[_item[pin]] + _span[pin].y - spans[j].x - SOFTNESS)
			if h >= cutoff:
				break
	return h


func add(idx: int, p: Vector3, shape: Array, height: float) -> void:
	var cells: PackedInt32Array = shape[CELLS]
	var spans: PackedVector2Array = shape[SPANS]
	var start := _origin(p)
	base[idx] = p.y + shape[BASE]
	y[idx] = height
	_speed[idx] = 0.0
	# A dropped claw prize keeps its pose. Reuse its detached pins on a slip.
	if _size[idx] == 0:
		_first[idx] = _item.size()
		_size[idx] = cells.size()
		_span.append_array(spans)
		_cell.resize(_span.size())
		_item.resize(_span.size())
		_over.resize(_span.size())
		_under.resize(_span.size())
	assert(_size[idx] == cells.size())
	exposed[idx] = cells.size()
	for j in cells.size():
		var key := start + cells[j]
		var pin := _first[idx] + j
		var prev := _head[key]
		if prev >= 0:
			_over[prev] = pin
			exposed[_item[prev]] -= 1
		_head[key] = pin
		_cell[pin] = key
		_item[pin] = idx
		_over[pin] = -1
		_under[pin] = prev


func footprint(idx: int) -> int:
	return _size[idx]


func buried(idx: int) -> bool:
	# The visible surface also brings its entire support chain into view.
	return exposed[idx] < _size[idx] * 0.28


func remove(idx: int) -> PackedInt32Array:
	awake.erase(idx)
	var revealed := PackedInt32Array()
	for j in range(_first[idx], _first[idx] + _size[idx]):
		var lo := _under[j]
		var hi := _over[j]
		if lo >= 0:
			_over[lo] = hi
		if hi >= 0:
			_under[hi] = lo
			awake[_item[hi]] = true
		else:
			_head[_cell[j]] = lo
			if lo >= 0:
				var below := _item[lo]
				var hidden := buried(below)
				exposed[below] += 1
				if hidden and not buried(below):
					revealed.append(below)
	return revealed


func support(idx: int) -> float:
	var highest := base[idx]
	var contact := -1
	for j in range(_first[idx], _first[idx] + _size[idx]):
		var lo := _under[j]
		if lo >= 0:
			var h := y[_item[lo]] + _span[lo].y - _span[j].x - SOFTNESS
			if h > highest:
				highest = h
				contact = _item[lo]
	_bearing[idx] = contact
	return highest


func bearing(idx: int) -> int:
	support(idx)
	return _bearing[idx]


func step(delta: float) -> PackedInt32Array:
	# An object can transfer its weight to a neighbour at exactly the same
	# height. Report these too so the renderer reveals the new support.
	var checked := PackedInt32Array(awake.keys())
	for idx in checked:
		var limit := support(idx)
		var gap := y[idx] - limit
		if gap <= 0.00001:
			awake.erase(idx)
			_speed[idx] = 0
			continue
		var drop := (_speed[idx] + 0.5 * GRAVITY * delta) * delta
		y[idx] -= minf(drop, gap)
		_speed[idx] += GRAVITY * delta
		for j in range(_first[idx], _first[idx] + _size[idx]):
			if _over[j] >= 0:
				awake[_item[_over[j]]] = true
	return checked
