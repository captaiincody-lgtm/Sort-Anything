class_name Parlour
extends Node3D

## Grandma White's parlour: walls, floor, rugs, furniture and all the Wonderland bits.
## Pieces are vertex-painted GLBs from art_pipeline/parlour.py and notions.py. Colliders are simple boxes.

const HALF_X := 7.0
const HALF_Z := 6.5
const CEIL := 3.4
const TABLE_POS := Vector3(0.0, 0.0, 0.6)
const TABLE_Y := 0.748
# Local X, Z, clearance. Match the service in art_pipeline/keepsakes.py.
const PLACE_SETTINGS := [
	Vector3(-1.293, 0.349, 0.103), Vector3(-0.48, 0.344, 0.103),
	Vector3(0.144, 0.368, 0.103), Vector3(1.195, 0.346, 0.103),
	Vector3(-1.346, -0.35, 0.103), Vector3(-0.77, -0.36, 0.103),
	Vector3(-0.08, -0.36, 0.103), Vector3(0.585, -0.35, 0.103), Vector3(1.328, -0.32, 0.103),
	Vector3(-1.068, 0.024, 0.186), Vector3(1.041, -0.064, 0.19),
	Vector3(-0.401, -0.047, 0.194), Vector3(0.637, -0.044, 0.146),
	Vector3(-0.746, -0.06, 0.105), Vector3(-0.082, 0.322, 0.108),
	Vector3(0.62, 0.36, 0.232), Vector3(-0.85, 0.34, 0.125), Vector3(0.2, -0.08, 0.218)
]
const HUTCH_POS := Vector3(0.0, 0.0, -6.24)
const GRANDMA_POS := Vector3(-9.65, 0.0, -0.6)
const ENTRY := Vector3(-HALF_X, 0, GRANDMA_POS.z)
const SHOP_HALF := 1.67
const SEWING_TABLE_POS := Vector3(-5.21, 0.0, 1.52)
const FIRE_POS := Vector3(6.8, 0.0, 0.0)

static var _paint: ShaderMaterial
static var _finishes := {}

var grandma: GrandmaWhite
var cake: StaticBody3D
var bottle: StaticBody3D
var exit_door: StaticBody3D
var fire_light: OmniLight3D
var flame_tips: Node3D
var pendulum: Node3D
var dormouse: Node3D
var hutch_label: Label3D
var jar_slots: Array[Transform3D] = []
var _clock := 0.0


static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = preload("res://assets/shaders/parlour.gdshader")
	return _paint


static func finish(id: int) -> ShaderMaterial:
	if not _finishes.has(id):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/parlour_finish.gdshader")
		m.set_shader_parameter("finish", id)
		_finishes[id] = m
	return _finishes[id]


static func piece(id: String) -> Node3D:
	var node: Node3D = (load("res://assets/models/parlour/%s.glb" % id) as PackedScene).instantiate()
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = paint()
	return node


func put(id: String, at: Vector3, yaw_deg := 0.0, parent: Node3D = null) -> Node3D:
	var p := piece(id)
	p.position = at
	p.rotation_degrees.y = yaw_deg
	(parent if parent else self).add_child(p)
	return p


func solid(size: Vector3, at: Vector3, yaw_deg := 0.0, meta := "", value: Variant = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation_degrees.y = yaw_deg
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	if meta != "":
		body.collision_layer = 1 | 4
		body.set_meta(meta, value)
	add_child(body)
	return body


func _slab(size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = at
	add_child(mi)


func _rug(size: Vector2, at: Vector3, fin: int, yaw := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.material = finish(fin)
	mi.mesh = pm
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _text(txt: String, at: Vector3, yaw_deg: float, size: int, color: Color, parent: Node3D = null, outline := 0) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.font = CuteUI.get_display_font()
	l.font_size = size
	l.pixel_size = 0.0012
	l.modulate = color
	l.outline_size = outline
	l.outline_modulate = Color("3a1d2b")
	l.position = at
	l.rotation_degrees.y = yaw_deg
	l.double_sided = false
	(parent if parent else self).add_child(l)
	return l


func build() -> void:
	_architecture()
	_hutch()
	_tea_party()
	_grandma_corner()
	_sitting_room()
	_wonderland()
	_lights()


func _seat(at: Vector3, yaw_deg: float, seat: Vector3, back_h: float) -> void:
	## A seat-height block plus a backrest, so buttons left on the cushions can be aimed at.
	solid(seat, at + Vector3(0, seat.y * 0.5, 0), yaw_deg)
	var back := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Vector3(0, 0, -seat.z * 0.5 + 0.1)
	solid(Vector3(seat.x, back_h, 0.2), at + back + Vector3(0, back_h * 0.5, 0), yaw_deg)


# Split only the visible wall. The collision slab stays continuous across the glass.
func _wall_panel(size: Vector3, at: Vector3, window := false) -> void:
	var lower := 0.66 if window else 1.0
	var upper := 2.24 if window else 1.0
	_slab(size + Vector3.UP * lower, at + Vector3.UP * lower * 0.5, finish(1))
	_slab(size + Vector3.UP * (CEIL - upper), at + Vector3.UP * (CEIL + upper) * 0.5, finish(0))
	var inward := Vector3(-signf(at.x), 0, 0) if size.x < size.z else Vector3(0, 0, -signf(at.z))
	inward *= 0.03
	for trim in [[1.0, 0.06, Color("683346")], [2.35, 0.04, Color("c99559")], [CEIL - 0.06, 0.12, Color("783746")]]:
		if window and trim[0] < 2.0: continue
		var tm := StandardMaterial3D.new()
		tm.albedo_color = trim[2]
		tm.roughness = 0.6
		var profile := Vector3(size.x, trim[1], size.z) + inward.abs() * 2.0
		_slab(profile, at + inward + Vector3.UP * float(trim[0]), tm)


func _wall(size: Vector3, at: Vector3, windows: Array) -> void:
	solid(size + Vector3.UP * CEIL, at + Vector3.UP * CEIL * 0.5)
	var axis := Vector3.RIGHT if size.x > size.z else Vector3.BACK
	var normal := Vector3(-axis.z, 0, axis.x)
	if normal.dot(at) > 0: normal = -normal
	var base := at - axis * at.dot(axis)
	var width := size.dot(axis)
	var start := at.dot(axis) - width * 0.5
	var end := start + width
	for center in windows:
		var left := float(center) - 0.62
		_wall_panel(normal.abs() * 0.2 + axis * (left - start), base + axis * (left + start) * 0.5)
		var middle := base + axis * float(center)
		_wall_panel(normal.abs() * 0.2 + axis * 1.24, middle, true)
		var origin := middle + normal * 0.12
		var yaw := rad_to_deg(atan2(normal.x, normal.z))
		put("taffeta_window", origin, yaw)
		var garden := put("queen_garden", origin, yaw)
		# The west window shares its outside corner with the walk-in shop.
		if normal.x > 0.5:
			garden.scale.x = 0.65
		var daylight := paint().duplicate() as ShaderMaterial
		daylight.set_shader_parameter("glow", 0.71)
		for mesh in garden.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override = daylight
		start = left + 1.24
	_wall_panel(normal.abs() * 0.2 + axis * (end - start), base + axis * (end + start) * 0.5)


func _architecture() -> void:
	var w := HALF_X * 2.0
	var d := HALF_Z * 2.0
	# floor & ceiling
	var fl := solid(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, -0.1, 0))
	fl.set_meta("footstep_surface", "wood")
	_slab(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, -0.1, 0), finish(2))
	solid(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, CEIL + 0.1, 0))
	_slab(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, CEIL + 0.1, 0), finish(3))
	# walls: wainscot below, wallpaper above, picture rail & crown moulding
	var north := ENTRY.z - SHOP_HALF
	var south := ENTRY.z + SHOP_HALF
	_wall(Vector3(w, 0, 0.2), Vector3(0, 0, -HALF_Z - 0.1), [-4.8, 4.8])
	_wall(Vector3(w, 0, 0.2), Vector3(0, 0, HALF_Z + 0.1), [])
	_wall(Vector3(0.2, 0, HALF_Z + north), Vector3(-HALF_X - 0.1, 0, (north - HALF_Z) * 0.5), [-4.0])
	_wall(Vector3(0.2, 0, HALF_Z - south), Vector3(-HALF_X - 0.1, 0, (south + HALF_Z) * 0.5), [])
	_wall(Vector3(0.2, 0, d), Vector3(HALF_X + 0.1, 0, 0), [-4.2])
	# ceiling beams
	var beam := StandardMaterial3D.new()
	beam.albedo_color = Color("51283b")
	beam.roughness = 0.7
	for x in [-4.6, -1.6, 1.6, 4.6]:
		_slab(Vector3(0.22, 0.18, d), Vector3(x, CEIL - 0.09, 0), beam)
		for z in [-6.29, 6.29]:
			put("button_garland", Vector3(x, 3.232, z), 180 if z > 0 else 0)
	for z in [-4.82, 4.82, 1.61, -1.61]:
		put("button_garland", Vector3(6.79, 3.232, z), -90)
		if absf(z) > 4:
			put("button_garland", Vector3(-6.79, 3.232, z), 90)
	# rugs
	_rug(Vector2(5.4, 3.4), Vector3(TABLE_POS.x, 0.004, TABLE_POS.z), 4)
	_rug(Vector2(3.0, 3.0), Vector3(-5.6, 0.005, -0.6), 5)
	_rug(Vector2(2.2, 2.6), Vector3(5.5, 0.005, 0.0), 6)
	# exit door (south wall) back to the hallway
	exit_door = StaticBody3D.new()
	exit_door.collision_layer = 1 | 4
	exit_door.position = Vector3(0.0, 0.0, HALF_Z - 0.08)
	exit_door.rotation.y = PI
	exit_door.set_meta("hallway_exit", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.6, 2.6, 0.38)
	dcol.shape = dbox
	dcol.position = Vector3(0, 1.3, 0)
	exit_door.add_child(dcol)
	DoorDesign.mount(exit_door, "button_tin", "BACK TO THE HALLWAY", "", Color(1.0, 0.45, 0.68))
	add_child(exit_door)


func _hutch() -> void:
	put("hutch", HUTCH_POS)
	# back, sides, base and crown only: the drawers have their own colliders
	solid(Vector3(2.7, 2.5, 0.12), HUTCH_POS + Vector3(0, 1.25, -0.2))
	for sx in [-1.0, 1.0]:
		solid(Vector3(0.08, 2.5, 0.5), HUTCH_POS + Vector3(sx * 1.31, 1.25, -0.02))
	solid(Vector3(2.7, 0.17, 0.5), HUTCH_POS + Vector3(0, 0.085, -0.02))
	solid(Vector3(2.7, 0.3, 0.5), HUTCH_POS + Vector3(0, 2.45, -0.02))
	put("haberdashery_trim", HUTCH_POS)
	hutch_label = _text("Grandma's Buttons", HUTCH_POS + Vector3(0, 2.68, 0.388), 0.0, 64, Color("fff1c5"))
	hutch_label.pixel_size = 0.00185
	jar_slots.clear()
	for r in 5:
		for c in 5:
			jar_slots.append(Transform3D(Basis(), HUTCH_POS + Vector3((c - 2) * 0.5, 0.18 + r * 0.44 + 0.016, 0.02)))
	put("parlour_dial", Vector3(-2.15, 0, -6.28))
	put("grandfather_clock", Vector3(-2.15, 0, -6.28))
	solid(Vector3(0.6, 2.3, 0.4), Vector3(-2.15, 1.15, -6.28), 0.0, "parlour_clock")
	pendulum = put("clock_pendulum", Vector3(-2.15, 1.45, -6.1))
	put("bookshelf", Vector3(2.3, 0, -6.3))
	solid(Vector3(1.05, 1.95, 0.36), Vector3(2.3, 0.97, -6.3))


static func tea_clear(point: Vector2, radius: float) -> bool:
	var local := point - Vector2(TABLE_POS.x, TABLE_POS.z)
	for place in PLACE_SETTINGS:
		if local.distance_squared_to(Vector2(place.x, place.y)) < (place.z + radius) * (place.z + radius):
			return false
	return true


func _tea_party() -> void:
	var t := TABLE_POS
	put("tea_table", t)
	put("tea_edging", t)
	solid(Vector3(3.3, 0.76, 1.05), t + Vector3(0, 0.38, 0), 0.0, "tea_table")
	put("high_tea", t)
	dormouse = put("sleepy_tea", t + Vector3(0.2, TABLE_Y, -0.08), 40.0)
	var dm := solid(Vector3(0.3, 0.3, 0.3), t + Vector3(0.2, TABLE_Y + 0.15, -0.08), 0.0, "dormouse")
	dm.collision_layer = 4
	# chairs (mismatched, of course)
	put("tufted_high_back", t + Vector3(-2.05, 0, 0), 90.0)
	put("top_hat", t + Vector3(-2.02, 0.57, 0), 70.0)
	_text("In this style\n10/6", t + Vector3(-1.94, 0.64, 0.095), 70.0, 16, Color("3a1d2b"))
	var hat := solid(Vector3(0.3, 0.3, 0.3), t + Vector3(-2.02, 0.7, 0), 0.0, "top_hat")
	hat.collision_layer = 4
	_seat(t + Vector3(-2.05, 0, 0), 90.0, Vector3(0.8, 0.55, 0.75), 1.3)
	put("chair_a", t + Vector3(2.05, 0, 0), -90.0)
	solid(Vector3(0.5, 1.0, 0.5), t + Vector3(2.05, 0.5, 0))
	for spec in [["chair_b", Vector3(-1.15, 0, 0.98), 180.0], ["chair_d", Vector3(0.95, 0, 0.98), 180.0],
			["chair_d", Vector3(-0.45, 0, -0.98), 0.0], ["chair_b", Vector3(1.15, 0, -0.98), 0.0]]:
		put(spec[0], t + spec[1], spec[2])
		solid(Vector3(0.48, 1.0, 0.46), t + spec[1] + Vector3(0, 0.5, 0))
	# EAT ME cake and DRINK ME bottle
	cake = StaticBody3D.new()
	cake.collision_layer = 1 | 4
	cake.set_meta("eat_me", true)
	cake.position = t + Vector3(0.62, TABLE_Y, 0.36)
	cake.rotation_degrees.y = 20.0
	cake.scale = Vector3.ONE * 1.4
	var ccs := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(0.24, 0.22, 0.24)
	ccs.shape = cbox
	ccs.position.y = 0.1
	cake.add_child(ccs)
	cake.add_child(piece("currant_slice"))
	var eat := _text("EAT ME", Vector3(-0.025, 0.198, 0.008), 0.0, 29, Color("a3274d"), cake)
	eat.pixel_size = 0.0009
	add_child(cake)
	bottle = StaticBody3D.new()
	bottle.collision_layer = 1 | 4
	bottle.set_meta("drink_me", true)
	bottle.position = t + Vector3(-0.85, TABLE_Y, 0.34)
	bottle.rotation_degrees.y = -15.0
	bottle.scale = Vector3.ONE * 1.25
	var bcs := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(0.14, 0.24, 0.14)
	bcs.shape = bbox
	bcs.position.y = 0.11
	bottle.add_child(bcs)
	bottle.add_child(piece("cordial"))
	var drink := _text("DRINK\nME", Vector3(0.03, 0.092, 0.079), 0.0, 22, Color("3a1d2b"), bottle)
	drink.pixel_size = 0.0008
	add_child(bottle)
	# a teacup chandelier over the table
	var ch := put("chandelier", Vector3(t.x, CEIL - 0.75, t.z))
	var rod := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.01
	cm.height = 0.05
	rod.mesh = cm
	ch.add_child(rod)


func _grandma_corner() -> void:
	for id in ["notions_arch", "notions_atelier", "notions_counter"]:
		put(id, ENTRY, 90)
	var sign_label := _text("Grandma White's Notions", ENTRY + Vector3(0.6, 2.947, 0), 90, 66, Color("fff3cd"))
	sign_label.pixel_size = 0.0022
	var lintel := Vector3(0.2, 0.4, SHOP_HALF * 2)
	solid(lintel, ENTRY + Vector3(-0.1, 3.2, 0))
	_slab(lintel, ENTRY + Vector3(-0.1, 3.2, 0), finish(0))
	solid(Vector3(3.52, 0.2, 3.4), ENTRY + Vector3(-1.94, -0.1, 0)).set_meta("footstep_surface", "wood")
	solid(Vector3(3.7, 0.18, 3.4), ENTRY + Vector3(-1.85, 3.05, 0))
	for side in [-1, 1]:
		solid(Vector3(3.7, 3, 0.25), ENTRY + Vector3(-1.85, 1.5, side * 1.7))
		solid(Vector3(0.81, 3, 0.7), ENTRY + Vector3(0.08, 1.5, side * 1.69))
	# The low wing must leave a clear ray to the rabbit.
	solid(Vector3(0.76, 1, 2.14), ENTRY + Vector3(-2.22, 0.5, -0.5), 0, "grandma_shop")
	solid(Vector3(0.76, 0.748, 1), ENTRY + Vector3(-2.22, 0.374, 1.07), 0, "grandma_shop")
	solid(Vector3(0.52, 2.31, 3.2), ENTRY + Vector3(-2.73, 1.155, 0), 0, "grandma_shop")
	grandma = GrandmaWhite.new()
	grandma.position = GRANDMA_POS
	grandma.rotation_degrees.y = 90.0
	add_child(grandma)
	grandma.build(self, ENTRY + Vector3(-2.074, 0.748, 0.97))
	put("sewing_table", SEWING_TABLE_POS)
	solid(Vector3(0.88, 0.745, 0.88), SEWING_TABLE_POS + Vector3(0, 0.3725, 0))
	put("dress_form", Vector3(-6.3, 0, -2.917), 60.0)
	solid(Vector3(0.6, 1.7, 0.6), Vector3(-6.3, 0.85, -2.917))
	put("floor_lamp", Vector3(-6.45, 0, 1.82))
	solid(Vector3(0.5, 1.7, 0.5), Vector3(-6.45, 0.85, 1.82))
	put("sampler", Vector3(-HALF_X + 0.04, 1.7, 2.4), 90.0)
	_text("We're all\nmad here", Vector3(-HALF_X + 0.06, 1.72, 2.4), 90.0, 45, Color("a3274d"))
	put("frame_flamingo", Vector3(-HALF_X + 0.04, 2.004, -2.975), 90.0)


func _sitting_room() -> void:
	put("fireplace", FIRE_POS, -90.0)
	put("notions_hearth", FIRE_POS, -90.0)
	flame_tips = put("teacup_flames", FIRE_POS, -90.0)
	var ember := paint().duplicate() as ShaderMaterial
	ember.set_shader_parameter("glow", 1.65)
	for mesh in flame_tips.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = ember
	solid(Vector3(0.45, 1.3, 2.1), FIRE_POS + Vector3(0.0, 0.65, 0))
	put("mantel_things", FIRE_POS + Vector3(-0.02, 1.25, 0), -90.0)
	var portrait := put("frame_cheshire", Vector3(HALF_X, 2.25, 0.0), -90.0)
	var grin := solid(Vector3(0.1, 0.9, 0.7), portrait.position + Vector3.LEFT * 0.05, 0.0, "cheshire_painting")
	grin.collision_layer = 4
	for side in [-1.0, 1.0]:
		put("tufted_fireside", Vector3(5.2, 0, side * 1.75), -90.0 - side * 35.0)
		_seat(Vector3(5.2, 0, side * 1.75), -90.0 - side * 35.0, Vector3(0.86, 0.55, 0.8), 1.25)
	put("flamingo_lamp", Vector3(6.4, 0, -2.75), -120.0)
	solid(Vector3(0.45, 1.4, 0.45), Vector3(6.4, 0.7, -2.75))
	put("tufted_settee", Vector3(-3.6, 0, 6.0), 180.0)
	_seat(Vector3(-3.6, 0, 6.0), 180.0, Vector3(2.1, 0.56, 0.85), 1.15)
	var plush := put("heart_puppet", Vector3(-3.15, 0.582, 5.92), 196.0)
	var pb := solid(Vector3(0.36, 0.45, 0.2), Vector3(-3.15, 0.811, 5.92), 0.0, "card_plush")
	pb.collision_layer = 4
	plush.rotation_degrees.x = -8.0
	put("side_table", Vector3(-5.15, 0, 6.0))
	solid(Vector3(0.6, 0.65, 0.6), Vector3(-5.15, 0.32, 6.0))
	put("floor_lamp", Vector3(-1.95, 0, 6.15))
	solid(Vector3(0.4, 1.7, 0.4), Vector3(-1.95, 0.85, 6.15))


func _wonderland() -> void:
	put("umbrella_stand", Vector3(-1.15, 0, 6.15))
	solid(Vector3(0.36, 1.3, 0.36), Vector3(-1.15, 0.65, 6.15))
	put("hedgehog", Vector3(-0.85, 0, 5.9), 30.0)
	put("coat_rack", Vector3(1.3, 0, 6.15), 200.0)
	solid(Vector3(0.45, 1.8, 0.45), Vector3(1.3, 0.9, 6.15))
	put("thimble_door", Vector3(4.6, 0, HALF_Z - 0.01), 180.0)
	var td := solid(Vector3(0.6, 0.8, 0.17), Vector3(4.6, 0.4, HALF_Z - 0.085), 0.0, "tiny_door")
	td.collision_layer = 1 | 4
	put("half_painted", Vector3(6.35, 0, 4.4), -140.0)
	solid(Vector3(0.45, 1.2, 0.45), Vector3(6.35, 0.6, 4.4), 0.0, "roses")
	put("spotted_stool", Vector3(3.6, 0, 5.6), 176.0)
	solid(Vector3(0.55, 0.61, 0.55), Vector3(3.6, 0.305, 5.6), 0.0, "caterpillar")


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 22.0
	add_child(sun)
	var chand := OmniLight3D.new()
	chand.position = Vector3(TABLE_POS.x, CEIL - 0.95, TABLE_POS.z)
	chand.light_color = Color(1.0, 0.85, 0.62)
	chand.light_energy = 1.18
	chand.omni_range = 7.5
	chand.shadow_enabled = true
	add_child(chand)
	fire_light = OmniLight3D.new()
	fire_light.position = FIRE_POS + Vector3(-0.6, 0.45, 0)
	fire_light.light_color = Color(1.0, 0.55, 0.25)
	fire_light.light_energy = 1.6
	fire_light.omni_range = 5.0
	add_child(fire_light)
	for spec in [[Vector3(-8.39, 2.16, -0.56), 1.24], [Vector3(-5.62, 2.32, -0.6), 0.69],
			[Vector3(-6.45, 1.45, 1.82), 0.52], [Vector3(-1.95, 1.45, 6.15), 0.8], [Vector3(6.4, 1.3, -2.75), 0.9], [Vector3(0, 2.2, -5.1), 0.57]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = Color(1.0, 0.78, 0.62)
		l.light_energy = float(spec[1])
		l.omni_range = 4.5
		add_child(l)
	# flames in the hearth
	var flames := CPUParticles3D.new()
	flames.position = FIRE_POS + Vector3(-0.26, 0.24, 0)
	flames.amount = 21
	flames.lifetime = 0.8
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames.emission_box_extents = Vector3(0.08, 0.02, 0.28)
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 0.6, 0)
	flames.initial_velocity_min = 0.25
	flames.initial_velocity_max = 0.5
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.2
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.052
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(1.0, 0.6, 0.2)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.5, 0.15)
	sm.material = fm
	flames.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.4))
	ramp.set_color(1, Color(0.9, 0.2, 0.1, 0.0))
	flames.color_ramp = ramp
	add_child(flames)


func _process(delta: float) -> void:
	_clock += delta
	if pendulum:
		pendulum.rotation.z = 0.22 * sin(_clock * PI * 0.9)
	if fire_light:
		flame_tips.scale.y = 1.0 + 0.09 * sin(_clock * 8.0) + 0.05 * sin(_clock * 13.0)
		fire_light.light_energy = 1.17 + 0.25 * sin(_clock * 11.0) * sin(_clock * 4.3)
	if dormouse:
		dormouse.scale = Vector3(1.0, 1.0 + 0.02 * sin(_clock * 1.6), 1.0)
