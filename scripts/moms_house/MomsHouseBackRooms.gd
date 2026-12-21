class_name MomsHouseBackRooms
extends Node3D

## Mom's House — Section 5: Bathroom & Alice's Old Childhood Bedroom
##  - Bathroom: Toilet, Bathtub & Vanity Sink scrubbing ([4] Scrub Sponge),
##    Openable Mirrored Medicine Cabinet ([E]) with 5 expired bottles to bag +
##    Helen's active prescription left untouched, and 3 towel/laundry piles.
##  - Alice's Old Bedroom: Neglected dry glass Aquarium to wipe clean ([4] Scrub Sponge),
##    6 overflow clutter/laundry heaps to clear, and 4 childhood keepsakes to tidy onto her bed & dresser.

signal progress_changed()
signal bathroom_cleared()
signal alice_room_cleared()
signal toast_requested(msg: String)
signal thought_requested(speaker: String, lines: Array[String])

const FLOOR_Y := MomsHouseLayout.FLOOR_Y

var _cleaning: MomsHouseCleaning

# Bathroom Scrubbable Fixtures: {id, name, progress, step, cleaned, grime_node, grime_mat, body}
var bath_fixtures: Array[Dictionary] = []
var bath_scrubbed_total := 0

# Openable Medicine Cabinet
var med_cabinet_open := false
var _med_contents_root: Node3D
var _med_label: Label3D
var expired_bottles: Array[Dictionary] = [] # 5 expired bottles
var bottles_cleared_total := 0

# Bathroom & Bedroom Laundry / Overflow Piles: {id, room, cleared, node, body}
var laundry_piles: Array[Dictionary] = []
var laundry_cleared_total := 0

# Alice's Old Bedroom: Neglected Aquarium + 4 Childhood Keepsakes
var aquarium_progress := 0.0
var aquarium_cleaned := false
var _aquarium_haze_mat: StandardMaterial3D
var _aquarium_body: StaticBody3D

var childhood_keepsakes: Array[Dictionary] = [] # 4 keepsakes
var keepsakes_tidied_total := 0

var _bath_cleared_emitted := false
var _alice_cleared_emitted := false


func build(cleaning_ref: MomsHouseCleaning) -> void:
	_cleaning = cleaning_ref
	_build_bathroom_fixtures_and_cabinet()
	_build_laundry_and_overflow()
	_build_alice_old_bedroom()


func _mat(col: Color, rough := 0.65, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _build_bathroom_fixtures_and_cabinet() -> void:
	# Toilet brush caddy next to the toilet
	if ResourceLoader.exists("res://assets/models/moms_house/toilet_brush.glb"):
		var tb := AssetHelper.instantiate_glb("res://assets/models/moms_house/toilet_brush.glb", Vector3.ONE)
		tb.position = Vector3(1.42, FLOOR_Y, -5.02)
		add_child(tb)

	# 3 Scrubbable Bathroom Fixtures (Toilet, Alcove Tub, Vanity Sink)
	var scrub_specs := [
		{
			"id": "toilet",
			"name": "Toilet",
			"pos": Vector3(1.72, FLOOR_Y + 0.44, -4.55),
			"grime_size": Vector3(0.32, 0.04, 0.34),
			"col_size": Vector3(0.54, 0.85, 0.62),
			"step": 0.36, # 3 passes
			"color": Color("6a5c3c"),
		},
		{
			"id": "tub",
			"name": "Bathtub",
			"pos": Vector3(2.60, FLOOR_Y + 0.56, -6.92),
			"grime_size": Vector3(2.40, 0.03, 0.72),
			"col_size": Vector3(2.50, 0.56, 0.88),
			"step": 0.55, # 2 passes
			"color": Color("6f6958"),
		},
		{
			"id": "sink",
			"name": "Vanity Sink",
			"pos": Vector3(3.45, FLOOR_Y + 0.88, -4.22),
			"grime_size": Vector3(0.56, 0.03, 0.36),
			"col_size": Vector3(0.95, 0.40, 0.56),
			"step": 0.55, # 2 passes
			"color": Color("7d867e"),
		},
	]
	for sp in scrub_specs:
		var root := Node3D.new()
		root.position = sp["pos"]
		add_child(root)
		var gmat := _mat(sp["color"], 0.48, 0.78)
		var gmi := MeshInstance3D.new()
		var gbm := BoxMesh.new()
		gbm.size = sp["grime_size"]
		gbm.material = gmat
		gmi.mesh = gbm
		root.add_child(gmi)

		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_bath_fixture_id", sp["id"])
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sp["col_size"]
		col.shape = bs
		body.add_child(col)
		root.add_child(body)

		bath_fixtures.append({
			"id": sp["id"],
			"name": sp["name"],
			"progress": 0.0,
			"step": float(sp["step"]),
			"cleaned": false,
			"grime_node": gmi,
			"grime_mat": gmat,
			"body": body,
		})

	# Openable Mirrored Medicine Cabinet above the Vanity Sink (X = 3.45, Z = -3.92)
	var cab_trig := StaticBody3D.new()
	cab_trig.collision_layer = 4
	cab_trig.position = Vector3(3.45, FLOOR_Y + 1.56, -4.02)
	cab_trig.set_meta("moms_med_cabinet", true)
	var ccol := CollisionShape3D.new()
	var cbs := BoxShape3D.new()
	cbs.size = Vector3(0.76, 0.86, 0.24)
	ccol.shape = cbs
	cab_trig.add_child(ccol)
	add_child(cab_trig)

	_med_label = Label3D.new()
	_med_label.text = "Medicine Cabinet (0/5 expired)\n[E] Open"
	_med_label.font_size = 18
	_med_label.pixel_size = 0.0028
	_med_label.modulate = Color("d8e6e2")
	_med_label.outline_modulate = Color("161c1b")
	_med_label.outline_size = 5
	_med_label.position = Vector3(3.45, FLOOR_Y + 2.10, -4.05)
	_med_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_med_label)

	_med_contents_root = Node3D.new()
	_med_contents_root.position = Vector3(3.45, FLOOR_Y + 1.32, -4.10)
	_med_contents_root.visible = false
	add_child(_med_contents_root)
	var tray := preload("res://scripts/moms_house/HouseCraft.gd").new(_med_contents_root)
	tray.box(0,.02,0,.68,.038,.192,"d6dacd")
	tray.box(0,.058,-.088,.68,.044,.015,"bbb497")
	tray.flush()

	# 5 Expired Empty Bottles + 1 Active Current Prescription Bottle (left untouched!)
	for i in range(5):
		var bn := Node3D.new()
		bn.position = Vector3(-0.24 + float(i) * 0.10, 0.04, 0.0)
		if ResourceLoader.exists("res://assets/models/moms_house/medicine_bottle_row.glb"):
			bn.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/medicine_bottle_row.glb", Vector3.ONE))
		var bbody := StaticBody3D.new()
		bbody.collision_layer = 0 # Active only when cabinet is open
		bbody.set_meta("moms_expired_rx_idx", i)
		var bcol := CollisionShape3D.new()
		var bbs := BoxShape3D.new()
		bbs.size = Vector3(0.09, 0.14, 0.09)
		bcol.shape = bbs
		bcol.position = Vector3(0.0, 0.06, 0.0)
		bbody.add_child(bcol)
		bn.add_child(bbody)
		_med_contents_root.add_child(bn)
		expired_bottles.append({"id": i, "cleared": false, "node": bn, "body": bbody})

	# Helen's current active prescription bottle (distinct gentle beat — not trash!)
	var active_rx := Node3D.new()
	active_rx.position = Vector3(0.24, 0.04, 0.0)
	if ResourceLoader.exists("res://assets/models/moms_house/medicine_bottle_row.glb"):
		active_rx.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/medicine_bottle_row.glb", Vector3.ONE * 1.12))
	var rbody := StaticBody3D.new()
	rbody.collision_layer = 0
	rbody.set_meta("moms_active_rx", true)
	var rcol := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(0.10, 0.15, 0.10)
	rcol.shape = rbs
	rcol.position = Vector3(0.0, 0.06, 0.0)
	rbody.add_child(rcol)
	active_rx.add_child(rbody)
	active_rx.set_meta("active_rx_body", rbody)
	_med_contents_root.add_child(active_rx)
	_med_contents_root.set_meta("active_rx_body", rbody)


func _build_laundry_and_overflow() -> void:
	# 3 Bathroom towel/laundry piles + 6 Alice's Old Bedroom overflow piles = 9 total
	var specs := [
		{"room": "bath", "pos": Vector3(1.6, FLOOR_Y, -5.8), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"room": "bath", "pos": Vector3(3.4, FLOOR_Y, -5.4), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"room": "bath", "pos": Vector3(2.5, FLOOR_Y, -6.1), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"room": "alice", "pos": Vector3(-3.4, FLOOR_Y, -3.2), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"room": "alice", "pos": Vector3(-5.2, FLOOR_Y, -2.4), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"room": "alice", "pos": Vector3(-6.6, FLOOR_Y, -3.8), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"room": "alice", "pos": Vector3(-4.4, FLOOR_Y, -5.2), "model": "res://assets/models/moms_house/cardboard_box.glb"},
		{"room": "alice", "pos": Vector3(-3.8, FLOOR_Y, -4.6), "model": "res://assets/models/moms_house/cardboard_box.glb"},
		{"room": "alice", "pos": Vector3(-6.2, FLOOR_Y, -5.8), "model": "res://assets/models/moms_house/laundry_pile.glb"},
	]
	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var root := Node3D.new()
		root.position = sp["pos"]
		root.rotation.y = float(i) * 0.78
		add_child(root)
		var mpath := str(sp["model"])
		if ResourceLoader.exists(mpath):
			root.add_child(AssetHelper.instantiate_glb(mpath, Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_laundry_idx", i)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.56, 0.36, 0.52)
		col.shape = bs
		col.position = Vector3(0.0, 0.18, 0.0)
		body.add_child(col)
		root.add_child(body)
		laundry_piles.append({
			"id": i,
			"room": str(sp["room"]),
			"cleared": false,
			"node": root,
			"body": body,
		})


func _build_alice_old_bedroom() -> void:
	# 1. The Neglected Corner Aquarium (Aquarium Gallery real-world echo!)
	var aq_root := Node3D.new()
	aq_root.position = Vector3(-3.2, FLOOR_Y + 0.78, -6.95)
	add_child(aq_root)
	if ResourceLoader.exists("res://assets/models/moms_house/old_aquarium_dry.glb"):
		aq_root.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/old_aquarium_dry.glb", Vector3.ONE))
	# Dusty algae glass haze box that fades away as Alice wipes it with [4] Scrub Sponge
	_aquarium_haze_mat = _mat(Color("78856d"), 0.72, 0.62)
	var haze := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.70, 0.38, 0.34)
	hbm.material = _aquarium_haze_mat
	haze.mesh = hbm
	haze.position = Vector3(0.0, 0.21, 0.0)
	aq_root.add_child(haze)

	_aquarium_body = StaticBody3D.new()
	_aquarium_body.collision_layer = 4
	_aquarium_body.set_meta("moms_old_aquarium", true)
	var acol := CollisionShape3D.new()
	var abs_box := BoxShape3D.new()
	abs_box.size = Vector3(0.76, 0.44, 0.40)
	acol.shape = abs_box
	acol.position = Vector3(0.0, 0.22, 0.0)
	_aquarium_body.add_child(acol)
	aq_root.add_child(_aquarium_body)

	# 2. 4 Childhood Keepsakes to tidy onto Alice's twin bed & childhood dresser
	var ks_defs := [
		{
			"id": "bunny_plush",
			"name": "Worn Lavender Bunny Plushie",
			"start": Vector3(-7.0, FLOOR_Y, -4.6),
			"target": Vector3(-7.9, FLOOR_Y + 0.62, -6.45), # On Alice's old twin bed pillow
			"model": "res://assets/models/moms_house/childhood_plush.glb",
			"note": "My bunny. That orange stitch in her ear is the same thread Mom used for my bat wings.",
		},
		{
			"id": "pumpkin_bucket",
			"name": "Old Plastic Halloween Bucket",
			"start": Vector3(-5.8, FLOOR_Y, -4.2),
			"target": Vector3(-6.0, FLOOR_Y + 0.88, -7.10), # On dresser
			"model": "res://assets/models/props/pumpkin_bucket.glb",
			"note": "I used to sort the candy on the rug. Mom got all the black licorice.",
		},
		{
			"id": "sketchbook",
			"name": "Crayons & Childhood Sketchbook",
			"start": Vector3(-4.8, FLOOR_Y, -6.0),
			"target": Vector3(-5.5, FLOOR_Y + 0.88, -7.10), # On dresser
			"model": "",
			"note": "Drawings of castles and giant jars of candy. Set it neatly on the dresser.",
		},
		{
			"id": "star_tin",
			"name": "Glow-in-the-Dark Star Stickers Tin",
			"start": Vector3(-6.8, FLOOR_Y, -2.5),
			"target": Vector3(-5.1, FLOOR_Y + 0.88, -7.10), # On dresser
			"model": "res://assets/models/moms_house/sewing_tin_real.glb",
			"note": "Half of these are still stuck to the ceiling above my bed.",
		},
	]
	for i in range(ks_defs.size()):
		var d: Dictionary = ks_defs[i].duplicate()
		d["tidied"] = false
		var root := Node3D.new()
		root.position = d["start"]
		add_child(root)
		var mpath := str(d["model"])
		if d["id"] == "sketchbook":
			preload("res://scripts/moms_house/HouseClutter.gd").new(root).sketchbook()
		elif ResourceLoader.exists(mpath):
			root.add_child(AssetHelper.instantiate_glb(mpath, Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_keepsake_idx", i)
		var kcol := CollisionShape3D.new()
		var kbs := BoxShape3D.new()
		kbs.size = Vector3(0.36, 0.36, 0.36)
		kcol.shape = kbs
		kcol.position = Vector3(0.0, 0.16, 0.0)
		body.add_child(kcol)
		root.add_child(body)
		d["node"] = root
		d["body"] = body
		childhood_keepsakes.append(d)


# ---------------- Actions ----------------

func scrub_bathroom_fixture(fixture_id: String) -> bool:
	for fx in bath_fixtures:
		if str(fx["id"]) != fixture_id or fx["cleaned"]:
			continue
		fx["progress"] = minf(1.0, float(fx["progress"]) + float(fx["step"]))
		var mat: StandardMaterial3D = fx["grime_mat"]
		mat.albedo_color.a = lerpf(0.78, 0.0, float(fx["progress"]))
		SoundManager.play_sfx("water_drip_0", randf_range(0.95, 1.18), -5.0)
		if float(fx["progress"]) >= 1.0:
			fx["cleaned"] = true
			bath_scrubbed_total += 1
			(fx["grime_node"] as Node3D).visible = false
			(fx["body"] as CollisionObject3D).collision_layer = 0
			toast_requested.emit("Scrubbed the %s spotless!" % str(fx["name"]))
		progress_changed.emit()
		_check_completions()
		return true
	return false


func toggle_med_cabinet() -> bool:
	med_cabinet_open = not med_cabinet_open
	_med_contents_root.visible = med_cabinet_open
	for b in expired_bottles:
		(b["body"] as CollisionObject3D).collision_layer = 4 if (med_cabinet_open and not b["cleared"]) else 0
	var rbody := _med_contents_root.get_meta("active_rx_body") as CollisionObject3D
	if rbody:
		rbody.collision_layer = 4 if med_cabinet_open else 0
	_update_med_label()
	SoundManager.play_sfx("door_open", 1.18 if med_cabinet_open else 0.96, -7.0)
	return med_cabinet_open


func _update_med_label() -> void:
	if _med_label:
		_med_label.text = "Medicine Cabinet (%d/5 expired)\n[E] %s" % [bottles_cleared_total, "Close" if med_cabinet_open else "Open"]


func clear_expired_bottle(idx: int) -> bool:
	if not med_cabinet_open or idx < 0 or idx >= expired_bottles.size() or expired_bottles[idx]["cleared"]:
		return false
	if _cleaning.carrying_tied_bag:
		toast_requested.emit("Take your full trash bag out to the dumpster first!")
		return false
	expired_bottles[idx]["cleared"] = true
	bottles_cleared_total += 1
	(expired_bottles[idx]["body"] as CollisionObject3D).collision_layer = 0
	(expired_bottles[idx]["node"] as Node3D).visible = false
	_cleaning.bag_fill += 1
	_cleaning.trash_bagged_total += 1
	if _cleaning.bag_fill >= MomsHouseCleaning.BAG_CAPACITY:
		_cleaning.carrying_tied_bag = true
	SoundManager.play_sfx("paper_rustle", 1.12, -6.0)
	_update_med_label()
	_cleaning.progress_changed.emit()
	progress_changed.emit()
	_check_completions()
	return true


func inspect_active_prescription() -> void:
	var lines: Array[String] = [
		"Helen's current prescription. Half full.",
		"Leave this one right in the front of the cabinet where she can find it.",
	]
	thought_requested.emit("Alice", lines)


func clear_laundry_pile(idx: int) -> bool:
	if idx < 0 or idx >= laundry_piles.size() or laundry_piles[idx]["cleared"]:
		return false
	laundry_piles[idx]["cleared"] = true
	laundry_cleared_total += 1
	(laundry_piles[idx]["body"] as CollisionObject3D).collision_layer = 0
	var node: Node3D = laundry_piles[idx]["node"]
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ZERO, 0.18)
	tw.tween_callback(func(): node.visible = false)
	SoundManager.play_sfx("paper_rustle", 0.86, -6.0)
	toast_requested.emit("Gathered pile into the hallway laundry hamper.")
	progress_changed.emit()
	_check_completions()
	return true


func wipe_old_aquarium() -> bool:
	if aquarium_cleaned:
		return false
	aquarium_progress = minf(1.0, aquarium_progress + 0.55)
	_aquarium_haze_mat.albedo_color.a = lerpf(0.62, 0.10, aquarium_progress)
	SoundManager.play_sfx("water_drip_0", 1.10, -6.0)
	if aquarium_progress >= 1.0:
		aquarium_cleaned = true
		_aquarium_body.collision_layer = 0
		var lines: Array[String] = [
			"I remember begging Dad for a betta fish when I was nine.",
			"The tank sat empty for years... I'm glad I wiped the glass down, at least.",
		]
		thought_requested.emit("Alice", lines)
	progress_changed.emit()
	_check_completions()
	return true


func tidy_keepsake(idx: int) -> bool:
	if idx < 0 or idx >= childhood_keepsakes.size() or childhood_keepsakes[idx]["tidied"]:
		return false
	var ks := childhood_keepsakes[idx]
	ks["tidied"] = true
	keepsakes_tidied_total += 1
	(ks["body"] as CollisionObject3D).collision_layer = 0
	var node: Node3D = ks["node"]
	var tw := create_tween()
	tw.tween_property(node, "position", ks["target"], 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	SoundManager.play_sfx("book_thwack_0", 1.05, -6.0)
	toast_requested.emit(str(ks["note"]))
	progress_changed.emit()
	_check_completions()
	return true


func _check_completions() -> void:
	if not _bath_cleared_emitted:
		var bath_laundry_done := true
		for lp in laundry_piles:
			if str(lp["room"]) == "bath" and not lp["cleared"]:
				bath_laundry_done = false
				break
		if bath_scrubbed_total >= bath_fixtures.size() and bottles_cleared_total >= expired_bottles.size() and bath_laundry_done:
			_bath_cleared_emitted = true
			bathroom_cleared.emit()

	if not _alice_cleared_emitted:
		var alice_laundry_done := true
		for lp in laundry_piles:
			if str(lp["room"]) == "alice" and not lp["cleared"]:
				alice_laundry_done = false
				break
		if aquarium_cleaned and keepsakes_tidied_total >= childhood_keepsakes.size() and alice_laundry_done:
			_alice_cleared_emitted = true
			alice_room_cleared.emit()


func get_summary_text() -> String:
	return "Bath: %d/3 • Rx: %d/5  |  Old Room: Tank %s • Keepsakes %d/4 • Piles %d/%d" % [
		bath_scrubbed_total, bottles_cleared_total,
		"Clean" if aquarium_cleaned else "Dusty",
		keepsakes_tidied_total, laundry_cleared_total, laundry_piles.size(),
	]


func is_bathroom_complete() -> bool:
	for lp in laundry_piles:
		if str(lp["room"]) == "bath" and not lp["cleared"]:
			return false
	return bath_scrubbed_total >= bath_fixtures.size() and bottles_cleared_total >= expired_bottles.size()


func is_alice_room_complete() -> bool:
	for lp in laundry_piles:
		if str(lp["room"]) == "alice" and not lp["cleared"]:
			return false
	return aquarium_cleaned and keepsakes_tidied_total >= childhood_keepsakes.size()


func serialize() -> Dictionary:
	var fx_done: Array[String] = []
	for fx in bath_fixtures:
		if fx["cleaned"]:
			fx_done.append(str(fx["id"]))
	var rx_done: Array[int] = []
	for i in range(expired_bottles.size()):
		if expired_bottles[i]["cleared"]:
			rx_done.append(i)
	var lp_done: Array[int] = []
	for i in range(laundry_piles.size()):
		if laundry_piles[i]["cleared"]:
			lp_done.append(i)
	var ks_done: Array[int] = []
	for i in range(childhood_keepsakes.size()):
		if childhood_keepsakes[i]["tidied"]:
			ks_done.append(i)
	return {
		"fixtures": fx_done,
		"bottles": rx_done,
		"laundry": lp_done,
		"aquarium": aquarium_cleaned,
		"keepsakes": ks_done,
	}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	var fx_list: Array = d.get("fixtures", [])
	for fx in bath_fixtures:
		if fx_list.has(str(fx["id"])) and not fx["cleaned"]:
			fx["cleaned"] = true
			fx["progress"] = 1.0
			bath_scrubbed_total += 1
			(fx["grime_node"] as Node3D).visible = false
			(fx["body"] as CollisionObject3D).collision_layer = 0
	for idx_v in d.get("bottles", []):
		var i := int(idx_v)
		if i >= 0 and i < expired_bottles.size() and not expired_bottles[i]["cleared"]:
			expired_bottles[i]["cleared"] = true
			bottles_cleared_total += 1
			(expired_bottles[i]["body"] as CollisionObject3D).collision_layer = 0
			(expired_bottles[i]["node"] as Node3D).visible = false
	for idx_v in d.get("laundry", []):
		var i := int(idx_v)
		if i >= 0 and i < laundry_piles.size() and not laundry_piles[i]["cleared"]:
			laundry_piles[i]["cleared"] = true
			laundry_cleared_total += 1
			(laundry_piles[i]["body"] as CollisionObject3D).collision_layer = 0
			(laundry_piles[i]["node"] as Node3D).visible = false
	if bool(d.get("aquarium", false)) and not aquarium_cleaned:
		aquarium_cleaned = true
		aquarium_progress = 1.0
		_aquarium_haze_mat.albedo_color.a = 0.10
		_aquarium_body.collision_layer = 0
	for idx_v in d.get("keepsakes", []):
		var i := int(idx_v)
		if i >= 0 and i < childhood_keepsakes.size() and not childhood_keepsakes[i]["tidied"]:
			var ks := childhood_keepsakes[i]
			ks["tidied"] = true
			keepsakes_tidied_total += 1
			(ks["body"] as CollisionObject3D).collision_layer = 0
			(ks["node"] as Node3D).position = ks["target"]
	_update_med_label()
	_bath_cleared_emitted = is_bathroom_complete()
	_alice_cleared_emitted = is_alice_room_complete()
	progress_changed.emit()
