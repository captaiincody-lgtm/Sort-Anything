extends Node

var failures := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error("FAIL: " + msg)
		failures += 1


func _ready() -> void:
	var scene := load("res://scenes/MomsHouse.tscn") as PackedScene
	check(scene != null, "MomsHouse.tscn loaded")
	var house: MomsHouseController = scene.instantiate()
	add_child(house)
	await get_tree().process_frame
	await get_tree().process_frame

	# --- Section 1 Checks ---
	check(house.neighborhood != null, "NeighborhoodExterior built")
	check(house.neighborhood.car_node != null, "Alice's parked car spawned")
	check(house.neighborhood.dumpster_node != null, "Rental dumpster spawned")
	check(house.layout.doors.size() == 5, "Expected 5 hinged doors, got %d" % house.layout.doors.size())
	for door_id in ["front_door", "alice_bedroom_door", "back_door", "bathroom_door", "master_bedroom_door"]:
		check(house.layout.toggle_door(door_id), "Opened " + door_id)
		check(not house.layout.toggle_door(door_id), "Closed " + door_id)
	# A reversed hinge leaves the doorway completely bare even when its flag is closed.
	var openings := {
		"front_door": Vector3(-2.2,0,7.5), "back_door": Vector3(6.2,0,.5),
		"alice_bedroom_door": Vector3(-2,0,-4.2), "bathroom_door": Vector3(2.35,0,-3.8),
		"master_bedroom_door": Vector3(4.2,0,-3.15)
	}
	for d in house.layout.doors:
		var pivot: Node3D = d["pivot"]
		var opening: Vector3 = openings[d["id"]]
		opening.y = MomsHouseLayout.FLOOR_Y
		var center := pivot.position + Basis(Vector3.UP,d["closed_yaw"]).x * .5
		check(center.distance_to(opening) < .06, str(d["id"]) + " covers the opening")
		var swung := pivot.position + Basis(Vector3.UP,d["open_yaw"]).x * .5
		check(swung.distance_to(opening) > .56, str(d["id"]) + " clears the opening")
	check(house.helen != null and house.helen._head != null and house.helen._eyelids != null, "Helen NPC rig intact")
	house.helen.update_presence(0.1, Vector3(-4.2, 1.5, 6.0))
	var mom := house.helen
	var start := mom.position
	var eye := Vector3(-4.2,1.57,6.0)
	check(mom._legs.size() == 2 and mom._mouth != null and mom._lashes != null, "Helen's moving parts imported")
	check(mom._head.material_override.vertex_color_use_as_albedo, "Helen displays the model palette")
	mom._blink_timer = 0.0
	mom.update_presence(.11, eye)
	check(mom._lashes.visible and not mom._eyelids.visible, "Blink covers both irises")
	mom.update_presence(.15, eye)
	check(not mom._lashes.visible and mom._eyelids.visible, "Blink reopens")
	house._move_helen_for_zone("kitchen")
	for i in 25:
		mom.update_presence(.02, eye)
	check(absf(mom._legs[0][0].rotation.x - mom._legs[1][0].rotation.x) > .04, "Helen steps toward the kitchen")
	house._move_helen_for_zone("master")
	var crossed_wall := false
	var crossed_pile := false
	for i in 950:
		mom.update_presence(.02, eye)
		for pile in house.hoard.mounds:
			var off: Vector3 = mom.position - pile["pos"]
			if absf(off.x)<.67 and absf(off.z)<.60:
				crossed_pile = true
		if absf(mom.position.z-1.0)<.08 and not (mom.position.x > -2 and mom.position.x < -.3):
			crossed_wall = true
		if absf(mom.position.x-1.0)<.08 and mom.position.z > -2.2 and mom.position.z < 3.2:
			crossed_wall = true
	check(not crossed_pile, "Helen walks around the hallway piles")
	check(not crossed_wall and not mom._is_moving and mom.position.distance_to(Vector3(3.35,start.y,-3.1)) < .02, "Helen follows the hall to the bedroom")
	house._move_helen_for_zone("living",true)
	mom.update_presence(.1, eye)
	var lines := house.helen.interact()
	check(lines.size() >= 2 and house._in_dialogue, "Helen dialogue triggered")
	for _i in range(lines.size()):
		house.advance_dialogue()
	check(not house._in_dialogue, "Dialogue closed cleanly")

	# --- Section 2 Checks: Trash, Cans, Dumpster, Boxes, Broom, Mop & Bucket ---
	var cl: MomsHouseCleaning = house.cleaning
	check(cl != null, "MomsHouseCleaning initialized")
	check(cl.trash_items.size() == 48, "48 loose trash pieces spawned")
	check(cl.trash_cans.size() == 3, "3 indoor trash cans spawned")
	check(cl.boxes.size() == 8, "8 cardboard boxes spawned")
	check(cl.dust_piles.size() == 14, "14 dust piles spawned")
	check(cl.floor_stains.size() == 12, "12 floor stains spawned")

	# Bag 3 loose trash pieces -> deposit into Kitchen Trash Can -> pull tied liner -> dump in dumpster!
	for i in range(3):
		check(cl.bag_trash_item(i), "Bagged trash #%d" % i)
		check(not cl.trash_items[i]["node"].visible, "Picked up trash model disappears")
	check(cl.bag_fill == 3, "Bag fill is 3")
	check(cl.interact_trash_can("can_kitchen"), "Emptied bag into kitchen trash can")
	check(cl.bag_fill == 0, "Bag empty after depositing into can")
	check(cl.interact_trash_can("can_kitchen"), "Pulled tied liner from kitchen trash can")
	check(cl.carrying_tied_bag, "Carrying tied bag from trash can")
	check(cl.dump_bag_in_dumpster(), "Tossed tied bag into green rental dumpster")
	check(not cl.carrying_tied_bag and cl.bags_dumped_total == 1, "Dumpster bag count incremented to 1")
	check(cl._dumpster_bags_root.get_child_count() == 1, "Physical tied bag spawned inside dumpster")

	# Break down a cardboard box & tie off partial bag
	check(cl.break_down_box(0), "Flattened cardboard box #0")
	check(cl.boxes_broken_total == 1 and cl.bag_fill == 2, "Box flattened and added to bag")
	check(cl.tie_current_bag(), "Tied off partial bag with [G]")
	check(cl.dump_bag_in_dumpster() and cl.bags_dumped_total == 2, "Dumped second bag")

	# Broom sweeping
	house.set_tool(MomsHouseController.ToolMode.BROOM)
	check(house.active_tool == MomsHouseController.ToolMode.BROOM, "Switched to Broom")
	check(cl.sweep_dust_pile(0), "Swept dust pile #0")
	check(cl.dust_swept_total == 1, "Dust swept count == 1")

	# Wet Mop scrubbing & Mop Bucket rinsing
	house.set_tool(MomsHouseController.ToolMode.WET_MOP)
	check(house.active_tool == MomsHouseController.ToolMode.WET_MOP, "Switched to Wet Mop")
	check(cl.scrub_floor_stain(0, 0.55), "First mop pass on stain #0")
	check(cl.scrub_floor_stain(0, 0.55), "Second mop pass clears stain #0")
	check(cl.stains_mopped_total == 1, "Stain mopped count == 1")
	check(cl.mop_cleanliness < 100.0, "Mop got dirty from scrubbing")
	cl.rinse_mop()
	check(cl.mop_cleanliness == 100.0, "Mop rinsed back to 100% in Mop Bucket")

	# --- Section 3 Checks: Living Room Hoard & Collaborative Keep / Donate / Toss with Helen ---
	var lr: MomsHouseLivingRoom = house.living_room
	check(lr != null, "MomsHouseLivingRoom initialized")
	check(lr.mail_stacks.size() == 24, "24 mail/magazine stacks spawned")
	check(lr.loose_books.size() == 18, "18 loose living room books spawned")
	check(lr.sentimental_items.size() == 8, "8 collaborative sentimental items spawned")

	# Clear a mail stack & reshelve a living room book
	check(lr.clear_mail_stack(0), "Cleared mail stack #0")
	check(lr.mail_cleared_total == 1, "Mail cleared total == 1")
	check(lr.reshelve_book(0), "Reshelved living room book #0")
	check(lr.books_shelved_total == 1, "Books shelved total == 1")

	check(house.open_decision_modal("halloween_photo"), "Can examine the mantel photo")
	check(house._decision_photo.visible and house._decision_photo.texture != null, "Helen's copy shows the real print")
	house.close_decision_modal()
	# Collaborative Keep/Donate/Toss: Helen refuses tossing the Blue Cookie Tin, accepts Keep!
	check(house.open_decision_modal("cookie_tin"), "Opened decision modal for Blue Cookie Tin")
	check(not house._decision_photo.visible, "Other items do not show the Halloween photo")
	var push := house.choose_decision("toss")
	check(not bool(push["accepted"]), "Helen pushed back against tossing Cookie Tin")
	check(house._in_decision, "Modal stayed open after Helen's pushback")
	var keep_res := house.choose_decision("keep")
	check(bool(keep_res["accepted"]), "Helen agreed to Keep Cookie Tin")
	check(not house._in_decision and lr.keep_count == 1, "Cookie Tin moved to Keep Box (count == 1)")
	house.advance_dialogue()

	# Collaborative gentle persuasion on Broken VHS Rewinder (pushback once, then agrees on 2nd toss!)
	check(house.open_decision_modal("broken_vhs"), "Opened decision modal for Broken VHS")
	var vhs1 := house.choose_decision("toss")
	check(not bool(vhs1["accepted"]), "Helen hesitated on first VHS toss attempt")
	var vhs2 := house.choose_decision("toss")
	check(bool(vhs2["accepted"]) and lr.toss_count == 1, "Helen relented on second VHS toss attempt")
	house.advance_dialogue()

	# Collaborative Donate on Porcelain Figurines
	check(house.open_decision_modal("porcelain_figurines"), "Opened decision modal for Porcelain Figurines")
	var don_res := house.choose_decision("donate")
	check(bool(don_res["accepted"]) and lr.donate_count == 1, "Porcelain Figurines moved to Donate Box (count == 1)")
	house.advance_dialogue()

	# --- Section 4 Checks: Kitchen, Fridge, Deep Freezer, Pantry, Dishes & Scrub Sponge ---
	var kt: MomsHouseKitchen = house.kitchen
	check(kt != null, "MomsHouseKitchen initialized")
	check(kt.fridge_items.size() == 10, "10 expired fridge items spawned")
	check(kt.freezer_items.size() == 10, "10 frostbitten deep-freezer packages spawned")
	check(kt.pantry_items.size() == 12, "12 expired pantry items spawned")
	check(kt.dirty_dishes.size() == 8, "8 dirty dish stacks spawned")
	check(kt.sticky_spills.size() == 4, "4 sticky kitchen spills spawned")

	# Fridge & Deep Freezer require opening before clearing items
	check(not kt.clear_fridge_item(0), "Cannot grab fridge item while fridge is closed")
	check(kt.toggle_fridge(), "Opened Refrigerator")
	check(kt.clear_fridge_item(0), "Bagged expired fridge item #0")
	check(kt.fridge_cleared_total == 1, "Fridge cleared total == 1")

	check(not kt.clear_freezer_item(0), "Cannot grab freezer package while lid is closed")
	check(kt.toggle_freezer(), "Lifted Chest Deep Freezer lid")
	check(kt.clear_freezer_item(0), "Bagged frostbitten package #0")
	check(kt.freezer_cleared_total == 1, "Freezer cleared total == 1")

	# Pantry, Dirty Dishes & Scrub Sponge [4]
	check(kt.clear_pantry_item(0) and kt.pantry_cleared_total == 1, "Bagged expired pantry item #0")
	house.set_tool(MomsHouseController.ToolMode.SPONGE)
	check(house.active_tool == MomsHouseController.ToolMode.SPONGE, "Switched to [4] Scrub Sponge")
	check(kt.wash_dish_stack(0) and kt.dishes_washed_total == 1, "Washed dirty dish stack #0")
	check(kt.wipe_sticky_spill(0) and kt.spills_wiped_total == 1, "Wiped sticky kitchen spill #0")

	# --- Section 5 Checks: Bathroom Scrubbing, Medicine Cabinet & Alice's Old Childhood Bedroom ---
	var br: MomsHouseBackRooms = house.back_rooms
	check(br != null, "MomsHouseBackRooms initialized")
	check(br.bath_fixtures.size() == 3, "3 scrubbable bathroom fixtures (toilet, tub, sink)")
	check(br.expired_bottles.size() == 5, "5 expired medicine cabinet bottles")
	check(br.laundry_piles.size() == 9, "9 laundry/overflow piles")
	check(br.childhood_keepsakes.size() == 4, "4 childhood keepsakes")

	# Toilet scrubbing (3 passes) + Tub & Sink (2 passes each)
	for _p in range(3):
		check(br.scrub_bathroom_fixture("toilet"), "Scrubbed toilet pass")
	check(br.bath_scrubbed_total == 1, "Toilet scrubbed spotless")
	for _p in range(2):
		check(br.scrub_bathroom_fixture("tub"), "Scrubbed tub pass")
		check(br.scrub_bathroom_fixture("sink"), "Scrubbed sink pass")
	check(br.bath_scrubbed_total == 3, "All 3 bathroom fixtures scrubbed clean")

	# Medicine Cabinet open-gating & expired bottle clearing
	check(not br.clear_expired_bottle(0), "Cannot bag expired bottle while cabinet is closed")
	check(br.toggle_med_cabinet(), "Opened Medicine Cabinet")
	check(br.clear_expired_bottle(0) and br.bottles_cleared_total == 1, "Bagged expired bottle #0")

	# Alice's Old Bedroom: wipe dusty aquarium glass, clear laundry pile & tidy childhood keepsake
	check(br.wipe_old_aquarium(), "First wipe pass on dusty aquarium")
	check(br.wipe_old_aquarium() and br.aquarium_cleaned, "Second wipe pass cleaned aquarium glass")
	house.advance_dialogue()
	house.advance_dialogue()
	check(br.clear_laundry_pile(0) and br.laundry_cleared_total == 1, "Cleared laundry pile #0")
	check(br.tidy_keepsake(0) and br.keepsakes_tidied_total == 1, "Tidied lavender bunny plushie onto bed")

	# --- Section 6 & Polish Pass A Checks: Master Bedroom, Whole-House Gating, Checklist, Helen Movement & Save/Reload ---
	var fin: MomsHouseFinale = house.finale
	check(fin != null, "MomsHouseFinale initialized")
	check(fin.bedroom_piles.size() == 6, "6 master bedroom clutter piles spawned")
	check(fin.open_curtains() and fin.curtains_open, "Opened heavy curtains in Mom's room")
	check(fin.make_master_bed() and fin.bed_made, "Made Mom's queen bed")
	check(fin.place_clinic_referral() and fin.referral_placed, "Set clinic referral card on dresser")
	check(fin.tuck_facedown_photo() and fin.photo_tucked, "Tucked old photo into drawer")
	for i in range(6):
		check(fin.clear_bedroom_pile(i), "Cleared master bedroom pile #%d" % i)
	check(fin.is_master_complete(), "Mom's bedroom marked complete")
	# Whole-house gating: porch_ready must remain false until ALL 6 areas are done!
	check(not fin.porch_ready, "Whole-house gating blocks porch ending while other rooms remain")

	# Collapsible [Tab] Room Checklist toggle
	house.toggle_checklist()
	check(house._checklist_open and house._checklist_panel.visible, "Checklist opened")
	check(house._checklist_body.text.contains("Mom's Bedroom"), "Checklist lists Mom's Bedroom")
	house.toggle_checklist()
	check(not house._checklist_open, "Checklist closed")

	# Helen moves room-to-room with room-aware dialogue
	house._update_helen_for_alice_room("Kitchen & Dining")
	check(house.helen.current_zone == "kitchen", "Helen relocated to kitchen zone")
	var k_lines := house.helen.interact()
	check(k_lines.size() >= 1, "Helen gave kitchen-aware dialogue")
	for _i in range(k_lines.size()):
		house.advance_dialogue()

	# --- Polish Pass B Checks: Multi-Layer Hoard Mounds, Hidden Stains, Story Notes, Ambient Audio & Dumpster Lid ---
	var hd: MomsHouseHoard = house.hoard
	check(hd != null and hd.mounds.size() == 10 and hd.hidden_stains_total == 4, "10 hoard mounds & 4 hidden stains spawned")
	check(house._amb_outside.stream != null and house._amb_inside.stream != null and house._amb_porch_motif.stream != null, "Grounded ambient audio streams loaded")
	house.neighborhood.animate_dumpster_lid()
	for _lv in range(3):
		house.cleaning.carrying_tied_bag = false
		house.cleaning.bag_fill = 0
		check(hd.clear_mound_layer(0), "Peeled layer off hoard mound #0")
	check(hd.mounds_cleared_total == 1, "Hoard mound #0 fully cleared")
	check((hd.mounds[0]["body"] as CollisionObject3D).collision_layer == 0, "Walkway collider opened up after clearing mound #0")
	check((hd.mounds[0]["stain_node"] as Node3D).visible, "Hidden floor stain revealed underneath mound #0")
	house.cleaning.rinse_mop()
	check(hd.clean_hidden_stain(0) and hd.hidden_stains_cleaned == 1, "Mopped hidden floor stain underneath mound #0")
	check(hd.inspect_story_note("note_recital") and house._in_dialogue, "Inspected yellowed fridge sticky note")
	for _i in range(4):
		if house._in_dialogue:
			house.advance_dialogue()
	check(not house._in_dialogue, "Sticky note dialogue closed cleanly")

	# Save progress, destroy room, reload fresh MomsHouse.tscn, and verify state persisted!
	house.save_progress()
	house.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	var house2: MomsHouseController = scene.instantiate()
	add_child(house2)
	await get_tree().process_frame
	await get_tree().process_frame
	check(house2.cleaning.bags_dumped_total == 2, "Reloaded bags_dumped_total == 2")
	check(house2.hoard.mounds_cleared_total == 1 and house2.hoard.hidden_stains_cleaned == 1, "Reloaded hoard mound & hidden stain progress")
	check(house2.living_room.keep_count == 1 and house2.living_room.donate_count == 1, "Reloaded Keep & Donate box counts")
	check(house2.back_rooms.bath_scrubbed_total == 3, "Reloaded 3 scrubbed bathroom fixtures")
	check(not house2.cleaning.trash_items[0]["node"].visible, "Discarded models stay hidden after reload")
	check(house2.finale._bed_tidy_node.visible and not house2.finale._bed_mess_node.visible, "Made quilt survives reload")
	check(house2.finale._curtain_node.scale.z < .2, "Bedroom window is uncovered after reload")
	check(house2.finale.is_master_complete(), "Reloaded Mom's bedroom completion")
	check(house2.helen.current_zone == "kitchen", "Reloaded Helen's room zone")

	# Now finish every remaining item across all 6 areas and verify whole-house completion triggers Front Porch!
	for i in range(house2.hoard.mounds.size()):
		while int(house2.hoard.mounds[i]["layers_left"]) > 0:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.hoard.clear_mound_layer(i)
		if bool(house2.hoard.mounds[i]["has_stain"]) and not bool(house2.hoard.mounds[i]["stain_cleaned"]):
			house2.cleaning.rinse_mop()
			house2.hoard.clean_hidden_stain(i)
	for i in range(house2.cleaning.trash_items.size()):
		if house2.cleaning.trash_items[i]["active"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.cleaning.bag_trash_item(i)
	house2.cleaning.carrying_tied_bag = false
	house2.cleaning.bag_fill = 0
	for i in range(house2.cleaning.boxes.size()):
		if not house2.cleaning.boxes[i]["broken"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.cleaning.break_down_box(i)
	for i in range(house2.cleaning.dust_piles.size()):
		if not house2.cleaning.dust_piles[i]["swept"]:
			house2.cleaning.sweep_dust_pile(i)
	for i in range(house2.cleaning.floor_stains.size()):
		if not house2.cleaning.floor_stains[i]["cleaned"]:
			house2.cleaning.rinse_mop()
			house2.cleaning.scrub_floor_stain(i, 1.0)
	for i in range(house2.living_room.mail_stacks.size()):
		if not house2.living_room.mail_stacks[i]["cleared"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.living_room.clear_mail_stack(i)
	for i in range(house2.living_room.loose_books.size()):
		if not house2.living_room.loose_books[i]["shelved"]:
			house2.living_room.reshelve_book(i)
	for it in house2.living_room.sentimental_items:
		if not it["resolved"]:
			var allowed: Array = it["allowed"]
			house2.living_room.evaluate_decision(str(it["id"]), str(allowed[0]))
	if not house2.kitchen.fridge_open:
		house2.kitchen.toggle_fridge()
	for i in range(house2.kitchen.fridge_items.size()):
		if not house2.kitchen.fridge_items[i]["cleared"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.kitchen.clear_fridge_item(i)
	if not house2.kitchen.freezer_open:
		house2.kitchen.toggle_freezer()
	for i in range(house2.kitchen.freezer_items.size()):
		if not house2.kitchen.freezer_items[i]["cleared"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.kitchen.clear_freezer_item(i)
	for i in range(house2.kitchen.pantry_items.size()):
		if not house2.kitchen.pantry_items[i]["cleared"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.kitchen.clear_pantry_item(i)
	for i in range(house2.kitchen.dirty_dishes.size()):
		if not house2.kitchen.dirty_dishes[i]["washed"]:
			house2.kitchen.wash_dish_stack(i)
	for i in range(house2.kitchen.sticky_spills.size()):
		if not house2.kitchen.sticky_spills[i]["wiped"]:
			house2.kitchen.wipe_sticky_spill(i)
	if not house2.back_rooms.med_cabinet_open:
		house2.back_rooms.toggle_med_cabinet()
	for i in range(house2.back_rooms.expired_bottles.size()):
		if not house2.back_rooms.expired_bottles[i]["cleared"]:
			house2.cleaning.carrying_tied_bag = false
			house2.cleaning.bag_fill = 0
			house2.back_rooms.clear_expired_bottle(i)
	for i in range(house2.back_rooms.laundry_piles.size()):
		if not house2.back_rooms.laundry_piles[i]["cleared"]:
			house2.back_rooms.clear_laundry_pile(i)
	for i in range(house2.back_rooms.childhood_keepsakes.size()):
		if not house2.back_rooms.childhood_keepsakes[i]["tidied"]:
			house2.back_rooms.tidy_keepsake(i)

	check(house2.is_whole_house_complete(), "All 6 areas marked complete")
	check(house2.finale.porch_ready, "Whole-house completion unlocked Front Porch finale")
	check(house2.helen.current_zone == "porch", "Helen moved to Front Porch for finale")

	# Play final porch conversation and verify Ending Card opens cleanly
	house2.trigger_porch_ending()
	check(house2._in_dialogue and house2.finale.ending_seen, "Final porch conversation started")
	check(house2._dialogue_speaker.text == "Helen", "Helen starts the porch conversation")
	house2.advance_dialogue()
	check(house2._dialogue_speaker.text == "Alice", "Alice speaks under her own name")
	for _i in range(20):
		if house2._in_dialogue:
			house2.advance_dialogue()
	check(house2._in_ending and house2._ending_panel.visible, "Quiet Ending Card opened after porch conversation")
	house2.close_ending_card()
	check(not house2._in_ending, "Ending Card closed cleanly")

	MomsHouseController.clear_save()
	house2.queue_free()
	await get_tree().process_frame
	print("Mom's House Section 1-6 + Persistence/Gating/Helen tests finished: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
