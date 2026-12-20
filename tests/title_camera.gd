extends Node
## Run with an empty profile. Optional capture folder for frame-by-frame review.
var failures := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var folder := OS.get_environment("TITLE_FRAMES")
	for action in ["new","continue"]:
		var room: PlayerBedroomController = preload("res://scenes/PlayerBedroom.tscn").instantiate()
		room.show_start_menu_on_ready = true
		add_child(room)
		for i in 6: await get_tree().process_frame
		var cam := room._title_cam
		var pov := room._player.camera
		check(cam.current and cam.cull_mask & 2 != 0, "Missing title hair")
		if action == "new":
			room._start_menu._new_btn.pressed.emit()
		else:
			check(not room._start_menu._load_btn.disabled, "Continue unavailable")
			room._start_menu._load_btn.pressed.emit()
		var close_frames := 0
		for frame in 240:
			if folder.is_empty():
				await get_tree().process_frame
			else:
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				image.save_jpg(folder.path_join("%s%03d.jpg" % [action,frame]),.975)
			if cam.current and cam.global_position.distance_to(pov.global_position) < .40:
				close_frames += 1
				check(cam.cull_mask == pov.cull_mask,"Hair visible on "+action)
			if not room._in_title_menu: break
		check(close_frames>0 and pov.current and pov.cull_mask & 2 == 0, "Incomplete transition")
		check(room._mirror_cam.cull_mask & 2 != 0, "Mirror lost Alice's head")
		room._player.set_mouse_captured(false)
		GameState.save_game()
		room.queue_free()
		for i in 4: await get_tree().process_frame
	print("Title camera checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
