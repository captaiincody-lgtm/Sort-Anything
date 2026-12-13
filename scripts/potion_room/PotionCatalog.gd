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
		"shape_label": "Crystal Heart Flask",
	},
	{
		"id": "emerald_venombrew",
		"name": "Emerald Venombrew",
		"color": Color(0.14, 0.88, 0.42),
		"vial_glb": "res://assets/models/potions/giant_vial_serpent.glb",
		"shape_label": "Serpent Helix Amphora",
	},
	{
		"id": "sapphire_starlight",
		"name": "Sapphire Starlight",
		"color": Color(0.18, 0.54, 1.0),
		"vial_glb": "res://assets/models/potions/giant_vial_crescent.glb",
		"shape_label": "Crescent Moon Bottle",
	},
	{
		"id": "amethyst_nightshade",
		"name": "Amethyst Nightshade",
		"color": Color(0.68, 0.24, 0.98),
		"vial_glb": "res://assets/models/potions/giant_vial_spire.glb",
		"shape_label": "Cathedral Spire Decanter",
	},
	{
		"id": "solar_honeyglow",
		"name": "Solar Honeyglow",
		"color": Color(1.0, 0.74, 0.14),
		"vial_glb": "res://assets/models/potions/giant_vial_sunburst.glb",
		"shape_label": "Sunburst Lantern Bulb",
	},
	{
		"id": "rose_love_elixir",
		"name": "Rose Love-Elixir",
		"color": Color(1.0, 0.22, 0.68),
		"vial_glb": "res://assets/models/potions/giant_vial_chalice.glb",
		"shape_label": "Winged Ribbon Chalice",
	},
	{
		"id": "frostbite_mist",
		"name": "Frostbite Mist",
		"color": Color(0.20, 0.94, 0.96),
		"vial_glb": "res://assets/models/potions/giant_vial_prism.glb",
		"shape_label": "Hexagonal Ice-Prism Flask",
	},
	{
		"id": "obsidian_shadow",
		"name": "Obsidian Shadow-Ink",
		"color": Color(0.32, 0.22, 0.78),
		"vial_glb": "res://assets/models/potions/giant_vial_skull.glb",
		"shape_label": "Gothic Crystal Skull Vessel",
	},
]

const VIAL_SHAPES: Array[Dictionary] = [
	{
		"id": "teardrop",
		"name": "Teardrop Vial",
		"capacity": 2,
		"glb": "res://assets/models/potions/vial_teardrop.glb",
		"col_h": 0.26,
		"col_r": 0.082,
		"badge_y": 0.265,
		"layer_y": [0.044, 0.094],
		"layer_r": [0.056, 0.046],
		"layer_h": 0.043,
	},
	{
		"id": "round",
		"name": "Alchemist Flask",
		"capacity": 3,
		"glb": "res://assets/models/potions/vial_round.glb",
		"col_h": 0.30,
		"col_r": 0.086,
		"badge_y": 0.305,
		"layer_y": [0.046, 0.092, 0.136],
		"layer_r": [0.062, 0.065, 0.054],
		"layer_h": 0.041,
	},
	{
		"id": "cylinder",
		"name": "Apothecary Tube",
		"capacity": 4,
		"glb": "res://assets/models/potions/vial_cylinder.glb",
		"col_h": 0.37,
		"col_r": 0.078,
		"badge_y": 0.375,
		"layer_y": [0.044, 0.096, 0.148, 0.200],
		"layer_r": [0.047, 0.047, 0.047, 0.047],
		"layer_h": 0.047,
	},
	{
		"id": "diamond",
		"name": "Crystal Decanter",
		"capacity": 5,
		"glb": "res://assets/models/potions/vial_diamond.glb",
		"col_h": 0.40,
		"col_r": 0.088,
		"badge_y": 0.405,
		"layer_y": [0.046, 0.092, 0.138, 0.184, 0.228],
		"layer_r": [0.048, 0.060, 0.064, 0.056, 0.044],
		"layer_h": 0.041,
	},
	{
		"id": "tall_urn",
		"name": "Spire Carafe",
		"capacity": 6,
		"glb": "res://assets/models/potions/vial_tall_urn.glb",
		"col_h": 0.47,
		"col_r": 0.086,
		"badge_y": 0.475,
		"layer_y": [0.066, 0.116, 0.166, 0.216, 0.266, 0.314],
		"layer_r": [0.052, 0.058, 0.056, 0.045, 0.054, 0.045],
		"layer_h": 0.044,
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
