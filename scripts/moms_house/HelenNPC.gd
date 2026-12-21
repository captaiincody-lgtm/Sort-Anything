class_name HelenNPC
extends Node3D

## Helen — Alice's mother and the game's first full 3D NPC.
## Grounded, quiet presence: gentle breathing idle, natural blinking, soft damped
## head-tracking toward Alice when nearby, smooth room-to-room relocation as Alice
## works through the house, and room-aware grounded dialogue.

signal dialogue_requested(speaker: String, lines: Array[String])

var _model: Node3D
var _body: Node3D
var _head: Node3D
var _eyelids: Node3D
var _interact_body: StaticBody3D

var _time := 0.0
var _blink_timer := 2.8
var _blink_amt := 0.0
var _talk_counts := {}

# Smooth room-to-room movement
var current_zone := "living"
var _target_pos := Vector3.ZERO
var _target_yaw := 0.25
var _is_moving := false

const ZONE_CONVERSATIONS := {
	"living": [
		[
			"Hey, kiddo. ...Thanks for driving over.",
			"I know it's a lot. I tried to clear the kitchen table before you got here, I just— I didn't know where to put anything.",
			"Walk around first if you want. Just... don't throw anything out without asking me, okay?"
		],
		[
			"The guy dropped that big green dumpster in the driveway this morning. The neighbors were staring through their blinds.",
			"We don't have to do all of it in an hour. One room at a time, right?"
		],
	],
	"kitchen": [
		[
			"I stopped opening the deep freezer on the back porch about three winters ago. I'm sorry you have to deal with that.",
			"There's a yellow mop bucket by the back door if the linoleum gets sticky."
		],
		[
			"Just toss anything expired in the fridge—you don't need to ask me about spoiled milk."
		],
	],
	"hallway": [
		[
			"Your old room's right there on the left. I kept the door shut mostly.",
			"Sorry about the mess in there, too. Everything just kind of spilled over after a while."
		],
		[
			"The bathroom sink hasn't drained right in months, and the tub's embarrassing. Thank you for not making a face about it."
		],
	],
	"master": [
		[
			"I've kept those curtains shut all autumn. It's easier when you can't see the dust.",
			"Take your time in here. I'll wait right outside the door."
		],
		[
			"If you see a white clinic envelope on the floor by the dresser... don't throw it out. Please."
		],
	],
}


func _ready() -> void:
	_target_pos = position
	_target_yaw = rotation.y
	if ResourceLoader.exists("res://assets/models/moms_house/helen.glb"):
		_model = AssetHelper.instantiate_glb("res://assets/models/moms_house/helen.glb", Vector3.ONE)
		add_child(_model)
		_body = _find_named(_model, "Body")
		_head = _find_named(_model, "Head")
		_eyelids = _find_named(_model, "Eyelids")
		if _eyelids:
			_eyelids.scale.y = 0.02
	else:
		_model = Node3D.new()
		add_child(_model)

	_interact_body = StaticBody3D.new()
	_interact_body.collision_layer = 1 | 4
	_interact_body.set_meta("helen_npc", self)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.64
	col.shape = cap
	col.position = Vector3(0.0, 0.82, 0.0)
	_interact_body.add_child(col)
	add_child(_interact_body)


func _find_named(node: Node, target: String) -> Node3D:
	if node.name == target and node is Node3D:
		return node as Node3D
	for ch in node.get_children():
		var found := _find_named(ch, target)
		if found != null:
			return found
	return null


func move_to_zone(zone_key: String, dest_pos: Vector3, dest_yaw: float, instant := false) -> void:
	current_zone = zone_key
	_target_pos = dest_pos
	_target_yaw = dest_yaw
	if instant:
		position = dest_pos
		rotation.y = dest_yaw
		_is_moving = false
	else:
		_is_moving = position.distance_to(dest_pos) > 0.15


func update_presence(delta: float, alice_eye_pos: Vector3) -> void:
	_time += delta

	# Smooth room-to-room relocation when following Alice's progress
	if _is_moving:
		var diff := _target_pos - position
		var dist := diff.length()
		if dist < 0.08:
			position = _target_pos
			_is_moving = false
		else:
			var step := minf(dist, delta * 2.15)
			position += diff.normalized() * step
			var move_yaw := atan2(diff.x, diff.z)
			rotation.y = lerp_angle(rotation.y, move_yaw, minf(1.0, delta * 5.0))
			if _body:
				_body.position.y = absf(sin(_time * 7.2)) * 0.024
	else:
		rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 3.5))
		if _body:
			_body.position.y = sin(_time * 1.45) * 0.006

	# Natural periodic blink
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_amt += delta * 9.5
		if _blink_amt >= PI:
			_blink_amt = 0.0
			_blink_timer = randf_range(2.6, 5.4)
	if _eyelids:
		var closed := sin(_blink_amt) if _blink_amt > 0.0 else 0.0
		_eyelids.scale.y = lerpf(0.02, 1.05, closed)

	# Soft head-tracking when Alice walks within 5.5m
	if _head:
		var to_alice := alice_eye_pos - _head.global_position
		var dist := to_alice.length()
		var target_yaw := 0.0
		var target_pitch := 0.0
		if dist < 5.5 and dist > 0.3 and not _is_moving:
			var local_dir := global_transform.basis.inverse() * to_alice.normalized()
			target_yaw = clampf(atan2(local_dir.x, local_dir.z), -0.75, 0.75)
			target_pitch = clampf(-asin(clampf(local_dir.y, -0.5, 0.5)), -0.35, 0.35)
		_head.rotation.y = lerp_angle(_head.rotation.y, target_yaw, minf(1.0, delta * 3.8))
		_head.rotation.x = lerpf(_head.rotation.x, target_pitch, minf(1.0, delta * 3.8))


func interact() -> Array[String]:
	var pool: Array = ZONE_CONVERSATIONS.get(current_zone, ZONE_CONVERSATIONS["living"])
	var idx: int = int(_talk_counts.get(current_zone, 0))
	_talk_counts[current_zone] = idx + 1
	var raw: Array = pool[idx % pool.size()]
	var lines: Array[String] = []
	for s in raw:
		lines.append(str(s))
	dialogue_requested.emit("Helen", lines)
	return lines
