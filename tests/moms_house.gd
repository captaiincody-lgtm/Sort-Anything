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
	check(house.helen != null and house.helen._head != null and house.helen._eyelids != null, "Helen NPC rig intact")
	house.helen.update_presence(0.1, Vector3(-4.2, 1.5, 6.0))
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

	# Collaborative Keep/Donate/Toss: Helen refuses tossing the Blue Cookie Tin, accepts Keep!
	check(house.open_decision_modal("cookie_tin"), "Opened decision modal for Blue Cookie Tin")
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

	# --- Section 6 Checks: Helen's Master Bedroom & Front Porch Ending Sequence ---
	var fin: MomsHouseFinale = house.finale
	check(fin != null, "MomsHouseFinale initialized")
	check(fin.bedroom_piles.size() == 6, "6 master bedroom clutter piles spawned")
	check(fin.open_curtains() and fin.curtains_open, "Opened heavy curtains in Mom's room")
	check(fin.make_master_bed() and fin.bed_made, "Made Mom's queen bed")
	check(fin.place_clinic_referral() and fin.referral_placed, "Set clinic referral card on dresser")
	check(fin.tuck_facedown_photo() and fin.photo_tucked, "Tucked old photo into drawer")
	for i in range(6):
		check(fin.clear_bedroom_pile(i), "Cleared master bedroom pile #%d" % i)
	check(fin.porch_ready, "Front porch ending ready once Mom's bedroom is cleared")
	check(house.helen.position.z > 7.5, "Helen moved out onto the Front Porch")

	# Play final porch conversation and verify Ending Card opens cleanly
	house.trigger_porch_ending()
	check(house._in_dialogue and fin.ending_seen, "Final porch conversation started")
	for _i in range(10):
		if house._in_dialogue:
			house.advance_dialogue()
	check(house._in_ending and house._ending_panel.visible, "Quiet Ending Card opened after porch conversation")
	house.close_ending_card()
	check(not house._in_ending, "Ending Card closed cleanly")

	house.queue_free()
	await get_tree().process_frame
	print("Mom's House Section 1-6 (COMPLETE) tests finished: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
