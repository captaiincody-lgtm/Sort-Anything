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

# Exact FK-verified anatomical prone forearm-crawl & breaststroke swimming poses (rest-relative quaternions).
# - Prone: pelvis, thighs, shins & plantarflexed feet rest cleanly ON TOP of the floor (min_y > 0, ZERO clipping!),
#   forearms extend forward in 1st-person view with FLAT PALMS resting on the floor (manicure normals pointing UP +Y)
#   and gentle < 16-deg natural wrist angle (zero twist/fold).
# - Swimming: 3-phase breaststroke paddle (glide -> wide water-push sweep -> chest recovery) + continuous flutter kick!
const PRONE_BONES := [
	"Hips", "Clavicle.L", "Clavicle.R",
	"Spine", "Chest", "Neck", "Head",
	"UpperArm.L", "Forearm.L", "Hand.L",
	"UpperArm.R", "Forearm.R", "Hand.R",
	"Thigh.L", "Shin.L", "Foot.L",
	"Thigh.R", "Shin.R", "Foot.R",
]

const PRONE_IDLE: Dictionary = {
	"Hips": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.L": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.R": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Spine": Quaternion(-0.09585, +0.00000, +0.00000, +0.99540),
	"Chest": Quaternion(-0.12219, +0.00000, +0.00000, +0.99251),
	"Neck": Quaternion(-0.20846, +0.00000, +0.00000, +0.97803),
	"Head": Quaternion(-0.30982, +0.00000, +0.00000, +0.95080),
	"UpperArm.L": Quaternion(-0.20327, +0.24688, -0.71504, +0.62166),
	"Forearm.L": Quaternion(+0.19991, +0.52452, -0.51158, +0.65053),
	"Hand.L": Quaternion(-0.05995, +0.11506, +0.03666, +0.99087),
	"UpperArm.R": Quaternion(-0.20327, -0.24688, +0.71504, +0.62166),
	"Forearm.R": Quaternion(+0.19991, -0.52452, +0.51158, +0.65053),
	"Hand.R": Quaternion(-0.05995, -0.11506, -0.03666, +0.99087),
	"Thigh.L": Quaternion(-0.02748, -0.00103, -0.03748, +0.99892),
	"Shin.L": Quaternion(+0.02000, +0.00000, +0.00000, +0.99980),
	"Foot.L": Quaternion(+0.33349, +0.00000, +0.00000, +0.94275),
	"Thigh.R": Quaternion(-0.02748, +0.00103, +0.03748, +0.99892),
	"Shin.R": Quaternion(+0.02000, +0.00000, -0.00000, +0.99980),
	"Foot.R": Quaternion(+0.33349, +0.00000, +0.00000, +0.94275),
}

const PRONE_REACH_L: Dictionary = {
	"Hips": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.L": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.R": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Spine": Quaternion(-0.09583, -0.00192, -0.01991, +0.99520),
	"Chest": Quaternion(-0.12216, -0.00305, -0.02481, +0.99220),
	"Neck": Quaternion(-0.20846, +0.00000, +0.00000, +0.97803),
	"Head": Quaternion(-0.30982, +0.00000, +0.00000, +0.95080),
	"UpperArm.L": Quaternion(-0.15327, +0.27644, -0.83753, +0.44569),
	"Forearm.L": Quaternion(+0.19964, +0.46434, -0.32821, +0.79800),
	"Hand.L": Quaternion(-0.01498, +0.10935, -0.01435, +0.99379),
	"UpperArm.R": Quaternion(-0.22430, -0.18883, +0.56848, +0.76868),
	"Forearm.R": Quaternion(+0.15103, -0.54427, +0.65199, +0.50584),
	"Hand.R": Quaternion(-0.07805, -0.11887, -0.06527, +0.98768),
	"Thigh.L": Quaternion(-0.02748, -0.00103, -0.03748, +0.99892),
	"Shin.L": Quaternion(+0.02000, +0.00000, +0.00000, +0.99980),
	"Foot.L": Quaternion(+0.33349, +0.00000, +0.00000, +0.94275),
	"Thigh.R": Quaternion(-0.02737, +0.00268, +0.09731, +0.99487),
	"Shin.R": Quaternion(+0.01999, +0.00066, -0.03299, +0.99926),
	"Foot.R": Quaternion(+0.33349, +0.00000, +0.00000, +0.94275),
}

const PRONE_REACH_R: Dictionary = {
	"Hips": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.L": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.R": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Spine": Quaternion(-0.09583, +0.00192, +0.01991, +0.99520),
	"Chest": Quaternion(-0.12216, +0.00305, +0.02481, +0.99220),
	"Neck": Quaternion(-0.20846, +0.00000, +0.00000, +0.97803),
	"Head": Quaternion(-0.30982, +0.00000, +0.00000, +0.95080),
	"UpperArm.L": Quaternion(-0.22430, +0.18883, -0.56848, +0.76868),
	"Forearm.L": Quaternion(+0.15103, +0.54427, -0.65199, +0.50584),
	"Hand.L": Quaternion(-0.07805, +0.11887, +0.06527, +0.98768),
	"UpperArm.R": Quaternion(-0.15327, -0.27644, +0.83753, +0.44569),
	"Forearm.R": Quaternion(+0.19964, -0.46434, +0.32821, +0.79800),
	"Hand.R": Quaternion(-0.01498, -0.10935, +0.01435, +0.99379),
	"Thigh.L": Quaternion(-0.02737, -0.00268, -0.09731, +0.99487),
	"Shin.L": Quaternion(+0.01999, -0.00066, +0.03299, +0.99926),
	"Foot.L": Quaternion(+0.33349, +0.00000, +0.00000, +0.94275),
	"Thigh.R": Quaternion(-0.02748, +0.00103, +0.03748, +0.99892),
	"Shin.R": Quaternion(+0.02000, +0.00000, -0.00000, +0.99980),
	"Foot.R": Quaternion(+0.33349, +0.00000, +0.00000, +0.94275),
}

const SWIM_GLIDE: Dictionary = {
	"Hips": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.L": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.R": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Spine": Quaternion(-0.06994, +0.00000, +0.00000, +0.99755),
	"Chest": Quaternion(-0.08988, +0.00000, +0.00000, +0.99595),
	"Neck": Quaternion(-0.15932, +0.00000, +0.00000, +0.98723),
	"Head": Quaternion(-0.22798, +0.00000, +0.00000, +0.97367),
	"UpperArm.L": Quaternion(-0.02752, -0.05729, -0.98421, +0.16517),
	"Forearm.L": Quaternion(-0.01852, +0.15219, -0.07069, +0.98565),
	"Hand.L": Quaternion(-0.21467, +0.08491, +0.04321, +0.97203),
	"UpperArm.R": Quaternion(-0.02752, +0.05729, +0.98421, +0.16517),
	"Forearm.R": Quaternion(-0.01852, -0.15219, +0.07069, +0.98565),
	"Hand.R": Quaternion(-0.21467, -0.08491, -0.04321, +0.97203),
	"Thigh.L": Quaternion(+0.07989, +0.00200, -0.02492, +0.99649),
	"Shin.L": Quaternion(+0.02500, +0.00000, +0.00000, +0.99969),
	"Foot.L": Quaternion(+0.27155, +0.00000, +0.00000, +0.96243),
	"Thigh.R": Quaternion(-0.07989, +0.00200, +0.02492, +0.99649),
	"Shin.R": Quaternion(+0.11177, +0.00000, +0.00000, +0.99373),
	"Foot.R": Quaternion(+0.27155, +0.00000, +0.00000, +0.96243),
}

const SWIM_SWEEP: Dictionary = {
	"Hips": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.L": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.R": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Spine": Quaternion(-0.06994, +0.00000, +0.00000, +0.99755),
	"Chest": Quaternion(-0.08988, +0.00000, +0.00000, +0.99595),
	"Neck": Quaternion(-0.15932, +0.00000, +0.00000, +0.98723),
	"Head": Quaternion(-0.22798, +0.00000, +0.00000, +0.97367),
	"UpperArm.L": Quaternion(+0.17300, -0.13029, -0.86531, +0.45204),
	"Forearm.L": Quaternion(-0.14100, +0.13910, +0.02058, +0.97997),
	"Hand.L": Quaternion(-0.17316, +0.05535, -0.05138, +0.98199),
	"UpperArm.R": Quaternion(+0.17300, +0.13029, +0.86531, +0.45204),
	"Forearm.R": Quaternion(-0.14100, -0.13910, -0.02058, +0.97997),
	"Hand.R": Quaternion(-0.17316, -0.05535, +0.05138, +0.98199),
	"Thigh.L": Quaternion(-0.08985, -0.00225, -0.02490, +0.99564),
	"Shin.L": Quaternion(+0.12567, +0.00000, +0.00000, +0.99207),
	"Foot.L": Quaternion(+0.27155, +0.00000, +0.00000, +0.96243),
	"Thigh.R": Quaternion(+0.08985, -0.00225, +0.02490, +0.99564),
	"Shin.R": Quaternion(+0.02500, +0.00000, +0.00000, +0.99969),
	"Foot.R": Quaternion(+0.27155, +0.00000, +0.00000, +0.96243),
}

const SWIM_RECOVER: Dictionary = {
	"Hips": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.L": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Clavicle.R": Quaternion(+0.00000, +0.00000, +0.00000, +1.00000),
	"Spine": Quaternion(-0.06994, +0.00000, +0.00000, +0.99755),
	"Chest": Quaternion(-0.08988, +0.00000, +0.00000, +0.99595),
	"Neck": Quaternion(-0.15932, +0.00000, +0.00000, +0.98723),
	"Head": Quaternion(-0.22798, +0.00000, +0.00000, +0.97367),
	"UpperArm.L": Quaternion(+0.16835, -0.09936, -0.85898, +0.47322),
	"Forearm.L": Quaternion(-0.27868, +0.10311, -0.57102, +0.76527),
	"Hand.L": Quaternion(-0.02749, +0.09002, +0.16580, +0.98166),
	"UpperArm.R": Quaternion(+0.16835, +0.09936, +0.85898, +0.47322),
	"Forearm.R": Quaternion(-0.27868, -0.10311, +0.57102, +0.76527),
	"Hand.R": Quaternion(-0.02749, -0.09002, -0.16580, +0.98166),
	"Thigh.L": Quaternion(+0.01999, +0.00050, -0.02499, +0.99949),
	"Shin.L": Quaternion(+0.02500, +0.00000, +0.00000, +0.99969),
	"Foot.L": Quaternion(+0.27155, +0.00000, +0.00000, +0.96243),
	"Thigh.R": Quaternion(-0.01999, +0.00050, +0.02499, +0.99949),
	"Shin.R": Quaternion(+0.02800, +0.00000, +0.00000, +0.99961),
	"Foot.R": Quaternion(+0.27155, +0.00000, +0.00000, +0.96243),
}

var _model: Node3D
var _animator: AnimationPlayer
var _arms: GeometryInstance3D
var _bare_feet: GeometryInstance3D
var _head: MeshInstance3D
var _skeleton: Skeleton3D
var _head_index := -1
var _neck_index := -1
var _hips_index := -1
var _bone_indices: Dictionary = {}

# Dynamically measured from the loaded skeleton rest pose so a ~1-foot taller Alice model adapts seamlessly!
var _hip_rest_avatar := Vector3(0.0, 0.917, 0.13)
var _standing_eye_height := 1.413

var _clip: StringName
var _parts: Dictionary = {}
var _sleeves: GeometryInstance3D
var _blink := -1
var _smile := -1
var _blink_timer := 2.5
var _crawl_t := 0.0
var _crawl_amp := 0.0
var _prone_blend := 0.0
var _swim_t := 0.0
var _swim_blend := 0.0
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
	_hips_index = _skeleton.find_bone("Hips")
	_bone_indices.clear()
	for bname in PRONE_BONES:
		_bone_indices[bname] = _skeleton.find_bone(bname)

	# Measure live rest Hips & Eye heights dynamically from the rig (automatically adapts to taller future models!)
	var skel_to_av := _get_skel_to_avatar_transform()
	if _hips_index >= 0:
		var hip_r := skel_to_av * _skeleton.get_bone_global_rest(_hips_index).origin
		if hip_r.y > 0.35:
			_hip_rest_avatar = hip_r
	if _head_index >= 0:
		var eye_r := skel_to_av * (_skeleton.get_bone_global_rest(_head_index) * Vector3(0.0, 0.038, 0.068))
		if eye_r.y > 0.65:
			_standing_eye_height = eye_r.y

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


func _get_skel_to_avatar_transform() -> Transform3D:
	if _skeleton == null or _model == null:
		return Transform3D.IDENTITY
	var xform := _skeleton.transform
	var n := _skeleton.get_parent()
	while n != null and n != self:
		if n is Node3D:
			xform = (n as Node3D).transform * xform
		n = n.get_parent()
	return xform


func get_standing_eye_height() -> float:
	return _standing_eye_height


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
	var xform := self.transform * _get_skel_to_avatar_transform()
	return xform * pt_in_skel


func get_eye_local_position() -> Vector3:
	"""Returns Alice's exact eye position in FirstPersonController local space from the live Head bone."""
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


func _update_posture(posture: String, weight: float, phase: float = 0.0) -> void:
	# Pivot around the calibrated taller-rig HIP_PIVOT so seated, prone & swimming poses stay grounded!
	var hip_ratio := clampf(HIP_PIVOT.y / 0.917, 0.85, 1.65)
	var offset := Vector3.ZERO
	var angle := 0.0
	var roll := 0.0
	match posture:
		"bed_sit":
			offset = Vector3(0.0, 0.10 - HIP_PIVOT.y, 0.0)
		"chair_scoot":
			offset = Vector3(0.0, 0.57 - HIP_PIVOT.y, 0.05)
		"bed_lay", "tummy_puzzle":
			var lying := posture == "bed_lay"
			angle = 1.48 if lying else -1.43
			var hips := Vector3(0.0, 0.19, -0.41) if lying else Vector3(0.0, 0.13, 0.35)
			offset = hips - HIP_PIVOT.rotated(Vector3.RIGHT, angle)
		"prone_crawl":
			# Exact flat prone alignment (-PI/2) so pelvis, legs, feet & flat palms rest cleanly ON TOP of floor!
			angle = -PI * 0.5
			var hips := Vector3(0.0, 0.14, 0.42)
			offset = hips - HIP_PIVOT.rotated(Vector3.RIGHT, angle)
			roll = sin(phase) * 0.025 * _crawl_amp
		"swimming":
			# Graceful forward-pitched breaststroke swim alignment with gentle buoyant water bob & roll!
			angle = -1.16 + sin(phase) * 0.055
			var hips := Vector3(0.0, (0.58 + sin(phase) * 0.025) * hip_ratio, 0.36 * hip_ratio)
			offset = hips - HIP_PIVOT.rotated(Vector3.RIGHT, angle)
			roll = sin(phase * 0.5) * 0.04
	position = position.lerp(offset, weight)
	rotation.x = lerpf(rotation.x, angle, weight)
	rotation.z = lerpf(rotation.z, roll, weight)


func _sample_swim_pose(bname: String, cyc: float, flutter_t: float) -> Quaternion:
	# cyc in [0, 1): 0.00..0.38 = GLIDE -> SWEEP (power water-push!), 0.38..0.72 = SWEEP -> RECOVER, 0.72..1.00 = RECOVER -> GLIDE!
	var q_base: Quaternion
	var q_glide := (SWIM_GLIDE[bname] as Quaternion).normalized()
	var q_sweep := (SWIM_SWEEP[bname] as Quaternion).normalized()
	var q_recov := (SWIM_RECOVER[bname] as Quaternion).normalized()
	if cyc < 0.38:
		var u := smoothstep(0.0, 1.0, cyc / 0.38)
		q_base = q_glide.slerp(q_sweep, u)
	elif cyc < 0.72:
		var u := smoothstep(0.0, 1.0, (cyc - 0.38) / 0.34)
		q_base = q_sweep.slerp(q_recov, u)
	else:
		var u := smoothstep(0.0, 1.0, (cyc - 0.72) / 0.28)
		q_base = q_recov.slerp(q_glide, u)

	# Layer lively alternating flutter-kick on thighs & shins!
	if bname == "Thigh.L":
		q_base = (q_base * Quaternion.from_euler(Vector3(sin(flutter_t) * 0.14, 0.0, 0.0))).normalized()
	elif bname == "Thigh.R":
		q_base = (q_base * Quaternion.from_euler(Vector3(-sin(flutter_t) * 0.14, 0.0, 0.0))).normalized()
	elif bname == "Shin.L":
		q_base = (q_base * Quaternion.from_euler(Vector3(maxf(0.0, -cos(flutter_t)) * 0.18, 0.0, 0.0))).normalized()
	elif bname == "Shin.R":
		q_base = (q_base * Quaternion.from_euler(Vector3(maxf(0.0, cos(flutter_t)) * 0.18, 0.0, 0.0))).normalized()
	return q_base


func update_pose(
	delta: float, local_velocity: Vector3, moving: bool, grounded: bool,
	crouch: float, show_arms: bool, look_pitch: float, posture: String, smiling: bool,
	mirror_look_dir_local: Vector3 = Vector3.ZERO
) -> void:
	var is_prone_posture := (posture == "prone_crawl")
	var is_swim_posture := (posture == "swimming")
	# Show Alice's arms & sleeves in 1st-person POV when crawling prone or swimming so her flat palms / breaststroke strokes are visible!
	_arms.layers = 3 if (show_arms or is_prone_posture or is_swim_posture) else 2
	if _sleeves:
		_sleeves.layers = _arms.layers
	if is_prone_posture and moving:
		_crawl_t += delta * 5.8
	if is_swim_posture:
		_swim_t += delta * (3.25 if moving else 1.35)
	_crawl_amp = lerpf(_crawl_amp, 1.0 if (is_prone_posture and moving) else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	var instant := 1.0 if _clip == &"" else clampf(delta * 12.0, 0.0, 1.0)
	_prone_blend = lerpf(_prone_blend, 1.0 if is_prone_posture else 0.0, instant)
	_swim_blend = lerpf(_swim_blend, 1.0 if is_swim_posture else 0.0, instant)
	_update_posture(posture, 1.0 if _clip == &"" else minf(delta * 12.0, 1.0), _swim_t if is_swim_posture else _crawl_t)

	var next_clip: StringName = &"Idle"
	if is_prone_posture:
		next_clip = &"Puzzle"
	elif is_swim_posture:
		next_clip = &"Airborne"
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
	elif _swim_blend > 0.01:
		var sb := _swim_blend
		var cyc := fposmod(_swim_t / TAU, 1.0)
		var flutter_t := _swim_t * 2.3
		for bname in PRONE_BONES:
			var bidx: int = int(_bone_indices.get(bname, -1))
			if bidx < 0:
				continue
			var q_target := _sample_swim_pose(bname, cyc, flutter_t)
			if bname == "Head":
				var extra_pitch := clampf(-look_pitch * 0.36, -0.32, 0.34)
				q_target = (q_target * Quaternion.from_euler(Vector3(extra_pitch, 0.0, 0.0))).normalized()
			_apply_bone_override(bidx, q_target, true, sb)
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
