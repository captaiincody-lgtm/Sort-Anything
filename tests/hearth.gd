extends Node3D
## Check the same ray and collision layers used by the hallway's interaction prompt.
var failures := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failures += 1


func _ready() -> void:
	var room := preload("res://scenes/Hallway.tscn").instantiate() as HallwayController
	add_child(room)
	room.set_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var house := room._house
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [room._player.get_rid()]
	var doors := 0
	var examined := 0
	for body in room.find_children("*","StaticBody3D",true,false):
		if body.has_meta("hall_door"):
			var id: String = body.get_meta("hall_door").id
			var point: Vector3 = body.global_position + Vector3.UP * 1.55
			var start: Vector3 = point + body.global_basis.z * 2.3
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start,point,0xFFFFFFFF,exclude))
			check(hit.get("collider") == body, "Blocked entrance to "+id)
			doors += 1
		if body.has_meta("house_inspect") and body.global_position.z > -23.:
			var nameplate: String = body.get_meta("house_inspect").title
			var pos: Vector3 = body.global_position
			var accessible := false
			for j in 16:
				var start := Vector3(pos.x + 1.48*cos(j*PI/8.),1.55,pos.z + 1.48*sin(j*PI/8.))
				if not HouseInterior.contains(start): continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start,pos,0xFFFFFFFF,exclude))
				if hit.get("collider") == body:
					accessible = true
					break
			check(accessible,"Blocked interaction at "+nameplate)
			examined += 1
	# The front door is a StoryHotspot now (it leads outside), so 13 inspect points remain.
	check(doors==7 and examined==13,"Missing door or inspection point")
	for x in [-.37,0.,.37]:
		for y in [.16,1.54]:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x,y,2.3),Vector3(x,y,-19.4),1,exclude)
			check(space.intersect_ray(ray).is_empty(),"Obstructed hall")
	var kitchen := PhysicsRayQueryParameters3D.create(Vector3(.61,1.5,-19.4),Vector3(.61,1.5,-23.65),1,exclude)
	check(space.intersect_ray(kitchen).is_empty(),"Obstructed kitchen")
	check(house.get_floor_surface(Vector3(1.7,0,-20.3))=="rug","Chair rug footsteps")
	check(house.get_floor_surface(Vector3(-3.3,0,-19.6))=="rug","Sofa rug footsteps")
	check(house.get_floor_surface(Vector3(.3,0,-24.))=="stone","Kitchen footsteps")
	print("Hallway and parlor checked ",doors," doors and ",examined," details. Failures = ",failures)
	get_tree().quit(1 if failures else 0)
