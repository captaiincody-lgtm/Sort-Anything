class_name CandyManager
extends Node3D

## High-performance MultiMesh candy engine handling all 10,000 3D pixelated candies at 60-120+ FPS!
## Supports:
##  - 18 distinct Blender candy meshes (only 18 GPU draw calls, shadows disabled on tiny pieces!)
##  - XZ Spatial Hash Grid for instant O(1) aiming, scooping, magneting, bag pouring & pet scattering
##  - Overflowing bag mounds + floor spills + bag shake-and-pour waterfalls
##  - Smooth parabolic pickup arcs into held Pumpkin Bucket & deposit arcs INSIDE Glass Candy Jars
##  - Carrying & delivering sealed full jars (hiding/showing jar contents cleanly!)
##  - Scurrying Rats grabbing & relocating loose unsorted candies (never touching jars!)
##  - Q Candy Radar Ping with up to 128 glowing golden pillars on stray candies
##  - Pet Chaos scattering (ONLY scatters unsorted candies!)

signal candy_picked_up(type_idx: int)
signal candy_jarred(type_idx: int, jar: CandyJar)
signal golden_candy_found(total_found: int)
signal bucket_changed()

enum State {
	LOOSE = 0,
	AIRBORNE = 1,
	FLY_TO_BUCKET = 2,
	IN_BUCKET = 3,
	FLY_TO_JAR = 4,
	IN_JAR = 5,
	RAT_CARRIED = 6,
}

const ROOM_HALF_X := 7.1
const ROOM_HALF_Z := 6.6
const FLOOR_Y := 0.015
const GRID_CELL := 1.0
const MAX_ACTIVE_FLIGHTS := 84
const MAX_RADAR_BEAMS := 128
const GOLDEN_BAR_COUNT := 8
const GOLDEN_BAR_COINS := 350

var _multimeshes: Array[MultiMeshInstance3D] = []
var _type_instance_counts: PackedInt32Array = PackedInt32Array()

var total_candies: int = 0
var c_type: PackedInt32Array = PackedInt32Array()
var c_local_idx: PackedInt32Array = PackedInt32Array()
var c_state: PackedInt32Array = PackedInt32Array()
var c_pos: PackedVector3Array = PackedVector3Array()
var c_vel: PackedVector3Array = PackedVector3Array()
var c_rot: PackedVector3Array = PackedVector3Array()
var c_scale: PackedFloat32Array = PackedFloat32Array()
var c_bag: PackedInt32Array = PackedInt32Array()
var c_jar: PackedInt32Array = PackedInt32Array()
var c_slot: PackedInt32Array = PackedInt32Array()

# Spatial hash grid (XZ cell -> Array of LOOSE candy IDs) + O(1) per-type loose counter
var _grid: Dictionary = {}
var _c_in_grid: PackedByteArray = PackedByteArray()
var _c_cell_x: PackedInt32Array = PackedInt32Array()
var _c_cell_z: PackedInt32Array = PackedInt32Array()
var _loose_count_by_type: PackedInt32Array = PackedInt32Array()

var _flying_ids: Array[int] = []
var _airborne_ids: Array[int] = []
var _fly_start: Dictionary = {}
var _fly_target_xform: Dictionary = {}
var _fly_t: Dictionary = {}
var _fly_dur: Dictionary = {}
var _bounce_ids: Dictionary = {}

var bucket_by_type: Dictionary = {}
var bucket_total: int = 0
var active_bucket_type: int = -1

var _radar_timer: float = 0.0
var _radar_filter_type: int = -1
var _radar_beams: MultiMeshInstance3D
var _radar_active_cids: Array[int] = []

var _golden_nodes: Array[Node3D] = []
var _golden_collected: Array[bool] = []

var _player: FirstPersonController
var _jars: Array[CandyJar] = []
var _bags: Array[CandyBag] = []
var _rng := RandomNumberGenerator.new()


func initialize(player: FirstPersonController, jars: Array[CandyJar], bags: Array[CandyBag]) -> void:
	_player = player
	_jars = jars
	_bags = bags
	_rng.seed = 20261031

	_build_multimeshes()
	_build_radar_beams()
	_spawn_all_candies()
	_spawn_golden_candies()


func _build_multimeshes() -> void:
	var varieties := CandyCatalog.get_varieties()
	_multimeshes.clear()
	_type_instance_counts.resize(varieties.size())

	for i in range(varieties.size()):
		var info := varieties[i]
		var count: int = int(info["count"])
		_type_instance_counts[i] = count

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "CandyMM_%s" % info["id"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = count
		mm.mesh = AssetHelper.extract_first_mesh(
			CandyCatalog.get_model_path(info["id"]),
			CandyCatalog.get_texture_path(info["id"])
		)
		mmi.multimesh = mm
		# Disable shadow casting on 10,000 tiny candy pieces for rock-solid GPU FPS!
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_multimeshes.append(mmi)


func _build_radar_beams() -> void:
	_radar_beams = MultiMeshInstance3D.new()
	_radar_beams.name = "RadarBeams"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = MAX_RADAR_BEAMS
	mm.visible_instance_count = 0
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.015
	cyl.bottom_radius = 0.06
	cyl.height = 1.6
	cyl.radial_segments = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.30, 0.65)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.25)
	mat.emission_energy_multiplier = 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cyl.material = mat
	mm.mesh = cyl
	_radar_beams.multimesh = mm
	add_child(_radar_beams)


func _grid_add(cid: int) -> void:
	if _c_in_grid[cid] == 1:
		_grid_remove(cid)
	var cx := int(floor(c_pos[cid].x / GRID_CELL))
	var cz := int(floor(c_pos[cid].z / GRID_CELL))
	var key := Vector2i(cx, cz)
	if not _grid.has(key):
		_grid[key] = []
	(_grid[key] as Array).append(cid)
	_c_in_grid[cid] = 1
	_c_cell_x[cid] = cx
	_c_cell_z[cid] = cz


func _grid_remove(cid: int) -> void:
	if _c_in_grid[cid] == 0:
		return
	var key := Vector2i(_c_cell_x[cid], _c_cell_z[cid])
	if _grid.has(key):
		var arr: Array = _grid[key]
		var idx := arr.find(cid)
		if idx >= 0:
			var last_idx := arr.size() - 1
			if idx != last_idx:
				arr[idx] = arr[last_idx]
			arr.pop_back()
	_c_in_grid[cid] = 0


func _spawn_all_candies() -> void:
	var varieties := CandyCatalog.get_varieties()
	total_candies = CandyCatalog.get_total_candy_count()

	c_type.resize(total_candies)
	c_local_idx.resize(total_candies)
	c_state.resize(total_candies)
	c_pos.resize(total_candies)
	c_vel.resize(total_candies)
	c_rot.resize(total_candies)
	c_scale.resize(total_candies)
	c_bag.resize(total_candies)
	c_jar.resize(total_candies)
	c_slot.resize(total_candies)

	_grid.clear()
	_c_in_grid.resize(total_candies)
	_c_in_grid.fill(0)
	_c_cell_x.resize(total_candies)
	_c_cell_z.resize(total_candies)
	_loose_count_by_type.resize(varieties.size())
	_loose_count_by_type.fill(0)

	# Restore saved jar assignments & counts if present
	var saved_jars: Dictionary = {}
	var saved_counts_by_type: Dictionary = {}
	var saved_delivered_by_type: Dictionary = {}
	var jar_entries = GameState.saved_room_state.get("jars", GameState.saved_room_state.get("trays", []))
	if typeof(jar_entries) == TYPE_ARRAY:
		for entry in jar_entries:
			if typeof(entry) == TYPE_DICTIONARY:
				var ji := int(entry.get("jar_idx", entry.get("tray_idx", -1)))
				var tp := int(entry.get("type_idx", -1))
				var cnt := int(entry.get("count", 0))
				var deliv := bool(entry.get("delivered", false)) or GameState.delivered_types.has(tp)
				if ji >= 0 and ji < _jars.size() and tp >= 0:
					_jars[ji].assign_type(tp)
					saved_jars[tp] = ji
					saved_counts_by_type[tp] = cnt
					saved_delivered_by_type[tp] = deliv

	var cid := 0
	var restored_total := 0
	for type_idx in range(varieties.size()):
		var count: int = int(varieties[type_idx]["count"])
		var saved_filled: int = int(saved_counts_by_type.get(type_idx, 0))
		var target_jar_idx: int = int(saved_jars.get(type_idx, -1))
		var was_delivered: bool = bool(saved_delivered_by_type.get(type_idx, false))

		for local_i in range(count):
			c_type[cid] = type_idx
			c_local_idx[cid] = local_i
			c_vel[cid] = Vector3.ZERO
			c_scale[cid] = 1.0
			c_bag[cid] = _rng.randi_range(0, max(0, _bags.size() - 1))
			c_jar[cid] = -1
			c_slot[cid] = -1

			if local_i < saved_filled and target_jar_idx >= 0:
				var jar := _jars[target_jar_idx]
				c_state[cid] = State.IN_JAR
				c_jar[cid] = target_jar_idx
				c_slot[cid] = local_i
				var xf := jar.get_slot_world_transform(local_i, type_idx)
				c_pos[cid] = xf.origin
				c_rot[cid] = xf.basis.get_euler()
				jar.register_candy_added(true)
				if was_delivered:
					_hide_instance(cid)
				else:
					_set_instance_xform(cid, xf)
				restored_total += 1
			else:
				c_state[cid] = State.LOOSE
				_loose_count_by_type[type_idx] += 1
				_place_in_overflowing_bag_or_spill(cid, c_bag[cid])
			cid += 1

		if was_delivered and target_jar_idx >= 0:
			_jars[target_jar_idx].mark_delivered()

	GameState.halloween_sorted = restored_total
	GameState.progress_updated.emit(restored_total, total_candies)


func _place_in_overflowing_bag_or_spill(cid: int, bag_idx: int) -> void:
	var bag_pos := _bags[bag_idx].global_position if bag_idx < _bags.size() else Vector3.ZERO
	var roll := _rng.randf()
	var pos := Vector3.ZERO

	if roll < 0.44:
		# Tall, gloriously overflowing mound heaped out of the open bag mouth!
		var angle := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 0.46
		var dome_h := (1.0 - (r / 0.50) * (r / 0.50)) * 0.50
		pos = Vector3(
			bag_pos.x + cos(angle) * r,
			0.66 + dome_h + _rng.randf_range(0.0, 0.16),
			bag_pos.z + sin(angle) * r
		)
	elif roll < 0.86:
		# Lush cascading floor spill mounds ringing each bag!
		var angle := _rng.randf() * TAU
		var r := _rng.randf_range(0.54, 1.85)
		var pile_h := maxf(0.0, (1.85 - r) * 0.15) * _rng.randf()
		pos = Vector3(
			clampf(bag_pos.x + cos(angle) * r, -ROOM_HALF_X + 1.3, ROOM_HALF_X - 1.3),
			FLOOR_Y + pile_h,
			clampf(bag_pos.z + sin(angle) * r, -2.0, ROOM_HALF_Z - 1.4)
		)
	else:
		# Wide colorful candy scatter across the mossy gothic brick floor!
		pos = Vector3(
			_rng.randf_range(-4.8, 4.8),
			FLOOR_Y + _rng.randf_range(0.0, 0.06),
			_rng.randf_range(-1.9, 4.3)
		)

	c_pos[cid] = pos
	c_rot[cid] = Vector3(
		_rng.randf_range(-0.32, 0.32),
		_rng.randf() * TAU,
		_rng.randf_range(-0.32, 0.32)
	)
	_grid_add(cid)
	_update_candy_visual(cid)


func _spawn_golden_candies() -> void:
	var already_found := GameState.golden_candies_found
	for i in range(GOLDEN_BAR_COUNT):
		var collected := i < already_found
		_golden_collected.append(collected)
		var gnode := AssetHelper.instantiate_glb(CandyCatalog.get_model_path(CandyCatalog.GOLDEN_ID), Vector3(1.15, 1.15, 1.15))
		var bag_pos := _bags[i % _bags.size()].global_position
		var ang := float(i) * 1.15 + 0.35
		gnode.position = Vector3(bag_pos.x + cos(ang) * 0.78, 0.20, bag_pos.z + sin(ang) * 0.78)
		gnode.rotation.y = ang
		gnode.visible = not collected
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.86, 0.25)
		glow.light_energy = 0.9
		glow.omni_range = 1.6
		glow.position = Vector3(0.0, 0.12, 0.0)
		gnode.add_child(glow)
		add_child(gnode)
		_golden_nodes.append(gnode)


func try_collect_golden_near(world_pos: Vector3, radius: float = 0.85) -> bool:
	for i in range(_golden_nodes.size()):
		if _golden_collected[i]:
			continue
		if _golden_nodes[i].global_position.distance_to(world_pos) <= radius:
			_golden_collected[i] = true
			_golden_nodes[i].visible = false
			GameState.golden_candies_found += 1
			GameState.add_coins(GOLDEN_BAR_COINS)
			SoundManager.play_sfx("set_complete", 1.22, -1.0)
			golden_candy_found.emit(GameState.golden_candies_found)
			return true
	return false


func set_jar_candies_visible(jar_idx: int, vis: bool) -> void:
	"""Hides/shows candies inside a specific jar (used when carrying or after delivering a jar!)."""
	var jar := _jars[jar_idx]
	for cid in range(total_candies):
		if c_state[cid] == State.IN_JAR and c_jar[cid] == jar_idx:
			if vis:
				var xf := jar.get_slot_world_transform(c_slot[cid], c_type[cid])
				_set_instance_xform(cid, xf)
			else:
				_hide_instance(cid)


func pour_from_bag(bag: CandyBag) -> int:
	var bag_pos := bag.global_position
	var to_pour: Array[int] = []
	var min_x := int(floor((bag_pos.x - 0.72) / GRID_CELL))
	var max_x := int(floor((bag_pos.x + 0.72) / GRID_CELL))
	var min_z := int(floor((bag_pos.z - 0.72) / GRID_CELL))
	var max_z := int(floor((bag_pos.z + 0.72) / GRID_CELL))

	for gx in range(min_x, max_x + 1):
		for gz in range(min_z, max_z + 1):
			var key := Vector2i(gx, gz)
			if not _grid.has(key):
				continue
			for cid in _grid[key]:
				if c_state[cid] != State.LOOSE:
					continue
				var p := c_pos[cid]
				var dx := p.x - bag_pos.x
				var dz := p.z - bag_pos.z
				if dx * dx + dz * dz < 0.68 * 0.68 and p.y > 0.35:
					to_pour.append(cid)
					if to_pour.size() >= 120:
						break
			if to_pour.size() >= 120:
				break
		if to_pour.size() >= 120:
			break

	for cid in to_pour:
		_grid_remove(cid)
		var ang := _rng.randf() * TAU
		var spd := _rng.randf_range(1.6, 3.8)
		c_state[cid] = State.AIRBORNE
		c_vel[cid] = Vector3(cos(ang) * spd, _rng.randf_range(1.9, 3.6), sin(ang) * spd)
		_airborne_ids.append(cid)
	return to_pour.size()


func scatter_unsorted_near(origin: Vector3, radius: float = 2.5, strength: float = 4.8, max_launch: int = 140) -> int:
	"""NEVER touches IN_JAR candies — only scatters LOOSE unsorted candies!"""
	var r2 := radius * radius
	var to_launch: Array[int] = []
	var min_x := int(floor((origin.x - radius) / GRID_CELL))
	var max_x := int(floor((origin.x + radius) / GRID_CELL))
	var min_z := int(floor((origin.z - radius) / GRID_CELL))
	var max_z := int(floor((origin.z + radius) / GRID_CELL))

	for gx in range(min_x, max_x + 1):
		for gz in range(min_z, max_z + 1):
			var key := Vector2i(gx, gz)
			if not _grid.has(key):
				continue
			for cid in _grid[key]:
				if c_state[cid] != State.LOOSE:
					continue
				var diff := c_pos[cid] - origin
				var d2 := diff.x * diff.x + diff.z * diff.z
				if d2 <= r2:
					to_launch.append(cid)
					if to_launch.size() >= max_launch:
						break
			if to_launch.size() >= max_launch:
				break
		if to_launch.size() >= max_launch:
			break

	for cid in to_launch:
		_grid_remove(cid)
		var diff := c_pos[cid] - origin
		var dir := Vector3(diff.x, 0.0, diff.z)
		if dir.length_squared() < 0.001:
			var a := _rng.randf() * TAU
			dir = Vector3(cos(a), 0.0, sin(a))
		else:
			dir = dir.normalized()
		var kick := strength * _rng.randf_range(0.65, 1.35)
		c_state[cid] = State.AIRBORNE
		c_vel[cid] = Vector3(
			dir.x * kick + _rng.randf_range(-1.2, 1.2),
			_rng.randf_range(2.2, 4.8),
			dir.z * kick + _rng.randf_range(-1.2, 1.2)
		)
		_airborne_ids.append(cid)
	return to_launch.size()


# ---------------- Rat Candy-Relocation API ----------------

func find_random_loose_candy() -> int:
	for _tries in range(32):
		var cid := _rng.randi_range(0, total_candies - 1)
		if c_state[cid] == State.LOOSE and c_pos[cid].y < 0.45:
			return cid
	for cid in range(total_candies):
		if c_state[cid] == State.LOOSE:
			return cid
	return -1


func rat_grab_candy(cid: int) -> bool:
	if cid < 0 or cid >= total_candies or c_state[cid] != State.LOOSE:
		return false
	_grid_remove(cid)
	c_state[cid] = State.RAT_CARRIED
	return true


func rat_carry_update(cid: int, world_pos: Vector3, yaw: float) -> void:
	if cid < 0 or cid >= total_candies or c_state[cid] != State.RAT_CARRIED:
		return
	c_pos[cid] = world_pos
	c_rot[cid] = Vector3(0.15, yaw, 0.0)
	_update_candy_visual(cid)


func rat_release_candy(cid: int, drop_pos: Vector3) -> void:
	if cid < 0 or cid >= total_candies:
		return
	c_state[cid] = State.LOOSE
	c_pos[cid] = Vector3(
		clampf(drop_pos.x, -ROOM_HALF_X + 1.1, ROOM_HALF_X - 1.1),
		FLOOR_Y,
		clampf(drop_pos.z, -2.0, ROOM_HALF_Z - 1.2)
	)
	c_rot[cid] = Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2))
	_grid_add(cid)
	_update_candy_visual(cid)


# ---------------- Crosshair Aim, Scoop & Jar Deposit ----------------

func find_aimed_loose_candy(ray_origin: Vector3, ray_dir: Vector3, max_dist: float = 4.4) -> int:
	var best_cid := -1
	var best_score := 0.24
	var ray_end := ray_origin + ray_dir * max_dist
	var min_x := int(floor((minf(ray_origin.x, ray_end.x) - 0.35) / GRID_CELL))
	var max_x := int(floor((maxf(ray_origin.x, ray_end.x) + 0.35) / GRID_CELL))
	var min_z := int(floor((minf(ray_origin.z, ray_end.z) - 0.35) / GRID_CELL))
	var max_z := int(floor((maxf(ray_origin.z, ray_end.z) + 0.35) / GRID_CELL))

	var r2d_orig := Vector2(ray_origin.x, ray_origin.z)
	var r2d_vec := Vector2(ray_end.x - ray_origin.x, ray_end.z - ray_origin.z)
	var r2d_len2 := maxf(0.0001, r2d_vec.length_squared())

	for gx in range(min_x, max_x + 1):
		for gz in range(min_z, max_z + 1):
			var key := Vector2i(gx, gz)
			if not _grid.has(key):
				continue
			# Quick 2D cell-to-ray cull so we only check cells actually along the crosshair!
			var cell_center := Vector2((float(gx) + 0.5) * GRID_CELL, (float(gz) + 0.5) * GRID_CELL)
			var proj := clampf((cell_center - r2d_orig).dot(r2d_vec) / r2d_len2, 0.0, 1.0)
			if cell_center.distance_squared_to(r2d_orig + r2d_vec * proj) > 1.15 * 1.15:
				continue

			for cid in _grid[key]:
				if c_state[cid] != State.LOOSE:
					continue
				var to_c := c_pos[cid] - ray_origin
				var along := to_c.dot(ray_dir)
				if along < 0.2 or along > max_dist:
					continue
				var perp := (to_c - ray_dir * along).length()
				var score := perp + along * 0.018
				if score < best_score:
					best_score = score
					best_cid = cid
	return best_cid


func scoop_candies(center: Vector3, radius: float, filter_type: int = -1, max_pick: int = 1) -> int:
	var cap := GameState.get_bucket_capacity()
	if bucket_total >= cap:
		return 0

	var r2 := radius * radius
	var candidates: Array[Vector2] = []
	var min_x := int(floor((center.x - radius) / GRID_CELL))
	var max_x := int(floor((center.x + radius) / GRID_CELL))
	var min_z := int(floor((center.z - radius) / GRID_CELL))
	var max_z := int(floor((center.z + radius) / GRID_CELL))

	for gx in range(min_x, max_x + 1):
		for gz in range(min_z, max_z + 1):
			var key := Vector2i(gx, gz)
			if not _grid.has(key):
				continue
			for cid in _grid[key]:
				if c_state[cid] != State.LOOSE:
					continue
				if filter_type >= 0 and c_type[cid] != filter_type:
					continue
				var d2 := c_pos[cid].distance_squared_to(center)
				if d2 <= r2:
					candidates.append(Vector2(d2, float(cid)))

	if candidates.is_empty():
		return 0

	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)

	var picked := 0
	var limit := mini(max_pick, cap - bucket_total)
	for i in range(mini(limit, candidates.size())):
		var cid := int(candidates[i].y)
		_start_fly_to_bucket(cid)
		picked += 1
	if picked > 0:
		bucket_changed.emit()
	return picked


func _start_fly_to_bucket(cid: int) -> void:
	var t_idx := c_type[cid]
	_grid_remove(cid)
	if t_idx >= 0 and t_idx < _loose_count_by_type.size():
		_loose_count_by_type[t_idx] = maxi(0, _loose_count_by_type[t_idx] - 1)

	if _flying_ids.size() < MAX_ACTIVE_FLIGHTS:
		c_state[cid] = State.FLY_TO_BUCKET
		_fly_start[cid] = c_pos[cid]
		_fly_t[cid] = 0.0
		_fly_dur[cid] = 0.19
		_flying_ids.append(cid)
	else:
		# Instant-absorb extra candies during massive turbo bursts so FPS stays locked 60+!
		c_state[cid] = State.IN_BUCKET
		_hide_instance(cid)

	if not bucket_by_type.has(t_idx):
		bucket_by_type[t_idx] = []
	bucket_by_type[t_idx].append(cid)
	bucket_total += 1
	if active_bucket_type < 0 or not bucket_by_type.has(active_bucket_type) or bucket_by_type[active_bucket_type].is_empty():
		active_bucket_type = t_idx

	candy_picked_up.emit(t_idx)


func deposit_into_jar(jar: CandyJar, max_count: int = 1) -> int:
	"""Pours matching candies from your Pumpkin Bucket straight into the glass Candy Jar!"""
	if bucket_total <= 0 or jar.is_sealed or jar.is_delivered:
		return 0

	var target_type := jar.assigned_type
	if target_type < 0:
		target_type = get_active_bucket_type()
		if target_type < 0:
			return 0
		for other in _jars:
			if other != jar and other.assigned_type == target_type:
				return -2 # Already has a jar!
		jar.assign_type(target_type)

	if not bucket_by_type.has(target_type):
		return 0
	var list: Array = bucket_by_type[target_type]
	if list.is_empty():
		return 0

	var deposited := 0
	var bucket_origin := _player.get_bucket_world_position()
	while deposited < max_count and not list.is_empty() and not jar.is_sealed:
		var cid: int = list.pop_back()
		bucket_total -= 1

		var slot := jar.filled_count
		var target_xf := jar.get_slot_world_transform(slot, target_type)
		c_jar[cid] = jar.jar_index
		c_slot[cid] = slot

		if _flying_ids.size() < MAX_ACTIVE_FLIGHTS:
			c_state[cid] = State.FLY_TO_JAR
			c_pos[cid] = bucket_origin
			_fly_start[cid] = bucket_origin
			_fly_target_xform[cid] = target_xf
			_fly_t[cid] = 0.0
			_fly_dur[cid] = 0.20
			_flying_ids.append(cid)
		else:
			c_state[cid] = State.IN_JAR
			c_pos[cid] = target_xf.origin
			c_rot[cid] = target_xf.basis.get_euler()
			c_scale[cid] = 0.66
			if jar.is_carried or jar.is_delivered:
				_hide_instance(cid)
			else:
				_set_instance_xform(cid, target_xf)

		jar.register_candy_added(false)
		GameState.halloween_sorted += 1
		GameState.progress_updated.emit(GameState.halloween_sorted, total_candies)
		candy_jarred.emit(target_type, jar)
		deposited += 1

	if list.is_empty():
		bucket_by_type.erase(target_type)
		_ensure_valid_active_type()

	bucket_changed.emit()
	return deposited


func get_active_bucket_type() -> int:
	_ensure_valid_active_type()
	return active_bucket_type


func cycle_active_bucket_type(step: int) -> void:
	var keys := get_bucket_types_sorted()
	if keys.is_empty():
		active_bucket_type = -1
		return
	var idx := keys.find(active_bucket_type)
	if idx < 0:
		active_bucket_type = keys[0]
	else:
		active_bucket_type = keys[(idx + step + keys.size()) % keys.size()]
	bucket_changed.emit()


func set_active_bucket_slot(slot_num: int) -> void:
	var keys := get_bucket_types_sorted()
	if slot_num >= 0 and slot_num < keys.size():
		active_bucket_type = keys[slot_num]
		bucket_changed.emit()


func get_bucket_types_sorted() -> Array[int]:
	var out: Array[int] = []
	for k in bucket_by_type.keys():
		if not (bucket_by_type[k] as Array).is_empty():
			out.append(int(k))
	out.sort()
	return out


func _ensure_valid_active_type() -> void:
	if active_bucket_type >= 0 and bucket_by_type.has(active_bucket_type) and not (bucket_by_type[active_bucket_type] as Array).is_empty():
		return
	var keys := get_bucket_types_sorted()
	active_bucket_type = keys[0] if not keys.is_empty() else -1


func trigger_radar_ping(filter_type: int = -1) -> int:
	_radar_filter_type = filter_type
	_radar_timer = GameState.get_radar_duration()
	_radar_active_cids.clear()

	for cid in range(total_candies):
		if c_state[cid] != State.LOOSE:
			continue
		if filter_type >= 0 and c_type[cid] != filter_type:
			continue
		_radar_active_cids.append(cid)
		if _radar_active_cids.size() >= MAX_RADAR_BEAMS:
			break

	SoundManager.play_sfx("radar_ping", 1.0, -2.0)
	return _radar_active_cids.size()


func get_loose_count_for_type(type_idx: int) -> int:
	if type_idx >= 0 and type_idx < _loose_count_by_type.size():
		return _loose_count_by_type[type_idx]
	return 0


func export_save_state() -> Dictionary:
	var arr: Array = []
	for jar in _jars:
		if jar.assigned_type >= 0 and jar.filled_count > 0:
			arr.append({
				"jar_idx": jar.jar_index,
				"type_idx": jar.assigned_type,
				"count": jar.filled_count,
				"delivered": jar.is_delivered,
			})
	return {"jars": arr}


func _process(delta: float) -> void:
	_step_airborne(delta)
	_step_flying(delta)
	_step_landing_bounces(delta)
	_step_radar(delta)
	_animate_golden(delta)


func _step_airborne(delta: float) -> void:
	if _airborne_ids.is_empty():
		return
	var i := _airborne_ids.size() - 1
	while i >= 0:
		var cid := _airborne_ids[i]
		if c_state[cid] != State.AIRBORNE:
			_airborne_ids.remove_at(i)
			i -= 1
			continue
		var v := c_vel[cid]
		v.y -= 13.0 * delta
		var p := c_pos[cid] + v * delta
		c_rot[cid] += Vector3(4.5, 6.2, 3.8) * delta

		var lim_x := ROOM_HALF_X - 1.2
		var lim_z_min := -2.2 # Keep loose candies clear of the North apothecary counter
		var lim_z_max := ROOM_HALF_Z - 1.2
		if p.x < -lim_x:
			p.x = -lim_x
			v.x = absf(v.x) * 0.55
		elif p.x > lim_x:
			p.x = lim_x
			v.x = -absf(v.x) * 0.55
		if p.z < lim_z_min:
			p.z = lim_z_min
			v.z = absf(v.z) * 0.55
		elif p.z > lim_z_max:
			p.z = lim_z_max
			v.z = -absf(v.z) * 0.55

		if p.y <= FLOOR_Y:
			p.y = FLOOR_Y
			if absf(v.y) > 0.9:
				v.y = absf(v.y) * 0.36
				v.x *= 0.62
				v.z *= 0.62
			else:
				v = Vector3.ZERO
				c_state[cid] = State.LOOSE
				c_pos[cid] = p
				c_rot[cid] = Vector3(_rng.randf_range(-0.18, 0.18), c_rot[cid].y, _rng.randf_range(-0.18, 0.18))
				_grid_add(cid)
				_airborne_ids.remove_at(i)

		c_pos[cid] = p
		c_vel[cid] = v
		_update_candy_visual(cid)
		i -= 1


func _step_flying(delta: float) -> void:
	if _flying_ids.is_empty():
		return
	var bucket_world := _player.get_bucket_world_position()
	var i := _flying_ids.size() - 1
	while i >= 0:
		var cid := _flying_ids[i]
		var st := c_state[cid]
		if st != State.FLY_TO_BUCKET and st != State.FLY_TO_JAR:
			_flying_ids.remove_at(i)
			i -= 1
			continue

		var dur: float = _fly_dur.get(cid, 0.2)
		var t: float = _fly_t.get(cid, 0.0) + delta / maxf(dur, 0.01)
		_fly_t[cid] = t
		var start_p: Vector3 = _fly_start.get(cid, c_pos[cid])

		if st == State.FLY_TO_BUCKET:
			if t >= 1.0:
				c_state[cid] = State.IN_BUCKET
				_hide_instance(cid)
				_flying_ids.remove_at(i)
			else:
				var u := ease(t, 0.55)
				var pos := start_p.lerp(bucket_world, u)
				pos.y += sin(t * PI) * 0.38
				c_pos[cid] = pos
				c_scale[cid] = lerpf(1.0, 0.45, u)
				c_rot[cid] += Vector3(8.0, 12.0, 6.0) * delta
				_update_candy_visual(cid)
		elif st == State.FLY_TO_JAR:
			var target_xf: Transform3D = _fly_target_xform.get(cid, Transform3D.IDENTITY)
			if t >= 1.0:
				c_state[cid] = State.IN_JAR
				c_pos[cid] = target_xf.origin
				c_rot[cid] = target_xf.basis.get_euler()
				c_scale[cid] = 0.66
				var jar := _jars[c_jar[cid]]
				if jar.is_carried or jar.is_delivered:
					_hide_instance(cid)
				else:
					_set_instance_xform(cid, target_xf)
					_bounce_ids[cid] = 0.14
				_flying_ids.remove_at(i)
			else:
				# Arc high above jar rim and drop right down inside the glass mouth!
				var u := ease(t, 0.45)
				var pos := start_p.lerp(target_xf.origin, u)
				pos.y += sin(t * PI) * 0.55
				c_pos[cid] = pos
				c_scale[cid] = lerpf(0.45, 0.66, u)
				c_rot[cid] = c_rot[cid].lerp(target_xf.basis.get_euler(), u)
				_update_candy_visual(cid)
		i -= 1


func _step_landing_bounces(delta: float) -> void:
	if _bounce_ids.is_empty():
		return
	var done: Array[int] = []
	for cid in _bounce_ids.keys():
		var rem: float = _bounce_ids[cid] - delta
		var jar := _jars[c_jar[cid]]
		if jar.is_carried or jar.is_delivered:
			_hide_instance(cid)
			done.append(cid)
			continue
		var target_xf: Transform3D = _fly_target_xform.get(cid, Transform3D(Basis.from_euler(c_rot[cid]), c_pos[cid]))
		if rem <= 0.0:
			_set_instance_xform(cid, target_xf)
			done.append(cid)
		else:
			_bounce_ids[cid] = rem
			var p := sin((rem / 0.14) * PI) * 0.18
			var b := target_xf.basis.scaled(Vector3(1.0 + p, maxf(0.75, 1.0 - p * 0.6), 1.0 + p))
			_set_instance_xform(cid, Transform3D(b, target_xf.origin))
	for cid in done:
		_bounce_ids.erase(cid)


func _step_radar(delta: float) -> void:
	if _radar_timer <= 0.0:
		if _radar_beams.multimesh.visible_instance_count > 0:
			_radar_beams.multimesh.visible_instance_count = 0
		return
	_radar_timer -= delta
	var visible_i := 0
	var hop := absf(sin(Time.get_ticks_msec() * 0.012)) * 0.18
	for cid in _radar_active_cids:
		if c_state[cid] != State.LOOSE:
			continue
		if visible_i >= MAX_RADAR_BEAMS:
			break
		var pos := c_pos[cid]
		var hop_xf := Transform3D(Basis.from_euler(c_rot[cid]), pos + Vector3(0.0, hop, 0.0))
		_set_instance_xform(cid, hop_xf)
		var beam_xf := Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.85, 0.0))
		_radar_beams.multimesh.set_instance_transform(visible_i, beam_xf)
		visible_i += 1
	_radar_beams.multimesh.visible_instance_count = visible_i
	if _radar_timer <= 0.0:
		for cid in _radar_active_cids:
			if c_state[cid] == State.LOOSE:
				_update_candy_visual(cid)
		_radar_active_cids.clear()
		_radar_beams.multimesh.visible_instance_count = 0


func _animate_golden(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.0025
	for i in range(_golden_nodes.size()):
		if not _golden_collected[i]:
			_golden_nodes[i].rotation.y += delta * 1.4
			_golden_nodes[i].position.y = 0.22 + sin(t + float(i)) * 0.05


func _update_candy_visual(cid: int) -> void:
	var b := Basis.from_euler(c_rot[cid]).scaled(Vector3.ONE * c_scale[cid])
	_set_instance_xform(cid, Transform3D(b, c_pos[cid]))


func _set_instance_xform(cid: int, xf: Transform3D) -> void:
	var mmi := _multimeshes[c_type[cid]]
	mmi.multimesh.set_instance_transform(c_local_idx[cid], xf)


func _hide_instance(cid: int) -> void:
	var mmi := _multimeshes[c_type[cid]]
	mmi.multimesh.set_instance_transform(c_local_idx[cid], Transform3D(Basis.IDENTITY.scaled(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0.0, -50.0, 0.0)))
