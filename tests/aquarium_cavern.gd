extends Node3D
## Big cavern tank, ladders, diving boards and first-person fixes.
## Run: godot --headless --path . res://tests/aquarium_cavern.tscn   (use a blank user data dir)

var failures := 0
var aq: AquariumRoomController


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error(msg)


func physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	aq = load("res://scenes/AquariumRoom.tscn").instantiate()
	add_child(aq)
	await physics(5)
	var p: FirstPersonController = aq._player

	# --- size: ~3x the old 15.2 x 7.6 x 6.2 tank, two stories below the gallery floor ---
	var vol := (aq.TANK_MAX_X - aq.TANK_MIN_X) * (aq.TANK_WATER_Y - aq.TANK_FLOOR_Y) * (aq.TANK_MAX_Z - aq.TANK_MIN_Z)
	var old := 15.2 * (7.82 - 0.22) * 6.2
	check(vol / old > 2.7 and vol / old < 3.3, "Tank should be ~3x bigger (got %.2fx)" % (vol / old))
	check(aq.TANK_FLOOR_Y <= -6.5, "Tank floor should be two stories below the gallery")
	check(aq.ROOM_CEIL_Y >= 13.5, "Ceiling should be raised a story")
	check(aq.get_node_or_null("Cavern/CoralPillar0") != null, "Missing coral pillar")
	check(aq.get_node("Cavern/BackCliff").material_override is ShaderMaterial, "Missing depth shading on back cliff")
	check(aq.find_children("Petal*", "MultiMeshInstance3D", true, false).size() >= 3, "Missing wall coral batches")
	check(aq._boards.size() == 2, "Missing diving board")
	for b in aq._boards:
		check(b["pivot"].find_children("*", "MeshInstance3D", true, false).size() > 0, "Board art must flex with the pivot")
	# Standing on the catwalk there must be headroom under the raised ceiling ribs.
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(aq.TANK_MAX_X + 0.78, aq.CATWALK_TOP_Y + 0.1, -8.4), Vector3(aq.TANK_MAX_X + 0.78, aq.CATWALK_TOP_Y + 2.4, -8.4))
	check(space.intersect_ray(q).is_empty(), "Something blocks the catwalk headroom")

	# --- fish stay out of the rock ---
	for k in 120:
		aq._update_boids_fish_ai(0.033)
	var inside := 0
	for i in aq._fish_list.size():
		var fp: Vector3 = aq._f_pos[i]
		if fp.z > aq.SHELF_BACK_Z - 0.2 and fp.y > aq.SHELF_UNDER_Y - 0.2 and fp.y < aq.SHELF_Y + 0.2:
			inside += 1
		for c in aq._rock_columns:
			if fp.y < c.w and Vector2(fp.x - c.x, fp.z - c.y).length() < c.z * 0.6:
				inside += 1
	check(inside == 0, "%d fish inside rock" % inside)

	# --- outside ladder: walk into it, climb, step off onto the deck ---
	p.global_position = Vector3(aq.TANK_MAX_X + 0.78, 0.1, aq.CATWALK_FRONT_Z + 0.9)
	p.rotation.y = 0.0
	await physics(5)
	Input.action_press("move_forward")
	var max_into := -INF
	var climbed := false
	for i in 600:
		await physics(1)
		max_into = maxf(max_into, -(p.global_position.z - (aq.CATWALK_FRONT_Z + 0.07)) if p.global_position.y < aq.CATWALK_TOP_Y - 0.5 else -INF)
		if p.global_position.y > aq.CATWALK_TOP_Y - 0.1 and p.is_on_floor() and not p.is_on_ladder:
			climbed = true
			break
	Input.action_release("move_forward")
	check(climbed, "Did not climb onto the catwalk (y=%.2f)" % p.global_position.y)
	check(max_into < -0.15, "Alice passed through the ladder while climbing (%.2f)" % max_into)
	check(p.global_position.z < aq.CATWALK_FRONT_Z, "Should have stepped onto the deck")

	# --- diving board: jump from the end launches her into the water ---
	p.global_position = Vector3(aq.TANK_MAX_X - 1.7, aq.CATWALK_TOP_Y + 0.3, aq.BOARD_Z)
	p.velocity = Vector3.ZERO
	await physics(20)
	var board: Dictionary = aq._boards[1]
	check(bool(board["on"]), "Board did not register Alice standing on it")
	var y0 := p.global_position.y
	p.velocity.y = p.jump_velocity
	await physics(1)
	var peak := y0
	var splashed := false
	for i in 240:
		await physics(1)
		peak = maxf(peak, p.global_position.y)
		if p.is_underwater:
			splashed = true
			break
	check(peak - y0 > 1.6, "Diving board launch too weak (%.2f m)" % (peak - y0))
	check(splashed, "Board launch should carry her into the water")

	# --- swimming camera sits at her eyes ---
	p.global_position = Vector3(-4.5, 3.0, -8.0)
	aq._active_ladder = {}
	await physics(30)
	var eye: Vector3 = p._alice_avatar.get_eye_local_position()
	check(p.is_underwater and p.head.position.distance_to(eye) < 0.12, "Swim camera should be tied to her eyes")

	# --- hands stay hidden while walking the gallery with the net up ---
	p.global_position = Vector3(0, 0.1, 5.0)
	await physics(30)
	Input.action_press("move_forward")
	await physics(20)
	check(p._alice_avatar._arms.layers == 2, "Arms visible in first person while holding the net")
	Input.action_release("move_forward")

	# --- golden bars ---
	check(CandyManager.GOLDEN_BAR_COINS == 125, "Golden bar reward should be a quarter of 500")

	print("Aquarium cavern checks finished with %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
