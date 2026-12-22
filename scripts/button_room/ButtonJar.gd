class_name ButtonJar
extends StaticBody3D

## One sample drawer. Retain the ButtonJar API and save keys for existing profiles.
## Only the tray moves. Its stationary hit area keeps neighbouring drawers selectable.

const COLUMNS := 9
const ROWS := 4
const DEPTH := 6
const SAMPLES := COLUMNS * ROWS * DEPTH

var index := 0
var type_idx := -1
var count := 0
var incoming := 0

var _tray: Node3D
var _contents: MultiMeshInstance3D
var _sample: MeshInstance3D
var _nameplate: Label3D
var _amount: Label3D
var _award: Node3D
var _slide := 0.0
var _focus := 0.0
var _linger := 0.0
var _flash := 0.0
var _pane: StandardMaterial3D
var glow: MatchGlow


func _print_line(y: float, size: float) -> Label3D:
	var label := Label3D.new()
	label.font = CuteUI.get_body_font()
	label.font_size = 48
	label.pixel_size = size
	label.outline_size = 0
	label.position = Vector3(0.052, y, 0.263)
	label.modulate = Color("431b35")
	_tray.add_child(label)
	return label


func build() -> void:
	collision_layer = 1 | 4
	set_meta("button_jar", true)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.49, 0.426, 0.44)
	cs.shape = box
	cs.position = Vector3(0, 0.199, 0.036)
	add_child(cs)
	_tray = Parlour.piece("spool_drawer_%d" % ((index / 5 + index % 5) % 3))
	add_child(_tray)
	var window := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(0.37, 0.18)
	_pane = StandardMaterial3D.new()
	_pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pane.albedo_color = Color(0.58, 0.79, 0.95, 0.09)
	_pane.roughness = 0.25
	_pane.emission_enabled = true
	_pane.emission = Color("ffd17a")
	_pane.emission_energy_multiplier = 0.0
	pane.material = _pane
	window.mesh = pane
	window.position = Vector3(0, 0.244, 0.233)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tray.add_child(window)
	_contents = MultiMeshInstance3D.new()
	_contents.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tray.add_child(_contents)
	_sample = MeshInstance3D.new()
	_sample.position = Vector3(-0.139, 0.094, 0.26)
	_sample.rotation.x = PI * 0.5
	_sample.scale = Vector3.ONE * 0.074
	_tray.add_child(_sample)
	_nameplate = _print_line(0.111, 0.00059)
	_nameplate.font = preload("res://assets/fonts/dad_handwriting.ttf")
	_amount = _print_line(0.073, 0.000495)
	_award = Parlour.piece("spool_rosette")
	_award.position = Vector3(0.17, 0.307, 0.252)
	_tray.add_child(_award)
	# lights up when Alice holds buttons that go here
	glow = MatchGlow.make(Vector3(0.47, 0.40, 0.03), 0.032, 0.14)
	glow.position = Vector3(0, 0.199, 0.262)
	add_child(glow)
	refresh()


func assign_type(t: int) -> void:
	type_idx = t
	_sample.mesh = ButtonShapes.mesh_for(t)
	_sample.material_override = ButtonShapes.material_for(t)
	# A bounded, deterministic display pile. The label always shows the exact total.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _sample.mesh
	mm.instance_count = SAMPLES
	var rng := RandomNumberGenerator.new()
	rng.seed = 174 + t
	for i in SAMPLES:
		var row := i / (COLUMNS * DEPTH)
		var column := (i * 5 + 4) % COLUMNS
		var depth := (i / COLUMNS + column * 2 + 4) % DEPTH
		var pos := Vector3((column - 4) * 0.04, 0.177 + row * 0.041, 0.198 - depth * 0.057)
		pos += Vector3(rng.randf_range(-0.010, 0.010), rng.randf_range(-0.007, 0.007), rng.randf_range(-0.018, 0.012))
		var tilt := rng.randf_range(0.87, 2.03) if depth == 0 else rng.randf_range(0.32, 1.58)
		var rot := Basis.from_euler(Vector3(tilt, rng.randf_range(-0.42, 0.42), rng.randf_range(-PI, PI)), EULER_ORDER_YZX)
		mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3.ONE * rng.randf_range(0.036, 0.044)), pos))
	_contents.multimesh = mm
	_contents.material_override = _sample.material_override
	var title := ButtonCatalog.display_name(t)
	var width := _nameplate.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _nameplate.font_size).x
	_nameplate.pixel_size = minf(0.000588, 0.247 / maxf(width, 1.0))
	_nameplate.text = title
	refresh()


func full() -> bool:
	return type_idx >= 0 and count + incoming >= ButtonCatalog.PER_TYPE


func mouth_world() -> Vector3:
	return _tray.global_transform * Vector3(0, 0.343, 0.161)


func focus() -> void:
	_focus = 0.08


func pulse() -> void:
	_flash = 1.0
	_linger = 0.48


func refresh() -> void:
	_sample.visible = type_idx >= 0
	_award.visible = count == ButtonCatalog.PER_TYPE
	if type_idx < 0:
		_nameplate.text = "Empty"
		_amount.text = "No. %02d" % (index + 1)
	else:
		var samples := ceili(float(count) * SAMPLES / ButtonCatalog.PER_TYPE)
		_contents.multimesh.visible_instance_count = maxi(mini(count, COLUMNS), samples)
		_amount.text = "%d / %d" % [count, ButtonCatalog.PER_TYPE]


func _process(delta: float) -> void:
	var active := _focus > 0 or incoming > 0 or _linger > 0
	if active and _slide<=0.:
		SoundManager.play_sfx("drawer_slide",randf_range(1.18,1.33),-13.)
	if active or _slide > 0 or _flash > 0:
		_focus = maxf(0, _focus - delta)
		_linger = maxf(0, _linger - delta)
		_flash = maxf(0, _flash - delta * 3.2)
		_slide = move_toward(_slide, 1.0 if active else 0.0, delta * (5.2 if active else 3.7))
		_tray.position.z = 0.186 * smoothstep(0.0, 1.0, _slide)
		_pane.emission_energy_multiplier = _slide * 0.58 + _flash * 2.9
