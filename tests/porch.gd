extends Node
## Exercise the two exterior routes and their progression gates with the real player capsule.
var alice: FirstPersonController
var ext: HouseExterior
var failures := 0
var driven := false
var entered := false


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL " + msg + " at " + str(alice.global_position))
	else:
		print("ok ", msg)


func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func walk(yaw: float, frames_to_walk: int) -> void:
	alice.rotation.y = yaw
	Input.action_press("move_forward")
	await frames(frames_to_walk)
	Input.action_release("move_forward")
	await frames(20)


func aim(pos: Vector3, title: String) -> void:
	alice.camera.look_at(pos)
	var hit := alice.get_aim_ray(StoryHotspot.REACH)
	var spot := hit.get("collider") as StoryHotspot
	check(spot != null and spot.prompt_fn.call()[0] == title, "can aim at " + title)


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var hall: HallwayController = load("res://scenes/Hallway.tscn").instantiate()
	add_child(hall)
	ext = hall.exterior
	alice = ext.player
	await frames(4)
	check(not ext._outdoor_scene.visible and alice.camera.environment == null, "no outdoor lighting indoors")
	ext._go_outside()
	await frames(60)
	check(ext._outdoor_scene.visible and alice.camera.environment == ext._night and SoundManager.tone.room == "porch", "porch light and ambience")
	var drift = ext._outdoor_scene.get_node("OctoberWind")
	var sample: Transform3D = drift.leaf_pose(1)
	await frames(12)
	check(drift.multimesh.instance_count > 0 and not sample.is_equal_approx(drift.leaf_pose(1)), "leaves drift in the yard")
	await walk(alice.rotation.y, 48)
	check(alice.position.z < -19., "walk off porch toward garage")
	ext.apply_spawn("garage_door")
	await frames(8)
	aim(Vector3(10.1,1.,-23.2), "Dad's Garage")
	aim(ext.KEYPAD_POS, "Garage Keypad")
	ext.apply_spawn("car")
	await frames(8)
	aim(Vector3(10.1,1.,-16.6), "Alice's Car")
	ext.drive_requested.connect(func(): driven = true)
	ext._use_car()
	check(not driven, "car waits for memories and call")
	for id in GameState.MEMORY_DEFS:
		GameState.discovered_photos.append(id)
	ext._use_car()
	check(not driven, "all memories alone do not start the drive")
	GameState.set_story_flag("helen_called")
	ext._use_car()
	check(driven, "drive unlocked after call")
	alice.input_locked = false
	ext.place_player(Vector3(8.89,.1,-15.01),0.)
	await frames(6)
	await walk(0., 87)
	check(alice.position.z < -18.99, "pass between car and posts")
	ext.place_player(Vector3(7.72,.1,-20.32), PI)
	await frames(6)
	await walk(PI, 34)
	check(alice.position.z > -18.63, "step back onto porch from garage")
	ext.place_player(ext.FRONT_OUTSIDE, PI*.5)
	await frames(6)
	aim(Vector3(6.93,1.,-17.3), "Front Door")
	ext._go_inside()
	await frames(60)
	check(not ext._outdoor_scene.visible and alice.camera.environment == null and SoundManager.tone.room == "hallway", "restore interior")
	sample = drift.leaf_pose(1)
	await frames(12)
	check(sample.is_equal_approx(drift.leaf_pose(1)), "leaf motion sleeps indoors")
	ext.apply_spawn("garage_door")
	ext.enter_garage_requested.connect(func(): entered = true)
	ext._use_garage_door()
	check(not entered and not ext._opening, "locked garage stays closed")
	ext._on_code_ok()
	ext._use_garage_door()
	await frames(175)
	check(entered and is_equal_approx(ext._door_panel.position.y,ext.DOOR_H), "panel reaches overhead track before entering")
	print("PORCH: ", failures, " failures")
	get_tree().quit(1 if failures else 0)
