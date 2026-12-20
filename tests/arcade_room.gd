extends Node3D
## The Arcade Prize Vault: 9,999 prizes, the Prize Vac, the Sort-O-Tron, the Prize Toss, claws, saving.
## Run: godot --headless --path . --fixed-fps 60 res://tests/arcade_room.tscn   (use a blank user data dir)

var failures := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error(msg)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	# --- catalog ---
	check(PrizeCatalog.total() == 9999 and PrizeCatalog.TOTAL == 9999, "There should be 9,999 prizes")
	check(PrizeCatalog.count() == 33 and PrizeCatalog.REGULAR == 30, "30 prizes + 3 jackpots")
	for c in 6:
		check(PrizeCatalog.types_in(c).size() == 5, "Five prizes in category %d" % c)
	for i in PrizeCatalog.count():
		check(ResourceLoader.exists("res://assets/models/arcade/prizes/prize_%s.glb" % PrizeCatalog.get_type(i)["id"]), "Model for %s" % PrizeCatalog.display_name(i))
	check(PrizeCatalog.icons() != null, "Prize icon atlas")

	var room: ArcadeRoomController = load("res://scenes/ArcadeRoom.tscn").instantiate()
	add_child(room)
	await frames(5)
	var p := room._player
	var m := room.mgr
	var st := room.station
	check(m.loose_total() == 9900, "9,900 loose prizes (got %d)" % m.loose_total())
	print("visible prizes at start: ", m.visible_count())
	check(m.visible_count() < 7000 and m.visible_count() > 2000, "Buried prizes aren't drawn (%d drawn)" % m.visible_count())
	check(room.vault.claws.size() == 3 and room.vault.claws[0].remaining == 33, "Three full claw machines")
	check(room.vault.displays.size() == 6 and st.hoops.size() == 6, "Six cases and six hoops")
	for id in ["orbit_stage", "orbit_wall", "orbit_exit", "orbit_saturn", "orbit_booth", "orbit_cranes", "orbit_roof"]:
		var prop := room.vault.get_node_or_null(id)
		check(prop != null and prop.find_children("*", "MeshInstance3D", true, false).size() >= 2, "Missing art or lit inlays for " + id)
	check(room.vault._screens.size() == 11, "Six cabinet displays and five working CRTs")
	for hoop in st.hoops:
		var icon: Sprite3D = hoop["node"].find_children("*", "Sprite3D", true, false)[0]
		check(icon.texture != null and icon.global_position.z > st.board_z, "Target icon in front of backboard")
	for meta in ["hallway_exit", "sorter", "prize_counter", "claw", "display_case", "arcade_cabinet", "pinball", "ticket_machine"]:
		check(room.vault.find_children("*", "StaticBody3D", true, false).any(func(b): return b.has_meta(meta)), "Missing %s" % meta)
	var ui := ArcadeShopUI.new()
	add_child(ui)
	check(ui.kind == 5 and ui.KEEPERS[5] == "TIX-E" and ResourceLoader.exists("res://assets/textures/merchants/tixe.png"), "TIX-E's shop")
	ui.queue_free()

	# --- the Prize Vac ---
	var heap := Vector3(-2.3, 0.3, 3.5)
	var flying := 0
	for k in 30:
		flying += m.vacuum(heap, 1.0 / 60.0)
		await get_tree().process_frame
	await frames(40)
	check(flying > 0 and m.sack_total == flying, "Vacuumed %d into the sack (%d)" % [flying, m.sack_total])
	check(m.sack_total <= m.capacity(), "Sack respects capacity")
	GameState.prize_upgrades["prize_sack"] = 2
	m.grab_now(heap, 1.6, 200)
	var carried := m.sack_total
	check(carried > 100, "Grabbed a bigger load (%d)" % carried)

	# --- walking up to the toss line dumps the sack ---
	p.global_position = Vector3(0.3, 0.1, -0.4)
	await frames(6)
	await get_tree().process_frame
	var instruction := room._hud._view.prompt.get_global_rect()
	check(instruction.position.y > get_viewport().get_visible_rect().size.y * 0.7, "Toss prompt out of the aiming area")
	check(not instruction.intersects(room._hud._toss.get_global_rect()), "Prompt clears the next prize")
	check(room._in_zone and m.sack_total == 0, "Sack emptied at the toss line")
	check(m.hopper_total + st.queued_total() == carried, "Hopper holds the load (%d + %d vs %d)" % [m.hopper_total, st.queued_total(), carried])
	check(st.queue.size() == TossStation.QUEUE_LEN, "Queue filled")

	# --- tossing: right hoop scores, wrong hoop rolls back ---
	GameState.prize_upgrades["bundle_bags"] = 1
	var before_tickets := GameState.prize_tickets
	var cur := st.current()
	var h := st.hoop_for(PrizeCatalog.cat_of(cur.x))
	var aim_from := p.camera.global_position
	var target := st.hoop_pos(h, 0.5)
	check(st.toss(p.get_bucket_world_position(), aim_from, (target - aim_from).normalized()), "Toss went up")
	for k in 70:
		st.tick(1.0 / 60.0)
	check(m.sorted[cur.x] == cur.y, "Right hoop sorts the bundle (%d of %d)" % [m.sorted[cur.x], cur.y])
	check(GameState.prize_tickets > before_tickets and st.combo == 1, "Tickets and combo for a hit")
	check(GameState.has_badge("first_prize"), "First prize badge")
	st.cooldown = 0.0
	var cur2 := st.current()
	var wrong := st.hoop_for((PrizeCatalog.cat_of(cur2.x) + 1) % 6)
	var in_hopper := m.hopper_total + st.queued_total()
	st.toss(p.get_bucket_world_position(), aim_from, (st.hoop_pos(wrong, 0.6) - aim_from).normalized())
	for k in 160:
		st.tick(1.0 / 60.0)
	check(st.combo == 0, "Wrong hoop breaks the combo")
	check(m.sorted[cur2.x] == (cur.y if cur2.x == cur.x else 0), "Wrong hoop doesn't sort")
	check(m.hopper_total + st.queued_total() == in_hopper, "Missed bundle rolls back into the hopper")
	# a run of hits reaches FEVER
	var hits := 0
	for k in 30:
		if st.queue.is_empty():
			break
		st.cooldown = 0.0
		var b := st.current()
		var hh := st.hoop_for(PrizeCatalog.cat_of(b.x))
		st.toss(p.get_bucket_world_position(), aim_from, (st.hoop_pos(hh, 0.55) - aim_from).normalized())
		for f in 50:
			st.tick(1.0 / 60.0)
		hits += 1
	check(st.combo >= 25 and st.fever > 0.0 or st.queue.is_empty(), "25 hits in a row start FEVER (combo %d)" % st.combo)
	# shuffle keeps every category on the board
	st.level = 1.0
	st.shuffle()
	for k in 80:
		st.tick(1.0 / 60.0)
	var slots := {}
	for hp in st.hoops:
		slots[hp["slot"]] = true
	check(slots.size() == 6, "Shuffle keeps one hoop per slot")
	# parcels reach the cases
	for k in 300:
		st.tick(1.0 / 60.0)
	var shown := 0
	for d in room.vault.displays:
		for t in d.kinds:
			shown += int(d._shown[t])
	check(shown == m.regular_sorted(), "Display cases caught up (%d vs %d)" % [shown, m.regular_sorted()])

	# --- the claw machine ---
	GameState.prize_tickets = 500
	GameState.prize_upgrades["grippy_claw"] = 3
	var cm: ClawMachine = room.vault.claws[0]
	room._in_zone = false
	room._enter_claw(cm)
	check(room._claw == cm and cm.cam.current and GameState.prize_tickets == 500 - ClawMachine.COST, "Claw play costs tickets")
	var won := [0]
	cm.won.connect(func(_t): won[0] += 1)
	for attempt in 6:
		if attempt > 0:
			cm.start()
		var top: Node3D = cm._prizes[cm._prizes.size() - 1]
		cm.claw = Vector2(top.position.x, top.position.z)
		cm.drop()
		var n := 0
		while cm.playing() and n < 900:
			await get_tree().process_frame
			n += 1

		await frames(30)
		if won[0] > 0:
			break
	check(won[0] == 1 and cm.remaining == 32 and m.sorted[30] == 1, "A jackpot came out of the chute (won %d)" % won[0])
	room._exit_claw()
	check(p.camera.current and not p.input_locked, "Back to Alice after the claw")

	# --- save & restore ---
	var sorted_before := m.sorted_total()
	var hopper_before := m.hopper_total + st.queued_total()
	room._save(false)
	var state := GameState.prize_room_state.duplicate(true)
	room.queue_free()
	await frames(3)
	GameState.prize_room_state = state
	var room2: ArcadeRoomController = load("res://scenes/ArcadeRoom.tscn").instantiate()
	add_child(room2)
	await frames(5)
	check(room2.mgr.sorted_total() == sorted_before, "Sorted prizes restored (%d vs %d)" % [room2.mgr.sorted_total(), sorted_before])
	check(room2.mgr.hopper_total == hopper_before, "Hopper restored (%d vs %d)" % [room2.mgr.hopper_total, hopper_before])
	check(room2.vault.claws[0].remaining == 32, "Claw machine remembers its prizes")
	check(room2.mgr.loose_total() + room2.mgr.hopper_total + room2.mgr.regular_sorted() == 9900, "Every prize accounted for")
	check(GameState.prize_sorted == sorted_before, "GameState total in step")

	print("Arcade room checks finished with %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
