extends Node3D
## Grandma White's button parlour: 18,650 buttons, jars, tins, saving, the shop, and the Eat Me cake.
## Run: godot --headless --path . res://tests/button_room.tscn   (use a blank user data dir)

var failures := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		push_error(msg)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _aim_mound(p: FirstPersonController, m: ButtonManager, at: Vector3) -> int:
	p.global_position = at + Vector3(0, 0, 1.6)
	p.rotation.y = 0.0
	p._pitch = -0.85
	p.head.rotation.x = p._pitch
	await frames(3)
	var o := p.camera.global_position
	var d := -p.camera.global_transform.basis.z
	var hit := p.get_aim_ray(4.0)
	check(not hit.is_empty(), "Aim ray at a heap should hit the floor")
	return m.find_aimed(o, d, o.distance_to(hit.get("position", o)))


func _ready() -> void:
	# --- catalog ---
	check(ButtonCatalog.total() == 18650, "There should be 18,650 buttons (got %d)" % ButtonCatalog.total())
	check(ButtonCatalog.count() == 25, "25 kinds of button")
	var shapes := {}
	var sizes := {}
	var colors := {}
	for t in ButtonCatalog.count():
		var ty := ButtonCatalog.get_type(t)
		shapes[ty["shape"]] = true
		sizes[snappedf(float(ty["size"]), 0.005)] = true
		colors[ButtonCatalog.color(t).to_html(false)] = true
		check(ButtonShapes.mesh_for(t) != null, "No mesh for %s" % ty["name"])
	check(shapes.size() >= 10, "Buttons need a variety of shapes (%d)" % shapes.size())
	check(sizes.size() >= 4, "Buttons need a variety of sizes (%d)" % sizes.size())
	check(colors.size() == 25, "Every kind should have its own colour")

	var room: ButtonRoomController = load("res://scenes/ButtonRoom.tscn").instantiate()
	add_child(room)
	await frames(5)
	var p := room._player
	var m := room.mgr
	check(m.total == 18650, "Room spawned %d buttons" % m.total)
	check(m.jars.size() == 25 and m.tins.size() == 6, "25 jars and 6 tins")
	var loose := 0
	for t in 25:
		loose += m.loose_count(t)
	check(loose > 12000 and loose < 18650, "Most buttons loose on the floor (%d)" % loose)

	# --- the room ---
	var par := room.parlour
	check(par.grandma != null and par.grandma.rabbit != null, "Grandma White and her rabbit")
	check(par.cake.has_meta("eat_me") and par.bottle.has_meta("drink_me"), "Eat Me cake and Drink Me bottle")
	check(absf(par.grandma.rabbit.global_position.y - 0.748) < 0.05, "The rabbit sits on Grandma's table")
	for meta in ["card_plush", "dormouse", "top_hat", "cheshire_painting", "tiny_door", "roses", "caterpillar", "grandma_shop", "hallway_exit"]:
		check(par.find_children("*", "StaticBody3D", true, false).any(func(b): return b.has_meta(meta)), "Missing %s" % meta)
	check(MerchantCounter_kind_ok(), "Button shop is merchant kind 3 with Grandma White")

	# --- the jars on the hutch and buttons on the cushions can be aimed at ---
	var space := get_world_3d().direct_space_state
	# The painted face and the wall rail meet at eye height above the mantel.
	for side in [-1.0, 0.0, 1.0]:
		var eye := Vector3(5.2, 1.56, side * 1.75)
		var face := Vector3(Parlour.HALF_X, 2.35, 0)
		var ray := PhysicsRayQueryParameters3D.create(eye, face)
		var result := space.intersect_ray(ray)
		check(not result.is_empty() and result.collider.has_meta("cheshire_painting"), "Portrait interaction blocked")
	var jpos := m.jars[12].global_position + Vector3(0, 0.15, 0)
	var jq := PhysicsRayQueryParameters3D.create(jpos + Vector3(0, 0.2, 1.5), jpos)
	jq.collision_mask = 0xFFFFFFFF
	check(space.intersect_ray(jq).get("collider") is ButtonJar, "A jar on the hutch should be the first thing the aim ray hits")
	var sq := PhysicsRayQueryParameters3D.create(Vector3(5.2, 1.5, -1.75), Vector3(5.2, 0.0, -1.75))
	check(float(space.intersect_ray(sq).get("position", Vector3.ZERO).y) < 0.575, "Armchair cushion collider should sit under the buttons on it")

	# --- pick, scoop, jar ---
	var bi := await _aim_mound(p, m, Vector3(1.4, 0, -3.6))
	check(bi >= 0, "Should be aiming at a button in the heap")
	var t := m.b_type[bi]
	var got := m.pick(bi, 4, 0.6)
	check(got >= 1 and m.held_total == got, "Picked %d" % got)
	var sc := m.scoop(Vector3(1.4, 0.05, -3.6), t, 0.9, 30)
	await frames(30)
	check(m.held_count(t) == got + sc, "Held count after scoop")
	var jar: ButtonJar = m.jars[3]
	var n := m.deposit(jar)
	await frames(40)
	check(n == got + sc and jar.type_idx == t and jar.count == n, "Deposit into an empty jar claims it (%d/%d)" % [jar.count, n])
	check(GameState.button_sorted == n and GameState.button_thimbles == n, "A thimble per button jarred")
	check(GameState.has_badge("first_button"), "First button badge")
	# a second kind can't use the same jar
	var bi2 := await _aim_mound(p, m, Vector3(-3.6, 0, -3.4))
	if bi2 >= 0 and m.b_type[bi2] != t:
		m.pick(bi2)
		await frames(20)
		check(m.deposit(jar) == 0, "A jar only takes its own kind")
		m.drop_active(Vector3(-3.6, 0.0, -2.0))
		await frames(30)

	# --- the real controls: click a button in a heap, then pour into its jar with E ---
	var held0 := m.held_total
	var bi3 := await _aim_mound(p, m, Vector3(3.8, 0, -3.2))
	if bi3 >= 0:
		Input.action_press("primary_action")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("primary_action")
		await frames(20)
		check(m.held_total > held0, "Left click should pick up the aimed button")

	# --- tins ---
	var tin: ButtonTin = m.tins[0]
	var poured := m.pour_tin(tin)
	await frames(90)
	check(poured > 400 and tin.poured, "Tin should pour out (%d)" % poured)

	# --- save & restore ---
	room._save_room_state(false)
	var st := GameState.button_room_state.duplicate(true)
	room.queue_free()
	await frames(3)
	GameState.button_room_state = st
	var room2: ButtonRoomController = load("res://scenes/ButtonRoom.tscn").instantiate()
	add_child(room2)
	await frames(5)
	var j2: ButtonJar = room2.mgr.jars[3]
	check(j2.type_idx == t and j2.count == n, "Jar restored after reload (%d)" % j2.count)
	check(room2.mgr.tins[0].poured, "Poured tin stays poured")
	check(GameState.button_sorted == n, "Sorted count restored")
	p = room2._player

	# --- Eat Me / Drink Me ---
	p.global_position = Vector3(2.6, 0.1, 3.0)
	await frames(10)
	check(p.grow_giant() and p.is_giant and p.is_prone, "Cake makes Alice giant and crawling")
	await frames(60)
	check(p.scale.x > 2.0, "Giant scale")
	check(not p._has_headroom(p._standing_height * p._shrink_scale), "Too tall to stand under the parlour ceiling")
	check(not p.grow_giant(), "Can't get bigger than giant")
	p.toggle_shrink_potion()
	await frames(60)
	check(not p.is_giant and absf(p.scale.x - 1.0) < 0.02, "Shrink elixir returns giant Alice to normal")
	p.grow_giant()
	await frames(60)
	check(p.return_to_normal_size() and not p.is_giant, "Drink Me returns giant Alice to normal")
	await frames(60)
	check(p.grow_giant(), "The cake can be eaten again")
	await frames(60)
	room2._save_room_state(false)

	# --- potion cat renamed ---
	var src := FileAccess.get_file_as_string("res://scripts/potion_room/PotionRoomController.gd")
	check(src.find("Mochi") < 0 and src.find("Cheshire") >= 0, "Potion room cat should be Cheshire")

	print("Button room checks finished with %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func MerchantCounter_kind_ok() -> bool:
	var ui := ButtonShopUI.new()
	add_child(ui)
	var ok: bool = ui.kind == 3 and ui.KEEPERS[3] == "Grandma White" and ResourceLoader.exists("res://assets/textures/merchants/grandma_white.png")
	ui.queue_free()
	return ok
