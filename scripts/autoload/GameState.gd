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
var halloween_total: int = 10000
var halloween_sets_completed: int = 0
var golden_candies_found: int = 0
var best_combo: int = 0

# Collected Halloween trinket IDs & delivered candy type indices!
var trinkets_collected: Array[String] = []
var delivered_types: Array[int] = []

# Upgrade levels (0 to max_level) — rebalanced for 10,000 pieces!
var upgrades: Dictionary = {
	"bucket": 0,   # Capacity: 40 -> 90 -> 180 -> 320 -> 550 -> 900
	"scoop": 0,    # Speed, batch size & radius
	"magnet": 0,   # Right-click Same-Type Magnet radius & pull power
	"radar": 0,    # Q Candy Radar duration
	"sneakers": 0, # Movement speed
	"treats": 0,   # Pet Treat bonus coins
}

const UPGRADE_DEFS: Dictionary = {
	"bucket": {
		"name": "Jumbo Pumpkin Bucket",
		"desc": "Hold massive hauls of candy in your pail at once!",
		"max": 5,
		"costs": [120, 320, 750, 1500, 2800],
		"values_label": ["40", "90", "180", "320", "550", "900"],
	},
	"scoop": {
		"name": "Turbo Candy Scoop",
		"desc": "Vacuum & pour huge bursts of candy into jars super fast!",
		"max": 5,
		"costs": [150, 380, 820, 1650, 3100],
		"values_label": ["Lv.1", "Lv.2", "Lv.3", "Lv.4", "Lv.5", "MAX"],
	},
	"magnet": {
		"name": "Sugar-Sort Magnet",
		"desc": "Right-Click pulls ONLY matching candies from across the room!",
		"max": 5,
		"costs": [160, 400, 880, 1800, 3400],
		"values_label": ["1.5m", "2.4m", "3.5m", "4.8m", "6.5m", "8.5m"],
	},
	"radar": {
		"name": "Sweet-Tooth Radar+",
		"desc": "Press Q to make stray candies hop & glow much longer!",
		"max": 3,
		"costs": [140, 360, 850],
		"values_label": ["6s", "10s", "16s", "24s"],
	},
	"sneakers": {
		"name": "Sugar-Rush Sneakers",
		"desc": "Zip smoothly between bags, candy jars, and the delivery window!",
		"max": 3,
		"costs": [120, 340, 780],
		"values_label": ["105%", "122%", "142%", "165%"],
	},
	"treats": {
		"name": "Golden Pet Treat Jar",
		"desc": "Petting Barnaby or Mochi showers you in huge Sugar Coin bonuses!",
		"max": 3,
		"costs": [140, 380, 820],
		"values_label": ["+120", "+300", "+650", "+1200"],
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
	var caps := [40, 90, 180, 320, 550, 900]
	return caps[clampi(int(upgrades.get("bucket", 0)), 0, caps.size() - 1)]


func get_scoop_interval() -> float:
	var intervals := [0.085, 0.068, 0.052, 0.040, 0.032, 0.025]
	return intervals[clampi(int(upgrades.get("scoop", 0)), 0, intervals.size() - 1)]


func get_stack_interval() -> float:
	var intervals := [0.075, 0.060, 0.048, 0.038, 0.030, 0.024]
	return intervals[clampi(int(upgrades.get("scoop", 0)), 0, intervals.size() - 1)]


func get_scoop_batch() -> int:
	var batches := [2, 4, 7, 12, 18, 28]
	return batches[clampi(int(upgrades.get("scoop", 0)), 0, batches.size() - 1)]


func get_deposit_batch() -> int:
	var batches := [2, 4, 7, 12, 18, 28]
	return batches[clampi(int(upgrades.get("scoop", 0)), 0, batches.size() - 1)]


func get_magnet_batch() -> int:
	var batches := [3, 6, 10, 16, 24, 36]
	return batches[clampi(int(upgrades.get("magnet", 0)), 0, batches.size() - 1)]


func get_scoop_radius() -> float:
	var radii := [0.60, 0.85, 1.15, 1.50, 1.95, 2.50]
	return radii[clampi(int(upgrades.get("scoop", 0)), 0, radii.size() - 1)]


func get_magnet_radius() -> float:
	var radii := [1.5, 2.4, 3.5, 4.8, 6.5, 8.5]
	return radii[clampi(int(upgrades.get("magnet", 0)), 0, radii.size() - 1)]


func get_radar_duration() -> float:
	var durs := [6.0, 10.0, 16.0, 24.0]
	return durs[clampi(int(upgrades.get("radar", 0)), 0, durs.size() - 1)]


func get_walk_speed_mult() -> float:
	var mults := [1.05, 1.22, 1.42, 1.65]
	return mults[clampi(int(upgrades.get("sneakers", 0)), 0, mults.size() - 1)]


func get_pet_treat_bonus() -> int:
	var bonuses := [120, 300, 650, 1200]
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
