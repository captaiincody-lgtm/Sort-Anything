class_name CandyBag
extends StaticBody3D

## Giant overflowing Halloween candy sack! Press E to shake & pour a waterfall of candy out onto the rug!
## Includes a dynamic packed multi-candy inner bed that lowers as you empty the bag — ZERO empty dark gaps!

signal bag_shaken(bag: CandyBag)

var bag_index: int = 0
var bag_theme: String = "bag_pumpkin"
var _visual: Node3D
var _candy_bed: MeshInstance3D
var _wobble_t: float = 0.0
var _fill_ratio: float = 1.0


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

	# Dynamic packed candy-mosaic inner bed sitting snugly below the real 3D candies so ZERO dark gaps show!
	_candy_bed = MeshInstance3D.new()
	_candy_bed.name = "CandyInnerBed"
	var sm := SphereMesh.new()
	sm.radius = 0.515
	sm.height = 0.30
	sm.radial_segments = 18
	sm.rings = 8
	var mat := AssetHelper.make_pixel_material("res://assets/textures/props/candy_mosaic_fill.png", 0.62, Vector3(2.8, 2.8, 1.0))
	sm.material = mat
	_candy_bed.mesh = sm
	_candy_bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_candy_bed)
	set_fill_ratio(1.0)


func set_fill_ratio(ratio: float) -> void:
	_fill_ratio = clampf(ratio, 0.0, 1.0)
	if not _candy_bed:
		return
	if _fill_ratio <= 0.04:
		_candy_bed.visible = false
	else:
		_candy_bed.visible = true
		# Inner bag floor is at Y=0.36, flared rim is at Y=0.94 -> bed lowers cleanly as candies are taken!
		var top_y := lerpf(0.40, 0.87, _fill_ratio)
		var rad_scale := lerpf(0.84, 0.99, _fill_ratio)
		_candy_bed.position = Vector3(0.0, top_y, 0.0)
		_candy_bed.scale = Vector3(rad_scale, lerpf(0.45, 1.0, _fill_ratio), rad_scale)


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
