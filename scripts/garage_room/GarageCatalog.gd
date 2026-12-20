class_name GarageCatalog
extends RefCounted

## Everything in Dad's garage that Alice can pick up, where each kind belongs, and the ideas
## she can have along the way. Item models: assets/models/garage/items/<kind>.glb.

## Categories decide the destination; kinds decide the exact spot inside it.
const CATEGORIES := {
	"tools":     {"name": "Hand tools",     "dest": "pegboard",  "color": Color("e0b14a")},
	"fasteners": {"name": "Screws & bolts", "dest": "organizer", "color": Color("a9b8c8")},
	"auto":      {"name": "Car & paint",    "dest": "shelf_auto", "color": Color("d56a4a")},
	"yard":      {"name": "Yard & garden",  "dest": "shelf_yard", "color": Color("7fb069")},
	"sports":    {"name": "Sports & fun",   "dest": "shelf_fun",  "color": Color("6aa0d8")},
	"trash":     {"name": "Trash",          "dest": "trash",      "color": Color("8d8a86")},
	"keep":      {"name": "Keepsakes",      "dest": "keep",       "color": Color("e08aa8")},
}

## kind -> {cat, name, count, scale (in game), lie (how it rests), worth (ideas when put away)}
const KINDS := {
	"wrench":          {"cat": "tools", "name": "Wrench", "count": 12, "scale": 1.0, "worth": 2},
	"screwdriver":     {"cat": "tools", "name": "Screwdriver", "count": 12, "scale": 1.0, "worth": 2},
	"hammer":          {"cat": "tools", "name": "Hammer", "count": 12, "scale": 1.0, "worth": 2},
	"pliers":          {"cat": "tools", "name": "Pliers", "count": 12, "scale": 1.0, "worth": 2},
	"tape_measure":    {"cat": "tools", "name": "Tape measure", "count": 12, "scale": 1.0, "worth": 2},
	"handsaw":         {"cat": "tools", "name": "Handsaw", "count": 12, "scale": 0.8, "worth": 2},
	"screw":           {"cat": "fasteners", "name": "Screws", "count": 60, "scale": 1.8, "worth": 0},
	"nail":            {"cat": "fasteners", "name": "Nails", "count": 60, "scale": 1.7, "worth": 0},
	"bolt":            {"cat": "fasteners", "name": "Bolts", "count": 60, "scale": 1.6, "worth": 0},
	"nut":             {"cat": "fasteners", "name": "Nuts", "count": 60, "scale": 1.8, "worth": 0},
	"washer":          {"cat": "fasteners", "name": "Washers", "count": 60, "scale": 1.9, "worth": 0},
	"oil_jug":         {"cat": "auto", "name": "Motor oil", "count": 8, "scale": 1.0, "worth": 2},
	"antifreeze":      {"cat": "auto", "name": "Antifreeze", "count": 8, "scale": 1.0, "worth": 2},
	"spray_can":       {"cat": "auto", "name": "Spray paint", "count": 8, "scale": 1.0, "worth": 2},
	"paint_can":       {"cat": "auto", "name": "Paint can", "count": 8, "scale": 0.9, "worth": 2},
	"trowel":          {"cat": "yard", "name": "Trowel", "count": 6, "scale": 1.0, "worth": 2},
	"work_gloves":     {"cat": "yard", "name": "Work gloves", "count": 6, "scale": 1.0, "worth": 2},
	"flower_pot":      {"cat": "yard", "name": "Flower pot", "count": 6, "scale": 1.0, "worth": 2},
	"hose_nozzle":     {"cat": "yard", "name": "Hose nozzle", "count": 6, "scale": 1.0, "worth": 2},
	"baseball":        {"cat": "sports", "name": "Baseball", "count": 6, "scale": 1.0, "worth": 2},
	"bike_helmet":     {"cat": "sports", "name": "Bike helmet", "count": 6, "scale": 1.0, "worth": 2},
	"frisbee":         {"cat": "sports", "name": "Frisbee", "count": 6, "scale": 1.0, "worth": 2},
	"fishing_reel":    {"cat": "sports", "name": "Fishing reel", "count": 6, "scale": 1.2, "worth": 2},
	"soda_can":        {"cat": "trash", "name": "Crushed can", "count": 40, "scale": 1.0, "worth": 1},
	"greasy_rag":      {"cat": "trash", "name": "Greasy rag", "count": 30, "scale": 1.0, "worth": 1},
	"crumpled_paper":  {"cat": "trash", "name": "Old receipt", "count": 46, "scale": 1.2, "worth": 1},
	"pizza_box":       {"cat": "trash", "name": "Pizza box", "count": 14, "scale": 1.0, "worth": 1},
	"cardboard_scrap": {"cat": "trash", "name": "Cardboard", "count": 34, "scale": 1.0, "worth": 1},
	"toy_truck":       {"cat": "keep", "name": "Toy truck", "count": 4, "scale": 1.0, "worth": 4},
	"cassette":        {"cat": "keep", "name": "Mixtape", "count": 4, "scale": 1.2, "worth": 4},
	"snow_globe":      {"cat": "keep", "name": "Snow globe", "count": 4, "scale": 1.0, "worth": 4},
}

## What Alice says the first time she keeps each keepsake.
const KEEP_LINES := {
	"toy_truck": "My truck. I drove it into every wall in the house, and Dad patched every one.",
	"cassette": "Dad's mixtapes. ROAD TRIP. Mom's handwriting on the label. I didn't know he kept these.",
	"snow_globe": "From the beach trip. The last one where all three of us went.",
}

## Floor messes: hold [E] to clean. kind: oil (scrub) or dust (sweep).
const MESS_SECONDS := {"oil": 3.0, "dust": 1.6}

## Ideas: Alice thinks of better ways to do this as she works. "when" is the friction that
## makes the idea occur to her (a counter in the garage state and how high it has to get);
## "cost" is how many ideas it takes to think it through.
const IDEAS := [
	{"id": "two_hands", "name": "Use both hands", "cost": 8,
		"when": ["picked", 6], "hint": "Maybe after carrying a few things back and forth...",
		"desc": "Carry three tools, jugs or keepsakes at once, and twice the screws.",
		"thought": "I've been carrying one thing at a time like it's an egg. I have two hands."},
	{"id": "muffin_tin", "name": "A muffin tin for the screws", "cost": 14,
		"when": ["fasteners_by_hand", 25], "hint": "Picking screws out of a mixed pile by hand is slow...",
		"desc": "Scoop only the kind of fastener you're aiming at, and scoop more of them.",
		"thought": "Dad's old muffin tin is under the bench. One cup per kind. Sort them before they go anywhere."},
	{"id": "labels", "name": "Masking tape and a marker", "cost": 18,
		"when": ["wrong_spot", 4], "hint": "Which drawer was the nuts again?",
		"desc": "Label the drawers and shelves. Aim at any drawer to file every fastener in your hand, and any shelf files where it belongs.",
		"thought": "A strip of tape, a Sharpie, and I never have to guess which drawer is which again."},
	{"id": "shadow_board", "name": "Trace the tools on the pegboard", "cost": 18,
		"when": ["hung", 8], "hint": "The pegboard is a blank wall of holes. Where does each one go?",
		"desc": "Every tool gets its outline. Aim anywhere on the board and it goes home. Each tool hung is worth an extra idea.",
		"thought": "Trace around each tool with the marker. Then you can see exactly what's missing, and where it lives."},
	{"id": "bags", "name": "Contractor bags", "cost": 10,
		"when": ["trashed", 12], "hint": "The trash can's across the room every single time...",
		"desc": "Sweep up all the trash around where you're aiming, up to a dozen pieces at once.",
		"thought": "One big black bag. Walk the floor, fill it, tie it off. Not one trip per can."},
	{"id": "magnet", "name": "A magnet on a stick", "cost": 20,
		"when": ["fasteners_by_hand", 80], "hint": "There are still screws everywhere. Everywhere.",
		"desc": "Fasteners jump to you from twice as far, and a scoop grabs a whole spill.",
		"thought": "The telescoping magnet from the junk drawer. Wave it over the floor and the screws come to me."},
	{"id": "kitty_litter", "name": "Kitty litter on the oil", "cost": 8,
		"when": ["scrubbed", 1], "hint": "That oil stain took forever...",
		"desc": "Oil stains clean three times faster.",
		"thought": "Dad always threw kitty litter on oil. Let it soak, sweep it up. I just remembered that."},
	{"id": "work_light", "name": "Clip on a work light", "cost": 6,
		"when": ["picked", 30], "hint": "It's hard to see what's left in this light.",
		"desc": "Things of the kind in your hand glow faintly, so you can find the rest.",
		"thought": "The clamp light from the bench. Point it at the floor and the stragglers jump out."},
]


static func cat_of(kind: String) -> String:
	return str(KINDS[kind]["cat"])


static func kinds_in(cat: String) -> Array[String]:
	var out: Array[String] = []
	for k in KINDS:
		if KINDS[k]["cat"] == cat:
			out.append(k)
	return out


static func total_items() -> int:
	var n := 0
	for k in KINDS:
		n += int(KINDS[k]["count"])
	return n


static func idea(id: String) -> Dictionary:
	for d in IDEAS:
		if d["id"] == id:
			return d
	return {}
