@static_unload
class_name PotionCatalog
extends RefCounted

## Catalog of 8 glowing mystical potions + 5 distinct Blender-sculpted apothecary vial shapes
## (holding 2, 3, 4, 5, and 6 doses respectively) for Room 2: The Cozy Alchemist's Potion Library!

const POTIONS: Array[Dictionary] = [
	{
		"id": "crimson_dragonblood",
		"name": "Crimson Dragonblood",
		"color": Color(0.95, 0.14, 0.28),
		"vial_glb": "res://assets/models/potions/giant_vial_heart.glb",
		"liquid_glb": "res://assets/models/potions/liquid_heart.glb",
		"shape_label": "Crystal Heart Flask",
	},
	{
		"id": "emerald_venombrew",
		"name": "Emerald Venombrew",
		"color": Color(0.14, 0.88, 0.42),
		"vial_glb": "res://assets/models/potions/giant_vial_serpent.glb",
		"liquid_glb": "res://assets/models/potions/liquid_serpent.glb",
		"shape_label": "Serpent Helix Amphora",
	},
	{
		"id": "sapphire_starlight",
		"name": "Sapphire Starlight",
		"color": Color(0.18, 0.54, 1.0),
		"vial_glb": "res://assets/models/potions/giant_vial_crescent.glb",
		"liquid_glb": "res://assets/models/potions/liquid_crescent.glb",
		"shape_label": "Crescent Moon Bottle",
	},
	{
		"id": "amethyst_nightshade",
		"name": "Amethyst Nightshade",
		"color": Color(0.68, 0.24, 0.98),
		"vial_glb": "res://assets/models/potions/giant_vial_spire.glb",
		"liquid_glb": "res://assets/models/potions/liquid_spire.glb",
		"shape_label": "Cathedral Spire Decanter",
	},
	{
		"id": "solar_honeyglow",
		"name": "Solar Honeyglow",
		"color": Color(1.0, 0.74, 0.14),
		"vial_glb": "res://assets/models/potions/giant_vial_sunburst.glb",
		"liquid_glb": "res://assets/models/potions/liquid_sunburst.glb",
		"shape_label": "Sunburst Lantern Bulb",
	},
	{
		"id": "rose_love_elixir",
		"name": "Rose Love-Elixir",
		"color": Color(1.0, 0.22, 0.68),
		"vial_glb": "res://assets/models/potions/giant_vial_chalice.glb",
		"liquid_glb": "res://assets/models/potions/liquid_chalice.glb",
		"shape_label": "Winged Ribbon Chalice",
	},
	{
		"id": "frostbite_mist",
		"name": "Frostbite Mist",
		"color": Color(0.20, 0.94, 0.96),
		"vial_glb": "res://assets/models/potions/giant_vial_prism.glb",
		"liquid_glb": "res://assets/models/potions/liquid_prism.glb",
		"shape_label": "Hexagonal Ice-Prism Flask",
	},
	{
		"id": "obsidian_shadow",
		"name": "Obsidian Shadow-Ink",
		"color": Color(0.32, 0.22, 0.78),
		"vial_glb": "res://assets/models/potions/giant_vial_skull.glb",
		"liquid_glb": "res://assets/models/potions/liquid_skull.glb",
		"shape_label": "Gothic Crystal Skull Vessel",
	},
]

const VIAL_SHAPES: Array[Dictionary] = [
	{
		"id": "teardrop",
		"name": "Teardrop Ampoule",
		"capacity": 2,
		"glb": "res://assets/models/potions/vial_teardrop.glb",
		"liquid_glb": "res://assets/models/potions/liquid_teardrop.glb",
		"liq_y_min": 0.012,
		"liq_y_max": 0.132,
		"col_h": 0.24,
		"col_r": 0.080,
		"badge_y": 0.255,
		"layer_y": [0.044, 0.090],
		"layer_r": [0.060, 0.050],
		"layer_h": 0.040,
		"radial_segs": 16,
	},
	{
		"id": "round",
		"name": "Florence Orb Flask",
		"capacity": 3,
		"glb": "res://assets/models/potions/vial_round.glb",
		"liquid_glb": "res://assets/models/potions/liquid_round.glb",
		"liq_y_min": 0.020,
		"liq_y_max": 0.164,
		"col_h": 0.30,
		"col_r": 0.092,
		"badge_y": 0.315,
		"layer_y": [0.052, 0.096, 0.140],
		"layer_r": [0.068, 0.078, 0.064],
		"layer_h": 0.040,
		"radial_segs": 18,
	},
	{
		"id": "cylinder",
		"name": "Erlenmeyer Conical Flask",
		"capacity": 4,
		"glb": "res://assets/models/potions/vial_cylinder.glb",
		"liquid_glb": "res://assets/models/potions/liquid_cylinder.glb",
		"liq_y_min": 0.012,
		"liq_y_max": 0.226,
		"col_h": 0.36,
		"col_r": 0.092,
		"badge_y": 0.375,
		"layer_y": [0.040, 0.086, 0.132, 0.178],
		"layer_r": [0.076, 0.065, 0.053, 0.041],
		"layer_h": 0.042,
		"radial_segs": 16,
		"taper": 0.84,
	},
	{
		"id": "diamond",
		"name": "Square Apothecary Decanter",
		"capacity": 5,
		"glb": "res://assets/models/potions/vial_diamond.glb",
		"liquid_glb": "res://assets/models/potions/liquid_diamond.glb",
		"liq_y_min": 0.014,
		"liq_y_max": 0.248,
		"col_h": 0.39,
		"col_r": 0.092,
		"badge_y": 0.405,
		"layer_y": [0.044, 0.090, 0.136, 0.182, 0.228],
		"layer_r": [0.074, 0.074, 0.074, 0.074, 0.070],
		"layer_h": 0.041,
		"radial_segs": 4,
		"rot_y_deg": 45.0,
	},
	{
		"id": "tall_urn",
		"name": "Double-Bulb Gourd Carafe",
		"capacity": 6,
		"glb": "res://assets/models/potions/vial_tall_urn.glb",
		"liquid_glb": "res://assets/models/potions/liquid_tall_urn.glb",
		"liq_y_min": 0.042,
		"liq_y_max": 0.324,
		"col_h": 0.47,
		"col_r": 0.088,
		"badge_y": 0.485,
		"layer_y": [0.070, 0.114, 0.158, 0.204, 0.252, 0.298],
		"layer_r": [0.064, 0.072, 0.062, 0.032, 0.058, 0.056],
		"layer_h": 0.040,
		"radial_segs": 18,
	},
]


static func get_by_index(idx: int) -> Dictionary:
	if idx < 0 or idx >= POTIONS.size():
		return POTIONS[0]
	return POTIONS[idx]


static func get_color(idx: int) -> Color:
	return get_by_index(idx)["color"]


static func get_potion_name(idx: int) -> String:
	return str(get_by_index(idx)["name"])


static func get_shape_def(shape_idx: int) -> Dictionary:
	if shape_idx < 0 or shape_idx >= VIAL_SHAPES.size():
		return VIAL_SHAPES[2]
	return VIAL_SHAPES[shape_idx]

# The same watertight profile drives the glass shell and the liquid inside.
# The room can contain over a thousand bottles, so all instances share the meshes.
static var _profiles := {}
static var _glass: ShaderMaterial


static func profile(info: Dictionary) -> Mesh:
	var path: String = info["liquid_glb"]
	if not _profiles.has(path):
		_profiles[path] = AssetHelper.extract_first_mesh(path)
	return _profiles[path]


static func bottle(info: Dictionary, factor: float = 1.0) -> Node3D:
	if not _glass:
		_glass = ShaderMaterial.new()
		_glass.render_priority = 1
		_glass.shader = preload("res://assets/shaders/apothecary_glass.gdshader")
	var giant := info.has("vial_glb")
	var body := AssetHelper.instantiate_glb(info["vial_glb"], Vector3.ONE*factor) if giant \
		else AssetHelper.instantiate_merged(info["glb"], Vector3.ONE*factor)
	var shell := MeshInstance3D.new()
	shell.name = "BlownGlass"
	shell.mesh = profile(info)
	shell.scale = Vector3(1.048,1.0,1.048)
	shell.material_override = _glass
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(shell)
	return body


# Sample the mesh once per shape. The inner radius follows the shoulder, waist
# and foot, including the narrow waist of the double-bulb carafe.
static var _bubble_widths := {}


static func configure_liquid(material: ShaderMaterial, info: Dictionary, bottom: float, top: float) -> void:
	material.set_shader_parameter("y_min", bottom)
	material.set_shader_parameter("y_max", top)
	var path: String = info["liquid_glb"]
	if not _bubble_widths.has(path):
		var rings := {}
		var verts: PackedVector3Array = profile(info).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var radius := Vector2(v.x,v.z).length()
			rings[v.y] = minf(rings.get(v.y,radius),radius)
		var levels := rings.keys()
		levels.sort()
		var widths := PackedFloat32Array()
		for i in 17:
			var y := lerpf(bottom,top,i/16.0)
			var hi := clampi(levels.bsearch(y),1,levels.size()-1)
			var a: float = levels[hi-1]
			var b: float = levels[hi]
			var r := lerpf(rings[a],rings[b],clampf(inverse_lerp(a,b,y),0,1))
			widths.append(r/(top-bottom))
		_bubble_widths[path] = widths
	material.set_shader_parameter("inner_radius",_bubble_widths[path])
