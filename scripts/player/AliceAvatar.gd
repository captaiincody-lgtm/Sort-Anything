extends Node3D
## A single skeleton keeps its current animation and expression across wardrobe changes.

const SCENE_PATH := "res://assets/models/player/alice_wardrobe.glb"
const BAREFOOT_OUTFITS := ["pajamas", "mermaid_diver"]
const POSTURES := {
	"bed_sit": &"BedSit", "chair_scoot": &"Chair",
	"bed_lay": &"BedLay", "tummy_puzzle": &"Puzzle",
}

var _model: Node3D
var _animator: AnimationPlayer
var _arms: GeometryInstance3D
var _bare_feet: GeometryInstance3D
var _head: MeshInstance3D
var _skeleton: Skeleton3D
var _head_index := -1
var _neck_index := -1
var _upper_arm_l := -1
var _forearm_l := -1
var _hand_l := -1
var _upper_arm_r := -1
var _forearm_r := -1
var _hand_r := -1
var _thigh_l := -1
var _shin_l := -1
var _thigh_r := -1
var _shin_r := -1

var _clip: StringName
var _parts: Dictionary = {}
var _sleeves: GeometryInstance3D
var _blink := -1
var _smile := -1
var _blink_timer := 2.5
var _crawl_t := 0.0
var _prone_blend := 0.0
var _bone_overrides: Dictionary = {} # bone_idx -> Quaternion applied post-animation
var _mirror_yaw := 0.0
var _mirror_pitch := 0.0


func build() -> bool:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return false
	var model := packed.instantiate() as Node3D
	_model = model
	add_child(model)
	model.rotation.y = PI
	model.position.z = 0.11
	_animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_arms = model.find_child("AliceArms", true, false) as GeometryInstance3D
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	_bare_feet = model.find_child("AliceFeet", true, false) as GeometryInstance3D
	if _bare_feet == null or not model.find_child("AliceFoundation", true, false):
		return false
	_head = model.find_child("AliceHead", true, false) as MeshInstance3D
	if _animator == null or _arms == null or _skeleton == null or _head == null:
		return false
	for clip in [&"Idle", &"Walk", &"CrouchWalk", &"Kneel", &"Airborne"] + POSTURES.values():
		if not _animator.has_animation(clip):
			return false
		if clip != &"Kneel":
			_animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for child in model.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		geometry.layers = 3
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.layers = 2
	_head_index = _skeleton.find_bone("Head")
	_neck_index = _skeleton.find_bone("Neck")
	_upper_arm_l = _skeleton.find_bone("UpperArm.L")
	_forearm_l = _skeleton.find_bone("Forearm.L")
	_hand_l = _skeleton.find_bone("Hand.L")
	_upper_arm_r = _skeleton.find_bone("UpperArm.R")
	_forearm_r = _skeleton.find_bone("Forearm.R")
	_hand_r = _skeleton.find_bone("Hand.R")
	_thigh_l = _skeleton.find_bone("Thigh.L")
	_shin_l = _skeleton.find_bone("Shin.L")
	_thigh_r = _skeleton.find_bone("Thigh.R")
	_shin_r = _skeleton.find_bone("Shin.R")
	_blink = _head.find_blend_shape_by_name("Blink")
	_smile = _head.find_blend_shape_by_name("Smile")
	for id in GameState.OUTFIT_DEFS:
		var body := model.find_child(id + "_body", true, false) as GeometryInstance3D
		var sleeves := model.find_child(id + "_sleeves", true, false) as GeometryInstance3D
		var hat := model.find_child(id + "_headwear", true, false) as GeometryInstance3D
		if body == null or sleeves == null:
			continue
		_parts[id] = [body, sleeves]
		if hat:
			hat.layers = 2  # Only visible in the mirror and title camera.
			_parts[id].append(hat)
	if not _parts.has("pajamas"):
		return false
	_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return true


func equip(outfit_id: String) -> void:
	var target_id := outfit_id if _parts.has(outfit_id) else "pajamas"
	for id in _parts:
		for part in _parts[id]:
			part.visible = id == target_id
	_bare_feet.visible = target_id in BAREFOOT_OUTFITS
	_sleeves = _parts[target_id][1]
	_sleeves.layers = _arms.layers


func get_bone_local_position(bone_idx: int, bone_offset: Vector3 = Vector3.ZERO) -> Vector3:
	if _skeleton == null or bone_idx < 0 or _model == null:
		return Vector3.ZERO
	var bone_pose := _skeleton.get_bone_global_pose(bone_idx)
	var pt_in_skel := bone_pose * bone_offset
	var xform := _skeleton.transform
	var n := _skeleton.get_parent()
	while n != null and n != self:
		if n is Node3D:
			xform = (n as Node3D).transform * xform
		n = n.get_parent()
	xform = self.transform * xform
	return xform * pt_in_skel


func get_eye_local_position() -> Vector3:
	"""Returns Alice V7's exact eye position in FirstPersonController local space from the live Head bone."""
	if _skeleton == null or _head_index < 0 or _model == null:
		return Vector3(0.0, 1.413, 0.0)
	return get_bone_local_position(_head_index, Vector3(0.0, 0.038, 0.068))


func get_head_forward_local() -> Vector3:
	"""Returns Alice's live face-forward direction in FirstPersonController local space."""
	if _skeleton == null or _head_index < 0 or _model == null:
		return Vector3(0.0, 0.0, -1.0)
	var p0 := get_bone_local_position(_head_index, Vector3(0.0, 0.038, 0.0))
	var p1 := get_bone_local_position(_head_index, Vector3(0.0, 0.038, 0.12))
	return (p1 - p0).normalized()


func _apply_bone_override(bone_idx: int, q: Quaternion) -> void:
	if bone_idx < 0:
		return
	var pose := _skeleton.get_bone_pose_rotation(bone_idx)
	_skeleton.set_bone_pose_rotation(bone_idx, pose * q)
	_bone_overrides[bone_idx] = q


func _clear_bone_overrides() -> void:
	for bidx in _bone_overrides.keys():
		var q: Quaternion = _bone_overrides[bidx]
		var cur := _skeleton.get_bone_pose_rotation(int(bidx))
		_skeleton.set_bone_pose_rotation(int(bidx), cur * q.inverse())
	_bone_overrides.clear()


func _update_posture(posture: String, weight: float, crawl_phase: float = 0.0) -> void:
	# Lay the model around the hips so the rotation doesn't swing Alice off the bed, rug, or floor.
	var offset := Vector3.ZERO
	var angle := 0.0
	var roll := 0.0
	match posture:
		"bed_sit":
			offset = Vector3(0, -0.807, 0.0)
		"chair_scoot":
			offset = Vector3(0, -0.38, 0.05)
		"bed_lay", "tummy_puzzle":
			var lying := posture == "bed_lay"
			angle = 1.48 if lying else -1.43
			var hips := Vector3(0, 0.18, -0.41) if lying else Vector3(0, 0.10, 0.35)
			offset = hips - Vector3(0, 0.917, 0.13).rotated(Vector3.RIGHT, angle)
		"prone_crawl":
			# Belly-crawl with gentle chest lift so Alice's torso clears the floor & her head looks forward!
			angle = -1.40
			var hips := Vector3(0.0, 0.155, 0.56)
			offset = hips - Vector3(0.0, 0.917, 0.13).rotated(Vector3.RIGHT, angle)
			roll = sin(crawl_phase) * 0.055
	position = position.lerp(offset, weight)
	rotation.x = lerpf(rotation.x, angle, weight)
	rotation.z = lerpf(rotation.z, roll, weight)


func update_pose(
	delta: float, local_velocity: Vector3, moving: bool, grounded: bool,
	crouch: float, show_arms: bool, look_pitch: float, posture: String, smiling: bool,
	mirror_look_dir_local: Vector3 = Vector3.ZERO
) -> void:
	var is_prone_posture := (posture == "prone_crawl")
	# Always show Alice's arms & sleeves in 1st-person POV when crawling prone so her hands on the floor are visible!
	_arms.layers = 3 if (show_arms or is_prone_posture) else 2
	if _sleeves:
		_sleeves.layers = _arms.layers
	if is_prone_posture and moving:
		_crawl_t += delta * 6.4
	_prone_blend = lerpf(_prone_blend, 1.0 if is_prone_posture else 0.0, 1.0 if _clip == &"" else clampf(delta * 12.0, 0.0, 1.0))
	_update_posture(posture, 1.0 if _clip == &"" else minf(delta * 12.0, 1.0), _crawl_t)

	var next_clip: StringName = &"Idle"
	if is_prone_posture:
		# Use clean neutral Idle base so our exact procedural crawl pose keeps arms/hands resting ON the floor with ZERO clipping!
		next_clip = &"Idle"
	elif POSTURES.has(posture):
		next_clip = POSTURES[posture]
	elif not grounded:
		next_clip = &"Airborne"
	elif crouch > 0.02:
		next_clip = &"CrouchWalk" if moving and crouch > 0.72 else &"Kneel"
	elif moving:
		next_clip = &"Walk"

	if next_clip != _clip:
		_animator.play(next_clip, 0.14, 0.0 if next_clip == &"Kneel" else 1.0)
		_clip = next_clip
	if _clip == &"Kneel":
		_animator.seek(crouch * _animator.get_animation(_clip).length)
	if _clip in [&"Walk", &"CrouchWalk"]:
		var reference_speed := 2.05 if _clip == &"Walk" else 1.35
		var direction := -1.0 if local_velocity.z > 0.2 else 1.0
		_animator.speed_scale = clampf(local_velocity.length() / reference_speed, 0.45, 2.6) * direction
	else:
		_animator.speed_scale = 1.0

	_clear_bone_overrides()
	_animator.advance(delta)

	# Compute smooth Mirror Eye-Contact yaw & pitch when Alice is looking at herself in the mirror!
	var want_m_yaw := 0.0
	var want_m_pitch := 0.0
	if mirror_look_dir_local.length_squared() > 0.01:
		var d := mirror_look_dir_local.normalized()
		# In FirstPersonController local space: forward is -Z, right is +X, up is +Y.
		# In AliceRig bone space (rotated PI around Y): +Y yaw turns head right (-X in FPC), -X pitch looks UP!
		var horiz_len := maxf(0.05, sqrt(d.x * d.x + d.z * d.z))
		var yaw_from_fwd := atan2(d.x, -d.z)
		want_m_yaw = clampf(-yaw_from_fwd, -0.62, 0.62)
		want_m_pitch = clampf(atan2(d.y, horiz_len), -0.38, 0.42)
	var eye_lerp := clampf(delta * 9.0, 0.0, 1.0)
	_mirror_yaw = lerpf(_mirror_yaw, want_m_yaw, eye_lerp)
	_mirror_pitch = lerpf(_mirror_pitch, want_m_pitch, eye_lerp)

	if _prone_blend > 0.01:
		var pb := _prone_blend
		var c_sin := sin(_crawl_t)
		var c_cos := cos(_crawl_t)
		var move_amp := 1.0 if moving else 0.12

		# 1. Lift Neck & Head comfortably UP so Alice looks level & straight ahead where she's crawling!
		var neck_up := -0.54 * pb
		var head_up := (-0.82 + clampf(-look_pitch * 0.36, -0.28, 0.32)) * pb
		if mirror_look_dir_local.length_squared() > 0.01:
			head_up += (-_mirror_pitch * 0.35) * pb
		_apply_bone_override(_neck_index, Quaternion.from_euler(Vector3(neck_up, _mirror_yaw * 0.30, 0.0)))
		_apply_bone_override(_head_index, Quaternion.from_euler(Vector3(head_up, _mirror_yaw * 0.65, 0.0)))

		# 2. Reach BOTH arms symmetrically FORWARD ahead of shoulders so forearms & palms rest CLEANLY ON THE FLOOR
		#    (visible in 1st-person POV, y ≈ +0.05m..+0.11m, ZERO clipping through y = 0!)
		var reach_l := c_sin * 0.14 * move_amp
		var reach_r := -c_sin * 0.14 * move_amp
		var lift_l := maxf(0.0, c_cos) * 0.08 * move_amp
		var lift_r := maxf(0.0, -c_cos) * 0.08 * move_amp

		_apply_bone_override(_upper_arm_l, Quaternion.from_euler(Vector3((-2.54 - reach_l + lift_l) * pb, 0.12 * pb, -0.34 * pb)))
		_apply_bone_override(_upper_arm_r, Quaternion.from_euler(Vector3((-2.64 - reach_r + lift_r) * pb, -0.12 * pb, 0.34 * pb)))
		_apply_bone_override(_forearm_l, Quaternion.from_euler(Vector3((0.12 - lift_l * 0.4) * pb, 0.0, 0.32 * pb)))
		_apply_bone_override(_forearm_r, Quaternion.from_euler(Vector3((0.16 - lift_r * 0.4) * pb, 0.0, -0.32 * pb)))
		_apply_bone_override(_hand_l, Quaternion.from_euler(Vector3(0.42 * pb, 0.0, 0.0)))
		_apply_bone_override(_hand_r, Quaternion.from_euler(Vector3(0.42 * pb, 0.0, 0.0)))

		# 3. Gentle alternating knee-crawl behind Alice (bent slightly UP so shins/feet never sink into floor)
		var leg_l := maxf(0.0, -c_sin) * 0.24 * move_amp
		var leg_r := maxf(0.0, c_sin) * 0.24 * move_amp
		_apply_bone_override(_thigh_l, Quaternion.from_euler(Vector3((-0.06 - leg_l * 0.35) * pb, 0.0, -0.10 * pb)))
		_apply_bone_override(_thigh_r, Quaternion.from_euler(Vector3((-0.06 - leg_r * 0.35) * pb, 0.0, 0.10 * pb)))
		_apply_bone_override(_shin_l, Quaternion.from_euler(Vector3((-0.24 - leg_l * 0.6) * pb, 0.0, 0.0)))
		_apply_bone_override(_shin_r, Quaternion.from_euler(Vector3((-0.24 - leg_r * 0.6) * pb, 0.0, 0.0)))
	else:
		# Standing / Seated / Mirror Eye Contact head tracking!
		var pitch_rad := clampf(-look_pitch * 0.48, -0.42, 0.42)
		if mirror_look_dir_local.length_squared() > 0.01:
			pitch_rad = clampf(-_mirror_pitch * 0.72, -0.40, 0.42)
			_apply_bone_override(_neck_index, Quaternion.from_euler(Vector3(pitch_rad * 0.28, _mirror_yaw * 0.35, 0.0)))
			_apply_bone_override(_head_index, Quaternion.from_euler(Vector3(pitch_rad * 0.72, _mirror_yaw * 0.65, 0.0)))
		else:
			_apply_bone_override(_head_index, Quaternion.from_euler(Vector3(pitch_rad, 0.0, 0.0)))

	if _blink >= 0:
		_blink_timer -= delta
		if _blink_timer < -0.16:
			_blink_timer = randf_range(2.2, 4.8) if smiling else randf_range(2.6, 5.6)
		_head.set_blend_shape_value(_blink, sin(clampf(-_blink_timer / 0.16, 0.0, 1.0) * PI))
	if _smile >= 0:
		var amount := _head.get_blend_shape_value(_smile)
		_head.set_blend_shape_value(_smile, move_toward(amount, float(smiling), delta * 4.0))
