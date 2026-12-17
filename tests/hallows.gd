extends Node3D

var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _ready() -> void:
	var room := preload("res://scenes/CandyRoom.tscn").instantiate()
	add_child(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	# Mouse tunnels and secret rooms must not share the porch deck or its rails.
	for entrance in [Vector2(-1, -2.5), Vector2(-1, 3.60), Vector2(1, -2.80)]:
		for lane in [-0.06, 0.0, 0.06]:
			var start := Vector3(entrance.x * 6.02, 0.108, entrance.y + lane)
			var end := Vector3(entrance.x * 8.37, start.y, start.z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, 1))
			check(hit.is_empty(), "Blocked mouse hole at %s: %s" % [start, hit])
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(end, end + Vector3.DOWN, 1))
			check(not floor_hit.is_empty() and is_zero_approx(floor_hit.position.y), "Overlapping floor at %s" % end)
	var crawl := PhysicsRayQueryParameters3D.create(Vector3(4.1, 0.16, 0.65), Vector3(6.8, 0.16, 0.65), 1)
	check(space.intersect_ray(crawl).is_empty(), "Blocked crawl space")
	var photo: Vector3 = room._delivery_window._porch_photo_body.global_position
	for spot in [photo, Vector3(-8.45, 0.08, 0.20)]:
		var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.2, spot + Vector3.DOWN, 1))
		check(not deck.is_empty() and deck.collider.name == "PorchWalkableBounds", "Missing deck at %s" % spot)
	check(room._jars.size() == 18 and room._bags.size() == 7, "Lost sorting stations")
	for bag in room._bags:
		check(bag._visual.find_child("*", true, false) != null, "Missing bag model")
		bag.set_fill_ratio(0.0)
		check(not bag._candy_bed.visible, "Empty bag still looks full")
		bag.set_fill_ratio(1.0)
		check(bag._candy_bed.visible, "Bag refill")
	room._bags[0].shake_and_pour()
	check(room._bags[0]._wobble_t > 0, "Bag shake")
	var jar: CandyJar = room._jars[0]
	jar.assign_type(0)
	for i in int(CandyCatalog.get_by_index(0).count):
		jar.register_candy_added(true)
	check(jar.is_sealed and jar._lid_visual.visible, "Missing lid on full jar")
	jar.set_carried(true)
	check(jar.is_carried, "Jar pickup")
	jar.set_carried(false)
	jar.mark_delivered()
	check(jar.is_delivered and not jar._jar_visual.visible and not jar._lid_visual.visible and jar._collider.disabled, "Delivery left jar behind")
	print("Hallows checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
