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
		"name": "Teardrop Ampoule",
		"capacity": 2,
		"glb": "res://assets/models/potions/vial_teardrop.glb",
		"liquid_glb": "res://assets/models/potions/liquid_teardrop.glb",
		"liq_y_min": 0.012,
		"liq_y_max": 0.150,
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
		"liq_y_max": 0.184,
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
		"liq_y_max": 0.252,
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
		"liq_y_max": 0.274,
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
		"liq_y_max": 0.348,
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
