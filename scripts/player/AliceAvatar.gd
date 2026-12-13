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
var _clip: StringName
var _parts: Dictionary = {}
var _sleeves: GeometryInstance3D
var _blink := -1
var _smile := -1
var _blink_timer := 2.5
var _crawl_t := 0.0
var _nod := Quaternion.IDENTITY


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


func get_eye_local_position() -> Vector3:
	"""Returns Alice V7's exact eye position in FirstPersonController local space from the live Head bone."""
	if _skeleton == null or _head_index < 0 or _model == null:
		return Vector3(0.0, 1.413, 0.0)
	# Alice V7 eyes sit at +0.038m above Head bone base (1.375 -> 1.413m) and +0.068m forward along face!
	var bone_pose := _skeleton.get_bone_global_pose(_head_index)
	var eye_in_skel := bone_pose * Vector3(0.0, 0.038, 0.068)
	# Walk transforms up through Skeleton -> Model -> AliceAvatar (which is a direct child of FirstPersonController)
	var xform := _skeleton.transform
	var n := _skeleton.get_parent()
	while n != null and n != self:
		if n is Node3D:
			xform = (n as Node3D).transform * xform
		n = n.get_parent()
	xform = self.transform * xform
	return xform * eye_in_skel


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
			# Flat belly-crawl close to the floor so Alice cleanly slides under beds & desks!
			angle = -1.46
			var hips := Vector3(0.0, 0.12, 0.56)
			offset = hips - Vector3(0.0, 0.917, 0.13).rotated(Vector3.RIGHT, angle)
			roll = sin(crawl_phase) * 0.075
	position = position.lerp(offset, weight)
	rotation.x = lerpf(rotation.x, angle, weight)
	rotation.z = lerpf(rotation.z, roll, weight)


func update_pose(
	delta: float, local_velocity: Vector3, moving: bool, grounded: bool,
	crouch: float, show_arms: bool, look_pitch: float, posture: String, smiling: bool
) -> void:
	_arms.layers = 3 if show_arms else 2
	if _sleeves:
		_sleeves.layers = _arms.layers
	if posture == "prone_crawl" and moving:
		_crawl_t += delta * 6.8
	_update_posture(posture, 1.0 if _clip == &"" else minf(delta * 12.0, 1.0), _crawl_t)
	var next_clip: StringName = &"Idle"
	if posture == "prone_crawl":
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
		var reference_speed := 2.05 if _clip == &"Walk" else 1.35
		var direction := -1.0 if local_velocity.z > 0.2 else 1.0
		_animator.speed_scale = clampf(local_velocity.length() / reference_speed, 0.45, 2.6) * direction
	elif posture == "prone_crawl":
		_animator.speed_scale = 1.65 if moving else 0.35
	else:
		_animator.speed_scale = 1.0

	if _head_index >= 0:
		var last := _skeleton.get_bone_pose_rotation(_head_index)
		_skeleton.set_bone_pose_rotation(_head_index, last * _nod.inverse())
	_animator.advance(delta)
	if _head_index >= 0:
		_nod = Quaternion(Vector3.RIGHT, clampf(-look_pitch * 0.48, -0.42, 0.42))
		var pose := _skeleton.get_bone_pose_rotation(_head_index)
		_skeleton.set_bone_pose_rotation(_head_index, pose * _nod)
	if _blink >= 0:
		_blink_timer -= delta
		if _blink_timer < -0.16:
			_blink_timer = randf_range(2.4, 5.4)
		_head.set_blend_shape_value(_blink, sin(clampf(-_blink_timer / 0.16, 0.0, 1.0) * PI))
	if _smile >= 0:
		var amount := _head.get_blend_shape_value(_smile)
		_head.set_blend_shape_value(_smile, move_toward(amount, float(smiling), delta * 4.0))
