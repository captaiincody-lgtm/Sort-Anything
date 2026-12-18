extends Node3D

var failures := 0
var released := 0
var departures: Array[bool] = []


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func doses(room: Node3D) -> Array:
	var result := []
	for v in room._vials:
		result.append_array(v.layers)
	result.sort()
	return result


func _ready() -> void:
	GameState.potion_room_state = {}
	var room := preload("res://scenes/PotionRoom.tscn").instantiate()
	add_child(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var event: EvilWizardEvent = room._wizard_event
	event.set_process(false)
	var space := get_world_3d().direct_space_state
	check(room._shelf_slots_by_bay.size() == 16, "Shelf count")
	var checked := 0
	for bay in room._shelf_slots_by_bay:
		for point in bay:
			var q := PhysicsRayQueryParameters3D.create(point + Vector3.UP*.038, point - Vector3.UP*.04, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and hit.collider.has_meta("shelf_surface") and absf(hit.position.y - point.y) < .002:
				checked += 1
	check(checked == 1280, "Shelf supports: %s" % checked)
	check(room._worktable_slots.size()==16 and room._giant_vials.size()==8, "Lost sorting stations")
	check(room._vials.size()==1056, "Unexpected vial count")
	for spot in room._worktable_slots:
		check(spot.distance_to(room._cheshire_body.position) > .48, "Blocked cat position")
	var old = GameState.potion_upgrades.duplicate(true)
	var held: PotionVial = room._vials[0]
	held.is_held = true
	var layers := held.layers.duplicate()
	var original := doses(room)
	event.wizard_tornado_finished.connect(func(n): released = n)
	event.wizard_left.connect(func(quiet): departures.append(quiet))
	GameState.potion_upgrades["cigarettes"] = 0
	event.trigger_visit()
	for i in 68: event._process(.025)
	check(event._tornado_node.visible and event._wiz_node.visible, "No spell")
	check(not event._caught_vials.has(held), "Held vial caught")
	check(event._caught_vials.size()==72, "Wrong tornado population")
	var group := event._caught_vials.duplicate()
	check(original==doses(room) and held.layers == layers, "Scramble lost doses")
	for i in 202: event._process(.025)
	check(released==72 and not event.is_active(), "Spell failed to finish")
	check(group.all(func(v): return not v.freeze), "Flying vial left frozen")
	GameState.potion_upgrades["cigarettes"] = 1
	event.trigger_visit()
	for i in 50: event._process(.033)
	check(event._smoke_particles.emitting and event._cig_prop.visible, "Quiet visit did not start")
	check(not event._tornado_node.visible, "Unexpected second spell")
	for i in 170: event._process(.033)
	check(departures == [false,true] and not event._wiz_node.visible and not event._smoke_particles.emitting, "Visit cleanup")
	check(original == doses(room), "Peaceful visit changed dose inventory")
	GameState.potion_upgrades.assign(old)
	held.is_held = false
	print("Moonlit checks: %d shelf slots, %d vials, %d released, %d failures" % [checked,room._vials.size(), released, failures])
	get_tree().quit(1 if failures else 0)
