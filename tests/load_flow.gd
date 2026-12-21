extends Node
## Room-to-room loading: background warm-up, one rigged Alice handed from room to room,
## and the bookshop pause menu opening and closing.

var failures := 0


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		push_error("FAIL " + what)
		print("  FAIL ", what)


func _avatar_of(room: Node) -> Node3D:
	for n in room.find_children("*", "FirstPersonController", true, false):
		return (n as FirstPersonController)._alice_avatar
	return null


func _go(main: Node, fn: String) -> void:
	main.call(fn)
	await get_tree().process_frame
	while main._transitioning:
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame


func _ready() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	while main._transitioning:
		await get_tree().process_frame

	var t0 := Time.get_ticks_msec()
	while not main.warmup_done() and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	_check(main.warmup_done(), "background warm-up finishes")
	_check(main._warm.size() > 100, "warm-up holds the area resources (%d)" % main._warm.size())

	await _go(main, "_load_hallway")
	var first: Node3D = _avatar_of(main._current_scene)
	_check(first != null, "hallway has a rigged Alice")
	var first_id: int = first.get_instance_id() if first else 0

	for fn in ["_load_potion_room", "_load_hallway", "_load_arcade_room", "_load_hallway", "_load_bookshop_room"]:
		var t := Time.get_ticks_msec()
		await _go(main, fn)
		var av: Node3D = _avatar_of(main._current_scene)
		_check(av != null and av.get_instance_id() == first_id, "%s reuses the same Alice (%d ms)" % [fn, Time.get_ticks_msec() - t])
		_check(av != null and av.is_inside_tree() and av.get_parent() is FirstPersonController, "%s: Alice is attached to the player" % fn)

	# Dad's garage: in through the big door, back out to the driveway, then via the house door
	await _go(main, "_load_garage_room")
	_check(main._current_scene is GarageRoomController, "the garage loads")
	main._current_scene._leave_outside()
	await get_tree().process_frame
	while main._transitioning:
		await get_tree().process_frame
	await get_tree().process_frame
	var hp: Vector3 = main._current_scene.find_children("*", "FirstPersonController", true, false)[0].global_position
	_check(hp.distance_to(HouseExterior.GARAGE_DOOR_SPOT) < 0.5, "leaving the garage puts Alice on the driveway (%s)" % hp)
	await _go(main, "_load_garage_room")
	main._current_scene._leave_to_house()
	await get_tree().process_frame
	while main._transitioning:
		await get_tree().process_frame
	await get_tree().process_frame
	hp = main._current_scene.find_children("*", "FirstPersonController", true, false)[0].global_position
	_check(hp.distance_to(HouseExterior.GARAGE_INSIDE_SPOT) < 0.5 and GameState.story_flag("garage_house_door"), "the house door puts Alice in the living room and stays unlocked")
	# after Mom's call, Alice's car drives to Mom's House and back
	for id in GameState.MEMORY_DEFS:
		GameState.discovered_photos.append(id)
	GameState.story_flags["helen_called"] = true
	main._current_scene.exterior._use_car()
	await get_tree().process_frame
	while main._transitioning:
		await get_tree().process_frame
	await get_tree().process_frame
	_check(main._current_scene.scene_file_path == "res://scenes/MomsHouse.tscn", "the car drives to Mom's House")
	main._current_scene.exit_to_hallway_requested.emit()
	await get_tree().process_frame
	while main._transitioning:
		await get_tree().process_frame
	await get_tree().process_frame
	hp = main._current_scene.find_children("*", "FirstPersonController", true, false)[0].global_position
	_check(hp.distance_to(HouseExterior.CAR_SPOT) < 0.5, "driving home puts Alice by her car")
	await _go(main, "_load_bookshop_room")

	var room: Node = main._current_scene
	var pause: Node = room.get("_pause_ui")
	_check(pause != null, "bookshop builds its pause menu")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	room._unhandled_input(esc)
	await get_tree().process_frame
	_check(pause != null and pause.visible and get_tree().paused, "Esc opens the bookshop pause menu")
	if pause:
		pause.resume_requested.emit()
	await get_tree().process_frame
	_check(pause != null and not pause.visible and not get_tree().paused, "Resume closes it")

	print("LOAD FLOW: %s (%d failures)" % ["PASSED" if failures == 0 else "FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)
