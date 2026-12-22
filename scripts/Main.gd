extends Node

## Main scene coordinator handling seamless startup in Player's Bedroom (with cozy Start Menu)
## and smooth fade transitions between Player's Bedroom <-> The Sorting Hallway <-> Sorting Rooms.

var _current_scene: Node = null
var _fade_rect: ColorRect
var _transitioning: bool = false

# ── background warm-up ──
# Every area's models, textures and shaders (PreloadManifest) are loaded on worker threads while
# Alice is somewhere else, and kept, so walking through a door only has to build the room.
const WARM_ORDER := ["res://scenes/Hallway.tscn", "res://scenes/CandyRoom.tscn", "res://scenes/PotionRoom.tscn",
	"res://scenes/AquariumRoom.tscn", "res://scenes/ButtonRoom.tscn", "res://scenes/BookshopRoom.tscn",
	"res://scenes/ArcadeRoom.tscn", "res://scenes/GarageRoom.tscn", "res://scenes/PlayerBedroom.tscn", "res://scenes/MomsHouse.tscn"]
const WARM_PARALLEL := 2
var _warm := {}            # path -> Resource, held so the cache keeps it
var _warm_queue: Array[String] = []
var _warm_pending := {}    # path -> true while a worker loads it
var _warm_started := false
var _hall_spawn := ""      # where Alice appears in the house: "" (hallway), "garage_door", "garage_inside", "car"
var helen_call: HelenCall
var content_note: ContentNote


func _ready() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.10, 0.06, 0.16, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade_rect)

	# Mom's call can come in any room once every memory is found.
	helen_call = HelenCall.new()
	helen_call.main = self
	add_child(helen_call)

	GameState.settings_changed.connect(func(): GraphicsQuality.apply(_current_scene))

	# Boot directly into Player's Personal Bedroom with the cozy Start Menu overlaid,
	# and the content note over that (until the player turns it off).
	_load_player_bedroom(true)
	content_note = ContentNote.show_if_needed(self)


func _queue_area(scene_path: String, urgent := false) -> void:
	var paths: Array = [scene_path]
	paths.append_array(PreloadManifest.AREAS.get(scene_path, []))
	if urgent:
		paths.reverse()
	for p in paths:
		var path := String(p)
		if _warm.has(path) or _warm_pending.has(path):
			continue
		if urgent:
			_warm_queue.erase(path)
			_warm_queue.push_front(path)
		elif not _warm_queue.has(path):
			_warm_queue.append(path)
	set_process(true)


func _start_warmup() -> void:
	if _warm_started:
		return
	_warm_started = true
	for area in WARM_ORDER:
		_queue_area(area)


func _process(_delta: float) -> void:
	for path in _warm_pending.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_warm[path] = ResourceLoader.load_threaded_get(path)
			_warm_pending.erase(path)
		elif status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_warm[path] = null
			_warm_pending.erase(path)
	while _warm_pending.size() < WARM_PARALLEL and not _warm_queue.is_empty():
		var next: String = _warm_queue.pop_front()
		if _warm.has(next):
			continue
		if not ResourceLoader.exists(next):
			_warm[next] = null
		elif ResourceLoader.has_cached(next):
			_warm[next] = load(next)
		elif ResourceLoader.load_threaded_request(next) == OK:
			_warm_pending[next] = true
		else:
			_warm[next] = null
	if _warm_pending.is_empty() and _warm_queue.is_empty():
		set_process(false)


## True once everything on the warm-up list is loaded (used by tests).
func warmup_done() -> bool:
	return _warm_started and _warm_pending.is_empty() and _warm_queue.is_empty()


func _load_player_bedroom(with_start_menu: bool = false) -> void:
	_transition_to("res://scenes/PlayerBedroom.tscn", "bedroom", with_start_menu)


func _load_hallway() -> void:
	_transition_to("res://scenes/Hallway.tscn", "hallway", false)


## Back to the house, outside by the big garage door or at the door from the garage.
func _load_hallway_at(spot: String) -> void:
	_hall_spawn = spot
	_transition_to("res://scenes/Hallway.tscn", "hallway", false)


func _load_garage_room() -> void:
	_transition_to("res://scenes/GarageRoom.tscn", "garage_room", false)


## Alice's car, after Mom's call.
func _load_moms_house() -> void:
	_transition_to("res://scenes/MomsHouse.tscn", "moms_house", false)


func _load_candy_room() -> void:
	_transition_to("res://scenes/CandyRoom.tscn", "candy_room", false)


func _load_potion_room() -> void:
	_transition_to("res://scenes/PotionRoom.tscn", "potion_room", false)


func _load_aquarium_room() -> void:
	_transition_to("res://scenes/AquariumRoom.tscn", "aquarium_room", false)


func _load_button_room() -> void:
	_transition_to("res://scenes/ButtonRoom.tscn", "button_room", false)


func _load_bookshop_room() -> void:
	_transition_to("res://scenes/BookshopRoom.tscn", "bookshop_room", false)


func _load_arcade_room() -> void:
	_transition_to("res://scenes/ArcadeRoom.tscn", "arcade_room", false)


## Keep Alice's rigged avatar for the next room instead of rebuilding it.
func _release_player_avatar(scene: Node) -> void:
	for n in scene.find_children("*", "CharacterBody3D", true, false):
		if n is FirstPersonController:
			(n as FirstPersonController).release_avatar()


func _transition_to(scene_path: String, mode: String, with_start_menu: bool) -> void:
	if _transitioning:
		return
	get_tree().paused = false
	_transitioning = true
	# Start reading the destination on worker threads while the screen fades out.
	_queue_area(scene_path, true)
	_process(0.0)

	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.28)
	await tw.finished

	if _current_scene:
		_release_player_avatar(_current_scene)
		_current_scene.queue_free()
		await get_tree().process_frame

	var packed := load(scene_path) as PackedScene
	if packed:
		_current_scene = packed.instantiate()
		if mode == "bedroom" and _current_scene is PlayerBedroomController:
			(_current_scene as PlayerBedroomController).show_start_menu_on_ready = with_start_menu
		if mode == "hallway" and "spawn_spot" in _current_scene:
			_current_scene.spawn_spot = _hall_spawn
		_hall_spawn = ""
		add_child(_current_scene)
		GraphicsQuality.apply(_current_scene)

		if mode == "bedroom":
			_current_scene.connect("exit_to_hallway_requested", _load_hallway)
		elif mode == "hallway":
			_current_scene.connect("enter_room_requested", func(room_id: String):
				if room_id == "player_bedroom":
					_load_player_bedroom(false)
				elif room_id == "potion_pantry":
					_load_potion_room()
				elif room_id == "aquarium_gallery":
					_load_aquarium_room()
				elif room_id == "button_tin":
					_load_button_room()
				elif room_id == "cozy_bookshop":
					_load_bookshop_room()
				elif room_id == "arcade_vault":
					_load_arcade_room()
				elif room_id == "dads_garage":
					_load_garage_room()
				elif room_id == "moms_house":
					_load_moms_house()
				else:
					_load_candy_room()
			)
		elif mode in ["candy_room", "potion_room", "aquarium_room", "button_room", "bookshop_room", "arcade_room"]:
			_current_scene.connect("exit_to_hallway_requested", _load_hallway)
		elif mode == "garage_room":
			_current_scene.connect("exit_to_hallway_requested", _load_hallway_at.bind("garage_door"))
			_current_scene.connect("exit_to_house_requested", _load_hallway_at.bind("garage_inside"))
		elif mode == "moms_house":
			# driving home: Alice gets out by her car in the driveway
			_current_scene.connect("exit_to_hallway_requested", _load_hallway_at.bind("car"))

	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.35)
	await tw2.finished
	GraphicsQuality.apply(_current_scene)   # again, for anything the room built after its first frame
	_transitioning = false
	RoomGuide.show_if_new(self, _current_scene)   # first visit: how this room works
	_start_warmup()
