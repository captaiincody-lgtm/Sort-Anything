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

	# 1. Exterior neighborhood fixtures
	check(house.neighborhood != null, "NeighborhoodExterior built")
	check(house.neighborhood.car_node != null, "Alice's parked car spawned")
	check(house.neighborhood.dumpster_node != null, "Rental dumpster spawned")

	# 2. All 5 hinged doors exist & toggle
	check(house.layout.doors.size() == 5, "Expected 5 hinged doors, got %d" % house.layout.doors.size())
	for door_id in ["front_door", "alice_bedroom_door", "back_door", "bathroom_door", "master_bedroom_door"]:
		var opened := house.layout.toggle_door(door_id)
		check(opened, "Opened " + door_id)
		var closed := house.layout.toggle_door(door_id)
		check(not closed, "Closed " + door_id)

	# 3. Room zone detection across the entire house
	check(house.layout.get_room_name_at(Vector3(3.8, 0.1, 14.4)) == "Driveway & Street", "Driveway zone")
	check(house.layout.get_room_name_at(Vector3(-2.2, 0.3, 8.2)) == "Front Porch", "Front Porch zone")
	check(house.layout.get_room_name_at(Vector3(-4.0, 0.3, 4.0)) == "Living Room", "Living Room zone")
	check(house.layout.get_room_name_at(Vector3(5.0, 0.3, 4.0)) == "Kitchen & Dining", "Kitchen zone")
	check(house.layout.get_room_name_at(Vector3(6.5, 0.3, -1.0)) == "Back Utility Porch", "Back Utility Porch zone")
	check(house.layout.get_room_name_at(Vector3(-0.5, 0.3, -2.0)) == "Hallway", "Hallway zone")
	check(house.layout.get_room_name_at(Vector3(2.5, 0.3, -5.5)) == "Bathroom", "Bathroom zone")
	check(house.layout.get_room_name_at(Vector3(-5.5, 0.3, -4.5)) == "Alice's Old Bedroom", "Alice's Old Bedroom zone")
	check(house.layout.get_room_name_at(Vector3(6.5, 0.3, -5.0)) == "Mom's Bedroom", "Mom's Bedroom zone")

	# 4. Helen NPC spawned, animated & interactive
	check(house.helen != null, "Helen NPC spawned")
	check(house.helen._head != null, "Helen Head node found for look-at")
	check(house.helen._eyelids != null, "Helen Eyelids node found for blinking")
	house.helen.update_presence(0.1, Vector3(-4.2, 1.5, 6.0))
	var lines := house.helen.interact()
	check(lines.size() >= 2, "Helen returned grounded dialogue lines")
	check(house._in_dialogue, "Dialogue overlay opened")
	for _i in range(lines.size()):
		house.advance_dialogue()
	check(not house._in_dialogue, "Dialogue overlay closed cleanly after advancing")

	house.queue_free()
	await get_tree().process_frame
	print("Mom's House Section 1 tests finished: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
