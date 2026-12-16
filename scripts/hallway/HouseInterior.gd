class_name HouseInterior
extends Node3D

## Alice's House — the Living Room & Kitchen at the far end of the Sorting Hallway.
##
## Layout (top-down, -Z is "north", away from Alice's bedroom):
##
##   z -28.8  ┌──────── north wall (window over the double sink) ────────┬──────────┐
##            │ spices stove   sink  pills coffee  microwave  [ FRIDGE ] │ (closed  │
##            │ dish-                                                    │  off)    │
##            │ washer     [ ISLAND ]        [ TABLE x4 ]                │          │
##            │ scale  trash                               big plant    │          │
##   z -23.0  ├──── divider wall (half) ────┤   (open: x 0 … 3.4)      ├──────────┤
##            │ xmas tree  TV               │                bookshelf │
##            │   coffee table              │     Dad's recliner       │  LIVING ROOM
##            │  sofa (blanket, pillow)     │               front door │
##   z -14.7  └───────────┤ archway from hallway ├───────────────────────┘
##                          x = -1.3 … 1.3
##
## Dad lives here but is almost never home; Mom moved out. Most of the time it's just Alice.
## Small inspectable details ([E] Look) tell that story quietly. Every inspect target is a
## StaticBody3D on collision layer 4 with meta "house_inspect" = {title, text}.

const MIN_X := -6.6
const MAX_X := 6.6
const HALL_END_Z := -14.7
const DIVIDER_Z := -23.0
const DIVIDER_END_X := 0.0 # divider wall runs from the west wall to here (half-way across)
const NORTH_Z := -28.8
const K_EAST_X := 3.4 # inside wall that closes the kitchen in on the east (keeps it cozy)
const COUNTER_D := 0.64
const CEIL_Y := 3.7
const WALL_H := 3.8
const ARCH_HALF_W := 1.3
const ARCH_TOP := 2.75

var _mats: Dictionary = {}
var _tv_light: OmniLight3D
var _kitchen_light: OmniLight3D
var _kitchen_tube_mat: StandardMaterial3D
var _chair: Node3D
var _fan_blades: Node3D
var _flicker_cd: float = 4.0
var _flicker_t: float = 0.0
var _rng := RandomNumberGenerator.new()
var _tree_bulbs: Array[StandardMaterial3D] = []
var _tree_light: OmniLight3D


func _ready() -> void:
	_rng.seed = 18_0713
	_build_architecture()
	_build_living_room()
	_build_kitchen()


func get_floor_surface(pos: Vector3) -> String:
	"""Footstep surface for positions inside the house (called by the hallway's resolver)."""
	if pos.z < DIVIDER_Z:
		return "stone" # kitchen tile
	if pos.x > -5.1 and pos.x < -1.5 and pos.z < -18.2 and pos.z > -21.0:
		return "rug"
	if _chair:
		var local := _chair.to_local(pos)
		if absf(local.x) < .91 and absf(local.z - .192) < .994:
			return "rug"
	return "wood"


static func contains(pos: Vector3) -> bool:
	return pos.z < HALL_END_Z + 0.05 and pos.z > NORTH_Z and pos.x > MIN_X and pos.x < MAX_X


# ─────────────────────────────────────────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────────────────────────────────────────

func _mat(key: String, col: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


func _glow_mat(key: String, col: Color, energy: float = 1.5) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


func _glass_mat(key: String, col: Color) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.1
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m


func _tex_mat(key: String, path: String, uv: Vector3, tint: Color = Color.WHITE, rough: float = 0.8) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := AssetHelper.make_pixel_material(path, rough, uv)
	m.albedo_color = tint
	_mats[key] = m
	return m


func _pattern_mat(key: String, img: Image, uv: Vector3, rough: float = 0.6) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_scale = uv
	m.roughness = rough
	_mats[key] = m
	return m


func _checker_image(a: Color, b: Color) -> Image:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, a); img.set_pixel(1, 1, a)
	img.set_pixel(1, 0, b); img.set_pixel(0, 1, b)
	return img


func _tile_image(tile: Color, grout: Color, n: int = 8) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(tile)
	for i in range(n):
		img.set_pixel(i, 0, grout)
		img.set_pixel(0, i, grout)
	# a little hand-made unevenness
	img.set_pixel(n - 2, n - 3, tile.darkened(0.06))
	img.set_pixel(2, n - 2, tile.darkened(0.04))
	return img


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, solid: bool = false) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	if not solid:
		mi.position = pos
		mi.rotation_degrees = rot_deg
		parent.add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation_degrees = rot_deg
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	sb.add_child(mi)
	parent.add_child(sb)
	return sb


func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, r: float, pos: Vector3, mat: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = mat
	mi.mesh = sm
	mi.position = pos
	mi.scale = squash
	parent.add_child(mi)
	return mi


func _text(parent: Node3D, txt: String, pos: Vector3, rot_deg: Vector3, px: float, col: Color, font_size: int = 32, outline: int = 0) -> Label3D:
	var l := Label3D.new()
	l.text = txt
	l.position = pos
	l.rotation_degrees = rot_deg
	l.pixel_size = px
	l.font_size = font_size
	l.modulate = col
	l.outline_size = outline
	l.shaded = false
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _inspect(parent: Node3D, size: Vector3, pos: Vector3, title: String, text: String, rot_y: float = 0.0) -> void:
	"""Invisible [E]-inspectable hotspot (layer 4 only, so it never blocks walking)."""
	var sb := StaticBody3D.new()
	sb.collision_layer = 4
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation_degrees.y = rot_y
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	sb.set_meta("house_inspect", {"title": title, "text": text})
	parent.add_child(sb)


func _glb(parent: Node3D, name: String, pos: Vector3, rot_y: float = 0.0, s: float = 1.0) -> Node3D:
	var n := AssetHelper.instantiate_glb("res://assets/models/props/%s.glb" % name, Vector3(s, s, s))
	n.position = pos
	n.rotation_degrees.y = rot_y
	parent.add_child(n)
	return n


func _omni(pos: Vector3, col: Color, energy: float, rng_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	add_child(l)
	return l


# ─────────────────────────────────────────────────────────────────────────────
# Architecture
# ─────────────────────────────────────────────────────────────────────────────

func _build_architecture() -> void:
	var wood_floor := Hearth.finish(Hearth.FLOOR)
	var tile_floor := _pattern_mat("floor_tile", _checker_image(Color(0.86, 0.84, 0.80), Color(0.18, 0.15, 0.20)), Vector3(132.0, 38.0, 1.0), 0.45)
	var lr_wall := Hearth.finish(Hearth.PARLOR)
	var hall_face := Hearth.finish(Hearth.GALLERY)
	var kit_wall := _mat("kit_wall", Color(0.50, 0.58, 0.54), 0.9)
	var ceil := _mat("house_ceil", Color(0.22, 0.17, 0.27), 0.9)
	var trim := _tex_mat("dark_trim", "res://assets/textures/props/dark_wood.png", Vector3(1.0, 1.0, 1.0), Color(0.80, 0.74, 0.76), 0.7)

	var lr_len := HALL_END_Z - DIVIDER_Z # 8.3
	var k_len := DIVIDER_Z - NORTH_Z     # 7.2
	var width := MAX_X - MIN_X

	# Floors & ceiling
	_box(self, Vector3(width, 0.2, lr_len), Vector3(0.0, -0.1, (HALL_END_Z + DIVIDER_Z) * 0.5), wood_floor, Vector3.ZERO, true)
	_box(self, Vector3(width, 0.2, k_len), Vector3(0.0, -0.1, (DIVIDER_Z + NORTH_Z) * 0.5), tile_floor, Vector3.ZERO, true)
	_box(self, Vector3(width + 0.4, 0.2, lr_len), Vector3(0.0, CEIL_Y, (HALL_END_Z + DIVIDER_Z) * 0.5), Hearth.finish(Hearth.CEILING), Vector3.ZERO, true)
	_box(self, Vector3(width + 0.4, 0.2, k_len), Vector3(0.0, CEIL_Y, (DIVIDER_Z + NORTH_Z) * 0.5), ceil, Vector3.ZERO, true)

	# Outer walls (west / east / north). West & east are split so each room gets its own wall color.
	_box(self, Vector3(0.2, WALL_H, lr_len), Vector3(MIN_X - 0.1, 1.8, (HALL_END_Z + DIVIDER_Z) * 0.5), lr_wall, Vector3.ZERO, true)
	_box(self, Vector3(0.2, WALL_H, lr_len), Vector3(MAX_X + 0.1, 1.8, (HALL_END_Z + DIVIDER_Z) * 0.5), lr_wall, Vector3.ZERO, true)
	_box(self, Vector3(0.2, WALL_H, k_len), Vector3(MIN_X - 0.1, 1.8, (DIVIDER_Z + NORTH_Z) * 0.5), kit_wall, Vector3.ZERO, true)
	_box(self, Vector3(0.2, WALL_H, k_len), Vector3(MAX_X + 0.1, 1.8, (DIVIDER_Z + NORTH_Z) * 0.5), kit_wall, Vector3.ZERO, true)
	_box(self, Vector3(width + 0.4, WALL_H, 0.2), Vector3(0.0, 1.8, NORTH_Z - 0.1), kit_wall, Vector3.ZERO, true)

	# South wall with the archway from the hallway (hallway wallpaper on the hall side, living wallpaper inside)
	var seg_w := (MAX_X - ARCH_HALF_W)
	for side in [-1.0, 1.0]:
		var cx: float = side * (ARCH_HALF_W + seg_w * 0.5)
		_box(self, Vector3(seg_w, WALL_H, 0.1), Vector3(cx, 1.8, HALL_END_Z + 0.05), hall_face, Vector3.ZERO, true)
		_box(self, Vector3(seg_w, WALL_H, 0.1), Vector3(cx, 1.8, HALL_END_Z - 0.05), lr_wall, Vector3.ZERO, true)
	var lintel_h := CEIL_Y - ARCH_TOP
	_box(self, Vector3(ARCH_HALF_W * 2.0, lintel_h, 0.1), Vector3(0.0, ARCH_TOP + lintel_h * 0.5, HALL_END_Z + 0.05), hall_face, Vector3.ZERO, true)
	_box(self, Vector3(ARCH_HALF_W * 2.0, lintel_h, 0.1), Vector3(0.0, ARCH_TOP + lintel_h * 0.5, HALL_END_Z - 0.05), lr_wall)
	# The half divider wall between living room & kitchen (west half only)
	var div_w := DIVIDER_END_X - MIN_X
	var div_cx := (MIN_X + DIVIDER_END_X) * 0.5
	_box(self, Vector3(div_w, WALL_H, 0.1), Vector3(div_cx, 1.8, DIVIDER_Z + 0.05), lr_wall, Vector3.ZERO, true)
	_box(self, Vector3(div_w, WALL_H, 0.1), Vector3(div_cx, 1.8, DIVIDER_Z - 0.05), kit_wall, Vector3.ZERO, true)
	_box(self, Vector3(0.18, WALL_H - 0.1, 0.28), Vector3(DIVIDER_END_X, 1.75, DIVIDER_Z), trim)
	# Kitchen's inside east wall (closes the kitchen in) + the divider continues past it on the living-room side
	_box(self, Vector3(0.2, WALL_H, k_len), Vector3(K_EAST_X + 0.1, 1.8, (DIVIDER_Z + NORTH_Z) * 0.5), kit_wall, Vector3.ZERO, true)
	_box(self, Vector3(MAX_X - K_EAST_X, WALL_H, 0.2), Vector3((K_EAST_X + MAX_X) * 0.5, 1.8, DIVIDER_Z), lr_wall, Vector3.ZERO, true)
	_box(self, Vector3(0.18, WALL_H - 0.1, 0.28), Vector3(K_EAST_X, 1.75, DIVIDER_Z), trim)
	_box(self, Vector3(MAX_X - K_EAST_X, 0.12, 0.04), Vector3((K_EAST_X + MAX_X) * 0.5, 0.06, DIVIDER_Z + 0.12), _mat("baseboard", Color(0.16, 0.10, 0.14), 0.7))
	# A dark-wood beam across the doorway marks the change from living room to kitchen
	_box(self, Vector3(K_EAST_X - DIVIDER_END_X, 0.22, 0.28), Vector3((K_EAST_X + DIVIDER_END_X) * 0.5, CEIL_Y - 0.2, DIVIDER_Z), trim)

	# Baseboards
	var bb := _mat("baseboard", Color(0.16, 0.10, 0.14), 0.7)
	_box(self, Vector3(0.04, 0.12, lr_len + k_len), Vector3(MIN_X + 0.02, 0.06, (HALL_END_Z + NORTH_Z) * 0.5), bb)
	_box(self, Vector3(0.04, 0.12, lr_len + k_len), Vector3(MAX_X - 0.02, 0.06, (HALL_END_Z + NORTH_Z) * 0.5), bb)
	_box(self, Vector3(div_w, 0.12, 0.04), Vector3(div_cx, 0.06, DIVIDER_Z + 0.12), bb)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(seg_w, 0.12, 0.04), Vector3(side * (ARCH_HALF_W + seg_w * 0.5), 0.06, HALL_END_Z - 0.12), bb)


func _night_window(parent: Node3D, center: Vector3, size: Vector2, rot_y: float, curtain_col: Color, curtains_parted: float) -> void:
	"""Window set flush on a wall: night-sky pane, frame, sill & two curtains. rot_y faces it into the room."""
	var root := Node3D.new()
	root.position = center
	root.rotation_degrees.y = rot_y
	parent.add_child(root)
	var night := _glow_mat("night_pane", Color(0.10, 0.14, 0.30), 0.55)
	var frame := _mat("window_frame", Color(0.92, 0.90, 0.88), 0.6)
	_box(root, Vector3(size.x, size.y, 0.02), Vector3(0, 0, 0.0), night)
	# tiny moon + a few stars
	_sphere(root, 0.07, Vector3(size.x * 0.25, size.y * 0.22, 0.02), _glow_mat("moon", Color(0.95, 0.94, 0.84), 2.0), Vector3(1, 1, 0.2))
	for s in range(5):
		var sp := Vector3(_rng.randf_range(-0.45, 0.45) * size.x, _rng.randf_range(-0.1, 0.45) * size.y, 0.02)
		_box(root, Vector3(0.018, 0.018, 0.01), sp, _glow_mat("star", Color(1, 1, 0.9), 2.4))
	_box(root, Vector3(size.x + 0.12, 0.06, 0.08), Vector3(0, size.y * 0.5, 0.03), frame)
	_box(root, Vector3(size.x + 0.12, 0.06, 0.08), Vector3(0, -size.y * 0.5, 0.03), frame)
	_box(root, Vector3(0.06, size.y, 0.08), Vector3(-size.x * 0.5, 0, 0.03), frame)
	_box(root, Vector3(0.06, size.y, 0.08), Vector3(size.x * 0.5, 0, 0.03), frame)
	_box(root, Vector3(0.04, size.y, 0.05), Vector3(0, 0, 0.03), frame)
	_box(root, Vector3(size.x, 0.04, 0.05), Vector3(0, 0, 0.03), frame)
	_box(root, Vector3(size.x + 0.3, 0.05, 0.18), Vector3(0, -size.y * 0.5 - 0.04, 0.09), frame)
	# Curtain rod + curtains
	_cyl(root, 0.015, 0.015, size.x + 0.7, Vector3(0, size.y * 0.5 + 0.16, 0.14), _mat("rod", Color(0.12, 0.10, 0.12), 0.4, 0.6), Vector3(0, 0, 90))
	var cmat := _mat("curtain_%s" % curtain_col.to_html(), curtain_col, 0.95)
	var cw := size.x * 0.5 * (1.0 - curtains_parted) + 0.2
	var ch := size.y + 0.5
	for side in [-1.0, 1.0]:
		var cx: float = side * (size.x * 0.5 + 0.2 - cw * 0.5)
		var c := _box(root, Vector3(cw, ch, 0.04), Vector3(cx, size.y * 0.5 + 0.12 - ch * 0.5, 0.16), cmat)
		# soft folds
		for f in range(3):
			_box(c, Vector3(0.03, ch, 0.05), Vector3(-cw * 0.5 + (f + 0.5) * cw / 3.0, 0, 0.02), _mat("curtain_fold_%s" % curtain_col.to_html(), curtain_col.darkened(0.25), 0.95))


# ─────────────────────────────────────────────────────────────────────────────
# Living Room
# ─────────────────────────────────────────────────────────────────────────────

func _build_living_room() -> void:
	Hearth.parlor(self)
	Hearth.tv(self)
	var radio := Hearth.place(self, "wireless", Vector3(-6.161,0,-16.366),90.)
	_box(radio,Vector3(.012,.051,.008),Vector3(-.165,1.11,.244),_mat("nail_polish",Color("ff348a")))
	Hearth.solid(radio,Vector3(0,.498,0),Vector3(1.48,.984,.536))
	Hearth.ground(radio,Vector3(0,.006,0),Vector2(2.06,1.076))
	_inspect(radio,Vector3(1.,.619,.521),Vector3(0,1.278,.049),"Old Radio",
		"Dad marked his station with nail polish. I used the same bottle to mark mine.")
	Hearth.place(self,"flourish",Vector3(-6.546,2.115,-16.37),90.)
	_omni(Vector3(5.19,1.94,-16.42), Color("ffb067"), .83, 3.67)
	_tv_light = _omni(Vector3(-3.3, 1.1, -21.7), Color(.52,.73,1.), .9, 4.5)
	_inspect(self, Vector3(1.42, 1.1, .8), Vector3(-3.3, 1.1, -22.3), "The TV",
		"Left on again. Some late-night infomercial about knives. The noise helps.")

	var sofa := Hearth.place(self,"sofa", Vector3(-3.3,0,-17.6),180.)
	Hearth.solid(sofa,Vector3(0,.326,0),Vector3(2.43,.652,.988))
	Hearth.solid(sofa,Vector3(0,.828,-.355),Vector3(2.35,.51,.286))
	Hearth.ground(sofa,Vector3(0,.007,0),Vector2(3.25,1.68))
	_inspect(sofa, Vector3(2.51, 1.14, 1.15), Vector3(0, .57, 0), "The Couch",
		"My pillow and blanket are still out here. My room's too quiet some nights. This one's quiet too, but the TV talks.")

	var ct := Hearth.place(self,"coffee", Vector3(-3.3,0,-19.55))
	Hearth.solid(ct,Vector3(0,.245,0), Vector3(1.368,.446,.72))
	Hearth.ground(ct,Vector3(0,.024,0),Vector2(1.97,1.19))
	_inspect(ct, Vector3(1.41, .66, .78), Vector3(0, 0.42, 0), "Coffee Table",
		"Two noodle cups, one mug, zero plates. Tissues I keep meaning to throw away. My sketchbook's open to the same unfinished page.")

	var lamp := Hearth.place(self,"lamp", Vector3(-5.3,0,-17.2))
	Hearth.ground(lamp, Vector3(0,.005,0),Vector2(.83,.83))
	Hearth.solid(lamp,Vector3(0,.72,0), Vector3(.32,1.44,.32))
	_omni(Vector3(-5.18,1.392,-17.47), Color("ffb264"), 1.97, 4.95)
	var photo := Hearth.place(self,"photo",Vector3(-5.25,0,-18.2),119.)
	Hearth.solid(photo,Vector3(0,.281,0),Vector3(.49,.56,.49))
	Hearth.ground(photo, Vector3(0,.005,0),Vector2(.862,.862))
	_inspect(self, Vector3(0.4, 0.4, 0.4), Vector3(-5.25, 0.7, -18.2), "Photo Booth Strip",
		"Me and Maya at the mall, sticking our tongues out. I should text her back.")

	_build_christmas_tree(Vector3(-5.77,0,-22.09))
	var fern := Hearth.place(self,"fern",Vector3(-6.15,0,-21.0),75.)
	Hearth.solid(fern,Vector3(0,.186,0),Vector3(.311,.372,.311))
	Hearth.ground(self,Vector3(-6.15,.005,-21),Vector2(.73,.731))
	_inspect(self, Vector3(0.6, 0.9, 0.6), Vector3(-6.15, 0.45, -21.0), "Mom's Fern",
		"It was green when she left. One leaf's still hanging on. I should water it. I keep saying that.")
	_omni(Vector3(-5.9,1.89,-19.6), Color("829fff"), .96,4.46)

	# +Z is the front of the new chair. Face it towards the television.
	var rc := Hearth.place(self,"recliner",Vector3(1.7,0,-20.3), -114.)
	_chair = rc
	Hearth.solid(rc, Vector3(0,.337,0), Vector3(1.21,.672,.99))
	_chair = rc
	Hearth.solid(rc, Vector3(0,.96,-.34),Vector3(1.14,.695,.308))
	Hearth.ground(rc,Vector3(0,.011,.192),Vector2(1.821,1.988), Hearth.RUG)
	Hearth.ground(rc,Vector3(0,.017,0),Vector2(1.848,1.606))
	_inspect(rc, Vector3(1.29, 1.4, 1.15), Vector3(0, 0.7, 0), "Dad's Recliner",
		"Nobody's sat here since his last trip. The newspaper on the arm is from October. Still smells a little like his coffee.")

	var bs := Hearth.place(self,"library", Vector3(6.245,0,-21.6),-90.)
	Hearth.solid(bs,Vector3(0,1.19,-.044),Vector3(1.54,2.38,.352))
	Hearth.ground(bs,Vector3(0,.006,.11),Vector2(2.31,.845))
	_inspect(bs, Vector3(1.63, 2.42, 0.56), Vector3(0, 1.21, 0), "Bookshelf",
		"Half a shelf is empty where Mom's books used to be. The family photo is face-down. I'm not turning it back over.")

	var fd := Hearth.place(self,"arrival",Vector3(6.54,0,-17.3),-90.)
	_glb(fd,"hallway_door",Vector3.ZERO).name = "FrontDoor"
	_inspect(fd, Vector3(0.6, 0.2, 0.6), Vector3(-0.05, 0.05, 0.4), "Mail Pile",
		"Bills for Dad. A coupon book. A birthday card from Mom, two weeks late. Didn't open it. Not going to.")
	_inspect(fd, Vector3(1.3, 2.4, 0.3), Vector3(0, 1.2, 0.12), "Front Door",
		"Deadbolt's on. Chain's on. I checked twice. I always check twice.")
	var hook_bar := Vector3(-1.32,1.91,.108)
	_inspect(fd, Vector3(0.8, 0.9, 0.3), hook_bar + Vector3(0, -0.3, 0.1), "Coat Hooks",
		"My hoodie. Dad's spare keys. His hook's been empty for a while.")

	var clock_root := Hearth.place(self,"hall_table",Vector3(3.15,0,-15.152),180.)
	Hearth.solid(clock_root,Vector3(0,.452,0),Vector3(1.818,.904,.521))
	Hearth.ground(clock_root, Vector3(0,.005,0),Vector2(2.43,1.053))
	_inspect(self, Vector3(.82, .82, .2), clock_root.position + Vector3(0,2.2,.13), "Wall Clock",
		"Stopped at 3:17. It's been 3:17 for a month. I keep meaning to change the battery.")

	# An old Velvet Crypt gig print hangs over the sofa.
	_text(self, "VELVET CRYPT", Vector3(-3.67,1.806,-14.971), Vector3(0,180,0), .00222, Color("ffc69b"), 44,6)
	_fan_blades = _glb(self,"ceiling_fan_blades",Vector3(-1.8,3.182,-19.0),0.,.9)
	_glb(self,"ceiling_fan_mount",Vector3(-1.8,3.6,-19.0))
	_omni(Vector3(-1.8,2.918,-19.0),Color("ffce93"),1.35,5.74)
	_glb(self,"laundry_socks",Vector3(-1.85,.021,-18.36),35.,.8)
	_glb(self,"laundry_shirt",Vector3(.5,0,-21.6),-70.,.85)


func _build_kitchen() -> void:
	var wood_body := _tex_mat("cab_wood", "res://assets/textures/props/wood_warm.png", Vector3(1.0, 1.0, 1.0), Color(0.82, 0.62, 0.44), 0.7)
	var wood_front := _tex_mat("cab_wood_front", "res://assets/textures/props/wood_warm.png", Vector3(1.0, 1.0, 1.0), Color(0.92, 0.72, 0.52), 0.65)
	var counter_top := _mat("counter_top", Color(0.16, 0.15, 0.17), 0.3)
	var steel := _mat("steel", Color(0.72, 0.74, 0.76), 0.25, 0.85)
	var backsplash := _pattern_mat("backsplash", _tile_image(Color(0.92, 0.92, 0.90), Color(0.66, 0.64, 0.62), 8), Vector3(60.0, 6.0, 1.0), 0.3)
	var backsplash_w := _pattern_mat("backsplash_w", _tile_image(Color(0.92, 0.92, 0.90), Color(0.66, 0.64, 0.62), 8), Vector3(24.0, 6.0, 1.0), 0.3)

	var wall_z := NORTH_Z
	var front_z := wall_z + COUNTER_D          # front face of the north counter run
	var cz := wall_z + COUNTER_D * 0.5
	var west_front_x := MIN_X + COUNTER_D      # front face of the west (left-hand) run
	var west_end_z := -25.2                    # where the L-wrap ends
	var fridge_x := K_EAST_X - 0.55
	var run_end_x := fridge_x - 0.55           # north run stops at the fridge
	var stove_x := -4.6
	var sink_x := -2.25

	# ── North run of base cabinets (wooden drawers & doors) ──
	_box(self, Vector3(COUNTER_D, 0.86, COUNTER_D), Vector3(MIN_X + COUNTER_D * 0.5, 0.43, cz), wood_body, Vector3.ZERO, true) # blind corner
	var north_units := [
		[-5.96, -5.36, "drawers"], [-5.36, -4.98, "door"],
		[-4.22, -3.62, "drawers"], [-3.62, -2.75, "doors"],
		[-2.75, -1.75, "sink"],
		[-1.75, -1.15, "drawers"], [-1.15, -0.25, "doors"], [-0.25, 0.35, "drawers"],
		[0.35, 1.3, "doors"], [1.3, run_end_x, "drawers"],
	]
	for u in north_units:
		var x0: float = u[0]
		var x1: float = u[1]
		var unit := Node3D.new()
		unit.position = Vector3((x0 + x1) * 0.5, 0.0, cz)
		add_child(unit)
		_base_unit(unit, x1 - x0, str(u[2]), wood_body, wood_front, steel)

	# ── West run: the counter wraps the left-hand corner (more drawers + the dishwasher) ──
	var west_units := [
		[front_z, -27.56, "doors"], [-27.56, -26.96, "drawers"], [-26.96, -26.36, "dishwasher"],
		[-26.36, -25.76, "drawers"], [-25.76, west_end_z, "doors"],
	]
	for u in west_units:
		var z0: float = u[0]
		var z1: float = u[1]
		var unit := Node3D.new()
		unit.position = Vector3(MIN_X + COUNTER_D * 0.5, 0.0, (z0 + z1) * 0.5)
		unit.rotation_degrees.y = 90.0 # local +Z (cabinet front) faces into the kitchen (+X)
		add_child(unit)
		_base_unit(unit, absf(z1 - z0), str(u[2]), wood_body, wood_front, steel)
	_inspect(self, Vector3(0.7, 0.9, 0.62), Vector3(MIN_X + 0.35, 0.45, -26.66), "Dishwasher",
		"Full of clean dishes from last week. Unloading it feels like a whole thing, so I just wash what I need.")

	# ── Countertops (with a real cut-out for the double sink) ──
	var top_y := 0.885
	var sink_half_w := 0.45
	var sink_z0 := cz - 0.21
	var sink_z1 := cz + 0.21
	var ct_front := front_z + 0.04
	for seg in [[MIN_X, stove_x - 0.38], [stove_x + 0.38, sink_x - sink_half_w], [sink_x + sink_half_w, run_end_x]]:
		var a: float = seg[0]
		var b: float = seg[1]
		_box(self, Vector3(b - a, 0.05, ct_front - wall_z), Vector3((a + b) * 0.5, top_y, (wall_z + ct_front) * 0.5), counter_top)
	_box(self, Vector3(sink_half_w * 2.0, 0.05, sink_z0 - wall_z), Vector3(sink_x, top_y, (wall_z + sink_z0) * 0.5), counter_top)
	_box(self, Vector3(sink_half_w * 2.0, 0.05, ct_front - sink_z1), Vector3(sink_x, top_y, (sink_z1 + ct_front) * 0.5), counter_top)
	_box(self, Vector3(COUNTER_D + 0.04, 0.05, absf(west_end_z - ct_front)), Vector3(MIN_X + (COUNTER_D + 0.04) * 0.5, top_y, (ct_front + west_end_z) * 0.5), counter_top)

	# ── Double sink: two basins that actually dip down into the counter ──
	var basin_floor := 0.70
	var rim := top_y + 0.025
	var bw := 0.40
	var bd := 0.40
	for side in [-1.0, 1.0]:
		var bx: float = sink_x + side * 0.215
		_box(self, Vector3(bw, 0.015, bd), Vector3(bx, basin_floor, cz), steel)
		_box(self, Vector3(bw + 0.02, rim - basin_floor, 0.012), Vector3(bx, (rim + basin_floor) * 0.5, cz - bd * 0.5), steel)
		_box(self, Vector3(bw + 0.02, rim - basin_floor, 0.012), Vector3(bx, (rim + basin_floor) * 0.5, cz + bd * 0.5), steel)
		_box(self, Vector3(0.012, rim - basin_floor, bd), Vector3(bx - side * bw * 0.5, (rim + basin_floor) * 0.5, cz), steel)
		_cyl(self, 0.03, 0.03, 0.004, Vector3(bx, basin_floor + 0.01, cz), _mat("drain", Color(0.12, 0.12, 0.13), 0.3, 0.6), Vector3.ZERO, 12)
	_box(self, Vector3(0.03, rim - basin_floor, bd), Vector3(sink_x, (rim + basin_floor) * 0.5, cz), steel) # center divider
	# thin steel rim around the cut-out
	_box(self, Vector3(sink_half_w * 2.0, 0.008, 0.03), Vector3(sink_x, rim, sink_z0 + 0.01), steel)
	_box(self, Vector3(sink_half_w * 2.0, 0.008, 0.03), Vector3(sink_x, rim, sink_z1 - 0.01), steel)
	_box(self, Vector3(0.03, 0.008, 0.42), Vector3(sink_x - sink_half_w + 0.01, rim, cz), steel)
	_box(self, Vector3(0.03, 0.008, 0.42), Vector3(sink_x + sink_half_w - 0.01, rim, cz), steel)
	# gooseneck faucet
	_cyl(self, 0.03, 0.035, 0.04, Vector3(sink_x, rim + 0.02, wall_z + 0.08), steel)
	_cyl(self, 0.016, 0.016, 0.34, Vector3(sink_x, rim + 0.19, wall_z + 0.08), steel)
	_cyl(self, 0.016, 0.016, 0.2, Vector3(sink_x, rim + 0.36, wall_z + 0.17), steel, Vector3(90, 0, 0))
	_cyl(self, 0.018, 0.016, 0.06, Vector3(sink_x, rim + 0.33, wall_z + 0.26), steel)
	# dirty dishes piled in the left basin, a soaking pan & mug in the right
	var plate := _mat("plate", Color(0.94, 0.94, 0.96), 0.3)
	var bowl := _mat("bowl_blue", Color(0.32, 0.42, 0.62), 0.4)
	for i in range(4):
		_cyl(self, 0.12, 0.1, 0.018, Vector3(sink_x - 0.22 + _rng.randf_range(-0.02, 0.02), basin_floor + 0.03 + i * 0.022, cz + _rng.randf_range(-0.03, 0.03)), plate, Vector3(_rng.randf_range(-8, 8), 0, _rng.randf_range(-8, 8)), 14)
	_cyl(self, 0.09, 0.05, 0.07, Vector3(sink_x - 0.18, basin_floor + 0.15, cz + 0.06), bowl, Vector3(22, 0, -14))
	_cyl(self, 0.13, 0.13, 0.06, Vector3(sink_x + 0.21, basin_floor + 0.04, cz), steel)
	_cyl(self, 0.12, 0.12, 0.005, Vector3(sink_x + 0.21, basin_floor + 0.06, cz), _mat("pot_water", Color(0.62, 0.56, 0.40), 0.1))
	_box(self, Vector3(0.02, 0.02, 0.24), Vector3(sink_x + 0.21, basin_floor + 0.1, cz + 0.16), _mat("pan_handle", Color(0.08, 0.08, 0.08), 0.4), Vector3(-20, 0, 0))
	_glb(self, "desk_mug", Vector3(sink_x + 0.3, basin_floor + 0.07, cz - 0.1), 30.0, 1.0)
	# dish rack with Dad's plate, still drying
	_box(self, Vector3(0.42, 0.1, 0.3), Vector3(-1.45, 0.96, cz), _mat("rack", Color(0.85, 0.85, 0.88), 0.4))
	_cyl(self, 0.11, 0.11, 0.015, Vector3(-1.45, 1.07, cz), plate, Vector3(80, 0, 0), 14)
	_inspect(self, Vector3(1.0, 0.5, 0.5), Vector3(sink_x, 0.85, cz), "Kitchen Sink",
		"Every plate in the house is in here. Except the one in the rack. That one's Dad's. It's been dry for weeks.")
	_night_window(self, Vector3(sink_x, 1.9, wall_z + 0.02), Vector2(1.1, 0.85), 0.0, Color(0.85, 0.80, 0.74), 0.55)

	# ── Backsplash ──
	_box(self, Vector3(run_end_x - MIN_X, 0.96, 0.02), Vector3((MIN_X + run_end_x) * 0.5, 1.39, wall_z + 0.01), backsplash)
	_box(self, Vector3(0.02, 0.96, absf(west_end_z - wall_z)), Vector3(MIN_X + 0.01, 1.39, (wall_z + west_end_z) * 0.5), backsplash_w)

	# ── Upper cabinets (wood), north wall + over the wrap-around ──
	for seg in [[MIN_X, -5.05], [-4.15, -2.9], [-1.6, run_end_x]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		_upper_run(self, x0, x1, wall_z, false, wood_body, wood_front)
	_upper_run(self, wall_z + 0.36, west_end_z, MIN_X, true, wood_body, wood_front)
	# one door left hanging open, a few glasses inside
	_box(self, Vector3(0.48, 0.72, 0.02), Vector3(0.62, 2.26, wall_z + 0.62), wood_front, Vector3(0, -70, 0))
	for i in range(3):
		_cyl(self, 0.045, 0.04, 0.1, Vector3(0.2 + i * 0.13, 2.02, wall_z + 0.2), _glass_mat("cab_glass", Color(0.86, 0.94, 1.0, 0.4)))

	# ── Stove & hood ──
	_box(self, Vector3(0.76, 0.86, 0.64), Vector3(stove_x, 0.43, cz), _mat("stove_body", Color(0.88, 0.86, 0.84), 0.4), Vector3.ZERO, true)
	_box(self, Vector3(0.62, 0.42, 0.02), Vector3(stove_x, 0.44, front_z + 0.01), _mat("oven_glass", Color(0.06, 0.06, 0.08), 0.1))
	_box(self, Vector3(0.5, 0.025, 0.025), Vector3(stove_x, 0.72, front_z + 0.05), steel)
	_box(self, Vector3(0.16, 0.3, 0.012), Vector3(stove_x + 0.1, 0.6, front_z + 0.07), _mat("dish_towel", Color(0.86, 0.30, 0.42), 0.95), Vector3(0, 0, 3))
	_box(self, Vector3(0.76, 0.04, 0.64), Vector3(stove_x, 0.88, cz), _mat("stovetop", Color(0.06, 0.06, 0.07), 0.2))
	for bxz in [Vector2(-0.18, -0.15), Vector2(0.18, -0.15), Vector2(-0.18, 0.15), Vector2(0.18, 0.15)]:
		_cyl(self, 0.1, 0.1, 0.012, Vector3(stove_x + bxz.x, 0.905, cz + bxz.y), _mat("burner", Color(0.18, 0.18, 0.18), 0.4, 0.4), Vector3.ZERO, 16)
	_cyl(self, 0.12, 0.11, 0.08, Vector3(stove_x + 0.18, 0.95, cz + 0.15), _mat("skillet", Color(0.12, 0.12, 0.13), 0.4, 0.5))
	_box(self, Vector3(0.03, 0.02, 0.22), Vector3(stove_x + 0.18, 0.97, cz + 0.36), _mat("pan_handle", Color(0.08, 0.08, 0.08), 0.4))
	_box(self, Vector3(0.8, 0.3, 0.5), Vector3(stove_x, 2.05, wall_z + 0.25), steel)
	_box(self, Vector3(0.3, 0.75, 0.3), Vector3(stove_x, 2.6, wall_z + 0.15), steel)
	_inspect(self, Vector3(0.8, 0.4, 0.7), Vector3(stove_x, 0.95, cz), "Stove",
		"I made grilled cheese last week. That counts as cooking.")

	# ── Seasonings: spice rack, salt & pepper, olive oil, utensil crock ──
	var rack_x := -5.45
	_box(self, Vector3(0.52, 0.02, 0.1), Vector3(rack_x, 0.92, wall_z + 0.08), wood_front)
	_box(self, Vector3(0.52, 0.02, 0.1), Vector3(rack_x, 1.04, wall_z + 0.06), wood_front)
	_box(self, Vector3(0.52, 0.16, 0.02), Vector3(rack_x, 1.0, wall_z + 0.02), wood_front)
	var lid_cols := [Color(0.85, 0.2, 0.15), Color(0.95, 0.75, 0.2), Color(0.2, 0.5, 0.25), Color(0.55, 0.3, 0.15), Color(0.9, 0.9, 0.85), Color(0.6, 0.15, 0.4)]
	var spice_cols := [Color(0.78, 0.25, 0.12), Color(0.9, 0.7, 0.2), Color(0.35, 0.5, 0.2), Color(0.45, 0.28, 0.15), Color(0.85, 0.82, 0.72), Color(0.55, 0.12, 0.12)]
	for i in range(6):
		var tier := i / 3
		var jx := rack_x - 0.16 + (i % 3) * 0.16
		var jy := 0.93 + tier * 0.12
		var jz := wall_z + 0.1 - tier * 0.02
		_cyl(self, 0.025, 0.025, 0.08, Vector3(jx, jy + 0.04, jz), _glass_mat("spice_%d" % i, Color(spice_cols[i].r, spice_cols[i].g, spice_cols[i].b, 0.9)))
		_cyl(self, 0.027, 0.027, 0.018, Vector3(jx, jy + 0.09, jz), _mat("spice_lid_%d" % i, lid_cols[i], 0.5))
	_cyl(self, 0.024, 0.03, 0.14, Vector3(rack_x - 0.12, 0.98, wall_z + 0.3), _mat("salt_mill", Color(0.95, 0.95, 0.93), 0.4))
	_cyl(self, 0.024, 0.03, 0.14, Vector3(rack_x - 0.04, 0.98, wall_z + 0.32), _mat("pepper_mill", Color(0.12, 0.10, 0.10), 0.4))
	_cyl(self, 0.035, 0.04, 0.22, Vector3(rack_x + 0.16, 1.02, wall_z + 0.3), _glass_mat("olive_oil", Color(0.35, 0.45, 0.12, 0.8)))
	_cyl(self, 0.012, 0.016, 0.05, Vector3(rack_x + 0.16, 1.15, wall_z + 0.3), _mat("oil_cap", Color(0.1, 0.1, 0.1), 0.4))
	_cyl(self, 0.07, 0.065, 0.16, Vector3(-3.85, 0.99, wall_z + 0.2), _mat("crock", Color(0.86, 0.82, 0.72), 0.5))
	for i in range(4):
		_box(self, Vector3(0.018, 0.32, 0.012), Vector3(-3.85 + (i - 1.5) * 0.025, 1.14, wall_z + 0.2), _mat("wood_spoon", Color(0.72, 0.52, 0.32), 0.8), Vector3(0, 0, (i - 1.5) * 9.0))
	_inspect(self, Vector3(0.6, 0.35, 0.3), Vector3(rack_x, 1.0, wall_z + 0.15), "Spice Rack",
		"Mom's spice rack. Half of these expired in 2019. The cinnamon's the only one I use.")

	# ── Antidepressants, pill organizer & a glass of water beside the sink ──
	var px := -0.95
	var pz := cz - 0.05
	_cyl(self, 0.035, 0.035, 0.1, Vector3(px, 0.96, pz), _glass_mat("pill_bottle", Color(0.95, 0.52, 0.12, 0.78)))
	_cyl(self, 0.038, 0.038, 0.025, Vector3(px, 1.02, pz), _mat("pill_cap", Color(0.97, 0.97, 0.97), 0.5))
	_box(self, Vector3(0.05, 0.055, 0.003), Vector3(px, 0.955, pz + 0.035), _mat("rx_label", Color(0.97, 0.97, 0.93), 0.8))
	_sphere(self, 0.012, Vector3(px + 0.07, 0.917, pz + 0.06), _mat("pill", Color(0.92, 0.90, 0.84), 0.6), Vector3(1.4, 0.6, 1.0))
	_inspect(self, Vector3(0.18, 0.2, 0.18), Vector3(px, 0.97, pz), "Prescription Bottle",
		"SERTRALINE 50 MG — ALICE. Take one tablet by mouth daily. Refills: 0. ...I should call about that.")
	var org_x := -0.75
	var org_z := cz + 0.02
	var days := ["S", "M", "T", "W", "T", "F", "S"]
	for d in range(7):
		var ox := org_x + d * 0.042
		_box(self, Vector3(0.038, 0.03, 0.05), Vector3(ox, 0.925, org_z), _glass_mat("organizer", Color(0.74, 0.62, 0.92, 0.8)))
		if d < 3:
			_box(self, Vector3(0.038, 0.004, 0.05), Vector3(ox, 0.955, org_z - 0.03), _glass_mat("organizer_lid", Color(0.82, 0.72, 0.96, 0.85)), Vector3(70, 0, 0))
		else:
			_box(self, Vector3(0.038, 0.004, 0.05), Vector3(ox, 0.942, org_z), _glass_mat("organizer_lid", Color(0.82, 0.72, 0.96, 0.85)))
			_sphere(self, 0.009, Vector3(ox, 0.925, org_z), _mat("pill", Color(0.92, 0.90, 0.84), 0.6), Vector3(1.4, 0.6, 1.0))
		_text(self, days[d], Vector3(ox, 0.944, org_z + 0.026), Vector3(-90, 0, 0), 0.0012, Color(0.3, 0.2, 0.4), 24)
	_inspect(self, Vector3(0.34, 0.12, 0.14), Vector3(org_x + 0.13, 0.93, org_z), "Pill Organizer",
		"Sunday, Monday, Tuesday: empty. Wednesday's still full. So is today.")
	_cyl(self, 0.035, 0.03, 0.11, Vector3(px - 0.13, 0.965, pz + 0.08), _glass_mat("water_glass", Color(0.86, 0.94, 1.0, 0.35)))
	_cyl(self, 0.031, 0.029, 0.05, Vector3(px - 0.13, 0.938, pz + 0.08), _glass_mat("water", Color(0.70, 0.86, 1.0, 0.45)))

	# ── Coffee maker, takeout bag, microwave (blinking 12:00), ramen stack ──
	_box(self, Vector3(0.24, 0.34, 0.24), Vector3(0.05, 1.08, wall_z + 0.2), _mat("coffee_maker", Color(0.08, 0.08, 0.09), 0.3))
	_cyl(self, 0.08, 0.07, 0.14, Vector3(0.05, 0.98, wall_z + 0.34), _glass_mat("carafe", Color(0.30, 0.18, 0.10, 0.75)))
	_box(self, Vector3(0.05, 0.02, 0.01), Vector3(0.12, 1.2, wall_z + 0.325), _glow_mat("coffee_led", Color(1.0, 0.25, 0.2), 3.0))
	_inspect(self, Vector3(0.35, 0.45, 0.35), Vector3(0.05, 1.1, wall_z + 0.25), "Coffee Maker",
		"Burnt half-pot from yesterday morning. Or the morning before.")
	_box(self, Vector3(0.22, 0.28, 0.14), Vector3(0.65, 1.05, wall_z + 0.3), _mat("takeout_bag", Color(0.72, 0.56, 0.38), 0.95), Vector3(0, 20, 4))
	var mw := Node3D.new()
	mw.position = Vector3(1.6, 0.91, wall_z + 0.26)
	add_child(mw)
	_box(mw, Vector3(0.56, 0.32, 0.38), Vector3(0, 0.16, 0), _mat("microwave", Color(0.86, 0.86, 0.88), 0.4))
	_box(mw, Vector3(0.36, 0.24, 0.01), Vector3(-0.07, 0.16, 0.19), _mat("mw_window", Color(0.06, 0.06, 0.07), 0.1))
	_box(mw, Vector3(0.13, 0.05, 0.01), Vector3(0.2, 0.25, 0.19), _mat("mw_display", Color(0.02, 0.06, 0.03), 0.4))
	_text(mw, "12:00", Vector3(0.2, 0.25, 0.197), Vector3.ZERO, 0.0017, Color(0.35, 1.0, 0.45), 28).name = "MicrowaveClock"
	_inspect(mw, Vector3(0.65, 0.42, 0.48), Vector3(0, 0.16, 0), "Microwave",
		"Blinking 12:00 since the power went out. Dinner every night.")
	for i in range(4):
		_box(self, Vector3(0.18, 0.05, 0.13), Vector3(2.08, 0.935 + i * 0.052, wall_z + 0.2), _mat("ramen_%d" % (i % 2), [Color(0.95, 0.30, 0.20), Color(0.98, 0.78, 0.20)][i % 2], 0.6), Vector3(0, _rng.randf_range(-10, 10), 0))

	# ── Big fridge in the corner, covered in notes (and a first-grade drawing) ──
	var fz := wall_z + 0.41
	var ff := fz + 0.4 # front face
	_box(self, Vector3(1.0, 2.05, 0.8), Vector3(fridge_x, 1.025, fz), _mat("fridge", Color(0.90, 0.90, 0.92), 0.35), Vector3.ZERO, true)
	_box(self, Vector3(1.0, 0.012, 0.01), Vector3(fridge_x, 1.42, ff), _mat("fridge_seam", Color(0.55, 0.55, 0.58), 0.4))
	_box(self, Vector3(0.03, 0.4, 0.04), Vector3(fridge_x - 0.42, 1.72, ff + 0.02), steel)
	_box(self, Vector3(0.03, 0.62, 0.04), Vector3(fridge_x - 0.42, 0.98, ff + 0.02), steel)
	_box(self, Vector3(0.2, 0.3, 0.07), Vector3(fridge_x + 0.2, 2.2, fz), _mat("cereal", Color(0.30, 0.56, 0.86), 0.7), Vector3(0, -8, 0))
	_box(self, Vector3(0.16, 0.22, 0.06), Vector3(fridge_x - 0.1, 2.16, fz - 0.05), _mat("cereal_2", Color(0.92, 0.82, 0.3), 0.7), Vector3(0, 12, 0))
	# Dad's note (top door)
	var note := _mat("note_paper", Color(0.98, 0.96, 0.82), 0.9)
	_box(self, Vector3(0.2, 0.24, 0.005), Vector3(fridge_x + 0.18, 1.72, ff + 0.003), note, Vector3(0, 0, -4))
	for li in range(4):
		_box(self, Vector3(0.14, 0.008, 0.002), Vector3(fridge_x + 0.18, 1.79 - li * 0.04, ff + 0.007), _mat("ink", Color(0.18, 0.22, 0.45), 0.9), Vector3(0, 0, -4))
	_cyl(self, 0.02, 0.02, 0.015, Vector3(fridge_x + 0.18, 1.83, ff + 0.01), _mat("magnet_red", Color(0.9, 0.2, 0.25), 0.4), Vector3(90, 0, 0))
	_inspect(self, Vector3(0.26, 0.3, 0.06), Vector3(fridge_x + 0.18, 1.72, ff + 0.02), "Note From Dad",
		"\"Alice — $60 on the table for groceries. Back Thurs (maybe Fri). Take your meds. Love you, kiddo. — Dad\"")
	_box(self, Vector3(0.16, 0.22, 0.004), Vector3(fridge_x - 0.15, 1.75, ff + 0.002), _mat("menu", Color(0.92, 0.3, 0.2), 0.8), Vector3(0, 0, 6))
	_box(self, Vector3(0.06, 0.2, 0.004), Vector3(fridge_x + 0.4, 1.12, ff + 0.002), _mat("photo_strip", Color(0.35, 0.28, 0.38), 0.6))
	# Alice's first-grade crayon drawing of her and her dad (lower door, right at kid height)
	var drawing := MeshInstance3D.new()
	var dq := QuadMesh.new()
	dq.size = Vector2(0.3, 0.375)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_texture = ImageTexture.create_from_image(_child_drawing_image())
	dmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dmat.roughness = 0.95
	dq.material = dmat
	drawing.mesh = dq
	drawing.position = Vector3(fridge_x + 0.08, 1.0, ff + 0.004)
	drawing.rotation_degrees.z = 3.0
	add_child(drawing)
	_cyl(self, 0.022, 0.022, 0.015, Vector3(fridge_x - 0.04, 1.17, ff + 0.01), _mat("magnet_yellow", Color(0.98, 0.82, 0.2), 0.4), Vector3(90, 0, 0))
	_cyl(self, 0.022, 0.022, 0.015, Vector3(fridge_x + 0.2, 1.18, ff + 0.01), _mat("magnet_blue", Color(0.25, 0.55, 0.95), 0.4), Vector3(90, 0, 0))
	_inspect(self, Vector3(0.34, 0.42, 0.06), Vector3(fridge_x + 0.08, 1.0, ff + 0.02), "Crayon Drawing",
		"\"ME + DADDY\" — I drew this in first grade. He put it up the day I brought it home. It's never come down, not even when we got the new fridge.")
	_inspect(self, Vector3(1.05, 2.1, 0.85), Vector3(fridge_x, 1.025, fz), "Fridge",
		"Condiments, a leftover slice of pizza, and milk that expired last week.")

	# ── Kitchen island: butcher-block top, cutting board & knife, fruit basket ──
	var isl := Node3D.new()
	isl.position = Vector3(-2.4, 0.0, -25.85)
	add_child(isl)
	_box(isl, Vector3(1.9, 0.86, 0.8), Vector3(0, 0.43, -0.05), wood_body, Vector3.ZERO, true)
	var block := _tex_mat("butcher_block", "res://assets/textures/props/wood_warm.png", Vector3(2.0, 1.0, 1.0), Color(1.0, 0.86, 0.66), 0.6)
	_box(isl, Vector3(2.1, 0.06, 1.1), Vector3(0, 0.89, 0.05), block)
	for i in range(3):
		var fx := -0.62 + i * 0.62
		for d in range(3):
			_box(isl, Vector3(0.58, 0.24 - d * 0.02, 0.02), Vector3(fx, 0.71 - d * 0.26, -0.46), wood_front)
			_box(isl, Vector3(0.12, 0.018, 0.025), Vector3(fx, 0.74 - d * 0.26, -0.48), steel)
	# cutting board, knife, half an apple
	_box(isl, Vector3(0.42, 0.025, 0.28), Vector3(-0.35, 0.935, 0.05), _mat("cutting_board", Color(0.86, 0.68, 0.44), 0.7), Vector3(0, 8, 0))
	_box(isl, Vector3(0.2, 0.004, 0.035), Vector3(-0.3, 0.952, 0.02), steel, Vector3(0, 25, 0))
	_box(isl, Vector3(0.1, 0.018, 0.024), Vector3(-0.44, 0.957, 0.08), _mat("knife_handle", Color(0.08, 0.07, 0.07), 0.4), Vector3(0, 25, 0))
	var apple := _mat("apple_red", Color(0.78, 0.1, 0.12), 0.5)
	var apple_in := _mat("apple_flesh", Color(0.96, 0.92, 0.74), 0.7)
	_sphere(isl, 0.045, Vector3(-0.42, 0.97, 0.12), apple, Vector3(1, 0.9, 0.5))
	_box(isl, Vector3(0.08, 0.006, 0.08), Vector3(-0.42, 0.97, 0.1), apple_in)
	for i in range(3):
		_box(isl, Vector3(0.06, 0.014, 0.02), Vector3(-0.22 + i * 0.03, 0.955, 0.13 - i * 0.02), apple_in, Vector3(0, 30 + i * 10, 0))
	_inspect(isl, Vector3(0.5, 0.15, 0.35), Vector3(-0.35, 0.96, 0.05), "Cutting Board",
		"I cut up an apple and then forgot I was hungry.")
	# fruit basket
	var basket_p := Vector3(0.45, 0.92, 0.1)
	_cyl(isl, 0.19, 0.15, 0.1, basket_p + Vector3(0, 0.05, 0), _mat("wicker", Color(0.62, 0.44, 0.24), 0.95), Vector3.ZERO, 14)
	var fruit := [
		[Vector3(-0.08, 0.12, -0.05), 0.045, Color(0.80, 0.12, 0.14)],
		[Vector3(0.07, 0.12, 0.04), 0.045, Color(0.85, 0.18, 0.12)],
		[Vector3(0.02, 0.12, -0.08), 0.05, Color(0.98, 0.56, 0.12)],
		[Vector3(-0.06, 0.13, 0.07), 0.05, Color(0.98, 0.6, 0.15)],
		[Vector3(0.0, 0.17, 0.0), 0.042, Color(0.55, 0.75, 0.2)],
	]
	for f in fruit:
		_sphere(isl, float(f[1]), basket_p + (f[0] as Vector3), _mat("fruit_%s" % (f[2] as Color).to_html(), f[2], 0.5))
	for b in range(3):
		var ripe := Color(0.98, 0.86, 0.26) if b < 2 else Color(0.42, 0.30, 0.12)
		_box(isl, Vector3(0.2, 0.035, 0.04), basket_p + Vector3(0.02, 0.2 + b * 0.03, -0.02 + b * 0.03), _mat("banana_%d" % b, ripe, 0.6), Vector3(0, 20 + b * 8, 12 - b * 4))
	_inspect(isl, Vector3(0.45, 0.3, 0.45), basket_p + Vector3(0, 0.1, 0), "Fruit Basket",
		"Dad bought fruit before he left. The bananas have given up.")
	# two stools on the overhang side (one pulled out)
	for s in [[-0.5, 0.82, 0.0], [0.45, 0.62, 25.0]]:
		var st := Node3D.new()
		st.position = Vector3(float(s[0]), 0.0, float(s[1]))
		st.rotation_degrees.y = float(s[2])
		isl.add_child(st)
		_cyl(st, 0.18, 0.18, 0.05, Vector3(0, 0.66, 0), _mat("stool_seat", Color(0.16, 0.14, 0.18), 0.6), Vector3.ZERO, 16)
		for a in range(4):
			var ang := a * PI * 0.5 + PI * 0.25
			_box(st, Vector3(0.025, 0.66, 0.025), Vector3(cos(ang) * 0.12, 0.33, sin(ang) * 0.12), _mat("stool_leg", Color(0.10, 0.09, 0.10), 0.4, 0.6))
		_cyl(st, 0.13, 0.13, 0.015, Vector3(0, 0.24, 0), _mat("stool_leg", Color(0.10, 0.09, 0.10), 0.4, 0.6), Vector3.ZERO, 16)

	# ── Bigger dining table (seats four) ──
	var tbl := Node3D.new()
	tbl.position = Vector3(1.75, 0.0, -25.55)
	add_child(tbl)
	var table_wood := _tex_mat("table_wood", "res://assets/textures/props/dark_wood.png", Vector3(2.0, 1.0, 1.0), Color(0.95, 0.85, 0.82), 0.6)
	_box(tbl, Vector3(1.7, 0.05, 1.05), Vector3(0, 0.75, 0), table_wood, Vector3.ZERO, true)
	for lx in [-0.78, 0.78]:
		for lz in [-0.45, 0.45]:
			_box(tbl, Vector3(0.06, 0.73, 0.06), Vector3(lx, 0.365, lz), table_wood)
	_box(tbl, Vector3(1.2, 0.004, 0.32), Vector3(0, 0.777, 0), _mat("table_runner", Color(0.55, 0.16, 0.24), 0.9))
	# Dad's chair pushed in neatly; Alice's pulled out and turned
	_build_chair(tbl, Vector3(-0.4, 0.0, -0.62), 0.0, table_wood)
	_build_chair(tbl, Vector3(0.4, 0.0, -0.62), 0.0, table_wood)
	_build_chair(tbl, Vector3(-0.3, 0.0, 0.92), 160.0, table_wood)
	_build_chair(tbl, Vector3(0.4, 0.0, 0.62), 180.0, table_wood)
	# cereal bowl & spoon at Alice's spot, money under the salt shaker, college brochures
	_cyl(tbl, 0.08, 0.05, 0.06, Vector3(-0.3, 0.805, 0.3), bowl)
	_cyl(tbl, 0.07, 0.07, 0.005, Vector3(-0.3, 0.825, 0.3), _mat("milk", Color(0.95, 0.93, 0.86), 0.3))
	_box(tbl, Vector3(0.01, 0.01, 0.15), Vector3(-0.19, 0.83, 0.28), steel, Vector3(15, 30, 0))
	var cash := _mat("cash", Color(0.56, 0.72, 0.52), 0.9)
	for i in range(3):
		_box(tbl, Vector3(0.15, 0.004, 0.07), Vector3(0.45 + i * 0.012, 0.777 + i * 0.004, -0.2 + i * 0.01), cash, Vector3(0, _rng.randf_range(-12, 12), 0))
	_cyl(tbl, 0.022, 0.026, 0.08, Vector3(0.47, 0.815, -0.2), _mat("salt", Color(0.96, 0.96, 0.96), 0.3))
	_inspect(tbl, Vector3(0.3, 0.2, 0.2), Vector3(0.47, 0.8, -0.2), "Grocery Money",
		"Sixty dollars. Dad left it Monday. It's still here.")
	for i in range(3):
		_box(tbl, Vector3(0.21, 0.006, 0.28), Vector3(0.2 + i * 0.05, 0.778 + i * 0.006, 0.25), _mat("brochure_%d" % i, [Color(0.2, 0.3, 0.6), Color(0.65, 0.15, 0.2), Color(0.95, 0.95, 0.95)][i], 0.6), Vector3(0, -15 + i * 12, 0))
	_inspect(tbl, Vector3(0.35, 0.2, 0.35), Vector3(0.25, 0.8, 0.25), "College Brochures",
		"Three schools. Dad circled the one that's closest to home. Twice.")
	# pendant light over the table
	_cyl(self, 0.006, 0.006, 0.9, Vector3(1.75, CEIL_Y - 0.45, -25.55), _mat("cord", Color(0.08, 0.08, 0.08), 0.5))
	_cyl(self, 0.05, 0.2, 0.18, Vector3(1.75, CEIL_Y - 0.98, -25.55), _mat("pendant_shade", Color(0.12, 0.14, 0.16), 0.5, 0.4))
	_sphere(self, 0.05, Vector3(1.75, CEIL_Y - 1.08, -25.55), _glow_mat("pendant_bulb", Color(1.0, 0.86, 0.6), 2.5))
	_omni(Vector3(1.75, CEIL_Y - 1.2, -25.55), Color(1.0, 0.80, 0.56), 1.1, 4.0)

	# ── Calendar & a little cross-stitch on the inside wall ──
	var cal := Node3D.new()
	cal.position = Vector3(K_EAST_X - 0.01, 1.6, -26.6)
	cal.rotation_degrees.y = -90.0
	add_child(cal)
	_box(cal, Vector3(0.42, 0.6, 0.01), Vector3.ZERO, _mat("calendar", Color(0.97, 0.96, 0.94), 0.9))
	_box(cal, Vector3(0.42, 0.22, 0.012), Vector3(0, 0.2, 0.001), _mat("calendar_pic", Color(0.30, 0.42, 0.55), 0.8))
	_text(cal, "DECEMBER", Vector3(0, 0.06, 0.008), Vector3.ZERO, 0.0016, Color(0.25, 0.2, 0.3), 32)
	var red := _mat("red_marker", Color(0.85, 0.1, 0.12), 0.8)
	for d in range(28):
		var gx := -0.17 + (d % 7) * 0.057
		var gy := 0.0 - int(d / 7) * 0.06 - 0.03
		_box(cal, Vector3(0.05, 0.05, 0.002), Vector3(gx, gy, 0.008), _mat("cal_cell", Color(0.92, 0.90, 0.88), 0.9))
		if d < 13:
			_box(cal, Vector3(0.05, 0.006, 0.002), Vector3(gx, gy, 0.01), red, Vector3(0, 0, 45))
			_box(cal, Vector3(0.05, 0.006, 0.002), Vector3(gx, gy, 0.01), red, Vector3(0, 0, -45))
	_text(cal, "DAD\nHOME?", Vector3(-0.17 + 4 * 0.057, -0.03 - 2 * 0.06, 0.011), Vector3.ZERO, 0.0006, Color(0.18, 0.22, 0.45), 28)
	_inspect(cal, Vector3(0.5, 0.7, 0.2), Vector3.ZERO, "Calendar",
		"Every day X'd out in red. One Friday says 'DAD HOME?' in his handwriting. Even he put a question mark on it.")
	var cs := Node3D.new()
	cs.position = Vector3(K_EAST_X - 0.01, 1.75, -24.4)
	cs.rotation_degrees.y = -90.0
	add_child(cs)
	_box(cs, Vector3(0.34, 0.34, 0.02), Vector3.ZERO, _mat("hoop_wood", Color(0.72, 0.54, 0.34), 0.7))
	_box(cs, Vector3(0.3, 0.3, 0.022), Vector3.ZERO, _mat("aida_cloth", Color(0.95, 0.93, 0.86), 0.95))
	_text(cs, "home\nsweet\nhome", Vector3(0, 0, 0.014), Vector3.ZERO, 0.0016, Color(0.62, 0.2, 0.3), 30)
	_inspect(cs, Vector3(0.4, 0.4, 0.1), Vector3.ZERO, "Cross-Stitch",
		"Mom made this the year we moved in. She didn't take it with her.")

	# ── Big leafy plant in the corner by the doorway ──
	_build_big_plant(Vector3(K_EAST_X - 0.38, 0.0, DIVIDER_Z - 0.42))

	# ── Trash can tucked in the far-left corner, Dad's bathroom scale beside it ──
	var tc := Vector3(MIN_X + 0.3, 0.0, DIVIDER_Z - 0.36)
	_cyl(self, 0.2, 0.18, 0.62, tc + Vector3(0, 0.31, 0), _mat("trash_can", Color(0.24, 0.24, 0.26), 0.4, 0.5))
	_box(self, Vector3(0.34, 0.04, 0.34), tc + Vector3(0, 0.66, 0), _mat("pizza_box", Color(0.78, 0.64, 0.44), 0.9), Vector3(18, 25, 8))
	_sphere(self, 0.1, tc + Vector3(0.06, 0.66, -0.08), _mat("trash_bag", Color(0.10, 0.10, 0.12), 0.3), Vector3(1.2, 0.7, 1.0))
	_box(self, Vector3(0.2, 0.06, 0.1), tc + Vector3(0.12, 0.66, 0.1), _mat("noodle_cup", Color(0.96, 0.94, 0.90), 0.6), Vector3(60, 0, 20))
	_inspect(self, Vector3(0.5, 0.8, 0.5), tc + Vector3(0, 0.4, 0), "Trash Can",
		"Overflowing. Taking it out means going outside in the dark. Tomorrow.")
	var sc := tc + Vector3(0.12, 0.0, -0.95)
	_box(self, Vector3(0.3, 0.04, 0.32), sc + Vector3(0, 0.02, 0), _mat("scale_body", Color(0.92, 0.93, 0.95), 0.3), Vector3(0, 12, 0))
	_box(self, Vector3(0.24, 0.004, 0.2), sc + Vector3(0, 0.042, 0.03), _mat("scale_pad", Color(0.75, 0.78, 0.82), 0.6), Vector3(0, 12, 0))
	_box(self, Vector3(0.09, 0.005, 0.04), sc + Vector3(-0.012, 0.043, -0.11), _mat("scale_display", Color(0.12, 0.16, 0.14), 0.2), Vector3(0, 12, 0))
	_inspect(self, Vector3(0.36, 0.12, 0.38), sc + Vector3(0, 0.05, 0), "Bathroom Scale",
		"Dad brought it down here to 'keep himself honest' when he started his diet. That was two diets ago.")

	# ── Kitchen lighting: buzzing fluorescent over the island (flickers sometimes) ──
	_box(self, Vector3(1.3, 0.08, 0.32), Vector3(-2.4, CEIL_Y - 0.14, -25.9), _mat("fixture_body", Color(0.85, 0.85, 0.86), 0.4))
	_kitchen_tube_mat = _glow_mat("kitchen_tube", Color(0.92, 0.97, 1.0), 2.2)
	_box(self, Vector3(1.2, 0.03, 0.24), Vector3(-2.4, CEIL_Y - 0.19, -25.9), _kitchen_tube_mat)
	_kitchen_light = _omni(Vector3(-2.4, CEIL_Y - 0.5, -25.9), Color(0.90, 0.96, 1.0), 1.4, 8.0)
	_omni(Vector3(sink_x, 1.5, wall_z + 0.6), Color(1.0, 0.86, 0.66), 0.5, 2.8) # under-cabinet glow by the sink


func _base_unit(unit: Node3D, w: float, kind: String, body: Material, front: Material, steel: Material) -> void:
	"""One base cabinet in local space: width w along X, front face at +Z (COUNTER_D/2)."""
	var fz := COUNTER_D * 0.5
	var pull := _mat("cab_pull", Color(0.12, 0.11, 0.10), 0.3, 0.7)
	var kick := _mat("toe_kick", Color(0.08, 0.06, 0.08), 0.9)
	if kind == "sink":
		# low body so the basins have room to dip down; doors still cover the front
		_box(unit, Vector3(w, 0.62, COUNTER_D - 0.02), Vector3(0, 0.31, -0.01), body, Vector3.ZERO, true)
		_box(unit, Vector3(0.02, 0.86, COUNTER_D), Vector3(-w * 0.5 + 0.01, 0.43, 0), body, Vector3.ZERO, true)
		_box(unit, Vector3(0.02, 0.86, COUNTER_D), Vector3(w * 0.5 - 0.01, 0.43, 0), body, Vector3.ZERO, true)
	else:
		_box(unit, Vector3(w, 0.86, COUNTER_D - 0.02), Vector3(0, 0.43, -0.01), body, Vector3.ZERO, true)
	_box(unit, Vector3(w, 0.09, 0.02), Vector3(0, 0.045, fz - 0.05), kick)
	var fw := w - 0.03
	match kind:
		"drawers":
			var hs := [0.17, 0.24, 0.32]
			var y := 0.86 - 0.02
			for h in hs:
				_box(unit, Vector3(fw, h - 0.02, 0.02), Vector3(0, y - h * 0.5, fz), front)
				_box(unit, Vector3(minf(0.16, fw * 0.4), 0.018, 0.025), Vector3(0, y - 0.06, fz + 0.02), pull)
				y -= h
		"door":
			_box(unit, Vector3(fw, 0.12, 0.02), Vector3(0, 0.78, fz), front)
			_box(unit, Vector3(fw, 0.6, 0.02), Vector3(0, 0.4, fz), front)
			_box(unit, Vector3(0.018, 0.1, 0.025), Vector3(fw * 0.5 - 0.06, 0.6, fz + 0.02), pull)
		"doors", "sink":
			if kind == "doors":
				_box(unit, Vector3(fw, 0.12, 0.02), Vector3(0, 0.78, fz), front)
				_box(unit, Vector3(0.14, 0.018, 0.025), Vector3(0, 0.78, fz + 0.02), pull)
			else:
				_box(unit, Vector3(fw, 0.12, 0.02), Vector3(0, 0.78, fz), front) # false drawer front
			var dw := fw * 0.5 - 0.01
			for side in [-1.0, 1.0]:
				_box(unit, Vector3(dw, 0.6, 0.02), Vector3(side * (dw * 0.5 + 0.005), 0.4, fz), front)
				_box(unit, Vector3(0.018, 0.1, 0.025), Vector3(side * 0.05, 0.6, fz + 0.02), pull)
		"dishwasher":
			_box(unit, Vector3(fw, 0.74, 0.03), Vector3(0, 0.46, fz + 0.005), steel)
			_box(unit, Vector3(fw, 0.08, 0.03), Vector3(0, 0.79, fz + 0.005), _mat("dw_panel", Color(0.16, 0.16, 0.18), 0.3, 0.4))
			_box(unit, Vector3(fw - 0.1, 0.025, 0.04), Vector3(0, 0.71, fz + 0.035), steel)
			_box(unit, Vector3(0.02, 0.012, 0.005), Vector3(fw * 0.5 - 0.06, 0.79, fz + 0.022), _glow_mat("dw_led", Color(0.3, 1.0, 0.45), 3.0))


func _upper_run(parent: Node3D, a: float, b: float, wall: float, along_z: bool, body: Material, front: Material) -> void:
	"""Wall cabinets between a and b. along_z=false: on the north wall (wall = its z). true: on the west wall (wall = its x)."""
	var length := absf(b - a)
	var mid := (a + b) * 0.5
	var root := Node3D.new()
	if along_z:
		root.position = Vector3(wall + 0.18, 2.26, mid)
		root.rotation_degrees.y = 90.0
	else:
		root.position = Vector3(mid, 2.26, wall + 0.18)
	parent.add_child(root)
	_box(root, Vector3(length, 0.78, 0.36), Vector3.ZERO, body)
	var n := maxi(1, int(round(length / 0.5)))
	var dw := length / float(n)
	var pull := _mat("cab_pull", Color(0.12, 0.11, 0.10), 0.3, 0.7)
	for i in range(n):
		var cx := -length * 0.5 + dw * (i + 0.5)
		_box(root, Vector3(dw - 0.03, 0.72, 0.02), Vector3(cx, 0, 0.19), front)
		_box(root, Vector3(0.018, 0.1, 0.025), Vector3(cx + (dw * 0.5 - 0.06) * (1.0 if i % 2 == 0 else -1.0), -0.27, 0.21), pull)


func _build_big_plant(p: Vector3) -> void:
	_cyl(self, 0.3, 0.24, 0.5, p + Vector3(0, 0.25, 0), _mat("big_pot", Color(0.18, 0.20, 0.22), 0.5))
	_cyl(self, 0.28, 0.28, 0.02, p + Vector3(0, 0.49, 0), _mat("soil", Color(0.18, 0.12, 0.08), 1.0))
	var stem := _mat("plant_stem", Color(0.32, 0.24, 0.14), 0.8)
	var leaf_a := _mat("big_leaf_a", Color(0.20, 0.46, 0.22), 0.6)
	var leaf_b := _mat("big_leaf_b", Color(0.26, 0.56, 0.26), 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for s in range(3):
		var ang := s * TAU / 3.0 + 0.4
		var lean := Vector3(cos(ang), 0, sin(ang)) * 0.12
		var h := 1.15 + s * 0.22
		var st := _cyl(self, 0.018, 0.024, h, p + Vector3(0, 0.5 + h * 0.5, 0) + lean * 0.5, stem)
		st.rotation_degrees = Vector3(rad_to_deg(lean.z) * 0.6, 0, -rad_to_deg(lean.x) * 0.6)
		for l in range(10):
			var t := 0.25 + l * 0.075
			var la := rng.randf() * TAU
			var lp := p + Vector3(0, 0.5 + h * t, 0) + lean * t + Vector3(cos(la), 0, sin(la)) * 0.16
			var lf := _sphere(self, 0.19, lp, leaf_a if (l + s) % 2 == 0 else leaf_b, Vector3(1.0, 0.18, 0.62))
			lf.rotation_degrees = Vector3(rng.randf_range(-25, 25), rad_to_deg(-la), rng.randf_range(-30, 10))
	_inspect(self, Vector3(0.8, 1.9, 0.8), p + Vector3(0, 0.95, 0), "Fiddle-Leaf Fig",
		"The only plant in this house that's thriving. It's plastic.")


func _child_drawing_image() -> Image:
	"""A first-grader's crayon drawing: a tall dad & a little girl holding hands under a big sun."""
	var W := 80
	var H := 100
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.98, 0.97, 0.92))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	# paper aged a touch at the edges + tape
	for x in range(W):
		img.set_pixel(x, 0, Color(0.88, 0.85, 0.76)); img.set_pixel(x, H - 1, Color(0.88, 0.85, 0.76))
	for y in range(H):
		img.set_pixel(0, y, Color(0.88, 0.85, 0.76)); img.set_pixel(W - 1, y, Color(0.88, 0.85, 0.76))
	# grass scribble
	var grass := Color(0.22, 0.66, 0.24)
	for x in range(1, W - 1, 2):
		_crayon(img, Vector2(x, H - 6), Vector2(x + rng.randi_range(-1, 2), H - 12 - rng.randi_range(0, 4)), grass, rng)
	# sun with rays
	var sun := Color(1.0, 0.80, 0.08)
	_crayon_ring(img, Vector2(14, 14), 7, sun, rng, true)
	for i in range(8):
		var a := i * TAU / 8.0
		_crayon(img, Vector2(14, 14) + Vector2(cos(a), sin(a)) * 9.0, Vector2(14, 14) + Vector2(cos(a), sin(a)) * 13.0, sun, rng)
	# blue sky scribble strip
	var sky := Color(0.35, 0.62, 0.95)
	for x in range(30, W - 2, 3):
		_crayon(img, Vector2(x, 4), Vector2(x + 2, 9), sky, rng)
	# DAD: tall, brown hair, blue shirt
	var skin := Color(0.92, 0.66, 0.50)
	var brown := Color(0.42, 0.24, 0.12)
	var dad_x := 28.0
	_crayon_ring(img, Vector2(dad_x, 32), 6, skin, rng, true)
	_crayon(img, Vector2(dad_x - 6, 28), Vector2(dad_x + 6, 27), brown, rng)
	_crayon(img, Vector2(dad_x - 5, 26), Vector2(dad_x + 5, 25), brown, rng)
	img.set_pixel(int(dad_x) - 2, 31, Color.BLACK); img.set_pixel(int(dad_x) + 2, 31, Color.BLACK)
	_crayon(img, Vector2(dad_x - 2, 35), Vector2(dad_x + 2, 35), Color(0.8, 0.1, 0.1), rng)
	var shirt := Color(0.15, 0.35, 0.85)
	for yy in range(39, 62, 2):
		_crayon(img, Vector2(dad_x - 5, yy), Vector2(dad_x + 5, yy), shirt, rng)
	_crayon(img, Vector2(dad_x - 5, 42), Vector2(dad_x - 13, 56), skin, rng)
	_crayon(img, Vector2(dad_x + 5, 42), Vector2(dad_x + 16, 62), skin, rng) # reaching down to hold her hand
	var pants := Color(0.18, 0.18, 0.22)
	_crayon(img, Vector2(dad_x - 3, 62), Vector2(dad_x - 7, 84), pants, rng)
	_crayon(img, Vector2(dad_x + 3, 62), Vector2(dad_x + 7, 84), pants, rng)
	# ALICE: little, black pigtails, pink triangle dress
	var kid_x := 50.0
	var black := Color(0.06, 0.05, 0.08)
	_crayon_ring(img, Vector2(kid_x, 52), 5, skin, rng, true)
	_crayon(img, Vector2(kid_x - 5, 48), Vector2(kid_x + 5, 48), black, rng)
	_crayon(img, Vector2(kid_x - 6, 49), Vector2(kid_x - 10, 56), black, rng)
	_crayon(img, Vector2(kid_x + 6, 49), Vector2(kid_x + 10, 56), black, rng)
	img.set_pixel(int(kid_x) - 2, 51, Color.BLACK); img.set_pixel(int(kid_x) + 2, 51, Color.BLACK)
	_crayon(img, Vector2(kid_x - 2, 54), Vector2(kid_x + 2, 54), Color(0.8, 0.1, 0.1), rng)
	var pink := Color(0.98, 0.40, 0.70)
	for yy in range(58, 75, 2):
		var half := 2.0 + float(yy - 58) * 0.45
		_crayon(img, Vector2(kid_x - half, yy), Vector2(kid_x + half, yy), pink, rng)
	_crayon(img, Vector2(kid_x - 3, 60), Vector2(kid_x - 6, 62), skin, rng) # hand meets dad's
	_crayon(img, Vector2(kid_x + 3, 60), Vector2(kid_x + 9, 66), skin, rng)
	_crayon(img, Vector2(kid_x - 3, 75), Vector2(kid_x - 4, 84), black, rng)
	_crayon(img, Vector2(kid_x + 3, 75), Vector2(kid_x + 4, 84), black, rng)
	# a big lopsided heart between them
	var red := Color(0.90, 0.10, 0.18)
	var hc := Vector2(41, 22)
	for t in range(0, 60):
		var a := float(t) / 60.0 * TAU
		var hx := 16.0 * pow(sin(a), 3)
		var hy := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		_dot(img, hc + Vector2(hx, hy) * 0.32, 0, red)
	# wobbly "ME" and "DADDY" letters (crayon block print, purple)
	var purple := Color(0.50, 0.20, 0.75)
	_crayon_text(img, "ME+DADDY", Vector2(6, H - 22), purple, rng)
	return img


func _dot(img: Image, p: Vector2, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r:
				var x := int(round(p.x)) + dx
				var y := int(round(p.y)) + dy
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, col)


func _crayon(img: Image, a: Vector2, b: Vector2, col: Color, rng: RandomNumberGenerator) -> void:
	var steps := maxi(1, int(a.distance_to(b) * 1.5))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / float(steps)) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
		var c := col.darkened(rng.randf_range(0.0, 0.12))
		_dot(img, p, 0, c)
		if rng.randf() < 0.55:
			_dot(img, p + Vector2(0, 1), 0, c)


func _crayon_ring(img: Image, c: Vector2, r: float, col: Color, rng: RandomNumberGenerator, filled: bool = false) -> void:
	if filled:
		for yy in range(int(-r), int(r) + 1, 2):
			var hw := sqrt(maxf(0.0, r * r - yy * yy))
			_crayon(img, c + Vector2(-hw, yy), c + Vector2(hw, yy), col.lightened(0.15), rng)
	for i in range(int(r * 8)):
		var a := float(i) / (r * 8.0) * TAU
		_dot(img, c + Vector2(cos(a), sin(a)) * r, 0, col.darkened(0.2))


func _crayon_text(img: Image, txt: String, origin: Vector2, col: Color, rng: RandomNumberGenerator) -> void:
	# 3x5 blocky glyphs, drawn as wobbly crayon strokes
	var glyphs := {
		"M": ["101", "111", "101", "101", "101"], "E": ["111", "100", "110", "100", "111"],
		"D": ["110", "101", "101", "101", "110"], "A": ["010", "101", "111", "101", "101"],
		"Y": ["101", "101", "010", "010", "010"], "+": ["000", "010", "111", "010", "000"],
	}
	var x := origin.x
	for ch in txt:
		var g: Array = glyphs.get(ch, ["000", "000", "000", "000", "000"])
		var wob := rng.randf_range(-1.0, 1.0)
		for row in range(5):
			for colm in range(3):
				if str(g[row])[colm] == "1":
					_dot(img, Vector2(x + colm * 2, origin.y + row * 2 + wob), 0, col)
					_dot(img, Vector2(x + colm * 2 + 1, origin.y + row * 2 + wob), 0, col)
					_dot(img, Vector2(x + colm * 2, origin.y + row * 2 + 1 + wob), 0, col)
		x += 8.5


func _build_christmas_tree(p: Vector3) -> void:
	var tree := Hearth.place(self,"fir",p)
	Hearth.solid(tree,Vector3(0,.855,0),Vector3(.885,1.71,.885))
	Hearth.ground(tree,Vector3(0,.003,0),Vector2(1.82,1.82))
	# Bulbs follow the garland in hearth.py. One short section has burnt out.
	for hue in ["ff624c","ffe486","6dcaff","c7ff8f","ff7293"]:
		_tree_bulbs.append(_glow_mat("bulb_"+hue, Color(hue),2.4))
	var dead := _mat("tree_bulb_dead",Color("473d46"))
	for i in range(1,141,2):
		var t := i/140.0
		var angle := t*TAU*7.
		var r := .718-.64*t
		var loc := Vector3(r*cos(angle),.464+2.005*t,r*sin(angle))
		_sphere(tree,.023,loc,dead if i>52 and i<66 else _tree_bulbs[i%5])
	var gift := p + Vector3(-.125,0,.649)
	_tree_light = _omni(p + Vector3(0.3, 1.1, 0.4), Color(1.0, 0.7, 0.5), 0.8, 3.2)
	_inspect(self, Vector3(1.0, 1.7, 1.0), p + Vector3(0, 1.25, 0), "Christmas Tree",
		"I put it up by myself this year. Dad said he'd be home to put the star on. The star's still in the box.")
	_inspect(self, Vector3(0.4, 0.3, 0.35), gift + Vector3(0, 0.12, 0), "Present",
		"From Dad. Mailed early. 'DON'T OPEN TILL CHRISTMAS' — he underlined it twice.")


func _build_chair(parent: Node3D, pos: Vector3, rot_y: float, mat: Material) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation_degrees.y = rot_y
	parent.add_child(ch)
	_box(ch, Vector3(0.44, 0.04, 0.42), Vector3(0, 0.46, 0), mat, Vector3.ZERO, true)
	for lx in [-0.19, 0.19]:
		for lz in [-0.18, 0.18]:
			_box(ch, Vector3(0.035, 0.46, 0.035), Vector3(lx, 0.23, lz), mat)
	_box(ch, Vector3(0.44, 0.5, 0.04), Vector3(0, 0.72, 0.2), mat)


# ─────────────────────────────────────────────────────────────────────────────
# Ambient life: TV flicker, fluorescent flicker, slow fan
# ─────────────────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	if _tv_light:
		var t := Time.get_ticks_msec() * 0.001
		var f := 0.75 + 0.15 * sin(t * 7.3) + 0.1 * sin(t * 17.1 + 1.3)
		_tv_light.light_energy = 0.9 * f
	if _fan_blades:
		_fan_blades.rotation.y += delta * 1.1
	if not _tree_bulbs.is_empty():
		var tt := Time.get_ticks_msec() * 0.001
		for i in range(_tree_bulbs.size()):
			_tree_bulbs[i].emission_energy_multiplier = 1.2 + 1.6 * (0.5 + 0.5 * sin(tt * 2.2 + i * 1.7))
		if _tree_light:
			_tree_light.light_energy = 0.65 + 0.2 * sin(tt * 1.3)

	if _kitchen_light:
		if _flicker_t > 0.0:
			_flicker_t -= delta
			var on := _rng.randf() > 0.45
			_kitchen_light.light_energy = 1.5 if on else 0.25
			_kitchen_tube_mat.emission_energy_multiplier = 2.2 if on else 0.2
			if _flicker_t <= 0.0:
				_kitchen_light.light_energy = 1.5
				_kitchen_tube_mat.emission_energy_multiplier = 2.2
		else:
			_flicker_cd -= delta
			if _flicker_cd <= 0.0:
				_flicker_cd = _rng.randf_range(6.0, 16.0)
				_flicker_t = _rng.randf_range(0.25, 0.7)
