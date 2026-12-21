class_name MomsHouseCleaning
extends Node3D

## Mom's House — Section 2 Cleaning & Trash Manager:
##  - Loose Trash bagging (MultiMeshInstance3D) into Alice's trash bag (0..12)
##  - 3 Indoor Trash Cans (deposit loose bag, or pull a tied bag out to haul to the dumpster)
##  - Tied Trash Bag -> Green Rental Dumpster runs (with physical stacked bags inside dumpster!)
##  - Cardboard Box breakdown (box -> flattened & bagged)
##  - Broom sweeping (dust bunnies, crumbs & tracked-in dirt piles)
##  - Wet Mop scrubbing (sticky spills & floor stains) + Mop Bucket rinsing (0..100%)

signal progress_changed()
signal first_bag_dumped()
signal toast_requested(msg: String)

const BAG_CAPACITY := 12
const CAN_CAPACITY := 24
const FLOOR_Y := MomsHouseLayout.FLOOR_Y

# Loose trash MultiMesh pool
var _trash_mmi: MultiMeshInstance3D
var trash_items: Array[Dictionary] = [] # {pos, basis, scale, active}

# Indoor trash cans: {id, name, pos, count, node, label}
var trash_cans: Array[Dictionary] = []

# Breakable cardboard boxes: {id, pos, broken, node, body}
var boxes: Array[Dictionary] = []

# Sweepable dust piles: {id, pos, swept, node, body}
var dust_piles: Array[Dictionary] = []

# Scrubbable floor stains: {id, pos, progress, cleaned, node, body, mat}
var floor_stains: Array[Dictionary] = []

# Mop bucket reference
var mop_bucket_body: StaticBody3D
var _dumpster_bags_root: Node3D

# Player cleaning state
var bag_fill := 0
var carrying_tied_bag := false
var mop_cleanliness := 100.0 # 0..100

# Totals / counters
var trash_bagged_total := 0
var boxes_broken_total := 0
var dust_swept_total := 0
var stains_mopped_total := 0
var bags_dumped_total := 0


func build(dumpster_node: Node3D) -> void:
	_dumpster_bags_root = Node3D.new()
	if dumpster_node:
		dumpster_node.add_child(_dumpster_bags_root)
	else:
		add_child(_dumpster_bags_root)

	_spawn_indoor_trash_cans()
	_spawn_mop_bucket()
	_spawn_loose_trash()
	_spawn_cardboard_boxes()
	_spawn_dust_piles()
	_spawn_floor_stains()


func _mat(col: Color, rough := 0.85, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _spawn_indoor_trash_cans() -> void:
	var specs := [
		{"id": "can_kitchen", "name": "Kitchen Trash Can", "pos": Vector3(7.45, FLOOR_Y, 6.2)},
		{"id": "can_porch", "name": "Porch Trash Can", "pos": Vector3(4.85, FLOOR_Y, -1.8)},
		{"id": "can_bath", "name": "Bathroom Trash Can", "pos": Vector3(2.55, FLOOR_Y, -4.25)},
	]
	for sp in specs:
		var root := Node3D.new()
		root.position = sp["pos"]
		add_child(root)
		if ResourceLoader.exists("res://assets/models/moms_house/trash_can.glb"):
			root.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/trash_can.glb", Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 1 | 4
		body.set_meta("moms_trash_can", sp["id"])
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.25
		cs.height = 0.66
		col.shape = cs
		col.position = Vector3(0.0, 0.33, 0.0)
		body.add_child(col)
		root.add_child(body)

		var lbl := Label3D.new()
		lbl.text = "%s (0/%d)" % [str(sp["name"]), CAN_CAPACITY]
		lbl.font_size = 22
		lbl.pixel_size = 0.0032
		lbl.modulate = Color("ebe7dc")
		lbl.outline_modulate = Color("1b1c1d")
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, 0.90, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(lbl)

		trash_cans.append({
			"id": sp["id"],
			"name": sp["name"],
			"pos": sp["pos"],
			"count": 0,
			"node": root,
			"label": lbl,
		})


func _spawn_mop_bucket() -> void:
	var pos := Vector3(5.45, FLOOR_Y, 1.35)
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	if ResourceLoader.exists("res://assets/models/moms_house/mop_bucket.glb"):
		root.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/mop_bucket.glb", Vector3.ONE))
	mop_bucket_body = StaticBody3D.new()
	mop_bucket_body.collision_layer = 1 | 4
	mop_bucket_body.set_meta("moms_mop_bucket", true)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.48, 0.52, 0.38)
	col.shape = bs
	col.position = Vector3(0.0, 0.26, 0.0)
	mop_bucket_body.add_child(col)
	root.add_child(mop_bucket_body)


func _spawn_loose_trash() -> void:
	var clusters := [
		Vector3(-2.6, FLOOR_Y + 0.04, 5.8),  # Entryway
		Vector3(-5.2, FLOOR_Y + 0.04, 4.4),  # Living Room floor
		Vector3(-3.0, FLOOR_Y + 0.04, 3.0),  # Near TV
		Vector3(3.6, FLOOR_Y + 0.04, 5.2),   # Kitchen dining
		Vector3(6.6, FLOOR_Y + 0.04, 3.6),   # Kitchen floor
		Vector3(6.0, FLOOR_Y + 0.04, -0.6),  # Back Utility Porch
	]
	var colors := [
		Color("d6cfc0"), # crumpled paper / receipt
		Color("9e5b44"), # takeout wrapper
		Color("5d7382"), # plastic bottle / bag
		Color("b59b68"), # cardboard scrap
		Color("7c8568"), # empty carton
	]

	var total := 48
	_trash_mmi = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = total
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.09, 0.14)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.86
	mesh.material = mat
	mm.mesh = mesh
	_trash_mmi.multimesh = mm
	add_child(_trash_mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20262
	for i in range(total):
		var c: Vector3 = clusters[i % clusters.size()]
		var ang := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.12, 1.35)
		var pos := c + Vector3(cos(ang) * r, rng.randf_range(0.0, 0.04), sin(ang) * r)
		var rot := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))
		var sc := Vector3(rng.randf_range(0.75, 1.4), rng.randf_range(0.65, 1.3), rng.randf_range(0.75, 1.35))
		var basis := Basis.from_euler(rot)
		mm.set_instance_transform(i, Transform3D(basis.scaled(sc), pos))
		mm.set_instance_color(i, colors[i % colors.size()])
		trash_items.append({"pos": pos, "basis": basis, "scale": sc, "active": true})


func _spawn_cardboard_boxes() -> void:
	var positions := [
		Vector3(-1.1, FLOOR_Y, 6.4),
		Vector3(-6.8, FLOOR_Y, 2.2),
		Vector3(-7.4, FLOOR_Y, 2.6),
		Vector3(2.2, FLOOR_Y, 6.4),
		Vector3(2.8, FLOOR_Y, 6.1),
		Vector3(5.2, FLOOR_Y, 2.6),
		Vector3(7.4, FLOOR_Y, -0.8),
		Vector3(-0.6, FLOOR_Y, -0.8),
	]
	for i in range(positions.size()):
		var root := Node3D.new()
		root.position = positions[i]
		root.rotation.y = float(i) * 0.65
		add_child(root)
		if ResourceLoader.exists("res://assets/models/moms_house/cardboard_box.glb"):
			root.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/cardboard_box.glb", Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 1 | 4
		body.set_meta("moms_box_idx", i)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.56, 0.42, 0.46)
		col.shape = bs
		col.position = Vector3(0.0, 0.21, 0.0)
		body.add_child(col)
		root.add_child(body)
		boxes.append({"id": i, "pos": positions[i], "broken": false, "node": root, "body": body})


func _spawn_dust_piles() -> void:
	var positions := [
		Vector3(-2.1, FLOOR_Y + 0.02, 6.9),
		Vector3(-3.6, FLOOR_Y + 0.02, 5.4),
		Vector3(-7.0, FLOOR_Y + 0.02, 4.6),
		Vector3(-5.0, FLOOR_Y + 0.02, 1.8),
		Vector3(1.8, FLOOR_Y + 0.02, 4.4),
		Vector3(4.8, FLOOR_Y + 0.02, 6.2),
		Vector3(7.2, FLOOR_Y + 0.02, 4.8),
		Vector3(7.2, FLOOR_Y + 0.02, 2.2),
		Vector3(6.2, FLOOR_Y + 0.02, -0.4),
		Vector3(7.6, FLOOR_Y + 0.02, -1.5),
		Vector3(-0.6, FLOOR_Y + 0.02, -1.8),
		Vector3(-0.6, FLOOR_Y + 0.02, -4.4),
		Vector3(2.2, FLOOR_Y + 0.02, -5.2),
		Vector3(-4.2, FLOOR_Y + 0.02, -3.5),
	]
	var dust_mat := _mat(Color("7d7569"), 0.96, 0.88)
	for i in range(positions.size()):
		var root := Node3D.new()
		root.position = positions[i]
		add_child(root)
		for k in range(3):
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.14 - float(k) * 0.025
			sm.height = 0.07
			sm.material = dust_mat
			mi.mesh = sm
			mi.position = Vector3(cos(float(k) * 2.1) * 0.11, 0.02, sin(float(k) * 2.1) * 0.11)
			root.add_child(mi)
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_dust_idx", i)
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.34
		cs.height = 0.16
		col.shape = cs
		col.position = Vector3(0.0, 0.06, 0.0)
		body.add_child(col)
		root.add_child(body)
		dust_piles.append({"id": i, "pos": positions[i], "swept": false, "node": root, "body": body})


func _spawn_floor_stains() -> void:
	var positions := [
		Vector3(-2.2, FLOOR_Y + 0.025, 8.2),  # Front porch mud
		Vector3(-2.0, FLOOR_Y + 0.025, 6.2),  # Entryway track
		Vector3(3.2, FLOOR_Y + 0.025, 4.0),   # Kitchen spill
		Vector3(5.6, FLOOR_Y + 0.025, 5.2),   # Kitchen table ring
		Vector3(7.4, FLOOR_Y + 0.025, 4.2),   # By kitchen sink
		Vector3(7.5, FLOOR_Y + 0.025, 1.8),   # By fridge
		Vector3(6.8, FLOOR_Y + 0.025, -1.1),  # Back porch
		Vector3(-0.4, FLOOR_Y + 0.025, 0.2),  # Hallway entry
		Vector3(-0.5, FLOOR_Y + 0.025, -3.2), # Hallway
		Vector3(2.4, FLOOR_Y + 0.025, -4.8),  # Bathroom floor
		Vector3(2.8, FLOOR_Y + 0.025, -5.9),  # By tub
		Vector3(-4.0, FLOOR_Y + 0.025, 3.6),  # Living room coffee ring
	]
	var stain_colors := [Color("4a3828"), Color("3e3226"), Color("584530")]
	for i in range(positions.size()):
		var root := Node3D.new()
		root.position = positions[i]
		add_child(root)
		var mat := _mat(stain_colors[i % stain_colors.size()], 0.42, 0.78)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.36
		cm.bottom_radius = 0.38
		cm.height = 0.012
		cm.material = mat
		mi.mesh = cm
		root.add_child(mi)
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_stain_idx", i)
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.42
		cs.height = 0.14
		col.shape = cs
		col.position = Vector3(0.0, 0.05, 0.0)
		body.add_child(col)
		root.add_child(body)
		floor_stains.append({"id": i, "pos": positions[i], "progress": 0.0, "cleaned": false, "node": root, "body": body, "mat": mat})


# ---------------- Aiming & Actions ----------------

func find_aimed_trash(origin: Vector3, fwd: Vector3, max_reach: float) -> int:
	var best := -1
	var best_perp := 0.38
	for i in range(trash_items.size()):
		var item := trash_items[i]
		if not item["active"]:
			continue
		var to: Vector3 = (item["pos"] as Vector3) - origin
		var dist := to.length()
		if dist > max_reach or dist < 0.15:
			continue
		var proj := to.dot(fwd)
		if proj <= 0.0:
			continue
		var perp := (to - fwd * proj).length()
		if perp < best_perp:
			best_perp = perp
			best = i
	return best


func bag_trash_item(idx: int) -> bool:
	if idx < 0 or idx >= trash_items.size() or not trash_items[idx]["active"]:
		return false
	if carrying_tied_bag:
		toast_requested.emit("Carry this full trash bag out to the green dumpster first!")
		return false
	trash_items[idx]["active"] = false
	_trash_mmi.multimesh.set_instance_transform(idx, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))
	bag_fill += 1
	trash_bagged_total += 1
	SoundManager.play_sfx("paper_rustle", randf_range(0.92, 1.12), -5.0)
	if bag_fill >= BAG_CAPACITY:
		carrying_tied_bag = true
		toast_requested.emit("Trash bag full! Haul it out to the green dumpster in the driveway.")
	progress_changed.emit()
	return true


func tie_current_bag() -> bool:
	if carrying_tied_bag or bag_fill <= 0:
		return false
	carrying_tied_bag = true
	SoundManager.play_sfx("paper_rustle", 0.85, -4.0)
	toast_requested.emit("Tied off the trash bag (%d items). Take it out to the dumpster." % bag_fill)
	progress_changed.emit()
	return true


func interact_trash_can(can_id: String) -> bool:
	for can in trash_cans:
		if str(can["id"]) != can_id:
			continue
		if carrying_tied_bag:
			toast_requested.emit("Already carrying a tied bag — take it out to the dumpster!")
			return false
		# If Alice has loose trash in her active bag, empty it into the can
		if bag_fill > 0:
			var room := CAN_CAPACITY - int(can["count"])
			if room <= 0:
				toast_requested.emit("%s is full! Press [E] with empty hands to pull the full bag out." % str(can["name"]))
				return false
			var moved := mini(bag_fill, room)
			can["count"] = int(can["count"]) + moved
			bag_fill -= moved
			(can["label"] as Label3D).text = "%s (%d/%d)" % [str(can["name"]), int(can["count"]), CAN_CAPACITY]
			SoundManager.play_sfx("candy_drop", 0.82, -5.0)
			toast_requested.emit("Emptied %d item(s) into %s." % [moved, str(can["name"])])
			progress_changed.emit()
			return true
		# Otherwise pull out the can's liner as a tied bag if it has trash inside
		if int(can["count"]) > 0:
			bag_fill = int(can["count"])
			can["count"] = 0
			carrying_tied_bag = true
			(can["label"] as Label3D).text = "%s (0/%d)" % [str(can["name"]), CAN_CAPACITY]
			SoundManager.play_sfx("paper_rustle", 0.88, -4.0)
			toast_requested.emit("Pulled full liner out of %s. Take it to the dumpster!" % str(can["name"]))
			progress_changed.emit()
			return true
		toast_requested.emit("%s is empty." % str(can["name"]))
		return false
	return false


func dump_bag_in_dumpster() -> bool:
	if not carrying_tied_bag and bag_fill <= 0:
		toast_requested.emit("Fill a trash bag inside first, then haul it out here.")
		return false
	carrying_tied_bag = false
	bag_fill = 0
	bags_dumped_total += 1
	SoundManager.play_sfx("candy_drop", 0.62, -2.0)

	# Visually place a tied black trash bag inside the green dumpster!
	if ResourceLoader.exists("res://assets/models/moms_house/trash_bag.glb"):
		var bvis := AssetHelper.instantiate_glb("res://assets/models/moms_house/trash_bag.glb", Vector3.ONE * 1.05)
		var slot := (bags_dumped_total - 1) % 12
		var row := int(slot / 4)
		var col := slot % 4
		bvis.position = Vector3(-0.72 + float(col) * 0.48, 0.72 + float(row) * 0.24, -0.25 + float(slot % 2) * 0.48)
		bvis.rotation.y = float(slot) * 0.9
		_dumpster_bags_root.add_child(bvis)

	toast_requested.emit("Heaved trash bag #%d into the dumpster." % bags_dumped_total)
	if bags_dumped_total == 1:
		first_bag_dumped.emit()
	progress_changed.emit()
	return true


func break_down_box(idx: int) -> bool:
	if idx < 0 or idx >= boxes.size() or boxes[idx]["broken"]:
		return false
	if carrying_tied_bag:
		toast_requested.emit("Drop your tied trash bag in the dumpster before breaking down boxes!")
		return false
	boxes[idx]["broken"] = true
	boxes_broken_total += 1
	var root: Node3D = boxes[idx]["node"]
	for ch in root.get_children():
		ch.queue_free()
	# Leave a brief flattened cardboard silhouette or remove cleanly once bagged
	if ResourceLoader.exists("res://assets/models/moms_house/cardboard_flat.glb"):
		var flat := AssetHelper.instantiate_glb("res://assets/models/moms_house/cardboard_flat.glb", Vector3.ONE)
		root.add_child(flat)
		var tw := create_tween()
		tw.tween_interval(0.45)
		tw.tween_property(flat, "scale", Vector3.ZERO, 0.22)
		tw.tween_callback(flat.queue_free)
	bag_fill = mini(BAG_CAPACITY, bag_fill + 2)
	if bag_fill >= BAG_CAPACITY:
		carrying_tied_bag = true
		toast_requested.emit("Cardboard box flattened & bagged — bag is full! Take it to the dumpster.")
	else:
		toast_requested.emit("Flattened cardboard box into your trash bag.")
	SoundManager.play_sfx("paper_rustle", 0.74, -3.0)
	progress_changed.emit()
	return true


func sweep_dust_pile(idx: int) -> bool:
	if idx < 0 or idx >= dust_piles.size() or dust_piles[idx]["swept"]:
		return false
	dust_piles[idx]["swept"] = true
	dust_swept_total += 1
	var root: Node3D = dust_piles[idx]["node"]
	(dust_piles[idx]["body"] as CollisionObject3D).collision_layer = 0
	var tw := create_tween()
	tw.tween_property(root, "scale", Vector3(1.25, 0.05, 1.25), 0.20)
	tw.tween_callback(func(): root.visible = false)
	SoundManager.play_sfx("paper_rustle", 1.28, -7.0)
	progress_changed.emit()
	return true


func scrub_floor_stain(idx: int, step := 0.55) -> bool:
	if idx < 0 or idx >= floor_stains.size() or floor_stains[idx]["cleaned"]:
		return false
	if mop_cleanliness <= 4.0:
		toast_requested.emit("The mop is filthy! Rinse it in the yellow Mop Bucket in the Kitchen.")
		return false
	var st := floor_stains[idx]
	st["progress"] = minf(1.0, float(st["progress"]) + step)
	mop_cleanliness = maxf(0.0, mop_cleanliness - 9.0 * step)
	var mat: StandardMaterial3D = st["mat"]
	mat.albedo_color.a = lerpf(0.78, 0.0, float(st["progress"]))
	SoundManager.play_sfx("water_drip_0", randf_range(0.9, 1.15), -6.0)
	if float(st["progress"]) >= 1.0:
		st["cleaned"] = true
		stains_mopped_total += 1
		(st["body"] as CollisionObject3D).collision_layer = 0
		(st["node"] as Node3D).visible = false
	progress_changed.emit()
	return true


func rinse_mop() -> void:
	mop_cleanliness = 100.0
	SoundManager.play_sfx("water_splash_in", 1.15, -6.0)
	toast_requested.emit("Rinsed the mop in soapy water (100% clean).")
	progress_changed.emit()


func get_summary_text() -> String:
	return "Trash: %d/%d  •  Boxes: %d/%d  •  Swept: %d/%d  •  Mopped: %d/%d  •  Dumpster Bags: %d" % [
		trash_bagged_total, trash_items.size(),
		boxes_broken_total, boxes.size(),
		dust_swept_total, dust_piles.size(),
		stains_mopped_total, floor_stains.size(),
		bags_dumped_total,
	]


func is_complete() -> bool:
	for item in trash_items:
		if item["active"]:
			return false
	return boxes_broken_total >= boxes.size() \
		and dust_swept_total >= dust_piles.size() \
		and stains_mopped_total >= floor_stains.size()


func serialize() -> Dictionary:
	var trash_cleared: Array[int] = []
	for i in range(trash_items.size()):
		if not trash_items[i]["active"]:
			trash_cleared.append(i)
	var boxes_done: Array[int] = []
	for i in range(boxes.size()):
		if boxes[i]["broken"]:
			boxes_done.append(i)
	var dust_done: Array[int] = []
	for i in range(dust_piles.size()):
		if dust_piles[i]["swept"]:
			dust_done.append(i)
	var stains_done: Array[int] = []
	for i in range(floor_stains.size()):
		if floor_stains[i]["cleaned"]:
			stains_done.append(i)
	var cans := {}
	for c in trash_cans:
		cans[str(c["id"])] = int(c["count"])
	return {
		"bag_fill": bag_fill,
		"carrying_tied_bag": carrying_tied_bag,
		"mop_cleanliness": mop_cleanliness,
		"trash_bagged_total": trash_bagged_total,
		"bags_dumped_total": bags_dumped_total,
		"trash_cleared": trash_cleared,
		"boxes_done": boxes_done,
		"dust_done": dust_done,
		"stains_done": stains_done,
		"cans": cans,
	}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	bag_fill = int(d.get("bag_fill", 0))
	carrying_tied_bag = bool(d.get("carrying_tied_bag", false))
	mop_cleanliness = clampf(float(d.get("mop_cleanliness", 100.0)), 0.0, 100.0)
	trash_bagged_total = int(d.get("trash_bagged_total", 0))
	bags_dumped_total = int(d.get("bags_dumped_total", 0))

	for idx_v in d.get("trash_cleared", []):
		var idx := int(idx_v)
		if idx >= 0 and idx < trash_items.size() and trash_items[idx]["active"]:
			trash_items[idx]["active"] = false
			_trash_mmi.multimesh.set_instance_transform(idx, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))

	for idx_v in d.get("boxes_done", []):
		var idx := int(idx_v)
		if idx >= 0 and idx < boxes.size() and not boxes[idx]["broken"]:
			boxes[idx]["broken"] = true
			boxes_broken_total += 1
			for ch in (boxes[idx]["node"] as Node3D).get_children():
				ch.queue_free()

	for idx_v in d.get("dust_done", []):
		var idx := int(idx_v)
		if idx >= 0 and idx < dust_piles.size() and not dust_piles[idx]["swept"]:
			dust_piles[idx]["swept"] = true
			dust_swept_total += 1
			(dust_piles[idx]["body"] as CollisionObject3D).collision_layer = 0
			(dust_piles[idx]["node"] as Node3D).visible = false

	for idx_v in d.get("stains_done", []):
		var idx := int(idx_v)
		if idx >= 0 and idx < floor_stains.size() and not floor_stains[idx]["cleaned"]:
			floor_stains[idx]["cleaned"] = true
			floor_stains[idx]["progress"] = 1.0
			stains_mopped_total += 1
			(floor_stains[idx]["body"] as CollisionObject3D).collision_layer = 0
			(floor_stains[idx]["node"] as Node3D).visible = false

	var cans_d = d.get("cans", {})
	if typeof(cans_d) == TYPE_DICTIONARY:
		for c in trash_cans:
			var cid := str(c["id"])
			c["count"] = clampi(int(cans_d.get(cid, 0)), 0, CAN_CAPACITY)
			(c["label"] as Label3D).text = "%s (%d/%d)" % [str(c["name"]), int(c["count"]), CAN_CAPACITY]

	# Restore physical stacked bags inside the green dumpster
	for ch in _dumpster_bags_root.get_children():
		ch.queue_free()
	if ResourceLoader.exists("res://assets/models/moms_house/trash_bag.glb"):
		for b_i in range(mini(bags_dumped_total, 12)):
			var bvis := AssetHelper.instantiate_glb("res://assets/models/moms_house/trash_bag.glb", Vector3.ONE * 1.05)
			var row := int(b_i / 4)
			var col := b_i % 4
			bvis.position = Vector3(-0.72 + float(col) * 0.48, 0.72 + float(row) * 0.24, -0.25 + float(b_i % 2) * 0.48)
			bvis.rotation.y = float(b_i) * 0.9
			_dumpster_bags_root.add_child(bvis)
	progress_changed.emit()
