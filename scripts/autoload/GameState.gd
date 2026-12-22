extends Node

## Global GameState autoload: tactile bedroom-sorting progression, upgrades, trinket binder, settings, and persistence.

signal coins_changed(new_coins: int)
signal moon_drops_changed(new_drops: int)
signal potion_crystals_changed(new_crystals: int)
signal doubloons_changed(new_doubloons: int)
signal upgrades_changed()
signal settings_changed()
signal progress_updated(sorted_count: int, total_count: int)
signal potion_progress_updated(filled_count: int, total_count: int)
signal aquarium_progress_updated(sorted_count: int, total_count: int)
signal trinkets_changed()
signal badges_changed()
signal badge_unlocked(badge_info: Dictionary)
signal outfit_changed(outfit_id: String)
signal shrink_potion_unlocked_changed(unlocked: bool)
signal thimbles_changed(new_thimbles: int)
signal button_progress_updated(sorted_count: int, total_count: int)
signal tickets_changed(new_tickets: int)
signal prize_progress_updated(sorted_count: int, total_count: int)
signal bookmarks_changed(new_bookmarks: int)
signal bookshop_progress_updated(sorted_count: int, total_count: int)
signal memory_found(memory_id: String)
signal story_changed()
signal all_memories_found()

const SAVE_PATH := "user://sort_anything_save.json"

const OUTFIT_DEFS: Dictionary = {
	"pajamas": {
		"name": "Plaid Goth Pajamas",
		"room_req": "",
		"room_label": "",
		"desc": "Alice's cozy red & black plaid PJs",
	},
	"casual_goth": {
		"name": "Goth Band Tee & Plaid Skirt",
		"room_req": "",
		"room_label": "",
		"desc": "Off-shoulder skull-kitty tee, plaid skirt & goth boots",
	},
	"halloween": {
		"name": "Halloween Goth Corset Costume",
		"room_req": "halloween",
		"room_label": "Halloween Candy Room",
		"desc": "Lace-up hot-pink corset, plaid mini-skirt, thigh-highs & devil horns",
	},
	"potion_witch": {
		"name": "Midnight Velvet Witch Dress",
		"room_req": "potion_pantry",
		"room_label": "Potion Pantry",
		"desc": "Velvet gothic witch dress, lace collar & crooked witch hat",
	},
	"mermaid_diver": {
		"name": "Mermaid Goth Diving Suit",
		"room_req": "aquarium_gallery",
		"room_label": "Aquarium Gallery",
		"desc": "Black lace bikini top, black bottoms, pink goggles & snorkel",
	},
}

const BADGE_DEFS: Array[Dictionary] = [
	{"id": "first_candy", "room": "Halloween Candy", "icon": "🍬", "name": "First Sweet Sort", "desc": "Sort your very first piece of Halloween candy into a jar.", "secret": false},
	{"id": "candy_500", "room": "Halloween Candy", "icon": "🍭", "name": "Sugar Rush!", "desc": "Sort 500 pieces of Halloween candy.", "secret": false},
	{"id": "first_jar", "room": "Halloween Candy", "icon": "🏺", "name": "Candy Connoisseur", "desc": "Seal & deliver your first full Candy Jar at the Left Window.", "secret": false},
	{"id": "golden_ticket", "room": "Halloween Candy", "icon": "✨", "name": "Golden Ticket", "desc": "Find & crunch a rare King-Size Golden Candy Bar.", "secret": false},
	{"id": "rat_whisperer", "room": "Halloween Candy", "icon": "🐀", "name": "Rat Whisperer", "desc": "Recruit a Helper Rat to sort candies alongside you.", "secret": false},
	{"id": "squeak_squad", "room": "Halloween Candy", "icon": "👑", "name": "Full Squeak Squad", "desc": "Recruit all 3 Helper Rats (Pip, Cheddar & Bramble).", "secret": false},
	{"id": "trinket_collector", "room": "Halloween Candy", "icon": "🎀", "name": "Trinket Keeper", "desc": "Collect 9 thank-you trinkets from neighborhood kids.", "secret": false},
	{"id": "halloween_complete", "room": "Halloween Candy", "icon": "🎃", "name": "Halloween Legend", "desc": "Complete the Halloween Candy Room (100% sorted!).", "secret": false},
	{"id": "first_potion", "room": "Potion Pantry", "icon": "🧪", "name": "Apprentice Alchemist", "desc": "Pour & purify your first full potion vial.", "secret": false},
	{"id": "first_vessel", "room": "Potion Pantry", "icon": "⚗️", "name": "Grand Distiller", "desc": "Fill one of the 8 Giant Collector Vessels to 100%.", "secret": false},
	{"id": "five_flasks", "room": "Potion Pantry", "icon": "🔮", "name": "Five-Flask Virtuoso", "desc": "Purify potions across all 5 distinct apothecary vial shapes.", "secret": false},
	{"id": "potion_complete", "room": "Potion Pantry", "icon": "🌙", "name": "Master Apothecary", "desc": "Complete the Potion Pantry (all 8 Giant Vessels filled!).", "secret": false},
	{"id": "first_button", "room": "Button Parlour", "icon": "🧵", "name": "Button Up", "desc": "Pop your first button into one of Grandma White's drawers.", "secret": false},
	{"id": "button_jar", "room": "Button Parlour", "icon": "🧵", "name": "Top Drawer", "desc": "Fill one of Grandma's sewing drawers (746 buttons).", "secret": false},
	{"id": "button_complete", "room": "Button Parlour", "icon": "🎩", "name": "Curiouser and Curiouser", "desc": "Sort all 18,650 buttons in Grandma White's parlour.", "secret": false},
	{"id": "first_book", "room": "Cozy Bookshop", "icon": "📖", "name": "Page Turner", "desc": "Shelve your very first fantasy volume in the Moon & Moth Bookshop.", "secret": false},
	{"id": "first_bookcase", "room": "Cozy Bookshop", "icon": "📚", "name": "Head Archivist", "desc": "Fill an entire 1,000-volume fantasy bookcase.", "secret": false},
	{"id": "flying_tome", "room": "Cozy Bookshop", "icon": "🦋", "name": "Grimoire Catcher", "desc": "Catch a fluttering Enchanted Flying Book mid-air.", "secret": false},
	{"id": "bookshop_complete", "room": "Cozy Bookshop", "icon": "🦉", "name": "Grand Librarian", "desc": "Shelve all 24,000 grimoires, scrolls & fairy tales in the Bookshop!", "secret": false},
	{"id": "first_prize", "room": "Prize Vault", "icon": "🎟", "name": "Winner Winner", "desc": "Toss your first prize into the right hoop.", "secret": false},
	{"id": "prize_combo", "room": "Prize Vault", "icon": "🔥", "name": "On Fire", "desc": "Hit a 50-toss combo at the Prize Toss.", "secret": false},
	{"id": "prize_fever", "room": "Prize Vault", "icon": "🌈", "name": "Fever Pitch", "desc": "Start Prize FEVER with 25 hoops in a row.", "secret": false},
	{"id": "prize_bonus", "room": "Prize Vault", "icon": "🛸", "name": "Close Encounter", "desc": "Toss a prize through the bonus UFO's beam.", "secret": false},
	{"id": "prize_jackpot", "room": "Prize Vault", "icon": "🏆", "name": "Jackpot!", "desc": "Win a jackpot prize from a claw machine.", "secret": false},
	{"id": "prize_complete", "room": "Prize Vault", "icon": "👾", "name": "High Score", "desc": "Sort all 9,999 prizes in the Arcade Prize Vault.", "secret": false},
	{"id": "konami", "room": "Secret", "icon": "🕹", "name": "Up, Up, Down, Down", "desc": "Enter a certain famous code at the high-score cabinet.", "secret": true},
	{"id": "eat_me", "room": "Secret", "icon": "🍰", "name": "Eat Me", "desc": "Eat the little cake on the tea table and see what happens.", "secret": true},
	{"id": "kitty_puzzler", "room": "Bedroom", "icon": "🧩", "name": "Goth Kitty Puzzler", "desc": "Finish Alice's Goth Hello Kitty floor puzzle.", "secret": false},
	{"id": "under_the_bed", "room": "Secret", "icon": "👁", "name": "Under the Bed...", "desc": "Crawl beneath Alice's bed and uncover the Polaroid hidden there.", "secret": true},
	{"id": "window_watcher", "room": "Secret", "icon": "⚡", "name": "Outside the Window", "desc": "Follow the lightning silhouette out the Halloween window and recover the second Polaroid.", "secret": true},
]

## Memories: the real things hidden inside Alice's fantasy rooms (and the two real places).
## Finding every one of them unlocks Mom's call and the final mission. Order = story order.
## "kind": photo (a Polaroid) or item (an object Alice keeps). "room" is shown in the binder
## while the memory is still hidden, so players know where to keep looking.
const MEMORY_DEFS: Dictionary = {
	"underbed_polaroid": {
		"kind": "photo",
		"room": "Alice's Bedroom",
		"title": "Polaroid #1 — Under the Bed",
		"location": "Alice's Bedroom (underneath her bed frame)",
		"texture": "res://assets/textures/props/underbed_shadow_photo.png",
		"caption": "I remember holding the thread while she cut it.\nI don't remember anyone in the doorway.",
	},
	"halloween_window_polaroid": {
		"kind": "photo",
		"room": "Halloween Candy",
		"title": "Polaroid #2 — One More House",
		"location": "Halloween Room Porch (outside the Left Window)",
		"texture": "res://assets/textures/props/halloween_window_photo.png",
		"caption": "I was seven. I asked for one more house.\nShe took me down both sides of the street.",
	},
	"helens_prescription": {
		"kind": "item",
		"room": "Potion Pantry",
		"title": "A Prescription Bottle",
		"location": "Potion Pantry (the locked mirror cabinet)",
		"texture": "res://assets/textures/story/helens_prescription.png",
		"caption": "Sertraline, fifty milligrams. Same orange bottle as mine. Same dose. The name on it is Helen.\n...That's Mom's name.",
	},
	"wet_phone_number": {
		"kind": "item",
		"room": "Aquarium Gallery",
		"title": "A Soaked Note",
		"location": "Aquarium Gallery (the murky tank in the corner)",
		"texture": "res://assets/textures/story/wet_phone_number.png",
		"caption": "The ink ran, but the number's still there. 573-042-2576. I don't know whose it is.\nI think I used to.",
	},
	"wonderland_book": {
		"kind": "item",
		"room": "Button Parlour",
		"title": "Alice's Adventures in Wonderland",
		"location": "Button Parlour (Grandma White's bookshelf)",
		"texture": "res://assets/textures/story/wonderland_book.png",
		"caption": "Our copy. Cracked spine, the cover soft from being read. Somebody left a bookmark in it.\nI'm keeping this one.",
	},
	"birthday_bookmark": {
		"kind": "item",
		"room": "Cozy Bookshop",
		"title": "The Bookmark",
		"location": "Cozy Bookshop (the last gap on the shelves)",
		"texture": "res://assets/textures/story/birthday_bookmark.png",
		"caption": "Mom's handwriting. My birthday party at Level Arcade, and she underlined the date twice.\n05/04. Dad uses dates for every lock in the house.",
	},
	"divorce_folder": {
		"kind": "item",
		"room": "Dad's Garage",
		"title": "A Folder of Papers",
		"location": "Dad's Garage (under everything, once it's clean)",
		"texture": "res://assets/textures/story/divorce_folder.png",
		"caption": "Dad kept the divorce papers out here.\nThere's a photograph clipped to the back.",
		"enclosure": {
			"title": "The Three of Us",
			"texture": "res://assets/textures/story/family_photo.png",
			"caption": "There she is.\nDad and I are looking at the camera. Mom's looking at me.",
		},
	},
}
## Older name, kept so existing code and tests still work.
const HIDDEN_PHOTO_DEFS: Dictionary = MEMORY_DEFS
## Items Alice carries between rooms (not memories): the claw-machine key.
const STORY_ITEM_DEFS: Dictionary = {
	"arcade_key": {"name": "A Small Brass Key", "desc": "Won from a claw machine in the Prize Vault. The paper tag just says H."},
	"wonderland_book": {"name": "Alice's Adventures in Wonderland", "desc": "From Grandma White's parlour. It has a bookmark in it."},
}
## Helen's number (the soaked note) and the garage keypad code (the bookmark).
const HELEN_NUMBER := "573-042-2576"
const GARAGE_CODE := "0504"

var sugar_coins: int = 0
var moon_drops: int = 0
var potion_crystals: int = 0
var aquarium_doubloons: int = 0
var button_thimbles: int = 0
var button_sorted: int = 0
var button_total: int = 18650
var button_room_state: Dictionary = {}
var button_upgrades: Dictionary = {
	"nimble_fingers": 0, # LMB also gathers matching buttons nearby
	"apron_pocket": 0,   # how many buttons Alice can carry
	"teacup_scoop": 0,   # R scoops a handful of the aimed kind
	"spectacles": 0,     # Q makes the aimed / held kind glow for longer
	"pocket_watch": 0,   # the White Rabbit hops loose buttons into their drawers
}
const BUTTON_UPGRADE_DEFS: Dictionary = {
	"nimble_fingers": {"name": "Nimble Fingers", "max": 4, "costs": [60, 240, 700, 1600],
		"values_label": ["2 more", "5 more", "10 more", "18 more", "30 more"]},
	"apron_pocket": {"name": "Apron Pockets", "max": 4, "costs": [80, 300, 800, 1800],
		"values_label": ["60 buttons", "120 buttons", "250 buttons", "500 buttons", "1000 buttons"]},
	"teacup_scoop": {"name": "Teacup Scoop", "max": 4, "costs": [100, 380, 950, 2100],
		"values_label": ["12 a scoop", "30 a scoop", "60 a scoop", "120 a scoop", "200 a scoop"]},
	"spectacles": {"name": "Grandma's Spectacles", "max": 3, "costs": [50, 200, 600],
		"values_label": ["4s glow", "8s glow", "14s glow", "22s glow"]},
	"pocket_watch": {"name": "The Rabbit's Pocket Watch", "max": 4, "costs": [300, 900, 2000, 4000],
		"values_label": ["Asleep", "1 every 3s", "1 every 1.5s", "1 every 0.7s", "1 every 0.3s"]},
}

var book_bookmarks: int = 0
var book_sorted: int = 0
var book_total: int = BookCatalog.get_total_books()
var book_flying_caught: int = 0
var bookshop_room_state: Dictionary = {}
var bookshop_upgrades: Dictionary = {
	"armful_strap": 0,    # Carry taller stacks of books in your arms
	"book_cart": 0,       # Bigger & faster Enchanted Rolling Book Cart
	"bookmark_magnet": 0, # Grab matching neighboring books in the same stack
	"reading_lantern": 0, # Longer [Q] Whispering Lantern glow & dust-mote trail
	"quell_chime": 0,     # Calms fluttering Enchanted Books lower & slower
	"owl_assistants": 0,  # Recruits Barnaby's owlet helpers to shelve books!
}
const BOOKSHOP_UPGRADE_DEFS: Dictionary = {
	"armful_strap": {"name": "Leather Book Strap", "max": 4, "costs": [45, 140, 320, 680],
		"values_label": ["12 books", "20 books", "32 books", "48 books", "70 books"]},
	"book_cart": {"name": "Enchanted Book Cart", "max": 3, "costs": [75, 220, 520],
		"values_label": ["60 cart", "120 cart", "200 cart", "320 cart"]},
	"bookmark_magnet": {"name": "Silk Bookmark Charm", "max": 3, "costs": [60, 180, 420],
		"values_label": ["3 pull", "9 pull", "18 pull", "32 pull"]},
	"reading_lantern": {"name": "Moon-Moth Lantern", "max": 3, "costs": [50, 160, 380],
		"values_label": ["6s glow", "10s glow", "16s glow", "24s glow"]},
	"quell_chime": {"name": "Silver Owl Bell", "max": 3, "costs": [65, 195, 450],
		"values_label": ["Wild", "Gentle", "Calm", "Tame"]},
	"owl_assistants": {"name": "Owlet Assistants", "max": 3, "costs": [180, 480, 980],
		"values_label": ["0 owls", "1 owlet", "2 owlets", "3 owlets"]},
}
var prize_tickets: int = 0
var prize_sorted: int = 0
var prize_total: int = 9999
var prize_room_state: Dictionary = {}
var prize_upgrades: Dictionary = {
	"prize_vac": 0,      # how fast and wide the Prize Vac pulls
	"prize_sack": 0,     # how many prizes Alice can carry to the Sort-O-Tron
	"bundle_bags": 0,    # how many of one kind go up in a single toss
	"magnet_hoops": 0,   # aim assist toward the matching hoop
	"grippy_claw": 0,    # claw machine grip
	"tixe_helper": 0,    # TIX-E tosses bundles from the hopper on its own
}
const PRIZE_UPGRADE_DEFS: Dictionary = {
	"prize_vac": {"name": "Turbo Prize Vac", "max": 4, "costs": [50, 200, 600, 1500],
		"values_label": ["12 a second", "25 a second", "45 a second", "80 a second", "140 a second"]},
	"prize_sack": {"name": "Prize Sack", "max": 4, "costs": [60, 250, 700, 1800],
		"values_label": ["40 prizes", "100 prizes", "220 prizes", "480 prizes", "1000 prizes"]},
	"bundle_bags": {"name": "Bundle Bags", "max": 4, "costs": [80, 300, 900, 2400],
		"values_label": ["1 a toss", "up to 3", "up to 6", "up to 12", "up to 25"]},
	"magnet_hoops": {"name": "Magnet Hoops", "max": 3, "costs": [120, 450, 1200],
		"values_label": ["Off", "A nudge", "A pull", "A tractor beam"]},
	"grippy_claw": {"name": "Grippy Claw", "max": 3, "costs": [150, 500, 1300],
		"values_label": ["45% grip", "60% grip", "75% grip", "92% grip"]},
	"tixe_helper": {"name": "TIX-E Overtime", "max": 4, "costs": [400, 1200, 3000, 6000],
		"values_label": ["Off duty", "1 toss / 4s", "1 toss / 2s", "1 toss / 1s", "2 tosses / s"]},
}
var halloween_sorted: int = 0
var halloween_total: int = 10000
var halloween_sets_completed: int = 0
var potions_purified: int = 0
var potions_total: int = 1280
var potions_doses_poured: int = 0
var vessels_filled_count: int = 0
var purified_vial_shapes: Array[String] = []
var aquarium_sorted: int = 0
var aquarium_total: int = 50
var golden_candies_found: int = 0
var best_combo: int = 0
var shrink_potion_unlocked: bool = false

var fish_pellets: Dictionary = {} # fish_id -> count
var potion_upgrades: Dictionary = {
	"cigarettes": 0,      # Pack of Cigarettes on door table -> calms Evil Wizard!
	"pour_gloves": 0,     # Faster, smoother pour speed
	"crystal_sight": 0,   # Longer-range matching top-color shimmer highlight
	"alchemist_boots": 0, # Cozy library walk speed boost
	"steady_tray": 0,     # Longer pickup reach for fallen/shelf vials
	"crystal_bonus": 0,   # +20% / +40% / +60% Crystals per purified dump
}
var aquarium_upgrades: Dictionary = {
	"wide_net": 0,        # Wider fish net sweep radius
	"swim_fins": 0,       # Faster underwater swimming
	"net_basket": 0,      # Hold more fish in net at once (5 -> 10)
	"water_door": 0,      # A doorway in the front glass: walk straight into the big tank
}

const POTION_UPGRADE_DEFS: Dictionary = {
	"cigarettes": {
		"name": "Pack of Cigarettes",
		"desc": "Sits on the little table by the door — whenever the Evil Wizard visits, he smokes one & leaves peacefully!",
		"max": 1,
		"costs": [350],
		"values_label": ["None", "On Table ★"],
	},
	"pour_gloves": {
		"name": "Velvet Pouring Gloves",
		"desc": "Smoother, snappier pouring & hand-swap speed so sorting flows effortlessly.",
		"max": 3,
		"costs": [120, 280, 520],
		"values_label": ["1.0x", "1.25x", "1.50x", "1.75x"],
	},
	"crystal_sight": {
		"name": "Crystal Sight Monocle",
		"desc": "Extends the soft matching-color glow range across nearby library shelves.",
		"max": 3,
		"costs": [140, 320, 600],
		"values_label": ["6m", "9m", "12m", "15m"],
	},
	"alchemist_boots": {
		"name": "Alchemist's Cozy Boots",
		"desc": "Gentle movement speed boost for gliding down the potion aisles.",
		"max": 3,
		"costs": [130, 290, 540],
		"values_label": ["100%", "112%", "124%", "136%"],
	},
	"steady_tray": {
		"name": "Steady-Hand Reach",
		"desc": "Slightly extends reach when picking up shelf vials or tumbled floor vials.",
		"max": 3,
		"costs": [150, 340, 640],
		"values_label": ["4.5m", "5.1m", "5.7m", "6.3m"],
	},
	"crystal_bonus": {
		"name": "Crystal Distillation Charm",
		"desc": "Earn extra Crystals every time you dump purified potions into a Giant Vessel.",
		"max": 3,
		"costs": [180, 420, 780],
		"values_label": ["+0%", "+20%", "+40%", "+60%"],
	},
}

const AQUARIUM_UPGRADE_DEFS: Dictionary = {
	"wide_net": {
		"name": "Wide-Rim Butterfly Net",
		"desc": "Increases net capture radius underwater so darting fish are easier to scoop.",
		"max": 3,
		"costs": [60, 140, 260],
		"values_label": ["1.1m", "1.4m", "1.7m", "2.0m"],
	},
	"swim_fins": {
		"name": "Mermaid Glide Fins",
		"desc": "Swim smoothly and faster through the giant main aquarium tank.",
		"max": 3,
		"costs": [55, 130, 240],
		"values_label": ["100%", "118%", "136%", "155%"],
	},
	"net_basket": {
		"name": "Cozy Catch Basket",
		"desc": "Carry more caught fish at once before depositing them into exhibit tanks.",
		"max": 3,
		"costs": [75, 175, 320],
		"values_label": ["10 fish", "15 fish", "20 fish", "25 fish"],
	},
	"water_door": {
		"name": "Mermaid's Water Door",
		"desc": "Opens a doorway in the front glass so Alice can walk straight into the big tank from the gallery. The water stays put. Mermaid magic.",
		"max": 1,
		"costs": [25],
		"values_label": ["Closed", "Open"],
	},
}

var trinkets_collected: Array[String] = []
var unlocked_badges: Array[String] = []
var delivered_types: Array[int] = []
var hired_rat_indices: Array[int] = []
var rat_drop_spots: Dictionary = {} # str(rat_idx) -> [x, y, z]
var completed_rooms: Array[String] = []
var unlocked_outfits: Array[String] = ["pajamas", "casual_goth"]
var equipped_bedroom_outfit: String = "pajamas"
var kitty_puzzle_completed: bool = false
var discovered_underbed_secret: bool = false
var discovered_photos: Array[String] = []   # memory ids found (see MEMORY_DEFS)
var story_items: Array[String] = []         # STORY_ITEM_DEFS ids Alice is carrying
var story_flags: Dictionary = {}            # e.g. cabinet_open, book_shelved, garage_unlocked, helen_called
var garage_state: Dictionary = {}           # the garage room's saved layout and ideas
var guides_seen: Array[String] = []         # rooms whose how-to card has been shown (RoomGuide)

# Expanded tactile bedroom-sorting upgrades + 5 specialty high-tier Sugar Cube upgrades!
var upgrades: Dictionary = {
	"finger_pull": 0,      # Assorted finger hold capacity: 1 -> 8
	"hand_scoop": 0,       # Pure floor-pile cupped scoop: 6 -> 42
	"helper_rats": 0,      # Max Helper Rats: 0 -> 3
	"rat_speed": 0,        # Gourmet cheddar rat speed & base carry: 1x -> 3.1x
	"tidy_aura": 0,        # Cozy pile snap & scoop radius: 0.42m -> 1.05m
	"comfy_socks": 0,      # Cozy PJ agility: 100% -> 185%
	"rat_buckets": 0,      # Halloween pumpkin buckets for rats (up to 5 pcs lump-sum!)
	"lucky_shot": 0,       # 1% / 2% / 3% (max 3%!) instant auto-sort on candy pickup
	"selective_grab": 0,   # LMB same-type magnet grab (strictly <= half of scoop!)
	"pet_distraction": 0,  # Cat Tree (Mochi) & Stuffed Goose (Barnaby) auto-distraction
	"spider_helpers": 0,   # Jumping spiders string up hanging web bundles of up to 5 matching candies!
}

const UPGRADE_DEFS: Dictionary = {
	"finger_pull": {
		"name": "Assorted Finger Hold",
		"desc": "Hold more assorted candies in your fingertips at once (1 → 8 pcs) & hold LMB to grab!",
		"max": 6,
		"costs": [45, 130, 300, 620, 1150, 1950],
		"values_label": ["1 pc", "2 pcs", "3 pcs", "4 pcs", "5 pcs", "6 pcs", "8 pcs"],
	},
	"hand_scoop": {
		"name": "Cupped-Hand Pile Scoop",
		"desc": "Scoop huge pure same-type floor piles into your cupped hands in a single sweep!",
		"max": 6,
		"costs": [90, 210, 390, 650, 1100, 1800],
		"values_label": ["6 pcs", "10 pcs", "14 pcs", "18 pcs", "24 pcs", "32 pcs", "42 pcs"],
	},
	"helper_rats": {
		"name": "Helper Rat Crew",
		"desc": "Unlock another Helper Rat slot (1 → 2 → 3), then pat a rat [E] to recruit them!",
		"max": 3,
		"costs": [80, 220, 480],
		"values_label": ["0 Rats", "1 Rat", "2 Rats", "3 Rats"],
	},
	"rat_speed": {
		"name": "Cheese-Powered Rats",
		"desc": "Gourmet cheddar boosts Helper Rat scurry speed & base carry up to 3.1x!",
		"max": 5,
		"costs": [120, 300, 620, 1050, 1650],
		"values_label": ["1.0x", "1.35x", "1.75x", "2.15x", "2.60x", "3.10x"],
	},
	"tidy_aura": {
		"name": "Cozy Pile Snap",
		"desc": "Dropped candies tuck tightly into nearby matching piles with a wider scoop zone!",
		"max": 5,
		"costs": [90, 230, 500, 920, 1500],
		"values_label": ["0.42m", "0.52m", "0.62m", "0.74m", "0.88m", "1.05m"],
	},
	"comfy_socks": {
		"name": "Comfy PJ Agility",
		"desc": "Zip effortlessly around the room between candy piles, shelves, and the window!",
		"max": 5,
		"costs": [85, 210, 460, 840, 1380],
		"values_label": ["100%", "116%", "132%", "148%", "166%", "185%"],
	},
	"rat_buckets": {
		"name": "Rat Pumpkin Buckets",
		"desc": "Equips your Helper Rats with tiny Halloween buckets to scoop up to 5 candies & dump them fast!",
		"max": 2,
		"costs": [1100, 2200],
		"values_label": ["None", "3 pc Bucket", "5 pc Bucket"],
	},
	"lucky_shot": {
		"name": "Lucky Shot Charm",
		"desc": "Rare chance (max 3%!) that grabbing a candy instantly zips & sorts it straight into its jar!",
		"max": 3,
		"costs": [650, 1450, 2600],
		"values_label": ["0%", "1% Chance", "2% Chance", "3% Max"],
	},
	"selective_grab": {
		"name": "Selective Magnet Grab",
		"desc": "LMB pulls nearby candies of the SAME type without aiming directly (capped at ½ Scoop size)!",
		"max": 3,
		"costs": [950, 1950, 3400],
		"values_label": ["Off", "Up to 4", "Up to 8", "Up to ½ Scoop"],
	},
	"pet_distraction": {
		"name": "Cat Tree & Stuffed Goose",
		"desc": "Adds a goth Cat Tree for Mochi & plush Goose for Barnaby — pets play there instead of making a mess!",
		"max": 1,
		"costs": [1600],
		"values_label": ["None", "Placed ★"],
	},
	"spider_helpers": {
		"name": "Web-Sorting Spiders",
		"desc": "Jumping spiders web down & hang neat ceiling bundles of up to 5 matching candies to easily scoop!",
		"max": 3,
		"costs": [1250, 2400, 3900],
		"values_label": ["Idle", "3 pc Webs", "4 pc Webs", "5 pc Webs"],
	},
}

# Cozy Settings
var pet_chaos_enabled: bool = true
var pixel_camera_enabled: bool = true
var pixel_size: float = 2.0
var mouse_sensitivity: float = 0.0028
var desktop_read: Array = []
var desktop_replies: Dictionary = {}
var mix_levels := {"Music":1., "Effects":1., "Ambience":1.}
var master_volume: float = 0.85
var bgm_enabled: bool = true
# Color-vision accessibility (see ColorVision.gd): type id and correction strength (0.0 - 2.0)
var colorblind_mode: String = "off"
var colorblind_strength: float = 1.0
# "high" / "medium" / "low" (see GraphicsQuality.gd)
var graphics_quality: String = "high"
# The content note at launch; once ticked "don't show again" it stays off.
var content_note_hidden: bool = false

# Saved room state (jar assignments, counts, sealed/delivered states)
var saved_room_state: Dictionary = {}
# Saved Aquarium Gallery state (exhibit claims/counts + net basket) & Potion Library state (vessels + every vial)
var aquarium_room_state: Dictionary = {}
var potion_room_state: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_input_actions()
	CuteUI.apply_custom_cursors()
	halloween_total = CandyCatalog.get_total_candy_count()
	load_game()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
				CuteUI.set_cursor_pressed(mb.pressed)
			else:
				CuteUI.set_cursor_pressed(false)


func _register_input_actions() -> void:
	var key_bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"crouch": [KEY_C, KEY_CTRL],
		"interact": [KEY_E],
		"scoop_pile": [KEY_R],
		"drop_candy": [KEY_F],
		"radar_ping": [KEY_Q],
		"toggle_binder": [KEY_TAB],
		"toggle_shop": [KEY_T],
		"drink_shrink_potion": [KEY_1],
	}
	for action_name in key_bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for keycode in key_bindings[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			if not InputMap.action_has_event(action_name, ev):
				InputMap.action_add_event(action_name, ev)

	var mouse_bindings := {
		"primary_action": MOUSE_BUTTON_LEFT,
		"secondary_action": MOUSE_BUTTON_RIGHT,
	}
	for action_name in mouse_bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var mev := InputEventMouseButton.new()
		mev.button_index = mouse_bindings[action_name]
		if not InputMap.action_has_event(action_name, mev):
			InputMap.action_add_event(action_name, mev)


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	sugar_coins += amount
	coins_changed.emit(sugar_coins)


func collect_trinket(trinket_id: String) -> bool:
	if trinket_id == "" or trinkets_collected.has(trinket_id):
		return false
	trinkets_collected.append(trinket_id)
	trinkets_changed.emit()
	save_game()
	return true


func has_trinket(trinket_id: String) -> bool:
	return trinkets_collected.has(trinket_id)


func mark_jar_delivered(type_idx: int) -> void:
	if not delivered_types.has(type_idx):
		delivered_types.append(type_idx)
		save_game()


func can_buy_upgrade(key: String) -> bool:
	if not UPGRADE_DEFS.has(key):
		return false
	var lvl: int = upgrades.get(key, 0)
	var def: Dictionary = UPGRADE_DEFS[key]
	if lvl >= int(def["max"]):
		return false
	return sugar_coins >= int(def["costs"][lvl])


func get_upgrade_cost(key: String) -> int:
	if not UPGRADE_DEFS.has(key):
		return -1
	var lvl: int = upgrades.get(key, 0)
	var def: Dictionary = UPGRADE_DEFS[key]
	if lvl >= int(def["max"]):
		return -1
	return int(def["costs"][lvl])


func buy_upgrade(key: String) -> bool:
	if not can_buy_upgrade(key):
		return false
	var cost := get_upgrade_cost(key)
	sugar_coins -= cost
	upgrades[key] = int(upgrades.get(key, 0)) + 1
	coins_changed.emit(sugar_coins)
	upgrades_changed.emit()
	save_game()
	return true


# ---------------- Tactile Progression Getters ----------------

func get_finger_pull_limit() -> int:
	var limits := [1, 2, 3, 4, 5, 6, 8]
	return limits[clampi(int(upgrades.get("finger_pull", 0)), 0, limits.size() - 1)]


func get_hand_scoop_capacity() -> int:
	var caps := [6, 10, 14, 18, 24, 32, 42]
	return caps[clampi(int(upgrades.get("hand_scoop", 0)), 0, caps.size() - 1)]


var golden_rush_timer: float = 0.0


func activate_golden_sugar_rush(duration: float = 45.0) -> void:
	golden_rush_timer = maxf(golden_rush_timer, duration)


func is_golden_rush_active() -> bool:
	return golden_rush_timer > 0.0


func get_sugar_cube_mult() -> int:
	return 2 if golden_rush_timer > 0.0 else 1


func get_helper_rat_count() -> int:
	return clampi(int(upgrades.get("helper_rats", 0)), 0, 3)


func get_rat_speed_mult() -> float:
	var mults := [1.0, 1.35, 1.75, 2.15, 2.60, 3.10]
	var base: float = mults[clampi(int(upgrades.get("rat_speed", 0)), 0, mults.size() - 1)]
	var bucket_boost := 1.18 if has_rat_buckets() else 1.0
	return base * bucket_boost * (2.0 if golden_rush_timer > 0.0 else 1.0)


func has_rat_buckets() -> bool:
	return int(upgrades.get("rat_buckets", 0)) >= 1


func get_rat_bucket_capacity() -> int:
	var caps := [0, 3, 5]
	return caps[clampi(int(upgrades.get("rat_buckets", 0)), 0, caps.size() - 1)]


func get_rat_carry_capacity() -> int:
	var speed_caps := [1, 1, 2, 2, 3, 3]
	var base_cap: int = speed_caps[clampi(int(upgrades.get("rat_speed", 0)), 0, speed_caps.size() - 1)]
	return maxi(base_cap, get_rat_bucket_capacity())


func get_lucky_shot_chance() -> float:
	"""Strictly capped at 3% maximum (0.03) so lucky instant-sorts always feel rare & thrilling!"""
	var chances := [0.0, 0.01, 0.02, 0.03]
	return minf(0.03, chances[clampi(int(upgrades.get("lucky_shot", 0)), 0, chances.size() - 1)])


func get_selective_grab_limit() -> int:
	"""Max same-type candies pulled via Selective Magnet Grab — STRICTLY capped at half of Scoop capacity!"""
	var lvl := clampi(int(upgrades.get("selective_grab", 0)), 0, 3)
	if lvl <= 0:
		return 0
	var half_scoop := maxi(1, int(floor(float(get_hand_scoop_capacity()) * 0.5)))
	var tier_caps := [0, 4, 8, half_scoop]
	return mini(tier_caps[lvl], half_scoop)


func get_selective_grab_radius() -> float:
	var radii := [0.0, 0.55, 0.80, 1.05]
	return radii[clampi(int(upgrades.get("selective_grab", 0)), 0, radii.size() - 1)]


func has_pet_distraction() -> bool:
	return int(upgrades.get("pet_distraction", 0)) >= 1


func get_spider_bundle_size() -> int:
	var sizes := [0, 3, 4, 5]
	return sizes[clampi(int(upgrades.get("spider_helpers", 0)), 0, sizes.size() - 1)]


func get_pile_radius() -> float:
	var radii := [0.42, 0.52, 0.62, 0.74, 0.88, 1.05]
	return radii[clampi(int(upgrades.get("tidy_aura", 0)), 0, radii.size() - 1)]


func get_walk_speed_mult() -> float:
	var mults := [1.0, 1.16, 1.32, 1.48, 1.66, 1.85]
	var base: float = mults[clampi(int(upgrades.get("comfy_socks", 0)), 0, mults.size() - 1)]
	return base * (1.35 if golden_rush_timer > 0.0 else 1.0)


# Compatibility helpers used by auxiliary systems
func get_bucket_capacity() -> int:
	return get_hand_scoop_capacity()


func get_radar_duration() -> float:
	return 10.0


func get_pet_treat_bonus() -> int:
	return 150


func update_settings(
	p_pet_chaos: bool,
	p_pixel_cam: bool,
	p_pixel_size: float,
	p_sens: float,
	p_vol: float,
	p_bgm: bool
) -> void:
	pet_chaos_enabled = true
	pixel_camera_enabled = p_pixel_cam
	pixel_size = p_pixel_size
	mouse_sensitivity = p_sens
	master_volume = p_vol
	bgm_enabled = p_bgm
	settings_changed.emit()
	save_game()


func set_graphics_quality(level: String) -> void:
	graphics_quality = level if level in ["low", "medium", "high"] else "high"
	settings_changed.emit()
	save_game()


func set_content_note_hidden(hidden: bool) -> void:
	content_note_hidden = hidden
	save_game()


func set_color_vision(mode: String, strength: float) -> void:
	colorblind_mode = mode
	colorblind_strength = clampf(strength, 0.0, 2.0)
	settings_changed.emit()
	save_game()


func register_hired_rat_index(rat_idx: int) -> void:
	if rat_idx < 0 or hired_rat_indices.has(rat_idx):
		return
	if hired_rat_indices.size() >= get_helper_rat_count():
		return
	hired_rat_indices.append(rat_idx)
	save_game()


func add_moon_drops(amount: int) -> void:
	if amount <= 0:
		return
	moon_drops += amount
	moon_drops_changed.emit(moon_drops)


func is_outfit_unlocked(outfit_id: String) -> bool:
	return unlocked_outfits.has(outfit_id)


func equip_bedroom_outfit(outfit_id: String) -> bool:
	if not OUTFIT_DEFS.has(outfit_id) or not is_outfit_unlocked(outfit_id):
		return false
	equipped_bedroom_outfit = outfit_id
	outfit_changed.emit(outfit_id)
	save_game()
	return true


func complete_room(room_id: String) -> String:
	if not completed_rooms.has(room_id):
		completed_rooms.append(room_id)
	var unlocked_name := ""
	for oid in OUTFIT_DEFS.keys():
		var def: Dictionary = OUTFIT_DEFS[oid]
		if str(def.get("room_req", "")) == room_id and not unlocked_outfits.has(oid):
			unlocked_outfits.append(oid)
			unlocked_name = str(def.get("name", oid))
	if room_id == "halloween":
		unlock_badge("halloween_complete")
	elif room_id == "button_tin":
		unlock_badge("button_complete")
	elif room_id == "arcade_vault":
		unlock_badge("prize_complete")
	elif room_id == "cozy_bookshop":
		unlock_badge("bookshop_complete")
	elif room_id == "potion_pantry":
		unlock_badge("potion_complete")
		if not shrink_potion_unlocked:
			shrink_potion_unlocked = true
			shrink_potion_unlocked_changed.emit(true)
	save_game()
	return unlocked_name


func add_potion_crystals(amount: int) -> void:
	potion_crystals = maxi(0, potion_crystals + amount)
	potion_crystals_changed.emit(potion_crystals)


func get_potion_upgrade_cost(key: String) -> int:
	if not POTION_UPGRADE_DEFS.has(key):
		return -1
	var def: Dictionary = POTION_UPGRADE_DEFS[key]
	var lvl: int = int(potion_upgrades.get(key, 0))
	if lvl >= int(def["max"]):
		return -1
	return int((def["costs"] as Array)[lvl])


func buy_potion_upgrade(key: String) -> bool:
	var cost := get_potion_upgrade_cost(key)
	if cost < 0 or potion_crystals < cost:
		return false
	potion_crystals -= cost
	potion_upgrades[key] = int(potion_upgrades.get(key, 0)) + 1
	potion_crystals_changed.emit(potion_crystals)
	upgrades_changed.emit()
	save_game()
	return true


func has_wizard_cigarettes() -> bool:
	return int(potion_upgrades.get("cigarettes", 0)) > 0


func get_potion_pour_speed_mult() -> float:
	return 1.0 + float(int(potion_upgrades.get("pour_gloves", 0))) * 0.25


func get_potion_sight_range() -> float:
	return 6.0 + float(int(potion_upgrades.get("crystal_sight", 0))) * 3.0


func get_potion_walk_mult() -> float:
	return 1.0 + float(int(potion_upgrades.get("alchemist_boots", 0))) * 0.12


func get_potion_reach() -> float:
	return 4.5 + float(int(potion_upgrades.get("steady_tray", 0))) * 0.6


func get_potion_crystal_mult() -> float:
	return 1.0 + float(int(potion_upgrades.get("crystal_bonus", 0))) * 0.20


func add_thimbles(amount: int) -> void:
	button_thimbles = maxi(0, button_thimbles + amount)
	thimbles_changed.emit(button_thimbles)


func get_button_upgrade_cost(key: String) -> int:
	if not BUTTON_UPGRADE_DEFS.has(key):
		return -1
	var def: Dictionary = BUTTON_UPGRADE_DEFS[key]
	var lvl: int = int(button_upgrades.get(key, 0))
	if lvl >= int(def["max"]):
		return -1
	return int((def["costs"] as Array)[lvl])


func buy_button_upgrade(key: String) -> bool:
	var cost := get_button_upgrade_cost(key)
	if cost < 0 or button_thimbles < cost:
		return false
	button_thimbles -= cost
	button_upgrades[key] = int(button_upgrades.get(key, 0)) + 1
	thimbles_changed.emit(button_thimbles)
	upgrades_changed.emit()
	save_game()
	return true


func _button_lvl(key: String) -> int:
	return int(button_upgrades.get(key, 0))


func get_button_pull_count() -> int:
	return [2, 5, 10, 18, 30][clampi(_button_lvl("nimble_fingers"), 0, 4)]


func get_button_pull_radius() -> float:
	return 0.45 + 0.1 * _button_lvl("nimble_fingers")


func get_button_hand_capacity() -> int:
	return [60, 120, 250, 500, 1000][clampi(_button_lvl("apron_pocket"), 0, 4)]


func get_button_scoop_cap() -> int:
	return [12, 30, 60, 120, 200][clampi(_button_lvl("teacup_scoop"), 0, 4)]


func get_button_scoop_radius() -> float:
	return 0.42 + 0.09 * _button_lvl("teacup_scoop")


func get_button_spectacles_time() -> float:
	return [4.0, 8.0, 14.0, 22.0][clampi(_button_lvl("spectacles"), 0, 3)]


func get_button_rabbit_interval() -> float:
	return [0.0, 3.0, 1.5, 0.7, 0.3][clampi(_button_lvl("pocket_watch"), 0, 4)]


func add_bookmarks(amount: int) -> void:
	book_bookmarks = maxi(0, book_bookmarks + amount)
	bookmarks_changed.emit(book_bookmarks)


func get_bookshop_upgrade_cost(key: String) -> int:
	if not BOOKSHOP_UPGRADE_DEFS.has(key):
		return -1
	var def: Dictionary = BOOKSHOP_UPGRADE_DEFS[key]
	var lvl: int = int(bookshop_upgrades.get(key, 0))
	if lvl >= int(def["max"]):
		return -1
	return int((def["costs"] as Array)[lvl])


func buy_bookshop_upgrade(key: String) -> bool:
	var cost := get_bookshop_upgrade_cost(key)
	if cost < 0 or book_bookmarks < cost:
		return false
	book_bookmarks -= cost
	bookshop_upgrades[key] = int(bookshop_upgrades.get(key, 0)) + 1
	bookmarks_changed.emit(book_bookmarks)
	upgrades_changed.emit()
	save_game()
	return true


func _book_lvl(key: String) -> int:
	return int(bookshop_upgrades.get(key, 0))


func get_book_hand_capacity() -> int:
	return [12, 20, 32, 48, 70][clampi(_book_lvl("armful_strap"), 0, 4)]


func get_book_cart_capacity() -> int:
	return [60, 120, 200, 320][clampi(_book_lvl("book_cart"), 0, 3)]


func get_book_pull_count() -> int:
	return [3, 9, 18, 32][clampi(_book_lvl("bookmark_magnet"), 0, 3)]


func get_book_pull_radius() -> float:
	return 0.75 + 0.38 * _book_lvl("bookmark_magnet")


func get_book_lantern_duration() -> float:
	return [6.0, 10.0, 16.0, 24.0][clampi(_book_lvl("reading_lantern"), 0, 3)]


func get_book_quell_level() -> int:
	return clampi(_book_lvl("quell_chime"), 0, 3)


func get_book_owl_count() -> int:
	return clampi(_book_lvl("owl_assistants"), 0, 3)


func add_tickets(amount: int) -> void:
	prize_tickets = maxi(0, prize_tickets + amount)
	tickets_changed.emit(prize_tickets)


func get_prize_upgrade_cost(key: String) -> int:
	if not PRIZE_UPGRADE_DEFS.has(key):
		return -1
	var def: Dictionary = PRIZE_UPGRADE_DEFS[key]
	var lvl: int = int(prize_upgrades.get(key, 0))
	if lvl >= int(def["max"]):
		return -1
	return int((def["costs"] as Array)[lvl])


func buy_prize_upgrade(key: String) -> bool:
	var cost := get_prize_upgrade_cost(key)
	if cost < 0 or prize_tickets < cost:
		return false
	prize_tickets -= cost
	prize_upgrades[key] = int(prize_upgrades.get(key, 0)) + 1
	tickets_changed.emit(prize_tickets)
	upgrades_changed.emit()
	save_game()
	return true


func _prize_lvl(key: String) -> int:
	return int(prize_upgrades.get(key, 0))


func get_prize_vac_rate() -> float:
	return [12.0, 25.0, 45.0, 80.0, 140.0][clampi(_prize_lvl("prize_vac"), 0, 4)]


func get_prize_vac_radius() -> float:
	return 0.6 + 0.18 * _prize_lvl("prize_vac")


func get_prize_sack_capacity() -> int:
	return [40, 100, 220, 480, 1000][clampi(_prize_lvl("prize_sack"), 0, 4)]


func get_prize_bundle_size() -> int:
	return [1, 3, 6, 12, 25][clampi(_prize_lvl("bundle_bags"), 0, 4)]


func get_prize_magnet() -> float:
	return [0.0, 0.25, 0.45, 0.75][clampi(_prize_lvl("magnet_hoops"), 0, 3)]


func get_prize_claw_grip() -> float:
	return [0.45, 0.6, 0.75, 0.92][clampi(_prize_lvl("grippy_claw"), 0, 3)]


func get_prize_tixe_interval() -> float:
	return [0.0, 4.0, 2.0, 1.0, 0.5][clampi(_prize_lvl("tixe_helper"), 0, 4)]


func get_prize_fever_time() -> float:
	return 8.0


func add_doubloons(amount: int) -> void:
	aquarium_doubloons = maxi(0, aquarium_doubloons + amount)
	doubloons_changed.emit(aquarium_doubloons)


func has_aquarium_water_door() -> bool:
	return int(aquarium_upgrades.get("water_door", 0)) > 0


func get_aquarium_upgrade_cost(key: String) -> int:
	if not AQUARIUM_UPGRADE_DEFS.has(key):
		return -1
	var def: Dictionary = AQUARIUM_UPGRADE_DEFS[key]
	var lvl: int = int(aquarium_upgrades.get(key, 0))
	if lvl >= int(def["max"]):
		return -1
	return int((def["costs"] as Array)[lvl])


func buy_aquarium_upgrade(key: String) -> bool:
	var cost := get_aquarium_upgrade_cost(key)
	if cost < 0 or aquarium_doubloons < cost:
		return false
	aquarium_doubloons -= cost
	aquarium_upgrades[key] = int(aquarium_upgrades.get(key, 0)) + 1
	doubloons_changed.emit(aquarium_doubloons)
	upgrades_changed.emit()
	save_game()
	return true


func buy_fish_pellet(fish_id: String, cost: int, pack_size: int = 3) -> bool:
	if aquarium_doubloons < cost:
		return false
	aquarium_doubloons -= cost
	fish_pellets[fish_id] = int(fish_pellets.get(fish_id, 0)) + pack_size
	doubloons_changed.emit(aquarium_doubloons)
	upgrades_changed.emit()
	save_game()
	return true


func consume_fish_pellet(fish_id: String) -> bool:
	var cur: int = int(fish_pellets.get(fish_id, 0))
	if cur <= 0:
		return false
	fish_pellets[fish_id] = cur - 1
	upgrades_changed.emit()
	return true


func get_pellet_count(fish_id: String) -> int:
	return int(fish_pellets.get(fish_id, 0))


func get_aquarium_net_radius() -> float:
	return 1.1 + float(int(aquarium_upgrades.get("wide_net", 0))) * 0.30


func get_aquarium_swim_mult() -> float:
	return 1.0 + float(int(aquarium_upgrades.get("swim_fins", 0))) * 0.18


func get_aquarium_basket_cap() -> int:
	return 10 + int(aquarium_upgrades.get("net_basket", 0)) * 5


func is_room_completed(room_id: String) -> bool:
	return completed_rooms.has(room_id)


func mark_kitty_puzzle_completed() -> void:
	if not kitty_puzzle_completed:
		kitty_puzzle_completed = true
		unlock_badge("kitty_puzzler")
		save_game()


func mark_underbed_secret_found() -> void:
	var changed := false
	if not discovered_underbed_secret:
		discovered_underbed_secret = true
		changed = true
	if record_photo_discovered("underbed_polaroid"):
		changed = true
	unlock_badge("under_the_bed")
	if changed:
		save_game()


func record_photo_discovered(photo_id: String) -> bool:
	return record_memory(photo_id)


## Logs a memory as found. Returns false if it was already found. When the last one is found,
## Helen's call becomes due (Main plays it; it waits through a quit and reload if need be).
func record_memory(memory_id: String) -> bool:
	if memory_id == "" or not MEMORY_DEFS.has(memory_id):
		return false
	if discovered_photos.has(memory_id):
		return false
	discovered_photos.append(memory_id)
	if memory_id == "underbed_polaroid":
		discovered_underbed_secret = true
		unlock_badge("under_the_bed")
	elif memory_id == "halloween_window_polaroid":
		unlock_badge("window_watcher")
	if all_memories_collected() and not story_flag("helen_called"):
		story_flags["helen_call_due"] = true
	badges_changed.emit()
	memory_found.emit(memory_id)
	story_changed.emit()
	save_game()
	if bool(story_flags.get("helen_call_due", false)) and not story_flag("helen_called"):
		all_memories_found.emit()
	return true


func memories_found_count() -> int:
	var n := 0
	for id in MEMORY_DEFS:
		if discovered_photos.has(id):
			n += 1
	return n


func memories_total() -> int:
	return MEMORY_DEFS.size()


## The unlock check for Mom's House: every memory found and Helen has called.
func all_memories_collected() -> bool:
	return memories_found_count() >= memories_total()


func is_moms_house_unlocked() -> bool:
	return all_memories_collected() and story_flag("helen_called")


func helen_call_due() -> bool:
	return bool(story_flags.get("helen_call_due", false)) and not story_flag("helen_called")


func story_flag(flag: String) -> bool:
	return bool(story_flags.get(flag, false))


func set_story_flag(flag: String, value := true) -> void:
	if story_flag(flag) == value:
		return
	story_flags[flag] = value
	story_changed.emit()
	save_game()


func has_story_item(item_id: String) -> bool:
	return story_items.has(item_id)


func give_story_item(item_id: String) -> void:
	if not story_items.has(item_id):
		story_items.append(item_id)
		story_changed.emit()
		save_game()


func take_story_item(item_id: String) -> void:
	if story_items.has(item_id):
		story_items.erase(item_id)
		story_changed.emit()
		save_game()


func has_discovered_photo(photo_id: String) -> bool:
	return discovered_photos.has(photo_id)


func has_badge(badge_id: String) -> bool:
	return unlocked_badges.has(badge_id)


func get_badge_def(badge_id: String) -> Dictionary:
	for b in BADGE_DEFS:
		if str(b.get("id", "")) == badge_id:
			return b
	return {}


func unlock_badge(badge_id: String) -> bool:
	if badge_id == "" or unlocked_badges.has(badge_id):
		return false
	var def := get_badge_def(badge_id)
	if def.is_empty():
		return false
	unlocked_badges.append(badge_id)
	badges_changed.emit()
	badge_unlocked.emit(def)
	save_game()
	return true


func check_progress_badges() -> void:
	if halloween_sorted >= 1:
		unlock_badge("first_candy")
	if halloween_sorted >= 500:
		unlock_badge("candy_500")
	if delivered_types.size() >= 1:
		unlock_badge("first_jar")
	if golden_candies_found >= 1:
		unlock_badge("golden_ticket")
	if hired_rat_indices.size() >= 1:
		unlock_badge("rat_whisperer")
	if hired_rat_indices.size() >= 3:
		unlock_badge("squeak_squad")
	if trinkets_collected.size() >= 9:
		unlock_badge("trinket_collector")
	if completed_rooms.has("halloween"):
		unlock_badge("halloween_complete")
	if potions_purified >= 1:
		unlock_badge("first_potion")
	if vessels_filled_count >= 1:
		unlock_badge("first_vessel")
	if purified_vial_shapes.size() >= 5:
		unlock_badge("five_flasks")
	if completed_rooms.has("potion_pantry"):
		unlock_badge("potion_complete")
	if button_sorted >= 1:
		unlock_badge("first_button")
	if completed_rooms.has("button_tin"):
		unlock_badge("button_complete")
	if prize_sorted >= 1:
		unlock_badge("first_prize")
	if completed_rooms.has("arcade_vault"):
		unlock_badge("prize_complete")
	if book_sorted >= 1:
		unlock_badge("first_book")
	if book_flying_caught >= 1:
		unlock_badge("flying_tome")
	if completed_rooms.has("cozy_bookshop"):
		unlock_badge("bookshop_complete")
	if kitty_puzzle_completed:
		unlock_badge("kitty_puzzler")
	if discovered_underbed_secret or discovered_photos.has("underbed_polaroid"):
		unlock_badge("under_the_bed")
	if discovered_photos.has("halloween_window_polaroid"):
		unlock_badge("window_watcher")


func record_potion_shape_purified(shape_id: String) -> void:
	if shape_id != "" and not purified_vial_shapes.has(shape_id):
		purified_vial_shapes.append(shape_id)
	unlock_badge("first_potion")
	if purified_vial_shapes.size() >= 5:
		unlock_badge("five_flasks")
	save_game()


func set_rat_drop_spot(rat_idx: int, pos: Vector3) -> void:
	rat_drop_spots[str(rat_idx)] = [pos.x, pos.y, pos.z]
	save_game()


func clear_rat_drop_spot(rat_idx: int) -> void:
	rat_drop_spots.erase(str(rat_idx))
	save_game()


func get_rat_drop_spot(rat_idx: int) -> Variant:
	var key := str(rat_idx)
	if rat_drop_spots.has(key):
		var arr = rat_drop_spots[key]
		if typeof(arr) == TYPE_ARRAY and arr.size() >= 3:
			return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return null


func save_game() -> void:
	var data := {
		"desktop_read": desktop_read,
		"desktop_replies": desktop_replies,
		"sugar_coins": sugar_coins,
		"moon_drops": moon_drops,
		"potion_crystals": potion_crystals,
		"aquarium_doubloons": aquarium_doubloons,
		"button_thimbles": button_thimbles,
		"button_sorted": button_sorted,
		"button_upgrades": button_upgrades,
		"button_room_state": button_room_state,
		"prize_tickets": prize_tickets,
		"prize_sorted": prize_sorted,
		"prize_upgrades": prize_upgrades,
		"prize_room_state": prize_room_state,
		"book_bookmarks": book_bookmarks,
		"book_sorted": book_sorted,
		"book_flying_caught": book_flying_caught,
		"bookshop_upgrades": bookshop_upgrades,
		"bookshop_room_state": bookshop_room_state,
		"halloween_sorted": halloween_sorted,
		"halloween_sets_completed": halloween_sets_completed,
		"potions_purified": potions_purified,
		"potions_doses_poured": potions_doses_poured,
		"vessels_filled_count": vessels_filled_count,
		"purified_vial_shapes": purified_vial_shapes,
		"aquarium_sorted": aquarium_sorted,
		"golden_candies_found": golden_candies_found,
		"best_combo": best_combo,
		"shrink_potion_unlocked": shrink_potion_unlocked,
		"fish_pellets": fish_pellets,
		"potion_upgrades": potion_upgrades,
		"aquarium_upgrades": aquarium_upgrades,
		"trinkets_collected": trinkets_collected,
		"unlocked_badges": unlocked_badges,
		"delivered_types": delivered_types,
		"hired_rat_indices": hired_rat_indices,
		"rat_drop_spots": rat_drop_spots,
		"completed_rooms": completed_rooms,
		"unlocked_outfits": unlocked_outfits,
		"equipped_bedroom_outfit": equipped_bedroom_outfit,
		"kitty_puzzle_completed": kitty_puzzle_completed,
		"discovered_underbed_secret": discovered_underbed_secret,
		"discovered_photos": discovered_photos,
		"story_items": story_items,
		"story_flags": story_flags,
		"garage_state": garage_state,
		"guides_seen": guides_seen,
		"upgrades": upgrades,
		"settings": {
			"pet_chaos_enabled": pet_chaos_enabled,
			"pixel_camera_enabled": pixel_camera_enabled,
			"pixel_size": pixel_size,
			"mouse_sensitivity": mouse_sensitivity,
			"mix_levels": mix_levels,
			"master_volume": master_volume,
			"bgm_enabled": bgm_enabled,
			"colorblind_mode": colorblind_mode,
			"colorblind_strength": colorblind_strength,
			"graphics_quality": graphics_quality,
			"content_note_hidden": content_note_hidden,
		},
		"room_state": saved_room_state,
		"aquarium_room_state": aquarium_room_state,
		"potion_room_state": potion_room_state,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	desktop_read = parsed.get("desktop_read", [])
	desktop_replies = parsed.get("desktop_replies", {})
	sugar_coins = int(parsed.get("sugar_coins", 0))
	moon_drops = int(parsed.get("moon_drops", 0))
	potion_crystals = int(parsed.get("potion_crystals", 0))
	aquarium_doubloons = int(parsed.get("aquarium_doubloons", 0))
	halloween_sorted = int(parsed.get("halloween_sorted", 0))
	halloween_sets_completed = int(parsed.get("halloween_sets_completed", 0))
	potions_purified = int(parsed.get("potions_purified", 0))
	potions_doses_poured = int(parsed.get("potions_doses_poured", 0))
	vessels_filled_count = int(parsed.get("vessels_filled_count", 0))
	aquarium_sorted = int(parsed.get("aquarium_sorted", 0))
	shrink_potion_unlocked = bool(parsed.get("shrink_potion_unlocked", false))
	var fp = parsed.get("fish_pellets", {})
	fish_pellets = fp if typeof(fp) == TYPE_DICTIONARY else {}
	var pu = parsed.get("potion_upgrades", {})
	if typeof(pu) == TYPE_DICTIONARY:
		for k in potion_upgrades.keys():
			potion_upgrades[k] = clampi(int(pu.get(k, 0)), 0, int(POTION_UPGRADE_DEFS[k]["max"]))
	var au = parsed.get("aquarium_upgrades", {})
	if typeof(au) == TYPE_DICTIONARY:
		for k in aquarium_upgrades.keys():
			aquarium_upgrades[k] = clampi(int(au.get(k, 0)), 0, int(AQUARIUM_UPGRADE_DEFS[k]["max"]))
	purified_vial_shapes.clear()
	var pvs = parsed.get("purified_vial_shapes", [])
	if typeof(pvs) == TYPE_ARRAY:
		for s in pvs:
			purified_vial_shapes.append(str(s))
	golden_candies_found = int(parsed.get("golden_candies_found", 0))
	best_combo = int(parsed.get("best_combo", 0))
	trinkets_collected.clear()
	var tc = parsed.get("trinkets_collected", [])
	if typeof(tc) == TYPE_ARRAY:
		for item in tc:
			trinkets_collected.append(str(item))
	unlocked_badges.clear()
	var ub = parsed.get("unlocked_badges", [])
	if typeof(ub) == TYPE_ARRAY:
		for item in ub:
			unlocked_badges.append(str(item))
	delivered_types.clear()
	var dt = parsed.get("delivered_types", [])
	if typeof(dt) == TYPE_ARRAY:
		for item in dt:
			delivered_types.append(int(item))
	completed_rooms.clear()
	var cr = parsed.get("completed_rooms", [])
	if typeof(cr) == TYPE_ARRAY:
		for item in cr:
			completed_rooms.append(str(item))
	if completed_rooms.has("potion_pantry"):
		shrink_potion_unlocked = true
	unlocked_outfits = ["pajamas", "casual_goth"]
	var uo = parsed.get("unlocked_outfits", [])
	if typeof(uo) == TYPE_ARRAY:
		for item in uo:
			var oid := str(item)
			if OUTFIT_DEFS.has(oid) and not unlocked_outfits.has(oid):
				unlocked_outfits.append(oid)
	var eq := str(parsed.get("equipped_bedroom_outfit", "pajamas"))
	equipped_bedroom_outfit = eq if is_outfit_unlocked(eq) else "pajamas"
	kitty_puzzle_completed = bool(parsed.get("kitty_puzzle_completed", false))
	discovered_underbed_secret = bool(parsed.get("discovered_underbed_secret", false))
	discovered_photos.clear()
	var dp = parsed.get("discovered_photos", [])
	if typeof(dp) == TYPE_ARRAY:
		for item in dp:
			var pid := str(item)
			if HIDDEN_PHOTO_DEFS.has(pid) and not discovered_photos.has(pid):
				discovered_photos.append(pid)
	if discovered_underbed_secret and not discovered_photos.has("underbed_polaroid"):
		discovered_photos.append("underbed_polaroid")
	story_items.clear()
	var si = parsed.get("story_items", [])
	if typeof(si) == TYPE_ARRAY:
		for item in si:
			if STORY_ITEM_DEFS.has(str(item)) and not story_items.has(str(item)):
				story_items.append(str(item))
	var sf = parsed.get("story_flags", {})
	story_flags = sf if typeof(sf) == TYPE_DICTIONARY else {}
	var gs = parsed.get("garage_state", {})
	garage_state = gs if typeof(gs) == TYPE_DICTIONARY else {}
	guides_seen.clear()
	var gsn = parsed.get("guides_seen", [])
	if typeof(gsn) == TYPE_ARRAY:
		for r in gsn:
			guides_seen.append(str(r))
	var rds = parsed.get("rat_drop_spots", {})
	rat_drop_spots = rds if typeof(rds) == TYPE_DICTIONARY else {}
	var u = parsed.get("upgrades", {})
	if typeof(u) == TYPE_DICTIONARY:
		for k in upgrades.keys():
			upgrades[k] = clampi(int(u.get(k, 0)), 0, int(UPGRADE_DEFS[k]["max"]))
	hired_rat_indices.clear()
	var hr = parsed.get("hired_rat_indices", [])
	if typeof(hr) == TYPE_ARRAY:
		var max_allowed := get_helper_rat_count()
		for item in hr:
			var r_i := int(item)
			if r_i >= 0 and not hired_rat_indices.has(r_i) and hired_rat_indices.size() < max_allowed:
				hired_rat_indices.append(r_i)
	var s = parsed.get("settings", {})
	if typeof(s) == TYPE_DICTIONARY:
		pet_chaos_enabled = true
		pixel_camera_enabled = bool(s.get("pixel_camera_enabled", true))
		pixel_size = float(s.get("pixel_size", 2.0))
		mouse_sensitivity = float(s.get("mouse_sensitivity", 0.0028))
		for key in mix_levels:
			mix_levels[key] = clampf(float(s.get("mix_levels",{}).get(key,1.)),0.,1.)
		master_volume = float(s.get("master_volume", 0.85))
		bgm_enabled = bool(s.get("bgm_enabled", true))
		colorblind_mode = str(s.get("colorblind_mode", "off"))
		colorblind_strength = clampf(float(s.get("colorblind_strength", 1.0)), 0.0, 2.0)
		graphics_quality = str(s.get("graphics_quality", "high"))
		if not graphics_quality in ["low", "medium", "high"]:
			graphics_quality = "high"
		content_note_hidden = bool(s.get("content_note_hidden", false))
	var rs = parsed.get("room_state", {})
	if typeof(rs) == TYPE_DICTIONARY:
		saved_room_state = rs
	var ars = parsed.get("aquarium_room_state", {})
	aquarium_room_state = ars if typeof(ars) == TYPE_DICTIONARY else {}
	var prs = parsed.get("potion_room_state", {})
	potion_room_state = prs if typeof(prs) == TYPE_DICTIONARY else {}
	button_thimbles = int(parsed.get("button_thimbles", 0))
	button_sorted = int(parsed.get("button_sorted", 0))
	var bu = parsed.get("button_upgrades", {})
	if typeof(bu) == TYPE_DICTIONARY:
		for k in button_upgrades.keys():
			button_upgrades[k] = clampi(int(bu.get(k, 0)), 0, int(BUTTON_UPGRADE_DEFS[k]["max"]))
	var brs = parsed.get("button_room_state", {})
	button_room_state = brs if typeof(brs) == TYPE_DICTIONARY else {}
	prize_tickets = int(parsed.get("prize_tickets", 0))
	prize_sorted = int(parsed.get("prize_sorted", 0))
	var przu = parsed.get("prize_upgrades", {})
	if typeof(przu) == TYPE_DICTIONARY:
		for k in prize_upgrades.keys():
			prize_upgrades[k] = clampi(int(przu.get(k, 0)), 0, int(PRIZE_UPGRADE_DEFS[k]["max"]))
	var przs = parsed.get("prize_room_state", {})
	prize_room_state = przs if typeof(przs) == TYPE_DICTIONARY else {}
	book_bookmarks = int(parsed.get("book_bookmarks", 0))
	book_sorted = book_total if completed_rooms.has("cozy_bookshop") else int(parsed.get("book_sorted", 0))
	book_flying_caught = int(parsed.get("book_flying_caught", 0))
	var bku = parsed.get("bookshop_upgrades", {})
	if typeof(bku) == TYPE_DICTIONARY:
		for k in bookshop_upgrades.keys():
			bookshop_upgrades[k] = clampi(int(bku.get(k, 0)), 0, int(BOOKSHOP_UPGRADE_DEFS[k]["max"]))
	var bkrs = parsed.get("bookshop_room_state", {})
	bookshop_room_state = bkrs if typeof(bkrs) == TYPE_DICTIONARY else {}
	check_progress_badges()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func reset_all_progress() -> void:
	desktop_read.clear()
	desktop_replies.clear()
	sugar_coins = 0
	moon_drops = 0
	potion_crystals = 0
	aquarium_doubloons = 0
	button_thimbles = 0
	button_sorted = 0
	button_room_state = {}
	for k in button_upgrades.keys():
		button_upgrades[k] = 0
	prize_tickets = 0
	prize_sorted = 0
	prize_room_state = {}
	for k in prize_upgrades.keys():
		prize_upgrades[k] = 0
	book_bookmarks = 0
	book_sorted = 0
	book_flying_caught = 0
	bookshop_room_state = {}
	for k in bookshop_upgrades.keys():
		bookshop_upgrades[k] = 0
	halloween_sorted = 0
	halloween_sets_completed = 0
	potions_purified = 0
	potions_doses_poured = 0
	vessels_filled_count = 0
	aquarium_sorted = 0
	shrink_potion_unlocked = false
	fish_pellets = {}
	for k in potion_upgrades.keys():
		potion_upgrades[k] = 0
	for k in aquarium_upgrades.keys():
		aquarium_upgrades[k] = 0
	purified_vial_shapes.clear()
	golden_candies_found = 0
	best_combo = 0
	trinkets_collected.clear()
	unlocked_badges.clear()
	delivered_types.clear()
	hired_rat_indices.clear()
	rat_drop_spots = {}
	completed_rooms.clear()
	unlocked_outfits = ["pajamas", "casual_goth"]
	equipped_bedroom_outfit = "pajamas"
	kitty_puzzle_completed = false
	discovered_underbed_secret = false
	discovered_photos.clear()
	story_items.clear()
	story_flags = {}
	garage_state = {}
	guides_seen.clear()
	for k in upgrades.keys():
		upgrades[k] = 0
	saved_room_state = {}
	aquarium_room_state = {}
	potion_room_state = {}
	coins_changed.emit(0)
	moon_drops_changed.emit(0)
	potion_crystals_changed.emit(0)
	doubloons_changed.emit(0)
	thimbles_changed.emit(0)
	bookmarks_changed.emit(0)
	tickets_changed.emit(0)
	shrink_potion_unlocked_changed.emit(false)
	upgrades_changed.emit()
	progress_updated.emit(0, halloween_total)
	potion_progress_updated.emit(0, potions_total)
	aquarium_progress_updated.emit(0, aquarium_total)
	bookshop_progress_updated.emit(0, book_total)
	trinkets_changed.emit()
	badges_changed.emit()
	outfit_changed.emit("pajamas")
	save_game()


func reset_halloween_room() -> void:
	halloween_sorted = 0
	halloween_sets_completed = 0
	golden_candies_found = 0
	trinkets_collected.clear()
	delivered_types.clear()
	rat_drop_spots = {}
	saved_room_state = {}
	progress_updated.emit(0, halloween_total)
	trinkets_changed.emit()
	save_game()
