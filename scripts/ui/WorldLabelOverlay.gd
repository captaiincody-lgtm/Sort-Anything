class_name WorldLabelOverlay
extends CanvasLayer

## Cutesy Bubbly Speech-Bubble World Labels rendered at layer = 8 (ABOVE the pixel-art camera shader at layer = 5,
## BELOW main HUD at layer = 10)!
## Warm marshmallow-cream pills with pastel borders & crisp rounded VarelaRound lettering.

var _entries: Array[Dictionary] = []
var _container: Control


func _ready() -> void:
	layer = 8
	_container = Control.new()
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)


func _make_bubble_style(accent: Color) -> StyleBoxFlat:
	var border_col := Color(
		clampf(accent.r, 0.35, 1.0),
		clampf(accent.g, 0.35, 1.0),
		clampf(accent.b, 0.35, 1.0),
		0.96
	)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.00, 0.97, 0.95, 0.93)
	sb.border_color = border_col
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(15)
	sb.shadow_color = Color(0.28, 0.12, 0.26, 0.22)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func register_label(
	target_node: Node3D,
	local_offset: Vector3,
	text: String,
	font_size: int = 13,
	color: Color = Color(1.0, 0.62, 0.80),
	max_dist: float = 12.0,
	show_pill_bg: bool = true
) -> int:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if show_pill_bg:
		panel.add_theme_stylebox_override("panel", _make_bubble_style(color))
	else:
		panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if show_pill_bg:
		CuteUI.apply_body_font(lbl, font_size, CuteUI.INK_DARK)
	else:
		CuteUI.apply_body_font(lbl, font_size, color, Color(0.22, 0.08, 0.24), 4)
	panel.add_child(lbl)
	_container.add_child(panel)

	var idx := _entries.size()
	_entries.append({
		"node": target_node,
		"offset": local_offset,
		"panel": panel,
		"label": lbl,
		"max_dist": max_dist,
		"visible_flag": true,
		"show_pill_bg": show_pill_bg,
	})
	return idx


func update_label(idx: int, text: String, color: Color = Color(-1, -1, -1), visible_flag: bool = true) -> void:
	if idx < 0 or idx >= _entries.size():
		return
	var e: Dictionary = _entries[idx]
	var lbl: Label = e["label"]
	var panel: PanelContainer = e["panel"]
	lbl.text = text
	if color.r >= 0.0:
		if bool(e.get("show_pill_bg", true)):
			panel.add_theme_stylebox_override("panel", _make_bubble_style(color))
		else:
			lbl.add_theme_color_override("font_color", color)
	e["visible_flag"] = visible_flag
	if not visible_flag:
		panel.visible = false


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var cam_pos := cam.global_position
	var vp_size := get_viewport().get_visible_rect().size

	for e in _entries:
		var panel: Control = e["panel"]
		var node: Node3D = e["node"]
		if not e["visible_flag"] or not is_instance_valid(node) or not node.is_visible_in_tree():
			panel.visible = false
			continue
		var world_pos := node.global_transform * (e["offset"] as Vector3)
		if cam.is_position_behind(world_pos):
			panel.visible = false
			continue
		var dist := cam_pos.distance_to(world_pos)
		var max_d: float = e["max_dist"]
		if dist > max_d:
			panel.visible = false
			continue

		var screen_pos := cam.unproject_position(world_pos)
		if screen_pos.x < -120.0 or screen_pos.x > vp_size.x + 120.0 or screen_pos.y < -80.0 or screen_pos.y > vp_size.y + 80.0:
			panel.visible = false
			continue

		panel.visible = true
		var sz := panel.get_combined_minimum_size()
		panel.size = sz
		panel.position = screen_pos - Vector2(sz.x * 0.5, sz.y * 0.5)
		var alpha := clampf((max_d - dist) / maxf(1.5, max_d * 0.25), 0.0, 1.0)
		panel.modulate.a = alpha
