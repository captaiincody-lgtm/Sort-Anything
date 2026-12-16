extends Node3D
## Run after import with godot --headless --path . res://tests/alice_room.tscn

var failures := 0
var room: PlayerBedroomController


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ready() -> void:
	room = preload("res://scenes/PlayerBedroom.tscn").instantiate()
	room.show_start_menu_on_ready = false
	add_child(room)
	await get_tree().physics_frame
	check(room._trinket_spots.size() == 18, "Missing trinket positions")
	check(room._shadow_haunt.candidate_spots.size() == 4, "Missing peripheral haunt positions")
	var photo := room.get_node_or_null("UnderbedShadowPhoto") as StaticBody3D
	check(photo != null and photo.has_meta("underbed_photo"), "Photo interaction missing")
	for clue in ["UnderbedHelpScrawl", "UnderdeskTally"]:
		var mark := room.get_node_or_null(clue) as MeshInstance3D
		check(mark != null and mark.is_visible_in_tree(), "Missing " + clue)
	for bank in [room.get_node("DresserDrawers"),room.get_node("BedsideDrawers")]:
		for tray in bank.get_children():
			var target: Vector3 = tray.global_position
			var forward: Vector3 = tray.global_basis.z
			var query := PhysicsRayQueryParameters3D.create(target+forward*.85,target-forward*.04)
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			check(hit.get("collider") == tray, "Blocked drawer front " + tray.name)
			BedroomDetails.slide(tray)
			await get_tree().create_timer(.43).timeout
			check(tray.position.z > .30, "Drawer did not extend")
			BedroomDetails.slide(tray)
			await get_tree().create_timer(.43).timeout
			check(is_zero_approx(tray.position.z), "Drawer did not shut")
	# The new trim must move with the old hinges.
	room._closet_open = true
	await get_tree().create_timer(0.6).timeout
	for pivot in [room._closet_door_n_pivot, room._closet_door_s_pivot]:
		check(absf(pivot.rotation_degrees.y) > 150, "Wardrobe did not open")
		check(not pivot.find_children("*", "MeshInstance3D", true, false).is_empty(), "Missing door")
	room._closet_open = false
	room._toggle_ceiling_light()
	room._toggle_bedside_lamp()
	room._toggle_fairy_lights()
	check(room._details.is_processing(), "Twinkle mode did not start")
	room._toggle_fairy_lights()
	check(not room._details._string.visible and not room._lamp_light.visible and not room._ceiling_light.visible, "Lights stayed on")
	room._hud_layer.hide()
	room._lay_and_sleep()
	var observed := false
	var deadline := Time.get_ticks_msec() + 15000
	while room._sleeping and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if not observed and room._shadow_haunt.is_showing() and room._sleep_fade.color.a < 0.02:
			observed = true
			check(room._player.camera.is_position_in_frustum(room._shadow_haunt._entity.global_position + Vector3.UP), "Shadow outside the waking camera")
	check(observed, "Shadow never appeared between blinks")
	check(not room._sleeping and not room._player.input_locked and not room._shadow_haunt.is_showing(), "Wake sequence failed to clear")
	room._toggle_fairy_lights()
	check(room._details._string.visible and not room._details.is_processing(), "Steady lights failed to return")
	room.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("Bedroom checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
