extends Node
## The memory chain end to end: cabinet + claw key, murky tank, Wonderland book, the shelf gap
## and its bookmark, the garage keypad, a spotless garage and its folder, then Mom's call.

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
	await frames(5)
	return room


func find(n: Node, cls) -> Node:
	for c in n.find_children("*", "", true, false):
		if is_instance_of(c, cls):
			return c
	return null


func close_viewers() -> void:
	for i in 6:
		var v: Node = null
		for c in get_tree().root.find_children("*", "MemoryViewer", true, false):
			v = c
		if v == null:
			return
		v._age = 1.0
		v._advance()
		await frames(30)


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	check(GameState.memories_total() == 7, "seven memories in the game")
	check(GameState.memories_found_count() == 0 and not GameState.is_moms_house_unlocked(), "nothing found yet")
	# the two Polaroids already exist in the bedroom and candy room
	GameState.record_memory("underbed_polaroid")
	GameState.record_memory("halloween_window_polaroid")

	# ── Potion Pantry: locked cabinet ──
	var potion := await load_room("res://scenes/PotionRoom.tscn")
	var cab: MirrorCabinet = find(potion, MirrorCabinet)
	check(cab != null, "the mirrored cabinet is in the potion pantry")
	cab._use_cabinet()
	check(not GameState.story_flag("cabinet_open"), "it's locked without the key")
	potion.queue_free()
	await frames(3)

	# ── Prize Vault: the key turns up once the vault is spotless ──
	GameState.completed_rooms.append("arcade_vault")
	var arcade := await load_room("res://scenes/ArcadeRoom.tscn")
	var claw: ClawMachine = arcade.vault.claws[0]
	check(claw.has_key() and claw.can_play(), "a key is in the first claw machine, and it can be played")
	claw.won_key.emit()
	check(GameState.has_story_item("arcade_key"), "winning it gives Alice the key")
	arcade.queue_free()
	await frames(3)

	potion = await load_room("res://scenes/PotionRoom.tscn")
	cab = find(potion, MirrorCabinet)
	cab._use_cabinet()
	await frames(40)
	check(GameState.story_flag("cabinet_open") and not GameState.has_story_item("arcade_key"), "the key opens the cabinet and is used up")
	check(cab._bottle_prompt().size() == 2, "the bottle can be taken")
	cab._take_bottle()
	await frames(2)
	check(GameState.has_discovered_photo("helens_prescription"), "Helen's prescription is a memory")
	await close_viewers()
	potion.queue_free()
	await frames(3)

	# ── Aquarium: the murky tank ──
	GameState.completed_rooms.append("aquarium_gallery")
	var aq := await load_room("res://scenes/AquariumRoom.tscn")
	var tank: MurkyTank = find(aq, MurkyTank)
	check(tank != null and tank._murky and tank._note.visible, "the corner tank is murky with a note in it")
	tank._reach_in()
	check(GameState.has_discovered_photo("wet_phone_number"), "the soaked note is a memory")
	await close_viewers()
	aq.queue_free()
	await frames(3)

	# ── Button Parlour: the Wonderland book ──
	var parlour := await load_room("res://scenes/ButtonRoom.tscn")
	var book: WonderlandBook = parlour.wonderland
	check(not book.visible, "the book isn't there before the parlour is done")
	GameState.completed_rooms.append("button_tin")
	book.sync()
	check(book.visible, "it shines once every button is home")
	book._take()
	check(GameState.has_discovered_photo("wonderland_book") and GameState.has_story_item("wonderland_book"), "Alice keeps the book")
	await close_viewers()
	parlour.queue_free()
	await frames(3)

	# ── Bookshop: one more book than the shelves hold ──
	GameState.completed_rooms.append("cozy_bookshop")
	var shop := await load_room("res://scenes/BookshopRoom.tscn")
	var gap: ShelfGap = shop._gap
	check(gap.visible and not ShelfGap.filled(), "one shelf has a gap")
	gap._use()
	await frames(2)
	check(GameState.has_discovered_photo("birthday_bookmark"), "the bookmark is a memory")
	await close_viewers()
	check(ShelfGap.filled() and not GameState.has_story_item("wonderland_book"), "the book is on the shelf")
	shop.queue_free()
	await frames(3)

	# ── The keypad on Dad's garage ──
	var hall := await load_room("res://scenes/Hallway.tscn")
	var ext: HouseExterior = hall.exterior
	ext._use_keypad()
	await frames(2)
	var pad: KeypadUI = find(ext, KeypadUI)
	check(pad != null, "the keypad opens")
	for d in "1234":
		pad._press(d)
	await frames(50)
	check(not GameState.story_flag("garage_unlocked"), "a wrong code doesn't open it")
	for d in GameState.GARAGE_CODE:
		pad._press(d)
	await frames(60)
	check(GameState.story_flag("garage_unlocked"), "05/04 opens the garage")
	hall.queue_free()
	await frames(3)

	# ── The garage: clean it all, find the folder ──
	var garage: GarageRoomController = await load_room("res://scenes/GarageRoom.tscn")
	check(garage._state.size() == GarageCatalog.total_items(), "%d things to put away" % garage._state.size())
	check(not garage._folder.visible, "no folder while it's still a mess")
	garage.debug_finish()
	await frames(2)
	check(GameState.is_room_completed("dads_garage") and garage._folder.visible, "a clean garage shows the folder")
	var call := HelenCall.new()
	add_child(call)
	garage._take_folder()
	var reveal := find(garage, MemoryViewer) as MemoryViewer
	check(reveal != null and reveal._image.texture.resource_path.ends_with("divorce_folder.png"), "The folder opens with the picture face down")
	if reveal:
		call._process(HelenCall.RING_DELAY + 0.1)
		check(call._state == "idle", "Helen waits while the folder is open")
		reveal._advance()
		call._process(HelenCall.RING_DELAY + 0.1)
		check(call._state == "idle", "Helen waits for Alice to put the photo away")
		check(reveal._image.texture.resource_path.ends_with("family_photo.png") and not reveal._body.text.is_empty(), "Turning the print reveals Helen and Alice's caption")
	check(GameState.all_memories_collected() and GameState.helen_call_due(), "the last memory makes Mom's call due")
	await close_viewers()
	garage.queue_free()
	await frames(3)

	# ── Mom calls ──
	call._process(HelenCall.RING_DELAY + 0.1)
	await frames(5)
	check(call._state == "ringing", "the phone rings")
	call._answer()
	for i in HelenCall.CALL.size():
		call._next_line()
	check(call._state == "after", "the call plays to the end")
	check(GameState.is_moms_house_unlocked() and not GameState.helen_call_due(), "Mom's House is unlocked")
	call._hang_up()
	await frames(60)
	check(not get_tree().paused, "the game unpauses after the call")

	print("STORY CHAIN: %s (%d failures)" % ["PASSED" if failures == 0 else "FAILED", failures])
	get_tree().quit(1 if failures > 0 else 0)
