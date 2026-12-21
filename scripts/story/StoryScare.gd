class_name StoryScare
extends Node

## The shadow at a story beat: the lights stutter, she is standing there and cocks her head at
## Alice, the lights cut out, and when they come back she's gone and the beat lands
## (the tank is murky, the cabinet is open, the book is glowing...).
##
##   StoryScare.play(self, player, near_this_spot, func(): do_the_reveal())
##
## `prefer` is where she'd stand if Alice can see it; otherwise she appears a few metres
## ahead of Alice, slightly to one side, so the moment is never missed.

const Visitor := preload("res://scripts/shared/VeiledVisitor.gd")
const FLICKER := 0.75
const STAND := 1.95
const DARK := 0.45

## True while any scare is playing (peripheral sightings hold off).
static var active := false

var player: FirstPersonController
var prefer := Vector3.ZERO
var on_done := Callable()
var _visitor: Node3D
var _lights: Array[Light3D] = []
var _energy: Array[float] = []
var _env: Environment
var _ambient := 1.0
var _bg := 1.0
var _t := 0.0
var _stage := 0
var _next_flip := 0.0
var _on := true
var _veil: ColorRect


## The room's player, found from any node in the room.
static func find_player(from: Node) -> FirstPersonController:
	var n := from
	while n.get_parent() and not (n.get_parent() is Window):
		n = n.get_parent()
	for c in n.find_children("*", "CharacterBody3D", true, false):
		if c is FirstPersonController:
			return c
	return null


## Plays the scare, or just the reveal if there's no player (tests, headless checks).
static func play_or_reveal(host: Node, prefer_pos: Vector3, done := Callable()) -> void:
	var p := find_player(host)
	if p == null or p.camera == null:
		if done.is_valid():
			done.call()
		return
	play(host, p, prefer_pos, done)


static func play(host: Node, p: FirstPersonController, prefer_pos: Vector3, done := Callable()) -> StoryScare:
	var s := StoryScare.new()
	s.player = p
	s.prefer = prefer_pos
	s.on_done = done
	host.add_child(s)
	return s


func _ready() -> void:
	active = true
	var room: Node = player.get_parent() if player else get_parent()
	for l in room.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree() and not player.is_ancestor_of(l):
			_lights.append(l)
			_energy.append((l as Light3D).light_energy)
	for we in room.find_children("*", "WorldEnvironment", true, false):
		_env = (we as WorldEnvironment).environment
		break
	if _env:
		_ambient = _env.ambient_light_energy
		_bg = _env.background_energy_multiplier
	# a screen veil too, so the stutter reads even in rooms lit mostly by glowing things
	var cl := CanvasLayer.new()
	cl.layer = 5
	_veil = ColorRect.new()
	_veil.color = Color(0.01, 0.0, 0.03, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(_veil)
	add_child(cl)
	_visitor = Visitor.new()
	_visitor.name = "StoryShadow"
	room.add_child(_visitor)
	SoundManager.play_sfx("flicker_hum", 0.85, -3.0)


func _exit_tree() -> void:
	active = false
	if _visitor and is_instance_valid(_visitor):
		_visitor.queue_free()
	_set_level(1.0)


func _set_level(k: float) -> void:
	if _veil:
		_veil.color.a = (1.0 - k) * 0.62
	for i in _lights.size():
		if is_instance_valid(_lights[i]):
			_lights[i].light_energy = _energy[i] * k
	if _env:
		_env.ambient_light_energy = _ambient * maxf(k, 0.08)
		_env.background_energy_multiplier = _bg * maxf(k, 0.08)


func _process(delta: float) -> void:
	_t += delta
	match _stage:
		0:   # the lights stutter
			if _t >= _next_flip:
				_on = not _on
				_next_flip = _t + randf_range(0.04, 0.13)
				_set_level(1.0 if _on else 0.12)
			if _t >= FLICKER:
				_stage = 1
				_set_level(0.28)
				_show_visitor()
				SoundManager.play_sfx("shadow_sting", 1.0, -2.0)
				get_tree().create_timer(0.7, true, false, true).timeout.connect(func(): SoundManager.play_sfx("breath", 0.9, -8.0))
		1:   # she's there, and cocks her head
			_visitor.pose(delta)
			if _t >= FLICKER + STAND:
				_stage = 2
				_visitor.visible = false
				_set_level(0.0)
				SoundManager.play_sfx("light_pop", 1.0, -3.0)
		2:   # dark, then the lights come back and she's gone
			if _t >= FLICKER + STAND + DARK:
				_stage = 3
				var tw := create_tween()
				tw.tween_method(_set_level, 0.0, 1.0, 0.3)
				tw.tween_callback(func():
					if on_done.is_valid():
						on_done.call()
					queue_free())


func _show_visitor() -> void:
	var cam := player.camera
	var at := _choose_spot(cam)
	_visitor.global_position = at
	var look := Vector3(cam.global_position.x, at.y, cam.global_position.z)
	if look.distance_to(at) > 0.05:
		_visitor.look_at(look, Vector3.UP, true)
	_visitor.appear("blink")


func _visible_from(cam: Camera3D, foot: Vector3) -> bool:
	var head := foot + Vector3.UP * 1.66
	var d := head.distance_to(cam.global_position)
	if d < 1.8 or d > 12.0 or not cam.is_position_in_frustum(head):
		return false
	var ray := PhysicsRayQueryParameters3D.create(cam.global_position, head, 1)
	ray.exclude = [player.get_rid()]
	return cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _choose_spot(cam: Camera3D) -> Vector3:
	if prefer != Vector3.ZERO and _visible_from(cam, prefer):
		return prefer
	# a few metres ahead of Alice, a little to one side, standing on whatever floor is there
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := cam.global_basis.x
	side.y = 0.0
	side = side.normalized()
	var space := cam.get_world_3d().direct_space_state
	for dist in [4.2, 3.4, 2.6, 2.0]:
		for off in [0.55, -0.55, 0.0]:
			var p: Vector3 = cam.global_position + fwd * float(dist) + side * float(off)
			var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 3.0, 1)
			down.exclude = [player.get_rid()]
			var hit := space.intersect_ray(down)
			if hit.is_empty():
				continue
			var foot: Vector3 = hit["position"]
			if _visible_from(cam, foot):
				return foot
	return prefer if prefer != Vector3.ZERO else player.global_position + fwd * 2.5
