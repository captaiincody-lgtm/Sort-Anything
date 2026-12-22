extends Node
## Playtest feedback round: delivered-jar labels, taking a candy back out of a jar, telling the
## spiders what to web, glowing tanks and drawers for what Alice holds, the aquarium Water Door,
## and the per-room "How this room works" cards.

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

	# ── Candy room ──
	var candy := await load_room("res://scenes/CandyRoom.tscn")
	var mgr: CandyManager = candy._candy_mgr
	var jar: CandyJar = candy._jars[0]
	var t := 0
	var grabbed := 0
	for cid in mgr.total_candies:
		if mgr.c_type[cid] == t and mgr.c_state[cid] == CandyManager.State.LOOSE:
			mgr._start_fly_to_bucket(cid)
			grabbed += 1
			if grabbed == 4:
				break
	await frames(20)
	var poured := mgr.deposit_into_jar(jar, 24)
	await frames(20)
	check(poured == 4 and jar.filled_count == 4 and mgr.bucket_total == 0, "four candies poured into a jar")
	var sorted_before := GameState.halloween_sorted
	var got := mgr.take_one_from_jar(jar)
	await frames(20)
	check(got == 1 and jar.filled_count == 3 and mgr.bucket_total == 1 and mgr.get_active_bucket_type() == t,
		"[RMB] on a jar takes one candy back into Alice's hand")
	check(GameState.halloween_sorted == sorted_before - 1, "the sorted count goes back down by one")
	check(mgr.take_one_from_jar(candy._jars[1]) == -1, "an empty jar has nothing to give")

	# spiders
	var decor: GothicDecorAndCritters = candy._decor
	var hits := candy.find_children("SpiderHit", "StaticBody3D", true, false)
	check(hits.size() == 3 and hits[0].has_meta("ceiling_spider"), "each ceiling spider can be aimed at")
	var nm := decor.assign_spider_candy_type(1, t)
	check(nm != "" and decor.get_spider_assigned_type(1) == t, "a spider can be told which candy to web")
	decor.assign_spider_candy_type(1, -1)
	check(decor.get_spider_assigned_type(1) == -1, "...or left to choose for herself")

	# delivered label
	var lid: int = jar._label_id
	var e: Dictionary = jar._world_labels._entries[lid]
	check(bool(e["visible_flag"]), "a jar with candy shows its count")
	jar.mark_delivered()
	check(not bool(e["visible_flag"]), "a delivered jar leaves no DELIVERED label floating behind")
	candy.queue_free()
	await frames(3)

	# ── Aquarium: glow + Water Door ──
	var aq := await load_room("res://scenes/AquariumRoom.tscn")
	aq._assign_exhibit_species(2, 4)
	aq._caught_fish.append(4)
	aq.update_match_glows()
	var g2: MatchGlow = aq._exhibit_tanks[2]["glow"]
	var g5: MatchGlow = aq._exhibit_tanks[5]["glow"]
	check(g2.is_on(), "the exhibit for a fish in the basket glows")
	var others_on := 0
	for ti in aq._exhibit_tanks.size():
		if ti != 2 and (aq._exhibit_tanks[ti]["glow"] as MatchGlow).is_on():
			others_on += 1
	check(others_on == 0, "...and no other exhibit does")
	aq._caught_fish.append(7)
	aq.update_match_glows()
	others_on = 0
	for ti in aq._exhibit_tanks.size():
		if ti != 2 and (aq._exhibit_tanks[ti]["glow"] as MatchGlow).is_on():
			others_on += 1
	check(others_on == 1, "a fish with no exhibit yet lights the nearest open one")
	aq._caught_fish.clear()
	aq.update_match_glows()
	check(not g2.is_on() and not g5.is_on(), "an empty basket lights nothing")

	check(aq._door_plug.collision_layer == 1 and aq.find_child("WaterDoor", true, false) == null, "the front glass is closed before the Water Door")
	check(GameState.AQUARIUM_UPGRADE_DEFS["water_door"]["costs"][0] <= 40, "the Water Door is a cheap, early upgrade")
	GameState.aquarium_doubloons = 100
	check(GameState.buy_aquarium_upgrade("water_door") and GameState.has_aquarium_water_door(), "the Water Door can be bought")
	await frames(2)
	check(aq._door_plug.collision_layer == 0 and aq.find_child("WaterDoor", true, false) != null, "buying it opens a doorway in the glass")
	var p: FirstPersonController = aq._player
	p.global_position = Vector3(aq.DOOR_X, 0.05, -1.6)
	p.rotation.y = 0.0
	p.velocity = Vector3.ZERO
	await frames(4)
	Input.action_press("move_forward")
	await frames(70)
	Input.action_release("move_forward")
	await frames(10)
	check(p.is_underwater and p.global_position.z < aq.TANK_MAX_Z - 0.5, "Alice walks through the door into the tank")
	p.rotation.y = PI
	Input.action_press("move_forward")
	await frames(140)
	Input.action_release("move_forward")
	await frames(30)
	check(not p.is_underwater and p.global_position.z > aq.TANK_MAX_Z, "and swims back out the same way")
	aq.queue_free()
	await frames(3)

	# ── Button parlour: drawer glow ──
	var br := await load_room("res://scenes/ButtonRoom.tscn")
	var j: ButtonJar = br.mgr.jars[3]
	j.assign_type(5)
	br.mgr.held[5] = [0]
	br.update_match_glows()
	check(j.glow.is_on(), "the drawer for the buttons in hand glows")
	var lit := 0
	for jj in br.mgr.jars:
		if jj != j and jj.glow.is_on():
			lit += 1
	check(lit == 0, "...and only that drawer")
	br.mgr.held.clear()
	br.update_match_glows()
	check(not j.glow.is_on(), "empty hands light nothing")
	br.queue_free()
	await frames(3)

	# ── How this room works ──
	for key in ["CandyRoom", "PotionRoom", "AquariumRoom", "ButtonRoom", "ArcadeRoom", "BookshopRoom", "GarageRoom"]:
		check(RoomGuide.has_guide(key), key + " has a how-to card")
	var holder := Node.new()
	holder.set_scene_file_path("res://scenes/PotionRoom.tscn")
	add_child(holder)
	var card := RoomGuide.show_if_new(self, holder)
	await frames(2)
	check(card != null and get_tree().paused, "the card shows (and pauses) on the first visit")
	card.close()
	await frames(2)
	check(not get_tree().paused, "closing it unpauses")
	check(RoomGuide.show_if_new(self, holder) == null, "it doesn't show again on the next visit")
	GameState.guides_seen.clear()
	GameState.guides_seen.append("PotionRoom")
	GameState.save_game()
	GameState.guides_seen.clear()
	GameState.load_game()
	check(GameState.guides_seen.has("PotionRoom"), "which rooms have been explained is saved")
	var bad := 0
	for key in RoomGuide.GUIDES:
		for st in RoomGuide.GUIDES[key]["steps"]:
			if str(st).count("{") != str(st).count("}"):
				bad += 1
	check(bad == 0, "every key chip in the cards is closed")

	get_tree().paused = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("feedback_round: ", "PASS" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(1 if failures else 0)
