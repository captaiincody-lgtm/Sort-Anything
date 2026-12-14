extends RefCounted
## Poses Barnaby or Mochi in model space. Travel and interaction stay with the room.
## The two rigs face +Z. Each paw chain has three independent weighted controls.

const HEARTS = preload("res://scripts/candy_room/CritterMotion.gd")
const SWIPE_CONTACT := 0.34

var _rig: Skeleton3D
var _bones := {}
var _rest := {}
var _dog: bool
var _time := 0.0
var _stride := 0.0
var _run := 0.0
var _play := 0.0
var _pat := 2.0
var _swipe := 2.0
var _paw_side := 1
var _blink := 0.0
var _blinks := 0
var _wag := 0.0


func _init(model: Node3D, dog: bool) -> void:
	_dog = dog
	_blink = 1.31 if dog else 2.18
	_rig = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _rig:
		for i in _rig.get_bone_count():
			var key := _rig.get_bone_name(i)
			_bones[key] = i
			_rest[key] = _rig.get_bone_rest(i).origin


static func hearts(size: float) -> CPUParticles3D:
	var burst := HEARTS.pat_hearts()
	burst.position = Vector3(0.0, 0.66, 0.24) * size
	burst.scale_amount_min = 1.5 * size
	burst.scale_amount_max = 2.1 * size
	burst.amount = 9
	burst.local_coords = false
	burst.initial_velocity_min *= size
	burst.initial_velocity_max *= size
	burst.gravity *= size
	return burst


func pat() -> void:
	_pat = 0.0


func swipe(side: int = 1) -> void:
	_paw_side = side
	_swipe = 0.0


func _turn(key: StringName, x: float, y: float, z: float) -> void:
	_rig.set_bone_pose_rotation(_bones[key], Quaternion.from_euler(Vector3(x, y, z)))


func _offset(key: StringName, amount: Vector3) -> void:
	_rig.set_bone_pose_position(_bones[key], _rest[key] + amount)


static func _pulse(time: float, length: float) -> float:
	if time < 0.0 or time >= length:
		return 0.0
	return sin(PI * time / length) ** 2


func _eyes(delta: float, smile: float) -> void:
	_blink -= delta
	var duration := 0.18 if _dog else 0.31
	if _blink < -duration:
		_blinks += 1
		_blink = 2.9 + 0.8 * sin(_blinks * 4.1)
	var closed := maxf(smile, _pulse(-_blink, duration))
	for side in [-1, 1]:
		var name := "EyeL" if side == 1 else "EyeR"
		_offset(name, Vector3(-side * 0.018, -0.006, -0.047) * smoothstep(0.42, 0.95, closed))
		_rig.set_bone_pose_scale(_bones[name], Vector3(1, 1.0 - closed * 0.98, 1))


func _leg(key: String, front: bool, side: int, body: Transform3D, bow: float, reach: float) -> void:
	var shoulder: Vector3 = _rest[key]
	var knee: Vector3 = _rest[key + "Knee"]
	var paw: Vector3 = _rest[key + "Paw"]
	var top := body * shoulder
	var size := 1.0 if _dog else 0.81
	# Stagger the leading and trailing paws. Swing forward in the air, sweep
	# back under the animal during contact, then gather for the next bound.
	var beat := _stride + 0.37 * side + (0.0 if front else PI + 0.27)
	var swing := sin(beat) * _run
	var lift := maxf(0.0, cos(beat)) * _run
	var step := Vector3(0, 0.087 * lift, 0.131 * swing) * size
	if front:
		step += Vector3(side * 0.023, 0.0, 0.102) * bow
		if side == _paw_side:
			step += Vector3(0.063 * side, 0.142, 0.044) * reach
			var tap := _pulse(_swipe - 0.19, 0.30)
			step += Vector3(-0.097 * side, -0.066, 0.154) * tap
	var foot := paw + step
	var bend := (top - shoulder).lerp(step, 0.53)
	var compression := maxf(0.0, shoulder.distance_to(paw) - top.distance_to(foot))
	bend.z += (-1.0 if front else 1.0) * compression * 0.40
	bend.y += 0.012 * lift
	var mid := knee + bend
	_offset(key, top - shoulder)
	_offset(key + "Knee", bend)
	_offset(key + "Paw", step)
	# Angle the upper and lower segments toward the next joint.
	var upper := Quaternion((knee - shoulder).normalized(), (mid - top).normalized())
	var lower := Quaternion((paw - knee).normalized(), (foot - mid).normalized())
	_rig.set_bone_pose_rotation(_bones[key], upper)
	_rig.set_bone_pose_rotation(_bones[key + "Knee"], upper.slerp(lower, 0.6))
	var curl := (0.57 - 0.23 * swing) * lift
	if front and side == _paw_side:
		curl -= 0.78 * reach
	_turn(key + "Paw", curl, 0, -side * lift * 0.12)


func pose(delta: float, speed: float = 0.0, at_toy: bool = false) -> void:
	if not _rig:
		return
	_time += delta
	_pat += delta
	_swipe += delta
	_run = move_toward(_run, clampf(speed / 3.0, 0, 1), delta * 7.0)
	_play = _play + delta if at_toy else 0.0
	if speed > 0.0:
		_stride += speed * delta * (4.05 if _dog else 4.5)
	var nuzzle := smoothstep(0.0, 0.16, _pat) * (1.0 - smoothstep(0.74, 1.23, _pat))
	var bow := 0.0
	if at_toy:
		var cycle := fmod(_play, 2.84)
		if _dog:
			bow = smoothstep(0.09, 0.43, cycle) * (1.0 - smoothstep(1.15, 1.51, cycle))
		elif _play <= delta or cycle < delta:
			swipe(-_paw_side)
	var reach := smoothstep(0.0, 0.19, _swipe) * (1.0 - smoothstep(0.42, 0.77, _swipe))
	var breath := sin(_time * (4.9 if _dog else 3.12))
	var still := 1.0 - _run
	var spring := (0.5 + 0.5 * sin(_stride)) * _run
	var roll := sin(_time * 2.0) * 0.024 * still + reach * 0.095 * _paw_side
	var pitch := 0.32 * bow - 0.063 * nuzzle + 0.145 * _run * cos(_stride)
	var shift := Vector3(-_paw_side * 0.033 * reach, 0.006 * breath * still - 0.049 * bow + 0.022 * spring - 0.016 * _run, 0.017 * reach)
	_offset("Body", shift)
	_turn("Body", pitch, 0, roll)
	var torso: Transform3D = _rig.get_bone_global_pose(_bones["Body"]) * _rig.get_bone_global_rest(_bones["Body"]).affine_inverse()
	var cock := _pulse(fmod(_time + 0.22, 4.1), 1.84) - _pulse(fmod(_time + 2.02, 4.1), 1.36)
	var tilt := (0.25 * cock * still + nuzzle * 0.26 - _paw_side * reach * 0.14)
	var look := -0.066 * still - 0.17 * nuzzle - pitch * 0.77 + 0.17 * reach + 0.037 * breath
	var yaw := sin(_time * 1.72) * still * 0.18 + 0.19 * nuzzle * sin(_pat * 8.4) + _paw_side * reach * 0.11
	_turn("Head", look, yaw, tilt)
	_eyes(delta, nuzzle)
	_turn("Charm", -pitch + 0.13 * breath + 0.26 * spring, 0, 0.09 * sin(_time * 4.7) + 0.18 * _run * sin(_stride))
	for side in [-1, 1]:
		var suffix := "L" if side > 0 else "R"
		var flick := _pulse(fmod(_time + side * 0.95 + 3.48, 3.48), 0.23)
		if _dog:
			var flap := _run * (0.5 + 0.5 * sin(_stride - 0.77 + 0.24 * side))
			_turn("Ear" + suffix, 0.5 * flap + 0.39 * flick, 0.06 * side * breath, side * (0.65 * flap + 0.12 * nuzzle + 0.1 * bow))
			_turn("Wing" + suffix, 0, -side * 0.09 * spring, side * (0.17 * breath + 0.13 * nuzzle))
		else:
			_turn("Ear" + suffix, 0.33 * flick + 0.22 * _run, 0.12 * side * flick, -side * (0.34 * flick + 0.23 * nuzzle))
			_turn("Whisker" + suffix, 0, 0.10 * side * breath, 0.12 * side * nuzzle)
			_turn("Bow" + suffix, 0, 0, side * (0.09 * breath - 0.22 * spring))
		_leg("Front" + suffix, true, side, torso, bow, reach)
		_leg("Hind" + suffix, false, side, torso, bow, reach)
	if _dog:
		_turn("Tongue", 0.17 + 0.18 * sin(_time * 14.8) + 0.31 * spring, 0, 0.09 * sin(_time * 7.0))
	_wag += delta * (11.0 + 7.5 * nuzzle + 4.0 * bow if _dog else 2.6 + 3.7 * reach)
	for i in 7:
		var lag := 0.4 * i
		var sweep := sin(_wag - lag)
		if _dog:
			_turn("Tail%d" % i, 0.079 * sin(_wag * 0.5 - lag) - 0.10 * _run, 0, (0.21 if i < 3 else 0.086) * sweep)
		else:
			var flick := 0.19 * _pulse(fmod(_time, 2.72) - i * 0.04, 0.49)
			_turn("Tail%d" % i, -0.19 * _run + 0.028 * cos(_wag - lag), 0.13 * sweep, 0.072 * sweep + flick)
