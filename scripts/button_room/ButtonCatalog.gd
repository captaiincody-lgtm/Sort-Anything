class_name ButtonCatalog
extends RefCounted

## Grandma White's button tin: 25 kinds of buttons, 746 of each (18,650 in all).
## Every kind differs in SHAPE as well as colour, so they can be told apart without colour vision.
## size = diameter in metres (stylised: buttons are a little oversized so they read from eye height).

const PER_TYPE := 746
const TYPES: Array[Dictionary] = [
	{"id": "cherry",      "name": "Cherry Four-Hole",  "shape": "round",   "holes": 4, "color": Color("d8283a"), "rim": Color("ff6a70"), "size": 0.060},
	{"id": "peacoat",     "name": "Navy Pea-Coat",     "shape": "round",   "holes": 4, "color": Color("233a78"), "rim": Color("4f6bb8"), "size": 0.088, "ring": true},
	{"id": "mint",        "name": "Mint Two-Hole",     "shape": "round",   "holes": 2, "color": Color("7fe0b4"), "rim": Color("c4ffe4"), "size": 0.046},
	{"id": "buttercup",   "name": "Buttercup Two-Hole","shape": "round",   "holes": 2, "color": Color("f6cd3a"), "rim": Color("fff09a"), "size": 0.062},
	{"id": "pearl",       "name": "Pearl Shirt",       "shape": "round",   "holes": 4, "color": Color("efe9f2"), "rim": Color("fffaff"), "size": 0.044, "pearl": true},
	{"id": "jet",         "name": "Jet Shank",         "shape": "dome",    "holes": 0, "color": Color("1f1c26"), "rim": Color("5a5468"), "size": 0.056, "gloss": true},
	{"id": "brass",       "name": "Brass Blazer",      "shape": "dome",    "holes": 0, "color": Color("c99a3e"), "rim": Color("ffe08a"), "size": 0.072, "metal": true, "ring": true},
	{"id": "queen_heart", "name": "Queen's Heart",     "shape": "heart",   "holes": 2, "color": Color("e0324b"), "rim": Color("ff8a98"), "size": 0.066},
	{"id": "lilac_heart", "name": "Lilac Heart",       "shape": "heart",   "holes": 2, "color": Color("b88ce0"), "rim": Color("e6cdff"), "size": 0.048},
	{"id": "spade",       "name": "Black Spade",       "shape": "spade",   "holes": 2, "color": Color("2a2733"), "rim": Color("6b6578"), "size": 0.064},
	{"id": "diamond",     "name": "Red Diamond",       "shape": "diamond", "holes": 2, "color": Color("e8553a"), "rim": Color("ffa58c"), "size": 0.062},
	{"id": "club",        "name": "Green Club",        "shape": "club",    "holes": 2, "color": Color("2f6b3c"), "rim": Color("6fb57a"), "size": 0.064},
	{"id": "sun_star",    "name": "Sunny Star",        "shape": "star",    "holes": 0, "color": Color("ffc93c"), "rim": Color("fff2a8"), "size": 0.066},
	{"id": "sky_star",    "name": "Sky Star",          "shape": "star",    "holes": 0, "color": Color("7cc6f2"), "rim": Color("d2efff"), "size": 0.048},
	{"id": "daisy",       "name": "Daisy",             "shape": "flower",  "holes": 2, "color": Color("fbf7ec"), "rim": Color("ffffff"), "size": 0.066, "eye": Color("f5c33b")},
	{"id": "marigold",    "name": "Marigold",          "shape": "flower",  "holes": 2, "color": Color("f28a2e"), "rim": Color("ffc07a"), "size": 0.050, "eye": Color("a84a12")},
	{"id": "emerald",     "name": "Emerald Square",    "shape": "square",  "holes": 4, "color": Color("2fa866"), "rim": Color("8ee6b0"), "size": 0.060},
	{"id": "plum",        "name": "Plum Square",       "shape": "square",  "holes": 2, "color": Color("6b2f7f"), "rim": Color("b07ac2"), "size": 0.082},
	{"id": "toggle",      "name": "Oak Toggle",        "shape": "toggle",  "holes": 0, "color": Color("a0673a"), "rim": Color("d39a63"), "size": 0.092},
	{"id": "walnut",      "name": "Walnut Coat",       "shape": "round",   "holes": 4, "color": Color("6a4127"), "rim": Color("9a6a46"), "size": 0.094, "grain": true},
	{"id": "teal_hex",    "name": "Teal Hexagon",      "shape": "hex",     "holes": 4, "color": Color("2aa3a3"), "rim": Color("8be5e0"), "size": 0.060},
	{"id": "coral_drop",  "name": "Coral Teardrop",    "shape": "teardrop","holes": 2, "color": Color("ff7a66"), "rim": Color("ffc0b2"), "size": 0.060},
	{"id": "rosette",     "name": "Velvet Rosette",    "shape": "rosette", "holes": 4, "color": Color("a3274d"), "rim": Color("e07094"), "size": 0.076},
	{"id": "silver",      "name": "Silver Dome",       "shape": "dome",    "holes": 0, "color": Color("c8ccd6"), "rim": Color("ffffff"), "size": 0.046, "metal": true},
	{"id": "tortoise",    "name": "Tortoiseshell",     "shape": "oval",    "holes": 2, "color": Color("8a4b1f"), "rim": Color("d99a4a"), "size": 0.080, "mottle": true},
]


static func count() -> int:
	return TYPES.size()


static func total() -> int:
	return TYPES.size() * PER_TYPE


static func get_type(i: int) -> Dictionary:
	return TYPES[clampi(i, 0, TYPES.size() - 1)]


static func color(i: int) -> Color:
	return get_type(i)["color"]


static func display_name(i: int) -> String:
	return str(get_type(i)["name"])
