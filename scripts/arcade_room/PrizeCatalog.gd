class_name PrizeCatalog
extends RefCounted

## The Arcade Prize Vault's 9,999 prizes.
## 30 regular prizes in 6 categories (5 each) x 330 = 9,900, sorted at the Prize Toss,
## plus 3 jackpots x 33 = 99 that only come out of the claw machines.

const PER_TYPE := 330
const PER_JACKPOT := 33
const REGULAR := 30
const TOTAL := 9999

const CATEGORIES := [
	{"id": "plush", "name": "Plushies", "color": Color("ff5fa2"), "hoop": "PLUSH"},
	{"id": "toys", "name": "Toys", "color": Color("3fd8ff"), "hoop": "TOYS"},
	{"id": "sweets", "name": "Sweets", "color": Color("ff9a3c"), "hoop": "SWEETS"},
	{"id": "gags", "name": "Gags", "color": Color("9be84a"), "hoop": "GAGS"},
	{"id": "bling", "name": "Bling", "color": Color("b07cff"), "hoop": "BLING"},
	{"id": "retro", "name": "Retro", "color": Color("ffd23c"), "hoop": "RETRO"},
]

## cat = category index (-1 = jackpot). scale = display size multiplier for small prizes.
const TYPES := [
	{"id": "teddy", "name": "Teddy Bear", "cat": 0, "scale": 1.0},
	{"id": "bunny", "name": "Bunny Plush", "cat": 0, "scale": 1.0},
	{"id": "frog", "name": "Froggy Plush", "cat": 0, "scale": 1.05},
	{"id": "dino", "name": "Dino Plush", "cat": 0, "scale": 1.0},
	{"id": "octopus", "name": "Octopus Plush", "cat": 0, "scale": 1.0},
	{"id": "yoyo", "name": "Yo-Yo", "cat": 1, "scale": 1.35},
	{"id": "rocket", "name": "Toy Rocket", "cat": 1, "scale": 1.0},
	{"id": "robot", "name": "Wind-Up Robot", "cat": 1, "scale": 1.05},
	{"id": "top", "name": "Spinning Top", "cat": 1, "scale": 1.3},
	{"id": "bouncy", "name": "Bouncy Ball", "cat": 1, "scale": 1.3},
	{"id": "lollipop", "name": "Swirl Lollipop", "cat": 2, "scale": 1.0},
	{"id": "gumball", "name": "Mini Gumball Machine", "cat": 2, "scale": 1.0},
	{"id": "taffy", "name": "Saltwater Taffy", "cat": 2, "scale": 1.5},
	{"id": "cotton_candy", "name": "Cotton Candy", "cat": 2, "scale": 0.95},
	{"id": "rock_candy", "name": "Rock Candy", "cat": 2, "scale": 1.0},
	{"id": "rubber_chicken", "name": "Rubber Chicken", "cat": 3, "scale": 1.0},
	{"id": "groucho", "name": "Disguise Glasses", "cat": 3, "scale": 1.3},
	{"id": "whoopee", "name": "Whoopee Cushion", "cat": 3, "scale": 1.15},
	{"id": "sticky_hand", "name": "Sticky Hand", "cat": 3, "scale": 1.25},
	{"id": "kazoo", "name": "Kazoo", "cat": 3, "scale": 1.6},
	{"id": "ring", "name": "Jewel Ring", "cat": 4, "scale": 1.6},
	{"id": "tiara", "name": "Sparkle Tiara", "cat": 4, "scale": 1.3},
	{"id": "wand", "name": "Star Wand", "cat": 4, "scale": 1.0},
	{"id": "heart_shades", "name": "Heart Shades", "cat": 4, "scale": 1.3},
	{"id": "charm_bracelet", "name": "Charm Bracelet", "cat": 4, "scale": 1.5},
	{"id": "handheld", "name": "Pocket Handheld", "cat": 5, "scale": 1.15},
	{"id": "cartridge", "name": "Game Cartridge", "cat": 5, "scale": 1.3},
	{"id": "joystick", "name": "Joystick Keychain", "cat": 5, "scale": 1.3},
	{"id": "pixel_heart", "name": "Pixel Heart", "cat": 5, "scale": 1.25},
	{"id": "token_roll", "name": "Token Roll", "cat": 5, "scale": 1.45},
	{"id": "trophy", "name": "Golden Trophy", "cat": -1, "scale": 1.0},
	{"id": "unicorn", "name": "Jumbo Unicorn", "cat": -1, "scale": 1.0},
	{"id": "crown", "name": "Crystal Crown", "cat": -1, "scale": 1.0},
]

static var _meshes := {}
static var _centers := {}
static var _icons: Texture2D


static func count() -> int:
	return TYPES.size()


static func total() -> int:
	return REGULAR * PER_TYPE + (TYPES.size() - REGULAR) * PER_JACKPOT


static func amount(i: int) -> int:
	return PER_TYPE if i < REGULAR else PER_JACKPOT


static func get_type(i: int) -> Dictionary:
	return TYPES[i]


static func display_name(i: int) -> String:
	return TYPES[i]["name"]


static func cat_of(i: int) -> int:
	return int(TYPES[i]["cat"])


static func is_jackpot(i: int) -> bool:
	return i >= REGULAR


static func color(i: int) -> Color:
	var c := cat_of(i)
	return CATEGORIES[c]["color"] if c >= 0 else Color("ffcc3d")


static func cat_color(c: int) -> Color:
	return CATEGORIES[c]["color"]


static func cat_name(c: int) -> String:
	return CATEGORIES[c]["name"]


static func types_in(c: int) -> Array[int]:
	var out: Array[int] = []
	for i in REGULAR:
		if cat_of(i) == c:
			out.append(i)
	return out


static func crane_scale(i: int) -> float:
	return [0.51, 0.36, 0.76][i - REGULAR]


static func scale_of(i: int) -> float:
	return float(TYPES[i]["scale"])


## The prize's mesh, pulled out of its vertex-painted GLB.
static func mesh_for(i: int) -> Mesh:
	if not _meshes.has(i):
		var path := "res://assets/models/arcade/prizes/prize_%s.glb" % TYPES[i]["id"]
		var mesh: Mesh = null
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				mesh = (mi as MeshInstance3D).mesh
				break
			n.free()
		if mesh == null:
			mesh = BoxMesh.new()
			(mesh as BoxMesh).size = Vector3(0.12, 0.12, 0.12)
		_meshes[i] = mesh
		_centers[i] = mesh.get_aabb().get_center()
	return _meshes[i]


## Middle of the prize, used to tumble it about its centre in heaps and in flight.
static func center_of(i: int) -> Vector3:
	mesh_for(i)
	return _centers[i]


static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://assets/shaders/arcade_prize.gdshader")
		_material.set_shader_parameter("prize", true)
	return _material


## A MeshInstance3D of one prize, sized like the ones on the floor.
static func make_node(i: int, extra_scale := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_for(i)
	mi.material_override = material()
	mi.scale = Vector3.ONE * scale_of(i) * extra_scale
	return mi


## Baked thumbnails (assets/textures/arcade/prize_icons.png, 6 x 6 cells of 128 px).
static func icon_region(i: int) -> Rect2:
	return Rect2((i % 6) * 128, (i / 6) * 128, 128, 128)


static func icons() -> Texture2D:
	if _icons == null and ResourceLoader.exists("res://assets/textures/arcade/prize_icons.png"):
		_icons = load("res://assets/textures/arcade/prize_icons.png")
	return _icons


static func draw_icon(ci: CanvasItem, center: Vector2, size: float, i: int) -> void:
	var tex := icons()
	if tex == null:
		ci.draw_circle(center, size * 0.4, color(i))
		return
	ci.draw_texture_rect_region(tex, Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size), icon_region(i))


## Category emblem drawn in vector: bear, rocket, lollipop, chicken, gem, joystick.
static func draw_cat_icon(ci: CanvasItem, p: Vector2, r: float, c: int, col := Color.WHITE) -> void:
	var dark := Color("1b1430")
	match c:
		0:
			for s in [-1, 1]:
				ci.draw_circle(p + Vector2(s * r * 0.55, -r * 0.55), r * 0.32, col)
			ci.draw_circle(p, r * 0.72, col)
			ci.draw_circle(p + Vector2(0, r * 0.22), r * 0.28, col.lightened(0.45))
			for s in [-1, 1]:
				ci.draw_circle(p + Vector2(s * r * 0.27, -r * 0.12), r * 0.09, dark)
			ci.draw_circle(p + Vector2(0, r * 0.14), r * 0.09, dark)
		1:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.38, -r * 0.35), p + Vector2(r * 0.38, r * 0.5),
				p + Vector2(-r * 0.38, r * 0.5), p + Vector2(-r * 0.38, -r * 0.35)]), col)
			for s in [-1, 1]:
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2(s * r * 0.38, r * 0.05), p + Vector2(s * r * 0.75, r * 0.7), p + Vector2(s * r * 0.38, r * 0.5)]), col.darkened(0.2))
			ci.draw_circle(p + Vector2(0, -r * 0.2), r * 0.17, dark)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.22, r * 0.55), p + Vector2(r * 0.22, r * 0.55), p + Vector2(0, r)]), Color("ffd23c"))
		2:
			ci.draw_line(p + Vector2(0, r * 0.1), p + Vector2(0, r), col.lightened(0.6), r * 0.16)
			ci.draw_circle(p + Vector2(0, -r * 0.25), r * 0.66, col)
			ci.draw_arc(p + Vector2(0, -r * 0.25), r * 0.42, 0.3, 4.6, 16, col.lightened(0.6), r * 0.13)
			ci.draw_arc(p + Vector2(0, -r * 0.25), r * 0.18, 2.0, 6.0, 10, col.lightened(0.6), r * 0.11)
		3:
			ci.draw_circle(p + Vector2(-r * 0.1, r * 0.12), r * 0.55, col)
			ci.draw_circle(p + Vector2(r * 0.45, -r * 0.45), r * 0.3, col)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(r * 0.7, -r * 0.48), p + Vector2(r, -r * 0.38), p + Vector2(r * 0.7, -r * 0.3)]), Color("ff9a3c"))
			ci.draw_circle(p + Vector2(r * 0.42, -r * 0.82), r * 0.14, Color("ff3b5c"))
			ci.draw_circle(p + Vector2(r * 0.5, -r * 0.5), r * 0.07, dark)
		4:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.8, -r * 0.25), p + Vector2(-r * 0.45, -r * 0.7), p + Vector2(r * 0.45, -r * 0.7),
				p + Vector2(r * 0.8, -r * 0.25), p + Vector2(0, r * 0.9)]), col)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.8, -r * 0.25), p + Vector2(r * 0.8, -r * 0.25), p + Vector2(0, r * 0.9)]), col.darkened(0.18))
			ci.draw_line(p + Vector2(-r * 0.3, -r * 0.55), p + Vector2(-r * 0.05, -r * 0.35), col.lightened(0.7), r * 0.1)
		5:
			ci.draw_rect(Rect2(p + Vector2(-r * 0.8, r * 0.25), Vector2(r * 1.6, r * 0.6)), col)
			ci.draw_line(p + Vector2(0, r * 0.3), p + Vector2(0, -r * 0.4), col.lightened(0.6), r * 0.14)
			ci.draw_circle(p + Vector2(0, -r * 0.55), r * 0.3, Color("ff3b5c"))
			ci.draw_circle(p + Vector2(r * 0.45, r * 0.5), r * 0.12, dark)
		_:
			ci.draw_circle(p, r * 0.7, Color("ffcc3d"))
