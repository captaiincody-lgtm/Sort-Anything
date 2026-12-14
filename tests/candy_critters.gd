extends Node3D
## Run after import with godot --headless --path . res://tests/candy_critters.tscn

var failures := 0


func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)


func check_look(record: Dictionary, body_name: String, palette: Texture2D) -> void:
	var body := record.node.find_child(body_name, true, false) as MeshInstance3D
	check(body != null, "Missing " + body_name)
	if body == null:
		return
	for surface in body.mesh.get_surface_count():
		var mat := body.get_active_material(surface)
		if record.idx == 0:
			check(mat is StandardMaterial3D, body_name + " lost original colors")
		else:
			check(mat is ShaderMaterial, body_name + " missing paint")
			if mat is ShaderMaterial:
				check(mat.get_shader_parameter("looks") == palette, body_name + " wrong palette")
				check(mat.get_shader_parameter("row_offset") == (record.idx - 1) * 0.5, body_name + " wrong look")


func _ready() -> void:
	# Build just the animals. No save, purchases or unlocked upgrades required.
	var room := GothicDecorAndCritters.new()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(room)
	room._build_bedroom_rats()
	room._build_cute_ceiling_jumping_spiders()
	check(room._rats.size() == 3 and room._spiders.size() == 3, "Missing critters")
	for rat in room._rats:
		check_look(rat, "VampireRat", room.RAT_LOOKS)
		check(not rat.bandana.visible, "Unhired rat wearing assignment bandana")
		rat.bucket_node.visible = true
		rat.state = "helper_deliver"
		if rat.idx == 1:
			rat.motion.pat()
		for tick in 20:
			rat.hop += 22.0 / 60.0
			rat.motion.rat(1.0 / 60.0, rat, false)
			var handle: Vector3 = rat.bucket_node.to_global(Vector3(0, 0.267, 0))
			check(handle.is_equal_approx(rat.node.to_global(rat.motion.mouth())), "Pail slipped")
	for rat in room._rats:
		var rig := rat.node.find_child("Skeleton3D", true, false) as Skeleton3D
		var closed := rig.get_bone_pose_scale(rig.find_bone("EyeR")).y < 0.1
		check(closed == (rat.idx == 1), "Pat reaction on wrong rat")
	for spider in room._spiders:
		check_look(spider, "PumpkinSpider", room.SPIDER_LOOKS)
		spider.pause = 3.0
		for tick in 52:
			spider.motion.spider(1.0 / 60.0, spider)
		var rig := spider.node.find_child("Skeleton3D", true, false) as Skeleton3D
		var left := rig.get_bone_pose_rotation(rig.find_bone("Shin0L")).get_angle()
		var right := rig.get_bone_pose_rotation(rig.find_bone("Shin0R")).get_angle()
		check(maxf(left, right) > 1.5 and minf(left, right) < 0.1, "Expected a one-legged wave")
		check(spider.node.basis.y.y < 0.0, "Spider lost ceiling orientation")
	print("Candy critter checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
