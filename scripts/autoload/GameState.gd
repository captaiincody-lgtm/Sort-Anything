extends Node

## Global GameState autoload: progression, upgrades, trinket binder collection, settings, and persistence.

signal coins_changed(new_coins: int)
signal upgrades_changed()
signal settings_changed()
signal progress_updated(sorted_count: int, total_count: int)
signal trinkets_changed()

const SAVE_PATH := "user://sort_anything_save.json"

var sugar_coins: int = 0
var halloween_sorted: int = 0
var halloween_total: int = 2500
var halloween_sets_completed: int = 0
var golden_candies_found: int = 0
var best_combo: int = 0

# Collected Halloween trinket IDs & delivered candy type indices!
var trinkets_collected: Array[String] = []
var delivered_types: Array[int] = []

# Upgrade levels (0 to max_level)
var upgrades: Dictionary = {
	"bucket": 0,   # Capacity: 18 -> 32 -> 55 -> 85 -> 125
	"scoop": 0,    # Speed & radius
	"magnet": 0,   # Right-click Same-Type Magnet radius & pull speed
	"radar": 0,    # Q Candy Radar duration & cooldown
	"sneakers": 0, # Movement speed
	"treats": 0,   # Pet Treat bonus coins & faster pet calm
}

const UPGRADE_DEFS: Dictionary = {
	"bucket": {
		"name": "Jumbo Pumpkin Bucket",
		"desc": "Hold way more candy in your pail at once!",
		"max": 4,
		"costs": [60, 160, 340, 620],
		"values_label": ["18", "32", "55", "85", "125"],
	},
	"scoop": {
		"name": "Turbo Candy Scoop",
		"desc": "Vacuum & pour candies into jars super fast with wider reach!",
		"max": 4,
		"costs": [75, 180, 360, 650],
		"values_label": ["Lv.1", "Lv.2", "Lv.3", "Lv.4", "MAX"],
	},
	"magnet": {
		"name": "Sugar-Sort Magnet",
		"desc": "Right-Click pulls ONLY matching candies from farther away!",
		"max": 4,
		"costs": [90, 210, 400, 720],
		"values_label": ["1.1m", "1.9m", "2.9m", "4.2m", "5.8m"],
	},
	"radar": {
		"name": "Sweet-Tooth Radar+",
		"desc": "Press Q to make stray candies hop & glow longer!",
		"max": 3,
		"costs": [80, 200, 420],
		"values_label": ["5s", "8s", "12s", "18s"],
	},
	"sneakers": {
		"name": "Sugar-Rush Sneakers",
		"desc": "Zip smoothly between bags, candy jars, and the delivery window!",
		"max": 3,
		"costs": [65, 175, 360],
		"values_label": ["100%", "118%", "136%", "155%"],
	},
	"treats": {
		"name": "Golden Pet Treat Jar",
		"desc": "Petting Barnaby or Mochi showers you in bonus Sugar Coins!",
		"max": 3,
		"costs": [70, 190, 380],
		"values_label": ["+50", "+120", "+220", "+380"],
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
	_register_input_actions()
	halloween_total = CandyCatalog.get_total_candy_count()
	load_game()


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
		"radar_ping": [KEY_Q],
		"toggle_binder": [KEY_TAB],
		"toggle_shop": [KEY_U],
		"trigger_pet": [KEY_P],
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


func get_bucket_capacity() -> int:
	var caps := [18, 32, 55, 85, 125]
	return caps[clampi(int(upgrades.get("bucket", 0)), 0, caps.size() - 1)]


func get_scoop_interval() -> float:
	var intervals := [0.11, 0.08, 0.058, 0.042, 0.028]
	return intervals[clampi(int(upgrades.get("scoop", 0)), 0, intervals.size() - 1)]


func get_stack_interval() -> float:
	var intervals := [0.09, 0.065, 0.048, 0.034, 0.022]
	return intervals[clampi(int(upgrades.get("scoop", 0)), 0, intervals.size() - 1)]


func get_scoop_radius() -> float:
	var radii := [0.48, 0.68, 0.92, 1.22, 1.58]
	return radii[clampi(int(upgrades.get("scoop", 0)), 0, radii.size() - 1)]


func get_magnet_radius() -> float:
	var radii := [1.1, 1.9, 2.9, 4.2, 5.8]
	return radii[clampi(int(upgrades.get("magnet", 0)), 0, radii.size() - 1)]


func get_radar_duration() -> float:
	var durs := [5.0, 8.0, 12.0, 18.0]
	return durs[clampi(int(upgrades.get("radar", 0)), 0, durs.size() - 1)]


func get_walk_speed_mult() -> float:
	var mults := [1.0, 1.18, 1.36, 1.55]
	return mults[clampi(int(upgrades.get("sneakers", 0)), 0, mults.size() - 1)]


func get_pet_treat_bonus() -> int:
	var bonuses := [50, 120, 220, 380]
	return bonuses[clampi(int(upgrades.get("treats", 0)), 0, bonuses.size() - 1)]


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


func save_game() -> void:
	var data := {
		"sugar_coins": sugar_coins,
		"halloween_sorted": halloween_sorted,
		"halloween_sets_completed": halloween_sets_completed,
		"golden_candies_found": golden_candies_found,
		"best_combo": best_combo,
		"trinkets_collected": trinkets_collected,
		"delivered_types": delivered_types,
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
	halloween_sorted = int(parsed.get("halloween_sorted", 0))
	halloween_sets_completed = int(parsed.get("halloween_sets_completed", 0))
	golden_candies_found = int(parsed.get("golden_candies_found", 0))
	best_combo = int(parsed.get("best_combo", 0))
	trinkets_collected.clear()
	var tc = parsed.get("trinkets_collected", [])
	if typeof(tc) == TYPE_ARRAY:
		for item in tc:
			trinkets_collected.append(str(item))
	delivered_types.clear()
	var dt = parsed.get("delivered_types", [])
	if typeof(dt) == TYPE_ARRAY:
		for item in dt:
			delivered_types.append(int(item))
	var u = parsed.get("upgrades", {})
	if typeof(u) == TYPE_DICTIONARY:
		for k in upgrades.keys():
			upgrades[k] = int(u.get(k, 0))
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


func reset_halloween_room() -> void:
	halloween_sorted = 0
	halloween_sets_completed = 0
	golden_candies_found = 0
	trinkets_collected.clear()
	delivered_types.clear()
	saved_room_state = {}
	progress_updated.emit(0, halloween_total)
	trinkets_changed.emit()
	save_game()
