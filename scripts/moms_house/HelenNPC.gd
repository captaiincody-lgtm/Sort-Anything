class_name HelenNPC
extends Node3D

## Helen — Alice's mother and the game's first full 3D NPC.
## Grounded, quiet presence: gentle breathing idle, natural blinking, soft damped
## head-tracking toward Alice when nearby, and [E] dialogue foundation for the
## collaborative Keep / Donate / Toss mission arc.

signal dialogue_requested(speaker: String, lines: Array[String])

var _model: Node3D
var _body: Node3D
var _head: Node3D
var _eyelids: Node3D
var _interact_body: StaticBody3D

var _time := 0.0
var _blink_timer := 2.8
var _blink_amt := 0.0
var _talk_index := 0

const INTRO_CONVERSATIONS: Array = [
	[
		"Hey, kiddo. ...Thanks for driving over.",
		"I know it's a lot. I tried to clear the kitchen table before you got here, I just— I didn't know where to put anything.",
		"Walk around first if you want. Just... don't throw anything out without asking me, okay?"
	],
	[
		"The guy dropped that big green dumpster in the driveway this morning. The neighbors were staring through their blinds.",
		"We don't have to do all of it in an hour. One room at a time, right?"
	],
	[
		"Your old room's still down the hall on the left. I kept the door shut mostly.",
		"Sorry about the mess in there, too. Everything just kind of spilled over after a while."
	],
]


func _ready() -> void:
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


func update_presence(delta: float, alice_eye_pos: Vector3) -> void:
	_time += delta

	# Gentle, tired breathing motion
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
		if dist < 5.5 and dist > 0.3:
			var local_dir := global_transform.basis.inverse() * to_alice.normalized()
			target_yaw = clampf(atan2(local_dir.x, local_dir.z), -0.75, 0.75)
			target_pitch = clampf(-asin(clampf(local_dir.y, -0.5, 0.5)), -0.35, 0.35)
		_head.rotation.y = lerp_angle(_head.rotation.y, target_yaw, minf(1.0, delta * 3.8))
		_head.rotation.x = lerpf(_head.rotation.x, target_pitch, minf(1.0, delta * 3.8))


func interact() -> Array[String]:
	var raw: Array = INTRO_CONVERSATIONS[_talk_index % INTRO_CONVERSATIONS.size()]
	_talk_index += 1
	var lines: Array[String] = []
	for s in raw:
		lines.append(str(s))
	dialogue_requested.emit("Helen", lines)
	return lines
