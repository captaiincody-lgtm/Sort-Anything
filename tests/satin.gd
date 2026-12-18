extends Node3D
## Exercise the real interaction bindings in an isolated profile.
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func interact(room: PlayerBedroomController, target: Node3D, point: Vector3, offset: Vector3) -> void:
	var eye := room._player.camera
	eye.global_position = point + offset
	eye.look_at(point)
	await get_tree().process_frame
	check(room._player.get_aim_ray(4.5).get("collider") == target, "Cannot aim at " + target.name)
	Input.action_press("interact")
	room._process(.016)
	Input.action_release("interact")
	await get_tree().process_frame


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var room: PlayerBedroomController = preload("res://scenes/PlayerBedroom.tscn").instantiate()
	room.show_start_menu_on_ready = false
	add_child(room)
	room._player.set_physics_process(false)
	room._player.set_process(false)
	room.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var guitar := room._guitar_node.get_parent() as Node3D
	await interact(room, guitar, guitar.global_position + Vector3.UP * .37, Vector3(1, .72, .12))
	check(room._guitar_shake_t > 0, "Strum failed")
	var mug := room.get_node("DeskGothMug") as Node3D
	for i in 4:
		await interact(room, mug, mug.global_position + Vector3.UP * .09, Vector3(-.13, .43, .6))
		check(is_equal_approx(room._iced_coffee.position.y, -.026 * mini(i+1, 3)), "Coffee level")
	var web := room._dream_catcher
	var fan := web.get_parent() as Node3D
	await interact(room, fan, web.global_position + Vector3.DOWN * .32, Vector3(.13, -1.69, .44))
	check(room._fan_speed_idx == 2, "Fan speed")
	check(web.get_node("Feather0").rotation != web.get_node("Feather2").rotation, "Feather pivots")
	for mesh in room.get_node("FullBodyMirrorFrame").find_children("*", "MeshInstance3D", true, false):
		check(mesh.layers == 4 and (mesh.layers & room._mirror_cam.cull_mask) == 0, "Mirror feedback")
	for item in room._laundry_root.get_children():
		await interact(room, item, item.global_position + Vector3.UP * .08, Vector3(.08, 1.15, .26))
	await get_tree().process_frame
	check(room._laundry_root.get_child_count() == 0, "Tidy failed")
	room.queue_free()
	await get_tree().process_frame
	var candy := preload("res://scenes/CandyRoom.tscn").instantiate()
	add_child(candy)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var bed := candy.get_node("HalloweenPlushGothBed") as StaticBody3D
	for doll in ["bramble", "cinder"]:
		var toy := bed.get_node(doll) as Node3D
		check(toy.global_basis.z.dot(Vector3.LEFT) > .9, "Turned away " + doll)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(bed.position + Vector3.UP * 2, bed.position, 1))
	check(hit.get("collider") == bed and is_equal_approx(hit.position.y, .82), "Mattress surface")
	for dz in [-.5, .0, .5]:
		var start := bed.position + Vector3(-1.25, .365, dz)
		check(space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + Vector3.RIGHT * 2.42, 1)).is_empty(), "Under-bed clearance")
	print("Satin checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
