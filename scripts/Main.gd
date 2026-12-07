extends Node

## Main scene coordinator handling smooth fade transitions between The Sorting Hallway and Rooms.

var _current_scene: Node = null
var _fade_rect: ColorRect
var _transitioning: bool = false


func _ready() -> void:
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.08, 0.03, 0.14, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade_rect)

	_load_hallway()


func _load_hallway() -> void:
	_transition_to("res://scenes/Hallway.tscn", true)


func _load_candy_room() -> void:
	_transition_to("res://scenes/CandyRoom.tscn", false)


func _transition_to(scene_path: String, is_hallway: bool) -> void:
	if _transitioning:
		return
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
		add_child(_current_scene)
		if is_hallway and _current_scene.has_signal("enter_room_requested"):
			_current_scene.connect("enter_room_requested", func(_room_id: String): _load_candy_room())
		elif (not is_hallway) and _current_scene.has_signal("exit_to_hallway_requested"):
			_current_scene.connect("exit_to_hallway_requested", _load_hallway)

	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.35)
	await tw2.finished
	_transitioning = false
