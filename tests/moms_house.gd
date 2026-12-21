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

	house.queue_free()
	await get_tree().process_frame
	print("Mom's House Section 1 & 2 tests finished: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
