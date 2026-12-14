extends RefCounted
## Poses one CandyRig in model space. The room owns travel, collisions and candy.
## Both Blender rigs use parallel bones, +Y up and +Z forward after glTF import.

var _skeleton: Skeleton3D
var _id := {}
var _rest: Array[Vector3] = []
var _clock := 0.0
var _blink_in := 0.0
var _blink_count := 0
var _stride := 0.0
var _run := 0.0
var _pat_time := 2.0
var _interest := 0.0
var _index: int
var _previous_state := ""
var _land_time := 1.0
var _wave_time := 2.0
var _wave_side := 1
var _hanging := 0.0
var _grip := Vector3.ZERO
var _scale := 1.0


func _init(model: Node3D, index: int, phase: float = 0.0) -> void:
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	_index = index
	_scale = model.scale.x
	_clock = index * 2.13 + phase
	_blink_in = (1.1 if model.find_child("HelperBandana", true, false) else 1.86) + index * 0.73
	_wave_side = -1 if index % 2 == 0 else 1
	if _skeleton:
		for i in _skeleton.get_bone_count():
			_id[_skeleton.get_bone_name(i)] = i
			_rest.append(_skeleton.get_bone_rest(i).origin)


func _turn(joint: StringName, x: float, y: float, z: float) -> void:
	_skeleton.set_bone_pose_rotation(_id[joint], Quaternion.from_euler(Vector3(x, y, z)))


func _move(joint: StringName, offset: Vector3) -> void:
	var i: int = _id[joint]
	_skeleton.set_bone_pose_position(i, _rest[i] + offset)


static func _pulse(t: float, length: float) -> float:
	if t < 0.0 or t >= length:
		return 0.0
	return sin(PI * t / length) ** 2


func _blink(delta: float, smile: float, size: float) -> void:
	_blink_in -= delta
	if _blink_in < -0.18:
		_blink_count += 1
		_blink_in = 2.2 + 0.94 * sin(_blink_count * 4.3 + _index)
		if (_blink_count + _index) % 5 == 2:
			_blink_in = 0.12
	var shut := maxf(smile, _pulse(-_blink_in, 0.18))
	# Sink the compressed eyes into the face to reveal the curved lids.
	for suffix in ["L", "R"]:
		var key: String = "Eye" + suffix
		var inward := -1.0 if suffix == "L" else 1.0
		_move(key, Vector3(inward * 0.41, -0.13, -1.0) * smoothstep(0.44, 0.96, shut) * size)
		_skeleton.set_bone_pose_scale(_id[key], Vector3(1.0, 1.0 - 0.98 * shut, 1.0))


func pat() -> void:
	_pat_time = 0.0


func rat(delta: float, r: Dictionary, watching: bool) -> void:
	if not _skeleton:
		return
	var state: String = r["state"]
	var bucket: Node3D = r["bucket_node"]
	var busy: bool = bucket.visible or not r["carried_cids"].is_empty()
	var running := state in ["wild_fetch", "wild_carry", "wild_return", "helper_fetch", "helper_deliver", "helper_retreat"]
	var jumping := state == "hopping"
	_clock += delta * (1.0 + _index * 0.045)
	_pat_time += delta
	_land_time += delta
	if _previous_state == "hopping" and not jumping:
		_land_time = 0.0
	_previous_state = state
	_run = move_toward(_run, 1.0 if running else 0.0, delta * 9.0)
	_interest = move_toward(_interest, 1.0 if watching else 0.0, delta * 4.5)
	_stride = float(r["hop"])
	var leap := sin(PI * float(r["hop_progress"])) if jumping else 0.0
	var landing := _pulse(_land_time, 0.18)
	var rest := (1.0 - _run) * (1.0 - leap)
	var pleased := smoothstep(0.0, 0.16, _pat_time) * (1.0 - smoothstep(0.58, 0.94, _pat_time))
	var breathe := sin(_clock * 3.35)
	var sniff_t := fmod(_clock, 3.35)
	var sniff := (_pulse(sniff_t - 0.31, 0.24) + 0.86 * _pulse(sniff_t - 0.62, 0.21)) * rest
	var curious := _pulse(fmod(_clock + 1.65, 4.7), 1.66)
	var bounce := absf(sin(_stride)) * _run
	var carry_limit := 0.40 if busy else 1.0
	var bob := 0.003 * breathe * rest + 0.011 * bounce - 0.006 * landing
	_move("Body", Vector3(0, bob + 0.006 * pleased, 0))
	_turn("Body", 0.045 * _run * cos(_stride * 2.0), 0, 0.032 * _run * sin(_stride))
	_turn("Cloak", 0.024 * breathe + 0.085 * bounce + 0.15 * leap, 0, 0)
	var tilt := 0.19 * curious + _interest * 0.13 * sin(_clock * 2.0) - 0.25 * pleased
	var lift := 0.13 * _interest + 0.11 * sniff + 0.15 * pleased + 0.032 * breathe
	var yaw := 0.15 * sin(_clock * 1.72) * rest + 0.18 * pleased * sin(_pat_time * 10.5)
	_turn("Head", -lift * carry_limit + 0.05 * landing, yaw * carry_limit, tilt * rest * carry_limit)
	_move("Nose", Vector3(0, 0.0035 * sniff, 0.002 * sniff))
	_blink(delta, pleased, 0.019)

	for s in [-1, 1]:
		var side := "L" if s > 0 else "R"
		var flick_t := fmod(_clock + (0.0 if s > 0 else 1.69), 3.76)
		var flick := _pulse(flick_t - 0.76, 0.18) + 0.63 * _pulse(flick_t - 1.0, 0.14)
		_turn("Ear" + side, -0.52 * flick - 0.30 * pleased - 0.12 * bounce, s * 0.22 * flick, -s * (0.23 * flick + 0.22 * pleased))
		_turn("Whisker" + side, 0, s * 0.13 * sniff, s * (0.16 * sniff + 0.04 * breathe))
		# Diagonal pairs take alternating steps. The shoulders stay weighted to the torso.
		var step: float = s * sin(_stride)
		var swing: float = s * cos(_stride) * _run
		_move("Front" + side, Vector3(0, 0.034 * maxf(0, step) * _run + 0.033 * leap, -0.048 * swing + 0.015 * leap))
		_move("Hind" + side, Vector3(0, 0.027 * maxf(0, -step) * _run + 0.023 * leap, 0.034 * swing - 0.02 * leap))
	for i in 6:
		var lag := i * 0.48
		var wag := 0.046 * sin(2.45 * _clock - lag) + 0.087 * pleased * sin(13 * _pat_time - lag)
		_turn("Tail%d" % i, 0, wag + 0.027 * _run * sin(_stride - lag), 0.12 * sin(_clock * 3.2 - lag) if i >= 3 else 0.0)
	# The handle rotates at the bite point. Gravity keeps the pail upright under the chin.
	var head: int = _id["Head"]
	var head_delta := _skeleton.get_bone_global_pose(head) * _skeleton.get_bone_global_rest(head).affine_inverse()
	_grip = (head_delta * Vector3(0, 0.126, 0.184)) * _scale
	if bucket.visible:
		bucket.rotation.x = deg_to_rad(-16.0) + 0.11 * _run * sin(_stride - 0.9) + 0.07 * leap
		bucket.position = _grip - bucket.basis * Vector3(0, 0.267, 0)


func mouth() -> Vector3:
	return _grip


func spider(delta: float, s: Dictionary) -> void:
	if not _skeleton:
		return
	var on_silk: bool = s["web_state"] != "roam"
	var walking: bool = not on_silk and s["pause"] <= 0.0
	var state: String = "web" if on_silk else ("walk" if walking else "pause")
	_clock += delta * (1.0 + _index * 0.04)
	_land_time += delta
	_wave_time += delta
	if state == "pause" and state != _previous_state:
		_land_time = 0.0 if _previous_state != "" else 1.0
		if float(s["pause"]) > 1.12:
			_wave_side *= -1
			_wave_time = -minf(0.22 + _index * 0.18, float(s["pause"]) - 1.1)
	_previous_state = state
	_hanging = move_toward(_hanging, 1.0 if on_silk else 0.0, delta * 5.0)
	_run = move_toward(_run, 1.0 if walking else 0.0, delta * 9.0)
	if walking:
		_stride = float(s["hop_t"])
	var wave := smoothstep(0.0, 0.24, _wave_time) * (1.0 - smoothstep(0.78, 1.10, _wave_time))
	wave *= (1.0 - _hanging) * (1.0 - _run)
	var flutter := sin((_wave_time - 0.18) * 21.0) * wave
	var idle := 1.0 - maxf(_hanging, _run)
	var rock := sin(_clock * 3.3)
	var hop := absf(sin(_stride)) * _run
	var land := _pulse(_land_time, 0.16)
	var ready := (1.0 - smoothstep(0.0, 0.19, float(s["pause"]))) if state == "pause" else 0.0
	var pop := 0.004 * rock + 0.009 * wave - 0.011 * (ready + land) + 0.006 * hop
	_move("Body", Vector3(0, pop, 0))
	_turn("Body", 0.064 * cos(2 * _stride) * _run, 0, 0.023 * rock)
	_turn("Head", -0.075 * idle - 0.11 * wave + 0.31 * _hanging, 0.15 * sin(1.8 * _clock) * idle, -_wave_side * 0.21 * wave + 0.065 * rock)
	_turn("Lantern", 0.064 * rock - 0.13 * hop, 0.068 * sin(_clock * 2.1), -0.08 * wave * _wave_side)
	_turn("Hat", 0.04 * rock - 0.11 * hop + 0.13 * land, 0, 0.062 * flutter + 0.06 * wave)
	_turn("Charm", 0.20 * sin(_clock * 5.0), 0, 0.31 * sin(_clock * 5.6) + 0.27 * flutter)
	_blink(delta, 0.0, 0.029)
	for sign_x in [-1, 1]:
		var side := "L" if sign_x > 0 else "R"
		var tap := sin(12.0 * _clock + sign_x * 1.2)
		_turn("Palp" + side, 0.18 * tap, 0, sign_x * (0.23 * tap - 0.34 * _hanging))
		for i in 4:
			var key := str(i) + side
			var alternating: int = sign_x if i % 2 == 0 else -sign_x
			var reach: float = alternating * sin(_stride)
			var lift := 0.33 * maxf(0, reach) * _run
			var sweep: float = alternating * cos(_stride) * _run
			var curl := _hanging * (0.30 + 0.12 * sin(_clock * 9.0 + i * 1.9))
			var raise_paw := wave if i == 0 and sign_x == _wave_side else 0.0
			var bend := 2.22 * raise_paw
			if raise_paw > 0.0:
				bend += 0.39 * flutter
			# Upper and lower leg rotate around separate pivots. A raised
			# foreleg waves at the wrist while the other feet support the body.
			_turn("Leg" + key, -0.20 * raise_paw, sign_x * (0.38 * sweep + 0.52 * raise_paw), sign_x * (lift + 0.49 * raise_paw - curl))
			_turn("Shin" + key, 0, 0, sign_x * (bend + curl * 0.25 - lift * 0.5))


static func pat_hearts() -> CPUParticles3D:
	# Build a pixel heart as horizontal strips so it stays legible through
	# the room's pixel filter, including when looking down at a floor rat.
	var strips := [
		Vector3i(-3, -1, 2), Vector3i(1, 3, 2),
		Vector3i(-4, 4, 1), Vector3i(-4, 4, 0),
		Vector3i(-3, 3, -1), Vector3i(-2, 2, -2), Vector3i(-1, 1, -3)
	]
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	for strip in strips:
		var y: int = strip.z
		var left: int = strip.x
		var right: int = strip.y
		for xy in [Vector2(left,y), Vector2(right,y), Vector2(right,y+1), Vector2(left,y), Vector2(right,y+1), Vector2(left,y+1)]:
			mesh.surface_add_vertex(Vector3(xy.x, xy.y, 0.0) * 0.006)
	mesh.surface_end()
	var hearts := CPUParticles3D.new()
	hearts.mesh = mesh
	hearts.emitting = false
	hearts.one_shot = true
	hearts.amount = 7
	hearts.lifetime = 0.82
	hearts.explosiveness = 0.6
	hearts.direction = Vector3.UP
	hearts.spread = 41.0
	hearts.initial_velocity_min = 0.36
	hearts.initial_velocity_max = 0.63
	hearts.gravity = Vector3(0, -0.42, 0)
	hearts.position = Vector3(0, 0.282, 0.095)
	hearts.color_ramp = Gradient.new()
	hearts.color_ramp.colors = PackedColorArray([Color("ff3476"), Color("ffb9e1")])
	hearts.scale_amount_curve = Curve.new()
	hearts.scale_amount_curve.add_point(Vector2(0, 0.28))
	hearts.scale_amount_curve.add_point(Vector2(0.17, 1))
	hearts.scale_amount_curve.add_point(Vector2(0.58, 0.83))
	hearts.scale_amount_curve.add_point(Vector2(1, 0))
	hearts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return hearts
