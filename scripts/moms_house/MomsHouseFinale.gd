class_name MomsHouseFinale
extends Node3D

## Mom's House — Section 6: Helen's Master Bedroom & The Front Porch Ending Sequence
##  - Master Bedroom:
##      * Heavy drawn curtains ([E] Open Curtains -> lets pale autumn light into the room)
##      * 6 Bedroom clutter / laundry piles
##      * Unmade Queen Bed ([E] Make the Bed)
##      * Unopened Clinic Referral Letter ([E] Set neatly by the nightstand lamp)
##      * Face-down Old Photo ([E] Tuck quietly in the dresser drawer)
##  - Front Porch Ending Beat:
##      * Once Helen's Bedroom is cleared, Helen moves out to the Front Porch and the overcast
##        sky subtly thins to a soft late-afternoon amber break.
##      * Talking to Helen on the porch plays the quiet, grounded final conversation
##        (not a magic cure — the beginning of healing) and opens the Ending Summary Card.

signal progress_changed()
signal master_bedroom_cleared()
signal ending_dialogue_requested(speaker: String, lines: Array[String])
signal toast_requested(msg: String)

const Craft := preload("res://scripts/moms_house/HouseCraft.gd")
const Furnishings := preload("res://scripts/moms_house/HouseFurnishings.gd")
const FLOOR_Y := MomsHouseLayout.FLOOR_Y

var _cleaning: MomsHouseCleaning

var curtains_open := false
var bed_made := false
var referral_placed := false
var photo_tucked := false
var porch_ready := false
var ending_seen := false

var bedroom_piles: Array[Dictionary] = [] # 6 clutter/laundry piles
var piles_cleared_total := 0

var _curtain_node: Node3D
var _curtain_body: StaticBody3D
var _window_light: OmniLight3D
var _bed_mess_node: Node3D
var _bed_tidy_node: Node3D
var _bed_body: StaticBody3D
var _referral_node: Node3D
var _referral_body: StaticBody3D
var _photo_node: Node3D
var _photo_body: StaticBody3D


func build(cleaning_ref: MomsHouseCleaning) -> void:
	_cleaning = cleaning_ref
	_build_curtains_and_window_light()
	_build_master_bed_state()
	_build_personal_bedroom_items()
	_build_bedroom_clutter()


func _mat(col: Color, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _build_curtains_and_window_light() -> void:
	# Interactive curtain trigger over Helen's East bedroom window (X = 8.86, Z = -4.6)
	_curtain_node = Node3D.new()
	_curtain_node.position = Vector3(8.78, FLOOR_Y + 1.48, -4.6)
	add_child(_curtain_node)

	var drape := Craft.new(_curtain_node)
	drape.at(0,0,0,-PI/2)
	drape.curtain(0,0,0,2.15,1.84,"5d4648",19)
	drape.flush()

	_curtain_body = StaticBody3D.new()
	_curtain_body.collision_layer = 4
	_curtain_body.set_meta("moms_master_curtains", true)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.30, 1.85, 2.20)
	col.shape = bs
	_curtain_body.add_child(col)
	_curtain_node.add_child(_curtain_body)

	# Pale late-afternoon autumn light that enters once curtains are drawn open
	_window_light = OmniLight3D.new()
	_window_light.position = Vector3(8.0, FLOOR_Y + 1.65, -4.6)
	_window_light.light_color = Color("f4dec2")
	_window_light.light_energy = 0.0
	_window_light.omni_range = 4.8
	add_child(_window_light)


func _build_master_bed_state() -> void:
	# Queen bed sits at Vector3(7.45, FLOOR_Y + 0.54, -5.9)
	_bed_mess_node = Node3D.new()
	_bed_mess_node.position = Vector3(7.45, FLOOR_Y + 0.68, -5.9)
	add_child(_bed_mess_node)
	Furnishings.new(_bed_mess_node).master_bedding(true)

	_bed_tidy_node = Node3D.new()
	_bed_tidy_node.position = Vector3(7.45, FLOOR_Y + 0.68, -5.9)
	_bed_tidy_node.visible = false
	add_child(_bed_tidy_node)
	Furnishings.new(_bed_tidy_node).master_bedding(false)

	_bed_body = StaticBody3D.new()
	_bed_body.collision_layer = 4
	_bed_body.position = Vector3(7.45, FLOOR_Y + 0.65, -5.9)
	_bed_body.set_meta("moms_master_bed", true)
	var bcol := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(1.9, 0.45, 2.15)
	bcol.shape = bbs
	_bed_body.add_child(bcol)
	add_child(_bed_body)


func _build_personal_bedroom_items() -> void:
	# 1. Unopened Clinic Referral Letter on the floor beside the dresser
	_referral_node = Node3D.new()
	_referral_node.position = Vector3(5.6, FLOOR_Y + 0.02, -6.25)
	add_child(_referral_node)
	var env_mi := MeshInstance3D.new()
	var ebm := BoxMesh.new()
	ebm.size = Vector3(0.24, 0.015, 0.13)
	ebm.material = _mat(Color("eae6da"), 0.80)
	env_mi.mesh = ebm
	_referral_node.add_child(env_mi)

	_referral_body = StaticBody3D.new()
	_referral_body.collision_layer = 4
	_referral_body.set_meta("moms_clinic_referral", true)
	var rcol := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(0.30, 0.14, 0.22)
	rcol.shape = rbs
	_referral_body.add_child(rcol)
	_referral_node.add_child(_referral_body)

	# 2. Face-down old framed photo on Helen's dresser
	_photo_node = Node3D.new()
	_photo_node.position = Vector3(5.3, FLOOR_Y + 0.94, -7.02)
	_photo_node.rotation = Vector3(PI * 0.5, 0.2, 0.0)
	add_child(_photo_node)
	if ResourceLoader.exists("res://assets/models/moms_house/keepsake_frame.glb"):
		_photo_node.add_child(AssetHelper.instantiate_glb("res://assets/models/moms_house/keepsake_frame.glb", Vector3.ONE))
	_photo_body = StaticBody3D.new()
	_photo_body.collision_layer = 4
	_photo_body.set_meta("moms_facedown_photo", true)
	var pcol := CollisionShape3D.new()
	var pbs := BoxShape3D.new()
	pbs.size = Vector3(0.32, 0.16, 0.32)
	pcol.shape = pbs
	_photo_body.add_child(pcol)
	_photo_node.add_child(_photo_body)


func _build_bedroom_clutter() -> void:
	var spots := [
		{"pos": Vector3(5.0, FLOOR_Y, -4.2), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"pos": Vector3(6.2, FLOOR_Y, -3.6), "model": "res://assets/models/moms_house/laundry_pile.glb"},
		{"pos": Vector3(7.8, FLOOR_Y, -3.4), "model": "res://assets/models/moms_house/mail_stack.glb"},
		{"pos": Vector3(5.8, FLOOR_Y, -5.2), "model": "res://assets/models/moms_house/cardboard_box.glb"},
		{"pos": Vector3(4.9, FLOOR_Y, -5.8), "model": "res://assets/models/moms_house/magazine_pile.glb"},
		{"pos": Vector3(8.1, FLOOR_Y, -4.1), "model": "res://assets/models/moms_house/laundry_pile.glb"},
	]
	for i in range(spots.size()):
		var sp: Dictionary = spots[i]
		var root := Node3D.new()
		root.position = sp["pos"]
		root.rotation.y = float(i) * 0.85
		add_child(root)
		var mpath := str(sp["model"])
		if ResourceLoader.exists(mpath):
			root.add_child(AssetHelper.instantiate_glb(mpath, Vector3.ONE))
		var body := StaticBody3D.new()
		body.collision_layer = 4
		body.set_meta("moms_master_pile_idx", i)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.52, 0.36, 0.48)
		col.shape = bs
		col.position = Vector3(0.0, 0.18, 0.0)
		body.add_child(col)
		root.add_child(body)
		bedroom_piles.append({"id": i, "cleared": false, "node": root, "body": body})


# ---------------- Actions ----------------

func open_curtains() -> bool:
	if curtains_open:
		return false
	curtains_open = true
	_curtain_body.collision_layer = 0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_curtain_node, "scale:z", 0.16, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_curtain_node, "position:z", -5.52, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_window_light, "light_energy", 1.15, 0.65)
	SoundManager.play_sfx("paper_rustle", 0.78, -5.0)
	toast_requested.emit("Opened the heavy curtains. Pale autumn light fills Mom's room.")
	progress_changed.emit()
	_check_master_cleared()
	return true


func make_master_bed() -> bool:
	if bed_made:
		return false
	bed_made = true
	_bed_mess_node.visible = false
	_bed_tidy_node.visible = true
	_bed_body.collision_layer = 0
	SoundManager.play_sfx("paper_rustle", 0.92, -6.0)
	toast_requested.emit("Smoothed the quilt and straightened Mom's pillows.")
	progress_changed.emit()
	_check_master_cleared()
	return true


func place_clinic_referral() -> bool:
	if referral_placed:
		return false
	referral_placed = true
	_referral_body.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(_referral_node, "position", Vector3(5.3, FLOOR_Y + 0.94, -6.96), 0.35)
	SoundManager.play_sfx("paper_rustle", 1.06, -6.0)
	toast_requested.emit("Set the clinic referral card right on Mom's dresser where she won't lose it.")
	progress_changed.emit()
	_check_master_cleared()
	return true


func tuck_facedown_photo() -> bool:
	if photo_tucked:
		return false
	photo_tucked = true
	_photo_body.collision_layer = 0
	_photo_node.visible = false
	SoundManager.play_sfx("door_open", 1.15, -8.0)
	toast_requested.emit("Tucked the old photo gently into the top dresser drawer.")
	progress_changed.emit()
	_check_master_cleared()
	return true


func clear_bedroom_pile(idx: int) -> bool:
	if idx < 0 or idx >= bedroom_piles.size() or bedroom_piles[idx]["cleared"]:
		return false
	bedroom_piles[idx]["cleared"] = true
	piles_cleared_total += 1
	(bedroom_piles[idx]["body"] as CollisionObject3D).collision_layer = 0
	var node: Node3D = bedroom_piles[idx]["node"]
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ZERO, 0.18)
	tw.tween_callback(func(): node.visible = false)
	SoundManager.play_sfx("paper_rustle", 0.88, -6.0)
	progress_changed.emit()
	_check_master_cleared()
	return true


func is_master_complete() -> bool:
	return curtains_open and bed_made and referral_placed and photo_tucked and piles_cleared_total >= bedroom_piles.size()


func _check_master_cleared() -> void:
	if is_master_complete():
		master_bedroom_cleared.emit()


func get_porch_ending_lines() -> Array:
	ending_seen = true
	return [
		["Helen", "You used to stand right there on that step. One more house, Mom. Just one more."],
		["Alice", "My bucket was so heavy you had to carry it."],
		["Helen", "I kept telling you we had plenty of candy."],
		["Alice", "I just wanted to keep walking with you."],
		["Helen", "..."],
		["Helen", "I'm sorry I left you waiting for me so many times, Alice."],
		["Alice", "I still get mad about it. Even today."],
		["Helen", "I kept thinking I'd call you when the depression let up. Then I'd have to explain where I'd been."],
		["Alice", "I know what it's like, Mom. I have it too."],
		["Helen", "Oh, honey. I didn't know."],
		["Helen", "That card on the dresser... I'll call the clinic Monday. I'll do that part."],
		["Alice", "I could come by next Sunday for an hour. Maybe have coffee."],
		["Helen", "You don't have to come back to clean."],
		["Alice", "I know. Just coffee."],
		["Helen", "Sunday, then."],
	]


func get_summary_text() -> String:
	var tasks := (1 if curtains_open else 0) + (1 if bed_made else 0) + (1 if referral_placed else 0) + (1 if photo_tucked else 0)
	if porch_ready:
		return "Mom's Room: Clear  •  Talk to Mom on the Front Porch"
	if is_master_complete():
		return "Mom's Room: Clear  •  Finish remaining rooms ([Tab])"
	return "Mom's Room: Piles %d/%d  •  Tidy %d/4" % [piles_cleared_total, bedroom_piles.size(), tasks]


func serialize() -> Dictionary:
	var p_done: Array[int] = []
	for i in range(bedroom_piles.size()):
		if bedroom_piles[i]["cleared"]:
			p_done.append(i)
	return {
		"curtains_open": curtains_open,
		"bed_made": bed_made,
		"referral_placed": referral_placed,
		"photo_tucked": photo_tucked,
		"piles": p_done,
		"porch_ready": porch_ready,
		"ending_seen": ending_seen,
	}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	if bool(d.get("curtains_open", false)) and not curtains_open:
		curtains_open = true
		_curtain_body.collision_layer = 0
		_curtain_node.scale.z = 0.16
		_curtain_node.position.z = -5.52
		_window_light.light_energy = 1.15
	if bool(d.get("bed_made", false)) and not bed_made:
		bed_made = true
		_bed_mess_node.visible = false
		_bed_tidy_node.visible = true
		_bed_body.collision_layer = 0
	if bool(d.get("referral_placed", false)) and not referral_placed:
		referral_placed = true
		_referral_body.collision_layer = 0
		_referral_node.position = Vector3(5.3, FLOOR_Y + 0.94, -6.96)
	if bool(d.get("photo_tucked", false)) and not photo_tucked:
		photo_tucked = true
		_photo_body.collision_layer = 0
		_photo_node.visible = false
	for idx_v in d.get("piles", []):
		var i := int(idx_v)
		if i >= 0 and i < bedroom_piles.size() and not bedroom_piles[i]["cleared"]:
			bedroom_piles[i]["cleared"] = true
			piles_cleared_total += 1
			(bedroom_piles[i]["body"] as CollisionObject3D).collision_layer = 0
			(bedroom_piles[i]["node"] as Node3D).visible = false
	porch_ready = bool(d.get("porch_ready", false))
	ending_seen = bool(d.get("ending_seen", false))
	progress_changed.emit()
