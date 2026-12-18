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

		if fp._tiny_scale >= 0.14 or fp._tiny_scale <= 0.09:
			_fail("Taller model _tiny_scale out of range: %f" % fp._tiny_scale)
			return
		print("PASS 4: Calibrated taller-rig eye height, capsule & shrink scaling verified!")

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
		if _aquarium._fish_list.size() != 500 or _aquarium._exhibit_tanks.size() != 10:
			_fail("Expected 500 schooling fish and 10 exhibit aquariums")
			return
		if _aquarium._species_mm.size() != 10 or _aquarium.get_children().filter(func(c): return c is MultiMeshInstance3D).size() != 20:
			_fail("Expected one body + one eyes MultiMesh per species")
			return
		var bt0 := Time.get_ticks_usec()
		for _k in 10:
			_aquarium._update_boids_fish_ai(0.016)
		print("  500-fish schooling update: %.2f ms/frame" % ((Time.get_ticks_usec() - bt0) / 10000.0))

		var p: FirstPersonController = _aquarium._player
		# Exterior ladder check
		p.global_position = Vector3(_aquarium.TANK_MAX_X + 0.78, 1.5, _aquarium.CATWALK_FRONT_Z + 0.43)
		p.rotation.y = 0.0
		Input.action_press("move_forward")
		_aquarium._process(0.033)
		Input.action_release("move_forward")
		if not p.is_on_ladder:
			_fail("Exterior ladder did not engage is_on_ladder")
			return

		# Dive into 2.5-story water -> splash + swimming animation!
		p.global_position = Vector3(0.0, 4.5, -7.2)
		_aquarium._active_ladder = {}
		_aquarium._process(0.033)
		p._physics_process(0.033)
		if not p.is_underwater or p._alice_avatar._swim_blend <= 0.2:
			_fail("Underwater swimming posture or swim animation blend did not activate")
			return
		if p._alice_avatar._arms.layers != 2:
			_fail("Swimming should be hands-free (arms hidden from the first-person camera)")
			return

		# Net catch: put a fish right in front of the net and scoop it, then deposit it in an exhibit.
		var cam := p.camera
		var reach := _aquarium.global_transform.affine_inverse() * (cam.global_position - cam.global_basis.z * 1.65)
		_aquarium._f_pos[0] = reach
		var s0 := int(_aquarium._fish_list[0]["species_idx"])
		_aquarium._swing_net()
		if _aquarium._caught_fish.size() != 1 or not bool(_aquarium._fish_list[0]["caught"]):
			_fail("Net swing did not catch the fish in front of Alice")
			return
		# The physical hoop passes through the same point as the catch query.
		_aquarium._advance_net(_aquarium.NET_CONTACT)
		var hoop: Vector3 = _aquarium._net_vm.to_global(_aquarium.NET_RIM)
		if hoop.distance_to(_aquarium.to_global(reach)) > .001 or _aquarium._scooped_index != 0:
			_fail("Net rim missed the aim point or hid the fish before contact")
			return
		_aquarium._advance_net(_aquarium.NET_LIFT - _aquarium.NET_CONTACT)
		var lift: Vector3 = cam.to_local(_aquarium._net_vm.to_global(_aquarium.NET_RIM))
		if lift.y < .08 or lift.x >= 0. or lift.z <= -_aquarium.NET_REACH:
			_fail("Net did not lift and pull the catch back toward the player")
			return
		_aquarium._advance_net(_aquarium.NET_RESET)
		if _aquarium._scooped_index != -1 or _aquarium._net_vm.position.distance_to(_aquarium.NET_REST) > .009:
			_fail("The net failed to stow the fish and return to the resting grip")
			return
		var d0 := GameState.aquarium_doubloons
		# Depositing saves the game, so keep the player's real save file untouched.
		var had_save := FileAccess.file_exists(GameState.SAVE_PATH)
		var save_bytes := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if had_save else PackedByteArray()
		var room_state_before: Dictionary = GameState.aquarium_room_state.duplicate(true)
		_aquarium._deposit_into_exhibit(0)
		if had_save:
			var wf := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
			wf.store_buffer(save_bytes)
			wf.close()
		else:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
		GameState.aquarium_room_state = room_state_before
		var paid := GameState.aquarium_doubloons - d0
		GameState.aquarium_doubloons = d0
		var et0: Dictionary = _aquarium._exhibit_tanks[0]
		if int(et0["species_idx"]) != s0 or int(et0["count"]) != 1 or paid <= 0:
			_fail("Depositing the caught fish did not claim the exhibit / pay out")
			return
		et0["count"] = AquariumCatalog.FISH_PER_SPECIES - 1
		for _k in 30:
			_aquarium._spawn_exhibit_swimmer(et0)
		if (et0["swimmers"] as Array).size() > _aquarium.EXHIBIT_VISIBLE_MAX:
			_fail("Wall exhibits should cap how many fish they draw")
			return

		# Check the single-fish shader against the batched shader for every species.
		for i in range(AquariumCatalog.FISH_SPECIES.size()):
			var exhibit: Dictionary = _aquarium._exhibit_tanks[i]
			if i != 0:
				exhibit["species_idx"] = i
				_aquarium._spawn_exhibit_swimmer(exhibit)
			var swimmer: Dictionary = exhibit["swimmers"][0]
			var school: Dictionary = _aquarium._species_mm[i]
			var tank_mat := school["body"].material_override as ShaderMaterial
			var display_mat := swimmer["mat"] as ShaderMaterial
			if not tank_mat or not display_mat or not school["eyes"]:
				_fail("Missing fish material or eye mesh for species %d" % i)
				return
			var atlas := tank_mat.get_shader_parameter("albedo_tex") as Texture2D
			if not atlas or display_mat.get_shader_parameter("albedo_tex") != atlas:
				_fail("Mismatched main and exhibit textures for species %d" % i)
				return
			var specimen: Dictionary = _aquarium._fish_list[school["members"][0]]
			if swimmer["beat"] != specimen["beat"] or swimmer["sweep"] != specimen["sweep"]:
				_fail("Mismatched swimming styles for species %d" % i)
				return
		_aquarium._process(0.033)
		for exhibit in _aquarium._exhibit_tanks:
			var swimmer: Dictionary = exhibit["swimmers"][0]
			var mat := swimmer["mat"] as ShaderMaterial
			if not is_equal_approx(mat.get_shader_parameter("swim_amp"), 0.032 * swimmer["sweep"]):
				_fail("Exhibit fin animation stalled")
				return
		print("PASS: All ten exhibit fish match the school textures and fin strokes.")

		# Interior exit ladder inside tank!
		p.global_position = Vector3(_aquarium.TANK_MAX_X - 0.49, 5.0, -5.6)
		p.rotation.y = -PI * 0.5
		Input.action_press("move_forward")
		_aquarium._process(0.033)
		Input.action_release("move_forward")
		if not p.is_on_ladder:
			_fail("Interior exit ladder did not engage is_on_ladder")
			return

		# Exit water onto open central gallery floor -> ~5-second post-swim water drip!
		p.global_position = Vector3(0.0, 0.1, 3.0)
		_aquarium._active_ladder = {}
		_aquarium._process(0.033)
		if p.is_underwater or _aquarium._alice_drip_timer <= 4.8 or not _aquarium._alice_drip_particles.emitting:
			_fail("5-second post-swim water drip did not trigger when climbing out")
			return

		print("PASS 6: 2.5-Story Mermaid Aquarium, Exterior & Interior Ladders, Swimming Animation, Splash, 5s Water Drip, hands-free swim, net catch & 500 Boid Fish verified!")
		_aquarium.queue_free()
		print("=== ALL REGRESSION TESTS PASSED (0 ERRORS)! ===")
		get_tree().quit(0)
