class_name MurkyTank
extends Node3D

## Aquarium Gallery: a small quarantine tank in the corner. It sits clean and empty until the
## gallery is complete; then the lights stutter and it's suddenly green-brown and still, with dead
## fish at the surface and a soaked note on the bottom (Helen's number, a memory).
## Origin on the floor, the tank's glass front faces local +Z.

var toast := Callable()
var _water: MeshInstance3D
var _water_mat: StandardMaterial3D
var _fish: Node3D
var _note: MeshInstance3D
var _lamp: OmniLight3D
var _label: Label3D
var _spot: StoryHotspot
var _murky := false


func _ready() -> void:
	add_child(StoryPieces.piece("story/murky_tank", 0.4))
	var glass := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(1.2, 0.86, 0.55)
	glass.mesh = gb
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.7, 0.85, 0.9, 0.08)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = gm
	glass.position = Vector3(0, 1.27, 0)
	add_child(glass)
	_water = MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(1.17, 0.74, 0.52)
	_water.mesh = wb
	_water_mat = StandardMaterial3D.new()
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_mat.roughness = 0.2
	_water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_water.material_override = _water_mat
	_water.position = Vector3(0, 1.21, 0)
	add_child(_water)
	_fish = Node3D.new()
	add_child(_fish)
	for i in 4:
		var f := StoryPieces.piece("story/dead_fish", 0.3)
		f.position = Vector3(-0.42 + i * 0.27, 1.56, -0.12 + (i % 2) * 0.17)
		f.rotation = Vector3(0, i * 1.3, PI * 0.5 + (i % 2) * 0.3)
		_fish.add_child(f)
	_note = MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(0.2, 0.26)
	_note.mesh = nq
	var nm := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/story/wet_phone_number.png"):
		nm.albedo_texture = load("res://assets/textures/story/wet_phone_number.png")
	nm.roughness = 0.4
	_note.material_override = nm
	_note.position = Vector3(0.12, 0.865, 0.06)
	_note.rotation = Vector3(-PI * 0.5, 0.4, 0)
	add_child(_note)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, 1.62, 0)
	_lamp.omni_range = 1.6
	add_child(_lamp)
	_label = Label3D.new()
	_label.font = CuteUI.get_body_font()
	_label.font_size = 36
	_label.pixel_size = 0.0021
	_label.position = Vector3(0, 1.84, 0.31)
	_label.shaded = false
	add_child(_label)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.28, 1.8, 0.62)
	cs.shape = bs
	cs.position = Vector3(0, 0.9, 0)
	body.add_child(cs)
	add_child(body)
	_spot = StoryHotspot.make(Vector3(1.24, 0.9, 0.2), _prompt, _reach_in, Vector3(0, 1.27, 0.3))
	add_child(_spot)
	_set_murky(GameState.is_room_completed("aquarium_gallery"))


func _set_murky(on: bool) -> void:
	_murky = on
	_water_mat.albedo_color = Color(0.22, 0.27, 0.13, 0.9) if on else Color(0.55, 0.85, 0.95, 0.16)
	_fish.visible = on
	_note.visible = on and not GameState.has_discovered_photo("wet_phone_number")
	_lamp.light_color = Color("a3b07a") if on else Color("a8ecff")
	_lamp.light_energy = 0.35 if on else 0.5
	_label.text = "" if on else "Quarantine\n(empty)"
	_label.modulate = Color("fff1bc")


## Called by the gallery when the last exhibit fills: the lights stutter, then it's murky.
func turn() -> void:
	if _murky:
		return
	SoundManager.play_sfx("flicker_hum", 0.9, -4.0)
	var tw := create_tween()
	for i in 7:
		tw.tween_callback(func(): _lamp.light_energy = 0.0)
		tw.tween_interval(0.06 + i * 0.015)
		tw.tween_callback(func(): _lamp.light_energy = 0.6)
		tw.tween_interval(0.08)
	tw.tween_callback(func():
		_set_murky(true)
		SoundManager.play_sfx("murky_glug", 0.8, -6.0))


func _prompt() -> Array:
	if not _murky:
		return ["Quarantine Tank", "Empty. Just clean water."]
	if _note.visible:
		return ["The Murky Tank", "[E] Reach in"]
	return ["The Murky Tank", "Nothing else in there. Just them."]


func _reach_in() -> void:
	if not _murky or not _note.visible:
		return
	SoundManager.play_sfx("murky_glug", 1.0, -3.0)
	SoundManager.play_sfx("water_splash_out", 1.2, -10.0)
	_note.visible = false
	GameState.record_memory("wet_phone_number")
	MemoryViewer.show_memory(self, "wet_phone_number")
