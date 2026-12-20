class_name GrandmaWhite
extends Node3D

## Grandma sews in the notions shop. Her rabbit occupies the lower counter.

const LINES := [
	"Hello, dearie! Mind the buttons.",
	"A thimble for every button you put away.",
	"My rabbit is always late. Aren't you, love?",
	"Have some tea, there's plenty of room.",
	"That cake? Oh, I wouldn't. Well... maybe a nibble.",
	"Shapes, dearie. Hearts with hearts, stars with stars.",
]

var eyes: Node3D
var lids: Node3D
var thread: MeshInstance3D
var sleeve: Node3D
var _greeting := 0.0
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
	body = room.put("seamstress_body", Vector3.ZERO, 0, self)
	head = room.put("seamstress_head", Vector3(0, 1.38, 0.035), 0, body)
	eyes = room.put("seamstress_eyes", Vector3(0, 0.22, 0.394), 0, head)
	lids = room.put("seamstress_lids", eyes.position, 0, head)
	lids.hide()
	arm = room.put("seamstress_needle", Vector3(0.308, 1.24, 0.085), 0, body)
	sleeve = room.put("seamstress_sleeve", Vector3(-0.308, 1.24, 0.085), 0, body)
	thread = MeshInstance3D.new()
	var floss := CylinderMesh.new()
	floss.top_radius = 0.004
	floss.bottom_radius = 0.004
	floss.radial_segments = 5
	floss.height = 1.0
	var dye := StandardMaterial3D.new()
	dye.albedo_color = Color("f84368")
	floss.material = dye
	thread.mesh = floss
	thread.hide()
	add_child(thread)
	bubble = Label3D.new()
	bubble.font = CuteUI.get_body_font()
	bubble.font_size = 34
	bubble.pixel_size = 0.00165
	bubble.outline_size = 10
	bubble.modulate = Color("fff4e8")
	bubble.outline_modulate = Color("5a2a44")
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.position = Vector3(0, 2.36, 0.28)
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
	box.size = Vector3(0.29, 0.62, 0.26)
	cs.shape = box
	cs.position.y = 0.31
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
	body.position.y = 0.01 * sin(_t * 2.65)
	eyes.scale.y = 0.06 + 0.94 * smoothstep(0.0, 0.095, absf(fposmod(_t, 3.8) - 1.7))
	eyes.visible = eyes.scale.y > 0.28
	lids.visible = not eyes.visible
	# Pull the needle up, then sink it into the embroidery hoop.
	var cyc := fposmod(_t, 2.6) / 2.6
	var pull := smoothstep(0.0, 0.25, cyc) * (1.0 - smoothstep(0.45, 0.7, cyc))
	arm.rotation = Vector3(-0.68 * pull, 0.38 * pull, 0.16 * pull)
	# A taut thread from the hoop to the tip, local to the sewing station.
	var stitch := Vector3(0.1, 1.056, 0.516)
	var tip := body.transform * arm.transform * Vector3(-0.193, -0.19, 0.407)
	var span := tip - stitch
	thread.visible = span.length() > 0.012
	if thread.visible:
		var basis_y := span.normalized()
		var basis_x := basis_y.cross(Vector3.FORWARD).normalized()
		thread.transform = Transform3D(Basis(basis_x, span, basis_x.cross(basis_y)), (stitch + tip) * 0.5)
	var to_p := to_local(player_pos)
	var near := Vector2(to_p.x, to_p.z).length() < 3.2
	if near and not _near:
		say()
		_greeting = 1.65
	_greeting = maxf(0.0, _greeting - delta)
	var wave := smoothstep(0.0, 0.42, minf(_greeting, 1.65 - _greeting))
	sleeve.rotation = Vector3(-wave * 1.06, -wave * (0.91 + 0.28 * sin(_t * 13.0)), -0.24 * wave)
	_near = near
	var yaw := clampf(atan2(to_p.x, to_p.z), -0.7, 0.7) if near else 0.0
	var pitch := (0.24 if not near else 0.04) + (0.06 * sin(_t * 9.0) if _talk > 0.0 else 0.0)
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
