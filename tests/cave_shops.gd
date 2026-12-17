extends Node3D

var failures := 0

func check(ok: bool, detail: String) -> void:
	if not ok:
		push_error(detail)
		failures += 1


func _ready() -> void:
	for id in ["CandyRoom","PotionRoom","AquariumRoom"]:
		var room: Node3D = load("res://scenes/"+id+".tscn").instantiate()
		add_child(room)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var cave: CaveShop = room.get_node("CaveShop")
		var player: FirstPersonController = room._player
		player.set_physics_process(false)
		player.set_process(false)
		var origin := cave.global_position
		var space := get_world_3d().direct_space_state
		for i in range(-5,10):
			var at := origin+Vector3(0,0,.2*i)
			var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.3,at-Vector3.UP*.2,1)
			var floor_hit := space.intersect_ray(ray)
			check(not floor_hit.is_empty() and absf(floor_hit.position.y)<.01,id+" floor at "+str(i))
		player.global_position = origin + Vector3(0,.02,-1.05)
		var collision := player.move_and_collide(Vector3(0,0,2.43))
		check(not collision,id+" entrance blocked")
		collision = player.move_and_collide(Vector3(0,0,1.4))
		check(collision and collision.get_collider().has_meta("cave_shop"),id+" counter is solid")
		player.global_position = origin+Vector3(0,.02,.86)
		player.camera.global_position = origin+Vector3(0,1.55,.86)
		for h in [.55,1.64]:
			player.camera.look_at(origin+Vector3(0,h,2.98))
			var hit := player.get_aim_ray(4.4,5)
			check(hit.has("collider") and hit.collider.has_meta("cave_shop"),id+" aim at "+str(h))
		await get_tree().process_frame
		Input.action_press("interact")
		room._process(.016)
		Input.action_release("interact")
		check(room._ui_open and room._shop_ui.visible and player.input_locked,id+" in-person shop")
		if id=="CandyRoom":
			check(not room._on_phone and not room._on_cell_phone and room._phone_handset.visible,"Patch picked up the phone")
			check(room._shop_ui._title.text.contains("Patch"),"Wrong shop heading")
		else:
			check(not room._phone._is_out,id+" cell phone appeared")
		room._shop_ui.close_shop()
		check(not room._ui_open and not player.input_locked,id+" input never unlocked")
		room._open_shop(true)
		check(room._shop_ui.visible,id+" mobile shop")
		if id=="CandyRoom":
			check(room._on_cell_phone and room._shop_ui._title.text.contains("555"),"Hotline not restored")
		else:
			check(room._phone._is_out,id+" missing phone")
		room._shop_ui.close_shop()
		if id=="CandyRoom":
			room._open_shop()
			check(room._on_phone and not room._phone_handset.visible,"Landline did not connect")
			room._shop_ui.close_shop()
			check(room._phone_handset.visible,"Missing handset")
		print(id," shop checked, cumulative failures ",failures)
		room.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("Cave shops finished with ",failures," failures")
	get_tree().quit(1 if failures else 0)
