class_name TossStation
extends Node3D

## THE PRIZE TOSS: six neon hoops on the starfield backboard, one per category.
## Alice tosses bundles from the Sort-O-Tron into the matching hoop. Hits keep a combo going
## (x1..x5 tickets), every 25 in a row starts FEVER (double tickets, bigger hoops).
## As the vault empties the hoops start to slide, and every so often they SHUFFLE.
## A bonus UFO drifts over the board now and then: anything through its beam pays x5.
## Wrong hoops and misses drop into the ball return and roll back into the hopper.

signal tossed(type_idx: int, amount: int)
signal landed(type_idx: int, amount: int, result: String, tickets: int, at: Vector3)
signal parcel_arrived(type_idx: int, amount: int)
signal combo_changed(combo: int, mult: int)
signal fever_changed(active: bool)
signal shuffle_warning()
signal shuffled()
signal ufo_changed(active: bool)

const HOOP_R := 0.52
const SLOTS := [Vector2(-2.7, 2.05), Vector2(0.0, 2.05), Vector2(2.7, 2.05),
	Vector2(-2.7, 3.65), Vector2(0.0, 3.65), Vector2(2.7, 3.65)]
const COMBO_WINDOW := 4.5
const FEVER_EVERY := 25
const QUEUE_LEN := 3
const COOLDOWN := 0.2
const UFO_TIME := 9.0
const UFO_Y := 4.95

var board_z := -8.45                  # front face of the backboard (world)
var trough := Vector3(0, 0.75, -8.0)  # ball-return lip
var mgr: PrizeManager
var tube_curves: Array = []           # Curve3D per category (world space), filled by the room

var hoops: Array = []                 # {cat, slot, node, ring_mat, from, to, t, flash, flash_col}
var queue: Array[Vector2i] = []
var combo := 0
var best_combo := 0
var fever := 0.0
var since_last := 99.0
var cooldown := 0.0
var level := 0.0                      # 0..1, how lively the hoops are (follows progress)
var shuffle_t := 50.0
var shuffle_warn := -1.0
var ufo_t := 25.0
var ufo_life := 0.0
var ufo: Node3D
var ufo_ring: MeshInstance3D
var ufo_pos := Vector3.ZERO
var _time := 0.0
var _ufo_start := 0.0
var _flights: Array = []              # {node, type, n, start, end, t, dur, auto, cat_target}
var _falls: Array = []                # {node, type, n, vel, t}
var _parcels: Array = []              # {node, type, n, curve, d, len}
var rng := RandomNumberGenerator.new()

static var _neon_cache := {}


static func neon(c: Color, power := 2.4) -> StandardMaterial3D:
	var key := "%s_%.1f" % [c.to_html(), power]
	if not _neon_cache.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = power
		_neon_cache[key] = m
	return _neon_cache[key]


func build() -> void:
	rng.seed = 5150
	for c in PrizeCatalog.CATEGORIES.size():
		_make_hoop(c, c)
	_make_ufo()


func _make_hoop(cat: int, slot: int) -> void:
	var root := Node3D.new()
	root.name = "Hoop_%s" % PrizeCatalog.CATEGORIES[cat]["id"]
	add_child(root)
	var col: Color = PrizeCatalog.cat_color(cat)
	# The moving disk stands just proud of the backboard and tracks the scoring radius.
	var face := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.height = 0.056
	disk.top_radius = HOOP_R
	disk.bottom_radius = HOOP_R
	disk.material = neon(Color("110b27"), 0.15)
	face.mesh = disk
	face.rotation.x = PI * 0.5
	face.position.z = -0.020
	root.add_child(face)
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = HOOP_R
	rt.outer_radius = HOOP_R + 0.09
	rt.rings = 40
	rt.ring_segments = 10
	ring.mesh = rt
	ring.rotation.x = PI * 0.5
	ring.position.z = 0.04
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = col
	rm.emission_enabled = true
	rm.emission = col
	rm.emission_energy_multiplier = 2.6
	ring.material_override = rm
	root.add_child(ring)
	# chrome bezel behind the neon
	var bez := MeshInstance3D.new()
	var bt := TorusMesh.new()
	bt.inner_radius = HOOP_R + 0.08
	bt.outer_radius = HOOP_R + 0.135
	bt.rings = 40
	bez.mesh = bt
	bez.rotation.x = PI * 0.5
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("c9d0dd")
	bm.metallic = 0.8
	bm.roughness = 0.25
	bez.material_override = bm
	root.add_child(bez)
	var label := Label3D.new()
	label.text = PrizeCatalog.CATEGORIES[cat]["hoop"]
	label.font = CuteUI.get_display_font()
	label.pixel_size = 0.0035
	label.modulate = col.lightened(0.25)
	label.outline_size = 17
	label.outline_modulate = Color("150b26")
	label.position = Vector3(0, -0.334, 0.085)
	label.font_size = 55
	label.no_depth_test = false
	root.add_child(label)
	var icon := Sprite3D.new()
	icon.texture = PrizeCatalog.icons()
	if icon.texture:
		icon.region_enabled = true
		icon.region_rect = Rect2((cat % 6) * 128, 6 * 128, 128, 128)
	icon.pixel_size = 0.0052
	icon.position = Vector3(0, 0.095, 0.025)
	icon.shaded = false
	root.add_child(icon)
	var p := _slot_pos(slot)
	root.position = Vector3(p.x, p.y, board_z)
	hoops.append({"cat": cat, "slot": slot, "node": root, "ring_mat": rm, "from": p, "to": p, "t": 1.0,
		"flash": 0.0, "flash_col": Color.WHITE, "phase": rng.randf() * TAU, "speed": rng.randf_range(0.55, 0.95), "label": label})


func _make_ufo() -> void:
	ufo = Node3D.new()
	ufo.name = "BonusUFO"
	add_child(ufo)
	var saucer := ArcadePieces.piece("ufo")
	saucer.position.y = 0.55
	ufo.add_child(saucer)
	ufo_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.5
	tm.rings = 32
	ufo_ring.mesh = tm
	ufo_ring.rotation.x = PI * 0.5
	ufo_ring.material_override = neon(Color("ffe45c"), 3.0)
	ufo.add_child(ufo_ring)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.12
	cone.bottom_radius = 0.46
	cone.height = 0.5
	var bmat := StandardMaterial3D.new()
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.95, 0.5, 0.22)
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material = bmat
	beam.mesh = cone
	beam.position.y = 0.27
	ufo.add_child(beam)
	var tag := Label3D.new()
	tag.text = "BONUS x5"
	tag.font = CuteUI.get_display_font()
	tag.font_size = 64
	tag.pixel_size = 0.003
	tag.modulate = Color("ffe45c")
	tag.outline_size = 16
	tag.outline_modulate = Color("2a0f5c")
	tag.position = Vector3(0, -0.66, 0.05)
	ufo.add_child(tag)
	ufo.visible = false


func _slot_pos(slot: int) -> Vector2:
	return SLOTS[slot]


## Where a hoop is (world), optionally ahead in time.
func hoop_pos(h: Dictionary, ahead := 0.0) -> Vector3:
	var base: Vector2 = (h["from"] as Vector2).lerp(h["to"], _ease(h["t"]))
	var amp := 0.55 * level
	var tt := _time + ahead
	var x := base.x + amp * sin(tt * float(h["speed"]) + float(h["phase"]))
	var y := base.y + amp * 0.25 * sin(tt * float(h["speed"]) * 1.7 + float(h["phase"]) * 2.0) * level
	return Vector3(x, y, board_z)


func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func hoop_for(cat: int) -> Dictionary:
	for h in hoops:
		if h["cat"] == cat:
			return h
	return {}


func hoop_radius() -> float:
	return HOOP_R * (1.25 if fever > 0.0 else 1.0)


func mult() -> int:
	return clampi(1 + combo / 10, 1, 5)


# ── the queue ──────────────────────────────────────────────────────────

func refill() -> void:
	while queue.size() < QUEUE_LEN and mgr.hopper_total > 0:
		var b := mgr.draw_bundle(GameState.get_prize_bundle_size())
		if b.x < 0:
			break
		queue.append(b)


func current() -> Vector2i:
	return queue[0] if not queue.is_empty() else Vector2i(-1, 0)


func queued_total() -> int:
	var n := 0
	for b in queue:
		n += b.y
	return n


## Put the queue back in the hopper (before saving / leaving).
func unqueue() -> void:
	for b in queue:
		mgr.return_bundle(b.x, b.y)
	queue.clear()


func ready_to_toss() -> bool:
	return cooldown <= 0.0 and not queue.is_empty()


## Throw the current bundle from `from` toward where the camera ray meets the board.
func toss(from: Vector3, aim_origin: Vector3, aim_dir: Vector3) -> bool:
	if not ready_to_toss():
		return false
	var b: Vector2i = queue.pop_front()
	refill()
	cooldown = COOLDOWN
	var target := _aim_point(aim_origin, aim_dir)
	var dur := clampf(from.distance_to(target) / 12.0, 0.42, 0.75)
	target = _assist(target, PrizeCatalog.cat_of(b.x), dur)
	_launch(b.x, b.y, from, target, dur, false)
	tossed.emit(b.x, b.y)
	return true


## TIX-E's toss: always straight into the right hoop, never touches the combo.
func auto_toss(from: Vector3) -> bool:
	if mgr.hopper_total <= 0:
		return false
	var b := mgr.draw_bundle(GameState.get_prize_bundle_size())
	if b.x < 0:
		return false
	var h := hoop_for(PrizeCatalog.cat_of(b.x))
	var dur := 0.7
	_launch(b.x, b.y, from, hoop_pos(h, dur), dur, true)
	return true


func _aim_point(o: Vector3, d: Vector3) -> Vector3:
	if absf(d.z) < 0.001 or (board_z - o.z) / d.z < 0.0:
		return Vector3(o.x + d.x * 8.0, o.y + d.y * 8.0, board_z)
	var t := (board_z - o.z) / d.z
	var p := o + d * t
	p.x = clampf(p.x, -4.6, 4.6)
	p.y = clampf(p.y, 0.6, 5.2)
	return Vector3(p.x, p.y, board_z)


func _assist(target: Vector3, cat: int, dur: float) -> Vector3:
	var r := hoop_radius() + 0.12 + GameState.get_prize_magnet()
	if ufo_life > 0.0:
		var up := _ufo_at(_time + dur)
		if Vector2(target.x - up.x, target.y - up.y).length() < 0.42 + GameState.get_prize_magnet() * 0.6:
			return up
	var h := hoop_for(cat)
	if h.is_empty():
		return target
	var hp := hoop_pos(h, dur)
	if Vector2(target.x - hp.x, target.y - hp.y).length() < r:
		return Vector3(hp.x, hp.y, board_z)
	return target


func _launch(t: int, n: int, from: Vector3, to: Vector3, dur: float, auto: bool) -> void:
	var node := Node3D.new()
	var main := PrizeCatalog.make_node(t, 1.6)
	main.position = -PrizeCatalog.center_of(t) * main.scale.x
	node.add_child(main)
	for k in mini(n - 1, 4):
		var extra := PrizeCatalog.make_node(t, 1.1)
		extra.position = Vector3(cos(k * 2.1) * 0.09, sin(k * 1.7) * 0.07, sin(k * 2.1) * 0.05) - PrizeCatalog.center_of(t) * extra.scale.x
		node.add_child(extra)
	if n > 1:
		var badge := Label3D.new()
		badge.text = "x%d" % n
		badge.font = CuteUI.get_display_font()
		badge.font_size = 48
		badge.pixel_size = 0.003
		badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		badge.modulate = PrizeCatalog.color(t).lightened(0.3)
		badge.outline_size = 12
		badge.outline_modulate = Color("150b26")
		badge.position.y = 0.2
		node.add_child(badge)
	node.position = from
	add_child(node)
	_flights.append({"node": node, "type": t, "n": n, "start": from, "end": to, "t": 0.0, "dur": dur, "auto": auto,
		"apex": 0.7 + from.distance_to(to) * 0.07})


# ── per frame ──────────────────────────────────────────────────────────

func tick(delta: float) -> void:
	_time += delta
	cooldown -= delta
	since_last += delta
	if combo > 0 and since_last > COMBO_WINDOW:
		combo = 0
		combo_changed.emit(combo, mult())
	if fever > 0.0:
		fever -= delta
		if fever <= 0.0:
			fever = 0.0
			fever_changed.emit(false)
	_update_shuffle(delta)
	_update_ufo(delta)
	_update_hoops(delta)
	_update_flights(delta)
	_update_falls(delta)
	_update_parcels(delta)


func _update_hoops(delta: float) -> void:
	var r := hoop_radius()
	for h in hoops:
		if h["t"] < 1.0:
			h["t"] = minf(1.0, float(h["t"]) + delta / 0.9)
		var node: Node3D = h["node"]
		node.position = hoop_pos(h)
		var s := r / HOOP_R
		node.scale = node.scale.lerp(Vector3.ONE * s, clampf(delta * 8.0, 0.0, 1.0))
		var col: Color = PrizeCatalog.cat_color(h["cat"])
		var mat: StandardMaterial3D = h["ring_mat"]
		var e := 2.6
		if fever > 0.0:
			col = Color.from_hsv(fposmod(_time * 0.5 + float(h["cat"]) / 6.0, 1.0), 0.6, 1.0)
			e = 3.4
		if shuffle_warn > 0.0:
			e *= 0.5 + 0.5 * (1.0 if fmod(_time, 0.24) < 0.12 else 0.0)
		if h["flash"] > 0.0:
			h["flash"] = float(h["flash"]) - delta
			col = col.lerp(h["flash_col"], clampf(float(h["flash"]) / 0.35, 0.0, 1.0))
			e += 3.0 * clampf(float(h["flash"]) / 0.35, 0.0, 1.0)
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = e


func _update_shuffle(delta: float) -> void:
	if level < 0.08:
		return
	if shuffle_warn > 0.0:
		shuffle_warn -= delta
		if shuffle_warn <= 0.0:
			shuffle()
		return
	shuffle_t -= delta
	if shuffle_t <= 0.0:
		shuffle_warn = 1.6
		shuffle_warning.emit()


## Swap the hoops around the board (animated).
func shuffle() -> void:
	var order := [0, 1, 2, 3, 4, 5]
	var tries := 0
	while true:
		order.shuffle()
		var moved := 0
		for i in hoops.size():
			if order[i] != hoops[i]["slot"]:
				moved += 1
		tries += 1
		if moved >= 4 or tries > 20:
			break
	for i in hoops.size():
		var h: Dictionary = hoops[i]
		var cur := hoop_pos(h)
		h["from"] = Vector2(cur.x, cur.y) - Vector2(0.55 * level * sin(_time * float(h["speed"]) + float(h["phase"])), 0)
		h["slot"] = order[i]
		h["to"] = _slot_pos(order[i])
		h["t"] = 0.0
	shuffle_t = rng.randf_range(38.0, 58.0) * (1.25 - level * 0.5)
	shuffled.emit()


func _ufo_at(tt: float) -> Vector3:
	var u := clampf((tt - _ufo_start) / UFO_TIME, 0.0, 1.0)
	return Vector3(lerpf(-5.4, 5.4, u), UFO_Y + 0.12 * sin(tt * 2.3), board_z + 0.55)


func _update_ufo(delta: float) -> void:
	if ufo_life > 0.0:
		ufo_life -= delta
		ufo_pos = _ufo_at(_time)
		ufo.position = ufo_pos
		ufo.rotation.z = 0.08 * sin(_time * 3.0)
		ufo_ring.rotation.y = 0.24 * sin(_time * 2.0)
		if ufo_life <= 0.0:
			ufo.visible = false
			ufo_t = rng.randf_range(30.0, 55.0)
			ufo_changed.emit(false)
		return
	if level < 0.03 and GameState.prize_sorted < 40:
		return
	ufo_t -= delta
	if ufo_t <= 0.0:
		ufo_life = UFO_TIME
		_ufo_start = _time
		ufo.visible = true
		ufo_changed.emit(true)


func _update_flights(delta: float) -> void:
	var keep: Array = []
	for f in _flights:
		f["t"] = float(f["t"]) + delta / float(f["dur"])
		var u: float = minf(f["t"], 1.0)
		var a: Vector3 = f["start"]
		var b: Vector3 = f["end"]
		var p := a.lerp(b, u) + Vector3(0, 4.0 * float(f["apex"]) * u * (1.0 - u), 0)
		var node: Node3D = f["node"]
		node.position = p
		node.rotation += Vector3(delta * 6.0, delta * 9.0, 0)
		if u >= 1.0:
			_resolve(f)
		else:
			keep.append(f)
	_flights = keep


func _resolve(f: Dictionary) -> void:
	var t: int = f["type"]
	var n: int = f["n"]
	var at: Vector3 = f["end"]
	var node: Node3D = f["node"]
	var cat := PrizeCatalog.cat_of(t)
	var result := "miss"
	var hit_hoop := {}
	if ufo_life > 0.0 and Vector2(at.x - ufo_pos.x, at.y - ufo_pos.y).length() < 0.5:
		result = "bonus"
	else:
		var best := 99.0
		for h in hoops:
			var hp := hoop_pos(h)
			var d := Vector2(at.x - hp.x, at.y - hp.y).length()
			if d < hoop_radius() + 0.04 and d < best:
				best = d
				hit_hoop = h
		if not hit_hoop.is_empty():
			result = "hit" if hit_hoop["cat"] == cat else "wrong"
	if f["auto"]:
		result = "auto"
		hit_hoop = hoop_for(cat)
	var tickets := 0
	match result:
		"hit", "bonus", "auto":
			if result != "auto":
				combo += 1
				since_last = 0.0
				best_combo = maxi(best_combo, combo)
				if combo % FEVER_EVERY == 0:
					var was := fever > 0.0
					fever = GameState.get_prize_fever_time()
					if not was:
						fever_changed.emit(true)
				combo_changed.emit(combo, mult())
			tickets = n * (mult() if result != "auto" else 1) * (2 if fever > 0.0 and result != "auto" else 1) * (5 if result == "bonus" else 1)
			mgr.add_sorted(t, n)
			if not hit_hoop.is_empty():
				hit_hoop["flash"] = 0.35
				hit_hoop["flash_col"] = Color.WHITE
			node.queue_free()
			_send_parcel(t, n)
		_:
			if combo > 0:
				combo = 0
				combo_changed.emit(combo, mult())
			since_last = 0.0
			if not hit_hoop.is_empty():
				hit_hoop["flash"] = 0.45
				hit_hoop["flash_col"] = Color("ff2a3a")
			_falls.append({"node": node, "type": t, "n": n, "vel": Vector3(rng.randf_range(-0.6, 0.6), 0.6, 1.6), "t": 0.0})
	if result == "hit" or result == "bonus":
		_score_burst(at, PrizeCatalog.color(t))
	landed.emit(t, n, result, tickets, at)


func _score_burst(at: Vector3, color: Color) -> void:
	var spark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.65, 2.65)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/arcade_sparks.gdshader")
	mat.set_shader_parameter("tint", color)
	spark.mesh = quad
	spark.material_override = mat
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spark.position = at + Vector3(0, 0, 0.18)
	add_child(spark)
	var tween := spark.create_tween()
	tween.tween_method(func(t: float): mat.set_shader_parameter("progress", t), 0.0, 1.0, 0.37)
	tween.tween_callback(spark.queue_free)


func _update_falls(delta: float) -> void:
	var keep: Array = []
	for f in _falls:
		f["t"] = float(f["t"]) + delta
		var v: Vector3 = f["vel"]
		v.y -= 9.8 * delta
		var node: Node3D = f["node"]
		node.position += v * delta
		node.rotation += Vector3(delta * 4.0, 0, delta * 3.0)
		if node.position.y < trough.y + 0.05 and v.y < 0.0:
			node.position.y = trough.y + 0.05
			v = Vector3(v.x * 0.5, 0, 0)
		f["vel"] = v
		if float(f["t"]) > 1.1:
			mgr.return_bundle(f["type"], f["n"])
			node.queue_free()
			refill()
		else:
			keep.append(f)
	_falls = keep


func _send_parcel(t: int, n: int) -> void:
	var cat := PrizeCatalog.cat_of(t)
	if cat < 0 or cat >= tube_curves.size() or tube_curves[cat] == null:
		parcel_arrived.emit(t, n)
		return
	var curve: Curve3D = tube_curves[cat]
	var node := PrizeCatalog.make_node(t, 1.0)
	add_child(node)
	_parcels.append({"node": node, "type": t, "n": n, "curve": curve, "d": 0.0, "len": curve.get_baked_length()})


func _update_parcels(delta: float) -> void:
	var keep: Array = []
	for p in _parcels:
		p["d"] = float(p["d"]) + delta * 9.0
		var node: Node3D = p["node"]
		var curve: Curve3D = p["curve"]
		node.position = curve.sample_baked(minf(p["d"], p["len"])) - PrizeCatalog.center_of(p["type"]) * node.scale.x
		node.rotation.y += delta * 8.0
		if float(p["d"]) >= float(p["len"]):
			node.queue_free()
			parcel_arrived.emit(p["type"], p["n"])
		else:
			keep.append(p)
	_parcels = keep


func busy() -> bool:
	return not (_flights.is_empty() and _falls.is_empty())


## Everything in the air goes back to the hopper (leaving the room mid-throw).
func recall_all() -> void:
	for f in _flights:
		mgr.return_bundle(f["type"], f["n"])
		(f["node"] as Node).queue_free()
	for f in _falls:
		mgr.return_bundle(f["type"], f["n"])
		(f["node"] as Node).queue_free()
	_flights.clear()
	_falls.clear()
	unqueue()
