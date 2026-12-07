class_name CandyBag
extends StaticBody3D

## Giant overflowing Halloween candy sack! Press E to shake & pour a waterfall of candy out onto the rug!

signal bag_shaken(bag: CandyBag)

var bag_index: int = 0
var bag_theme: String = "bag_pumpkin"
var _visual: Node3D
var _wobble_t: float = 0.0


func setup(idx: int, theme: String) -> void:
	bag_index = idx
	bag_theme = theme
	collision_layer = 1 | 4
	collision_mask = 0
	set_meta("candy_bag", self)

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.55
	cyl.height = 0.92
	col.shape = cyl
	col.position = Vector3(0.0, 0.46, 0.0)
	add_child(col)

	var model_path := "res://assets/models/props/%s.glb" % theme
	_visual = AssetHelper.instantiate_glb(model_path, Vector3(1.12, 1.05, 1.12))
	add_child(_visual)


func shake_and_pour() -> void:
	_wobble_t = 0.55
	SoundManager.play_sfx("bag_pour", randf_range(0.92, 1.08), -3.0)
	bag_shaken.emit(self)


func _process(delta: float) -> void:
	if _wobble_t > 0.0:
		_wobble_t = maxf(0.0, _wobble_t - delta)
		var w := sin(_wobble_t * 38.0) * _wobble_t * 0.26
		_visual.rotation.z = w
		_visual.scale = Vector3(1.12 + absf(w) * 0.25, 1.05 - absf(w) * 0.22, 1.12 + absf(w) * 0.25)
	elif _visual:
		_visual.rotation.z = lerpf(_visual.rotation.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		_visual.scale = _visual.scale.lerp(Vector3(1.12, 1.05, 1.12), clampf(delta * 12.0, 0.0, 1.0))
