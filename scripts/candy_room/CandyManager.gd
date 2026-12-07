class_name CandyManager
extends Node3D

## High-performance MultiMesh candy engine handling all 2,500+ 3D pixelated candies at 60-120+ FPS!
## Supports:
##  - 18 distinct Blender candy meshes (only 18 GPU draw calls!)
##  - Overflowing bag mounds + floor spills + bag shake-and-pour waterfalls
##  - Smooth parabolic pickup arcs into held Pumpkin Bucket & stacking arcs onto Sorting Trays
##  - Fast crosshair targeting, scoop vacuuming, Right-Click Same-Type Magnet
##  - Q Candy Radar Ping with sparkling light pillars on stray candies
##  - Pet Chaos scattering (ONLY scatters unsorted candies — never wrecks sorted stacks!)

signal candy_picked_up(type_idx: int)
signal candy_stacked(type_idx: int, tray: SortingTray)
signal golden_candy_found(total_found: int)
signal bucket_changed()

enum State {
	LOOSE = 0,
	AIRBORNE = 1,
	FLY_TO_BUCKET = 2,
	IN_BUCKET = 3,
	FLY_TO_TRAY = 4,
	STACKED = 5,
}

const ROOM_HALF_X := 7.1
const ROOM_HALF_Z := 6.6
const FLOOR_Y := 0.015

# Per-variety MultiMesh instances (18 total)
var _multimeshes: Array[MultiMeshInstance3D] = []
var _type_instance_counts: PackedInt32Array = PackedInt32Array()

# Flat parallel arrays for all 2,500 candies (cache-friendly, super fast!)
var total_candies: int = 0
var c_type: PackedInt32Array = PackedInt32Array()
var c_local_idx: PackedInt32Array = PackedInt32Array()
var c_state: PackedInt32Array = PackedInt32Array()
var c_pos: PackedVector3Array = PackedVector3Array()
var c_vel: PackedVector3Array = PackedVector3Array()
var c_rot: PackedVector3Array = PackedVector3Array()
var c_scale: PackedFloat32Array = PackedFloat32Array()
var c_bag: PackedInt32Array = PackedInt32Array()
var c_tray: PackedInt32Array = PackedInt32Array()
var c_slot: PackedInt32Array = PackedInt32Array()

# Flight animation state (only for currently flying candies)
var _flying_ids: Array[int] = []
var _airborne_ids: Array[int] = []
var _fly_start: Dictionary = {}      # cid -> Vector3
var _fly_target_xform: Dictionary = {} # cid -> Transform3D
var _fly_t: Dictionary = {}          # cid -> float (0..1)
var _fly_dur: Dictionary = {}        # cid -> float
var _bounce_ids: Dictionary = {}     # cid -> float (landing pop timer)

# Player bucket contents: type_idx -> Array[int] of candy indices inside bucket
var bucket_by_type: Dictionary = {}
var bucket_total: int = 0
var active_bucket_type: int = -1

# Radar ping visuals (glowing vertical beams over highlighted stray candies!)
var _radar_timer: float = 0.0
var _radar_filter_type: int = -1
var _radar_beams: MultiMeshInstance3D
var _radar_active_cids: Array[int] = []

# Secret Golden King-Size Candies (5 bonus hidden treasures!)
var _golden_nodes: Array[Node3D] = []
var _golden_collected: Array[bool] = []

var _player: FirstPersonController
var _trays: Array[SortingTray] = []
var _bags: Array[CandyBag] = []
var _rng := RandomNumberGenerator.new()


func initialize(player: FirstPersonController, trays: Array[SortingTray], bags: Array[CandyBag]) -> void:
	_player = player
	_trays = trays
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
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)
		_multimeshes.append(mmi)


func _build_radar_beams() -> void:
	_radar_beams = MultiMeshInstance3D.new()
	_radar_beams.name = "RadarBeams"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 64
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
	c_tray.resize(total_candies)
	c_slot.resize(total_candies)

	# Restore saved tray assignments & stacked counts if present!
	var saved_trays: Dictionary = {}
	var saved_counts_by_type: Dictionary = {}
	if GameState.saved_room_state.has("trays"):
		var t_arr = GameState.saved_room_state["trays"]
		if typeof(t_arr) == TYPE_ARRAY:
			for entry in t_arr:
				if typeof(entry) == TYPE_DICTIONARY:
					var ti := int(entry.get("tray_idx", -1))
					var tp := int(entry.get("type_idx", -1))
					var cnt := int(entry.get("count", 0))
					if ti >= 0 and ti < _trays.size() and tp >= 0:
						_trays[ti].assign_type(tp)
						saved_trays[tp] = ti
						saved_counts_by_type[tp] = cnt

	var cid := 0
	var restored_total := 0
	for type_idx in range(varieties.size()):
		var count: int = int(varieties[type_idx]["count"])
		var saved_stacked: int = int(saved_counts_by_type.get(type_idx, 0))
		var target_tray_idx: int = int(saved_trays.get(type_idx, -1))

		for local_i in range(count):
			c_type[cid] = type_idx
			c_local_idx[cid] = local_i
			c_vel[cid] = Vector3.ZERO
			c_scale[cid] = 1.0
			c_bag[cid] = _rng.randi_range(0, max(0, _bags.size() - 1))
			c_tray[cid] = -1
			c_slot[cid] = -1

			if local_i < saved_stacked and target_tray_idx >= 0:
				var tray := _trays[target_tray_idx]
				c_state[cid] = State.STACKED
				c_tray[cid] = target_tray_idx
				c_slot[cid] = local_i
				var xf := tray.get_slot_world_transform(local_i, type_idx)
				c_pos[cid] = xf.origin
				c_rot[cid] = xf.basis.get_euler()
				tray.register_stacked_candy()
				_set_instance_xform(cid, xf)
				restored_total += 1
			else:
				c_state[cid] = State.LOOSE
				_place_in_overflowing_bag_or_spill(cid, c_bag[cid])
			cid += 1

	GameState.halloween_sorted = restored_total
	GameState.progress_updated.emit(restored_total, total_candies)


func _place_in_overflowing_bag_or_spill(cid: int, bag_idx: int) -> void:
	var bag_pos := _bags[bag_idx].global_position if bag_idx < _bags.size() else Vector3.ZERO
	var roll := _rng.randf()
	var pos := Vector3.ZERO

	if roll < 0.42:
		# Heaped overflowing mountain inside & cresting out of the open bag mouth!
		var angle := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 0.44
		var dome_h := (1.0 - (r / 0.48) * (r / 0.48)) * 0.42
		pos = Vector3(
			bag_pos.x + cos(angle) * r,
			0.66 + dome_h + _rng.randf_range(0.0, 0.14),
			bag_pos.z + sin(angle) * r
		)
	elif roll < 0.85:
		# Glorious colorful spill cascading around the base of the bag onto the rug!
		var angle := _rng.randf() * TAU
		var r := _rng.randf_range(0.56, 1.65)
		var pile_h := maxf(0.0, (1.65 - r) * 0.12) * _rng.randf()
		pos = Vector3(
			clampf(bag_pos.x + cos(angle) * r, -ROOM_HALF_X + 1.4, ROOM_HALF_X - 1.4),
			FLOOR_Y + pile_h,
			clampf(bag_pos.z + sin(angle) * r, -ROOM_HALF_Z + 1.4, ROOM_HALF_Z - 1.4)
		)
	else:
		# Fun scattered stray candies across the cozy checkered rug!
		pos = Vector3(
			_rng.randf_range(-3.6, 3.6),
			FLOOR_Y + _rng.randf_range(0.0, 0.04),
			_rng.randf_range(-2.9, 2.9)
		)

	c_pos[cid] = pos
	c_rot[cid] = Vector3(
		_rng.randf_range(-0.32, 0.32),
		_rng.randf() * TAU,
		_rng.randf_range(-0.32, 0.32)
	)
	_update_candy_visual(cid)


func _spawn_golden_candies() -> void:
	# 5 secret gleaming Golden King-Size Candy Bars tucked around the overflowing bags!
	var already_found := GameState.golden_candies_found
	for i in range(5):
		var collected := i < already_found
		_golden_collected.append(collected)
		var gnode := AssetHelper.instantiate_glb(CandyCatalog.get_model_path(CandyCatalog.GOLDEN_ID), Vector3(1.15, 1.15, 1.15))
		var bag_pos := _bags[i % _bags.size()].global_position
		var ang := float(i) * 1.25 + 0.4
		gnode.position = Vector3(bag_pos.x + cos(ang) * 0.72, 0.18, bag_pos.z + sin(ang) * 0.72)
		gnode.rotation.y = ang
		gnode.visible = not collected
		# Add subtle warm golden glow light!
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.86, 0.25)
		glow.light_energy = 0.85
		glow.omni_range = 1.4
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
			GameState.add_coins(150)
			SoundManager.play_sfx("set_complete", 1.22, -1.0)
			golden_candy_found.emit(GameState.golden_candies_found)
			return true
	return false


func pour_from_bag(bag: CandyBag) -> int:
	"""Shaking a bag sends a waterfall of up to 45 candies tumbling out onto the rug!"""
	var bag_pos := bag.global_position
	var poured := 0
	for cid in range(total_candies):
		if c_state[cid] != State.LOOSE:
			continue
		var p := c_pos[cid]
		var flat_dist := Vector2(p.x - bag_pos.x, p.z - bag_pos.z).length()
		if flat_dist < 0.65 and p.y > 0.35:
			var ang := _rng.randf() * TAU
			var spd := _rng.randf_range(1.6, 3.6)
			c_state[cid] = State.AIRBORNE
			c_vel[cid] = Vector3(cos(ang) * spd, _rng.randf_range(1.8, 3.4), sin(ang) * spd)
			_airborne_ids.append(cid)
			poured += 1
			if poured >= 48:
				break
	return poured


func scatter_unsorted_near(origin: Vector3, radius: float = 2.4, strength: float = 4.6, max_launch: int = 65) -> int:
	"""Called by Barnaby the Zoomies Pup & Mochi the Chaos Cat!
	NEVER touches STACKED candies — only sends LOOSE unsorted candies flying in colorful arcs!"""
	var launched := 0
	var r2 := radius * radius
	for cid in range(total_candies):
		if c_state[cid] != State.LOOSE:
			continue
		var diff := c_pos[cid] - origin
		var d2 := diff.x * diff.x + diff.z * diff.z
		if d2 <= r2:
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
			launched += 1
			if launched >= max_launch:
				break
	return launched


func find_aimed_loose_candy(ray_origin: Vector3, ray_dir: Vector3, max_dist: float = 4.4) -> int:
	"""Fast ray-to-point distance test to identify the loose candy under the crosshair!"""
	var best_cid := -1
	var best_score := 0.24 # generous cozy cone radius in meters
	for cid in range(total_candies):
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
	"""Picks up loose candies within radius and launches them smoothly into the player's bucket!"""
	var cap := GameState.get_bucket_capacity()
	if bucket_total >= cap:
		return 0

	var r2 := radius * radius
	# Collect candidates sorted by closest first
	var candidates: Array[Vector2] = [] # x = dist_sq, y = cid
	for cid in range(total_candies):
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
	return picked


func _start_fly_to_bucket(cid: int) -> void:
	var t_idx := c_type[cid]
	c_state[cid] = State.FLY_TO_BUCKET
	_fly_start[cid] = c_pos[cid]
	_fly_t[cid] = 0.0
	_fly_dur[cid] = 0.20
	if not _flying_ids.has(cid):
		_flying_ids.append(cid)

	if not bucket_by_type.has(t_idx):
		bucket_by_type[t_idx] = []
	bucket_by_type[t_idx].append(cid)
	bucket_total += 1
	if active_bucket_type < 0 or not bucket_by_type.has(active_bucket_type) or bucket_by_type[active_bucket_type].is_empty():
		active_bucket_type = t_idx

	candy_picked_up.emit(t_idx)
	bucket_changed.emit()


func deposit_onto_tray(tray: SortingTray, max_count: int = 1) -> int:
	"""Stacks matching candies from the player's bucket neatly onto the tray!
	If tray is unclaimed, claims it for active_bucket_type automatically!"""
	if bucket_total <= 0:
		return 0

	var target_type := tray.assigned_type
	if target_type < 0:
		# Auto-claim tray with the player's active candy variety!
		target_type = get_active_bucket_type()
		if target_type < 0:
			return 0
		# Make sure no other tray already claimed this exact type (avoid split piles!)
		for other in _trays:
			if other != tray and other.assigned_type == target_type:
				return -2 # Signal to HUD: "This candy already has a tray!"
		tray.assign_type(target_type)

	if not bucket_by_type.has(target_type):
		return 0
	var list: Array = bucket_by_type[target_type]
	if list.is_empty():
		return 0

	var deposited := 0
	var bucket_origin := _player.get_bucket_world_position()
	while deposited < max_count and not list.is_empty():
		var cid: int = list.pop_back()
		bucket_total -= 1

		var slot := tray.stacked_count
		var target_xf := tray.get_slot_world_transform(slot, target_type)
		c_state[cid] = State.FLY_TO_TRAY
		c_tray[cid] = tray.tray_index
		c_slot[cid] = slot
		c_pos[cid] = bucket_origin
		_fly_start[cid] = bucket_origin
		_fly_target_xform[cid] = target_xf
		_fly_t[cid] = 0.0
		_fly_dur[cid] = 0.22
		if not _flying_ids.has(cid):
			_flying_ids.append(cid)

		tray.register_stacked_candy()
		GameState.halloween_sorted += 1
		GameState.progress_updated.emit(GameState.halloween_sorted, total_candies)
		candy_stacked.emit(target_type, tray)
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
	"""Highlights stray loose candies with glowing golden pillars & makes them hop excitedly!"""
	_radar_filter_type = filter_type
	_radar_timer = GameState.get_radar_duration()
	_radar_active_cids.clear()

	for cid in range(total_candies):
		if c_state[cid] != State.LOOSE:
			continue
		if filter_type >= 0 and c_type[cid] != filter_type:
			continue
		_radar_active_cids.append(cid)
		if _radar_active_cids.size() >= 64:
			break

	SoundManager.play_sfx("radar_ping", 1.0, -2.0)
	return _radar_active_cids.size()


func get_loose_count_for_type(type_idx: int) -> int:
	var n := 0
	for cid in range(total_candies):
		if (c_state[cid] == State.LOOSE or c_state[cid] == State.AIRBORNE) and c_type[cid] == type_idx:
			n += 1
	return n


func export_save_state() -> Dictionary:
	var arr: Array = []
	for tray in _trays:
		if tray.assigned_type >= 0 and tray.stacked_count > 0:
			arr.append({
				"tray_idx": tray.tray_index,
				"type_idx": tray.assigned_type,
				"count": tray.stacked_count,
			})
	return {"trays": arr}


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

		# Bounce cleanly inside room walls so candies NEVER leave the room!
		var lim_x := ROOM_HALF_X - 1.35
		var lim_z := ROOM_HALF_Z - 1.35
		if p.x < -lim_x:
			p.x = -lim_x
			v.x = absf(v.x) * 0.55
		elif p.x > lim_x:
			p.x = lim_x
			v.x = -absf(v.x) * 0.55
		if p.z < -lim_z:
			p.z = -lim_z
			v.z = absf(v.z) * 0.55
		elif p.z > lim_z:
			p.z = lim_z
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
				c_rot[cid] = Vector3(_rng.randf_range(-0.18, 0.18), c_rot[cid].y, _rng.randf_range(-0.18, 0.18))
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
		if st != State.FLY_TO_BUCKET and st != State.FLY_TO_TRAY:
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
		elif st == State.FLY_TO_TRAY:
			var target_xf: Transform3D = _fly_target_xform.get(cid, Transform3D.IDENTITY)
			if t >= 1.0:
				c_state[cid] = State.STACKED
				c_pos[cid] = target_xf.origin
				c_rot[cid] = target_xf.basis.get_euler()
				c_scale[cid] = 1.0
				_set_instance_xform(cid, target_xf)
				_bounce_ids[cid] = 0.16 # Juicy squash-and-stretch pop on landing!
				_flying_ids.remove_at(i)
			else:
				var u := ease(t, 0.45)
				var pos := start_p.lerp(target_xf.origin, u)
				pos.y += sin(t * PI) * 0.45
				c_pos[cid] = pos
				c_scale[cid] = lerpf(0.65, 1.08, u)
				c_rot[cid] = c_rot[cid].lerp(target_xf.basis.get_euler(), u)
				_update_candy_visual(cid)
		i -= 1


func _step_landing_bounces(delta: float) -> void:
	if _bounce_ids.is_empty():
		return
	var done: Array[int] = []
	for cid in _bounce_ids.keys():
		var rem: float = _bounce_ids[cid] - delta
		var target_xf: Transform3D = _fly_target_xform.get(cid, Transform3D(Basis.from_euler(c_rot[cid]), c_pos[cid]))
		if rem <= 0.0:
			_set_instance_xform(cid, target_xf)
			done.append(cid)
		else:
			_bounce_ids[cid] = rem
			var p := sin((rem / 0.16) * PI) * 0.24
			var b := target_xf.basis.scaled(Vector3(1.0 + p, maxf(0.7, 1.0 - p * 0.7), 1.0 + p))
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
		if visible_i >= 64:
			break
		var pos := c_pos[cid]
		# Make highlighted candies joyfully hop up and down!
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
