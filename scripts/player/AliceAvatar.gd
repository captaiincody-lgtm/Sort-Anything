extends Node3D
## A single skeleton keeps its current animation and expression across wardrobe changes.

const SCENE_PATH := "res://assets/models/player/alice_wardrobe.glb"
const BAREFOOT_OUTFITS := ["pajamas", "mermaid_diver"]
const SLEEVELESS_OUTFITS := ["mermaid_diver"]
const STANDING_HEIGHT := 1.85
const CROUCH_HEIGHT := 1.38
const EYE_HEIGHT := 1.69
const EYE_OFFSET := Vector3(0.0, 0.041, 0.0734)
# Resting pelvis in avatar space, including the model's forward offset.
const HIP_PIVOT := Vector3(0.0, 1.078, 0.1336)
const STRIDE_SCALE := 1.186
const POSTURES := {
	"bed_sit": &"BedSit", "chair_scoot": &"Chair",
	"bed_lay": &"BedLay", "tummy_puzzle": &"Puzzle",
}

# Blender-verified anatomical prone forearm-crawl poses (rest-relative quaternions).
# Keeps pelvis, thighs, shins & feet resting cleanly ON TOP of the floor (ZERO clipping!)
# while elbows, forearms, and flat palms-down hands rest naturally in front of Alice's view.
const PRONE_BONES := [
	"Hips", "Clavicle.L", "Clavicle.R",
	"Spine", "Chest", "Neck", "Head",
	"UpperArm.L", "Forearm.L", "Hand.L",
	"UpperArm.R", "Forearm.R", "Hand.R",
	"Thigh.L", "Shin.L", "Foot.L",
	"Thigh.R", "Shin.R", "Foot.R",
]

const PRONE_IDLE: Dictionary = {
	"Hips": Quaternion.IDENTITY,
	"Clavicle.L": Quaternion.IDENTITY,
	"Clavicle.R": Quaternion.IDENTITY,
	"Spine": Quaternion(-0.09585, +0.00000, +0.00000, +0.99540),
	"Chest": Quaternion(-0.12187, +0.00000, +0.00000, +0.99255),
	"Neck": Quaternion(-0.20791, +0.00000, +0.00000, +0.97815),
	"Head": Quaternion(-0.30902, +0.00000, +0.00000, +0.95106),
	"UpperArm.L": Quaternion(-0.73884, -0.28019, -0.27450, +0.54796),
	"Forearm.L": Quaternion(-0.29754, +0.75544, -0.09868, +0.57537),
	"Hand.L": Quaternion(-0.03031, +0.10431, -0.05654, +0.99247),
	"UpperArm.R": Quaternion(-0.73884, +0.28019, +0.27450, +0.54796),
	"Forearm.R": Quaternion(-0.29754, -0.75544, +0.09868, +0.57537),
	"Hand.R": Quaternion(-0.03031, -0.10431, +0.05654, +0.99247),
	"Thigh.L": Quaternion(-0.03383, +0.00368, -0.04000, +0.99862),
	"Shin.L": Quaternion(+0.01744, +0.00048, +0.00045, +0.99985),
	"Foot.L": Quaternion(+0.32557, +0.00000, -0.00000, +0.94552),
	"Thigh.R": Quaternion(-0.03383, -0.00478, +0.03988, +0.99862),
	"Shin.R": Quaternion(+0.01744, -0.00048, -0.00047, +0.99985),
	"Foot.R": Quaternion(+0.32557, +0.00000, -0.00000, +0.94552),
}

const PRONE_REACH_L: Dictionary = {
	"Hips": Quaternion.IDENTITY,
	"Clavicle.L": Quaternion.IDENTITY,
	"Clavicle.R": Quaternion.IDENTITY,
	"Spine": Quaternion(-0.09582, +0.00367, -0.02150, +0.99516),
	"Chest": Quaternion(-0.12181, +0.00372, -0.03031, +0.99208),
	"Neck": Quaternion(-0.20791, +0.00000, +0.00000, +0.97815),
	"Head": Quaternion(-0.30902, +0.00000, +0.00000, +0.95106),
	"UpperArm.L": Quaternion(-0.77783, -0.18084, -0.38690, +0.46107),
	"Forearm.L": Quaternion(-0.21049, +0.71844, -0.06375, +0.65990),
	"Hand.L": Quaternion(-0.03744, +0.10437, -0.04062, +0.99300),
	"UpperArm.R": Quaternion(-0.66370, +0.34962, +0.23446, +0.61830),
	"Forearm.R": Quaternion(-0.37162, -0.72582, +0.15640, +0.55733),
	"Hand.R": Quaternion(-0.03031, -0.10431, +0.05654, +0.99247),
	"Thigh.L": Quaternion(-0.03383, +0.00368, -0.04000, +0.99862),
	"Shin.L": Quaternion(+0.01744, +0.00048, +0.00045, +0.99985),
	"Foot.L": Quaternion(+0.32557, +0.00000, -0.00000, +0.94552),
	"Thigh.R": Quaternion(-0.03211, -0.01366, +0.10013, +0.99436),
	"Shin.R": Quaternion(+0.01641, -0.00191, -0.03707, +0.99918),
	"Foot.R": Quaternion(+0.32557, +0.00000, -0.00000, +0.94552),
}

const PRONE_REACH_R: Dictionary = {
	"Hips": Quaternion.IDENTITY,
	"Clavicle.L": Quaternion.IDENTITY,
	"Clavicle.R": Quaternion.IDENTITY,
	"Spine": Quaternion(-0.09582, -0.00367, +0.02150, +0.99516),
	"Chest": Quaternion(-0.12181, -0.00372, +0.03031, +0.99208),
	"Neck": Quaternion(-0.20791, +0.00000, +0.00000, +0.97815),
	"Head": Quaternion(-0.30902, +0.00000, +0.00000, +0.95106),
	"UpperArm.L": Quaternion(-0.66370, -0.34962, -0.23446, +0.61830),
	"Forearm.L": Quaternion(-0.37162, +0.72582, -0.15640, +0.55733),
	"Hand.L": Quaternion(-0.03031, +0.10431, -0.05654, +0.99247),
	"UpperArm.R": Quaternion(-0.77783, +0.18084, +0.38690, +0.46107),
	"Forearm.R": Quaternion(-0.21049, -0.71844, +0.06375, +0.65990),
	"Hand.R": Quaternion(-0.03744, -0.10437, +0.04062, +0.99300),
	"Thigh.L": Quaternion(-0.03210, +0.01086, -0.10048, +0.99436),
	"Shin.L": Quaternion(+0.01641, +0.00286, +0.03700, +0.99918),
	"Foot.L": Quaternion(+0.32557, +0.00000, -0.00000, +0.94552),
	"Thigh.R": Quaternion(-0.03383, -0.00478, +0.03988, +0.99862),
	"Shin.R": Quaternion(+0.01744, -0.00048, -0.00047, +0.99985),
	"Foot.R": Quaternion(+0.32557, +0.00000, -0.00000, +0.94552),
}

var _model: Node3D
var _animator: AnimationPlayer
var _arms: GeometryInstance3D
var _bare_feet: GeometryInstance3D
var _head: MeshInstance3D
var _skeleton: Skeleton3D
var _head_index := -1
var _neck_index := -1
var _bone_indices: Dictionary = {}

var _clip: StringName
var _parts: Dictionary = {}
var _sleeves: GeometryInstance3D
var _blink := -1
var _smile := -1
var _blink_timer := 2.5
var _crawl_t := 0.0
var _crawl_amp := 0.0
var _prone_blend := 0.0
var _bone_prev_poses: Dictionary = {} # bone_idx -> Quaternion before override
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
	_bone_indices.clear()
	for bname in PRONE_BONES:
		_bone_indices[bname] = _skeleton.find_bone(bname)
	_blink = _head.find_blend_shape_by_name("Blink")
	_smile = _head.find_blend_shape_by_name("Smile")
	for id in GameState.OUTFIT_DEFS:
		var body := model.find_child(id + "_body", true, false) as GeometryInstance3D
		var sleeves := model.find_child(id + "_sleeves", true, false) as GeometryInstance3D
		var hat := model.find_child(id + "_headwear", true, false) as GeometryInstance3D
		if body == null or (sleeves == null and id not in SLEEVELESS_OUTFITS):
			continue
		_parts[id] = {"body": body, "sleeves": sleeves, "hat": hat}
		if hat:
			hat.layers = 2  # Only visible in the mirror and title camera.
	if not _parts.has("pajamas"):
		return false
	_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return true


func equip(outfit_id: String) -> void:
	var target_id := outfit_id if _parts.has(outfit_id) else "pajamas"
	for id in _parts:
		for part in _parts[id].values():
			if part:
				part.visible = id == target_id
	_bare_feet.visible = target_id in BAREFOOT_OUTFITS
	_sleeves = _parts[target_id].sleeves
	if _sleeves:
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
		return Vector3(0.0, EYE_HEIGHT, 0.0)
	return get_bone_local_position(_head_index, EYE_OFFSET)


func get_head_forward_local() -> Vector3:
	"""Returns Alice's live face-forward direction in FirstPersonController local space."""
	if _skeleton == null or _head_index < 0 or _model == null:
		return Vector3(0.0, 0.0, -1.0)
	var p0 := get_eye_local_position()
	var p1 := get_bone_local_position(_head_index, EYE_OFFSET + Vector3.BACK * 0.12)
	return (p1 - p0).normalized()


func _apply_bone_override(bone_idx: int, q: Quaternion, replace_anim: bool = false, blend: float = 1.0) -> void:
	if bone_idx < 0:
		return
	var cur := _skeleton.get_bone_pose_rotation(bone_idx)
	if not _bone_prev_poses.has(bone_idx):
		_bone_prev_poses[bone_idx] = cur
	if replace_anim:
		var rest_q := _skeleton.get_bone_rest(bone_idx).basis.get_rotation_quaternion()
		var target_q := (rest_q * q).normalized()
		_skeleton.set_bone_pose_rotation(bone_idx, cur.slerp(target_q, clampf(blend, 0.0, 1.0)))
	else:
		_skeleton.set_bone_pose_rotation(bone_idx, (cur * q).normalized())


func _clear_bone_overrides() -> void:
	for bidx in _bone_prev_poses.keys():
		_skeleton.set_bone_pose_rotation(int(bidx), _bone_prev_poses[bidx])
	_bone_prev_poses.clear()


func _update_posture(posture: String, weight: float, crawl_phase: float = 0.0) -> void:
	# Lay the model around the hips so the rotation doesn't swing Alice off the bed, rug, or floor.
	var offset := Vector3.ZERO
	var angle := 0.0
	var roll := 0.0
	match posture:
		"bed_sit":
			offset = Vector3(0, 0.10 - HIP_PIVOT.y, 0.0)
		"chair_scoot":
			offset = Vector3(0, 0.57 - HIP_PIVOT.y, 0.05)
		"bed_lay", "tummy_puzzle":
			var lying := posture == "bed_lay"
			angle = 1.48 if lying else -1.43
			var hips := Vector3(0, 0.19, -0.41) if lying else Vector3(0, 0.13, 0.35)
			offset = hips - HIP_PIVOT.rotated(Vector3.RIGHT, angle)
		"prone_crawl":
			# Exact flat prone alignment (-PI/2) so pelvis, thighs, shins & feet rest 100% ON TOP of the floor (zero clipping!)
			# while the Spine+Chest arch lifts Alice's upper chest & head naturally forward!
			angle = -PI * 0.5
			var hips := Vector3(0.0, 0.14, 0.42)
			offset = hips - HIP_PIVOT.rotated(Vector3.RIGHT, angle)
			roll = sin(crawl_phase) * 0.025 * _crawl_amp
	position = position.lerp(offset, weight)
	rotation.x = lerpf(rotation.x, angle, weight)
	rotation.z = lerpf(rotation.z, roll, weight)


func update_pose(
	delta: float, local_velocity: Vector3, moving: bool, grounded: bool,
	crouch: float, show_arms: bool, look_pitch: float, posture: String, smiling: bool,
	mirror_look_dir_local: Vector3 = Vector3.ZERO
) -> void:
	var is_prone_posture := (posture == "prone_crawl")
	# Always show Alice's arms & sleeves in 1st-person POV when crawling prone so her forearms/palms on the floor are visible!
	_arms.layers = 3 if (show_arms or is_prone_posture) else 2
	if _sleeves:
		_sleeves.layers = _arms.layers
	if is_prone_posture and moving:
		_crawl_t += delta * 5.8
	_crawl_amp = lerpf(_crawl_amp, 1.0 if (is_prone_posture and moving) else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_prone_blend = lerpf(_prone_blend, 1.0 if is_prone_posture else 0.0, 1.0 if _clip == &"" else clampf(delta * 12.0, 0.0, 1.0))
	_update_posture(posture, 1.0 if _clip == &"" else minf(delta * 12.0, 1.0), _crawl_t)

	var next_clip: StringName = &"Idle"
	if is_prone_posture:
		next_clip = &"Puzzle"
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
		var reference_speed := (2.05 if _clip == &"Walk" else 1.35) * STRIDE_SCALE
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
		var horiz_len := maxf(0.05, sqrt(d.x * d.x + d.z * d.z))
		var yaw_from_fwd := atan2(d.x, -d.z)
		want_m_yaw = clampf(-yaw_from_fwd, -0.62, 0.62)
		want_m_pitch = clampf(atan2(d.y, horiz_len), -0.38, 0.42)
	var eye_lerp := clampf(delta * 9.0, 0.0, 1.0)
	_mirror_yaw = lerpf(_mirror_yaw, want_m_yaw, eye_lerp)
	_mirror_pitch = lerpf(_mirror_pitch, want_m_pitch, eye_lerp)

	if _prone_blend > 0.01:
		var pb := _prone_blend
		var c_phase := sin(_crawl_t) * _crawl_amp
		for bname in PRONE_BONES:
			var bidx: int = int(_bone_indices.get(bname, -1))
			if bidx < 0:
				continue
			var q_idle: Quaternion = PRONE_IDLE[bname]
			var q_target := q_idle
			if c_phase > 0.001:
				q_target = q_idle.slerp(PRONE_REACH_L[bname], c_phase)
			elif c_phase < -0.001:
				q_target = q_idle.slerp(PRONE_REACH_R[bname], -c_phase)
			# Layer gentle live head look-pitch & mirror eye-contact right on top of the anatomical prone head pose!
			if bname == "Neck":
				var extra_n := Quaternion.from_euler(Vector3(0.0, _mirror_yaw * 0.30, 0.0))
				q_target = (q_target * extra_n).normalized()
			elif bname == "Head":
				var extra_pitch := clampf(-look_pitch * 0.32, -0.26, 0.28)
				if mirror_look_dir_local.length_squared() > 0.01:
					extra_pitch += -_mirror_pitch * 0.32
				var extra_h := Quaternion.from_euler(Vector3(extra_pitch, _mirror_yaw * 0.65, 0.0))
				q_target = (q_target * extra_h).normalized()
			_apply_bone_override(bidx, q_target, true, pb)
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
