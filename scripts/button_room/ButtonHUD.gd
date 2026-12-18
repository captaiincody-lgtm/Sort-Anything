class_name ButtonHUD
extends CanvasLayer

## Parlour HUD: progress, thimbles, crosshair, prompts, toasts and the buttons in Alice's hands.

const ROSE := Color("e86a86")
const PLUM := Color("5a3a6e")

var _progress_bar: ProgressBar
var _progress_lbl: Label
var _jars_lbl: Label
var _thimbles_lbl: Label
var _prompt_panel: PanelContainer
var _prompt: Label
var _sub: Label
var _toast_panel: PanelContainer
var _toast: Label
var _toast_t := 0.0
var _held_panel: PanelContainer
var _held_row: HBoxContainer
var _held_count: Label
var _size_lbl: Label


class Chip extends Control:
	var type_idx := 0
	var count := 0
	var active := false

	func _draw() -> void:
		var c: Color = ButtonCatalog.color(type_idx)
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		draw_style_box(_box(c.lerp(Color.WHITE, 0.55 if active else 0.78), c if active else c.lerp(Color.WHITE, 0.3), 3 if active else 2), r)
		ButtonShapes.draw_icon(self, Vector2(size.x * 0.5, 19), 26.0, type_idx)
		var f := CuteUI.get_display_font()
		var s := str(count)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(f, Vector2((size.x - w) * 0.5, size.y - 6), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CuteUI.INK_DARK)

	func _box(fill: Color, edge: Color, w: int) -> StyleBoxFlat:
		var b := StyleBoxFlat.new()
		b.bg_color = fill
		b.border_color = edge
		b.set_border_width_all(w)
		b.set_corner_radius_all(9)
		return b


class Thimble extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var pts := PackedVector2Array([c + Vector2(-8, 9), c + Vector2(-6, -5), c + Vector2(0, -10), c + Vector2(6, -5), c + Vector2(8, 9)])
		draw_colored_polygon(pts, Color("dfe3ee"))
		draw_polyline(pts, Color("351e3b"), 2.0)
		draw_rect(Rect2(c + Vector2(-10, 7), Vector2(20, 5)), Color("ffb741"))
		for p in [Vector2(-3, -3), Vector2(2, -3), Vector2(-4, 2), Vector2(1, 2), Vector2(5, 2)]:
			draw_circle(c + p, 1.1, Color("8f8fa8"))


func _ready() -> void:
	layer = 10
	_build()


func _pill(bg: Color, border: Color) -> StyleBoxFlat:
	return CuteUI.make_cloud_box(bg, border, 16, 3, 5, 14, 8)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# progress (top-left)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _pill(Color("fff4ec"), ROSE))
	top.position = Vector2(14, 12)
	root.add_child(top)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	top.add_child(v)
	var title := Label.new()
	title.text = "Grandma's Buttons"
	CuteUI.apply_display_font(title, 15, PLUM)
	v.add_child(title)
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(230, 12)
	_progress_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("f3dbe2")
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ROSE
	fill.set_corner_radius_all(6)
	_progress_bar.add_theme_stylebox_override("background", bg)
	_progress_bar.add_theme_stylebox_override("fill", fill)
	v.add_child(_progress_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	_progress_lbl = Label.new()
	CuteUI.apply_body_font(_progress_lbl, 13, CuteUI.INK_DARK)
	row.add_child(_progress_lbl)
	_jars_lbl = Label.new()
	CuteUI.apply_body_font(_jars_lbl, 13, CuteUI.INK_MID)
	row.add_child(_jars_lbl)
	# thimbles
	var th := PanelContainer.new()
	th.add_theme_stylebox_override("panel", _pill(Color("fff8e6"), CuteUI.GOLD_BORDER))
	th.position = Vector2(14, 98)
	root.add_child(th)
	var thr := HBoxContainer.new()
	th.add_child(thr)
	var icon := Thimble.new()
	icon.custom_minimum_size = Vector2(26, 26)
	thr.add_child(icon)
	_thimbles_lbl = Label.new()
	CuteUI.apply_display_font(_thimbles_lbl, 16, CuteUI.INK_GOLD)
	thr.add_child(_thimbles_lbl)
	_size_lbl = Label.new()
	CuteUI.apply_body_font(_size_lbl, 13, CuteUI.INK_MID)
	_size_lbl.position = Vector2(18, 146)
	root.add_child(_size_lbl)
	root.add_child(CuteUI.make_cute_crosshair())
	# prompt
	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", _pill(Color("fff4ec"), ROSE))
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_panel.offset_bottom = -104
	root.add_child(_prompt_panel)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_panel.add_child(pv)
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_prompt, 16, PLUM)
	pv.add_child(_prompt)
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_sub, 13, CuteUI.INK_MID)
	pv.add_child(_sub)
	_prompt_panel.visible = false
	# toast
	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _pill(Color("fff8f2"), CuteUI.LAVENDER_BORDER))
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.offset_top = 14
	root.add_child(_toast_panel)
	_toast = Label.new()
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_toast, 15, CuteUI.INK_DARK)
	_toast_panel.add_child(_toast)
	_toast_panel.visible = false
	# held buttons
	_held_panel = PanelContainer.new()
	_held_panel.add_theme_stylebox_override("panel", _pill(Color("fff4ec"), CuteUI.LAVENDER_BORDER))
	_held_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_held_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_held_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_held_panel.offset_bottom = -14
	root.add_child(_held_panel)
	var hv := HBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	_held_panel.add_child(hv)
	_held_count = Label.new()
	CuteUI.apply_display_font(_held_count, 14, PLUM)
	hv.add_child(_held_count)
	_held_row = HBoxContainer.new()
	_held_row.add_theme_constant_override("separation", 4)
	hv.add_child(_held_row)
	_held_panel.visible = false
	for n in root.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_progress(sorted: int, total: int, jars_done: int, jars_total: int) -> void:
	_progress_bar.max_value = total
	_progress_bar.value = sorted
	_progress_lbl.text = "♥ %d / %d" % [sorted, total]
	_jars_lbl.text = "%d/%d jars" % [jars_done, jars_total]


func set_thimbles(n: int) -> void:
	_thimbles_lbl.text = "%d" % n


func set_size_note(text: String) -> void:
	_size_lbl.text = text


func set_prompt(main: String, sub := "", accent := ROSE) -> void:
	if main == "":
		_prompt_panel.visible = false
		return
	_prompt_panel.visible = true
	_prompt.text = main
	_sub.text = sub
	_sub.visible = sub != ""
	(_prompt_panel.get_theme_stylebox("panel") as StyleBoxFlat).border_color = accent


func show_toast(msg: String, dur := 2.6, accent := CuteUI.LAVENDER_BORDER) -> void:
	_toast.text = msg
	_toast_panel.visible = true
	(_toast_panel.get_theme_stylebox("panel") as StyleBoxFlat).border_color = accent
	_toast_t = dur


func update_held(mgr: ButtonManager) -> void:
	for c in _held_row.get_children():
		c.queue_free()
	var keys := mgr.held_types()
	_held_panel.visible = not keys.is_empty()
	if keys.is_empty():
		return
	_held_count.text = "%d/%d" % [mgr.held_total, mgr.capacity()]
	for k in keys:
		var chip := Chip.new()
		chip.custom_minimum_size = Vector2(40, 50)
		chip.type_idx = k
		chip.count = mgr.held_count(k)
		chip.active = k == mgr.active_type
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_held_row.add_child(chip)


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_toast_panel.visible = false
