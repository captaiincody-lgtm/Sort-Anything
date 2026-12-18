extends Node3D
## Isolated tests for sight lines, reaction time, occlusion and wardrobe aiming.
var errors := 0

func check(ok: bool, note: String) -> void:
	if not ok:
		push_error(note)
		errors += 1


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		print("Run with a fresh user directory.")
		get_tree().quit(2)
		return
	var room: PlayerBedroomController = preload("res://scenes/PlayerBedroom.tscn").instantiate()
	room.show_start_menu_on_ready = false
	add_child(room)
	var player := room._player
	player.set_physics_process(false)
	player.set_process(false)
	room.set_process(false)
	var eye := player.camera
	eye.global_position = Vector3(1.56,1.65,2.08)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var wardrobe := room._wardrobe
	for opened in [false,true]:
		room._closet_open = opened
		for i in 45: room._process(1./60.)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for hook in wardrobe._hooks:
			var body := hook.get_parent() as StaticBody3D
			var id: String = body.get_meta("closet_outfit")
			eye.look_at(body.global_position-Vector3.UP*.42)
			var hit := player.get_aim_ray(4.5)
			var target: Node = hit.get("collider")
			if not opened:
				check(target and target.has_meta("closet_door"),"Closed door fails to shield "+id)
				continue
			check(target==body,"Can't reach "+id)
			for i in 12: room._process(1./60.)
			check(hook.rotation.x<-.1,"Missing selection response "+id)
			var was := GameState.equipped_bedroom_outfit
			Input.action_press("interact")
			room._process(.016)
			Input.action_release("interact")
			await get_tree().process_frame
			check(GameState.equipped_bedroom_outfit==(id if GameState.is_outfit_unlocked(id) else was),"Outfit gate "+id)
	room._closet_open = false
	for i in 60: room._process(1./60.)
	check(wardrobe._lamp.light_energy<.001,"Lamp stayed on")
	# Exercise the same projection on both sides of the actual game viewport.
	var haunt := room._shadow_haunt
	eye.global_position = Vector3(0,1.66,12.)
	eye.global_rotation = Vector3.ZERO
	var screen := eye.get_viewport().get_visible_rect().size
	for frac in [.08,.92]:
		var mark := eye.project_position(screen*Vector2(frac,.5),3.)-Vector3.UP*1.66
		haunt.setup_spots([mark])
		haunt._cooldown = 0.
		haunt.update_haunting(.016,eye,false)
		check(haunt.is_showing(),"No apparition at "+str(frac))
		haunt.update_haunting(.32,eye,false)
		check(haunt._state=="peripheral_lurk","Fled without being seen")
		eye.look_at(mark+Vector3.UP*1.66)
		haunt.update_haunting(.016,eye,false)
		check(haunt._state=="dart_away","Failed to notice camera")
		haunt.update_haunting(.26,eye,false)
		check(not haunt.is_showing(),"Still visible after retreat")
		eye.global_rotation = Vector3.ZERO
		haunt._cooldown = 0.
		haunt.update_haunting(.01,eye,false)
		haunt.update_haunting(.01,eye,true)
		check(not haunt.is_showing(),"Menu failed to suppress apparition")
	haunt.setup_spots([Vector3(0,0,8),Vector3(0,0,18),Vector3(10,0,10)])
	check(not haunt._try_spawn_in_periphery(eye),"Central or offscreen appearance")
	var wall := room._make_static_box(Vector3(15,4,.18),Vector3(0,1.66,10.5),StandardMaterial3D.new())
	await get_tree().physics_frame
	await get_tree().physics_frame
	haunt.setup_spots([eye.project_position(screen*Vector2(.09,.5),3.)-Vector3.UP*1.66])
	check(not haunt._try_spawn_in_periphery(eye),"Spawn behind wall")
	wall.queue_free()
	haunt.show_scripted(Vector3(0,0,8),eye.global_position)
	var tilt := haunt._entity._head.rotation.z
	haunt.update_haunting(.44,eye,true)
	check(absf(haunt._entity._head.rotation.z-tilt)>.22,"Scripted head tilt missing")
	haunt.hide_scripted()
	room.queue_free()
	await get_tree().process_frame
	print("Five outfits and peripheral haunt checks finished with ",errors," failures")
	get_tree().quit(1 if errors else 0)
