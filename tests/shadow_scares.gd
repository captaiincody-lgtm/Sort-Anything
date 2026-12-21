extends Node
## The shadow outside the bedroom: rare sightings in every fantasy room, the scripted scares
## at the story beats (lights stutter, she's there, lights out, the beat lands, lights back),
## plus the graphics-quality setting and the content note.

var failures := 0


func check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		push_error("FAIL " + what)
		print("  FAIL ", what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func load_room(path: String) -> Node:
	var room: Node = load(path).instantiate()
	add_child(room)
	await frames(6)
	return room


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return

	# ── rare sightings in every fantasy room (never in the garage) ──
	for path in ["res://scenes/PotionRoom.tscn", "res://scenes/AquariumRoom.tscn", "res://scenes/ButtonRoom.tscn",
			"res://scenes/BookshopRoom.tscn", "res://scenes/ArcadeRoom.tscn"]:
		var room := await load_room(path)
		var ph: PeripheralHaunt = null
		for c in room.find_children("*", "PeripheralHaunt", true, false):
			ph = c
		check(ph != null and ph.haunt.is_inside_tree() and ph.haunt.chance < 1.0 and ph.haunt.min_interval_sec >= 100.0,
			path.get_file() + ": she can turn up now and then, rarely")
		room.queue_free()
		await frames(3)
	var garage := await load_room("res://scenes/GarageRoom.tscn")
	check(garage.find_children("*", "PeripheralHaunt", true, false).is_empty(), "never in Dad's garage")
	garage.queue_free()
	await frames(3)

	# a lost roll pushes the next try back instead of showing her
	var h := ShadowHauntingController.new()
	add_child(h)
	h.chance = 0.0001
	h._cooldown = 0.0
	var cam := Camera3D.new()
	add_child(cam)
	h.update_haunting(0.016, cam, false)
	check(h._cooldown > 10.0, "a missed chance waits a while before trying again")
	h.queue_free()
	cam.queue_free()

	# ── the scripted scare in the aquarium: murky tank ──
	GameState.completed_rooms.erase("aquarium_gallery")
	var aq := await load_room("res://scenes/AquariumRoom.tscn")
	var tank: MurkyTank = aq._murky_tank
	check(not tank._murky, "the corner tank starts clean")
	var lights: Array = []
	for l in aq.find_children("*", "Light3D", true, false):
		if l.is_visible_in_tree():
			lights.append([l, l.light_energy])
	tank.turn()
	await frames(2)
	var scare: StoryScare = null
	for c in aq.find_children("*", "StoryScare", true, false):
		scare = c
	check(scare != null and StoryScare.active, "turning the tank plays the shadow scare")
	await frames(70)
	var shadow: Node3D = aq.find_child("StoryShadow", true, false)
	check(shadow != null and shadow.visible, "she's standing there while the lights are low")
	check(not tank._murky, "...and the water isn't murky yet")
	var any_dim := false
	for pair in lights:
		if is_instance_valid(pair[0]) and pair[0].light_energy < pair[1] * 0.5:
			any_dim = true
	check(any_dim, "the lights are down")
	await frames(150)
	check(not StoryScare.active and not is_instance_valid(scare), "the scare is over")
	check(tank._murky, "the lights come back on a murky tank")
	var restored := true
	for pair in lights:
		if is_instance_valid(pair[0]) and absf(pair[0].light_energy - pair[1]) > 0.01:
			restored = false
	check(restored, "every light is back to how it was")
	check(aq.find_child("StoryShadow", true, false) == null, "and she's gone")
	aq.queue_free()
	await frames(3)

	# ── graphics quality ──
	var room := await load_room("res://scenes/ArcadeRoom.tscn")
	var lamp: Light3D = null
	for l in room.find_children("*", "Light3D", true, false):
		if not (l is DirectionalLight3D) and l.shadow_enabled:
			lamp = l
			break
	var env: Environment = null
	for we in room.find_children("*", "WorldEnvironment", true, false):
		env = we.environment
	GraphicsQuality.apply(room, "low")
	check(get_tree().root.scaling_3d_scale < 0.7, "Low renders at a lower resolution")
	check(lamp == null or not lamp.shadow_enabled, "Low turns off lamp shadows")
	check(env == null or not env.ssao_enabled, "Low turns off ambient occlusion")
	GraphicsQuality.apply(room, "high")
	check(get_tree().root.scaling_3d_scale == 1.0, "High is full resolution")
	check(lamp == null or lamp.shadow_enabled, "High puts the lamp shadows back")
	check(env == null or env.ssao_enabled, "High puts ambient occlusion back")
	check(GraphicsQuality.cycle("high", 1) == "low" and GraphicsQuality.cycle("low", -1) == "high", "the setting cycles")
	GameState.set_graphics_quality("medium")
	GameState.graphics_quality = "high"
	GameState.load_game()
	check(GameState.graphics_quality == "medium", "the setting is saved")
	room.queue_free()
	await frames(3)

	# ── content note ──
	var note := ContentNote.show_if_needed(self)
	await frames(2)
	check(note != null and note.visible, "the content note shows at first launch")
	note._check.button_pressed = true
	note.close()
	await frames(2)
	check(GameState.content_note_hidden and ContentNote.show_if_needed(self) == null, "'don't show again' sticks")

	GraphicsQuality.apply(self, "high")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("shadow_scares: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures else 0)
