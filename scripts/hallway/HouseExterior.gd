class_name HouseExterior
extends Node3D

## The front of Alice's house at night: porch, lawn, driveway with Alice's car, and Dad's garage
## with its keypad. Reached through the front door in the living room (a fade, not a walk-through).
## Also adds the locked door from the living room into the garage.
##
## The yard runs from the north fence (z = -31.5) to the sidewalk (z = -6).
## The porch faces east, and the driveway runs south past Alice's parked car.

signal enter_garage_requested()
signal drive_requested()

const HOUSE_X := 6.8
const GARAGE := Rect2(6.8, -30.4, 6.6, 7.2)     # x, z, w, d
const DOOR_X := 10.1
const DOOR_Z := -23.2
const DOOR_W := 2.9
const DOOR_H := 2.3
const KEYPAD_POS := Vector3(12.05, 1.3, -23.14)
const FRONT_INSIDE := Vector3(5.85, 0.1, -17.3)
const FRONT_OUTSIDE := Vector3(7.75, 0.2, -17.3)
const GARAGE_DOOR_SPOT := Vector3(10.1, 0.1, -20.8)
const GARAGE_INSIDE_SPOT := Vector3(5.0, 0.1, -21.7)
const CAR_SPOT := Vector3(8.55, 0.1, -15.2)
const LIVING_GARAGE_DOOR := Vector3(5.0, 0.0, -22.88)

var player: FirstPersonController
var toast := Callable()       # func(msg: String)
var _door_panel: Node3D
var _door_light: OmniLight3D
var _keypad_glow: OmniLight3D
var _opening := false
var _fade: ColorRect
var _mats := {}
var _outdoor_scene := Node3D.new()
var _night: Environment


func _ready() -> void:
	_build_ground()
	_build_house_front()
	_build_garage()
	_build_yard()
	_build_sky()
	preload("res://scripts/hallway/PorchStreet.gd").new(self).build()
	_outdoor_scene.name = "PorchAndStreet"
	add_child(_outdoor_scene)
	for child in get_children():
		if child is Node3D and child != _outdoor_scene:
			child.reparent(_outdoor_scene, false)
	_outdoor_scene.hide()
	_build_living_room_door()
	_build_front_door_hotspots()


# ── helpers ──────────────────────────────────────────────────────────────
func _outdoor(kind: int, t := Color.WHITE) -> ShaderMaterial:
	var key := "%d_%s" % [kind, t.to_html()]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/outdoor.gdshader")
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("tint", Vector3(t.r, t.g, t.b))
		_mats[key] = m
	return _mats[key]


func _plain(col: Color, rough := 0.8) -> StandardMaterial3D:
	var key := "p_" + col.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		_mats[key] = m
	return _mats[key]


func _box(size: Vector3, at: Vector3, mat: Material, solid := true, yaw := 0.0) -> Node3D:
	var root: Node3D
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		root = sb
	else:
		root = Node3D.new()
	root.position = at
	root.rotation_degrees.y = yaw
	if mat:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		root.add_child(mi)
	add_child(root)
	return root


func _wall(size: Vector3, at: Vector3) -> void:
	"""Invisible boundary."""
	_box(size, at, null, true)


func _put(id: String, at: Vector3, yaw := 0.0, grime := 0.2) -> Node3D:
	var p := StoryPieces.piece(id, grime)
	p.position = at
	p.rotation_degrees.y = yaw
	add_child(p)
	return p


func _omni(at: Vector3, col: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	add_child(l)
	return l


# ── ground, house, garage ────────────────────────────────────────────────
func _build_ground() -> void:
	# lawn (a slab so Alice has something to stand on)
	_box(Vector3(13.4, 0.2, 26.0), Vector3(13.0, -0.12, -18.5), _outdoor(1))
	# driveway, walk and porch
	_box(Vector3(DOOR_W + 0.5, 0.04, 17.2), Vector3(DOOR_X, -0.0, -14.6), _outdoor(2), false)
	_box(Vector3(1.50, 0.09, 3.31), Vector3(7.714, 0.022, -17.3), _outdoor(2), false)
	_box(Vector3(1.65, 0.16, 2.85), Vector3(7.625, 0.08, -17.3), _outdoor(2, Color(1.05, 1.05, 1.05)), false)
	# A single sloping collision hull lets the capsule walk up either low step.
	var surface := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side in [-1,1]:
		for x in [6.8,8.24]:
			points.append(Vector3(x,.16,-17.3+side*1.327))
		for x in [6.8,8.586]:
			points.append(Vector3(x,-.039,-17.3+side*1.942))
	surface.points = points
	var step := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = surface
	step.add_child(collider)
	add_child(step)
	# sidewalk and street
	_box(Vector3(13.4, 0.05, 1.4), Vector3(13.0, 0.0, -6.6), _outdoor(2, Color(0.95, 0.95, 0.95)), false)
	_box(Vector3(95, .1, 6), Vector3(12, -.08, -3), _outdoor(4), false)


func _build_house_front() -> void:
	var siding := _outdoor(0)
	_box(Vector3(.12,4.,22.7), Vector3(HOUSE_X+.06,1.95,-18.65), siding)
	_box(Vector3(6.56,4.,.13),Vector3(3.65,1.95,-7.32),siding,false)
	var roof := _box(Vector3(8.86,.189,23.19),Vector3(3.464,5.239,-18.65),_outdoor(3),false)
	roof.rotation_degrees.z = -17.
	_omni(Vector3(7.51,1.68,-20.28), Color("ffba71"), .49, 2.8)
	_omni(Vector3(7.72,1.68,-8.92), Color("ffb068"), .54, 2.9)
	var door := AssetHelper.instantiate_glb("res://assets/models/props/hallway_door.glb")
	if door:
		door.position = Vector3(HOUSE_X + 0.13, 0, -17.3)
		door.rotation_degrees.y = 90.0
		add_child(door)
	_omni(Vector3(7.49,2.015,-16.31),Color("ffbf77"),1.29,5.64,true)
	_wall(Vector3(.205,2.74,.205), Vector3(8.28,1.37,-16.031))
	_wall(Vector3(.205,2.74,.205), Vector3(8.28,1.37,-18.569))


func _build_garage() -> void:
	var siding := _outdoor(0, Color(0.97, 0.97, 1.0))
	var x0 := GARAGE.position.x
	var z0 := GARAGE.position.y
	var w := GARAGE.size.x
	var d := GARAGE.size.y
	var h := 3.2
	# walls (front wall has the door opening)
	_box(Vector3(w, h, 0.2), Vector3(x0 + w * 0.5, h * 0.5, z0), siding)
	_box(Vector3(0.2, h, d), Vector3(x0 + w, h * 0.5, z0 + d * 0.5), siding)
	var left := DOOR_X - DOOR_W * 0.5 - x0
	var right := x0 + w - (DOOR_X + DOOR_W * 0.5)
	_box(Vector3(left, h, 0.2), Vector3(x0 + left * 0.5, h * 0.5, DOOR_Z - 0.1), siding)
	_box(Vector3(right, h, 0.2), Vector3(x0 + w - right * 0.5, h * 0.5, DOOR_Z - 0.1), siding)
	_box(Vector3(DOOR_W, h - DOOR_H, 0.2), Vector3(DOOR_X, DOOR_H + (h - DOOR_H) * 0.5, DOOR_Z - 0.1), siding)
	# A view into the shadowed garage when the door rises.
	_box(Vector3(w, 3.2, .05), Vector3(DOOR_X, 1.6, DOOR_Z - 5.42), _plain(Color("151626")), false)
	_box(Vector3(w, .12, 5.44), Vector3(DOOR_X, -.047, DOOR_Z-2.72), _plain(Color("454452")), false)
	_box(Vector3(w, .12, 5.44), Vector3(DOOR_X, 3., DOOR_Z-2.72), _plain(Color("343141")), false)
	_put("garage/workbench", Vector3(DOOR_X+.43, .014, DOOR_Z-4.98))
	_put("garage/tool_chest", Vector3(DOOR_X-1.45,.014,DOOR_Z-5.1))
	_put("garage/metal_shelf", Vector3(12.94,.014,DOOR_Z-3.32),-90.)
	if not GameState.is_room_completed("dads_garage"):
		_put("garage/boxes_0",Vector3(11.2,.014,DOOR_Z-2.05),-17.)
		_put("garage/open_box",Vector3(10.52,.014,DOOR_Z-2.15),21.)
		_put("garage/boxes_2",Vector3(8.87,.014,DOOR_Z-1.79),31.)
	_box(Vector3(DOOR_W, 0.05, 0.9), Vector3(DOOR_X, 0.01, DOOR_Z - 0.45), _plain(Color("1a1816")), false)
	_put("story/garage_front", Vector3(DOOR_X, 0, DOOR_Z + 0.02), 0.0, 0.15)
	_door_panel = _put("story/garage_door_out", Vector3(DOOR_X, 0, DOOR_Z - 0.15), 0.0, 0.18)
	var door_body := _box(Vector3(DOOR_W, DOOR_H, 0.12), Vector3(DOOR_X, DOOR_H * 0.5, DOOR_Z - 0.06), null)
	door_body.name = "GarageDoorBody"
	_door_light = _omni(Vector3(DOOR_X, 2.55, DOOR_Z + 0.6), Color("ffe2b0"), .91, 5.5, true)
	for side in [-1,1]:
		_omni(Vector3(DOOR_X+side*2.235,2.27,DOOR_Z+.53),Color("ffc486"),.55,3.53)
	# keypad on the wall right of the door
	_put("story/keypad", KEYPAD_POS, 0.0, 0.1)
	_keypad_glow = _omni(KEYPAD_POS + Vector3(0, 0.08, 0.12), Color("8ff0c8"), 0.25, 0.6)
	var kp := StoryHotspot.make(Vector3(0.3, 0.35, 0.2), _keypad_prompt, _use_keypad)
	kp.position = KEYPAD_POS + Vector3(0, 0, 0.05)
	add_child(kp)
	var gd := StoryHotspot.make(Vector3(DOOR_W, DOOR_H, 0.3), _garage_door_prompt, _use_garage_door)
	gd.position = Vector3(DOOR_X, DOOR_H * 0.5, DOOR_Z + 0.1)
	add_child(gd)
	_sync_garage()
	# a few things that live outside the garage
	_put("garage/trash_can", Vector3(13.95, -.018, DOOR_Z + 0.48), -10.0, 0.4)
	_put("garage/trash_can", Vector3(14.68, -.018, DOOR_Z + 0.35), 6.0, 0.4)


func _build_yard() -> void:
	# Alice's car on the driveway, nose to the garage
	var car := _put("story/car", Vector3(DOOR_X, .022, -16.6), 0.0, 0.15)
	car.name = "AliceCar"
	_box(Vector3(1.75, 1.3, 3.95), Vector3(DOOR_X, 0.65, -16.6), null)
	var car_spot := StoryHotspot.make(Vector3(1.9, 1.5, 4.1), _car_prompt, _use_car)
	car_spot.position = Vector3(DOOR_X, 0.75, -16.6)
	add_child(car_spot)
	_wall(Vector3(.26,4.2,.26),Vector3(15.4,2.1,-6.428))
	_wall(Vector3(.54,1.44,.55),Vector3(12.48,.72,-7.579))
	_wall(Vector3(1.5,1.01,.67),Vector3(14.26,.5,-22.776))
	for t in [Vector2(16.51,-13.08),Vector2(16.94,-25.12),Vector2(16.26,-17.74)]:
		_wall(Vector3(.45,3,.45),Vector3(t.x,1.5,t.y))
	var lamp := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = .163
	lm.height = .154
	lamp.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(2.3,1.83,1.12)
	lamp.material_override = lmat
	lamp.position = Vector3(14.6,4.023,-6.428)
	add_child(lamp)
	_omni(Vector3(14.6, 3.751, -6.428), Color("ffd195"), 2.75, 11.0, true)
	# boundaries (Alice stays in the yard)
	_wall(Vector3(0.4, 3, 26), Vector3(19.5, 1.5, -18.5))
	_wall(Vector3(13.4, 3, 0.4), Vector3(13.0, 1.5, -31.7))
	_wall(Vector3(13.4, 3, 0.4), Vector3(13.0, 1.5, -6.0))
	_wall(Vector3(0.4, 3, 8.8), Vector3(HOUSE_X + 0.54, 1.5, -10.2))


func _build_sky() -> void:
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/porch_sky.gdshader")
	sky.sky_material = mat
	var env := get_world_3d().environment
	_night = env.duplicate() if env else Environment.new()
	_night.background_mode = Environment.BG_SKY
	_night.sky = sky
	_night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_night.ambient_light_color = Color("a1b7f5")
	_night.ambient_light_energy = .246
	_night.fog_enabled = true
	_night.fog_density = .016
	_night.fog_light_color = Color("555790")
	_night.fog_light_energy = .58
	_night.fog_sky_affect = .12
	_night.glow_enabled = true
	_night.glow_intensity = .49
	_night.glow_hdr_threshold = 1.03
	var moonlight := DirectionalLight3D.new()
	moonlight.light_color = Color("a4cbff")
	moonlight.light_energy = .42
	moonlight.rotation_degrees = Vector3(-32, 109, 0)
	moonlight.shadow_enabled = true
	moonlight.directional_shadow_max_distance = 28.
	add_child(moonlight)


func _set_outside(outside: bool) -> void:
	# This yard shares the hallway world. Switch during the opaque part of the fade.
	_outdoor_scene.visible = outside
	if player and player.camera:
		player.camera.environment = _night if outside else null
		if outside:
			GraphicsQuality._environment(_night, GameState.graphics_quality)
	SoundManager.tone.enter("porch" if outside else "hallway")


func _build_front_door_hotspots() -> void:
	var inside := StoryHotspot.make(Vector3(0.5, 2.2, 1.1), func(): return ["Front Door", "[E] Step outside"], _go_outside)
	inside.position = Vector3(6.42, 1.1, -17.3)
	add_child(inside)
	var outside := StoryHotspot.make(Vector3(0.4, 2.2, 1.1), func(): return ["Front Door", "[E] Go back inside"], _go_inside)
	outside.position = Vector3(HOUSE_X + 0.3, 1.1, -17.3)
	add_child(outside)


func _build_living_room_door() -> void:
	var door := StoryPieces.piece("garage/house_door_inner", 0.1)
	door.position = LIVING_GARAGE_DOOR
	add_child(door)
	var hs := StoryHotspot.make(Vector3(1.0, 2.1, 0.4), _living_door_prompt, _use_living_door)
	hs.position = LIVING_GARAGE_DOOR + Vector3(0, 1.05, 0.15)
	add_child(hs)


func _living_door_prompt() -> Array:
	if GameState.story_flag("garage_house_door"):
		return ["Door to the Garage", "[E] Go into the garage"]
	return ["Door to the Garage", "Locked from the other side"]


func _use_living_door() -> void:
	if GameState.story_flag("garage_house_door"):
		SoundManager.play_sfx("door_open", 0.9, -3.0)
		player.input_locked = true
		enter_garage_requested.emit()
	else:
		SoundManager.play_sfx("door_knock", 0.8, -6.0)
		_say("Locked from the garage side. Dad keeps the keypad on the big door, out front.")


func _keypad_prompt() -> Array:
	if GameState.story_flag("garage_unlocked"):
		return ["Garage Keypad", "Unlocked"]
	return ["Garage Keypad", "[E] Enter a code"]


func _use_keypad() -> void:
	if GameState.story_flag("garage_unlocked"):
		_say("It's already open.")
		return
	var ui := KeypadUI.new()
	ui.code = GameState.GARAGE_CODE
	ui.accepted.connect(_on_code_ok)
	add_child(ui)


func _on_code_ok() -> void:
	GameState.set_story_flag("garage_unlocked", true)
	_sync_garage()
	_say("Zero-five-zero-four. Of course it is.")


func _garage_door_prompt() -> Array:
	if _opening:
		return []
	if GameState.story_flag("garage_unlocked"):
		return ["Dad's Garage", "[E] Open the door and go in"]
	return ["Dad's Garage", "Locked. There's a keypad on the right."]


func _use_garage_door() -> void:
	if not GameState.story_flag("garage_unlocked"):
		SoundManager.play_sfx("door_knock", 0.7, -8.0)
		return
	_opening = true
	player.input_locked = true
	SoundManager.play_sfx("garage_door", 1.0, -3.0)
	var tw := create_tween()
	# The upper edge follows the horizontal rail as the lower edge lifts.
	tw.tween_method(_raise_panel, 0., PI*.5, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): enter_garage_requested.emit())


func _raise_panel(angle: float) -> void:
	_door_panel.rotation.x = -angle
	_door_panel.position.y = DOOR_H * (1.0 - cos(angle))


func _sync_garage() -> void:
	if _keypad_glow:
		_keypad_glow.light_color = Color("8ff0c8") if GameState.story_flag("garage_unlocked") else Color("ff7a7a")


func _car_prompt() -> Array:
	if GameState.is_moms_house_unlocked():
		return ["Alice's Car", "[E] Drive to Mom's House"]
	return ["Alice's Car", "[E] Look"]


func _use_car() -> void:
	if GameState.is_moms_house_unlocked():
		SoundManager.play_sfx("door_open", 0.7, -4.0)
		player.input_locked = true
		drive_requested.emit()
		return
	_say("Dad's old hatchback. Mine now, mostly. The check-engine light has been on since spring.")


# ── going in and out ─────────────────────────────────────────────────────
func _go_outside() -> void:
	SoundManager.play_sfx("door_open", 1.0, -3.0)
	_fade_move(FRONT_OUTSIDE, -0.265)


func _go_inside() -> void:
	SoundManager.play_sfx("door_open", 0.95, -3.0)
	_fade_move(FRONT_INSIDE, PI * 0.5)


## Puts Alice somewhere (used by the spawn spots and the front door).
func place_player(at: Vector3, yaw: float) -> void:
	_set_outside(is_outside(at))
	player.global_position = at
	player.rotation.y = yaw
	player.velocity = Vector3.ZERO
	if "_yaw" in player:
		player.set("_yaw", yaw)


func _fade_move(at: Vector3, yaw: float) -> void:
	if _fade == null:
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		_fade = ColorRect.new()
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.color = Color(0.05, 0.03, 0.08, 0.0)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_fade)
	player.input_locked = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	tw.tween_callback(func(): place_player(at, yaw))
	tw.tween_interval(0.12)
	tw.tween_property(_fade, "color:a", 0.0, 0.3)
	tw.tween_callback(func(): player.input_locked = false)


func _say(msg: String) -> void:
	if toast.is_valid():
		toast.call(msg)


## Where Main asked Alice to appear.
func apply_spawn(spot: String) -> void:
	match spot:
		"garage_door":
			place_player(GARAGE_DOOR_SPOT, 0.0)
		"garage_inside":
			place_player(GARAGE_INSIDE_SPOT, PI)
		"car":
			place_player(CAR_SPOT, -0.35)


static func is_outside(pos: Vector3) -> bool:
	return pos.x > HOUSE_X + 0.05


static func surface_at(pos: Vector3) -> String:
	if absf(pos.x - DOOR_X) < DOOR_W * 0.5 + 0.25 and pos.z > -23.2 and pos.z < -6.0:
		return "stone"
	if pos.z > -7.3 or (pos.x < 8.8 and absf(pos.z + 17.3) < 1.2):
		return "stone"
	return "rug"
