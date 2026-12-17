class_name WindowVisitor
extends Node3D

## One puppet shared by the waiting child and all 18 candy recipients.
## Coordinates are in the window's local frame. +Z points into the room.
const MODEL := preload("res://assets/models/hallows/visitor.glb")
const PAINT := preload("res://assets/shaders/visitor.gdshader")
const PEEK_SECONDS := 4.4
const SILL := Vector3(.205, 0, .088)
const CARRY := Vector3(.055, .012, -.457)
const SMILE := 0
const GASP := 1
const GRIN := 2
const SIDES := [-1.0, 1.0]

var _parts := {}
var _paint := ShaderMaterial.new()
var _head := Node3D.new()
var _body := Node3D.new()
var _costumes: Array[Node3D] = []
var _charm: Node3D
var _mouths: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _braids: Array[Node3D] = []
var _sleeves: Array[Node3D] = []
var _cuffs: Array[Node3D] = []
var _palms: Array[Node3D] = []
var _fists: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _cape: Node3D
var _look := -1
var _from := Vector3.ZERO
var _from_roll := 0.0
var _from_yaw := 0.0
var _interrupted := false
var _last_hands: Array[Vector3] = []
var _was_open: Array[bool] = []


func _piece(parent: Node3D, id: String, offset := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _parts[id]
	part.name = id
	part.position = offset
	part.set_surface_override_material(0, _paint)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _init() -> void:
	var source := MODEL.instantiate()
	for part in source.find_children("*", "MeshInstance3D", true, false):
		_parts[part.name] = part.mesh
	source.free()
	_paint.shader = PAINT
	add_child(_head)
	add_child(_body)
	_piece(_head, "Face")
	_piece(_head, "Locks")
	_piece(_body, "Coat").scale.y = 1.15
	_cape = _piece(_body, "Cape")
	_cape.scale.y = 1.15
	_charm = _piece(_head, "Charm", Vector3(.22, .595, .023))
	for i in 18:
		var costume := _piece(_head, "Costume%02d" % i)
		costume.hide()
		_costumes.append(costume)
	for id in ["Smile", "Gasp", "Grin"]:
		_mouths.append(_piece(_head, id, Vector3(0, -.151, .26)))
	for i in 2:
		var s: float = SIDES[i]
		var orbit := Node3D.new()
		_head.add_child(orbit)
		orbit.position = Vector3(s * .12, -.024, .266)
		orbit.rotation.y = s * .28
		var eye := _piece(orbit, "Lash")
		_eyes.append(eye)
		_pupils.append(_piece(eye, "Iris"))
		_lids.append(_piece(orbit, "Blink", Vector3(0, 0, .009)))
		_brows.append(_piece(orbit, "Brow"))
		_braids.append(_piece(_head, "Braid", Vector3(.282*s, -.128, -.051)))
		_sleeves.append(_piece(self, "Sleeve"))
		_cuffs.append(_piece(self, "Cuff"))
		_palms.append(_piece(self, "Hand"))
		_fists.append(_piece(self, "Fist"))
		_feet.append(_piece(_body, "Boot", Vector3(.102*s, 0, 0)))
		_feet[i].scale.y = 1.66
	costume_for(1)
	hide()


func costume_for(index: int) -> void:
	if index == _look:
		return
	if _look >= 0:
		_costumes[_look].hide()
	_look = index
	_costumes[_look].show()
	_charm.visible = index in [1, 2]
	_cape.visible = index in [0, 1, 2, 5, 12, 13, 14, 17]
	for braid in _braids:
		braid.visible = index in [1, 3, 5, 7, 9, 11, 12, 14, 17]
	var hair := ["281933", "8b3840", "bb6133", "482337", "9d553a", "382143"]
	var skin := ["e09a69", "ffbf94", "a75939", "f9ad7c", "c87b54"]
	var iris := ["7188fa", "27c9bf", "d89940", "6ada84", "ab86ef"]
	_paint.set_shader_parameter("locks", Color(hair[[0,1,2,3,4,5,1,0,4,2,0,1,5,3,0,4,2,5][index]]))
	_paint.set_shader_parameter("complexion", Color(skin[[0,1,2,3,4,2,1,3,0,4,2,1,4,0,3,1,4,3][index]]))
	_paint.set_shader_parameter("eyes", Color(iris[index % iris.size()]))
	_paint.set_shader_parameter("accent", Color(["981c41","8746b1","3865b5","f07024",
		"dedaf2","993677","282133","33203f","c7e4e4","3eb8b9","afbed7","d33d5a",
		"7a1552","511b3d","4d3679","843d31","322941","563975"][index]))


func _expression(mouth: int, look: Vector2, blink: float, lift: float, wink := 0.0) -> void:
	for j in 3:
		_mouths[j].visible = j == mouth
	for i in 2:
		var shut := maxf(blink, wink if i == 1 else 0.0)
		_eyes[i].scale.y = maxf(.04, 1.0 - shut)
		_eyes[i].visible = shut < .67
		_lids[i].visible = not _eyes[i].visible
		_pupils[i].position = Vector3(.014*look.x, .009*look.y, .008)
		_brows[i].position = Vector3(0, .124 + .019*lift + .007*look.x*SIDES[i], -.003)
		_brows[i].rotation.z = -.21*lift*SIDES[i]


func _pose(at: Vector3, yaw: float, roll: float, pitch: float, swing: float) -> void:
	_head.position = at
	_head.rotation = Vector3(pitch, yaw, roll)
	_body.position = at + Vector3(.46 * roll, -.82, -.084)
	_body.rotation = Vector3(0, yaw*.64, roll*.47)
	_charm.rotation.z = -roll + swing*.54
	for i in 2:
		_braids[i].rotation.z = -roll + .23*SIDES[i] + swing*.21
		_feet[i].rotation.x = .63*SIDES[i]*swing


func _bone(part: Node3D, a: Vector3, b: Vector3, length: float) -> void:
	var direction := b - a
	part.transform = Transform3D(Basis(Quaternion(Vector3.UP, direction.normalized())).scaled_local(
			Vector3(1, direction.length()/length, 1)), a)


func _hand(i: int, goal: Vector3, wave: bool, turn := 0.0) -> void:
	# Solve a two-link elbow pointing down and out. The wrist follows the moving jar.
	var s: float = SIDES[i]
	var start := _body.transform * Vector3(.186*s, .453, .062)
	# Let the shoulder roll forward during the reach.
	start.z += .087 * smoothstep(.44, .59, goal.z - start.z)
	var axis := goal - start
	var pole := Vector3(.67*s, -1, -.54).slide(axis.normalized()).normalized()
	var elbow := (goal + start)*.5 + pole*sqrt(maxf(.001, .263*.263 - axis.length_squared()*.25))
	_bone(_sleeves[i], start, elbow, .238)
	_bone(_cuffs[i], elbow, goal, .225)
	_palms[i].visible = wave
	_fists[i].visible = not wave
	var hand := _palms[i] if wave else _fists[i]
	hand.position = goal
	hand.rotation = Vector3(0, -.25*s, turn)
	hand.scale = Vector3(s, 1, 1)


func _beat(t: float, center: float, width: float) -> float:
	return 1.0 - smoothstep(0.0, width, absf(t - center))


func peek(t: float, side: float, variant: int, focus: Vector2) -> void:
	show()
	costume_for(1)
	_mouths[GRIN].scale.y = 1.0
	var lean := smoothstep(.04, .83, t) * (1.0 - smoothstep(3.53, PEEK_SECONDS, t))
	var notice := smoothstep(1.15, 1.54, t)
	var wave := smoothstep(1.58, 1.94, t) * (1.0 - smoothstep(2.98, 3.32, t))
	var dip := _beat(t, 3.45, .29)
	var x := side * (1.45 - 1.195*lean - .061*_beat(t, .77, .31))
	var y := -.21 + .804*lean + .086*_beat(t, 1.66, .24) - .09*dip + .014*sin(t*5.5)
	var glance := lerpf(-side, focus.x, notice)
	var tip := side*(.29*lean - .37*notice + .11*sin(4*t) + .18*dip)
	var at := Vector3(x, y, -.593 + .042*wave)
	_pose(at, .18*glance, tip, .034 - .085*notice + dip*.16, sin(6*t)*.48)
	var blink := maxf(_beat(t, 1.031, .11), _beat(t, 3.48, .12))
	var grin := wave > .24
	if variant == 1:
		blink = maxf(blink, _beat(t, 2.52, .27))
	_expression(GRIN if grin else (GASP if t < 1.47 else SMILE),
		Vector2(glance, lerpf(-.66, focus.y, notice)), blink, .62*notice,
		_beat(t, 2.35, .31) if variant == 0 else 0.0)
	for i in 2:
		var s: float = SIDES[i]
		var reach := wave if s != side else 0.0
		var rest := Vector3(.239*s, -.53, .415)
		var flutter := sin(16*t)
		var raised := Vector3(s*(.426 + .044*flutter), -.096 + .031*cos(t*13), .214)
		if variant == 2:
			raised = Vector3(s*.185, -.186, .272)
		_hand(i, at + rest.lerp(raised, reach), reach > .55 and variant != 2, .45*flutter*reach)


func start_delivery(index: int) -> void:
	_interrupted = visible
	_last_hands.clear()
	_was_open.clear()
	for i in 2:
		_was_open.append(_palms[i].visible)
		_last_hands.append(_palms[i].position if _palms[i].visible else _fists[i].position)
	_from = _head.position if visible else Vector3(1.44, .371, -1.49)
	_from_roll = _head.rotation.z if visible else 0.0
	_from_yaw = _head.rotation.y if visible else -.61
	show()
	if not _interrupted:
		costume_for(index)


func approach(u: float, index: int) -> void:
	var step := sin(u * PI * 6)
	var swap := _interrupted and index != 1
	if swap and u >= .29:
		costume_for(index)
	var phase := smoothstep(.29 if swap else 0., 1., u)
	var at := _from.lerp(Vector3(-.152, .788, -.587), phase)
	if swap:
		at.y = lerpf(_from.y, -.89, smoothstep(0., .29, u)) + 1.678*phase
	at.y += absf(step)*.063
	_pose(at, lerpf(_from_yaw, .15, phase), lerpf(_from_roll, .04, phase)+.051*step, .12*phase, step)
	_expression(GASP if phase < .85 else GRIN, Vector2(.37, -.75), _beat(u,.72,.058), .89)
	for i in 2:
		var s: float = SIDES[i]
		var run := Vector3(.249*s, -.418 + step*.096*s, .138 + .169*step*s)
		var hand := at + run.lerp(Vector3(.328*s, -.272, .271), phase)
		if _interrupted:
			var blend := smoothstep(0., .17, u)
			hand = (_last_hands[i] + at - _from).lerp(hand, blend)
		_hand(i, hand, _interrupted and u < .076 and _was_open[i])


func celebrate(t: float, jar: Node3D) -> void:
	var jump := _beat(t,.39,.28) + .54*_beat(t,.884,.239)
	var cheer := smoothstep(.03,.31,t) * (1.0 - smoothstep(.95,1.35,t))
	var reach := smoothstep(1.32,1.8,t)
	var pull := smoothstep(1.8,2.51,t)
	var at := Vector3(-.152+.145*reach-.094*pull, .788+.114*jump-.077*reach+.079*pull, -.587+.117*reach-.413*pull)
	_pose(at, .15-.105*cheer, .04+.154*sin(t*7)*cheer-.12*pull, .12-.23*cheer+.034*reach, sin(t*12)*cheer)
	var blink := maxf(_beat(t,.395,.27), _beat(t,1.924,.102))
	if _look % 3 == 0:
		blink = maxf(blink, _beat(t, .874, .19))
	_expression(GASP if t>1.35 and t<1.8 else GRIN, Vector2(.39, -.8+.94*cheer), blink, cheer)
	_mouths[GRIN].scale.y = .831+.184*cos(t*19.)
	jar.position = SILL.lerp(CARRY, pull)
	jar.position.y += .098*sin(pull*PI)
	for i in 2:
		var s: float = SIDES[i]
		var hands := at + Vector3(s*(.328+cheer*.127), -.272+.317*cheer, .271-.104*cheer)
		_hand(i, hands.lerp(jar.position + Vector3(.218*s,.268,-.046), reach), cheer>.4, -.56*s*cheer)


func depart(u: float, jar: Node3D) -> void:
	var run := smoothstep(0.,1.,u)
	var step := sin(u*PI*6)
	var at := Vector3(-.101-1.32*run, .79+.079*absf(step)-1.28*smoothstep(.378,1.,u), -.883-.506*run)
	var yaw := .15-.94*run
	_pose(at, yaw, -.08+.073*step, .154-.23*smoothstep(0.,.25,u), step)
	_expression(GRIN, Vector2(-.63, .51), _beat(u,.219,.084), .53)
	jar.position = at + Vector3(.156,-.778,.426).rotated(Vector3.UP, yaw-.15)
	for i in 2:
		_hand(i, jar.position + Vector3(.218*SIDES[i],.268,-.046).rotated(Vector3.UP, yaw-.15), false)
