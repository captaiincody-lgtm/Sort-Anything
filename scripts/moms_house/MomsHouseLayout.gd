class_name MomsHouseLayout
extends Node3D

## Clean architectural shell of Helen's modest 1970s/80s suburban ranch house (Section 1 — NO clutter yet).
## Rooms & Fantasy Echoes:
##   - Entryway & Living Room    (echoes Button Parlour & Bookshop)
##   - Kitchen & Dining Nook     (echoes Potion Pantry)
##   - Back Utility Porch        (Deep Freezer + direct path to Dumpster)
##   - Central Hallway
##   - Bathroom                  (echoes Potion Pantry Medicine Cabinet)
##   - Alice's Old Bedroom       (echoes Candy Room & Aquarium)
##   - Helen's Master Bedroom    (final emotional space)

const Craft := preload("res://scripts/moms_house/HouseCraft.gd")
const Furnishings := preload("res://scripts/moms_house/HouseFurnishings.gd")
const Trim := preload("res://scripts/moms_house/HouseTrim.gd")
const FLOOR_Y := 0.24
const WALL_H := 2.75
const CEIL_Y := FLOOR_Y + WALL_H

var doors: Array[Dictionary] = [] # {id, name, pivot, is_open, closed_yaw, open_yaw, tween}
var helen_spawn_pos := Vector3(-4.2, FLOOR_Y, 4.2)


func build() -> void:
	_build_floors_and_ceilings()
	_build_exterior_shell_and_roof()
	_build_interior_walls_and_doors()
	_build_room_fixtures()
	_build_interior_lights()
	Trim.new(self).build()
	Furnishings.new(self).build()


func _mat(col: Color, rough := 0.80, metal := 0.0, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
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


func _wall_x(x1: float, x2: float, z: float, mat: Material, h := WALL_H, y0 := FLOOR_Y, thick := 0.16) -> void:
	var w := absf(x2 - x1)
	if w < 0.02:
		return
	_box(Vector3(w, h, thick), Vector3((x1 + x2) * 0.5, y0 + h * 0.5, z), mat)


func _wall_z(z1: float, z2: float, x: float, mat: Material, h := WALL_H, y0 := FLOOR_Y, thick := 0.16) -> void:
	var d := absf(z2 - z1)
	if d < 0.02:
		return
	_box(Vector3(thick, h, d), Vector3(x, y0 + h * 0.5, (z1 + z2) * 0.5), mat)


func _add_hinged_door(id: String, display_name: String, hinge_pos: Vector3, width: float, closed_yaw: float, swing_rad: float, wood_col := Color("6d533d")) -> void:
	var pivot := Node3D.new()
	pivot.position = hinge_pos
	pivot.rotation.y = closed_yaw
	add_child(pivot)

	var body := StaticBody3D.new()
	body.collision_layer = 1 | 4
	body.set_meta("moms_door_id", id)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 2.12, 0.07)
	col.shape = bs
	col.position = Vector3(width * 0.5, 1.06, 0.0)
	body.add_child(col)

	var leaf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 2.12, 0.06)
	bm.material = _mat(wood_col, 0.65)
	leaf.mesh = bm
	leaf.position = Vector3(width * 0.5, 1.06, 0.0)
	body.add_child(leaf)

	# Brass doorknob
	var knob_mat := _mat(Color("b89854"), 0.28, 0.82)
	for side in [-0.05, 0.05]:
		var knob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.032
		sm.height = 0.064
		sm.material = knob_mat
		knob.mesh = sm
		knob.position = Vector3(width - 0.10, 0.96, side)
		body.add_child(knob)

	pivot.add_child(body)
	Trim.new(self).door(pivot, width, id == "front_door")
	doors.append({
		"id": id,
		"name": display_name,
		"pivot": pivot,
		"is_open": false,
		"closed_yaw": closed_yaw,
		"open_yaw": closed_yaw + swing_rad,
		"tween": null,
	})


func toggle_door(door_id: String) -> bool:
	for d in doors:
		if str(d["id"]) == door_id:
			d["is_open"] = not bool(d["is_open"])
			if d["tween"] != null and (d["tween"] as Tween).is_valid():
				(d["tween"] as Tween).kill()
			var tw := create_tween()
			var target_yaw: float = d["open_yaw"] if d["is_open"] else d["closed_yaw"]
			tw.tween_property(d["pivot"], "rotation:y", target_yaw, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			d["tween"] = tw
			SoundManager.play_sfx("door_open", 0.96 if d["is_open"] else 0.84, -6.0)
			return bool(d["is_open"])
	return false


func get_door_info(door_id: String) -> Dictionary:
	for d in doors:
		if str(d["id"]) == door_id:
			return d
	return {}


func _build_floors_and_ceilings() -> void:
	var foundation := _mat(Color("66635d"), 0.92)
	var carpet := Craft.surface(8, "9b7960", 1)
	var linoleum := Craft.surface(5, "dad1aa", 0.41)
	var hall_wood := Craft.surface(4, "925a35", 0.175)
	var bath_tile := Craft.surface(5, "a7bea3", 0.15)
	var alice_carpet := Craft.surface(8, "907386", 1)
	var master_carpet := Craft.surface(8, "7e7565", 1)
	var porch_conc := Craft.surface(8, "897e75", 1)
	var ceiling_mat := _mat(Color("dbd7ce"), 0.92)

	# Solid concrete foundation slab under main house (X in [-9, 9], Z in [-7.5, 7.5])
	_box(Vector3(18.2, FLOOR_Y, 15.2), Vector3(0.0, FLOOR_Y * 0.5, 0.0), foundation)

	# Room-specific floor surfaces (thin overlays at FLOOR_Y + 0.008)
	# Living Room
	_box(Vector3(10.0, 0.02, 6.5), Vector3(-4.0, FLOOR_Y + 0.01, 4.25), carpet, false)
	# Kitchen & Dining
	_box(Vector3(8.0, 0.02, 7.0), Vector3(5.0, FLOOR_Y + 0.01, 4.0), linoleum, false)
	# Central Hallway + East Hall Spur
	_box(Vector3(3.0, 0.02, 8.5), Vector3(-0.5, FLOOR_Y + 0.01, -3.25), hall_wood, false)
	_box(Vector3(3.4, 0.02, 1.8), Vector3(2.6, FLOOR_Y + 0.01, -2.9), hall_wood, false)
	# Bathroom
	_box(Vector3(3.1, 0.02, 3.7), Vector3(2.55, FLOOR_Y + 0.01, -5.65), bath_tile, false)
	# Alice's Old Childhood Bedroom
	_box(Vector3(7.0, 0.02, 8.5), Vector3(-5.5, FLOOR_Y + 0.01, -3.25), alice_carpet, false)
	# Helen's Master Bedroom
	_box(Vector3(4.8, 0.02, 5.0), Vector3(6.6, FLOOR_Y + 0.01, -5.0), master_carpet, false)
	# Back Utility Porch (semi-enclosed nook at X in [4.2, 8.9], Z in [-2.5, 0.5])
	_box(Vector3(4.8, 0.02, 3.0), Vector3(6.55, FLOOR_Y + 0.01, -1.0), porch_conc, false)

	# Front Porch concrete deck (X in [-4.5, 0.2], Z in [7.5, 9.2]) + smooth ramp/steps down to walkway
	_box(Vector3(4.7, FLOOR_Y, 1.75), Vector3(-2.15, FLOOR_Y * 0.5, 8.38), porch_conc)
	var step_ramp := StaticBody3D.new()
	step_ramp.collision_layer = 1
	step_ramp.position = Vector3(-2.2, FLOOR_Y * 0.5, 9.55)
	step_ramp.rotation.x = atan2(FLOOR_Y, 0.85)
	var sr_col := CollisionShape3D.new()
	var sr_bs := BoxShape3D.new()
	sr_bs.size = Vector3(1.6, 0.12, 1.0)
	sr_col.shape = sr_bs
	step_ramp.add_child(sr_col)
	add_child(step_ramp)
	_box(Vector3(1.6, 0.12, 0.42), Vector3(-2.2, 0.06, 9.48), porch_conc, false)

	# Back Utility Porch steps down to East side yard / dumpster (X = 9.0..9.8, Z = -1.0)
	var back_ramp := StaticBody3D.new()
	back_ramp.collision_layer = 1
	back_ramp.position = Vector3(9.35, FLOOR_Y * 0.5, -1.0)
	back_ramp.rotation.z = -atan2(FLOOR_Y, 0.85)
	var br_col := CollisionShape3D.new()
	var br_bs := BoxShape3D.new()
	br_bs.size = Vector3(1.0, 0.12, 1.5)
	br_col.shape = br_bs
	back_ramp.add_child(br_col)
	add_child(back_ramp)
	_box(Vector3(0.45, 0.12, 1.4), Vector3(9.28, 0.06, -1.0), porch_conc, false)

	# Flat interior ceiling across house
	_box(Vector3(18.3, 0.18, 15.3), Vector3(0.0, CEIL_Y + 0.09, 0.0), ceiling_mat)


func _side_window(x: float, z: float, w: float, siding: Material, glass: Material) -> void:
	_wall_z(z-w*.5, z+w*.5, x, siding, .85)
	_wall_z(z-w*.5, z+w*.5, x, siding, .45, FLOOR_Y+2.30)
	_box(Vector3(.055,1.45,w), Vector3(x,FLOOR_Y+1.575,z),glass)


func _build_exterior_shell_and_roof() -> void:
	var siding := Craft.surface(6, "73887b", 0.15)
	var trim := _mat(Color("d3d0c6"), 0.76)
	var roof := _mat(Color("343230"), 0.92)
	var brick := Craft.surface(7, "884734", 0.105)
	var glass := _mat(Color("6e8591"), 0.16, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.16
	glass.metallic_specular = .075

	# South Front Wall (Z = 7.5) with Front Door opening (X in [-2.75, -1.65]) & Living Room picture window (X in [-7.2, -4.4])
	_wall_x(-9.0, -7.2, 7.5, siding)
	_wall_x(-7.2, -4.4, 7.5, siding, 0.85, FLOOR_Y) # under picture window
	_wall_x(-7.2, -4.4, 7.5, siding, 0.45, FLOOR_Y + 2.30) # above picture window
	_box(Vector3(2.8, 1.45, 0.06), Vector3(-5.8, FLOOR_Y + 1.575, 7.5), glass)
	_wall_x(-4.4, -2.75, 7.5, siding)
	_wall_x(-2.75, -1.65, 7.5, siding, WALL_H - 2.12, FLOOR_Y + 2.12) # transom above front door
	_wall_x(-1.65, 1.58, 7.5, siding)
	_wall_x(1.58, 3.98, 7.5, siding, .85)
	_wall_x(1.58, 3.98, 7.5, siding, .45, FLOOR_Y+2.30)
	_box(Vector3(2.4,1.45,.06), Vector3(2.78,FLOOR_Y+1.575,7.5),glass)
	_wall_x(3.98, 9.0, 7.5, siding)

	# North Back Wall (Z = -7.5)
	_wall_x(-9.0, 9.0, -7.5, siding)

	# West Wall (X = -9.0)
	_wall_z(-7.5, -4.0, -9.0, siding)
	_wall_z(-2.0, 7.5, -9.0, siding)
	_side_window(-9.0, -3.0, 2.0, siding, glass)

	# East Wall (X = 9.0) — open at Back Utility Porch (Z in [-2.5, 0.5]) so you can walk out to the dumpster!
	_wall_z(-7.5, -5.5, 9.0, siding)
	_wall_z(-3.7, -2.5, 9.0, siding)
	_side_window(9.0, -4.6, 1.8, siding, glass)
	_wall_z(0.5, 7.5, 9.0, siding)

	# Front Porch overhang & 2 weathered wood posts
	_box(Vector3(5.0, 0.16, 2.0), Vector3(-2.15, CEIL_Y + 0.02, 8.5), trim, false)
	for px in [-4.3, 0.0]:
		_box(Vector3(0.16, WALL_H, 0.16), Vector3(px, FLOOR_Y + WALL_H * 0.5, 9.12), trim)

	# Pitched Gable Shingle Roof over the entire ranch
	for side in [-1.0, 1.0]:
		_box(Vector3(19.4, 0.24, 9.2), Vector3(0.0, CEIL_Y + 1.38, side * 4.15), roof, false, Vector3(side * 0.30, 0.0, 0.0))
	# Brick chimney rising from Living Room fireplace
	_box(Vector3(1.1, 2.2, 1.1), Vector3(-8.4, CEIL_Y + 1.4, 4.2), brick, false)

	# Front Door (hinged at X = -2.75, Z = 7.5, swings inward into Living Room)
	_add_hinged_door("front_door", "Front Door", Vector3(-2.75, FLOOR_Y, 7.5), 1.06, 0.0, 1.45, Color("5a4434"))


func _build_interior_walls_and_doors() -> void:
	var living_wall := _mat(Color("cfc7b6"), 0.86)
	var kitchen_wall := _mat(Color("d6cfbc"), 0.82)
	var hall_wall := _mat(Color("c6bfb0"), 0.88)
	var bath_wall := _mat(Color("b9ccc4"), 0.72)
	var alice_wall := _mat(Color("c7bfd1"), 0.88)

	# Living Room / Kitchen divider (X = 1.0, Z from 1.0 to 7.5, wide archway Z in [3.2, 5.4])
	_wall_z(1.0, 3.2, 1.0, living_wall)
	_wall_z(5.4, 7.5, 1.0, living_wall)
	_wall_z(3.2, 5.4, 1.0, living_wall, 0.55, FLOOR_Y + 2.20)

	# South wall of Alice's Old Bedroom / North wall of Living Room (Z = 1.0, X from -9.0 to -2.0)
	_wall_x(-9.0, -2.0, 1.0, living_wall)
	# Archway from Living Room into Central Hallway (Z = 1.0, X from -2.0 to 1.0 -> open gap X in [-1.7, -0.3])
	_wall_x(-0.3, 1.0, 1.0, hall_wall)
	_wall_x(-2.0, -0.3, 1.0, hall_wall, 0.55, FLOOR_Y + 2.20)

	# West wall of Central Hallway / East wall of Alice's Old Bedroom (X = -2.0, Z from -7.5 to 1.0)
	# Doorway into Alice's Old Bedroom at Z in [-4.72, -3.68]
	_wall_z(-7.5, -4.72, -2.0, alice_wall)
	_wall_z(-3.68, 1.0, -2.0, hall_wall)
	_wall_z(-4.72, -3.68, -2.0, hall_wall, WALL_H - 2.12, FLOOR_Y + 2.12)
	_add_hinged_door("alice_bedroom_door", "Alice's Old Bedroom", Vector3(-2.0, FLOOR_Y, -3.68), 0.98, PI * 0.5, 1.45, Color("c9c2b8"))

	# South wall of Kitchen / Back Utility Porch divider (Z = 0.5, X from 1.0 to 9.0)
	# Back Kitchen Door at X in [5.68, 6.72]
	_wall_x(1.0, 5.68, 0.5, kitchen_wall)
	_wall_x(6.72, 9.0, 0.5, kitchen_wall)
	_wall_x(5.68, 6.72, 0.5, kitchen_wall, WALL_H - 2.12, FLOOR_Y + 2.12)
	_add_hinged_door("back_door", "Back Porch Door", Vector3(5.68, FLOOR_Y, 0.5), 1.00, 0.0, 1.45, Color("7b6b58"))

	# Hallway / Kitchen-Porch divider (X = 1.0, Z from -2.2 to 1.0)
	_wall_z(-2.2, 1.0, 1.0, hall_wall)
	# North wall of Back Porch / South wall of Hall Spur & Master Bedroom (Z = -2.2, X from 1.0 to 9.0 -> wait: Master Bedroom starts at Z = -2.5)
	_wall_x(1.0, 4.2, -2.2, hall_wall)
	_wall_x(4.2, 9.0, -2.5, hall_wall)

	# Bathroom enclosure (X in [1.0, 4.2], Z in [-7.5, -3.8])
	# Bathroom door on South wall (Z = -3.8, X in [1.85, 2.85])
	_wall_z(-7.5, -3.8, 1.0, bath_wall)
	_wall_z(-7.5, -3.8, 4.2, bath_wall)
	_wall_x(1.0, 1.85, -3.8, bath_wall)
	_wall_x(2.85, 4.2, -3.8, bath_wall)
	_wall_x(1.85, 2.85, -3.8, bath_wall, WALL_H - 2.12, FLOOR_Y + 2.12)
	_add_hinged_door("bathroom_door", "Bathroom", Vector3(2.85, FLOOR_Y, -3.8), 0.96, PI, -1.45, Color("d4d0c8"))

	# Helen's Master Bedroom West wall (X = 4.2, Z from -3.8 to -2.5 -> Doorway at Z in [-3.65, -2.65])
	_wall_z(-3.65, -2.65, 4.2, hall_wall, WALL_H - 2.12, FLOOR_Y + 2.12)
	_add_hinged_door("master_bedroom_door", "Mom's Bedroom", Vector3(4.2, FLOOR_Y, -3.65), 0.96, -PI * 0.5, 1.45, Color("c9c2b8"))


func _build_room_fixtures() -> void:
	var oak := Craft.surface(4, "925b36", 0.27)
	var counter := _mat(Color("bdb7a6"), 0.48)
	var steel := _mat(Color("8a8f94"), 0.28, 0.78)
	var brick := Craft.surface(7, "884734", 0.105)
	var dark_wood := _mat(Color("3f2c1f"), 0.64)
	var porcelain := _mat(Color("eae7e0"), 0.20)
	var fabric_chair := _mat(Color("5b4d44"), 0.92)
	var bed_sheet := _mat(Color("c8c3ba"), 0.90)
	var alice_bed_sheet := _mat(Color("9d8eb0"), 0.90)

	# --- 1. LIVING ROOM FIXTURES ---
	# Brick fireplace & oak mantel along West wall
	_box(Vector3(0.75, 1.35, 2.2), Vector3(-8.55, FLOOR_Y + 0.675, 4.2), brick)
	_box(Vector3(0.92, 0.12, 2.45), Vector3(-8.48, FLOOR_Y + 1.40, 4.2), dark_wood, false)
	# Built-in sagging oak bookshelves (echo of the Bookshop)
	for bz in [1.85, 6.35]:
		_box(Vector3(0.45, 2.1, 1.55), Vector3(-8.68, FLOOR_Y + 1.05, bz), oak).get_child(1).hide()
	# Lived-in Sofa (where Helen is nearby)
	if ResourceLoader.exists("res://assets/models/moms_house/sofa.glb"):
		var sofa := AssetHelper.instantiate_glb("res://assets/models/moms_house/sofa.glb", Vector3.ONE)
		sofa.position = Vector3(-4.2, FLOOR_Y, 2.2)
		add_child(sofa)
	# Armchair & old CRT TV console
	_box(Vector3(0.95, 0.44, 0.92), Vector3(-6.2, FLOOR_Y + 0.22, 5.2), _mat(Color("874f40")))
	_box(Vector3(0.95, 0.82, 0.22), Vector3(-6.2, FLOOR_Y + 0.65, 5.56), fabric_chair, false)
	_box(Vector3(1.15, 0.58, 0.56), Vector3(-2.6, FLOOR_Y + 0.29, 1.55), dark_wood)
	_box(Vector3(0.72, 0.56, 0.46), Vector3(-2.6, FLOOR_Y + 0.86, 1.55), _mat(Color("222428"), 0.45))

	# --- 2. KITCHEN & DINING FIXTURES (echo of Potion Pantry) ---
	# L-shaped lower cabinets & countertops along East (X = 8.55) and South (Z = 7.05) walls
	_box(Vector3(0.72, 0.86, 5.4), Vector3(8.54, FLOOR_Y + 0.43, 4.3), oak)
	_box(Vector3(0.76, 0.06, 5.44), Vector3(8.52, FLOOR_Y + 0.89, 4.3), counter, false)
	_box(Vector3(4.2, 0.86, 0.72), Vector3(6.4, FLOOR_Y + 0.43, 7.04), oak)
	_box(Vector3(4.24, 0.06, 0.76), Vector3(6.4, FLOOR_Y + 0.89, 7.02), counter, false)
	# Upper wall cabinets
	_box(Vector3(0.42, 0.84, 3.2), Vector3(8.68, FLOOR_Y + 1.88, 5.4), oak, false)
	# Stainless double sink & electric stove
	_box(Vector3(0.56, 0.04, 0.96), Vector3(8.50, FLOOR_Y + 0.925, 4.6), steel, false)
	_box(Vector3(0.76, 0.88, 0.82), Vector3(8.50, FLOOR_Y + 0.44, 2.9), _mat(Color("d8d5cc"), 0.35))
	# Refrigerator (loaded from Blender GLB)
	if ResourceLoader.exists("res://assets/models/moms_house/fridge.glb"):
		var fridge := AssetHelper.instantiate_glb("res://assets/models/moms_house/fridge.glb", Vector3.ONE)
		fridge.position = Vector3(8.46, FLOOR_Y, 1.45)
		fridge.rotation.y = -PI * 0.5
		add_child(fridge)
	# Simple kitchen dining table
	_box(Vector3(1.65, 0.08, 1.05), Vector3(4.2, FLOOR_Y + 0.76, 4.8), oak)
	for lx in [-0.7, 0.7]:
		for lz in [-0.42, 0.42]:
			_box(Vector3(0.08, 0.74, 0.08), Vector3(4.2 + lx, FLOOR_Y + 0.37, 4.8 + lz), oak, false)

	# --- 3. BACK UTILITY PORCH (Chest Deep Freezer) ---
	if ResourceLoader.exists("res://assets/models/moms_house/deep_freezer.glb"):
		var df := AssetHelper.instantiate_glb("res://assets/models/moms_house/deep_freezer.glb", Vector3.ONE)
		df.position = Vector3(6.4, FLOOR_Y, -1.95)
		add_child(df)

	# --- 4. BATHROOM FIXTURES (echo of Potion Pantry Medicine Cabinet) ---
	# Vanity cabinet + sink + wall mirrored medicine cabinet
	_box(Vector3(1.05, 0.82, 0.56), Vector3(3.45, FLOOR_Y + 0.41, -4.22), oak)
	_box(Vector3(1.08, 0.06, 0.58), Vector3(3.45, FLOOR_Y + 0.84, -4.22), porcelain, false)
	_box(Vector3(0.72, 0.84, 0.12), Vector3(3.45, FLOOR_Y + 1.56, -3.92), _mat(Color("c6d4d8"), 0.08, 0.85), false)
	# Porcelain Toilet (loaded from Blender GLB)
	if ResourceLoader.exists("res://assets/models/moms_house/toilet.glb"):
		var toilet := AssetHelper.instantiate_glb("res://assets/models/moms_house/toilet.glb", Vector3.ONE)
		toilet.position = Vector3(1.65, FLOOR_Y, -4.55)
		toilet.rotation.y = PI * 0.5
		add_child(toilet)
	# Alcove Tub / Shower at North end of Bathroom
	_box(Vector3(2.9, 0.54, 1.02), Vector3(2.6, FLOOR_Y + 0.27, -6.92), porcelain)

	# --- 5. ALICE'S OLD CHILDHOOD BEDROOM (echo of Candy Room & Aquarium) ---
	# Twin bed frame
	_box(Vector3(1.18, 0.42, 2.02), Vector3(-7.9, FLOOR_Y + 0.21, -5.8), dark_wood)
	_box(Vector3(1.12, 0.22, 1.94), Vector3(-7.9, FLOOR_Y + 0.50, -5.8), alice_bed_sheet, false)
	# Empty wooden corner stand where the neglected fish tank sat
	_box(Vector3(1.05, 0.78, 0.52), Vector3(-3.2, FLOOR_Y + 0.39, -6.95), dark_wood)
	# Childhood dresser
	_box(Vector3(1.25, 0.88, 0.54), Vector3(-5.6, FLOOR_Y + 0.44, -7.12), oak)

	# --- 6. HELEN'S MASTER BEDROOM ---
	# Queen bed frame + heavy drawn window curtains + wooden dresser
	_box(Vector3(1.85, 0.46, 2.15), Vector3(7.45, FLOOR_Y + 0.23, -5.9), dark_wood)
	_box(Vector3(1.78, 0.24, 2.06), Vector3(7.45, FLOOR_Y + 0.54, -5.9), bed_sheet, false)
	_box(Vector3(1.45, 0.92, 0.56), Vector3(5.3, FLOOR_Y + 0.46, -7.08), dark_wood)


var interior_lights: Array[OmniLight3D] = []


func _build_interior_lights() -> void:
	interior_lights.clear()
	# Muted, grounded household overhead ceiling fixtures (soft warm-white, slightly dim)
	var fixtures := [
		Vector3(-4.2, CEIL_Y - 0.14, 4.2),   # Living Room
		Vector3(5.2, CEIL_Y - 0.14, 4.2),    # Kitchen
		Vector3(-0.5, CEIL_Y - 0.14, -2.8),  # Hallway
		Vector3(2.6, CEIL_Y - 0.14, -5.4),   # Bathroom
		Vector3(-5.5, CEIL_Y - 0.14, -4.2),  # Alice's Old Room
		Vector3(6.6, CEIL_Y - 0.14, -4.8),   # Helen's Bedroom
		Vector3(6.5, CEIL_Y - 0.14, -1.0),   # Back Utility Porch
	]
	var dome_mat := _mat(Color("f4eedc"), 0.85, 0.0, Color("f6c786"), 1.15)
	for fp in fixtures:
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.18
		sm.height = 0.14
		sm.material = dome_mat
		dome.mesh = sm
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dome.position = fp
		add_child(dome)

		var lgt := OmniLight3D.new()
		lgt.position = fp - Vector3(0.0, 0.22, 0.0)
		lgt.light_color = Color("f2e4c8")
		lgt.light_energy = 1.15
		lgt.omni_range = 5.7 if fp.x != 2.6 else 3.45
		lgt.omni_attenuation = 1.45
		lgt.light_specular = .09
		lgt.shadow_enabled = fp.x in [-4.2,5.2,-5.5,6.6]
		lgt.shadow_blur = 2.0
		lgt.distance_fade_enabled = true
		lgt.distance_fade_begin = 10
		lgt.distance_fade_shadow = 6
		lgt.distance_fade_length = 3
		add_child(lgt)
		interior_lights.append(lgt)


func set_warmth_ratio(t: float) -> void:
	var k := clampf(t, 0.0, 1.0)
	var energy := lerpf(1.42, 1.8, k)
	var col := Color("ffdcb2").lerp(Color("ffe3bc"), k)
	for lgt in interior_lights:
		if is_instance_valid(lgt):
			lgt.light_energy = energy
			lgt.light_color = col


func get_room_name_at(pos: Vector3) -> String:
	if pos.z > 9.3:
		return "Driveway & Street"
	if pos.z > 7.5:
		return "Front Porch"
	if pos.x > 9.0 or pos.x < -9.0 or pos.z < -7.5:
		return "Outside Yard"
	if pos.x >= 4.2 and pos.z >= -2.5 and pos.z <= 0.5:
		return "Back Utility Porch"
	if pos.x >= 1.0 and pos.z >= 0.5:
		return "Kitchen & Dining"
	if pos.x < 1.0 and pos.z >= 1.0:
		return "Living Room"
	if pos.x < -2.0 and pos.z < 1.0:
		return "Alice's Old Bedroom"
	if pos.x >= 1.0 and pos.x <= 4.2 and pos.z < -3.8:
		return "Bathroom"
	if pos.x > 4.2 and pos.z < -2.5:
		return "Mom's Bedroom"
	return "Hallway"
