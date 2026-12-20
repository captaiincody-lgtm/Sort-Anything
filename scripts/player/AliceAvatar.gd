extends Node3D
## Alice's rigged body. A single skeleton keeps her current pose and expression across wardrobe changes.
##
## Each frame a small pose mixer builds her body:
##   1. Base layer   – procedural standing body (AliceLocomotion: 8-way walk/jog/run, crouch-walk,
##                     jumps & landings, idle stance) or an authored clip (BedSit, BedLay, Chair,
##                     Puzzle, Kneel), cross-faded by weight.
##   2. Overrides    – prone forearm-crawl & hands-free flutter-kick swimming.
##   3. Mannerisms   – AliceBehavior: mirror faces, nail checks, crossed arms, stretches, sneezes,
##                     bed-sit fidgets… (arm IK, spine & head offsets, facial expression).
##   4. Look         – head/eyes follow the camera, or hold eye contact with her reflection.
##   5. Face & hair  – AliceFace expressions/gaze, AliceHair spring physics (hair & skirt).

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
const ORIGINAL_BONE_COUNT := 23
const MIRROR_HEAD_YAW_LIMIT := 1.30   # chest + neck + head together (rad)
const MIRROR_EYE_YAW_LIMIT := 0.32

# Exact FK-verified anatomical prone forearm-crawl poses + the swimming glide torso (rest-relative quaternions).
# - Prone: pelvis, thighs, shins & plantarflexed feet rest cleanly ON TOP of the floor (min_y > 0, ZERO clipping!),
#   forearms extend forward in 1st-person view with FLAT PALMS resting on the floor (manicure normals pointing UP +Y)
#   and gentle < 16-deg natural wrist angle (zero twist/fold).
# - Swimming: hands-free streamlined glide (SWIM_GLIDE torso) + procedural flutter kick (_apply_swim_kick).
const PRONE_BONES := [
	"Hips", "Clavicle.L", "Clavicle.R",
	"Spine", "Chest", "Neck", "Head",
	"UpperArm.L", "Forearm.L", "Hand.L",
	"UpperArm.R", "Forearm.R", "Hand.R",
	"Thigh.L", "Shin.L", "Foot.L",
	"Thigh.R", "Shin.R", "Foot.R",
]

const SWIM_TORSO := ["Spine", "Chest", "Neck", "Head"]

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

## Set by the controller: keeps her arms out of the first-person view (net held up, face pressed to a wall).
var fp_hide_arms := false
## Set by the controller while on a ladder: world-space grip / foothold targets
## {"hand_l","hand_r","foot_l","foot_r"}; empty when not climbing.
var climb_targets: Dictionary = {}
var _climb_blend := 0.0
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

var rig: AliceRig
var loco: AliceLocomotion
var face: AliceFace
var hair: AliceHair
var behavior: AliceBehavior

var _clip: StringName
var _parts: Dictionary = {}
var _sleeves: GeometryInstance3D
var _crawl_t := 0.0
var _crawl_amp := 0.0
var _prone_blend := 0.0
var _swim_t := 0.0       # slow buoyant bob clock
var _kick_t := 0.0       # flutter-kick clock
var _swim_move := 0.0    # 0 = hovering / treading, 1 = cruising
var _swim_blend := 0.0
var _bone_prev_poses: Dictionary = {} # bone_idx -> Quaternion before override
var _mirror_yaw := 0.0
var _mirror_pitch := 0.0
var _mirror_attention := 0.0

# Pose mixer
var _clip_data: Dictionary = {}        # StringName -> {anim, tracks}
var _mode_w: Dictionary = {}           # mode key -> weight
var _posture_t := 0.0
var _pose_a: Array = []
var _pose_b: Array = []
var _hips_a := [Vector3.ZERO]
var _hips_b := [Vector3.ZERO]
var _kneel_hips_y := 0.62
var _first_frame := true
var _last_posture := "normal"
var _look_yaw := 0.0
var _look_pitch := 0.0
var _prev_ctrl_yaw := 0.0
var _yaw_rate := 0.0
var _idle_time := 0.0
var _prev_pitch_in := 0.0


## Building Alice (loading the 11 MB wardrobe, re-skinning her hair, adding face shapes) takes a
## good fraction of a second, so the avatar is handed from room to room instead of rebuilt.
static var _spare: Node3D = null
static var _wardrobe: PackedScene = null


## The avatar left behind by the last room's player, ready to reuse (or null).
static func take_spare() -> Node3D:
	var av := _spare
	_spare = null
	if av != null and not is_instance_valid(av):
		return null
	return av


## Called before a room is freed: detach its player's avatar and keep it for the next room.
static func stash(av: Node3D) -> void:
	if av == null or not is_instance_valid(av):
		return
	if av.get_parent():
		av.get_parent().remove_child(av)
	if _spare != null and is_instance_valid(_spare) and _spare != av:
		_spare.free()
	_spare = av


## Clear per-room state so a reused avatar starts like a fresh one.
func reset_for_reuse() -> void:
	_first_frame = true
	visible = true
	fp_hide_arms = false
	climb_targets = {}
	transform = Transform3D()
	_idle_time = 0.0
	_crawl_amp = 0.0
	_prone_blend = 0.0
	_swim_blend = 0.0
	if hair:
		hair.reset()
	if loco:
		loco.reset_planting()


func build() -> bool:
	if _wardrobe == null:
		_wardrobe = load(SCENE_PATH) as PackedScene
	var packed := _wardrobe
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

	# ── Procedural animation stack ──
	var head_data := AliceHeadMesh.extract(_head)
	hair = AliceHair.new()
	hair.build(_head, _skeleton, model, head_data)  # hair chains + skirt springs (adds bones & re-skins hair)
	face = AliceFace.new()
	face.build(_head, _skeleton, head_data)         # extra expressions, mouth interior, teeth, tongue, blush
	head_data.commit()
	face.on_committed()
	rig = AliceRig.new(_skeleton)
	loco = AliceLocomotion.new(rig)
	behavior = AliceBehavior.new(rig, face)
	for clip in [&"Kneel", &"BedSit", &"BedLay", &"Chair", &"Puzzle", &"Airborne"]:
		var anim := _animator.get_animation(clip)
		_clip_data[clip] = {"anim": anim, "tracks": rig.clip_tracks(anim)}
	_pose_a.resize(rig.bone_count)
	_pose_b.resize(rig.bone_count)
	# Hip height at the bottom of the kneel, so the moving crouch matches the camera height.
	# Moving crouch height = the authored CrouchWalk's average pelvis height (keeps the camera where it was).
	var cw := _animator.get_animation(&"CrouchWalk")
	var cw_tracks := rig.clip_tracks(cw)
	var hy := 0.0
	for k in 8:
		var hk := [rig.rpos("Hips")]
		rig.sample_clip(cw, cw_tracks, cw.length * k / 8.0, _pose_a, hk, _hips_index)
		hy += (hk[0] as Vector3).y / 8.0
	_kneel_hips_y = clampf(hy, 0.5, 0.95)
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
	if hair:
		hair.set_outfit(target_id)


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


func get_motion_state() -> StringName:
	return _clip


func is_doing_mannerism() -> bool:
	return behavior != null and behavior.is_busy()


func _apply_bone_override(bone_idx: int, q: Quaternion, replace_anim: bool = false, blend: float = 1.0) -> void:
	if bone_idx < 0:
		return
	var cur := _skeleton.get_bone_pose_rotation(bone_idx)
	if replace_anim:
		var rest_q := _skeleton.get_bone_rest(bone_idx).basis.get_rotation_quaternion()
		var target_q := (rest_q * q).normalized()
		_skeleton.set_bone_pose_rotation(bone_idx, cur.slerp(target_q, clampf(blend, 0.0, 1.0)))
	else:
		_skeleton.set_bone_pose_rotation(bone_idx, (cur * q).normalized())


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
			roll = sin(phase) * 0.035 * _crawl_amp
		"swimming":
			# Streamlined glide: nearly flat while cruising, more upright & bobbing while she hovers.
			angle = lerpf(-0.92, -1.24, _swim_move) + sin(phase) * lerpf(0.035, 0.018, _swim_move)
			var hips := Vector3(0.0, (0.58 + sin(phase) * lerpf(0.018, 0.008, _swim_move)) * hip_ratio, 0.36 * hip_ratio)
			offset = hips - HIP_PIVOT.rotated(Vector3.RIGHT, angle)
			roll = sin(phase * 0.5) * 0.03
	position = position.lerp(offset, weight)
	rotation.x = lerpf(rotation.x, angle, weight)
	rotation.z = lerpf(rotation.z, roll, weight)


func update_pose(
	delta: float, local_velocity: Vector3, moving: bool, grounded: bool,
	crouch: float, show_arms: bool, look_pitch: float, posture: String, smiling: bool,
	mirror_look_dir_local: Vector3 = Vector3.ZERO
) -> void:
	var dt := clampf(delta, 0.0005, 0.1)
	var is_prone_posture := (posture == "prone_crawl")
	var is_swim_posture := (posture == "swimming")
	# Show Alice's arms & sleeves in 1st-person POV when crawling prone so her flat palms are visible.
	# Swimming is a hands-free mermaid glide: arms stay at her sides and out of the first-person view.
	_arms.layers = 3 if (not fp_hide_arms and ((show_arms and not is_swim_posture) or is_prone_posture)) else 2
	if _sleeves:
		_sleeves.layers = _arms.layers
	if is_prone_posture and moving:
		_crawl_t += delta * 5.8
	if is_swim_posture:
		var swim_spd := local_velocity.length()
		_swim_move = AliceRig.damp(_swim_move, clampf(maxf(0.55 if moving else 0.0, swim_spd / 4.2), 0.0, 1.0), 3.0, maxf(delta, 0.0005))
		_swim_t += delta * lerpf(1.1, 1.7, _swim_move)
		_kick_t += delta * TAU * lerpf(0.75, 1.75 + 0.45 * clampf(swim_spd / 4.2 - 1.0, 0.0, 1.0), _swim_move)
	_crawl_amp = lerpf(_crawl_amp, 1.0 if (is_prone_posture and moving) else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	var instant := 1.0 if _first_frame else clampf(delta * 12.0, 0.0, 1.0)
	_prone_blend = lerpf(_prone_blend, 1.0 if is_prone_posture else 0.0, instant)
	_swim_blend = lerpf(_swim_blend, 1.0 if is_swim_posture else 0.0, instant)
	_update_posture(posture, 1.0 if _first_frame else minf(delta * 12.0, 1.0), _swim_t if is_swim_posture else _crawl_t)

	# ── context from the controller ──
	var ctrl := get_parent()
	var vy := 0.0
	var ctrl_yaw := 0.0
	var title := false
	if ctrl is CharacterBody3D:
		vy = (ctrl as CharacterBody3D).velocity.y
		ctrl_yaw = (ctrl as Node3D).global_rotation.y
		title = bool(ctrl.get("title_screen_mode"))
	var scale_f := maxf(0.05, global_basis.get_scale().y)
	if not _first_frame:
		_yaw_rate = AliceRig.damp(_yaw_rate, angle_difference(_prev_ctrl_yaw, ctrl_yaw) / dt, 10.0, dt)
	_prev_ctrl_yaw = ctrl_yaw
	var looked := absf(look_pitch - _prev_pitch_in) > 0.0015 or absf(_yaw_rate) > 0.2
	_prev_pitch_in = look_pitch
	var active := moving or not grounded or looked or crouch > 0.05 or posture != "normal"
	_idle_time = 0.0 if active else _idle_time + dt

	# ── which base layer? ──
	var label: StringName = &"Idle"
	var mode: StringName = &"stand"
	if is_prone_posture:
		mode = &"Puzzle"
		label = &"Puzzle"
	elif is_swim_posture:
		mode = &"Airborne"
		label = &"Airborne"
	elif POSTURES.has(posture):
		mode = POSTURES[posture]
		label = mode
	elif not grounded:
		label = &"Airborne"
	elif crouch > 0.02:
		if moving and crouch > 0.72:
			label = &"CrouchWalk"
		else:
			mode = &"Kneel"
			label = &"Kneel"
	elif moving:
		label = &"Walk"
	if label != _clip:
		_animator.play(label) # bookkeeping only: the pose itself is mixed below
		_clip = label
	if posture != _last_posture:
		loco.reset_planting()
		if behavior:
			behavior.on_posture_changed(posture)
		_last_posture = posture
	_posture_t += dt

	# Mode weights cross-fade
	if not _mode_w.has(mode):
		_mode_w[mode] = 0.0
	for k in _mode_w.keys():
		var tw := 1.0 if k == mode else 0.0
		_mode_w[k] = tw if _first_frame else AliceRig.damp(float(_mode_w[k]), tw, 11.0, dt)
		if k != mode and float(_mode_w[k]) < 0.002:
			_mode_w.erase(k)

	# ── build the base pose ──
	var n := rig.bone_count
	_skeleton.reset_bone_poses()
	var have := false
	var acc := 0.0
	var stand_w := float(_mode_w.get(&"stand", 0.0))
	if stand_w > 0.002:
		var vel_skel := Vector3(-local_velocity.x, 0.0, -local_velocity.z) / scale_f
		loco.update({
			"dt": dt, "vel": vel_skel, "grounded": grounded, "vy": vy / scale_f,
			"crouch": crouch, "skel_xform": _skeleton.global_transform,
			"crouch_hips": _kneel_hips_y, "allow_steps": true,
		})
		rig.read_pose(_pose_a)
		_hips_a[0] = _skeleton.get_bone_pose_position(_hips_index)
		have = true
		acc = stand_w
	for k in _mode_w.keys():
		if k == &"stand":
			continue
		var w := float(_mode_w[k])
		if w <= 0.002:
			continue
		var cd: Dictionary = _clip_data[k]
		var anim: Animation = cd["anim"]
		_skeleton.reset_bone_poses()
		rig.read_pose(_pose_b)
		_hips_b[0] = rig.rpos("Hips")
		var tt := crouch * anim.length if k == &"Kneel" else fposmod(_posture_t, anim.length)
		rig.sample_clip(anim, cd["tracks"], tt, _pose_b, _hips_b, _hips_index)
		if not have:
			for i in n:
				_pose_a[i] = _pose_b[i]
			_hips_a[0] = _hips_b[0]
			have = true
			acc = w
		else:
			acc += w
			AliceRig.blend_pose(_pose_a, _pose_b, w / acc, n)
			_hips_a[0] = (_hips_a[0] as Vector3).lerp(_hips_b[0], w / acc)
	rig.write_pose(_pose_a, n)
	_skeleton.set_bone_pose_position(_hips_index, _hips_a[0])

	# ── prone forearm crawl & swimming overrides ──
	var want_m_yaw := 0.0
	var want_m_pitch := 0.0
	var mirror_ok := mirror_look_dir_local.length_squared() > 0.01
	if mirror_ok:
		var d := mirror_look_dir_local.normalized()
		var horiz_len := maxf(0.05, sqrt(d.x * d.x + d.z * d.z))
		var yaw_from_fwd := atan2(d.x, -d.z)
		want_m_yaw = -yaw_from_fwd
		want_m_pitch = clampf(atan2(d.y, horiz_len), -0.5, 0.5)
		if absf(want_m_yaw) > MIRROR_HEAD_YAW_LIMIT + MIRROR_EYE_YAW_LIMIT:
			mirror_ok = false # too far round: she gives up and looks where she's going
		elif moving and absf(want_m_yaw) > 0.7:
			mirror_ok = false # walking past: only glance when it's roughly ahead
	_mirror_attention = AliceRig.damp(_mirror_attention, 1.0 if mirror_ok else 0.0, 6.0 if mirror_ok else 3.5, dt)
	var head_yaw_cap := MIRROR_HEAD_YAW_LIMIT
	var eye_lerp := clampf(delta * 9.0, 0.0, 1.0)
	_mirror_yaw = lerpf(_mirror_yaw, clampf(want_m_yaw, -head_yaw_cap, head_yaw_cap) if mirror_ok else 0.0, eye_lerp)
	_mirror_pitch = lerpf(_mirror_pitch, want_m_pitch if mirror_ok else 0.0, eye_lerp)

	# ── mannerisms decide what they're doing this frame ──
	var gaze := Vector3.INF
	if _mirror_attention > 0.05 and mirror_look_dir_local.length_squared() > 0.01:
		gaze = global_transform * (get_eye_local_position() + mirror_look_dir_local)
	var body_free := _prone_blend < 0.1 and _swim_blend < 0.1
	if behavior:
		behavior.update(dt, {
			"posture": posture, "moving": moving, "grounded": grounded, "crouch": crouch,
			"idle_time": _idle_time, "free_arms": show_arms and body_free,
			"mirror": _mirror_attention, "mirror_facing": absf(want_m_yaw) < 0.75 and mirror_ok,
			"title": title, "smiling": smiling, "loco": loco, "skel_xform": _skeleton.global_transform,
			"gaze": gaze, "underwater": is_swim_posture, "prone": is_prone_posture,
		})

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
		_apply_crawl_legs(c_phase, pb)
	elif _swim_blend > 0.01:
		var sb := _swim_blend
		for bname in PRONE_BONES:
			var bidx: int = int(_bone_indices.get(bname, -1))
			if bidx < 0:
				continue
			# Torso keeps the glide arch (head lifted to see ahead); arms & legs start from rest
			# (arms hanging along her sides) and the kick is layered on procedurally below.
			var q_target: Quaternion = (SWIM_GLIDE[bname] as Quaternion).normalized() if SWIM_TORSO.has(bname) else Quaternion.IDENTITY
			if bname == "Head":
				var extra_pitch := clampf(-look_pitch * 0.36, -0.32, 0.34)
				q_target = (q_target * Quaternion.from_euler(Vector3(extra_pitch, 0.0, 0.0))).normalized()
			_apply_bone_override(bidx, q_target, true, sb)
		_apply_swim_kick(sb)
	else:
		if behavior:
			behavior.apply_body()
		_apply_look(look_pitch, posture, dt)
		if behavior:
			behavior.apply_after_look()
	_climb_blend = AliceRig.damp(_climb_blend, 1.0 if not climb_targets.is_empty() else 0.0, 10.0, dt)
	if _climb_blend > 0.01 and not climb_targets.is_empty():
		_apply_climb(_climb_blend)
	if behavior and behavior.gaze_override != Vector3.INF:
		gaze = behavior.gaze_override

	# A hand up at her face (kiss, fixing bangs, sneezing into her elbow…) would fill the first-person
	# view, so while that happens her arms only render in the mirror / title camera.
	if behavior and behavior.hands_near_face and _arms.layers == 3:
		_arms.layers = 2
		if _sleeves:
			_sleeves.layers = 2

	# ── face: expressions, blinks & eye gaze ──
	if face:
		face.update(dt, {
			"smile": (0.85 if title else 0.3) if smiling else 0.0, "gaze": gaze,
			"skel_xform": _skeleton.global_transform, "head_bone": _head_index,
			"yaw_rate": _yaw_rate, "moving": moving,
		})

	# ── hair & skirt springs (last, after the body is final) ──
	if hair:
		hair.underwater = _swim_blend
		hair.update(dt, _skeleton.global_transform, ctrl as Node3D)
	_first_frame = false


func _apply_look(look_pitch: float, posture: String, dt: float) -> void:
	"""Head & neck follow where the camera looks; in front of the mirror they hold eye contact
	with her reflection, turning chest, neck and head together when she turns away from it."""
	var cam_pitch := clampf(-look_pitch * 0.62, -0.55, 0.5)
	if posture != "normal":
		cam_pitch *= 0.75
	var m := _mirror_attention
	var pitch := lerpf(cam_pitch, clampf(-_mirror_pitch * 0.8, -0.45, 0.45), m)
	var yaw := _mirror_yaw * m
	_look_pitch = AliceRig.damp(_look_pitch, pitch, 14.0, dt)
	_look_yaw = yaw
	var chest := rig.b("Chest")
	var neck := rig.b("Neck")
	var head := _head_index
	var chest_share := 0.18 if posture == "normal" else 0.08
	rig.rotate(chest, Vector3.UP, _look_yaw * chest_share, rig.b("Spine"))
	rig.rotate(neck, Vector3.UP, _look_yaw * 0.36, chest)
	rig.rotate(neck, Vector3.RIGHT, _look_pitch * 0.38, chest)
	rig.rotate(head, Vector3.UP, _look_yaw * (1.0 - chest_share - 0.36), neck)
	rig.rotate(head, Vector3.RIGHT, _look_pitch * 0.62, head)


func _apply_climb(w: float) -> void:
	"""Hands on the ladder rails, feet on the rungs (targets come from the controller)."""
	var inv := _skeleton.global_transform.affine_inverse()
	for left in [true, false]:
		var sfx := "L" if left else "R"
		var ua := rig.b("UpperArm." + sfx)
		var fa := rig.b("Forearm." + sfx)
		var ha := rig.b("Hand." + sfx)
		var hand_t: Vector3 = inv * (climb_targets["hand_l" if left else "hand_r"] as Vector3)
		var cl := rig.b("Clavicle." + sfx)
		var lift := clampf((hand_t.y - rig.gpose(ua).origin.y) / 0.4, 0.0, 1.0) * w
		rig.rotate(cl, Vector3.BACK, (0.16 if left else -0.16) * lift, rig.b("Chest"))
		rig.solve_two_bone(ua, fa, ha, hand_t, Vector3(0.7 if left else -0.7, -0.7, -0.2), w)
		var want := rig.hand_basis(left, Vector3(0.0, 0.6, 1.0), Vector3(0.0, 0.0, 1.0))
		var cur := rig.gpose(ha).basis.orthonormalized()
		rig.set_global_basis(ha, Basis(cur.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), w)))
		var th := rig.b("Thigh." + sfx)
		var sh := rig.b("Shin." + sfx)
		var ft := rig.b("Foot." + sfx)
		var foot_t: Vector3 = inv * (climb_targets["foot_l" if left else "foot_r"] as Vector3)
		rig.solve_two_bone(th, sh, ft, foot_t, Vector3(0.15 if left else -0.15, 0.0, 1.0), w)


func _apply_swim_kick(w: float) -> void:
	"""Hands-free mermaid swim: arms rest along her sides, legs do a relaxed flutter kick
	(whip from the hip, soft knees, pointed toes) and the body rolls gently with each beat."""
	var hips := rig.b("Hips")
	var chest := rig.b("Chest")
	var move := _swim_move
	var amp := lerpf(0.13, 0.30, move)
	for side in [1.0, -1.0]:
		var ph: float = _kick_t + (0.0 if side > 0 else PI)
		var s := sin(ph)
		var c := cos(ph)
		# legs
		var th := rig.b("Thigh.L" if side > 0 else "Thigh.R")
		var sh := rig.b("Shin.L" if side > 0 else "Shin.R")
		var ft := rig.b("Foot.L" if side > 0 else "Foot.R")
		rig.rotate(th, Vector3.RIGHT, -(0.06 + amp * s) * w, hips)        # hip drives the beat
		rig.rotate(th, Vector3.BACK, -side * 0.035 * w, hips)               # knees close together
		rig.rotate(th, Vector3.UP, side * 0.07 * w, th)                     # slight pigeon-toe
		var knee := 0.08 + amp * 1.25 * smoothstep(0.0, 1.0, maxf(0.0, -c)) # bends on the up-beat, whips straight on the down-beat
		rig.rotate(sh, Vector3.RIGHT, knee * w, th)
		rig.rotate(ft, Vector3.RIGHT, (0.85 + 0.16 * c) * w, sh)           # pointed toes, ankle flops with the water
		# arms: relaxed along her sides, drifting a touch with the roll
		var ua := rig.b("UpperArm.L" if side > 0 else "UpperArm.R")
		var fa := rig.b("Forearm.L" if side > 0 else "Forearm.R")
		var ha := rig.b("Hand.L" if side > 0 else "Hand.R")
		rig.rotate(ua, Vector3.RIGHT, (0.10 + 0.04 * move) * w, chest)      # trail slightly back
		rig.rotate(ua, Vector3.BACK, side * (0.09 + 0.025 * sin(_swim_t + side)) * w, chest)
		rig.rotate(ua, Vector3.UP, side * 0.10 * w, chest)                  # palms toward her thighs
		rig.rotate(fa, Vector3.RIGHT, -(0.16 + 0.04 * sin(_swim_t * 1.3 + side)) * w, ua)
		rig.rotate(ha, Vector3.RIGHT, -0.10 * w, fa)
	# body: a little roll & undulation travelling up from the hips
	var beat := sin(_kick_t)
	rig.rotate(hips, Vector3.BACK, beat * lerpf(0.025, 0.05, move) * w)
	rig.rotate(rig.b("Spine"), Vector3.BACK, -beat * lerpf(0.015, 0.03, move) * w, hips)
	rig.rotate(rig.b("Spine"), Vector3.RIGHT, sin(_kick_t * 2.0 - 0.8) * 0.018 * move * w, hips)
	rig.rotate(rig.b("Chest"), Vector3.RIGHT, -sin(_kick_t * 2.0 - 1.4) * 0.012 * move * w, rig.b("Spine"))


func _apply_crawl_legs(c_phase: float, w: float) -> void:
	"""Commando crawl: the knee opposite the reaching arm pulls up and out, then pushes back."""
	var hips := rig.b("Hips")
	for side in [1.0, -1.0]:
		# left arm reaches when c_phase > 0 -> right knee pulls up
		var pull := maxf(0.0, -c_phase * side) * w
		var th := rig.b("Thigh.L" if side > 0 else "Thigh.R")
		var sh := rig.b("Shin.L" if side > 0 else "Shin.R")
		var ft := rig.b("Foot.L" if side > 0 else "Foot.R")
		# rotate the leg outward first so the bending knee slides out along the floor (not up in the air)
		rig.rotate(th, Vector3.UP, side * 1.25 * pull, th)
		rig.rotate(th, Vector3.BACK, side * 0.75 * pull, hips)
		rig.rotate(th, Vector3.RIGHT, -0.45 * pull, hips)
		rig.rotate(sh, Vector3.RIGHT, 1.25 * pull, th)
		rig.rotate(ft, Vector3.RIGHT, -0.2 * pull, sh)
	# a little hip wiggle & head bob
	rig.rotate(hips, Vector3.UP, c_phase * 0.06 * w)
	rig.rotate(rig.b("Head"), Vector3.RIGHT, absf(c_phase) * 0.05 * w, rig.b("Head"))
