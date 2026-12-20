class_name ClawMachine
extends Node3D

## A claw crane full of one kind of jackpot prize. Costs Tickets to play.
## [WASD] steer the claw, [Space / Click / E] drop it. Grippy Claw upgrades make grabs (and holds) surer.

signal play_started()
signal won(type_idx: int)
signal missed(reason: String)
signal finished()

enum P { IDLE, AIM, DROP, GRAB, LIFT, CARRY, RELEASE, RETURN }

const X0 := -0.47
const X1 := 0.47
const Z0 := -0.4
const Z1 := 0.4
const TOP := 1.84
const FLOOR := 1.07
const CHUTE := Vector2(-0.34, 0.3)
const AIM_TIME := 20.0
const COST := 25

var jackpot := 30
var variant := 0
var remaining := 33
var phase := P.IDLE
var cam: Camera3D
var timer := 0.0
var claw := Vector2(CHUTE.x, CHUTE.y)
var claw_y := TOP
var grip := 0.0         # 0 open .. 1 closed
var _held: Node3D = null
var _slip_at := -1.0
var _prizes: Array[Node3D] = []
var _trolley: Node3D
var _head: Node3D
var _fingers: Array[Node3D] = []
var _cable: MeshInstance3D
var _falling: Array = []
var _bob := 0.0
var rng := RandomNumberGenerator.new()
var timer_label: Label3D


func build(kind: int, v: int, left: int) -> void:
	jackpot = kind
	variant = v
	remaining = left
	rng.randomize()
	add_child(ArcadePieces.piece("claw_cabinet_%d" % v))
	add_child(ArcadePieces.piece("orbit_claw"))
	# glass on all four sides
	ArcadePieces.pane(Vector2(1.04, 0.96), Vector3(0, 1.5, 0.48), 0.0, self)
	ArcadePieces.pane(Vector2(1.04, 0.96), Vector3(0, 1.5, -0.48), 0.0, self)
	ArcadePieces.pane(Vector2(0.94, 0.96), Vector3(0.53, 1.5, 0), 90.0, self)
	ArcadePieces.pane(Vector2(0.94, 0.96), Vector3(-0.53, 1.5, 0), 90.0, self)
	var name_col := PrizeCatalog.color(kind)
	var mq := ArcadePieces.label("JACKPOT!", 64, Color("ffe45c"), Vector3(0, 2.39, 0.403), self)
	mq.pixel_size = 0.00245
	var nm := ArcadePieces.label(PrizeCatalog.display_name(kind), 40, Color("fff4da"), Vector3(0, 2.232, 0.403), self, 10)
	nm.pixel_size = 0.0026
	var price := ArcadePieces.label("%d TICKETS A PLAY" % COST, 28, Color("9be84a"), Vector3(0.2, 0.72, 0.54), self, 8)
	price.pixel_size = 0.0022
	timer_label = ArcadePieces.label("", 40, Color("ff6fb1"), Vector3(0.2, 0.94, 0.66), self, 8)
	timer_label.pixel_size = 0.0024
	timer_label.rotation_degrees.x = -40
	# inner light
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 1.85, 0.1)
	lamp.light_color = name_col.lerp(Color.WHITE, 0.6)
	lamp.light_energy = 0.9
	lamp.omni_range = 1.4
	add_child(lamp)
	# the crane
	_trolley = ArcadePieces.piece("claw_trolley")
	add_child(_trolley)
	_head = ArcadePieces.piece("claw_head")
	add_child(_head)
	for k in 3:
		var f := Node3D.new()
		f.rotation.y = k * TAU / 3.0
		var finger := ArcadePieces.piece("claw_finger")
		finger.position = Vector3(0.05, 0.005, 0)
		f.add_child(finger)
		_head.add_child(f)
		_fingers.append(finger)
	_cable = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.006
	cm.bottom_radius = 0.006
	cm.height = 1.0
	_cable.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("b8bfcc")
	cmat.metallic = 0.7
	_cable.material_override = cmat
	add_child(_cable)
	# the prize heap
	for k in remaining:
		var p := _make_prize()
		add_child(p)
		_prizes.append(p)
		_drop_into_heap(p, k)
	cam = Camera3D.new()
	cam.position = Vector3(0, 1.62, 1.45)
	cam.fov = 52
	add_child(cam)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 1.38, 0) - cam.position, Vector3.UP), cam.position)
	_pose()


func _make_prize() -> Node3D:
	var holder := Node3D.new()
	var mi := PrizeCatalog.make_node(jackpot, 0.62 if jackpot == 31 else 0.85)
	mi.position = -PrizeCatalog.center_of(jackpot) * mi.scale.x
	holder.add_child(mi)
	return holder


func _drop_into_heap(p: Node3D, k: int) -> void:
	var ring := k % 11
	var layer := k / 11
	var a := ring * TAU / 11.0 + layer * 0.9
	var r := 0.12 + 0.24 * fmod(ring * 0.618, 1.0)
	var x := 0.08 + cos(a) * r
	var z := -0.08 + sin(a) * r * 0.8
	if Vector2(x, z).distance_to(CHUTE) < 0.24:
		x += 0.25
	p.position = Vector3(clampf(x, X0 + 0.06, X1 - 0.06), FLOOR + 0.1 + layer * 0.12, clampf(z, Z0 + 0.06, Z1 - 0.06))
	p.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))


func _pose() -> void:
	_trolley.position = Vector3(0, TOP + 0.12, claw.y)
	_head.position = Vector3(claw.x, claw_y, claw.y)
	var len := TOP + 0.1 - claw_y - 0.13
	_cable.scale = Vector3(1, maxf(len, 0.01), 1)
	_cable.position = Vector3(claw.x, claw_y + 0.13 + len * 0.5, claw.y)
	for f in _fingers:
		f.rotation.z = lerpf(0.5, -0.15, grip)
	if _held:
		_held.position = _head.position + Vector3(0, -0.14, 0)


func can_play() -> bool:
	return phase == P.IDLE and remaining > 0


func start() -> void:
	phase = P.AIM
	timer = AIM_TIME
	claw = CHUTE
	claw_y = TOP
	grip = 0.0
	play_started.emit()


func playing() -> bool:
	return phase != P.IDLE


## Called each frame while Alice is at this machine.
func drive(delta: float) -> void:
	match phase:
		P.AIM:
			timer -= delta
			var mv := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))
			claw += mv * 0.42 * delta
			claw.x = clampf(claw.x, X0, X1)
			claw.y = clampf(claw.y, Z0, Z1)
			timer_label.text = "%d" % ceili(timer)
			if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("primary_action") or Input.is_action_just_pressed("interact") or timer <= 0.0:
				drop()
		_:
			pass


func drop() -> void:
	if phase != P.AIM:
		return
	phase = P.DROP
	timer_label.text = ""
	SoundManager.play_sfx("claw_drop", 1.0, -4.0)


func _surface_at(x: float, z: float) -> float:
	var top := FLOOR
	for p in _prizes:
		if Vector2(p.position.x - x, p.position.z - z).length() < 0.12:
			top = maxf(top, p.position.y + 0.1)
	return top


func _nearest(x: float, z: float) -> Node3D:
	var best: Node3D = null
	var bd := 0.15
	for p in _prizes:
		var d := Vector2(p.position.x - x, p.position.z - z).length()
		# prefer the ones on top
		d -= (p.position.y - FLOOR) * 0.2
		if d < bd:
			bd = d
			best = p
	return best


func _process(delta: float) -> void:
	_bob += delta
	match phase:
		P.DROP:
			claw_y -= delta * 0.55
			var stop := _surface_at(claw.x, claw.y) + 0.12
			if claw_y <= stop:
				claw_y = stop
				phase = P.GRAB
				timer = 0.45
		P.GRAB:
			grip = minf(1.0, grip + delta / 0.4)
			timer -= delta
			if timer <= 0.0:
				var target := _nearest(claw.x, claw.y)
				var chance := GameState.get_prize_claw_grip()
				if target:
					var d := Vector2(target.position.x - claw.x, target.position.z - claw.y).length()
					chance *= clampf(1.15 - d * 3.0, 0.35, 1.0)
				if target and rng.randf() < chance:
					_held = target
					_prizes.erase(target)
					_slip_at = -1.0
					if rng.randf() < (1.0 - GameState.get_prize_claw_grip()) * 0.45:
						_slip_at = rng.randf_range(1.3, 1.65)
					SoundManager.play_sfx("claw_grab", 1.0, -3.0)
				else:
					missed.emit("The claw comes up empty!" if target == null else "It slipped right through the claw!")
				phase = P.LIFT
		P.LIFT:
			claw_y += delta * 0.5
			if _held and _slip_at > 0.0 and claw_y >= _slip_at:
				_release_to_heap()
				missed.emit("SO CLOSE! It wriggled loose!")
			if claw_y >= TOP:
				claw_y = TOP
				phase = P.CARRY if _held else P.RETURN
		P.CARRY, P.RETURN:
			var to := CHUTE
			claw = claw.move_toward(to, delta * 0.5)
			if claw.distance_to(to) < 0.005:
				if phase == P.CARRY:
					phase = P.RELEASE
					timer = 0.4
				else:
					grip = 0.0
					phase = P.IDLE
					finished.emit()
		P.RELEASE:
			grip = maxf(0.0, grip - delta / 0.3)
			timer -= delta
			if timer <= 0.0 and _held:
				_falling.append([_held, 0.0])
				_held = null
				remaining -= 1
				SoundManager.play_sfx("prize_chute", 1.0, -3.0)
			if timer <= -0.6:
				phase = P.IDLE
				finished.emit()
	_pose()
	_update_falls(delta)


func _release_to_heap() -> void:
	var p := _held
	_held = null
	_prizes.append(p)
	_falling.append([p, -1.0])


func _update_falls(delta: float) -> void:
	var keep: Array = []
	for f in _falling:
		var p: Node3D = f[0]
		if f[1] < 0.0:
			# slipped: tumble back onto the heap
			p.position.y -= delta * 1.6
			p.rotation.x += delta * 6.0
			var floor_y := FLOOR + 0.1
			if p.position.y <= floor_y:
				p.position.y = floor_y
				continue
			keep.append(f)
			continue
		f[1] += delta
		p.position.y -= delta * (1.2 + f[1] * 6.0)
		if p.position.y < 0.5:
			p.queue_free()
			won.emit(jackpot)
			continue
		keep.append(f)
	_falling = keep


func interact_point() -> Vector3:
	return global_transform * Vector3(0, 1.0, 0.75)
