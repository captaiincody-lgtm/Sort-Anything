extends RefCounted

## The cart needs wheel clearance on both sides of a bridge. Project old saves
## and camera targets to the same walkable grid that we use for driving.
const STEP := 0.25
var _maps: Array[AStarGrid2D] = []

func _init() -> void:
	for upper in [false, true]:
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(-41, -43, 83, 87)
		grid.cell_size = Vector2.ONE * STEP
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for x in range(-41, 42):
			for z in range(-43, 44):
				if not _clear(absf(x * STEP), z * STEP, upper, x > 0):
					grid.set_point_solid(Vector2i(x,z))
		_maps.append(grid)

func _clear(x: float, z: float, upper: bool, east: bool) -> bool:
	if z < -8. and not east and absf(x-3.28)<1.35:
		return false
	# Keep the door approach straight. The slot inside is reserved for boarding.
	if z < -7.4 and x > 1.1 and x < 3.2:
		return false
	if upper:
		return x >= 8.0 or z <= -5.75 or z >= 7.5
	if absf(x - 7.1) < 1.0 and (absf(z + 4.95) < 1 or absf(z - 0.8) < 1 or absf(z - 6.65) < 1):
		return false
	if absf(x - 4.0) < 2.2 and (absf(z + 4.4) < 1.6 or absf(z - 1.4) < 1.6):
		return false
	if east:
		return absf(x - 5.65) >= 3.55 or z < 8.8
	return x < 4.2 or z < 8.0

func _cell(p: Vector3) -> Vector2i:
	var grid := _maps[int(p.y > 2.0)]
	var point := Vector2(p.x,p.z) / STEP
	var id := Vector2i(point.round())
	if grid.is_in_boundsv(id) and not grid.is_point_solid(id):
		return id
	var best := INF
	for x in range(-41,42):
		for z in range(-43,44):
			var candidate := Vector2i(x,z)
			var d := point.distance_squared_to(Vector2(candidate))
			if d < best and not grid.is_point_solid(candidate):
				best = d
				id = candidate
	return id

func park(p: Vector3) -> Vector3:
	var c := _cell(p)
	return Vector3(c.x * STEP, p.y, c.y * STEP)

func route(start: Vector3, end: Vector3) -> Array[Vector3]:
	var grid := _maps[int(start.y > 2.0)]
	var cells := grid.get_id_path(_cell(start), _cell(end))
	var path: Array[Vector3] = []
	for i in cells.size():
		if i > 0 and i+1 < cells.size() and cells[i] - cells[i-1] == cells[i+1] - cells[i]:
			continue
		var p := Vector3(cells[i].x * STEP, start.y, cells[i].y * STEP)
		if i != 0 or start.distance_to(p) > 0.14:
			path.append(p)
	if path.is_empty():
		path.append(park(end))
	return path
