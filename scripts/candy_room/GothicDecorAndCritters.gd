class_name GothicDecorAndCritters
extends Node3D

## Spooky-Cozy Gothic Atmosphere & Living Room Details:
## 1. Old Retro CRT TV with animated pixel static shader — SILENT (0% volume) by default!
##    Press [E] on the TV to cycle static volume: MUTED -> Quiet -> Medium -> Loud -> MUTED.
## 2. Animatronic Frankenstein decoration with jerky robotic swaying, eerie green uplight & [E] trigger!
## 3. Real crawling pixel Spiders (skittering on brick floor, walls, and rappelling from ceiling cobwebs!).
## 4. Mischievous scurrying Rats that occasionally grab a loose candy & relocate it across the room!

signal rat_moved_candy(candy_name: String)

const CRT_VOL_LEVELS: Array[float] = [0.0, 0.14, 0.36, 0.72]
const CRT_VOL_LABELS: Array[String] = ["MUTED (0%)", "Quiet (25%)", "Medium (60%)", "Loud (100%)"]

var crt_vol_idx: int = 0 # STRICTLY MUTED BY DEFAULT!
var _crt_audio: AudioStreamPlayer3D
var _crt_light: OmniLight3D
var _crt_label: Label3D

var _frank_root: Node3D
var _frank_light: OmniLight3D
var _frank_active_t: float = 0.0
var _frank_idle_t: float = 0.0

var _spiders: Array[Dictionary] = []
var _rats: Array[Dictionary] = []
var _candy_mgr: CandyManager
var _rng := RandomNumberGenerator.new()


func setup(candy_mgr: CandyManager) -> void:
	_candy_mgr = candy_mgr
	_rng.seed = 10312026
	_build_spiderwebs()
	_build_crt_tv()
	_build_animatronic_frankenstein()
	_build_crawling_spiders()
	_build_scurrying_rats()


func _build_spiderwebs() -> void:
	var web_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/spiderweb.png"):
		web_mat.albedo_texture = load("res://assets/textures/props/spiderweb.png")
	web_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	web_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	web_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	web_mat.roughness = 0.9

	# Corner & ceiling webs draped around the gothic room!
	var webs := [
		[Vector3(-6.45, 3.65, -5.95), Vector3(0.0, 45.0, 0.0), 1.9],
		[Vector3(6.45, 3.65, -5.95), Vector3(0.0, -45.0, 0.0), 1.9],
		[Vector3(-6.45, 3.65, 5.95), Vector3(0.0, 135.0, 0.0), 1.8],
		[Vector3(6.45, 3.65, 5.95), Vector3(0.0, -135.0, 0.0), 1.8],
		[Vector3(-6.95, 3.35, -1.8), Vector3(0.0, 90.0, 0.0), 1.4],
		[Vector3(6.95, 3.45, 1.5), Vector3(0.0, -90.0, 0.0), 1.5],
		[Vector3(-2.5, 4.15, -6.4), Vector3(0.0, 0.0, 0.0), 1.3],
		[Vector3(2.8, 4.15, -6.4), Vector3(0.0, 0.0, 0.0), 1.3],
	]
	for w in webs:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(w[2], w[2])
		q.material = web_mat
		mi.mesh = q
		mi.position = w[0]
		mi.rotation_degrees = w[1]
		add_child(mi)


func _build_crt_tv() -> void:
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)

	# Dusty vintage TV stand in South-East corner!
	var stand_pos := Vector3(5.6, 0.0, 4.7)
	var tv_root := StaticBody3D.new()
	tv_root.collision_layer = 1 | 4
	tv_root.position = stand_pos
	tv_root.rotation_degrees.y = -142.0
	tv_root.set_meta("crt_tv", self)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.45, 0.78)
	col.shape = box
	col.position = Vector3(0.0, 0.725, 0.0)
	tv_root.add_child(col)

	var table_mi := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.95, 0.68, 0.68)
	tm.material = dark_wood
	table_mi.mesh = tm
	table_mi.position = Vector3(0.0, 0.34, 0.0)
	tv_root.add_child(table_mi)

	var crt_model := AssetHelper.instantiate_glb("res://assets/models/props/crt_tv.glb", Vector3.ONE)
	crt_model.position = Vector3(0.0, 0.68, 0.0)
	tv_root.add_child(crt_model)

	# Live animated pixelated static CRT screen! (Faces +Z out of TV front!)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.50, 0.42)
	if ResourceLoader.exists("res://assets/shaders/crt_static.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/crt_static.gdshader")
		qm.material = sm
	screen.mesh = qm
	screen.position = Vector3(-0.07, 0.99, 0.286)
	tv_root.add_child(screen)

	# Subtle ghostly pale-blue CRT screen light
	_crt_light = OmniLight3D.new()
	_crt_light.light_color = Color(0.65, 0.80, 1.0)
	_crt_light.light_energy = 0.95
	_crt_light.omni_range = 3.8
	_crt_light.position = Vector3(0.0, 1.0, 0.65)
	tv_root.add_child(_crt_light)

	# Spatial CRT static audio — STRICTLY SILENT / STOPPED BY DEFAULT!
	_crt_audio = AudioStreamPlayer3D.new()
	_crt_audio.max_distance = 10.0
	_crt_audio.position = Vector3(0.0, 1.0, 0.2)
	var static_stream := SoundManager.get_stream("crt_static")
	if static_stream is AudioStreamWAV:
		var wav := (static_stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / 2)
		_crt_audio.stream = wav
	tv_root.add_child(_crt_audio)

	_crt_label = Label3D.new()
	_crt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_crt_label.font_size = 20
	_crt_label.outline_size = 7
	_crt_label.outline_modulate = Color(0.08, 0.05, 0.14)
	_crt_label.modulate = Color(0.75, 0.88, 1.0)
	_crt_label.pixel_size = 0.0028
	_crt_label.position = Vector3(0.0, 1.82, 0.0)
	_crt_label.text = "Old CRT TV • Vol: MUTED (0%)\n[E] Turn Volume Dial"
	tv_root.add_child(_crt_label)

	add_child(tv_root)


func cycle_crt_volume() -> String:
	crt_vol_idx = (crt_vol_idx + 1) % CRT_VOL_LEVELS.size()
	var vol := CRT_VOL_LEVELS[crt_vol_idx]
	var lbl := CRT_VOL_LABELS[crt_vol_idx]
	if vol <= 0.001:
		_crt_audio.stop()
	else:
		_crt_audio.volume_db = linear_to_db(vol * 0.45)
		if not _crt_audio.playing and _crt_audio.stream:
			_crt_audio.play()
	_crt_label.text = "Old CRT TV • Vol: %s\n[E] Turn Volume Dial" % lbl
	SoundManager.play_sfx("door_knock", 1.6, -6.0)
	return lbl


func _build_animatronic_frankenstein() -> void:
	# Spooky Animatronic Frankenstein standing proudly in the North-East haunted corner!
	var fbody := StaticBody3D.new()
	fbody.collision_layer = 1 | 4
	fbody.position = Vector3(5.85, 0.0, -5.2)
	fbody.rotation_degrees.y = -42.0
	fbody.set_meta("animatronic_frank", self)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.95, 2.1, 0.85)
	col.shape = box
	col.position = Vector3(0.0, 1.05, 0.0)
	fbody.add_child(col)

	_frank_root = AssetHelper.instantiate_glb("res://assets/models/props/animatronic_frank.glb", Vector3(1.12, 1.12, 1.12))
	fbody.add_child(_frank_root)

	# Eerie emerald mad-scientist uplight at Frankenstein's feet!
	_frank_light = OmniLight3D.new()
	_frank_light.light_color = Color(0.28, 1.0, 0.36)
	_frank_light.light_energy = 1.65
	_frank_light.omni_range = 4.6
	_frank_light.position = Vector3(0.0, 0.45, 0.65)
	fbody.add_child(_frank_light)

	var flbl := Label3D.new()
	flbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flbl.font_size = 20
	flbl.outline_size = 7
	flbl.outline_modulate = Color(0.06, 0.14, 0.06)
	flbl.modulate = Color(0.62, 1.0, 0.55)
	flbl.pixel_size = 0.0028
	flbl.position = Vector3(0.0, 2.48, 0.0)
	flbl.text = "Animatronic Frank\n[E] Press Try-Me Button!"
	fbody.add_child(flbl)

	add_child(fbody)


func trigger_frankenstein() -> void:
	_frank_active_t = 2.6
	SoundManager.play_sfx("frank_buzz", randf_range(0.92, 1.08), -2.0)


func _build_crawling_spiders() -> void:
	# 5 floor-skittering spiders + 2 silk-thread ceiling-dangling spiders!
	for i in range(5):
		var sp := AssetHelper.instantiate_glb("res://assets/models/props/spider.glb", Vector3(0.85, 0.85, 0.85))
		var start_p := Vector3(_rng.randf_range(-5.5, 5.5), 0.01, _rng.randf_range(-3.0, 5.2))
		sp.position = start_p
		add_child(sp)
		_spiders.append({
			"node": sp,
			"mode": "floor",
			"target": Vector3(_rng.randf_range(-5.8, 5.8), 0.01, _rng.randf_range(-3.0, 5.2)),
			"pause": _rng.randf_range(0.4, 2.0),
			"speed": _rng.randf_range(0.85, 1.55),
			"wiggle": _rng.randf() * TAU,
		})

	# 2 Ceiling silk-rappelling spiders!
	for pos in [Vector3(-4.2, 3.8, -3.2), Vector3(3.8, 3.8, 2.6)]:
		var sp := AssetHelper.instantiate_glb("res://assets/models/props/spider.glb", Vector3(0.95, 0.95, 0.95))
		sp.position = pos
		add_child(sp)
		# Thin white silk thread from ceiling down to spider
		var thread := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.005
		cm.bottom_radius = 0.005
		cm.height = 1.0
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.92, 0.94, 1.0, 0.7)
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.material = tmat
		thread.mesh = cm
		add_child(thread)
		_spiders.append({
			"node": sp,
			"thread": thread,
			"mode": "dangle",
			"anchor": Vector3(pos.x, 4.35, pos.z),
			"phase": _rng.randf() * TAU,
			"speed": _rng.randf_range(0.45, 0.75),
		})


func _build_scurrying_rats() -> void:
	# 3 cute-creepy rats that emerge from dark baseboard holes & occasionally relocate a loose candy!
	var holes := [
		Vector3(6.85, 0.0, -1.6),
		Vector3(6.85, 0.0, 2.4),
		Vector3(-6.85, 0.0, 4.2),
	]
	var hole_mat := StandardMaterial3D.new()
	hole_mat.albedo_color = Color(0.03, 0.02, 0.04)
	for hpos in holes:
		var hole := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.14, 0.24, 0.24)
		hm.material = hole_mat
		hole.mesh = hm
		hole.position = Vector3(hpos.x + (0.28 if hpos.x > 0 else -0.28), 0.12, hpos.z)
		add_child(hole)

		var rnode := AssetHelper.instantiate_glb("res://assets/models/props/rat.glb", Vector3(1.05, 1.05, 1.05))
		rnode.position = hpos
		rnode.visible = false
		add_child(rnode)

		_rats.append({
			"node": rnode,
			"home": hpos,
			"state": "hiding",
			"timer": _rng.randf_range(8.0, 24.0),
			"target": Vector3.ZERO,
			"candy_cid": -1,
			"drop_pos": Vector3.ZERO,
			"hop": 0.0,
		})


func _process(delta: float) -> void:
	_update_crt_flicker(delta)
	_update_frankenstein(delta)
	_update_spiders(delta)
	_update_rats(delta)


func _update_crt_flicker(_delta: float) -> void:
	if _crt_light:
		var t := Time.get_ticks_msec() * 0.02
		_crt_light.light_energy = 0.85 + 0.18 * sin(t * 1.7) + 0.10 * sin(t * 5.3)


func _update_frankenstein(delta: float) -> void:
	if not _frank_root:
		return
	_frank_idle_t += delta
	if _frank_active_t > 0.0:
		_frank_active_t -= delta
		# Jerky animatronic Halloween prop swaying & buzzing!
		_frank_root.rotation.y = sin(_frank_active_t * 11.0) * 0.34
		_frank_root.rotation.z = sin(_frank_active_t * 16.0) * 0.08
		_frank_root.position.y = absf(sin(_frank_active_t * 14.0)) * 0.04
		_frank_light.light_energy = 2.6 + sin(_frank_active_t * 28.0) * 1.0
	else:
		# Subtle eerie idle twitch every few seconds
		var twitch := sin(_frank_idle_t * 1.3) * 0.05
		_frank_root.rotation.y = lerpf(_frank_root.rotation.y, twitch, clampf(delta * 6.0, 0.0, 1.0))
		_frank_root.rotation.z = lerpf(_frank_root.rotation.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_frank_root.position.y = 0.0
		_frank_light.light_energy = 1.45 + 0.25 * sin(_frank_idle_t * 2.2)


func _update_spiders(delta: float) -> void:
	for s in _spiders:
		var node: Node3D = s["node"]
		if s["mode"] == "floor":
			if s["pause"] > 0.0:
				s["pause"] -= delta
				continue
			var tgt: Vector3 = s["target"]
			var to_t := tgt - node.position
			to_t.y = 0.0
			if to_t.length() < 0.18:
				s["pause"] = _rng.randf_range(0.6, 2.8)
				s["target"] = Vector3(_rng.randf_range(-5.8, 5.8), 0.01, _rng.randf_range(-2.6, 5.4))
			else:
				var dir := to_t.normalized()
				node.position += dir * float(s["speed"]) * delta
				node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
				s["wiggle"] += delta * 24.0
				node.rotation.z = sin(s["wiggle"]) * 0.12
		elif s["mode"] == "dangle":
			s["phase"] += delta * float(s["speed"])
			var anchor: Vector3 = s["anchor"]
			var drop := 0.55 + (0.5 + 0.5 * sin(s["phase"])) * 1.35
			node.position = Vector3(anchor.x, anchor.y - drop, anchor.z)
			node.rotation.y += delta * 0.65
			var thread: MeshInstance3D = s["thread"]
			thread.scale = Vector3(1.0, drop, 1.0)
			thread.position = Vector3(anchor.x, anchor.y - drop * 0.5, anchor.z)


func _update_rats(delta: float) -> void:
	if not _candy_mgr:
		return
	for r in _rats:
		var node: Node3D = r["node"]
		match r["state"]:
			"hiding":
				r["timer"] -= delta
				if r["timer"] <= 0.0:
					# Pick a loose unsorted candy to steal & relocate!
					var cid := _candy_mgr.find_random_loose_candy()
					if cid < 0:
						r["timer"] = 14.0
						continue
					r["candy_cid"] = cid
					r["target"] = _candy_mgr.c_pos[cid]
					r["drop_pos"] = Vector3(_rng.randf_range(-4.8, 5.2), 0.02, _rng.randf_range(-1.4, 5.2))
					node.position = r["home"]
					node.visible = true
					r["state"] = "fetching"

			"fetching":
				var cid: int = r["candy_cid"]
				if cid < 0 or _candy_mgr.c_state[cid] != CandyManager.State.LOOSE:
					r["state"] = "returning"
					continue
				var tgt := _candy_mgr.c_pos[cid]
				if _move_rat_toward(r, tgt, 3.2, delta):
					if _candy_mgr.rat_grab_candy(cid):
						SoundManager.play_sfx("rat_squeak", randf_range(0.9, 1.15), -7.0)
						r["state"] = "carrying"
					else:
						r["state"] = "returning"

			"carrying":
				var cid: int = r["candy_cid"]
				var drop_p: Vector3 = r["drop_pos"]
				var reached := _move_rat_toward(r, drop_p, 2.75, delta)
				# Keep stolen candy right in front of rat's pink nose!
				var nose_pos := node.global_position + node.global_transform.basis.z * 0.22 + Vector3(0.0, 0.07, 0.0)
				_candy_mgr.rat_carry_update(cid, nose_pos, node.rotation.y)
				if reached:
					var ctype := _candy_mgr.c_type[cid]
					_candy_mgr.rat_release_candy(cid, drop_p)
					r["candy_cid"] = -1
					r["state"] = "returning"
					var cname: String = CandyCatalog.get_by_index(ctype).get("name", "candy")
					rat_moved_candy.emit(cname)

			"returning":
				if _move_rat_toward(r, r["home"], 3.6, delta):
					node.visible = false
					r["state"] = "hiding"
					r["timer"] = _rng.randf_range(16.0, 34.0)


func _move_rat_toward(r: Dictionary, target: Vector3, spd: float, delta: float) -> bool:
	var node: Node3D = r["node"]
	var to_t := target - node.position
	to_t.y = 0.0
	if to_t.length() < 0.25:
		return true
	var dir := to_t.normalized()
	node.position += dir * spd * delta
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 12.0, 0.0, 1.0))
	r["hop"] += delta * 22.0
	node.position.y = absf(sin(r["hop"])) * 0.03
	return false
