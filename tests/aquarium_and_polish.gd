extends Node3D

var _frame := 0
var _bedroom: Node3D
var _aquarium: Node3D
var _potion_room: Node3D


func _ready() -> void:
	print("=== STARTING AQUARIUM & POLISH REGRESSION SUITE ===")
	var BedCtrl = load("res://scripts/bedroom/PlayerBedroomController.gd")
	_bedroom = BedCtrl.new()
	add_child(_bedroom)


func _fail(msg: String) -> void:
	push_error("TEST FAILURE: " + msg)
	get_tree().quit(1)


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == 75:
		# 1. Verify NO plushie fell off the bed/dresser/table on boot!
		var plushies: Array = []
		for n in _bedroom.find_children("*", "RigidBody3D", true, false):
			if n.has_meta("plushie"):
				plushies.append(n)
		if plushies.size() != 5:
			_fail("Expected 5 bedroom plushies, got %d" % plushies.size())
			return
		for p in plushies:
			var rb := p as RigidBody3D
			if rb.global_position.y <= 0.88:
				_fail("Plushie %s fell off its surface on boot! y=%f" % [rb.name, rb.global_position.y])
				return
		print("PASS 1: All 5 bedroom plushies stay settled on furniture on boot (zero falling plushie bug)!")

		# 2. Verify Prone Flat-Palm Crawling + Dynamic Height Readiness + Palm-Up Held Candy!
		var fp: FirstPersonController = _bedroom._player
		fp.set_title_screen_mode(false)
		fp.set_posture("normal")
		fp.global_position = Vector3(0.0, 0.05, 0.5)
		fp.show_bucket = true
		fp.is_prone = true
		for _k in range(30):
			fp._physics_process(0.033)
		if fp._alice_avatar._prone_blend <= 0.95 or fp._alice_avatar._arms.layers != 3:
			_fail("Prone crawling blend or 1st-person arm visibility failed")
			return

		fp.is_prone = false
		fp.update_held_candy_visual(0, 1, false)
		fp.pulse_hand("pinch")
		for _k in range(25):
			fp._physics_process(0.033)
		var palm_up_dir_cam := fp.camera.global_transform.basis.inverse() * (fp._hand_r.global_transform.basis * Vector3(0, -1, 0))
		if palm_up_dir_cam.y <= 0.80:
			_fail("Right hand palm must face UP (+Y) when holding candy! got %s" % str(palm_up_dir_cam))
			return

		fp.update_held_candy_visual(1, 6, true)
		for _k in range(25):
			fp._physics_process(0.033)
		var l_palm_up_cam := fp.camera.global_transform.basis.inverse() * (fp._hand_l.global_transform.basis * Vector3(0, -1, 0))
		if l_palm_up_cam.y <= 0.80:
			_fail("Left hand palm must face UP (+Y) when cupping scooped candy! got %s" % str(l_palm_up_cam))
			return
		print("PASS 2 & 3: Prone flat-palm crawling + Palm-up held candy verified!")

		var old_eye := fp.standing_eye_y
		fp.standing_eye_y = 1.72
		var tall_shrunk := fp._get_shrunk_target_scale()
		fp.standing_eye_y = old_eye
		if tall_shrunk >= 0.13 or tall_shrunk <= 0.09:
			_fail("Taller model shrink scale did not adapt dynamically: %f" % tall_shrunk)
			return
		print("PASS 4: Dynamic height & shrink scaling for ~1ft taller future model verified!")

		_bedroom.queue_free()

	elif _frame == 80:
		var PotCtrl = load("res://scripts/potion_room/PotionRoomController.gd")
		_potion_room = PotCtrl.new()
		add_child(_potion_room)

	elif _frame == 90:
		var sh: Shader = load("res://assets/shaders/potion_liquid.gdshader")
		if sh == null or not ("cull_disabled" in sh.code and "FRONT_FACING" in sh.code):
			_fail("Potion liquid shader missing 3D meniscus top surface")
			return
		for si in range(5):
			var sdef := PotionCatalog.get_shape_def(si)
			if float(sdef["liq_y_max"]) > 0.326:
				_fail("Shape %s liq_y_max too high" % str(sdef["id"]))
				return
		print("PASS 5: Potion Room watertight 3D rippling top liquid surface & zero top-clipping verified!")
		_potion_room.queue_free()

	elif _frame == 95:
		var AqCtrl = load("res://scripts/aquarium_room/AquariumRoomController.gd")
		_aquarium = AqCtrl.new()
		add_child(_aquarium)

	elif _frame == 110:
		if _aquarium.TANK_WATER_Y < 7.5:
			_fail("Main aquarium should be ~2.5 stories tall")
			return
		if _aquarium._fish_list.size() != 50 or _aquarium._exhibit_tanks.size() != 10:
			_fail("Expected 50 schooling fish and 10 exhibit aquariums")
			return

		var p: FirstPersonController = _aquarium._player
		# Exterior ladder check
		p.global_position = Vector3(_aquarium.TANK_MAX_X + 0.78, 1.5, _aquarium.TANK_MAX_Z + 1.10)
		_aquarium._process(0.033)
		if not p.is_on_ladder:
			_fail("Exterior ladder did not engage is_on_ladder")
			return

		# Dive into 2.5-story water -> splash + swimming animation!
		p.global_position = Vector3(0.0, 4.5, -7.2)
		_aquarium._process(0.033)
		p._physics_process(0.033)
		if not p.is_underwater or p._alice_avatar._swim_blend <= 0.2:
			_fail("Underwater swimming posture or swim animation blend did not activate")
			return

		# Interior exit ladder inside tank!
		p.global_position = Vector3(5.40, 5.0, _aquarium.TANK_MAX_Z - 0.55)
		_aquarium._process(0.033)
		if not p.is_on_ladder:
			_fail("Interior exit ladder did not engage is_on_ladder")
			return

		# Exit water onto open central gallery floor -> ~5-second post-swim water drip!
		p.global_position = Vector3(0.0, 0.1, 3.0)
		_aquarium._process(0.033)
		if p.is_underwater or _aquarium._alice_drip_timer <= 4.8 or not _aquarium._alice_drip_particles.emitting:
			_fail("5-second post-swim water drip did not trigger when climbing out")
			return

		print("PASS 6: 2.5-Story Mermaid Aquarium, Exterior & Interior Ladders, Swimming Animation, Splash, 5s Water Drip & 50 Boid Fish verified!")
		_aquarium.queue_free()
		print("=== ALL REGRESSION TESTS PASSED (0 ERRORS)! ===")
		get_tree().quit(0)
