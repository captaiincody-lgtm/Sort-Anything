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
	# Interact from the actual sales floor, including at face height.
	room._player.position = Vector3(5.65,.01,8.44)
	room._player.rotation.y = PI
	await get_tree().physics_frame
	room._handle_interact()
	check(room._shop_ui.visible and room._player.input_locked, "Counter reaches Miss Finch and Barnaby")
	room._shop_ui.close_shop()
	room._player.rotation.y = 0.
	room._player.position = Vector3(0.,.1,9.6)
	room._open_shop(false)
	check(room._shop_ui.visible and room._player.input_locked, "Phone shop opened")
	room._shop_ui.close_shop()
	check(not room._ui_open and not room._player.input_locked, "Phone shop closed")
	room._open_binder()
	check(room._binder_ui.visible and room._player.input_locked, "Binder opened")
	room._binder_ui.close_binder()
	check(not room._ui_open and not room._player.input_locked, "Binder closed")

	# 1. Verify initial spawn counts: 24 bookcases, 48 flying tomes, 23952 loose books = 24000 total
	check(room._bookcases.size() == 24, "Expected 24 bookcases, got %d" % room._bookcases.size())
	check(room._flying_books.size() == 48, "Expected 48 flying books, got %d" % room._flying_books.size())
	check(room._loose_books.size() == 23952, "Expected 23952 loose books, got %d" % room._loose_books.size())
	check(room._loose_books.size() + room._flying_books.size() == 24000, "Total volumes == 24000")

	# 2. Pick up a loose book
	var above := -1
	for i in range(1,room._loose_books.size()):
		if room._loose_books[i].stack == room._loose_books[0].stack:
			above = i
			break
	var old_y: float = room._loose_books[above].pos.y
	var picked := room.pickup_loose_book(0)
	check(above>0 and room._loose_books[above].pos.y < old_y, "Removing the bottom book settles the rest")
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
	# A loaded cart must take the bridges, even between opposite ends of a gallery.
	var per_floor := [0,0,0,0,0,0]
	for shelf in room._bookcases:
		per_floor[room._floor_at(shelf.pos.y)] += 1
	check(per_floor==[4,4,4,4,4,4],"Four bookcases on each floor")
	check(room._bookcases[room.STORY_CASE].pos.y==0.,"Wonderland stays downstairs")
	for mesh: Mesh in room._form_meshes.values():
		check(mesh.get_surface_count()>=3,"Pages, bindings and trim batched separately")
	var h := room.MEZZ_Y
	var start := Vector3(9.,h,0.)
	for waypoint in room._routes.route(start,Vector3(-9.,h,0.)):
		for i in range(1,26):
			var at := start.lerp(waypoint,i/25.)
			check(absf(at.x)>7. or at.z<=-4.85 or at.z>=6.55,"Cart stays over a deck")
		start = waypoint
	check(start.is_equal_approx(Vector3(-9.,h,0.)),"Cart reaches opposite aisle")
	check(not room._cart_near(room._cart_node.position+Vector3.UP*h),"No cross-floor auto-shelving")
	var cargo := room._cart_books.duplicate()
	room._player.position = Vector3(-.68,0.,-9.6)
	room._select_floor(1)
	room._handle_interact()
	check(room._phase==room.Lift.BOARD,"Started boarding")
	var saved_in_motion := false
	var mid_ride := {}
	for step in 640:
		room._physics_process(1./60.)
		if room._phase==room.Lift.MOVE:
			check(is_equal_approx(room._player.position.y,room._cart_node.position.y),"Rider and cargo synchronized")
			check(room._hall.gates.all(func(g): return g.collision_layer==1),"All landing gates closed in transit")
			if not saved_in_motion and room._player.position.y>1.0:
				room._save_room_state()
				check(is_equal_approx(GameState.bookshop_room_state.cart_pos[1],2*h),"Ride saves at destination")
				saved_in_motion = true
				mid_ride = GameState.bookshop_room_state.duplicate(true)
		if room._phase==room.Lift.IDLE:
			break
	check(saved_in_motion and room._level==2 and room._player.is_physics_processing(),"Lift delivered rider to loft")
	check(room._get_cart_total()==picked and room._cart_books==cargo,"Cart retains exact cargo")
	check(room._hall.gates[2].collision_layer==0 and room._hall.gates[0].collision_layer==1,"Only loft is open")
	room._handle_interact()
	for step in 640:
		room._physics_process(1./60.)
	check(room._level==0 and room._cart_node.position.y==0.,"Return to hearth")
	# A player arriving from the hall can summon a cart left upstairs.
	room._player.position = Vector3(9.,h,3.)
	room.summon_cart()
	for step in 720:
		room._physics_process(1./60.)
	check(room._level==1 and room._cart_node.position.distance_to(room._player.position)<2.25,"Remote summons use lift")
	room._player.position = Vector3(.5,0.,-6.6)
	room._handle_interact()
	for step in 720:
		room._physics_process(1./60.)
	check(room._level==0 and room._get_cart_total()==picked,"Landing call returns loaded cart")
	# Every flight must reach every floor in both directions, including at max calm.
	var visited := {}
	var flier: Node3D = room._flying_books[0].node
	for k in 700:
		flier.fly(.06,3,h,5)
		var level := room._floor_at(flier.position.y)
		if absf(flier.position.y-level*h-1.72)<.36:
			visited[level]=true
		if absf(flier.position.x)>6.55 or flier.position.z>6.21 or flier.position.z< -4.51:
			check(false,"Flight leaves the open atrium")
			break
	check(visited.size()==6,"One tame volume visits all six floors")
	room._player.position=Vector3(-.7,0.,-9.5)
	for destination in [3,4,5,1,0]:
		for n in 6:
			if room._choice==destination:
				break
			room._select_floor(1)
		room._handle_interact()
		for j in 760:
			room._physics_process(1./60.)
			if room._phase==room.Lift.IDLE:
				break
		check(room._level==destination and absf(room._player.position.y-destination*h)<.02,"Lift stops at %d" % destination)
		check(absf(room._cart_node.position.y-destination*h)<.02 and room._cart_books==cargo,"Books ride with Alice")
	room._player.position = Vector3(0,0,9.6)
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
	await get_tree().process_frame
	GameState.bookshop_room_state = mid_ride
	var resumed: BookshopRoomController = scene.instantiate()
	add_child(resumed)
	await get_tree().process_frame
	check(resumed._level==2 and is_equal_approx(resumed._hall.car.position.y,2*h),"Mid-ride reload docks on the correct landing")
	check(resumed._cart_books==cargo and resumed._get_cart_total()==picked,"Mid-ride reload preserves cargo")
	check(resumed._hall.gates[0].collision_layer==1 and resumed._hall.gates[2].collision_layer==0,"Reload leaves the shaft secured")
	resumed.queue_free()
	await get_tree().process_frame
	# The last runaway must be caught, carried and shelved. It may not reappear
	# on reload, duplicate, or be silently consumed by a full inventory.
	var cases := []
	var airborne := []
	for i in 24:
		cases.append({"genre":i,"count":999 if i==23 else 1000})
		airborne.append(1 if i==23 else 0)
	GameState.bookshop_room_state={"bookcases":cases,"flying_left":airborne}
	var last: BookshopRoomController = scene.instantiate()
	add_child(last)
	check(last._flying_books.size()==1 and last._loose_books.is_empty(),"Only the unshelved runaway remains")
	last._held[0]=GameState.get_book_hand_capacity()
	last._cart_books[0]=GameState.get_book_cart_capacity()
	check(not last.catch_flying_book(0) and last._flying_books[0].active,"Full arms and cart preserve the runaway")
	last._held.clear()
	last._cart_books.clear()
	check(last.catch_flying_book(0) and not last.catch_flying_book(0),"Last book only catchable once")
	check(GameState.book_sorted==23999 and not last._completed,"Catching is not shelving")
	last._drop_one_book()
	check(last._get_held_total()==0 and last.pickup_loose_book(0)==1,"A caught tome can be put down and recovered")
	last._save_room_state()
	last.queue_free()
	await get_tree().process_frame
	var finish: BookshopRoomController = scene.instantiate()
	add_child(finish)
	check(finish._flying_books.is_empty() and finish._held.get(23,0)==1,"Caught book survives reload without respawning")
	check(finish.shelve_at_bookcase(23)==1 and GameState.book_sorted==24000,"Shelving the last runaway completes the room")
	check(finish._completed and finish._gap.visible,"Wonderland gap opens at 24,000")
	finish.queue_free()
	await get_tree().process_frame
	GameState.bookshop_room_state={"bookcases":[{"genre":7,"count":200}]}
	var veteran: BookshopRoomController = scene.instantiate()
	add_child(veteran)
	check(veteran._bookcases[0].genre==7 and veteran._completed and GameState.book_sorted==24000,"Legacy completion and claims retained")
	check(veteran._loose_books.is_empty() and veteran._flying_books.is_empty(),"Completed save has no new backlog")
	veteran.queue_free()
	await get_tree().process_frame
	GameState.reset_all_progress()
	if FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))

	print("Cozy Bookshop tests finished: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
