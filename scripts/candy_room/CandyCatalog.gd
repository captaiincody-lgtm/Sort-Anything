class_name CandyCatalog
extends RefCounted

## Complete catalog of 18 playful fake Halloween candies — QUADRUPLED to exactly 10,000 pieces!
## Plus the secret Golden King-Size Collector Bars hidden inside the overflowing bags.

const GOLDEN_ID := "golden_king"

static var _varieties: Array[Dictionary] = [
	{
		"id": "snockers",
		"name": "Snockers Bar",
		"tagline": "Packed with nougat, peanuts & questionable copyright!",
		"color": Color(0.58, 0.30, 0.14),
		"count": 600,
		"cols": 4, "rows": 5, "dx": 0.175, "dz": 0.105, "dy": 0.034,
	},
	{
		"id": "pb_cup",
		"name": "Spooky Peanut Cup",
		"tagline": "Orange crinkle cup of pure peanut-buttery glory!",
		"color": Color(1.0, 0.48, 0.08),
		"count": 640,
		"cols": 5, "rows": 4, "dx": 0.135, "dz": 0.135, "dy": 0.034,
	},
	{
		"id": "gummy_worm",
		"name": "Zom-B-Gummies",
		"tagline": "Neon-lime & hot-pink wiggling sour crawlers!",
		"color": Color(0.32, 0.96, 0.32),
		"count": 560,
		"cols": 4, "rows": 5, "dx": 0.175, "dz": 0.105, "dy": 0.036,
	},
	{
		"id": "lollipop",
		"name": "Swirl-O-Pop",
		"tagline": "Hypnotic rainbow swirl on a crunchy paper stick!",
		"color": Color(1.0, 0.25, 0.62),
		"count": 540,
		"cols": 4, "rows": 4, "dx": 0.185, "dz": 0.125, "dy": 0.025,
	},
	{
		"id": "candy_corn",
		"name": "Hexa-Corn",
		"tagline": "Love it or hate it — you definitely got 620 of 'em!",
		"color": Color(1.0, 0.72, 0.10),
		"count": 620,
		"cols": 6, "rows": 5, "dx": 0.105, "dz": 0.095, "dy": 0.068,
	},
	{
		"id": "jawbreaker",
		"name": "BRAINZ Jawbreaker",
		"tagline": "Guaranteed to last until next Halloween!",
		"color": Color(0.18, 0.90, 0.96),
		"count": 520,
		"cols": 6, "rows": 4, "dx": 0.112, "dz": 0.112, "dy": 0.072,
	},
	{
		"id": "fizz_rocket",
		"name": "Fizz-Rocket Roll",
		"tagline": "Chalky pastel space fuel wrapped in loud cellophane!",
		"color": Color(0.95, 0.65, 0.88),
		"count": 580,
		"cols": 4, "rows": 5, "dx": 0.175, "dz": 0.095, "dy": 0.044,
	},
	{
		"id": "sour_belt",
		"name": "Wicked Sour Belt",
		"tagline": "Rainbow stripes dusted in maximum pucker-power!",
		"color": Color(1.0, 0.28, 0.35),
		"count": 540,
		"cols": 4, "rows": 5, "dx": 0.175, "dz": 0.100, "dy": 0.024,
	},
	{
		"id": "eyeball_gum",
		"name": "Eyeball Gumball",
		"tagline": "It's staring right back at you. Chew anyway!",
		"color": Color(0.25, 0.92, 0.35),
		"count": 500,
		"cols": 6, "rows": 4, "dx": 0.112, "dz": 0.112, "dy": 0.074,
	},
	{
		"id": "boo_mallow",
		"name": "Boo-Mallow",
		"tagline": "Squishy vanilla ghost who is very polite (:o)!",
		"color": Color(0.95, 0.90, 1.0),
		"count": 540,
		"cols": 5, "rows": 4, "dx": 0.125, "dz": 0.125, "dy": 0.078,
	},
	{
		"id": "astro_crunch",
		"name": "Astro-Crunch",
		"tagline": "Crispy puffed stardust dipped in milk chocolate!",
		"color": Color(0.14, 0.44, 0.96),
		"count": 580,
		"cols": 4, "rows": 5, "dx": 0.172, "dz": 0.102, "dy": 0.032,
	},
	{
		"id": "taffy_squish",
		"name": "Taffy Squish",
		"tagline": "Cherry-strawberry chew — 100% wrapper-stickiness!",
		"color": Color(1.0, 0.32, 0.55),
		"count": 560,
		"cols": 5, "rows": 4, "dx": 0.145, "dz": 0.115, "dy": 0.040,
	},
	{
		"id": "caramel_apple",
		"name": "Caramel Crunch Pop",
		"tagline": "Mini dipped candy apple with festive sprinkles!",
		"color": Color(0.90, 0.20, 0.22),
		"count": 480,
		"cols": 5, "rows": 4, "dx": 0.128, "dz": 0.128, "dy": 0.112,
	},
	{
		"id": "licorice_twist",
		"name": "Vamp-Licorice",
		"tagline": "Glossy ruby-red twisted snack rope!",
		"color": Color(0.84, 0.10, 0.24),
		"count": 560,
		"cols": 4, "rows": 6, "dx": 0.175, "dz": 0.082, "dy": 0.036,
	},
	{
		"id": "mint_disc",
		"name": "Witch's Mint Disc",
		"tagline": "Found at the bottom of every cozy cauldron!",
		"color": Color(0.22, 0.90, 0.60),
		"count": 540,
		"cols": 5, "rows": 5, "dx": 0.142, "dz": 0.112, "dy": 0.025,
	},
	{
		"id": "gold_coin",
		"name": "Goblin Gold Coin",
		"tagline": "Shiny foil chocolate treasure — fills jars fast!",
		"color": Color(1.0, 0.80, 0.16),
		"count": 600,
		"cols": 6, "rows": 4, "dx": 0.118, "dz": 0.118, "dy": 0.018,
	},
	{
		"id": "sour_skull",
		"name": "Acid Skull Drop",
		"tagline": "Toxic-grape crunch that tingles your tongue!",
		"color": Color(0.70, 0.25, 0.98),
		"count": 500,
		"cols": 6, "rows": 4, "dx": 0.112, "dz": 0.112, "dy": 0.072,
	},
	{
		"id": "butter_drop",
		"name": "Butter-Spell Drop",
		"tagline": "Warm golden butterscotch magic in crinkly gold!",
		"color": Color(1.0, 0.78, 0.14),
		"count": 540,
		"cols": 5, "rows": 5, "dx": 0.142, "dz": 0.112, "dy": 0.025,
	},
]


static func get_varieties() -> Array[Dictionary]:
	return _varieties


static func get_variety_count() -> int:
	return _varieties.size()


static func get_total_candy_count() -> int:
	var total := 0
	for v in _varieties:
		total += int(v["count"])
	return total


static func get_by_index(idx: int) -> Dictionary:
	if idx >= 0 and idx < _varieties.size():
		return _varieties[idx]
	return {}


static func get_index_by_id(candy_id: String) -> int:
	for i in range(_varieties.size()):
		if _varieties[i]["id"] == candy_id:
			return i
	return -1


static func get_model_path(candy_id: String) -> String:
	return "res://assets/models/candies/%s.glb" % candy_id


static func get_texture_path(candy_id: String) -> String:
	return "res://assets/textures/candies/%s.png" % candy_id


static func get_icon_path(candy_id: String) -> String:
	return "res://assets/textures/icons/%s.png" % candy_id
