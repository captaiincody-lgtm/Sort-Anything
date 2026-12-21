extends Node
## Dad's garage: picking up, the destinations' rules, throwing out, keeping, ideas as they come
## up and once they're learned, cleaning a stain, and saving.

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


func first_loose(g: GarageRoomController, kind: String) -> int:
	for i in g._state.size():
		if g._state[i] == 0 and g.kinds[g._kind_of[i]] == kind:
			return i
	return -1


func dest(g: GarageRoomController, type: String, n := 0) -> int:
	var k := 0
	for d in g._dests:
		if d["type"] == type:
			if k == n:
				return int(d["idx"])
			k += 1
	return -1


func placed(g: GarageRoomController) -> int:
	var n := 0
	for s in g._state:
		if s == 2:
			n += 1
	return n


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var g: GarageRoomController = load("res://scenes/GarageRoom.tscn").instantiate()
	add_child(g)
	await frames(5)
	check(g._state.size() == GarageCatalog.total_items() and placed(g) == 0, "everything starts out loose")

	# tools: one at a time, a zone takes the first kind hung on it
	var w := first_loose(g, "wrench")
	g._pick(w)
	check(g._hand.size() == 1, "picked up a wrench")
	check(not g._can_add("tools", "wrench"), "one tool at a time at first")
	var peg0 := dest(g, "peg", 0)
	g._deposit(peg0)
	check(g._hand.is_empty() and g._dests[peg0]["claim"] == "wrench" and int(g._st["ideas"]) == 2, "hung it; that zone is for wrenches now; +2 ideas")
	g._pick(first_loose(g, "hammer"))
	g._deposit(peg0)
	check(g._hand.size() == 1 and int(g._st["counters"].get("wrong_spot", 0)) == 1, "a hammer can't go with the wrenches")
	g._deposit(dest(g, "trash"))
	check(g._hand.size() == 1, "and it isn't trash")
	g._deposit(dest(g, "peg", 1))
	check(g._hand.is_empty() and g._dests[dest(g, "peg", 1)]["claim"] == "hammer", "the hammer gets its own zone")

	# fasteners: a scoop from a mixed pile; an empty drawer takes the kind there's most of
	var s := first_loose(g, "screw")
	g._pick(s)
	var kinds_in_hand := {}
	for j in g._hand:
		kinds_in_hand[g.kinds[g._kind_of[j]]] = true
	check(g._hand.size() >= 1 and g._hand.size() <= 6, "a handful of fasteners (%d, %d kinds)" % [g._hand.size(), kinds_in_hand.size()])
	var before := g._hand.size()
	g._deposit(dest(g, "drawer", 0))
	check(g._hand.size() < before and g._dests[dest(g, "drawer", 0)]["claim"] != "", "a drawer claimed by one kind; any others stay in hand")
	g._put_down()
	check(g._hand.is_empty(), "[RMB] puts the rest down")

	# trash and keepsakes
	g._pick(first_loose(g, "pizza_box"))
	g._deposit(dest(g, "keep"))
	check(g._hand.size() == 1, "a pizza box isn't a keepsake")
	g._deposit(dest(g, "trash"))
	check(g._hand.is_empty() and int(g._st["counters"].get("trashed", 0)) == 1, "thrown out")
	g._pick(first_loose(g, "toy_truck"))
	g._deposit(dest(g, "keep"))
	check(g._hand.is_empty() and (g._st["kept_seen"] as Array).has("toy_truck") and g._ribbon.note.visible, "Alice keeps her old truck, and says so")

	# shelves: wrong shelf, right shelf
	g._pick(first_loose(g, "oil_jug"))
	var fun_level := -1
	var auto_level := -1
	for d in g._dests:
		if d["type"] == "level" and d["cat"] == "sports" and fun_level < 0:
			fun_level = d["idx"]
		if d["type"] == "level" and d["cat"] == "auto" and auto_level < 0:
			auto_level = d["idx"]
	g._deposit(fun_level)
	check(g._hand.size() == 1, "motor oil doesn't go on the sports shelf")
	g._deposit(auto_level)
	check(g._hand.is_empty() and g._dests[auto_level]["claim"] == "oil_jug", "it goes on the car shelf")

	# ideas show up from friction, and cost ideas to think through
	g._count("picked", 10)
	check((g._st["available"] as Array).has("two_hands"), "carrying things one by one suggests using both hands")
	g._st["ideas"] = 100
	g._notebook._learn("two_hands")
	check(g._known("two_hands") and int(g._st["ideas"]) == 92, "learning it spends 8 ideas")
	check(g._cap("tools") == 3, "now three tools at a time")
	g._count("wrong_spot", 5)
	g._notebook._learn("labels")
	check(g._known("labels"), "masking tape and a marker")
	g._pick(first_loose(g, "nut"))
	var hand_n := g._hand.size()
	g._deposit(dest(g, "drawer", 4))
	check(g._hand.is_empty(), "with labels, every fastener in hand files at once (%d)" % hand_n)
	check(g._dests[dest(g, "drawer", 0)]["label"].visible, "and the drawers have labels")

	# cleaning a stain
	g._clean(0, 3.1)
	check(float(g._messes[0]["progress"]) >= 1.0, "an oil stain scrubs away")
	check((g._st["available"] as Array).has("kitty_litter"), "which suggests kitty litter")

	# Pull a support from the worktop. A loose item above it must fall, not teleport.
	g._piles.settle(g._state, g._xf, true)
	g._piles.settle(g._state, g._xf)
	check(g._piles.falling.is_empty(), "undisturbed items stay at rest")
	var base := -1
	for i in g._state.size():
		if g._state[i] == 0 and g.kinds[g._kind_of[i]] == "pizza_box" and is_equal_approx(g._piles.pieces[i].surface, g.BENCH_Y):
			base = i
			break
	check(base >= 0, "found a loaded pizza box on the bench")
	if base >= 0:
		var initial := g._xf.duplicate()
		g._pick(base)
		check(not g._piles.falling.is_empty(), "taking away a support loosens objects above it")
		if not g._piles.falling.is_empty():
			var falling := g._piles.falling[0]
			g._piles.advance(.016, g._xf, g._refresh_item)
			var y := g._xf[falling].origin.y
			check(y < initial[falling].origin.y and y > g.BENCH_Y, "falls gradually")
			for n in 60:
				g._piles.advance(.016, g._xf, g._refresh_item)
			check(g._piles.falling.is_empty() and g._xf[falling].origin.y + g._piles.pieces[falling].bottom >= g.BENCH_Y - .0001, "stays on worktop")
		g._deposit(dest(g, "trash"))
	var loose := first_loose(g, "handsaw")
	g._pick(loose)
	g._put_down()
	check(g._piles.falling.has(loose), "putting down a saw releases it above the floor")
	for n in 60:
		g._piles.advance(.016, g._xf, g._refresh_item)
	var saved := g._xf.duplicate()

	# save and come back
	var n_placed := placed(g)
	g._save()
	g.queue_free()
	await frames(3)
	var g2: GarageRoomController = load("res://scenes/GarageRoom.tscn").instantiate()
	add_child(g2)
	await frames(5)
	check(placed(g2) == n_placed and g2._known("labels") and float(g2._messes[0]["progress"]) >= 1.0, "progress, ideas and stains survive a reload (%d put away)" % n_placed)
	check(g2._dests[peg0]["claim"] == "wrench", "zones remember what they're for")
	var stable := true
	for i in g2._state.size():
		if g2._state[i] != 0:
			continue
		var piece := g2._piles.pieces[i]
		var support := piece.surface
		for j in piece.below:
			if g2._state[j] == 0:
				var under := g2._piles.pieces[j]
				support = maxf(support, g2._xf[j].origin.y + under.bottom + under.height)
		if absf(support - g2._xf[i].origin.y - piece.bottom) > .0001 or saved[i].origin.distance_to(g2._xf[i].origin) > .0001:
			stable = false
	check(stable, "every remaining item, including the dropped saw, reloads on its support")
	g2.debug_finish()
	await frames(2)
	check(g2._completed and g2._folder.visible, "finishing shows the folder")
	print("GARAGE: %s (%d failures)" % ["PASSED" if failures == 0 else "FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)
