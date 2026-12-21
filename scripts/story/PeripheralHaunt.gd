class_name PeripheralHaunt
extends Node

## Drops the shadow into a room: now and then (rarely) she stands at the edge of Alice's
## vision and darts away when looked at. Uses the same ShadowHauntingController as the
## bedroom and Halloween room. It drives itself, so a room only has to add it.
##
##   PeripheralHaunt.attach(self, [Vector3(...), ...])

const CHANCE := 0.45          # when the timer runs out, how often she actually shows up
const MIN_SEC := 110.0
const MAX_SEC := 240.0

var haunt: ShadowHauntingController
var _player: FirstPersonController
var _was_showing := false


static func attach(room: Node, spots: Array[Vector3]) -> PeripheralHaunt:
	var h := PeripheralHaunt.new()
	h.name = "PeripheralHaunt"
	room.add_child(h)
	h.haunt.setup_spots(spots, MIN_SEC, MAX_SEC)
	h.haunt.chance = CHANCE
	return h


func _init() -> void:
	haunt = ShadowHauntingController.new()
	haunt.name = "ShadowHaunt"


func _ready() -> void:
	get_parent().add_child.call_deferred(haunt)


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		for n in get_parent().find_children("*", "CharacterBody3D", true, false):
			if n is FirstPersonController:
				_player = n
				break
	if _player == null or not haunt.is_inside_tree():
		return
	var suppressed := get_tree().paused or _player.input_locked or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
		or MemoryViewer.is_open() or StoryScare.active
	haunt.update_haunting(delta, _player.camera, suppressed)
	var showing := haunt.is_showing() and haunt._state == "peripheral_lurk"
	if showing and not _was_showing:
		_signs_of_her(haunt._origin)
	_was_showing = showing


## Quiet tells when she turns up: a faint breath, and the lamp nearest her stutters.
func _signs_of_her(at: Vector3) -> void:
	SoundManager.play_sfx("breath", randf_range(0.85, 1.0), -15.0)
	var best: Light3D = null
	var best_d := 7.0
	for n in get_parent().find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l is DirectionalLight3D or not l.is_visible_in_tree() or _player.is_ancestor_of(l):
			continue
		var d := l.global_position.distance_to(at)
		if d < best_d:
			best_d = d
			best = l
	if best == null or best.has_meta("ph_flicker"):
		return
	var e := best.light_energy
	best.set_meta("ph_flicker", true)
	var tw := best.create_tween()
	for k in [0.15, 1.0, 0.3, 1.0]:
		tw.tween_property(best, "light_energy", e * k, 0.06)
		tw.tween_interval(randf_range(0.04, 0.12))
	tw.tween_callback(func():
		best.light_energy = e
		best.remove_meta("ph_flicker"))
