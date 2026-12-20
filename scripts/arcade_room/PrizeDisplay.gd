class_name PrizeDisplay
extends Node3D

## One glass display case per category: five shelves, one per prize kind.
## Each shelf shows up to SLOTS prizes, filling in step with how many of that kind are sorted.

const SLOTS := 32
const CASE_W := 1.9
const CASE_H := 2.7
const CASE_D := 0.6
const SHELF0 := 0.16
const SHELF_H := (2.7 - 0.3) / 5.0

var cat := 0
var kinds: Array[int] = []
var _mm := {}
var _labels := {}
var _shown := {}
var _pulse := {}
var header: Label3D
var _lamp: MeshInstance3D


func build(category: int) -> void:
	cat = category
	kinds = PrizeCatalog.types_in(cat)
	add_child(ArcadePieces.piece("display_case"))
	add_child(ArcadePieces.piece("orbit_case"))
	var col := PrizeCatalog.cat_color(cat)
	# neon header strip and sign
	_lamp = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(CASE_W - 0.1, 0.05, 0.02)
	_lamp.mesh = bm
	_lamp.material_override = TossStation.neon(col, 2.6)
	_lamp.position = Vector3(0, CASE_H + 0.02, CASE_D / 2 + 0.04)
	add_child(_lamp)
	header = ArcadePieces.label(PrizeCatalog.CATEGORIES[cat]["hoop"], 72, col.lightened(0.2), Vector3(0, CASE_H + 0.13, CASE_D / 2 + 0.03), self)
	header.pixel_size = 0.0032
	# glass front
	ArcadePieces.pane(Vector2(CASE_W - 0.12, CASE_H - 0.18), Vector3(0, CASE_H / 2 + 0.05, CASE_D / 2 - 0.015), 0.0, self)
	# shelf lights
	var light := OmniLight3D.new()
	light.position = Vector3(0, CASE_H * 0.55, 0.45)
	light.light_color = col.lerp(Color.WHITE, 0.5)
	light.light_energy = 0.19
	light.omni_range = 1.6
	add_child(light)
	for s in kinds.size():
		var t := kinds[s]
		var mmi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = PrizeCatalog.mesh_for(t)
		mm.instance_count = SLOTS
		mm.visible_instance_count = 0
		var y := SHELF0 + 0.015 + (kinds.size() - 1 - s) * SHELF_H
		var sc := PrizeCatalog.scale_of(t)
		var c := PrizeCatalog.center_of(t) * sc
		var r := RandomNumberGenerator.new()
		r.seed = t * 97 + 5
		for k in SLOTS:
			var col_i := k % 8
			var row := (k / 8) % 2
			var layer := k / 16
			var basis := Basis(Vector3.UP, r.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * sc)
			var p := Vector3(-0.77 + col_i * 0.22 + (0.11 if layer == 1 else 0.0), y + layer * c.y * 1.6, -0.12 + row * 0.2)
			if layer == 1:
				basis = Basis.from_euler(Vector3(r.randf_range(-0.6, 0.6), r.randf() * TAU, r.randf_range(-0.6, 0.6))).scaled(Vector3.ONE * sc)
			mm.set_instance_transform(k, Transform3D(basis, p - basis * PrizeCatalog.center_of(t) + Vector3(0, c.y, 0)))
			mm.set_instance_custom_data(k, Color(0, 0, 0, 0))
			mm.set_instance_color(k, Color.WHITE)
		mmi.multimesh = mm
		mmi.material_override = PrizeCatalog.material()
		add_child(mmi)
		_mm[t] = mm
		var lbl := Label3D.new()
		lbl.font = CuteUI.get_body_font()
		lbl.font_size = 30
		lbl.pixel_size = 0.0022
		lbl.modulate = Color("fff4da")
		lbl.outline_size = 6
		lbl.outline_modulate = Color("150b26")
		lbl.position = Vector3(0, y - 0.027, CASE_D / 2 + 0.082)
		add_child(lbl)
		_labels[t] = lbl
		_shown[t] = 0


func set_count(t: int, count: int, flash := false) -> void:
	if not _mm.has(t):
		return
	var full := count >= PrizeCatalog.PER_TYPE
	var vis := clampi(int(ceil(float(SLOTS) * count / PrizeCatalog.PER_TYPE)), 0, SLOTS)
	(_mm[t] as MultiMesh).visible_instance_count = vis
	var lbl: Label3D = _labels[t]
	lbl.text = ("★ %s  %d/%d ★" if full else "%s  %d/%d") % [PrizeCatalog.display_name(t), count, PrizeCatalog.PER_TYPE]
	lbl.modulate = Color("ffe45c") if full else Color("fff4da")
	if flash:
		_pulse[t] = 0.6
	_shown[t] = count


func _process(delta: float) -> void:
	for t in _pulse.keys():
		var v: float = _pulse[t] - delta
		var mm: MultiMesh = _mm[t]
		var glow := clampf(v / 0.6, 0.0, 1.0)
		for k in mm.visible_instance_count:
			mm.set_instance_custom_data(k, Color(glow, 0, 0, 0))
		if v <= 0.0:
			_pulse.erase(t)
		else:
			_pulse[t] = v


func inlet_world() -> Vector3:
	return global_transform * Vector3(0, CASE_H + 0.42, -0.05)
