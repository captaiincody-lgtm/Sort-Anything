extends Node3D
## Skinned casual-goth body. The player controller owns movement, camera and sorting hands.

const SCENE_PATH := "res://assets/models/player/outfits/casual_goth/alice_rig.glb"
const LOOP_CLIPS: Array[StringName] = [&"Idle", &"Walk", &"CrouchWalk", &"Airborne"]

var _animator: AnimationPlayer
var _arms: GeometryInstance3D
var _skeleton: Skeleton3D
var _head_index := -1
var _clip: StringName


func build() -> bool:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		return false
	var model := packed.instantiate() as Node3D
	add_child(model)
	model.rotation.y = PI
	# The camera sits slightly ahead of the body. Leave the feet centered under the player.
	model.position.z = 0.11
	_animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_arms = model.find_child("AliceArms", true, false) as GeometryInstance3D
	_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var head_mesh := model.find_child("AliceHead", true, false) as GeometryInstance3D
	if _animator == null or _arms == null or _skeleton == null or head_mesh == null:
		return false
	for clip in [&"Idle", &"Walk", &"CrouchWalk", &"Kneel", &"Airborne"]:
		if not _animator.has_animation(clip):
			return false
	for clip in LOOP_CLIPS:
		_animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for child in model.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		geometry.layers = 3
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_mesh.layers = 2  # Mirror only.
	_head_index = _skeleton.find_bone("Head")
	_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return true


func update_pose(
	delta: float, local_velocity: Vector3, moving: bool, grounded: bool,
	crouch: float, show_arms: bool, look_pitch: float
) -> void:
	_arms.layers = 3 if show_arms else 2
	var next_clip: StringName = &"Idle"
	if not grounded:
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

	_animator.advance(delta)
	if _head_index >= 0:
		var nod := Quaternion(Vector3.RIGHT, clampf(-look_pitch * 0.48, -0.42, 0.42))
		var pose := _skeleton.get_bone_pose_rotation(_head_index)
		_skeleton.set_bone_pose_rotation(_head_index, pose * nod)

