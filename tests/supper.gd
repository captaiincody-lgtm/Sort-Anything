extends Node3D
## Run with --headless --fixed-fps 60 res://tests/supper.tscn.
const S = KitchenMeals.Stage
var room: HallwayController
var meals: KitchenMeals
var cam: Camera3D
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func aim(at: Vector3, expected: String) -> void:
	cam.look_at(at)
	var obj = room._player.get_aim_ray(4.).get("collider")
	var id := ""
	if obj and obj.has_meta("kitchen_use"):
		id = obj.get_meta("kitchen_use")
	elif obj and obj.has_meta("house_inspect"):
		id = obj.get_meta("house_inspect").title
	check(id==expected, "Aimed at %s and got '%s'" % [expected,id])


func press(action := "interact") -> void:
	Input.action_press(action)
	room._process(.016)
	Input.action_release(action)


func _ready() -> void:
	room = preload("res://scenes/Hallway.tscn").instantiate()
	add_child(room)
	room.set_process(false)
	room._player.process_mode = Node.PROCESS_MODE_DISABLED
	cam = room._player.camera
	meals = room._house.meals
	cam.global_position = Vector3(2.35,1.69,-26.99)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	aim(Vector3(2.96,1.756,-27.901),"Note From Dad")
	aim(Vector3(2.87,1.,-27.897),"Crayon Drawing")
	var lower := Vector3(2.44,.92,-27.94)
	var upper := Vector3(2.44,1.72,-27.94)
	var shelf := Vector3(2.62,1.49,-28.34)
	var microwave := Vector3(1.41,1.155,-28.18)
	aim(shelf,"freezer")
	aim(lower,"fridge")
	press("primary_action")
	await get_tree().create_timer(.56).timeout
	check(meals._open.fridge and not meals._open.freezer, "Fridge should open independently")
	aim(upper,"freezer")
	press()
	await get_tree().create_timer(.56).timeout
	check(meals._open.freezer and meals._open.fridge,"Freezer should open independently")
	aim(lower,"fridge")
	press()
	await get_tree().create_timer(.56).timeout
	check(not meals._open.fridge and meals._open.freezer,"Fridge failed to shut")
	aim(shelf,"meal")
	press()
	await get_tree().create_timer(.68).timeout
	check(meals.stage==S.COLD and meals._lid.visible, "Packaged meal not in hand")
	press()
	await get_tree().create_timer(.65).timeout
	check(meals.stage==S.STORED, "Failed to put meal back")
	press()
	await get_tree().create_timer(.68).timeout
	aim(Vector3(3.057,1.79,-28.05),"freezer")
	press()
	await get_tree().create_timer(.55).timeout
	check(not meals._open.freezer and meals.stage==S.COLD, "Closing freezer lost meal")
	cam.global_position = Vector3(1.54,1.69,-26.99)
	aim(microwave,"microwave")
	press()
	await get_tree().create_timer(1.55).timeout
	check(meals.stage==S.COOKING and not meals._lid.visible,"Dinner did not start heating")
	press()
	await get_tree().create_timer(.2).timeout
	check(meals.stage==S.COOKING and meals._plate.rotation.y>0., "Interrupted microwave")
	await get_tree().create_timer(KitchenMeals.COOK_SECONDS).timeout
	check(meals.stage==S.READY and meals._display.text=="DONE","Microwave failed to finish")
	press("primary_action")
	await get_tree().create_timer(1.48).timeout
	check(meals.stage==S.HOT and meals._steam.emitting,"Hot meal not in hand")
	cam.look_at(Vector3(0,1.,-25.))
	press()
	await get_tree().create_timer(.62).timeout
	check(meals.stage==S.EATING and not meals._servings[0].visible, "First bite failed")
	await get_tree().create_timer(1.5).timeout
	check(meals.stage==S.STORED and meals._lid.visible and meals._tray.global_position.is_equal_approx(meals._slot.global_position), "Shelf did not restock")
	for serving in meals._servings:
		check(serving.visible, "Missing serving after reset")
	print("Supper failures: ",failures)
	get_tree().quit(int(failures>0))
