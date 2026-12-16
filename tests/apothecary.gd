extends Node3D

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)


func check_bubble_path(mat: ShaderMaterial) -> void:
	var widths: PackedFloat32Array = mat.get_shader_parameter("inner_radius")
	check(widths.size() == 17, "Missing bubble profile")
	for width in widths:
		check(is_finite(width) and width > .03 and width < 1., "Invalid bubble clearance")


func check_volume(liquid: PotionLiquid) -> void:
	var field := liquid.bubbles
	var batch := field.multimesh
	check(field.is_visible_in_tree(), "Missing submerged geometry")
	check(batch.mesh is SphereMesh and batch.instance_count > 1, "Expected instanced spheres")
	check(is_equal_approx(field.get_instance_shader_parameter("fill_fraction"),
		liquid.surface.get_shader_parameter("fill_fraction")), "Bubble fill differs from liquid")
	# The dummy renderer returns identity transforms for every GPU instance.
	# Run readback on a graphics device and test simulation state on both paths.
	if DisplayServer.get_name() != "headless":
		var bounds := AABB(batch.get_instance_transform(0).origin, Vector3.ZERO)
		for i in batch.instance_count:
			bounds = bounds.expand(batch.get_instance_transform(i).origin)
		check(bounds.size.x > 1. and bounds.size.z > 1. and bounds.size.y > .8, "Flat bubble field")
	liquid.set_tilt(Vector2(.4,-.2))
	check(field.get_instance_shader_parameter("slosh_tilt") == Vector2(.4,-.2), "Bubble tilt mismatch")


func _ready() -> void:
	for i in PotionCatalog.VIAL_SHAPES.size():
		var from := PotionVial.new()
		var to := PotionVial.new()
		var layers: Array[int] = [2,3]
		from.setup(layers,Vector3.ZERO,i)
		to.setup([],Vector3.RIGHT,i)
		add_child(from)
		add_child(to)
		check(to.pour_from(from)==1 and to.top_color()==3,"Wrong dose transferred")
		check(not to.can_receive_from(from),"Mixed a mismatched dose")
		check(is_equal_approx(to._liquid_mat.get_shader_parameter("fill_fraction"),1.0/to.max_layers),"Incorrect dose height")
		check(to._visual_root.find_child("BlownGlass",true,false)!=null,"Glass missing")
		check_bubble_path(to._liquid_mat)
		check_volume(to._liquid_node)
		check(to._liquid_node.bubbles.multimesh == from._liquid_node.bubbles.multimesh, "Sphere batch duplicated")
		to.empty_all()
		check(not to._liquid_node.bubbles.is_visible_in_tree(),"Empty vial shows bubbles")
		check(not to._liquid_node.visible,"Empty vial shows liquid")
		from.queue_free()
		to.queue_free()
	for i in PotionCatalog.POTIONS.size():
		var vessel := GiantCollectorVial.new()
		vessel.setup(i,Vector3.ZERO,0,160)
		add_child(vessel)
		check(not vessel._fill_mesh.visible and not vessel.is_assigned(),"Collector should be empty")
		check_bubble_path(vessel._fill_mat)
		vessel.assign_type((i+3)%8)
		check(vessel.add_purified_potion(4)==4,"Deposit failed")
		check(is_equal_approx(vessel._fill_mat.get_shader_parameter("fill_fraction"),.025),"First deposit too high")
		check(vessel.add_purified_potion(160)==156 and vessel.is_complete(),"Collector overflow")
		check_volume(vessel._fill_mesh)
		check(vessel._fill_mesh.mesh==PotionCatalog.profile(PotionCatalog.get_by_index(i)),"Profile mismatch")
		vessel.queue_free()
	await get_tree().process_frame
	print("Apothecary failures = ",failures)
	get_tree().quit(int(failures>0))
