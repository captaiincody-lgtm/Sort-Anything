class_name ShelfGap
extends Node3D

## Cozy Bookshop: with all 2,400 volumes shelved, one shelf still has a single empty slot.
## Alice's Wonderland book (from the Button Parlour) fits it: 2,401 of 2,400. Before it goes in,
## she opens it to the bookmark, which is a folded note in Mom's hand (a memory, and the code
## to Dad's garage). Origin = the middle of the slot, on the shelf board; spines face local +Z.

signal shelved()

var toast := Callable()
var _book: Node3D
var _dust: CPUParticles3D
var _spot: StoryHotspot


func _ready() -> void:
	_book = StoryPieces.piece("story/wonderland_book", 0.0)
	_book.position = Vector3(0, 0, -0.02)
	_book.scale = Vector3.ONE * 1.55   # the bookshop's volumes are bigger than a real paperback
	add_child(_book)
	_dust = CPUParticles3D.new()
	_dust.amount = 10
	_dust.lifetime = 3.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.04, 0.15, 0.1)
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 30.0
	_dust.gravity = Vector3(0, -0.01, 0)
	_dust.initial_velocity_min = 0.005
	_dust.initial_velocity_max = 0.02
	var qm := QuadMesh.new()
	qm.size = Vector2(0.01, 0.01)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.albedo_color = Color(1.4, 1.25, 0.9, 0.8)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = sm
	_dust.mesh = qm
	_dust.position = Vector3(0, 0.18, 0.05)
	add_child(_dust)
	_spot = StoryHotspot.make(Vector3(0.14, 0.36, 0.1), _prompt, _use, Vector3(0, 0.18, 0.32))
	add_child(_spot)
	sync()


static func active() -> bool:
	return GameState.is_room_completed("cozy_bookshop")


static func filled() -> bool:
	return GameState.story_flag("book_shelved")


func sync() -> void:
	visible = active()
	_book.visible = filled()
	_dust.emitting = active() and not filled()
	_spot.collision_layer = (1 | 4) if (active() and not filled()) else 0


func _prompt() -> Array:
	if GameState.has_story_item("wonderland_book"):
		return ["A gap on the shelf", "[E] Shelve Alice's Adventures in Wonderland"]
	return ["A gap on the shelf", "One book is missing. Just one."]


func _use() -> void:
	if not GameState.has_story_item("wonderland_book"):
		_say("Every book is in, and there's still room for one more. Something I haven't found yet.")
		return
	MemoryViewer.show_pages(self, [
		{"header": "Alice's Adventures in Wonderland", "texture": "res://assets/textures/story/wonderland_book.png",
			"text": "Before placing the book on the shelf, you decide to open the book to the bookmark.\nYou realize the bookmark is a folded piece of paper."},
		{"memory": "birthday_bookmark", "header": "A memory"},
	], _place)
	GameState.record_memory("birthday_bookmark")


func _place() -> void:
	GameState.take_story_item("wonderland_book")
	GameState.set_story_flag("book_shelved", true)
	SoundManager.play_sfx("book_thwack_1", 0.9, -6.0)
	sync()
	shelved.emit()
	# the reading lamps stutter, and she's at the end of the aisle
	get_tree().create_timer(1.4).timeout.connect(func():
		StoryScare.play_or_reveal(self, to_global(Vector3(0.7, -1.415, 2.8))))


func _say(msg: String) -> void:
	if toast.is_valid():
		toast.call(msg)
