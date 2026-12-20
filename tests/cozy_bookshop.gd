extends Node

var failures := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error("FAIL: " + msg)
		failures += 1


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	GameState.reset_all_progress()

	var scene := load("res://scenes/BookshopRoom.tscn") as PackedScene
	check(scene != null, "BookshopRoom.tscn loaded")
	var room: BookshopRoomController = scene.instantiate()
	add_child(room)
	await get_tree().process_frame
	await get_tree().process_frame

	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	room._unhandled_input(esc)
	check(get_tree().paused and room._pause_ui.visible and room._player.input_locked, "Pause menu opened")
	await get_tree().process_frame
	room._pause_ui._input(esc)
	check(not get_tree().paused and not room._pause_ui.visible and not room._player.input_locked, "Pause menu resumed")
	room._open_shop(false)
	check(room._shop_ui.visible and room._player.input_locked, "Phone shop opened")
	room._shop_ui.close_shop()
	check(not room._ui_open and not room._player.input_locked, "Phone shop closed")
	room._open_binder()
	check(room._binder_ui.visible and room._player.input_locked, "Binder opened")
	room._binder_ui.close_binder()
	check(not room._ui_open and not room._player.input_locked, "Binder closed")

	# 1. Verify initial spawn counts: 12 bookcases, 24 flying tomes, 2376 loose books = 2400 total
	check(room._bookcases.size() == 12, "Expected 12 bookcases, got %d" % room._bookcases.size())
	check(room._flying_books.size() == 24, "Expected 24 flying books, got %d" % room._flying_books.size())
	check(room._loose_books.size() == 2376, "Expected 2376 loose books, got %d" % room._loose_books.size())
	check(room._loose_books.size() + room._flying_books.size() == 2400, "Total volumes == 2400")

	# 2. Pick up a loose book
	var picked := room.pickup_loose_book(0)
	check(picked >= 1, "Picked up at least 1 loose book")
	check(room._get_held_total() == picked, "Held total matches picked count")
	check(room._player._held_candy_root.get_child_count() > 0, "Picked book appears in hand")
	var held_genre := room._active_genre
	check(held_genre >= 0, "Active genre set after pickup")

	# 3. Load arms -> Rolling Book Cart, summon Cart, and unload
	var loaded := room.load_arms_to_cart()
	check(loaded == picked, "Loaded held books into Book Cart")
	check(room._get_cart_total() == picked, "Cart holds expected books")
	room.summon_cart()
	check(room._cart_moving, "Cart begins rolling when summoned")
	var unloaded := room.unload_cart_to_arms()
	check(unloaded == picked, "Unloaded books back to arms")

	# 4. Catch a runaway Enchanted Flying Book (+8 Bookmarks + badge)
	var bm_before := GameState.book_bookmarks
	var caught := room.catch_flying_book(0)
	check(caught, "Caught flying book #0")
	check(GameState.book_bookmarks == bm_before + 8, "Flying book awarded +8 Bookmarks")
	check(GameState.has_badge("flying_tome"), "Unlocked flying_tome badge")

	# 5. Claim Bookcase #0 and shelve books (plus verify Cart auto-cascade!)
	room._cart_node.position = room._bookcases[0]["pos"] + Vector3(1.5, 0.0, 0.0)
	room._cart_books[held_genre] = int(room._cart_books.get(held_genre, 0)) + 2
	var shelved := room.shelve_at_bookcase(0)
	check(shelved >= picked + 2, "Shelved arms + cascaded Cart books into Bookcase 0")
	check(int(room._bookcases[0]["genre"]) == held_genre, "Bookcase 0 claimed for held genre")
	check(GameState.book_sorted == shelved, "GameState.book_sorted updated")
	check(GameState.has_badge("first_book"), "Unlocked first_book badge")

	# 6. Activate [Q] Moon-Moth Reading Lantern
	room._active_genre = held_genre
	room.activate_reading_lantern()
	check(room._lantern_timer > 0.0, "Reading lantern timer activated")
	check((room._bookcases[0]["beacon"] as Node3D).visible, "Claimed bookcase beacon lit by lantern")

	# 7. Test Barnaby Quill's BookshopShopUI (layout + buying all 6 upgrades!)
	var shop := BookshopShopUI.new()
	add_child(shop)
	shop.open_shop(true)
	GameState.book_bookmarks = 0
	shop.refresh()
	await get_tree().process_frame
	for id in shop._cards:
		var card: Dictionary = shop._cards[id]
		check(card.buy.disabled, id + " disabled at 0 bookmarks")
		var bounds: Rect2 = card.buy.get_parent().get_global_rect()
		for node in card.buy.get_parent().get_children():
			check(bounds.grow(1).encloses(node.get_global_rect()), id + " child fits inside card")
			if node is Label and node.autowrap_mode != TextServer.AUTOWRAP_OFF:
				check(node.get_line_count() <= 2, id + " description <= 2 lines")
				check(not node.get_global_rect().intersects(card.state.get_global_rect()), id + " desc does not overlap level")
	GameState.book_bookmarks = 100000
	shop.refresh()
	for id in shop._cards:
		var card: Dictionary = shop._cards[id]
		var max_lvl: int = shop._definition(id).max
		for lvl in max_lvl:
			check(not card.buy.disabled, id + " affordable")
			card.buy.pressed.emit()
			check(shop._level(id) == lvl + 1, id + " upgraded to lv %d" % (lvl + 1))
			await get_tree().process_frame
		check(card.buy.disabled and card.buy.text == "Owned", id + " maxed out")
	shop.close_shop()
	shop.queue_free()
	await get_tree().process_frame

	# Verify Owlet Assistants spawned after buying owl_assistants
	check(room._owlets.size() == 3, "Expected 3 Owlet Assistants after max upgrade, got %d" % room._owlets.size())

	# 8. Save & Reload persistence check
	room._save_room_state()
	room.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	var room2: BookshopRoomController = scene.instantiate()
	add_child(room2)
	await get_tree().process_frame
	await get_tree().process_frame
	check(int(room2._bookcases[0]["genre"]) == held_genre, "Reloaded bookcase 0 genre persisted")
	check(int(room2._bookcases[0]["count"]) == shelved, "Reloaded bookcase 0 count persisted")
	check(GameState.book_sorted == shelved, "Reloaded book_sorted persisted")

	room2.queue_free()
	if FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

	print("Cozy Bookshop tests finished: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
