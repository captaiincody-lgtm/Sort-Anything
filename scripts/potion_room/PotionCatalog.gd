class_name PotionCatalog
extends RefCounted

## Catalog of 8 glowing mystical potions for Room 2: The Potion Pantry!
## Each potion maps to a uniquely sculpted Giant Stylized Collector Vial.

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


static func get_by_index(idx: int) -> Dictionary:
	if idx < 0 or idx >= POTIONS.size():
		return POTIONS[0]
	return POTIONS[idx]


static func get_color(idx: int) -> Color:
	return get_by_index(idx)["color"]


static func get_potion_name(idx: int) -> String:
	return str(get_by_index(idx)["name"])
