class_name ArcadeHUD
extends CanvasLayer

## Prize Vault HUD: the shared ribbon layout (count, tickets, prompt, toast, sack tray)
## plus an arcade toss panel (NEXT UP queue, combo meter, fever bar) and big centre call-outs.

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
const Art := preload("res://scripts/ui/RibbonArt.gd")

var _view := Ribbon.new()
var _toast_t := 0.0
var _toss: PanelContainer
var _next_icon: Icon
var _next_name: Label
var _next_cat: Label
var _queue_icons: Array[Icon] = []
var _combo_lbl: Label
var _mult_lbl: Label
var _window: ProgressBar
var _fever_bar: ProgressBar
var _fever_lbl: Label
var _shout: Label
var _shout_t := 0.0
var _hopper_lbl: Label


class Icon extends Control:
	var type_idx := -1
	var cat := -1
	var count := 0

	func _draw() -> void:
		if type_idx >= 0:
			PrizeCatalog.draw_icon(self, size * 0.5, minf(size.x, size.y), type_idx)
			if count > 1:
				var f := CuteUI.get_display_font()
				var s := "x%d" % count
				draw_string_outline(f, Vector2(size.x - 30, size.y - 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color("150b26"))
				draw_string(f, Vector2(size.x - 30, size.y - 4), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("fff4da"))
		elif cat >= 0:
			PrizeCatalog.draw_cat_icon(self, size * 0.5, minf(size.x, size.y) * 0.42, cat, PrizeCatalog.cat_color(cat))


func _ready() -> void:
	layer = 10
	_view.mount(self, "prizes")
	# Keep the aiming area clear, including in the close-up crane camera.
	var prompt_area := _view.prompt.get_parent() as CenterContainer
	prompt_area.anchor_top = 1.0
	prompt_area.anchor_bottom = 1.0
	prompt_area.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var dock_prompt := func():
		var dock := -16.0
		if _view.hand.visible:
			dock -= _view.hand.size.y + 8.0
		prompt_area.offset_top = dock - prompt_area.size.y
		prompt_area.offset_bottom = dock
	_view.hand.visibility_changed.connect(dock_prompt)
	_view.hand.resized.connect(dock_prompt)
	dock_prompt.call()
	_build_toss()
	_shout = Label.new()
	_shout.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_shout.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_shout.offset_right = -34
	_shout.offset_top = 24
	_shout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	CuteUI.apply_display_font(_shout, 29, Color("ffe45c"))
	_shout.add_theme_constant_override("outline_size", 14)
	_shout.add_theme_color_override("font_outline_color", Color("150b26"))
	_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shout.visible = false
	_view.add_child(_shout)


func _build_toss() -> void:
	_toss = PanelContainer.new()
	_toss.add_theme_stylebox_override("panel", Ribbon.panel_style(Color("4fe3ff"), 12, 10))
	_toss.anchor_left = 1.0
	_toss.anchor_right = 1.0
	_toss.anchor_top = 1.0
	_toss.anchor_bottom = 1.0
	_toss.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toss.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toss.offset_right = -18
	_toss.offset_bottom = -16
	_toss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(_toss)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size.x = 250
	_toss.add_child(v)
	var head := Ribbon.label(v, 14, Color("8ff0c8"), true)
	head.text = "NEXT UP"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_next_icon = Icon.new()
	_next_icon.custom_minimum_size = Vector2(72, 72)
	row.add_child(_next_icon)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	_next_name = Ribbon.label(info, 16, Art.MILK, true)
	_next_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_next_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next_name.custom_minimum_size.x = 150
	_next_cat = Ribbon.label(info, 15, Art.INK, true)
	_next_cat.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 4)
	info.add_child(qrow)
	for k in 2:
		var ic := Icon.new()
		ic.custom_minimum_size = Vector2(34, 34)
		qrow.add_child(ic)
		_queue_icons.append(ic)
	_hopper_lbl = Ribbon.label(qrow, 13, Color("c9c0e8"))
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	v.add_child(crow)
	_combo_lbl = Ribbon.label(crow, 17, Art.MILK, true)
	_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	crow.add_spacer(false)
	_mult_lbl = Ribbon.label(crow, 20, Art.GOLD, true)
	_window = ProgressBar.new()
	_window.show_percentage = false
	_window.custom_minimum_size.y = 6
	_window.max_value = 1.0
	_window.add_theme_stylebox_override("background", Art.box(Color("3a2a52"), Ribbon.FRAME, 4, 0))
	_window.add_theme_stylebox_override("fill", Art.box(Color("ff6fb1"), Color("ff6fb1"), 4, 0))
	v.add_child(_window)
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	v.add_child(frow)
	_fever_lbl = Ribbon.label(frow, 13, Color("ffe45c"), true)
	_fever_lbl.text = "FEVER"
	_fever_bar = ProgressBar.new()
	_fever_bar.show_percentage = false
	_fever_bar.custom_minimum_size = Vector2(180, 8)
	_fever_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fever_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fever_bar.max_value = 1.0
	_fever_bar.add_theme_stylebox_override("background", Art.box(Color("3a2a52"), Ribbon.FRAME, 4, 0))
	_fever_bar.add_theme_stylebox_override("fill", Art.box(Color("ffe45c"), Color("ffe45c"), 4, 0))
	frow.add_child(_fever_bar)
	for c in _toss.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toss.visible = false


func set_progress(sorted: int, total: int, shelves: int, shelves_total: int) -> void:
	_view.progress(sorted, total, shelves, shelves_total, "shelves")


func set_tickets(n: int) -> void:
	_view.balance(n)


func set_note(text: String) -> void:
	_view.note.visible = not text.is_empty()
	_view.note.text = text


func set_prompt(main: String, sub := "", accent := Color("4fe3ff")) -> void:
	_view.hint(main, sub, accent)


func show_toast(msg: String, dur := 2.6, accent := CuteUI.LAVENDER_BORDER) -> void:
	_view.notify(msg, accent)
	_toast_t = dur


func shout(text: String, col := Color("ffe45c"), dur := 1.1) -> void:
	_shout.text = text
	_shout.add_theme_color_override("font_color", col)
	_shout.visible = true
	_shout.scale = Vector2.ONE * 1.08
	_shout.pivot_offset = _shout.size * 0.5
	_shout_t = dur


func update_sack(mgr: PrizeManager) -> void:
	_view.clear_hand()
	if mgr.sack_total <= 0:
		return
	_view.held.text = "Sack %d / %d " % [mgr.sack_total, mgr.capacity()]
	var by := mgr.sack_by_category()
	for c in by.size():
		if by[c] <= 0:
			continue
		var col := _view.slot(false, PrizeCatalog.cat_color(c), by[c])
		var ic := Icon.new()
		ic.cat = c
		ic.custom_minimum_size = Vector2(30, 30)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(ic)
		col.move_child(ic, 0)


func set_toss(visible_now: bool, station: TossStation, hopper_left: int) -> void:
	_toss.visible = visible_now
	if not visible_now:
		return
	var cur := station.current()
	_next_icon.type_idx = cur.x
	_next_icon.count = cur.y
	_next_icon.queue_redraw()
	if cur.x >= 0:
		var c := PrizeCatalog.cat_of(cur.x)
		_next_name.text = PrizeCatalog.display_name(cur.x)
		_next_cat.text = "  %s HOOP  " % PrizeCatalog.CATEGORIES[c]["hoop"]
		_next_cat.add_theme_stylebox_override("normal", Art.box(PrizeCatalog.cat_color(c), PrizeCatalog.cat_color(c).lightened(0.3), 8, 1, 4, 1))
		_next_cat.visible = true
	else:
		_next_name.text = "Hopper empty!"
		_next_cat.visible = false
	for k in _queue_icons.size():
		var b: Vector2i = station.queue[k + 1] if station.queue.size() > k + 1 else Vector2i(-1, 0)
		_queue_icons[k].type_idx = b.x
		_queue_icons[k].count = b.y
		_queue_icons[k].queue_redraw()
	_hopper_lbl.text = " +%d in hopper" % hopper_left if hopper_left > 0 else ""
	_combo_lbl.text = "COMBO  %d" % station.combo if station.combo > 0 else "Sink one to start a combo"
	_mult_lbl.text = "x%d" % station.mult() if station.combo > 0 else ""
	_window.value = clampf(1.0 - station.since_last / TossStation.COMBO_WINDOW, 0.0, 1.0) if station.combo > 0 else 0.0
	var fever := station.fever > 0.0
	_fever_lbl.text = "FEVER!" if fever else "FEVER"
	_fever_bar.value = station.fever / GameState.get_prize_fever_time() if fever else float(station.combo % TossStation.FEVER_EVERY) / TossStation.FEVER_EVERY


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_view.toast.hide()
	if _shout_t > 0.0:
		_shout_t -= delta
		_shout.scale = _shout.scale.lerp(Vector2.ONE, clampf(delta * 10.0, 0, 1))
		_shout.modulate.a = clampf(_shout_t / 0.3, 0.0, 1.0)
		if _shout_t <= 0.0:
			_shout.visible = false
