class_name MomsHouseHoard
extends Node3D

## Mom's House — Polish Pass B:
##  1. 10 Dense Multi-Layer Hoard Mounds ("Goat Paths") narrowing walkways that physically open up
##     layer-by-layer (3 layers each -> +2 trash volume per layer) and reveal hidden floor stains underneath.
##  2. Quiet Environmental Storytelling:
##     - 3 yellowed sticky notes stuck to the Refrigerator front
##     - Faded wallpaper rectangles & crooked frames along the Central Hallway

signal progress_changed()
signal toast_requested(msg: String)
signal note_inspected(speaker: String, lines: Array[String])

const FLOOR_Y := MomsHouseLayout.FLOOR_Y

var _cleaning: MomsHouseCleaning

# 10 Multi-Layer Hoard Mounds: {id, pos, layers_left, layer_nodes, body, stain_node, stain_body, stain_cleaned}
var mounds: Array[Dictionary] = []
var mounds_cleared_total := 0
var hidden_stains_cleaned := 0
var hidden_stains_total := 0

# Environmental story notes: id -> {title, lines}
var story_notes: Dictionary = {}


func build(cleaning_ref: MomsHouseCleaning) -> void:
	_cleaning = cleaning_ref
	_build_hoard_mounds()
	_build_environmental_details()


func _mat(col: Color, rough := 0.85, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _build_hoard_mounds() -> void:
	# Positioned to narrow the Entryway, Living Room corners, Kitchen/Hallway bottleneck, and Hallway sides
	var specs := [
		{"pos": Vector3(-3.8, FLOOR_Y, 6.7), "hidden_stain": true},   # Entryway left wall
		{"pos": Vector3(-0.3, FLOOR_Y, 6.8), "hidden_stain": false},  # Entryway right corner
		{"pos": Vector3(-8.0, FLOOR_Y, 5.5), "hidden_stain": true},   # Living room SW corner
		{"pos": Vector3(-8.0, FLOOR_Y, 2.8), "hidden_stain": false},  # Living room NW corner
		{"pos": Vector3(0.4, FLOOR_Y, 2.0), "hidden_stain": true},    # Living/Kitchen bottleneck
		{"pos": Vector3(2.2, FLOOR_Y, 1.3), "hidden_stain": false},   # Kitchen north wall
		{"pos": Vector3(7.6, FLOOR_Y, -0.2), "hidden_stain": false},  # Utility porch corner
		{"pos": Vector3(-1.4, FLOOR_Y, -0.6), "hidden_stain": true},  # Hallway west pinch
		{"pos": Vector3(0.4, FLOOR_Y, -3.0), "hidden_stain": false},  # Hallway east pinch
		{"pos": Vector3(-1.4, FLOOR_Y, -5.8), "hidden_stain": false}, # Back hallway corner
	]

	var layer_models := [
		["res://assets/models/moms_house/cardboard_box.glb", "res://assets/models/moms_house/trash_bag.glb"],
		["res://assets/models/moms_house/cardboard_box.glb", "res://assets/models/moms_house/magazine_pile.glb"],
		["res://assets/models/moms_house/mail_stack.glb", "res://assets/models/moms_house/trash_bag.glb"],
	]

	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var pos: Vector3 = sp["pos"]
		var root := Node3D.new()
		root.position = pos
		root.rotation.y = float(i) * 0.72
		add_child(root)

		var layer_nodes: Array[Node3D] = []
		for lv in range(3):
			var lnode := Node3D.new()
			lnode.position = Vector3(0.0, float(lv) * 0.36, 0.0)
			var m0 := str(layer_models[lv][0])
			var m1 := str(layer_models[lv][1])
			if ResourceLoader.exists(m0):
				var a := AssetHelper.instantiate_glb(m0, Vector3.ONE * (1.08 - float(lv) * 0.12))
				a.position = Vector3(-0.18, 0.0, 0.04)
				a.rotation.y = float(lv) * 0.45
				lnode.add_child(a)
			if ResourceLoader.exists(m1):
				var b := AssetHelper.instantiate_glb(m1, Vector3.ONE * (1.02 - float(lv) * 0.10))
				b.position = Vector3(0.22, 0.0, -0.06)
				b.rotation.y = -float(lv) * 0.55
				lnode.add_child(b)
			root.add_child(lnode)
			layer_nodes.append(lnode)

		# Solid collider that narrows the walkway until all 3 layers are cleared!
		var body := StaticBody3D.new()
		body.collision_layer = 1 | 4
		body.set_meta("moms_hoard_idx", i)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.96, 1.15, 0.78)
		col.shape = bs
		col.position = Vector3(0.0, 0.58, 0.0)
		body.add_child(col)
		root.add_child(body)

		# Optional hidden grime stain revealed underneath when the mound is fully cleared
		var stain_node: Node3D = null
		var stain_body: StaticBody3D = null
		var has_stain := bool(sp["hidden_stain"])
		if has_stain:
			hidden_stains_total += 1
			stain_node = Node3D.new()
			stain_node.position = Vector3(0.0, 0.025, 0.0)
			stain_node.visible = false
			var smi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.38
			cm.bottom_radius = 0.40
			cm.height = 0.012
			cm.material = _mat(Color("3f3325"), 0.52, 0.78)
			smi.mesh = cm
			stain_node.add_child(smi)
			stain_body = StaticBody3D.new()
			stain_body.collision_layer = 0 # Enabled only once mound is cleared!
			stain_body.set_meta("moms_hidden_stain_idx", i)
			var scol := CollisionShape3D.new()
			var scs := CylinderShape3D.new()
			scs.radius = 0.42
			scs.height = 0.14
			scol.shape = scs
			stain_body.add_child(scol)
			stain_node.add_child(stain_body)
			root.add_child(stain_node)

		mounds.append({
			"id": i,
			"pos": pos,
			"layers_left": 3,
			"layer_nodes": layer_nodes,
			"body": body,
			"has_stain": has_stain,
			"stain_node": stain_node,
			"stain_body": stain_body,
			"stain_cleaned": false,
		})


func _build_environmental_details() -> void:
	# 1. Three old yellowed sticky notes on the front of Helen's Refrigerator (X = 8.03, Z = 1.45)
	var sticky_specs := [
		{
			"id": "note_recital",
			"title": "Yellowed Sticky Note",
			"pos": Vector3(8.03, FLOOR_Y + 1.42, 1.24),
			"color": Color("dfd48a"),
			"lines": ["\"Alice's recital — Thursday 6:30. Bring camera.\"", "The paper's curled at the corner. That was seventh grade."],
		},
		{
			"id": "note_clinic",
			"title": "Faded Blue Sticky Note",
			"pos": Vector3(8.03, FLOOR_Y + 1.30, 1.56),
			"color": Color("9cb8c9"),
			"lines": ["\"Call dentist. Call Dr. Patel's office.\"", "Both lines are underlined twice, neither crossed off."],
		},
		{
			"id": "note_groceries",
			"title": "Pink Sticky Note",
			"pos": Vector3(8.03, FLOOR_Y + 1.12, 1.38),
			"color": Color("d8a8ad"),
			"lines": ["\"Milk, eggs, paper towels, trash bags.\""],
		},
	]
	for sp in sticky_specs:
		var nid := str(sp["id"])
		story_notes[nid] = {"title": sp["title"], "lines": sp["lines"]}
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.01, 0.085, 0.085)
		bm.material = _mat(sp["color"], 0.88)
		mi.mesh = bm
		mi.position = sp["pos"]
		mi.rotation.x = 0.08 if nid == "note_recital" else -0.06
		add_child(mi)
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.position = sp["pos"]
		body.set_meta("moms_story_note_id", nid)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.14, 0.14, 0.14)
		col.shape = bs
		body.add_child(col)
		add_child(body)

	# 2. Central Hallway Faded Wallpaper Rectangles (where family photos used to hang) + Crooked Frame
	var wall_x := -1.91
	var faded_mat := _mat(Color("d6d0c2"), 0.90)
	for fz in [-1.2, -2.5]:
		var rect := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = Vector3(0.012, 0.36, 0.28)
		rbm.material = faded_mat
		rect.mesh = rbm
		rect.position = Vector3(wall_x, FLOOR_Y + 1.58, fz)
		add_child(rect)

	story_notes["hall_wall_marks"] = {
		"title": "Faded Wallpaper Marks",
		"lines": [
			"Two pale rectangles on the hallway wallpaper, where framed photos used to hang.",
			"Only the small brass nails are still in the drywall.",
		],
	}
	var hbody := StaticBody3D.new()
	hbody.collision_layer = 4
	hbody.position = Vector3(wall_x + 0.06, FLOOR_Y + 1.58, -1.85)
	hbody.set_meta("moms_story_note_id", "hall_wall_marks")
	var hcol := CollisionShape3D.new()
	var hbs := BoxShape3D.new()
	hbs.size = Vector3(0.16, 0.55, 1.8)
	hcol.shape = hbs
	hbody.add_child(hcol)
	add_child(hbody)


# ---------------- Actions ----------------

func clear_mound_layer(idx: int) -> bool:
	if idx < 0 or idx >= mounds.size():
		return false
	var m := mounds[idx]
	var left := int(m["layers_left"])
	if left <= 0:
		return false
	if _cleaning.carrying_tied_bag:
		toast_requested.emit("Carry your full trash bag out to the dumpster before clearing more of this mound!")
		return false

	# Peel off the top remaining layer
	var top_idx := left - 1
	var lnodes: Array = m["layer_nodes"]
	(lnodes[top_idx] as Node3D).visible = false
	left -= 1
	m["layers_left"] = left

	_cleaning.bag_fill = mini(MomsHouseCleaning.BAG_CAPACITY, _cleaning.bag_fill + 2)
	_cleaning.trash_bagged_total += 2
	if _cleaning.bag_fill >= MomsHouseCleaning.BAG_CAPACITY:
		_cleaning.carrying_tied_bag = true
		toast_requested.emit("Trash bag full! Haul it out to the green dumpster.")
	SoundManager.play_sfx("paper_rustle", randf_range(0.76, 0.96), -4.0)

	if left == 0:
		mounds_cleared_total += 1
		(m["body"] as CollisionObject3D).collision_layer = 0
		if bool(m["has_stain"]) and m["stain_node"] != null:
			(m["stain_node"] as Node3D).visible = true
			(m["stain_body"] as CollisionObject3D).collision_layer = 4
			toast_requested.emit("Walkway opened up! There's an old floor stain left underneath to mop.")
		else:
			toast_requested.emit("Hoard mound cleared — you can walk straight through here now.")

	_cleaning.progress_changed.emit()
	progress_changed.emit()
	return true


func clean_hidden_stain(mound_idx: int) -> bool:
	if mound_idx < 0 or mound_idx >= mounds.size():
		return false
	var m := mounds[mound_idx]
	if not bool(m["has_stain"]) or int(m["layers_left"]) > 0 or bool(m["stain_cleaned"]):
		return false
	if _cleaning.mop_cleanliness <= 4.0:
		toast_requested.emit("The mop is filthy! Rinse it in the yellow Mop Bucket in the Kitchen.")
		return false
	m["stain_cleaned"] = true
	hidden_stains_cleaned += 1
	_cleaning.mop_cleanliness = maxf(0.0, _cleaning.mop_cleanliness - 10.0)
	(m["stain_node"] as Node3D).visible = false
	(m["stain_body"] as CollisionObject3D).collision_layer = 0
	SoundManager.play_sfx("water_drip_0", 1.05, -6.0)
	_cleaning.progress_changed.emit()
	progress_changed.emit()
	return true


func inspect_story_note(note_id: String) -> bool:
	if not story_notes.has(note_id):
		return false
	var raw: Array = story_notes[note_id]["lines"]
	var lines: Array[String] = []
	for s in raw:
		lines.append(str(s))
	note_inspected.emit("Alice", lines)
	return true


func is_complete() -> bool:
	return mounds_cleared_total >= mounds.size() and hidden_stains_cleaned >= hidden_stains_total


func get_summary_text() -> String:
	return "Hoard Mounds: %d/%d  •  Hidden Stains: %d/%d" % [
		mounds_cleared_total, mounds.size(),
		hidden_stains_cleaned, hidden_stains_total,
	]


func serialize() -> Dictionary:
	var layers_arr: Array[int] = []
	var stains_done: Array[int] = []
	for i in range(mounds.size()):
		layers_arr.append(int(mounds[i]["layers_left"]))
		if bool(mounds[i]["stain_cleaned"]):
			stains_done.append(i)
	return {"layers": layers_arr, "hidden_stains": stains_done}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	var layers_arr: Array = d.get("layers", [])
	var stains_done_set: Dictionary = {}
	for v in d.get("hidden_stains", []):
		stains_done_set[int(v)] = true
	mounds_cleared_total = 0
	hidden_stains_cleaned = 0
	for i in range(mini(layers_arr.size(), mounds.size())):
		var left := clampi(int(layers_arr[i]), 0, 3)
		var m := mounds[i]
		m["layers_left"] = left
		var lnodes: Array = m["layer_nodes"]
		for lv in range(3):
			(lnodes[lv] as Node3D).visible = (lv < left)
		if left == 0:
			mounds_cleared_total += 1
			(m["body"] as CollisionObject3D).collision_layer = 0
			if bool(m["has_stain"]) and m["stain_node"] != null:
				var cleaned := stains_done_set.has(i)
				m["stain_cleaned"] = cleaned
				if cleaned:
					hidden_stains_cleaned += 1
				(m["stain_node"] as Node3D).visible = not cleaned
				(m["stain_body"] as CollisionObject3D).collision_layer = 0 if cleaned else 4
	progress_changed.emit()
