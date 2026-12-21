class_name MomsHouseKitchen
extends Node3D

## Mom's House — Section 4: Kitchen, Openable Fridge & Chest Deep Freezer
##  - Openable Refrigerator ([E]) packed with 10 expired food items & 2 sticky shelf spills
##  - Openable Chest Deep Freezer on Back Utility Porch ([E]) packed with 10 frostbitten packages
##  - 12 expired pantry cans & cartons on counters/table (bagged with [1] Trash Bag)
##  - 8 dirty dish stacks washed & placed cleanly in the sink drying rack ([4] Scrub Sponge / [E])
##  - 4 sticky counter & fridge spills wiped clean with [4] Scrub Sponge

signal progress_changed()
signal kitchen_cleared()
signal toast_requested(msg: String)

const FLOOR_Y := MomsHouseLayout.FLOOR_Y

var _cleaning: MomsHouseCleaning

# Openable Fridge & Deep Freezer state
var fridge_open := false
var freezer_open := false
var _fridge_contents_root: Node3D
var _freezer_contents_root: Node3D
var _fridge_light: OmniLight3D
var _freezer_light: OmniLight3D
var _fridge_label: Label3D
var _freezer_label: Label3D
var _clean_dishes_root: Node3D

# Collections
var fridge_items: Array[Dictionary] = []   # 10 expired fridge items
var freezer_items: Array[Dictionary] = []  # 10 frostbitten deep-freezer packages
var pantry_items: Array[Dictionary] = []   # 12 expired countertop/table pantry items
var dirty_dishes: Array[Dictionary] = []   # 8 dirty dish stacks
var sticky_spills: Array[Dictionary] = []  # 4 sticky counter & fridge spills

var fridge_cleared_total := 0
var freezer_cleared_total := 0
var pantry_cleared_total := 0
var dishes_washed_total := 0
var spills_wiped_total := 0
var _cleared_emitted := false


func build(cleaning_ref: MomsHouseCleaning) -> void:
	_cleaning = cleaning_ref
	_clean_dishes_root = Node3D.new()
	add_child(_clean_dishes_root)

	_build_interactive_fridge()
	_build_interactive_deep_freezer()
	_spawn_pantry_clutter()
	_spawn_dirty_dishes()
	_spawn_sticky_spills()


func _mat(col: Color, rough := 0.55, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _build_interactive_fridge() -> void:
	# Interactive trigger volume right on the Kitchen Refrigerator (X = 8.46, Z = 1.45)
	var trig := StaticBody3D.new()
	trig.collision_layer = 4
	trig.position = Vector3(8.02, FLOOR_Y + 0.88, 1.45)
	trig.set_meta("moms_fridge", true)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.32, 1.65, 0.86)
	col.shape = bs
	trig.add_child(col)
	add_child(trig)

	_fridge_label = Label3D.new()
	_fridge_label.text = "Refrigerator (0/10 cleared)\n[E] Open"
	_fridge_label.font_size = 20
	_fridge_label.pixel_size = 0.0030
	_fridge_label.modulate = Color("dce8e6")
	_fridge_label.outline_modulate = Color("181c1d")
	_fridge_label.outline_size = 5
	_fridge_label.position = Vector3(7.92, FLOOR_Y + 1.92, 1.45)
	_fridge_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_fridge_label)

	# Openable 3D interior shelf cluster (visible & pickable when fridge_open == true)
	_fridge_contents_root = Node3D.new()
	_fridge_contents_root.position = Vector3(7.86, FLOOR_Y, 1.45)
	_fridge_contents_root.visible = false
	add_child(_fridge_contents_root)
	var liner := preload("res://scripts/moms_house/HouseCraft.gd").new(_fridge_contents_root)
	liner.box(.177,.876,0,.024,1.594,.774,"ccd5d0")
	for side in [-1,1]:
		liner.box(0,.88,side*.378,.377,1.617,.036,"ebe6d8")
		liner.box(0,.88+side*.797,0,.377,.036,.769,"dedacf")
	liner.box(-.2,.308,0,.032,.375,.743,"b9cac6")
	liner.box(-.21,.455,0,.036,.031,.697,"94a09e")
	liner.box(-.537,.879,-.478,.807,1.641,.074,"f4f1df")
	for y in [.26,.781,1.198]:
		liner.box(-.54,y,-.39,.713,.069,.134,"c4d5cd")
	liner.flush()

	# 2 illuminated white interior fridge shelves
	var shelf_mat := _mat(Color("e6ecee"), 0.25)
	for sy in [0.68, 1.04]:
		var sh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.38, 0.03, 0.72)
		bm.material = shelf_mat
		sh.mesh = bm
		sh.position = Vector3(0.0, sy, 0.0)
		_fridge_contents_root.add_child(sh)

	_fridge_light = OmniLight3D.new()
	_fridge_light.position = Vector3(-0.18, 1.15, 0.0)
	_fridge_light.light_color = Color("d8f0ff")
	_fridge_light.light_energy = 1.25
	_fridge_light.omni_range = 3.2
	_fridge_contents_root.add_child(_fridge_light)

	var expired_names := [
		"Sour Milk (Exp. 2022)", "Mystery Pasta Tub", "Fuzzy Cottage Cheese",
		"Half-Empty Broth Carton", "Green-Tinged Leftovers", "Old Ranch Bottle",
		"Bloated Creamer Carton", "Unlabeled Foil Bowl", "Expired Oat Milk", "2021 Stir-Fry Tub"
	]
	for i in range(10):
		var shelf_row := 0 if i < 5 else 1
		var col_i := i % 5
		var local_pos := Vector3(
			-0.06 + float(col_i % 2) * 0.10,
			(0.70 if shelf_row == 0 else 1.06),
			-0.28 + float(col_i) * 0.14
		)
		var item_node := Node3D.new()
		item_node.position = local_pos
		item_node.rotation.y = float(i) * 0.6
		var mpath := "res://assets/models/moms_house/expired_carton.glb" if (i % 2 == 0) else "res://assets/models/moms_house/spoiled_tupperware.glb"
		if ResourceLoader.exists(mpath):
			item_node.add_child(AssetHelper.instantiate_glb(mpath, Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 0 # Enabled only when fridge is open!
		body.set_meta("moms_fridge_item_idx", i)
		var csh := CollisionShape3D.new()
		var cbs := BoxShape3D.new()
		cbs.size = Vector3(0.20, 0.22, 0.20)
		csh.shape = cbs
		csh.position = Vector3(0.0, 0.10, 0.0)
		body.add_child(csh)
		item_node.add_child(body)
		_fridge_contents_root.add_child(item_node)
		fridge_items.append({"id": i, "name": expired_names[i], "cleared": false, "node": item_node, "body": body})


func _build_interactive_deep_freezer() -> void:
	# Trigger on Back Utility Porch Chest Deep Freezer (X = 6.4, Z = -1.95)
	var trig := StaticBody3D.new()
	trig.collision_layer = 4
	trig.position = Vector3(6.4, FLOOR_Y + 0.56, -1.55)
	trig.set_meta("moms_freezer", true)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.38, 0.72, 0.30)
	col.shape = bs
	trig.add_child(col)
	add_child(trig)

	_freezer_label = Label3D.new()
	_freezer_label.text = "Deep Freezer (0/10 cleared)\n[E] Lift Lid"
	_freezer_label.font_size = 20
	_freezer_label.pixel_size = 0.0030
	_freezer_label.modulate = Color("cfe8f5")
	_freezer_label.outline_modulate = Color("161c22")
	_freezer_label.outline_size = 5
	_freezer_label.position = Vector3(6.4, FLOOR_Y + 1.32, -1.95)
	_freezer_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_freezer_label)

	_freezer_contents_root = Node3D.new()
	_freezer_contents_root.position = Vector3(6.4, FLOOR_Y + 0.90, -1.95)
	_freezer_contents_root.visible = false
	add_child(_freezer_contents_root)
	var lid := preload("res://scripts/moms_house/HouseCraft.gd").new(_freezer_contents_root)
	lid.box(0,.402,-.337,1.395,.768,.082,"e3dfd2")
	lid.border(0,.397,-.286,1.27,.642,.048,.026,"96aaa8")
	lid.box(0,.015,0,1.283,.026,.611,"9cacb2")
	lid.flush()

	_freezer_light = OmniLight3D.new()
	_freezer_light.position = Vector3(0.0, 0.42, 0.12)
	_freezer_light.light_color = Color("bfe4ff")
	_freezer_light.light_energy = 1.1
	_freezer_light.omni_range = 3.0
	_freezer_contents_root.add_child(_freezer_light)

	for i in range(10):
		var row := int(i / 5)
		var col_i := i % 5
		var local_pos := Vector3(-0.50 + float(col_i) * 0.25, 0.04, -0.14 + float(row) * 0.26)
		var item_node := Node3D.new()
		item_node.position = local_pos
		item_node.rotation.y = float(i) * 0.45
		if ResourceLoader.exists("res://assets/models/moms_house/frost_package.glb"):
			item_node.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/frost_package.glb", Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 0 # Enabled only when lid is lifted!
		body.set_meta("moms_freezer_item_idx", i)
		var csh := CollisionShape3D.new()
		var cbs := BoxShape3D.new()
		cbs.size = Vector3(0.24, 0.16, 0.20)
		csh.shape = cbs
		csh.position = Vector3(0.0, 0.07, 0.0)
		body.add_child(csh)
		item_node.add_child(body)
		_freezer_contents_root.add_child(item_node)
		freezer_items.append({"id": i, "cleared": false, "node": item_node, "body": body})


func _spawn_pantry_clutter() -> void:
	var spots: Array[Vector3] = [
		# East counter (y = FLOOR_Y + 0.92)
		Vector3(8.42, FLOOR_Y + 0.92, 6.2), Vector3(8.56, FLOOR_Y + 0.92, 5.8),
		Vector3(8.38, FLOOR_Y + 0.92, 5.4), Vector3(8.52, FLOOR_Y + 0.92, 3.8),
		Vector3(8.44, FLOOR_Y + 0.92, 2.2),
		# South counter (y = FLOOR_Y + 0.92)
		Vector3(7.4, FLOOR_Y + 0.92, 7.02), Vector3(6.6, FLOOR_Y + 0.92, 6.96),
		Vector3(5.8, FLOOR_Y + 0.92, 7.04), Vector3(4.9, FLOOR_Y + 0.92, 6.98),
		# Kitchen dining table (y = FLOOR_Y + 0.80)
		Vector3(3.8, FLOOR_Y + 0.80, 4.6), Vector3(4.5, FLOOR_Y + 0.80, 5.0),
		Vector3(4.1, FLOOR_Y + 0.80, 4.9),
	]
	for i in range(spots.size()):
		var root := Node3D.new()
		root.position = spots[i]
		root.rotation.y = float(i) * 0.72
		add_child(root)
		var mpath := "res://assets/models/moms_house/expired_can.glb" if (i % 2 == 0) else "res://assets/models/moms_house/expired_carton.glb"
		if ResourceLoader.exists(mpath):
			root.add_child(AssetHelper.instantiate_glb(mpath, Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_pantry_idx", i)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.22, 0.24, 0.22)
		col.shape = bs
		col.position = Vector3(0.0, 0.12, 0.0)
		body.add_child(col)
		root.add_child(body)
		pantry_items.append({"id": i, "cleared": false, "node": root, "body": body})


func _spawn_dirty_dishes() -> void:
	var spots: Array[Vector3] = [
		Vector3(8.46, FLOOR_Y + 0.92, 4.9),  # Right beside sink
		Vector3(8.46, FLOOR_Y + 0.92, 4.3),  # In/near sink
		Vector3(8.46, FLOOR_Y + 0.92, 3.5),  # Left of sink
		Vector3(7.0, FLOOR_Y + 0.92, 6.98),  # South counter
		Vector3(5.3, FLOOR_Y + 0.92, 7.00),  # South counter
		Vector3(3.6, FLOOR_Y + 0.80, 4.95),  # Dining table
		Vector3(4.6, FLOOR_Y + 0.80, 4.55),  # Dining table
		Vector3(-4.2, FLOOR_Y + 0.02, 3.1),  # Forgotten living-room mugs/plates
	]
	for i in range(spots.size()):
		var root := Node3D.new()
		root.position = spots[i]
		root.rotation.y = float(i) * 0.9
		add_child(root)
		if ResourceLoader.exists("res://assets/models/moms_house/dirty_dish_stack.glb"):
			root.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/dirty_dish_stack.glb", Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_dish_idx", i)
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.20
		cs.height = 0.26
		col.shape = cs
		col.position = Vector3(0.0, 0.13, 0.0)
		body.add_child(col)
		root.add_child(body)
		dirty_dishes.append({"id": i, "washed": false, "node": root, "body": body})


func _spawn_sticky_spills() -> void:
	var spots: Array[Vector3] = [
		Vector3(8.38, FLOOR_Y + 0.93, 5.15),  # Counter spill near sink
		Vector3(6.2, FLOOR_Y + 0.93, 6.96),   # South counter syrup ring
		Vector3(4.1, FLOOR_Y + 0.81, 4.68),   # Dining table sticky ring
		Vector3(7.86, FLOOR_Y + 0.70, 1.45),  # Inside open fridge shelf!
	]
	for i in range(spots.size()):
		var root := Node3D.new()
		root.position = spots[i]
		add_child(root)
		var mat := _mat(Color("5d3f22"), 0.25, 0.76)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.23
		cm.height = 0.01
		cm.material = mat
		mi.mesh = cm
		root.add_child(mi)
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_spill_idx", i)
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.26
		cs.height = 0.14
		col.shape = cs
		body.add_child(col)
		root.add_child(body)
		sticky_spills.append({"id": i, "wiped": false, "node": root, "body": body})


# ---------------- Actions ----------------

func toggle_fridge() -> bool:
	fridge_open = not fridge_open
	_fridge_contents_root.visible = fridge_open
	for it in fridge_items:
		(it["body"] as CollisionObject3D).collision_layer = 4 if (fridge_open and not it["cleared"]) else 0
	_update_appliance_labels()
	SoundManager.play_sfx("door_open", 1.12 if fridge_open else 0.92, -6.0)
	return fridge_open


func toggle_freezer() -> bool:
	freezer_open = not freezer_open
	_freezer_contents_root.visible = freezer_open
	for it in freezer_items:
		(it["body"] as CollisionObject3D).collision_layer = 4 if (freezer_open and not it["cleared"]) else 0
	_update_appliance_labels()
	SoundManager.play_sfx("door_open", 0.82 if freezer_open else 0.72, -5.0)
	return freezer_open


func _update_appliance_labels() -> void:
	if _fridge_label:
		_fridge_label.text = "Refrigerator (%d/10 cleared)\n[E] %s" % [fridge_cleared_total, "Close" if fridge_open else "Open"]
	if _freezer_label:
		_freezer_label.text = "Deep Freezer (%d/10 cleared)\n[E] %s" % [freezer_cleared_total, "Close Lid" if freezer_open else "Lift Lid"]


func clear_fridge_item(idx: int) -> bool:
	if not fridge_open or idx < 0 or idx >= fridge_items.size() or fridge_items[idx]["cleared"]:
		return false
	if _cleaning.carrying_tied_bag:
		toast_requested.emit("Haul your full trash bag out to the green dumpster first!")
		return false
	var it := fridge_items[idx]
	it["cleared"] = true
	fridge_cleared_total += 1
	(it["body"] as CollisionObject3D).collision_layer = 0
	(it["node"] as Node3D).visible = false
	_add_bag_item()
	_update_appliance_labels()
	toast_requested.emit("Bagged %s." % str(it["name"]))
	progress_changed.emit()
	_check_kitchen_cleared()
	return true


func clear_freezer_item(idx: int) -> bool:
	if not freezer_open or idx < 0 or idx >= freezer_items.size() or freezer_items[idx]["cleared"]:
		return false
	if _cleaning.carrying_tied_bag:
		toast_requested.emit("Haul your full trash bag out to the green dumpster first!")
		return false
	var it := freezer_items[idx]
	it["cleared"] = true
	freezer_cleared_total += 1
	(it["body"] as CollisionObject3D).collision_layer = 0
	(it["node"] as Node3D).visible = false
	_add_bag_item()
	_update_appliance_labels()
	progress_changed.emit()
	_check_kitchen_cleared()
	return true


func clear_pantry_item(idx: int) -> bool:
	if idx < 0 or idx >= pantry_items.size() or pantry_items[idx]["cleared"]:
		return false
	if _cleaning.carrying_tied_bag:
		toast_requested.emit("Haul your full trash bag out to the green dumpster first!")
		return false
	var it := pantry_items[idx]
	it["cleared"] = true
	pantry_cleared_total += 1
	(it["body"] as CollisionObject3D).collision_layer = 0
	(it["node"] as Node3D).visible = false
	_add_bag_item()
	progress_changed.emit()
	_check_kitchen_cleared()
	return true


func _add_bag_item() -> void:
	_cleaning.bag_fill += 1
	_cleaning.trash_bagged_total += 1
	if _cleaning.bag_fill >= MomsHouseCleaning.BAG_CAPACITY:
		_cleaning.carrying_tied_bag = true
		toast_requested.emit("Trash bag full! Haul it out to the green dumpster.")
	SoundManager.play_sfx("paper_rustle", randf_range(0.90, 1.10), -5.0)
	_cleaning.progress_changed.emit()


func wash_dish_stack(idx: int) -> bool:
	if idx < 0 or idx >= dirty_dishes.size() or dirty_dishes[idx]["washed"]:
		return false
	dirty_dishes[idx]["washed"] = true
	dishes_washed_total += 1
	(dirty_dishes[idx]["body"] as CollisionObject3D).collision_layer = 0
	(dirty_dishes[idx]["node"] as Node3D).visible = false

	# Stack a clean white ceramic plate in the drying rack next to the sink!
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.12
	cm.height = 0.022
	cm.material = _mat(Color("f4f3ee"), 0.16)
	mi.mesh = cm
	mi.position = Vector3(8.52, FLOOR_Y + 0.94 + float(dishes_washed_total - 1) * 0.025, 3.92)
	_clean_dishes_root.add_child(mi)

	SoundManager.play_sfx("water_splash_in", 1.22, -7.0)
	progress_changed.emit()
	_check_kitchen_cleared()
	return true


func wipe_sticky_spill(idx: int) -> bool:
	if idx < 0 or idx >= sticky_spills.size() or sticky_spills[idx]["wiped"]:
		return false
	sticky_spills[idx]["wiped"] = true
	spills_wiped_total += 1
	(sticky_spills[idx]["body"] as CollisionObject3D).collision_layer = 0
	(sticky_spills[idx]["node"] as Node3D).visible = false
	SoundManager.play_sfx("water_drip_0", 1.18, -6.0)
	progress_changed.emit()
	_check_kitchen_cleared()
	return true


func _check_kitchen_cleared() -> void:
	if _cleared_emitted:
		return
	if fridge_cleared_total >= fridge_items.size() \
			and freezer_cleared_total >= freezer_items.size() \
			and pantry_cleared_total >= pantry_items.size() \
			and dishes_washed_total >= dirty_dishes.size() \
			and spills_wiped_total >= sticky_spills.size():
		_cleared_emitted = true
		kitchen_cleared.emit()


func get_summary_text() -> String:
	return "Fridge: %d/%d  •  Freezer: %d/%d  •  Pantry: %d/%d  •  Dishes: %d/%d  •  Spills: %d/%d" % [
		fridge_cleared_total, fridge_items.size(),
		freezer_cleared_total, freezer_items.size(),
		pantry_cleared_total, pantry_items.size(),
		dishes_washed_total, dirty_dishes.size(),
		spills_wiped_total, sticky_spills.size(),
	]


func is_complete() -> bool:
	return fridge_cleared_total >= fridge_items.size() \
		and freezer_cleared_total >= freezer_items.size() \
		and pantry_cleared_total >= pantry_items.size() \
		and dishes_washed_total >= dirty_dishes.size() \
		and spills_wiped_total >= sticky_spills.size()


func serialize() -> Dictionary:
	var f_done: Array[int] = []
	for i in range(fridge_items.size()):
		if fridge_items[i]["cleared"]: f_done.append(i)
	var z_done: Array[int] = []
	for i in range(freezer_items.size()):
		if freezer_items[i]["cleared"]: z_done.append(i)
	var p_done: Array[int] = []
	for i in range(pantry_items.size()):
		if pantry_items[i]["cleared"]: p_done.append(i)
	var d_done: Array[int] = []
	for i in range(dirty_dishes.size()):
		if dirty_dishes[i]["washed"]: d_done.append(i)
	var s_done: Array[int] = []
	for i in range(sticky_spills.size()):
		if sticky_spills[i]["wiped"]: s_done.append(i)
	return {"fridge": f_done, "freezer": z_done, "pantry": p_done, "dishes": d_done, "spills": s_done}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	for idx_v in d.get("fridge", []):
		var i := int(idx_v)
		if i >= 0 and i < fridge_items.size() and not fridge_items[i]["cleared"]:
			fridge_items[i]["cleared"] = true
			fridge_cleared_total += 1
			(fridge_items[i]["body"] as CollisionObject3D).collision_layer = 0
			(fridge_items[i]["node"] as Node3D).visible = false
	for idx_v in d.get("freezer", []):
		var i := int(idx_v)
		if i >= 0 and i < freezer_items.size() and not freezer_items[i]["cleared"]:
			freezer_items[i]["cleared"] = true
			freezer_cleared_total += 1
			(freezer_items[i]["body"] as CollisionObject3D).collision_layer = 0
			(freezer_items[i]["node"] as Node3D).visible = false
	for idx_v in d.get("pantry", []):
		var i := int(idx_v)
		if i >= 0 and i < pantry_items.size() and not pantry_items[i]["cleared"]:
			pantry_items[i]["cleared"] = true
			pantry_cleared_total += 1
			(pantry_items[i]["body"] as CollisionObject3D).collision_layer = 0
			(pantry_items[i]["node"] as Node3D).visible = false
	for idx_v in d.get("dishes", []):
		var i := int(idx_v)
		if i >= 0 and i < dirty_dishes.size() and not dirty_dishes[i]["washed"]:
			dirty_dishes[i]["washed"] = true
			dishes_washed_total += 1
			(dirty_dishes[i]["body"] as CollisionObject3D).collision_layer = 0
			(dirty_dishes[i]["node"] as Node3D).visible = false
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.13
			cm.bottom_radius = 0.12
			cm.height = 0.022
			cm.material = _mat(Color("f4f3ee"), 0.16)
			mi.mesh = cm
			mi.position = Vector3(8.52, FLOOR_Y + 0.94 + float(dishes_washed_total - 1) * 0.025, 3.92)
			_clean_dishes_root.add_child(mi)
	for idx_v in d.get("spills", []):
		var i := int(idx_v)
		if i >= 0 and i < sticky_spills.size() and not sticky_spills[i]["wiped"]:
			sticky_spills[i]["wiped"] = true
			spills_wiped_total += 1
			(sticky_spills[i]["body"] as CollisionObject3D).collision_layer = 0
			(sticky_spills[i]["node"] as Node3D).visible = false
	_update_appliance_labels()
	_cleared_emitted = is_complete()
	progress_changed.emit()
