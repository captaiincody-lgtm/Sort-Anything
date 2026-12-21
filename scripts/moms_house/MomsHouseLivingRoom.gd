class_name MomsHouseLivingRoom
extends Node3D

## Mom's House — Section 3: Living Room & Entryway Hoard + Helen's Collaborative Keep / Donate / Toss System
##  - 24 leaning Mail & Magazine stacks across Entryway & Living Room (bagged into Alice's trash bag)
##  - 18 loose Living Room Books piled by the built-in oak bookshelves (real-world echo of the Bookshop)
##  - KEEP Box & DONATE Box stations with visual stacked items
##  - 8 Personal / Sentimental Items requiring collaborative decisions with Helen (she can push back!)

signal progress_changed()
signal living_room_cleared()
signal toast_requested(msg: String)

const FLOOR_Y := MomsHouseLayout.FLOOR_Y

var _cleaning: MomsHouseCleaning

# Stations
var keep_box_node: Node3D
var donate_box_node: Node3D
var _keep_label: Label3D
var _donate_label: Label3D
var keep_count := 0
var donate_count := 0
var toss_count := 0

# Mail & Magazine Stacks: {id, pos, cleared, node, body}
var mail_stacks: Array[Dictionary] = []
var mail_cleared_total := 0

# Loose Living Room Books (reshelved onto West oak bookshelves): {id, pos, shelved, node, body, color}
var loose_books: Array[Dictionary] = []
var books_shelved_total := 0
var _shelved_books_root: Node3D

# 8 Collaborative Sentimental Items: {id, name, desc, pos, model, allowed, pushback, persuade_toss, toss_attempts, agree, resolved, choice, node, body}
var sentimental_items: Array[Dictionary] = []
var sentimental_resolved_total := 0
var _cleared_emitted := false


func build(cleaning_ref: MomsHouseCleaning) -> void:
	_cleaning = cleaning_ref
	_shelved_books_root = Node3D.new()
	add_child(_shelved_books_root)

	_build_keep_and_donate_boxes()
	_spawn_mail_and_magazine_stacks()
	_spawn_living_room_books()
	_spawn_sentimental_items()


func _mat(col: Color, rough := 0.78) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _build_keep_and_donate_boxes() -> void:
	# KEEP Box near the Living Room bookshelves
	keep_box_node = Node3D.new()
	keep_box_node.position = Vector3(-7.4, FLOOR_Y, 5.4)
	keep_box_node.rotation.y = 0.25
	add_child(keep_box_node)
	if ResourceLoader.exists("res://assets/models/moms_house/keep_box.glb"):
		keep_box_node.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/keep_box.glb", Vector3.ONE))
	_keep_label = Label3D.new()
	_keep_label.text = "KEEP BOX (0)"
	_keep_label.font_size = 24
	_keep_label.pixel_size = 0.0034
	_keep_label.modulate = Color("b6deb8")
	_keep_label.outline_modulate = Color("181d18")
	_keep_label.outline_size = 6
	_keep_label.position = Vector3(0.0, 0.64, 0.0)
	_keep_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	keep_box_node.add_child(_keep_label)

	# DONATE Box near the Front Entryway
	donate_box_node = Node3D.new()
	donate_box_node.position = Vector3(-0.9, FLOOR_Y, 6.75)
	donate_box_node.rotation.y = -0.20
	add_child(donate_box_node)
	if ResourceLoader.exists("res://assets/models/moms_house/donate_box.glb"):
		donate_box_node.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/donate_box.glb", Vector3.ONE))
	_donate_label = Label3D.new()
	_donate_label.text = "DONATE BOX (0)"
	_donate_label.font_size = 24
	_donate_label.pixel_size = 0.0034
	_donate_label.modulate = Color("b4d2ea")
	_donate_label.outline_modulate = Color("161c22")
	_donate_label.outline_size = 6
	_donate_label.position = Vector3(0.0, 0.64, 0.0)
	_donate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	donate_box_node.add_child(_donate_label)


func _spawn_mail_and_magazine_stacks() -> void:
	var spots: Array[Vector3] = [
		# Entryway clutter
		Vector3(-3.3, FLOOR_Y, 6.8), Vector3(-1.6, FLOOR_Y, 6.6), Vector3(-2.8, FLOOR_Y, 5.9),
		Vector3(-3.8, FLOOR_Y, 6.4), Vector3(-0.3, FLOOR_Y, 6.2), Vector3(-1.3, FLOOR_Y, 5.4),
		# Around sofa & coffee table center
		Vector3(-5.3, FLOOR_Y, 3.6), Vector3(-4.6, FLOOR_Y, 3.3), Vector3(-3.6, FLOOR_Y, 3.5),
		Vector3(-5.8, FLOOR_Y, 4.1), Vector3(-4.8, FLOOR_Y, 4.7), Vector3(-3.68, FLOOR_Y, 4.94),
		# By armchair & fireplace hearth
		Vector3(-7.4, FLOOR_Y, 4.4), Vector3(-7.6, FLOOR_Y, 3.7), Vector3(-6.9, FLOOR_Y, 6.1),
		Vector3(-5.2, FLOOR_Y, 6.4), Vector3(-6.4, FLOOR_Y, 6.7), Vector3(-7.8, FLOOR_Y, 4.9),
		# Near TV console & Living/Kitchen archway
		Vector3(-1.8, FLOOR_Y, 2.2), Vector3(-.48, FLOOR_Y, 1.67), Vector3(-2.4, FLOOR_Y, 2.7),
		Vector3(0.2, FLOOR_Y, 2.4), Vector3(0.3, FLOOR_Y, 5.8), Vector3(-0.4, FLOOR_Y, 5.02),
	]
	for i in range(spots.size()):
		var root := Node3D.new()
		root.position = spots[i]
		root.rotation.y = float(i) * 0.83
		add_child(root)
		var path := "res://assets/models/moms_house/mail_stack.glb" if (i % 2 == 0) else "res://assets/models/moms_house/magazine_pile.glb"
		if ResourceLoader.exists(path):
			root.add_child(AssetHelper.instantiate_glb(path, Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_mail_idx", i)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.38, 0.30, 0.38)
		col.shape = bs
		col.position = Vector3(0.0, 0.15, 0.0)
		body.add_child(col)
		root.add_child(body)
		mail_stacks.append({
			"id": i,
			"pos": spots[i],
			"cleared": false,
			"node": root,
			"body": body,
		})


func _spawn_living_room_books() -> void:
	# 18 loose paperbacks & hardcovers piled near the built-in West bookshelves (Bookshop echo!)
	var colors := [Color("593a4d"), Color("344f44"), Color("384664"), Color("7a5332"), Color("6c3b36"), Color("4a4559")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 30318
	for i in range(18):
		var cluster_z := 1.95 if i < 9 else 6.15
		var pos := Vector3(-8.05+(i%3)*.336, FLOOR_Y+.044, cluster_z-.47+(floori(i/3.0)%3)*.381)
		var col: Color = colors[i % colors.size()]
		var root := Node3D.new()
		root.position = pos
		root.rotation = Vector3(0.0, rng.randf_range(-.43,.43), 0.0)
		add_child(root)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.18, 0.042, 0.25)
		bm.material = _mat(col, 0.65)
		mi.mesh = bm
		root.add_child(mi)
		var pages := preload("res://scripts/moms_house/HouseCraft.gd").new(root)
		pages.box(.008,0,0,.17,.028,.252,"ebd7b0")
		pages.box(0,.021,-.036,.096,.003,.045,"dfb87c")
		pages.flush()

		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_book_idx", i)
		var csh := CollisionShape3D.new()
		var cbs := BoxShape3D.new()
		cbs.size = Vector3(0.24, 0.14, 0.28)
		csh.shape = cbs
		body.add_child(csh)
		root.add_child(body)

		loose_books.append({
			"id": i,
			"pos": pos,
			"shelved": false,
			"node": root,
			"body": body,
			"color": col,
		})


func _spawn_sentimental_items() -> void:
	var defs: Array[Dictionary] = [
		{
			"id": "cookie_tin",
			"name": "Blue Cookie Tin of Buttons",
			"desc": "A dented Danish butter cookie tin, heavy and rattling with decades of mismatched buttons.",
			"pos": Vector3(-5.95, FLOOR_Y + 0.44, 5.20), # Resting on armchair
			"model": "res://assets/models/moms_house/sewing_tin_real.glb",
			"allowed": ["keep"],
			"pushback": {
				"donate": "Not that tin, Alice. Your grandmother gave it to me when I moved out. Please put it in Keep.",
				"toss": "No—don't throw that away. It's the only thing of my mother's I still have. Put it in the Keep box.",
			},
			"persuade_toss": false,
			"agree": {
				"keep": "Thank you. I know it's silly keeping loose buttons, I just... I'm glad you asked first.",
			},
		},
		{
			"id": "halloween_photo",
			"name": "Framed Halloween Photo",
			"desc": "The same picture. I can see her face this time.",
			"photo": preload("res://assets/textures/story/halloween_mantel.png"),
			"pos": Vector3(-8.42, FLOOR_Y + 1.46, 4.15), # On fireplace mantel
			"model": "res://assets/models/moms_house/keepsake_frame.glb",
			"allowed": ["keep"],
			"pushback": {
				"donate": "Why would anyone else want a picture of you at seven? Put it in Keep, kiddo.",
				"toss": "Alice, please. You wouldn't take those little bat wings off for three days. Keep it.",
			},
			"persuade_toss": false,
			"agree": {
				"keep": "Leave it right there. Your dad had to stand in the flower bed to get us both in.",
			},
		},
		{
			"id": "old_coupons",
			"name": "Shoebox of 2014–2019 Coupons",
			"desc": "Hundreds of expired grocery flyers and clipped cents-off coupons bound in brittle rubber bands.",
			"pos": Vector3(-3.01, FLOOR_Y + .024, 5.11),
			"allowed": ["toss"],
			"pushback": {
				"keep": "...No, you don't have to humor me on those. The store closed four years ago. Toss them.",
				"donate": "Nobody can use expired coupons, Alice. Straight into the trash bag.",
			},
			"persuade_toss": false,
			"agree": {
				"toss": "I kept telling myself I'd sort them on Sunday. ...Feels weird seeing them actually go.",
			},
		},
		{
			"id": "porcelain_figurines",
			"name": "Chipped Porcelain Figurines",
			"desc": "Three tiny ceramic woodland animals from a thrift shelf; one has a chipped ear.",
			"pos": Vector3(-8.42, FLOOR_Y + 1.46, 4.75), # On fireplace mantel
			"allowed": ["keep", "donate"],
			"pushback": {
				"toss": "They're still intact, mostly... I can't stand hearing them break in the dumpster. Could we Donate them instead?",
			},
			"persuade_toss": false,
			"agree": {
				"keep": "Okay. Just on the top shelf where they won't get knocked over.",
				"donate": "Maybe somebody else will like them. Yeah... put them in Donate.",
			},
		},
		{
			"id": "fantasy_paperbacks",
			"name": "Dog-Eared Fantasy Paperbacks",
			"desc": "A bundle of worn fairy-tale and wizard paperbacks with cracked spines and folded corners.",
			"pos": Vector3(-6.93, FLOOR_Y + .02, 3.06),
			"model": "res://assets/models/moms_house/magazine_pile.glb",
			"allowed": ["keep", "donate"],
			"pushback": {
				"toss": "Don't trash books, Alice. I used to read those to you when it stormed. Keep or Donate them, please.",
			},
			"persuade_toss": false,
			"agree": {
				"keep": "Put them in Keep. I didn't think you even remembered those.",
				"donate": "Let's drop them at the library bin. Some other kid should get to read them.",
			},
		},
		{
			"id": "broken_vhs",
			"name": "Broken VHS Tape Rewinder",
			"desc": "A red plastic car-shaped tape rewinder missing its power cord.",
			"pos": Vector3(-2.148, FLOOR_Y + 0.58, 1.59), # Next to CRT TV
			"allowed": ["donate", "toss"],
			"pushback": {
				"keep": "Honestly? Even I know I'm never fixing it. We shouldn't keep it.",
				"toss": "Wait—I think it just needs a cord, I was going to check the garage...",
			},
			"persuade_toss": true,
			"agree": {
				"donate": "Maybe a collector wants it for parts. Put it in Donate.",
				"toss": "...No, you're right. We don't even have a VCR anymore. Go ahead and toss it.",
			},
		},
		{
			"id": "junk_catalogs",
			"name": "2016 Mail-Order Catalogs",
			"desc": "A heavy stack of unopened holiday catalogs addressed to 'Current Resident'.",
			"pos": Vector3(-1.9, FLOOR_Y, 5.9),
			"model": "res://assets/models/moms_house/magazine_pile.glb",
			"allowed": ["toss"],
			"pushback": {
				"keep": "Don't save junk mail for me, Alice. Let it go.",
				"donate": "That's just recycling—go ahead and bag it.",
			},
			"persuade_toss": false,
			"agree": {
				"toss": "Why did I even carry those in from the mailbox... Straight to the trash.",
			},
		},
		{
			"id": "baby_blanket",
			"name": "Folded Knitted Baby Blanket",
			"desc": "A faded pale-mint knitted blanket tucked behind the sofa cushion, still soft.",
			"pos": Vector3(-3.3, FLOOR_Y + 0.46, 2.25), # On sofa end
			"allowed": ["keep"],
			"pushback": {
				"donate": "No. That was yours from the hospital, Alice. Put it in the Keep box.",
				"toss": "Absolutely not. I don't care how frayed the edge is—please put it in Keep.",
			},
			"persuade_toss": false,
			"agree": {
				"keep": "Thank you. I'll wash it once we can get to the laundry room.",
			},
		},
	]

	for i in range(defs.size()):
		var d: Dictionary = defs[i].duplicate(true)
		d["resolved"] = false
		d["choice"] = ""
		d["toss_attempts"] = 0

		var root := Node3D.new()
		root.position = d["pos"]
		add_child(root)
		var mpath := str(d.get("model",""))
		if mpath.is_empty():
			preload("res://scripts/moms_house/HouseClutter.gd").new(root).keepsake(d["id"])
		elif ResourceLoader.exists(mpath):
			root.add_child(AssetHelper.instantiate_glb(mpath, Vector3.ONE))

		if d.has("photo"):
			root.rotation.y = PI / 2.0
			_mount_print(root, d["photo"])

		# Subtle warm floating marker dot so players can spot collaborative keepsakes in the clutter
		var dot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.036
		sm.height = 0.072
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color("e8dca8")
		dmat.emission_enabled = true
		dmat.emission = Color("e8dca8")
		dmat.emission_energy_multiplier = 1.4
		sm.material = dmat
		dot.mesh = sm
		dot.position = Vector3(0.0, 0.34, 0.0)
		root.add_child(dot)

		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_sentimental_id", str(d["id"]))
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.42, 0.36, 0.42)
		col.shape = bs
		col.position = Vector3(0.0, 0.18, 0.0)
		body.add_child(col)
		root.add_child(body)

		d["node"] = root
		d["marker"] = dot
		d["body"] = body
		sentimental_items.append(d)


# Fit the print to the tilted insert in keepsake_frame.glb, facing into the room.
func _mount_print(frame: Node3D, photo: Texture2D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = photo
	mat.emission_enabled = true
	mat.emission_texture = photo
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.24
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.24)
	quad.material = mat
	var picture := MeshInstance3D.new()
	picture.mesh = quad
	picture.rotation.x = -0.18
	picture.position = Vector3(0, 0.15, 0.014) + picture.basis.z * 0.006
	frame.add_child(picture)


func _finish_keepsake(it: Dictionary) -> void:
	(it["body"] as CollisionObject3D).collision_layer = 0
	(it["marker"] as Node3D).hide()
	# Helen wants this one to stay right where it is.
	(it["node"] as Node3D).visible = it.has("photo") and it["choice"] == "keep"


# ---------------- Actions ----------------

func clear_mail_stack(idx: int) -> bool:
	if idx < 0 or idx >= mail_stacks.size() or mail_stacks[idx]["cleared"]:
		return false
	if _cleaning.carrying_tied_bag:
		toast_requested.emit("Carry your full trash bag out to the dumpster first!")
		return false
	mail_stacks[idx]["cleared"] = true
	mail_cleared_total += 1
	(mail_stacks[idx]["body"] as CollisionObject3D).collision_layer = 0
	var root: Node3D = mail_stacks[idx]["node"]
	var tw := create_tween()
	tw.tween_property(root, "scale", Vector3.ZERO, 0.18)
	tw.tween_callback(func(): root.visible = false)

	_cleaning.bag_fill += 1
	_cleaning.trash_bagged_total += 1
	if _cleaning.bag_fill >= MomsHouseCleaning.BAG_CAPACITY:
		_cleaning.carrying_tied_bag = true
		toast_requested.emit("Trash bag full! Haul it out to the green dumpster.")
	SoundManager.play_sfx("paper_rustle", randf_range(0.88, 1.08), -5.0)
	_cleaning.progress_changed.emit()
	progress_changed.emit()
	_check_living_room_cleared()
	return true


func reshelve_book(idx: int) -> bool:
	if idx < 0 or idx >= loose_books.size() or loose_books[idx]["shelved"]:
		return false
	loose_books[idx]["shelved"] = true
	books_shelved_total += 1
	(loose_books[idx]["body"] as CollisionObject3D).collision_layer = 0
	(loose_books[idx]["node"] as Node3D).visible = false

	# Place the book spine neatly on the built-in West oak bookshelves
	var shelf_idx := books_shelved_total - 1
	var is_second := shelf_idx >= 9
	var local_i := shelf_idx % 9
	var bz := 1.85 if not is_second else 6.35
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.25, 0.055)
	bm.material = _mat(loose_books[idx]["color"], 0.60)
	mi.mesh = bm
	mi.position = Vector3(-8.54, FLOOR_Y + 0.65 + float(int(local_i / 5)) * 0.48, bz - 0.52 + float(local_i % 5) * 0.24)
	_shelved_books_root.add_child(mi)

	SoundManager.play_sfx("book_thwack_0", randf_range(0.95, 1.12), -6.0)
	progress_changed.emit()
	_check_living_room_cleared()
	return true


func get_sentimental_item(item_id: String) -> Dictionary:
	for it in sentimental_items:
		if str(it["id"]) == item_id:
			return it
	return {}


func evaluate_decision(item_id: String, choice: String) -> Dictionary:
	for it in sentimental_items:
		if str(it["id"]) != item_id or it["resolved"]:
			continue
		var allowed: Array = it["allowed"]
		var pushback: Dictionary = it["pushback"]

		# Special gentle-persuasion case (e.g. Broken VHS Rewinder: Helen hesitates once, then agrees!)
		if choice == "toss" and bool(it["persuade_toss"]) and int(it["toss_attempts"]) == 0:
			it["toss_attempts"] = 1
			return {
				"accepted": false,
				"helen_line": str(pushback.get("toss", "Hold on, let's think about that one.")),
			}

		if not allowed.has(choice):
			return {
				"accepted": false,
				"helen_line": str(pushback.get(choice, "Not that one, Alice. Let's pick something else.")),
			}

		# Agreed! Move item to KEEP box, DONATE box, or Trash Bag
		it["resolved"] = true
		it["choice"] = choice
		sentimental_resolved_total += 1
		_finish_keepsake(it)

		if choice == "keep":
			keep_count += 1
			_keep_label.text = "KEEP BOX (%d)" % keep_count
			_add_box_visual(keep_box_node, keep_count, Color("9ec49f"))
		elif choice == "donate":
			donate_count += 1
			_donate_label.text = "DONATE BOX (%d)" % donate_count
			_add_box_visual(donate_box_node, donate_count, Color("98b9d6"))
		elif choice == "toss":
			toss_count += 1
			if not _cleaning.carrying_tied_bag:
				_cleaning.bag_fill = mini(MomsHouseCleaning.BAG_CAPACITY, _cleaning.bag_fill + 1)
				if _cleaning.bag_fill >= MomsHouseCleaning.BAG_CAPACITY:
					_cleaning.carrying_tied_bag = true
			_cleaning.progress_changed.emit()

		SoundManager.play_sfx("paper_rustle", 0.96, -5.0)
		progress_changed.emit()
		_check_living_room_cleared()
		return {
			"accepted": true,
			"helen_line": str((it["agree"] as Dictionary).get(choice, "Okay. Thank you for asking me first.")),
		}
	return {"accepted": false, "helen_line": ""}


func _add_box_visual(box_node: Node3D, count: int, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.14, 0.14)
	bm.material = _mat(col, 0.72)
	mi.mesh = bm
	var slot := (count - 1) % 6
	mi.position = Vector3(-0.18 + float(slot % 3) * 0.18, 0.14 + float(int(slot / 3)) * 0.12, -0.08 + float(slot % 2) * 0.16)
	box_node.add_child(mi)


func _check_living_room_cleared() -> void:
	if _cleared_emitted:
		return
	if mail_cleared_total >= mail_stacks.size() and books_shelved_total >= loose_books.size() and sentimental_resolved_total >= sentimental_items.size():
		_cleared_emitted = true
		living_room_cleared.emit()


func get_summary_text() -> String:
	return "Mail: %d/%d  •  Books: %d/%d  •  With Mom: %d/%d  (Keep %d / Donate %d)" % [
		mail_cleared_total, mail_stacks.size(),
		books_shelved_total, loose_books.size(),
		sentimental_resolved_total, sentimental_items.size(),
		keep_count, donate_count,
	]


func is_complete() -> bool:
	return mail_cleared_total >= mail_stacks.size() \
		and books_shelved_total >= loose_books.size() \
		and sentimental_resolved_total >= sentimental_items.size()


func serialize() -> Dictionary:
	var mail_done: Array[int] = []
	for i in range(mail_stacks.size()):
		if mail_stacks[i]["cleared"]:
			mail_done.append(i)
	var books_done: Array[int] = []
	for i in range(loose_books.size()):
		if loose_books[i]["shelved"]:
			books_done.append(i)
	var choices := {}
	for it in sentimental_items:
		if it["resolved"]:
			choices[str(it["id"])] = str(it["choice"])
	return {
		"mail_done": mail_done,
		"books_done": books_done,
		"choices": choices,
	}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	for idx_v in d.get("mail_done", []):
		var idx := int(idx_v)
		if idx >= 0 and idx < mail_stacks.size() and not mail_stacks[idx]["cleared"]:
			mail_stacks[idx]["cleared"] = true
			mail_cleared_total += 1
			(mail_stacks[idx]["body"] as CollisionObject3D).collision_layer = 0
			(mail_stacks[idx]["node"] as Node3D).visible = false

	for idx_v in d.get("books_done", []):
		var idx := int(idx_v)
		if idx >= 0 and idx < loose_books.size() and not loose_books[idx]["shelved"]:
			loose_books[idx]["shelved"] = true
			books_shelved_total += 1
			(loose_books[idx]["body"] as CollisionObject3D).collision_layer = 0
			(loose_books[idx]["node"] as Node3D).visible = false
			var shelf_idx := books_shelved_total - 1
			var is_second := shelf_idx >= 9
			var local_i := shelf_idx % 9
			var bz := 1.85 if not is_second else 6.35
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.25, 0.055)
			bm.material = _mat(loose_books[idx]["color"], 0.60)
			mi.mesh = bm
			mi.position = Vector3(-8.54, FLOOR_Y + 0.65 + float(int(local_i / 5)) * 0.48, bz - 0.52 + float(local_i % 5) * 0.24)
			_shelved_books_root.add_child(mi)

	var choices = d.get("choices", {})
	if typeof(choices) == TYPE_DICTIONARY:
		for it in sentimental_items:
			var iid := str(it["id"])
			if choices.has(iid) and not it["resolved"]:
				var ch := str(choices[iid])
				it["resolved"] = true
				it["choice"] = ch
				sentimental_resolved_total += 1
				_finish_keepsake(it)
				if ch == "keep":
					keep_count += 1
					_keep_label.text = "KEEP BOX (%d)" % keep_count
					_add_box_visual(keep_box_node, keep_count, Color("9ec49f"))
				elif ch == "donate":
					donate_count += 1
					_donate_label.text = "DONATE BOX (%d)" % donate_count
					_add_box_visual(donate_box_node, donate_count, Color("98b9d6"))
				elif ch == "toss":
					toss_count += 1
	_cleared_emitted = is_complete()
	progress_changed.emit()
