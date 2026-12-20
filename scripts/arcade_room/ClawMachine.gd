class_name ClawMachine
extends Node3D

## A claw crane full of one kind of jackpot prize. Costs Tickets to play.
## [WASD] steer the claw, [Space / Click / E] drop it. Grippy Claw upgrades make grabs (and holds) surer.

signal play_started()
signal won(type_idx: int)
signal missed(reason: String)
signal finished()
signal won_key()

enum P { IDLE, AIM, DROP, GRAB, LIFT, CARRY, RELEASE, RETURN }

const X0 := -0.47
const X1 := 0.47
const Z0 := -0.4
const Z1 := 0.4
const TOP := 1.84
const FLOOR := 1.05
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
const PrizeGravity := preload("res://scripts/arcade_room/PrizeGravity.gd")
var _heap: PrizeGravity
var _holders: Array[Node3D] = []
var _shapes := []
var _prizes: Array[Node3D] = []
var _trolley: Node3D
var _head: Node3D
var _fingers: Array[Node3D] = []
var _cable: MeshInstance3D
var _falling: Array = []
var _bob := 0.0
var rng := RandomNumberGenerator.new()
var timer_label: Label3D
var _key: Node3D = null      # the story key (Helen's cabinet), once the vault is spotless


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
	_heap = PrizeGravity.new(remaining, true)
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
	var mi := PrizeCatalog.make_node(jackpot, PrizeCatalog.crane_scale(jackpot))
	mi.position = -PrizeCatalog.center_of(jackpot) * mi.scale.x
	holder.add_child(mi)
	return holder


func _drop_into_heap(p: Node3D, k: int) -> void:
	var shapes: Array = _heap.shapes[jackpot]
	var shape: Array = shapes[rng.randi_range(0, (shapes.size() >> 1) - 1)]
	var spot := Vector3(0, FLOOR, 0)
	var best := INF
	# Leave clearance for the chute and the inside of the case.
	for n in 48:
		var x := rng.randf_range(-0.27, 0.39)
		var z := rng.randf_range(-0.33, 0.27)
		var candidate := _heap.snap(Vector3(x, FLOOR, z))
		if Vector2(candidate.x, candidate.z).distance_to(CHUTE) < 0.25:
			continue
		var height := _heap.landing(candidate, shape, best)
		if height < best:
			best = height
			spot = candidate
			if best <= FLOOR + shape[PrizeGravity.BASE]:
				break
	if best == INF:
		best = _heap.landing(spot, shape)
	_heap.add(k, spot, shape, best)
	_holders.append(p)
	_shapes.append(shape)
	p.rotation = shape[PrizeGravity.ROTATION]
	p.position = Vector3(spot.x, best, spot.z)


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
	return phase == P.IDLE and (remaining > 0 or has_key())


func has_key() -> bool:
	return _key != null and is_instance_valid(_key)


## A small brass key on a paper tag, sitting on top of the heap (story item, free play).
func add_key() -> void:
	if has_key():
		return
	_key = Node3D.new()
	_key.set_meta("story_key", true)
	var k := StoryPieces.piece("story/brass_key", 0.0)
	k.scale = Vector3.ONE * 2.1
	_key.add_child(k)
	var glint := OmniLight3D.new()
	glint.light_color = Color("ffe6a0")
	glint.light_energy = 1.4
	glint.omni_range = 0.6
	glint.position = Vector3(0, 0.08, 0)
	_key.add_child(glint)
	add_child(_key)
	# on top of the heap, toward the glass, where Alice can see it
	var top := FLOOR + 0.04
	for p in _prizes:
		if p != _key and Vector2(p.position.x - 0.15, p.position.z - 0.18).length() < 0.3:
			top = maxf(top, p.position.y + 0.16)
	_key.position = Vector3(0.15, top, 0.18)
	_key.rotation = Vector3(1.15, 0.25, 0.1)   # leaning up off the heap, toward the glass
	_prizes.append(_key)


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
			top = maxf(top, p.position.y + _shapes[_holders.find(p)][PrizeGravity.PEAK])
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
					if target.has_meta("story_key"):
						chance = maxf(chance, 0.8)
				if target and rng.randf() < chance:
					_held = target
					_prizes.erase(target)
					_heap.remove(_holders.find(target))
					_slip_at = -1.0
					if rng.randf() < (1.0 - GameState.get_prize_claw_grip()) * 0.45 and not target.has_meta("story_key"):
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
				if not _held.has_meta("story_key"):
					remaining -= 1
				_held = null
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
	var idx := _holders.find(p)
	var shape: Array = _shapes[idx]
	var spot := _heap.snap(Vector3(clampf(p.position.x, -0.27, 0.39), FLOOR, clampf(p.position.z, -0.33, 0.27)))
	if Vector2(spot.x,spot.z).distance_to(CHUTE) < 0.23:
		spot.x = -0.064
	var height := maxf(p.position.y, _heap.landing(spot, shape))
	p.position = Vector3(spot.x, height, spot.z)
	_heap.add(idx, spot, shape, height)
	_heap.awake[idx] = true


func _update_falls(delta: float) -> void:
	if _heap and not _heap.awake.is_empty():
		for idx in _heap.step(delta):
			_holders[idx].position.y = _heap.y[idx]
	if _falling.is_empty():
		return
	var keep: Array = []
	for f in _falling:
		var p: Node3D = f[0]
		f[1] += delta
		p.position.y -= delta * (1.2 + f[1] * 6.0)
		if p.position.y < 0.5:
			var was_key := p.has_meta("story_key")
			p.queue_free()
			if was_key:
				_key = null
				won_key.emit()
			else:
				won.emit(jackpot)
			continue
		keep.append(f)
	_falling = keep


func interact_point() -> Vector3:
	return global_transform * Vector3(0, 1.0, 0.75)
