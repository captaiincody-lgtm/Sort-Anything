class_name GrandmaWhite
extends Node3D

## Grandma White rocks in her chair and sews; her White Rabbit (plaid waistcoat, pocket watch)
## sits on the sewing table, twitching its ears and fretting about the time.

const LINES := [
	"Hello, dearie! Mind the buttons.",
	"A thimble for every button you put away.",
	"My rabbit is always late. Aren't you, love?",
	"Have some tea, there's plenty of room.",
	"That cake? Oh, I wouldn't. Well... maybe a nibble.",
	"Shapes, dearie. Hearts with hearts, stars with stars.",
]

var chair: Node3D
var body: Node3D
var head: Node3D
var arm: Node3D
var rabbit: Node3D
var rabbit_head: Node3D
var ears: Array[Node3D] = []
var bubble: Label3D
var _t := 0.0
var _talk := 0.0
var _hop := -1.0
var _watch_look := 0.0
var _ear_twitch := 0.0
var _line := 0
var _near := false
var _rabbit_y := 0.0


func build(room: Parlour, rabbit_at: Vector3) -> void:
	chair = Parlour.piece("rocking_chair")
	add_child(chair)
	body = Parlour.piece("grandma_body")
	chair.add_child(body)
	head = Parlour.piece("grandma_head")
	head.position = Vector3(0, 1.08, -0.02)
	body.add_child(head)
	arm = Parlour.piece("grandma_arm")
	arm.position = Vector3(0.19, 1.0, -0.03)
	body.add_child(arm)
	bubble = Label3D.new()
	bubble.font = CuteUI.get_body_font()
	bubble.font_size = 34
	bubble.pixel_size = 0.0018
	bubble.outline_size = 10
	bubble.modulate = Color("fff4e8")
	bubble.outline_modulate = Color("5a2a44")
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.position = Vector3(0, 1.75, 0.1)
	bubble.visible = false
	add_child(bubble)
	rabbit = Parlour.piece("rabbit_body")
	rabbit.position = rabbit_at
	_rabbit_y = rabbit_at.y
	rabbit.rotation_degrees.y = 90.0
	room.add_child(rabbit)
	rabbit_head = Parlour.piece("rabbit_head")
	rabbit_head.position = Vector3(0, 0.31, 0.0)
	rabbit.add_child(rabbit_head)
	for s in [-1.0, 1.0]:
		var ear := Parlour.piece("rabbit_ear")
		ear.position = Vector3(s * 0.04, 0.12, -0.01)
		ear.rotation = Vector3(-0.2, 0, -s * 0.22)
		ear.set_meta("side", s)
		rabbit_head.add_child(ear)
		ears.append(ear)
	var rb := StaticBody3D.new()
	rb.collision_layer = 4
	rb.set_meta("white_rabbit", true)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.22, 0.5, 0.22)
	cs.shape = box
	cs.position.y = 0.25
	rb.add_child(cs)
	rabbit.add_child(rb)


func say(text := "") -> void:
	if text == "":
		text = LINES[_line % LINES.size()]
		_line += 1
	bubble.text = text
	bubble.visible = true
	_talk = 3.2


func pet_rabbit() -> String:
	_hop = 0.0
	_watch_look = 1.6
	return ["Oh dear! Oh dear! I shall be too late!", "The Duchess! The Duchess! She'll be savage!", "No time to say hello, goodbye!"][randi() % 3]


func update(delta: float, player_pos: Vector3) -> void:
	_t += delta
	# rocking, gentle and slow
	chair.rotation.x = 0.07 * sin(_t * 1.25)
	# sewing: pull the thread up, pause, push the needle down again
	var cyc := fposmod(_t, 2.6) / 2.6
	var pull := smoothstep(0.0, 0.25, cyc) * (1.0 - smoothstep(0.45, 0.7, cyc))
	arm.rotation = Vector3(-0.55 * pull, 0.15 * pull, 0.35 * pull)
	# head: dips to her sewing, looks up at Alice when she comes close, nods while talking
	var to_p := to_local(player_pos)
	var near := Vector2(to_p.x, to_p.z).length() < 3.2
	if near and not _near:
		say()
	_near = near
	var yaw := clampf(atan2(to_p.x, to_p.z), -0.7, 0.7) if near else 0.0
	var pitch := (0.25 if not near else -0.05) + (0.06 * sin(_t * 9.0) if _talk > 0.0 else 0.0)
	head.rotation.y = lerp_angle(head.rotation.y, yaw, clampf(delta * 3.0, 0, 1))
	head.rotation.x = lerpf(head.rotation.x, pitch, clampf(delta * 3.0, 0, 1))
	if _talk > 0.0:
		_talk -= delta
		if _talk <= 0.0:
			bubble.visible = false
	# rabbit: breathing, ear twitches, checking the watch, a nervous hop when petted
	rabbit.scale = Vector3(1, 1.0 + 0.015 * sin(_t * 5.0), 1)
	_ear_twitch -= delta
	if _ear_twitch <= 0.0:
		_ear_twitch = randf_range(1.2, 3.5)
		var e: Node3D = ears[randi() % ears.size()]
		e.set_meta("twitch", 0.25)
	for e in ears:
		var tw := float(e.get_meta("twitch", 0.0))
		var s := float(e.get_meta("side"))
		if tw > 0.0:
			tw -= delta
			e.set_meta("twitch", tw)
		e.rotation.z = -s * 0.22 - s * (0.35 * sin(tw * 40.0) if tw > 0.0 else 0.0)
	if _watch_look <= 0.0 and randf() < delta * 0.12:
		_watch_look = 1.4
	if _watch_look > 0.0:
		_watch_look -= delta
	rabbit_head.rotation.x = lerpf(rabbit_head.rotation.x, 0.55 if _watch_look > 0.0 else 0.0, clampf(delta * 6.0, 0, 1))
	rabbit_head.rotation.y = 0.15 * sin(_t * 0.7)
	if _hop >= 0.0:
		_hop += delta
		var u := clampf(_hop / 0.45, 0.0, 1.0)
		rabbit.position.y = _rabbit_y + sin(u * PI) * 0.12
		if u >= 1.0:
			_hop = -1.0
