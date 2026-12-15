class_name HouseInterior
extends Node3D

## Alice's House — the Living Room & Kitchen at the far end of the Sorting Hallway.
##
## Layout (top-down, -Z is "north", away from Alice's bedroom):
##
##   z -30.2  ┌───────────────── north wall (sink window) ─────────────────┐
##            │ stove   counter   sink  pills  coffee  microwave   fridge  │
##            │                                   dining table           │  KITCHEN
##   z -23.0  ├──── divider wall (half) ────┤          (open half)       │
##            │  TV      plant              │                 bookshelf  │
##            │   coffee table              │     Dad's recliner         │  LIVING ROOM
##            │  sofa (blanket, pillow)     │                 front door │
##   z -14.7  └───────────┤ archway from hallway ├─────────────────────────┘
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
const NORTH_Z := -30.2
const CEIL_Y := 3.7
const WALL_H := 3.8
const ARCH_HALF_W := 1.3
const ARCH_TOP := 2.75

var _mats: Dictionary = {}
var _tv_light: OmniLight3D
var _tv_screen_mat: StandardMaterial3D
var _kitchen_light: OmniLight3D
var _kitchen_tube_mat: StandardMaterial3D
var _fan_blades: Node3D
var _flicker_cd: float = 4.0
var _flicker_t: float = 0.0
var _rng := RandomNumberGenerator.new()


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
	var wood_floor := _tex_mat("floor_wood", "res://assets/textures/props/wood_warm.png", Vector3(6.0, 10.0, 1.0), Color(0.78, 0.66, 0.62), 0.75)
	var tile_floor := _pattern_mat("floor_tile", _checker_image(Color(0.86, 0.84, 0.80), Color(0.18, 0.15, 0.20)), Vector3(40.0, 22.0, 1.0), 0.45)
	var lr_wall := _tex_mat("lr_wall", "res://assets/textures/props/hallway_wallpaper.png", Vector3(6.0, 1.0, 1.0), Color(0.60, 0.50, 0.66), 0.85)
	var hall_face := _tex_mat("hall_face", "res://assets/textures/props/hallway_wallpaper.png", Vector3(3.0, 1.0, 1.0), Color.WHITE, 0.85)
	var kit_wall := _mat("kit_wall", Color(0.50, 0.58, 0.54), 0.9)
	var ceil := _mat("house_ceil", Color(0.22, 0.17, 0.27), 0.9)
	var trim := _tex_mat("dark_trim", "res://assets/textures/props/dark_wood.png", Vector3(1.0, 1.0, 1.0), Color(0.80, 0.74, 0.76), 0.7)

	var lr_len := HALL_END_Z - DIVIDER_Z # 8.3
	var k_len := DIVIDER_Z - NORTH_Z     # 7.2
	var width := MAX_X - MIN_X

	# Floors & ceiling
	_box(self, Vector3(width, 0.2, lr_len), Vector3(0.0, -0.1, (HALL_END_Z + DIVIDER_Z) * 0.5), wood_floor, Vector3.ZERO, true)
	_box(self, Vector3(width, 0.2, k_len), Vector3(0.0, -0.1, (DIVIDER_Z + NORTH_Z) * 0.5), tile_floor, Vector3.ZERO, true)
	_box(self, Vector3(width + 0.4, 0.2, lr_len + k_len + 0.2), Vector3(0.0, CEIL_Y, (HALL_END_Z + NORTH_Z) * 0.5), ceil, Vector3.ZERO, true)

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
	# Arch trim (posts + header)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.14, ARCH_TOP, 0.34), Vector3(side * (ARCH_HALF_W + 0.02), ARCH_TOP * 0.5, HALL_END_Z), trim)
	_box(self, Vector3(ARCH_HALF_W * 2.0 + 0.32, 0.16, 0.34), Vector3(0.0, ARCH_TOP + 0.06, HALL_END_Z), trim)

	# The half divider wall between living room & kitchen (west half only)
	var div_w := DIVIDER_END_X - MIN_X
	var div_cx := (MIN_X + DIVIDER_END_X) * 0.5
	_box(self, Vector3(div_w, WALL_H, 0.1), Vector3(div_cx, 1.8, DIVIDER_Z + 0.05), lr_wall, Vector3.ZERO, true)
	_box(self, Vector3(div_w, WALL_H, 0.1), Vector3(div_cx, 1.8, DIVIDER_Z - 0.05), kit_wall, Vector3.ZERO, true)
	_box(self, Vector3(0.18, WALL_H - 0.1, 0.28), Vector3(DIVIDER_END_X, 1.75, DIVIDER_Z), trim)
	# A dark-wood beam across the open half marks the change from living room to kitchen
	_box(self, Vector3(MAX_X - DIVIDER_END_X, 0.22, 0.28), Vector3((MAX_X + DIVIDER_END_X) * 0.5, CEIL_Y - 0.2, DIVIDER_Z), trim)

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
	var dark_wood := _tex_mat("dark_wood", "res://assets/textures/props/dark_wood.png", Vector3.ONE, Color(0.85, 0.80, 0.82), 0.65)
	var couch := _mat("couch", Color(0.20, 0.18, 0.24), 0.95)
	var couch_cush := _mat("couch_cush", Color(0.25, 0.22, 0.30), 0.95)
	var leather := _mat("leather", Color(0.36, 0.20, 0.12), 0.55)
	var plaid := _tex_mat("plaid_blanket", "res://assets/textures/props/red_black_plaid.png", Vector3(2.0, 2.0, 1.0), Color.WHITE, 0.95)

	# ── Rug ──
	var rug := _mat("lr_rug", Color(0.34, 0.16, 0.30), 1.0)
	_box(self, Vector3(3.6, 0.02, 2.8), Vector3(-3.3, 0.01, -19.6), rug)
	_box(self, Vector3(3.3, 0.021, 2.5), Vector3(-3.3, 0.011, -19.6), _mat("lr_rug_inner", Color(0.44, 0.22, 0.38), 1.0))

	# ── TV stand + CRT TV against the divider wall (left on, nobody watching) ──
	_box(self, Vector3(1.9, 0.55, 0.5), Vector3(-3.3, 0.275, -22.65), dark_wood, Vector3.ZERO, true)
	_box(self, Vector3(1.8, 0.02, 0.44), Vector3(-3.3, 0.24, -22.62), _mat("stand_shelf_shadow", Color(0.08, 0.05, 0.07), 1.0))
	var tv := _glb(self, "crt_tv", Vector3(-3.3, 0.55, -22.55), 0.0, 1.0)
	tv.name = "LivingRoomTV"
	_tv_screen_mat = _glow_mat("tv_screen", Color(0.42, 0.62, 0.95), 1.4)
	_box(self, Vector3(0.52, 0.40, 0.01), Vector3(-3.3, 1.12, -22.25), _tv_screen_mat)
	_tv_light = _omni(Vector3(-3.3, 1.1, -21.7), Color(0.55, 0.70, 1.0), 0.9, 4.5)
	# console + cables + a little stack of DVDs on the lower shelf
	_box(self, Vector3(0.36, 0.08, 0.26), Vector3(-3.75, 0.08, -22.6), _mat("console", Color(0.10, 0.10, 0.12), 0.4))
	for i in range(4):
		_box(self, Vector3(0.14, 0.02, 0.19), Vector3(-2.75, 0.06 + i * 0.022, -22.6), _mat("dvd_%d" % i, [Color(0.6, 0.1, 0.2), Color(0.1, 0.1, 0.1), Color(0.3, 0.2, 0.5), Color(0.8, 0.8, 0.8)][i], 0.5), Vector3(0, _rng.randf_range(-12, 12), 0))
	_inspect(self, Vector3(1.0, 0.8, 0.8), Vector3(-3.3, 0.95, -22.3), "The TV",
		"Left on again. Some late-night infomercial about knives. The noise helps.")

	# ── Sofa facing the TV ──
	var sofa := Node3D.new()
	sofa.position = Vector3(-3.3, 0.0, -17.6)
	add_child(sofa)
	_box(sofa, Vector3(2.4, 0.42, 0.95), Vector3(0, 0.21, 0), couch, Vector3.ZERO, true)
	_box(sofa, Vector3(2.4, 0.62, 0.24), Vector3(0, 0.73, 0.36), couch, Vector3(-6, 0, 0), true)
	for side in [-1.0, 1.0]:
		_box(sofa, Vector3(0.2, 0.64, 0.95), Vector3(side * 1.1, 0.32, 0), couch, Vector3.ZERO, true)
		_box(sofa, Vector3(1.0, 0.14, 0.74), Vector3(side * 0.5, 0.49, -0.07), couch_cush, Vector3(0, 0, side * 1.5))
		_box(sofa, Vector3(1.0, 0.46, 0.14), Vector3(side * 0.5, 0.80, 0.24), couch_cush, Vector3(-10, 0, 0))
	# head pillow on the left armrest end + rumpled plaid blanket: she sleeps out here sometimes
	var pil := _glb(sofa, "pillow_backrest", Vector3(-0.78, 0.66, -0.05), 0.0, 1.0)
	pil.rotation_degrees = Vector3(0, 90, 0)
	_box(sofa, Vector3(1.5, 0.05, 0.9), Vector3(0.15, 0.6, -0.06), plaid, Vector3(0, 8, -3))
	_box(sofa, Vector3(0.7, 0.04, 0.45), Vector3(0.62, 0.28, -0.52), plaid, Vector3(72, 8, 0))   # spilling off the front
	_box(sofa, Vector3(0.55, 0.06, 0.4), Vector3(0.95, 0.03, -0.78), plaid, Vector3(0, 20, 0))    # pooled on the floor
	_glb(sofa, "pillow_hotpink", Vector3(0.78, 0.72, 0.12), -20.0, 0.75).rotation_degrees.x = -55.0
	_glb(sofa, "edgy_plush_bunny", Vector3(0.88, 0.56, -0.02), 160.0, 0.8)
	# phone charger cable trailing to the wall
	var cable := _mat("cable", Color(0.95, 0.95, 0.95), 0.5)
	_box(sofa, Vector3(0.012, 0.012, 1.1), Vector3(-1.32, 0.01, 0.42), cable, Vector3(0, 70, 0))
	_inspect(sofa, Vector3(2.4, 0.9, 1.0), Vector3(0, 0.55, 0), "The Couch",
		"My pillow and blanket are still out here. My room's too quiet some nights. This one's quiet too, but the TV talks.")

	# ── Coffee table ──
	var ct := Node3D.new()
	ct.position = Vector3(-3.3, 0.0, -19.55)
	add_child(ct)
	_box(ct, Vector3(1.3, 0.06, 0.66), Vector3(0, 0.42, 0), dark_wood, Vector3.ZERO, true)
	for lx in [-0.58, 0.58]:
		for lz in [-0.27, 0.27]:
			_box(ct, Vector3(0.06, 0.4, 0.06), Vector3(lx, 0.2, lz), dark_wood)
	var cup := _mat("noodle_cup", Color(0.96, 0.94, 0.90), 0.6)
	var cup_band := _mat("noodle_band", Color(0.85, 0.16, 0.18), 0.6)
	for p in [Vector3(-0.4, 0.51, 0.1), Vector3(-0.22, 0.51, -0.14)]:
		_cyl(ct, 0.065, 0.05, 0.13, p, cup)
		_cyl(ct, 0.0665, 0.062, 0.04, p + Vector3(0, 0.02, 0), cup_band)
	var chopsticks := _mat("chopsticks", Color(0.84, 0.72, 0.52), 0.7)
	_box(ct, Vector3(0.008, 0.008, 0.22), Vector3(-0.4, 0.59, 0.12), chopsticks, Vector3(30, 20, 0))
	_glb(ct, "desk_mug", Vector3(0.18, 0.45, 0.12), 40.0, 1.0)
	_box(ct, Vector3(0.05, 0.02, 0.17), Vector3(0.45, 0.46, -0.1), _mat("remote", Color(0.08, 0.08, 0.08), 0.4), Vector3(0, -25, 0))
	# sketchbook with a pencil
	_box(ct, Vector3(0.3, 0.025, 0.22), Vector3(0.2, 0.465, -0.15), _mat("sketchbook", Color(0.06, 0.05, 0.07), 0.8), Vector3(0, 12, 0))
	_box(ct, Vector3(0.006, 0.006, 0.17), Vector3(0.26, 0.485, -0.12), _mat("pencil", Color(0.95, 0.78, 0.18), 0.6), Vector3(0, -50, 0))
	# crumpled tissues & candy wrappers
	var tissue := _mat("tissue", Color(0.97, 0.97, 0.98), 1.0)
	for p in [Vector3(0.5, 0.48, 0.18), Vector3(0.56, 0.47, 0.06), Vector3(0.42, 0.03, 0.42)]:
		_sphere(ct, 0.04, p, tissue, Vector3(1.0, 0.7, 0.9))
	for i in range(4):
		var wc: Color = [Color(1.0, 0.5, 0.1), Color(0.6, 0.2, 0.8), Color(0.95, 0.85, 0.2), Color(0.2, 0.7, 0.4)][i]
		_box(ct, Vector3(0.07, 0.006, 0.04), Vector3(-0.05 + i * 0.07, 0.453, 0.2 - (i % 2) * 0.05), _mat("wrapper_%d" % i, wc, 0.3), Vector3(0, _rng.randf_range(0, 180), 0))
	_inspect(ct, Vector3(1.3, 0.5, 0.7), Vector3(0, 0.42, 0), "Coffee Table",
		"Two noodle cups, one mug, zero plates. Tissues I keep meaning to throw away. My sketchbook's open to the same unfinished page.")

	# ── Floor lamp by the couch ──
	var lamp_x := -5.3
	var lamp_z := -17.2
	_cyl(self, 0.16, 0.18, 0.04, Vector3(lamp_x, 0.02, lamp_z), _mat("lamp_iron", Color(0.10, 0.09, 0.10), 0.5, 0.5))
	_cyl(self, 0.018, 0.018, 1.5, Vector3(lamp_x, 0.77, lamp_z), _mat("lamp_iron", Color(0.10, 0.09, 0.10), 0.5, 0.5))
	_cyl(self, 0.14, 0.24, 0.3, Vector3(lamp_x, 1.6, lamp_z), _glow_mat("lamp_shade", Color(0.98, 0.70, 0.52), 0.9))
	_omni(Vector3(lamp_x, 1.5, lamp_z + 0.2), Color(1.0, 0.72, 0.48), 1.4, 6.0)
	# side table with a lamp-lit framed photo of Alice & Maya
	_box(self, Vector3(0.45, 0.55, 0.45), Vector3(-5.25, 0.275, -18.2), dark_wood, Vector3.ZERO, true)
	_box(self, Vector3(0.18, 0.22, 0.02), Vector3(-5.25, 0.66, -18.25), _mat("photo_frame_black", Color(0.05, 0.04, 0.05), 0.6), Vector3(-10, 60, 0))
	_box(self, Vector3(0.14, 0.18, 0.005), Vector3(-5.242, 0.66, -18.24), _mat("photo_print", Color(0.80, 0.62, 0.78), 0.4), Vector3(-10, 60, 0))
	_inspect(self, Vector3(0.4, 0.4, 0.4), Vector3(-5.25, 0.7, -18.2), "Photo Booth Strip",
		"Me and Maya at the mall, sticking our tongues out. I should text her back.")

	# ── Mom's fern, dying in the TV corner ──
	_cyl(self, 0.2, 0.15, 0.34, Vector3(-6.05, 0.17, -22.45), _mat("terracotta", Color(0.62, 0.32, 0.22), 0.85))
	_cyl(self, 0.19, 0.19, 0.02, Vector3(-6.05, 0.33, -22.45), _mat("soil", Color(0.18, 0.12, 0.08), 1.0))
	var leaf_dead := _mat("leaf_dead", Color(0.52, 0.40, 0.20), 0.9)
	var leaf_green := _mat("leaf_green", Color(0.30, 0.42, 0.20), 0.9)
	for i in range(9):
		var ang := float(i) / 9.0 * 360.0
		var droop := _rng.randf_range(35.0, 80.0)
		var leaf := Node3D.new()
		leaf.position = Vector3(-6.05, 0.36, -22.45)
		leaf.rotation_degrees = Vector3(0, ang, 0)
		add_child(leaf)
		_box(leaf, Vector3(0.05, 0.01, 0.42), Vector3(0, 0.1, 0.2), leaf_green if i == 4 else leaf_dead, Vector3(-droop + 50.0, 0, 0))
	for p in [Vector3(-5.8, 0.005, -22.2), Vector3(-6.25, 0.005, -22.15), Vector3(-5.9, 0.005, -22.0)]:
		_box(self, Vector3(0.06, 0.004, 0.1), p, leaf_dead, Vector3(0, _rng.randf_range(0, 180), 0))
	_inspect(self, Vector3(0.6, 0.9, 0.6), Vector3(-6.05, 0.45, -22.45), "Mom's Fern",
		"It was green when she left. One leaf's still hanging on. I should water it. I keep saying that.")

	# ── Dad's recliner, angled toward the TV ──
	var rc := Node3D.new()
	rc.position = Vector3(1.7, 0.0, -20.3)
	rc.rotation_degrees.y = -50.0
	add_child(rc)
	_box(rc, Vector3(0.95, 0.45, 0.95), Vector3(0, 0.225, 0), leather, Vector3.ZERO, true)
	_box(rc, Vector3(0.95, 0.85, 0.26), Vector3(0, 0.82, 0.38), leather, Vector3(-8, 0, 0), true)
	for side in [-1.0, 1.0]:
		_box(rc, Vector3(0.2, 0.32, 0.92), Vector3(side * 0.52, 0.56, 0.0), leather)
	_box(rc, Vector3(0.62, 0.12, 0.72), Vector3(0, 0.51, -0.06), _mat("leather_cush", Color(0.42, 0.25, 0.15), 0.55))
	# folded newspaper on the armrest, reading glasses
	_box(rc, Vector3(0.22, 0.03, 0.32), Vector3(0.52, 0.74, 0.0), _mat("newspaper", Color(0.86, 0.84, 0.78), 0.9), Vector3(0, 8, 0))
	_box(rc, Vector3(0.14, 0.004, 0.04), Vector3(0.52, 0.76, -0.08), _mat("glasses", Color(0.1, 0.08, 0.06), 0.3, 0.4), Vector3(0, 35, 0))
	_inspect(rc, Vector3(1.1, 1.2, 1.1), Vector3(0, 0.6, 0), "Dad's Recliner",
		"Nobody's sat here since his last trip. The newspaper on the arm is from October. Still smells a little like his coffee.")

	# ── Bookshelf on the east wall, with a photo turned face-down ──
	var bs := Node3D.new()
	bs.position = Vector3(6.32, 0.0, -21.6)
	bs.rotation_degrees.y = -90.0
	add_child(bs)
	_box(bs, Vector3(1.4, 2.0, 0.04), Vector3(0, 1.0, -0.16), dark_wood, Vector3.ZERO, true)
	for side in [-1.0, 1.0]:
		_box(bs, Vector3(0.05, 2.0, 0.36), Vector3(side * 0.68, 1.0, 0), dark_wood, Vector3.ZERO, true)
	var book_cols := [Color(0.55, 0.10, 0.14), Color(0.12, 0.12, 0.16), Color(0.30, 0.22, 0.46), Color(0.82, 0.78, 0.66), Color(0.20, 0.34, 0.30), Color(0.64, 0.46, 0.22), Color(0.10, 0.20, 0.40)]
	for shelf in range(5):
		var sy := 0.05 + shelf * 0.46
		_box(bs, Vector3(1.32, 0.04, 0.34), Vector3(0, sy, 0), dark_wood)
		if shelf == 4:
			continue
		var x := -0.6
		var fill := 1.1 if shelf != 2 else 0.6 # one half-empty shelf (Mom took her books)
		while x < -0.6 + fill:
			var bw := _rng.randf_range(0.035, 0.07)
			var bh := _rng.randf_range(0.26, 0.38)
			var lean := 0.0
			if x + bw > -0.6 + fill - 0.07 and shelf == 2:
				lean = 18.0
			var bci := _rng.randi() % book_cols.size()
			_box(bs, Vector3(bw, bh, _rng.randf_range(0.2, 0.26)), Vector3(x + bw * 0.5, sy + 0.02 + bh * 0.5, 0.0),
				_mat("book_%d" % bci, book_cols[bci], 0.8), Vector3(0, 0, lean))
			x += bw + 0.004
	# face-down frame on top
	_box(bs, Vector3(0.3, 0.02, 0.24), Vector3(0.1, 1.9, 0.0), _mat("frame_back", Color(0.30, 0.22, 0.16), 0.7), Vector3(0, 8, 0))
	_glb(bs, "desk_mug", Vector3(-0.35, 1.36, 0.02), 0.0, 1.0)
	_inspect(bs, Vector3(1.4, 2.1, 0.5), Vector3(0, 1.0, 0), "Bookshelf",
		"Half a shelf is empty where Mom's books used to be. The family photo on top is face-down. I'm not turning it back over.")

	# ── Front door on the east wall: locked tight, unopened mail on the mat ──
	var fd := Node3D.new()
	fd.position = Vector3(6.54, 0.0, -17.3)
	fd.rotation_degrees.y = -90.0
	add_child(fd)
	var door := _glb(fd, "hallway_door", Vector3(0, 0, 0), 0.0, 1.0)
	door.name = "FrontDoor"
	_box(fd, Vector3(0.05, 0.05, 0.06), Vector3(0.45, 1.25, 0.12), _mat("brass", Color(0.78, 0.62, 0.30), 0.3, 0.8))
	_box(fd, Vector3(0.04, 0.2, 0.02), Vector3(0.58, 1.5, 0.14), _mat("brass", Color(0.78, 0.62, 0.30), 0.3, 0.8))   # chain plate
	_cyl(fd, 0.006, 0.006, 0.22, Vector3(0.48, 1.5, 0.15), _mat("chain", Color(0.7, 0.7, 0.72), 0.3, 0.9), Vector3(0, 0, 78))
	_box(fd, Vector3(1.1, 0.02, 0.6), Vector3(0, 0.01, 0.42), _mat("doormat", Color(0.18, 0.14, 0.12), 1.0))
	var env_col := [Color(0.95, 0.95, 0.92), Color(0.86, 0.84, 0.70), Color(0.92, 0.80, 0.84), Color(0.95, 0.95, 0.92), Color(0.90, 0.60, 0.55)]
	for i in range(5):
		_box(fd, Vector3(0.22, 0.008, 0.11), Vector3(_rng.randf_range(-0.25, 0.15), 0.025 + i * 0.008, _rng.randf_range(0.3, 0.5)),
			_mat("envelope_%d" % i, env_col[i], 0.9), Vector3(0, _rng.randf_range(-40, 40), 0))
	_inspect(fd, Vector3(0.6, 0.2, 0.6), Vector3(-0.05, 0.05, 0.4), "Mail Pile",
		"Bills for Dad. A coupon book. A birthday card from Mom, two weeks late. Didn't open it. Not going to.")
	_inspect(fd, Vector3(1.3, 2.4, 0.3), Vector3(0, 1.2, 0.12), "Front Door",
		"Deadbolt's on. Chain's on. I checked twice. I always check twice.")
	# Alice's platform boots & a coat hook with her hoodie (Dad's hook is empty)
	var boot := _mat("boot", Color(0.06, 0.05, 0.07), 0.5)
	for b in range(2):
		var bx := -0.55 + b * 0.16
		_box(fd, Vector3(0.12, 0.1, 0.3), Vector3(bx, 0.05, 0.4), boot, Vector3(0, 8.0 - b * 30.0, 0))
		_box(fd, Vector3(0.11, 0.26, 0.12), Vector3(bx, 0.22, 0.32), boot, Vector3(0, 8.0 - b * 30.0, b * 14.0))
	var hook_bar := Vector3(-1.2, 1.7, 0.05)
	_box(fd, Vector3(0.7, 0.08, 0.03), hook_bar, dark_wood)
	for h in range(3):
		_cyl(fd, 0.012, 0.012, 0.1, hook_bar + Vector3(-0.24 + h * 0.24, 0, 0.06), _mat("brass", Color(0.78, 0.62, 0.30), 0.3, 0.8), Vector3(90, 0, 0))
	var hoodie := _mat("hoodie", Color(0.09, 0.08, 0.11), 0.95)
	_box(fd, Vector3(0.36, 0.62, 0.1), hook_bar + Vector3(-0.24, -0.36, 0.1), hoodie, Vector3(0, 0, 4))
	_box(fd, Vector3(0.2, 0.14, 0.12), hook_bar + Vector3(-0.24, -0.02, 0.1), hoodie)
	_box(fd, Vector3(0.12, 0.12, 0.01), hook_bar + Vector3(-0.24, -0.3, 0.156), _mat("hoodie_print", Color(0.95, 0.35, 0.62), 0.9), Vector3(0, 0, 4))
	_inspect(fd, Vector3(0.8, 0.9, 0.3), hook_bar + Vector3(0, -0.3, 0.1), "Coat Hooks",
		"My hoodie. Dad's spare keys. His hook's been empty for a while.")
	_box(fd, Vector3(0.03, 0.08, 0.01), hook_bar + Vector3(0.24, -0.08, 0.1), _mat("brass", Color(0.78, 0.62, 0.30), 0.3, 0.8))

	# ── West window (curtains mostly drawn) ──
	_night_window(self, Vector3(MIN_X + 0.02, 1.7, -19.6), Vector2(1.5, 1.2), 90.0, Color(0.26, 0.12, 0.30), 0.25)
	_omni(Vector3(MIN_X + 0.6, 1.7, -19.6), Color(0.48, 0.58, 0.95), 0.35, 3.0)

	# ── Wall clock (stopped), a band poster, and the ceiling fan ──
	var clock_root := Node3D.new()
	clock_root.position = Vector3(3.0, 2.35, HALL_END_Z - 0.11)
	clock_root.rotation_degrees.y = 180.0
	add_child(clock_root)
	_cyl(clock_root, 0.22, 0.22, 0.05, Vector3.ZERO, _mat("clock_rim", Color(0.12, 0.10, 0.12), 0.5), Vector3(90, 0, 0), 20)
	_cyl(clock_root, 0.19, 0.19, 0.052, Vector3.ZERO, _mat("clock_face", Color(0.94, 0.92, 0.86), 0.7), Vector3(90, 0, 0), 20)
	var hand := _mat("clock_hand", Color(0.05, 0.05, 0.05), 0.5)
	_box(clock_root, Vector3(0.012, 0.11, 0.004), Vector3(0.03, -0.05, 0.03), hand, Vector3(0, 0, 150)) # hour ~3
	_box(clock_root, Vector3(0.008, 0.16, 0.004), Vector3(0.07, -0.02, 0.032), hand, Vector3(0, 0, 102)) # minute ~17
	_inspect(self, Vector3(0.5, 0.5, 0.2), clock_root.position, "Wall Clock",
		"Stopped at 3:17. It's been 3:17 for a month. I keep meaning to change the battery.")

	var poster := Node3D.new()
	poster.position = Vector3(-4.2, 1.8, HALL_END_Z - 0.11)
	poster.rotation_degrees.y = 180.0
	add_child(poster)
	_box(poster, Vector3(0.7, 0.95, 0.01), Vector3.ZERO, _mat("poster_bg", Color(0.08, 0.06, 0.10), 0.8))
	_text(poster, "VELVET\nCRYPT", Vector3(0, 0.18, 0.008), Vector3.ZERO, 0.004, Color(0.95, 0.25, 0.45), 48)
	_text(poster, "live • one night only", Vector3(0, -0.28, 0.008), Vector3.ZERO, 0.0025, Color(0.80, 0.76, 0.86), 32)
	_box(poster, Vector3(0.05, 0.05, 0.012), Vector3(-0.33, 0.45, 0.004), _mat("tape", Color(0.88, 0.86, 0.70), 0.9), Vector3(0, 0, 30))
	_box(poster, Vector3(0.05, 0.05, 0.012), Vector3(0.33, 0.45, 0.004), _mat("tape", Color(0.88, 0.86, 0.70), 0.9), Vector3(0, 0, -30))

	_fan_blades = _glb(self, "ceiling_fan_blades", Vector3(-1.8, CEIL_Y - 0.62, -19.0), 0.0, 0.9)
	_glb(self, "ceiling_fan_mount", Vector3(-1.8, CEIL_Y - 0.1, -19.0), 0.0, 1.0)

	# a sock & shirt that never made it to the laundry
	_glb(self, "laundry_socks", Vector3(-1.85, 0.0, -18.3), 35.0, 0.8)
	_glb(self, "laundry_shirt", Vector3(0.5, 0.0, -21.6), -70.0, 0.85)


# ─────────────────────────────────────────────────────────────────────────────
# Kitchen
# ─────────────────────────────────────────────────────────────────────────────

func _build_kitchen() -> void:
	var cab := _mat("cabinet", Color(0.30, 0.20, 0.28), 0.7)
	var cab_door := _mat("cabinet_door", Color(0.36, 0.25, 0.34), 0.7)
	var counter_top := _mat("counter_top", Color(0.14, 0.13, 0.15), 0.3)
	var steel := _mat("steel", Color(0.72, 0.74, 0.76), 0.25, 0.85)
	var backsplash := _pattern_mat("backsplash", _tile_image(Color(0.92, 0.92, 0.90), Color(0.62, 0.62, 0.62)), Vector3(96.0, 9.0, 1.0), 0.3)
	var handle := _mat("cab_handle", Color(0.10, 0.10, 0.10), 0.3, 0.6)

	var wall_z := NORTH_Z            # inner face of the north wall
	var c_depth := 0.64
	var cz := wall_z + c_depth * 0.5
	var c_min_x := MIN_X
	var c_max_x := 4.5

	# Base cabinets + countertop along the north wall
	_box(self, Vector3(c_max_x - c_min_x, 0.86, c_depth), Vector3((c_min_x + c_max_x) * 0.5, 0.43, cz), cab, Vector3.ZERO, true)
	_box(self, Vector3(c_max_x - c_min_x + 0.04, 0.05, c_depth + 0.04), Vector3((c_min_x + c_max_x) * 0.5, 0.885, cz + 0.02), counter_top)
	_box(self, Vector3(c_max_x - c_min_x, 0.08, 0.06), Vector3((c_min_x + c_max_x) * 0.5, 0.04, wall_z + c_depth - 0.04), _mat("toe_kick", Color(0.08, 0.06, 0.08), 0.9))
	var dx := c_min_x + 0.05
	while dx + 0.55 <= c_max_x:
		if not (dx > -4.9 and dx < -3.9): # leave room for the oven
			_box(self, Vector3(0.52, 0.66, 0.02), Vector3(dx + 0.27, 0.47, wall_z + c_depth + 0.01), cab_door)
			_box(self, Vector3(0.02, 0.12, 0.03), Vector3(dx + 0.46, 0.66, wall_z + c_depth + 0.03), handle)
		dx += 0.56
	# Backsplash tiles
	_box(self, Vector3(c_max_x - c_min_x, 0.6, 0.02), Vector3((c_min_x + c_max_x) * 0.5, 1.21, wall_z + 0.01), backsplash)

	# Upper cabinets (gaps over the window and the stove hood)
	for seg in [[c_min_x, -5.0], [-3.6, -1.9], [0.1, c_max_x]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		_box(self, Vector3(x1 - x0, 0.78, 0.36), Vector3((x0 + x1) * 0.5, 2.26, wall_z + 0.18), cab)
		var ux := x0 + 0.03
		while ux + 0.5 <= x1:
			_box(self, Vector3(0.48, 0.72, 0.02), Vector3(ux + 0.25, 2.26, wall_z + 0.37), cab_door)
			_box(self, Vector3(0.02, 0.1, 0.03), Vector3(ux + 0.44, 1.98, wall_z + 0.39), handle)
			ux += 0.52
	# one cabinet door left hanging open
	_box(self, Vector3(0.48, 0.72, 0.02), Vector3(1.0, 2.26, wall_z + 0.62), cab_door, Vector3(0, -70, 0))
	for i in range(3):
		_cyl(self, 0.045, 0.04, 0.1, Vector3(0.55 + i * 0.13, 2.02, wall_z + 0.2), _glass_mat("cab_glass", Color(0.86, 0.94, 1.0, 0.4)))

	# ── Stove & hood (west end) ──
	var sx := -4.4
	_box(self, Vector3(0.76, 0.86, 0.66), Vector3(sx, 0.43, cz + 0.01), _mat("stove_body", Color(0.88, 0.86, 0.84), 0.4), Vector3.ZERO, true)
	_box(self, Vector3(0.62, 0.42, 0.02), Vector3(sx, 0.44, wall_z + c_depth + 0.03), _mat("oven_glass", Color(0.06, 0.06, 0.08), 0.1))
	_box(self, Vector3(0.5, 0.025, 0.025), Vector3(sx, 0.72, wall_z + c_depth + 0.06), steel)
	_box(self, Vector3(0.16, 0.3, 0.012), Vector3(sx + 0.1, 0.6, wall_z + c_depth + 0.075), _mat("dish_towel", Color(0.86, 0.30, 0.42), 0.95), Vector3(0, 0, 3))
	_box(self, Vector3(0.76, 0.03, 0.66), Vector3(sx, 0.885, cz + 0.01), _mat("stovetop", Color(0.06, 0.06, 0.07), 0.2))
	for bxz in [Vector2(-0.18, -0.15), Vector2(0.18, -0.15), Vector2(-0.18, 0.15), Vector2(0.18, 0.15)]:
		_cyl(self, 0.1, 0.1, 0.012, Vector3(sx + bxz.x, 0.905, cz + bxz.y), _mat("burner", Color(0.18, 0.18, 0.18), 0.4, 0.4), Vector3.ZERO, 16)
	# a pot that's been soaking for days
	_cyl(self, 0.13, 0.12, 0.16, Vector3(sx - 0.18, 0.99, cz + 0.15), steel)
	_cyl(self, 0.115, 0.115, 0.01, Vector3(sx - 0.18, 1.04, cz + 0.15), _mat("pot_water", Color(0.62, 0.56, 0.40), 0.1))
	_box(self, Vector3(0.8, 0.3, 0.5), Vector3(sx, 2.05, wall_z + 0.25), steel)
	_box(self, Vector3(0.3, 0.6, 0.3), Vector3(sx, 2.55, wall_z + 0.15), steel)
	_inspect(self, Vector3(0.8, 0.4, 0.7), Vector3(sx, 0.95, cz), "Stove",
		"That pot's been 'soaking' since Sunday. I mostly use the microwave.")

	# ── Sink under the window, with dishes piled up ──
	var sink_x := -0.9
	_box(self, Vector3(0.8, 0.02, 0.48), Vector3(sink_x, 0.905, cz + 0.02), steel)
	_box(self, Vector3(0.68, 0.02, 0.38), Vector3(sink_x, 0.88, cz + 0.02), _mat("sink_basin", Color(0.32, 0.33, 0.35), 0.2, 0.7))
	_cyl(self, 0.02, 0.025, 0.28, Vector3(sink_x, 1.05, wall_z + 0.08), steel)
	_box(self, Vector3(0.03, 0.03, 0.2), Vector3(sink_x, 1.18, wall_z + 0.17), steel)
	var plate := _mat("plate", Color(0.94, 0.94, 0.96), 0.3)
	var bowl := _mat("bowl_blue", Color(0.32, 0.42, 0.62), 0.4)
	for i in range(4):
		_cyl(self, 0.12, 0.1, 0.018, Vector3(sink_x - 0.12 + _rng.randf_range(-0.02, 0.02), 0.93 + i * 0.022, cz + 0.02), plate, Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6)), 14)
	_cyl(self, 0.09, 0.05, 0.07, Vector3(sink_x + 0.2, 1.03, cz - 0.02), bowl, Vector3(18, 0, -10))
	_glb(self, "desk_mug", Vector3(sink_x + 0.16, 0.9, cz + 0.12), 70.0, 1.0)
	_box(self, Vector3(0.012, 0.012, 0.18), Vector3(sink_x + 0.05, 0.99, cz), steel, Vector3(10, 40, 5))
	# dish rack with a single plate
	_box(self, Vector3(0.42, 0.1, 0.3), Vector3(sink_x + 0.75, 0.96, cz), _mat("rack", Color(0.85, 0.85, 0.88), 0.4))
	_cyl(self, 0.11, 0.11, 0.015, Vector3(sink_x + 0.75, 1.07, cz), plate, Vector3(80, 0, 0), 14)
	_inspect(self, Vector3(1.0, 0.5, 0.6), Vector3(sink_x, 1.0, cz), "Kitchen Sink",
		"Every plate in the house is in here. Except the one in the rack. That one's Dad's. It's been dry for weeks.")
	_night_window(self, Vector3(sink_x, 1.85, wall_z + 0.02), Vector2(1.1, 0.9), 0.0, Color(0.85, 0.80, 0.74), 0.55)

	# ── Antidepressants, a pill organizer & a glass of water by the sink ──
	var px := 0.15
	var pz := cz - 0.05
	_cyl(self, 0.035, 0.035, 0.1, Vector3(px, 0.96, pz), _glass_mat("pill_bottle", Color(0.95, 0.52, 0.12, 0.78)))
	_cyl(self, 0.038, 0.038, 0.025, Vector3(px, 1.02, pz), _mat("pill_cap", Color(0.97, 0.97, 0.97), 0.5))
	_box(self, Vector3(0.05, 0.055, 0.003), Vector3(px, 0.955, pz + 0.035), _mat("rx_label", Color(0.97, 0.97, 0.93), 0.8))
	_sphere(self, 0.012, Vector3(px + 0.07, 0.917, pz + 0.04), _mat("pill", Color(0.92, 0.90, 0.84), 0.6), Vector3(1.4, 0.6, 1.0))
	_inspect(self, Vector3(0.18, 0.2, 0.18), Vector3(px, 0.97, pz), "Prescription Bottle",
		"SERTRALINE 50 MG — ALICE. Take one tablet by mouth daily. Refills: 0. ...I should call about that.")
	# weekly organizer: Sun–Sat, the last few lids still shut (doses missed)
	var org_x := 0.42
	var org_z := cz - 0.02
	var days := ["S", "M", "T", "W", "T", "F", "S"]
	for d in range(7):
		var ox := org_x + d * 0.042
		var opened := d < 3
		_box(self, Vector3(0.038, 0.03, 0.05), Vector3(ox, 0.925, org_z), _glass_mat("organizer", Color(0.74, 0.62, 0.92, 0.8)))
		if opened:
			_box(self, Vector3(0.038, 0.004, 0.05), Vector3(ox, 0.955, org_z - 0.03), _glass_mat("organizer_lid", Color(0.82, 0.72, 0.96, 0.85)), Vector3(70, 0, 0))
		else:
			_box(self, Vector3(0.038, 0.004, 0.05), Vector3(ox, 0.942, org_z), _glass_mat("organizer_lid", Color(0.82, 0.72, 0.96, 0.85)))
			_sphere(self, 0.009, Vector3(ox, 0.925, org_z), _mat("pill", Color(0.92, 0.90, 0.84), 0.6), Vector3(1.4, 0.6, 1.0))
		_text(self, days[d], Vector3(ox, 0.944, org_z + 0.026), Vector3(-90, 0, 0), 0.0012, Color(0.3, 0.2, 0.4), 24)
	_inspect(self, Vector3(0.34, 0.12, 0.14), Vector3(org_x + 0.13, 0.93, org_z), "Pill Organizer",
		"Sunday, Monday, Tuesday: empty. Wednesday's still full. So is today.")
	_cyl(self, 0.035, 0.03, 0.11, Vector3(px - 0.12, 0.965, pz + 0.06), _glass_mat("water_glass", Color(0.86, 0.94, 1.0, 0.35)))
	_cyl(self, 0.031, 0.029, 0.05, Vector3(px - 0.12, 0.938, pz + 0.06), _glass_mat("water", Color(0.70, 0.86, 1.0, 0.45)))

	# ── Coffee maker, microwave (blinking 12:00) ──
	_box(self, Vector3(0.24, 0.34, 0.24), Vector3(1.4, 1.08, wall_z + 0.2), _mat("coffee_maker", Color(0.08, 0.08, 0.09), 0.3))
	_cyl(self, 0.08, 0.07, 0.14, Vector3(1.4, 0.98, wall_z + 0.34), _glass_mat("carafe", Color(0.30, 0.18, 0.10, 0.75)))
	_box(self, Vector3(0.05, 0.02, 0.01), Vector3(1.47, 1.2, wall_z + 0.325), _glow_mat("coffee_led", Color(1.0, 0.25, 0.2), 3.0))
	_inspect(self, Vector3(0.35, 0.45, 0.35), Vector3(1.4, 1.1, wall_z + 0.25), "Coffee Maker",
		"Burnt half-pot from yesterday morning. Or the morning before.")
	var mw := Node3D.new()
	mw.position = Vector3(3.3, 0.91, wall_z + 0.26)
	add_child(mw)
	_box(mw, Vector3(0.6, 0.34, 0.4), Vector3(0, 0.17, 0), _mat("microwave", Color(0.86, 0.86, 0.88), 0.4))
	_box(mw, Vector3(0.38, 0.26, 0.01), Vector3(-0.07, 0.17, 0.2), _mat("mw_window", Color(0.06, 0.06, 0.07), 0.1))
	_box(mw, Vector3(0.14, 0.05, 0.01), Vector3(0.21, 0.27, 0.2), _mat("mw_display", Color(0.02, 0.06, 0.03), 0.4))
	var mw_clock := _text(mw, "12:00", Vector3(0.21, 0.27, 0.207), Vector3.ZERO, 0.0018, Color(0.35, 1.0, 0.45), 28)
	mw_clock.name = "MicrowaveClock"
	_inspect(mw, Vector3(0.7, 0.45, 0.5), Vector3(0, 0.17, 0), "Microwave",
		"Blinking 12:00 since the power went out. Dinner every night.")
	# instant ramen stack, cereal, a takeout bag
	for i in range(4):
		_box(self, Vector3(0.18, 0.05, 0.13), Vector3(2.4, 0.935 + i * 0.052, wall_z + 0.2), _mat("ramen_%d" % (i % 2), [Color(0.95, 0.30, 0.20), Color(0.98, 0.78, 0.20)][i % 2], 0.6), Vector3(0, _rng.randf_range(-10, 10), 0))
	_box(self, Vector3(0.2, 0.3, 0.07), Vector3(2.75, 1.06, wall_z + 0.12), _mat("cereal", Color(0.30, 0.56, 0.86), 0.7), Vector3(0, -8, 0))
	_box(self, Vector3(0.22, 0.28, 0.14), Vector3(-2.4, 1.05, wall_z + 0.3), _mat("takeout_bag", Color(0.72, 0.56, 0.38), 0.95), Vector3(0, 20, 4))

	# ── Fridge (east end) with Dad's note under a magnet ──
	var fx := 5.95
	var fz := wall_z + 0.4
	_box(self, Vector3(0.86, 1.9, 0.76), Vector3(fx, 0.95, fz), _mat("fridge", Color(0.90, 0.90, 0.92), 0.35), Vector3.ZERO, true)
	_box(self, Vector3(0.86, 0.01, 0.01), Vector3(fx, 1.3, fz + 0.385), _mat("fridge_seam", Color(0.55, 0.55, 0.58), 0.4))
	_box(self, Vector3(0.03, 0.4, 0.04), Vector3(fx - 0.34, 1.6, fz + 0.4), steel)
	_box(self, Vector3(0.03, 0.5, 0.04), Vector3(fx - 0.34, 0.85, fz + 0.4), steel)
	var note := _mat("note_paper", Color(0.98, 0.96, 0.82), 0.9)
	_box(self, Vector3(0.2, 0.24, 0.005), Vector3(fx + 0.05, 1.55, fz + 0.383), note, Vector3(0, 0, -4))
	for li in range(4):
		_box(self, Vector3(0.14, 0.008, 0.002), Vector3(fx + 0.05, 1.62 - li * 0.04, fz + 0.387), _mat("ink", Color(0.18, 0.22, 0.45), 0.9), Vector3(0, 0, -4))
	_cyl(self, 0.02, 0.02, 0.015, Vector3(fx + 0.05, 1.66, fz + 0.39), _mat("magnet_red", Color(0.9, 0.2, 0.25), 0.4), Vector3(90, 0, 0))
	_box(self, Vector3(0.16, 0.22, 0.004), Vector3(fx + 0.22, 1.1, fz + 0.382), _mat("menu", Color(0.92, 0.3, 0.2), 0.8), Vector3(0, 0, 6))
	_box(self, Vector3(0.06, 0.2, 0.004), Vector3(fx - 0.12, 1.15, fz + 0.382), _mat("photo_strip", Color(0.35, 0.28, 0.38), 0.6))
	_inspect(self, Vector3(0.4, 0.4, 0.1), Vector3(fx + 0.05, 1.55, fz + 0.4), "Note From Dad",
		"\"Alice — $60 on the table for groceries. Back Thurs (maybe Fri). Take your meds. Love you, kiddo. — Dad\"")
	_inspect(self, Vector3(0.95, 1.95, 0.8), Vector3(fx, 0.95, fz), "Fridge",
		"Condiments, a leftover slice of pizza, and milk that expired last week.")
	# overflowing trash can between counter & fridge
	_cyl(self, 0.2, 0.18, 0.62, Vector3(5.0, 0.31, wall_z + 0.35), _mat("trash_can", Color(0.24, 0.24, 0.26), 0.4, 0.5))
	_box(self, Vector3(0.34, 0.04, 0.34), Vector3(5.0, 0.66, wall_z + 0.35), _mat("pizza_box", Color(0.78, 0.64, 0.44), 0.9), Vector3(18, 25, 8))
	_sphere(self, 0.1, Vector3(4.92, 0.66, wall_z + 0.45), _mat("trash_bag", Color(0.10, 0.10, 0.12), 0.3), Vector3(1.2, 0.7, 1.0))

	# ── Little dining table for two ──
	var dark_wood := _tex_mat("dark_wood", "res://assets/textures/props/dark_wood.png", Vector3.ONE, Color(0.85, 0.80, 0.82), 0.65)
	var tbl := Node3D.new()
	tbl.position = Vector3(2.7, 0.0, -26.3)
	add_child(tbl)
	_box(tbl, Vector3(1.2, 0.05, 0.8), Vector3(0, 0.75, 0), dark_wood, Vector3.ZERO, true)
	for lx in [-0.54, 0.54]:
		for lz in [-0.34, 0.34]:
			_box(tbl, Vector3(0.05, 0.73, 0.05), Vector3(lx, 0.365, lz), dark_wood)
	# Dad's chair: pushed in neatly. Alice's chair: pulled out & turned.
	_build_chair(tbl, Vector3(0.0, 0.0, -0.55), 0.0, dark_wood)
	_build_chair(tbl, Vector3(0.25, 0.0, 0.78), 165.0, dark_wood)
	# cereal bowl, spoon, the untouched grocery money under the salt shaker, college brochures
	_cyl(tbl, 0.08, 0.05, 0.06, Vector3(0.15, 0.805, 0.18), bowl)
	_cyl(tbl, 0.07, 0.07, 0.005, Vector3(0.15, 0.825, 0.18), _mat("milk", Color(0.95, 0.93, 0.86), 0.3))
	_box(tbl, Vector3(0.01, 0.01, 0.15), Vector3(0.26, 0.83, 0.16), steel, Vector3(15, 30, 0))
	var cash := _mat("cash", Color(0.56, 0.72, 0.52), 0.9)
	for i in range(3):
		_box(tbl, Vector3(0.15, 0.004, 0.07), Vector3(-0.32 + i * 0.012, 0.777 + i * 0.004, -0.12 + i * 0.01), cash, Vector3(0, _rng.randf_range(-12, 12), 0))
	_cyl(tbl, 0.022, 0.026, 0.08, Vector3(-0.3, 0.815, -0.12), _mat("salt", Color(0.96, 0.96, 0.96), 0.3))
	_inspect(tbl, Vector3(0.3, 0.2, 0.2), Vector3(-0.3, 0.8, -0.12), "Grocery Money",
		"Sixty dollars. Dad left it Monday. It's still here.")
	for i in range(3):
		_box(tbl, Vector3(0.21, 0.006, 0.28), Vector3(-0.2 + i * 0.05, 0.778 + i * 0.006, 0.22), _mat("brochure_%d" % i, [Color(0.2, 0.3, 0.6), Color(0.65, 0.15, 0.2), Color(0.95, 0.95, 0.95)][i], 0.6), Vector3(0, -15 + i * 12, 0))
	_inspect(tbl, Vector3(0.35, 0.2, 0.35), Vector3(-0.15, 0.8, 0.22), "College Brochures",
		"Three schools. Dad circled the one that's closest to home. Twice.")

	# ── Calendar on the east wall by the table ──
	var cal := Node3D.new()
	cal.position = Vector3(MAX_X - 0.02, 1.6, -25.6)
	cal.rotation_degrees.y = -90.0
	add_child(cal)
	_box(cal, Vector3(0.42, 0.6, 0.01), Vector3(0, 0, 0), _mat("calendar", Color(0.97, 0.96, 0.94), 0.9))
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

	# ── Kitchen lighting: a buzzing fluorescent tube that flickers sometimes ──
	_box(self, Vector3(1.3, 0.08, 0.32), Vector3(0.0, CEIL_Y - 0.14, -26.6), _mat("fixture_body", Color(0.85, 0.85, 0.86), 0.4))
	_kitchen_tube_mat = _glow_mat("kitchen_tube", Color(0.92, 0.97, 1.0), 2.2)
	_box(self, Vector3(1.2, 0.03, 0.24), Vector3(0.0, CEIL_Y - 0.19, -26.6), _kitchen_tube_mat)
	_kitchen_light = _omni(Vector3(0.0, CEIL_Y - 0.5, -26.6), Color(0.90, 0.96, 1.0), 1.5, 9.0)
	_omni(Vector3(sink_x, 1.5, wall_z + 0.6), Color(1.0, 0.86, 0.66), 0.5, 2.8) # under-cabinet glow by the sink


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
		if _tv_screen_mat:
			_tv_screen_mat.emission_energy_multiplier = 1.4 * f
	if _fan_blades:
		_fan_blades.rotation.y += delta * 1.1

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
