extends Node3D
## Run after import with godot --headless --path . res://tests/alice_wardrobe.tscn

var failures := 0
var player: FirstPersonController
var avatar: Node3D


func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)


func wait_frames(count: int) -> void:
	for tick in count:
		await get_tree().physics_frame


func piece(id: String) -> GeometryInstance3D:
	return avatar.find_child(id, true, false) as GeometryInstance3D


func check_shrink_clearance() -> void:
	player.toggle_shrink_potion()
	await wait_frames(48)
	var height := player._capsule.height * player.scale.y
	check(height > 0.20 and height < 0.24, "Shrunken player must fit through mouse holes")
	var ceiling := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.1, 1.0)
	shape.shape = box
	ceiling.add_child(shape)
	ceiling.position = player.position + Vector3.UP * 1.80
	add_child(ceiling)
	await wait_frames(2)
	player.toggle_shrink_potion()
	check(player.is_shrunk, "Grew into a ceiling below Alice's new standing height")
	ceiling.queue_free()
	await wait_frames(2)
	player.toggle_shrink_potion()
	await wait_frames(48)
	check(not player.is_shrunk and is_equal_approx(player.scale.y, 1.0), "Failed to grow back in open space")


func check_outfit(id: String) -> void:
	check(player.current_outfit == id, "Wrong selection for " + id)
	check(player.get_node("AliceAvatar") == avatar, "Rig was replaced")
	check(piece("AliceFoundation").is_visible_in_tree(), id + " lost shared base")
	check(not piece("FittingLegs"), "Editor form in runtime model")
	check(piece("AliceFeet").visible == player.is_barefoot(), "Footsteps and outfit disagree")
	check(piece("AliceFeet").visible == (id in ["pajamas", "mermaid_diver"]), "Incorrect visible feet")
	for other in GameState.OUTFIT_DEFS:
		for suffix in ["_body", "_sleeves", "_headwear"]:
			if suffix == "_sleeves" and other == "mermaid_diver":
				check(piece(other + suffix) == null, "Mermaid wrist decorations still present")
				continue
			if suffix == "_headwear" and other not in ["potion_witch", "halloween", "mermaid_diver"]:
				continue
			var item := piece(other + suffix)
			check(item != null and item.is_visible_in_tree() == (other == id), other + suffix + " visibility")
			if item and suffix == "_headwear":
				check(item.layers == 2, other + " headwear in first person")


func foot_height(side: String) -> float:
	var sk := avatar.find_child("Skeleton3D", true, false) as Skeleton3D
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Foot." + side)).origin).y - player.global_position.y


func check_alive() -> void:
	"""Procedural locomotion, planted feet, landing squash, mannerisms & sneeze."""
	var sk := avatar.find_child("Skeleton3D", true, false) as Skeleton3D
	var hips := sk.find_bone("Hips")
	await wait_frames(30)
	check(absf(foot_height("L") - 0.16) < 0.05 and absf(foot_height("R") - 0.16) < 0.05, "Idle feet not planted on the floor")
	Input.action_press("move_right")
	await wait_frames(30)
	check(avatar.get_motion_state() == &"Walk", "No strafe gait")
	check(absf(avatar.loco.lower_yaw) > 0.05, "Strafing should twist the lower body toward travel")
	Input.action_release("move_right")
	Input.action_press("move_back")
	await wait_frames(30)
	check(avatar.loco.dir.z < -0.8, "Backpedal direction not tracked")
	Input.action_release("move_back")
	await wait_frames(40)
	Input.action_press("jump")
	await wait_frames(3)
	Input.action_release("jump")
	var lowest := 9.0
	for i in 70:
		await wait_frames(1)
		if player.is_on_floor():
			lowest = minf(lowest, sk.get_bone_global_pose(hips).origin.y)
	check(lowest < 1.0, "No landing squash")
	await wait_frames(40)
	var b = avatar.behavior
	var hand := sk.find_bone("Hand.L")
	var before := sk.get_bone_global_pose(hand).origin
	b._start(b._idle_action_named("cross"))
	await wait_frames(70)
	check(b.current_action() == "idle_cross", "Mannerism did not start")
	check(sk.get_bone_global_pose(hand).origin.distance_to(before) > 0.15, "Crossed arms did not move the hand")
	b._stop(true)
	b._start(b._act_sneeze(true))
	await wait_frames(30)
	check(b.current_action() == "sneeze", "Sneeze did not play")
	b._stop(true)
	await wait_frames(20)


func _ready() -> void:
	var floor_node := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_shape.position.y = -0.5
	floor_node.add_child(floor_shape)
	add_child(floor_node)
	player = FirstPersonController.new()
	player.show_bucket = true
	player.initial_outfit = "halloween"
	add_child(player)
	await wait_frames(12)
	avatar = player.get_node_or_null("AliceAvatar")
	check(avatar != null, "Missing wardrobe on spawn")
	if avatar == null:
		get_tree().quit(1)
		return
	check_outfit("halloween")
	var anim := avatar.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skeleton := avatar.find_child("Skeleton3D", true, false) as Skeleton3D
	var head := piece("AliceHead") as MeshInstance3D
	var arms := piece("AliceArms")
	check(skeleton.get_bone_count() > 23 and skeleton.find_bone("HairC0_0") > 22, "Hair chain bones missing")
	for b in ["Root", "Hips", "Spine", "Chest", "Neck", "Head", "Hair", "Thigh.L", "Skirt.R", "Hand.R"]:
		check(skeleton.find_bone(b) >= 0 and skeleton.find_bone(b) < 23, "Original bone moved: " + b)
	check(head.layers == 2 and player.camera.cull_mask == 5, "Head visible in first person")
	check(head.find_blend_shape_by_name("Blink") >= 0, "Missing blink")
	for shape in ["WinkL", "WinkR", "SmileL", "MouthOpen", "Grin", "Pucker", "TongueOut", "LookL", "LookD"]:
		check(head.find_blend_shape_by_name(shape) >= 0, "Missing face shape " + shape)
	check(anim.assigned_animation == "Idle", "No idle on the ground")
	check(absf(player._capsule.height - 1.85) < 0.01, "Incorrect standing clearance")
	check(absf(avatar.get_eye_local_position().y - 1.69) < 0.025, "Rig eye height out of range")
	check(absf(player.head.position.y - avatar.get_eye_local_position().y) < 0.02, "Camera missed eyes")
	var cuffs := player._hands_root.find_children("Sleeve_Cuff", "MeshInstance3D", true, false)
	var sleeves := player._hands_root.find_children("PJ_Sleeve", "MeshInstance3D", true, false)
	var wrists := player._hands_root.find_children("Bare_Wrist", "MeshInstance3D", true, false)
	check(cuffs.size() == 2, "Sorting cuffs missing")
	check(sleeves.size() == 2 and wrists.size() == 2, "Missing sorting forearms")
	for id in GameState.OUTFIT_DEFS.keys() + ["pajamas"]:
		player.set_outfit(id)
		check_outfit(id)
		var sleeveless: bool = id == "mermaid_diver"
		for part in cuffs + sleeves:
			check(part.visible == (not sleeveless), id + " sorting sleeve visibility")
			if not sleeveless:
				check((part.material_override == null) == (id == "pajamas"), id + " sorting material")
		for wrist in wrists:
			check(is_equal_approx(wrist.scale.z, 0.34 / 0.105 if sleeveless else 1.0), id + " wrist length")
		player.pulse_hand("scoop")
		await wait_frames(2)
		check(arms.layers == 2 and (sleeveless or piece(id + "_sleeves").layers == 2), id + " sorting arms overlap")
		check(player._hands_root.visible, "Sorting hands missing")
		print("Checked ", id)
	player.set_outfit("unknown")
	check_outfit("pajamas")
	await check_alive()
	Input.action_press("move_forward")
	await wait_frames(18)
	check(anim.assigned_animation == "Walk", "No walk")
	player.set_outfit("casual_goth")
	check_outfit("casual_goth")
	Input.action_press("crouch")
	await wait_frames(28)
	check(anim.assigned_animation == "CrouchWalk", "No crouch walk")
	Input.action_release("move_forward")
	await wait_frames(28)
	check(anim.assigned_animation == "Kneel", "No kneel")
	check(absf(player._capsule.height - 1.38) < 0.015, "Incorrect crouch clearance")
	var hip := skeleton.find_bone("Hips")
	check(skeleton.get_bone_global_pose(hip).origin.y < 0.55, "Kneel did not lower skeleton")
	player.set_outfit("mermaid_diver")
	check_outfit("mermaid_diver")
	check(anim.assigned_animation == "Kneel", "Changing outfit reset the pose")
	Input.action_release("crouch")
	await wait_frames(45)
	check(anim.assigned_animation == "Idle", "Failed to release crouch")
	check(skeleton.get_bone_global_pose(hip).origin.y > 0.85, "Failed to stand up")
	check(arms.layers == 3 and avatar._sleeves == null, "Bare arms failed to return")
	Input.action_press("jump")
	await wait_frames(5)
	check(anim.assigned_animation == "Airborne", "No jump")
	Input.action_release("jump")
	player.set_looking_in_mirror(true)
	var clips := {"bed_sit": "BedSit", "bed_lay": "BedLay", "chair_scoot": "Chair", "tummy_puzzle": "Puzzle", "prone_crawl": "Puzzle"}
	for mode in clips:
		player.set_posture(mode)
		await wait_frames(20)
		check(anim.assigned_animation == clips[mode], mode + " pose missing")
		check_outfit("mermaid_diver")
		check(avatar.transform.is_finite(), mode + " invalid transform")
		var pelvis: Vector3 = avatar.get_bone_local_position(hip, Vector3.ZERO)
		var expected_y := {"bed_sit": 0.10, "bed_lay": 0.19, "chair_scoot": 0.57, "tummy_puzzle": 0.13, "prone_crawl": 0.14}
		check(absf(pelvis.y - expected_y[mode]) < 0.035, mode + " pelvis missed its support")
	var smile := head.find_blend_shape_by_name("Smile")
	check(smile >= 0 and head.get_blend_shape_value(smile) > 0.2, "Missing mirror smile")
	player.set_posture("normal")
	await wait_frames(60)
	check(avatar.position.length() < 0.005, "Posture offset persisted")
	await check_shrink_clearance()
	player.queue_free()
	for child in SoundManager.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await wait_frames(8)
	print("Alice wardrobe failures = ", failures)
	get_tree().quit(1 if failures else 0)
