extends Node

## Main scene coordinator handling seamless startup in Player's Bedroom (with cozy Start Menu)
## and smooth fade transitions between Player's Bedroom <-> The Sorting Hallway <-> Sorting Rooms.

var _current_scene: Node = null
var _fade_rect: ColorRect
var _transitioning: bool = false


func _ready() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.10, 0.06, 0.16, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade_rect)

	# Boot directly into Player's Personal Bedroom with the cozy Start Menu overlaid!
	_load_player_bedroom(true)


func _load_player_bedroom(with_start_menu: bool = false) -> void:
	_transition_to("res://scenes/PlayerBedroom.tscn", "bedroom", with_start_menu)


func _load_hallway() -> void:
	_transition_to("res://scenes/Hallway.tscn", "hallway", false)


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


func _transition_to(scene_path: String, mode: String, with_start_menu: bool) -> void:
	if _transitioning:
		return
	get_tree().paused = false
	_transitioning = true

	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.28)
	await tw.finished

	if _current_scene:
		_current_scene.queue_free()
		await get_tree().process_frame

	var packed := load(scene_path) as PackedScene
	if packed:
		_current_scene = packed.instantiate()
		if mode == "bedroom" and _current_scene is PlayerBedroomController:
			(_current_scene as PlayerBedroomController).show_start_menu_on_ready = with_start_menu
		add_child(_current_scene)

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
				else:
					_load_candy_room()
			)
		elif mode in ["candy_room", "potion_room", "aquarium_room", "button_room", "bookshop_room", "arcade_room"]:
			_current_scene.connect("exit_to_hallway_requested", _load_hallway)

	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.35)
	await tw2.finished
	_transitioning = false
