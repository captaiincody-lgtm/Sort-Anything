class_name AquariumCatalog
extends RefCounted

## Catalog of 10 distinct tropical & gothic-cozy aquarium fish species for Room 3: The Aquarium Gallery!

# Beat and sweep control visual stroke frequency and width independently of steering.
const FISH_SPECIES: Array[Dictionary] = [
	{"id": "clownfish",     "name": "Clownfish",         "color": Color(0.98, 0.46, 0.12), "glb": "res://assets/models/aquarium/fish_clownfish.glb",     "pellet_cost": 15, "reward": 5, "speed": 1.45, "beat": 1.09, "sweep": 0.89},
	{"id": "blue_tang",     "name": "Royal Blue Tang",   "color": Color(0.16, 0.48, 0.98), "glb": "res://assets/models/aquarium/fish_blue_tang.glb",     "pellet_cost": 15, "reward": 5, "speed": 1.65, "beat": 1.12, "sweep": 0.79},
	{"id": "golden_koi",    "name": "Golden Koi",        "color": Color(1.00, 0.78, 0.22), "glb": "res://assets/models/aquarium/fish_golden_koi.glb",    "pellet_cost": 18, "reward": 5, "speed": 1.35, "beat": 0.73, "sweep": 1.27},
	{"id": "neon_tetra",    "name": "Neon Tetra",        "color": Color(0.14, 0.94, 0.98), "glb": "res://assets/models/aquarium/fish_neon_tetra.glb",    "pellet_cost": 18, "reward": 5, "speed": 1.85, "beat": 1.49, "sweep": 0.72},
	{"id": "angelfish",     "name": "Striped Angelfish", "color": Color(0.96, 0.92, 0.68), "glb": "res://assets/models/aquarium/fish_angelfish.glb",     "pellet_cost": 20, "reward": 6, "speed": 1.30, "beat": 0.8, "sweep": 0.84},
	{"id": "pufferfish",    "name": "Sunny Pufferfish",  "color": Color(0.98, 0.86, 0.28), "glb": "res://assets/models/aquarium/fish_pufferfish.glb",    "pellet_cost": 20, "reward": 6, "speed": 1.20, "beat": 1.31, "sweep": 0.57},
	{"id": "crimson_betta", "name": "Crimson Betta",     "color": Color(0.96, 0.18, 0.44), "glb": "res://assets/models/aquarium/fish_crimson_betta.glb", "pellet_cost": 22, "reward": 6, "speed": 1.55, "beat": 0.71, "sweep": 1.11},
	{"id": "parrotfish",    "name": "Emerald Parrotfish","color": Color(0.14, 0.86, 0.66), "glb": "res://assets/models/aquarium/fish_parrotfish.glb",    "pellet_cost": 22, "reward": 6, "speed": 1.60, "beat": 0.96, "sweep": 0.95},
	{"id": "goldfish",      "name": "Sunburst Goldfish", "color": Color(1.00, 0.58, 0.14), "glb": "res://assets/models/aquarium/fish_goldfish.glb",      "pellet_cost": 15, "reward": 5, "speed": 1.40, "beat": 0.93, "sweep": 1.03},
	{"id": "phantom_koi",   "name": "Phantom Violet Koi","color": Color(0.72, 0.52, 1.00), "glb": "res://assets/models/aquarium/fish_phantom_koi.glb",   "pellet_cost": 25, "reward": 7, "speed": 1.75, "beat": 0.69, "sweep": 1.22},
]

const FISH_PER_SPECIES := 50


static func get_species(idx: int) -> Dictionary:
	if idx < 0 or idx >= FISH_SPECIES.size():
		return FISH_SPECIES[0]
	return FISH_SPECIES[idx]
