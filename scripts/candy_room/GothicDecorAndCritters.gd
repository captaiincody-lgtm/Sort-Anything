class_name GothicDecorAndCritters
extends Node3D

## Spooky-Cozy Gothic Teen Bedroom Decor & Living Critters:
## 1. Old Retro CRT TV with animated pixel static shader — SILENT (0% volume) by default!
## 2. Animatronic Frankenstein with jerky swaying, eerie green uplight & [E] Try-Me trigger!
## 3. 3 Cute Ceiling Jumping Spiders strictly bounded inside open ceiling plank bays (ZERO rafter clipping!)
## 4. 3 Interactive Mouse-Hole Rats — pay Sugar Coins & pat them on the head [E] to hire them as
##    Helper Rats that look around at the candies and sort matching pieces into neat pure floor piles!

signal rat_moved_candy(candy_name: String)
signal rat_hired(rat_idx: int, rat_name: String)
signal rat_patted(rat_name: String)

const CritterMotion = preload("res://scripts/candy_room/CritterMotion.gd")
const CRITTER_PAINT = preload("res://assets/shaders/critter_paint.gdshader")
const RAT_LOOKS = preload("res://assets/textures/props/rat_looks.png")
const SPIDER_LOOKS = preload("res://assets/textures/props/jumping_spider_looks.png")
const CRT_VOL_LEVELS: Array[float] = [0.0, 0.14, 0.36, 0.72]
const CRT_VOL_LABELS: Array[String] = ["MUTED (0%)", "Quiet (25%)", "Medium (60%)", "Loud (100%)"]
const RAT_NAMES: Array[String] = ["Pip", "Cheddar", "Bramble"]
const RAT_BANDANA_COLORS: Array[Color] = [
	Color(0.95, 0.25, 0.38),
	Color(0.22, 0.85, 0.96),
	Color(1.0, 0.82, 0.22),
]

var crt_vol_idx: int = 0 # STRICTLY MUTED BY DEFAULT!
var _crt_audio: AudioStreamPlayer3D
var _crt_light: OmniLight3D
var _crt_label_id: int = -1
var _world_labels: WorldLabelOverlay = null

var _frank_root: Node3D
var _frank_light: OmniLight3D
var _frank_active_t: float = 0.0
var _frank_idle_t: float = 0.0

var _spiders: Array[Dictionary] = []
var _web_bundles: Array[Dictionary] = []
var _rats: Array[Dictionary] = []
var _candy_mgr: CandyManager
var _player_node: Node3D = null
var _rng := RandomNumberGenerator.new()


func setup(candy_mgr: CandyManager, world_labels: WorldLabelOverlay = null, player_node: Node3D = null) -> void:
	_candy_mgr = candy_mgr
	_world_labels = world_labels
	_player_node = player_node
	_rng.seed = 10312026
	_build_spiderwebs()
	_build_crt_tv()
	_build_animatronic_frankenstein()
	_build_cute_ceiling_jumping_spiders()
	_build_bedroom_rats()
	sync_hired_rats_from_state()
	GameState.upgrades_changed.connect(sync_hired_rats_from_state)


func _build_spiderwebs() -> void:
	var webs := [
		[Vector3(-6.45, 3.65, -5.95), Vector3(0.0, 45.0, 0.0), 1.85],
		[Vector3(6.45, 3.65, -5.95), Vector3(0.0, -45.0, 0.0), 1.85],
		[Vector3(-6.45, 3.65, 5.95), Vector3(0.0, 135.0, 0.0), 1.75],
		[Vector3(6.45, 3.65, 5.95), Vector3(0.0, -135.0, 0.0), 1.75],
		[Vector3(-6.95, 3.35, -1.8), Vector3(0.0, 90.0, 0.0), 1.35],
		[Vector3(6.95, 3.45, 0.5), Vector3(0.0, -90.0, 0.0), 1.40],
	]
	for w in webs:
		var lace := Hallows.put(self,"lace",w[0],w[1].y,w[2]*.416)
		# Ceiling webs stop at the moulding above the framed artwork.
		lace.position.y = 3.51


func _build_crt_tv() -> void:
	# Placed neatly on a teen bedroom TV stand on the South-East corner (clear of bed & candy piles!)
	var stand_pos := Vector3(5.83, 0.0, 5.54)
	var tv_root := StaticBody3D.new()
	tv_root.collision_layer = 1 | 4
	tv_root.position = stand_pos
	tv_root.rotation_degrees.y = -145.0
	tv_root.set_meta("crt_tv", self)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.45, 0.78)
	col.shape = box
	col.position = Vector3(0.0, 0.725, 0.0)
	tv_root.add_child(col)

	Hallows.put(tv_root,"television",Vector3.ZERO)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.50, 0.42)
	if ResourceLoader.exists("res://assets/shaders/crt_static.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/crt_static.gdshader")
		qm.material = sm
	screen.mesh = qm
	screen.position = Vector3(-0.07, 0.99, 0.295)
	tv_root.add_child(screen)

	_crt_light = OmniLight3D.new()
	_crt_light.light_color = Color(0.65, 0.80, 1.0)
	_crt_light.light_energy = 0.95
	_crt_light.omni_range = 3.8
	_crt_light.position = Vector3(0.0, 1.0, 0.65)
	tv_root.add_child(_crt_light)

	_crt_audio = AudioStreamPlayer3D.new()
	_crt_audio.bus = "Effects"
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

	add_child(tv_root)

	if _world_labels != null:
		_crt_label_id = _world_labels.register_label(tv_root, Vector3(0.0, 1.72, 0.0), "Old CRT TV • MUTED (0%)\n[E] Volume Dial", 13, Color(0.76, 0.90, 1.0), 7.0, true)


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
	if _world_labels != null and _crt_label_id >= 0:
		_world_labels.update_label(_crt_label_id, "Old CRT TV • %s\n[E] Volume Dial" % lbl)
	SoundManager.play_sfx("door_knock", 1.6, -6.0)
	return lbl


func _build_animatronic_frankenstein() -> void:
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

	_frank_root = Hallows.piece("frank")
	fbody.add_child(_frank_root)

	_frank_light = OmniLight3D.new()
	_frank_light.light_color = Color(0.28, 1.0, 0.36)
	_frank_light.light_energy = 1.65
	_frank_light.omni_range = 4.6
	_frank_light.position = Vector3(0.0, 0.45, 0.65)
	fbody.add_child(_frank_light)

	add_child(fbody)

	if _world_labels != null:
		_world_labels.register_label(fbody, Vector3(0.0, 2.38, 0.0), "Animatronic Frank\n[E] Try-Me Button!", 13, Color(0.62, 1.0, 0.56), 7.5, true)


func trigger_frankenstein() -> void:
	_frank_active_t = 2.6
	SoundManager.play_sfx("frank_buzz", randf_range(0.92, 1.08), -2.0)


static func _apply_critter_look(model: Node3D, body_name: String, looks: Texture2D, index: int) -> void:
	# Pip and the first spider keep the original GLB colors. The others share
	# the mesh and use the upper or lower half of its palette. Only override the
	# body so each rat's assignment bandana keeps its own gameplay material.
	if index == 0:
		return
	var body := model.find_child(body_name, true, false) as MeshInstance3D
	if not body:
		return
	for surface in body.mesh.get_surface_count():
		var original := body.get_active_material(surface) as StandardMaterial3D
		if not original:
			continue
		var paint := ShaderMaterial.new()
		paint.shader = CRITTER_PAINT
		paint.set_shader_parameter("looks", looks)
		paint.set_shader_parameter("row_offset", (index - 1) * 0.5)
		paint.set_shader_parameter("roughness", original.roughness)
		paint.set_shader_parameter("metallic", original.metallic)
		paint.set_shader_parameter("specular", original.metallic_specular)
		body.set_surface_override_material(surface, paint)


func _build_cute_ceiling_jumping_spiders() -> void:
	"""3 adorable, fuzzy Jumping Spiders on the ceiling bays — when Web-Sorting Spiders is unlocked,
	they rappel down on silk threads to string up bunches of up to 5 matching candies in hanging webs!"""
	var safe_bays := [
		{"min_x": -3.15, "max_x": -0.65, "min_z": -3.55, "max_z": -2.05},
		{"min_x": 1.18, "max_x": 3.15, "min_z": -0.75, "max_z": 0.75},
		{"min_x": -3.15, "max_x": -0.65, "min_z": 2.05, "max_z": 3.55},
	]
	var silk_mat := StandardMaterial3D.new()
	silk_mat.albedo_color = Color(0.96, 0.94, 1.0, 0.80)
	silk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for idx in range(safe_bays.size()):
		var bay: Dictionary = safe_bays[idx]
		var sp := AssetHelper.instantiate_glb("res://assets/models/props/jumping_spider.glb", Vector3(1.10, 1.10, 1.10))
		_apply_critter_look(sp, "PumpkinSpider", SPIDER_LOOKS, idx)
		var start_x := _rng.randf_range(bay["min_x"], bay["max_x"])
		var start_z := _rng.randf_range(bay["min_z"], bay["max_z"])
		sp.position = Vector3(start_x, 4.38, start_z)
		sp.rotation_degrees.z = 180.0
		add_child(sp)

		var thread := MeshInstance3D.new()
		var tcyl := CylinderMesh.new()
		tcyl.top_radius = 0.005
		tcyl.bottom_radius = 0.005
		tcyl.height = 1.0
		tcyl.material = silk_mat
		thread.mesh = tcyl
		thread.visible = false
		add_child(thread)

		# something to aim at, so Alice can show a spider which candy to fetch
		var hit := StaticBody3D.new()
		hit.name = "SpiderHit"
		var hs := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.30
		hs.shape = sph
		hit.add_child(hs)
		hit.set_meta("ceiling_spider", idx)
		hit.collision_layer = 1 << 9   # only the aim ray sees her; nobody bumps into her on her thread
		hit.collision_mask = 0
		sp.add_child(hit)
		var lbl_id := -1
		if _world_labels != null:
			lbl_id = _world_labels.register_label(sp, Vector3(0.0, 0.34, 0.0), "", 11, Color(0.92, 0.88, 1.0), 7.0, true)
			_world_labels.update_label(lbl_id, "", Color(-1, -1, -1), false)

		_spiders.append({
			"idx": idx,
			"node": sp,
			"assigned": -1,
			"label_id": lbl_id,
			"thread": thread,
			"bay": bay,
			"target": Vector2(_rng.randf_range(bay["min_x"], bay["max_x"]), _rng.randf_range(bay["min_z"], bay["max_z"])),
			"pause": _rng.randf_range(1.2, 3.0),
			"hop_t": 0.0,
			"speed": _rng.randf_range(0.75, 1.15),
			"motion": CritterMotion.new(sp, idx, _rng.randf() * TAU),
			"web_state": "roam", # "roam", "rappel_down", "hoist_up", "climb_back"
			"web_cd": _rng.randf_range(3.5, 8.5) + float(idx) * 2.5,
			"web_type": -1,
			"web_cids": [],
			"web_drop_pos": Vector3.ZERO,
		})


const DEFAULT_RAT_DROP_SPOTS: Array[Vector3] = [
	Vector3(-2.12, 0.02, -4.95), # Right in front of Left Candy Jar bookcase bay!
	Vector3( 0.00, 0.02, -4.95), # Right in front of Center Candy Jar bookcase bay!
	Vector3( 2.12, 0.02, -4.95), # Right in front of Right Candy Jar bookcase bay!
]


func _build_bedroom_rats() -> void:
	"""3 bedroom mouse-holes with cute interactive Rats!
	- Default drop-off spots sit right in front of the 3 North Candy Jar bookcase bays so piles are
	  super convenient to scoop straight into jars, and players can relocate any rat's drop spot!"""
	var hole_defs := [
		{
			"home": Vector3(-6.75, 0.0, -2.5),
			"hole_pos": Vector3(-7.195, 0.0, -2.5),
			"hole_rot_y": 90.0,
			"floor_entry": Vector3(-6.75, 0.0, -2.5),
			"pile": DEFAULT_RAT_DROP_SPOTS[0],
			"on_dresser": false,
		},
		{
			# Cheddar: mouse-hole behind dresser, stands inquisitively right ON TOP of the dresser (Y=0.85)!
			"home": Vector3(-6.44, 0.85, 3.10),
			"hole_pos": Vector3(-7.195, 0.0, 3.60),
			"hole_rot_y": 90.0,
			"floor_entry": Vector3(-5.78, 0.0, 3.10),
			"pile": DEFAULT_RAT_DROP_SPOTS[1],
			"on_dresser": true,
		},
		{
			"home": Vector3(6.75, 0.0, -2.8),
			"hole_pos": Vector3(7.195, 0.0, -2.8),
			"hole_rot_y": -90.0,
			"floor_entry": Vector3(6.75, 0.0, -2.8),
			"pile": DEFAULT_RAT_DROP_SPOTS[2],
			"on_dresser": false,
		},
	]

	_rats.clear()
	for i in range(hole_defs.size()):
		var hd: Dictionary = hole_defs[i]
		var hpos: Vector3 = hd["home"]
		var on_dresser: bool = bool(hd["on_dresser"])
		var saved_drop = GameState.get_rat_drop_spot(i)
		var drop_spot: Vector3 = saved_drop if saved_drop is Vector3 else hd["pile"]

		# Recessed arched Mouse-Hole flush into the wall (purely decorative, NEVER interactable!)
		var hole_node := Hallows.piece("entry_%d" % i)
		hole_node.name = "MouseHole_%s" % RAT_NAMES[i]
		hole_node.position = hd["hole_pos"]
		hole_node.rotation_degrees.y = float(hd["hole_rot_y"])
		Hallows.signboard(hole_node,RAT_NAMES[i].to_upper(),Vector3(0,.381,.072),.00103)
		add_child(hole_node)

		# Rat entity with clickable hitbox + cute bandana (shown when hired!) + happy hearts!
		var rat_body := StaticBody3D.new()
		rat_body.name = "BedroomRat_%s" % RAT_NAMES[i]
		rat_body.collision_layer = 4
		rat_body.position = hpos
		rat_body.set_meta("bedroom_rat", {"decor": self, "rat_idx": i})
		var rcol := CollisionShape3D.new()
		var rbox := BoxShape3D.new()
		rbox.size = Vector3(0.56, 0.44, 0.62)
		rcol.shape = rbox
		rcol.position = Vector3(0.0, 0.18, 0.0)
		rat_body.add_child(rcol)

		var rmesh := AssetHelper.instantiate_glb("res://assets/models/props/rat.glb", Vector3(1.16, 1.16, 1.16))
		_apply_critter_look(rmesh, "VampireRat", RAT_LOOKS, i)
		rat_body.add_child(rmesh)

		# Fitted over the cape. Each rat gets its own assignment color.
		var bandana := rmesh.find_child("HelperBandana", true, false) as MeshInstance3D
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = RAT_BANDANA_COLORS[i % RAT_BANDANA_COLORS.size()]
		bmat.emission_enabled = true
		bmat.emission = RAT_BANDANA_COLORS[i % RAT_BANDANA_COLORS.size()]
		bmat.emission_energy_multiplier = 0.45
		if bandana:
			# Assignment colors fully replace the imported surface materials.
			for surface in bandana.mesh.get_surface_count():
				bandana.set_surface_override_material(surface, null)
			bandana.material_override = bmat
			bandana.visible = false

		# Adorable miniature Halloween Pumpkin Trick-or-Treat Bucket (shown when Rat Pumpkin Buckets upgrade is owned!)
		var bucket_node := AssetHelper.instantiate_glb("res://assets/models/props/rat_pumpkin_bucket.glb", Vector3.ONE * 0.495)
		bucket_node.name = "RatPumpkinBucket"
		bucket_node.position = Vector3(0.0, 0.02, 0.25)
		bucket_node.rotation_degrees.x = -16.0 # Seat the handle between the fangs.
		bucket_node.visible = false
		rat_body.add_child(bucket_node)

		# Happy head-pat heart particles!
		var hearts := CritterMotion.pat_hearts()
		rat_body.add_child(hearts)

		add_child(rat_body)

		# Subtle Animated Spinning Dashed Ring Drop-Off Marker (floating softly above the ground — movable with [E]!)
		var pad_body := StaticBody3D.new()
		pad_body.name = "RatDropPad_%s" % RAT_NAMES[i]
		pad_body.collision_layer = 0 # Enabled to 4 when hired!
		pad_body.position = Vector3(drop_spot.x, 0.045, drop_spot.z)
		pad_body.visible = false
		pad_body.set_meta("rat_drop_pad", {"decor": self, "rat_idx": i})
		var pcol := CollisionShape3D.new()
		var pcyl := CylinderShape3D.new()
		pcyl.radius = 0.34
		pcyl.height = 0.06
		pcol.shape = pcyl
		pcol.position = Vector3(0.0, 0.0, 0.0)
		pad_body.add_child(pcol)

		var pad_ring := Node3D.new()
		pad_ring.name = "DashedSpinRing"
		var pad_col := RAT_BANDANA_COLORS[i % RAT_BANDANA_COLORS.size()]
		var dash_mat := StandardMaterial3D.new()
		dash_mat.albedo_color = Color(pad_col.r, pad_col.g, pad_col.b, 0.62)
		dash_mat.emission_enabled = true
		dash_mat.emission = pad_col
		dash_mat.emission_energy_multiplier = 0.65
		dash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var dash_count := 12
		var ring_r := 0.31
		for di in range(dash_count):
			var ang := (float(di) / float(dash_count)) * TAU
			var seg := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.088, 0.008, 0.016)
			bm.material = dash_mat
			seg.mesh = bm
			seg.position = Vector3(cos(ang) * ring_r, 0.0, sin(ang) * ring_r)
			seg.rotation.y = -ang + PI * 0.5
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pad_ring.add_child(seg)
		pad_body.add_child(pad_ring)
		add_child(pad_body)

		var pad_lbl_id := -1
		if _world_labels != null:
			pad_lbl_id = _world_labels.register_label(pad_body, Vector3(0.0, 0.24, 0.0), "", 11, pad_col.lightened(0.25), 5.8, true)

		var lbl_id := -1
		if _world_labels != null:
			var init_txt := "%s (On the Dresser!)" % RAT_NAMES[i] if on_dresser else "%s (Mouse-Hole Rat)" % RAT_NAMES[i]
			lbl_id = _world_labels.register_label(rat_body, Vector3(0.0, 0.38, 0.0), init_txt, 12, Color(1.0, 0.68, 0.86), 6.8, true)

		_rats.append({
			"idx": i,
			"name": RAT_NAMES[i],
			"node": rat_body,
			"motion": CritterMotion.new(rmesh, i),
			"watching": false,
			"bandana": bandana,
			"bucket_node": bucket_node,
			"hearts": hearts,
			"label_id": lbl_id,
			"pad_node": pad_body,
			"pad_ring": pad_ring,
			"pad_dash_mat": dash_mat,
			"pad_label_id": pad_lbl_id,
			"home": hpos,
			"floor_entry": hd["floor_entry"],
			"on_dresser": on_dresser,
			"pile_pos": drop_spot,
			"hired": false,
			"target_type": -1,
			"state": "peeking",
			"timer": _rng.randf_range(10.0, 22.0) if not on_dresser else _rng.randf_range(26.0, 44.0),
			"target": Vector3.ZERO,
			"carried_cids": [],
			"drop_pos": Vector3.ZERO,
			"hop": 0.0,
			"hop_progress": 0.0,
			"hop_from": hpos,
			"hop_to": hpos,
			"hop_next_state": "peeking",
			"look_t": _rng.randf() * TAU,
		})


func get_active_hired_rat_count() -> int:
	var n := 0
	for r in _rats:
		if r["hired"]:
			n += 1
	return n


func has_open_rat_slot() -> bool:
	return get_active_hired_rat_count() < GameState.get_helper_rat_count()


func sync_hired_rats_from_state() -> void:
	"""Strictly syncs hired rats from GameState.hired_rat_indices & toggles Rat Pumpkin Buckets!"""
	var allowed := GameState.get_helper_rat_count()

	# First activate specifically saved hired rats (up to allowed cap)
	for r_idx in GameState.hired_rat_indices:
		if get_active_hired_rat_count() >= allowed:
			break
		if r_idx >= 0 and r_idx < _rats.size() and not _rats[r_idx]["hired"]:
			_activate_helper_rat(_rats[r_idx], false)

	var show_buckets := GameState.has_rat_buckets()
	# Refresh every rat's floating label & pumpkin bucket visibility!
	for r in _rats:
		var bnode: Node3D = r.get("bucket_node")
		if bnode:
			bnode.visible = bool(r["hired"]) and show_buckets
		_update_rat_label(r)


func is_rat_hired(rat_idx: int) -> bool:
	if rat_idx < 0 or rat_idx >= _rats.size():
		return false
	return bool(_rats[rat_idx]["hired"])


func get_rat_name(rat_idx: int) -> String:
	if rat_idx < 0 or rat_idx >= _rats.size():
		return "Rat"
	return str(_rats[rat_idx]["name"])


func get_rat_status_text(rat_idx: int) -> String:
	if rat_idx < 0 or rat_idx >= _rats.size():
		return ""
	var r: Dictionary = _rats[rat_idx]
	if r["hired"]:
		var t_idx: int = int(r["target_type"])
		if t_idx >= 0:
			var cname: String = CandyCatalog.get_by_index(t_idx).get("name", "Candy")
			return "Helper %s (Sorting %s)" % [r["name"], cname]
		return "Helper %s" % r["name"]

	var allowed := GameState.get_helper_rat_count()
	var active := get_active_hired_rat_count()
	if active < allowed:
		return "%s — Pat to Recruit (%d/%d)" % [r["name"], active, allowed]
	if allowed == 0:
		var cost := GameState.get_upgrade_cost("helper_rats")
		return "%s — Hire (%d Sugar Cubes)" % [r["name"], cost]
	var next_cost := GameState.get_upgrade_cost("helper_rats")
	if next_cost > 0:
		return "%s (Crew %d/%d • [T] Unlock Slot %d)" % [r["name"], active, allowed, allowed + 1]
	return "%s (Bedroom Rat)" % r["name"]


func assign_rat_candy_type(rat_idx: int, candy_type_idx: int) -> String:
	"""Assigns a hired Helper Rat to sort a specific candy variety requested by the player!"""
	if rat_idx < 0 or rat_idx >= _rats.size() or candy_type_idx < 0:
		return ""
	var r: Dictionary = _rats[rat_idx]
	if not r["hired"]:
		return ""
	# Release any non-matching candy the rat was currently carrying
	var kept: Array = []
	for cid in r["carried_cids"]:
		if _candy_mgr.c_type[cid] == candy_type_idx:
			kept.append(cid)
		else:
			_candy_mgr.rat_release_candy(cid, (r["node"] as Node3D).position)
	r["carried_cids"] = kept
	r["target_type"] = candy_type_idx
	_choose_clean_pile_spot_for_rat(r)
	if r["state"] != "hopping":
		r["state"] = "inspecting"
		r["timer"] = 0.65
	# Tint rat's cute bandana collar to match its newly assigned candy!
	var info := CandyCatalog.get_by_index(candy_type_idx)
	var bnode: MeshInstance3D = r["bandana"]
	if bnode and bnode.material_override is StandardMaterial3D:
		var bmat := bnode.material_override as StandardMaterial3D
		var ccol: Color = info.get("color", Color(1.0, 0.25, 0.65))
		bmat.albedo_color = ccol
		bmat.emission = ccol
	_play_rat_pat_effect(r)
	_update_rat_label(r)
	return str(info.get("name", "Candy"))


func interact_with_rat(rat_idx: int, held_candy_type: int = -1) -> Dictionary:
	"""Called when player presses [E] on a rat or its mouse-hole!
	- Already hired + player holding candy -> assigns THIS rat to sort that exact candy type!
	- Already hired + empty hands -> affectionate head pat & heart burst!
	- Open Helper Rat slot available (active < allowed) -> recruits THIS exact rat on head-pat!
	- allowed == 0 (first rat!) -> pays 80 Sugar Cubes to unlock Lv.1 & recruits ONLY THIS rat!
	- Crew full (active >= allowed, allowed >= 1) -> affectionate pat ONLY; tells player to unlock
	  another Helper Rat slot on [T]!"""
	if rat_idx < 0 or rat_idx >= _rats.size():
		return {"action": "none"}
	var r: Dictionary = _rats[rat_idx]
	if r["hired"]:
		if held_candy_type >= 0:
			var cname := assign_rat_candy_type(rat_idx, held_candy_type)
			return {"action": "assigned", "name": r["name"], "candy_name": cname, "type_idx": held_candy_type}
		_play_rat_pat_effect(r)
		rat_patted.emit(r["name"])
		return {"action": "patted", "name": r["name"]}

	var allowed := GameState.get_helper_rat_count()
	var active := get_active_hired_rat_count()

	# Case 1: Player already unlocked a slot (e.g. via 555-SORT phone) -> recruit THIS rat!
	if active < allowed:
		GameState.register_hired_rat_index(rat_idx)
		_activate_helper_rat(r, true)
		if held_candy_type >= 0:
			assign_rat_candy_type(rat_idx, held_candy_type)
		rat_hired.emit(rat_idx, r["name"])
		for other in _rats:
			_update_rat_label(other)
		return {"action": "hired", "name": r["name"], "cost": 0}

	# Case 2: First rat ever (allowed == 0) -> pay 80 Sugar Cubes & pat right here to unlock Lv.1 and hire ONLY this rat!
	if allowed == 0:
		var cost := GameState.get_upgrade_cost("helper_rats")
		if not GameState.can_buy_upgrade("helper_rats"):
			return {"action": "need_coins", "name": r["name"], "cost": cost}
		if not GameState.hired_rat_indices.has(rat_idx):
			GameState.hired_rat_indices.append(rat_idx)
		if GameState.buy_upgrade("helper_rats"):
			if not r["hired"]:
				_activate_helper_rat(r, true)
			else:
				_play_rat_pat_effect(r)
			if held_candy_type >= 0:
				assign_rat_candy_type(rat_idx, held_candy_type)
			rat_hired.emit(rat_idx, r["name"])
			for other in _rats:
				_update_rat_label(other)
			return {"action": "hired", "name": r["name"], "cost": cost}
		return {"action": "none"}

	# Case 3: Crew is already at its unlocked limit (e.g., 1/1 or 2/2) -> cute pat ONLY, require upgrade!
	_play_rat_pat_effect(r)
	rat_patted.emit(r["name"])
	return {
		"action": "crew_full",
		"name": r["name"],
		"active": active,
		"allowed": allowed,
		"next_cost": GameState.get_upgrade_cost("helper_rats"),
	}


func _tint_rat_drop_pad(r: Dictionary, col: Color) -> void:
	var dm: StandardMaterial3D = r.get("pad_dash_mat")
	if dm:
		dm.albedo_color = Color(col.r, col.g, col.b, 0.62)
		dm.emission = col


func get_rat_drop_spot(rat_idx: int) -> Vector3:
	if rat_idx < 0 or rat_idx >= _rats.size():
		return Vector3(0.0, 0.02, -4.95)
	return Vector3(_rats[rat_idx]["pile_pos"])


func set_rat_drop_spot(rat_idx: int, new_pos: Vector3) -> void:
	if rat_idx < 0 or rat_idx >= _rats.size():
		return
	var r: Dictionary = _rats[rat_idx]
	var clamped := Vector3(clampf(new_pos.x, -5.6, 5.6), 0.02, clampf(new_pos.z, -5.15, 4.95))
	r["pile_pos"] = clamped
	var pad: StaticBody3D = r.get("pad_node")
	if pad:
		pad.position = Vector3(clamped.x, 0.045, clamped.z)
	GameState.set_rat_drop_spot(rat_idx, clamped)
	_update_rat_label(r)
	SoundManager.play_sfx("candy_drop", 1.18, -5.0)


func reset_rat_drop_spot(rat_idx: int) -> Vector3:
	if rat_idx < 0 or rat_idx >= _rats.size():
		return Vector3(0.0, 0.02, -4.95)
	var def_pos := DEFAULT_RAT_DROP_SPOTS[rat_idx % DEFAULT_RAT_DROP_SPOTS.size()]
	var r: Dictionary = _rats[rat_idx]
	r["pile_pos"] = def_pos
	var pad: StaticBody3D = r.get("pad_node")
	if pad:
		pad.position = Vector3(def_pos.x, 0.045, def_pos.z)
	GameState.clear_rat_drop_spot(rat_idx)
	_update_rat_label(r)
	SoundManager.play_sfx("candy_drop", 1.05, -5.0)
	return def_pos


func _activate_helper_rat(r: Dictionary, with_pat: bool) -> void:
	# Release any mischievously carried candy first
	for cid in r["carried_cids"]:
		_candy_mgr.rat_release_candy(cid, (r["node"] as Node3D).position)
	(r["carried_cids"] as Array).clear()

	r["hired"] = true
	if r["bandana"]:
		(r["bandana"] as MeshInstance3D).visible = true
	var bnode: Node3D = r.get("bucket_node")
	if bnode:
		bnode.visible = GameState.has_rat_buckets()
	var pad: StaticBody3D = r.get("pad_node")
	if pad:
		pad.visible = true
		pad.collision_layer = 4
	var node: Node3D = r["node"]
	node.visible = true
	node.rotation.x = 0.0
	node.rotation.z = 0.0
	_pick_new_type_for_rat(r)
	GameState.check_progress_badges()

	# If Cheddar is standing on top of the dresser, let him joyfully hop down to the floor first!
	if bool(r["on_dresser"]) and node.position.y > 0.25:
		_start_rat_hop(r, node.position, r["floor_entry"], "inspecting")
		r["timer"] = 1.25
	else:
		r["state"] = "inspecting"
		r["timer"] = 1.65

	if with_pat:
		_play_rat_pat_effect(r)
	_update_rat_label(r)


func _start_rat_hop(r: Dictionary, from_pos: Vector3, to_pos: Vector3, next_state: String) -> void:
	r["state"] = "hopping"
	r["hop_progress"] = 0.0
	r["hop_from"] = from_pos
	r["hop_to"] = to_pos
	r["hop_next_state"] = next_state


func _play_rat_pat_effect(r: Dictionary) -> void:
	r["motion"].pat()
	var hearts: CPUParticles3D = r["hearts"]
	hearts.restart()
	hearts.emitting = true
	SoundManager.play_sfx("rat_pat", randf_range(0.95, 1.08), -1.0)


func _choose_clean_pile_spot_for_rat(r: Dictionary) -> void:
	"""Respects the rat's set Drop-Off Spot (defaults right in front of the Candy Jar shelves,
	or wherever the player placed it!) and keeps its animated dashed floor ring synced."""
	var pad: StaticBody3D = r.get("pad_node")
	var pile_p: Vector3 = r["pile_pos"]
	if pad:
		pad.position = Vector3(pile_p.x, 0.045, pile_p.z)
	var t_idx: int = int(r["target_type"])
	if t_idx >= 0:
		var ccol: Color = CandyCatalog.get_by_index(t_idx).get("color", RAT_BANDANA_COLORS[int(r["idx"]) % RAT_BANDANA_COLORS.size()])
		_tint_rat_drop_pad(r, ccol)


func _pick_new_type_for_rat(r: Dictionary) -> void:
	var taken: Array[int] = []
	for other in _rats:
		if other["idx"] != r["idx"] and other["hired"] and int(other["target_type"]) >= 0:
			taken.append(int(other["target_type"]))
	r["target_type"] = _candy_mgr.get_best_rat_target_type(taken)
	_choose_clean_pile_spot_for_rat(r)
	_update_rat_label(r)


func _update_rat_label(r: Dictionary) -> void:
	if _world_labels == null or int(r["label_id"]) < 0:
		return
	var pad_lbl_id: int = int(r.get("pad_label_id", -1))
	if r["hired"]:
		var t_idx: int = int(r["target_type"])
		var cname: String = CandyCatalog.get_by_index(t_idx).get("name", "Candy") if t_idx >= 0 else "Candies"
		_world_labels.update_label(r["label_id"], "★ Helper %s ★\nSorting %s" % [r["name"], cname], Color(0.36, 0.82, 0.64), true)
		if pad_lbl_id >= 0:
			var ccol: Color = CandyCatalog.get_by_index(t_idx).get("color", Color(1.0, 0.85, 0.45)).lightened(0.18) if t_idx >= 0 else Color(1.0, 0.85, 0.45)
			_world_labels.update_label(pad_lbl_id, "▼ %s's Drop Spot (%s)\n[E] Move • [F] Reset" % [r["name"], cname], ccol, true)
	else:
		if pad_lbl_id >= 0:
			_world_labels.update_label(pad_lbl_id, "", Color.WHITE, false)
		var allowed := GameState.get_helper_rat_count()
		var active := get_active_hired_rat_count()
		if active < allowed:
			_world_labels.update_label(r["label_id"], "♥ %s ♥\n[E] Pat Head to Recruit!" % r["name"], Color(0.36, 0.84, 0.64), true)
		elif allowed == 0:
			var cost := GameState.get_upgrade_cost("helper_rats")
			_world_labels.update_label(r["label_id"], "%s\n[E] Pay %d★ & Pat to Hire!" % [r["name"], cost], Color(1.0, 0.56, 0.76), true)
		else:
			_world_labels.update_label(r["label_id"], "%s (Crew %d/%d)\n[E] Pat • Upgrade on 555-SORT!" % [r["name"], active, allowed], Color(0.76, 0.60, 0.96), true)


func _process(delta: float) -> void:
	_update_crt_flicker(delta)
	_update_frankenstein(delta)
	_update_spiders(delta)
	for s in _spiders:
		s["motion"].spider(delta, s)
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
		_frank_root.rotation.y = sin(_frank_active_t * 11.0) * 0.34
		_frank_root.rotation.z = sin(_frank_active_t * 16.0) * 0.08
		_frank_root.position.y = absf(sin(_frank_active_t * 14.0)) * 0.04
		_frank_light.light_energy = 2.6 + sin(_frank_active_t * 28.0) * 1.0
	else:
		var twitch := sin(_frank_idle_t * 1.3) * 0.05
		_frank_root.rotation.y = lerpf(_frank_root.rotation.y, twitch, clampf(delta * 6.0, 0.0, 1.0))
		_frank_root.rotation.z = lerpf(_frank_root.rotation.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_frank_root.position.y = 0.0
		_frank_light.light_energy = 1.45 + 0.25 * sin(_frank_idle_t * 2.2)


## Tells one ceiling spider which candy to web up (-1 = she picks the biggest pile herself).
func assign_spider_candy_type(spider_idx: int, candy_type_idx: int) -> String:
	if spider_idx < 0 or spider_idx >= _spiders.size():
		return ""
	var s: Dictionary = _spiders[spider_idx]
	s["assigned"] = candy_type_idx
	var lid: int = int(s.get("label_id", -1))
	if candy_type_idx < 0:
		if _world_labels != null and lid >= 0:
			_world_labels.update_label(lid, "", Color(-1, -1, -1), false)
		return ""
	var info := CandyCatalog.get_by_index(candy_type_idx)
	if _world_labels != null and lid >= 0:
		_world_labels.update_label(lid, "🕷 Webbing %s" % str(info.get("name", "Candy")), (info.get("color", Color.WHITE) as Color).lightened(0.25), true)
	# don't make her wait out a long rest before going for it
	if str(s.get("web_state", "roam")) == "roam":
		s["web_cd"] = minf(float(s.get("web_cd", 2.0)), 1.5)
	return str(info.get("name", "Candy"))


func get_spider_assigned_type(spider_idx: int) -> int:
	if spider_idx < 0 or spider_idx >= _spiders.size():
		return -1
	return int(_spiders[spider_idx].get("assigned", -1))


func _update_spider_thread(thread: MeshInstance3D, spider_pos: Vector3) -> void:
	if thread == null:
		return
	var h := maxf(0.02, 4.38 - spider_pos.y)
	thread.visible = h > 0.08
	thread.position = Vector3(spider_pos.x, spider_pos.y + h * 0.5, spider_pos.z)
	thread.scale = Vector3(1.0, h, 1.0)


func spawn_spider_web_bundle(hang_pos: Vector3, type_idx: int, cids: Array) -> Dictionary:
	"""Creates an interactive hanging silk-web candy bundle suspended from the ceiling for easy scooping!"""
	var info := CandyCatalog.get_by_index(type_idx)
	var col: Color = info.get("color", Color(1.0, 0.72, 0.92))

	var body := StaticBody3D.new()
	body.name = "SpiderWebBundle_%d" % _web_bundles.size()
	body.collision_layer = 4
	body.position = hang_pos
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.34
	cs.shape = sph
	body.add_child(cs)

	# Glowing translucent silk cocoon wrapping the candy bunch!
	var cocoon := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.21
	cm.radial_segments = 14
	cm.rings = 10
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.96, 0.93, 1.0, 0.34)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = col.lightened(0.35)
	cmat.emission_energy_multiplier = 0.38
	cmat.roughness = 0.85
	cm.material = cmat
	cocoon.mesh = cm
	cocoon.scale = Vector3(1.0, 1.18, 1.0)
	body.add_child(cocoon)

	# Long white silk thread suspending the bundle straight down from the ceiling!
	var h := maxf(0.5, 4.38 - hang_pos.y)
	var line := MeshInstance3D.new()
	var lcyl := CylinderMesh.new()
	lcyl.top_radius = 0.0055
	lcyl.bottom_radius = 0.0055
	lcyl.height = h
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.96, 0.95, 1.0, 0.85)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lcyl.material = lmat
	line.mesh = lcyl
	line.position = Vector3(0.0, h * 0.5, 0.0)
	body.add_child(line)

	add_child(body)

	var lbl_id := -1
	if _world_labels != null:
		lbl_id = _world_labels.register_label(
			body,
			Vector3(0.0, 0.34, 0.0),
			"🕷 Web Bundle: %d× %s\n[LMB / R / E] Scoop!" % [cids.size(), str(info.get("name", "Candy"))],
			12,
			col.lightened(0.28),
			7.5,
			true
		)

	var bundle := {
		"node": body,
		"type_idx": type_idx,
		"cids": cids.duplicate(),
		"label_id": lbl_id,
		"base_pos": hang_pos,
		"sway_t": _rng.randf() * TAU,
	}
	body.set_meta("spider_web_bundle", bundle)
	_web_bundles.append(bundle)
	return bundle


func collect_spider_web_bundle(bundle: Dictionary) -> int:
	if not _candy_mgr or not _web_bundles.has(bundle):
		return 0
	var cids: Array = bundle["cids"]
	var t_idx: int = int(bundle["type_idx"])
	var res := _candy_mgr.scoop_spider_bundle_cids(cids, t_idx)
	if res > 0:
		var lbl_id: int = int(bundle.get("label_id", -1))
		if _world_labels != null and lbl_id >= 0:
			_world_labels.update_label(lbl_id, "", Color.WHITE, false)
		var bnode: Node3D = bundle.get("node")
		if bnode != null and is_instance_valid(bnode):
			bnode.queue_free()
		_web_bundles.erase(bundle)
	return res


func get_active_web_bundle_count() -> int:
	return _web_bundles.size()


func _update_spiders(delta: float) -> void:
	# Gently sway any hanging candy web bundles and keep their candies nestled inside!
	for b in _web_bundles:
		b["sway_t"] = float(b["sway_t"]) + delta * 1.9
		var st: float = float(b["sway_t"])
		var bnode: Node3D = b["node"]
		var base_p: Vector3 = b["base_pos"]
		if bnode and is_instance_valid(bnode):
			bnode.position = base_p + Vector3(sin(st) * 0.045, cos(st * 1.4) * 0.025, cos(st * 0.8) * 0.035)
			var cids: Array = b["cids"]
			for ci in range(cids.size()):
				var a := float(ci) * TAU / float(maxi(1, cids.size())) + st * 0.4
				var off := Vector3(cos(a) * 0.075, (float(ci % 3) - 1.0) * 0.055, sin(a) * 0.075)
				_candy_mgr.rat_carry_update(int(cids[ci]), bnode.global_position + off, a)

	var bundle_cap := GameState.get_spider_bundle_size()
	for s in _spiders:
		var node: Node3D = s["node"]
		var thread: MeshInstance3D = s["thread"]
		var bay: Dictionary = s["bay"]

		var wstate: String = str(s.get("web_state", "roam"))
		if wstate == "rappel_down":
			node.position.y = move_toward(node.position.y, 0.42, delta * 2.1)
			node.rotation_degrees.z = lerpf(node.rotation_degrees.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
			_update_spider_thread(thread, node.position)
			if node.position.y <= 0.45:
				var grabbed: Array = []
				var t_idx: int = int(s["web_type"])
				if _candy_mgr and t_idx >= 0:
					for _k in range(bundle_cap):
						var cid := _candy_mgr.find_loose_candy_of_type(t_idx, Vector3(999, 0, 999), 0.0)
						if cid < 0:
							break
						if _candy_mgr.rat_grab_candy(cid):
							grabbed.append(cid)
				if grabbed.size() >= 2:
					s["web_cids"] = grabbed
					s["web_state"] = "hoist_up"
				else:
					for gcid in grabbed:
						_candy_mgr.rat_release_candy(int(gcid), Vector3(node.position.x, 0.06, node.position.z))
					s["web_cids"] = []
					s["web_state"] = "climb_back"
			continue
		elif wstate == "hoist_up":
			node.position.y = move_toward(node.position.y, 1.72, delta * 1.9)
			_update_spider_thread(thread, node.position)
			var wcids: Array = s["web_cids"]
			for ci in range(wcids.size()):
				var a := float(ci) * TAU / float(maxi(1, wcids.size()))
				_candy_mgr.rat_carry_update(int(wcids[ci]), node.global_position + Vector3(cos(a) * 0.07, -0.14, sin(a) * 0.07), a)
			if node.position.y >= 1.68:
				spawn_spider_web_bundle(Vector3(node.position.x, 1.62, node.position.z), int(s["web_type"]), wcids)
				s["web_cids"] = []
				s["web_state"] = "climb_back"
			continue
		elif wstate == "climb_back":
			node.position.y = move_toward(node.position.y, 4.38, delta * 2.8)
			node.rotation_degrees.z = lerpf(node.rotation_degrees.z, 180.0, clampf(delta * 8.0, 0.0, 1.0))
			_update_spider_thread(thread, node.position)
			if node.position.y >= 4.36:
				node.position.y = 4.38
				node.rotation_degrees.z = 180.0
				thread.visible = false
				s["web_state"] = "roam"
				s["web_cd"] = _rng.randf_range(9.0, 16.0)
			continue

		# Check if Web-Sorting Spiders upgrade is active & there's room for another hanging bundle!
		if bundle_cap > 0 and _candy_mgr != null and _web_bundles.size() < 4:
			s["web_cd"] = float(s.get("web_cd", 6.0)) - delta
			if float(s["web_cd"]) <= 0.0:
				var pick_t := _candy_mgr.get_best_rat_target_type([])
				var want: int = int(s.get("assigned", -1))
				if want >= 0:
					if _candy_mgr.get_loose_count_for_type(want) <= 0:
						# all of that candy is picked up: back to choosing for herself
						assign_spider_candy_type(int(s["idx"]), -1)
					else:
						pick_t = want
				if pick_t >= 0 and _candy_mgr.get_loose_count_for_type(pick_t) >= 2:
					s["web_type"] = pick_t
					s["web_state"] = "rappel_down"
					continue
				else:
					s["web_cd"] = 4.0

		if s["pause"] > 0.0:
			s["pause"] -= delta
			node.position.y = 4.38
			continue
		var tgt: Vector2 = s["target"]
		var cur := Vector2(node.position.x, node.position.z)
		var diff := tgt - cur
		if diff.length() < 0.12:
			s["pause"] = _rng.randf_range(2.2, 4.8)
			s["target"] = Vector2(
				_rng.randf_range(bay["min_x"], bay["max_x"]),
				_rng.randf_range(bay["min_z"], bay["max_z"])
			)
			s["hop_t"] = 0.0
			node.position.y = 4.38
		else:
			var dir := diff.normalized()
			var step := dir * float(s["speed"]) * delta
			node.position.x = clampf(node.position.x + step.x, bay["min_x"], bay["max_x"])
			node.position.z = clampf(node.position.z + step.y, bay["min_z"], bay["max_z"])
			s["hop_t"] += delta * 11.0
			node.position.y = 4.38 - absf(sin(s["hop_t"])) * 0.05
			var target_yaw := atan2(dir.x, dir.y)
			node.rotation.y = lerp_angle(node.rotation.y, target_yaw, clampf(delta * 8.0, 0.0, 1.0))


func _update_rats(delta: float) -> void:
	if not _candy_mgr:
		return
	for r in _rats:
		var pring: Node3D = r.get("pad_ring")
		var pnode: Node3D = r.get("pad_node")
		if pring and pnode and pnode.visible:
			pring.rotation.y += delta * 0.85
		if r["state"] == "hopping":
			_step_rat_hop(r, delta)
		elif r["hired"]:
			_step_helper_rat(r, delta)
		else:
			_step_wild_rat(r, delta)
		var motion: CritterMotion = r["motion"]
		motion.rat(delta, r, r["state"] == "peeking" and r["watching"])
		if not r["carried_cids"].is_empty():
			_pose_carried_candy(r, motion.mouth())


func _pose_carried_candy(r: Dictionary, grip: Vector3) -> void:
	# Follow the animated grip even while a helper is fetching a second piece.
	var node: Node3D = r["node"]
	var bucket: Node3D = r["bucket_node"]
	var carried: Array = r["carried_cids"]
	for ci in carried.size():
		var pos: Vector3
		if bucket.visible:
			var angle := float(ci) * TAU / 5.0
			pos = bucket.to_global(Vector3(cos(angle) * 0.053, 0.17 + ci * 0.036, sin(angle) * 0.053))
		else:
			pos = node.to_global(grip + Vector3(0, -0.038 + ci * 0.045, 0.024))
		_candy_mgr.rat_carry_update(carried[ci], pos, node.rotation.y)


func _step_rat_hop(r: Dictionary, delta: float) -> void:
	"""Smooth cute parabolic hop down from or back up onto the wooden dresser!"""
	var node: Node3D = r["node"]
	r["hop_progress"] = minf(1.0, float(r["hop_progress"]) + delta * 2.4)
	var t: float = float(r["hop_progress"])
	var from_p: Vector3 = r["hop_from"]
	var to_p: Vector3 = r["hop_to"]
	var pos := from_p.lerp(to_p, t)
	pos.y += sin(t * PI) * 0.34
	node.position = pos
	var flat_dir := Vector2(to_p.x - from_p.x, to_p.z - from_p.z)
	if flat_dir.length_squared() > 0.0001:
		node.rotation.y = lerp_angle(node.rotation.y, atan2(flat_dir.x, flat_dir.y), clampf(delta * 14.0, 0.0, 1.0))
	node.rotation.x = lerpf(node.rotation.x, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	node.rotation.z = lerpf(node.rotation.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	if t >= 1.0:
		node.position = to_p
		r["state"] = str(r["hop_next_state"])


func _step_helper_rat(r: Dictionary, delta: float) -> void:
	"""Hired Helper Rat! Looks around at the candies, fetches matching candies, and stacks them
	into a neat PURE same-type floor pile — retreating back to its mouse-hole whenever the pile
	is full or finished so it NEVER blocks the player from scooping!"""
	var node: Node3D = r["node"]
	var spd := 2.4 * GameState.get_rat_speed_mult()
	var carry_cap := GameState.get_rat_carry_capacity()
	var on_dresser: bool = bool(r["on_dresser"])

	match r["state"]:
		"inspecting":
			# Adorable head-looking around at the candy piles before running off to sort!
			r["timer"] -= delta
			node.rotation.y += sin(r["timer"] * 5.2) * delta * 2.2
			node.position.y = 0.0
			if r["timer"] <= 0.0:
				var t_idx: int = int(r["target_type"])
				if t_idx < 0 or _candy_mgr.get_loose_count_for_type(t_idx) <= 0:
					_pick_new_type_for_rat(r)
					t_idx = int(r["target_type"])
				if t_idx < 0:
					r["state"] = "helper_retreat"
					return
				_choose_clean_pile_spot_for_rat(r)
				# If our neat floor pile is already full (>= scoop cap), retreat back to our mouse-hole so we never block it!
				var pile_info := _candy_mgr.inspect_floor_pile(r["pile_pos"])
				if pile_info["valid"] and int(pile_info["type_idx"]) == t_idx and int(pile_info["count"]) >= GameState.get_hand_scoop_capacity():
					r["state"] = "helper_retreat"
					return
				var cid := _candy_mgr.find_loose_candy_of_type(t_idx, r["pile_pos"], 0.85)
				if cid < 0:
					_pick_new_type_for_rat(r)
					t_idx = int(r["target_type"])
					if t_idx < 0 or _candy_mgr.find_loose_candy_of_type(t_idx, r["pile_pos"], 0.85) < 0:
						r["state"] = "helper_retreat"
						return
					r["timer"] = 0.8
					return
				r["target_cid"] = cid
				r["state"] = "helper_fetch"

		"helper_retreat":
			# Scurry back to our mouse-hole (or dresser perch) so the completed pile stays 100% clear!
			var return_target: Vector3 = r["floor_entry"] if on_dresser else r["home"]
			if _move_rat_toward(r, return_target, spd * 1.15, delta):
				r["timer"] = 1.6
				if on_dresser:
					_start_rat_hop(r, node.position, r["home"], "helper_resting")
				else:
					r["state"] = "helper_resting"

		"helper_resting":
			# Chill near our mouse-hole / dresser watching the room; jump right back to work once the pile is scooped!
			r["look_t"] = float(r["look_t"]) + delta
			var lt: float = float(r["look_t"])
			var home_p: Vector3 = r["home"]
			var default_yaw := PI * 0.5 if home_p.x < 0.0 else -PI * 0.5
			node.position = home_p
			node.rotation.y = lerp_angle(node.rotation.y, default_yaw + sin(lt * 1.6) * 0.30, clampf(delta * 4.5, 0.0, 1.0))
			node.rotation.x = lerpf(node.rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
			node.rotation.z = lerpf(node.rotation.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
			r["timer"] -= delta
			if r["timer"] <= 0.0:
				r["timer"] = 1.6
				var t_idx: int = int(r["target_type"])
				if t_idx < 0 or _candy_mgr.get_loose_count_for_type(t_idx) <= 0:
					_pick_new_type_for_rat(r)
					t_idx = int(r["target_type"])
				if t_idx < 0:
					return
				var pile_info := _candy_mgr.inspect_floor_pile(r["pile_pos"])
				var pile_full: bool = (pile_info["valid"] and int(pile_info["type_idx"]) == t_idx and int(pile_info["count"]) >= GameState.get_hand_scoop_capacity())
				if not pile_full and _candy_mgr.find_loose_candy_of_type(t_idx, r["pile_pos"], 0.85) >= 0:
					if on_dresser and node.position.y > 0.25:
						_start_rat_hop(r, node.position, r["floor_entry"], "inspecting")
						r["timer"] = 0.25
					else:
						r["state"] = "inspecting"
						r["timer"] = 0.25

		"helper_fetch":
			var cid: int = int(r.get("target_cid", -1))
			if cid < 0 or _candy_mgr.c_state[cid] != CandyManager.State.LOOSE:
				r["state"] = "inspecting"
				r["timer"] = 0.5
				return
			var tgt := _candy_mgr.c_pos[cid]
			if _move_rat_toward(r, tgt, spd, delta):
				if _candy_mgr.rat_grab_candy(cid):
					(r["carried_cids"] as Array).append(cid)
					SoundManager.play_sfx("rat_squeak", randf_range(1.05, 1.25), -11.0)
				# If upgraded with Cheese-Powered Rats, grab another nearby matching candy before heading back!
				if (r["carried_cids"] as Array).size() < carry_cap:
					var next_cid := _candy_mgr.find_loose_candy_of_type(int(r["target_type"]), r["pile_pos"], 0.85)
					if next_cid >= 0:
						r["target_cid"] = next_cid
						return
				_choose_clean_pile_spot_for_rat(r)
				r["state"] = "helper_deliver"

		"helper_deliver":
			var pile_p: Vector3 = r["pile_pos"]
			# Re-verify purity right before delivery in case a foreign candy rolled nearby!
			if _candy_mgr.has_foreign_candy_near(pile_p, int(r["target_type"]), GameState.get_pile_radius() + 0.35):
				_choose_clean_pile_spot_for_rat(r)
				pile_p = r["pile_pos"]
			var reached := _move_rat_toward(r, pile_p, spd * (1.05 if GameState.has_rat_buckets() else 0.92), delta)
			var carried: Array = r["carried_cids"]
			var has_bkt := GameState.has_rat_buckets()
			if reached:
				for ci in range(carried.size()):
					var ang := _rng.randf() * TAU
					var rad := _rng.randf_range(0.015, 0.085)
					var dp := pile_p + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
					_candy_mgr.rat_release_candy(carried[ci], dp)
				carried.clear()
				SoundManager.play_sfx("candy_drop", randf_range(1.05, 1.25), -9.0)
				r["state"] = "inspecting"
				r["timer"] = _rng.randf_range(0.20, 0.42) if has_bkt else _rng.randf_range(0.45, 0.95)


func _step_wild_rat(r: Dictionary, delta: float) -> void:
	"""Unhired bedroom rat:
	- Cheddar stands on top of the wooden dresser looking inquisitively right at the player with cute head-tilts!
	- Floor rats peek curiously out of their mouse-holes and occasionally dart out to relocate a loose candy!"""
	var node: Node3D = r["node"]
	var on_dresser: bool = bool(r["on_dresser"])
	match r["state"]:
		"peeking":
			node.visible = true
			r["look_t"] = float(r["look_t"]) + delta
			var lt: float = float(r["look_t"])
			var home_p: Vector3 = r["home"]

			node.position = home_p
			var default_yaw := PI * 0.5 if home_p.x < 0.0 else -PI * 0.5
			var looking_at_player := false
			if _player_node != null and is_instance_valid(_player_node):
				var to_p := _player_node.global_position - node.global_position
				var flat_dist := Vector2(to_p.x, to_p.z).length()
				if on_dresser or flat_dist < 5.5:
					looking_at_player = true
					var target_yaw := atan2(to_p.x, to_p.z)
					node.rotation.y = lerp_angle(node.rotation.y, target_yaw, clampf(delta * 5.2, 0.0, 1.0))
			r["watching"] = looking_at_player
			if not looking_at_player:
				node.rotation.y = lerp_angle(node.rotation.y, default_yaw + sin(lt * 1.8) * 0.28, clampf(delta * 4.0, 0.0, 1.0))
				node.rotation.z = lerpf(node.rotation.z, 0.0, clampf(delta * 5.0, 0.0, 1.0))
				node.rotation.x = lerpf(node.rotation.x, 0.0, clampf(delta * 5.0, 0.0, 1.0))

			# Keep Cheddar perched inquisitively on top of the dresser when player is nearby looking at him!
			var player_watching := on_dresser and _player_node != null and is_instance_valid(_player_node) and _player_node.global_position.distance_to(home_p) < 4.8
			if not player_watching:
				r["timer"] -= delta
			if r["timer"] <= 0.0:
				var cid := _candy_mgr.find_random_loose_candy()
				if cid < 0:
					r["timer"] = 14.0
					return
				r["target_cid"] = cid
				r["drop_pos"] = Vector3(_rng.randf_range(-4.5, 3.2), 0.02, _rng.randf_range(-1.4, 4.2))
				if on_dresser:
					_start_rat_hop(r, home_p, r["floor_entry"], "wild_fetch")
				else:
					r["state"] = "wild_fetch"

		"wild_fetch":
			var cid: int = int(r.get("target_cid", -1))
			if cid < 0 or _candy_mgr.c_state[cid] != CandyManager.State.LOOSE:
				r["state"] = "wild_return"
				return
			var tgt := _candy_mgr.c_pos[cid]
			if _move_rat_toward(r, tgt, 2.9, delta):
				if _candy_mgr.rat_grab_candy(cid):
					(r["carried_cids"] as Array).append(cid)
					SoundManager.play_sfx("rat_squeak", randf_range(0.9, 1.15), -8.0)
					r["state"] = "wild_carry"
				else:
					r["state"] = "wild_return"

		"wild_carry":
			var carried: Array = r["carried_cids"]
			if carried.is_empty():
				r["state"] = "wild_return"
				return
			var cid: int = carried[0]
			var drop_p: Vector3 = r["drop_pos"]
			var reached := _move_rat_toward(r, drop_p, 2.5, delta)
			if reached:
				var ctype := _candy_mgr.c_type[cid]
				_candy_mgr.rat_release_candy(cid, drop_p)
				carried.clear()
				r["state"] = "wild_return"
				var cname: String = CandyCatalog.get_by_index(ctype).get("name", "candy")
				rat_moved_candy.emit(cname)

		"wild_return":
			var return_target: Vector3 = r["floor_entry"] if on_dresser else r["home"]
			if _move_rat_toward(r, return_target, 3.4, delta):
				r["timer"] = _rng.randf_range(24.0, 42.0) if on_dresser else _rng.randf_range(16.0, 32.0)
				if on_dresser:
					_start_rat_hop(r, node.position, r["home"], "peeking")
				else:
					r["state"] = "peeking"


func _move_rat_toward(r: Dictionary, target: Vector3, spd: float, delta: float) -> bool:
	var node: Node3D = r["node"]
	var to_t := target - node.position
	to_t.y = 0.0
	if to_t.length() < 0.26:
		return true
	var dir := to_t.normalized()
	node.position += dir * spd * delta
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 12.0, 0.0, 1.0))
	node.rotation.x = lerpf(node.rotation.x, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	node.rotation.z = lerpf(node.rotation.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	r["hop"] += delta * 22.0
	node.position.y = 0.0
	return false
