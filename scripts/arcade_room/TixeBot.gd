class_name TixeBot
extends Node3D

## TIX-E, the vault's ticket robot. Rolls a little behind the prize counter, watches Alice with its CRT face,
## waves, and chirps when you buy something.

const LINES := [
	"BEEP BOOP! Welcome to the Prize Vault!",
	"Tickets in, upgrades out. That's the deal!",
	"Hoops match the tags. Pink plush, blue toys!",
	"Psst. Bigger bundles means bigger combos.",
	"I love the claw machines. They never love me back.",
	"Twenty-five in a row? That's FEVER, baby!",
]

var body: Node3D
var head: Node3D
var arm: Node3D
var face_mat: ShaderMaterial
var bubble: Label3D
var _t := 0.0
var _talk := 0.0
var _wave := 0.0
var _happy := 0.0
var _blink := 2.0
var _line := 0
var _near := false
var _base_x := 0.0


func build() -> void:
	body = ArcadePieces.piece("tixe_body")
	add_child(body)
	head = ArcadePieces.piece("tixe_head")
	head.position = Vector3(0, 0.72, 0)
	body.add_child(head)
	head.add_child(ArcadePieces.piece("orbit_cap"))
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.22)
	screen.mesh = q
	face_mat = ShaderMaterial.new()
	face_mat.shader = preload("res://assets/shaders/tixe_face.gdshader")
	screen.material_override = face_mat
	screen.position = Vector3(0, 0.17, 0.172)
	head.add_child(screen)
	arm = ArcadePieces.piece("tixe_arm")
	arm.position = Vector3(0.26, 0.58, 0)
	body.add_child(arm)
	var arm2 := ArcadePieces.piece("tixe_arm")
	arm2.position = Vector3(-0.26, 0.58, 0)
	arm2.scale.x = -1
	body.add_child(arm2)
	bubble = Label3D.new()
	bubble.font = CuteUI.get_body_font()
	bubble.font_size = 34
	bubble.pixel_size = 0.0022
	bubble.outline_size = 10
	bubble.modulate = Color("e9fff0")
	bubble.outline_modulate = Color("15361f")
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.position = Vector3(0, 1.352, 0.52)
	bubble.width = 600
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.visible = false
	add_child(bubble)
	_base_x = position.x


func say(text := "") -> void:
	if text == "":
		text = LINES[_line % LINES.size()]
		_line += 1
	bubble.text = text
	bubble.visible = true
	_talk = 3.4


func cheer() -> void:
	_happy = 1.6
	_wave = 1.2


func update(delta: float, player_pos: Vector3) -> void:
	_t += delta
	body.position.y = 0.015 * sin(_t * 3.0)
	body.rotation.z = 0.03 * sin(_t * 1.3)
	var to_p := to_local(player_pos)
	var near := Vector2(to_p.x, to_p.z).length() < 3.4
	if near and not _near:
		say()
		_wave = 1.4
	_near = near
	var yaw := clampf(atan2(to_p.x, to_p.z), -0.8, 0.8) if near else 0.35 * sin(_t * 0.4)
	head.rotation.y = lerp_angle(head.rotation.y, yaw, clampf(delta * 4.0, 0, 1))
	head.rotation.x = (0.05 * sin(_t * 9.0) if _talk > 0.0 else 0.0)
	_blink -= delta
	var bl := 0.0
	if _blink < 0.12:
		bl = 1.0 - absf(_blink - 0.06) / 0.06
		if _blink <= 0.0:
			_blink = randf_range(1.6, 4.0)
	face_mat.set_shader_parameter("blink", bl)
	_happy = maxf(0.0, _happy - delta)
	face_mat.set_shader_parameter("happy", 1.0 if _happy > 0.0 else 0.0)
	face_mat.set_shader_parameter("look", Vector2(clampf(to_p.x * 0.3, -1, 1), 0.0))
	if _wave > 0.0:
		_wave -= delta
		arm.rotation.z = 1.9 + 0.4 * sin(_t * 14.0)
	else:
		arm.rotation.z = lerpf(arm.rotation.z, 0.15 + 0.05 * sin(_t * 2.0), clampf(delta * 5.0, 0, 1))
	if _talk > 0.0:
		_talk -= delta
		if _talk <= 0.0:
			bubble.visible = false
