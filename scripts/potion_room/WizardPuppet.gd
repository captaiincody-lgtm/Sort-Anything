class_name WizardPuppet
extends Node3D

## The event's root moves towards local -Z. The articulated figure faces +Z.
var _sigil: Node3D
var _torso: Node3D
var _head: Node3D
var _hat: Node3D
var _bell: Node3D
var _beard: Node3D
var _whiskers: Node3D
var _mouth: Node3D
var _staff: Node3D
var _stone: Node3D
var _eyes: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _sleeves: Array[Node3D] = []
var _boots: Array[Node3D] = []
var _palm: Node3D
var _grip: Node3D
var _finger_grip: Node3D
var _aura: OmniLight3D
var _clock := 0.0
var _figure := Node3D.new()


func _part(parent: Node3D, id: String, pos := Vector3.ZERO) -> Node3D:
	return Moonlit.put(parent, id, pos, 0, 3)


func _init() -> void:
	add_child(_figure)
	_figure.rotation.y = PI
	_sigil = _part(_figure, "sigil", Vector3(0,.03,0))
	_torso = _part(_figure, "regent")
	_head = _part(_torso, "head", Vector3(0,1.362,.041))
	_hat = _part(_head, "hat")
	_bell = _part(_hat, "bell", Vector3(.332,.421,.034))
	_beard = _part(_head, "beard")
	_whiskers = _part(_head, "whiskers")
	_mouth = _part(_head, "laugh", Vector3(0,-.156,.335))
	for s in [-1.,1.]:
		_eyes.append(_part(_head, "eye", Vector3(s*.105,.017,.235)))
		var brow := _part(_head, "brow", Vector3(s*.109,.058,.251))
		brow.scale.x = s
		_brows.append(brow)
		_sleeves.append(_part(_figure, "sleeve"))
		_boots.append(_part(_figure, "boot", Vector3(.153*s,0,.118)))
	_grip = _part(_figure, "grip")
	_palm = _part(_figure, "palm")
	_finger_grip = _part(_figure, "grip")
	_staff = _part(_figure, "staff")
	_stone = _part(_staff, "stone", Vector3(0,.609,0))
	_aura = OmniLight3D.new()
	_aura.light_color = Color("69ebff")
	_aura.omni_range = 1.45
	_stone.add_child(_aura)
	pose(0.)


func reset_pose() -> void:
	_clock = 0.
	pose(0.)


func pose(delta: float, laugh := 0., cast := 0., stride := 0., drag := 0., smoking := false) -> void:
	_clock += delta
	var t := _clock
	_sigil.visible = cast > .01
	_sigil.rotation.y = t*.932
	_sigil.scale = Vector3.ONE*maxf(.01, cast)
	var wave := sin(6.*t)
	var step := sin(15.*t)*stride
	var rise := .021*sin(3.5*t) + .035*absf(step) + .047*absf(wave)*laugh
	_torso.position.y = rise
	_torso.rotation.z = .045*step + .048*wave*cast
	_head.rotation = Vector3(.07 + .161*wave*wave*laugh + .095*cast - drag*.14,
			.177*sin(t*3.3) - .19*drag, .066*sin(t*4.)+.12*drag)
	_hat.rotation.z = .047*sin(5.*t+.5) - .077*cast
	_bell.rotation.z = .35*sin(6.5*t) + .28*cast*wave
	_beard.rotation.x = -.119*absf(sin(8.*t))*laugh-.116*cast
	_whiskers.position.y = .011*wave*laugh + .006*drag
	_mouth.scale.y = .51 + .62*absf(sin(t*11.))*laugh
	_mouth.visible = not smoking or drag < .19
	var blink := smoothstep(.967,.999,cos((t-.69)*3.02))
	for i in 2:
		var s := -1. if i==0 else 1.
		_eyes[i].scale.y = maxf(.06, (1.-blink)*(1.-drag*.84))
		_eyes[i].position.x = s*.105+.012*sin(2.59*t)
		_brows[i].position.y = .056+.018*wave*wave*laugh+s*.014*sin(3.*t)+.022*drag
		_brows[i].rotation.z = s*(cast*.105-.114*drag)
		_boots[i].position.z = .118 + s*step*.132
		_boots[i].position.y = maxf(0., s*step)*.087

	var staff_hand := Vector3(-.513-.06*cast,.927+rise+.315*cast+.088*wave*cast,.235)
	var free_hand := Vector3(.445+.073*cast,.943+rise+.244*laugh+.379*cast+.088*wave,.223+.07*step)
	_palm.visible = not smoking
	_finger_grip.visible = smoking
	if smoking:
		var lips := _torso.transform * (_head.transform * Vector3(.075,-.198,.361))
		free_hand = Vector3(.439,.931+rise,.304).lerp(lips,drag)
	for i in 2:
		var wrist := staff_hand if i==0 else free_hand
		var shoulder := _torso.transform * Vector3(-.213 if i==0 else .213,1.036,.044)
		var arm := wrist - shoulder
		_sleeves[i].transform = Transform3D(Basis(Quaternion(Vector3.UP,arm.normalized())).scaled_local(
				Vector3(1, maxf(.01,arm.length()-.049)/.394, 1)), shoulder)
	_grip.position = staff_hand
	_staff.position = staff_hand + Vector3(0,0,.021)
	_staff.rotation.z = .207+.051*sin(t*3.)+.082*cast
	_stone.rotation.y += delta*(1.75+cast*2.9)
	_stone.position.y = .609 + .027*sin(5.*t) + .183*cast
	_aura.light_energy = .63+.18*wave+cast*1.22
	_palm.position = free_hand
	_palm.rotation = Vector3(-.38, -.26, -.87+.45*cast+.22*wave)
	_finger_grip.position = free_hand
	_finger_grip.rotation.z = -.439


func ember_pose() -> Vector3:
	return _figure.transform * (_finger_grip.position + Vector3(-.076,.056,.082))
