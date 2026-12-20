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


func _terrace(color: Color) -> StandardMaterial3D:
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color("221938").lerp(color, 0.2)
	enamel.metallic = 0.42
	enamel.roughness = 0.34
	return enamel


func build(category: int) -> void:
	cat = category
	kinds = PrizeCatalog.types_in(cat)
	add_child(ArcadePieces.piece("display_case"))
	add_child(ArcadePieces.piece("orbit_case"))
	var col := PrizeCatalog.cat_color(cat)
	var enamel := _terrace(col)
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
		# Three terraced rows (11/10/11) support the miniature collection.
		# Fit the widest point, including the category tag, inside its slot.
		var size := mm.mesh.get_aabb().size
		var sc := minf(PrizeCatalog.scale_of(t), minf(0.265 / size.y, 0.151 / maxf(size.x, size.z)))
		for row in [1, 2]:
			var step := MeshInstance3D.new()
			var block := BoxMesh.new()
			block.size = Vector3(1.77, 0.071 * row, 0.167)
			step.mesh = block
			step.position = Vector3(0, y + block.size.y * 0.5, 0.17 - 0.167 * row)
			step.material_override = enamel
			add_child(step)
		for k in SLOTS:
			var row := 0 if k < 11 else (1 if k < 21 else 2)
			var col_i: int = k - [0, 11, 21][row]
			var x := (float(col_i) - (4.5 if row == 1 else 5.0)) * 0.159
			var pos := Vector3(x, y + row * 0.071, 0.17 - row * 0.167)
			var basis := Basis.IDENTITY.scaled(Vector3.ONE * sc)
			var center := PrizeCatalog.center_of(t)
			center.y = mm.mesh.get_aabb().position.y
			mm.set_instance_transform(k, Transform3D(basis, pos - basis * center))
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
