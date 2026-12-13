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


func check_outfit(id: String) -> void:
	check(player.current_outfit == id, "Wrong selection for " + id)
	check(player.get_node("AliceAvatar") == avatar, "Rig was replaced")
	check(piece("AliceFoundation").is_visible_in_tree(), id + " lost shared base")
	check(not piece("FittingLegs"), "Editor form in runtime model")
	check(piece("AliceFeet").visible == player.is_barefoot(), "Footsteps and outfit disagree")
	check(piece("AliceFeet").visible == (id in ["pajamas", "mermaid_diver"]), "Incorrect visible feet")
	for other in GameState.OUTFIT_DEFS:
		for suffix in ["_body", "_sleeves", "_headwear"]:
			if suffix == "_headwear" and other not in ["potion_witch", "halloween", "mermaid_diver"]:
				continue
			var item := piece(other + suffix)
			check(item != null and item.is_visible_in_tree() == (other == id), other + suffix + " visibility")
			if item and suffix == "_headwear":
				check(item.layers == 2, other + " headwear in first person")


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
	check(skeleton.get_bone_count() == 23, "Wrong bone count")
	check(head.layers == 2 and player.camera.cull_mask == 5, "Head visible in first person")
	check(head.find_blend_shape_by_name("Blink") >= 0, "Missing blink")
	check(anim.assigned_animation == "Idle", "No idle on the ground")
	var cuffs := player._hands_root.find_children("Sleeve_Cuff", "MeshInstance3D", true, false)
	check(cuffs.size() == 2, "Sorting cuffs missing")
	for id in GameState.OUTFIT_DEFS:
		player.set_outfit(id)
		check_outfit(id)
		for cuff in cuffs:
			check((cuff.material_override == null) == (id == "pajamas"), id + " sorting material")
		player.pulse_hand("scoop")
		await wait_frames(2)
		check(arms.layers == 2 and piece(id + "_sleeves").layers == 2, id + " sorting arms overlap")
		check(player._hands_root.visible, "Sorting hands missing")
		print("Checked ", id)
	player.set_outfit("unknown")
	check_outfit("pajamas")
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
	var hip := skeleton.find_bone("Hips")
	check(skeleton.get_bone_global_pose(hip).origin.y < 0.55, "Kneel did not lower skeleton")
	player.set_outfit("mermaid_diver")
	check_outfit("mermaid_diver")
	check(anim.assigned_animation == "Kneel", "Changing outfit reset the pose")
	Input.action_release("crouch")
	await wait_frames(45)
	check(anim.assigned_animation == "Idle", "Failed to release crouch")
	check(skeleton.get_bone_global_pose(hip).origin.y > 0.85, "Failed to stand up")
	check(arms.layers == 3 and piece("mermaid_diver_sleeves").layers == 3, "Side arms failed to return")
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
	var smile := head.find_blend_shape_by_name("Smile")
	check(smile >= 0 and head.get_blend_shape_value(smile) > 0.95, "Missing mirror smile")
	player.set_posture("normal")
	await wait_frames(60)
	check(avatar.position.length() < 0.005, "Posture offset persisted")
	player.queue_free()
	for child in SoundManager.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await wait_frames(8)
	print("Alice wardrobe failures = ", failures)
	get_tree().quit(1 if failures else 0)
