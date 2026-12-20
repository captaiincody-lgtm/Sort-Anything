extends Node3D
## Test the original save layout, physical targets, sorting and furniture clearances.
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	GameState.button_room_state = {
		"jars": [{"type": 7, "jar": 0, "count": 746}, {"type": 12, "jar": 12, "count": 745}],
		"poured_tins": [2],
	}
	var room: ButtonRoomController = preload("res://scenes/ButtonRoom.tscn").instantiate()
	add_child(room)
	var m := room.mgr
	var p := room._player
	room.set_process(false)
	p.set_physics_process(false)
	p.set_process(false)
	p.set_mouse_captured(false)
	p.position = Vector3(0, 0, -4.2)
	for i in 5: await get_tree().physics_frame
	await get_tree().process_frame
	check(m.tins[2].poured and m.jars[0]._award.visible and m.jars[0].type_idx == 7, "Legacy assignment lost")
	check(GameState.button_sorted == 1491 and m.jars[12].count == 745, "Bad legacy total")
	check(room._hud._view._sets.text == "1 / 25 drawers", "Drawer HUD")
	for drawer in m.jars:
		p.camera.look_at(drawer.global_position + Vector3(0, 0.19, 0.25))
		check(p.get_aim_ray(room.REACH).get("collider") == drawer, "Can't reach drawer %d" % drawer.index)
	var table_count := 0
	var on_table := -1
	var last_star := -1
	for i in m.total:
		if m.b_type[i] == 12 and m.b_state[i] != ButtonManager.S.JARRED:
			last_star = i
		var pos := m.b_pos[i]
		if m.b_state[i] == ButtonManager.S.LOOSE and is_equal_approx(pos.y, 0.757):
			table_count += 1
			on_table = i
			check(Parlour.tea_clear(Vector2(pos.x, pos.z), 0.05), "Button under porcelain")
	check(table_count == 220 and m._tea_spots.size() >= table_count, "Missing place settings")
	if on_table >= 0:
		m.pick(on_table)
		m._process(1.0)
		m.drop_active(room.parlour.cake.position, Rect2(), true)
		m._process(1.0)
		var end := m.b_pos[on_table]
		check(Parlour.tea_clear(Vector2(end.x, end.z), 0.05), "Dropped under cake")
	if last_star >= 0:
		if m.b_state[last_star] == ButtonManager.S.IN_TIN:
			m.pour_tin(m.tins[m.b_tin[last_star]])
			m._process(2.0)
		check(m.pick(last_star) == 1, "Missing last star")
		m._process(1.0)
		check(m.deposit(m.jars[4]) == 0, "Duplicate drawer")
		var target := m.jars[12]
		p.camera.look_at(target.global_position + Vector3(0, 0.19, 0.25))
		var before := target.mouth_world()
		room._aim()
		target._process(0.25)
		check(target.mouth_world().z > before.z + 0.15, "Drawer did not open")
		Input.action_press("interact")
		room._aim()
		Input.action_release("interact")
		check(target.incoming == 1 and target.full(), "Last slot not reserved")
		check(m.export_state().jars[1].count == 746, "Mid-flight save")
		m._process(0.5)
		check(target.count == 746 and target._award.visible and target.incoming == 0, "Incomplete drawer")
		check(GameState.button_thimbles == 51 and GameState.has_badge("button_jar"), "Completion reward")
		check(room._hud._view._sets.text == "2 / 25 drawers", "Completion HUD")
		target._process(0.6)
		target._process(0.6)
		check(target.mouth_world().is_equal_approx(before), "Drawer didn't close")
	else:
		check(false, "Star not found")
	room.queue_free()
	for i in 4: await get_tree().process_frame
	print("Sewing cabinet checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
