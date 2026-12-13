extends Node

## Global GameState autoload: tactile bedroom-sorting progression, upgrades, trinket binder, settings, and persistence.

signal coins_changed(new_coins: int)
signal moon_drops_changed(new_drops: int)
signal upgrades_changed()
signal settings_changed()
signal progress_updated(sorted_count: int, total_count: int)
signal potion_progress_updated(filled_count: int, total_count: int)
signal trinkets_changed()
signal badges_changed()
signal badge_unlocked(badge_info: Dictionary)
signal outfit_changed(outfit_id: String)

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
		"desc": "Pearl shell swim top, iridescent scale leggings, fins, goggles & snorkel",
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
	{"id": "kitty_puzzler", "room": "Bedroom", "icon": "🧩", "name": "Goth Kitty Puzzler", "desc": "Finish Alice's Goth Hello Kitty floor puzzle.", "secret": false},
	{"id": "under_the_bed", "room": "Secret", "icon": "👁", "name": "Under the Bed...", "desc": "Crawl beneath Alice's bed and uncover the Polaroid hidden there.", "secret": true},
	{"id": "window_watcher", "room": "Secret", "icon": "⚡", "name": "Outside the Window", "desc": "Follow the lightning silhouette out the Halloween window and recover the second Polaroid.", "secret": true},
]

const HIDDEN_PHOTO_DEFS: Dictionary = {
	"underbed_polaroid": {
		"title": "Polaroid #1 — Under the Bed",
		"location": "Alice's Bedroom (underneath her bed frame)",
		"texture": "res://assets/textures/props/underbed_shadow_photo.png",
		"caption": "...I don't remember taking this. Who is standing behind me?",
	},
	"halloween_window_polaroid": {
		"title": "Polaroid #2 — Watching From Below",
		"location": "Halloween Room Porch (outside the Left Window)",
		"texture": "res://assets/textures/props/halloween_window_photo.png",
		"caption": "\"she is always watching\" — It was taken from inside my room while I was asleep.",
	},
}

var sugar_coins: int = 0
var moon_drops: int = 0
var halloween_sorted: int = 0
var halloween_total: int = 10000
var halloween_sets_completed: int = 0
var potions_purified: int = 0
var potions_total: int = 320
var potions_doses_poured: int = 0
var vessels_filled_count: int = 0
var purified_vial_shapes: Array[String] = []
var golden_candies_found: int = 0
var best_combo: int = 0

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
var discovered_photos: Array[String] = []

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
var master_volume: float = 0.85
var bgm_enabled: bool = true

# Saved room state (jar assignments, counts, sealed/delivered states)
var saved_room_state: Dictionary = {}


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
	pet_chaos_enabled = p_pet_chaos
	pixel_camera_enabled = p_pixel_cam
	pixel_size = p_pixel_size
	mouse_sensitivity = p_sens
	master_volume = p_vol
	bgm_enabled = p_bgm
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
	elif room_id == "potion_pantry":
		unlock_badge("potion_complete")
	save_game()
	return unlocked_name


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
	if photo_id == "" or not HIDDEN_PHOTO_DEFS.has(photo_id):
		return false
	if discovered_photos.has(photo_id):
		return false
	discovered_photos.append(photo_id)
	if photo_id == "underbed_polaroid":
		discovered_underbed_secret = true
		unlock_badge("under_the_bed")
	elif photo_id == "halloween_window_polaroid":
		unlock_badge("window_watcher")
	badges_changed.emit()
	save_game()
	return true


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
		"sugar_coins": sugar_coins,
		"moon_drops": moon_drops,
		"halloween_sorted": halloween_sorted,
		"halloween_sets_completed": halloween_sets_completed,
		"potions_purified": potions_purified,
		"potions_doses_poured": potions_doses_poured,
		"vessels_filled_count": vessels_filled_count,
		"purified_vial_shapes": purified_vial_shapes,
		"golden_candies_found": golden_candies_found,
		"best_combo": best_combo,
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
		"upgrades": upgrades,
		"settings": {
			"pet_chaos_enabled": pet_chaos_enabled,
			"pixel_camera_enabled": pixel_camera_enabled,
			"pixel_size": pixel_size,
			"mouse_sensitivity": mouse_sensitivity,
			"master_volume": master_volume,
			"bgm_enabled": bgm_enabled,
		},
		"room_state": saved_room_state,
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
	sugar_coins = int(parsed.get("sugar_coins", 0))
	moon_drops = int(parsed.get("moon_drops", 0))
	halloween_sorted = int(parsed.get("halloween_sorted", 0))
	halloween_sets_completed = int(parsed.get("halloween_sets_completed", 0))
	potions_purified = int(parsed.get("potions_purified", 0))
	potions_doses_poured = int(parsed.get("potions_doses_poured", 0))
	vessels_filled_count = int(parsed.get("vessels_filled_count", 0))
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
		pet_chaos_enabled = bool(s.get("pet_chaos_enabled", true))
		pixel_camera_enabled = bool(s.get("pixel_camera_enabled", true))
		pixel_size = float(s.get("pixel_size", 2.0))
		mouse_sensitivity = float(s.get("mouse_sensitivity", 0.0028))
		master_volume = float(s.get("master_volume", 0.85))
		bgm_enabled = bool(s.get("bgm_enabled", true))
	var rs = parsed.get("room_state", {})
	if typeof(rs) == TYPE_DICTIONARY:
		saved_room_state = rs
	check_progress_badges()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func reset_all_progress() -> void:
	sugar_coins = 0
	moon_drops = 0
	halloween_sorted = 0
	halloween_sets_completed = 0
	potions_purified = 0
	potions_doses_poured = 0
	vessels_filled_count = 0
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
	for k in upgrades.keys():
		upgrades[k] = 0
	saved_room_state = {}
	coins_changed.emit(0)
	moon_drops_changed.emit(0)
	upgrades_changed.emit()
	progress_updated.emit(0, halloween_total)
	potion_progress_updated.emit(0, potions_total)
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
