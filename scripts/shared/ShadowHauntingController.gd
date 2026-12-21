class_name ShadowHauntingController
extends Node3D

const Visitor := preload("res://scripts/shared/VeiledVisitor.gd")
const RETREAT := .245
var candidate_spots: Array[Vector3] = []
var min_interval_sec := 62.
var max_interval_sec := 130.
var enabled := true
var chance := 1.0   # when the timer runs out, the odds she actually shows (rerolls otherwise)
var _entity: Visitor
var _state := "idle"
var _cooldown := 75.
var _lurk_timer := 0.
var _dart_timer := 0.
var _last_spot_idx := -1
var _edge := 1.
var _origin := Vector3.ZERO
var _exit := Vector3.ZERO


func _ready() -> void:
	_entity = Visitor.new()
	_entity.name = "ShadowSilhouette"
	add_child(_entity)
	_cooldown = randf_range(min_interval_sec*.75,max_interval_sec)


func setup_spots(spots: Array[Vector3], min_sec := 62., max_sec := 130.) -> void:
	candidate_spots = spots
	min_interval_sec = min_sec
	max_interval_sec = max_sec
	_cooldown = randf_range(min_sec*.75,max_sec)


func _place(at: Vector3, target: Vector3) -> void:
	_entity.global_position = at
	var flat := Vector3(target.x,at.y,target.z)
	if flat.distance_to(at) > .05:
		_entity.look_at(flat,Vector3.UP,true)


func show_scripted(world_pos: Vector3, look_at_pos: Vector3) -> void:
	if not _entity: return
	_state = "scripted"
	_place(world_pos,look_at_pos)
	_entity.appear("blink")


func hide_scripted() -> void:
	if _entity: _entity.visible = false
	_state = "idle"
	_cooldown = randf_range(min_interval_sec,max_interval_sec)


func is_showing() -> bool:
	return _entity != null and _entity.visible


func _location(cam: Camera3D, target: Vector3) -> Vector2:
	# Normalize against the actual camera viewport, including wide and narrow screens.
	var rect := cam.get_viewport().get_visible_rect()
	return (cam.unproject_position(target)-rect.position)/rect.size


func _try_spawn_in_periphery(cam: Camera3D) -> bool:
	var choices: Array[int] = []
	var space := cam.get_world_3d().direct_space_state
	for i in candidate_spots.size():
		if i==_last_spot_idx and candidate_spots.size()>1: continue
		var target := candidate_spots[i]+Vector3.UP*1.66
		var dist := target.distance_to(cam.global_position)
		if dist<2.9 or dist>11.5 or cam.is_position_behind(target): continue
		var uv := _location(cam,target)
		if absf(uv.x-.5)<.345 or absf(uv.x-.5)>.473 or uv.y<.09 or uv.y>.84: continue
		var ray := PhysicsRayQueryParameters3D.create(cam.global_position,target,1)
		ray.hit_from_inside = false
		if not space.intersect_ray(ray).is_empty(): continue
		choices.append(i)
	if choices.is_empty(): return false
	_last_spot_idx = choices.pick_random()
	_origin = candidate_spots[_last_spot_idx]
	_place(_origin,cam.global_position)
	_edge = signf(_location(cam,_origin+Vector3.UP*1.66).x-.5)
	_entity.appear("edge",-_edge)
	_state = "peripheral_lurk"
	_lurk_timer = 0.
	return true


func update_haunting(delta: float, cam: Camera3D, suppressed: bool) -> void:
	if not _entity or not cam: return
	if _state=="scripted":
		_entity.pose(delta)
		return
	if suppressed or not enabled:
		if is_showing(): hide_scripted()
		return
	match _state:
		"idle":
			_cooldown -= delta
			if _cooldown<=0. and chance < 1. and randf() > chance:
				_cooldown = randf_range(min_interval_sec*.5,max_interval_sec*.5)
			elif _cooldown<=0. and not _try_spawn_in_periphery(cam):
				_cooldown = randf_range(8.,16.)
		"peripheral_lurk":
			_lurk_timer += delta
			_entity.pose(delta)
			var target := _origin+Vector3.UP*1.66
			if not cam.is_position_in_frustum(target):
				hide_scripted()
				return
			var edge_distance := _edge*(_location(cam,target).x-.5)
			if edge_distance<.30 or cam.global_position.distance_to(target)<2.25 or _lurk_timer>3.1:
				var right := cam.global_basis.x
				var shift := Vector3(right.x,0,right.z).normalized()*_edge*.62
				var ray := PhysicsRayQueryParameters3D.create(target,target+shift,1)
				var hit := cam.get_world_3d().direct_space_state.intersect_ray(ray)
				_exit = shift if hit.is_empty() else (hit.position-target)*.65
				_dart_timer = 0.
				_state = "dart_away"
		"dart_away":
			_dart_timer += delta
			var t := clampf(_dart_timer/RETREAT,0.,1.)
			_entity.pose(delta,t)
			_entity.global_position = _origin+_exit*(t*t)
			if t>=1.: hide_scripted()
