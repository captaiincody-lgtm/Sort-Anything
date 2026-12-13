class_name ShadowHauntingController
extends Node3D

## Subtle, infrequent psychological-horror haunting silhouette controller.
## - Periodically spawns the Shadow Woman right in the corner of Alice's peripheral vision in the background.
## - The moment Alice turns toward it (noticed!), it shoots swiftly sideways out of frame and vanishes!
## - Also supports direct scripted appearances (Bedroom wake-up blinks, Halloween window lightning flash).

const SHADOW_GLB := "res://assets/models/props/shadow_entity.glb"

var candidate_spots: Array[Vector3] = []
var min_interval_sec: float = 62.0
var max_interval_sec: float = 130.0
var enabled: bool = true

var _entity: Node3D = null
var _state: String = "idle" # "idle", "peripheral_lurk", "dart_away", "scripted"
var _cooldown: float = 75.0
var _lurk_timer: float = 0.0
var _dart_timer: float = 0.0
var _dart_vel: Vector3 = Vector3.ZERO
var _last_spot_idx: int = -1


func _ready() -> void:
	_entity = AssetHelper.instantiate_glb(SHADOW_GLB, Vector3.ONE)
	_entity.name = "ShadowSilhouette"
	_entity.visible = false
	add_child(_entity)
	_cooldown = randf_range(min_interval_sec * 0.75, max_interval_sec)


func setup_spots(spots: Array[Vector3], min_sec: float = 62.0, max_sec: float = 130.0) -> void:
	candidate_spots = spots
	min_interval_sec = min_sec
	max_interval_sec = max_sec
	_cooldown = randf_range(min_sec * 0.75, max_sec)


func show_scripted(world_pos: Vector3, look_at_pos: Vector3) -> void:
	"""Places the silhouette for a scripted horror beat (wake-up blink or window lightning flash)."""
	if _entity == null:
		return
	_state = "scripted"
	_entity.global_position = world_pos
	var flat_target := Vector3(look_at_pos.x, world_pos.y, look_at_pos.z)
	if flat_target.distance_to(world_pos) > 0.05:
		_entity.look_at(flat_target, Vector3.UP)
		_entity.rotate_y(PI) # Shadow model faces +Z in Godot after Blender -Y -> +Z export
	_entity.visible = true


func hide_scripted() -> void:
	if _entity:
		_entity.visible = false
	_state = "idle"
	_cooldown = randf_range(min_interval_sec, max_interval_sec)


func is_showing() -> bool:
	return _entity != null and _entity.visible


func update_haunting(delta: float, cam: Camera3D, suppressed: bool) -> void:
	if _entity == null or cam == null:
		return
	if _state == "scripted":
		return
	if suppressed or not enabled:
		if _state != "idle":
			_entity.visible = false
			_state = "idle"
		return

	var cam_pos := cam.global_position
	var cam_fwd := -cam.global_transform.basis.z
	var cam_right := cam.global_transform.basis.x

	match _state:
		"idle":
			_cooldown -= delta
			if _cooldown <= 0.0:
				if not _try_spawn_in_periphery(cam_pos, cam_fwd):
					_cooldown = randf_range(8.0, 16.0)
		"peripheral_lurk":
			_lurk_timer += delta
			var to_ent := (_entity.global_position + Vector3(0.0, 1.35, 0.0)) - cam_pos
			var dist := to_ent.length()
			var dot := cam_fwd.dot(to_ent.normalized()) if dist > 0.05 else 1.0
			# The instant Alice turns to look toward it (or approaches too close), shoot out of frame!
			if dot > 0.66 or dist < 2.2 or _lurk_timer > 4.8:
				var side_sign := 1.0 if cam_right.dot(to_ent) >= 0.0 else -1.0
				var escape_dir := (cam_right * side_sign - cam_fwd * 0.22).normalized()
				escape_dir.y = 0.0
				_dart_vel = escape_dir.normalized() * 11.5
				_dart_timer = 0.28
				_state = "dart_away"
		"dart_away":
			_entity.global_position += _dart_vel * delta
			_dart_timer -= delta
			if _dart_timer <= 0.0:
				_entity.visible = false
				_state = "idle"
				_cooldown = randf_range(min_interval_sec, max_interval_sec)


func _try_spawn_in_periphery(cam_pos: Vector3, cam_fwd: Vector3) -> bool:
	if candidate_spots.is_empty():
		return false
	var valid: Array[int] = []
	for i in range(candidate_spots.size()):
		if i == _last_spot_idx and candidate_spots.size() > 1:
			continue
		var spot := candidate_spots[i]
		var to_spot := (spot + Vector3(0.0, 1.35, 0.0)) - cam_pos
		var dist := to_spot.length()
		if dist < 2.9 or dist > 11.5:
			continue
		var dot := cam_fwd.dot(to_spot.normalized())
		# Right in the peripheral edge of Alice's 74° FOV (~52°..75° off center!)
		if dot >= 0.24 and dot <= 0.57:
			valid.append(i)
	if valid.is_empty():
		return false
	var pick := valid[randi() % valid.size()]
	_last_spot_idx = pick
	var pos := candidate_spots[pick]
	_entity.global_position = pos
	var flat_cam := Vector3(cam_pos.x, pos.y, cam_pos.z)
	if flat_cam.distance_to(pos) > 0.05:
		_entity.look_at(flat_cam, Vector3.UP)
		_entity.rotate_y(PI)
	_entity.visible = true
	_state = "peripheral_lurk"
	_lurk_timer = 0.0
	return true
