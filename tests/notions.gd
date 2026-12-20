extends Node3D
## Use an empty profile. Exercise the real shop and pet prompts from inside the alcove.
var failures := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var room: ButtonRoomController = preload("res://scenes/ButtonRoom.tscn").instantiate()
	add_child(room)
	var p := room._player
	room.set_process(false)
	p.set_physics_process(false)
	p.set_process(false)
	p.set_mouse_captured(false)
	p.position = Vector3(-7.63, 0, Parlour.ENTRY.z)
	for i in 4: await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	for x in [-6.83, -7.2, -7.68, -8.42]:
		var foot := Vector3(x, 0, Parlour.ENTRY.z)
		var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.12, foot + Vector3.DOWN * 0.12, 1, [p.get_rid()]))
		check(not ground.is_empty(), "Missing floor at " + str(x))
	for y in [0.3, 1.58]:
		var entry := Vector3(-5, y, Parlour.ENTRY.z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(entry, entry + Vector3.LEFT * 5, 1, [p.get_rid()]))
		check(not hit.is_empty() and hit.collider.has_meta("grandma_shop") and hit.position.x < -8.7, "Blocked entry or missing counter")
	# Interaction checks run in _process, after the physics queries.
	await get_tree().process_frame
	var grandma := room.parlour.grandma
	grandma.update(0.1, Vector3.ZERO)
	check(grandma.eyes.visible and not grandma.lids.visible, "Eyes closed between blinks")
	grandma.update(1.6, Vector3.ZERO)
	check(not grandma.eyes.visible and grandma.lids.visible, "Blink missing")
	grandma.update(0.2, Vector3.ZERO)
	check(grandma.eyes.visible, "Eyes stayed shut after blink")
	p.camera.look_at(grandma.rabbit.global_position + Vector3.UP * 0.32)
	var pet := p.get_aim_ray(room.REACH)
	check(not pet.is_empty() and pet.collider.has_meta("white_rabbit"), "Rabbit unreachable")
	Input.action_press("interact")
	room._aim()
	Input.action_release("interact")
	grandma.update(0.1, p.position)
	check(grandma.rabbit.position.y > 0.8 and not room._ui_open, "Pat should trigger a hop")
	await get_tree().process_frame
	p.camera.look_at(grandma.head.global_position)
	Input.action_press("interact")
	room._aim()
	Input.action_release("interact")
	check(room._ui_open and room._shop_ui.visible, "E should open Grandma's shop")
	check(room._shop_ui._cards.size() == 5, "Missing button upgrades")
	room._shop_ui.close_shop()
	room._open_shop(true)
	check(room._ui_open and room._shop_ui.visible, "Phone ordering unavailable")
	room._shop_ui.close_shop()
	p.set_mouse_captured(false)
	# Drop against the base of the counter. The pile should stay on top of the rug.
	var bi := room.mgr.b_state.find(ButtonManager.S.LOOSE)
	check(room.mgr.pick(bi) == 1, "Couldn't pick a button for the drop test")
	room.mgr._process(1.0)
	p.camera.look_at(Vector3(-8.836, 0, Parlour.ENTRY.z))
	Input.action_press("secondary_action")
	room._aim()
	Input.action_release("secondary_action")
	room.mgr._process(1.0)
	var dest: Vector3 = room.mgr.b_pos[bi]
	check(room.mgr.held_total == 0 and dest.x > -8.79 and dest.x < -8.3 and dest.y >= 0.017, "Button lost under rug or counter")
	room.queue_free()
	for i in 4: await get_tree().process_frame
	print("Notions shop finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
