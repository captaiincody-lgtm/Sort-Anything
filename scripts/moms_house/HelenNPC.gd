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
var _lashes: Node3D
var _mouth: Node3D
var _legs: Array = []
var _route: Array[Vector3] = []
var _stride := 0.0
var _pace := 0.0
var _speaking := 0.0
var _glance := 0.0
var _body_rest: Vector3
var _head_rest: Vector3

var _time := 0.0
var _blink_timer := 2.8
var _blink_amt := 0.0
var _talk_counts := {}

# Smooth room-to-room movement
var current_zone := "living"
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
	_target_yaw = rotation.y
	if ResourceLoader.exists("res://assets/models/moms_house/helen.glb"):
		_model = AssetHelper.instantiate_glb("res://assets/models/moms_house/helen.glb", Vector3.ONE)
		add_child(_model)
		_body = _find_named(_model, "Body")
		_head = _find_named(_model, "Head")
		_eyelids = _find_named(_model, "Eyelids")
		# This GLB stores the palette in linear vertex colours.
		var palette := StandardMaterial3D.new()
		palette.vertex_color_use_as_albedo = true
		palette.roughness = .9
		palette.metallic_specular = .17
		for mesh in _model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = palette
		_body_rest = _body.position
		_head_rest = _head.position
		_lashes = _find_named(_model, "LashesClosed")
		_lashes.hide()
		_mouth = _find_named(_model, "Mouth")
		for side in ["L", "R"]:
			_legs.append([_find_named(_model, "Thigh"+side), _find_named(_model, "Shin"+side), _find_named(_model, "Foot"+side)])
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


# Stations share a route through the kitchen arch and central hall. Route
# from the actual position so turning around halfway still respects the walls.
func move_to_zone(zone_key: String, dest_pos: Vector3, dest_yaw: float, instant := false) -> void:
	current_zone = zone_key
	_target_yaw = dest_yaw
	_route.clear()
	if instant:
		position = dest_pos
		rotation.y = dest_yaw
		_pace = 0.0
		_is_moving = false
		return
	var y := position.y
	var in_hall := position.z < 1.0
	var going_north := dest_pos.z < 1.0
	# Walk back along the east spur before turning toward the living room.
	if in_hall and position.x > .2 and dest_pos.x < .2:
		_route.append(Vector3(-.62,y,-3.02))
	if not in_hall and going_north:
		if position.x > .3 or position.x < -1.9:
			_route.append(Vector3(-1.22,y,4.25))
		_route.append(Vector3(-1.04,y,1.06))
		_route.append(Vector3(-.48,y,.28))
	elif in_hall and not going_north:
		_route.append(Vector3(-.48,y,.28))
		_route.append(Vector3(-1.04,y,1.06))
	if not going_north and (in_hall or position.z < 3.2):
		_route.append(Vector3(-1.22,y,4.25))
	if going_north and dest_pos.x > 1.0:
		_route.append(Vector3(-.62,y,-3.02))
	if zone_key == "porch":
		_route.append(Vector3(-2.16,y,5.86))
		_route.append(Vector3(-2.16,y,7.99))
	_route.append(dest_pos)
	_is_moving = true


func dialogue_line(speaker: String, line: String) -> void:
	_speaking = clampf(line.length() * .051, .6, 5.1) if speaker == "Helen" and line != "..." else 0.0
	if speaker == "Helen":
		_glance = .95 if line == "..." else .28


func _walk(delta: float) -> void:
	while not _route.is_empty() and position.distance_to(_route[0]) < .025:
		position = _route.pop_front()
	_is_moving = not _route.is_empty()
	var yaw := _target_yaw
	var speed := 0.0
	if _is_moving:
		var diff := _route[0]-position
		yaw = atan2(diff.x,diff.z)
		var alignment := maxf(0.0,cos(angle_difference(rotation.y,yaw)))
		var step := minf(diff.length(),delta*.94*alignment)
		position += diff.normalized()*step
		speed = step/maxf(delta,.0001)
		_stride += step * TAU / 1.04
	rotation.y = lerp_angle(rotation.y,yaw,1.0-exp(-delta*7.5))
	_pace = move_toward(_pace,speed,delta*5.4)
	if _legs.is_empty():
		return
	# Swing and flex at the knee on the returning leg. Counter-rotate the
	# slipper so the supporting sole sits level on the carpet.
	for i in 2:
		var leg: Array = _legs[i]
		var phase := _stride+PI*i
		var lift := maxf(0.0,cos(phase))
		var hip := (-.303*sin(phase)-.29*lift)*_pace
		var knee := .65*lift*_pace
		leg[0].rotation.x = hip
		leg[1].rotation.x = knee
		leg[2].rotation.x = -hip-knee+.17*lift*_pace
	_model.position.y = .019-.035*pow(sin(_stride)*_pace,2)
	_body.position = _body_rest+Vector3(sin(_stride)*.012*_pace,.0038*sin(_time*1.75),0)
	_body.rotation.z = .017*sin(_time*.81)+.028*sin(_stride)*_pace
	_body.rotation.y = .053*cos(_stride)*_pace
	_body.rotation.x = .038+.009*sin(_time*1.75)


func update_presence(delta: float, alice_eye_pos: Vector3) -> void:
	_time += delta
	_walk(delta)
	if not _head:
		return
	_glance = maxf(0.0,_glance-delta)
	_speaking = maxf(0.0,_speaking-delta)
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_amt += delta * 13.5
		if _blink_amt >= PI:
			_blink_amt = 0.0
			_blink_timer = randf_range(2.6, 5.4)
	var closure := sin(_blink_amt)
	var lid_height := .936-.068*minf(1.0,_glance*3.0)
	_eyelids.scale.y = maxf(.015,lid_height*(1.0-closure))
	_eyelids.visible = closure < .76
	_lashes.visible = not _eyelids.visible
	var speech := minf(1.0,_speaking*7.0)*(.55+.45*sin(_time*20.0))*absf(sin(_time*8.0))
	_mouth.scale.y = 1.0+speech*.65
	var local_eye := to_local(alice_eye_pos)-Vector3(0,1.533,.108)
	var target_yaw := 0.0
	var target_pitch := .071
	if local_eye.length() < 5.5 and not _is_moving and local_eye.z > -.25:
		target_yaw = clampf(atan2(local_eye.x,local_eye.z),-.69,.69)
		target_pitch = clampf(-asin(clampf(local_eye.normalized().y,-.5,.5)),-.26,.32)
	_head.position = _head_rest-Vector3(0,.014,0)
	_head.rotation.y = lerp_angle(_head.rotation.y,target_yaw,1.0-exp(-delta*4.3))
	_head.rotation.x = lerpf(_head.rotation.x,target_pitch-.033+.16*minf(1.0,_glance*3.0)+speech*.02,1.0-exp(-delta*4.7))
	_head.rotation.z = -.034+.026*sin(_time*.785)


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
