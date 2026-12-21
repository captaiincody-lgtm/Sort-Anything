class_name NeighborhoodExterior
extends Node3D

## Overcast late-afternoon autumn suburban neighborhood surrounding Helen's house.
## Contrasts Helen's overgrown yard with neatly mowed neighboring yards, plus Alice's
## parked hatchback car and the forest-green rental roll-off dumpster in the driveway.

var dumpster_node: Node3D
var car_node: Node3D


func build() -> void:
	_build_ground_and_street()
	_build_neighbor_houses()
	_build_fences_and_yard_details()
	preload("res://scripts/moms_house/AutumnYard.gd").new(self).build()
	_build_utility_poles()
	_build_car_and_dumpster()


func _mat(col: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, collide := true, rot := Vector3.ZERO) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	if not collide:
		mi.position = pos
		mi.rotation = rot
		add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation = rot
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	sb.add_child(mi)
	add_child(sb)
	return sb


func _build_ground_and_street() -> void:
	var mowed_grass := _mat(Color("556643"), 0.94)
	var overgrown_grass := preload("res://scripts/moms_house/HouseCraft.gd").surface(8,"586136")
	var asphalt := _mat(Color("2e3034"), 0.90)
	var stripe := _mat(Color("a39158"), 0.82)
	var concrete := _mat(Color("8a8882"), 0.88)
	var dark_concrete := _mat(Color("76746f"), 0.90)

	# Broad neighborhood terrain plane
	_box(Vector3(140.0, 0.3, 120.0), Vector3(0.0, -0.15, 6.0), mowed_grass)

	# Helen's slightly patchy, darker overgrown lot (X in [-13.5, 13.5], Z in [-18, 17.5])
	_box(Vector3(27.0, 0.04, 35.5), Vector3(0.0, 0.01, -0.25), overgrown_grass, false)

	# Concrete Sidewalk along the street (Z = 18.2)
	_box(Vector3(120.0, 0.08, 1.65), Vector3(0.0, 0.04, 18.2), concrete, false)
	# Street Curb (Z = 19.25)
	_box(Vector3(120.0, 0.14, 0.24), Vector3(0.0, 0.07, 19.25), dark_concrete, false)
	# Weathered Asphalt Street (Z = 23.6)
	_box(Vector3(120.0, 0.06, 8.6), Vector3(0.0, 0.02, 23.6), asphalt, false)
	# Faded dashed yellow center line
	for x_s in range(-44, 48, 6):
		_box(Vector3(2.8, 0.07, 0.14), Vector3(float(x_s), 0.025, 23.6), stripe, false)

	# Helen's Concrete Driveway (East side, X in [4.6, 10.6], Z from 5.0 to 19.4)
	_box(Vector3(6.0, 0.06, 14.6), Vector3(7.6, 0.03, 12.1), concrete, false)
	# Cracked Front Walkway from sidewalk up to Front Porch steps (X = -2.2, Z from 9.2 to 18.0)
	_box(Vector3(1.55, 0.06, 8.8), Vector3(-2.2, 0.03, 13.6), concrete, false)

	# Invisible neighborhood perimeter boundary so Alice stays near the house & street
	_box(Vector3(34.0, 4.0, 0.4), Vector3(0.0, 2.0, 22.0), asphalt, true).get_child(1).visible = false
	_box(Vector3(34.0, 4.0, 0.4), Vector3(0.0, 2.0, -17.5), asphalt, true).get_child(1).visible = false
	_box(Vector3(0.4, 4.0, 40.0), Vector3(-15.5, 2.0, 2.0), asphalt, true).get_child(1).visible = false
	_box(Vector3(0.4, 4.0, 40.0), Vector3(15.5, 2.0, 2.0), asphalt, true).get_child(1).visible = false


func _build_neighbor_houses() -> void:
	# Distant suburban ranch neighbors: left, right, and 3 across the street
	var specs := [
		{"pos": Vector3(-24.0, 0.0, 0.5), "siding": Color("9b9487"), "roof": Color("3b3838"), "rot_y": 0.0},
		{"pos": Vector3(24.5, 0.0, 1.0), "siding": Color("86949b"), "roof": Color("34393f"), "rot_y": 0.0},
		{"pos": Vector3(-20.0, 0.0, 38.0), "siding": Color("a48d7e"), "roof": Color("3f3632"), "rot_y": PI},
		{"pos": Vector3(0.5, 0.0, 38.5), "siding": Color("8e998c"), "roof": Color("383c39"), "rot_y": PI},
		{"pos": Vector3(21.5, 0.0, 38.0), "siding": Color("9d9688"), "roof": Color("3b3836"), "rot_y": PI},
	]
	var win_mat := _mat(Color("34404a"), 0.22)
	var trim_mat := _mat(Color("d9d6ce"), 0.72)
	for sp in specs:
		var root := Node3D.new()
		root.position = sp["pos"]
		root.rotation.y = sp["rot_y"]
		add_child(root)

		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(14.5, 3.6, 10.5)
		bm.material = _mat(sp["siding"], 0.82)
		body.mesh = bm
		body.position = Vector3(0.0, 1.8, 0.0)
		root.add_child(body)

		# Pitched gable roof
		var roof_mat := _mat(sp["roof"], 0.90)
		for side in [-1.0, 1.0]:
			var slope := MeshInstance3D.new()
			var rbm := BoxMesh.new()
			rbm.size = Vector3(15.4, 0.24, 6.2)
			rbm.material = roof_mat
			slope.mesh = rbm
			slope.position = Vector3(0.0, 4.45, side * 2.65)
			slope.rotation.x = side * 0.34
			root.add_child(slope)

		# Simple street-facing windows & front door
		for wx in [-4.2, 4.2]:
			var w := MeshInstance3D.new()
			var wbm := BoxMesh.new()
			wbm.size = Vector3(2.1, 1.35, 0.14)
			wbm.material = win_mat
			w.mesh = wbm
			w.position = Vector3(wx, 2.0, 5.28)
			root.add_child(w)
		var door := MeshInstance3D.new()
		var dbm := BoxMesh.new()
		dbm.size = Vector3(1.05, 2.2, 0.14)
		dbm.material = trim_mat
		door.mesh = dbm
		door.position = Vector3(0.0, 1.1, 5.28)
		root.add_child(door)


func _build_fences_and_yard_details() -> void:
	var wood_fence := _mat(Color("685b4e"), 0.92)
	var post_mat := _mat(Color("4a3d33"), 0.85)
	var mail_mat := _mat(Color("34393e"), 0.55, 0.45)

	# Weathered backyard wooden privacy fence enclosing Helen's back & side yards
	_box(Vector3(27.0, 1.75, 0.14), Vector3(0.0, 0.875, -16.5), wood_fence)
	_box(Vector3(0.14, 1.75, 23.0), Vector3(-13.4, 0.875, -5.0), wood_fence)
	_box(Vector3(0.14, 1.75, 23.0), Vector3(13.4, 0.875, -5.0), wood_fence)

	# Slightly crooked curb mailbox at the street
	_box(Vector3(0.11, 1.15, 0.11), Vector3(-3.3, 0.57, 17.5), post_mat, true, Vector3(0.0, 0.0, 0.06))
	_box(Vector3(0.24, 0.24, 0.48), Vector3(-3.26, 1.22, 17.5), mail_mat, false, Vector3(0.0, 0.0, 0.06))


func _build_utility_poles() -> void:
	var pole_mat := _mat(Color("4c4036"), 0.92)
	var wire_mat := _mat(Color("1c1d1f"), 0.70)
	var poles := [-24.0, 12.2, 46.0]
	for px in poles:
		_box(Vector3(0.24, 8.6, 0.24), Vector3(px, 4.3, 19.6), pole_mat, false)
		_box(Vector3(1.8, 0.14, 0.14), Vector3(px, 8.1, 19.6), pole_mat, false)
	# Overhead wires spanning along the street
	for wz in [19.0, 20.2]:
		_box(Vector3(72.0, 0.035, 0.035), Vector3(11.0, 8.05, wz), wire_mat, false)


func _build_car_and_dumpster() -> void:
	# Alice's parked hatchback in the driveway
	car_node = StaticBody3D.new()
	car_node.collision_layer = 1 | 4
	car_node.position = Vector3(6.8, 0.05, 13.6)
	car_node.rotation.y = PI * 0.02
	car_node.set_meta("alice_car", true)
	var ccol := CollisionShape3D.new()
	var cbs := BoxShape3D.new()
	cbs.size = Vector3(1.9, 1.5, 4.2)
	ccol.shape = cbs
	ccol.position = Vector3(0.0, 0.75, 0.0)
	car_node.add_child(ccol)
	if ResourceLoader.exists("res://assets/models/moms_house/alice_car.glb"):
		car_node.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/alice_car.glb", Vector3.ONE))
	add_child(car_node)

	# Forest-green rental roll-off dumpster at the top of the driveway (ready for Section 2 trash runs!)
	dumpster_node = StaticBody3D.new()
	dumpster_node.collision_layer = 1 | 4
	dumpster_node.position = Vector3(9.4, 0.05, 8.6)
	dumpster_node.rotation.y = -PI * 0.5
	dumpster_node.set_meta("moms_dumpster", true)
	var dcol := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(2.5, 1.4, 1.6)
	dcol.shape = dbs
	dcol.position = Vector3(0.0, 0.7, 0.0)
	dumpster_node.add_child(dcol)
	if ResourceLoader.exists("res://assets/models/moms_house/dumpster.glb"):
		var dvis := AssetHelper.instantiate_glb("res://assets/models/moms_house/dumpster.glb", Vector3.ONE)
		dumpster_node.add_child(dvis)
		_collect_dumpster_lids(dvis)
	add_child(dumpster_node)


var _dumpster_lids: Array[Node3D] = []


func _collect_dumpster_lids(node: Node) -> void:
	if node is Node3D and node.name.begins_with("Lid"):
		_dumpster_lids.append(node as Node3D)
	for ch in node.get_children():
		_collect_dumpster_lids(ch)


func animate_dumpster_lid() -> void:
	for lid in _dumpster_lids:
		if not is_instance_valid(lid):
			continue
		var base_rx := lid.rotation.x
		var tw := create_tween()
		tw.tween_property(lid, "rotation:x", base_rx - 0.85, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.24)
		tw.tween_property(lid, "rotation:x", base_rx, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
