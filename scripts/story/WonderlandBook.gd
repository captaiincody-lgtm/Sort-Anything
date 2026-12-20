class_name WonderlandBook
extends Node3D

## Button Parlour: once every button is home, one book on Grandma White's top shelf starts to
## shine. Alice's Adventures in Wonderland, the copy from home (a memory). She keeps it, and it
## comes back in the bookshop, where the bookmark inside turns out to be a note.
## Origin = where the book stands, spine facing local +Z.

var toast := Callable()
var _book: Node3D
var _light: OmniLight3D
var _sparkle: CPUParticles3D
var _spot: StoryHotspot
var _t := 0.0


func _ready() -> void:
	_book = StoryPieces.piece("story/wonderland_book", 0.0)
	_book.rotation_degrees = Vector3(0, 0, -6)
	_book.scale = Vector3.ONE * 1.3
	add_child(_book)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffd98a")
	_light.omni_range = 0.9
	_light.position = Vector3(0, 0.14, 0.2)
	add_child(_light)
	_sparkle = CPUParticles3D.new()
	_sparkle.amount = 14
	_sparkle.lifetime = 1.6
	_sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sparkle.emission_box_extents = Vector3(0.05, 0.12, 0.09)
	_sparkle.direction = Vector3(0, 1, 0)
	_sparkle.spread = 40.0
	_sparkle.gravity = Vector3(0, 0.05, 0)
	_sparkle.initial_velocity_min = 0.02
	_sparkle.initial_velocity_max = 0.06
	var qm := QuadMesh.new()
	qm.size = Vector2(0.014, 0.014)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.6, 1.3, 0.7)
	qm.material = sm
	_sparkle.mesh = qm
	_sparkle.position = Vector3(0, 0.12, 0.04)
	add_child(_sparkle)
	_spot = StoryHotspot.make(Vector3(0.2, 0.3, 0.26), _prompt, _take, Vector3(0, 0.12, 0.14))
	add_child(_spot)
	sync()


## Shows the book once the parlour is complete and it hasn't been taken yet.
func sync() -> void:
	visible = GameState.is_room_completed("button_tin") and not GameState.has_discovered_photo("wonderland_book")
	_spot.collision_layer = (1 | 4) if visible else 0


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_light.light_energy = 0.55 + 0.25 * sin(_t * 2.2)


func _prompt() -> Array:
	return ["A book that's glowing", "[E] Take it down"]


func _take() -> void:
	SoundManager.play_sfx("book_thwack_0", 1.2, -8.0)
	GameState.record_memory("wonderland_book")
	GameState.give_story_item("wonderland_book")
	sync()
	MemoryViewer.show_memory(self, "wonderland_book")
