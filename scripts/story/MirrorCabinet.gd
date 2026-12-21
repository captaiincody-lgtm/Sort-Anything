class_name MirrorCabinet
extends Node3D

## Potion Pantry: a bathroom medicine cabinet that doesn't belong in a wizard's library.
## Locked until Alice has the brass key from the Prize Vault's claw machine. Inside, on the
## middle shelf: Helen's prescription (a memory). Origin = the wall, the cabinet faces local +Z.

var toast := Callable()
var _door_pivot: Node3D
var _bottle: Node3D
var _cabinet_spot: StoryHotspot
var _bottle_spot: StoryHotspot


func _ready() -> void:
	add_child(StoryPieces.piece("story/med_cabinet", 0.05))
	_door_pivot = Node3D.new()
	_door_pivot.position = Vector3(-0.3, 0, 0.14)
	add_child(_door_pivot)
	_door_pivot.add_child(StoryPieces.piece("story/med_cabinet_door", 0.05))
	var mirror := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.53, 0.69)
	mirror.mesh = q
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.72, 0.78, 0.82)
	mm.metallic = 0.85
	mm.roughness = 0.12
	mm.emission_enabled = true
	mm.emission = Color(0.08, 0.1, 0.12)
	mirror.material_override = mm
	mirror.position = Vector3(0.3, 0.38, 0.012)
	_door_pivot.add_child(mirror)
	_bottle = StoryPieces.piece("story/pill_bottle", 0.0)
	_bottle.position = Vector3(0.0, 0.276, 0.07)
	_bottle.rotation_degrees.y = -20.0
	add_child(_bottle)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 0.95, 0.35)
	lamp.light_color = Color("e8f1ff")
	lamp.light_energy = 0.6
	lamp.omni_range = 1.6
	add_child(lamp)
	_cabinet_spot = StoryHotspot.make(Vector3(0.64, 0.8, 0.2), _cabinet_prompt, _use_cabinet, Vector3(0, 0.38, 0.08))
	add_child(_cabinet_spot)
	_bottle_spot = StoryHotspot.make(Vector3(0.12, 0.14, 0.12), _bottle_prompt, _take_bottle, Vector3(0, 0.05, 0))
	_bottle_spot.position = _bottle.position
	add_child(_bottle_spot)
	_sync(false)


func _opened() -> bool:
	return GameState.story_flag("cabinet_open")


func _sync(animate: bool) -> void:
	var open := _opened()
	var target := -110.0 if open else 0.0
	if animate:
		create_tween().tween_property(_door_pivot, "rotation_degrees:y", target, 1.1).set_trans(Tween.TRANS_SINE)
	else:
		_door_pivot.rotation_degrees.y = target
	_bottle.visible = not GameState.has_discovered_photo("helens_prescription")
	_cabinet_spot.collision_layer = 0 if open else (1 | 4)


func _cabinet_prompt() -> Array:
	if _opened():
		return []
	if GameState.has_story_item("arcade_key"):
		return ["A Mirrored Cabinet", "[E] Try the little brass key"]
	return ["A Mirrored Cabinet", "[E] Open it"]


func _use_cabinet() -> void:
	if _opened():
		return
	if not GameState.has_story_item("arcade_key"):
		SoundManager.play_sfx("door_knock", 1.6, -12.0)
		_say("Locked. A bathroom cabinet, in here? There's a tiny keyhole under the mirror.")
		return
	SoundManager.play_sfx("key_turn", 1.0, -3.0)
	GameState.take_story_item("arcade_key")
	GameState.set_story_flag("cabinet_open", true)
	_cabinet_spot.collision_layer = 0
	_say("It fits.")
	# the door creaks open, and the lights go wrong: she's standing right beside the cabinet
	get_tree().create_timer(0.45).timeout.connect(func():
		SoundManager.play_sfx("cabinet_creak", 1.0, -4.0)
		_door_pivot.create_tween().tween_property(_door_pivot, "rotation_degrees:y", -110.0, 1.1).set_trans(Tween.TRANS_SINE)
		get_tree().create_timer(0.9).timeout.connect(func():
			StoryScare.play_or_reveal(self, to_global(Vector3(-1.25, -1.25, 0.55)), func(): _sync(false))))


func _bottle_prompt() -> Array:
	if not _opened() or not _bottle.visible:
		return []
	return ["A Prescription Bottle", "[E] Take it"]


func _take_bottle() -> void:
	SoundManager.play_sfx("pill_rattle", 1.0, -4.0)
	_bottle.visible = false
	GameState.record_memory("helens_prescription")
	MemoryViewer.show_memory(self, "helens_prescription")


func _say(msg: String) -> void:
	if toast.is_valid():
		toast.call(msg)
