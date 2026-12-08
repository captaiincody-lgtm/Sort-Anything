class_name RoomHUD
extends CanvasLayer

## Minimalist, Unobtrusive Cozy Pastel Sorting HUD:
##  - Compact translucent Top-Left progress & coins pill
##  - Cute Top-Right Cell Phone shop icon with [T] badge (+ gold dot when an upgrade is affordable!)
##  - Tiny unobtrusive crosshair tooltip right under the dot
##  - Auto-hiding micro Bottom Hand Tray (completely hidden when hands are empty!)
##  - Compact top-center micro-toast

var _progress_bar: ProgressBar
var _progress_label: Label
var _coins_label: Label
var _jars_label: Label
var _rush_panel: PanelContainer
var _rush_label: Label
var _phone_notify_dot: Panel
var _combo_panel: PanelContainer
var _combo_label: Label
var _crosshair: Panel
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _subprompt_label: Label
var _bucket_panel: PanelContainer
var _bucket_count_lbl: Label
var _bucket_row: HBoxContainer
var _toast_panel: PanelContainer
var _toast_label: Label

var _toast_timer: float = 0.0
var _combo_scale: float = 1.0
var _icon_cache: Dictionary = {}


func _ready() -> void:
	layer = 10
	_build_ui()
	_ignore_mouse_recursive(self)
	_update_phone_badge()


func _ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		_ignore_mouse_recursive(c)


func _make_soft_pill(bg: Color, border: Color, radius: int = 12, pad_x: int = 10, pad_y: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.28, 0.14, 0.30, 0.14)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP-LEFT COMPACT PROGRESS + SUGAR CUBES PILL ---
	var top_left_v := VBoxContainer.new()
	top_left_v.anchor_left = 0.0
	top_left_v.anchor_top = 0.0
	top_left_v.offset_left = 12
	top_left_v.offset_top = 10
	top_left_v.add_theme_constant_override("separation", 5)
	root.add_child(top_left_v)

	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.97, 0.96, 0.84), Color(1.0, 0.24, 0.62), 14, 10, 5))
	top_left_v.add_child(top_panel)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 3)
	top_panel.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_vbox.add_child(top_row)

	_progress_label = Label.new()
	_progress_label.text = "♥ 0 / 10,000"
	CuteUI.apply_display_font(_progress_label, 13, CuteUI.INK_DARK)
	top_row.add_child(_progress_label)

	_jars_label = Label.new()
	_jars_label.text = "0/18 Jars"
	CuteUI.apply_body_font(_jars_label, 11, CuteUI.INK_MID)
	top_row.add_child(_jars_label)

	var cube_row := HBoxContainer.new()
	cube_row.add_theme_constant_override("separation", 3)
	top_row.add_child(cube_row)

	var cube_icon := TextureRect.new()
	cube_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cube_icon.custom_minimum_size = Vector2(16, 16)
	cube_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cube_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/textures/ui/icon_sugar_cube.png"):
		cube_icon.texture = load("res://assets/textures/ui/icon_sugar_cube.png")
	cube_row.add_child(cube_icon)

	_coins_label = Label.new()
	_coins_label.text = "0"
	CuteUI.apply_display_font(_coins_label, 13, Color(0.56, 0.22, 0.54))
	cube_row.add_child(_coins_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0
	_progress_bar.max_value = 10000
	_progress_bar.value = 0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(225, 6)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(1.00, 0.22, 0.60)
	fill_sb.set_corner_radius_all(4)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.95, 0.87, 0.93, 0.85)
	bg_sb.set_corner_radius_all(4)
	_progress_bar.add_theme_stylebox_override("fill", fill_sb)
	_progress_bar.add_theme_stylebox_override("background", bg_sb)
	top_vbox.add_child(_progress_bar)

	# --- GOLDEN SUGAR RUSH BUFF BADGE (only visible while active!) ---
	_rush_panel = PanelContainer.new()
	_rush_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rush_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.94, 0.62, 0.92), CuteUI.GOLD_BORDER, 12, 10, 3))
	_rush_panel.visible = false
	top_left_v.add_child(_rush_panel)

	_rush_label = Label.new()
	_rush_label.text = "⚡ GOLDEN SUGAR RUSH! 2× Cubes + Speed (45s)"
	CuteUI.apply_display_font(_rush_label, 11, CuteUI.INK_GOLD)
	_rush_panel.add_child(_rush_label)

	# --- TOP-RIGHT CELL PHONE SHOP ICON [T] ---
	var phone_wrap := Control.new()
	phone_wrap.anchor_left = 1.0
	phone_wrap.anchor_right = 1.0
	phone_wrap.anchor_top = 0.0
	phone_wrap.offset_left = -66
	phone_wrap.offset_right = -12
	phone_wrap.offset_top = 10
	phone_wrap.offset_bottom = 72
	root.add_child(phone_wrap)

	var phone_card := PanelContainer.new()
	phone_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	phone_card.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.96, 0.98, 0.86), Color(1.0, 0.24, 0.62), 14, 5, 4))
	phone_wrap.add_child(phone_card)

	var phone_v := VBoxContainer.new()
	phone_v.alignment = BoxContainer.ALIGNMENT_CENTER
	phone_v.add_theme_constant_override("separation", 1)
	phone_card.add_child(phone_v)

	var phone_tex := TextureRect.new()
	phone_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	phone_tex.custom_minimum_size = Vector2(32, 32)
	phone_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	phone_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/textures/ui/icon_cell_phone.png"):
		phone_tex.texture = load("res://assets/textures/ui/icon_cell_phone.png")
	phone_v.add_child(phone_tex)

	var key_lbl := Label.new()
	key_lbl.text = "T"
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(key_lbl, 12, Color(0.92, 0.12, 0.52))
	phone_v.add_child(key_lbl)

	# Tiny golden dot in corner when at least one shop upgrade is affordable!
	_phone_notify_dot = Panel.new()
	_phone_notify_dot.position = Vector2(42, -2)
	_phone_notify_dot.size = Vector2(12, 12)
	var dot_sb := StyleBoxFlat.new()
	dot_sb.bg_color = Color(1.0, 0.84, 0.24)
	dot_sb.border_color = Color(1.0, 0.98, 0.94)
	dot_sb.set_border_width_all(2)
	dot_sb.set_corner_radius_all(6)
	_phone_notify_dot.add_theme_stylebox_override("panel", dot_sb)
	_phone_notify_dot.visible = false
	phone_wrap.add_child(_phone_notify_dot)

	# --- COMPACT COMBO BADGE (below Cell Phone icon when active) ---
	_combo_panel = PanelContainer.new()
	_combo_panel.anchor_left = 1.0
	_combo_panel.anchor_right = 1.0
	_combo_panel.offset_left = -132
	_combo_panel.offset_right = -12
	_combo_panel.offset_top = 78
	_combo_panel.offset_bottom = 118
	_combo_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.96, 0.82, 0.88), CuteUI.GOLD_BORDER, 14, 8, 3))
	_combo_panel.visible = false
	root.add_child(_combo_panel)

	_combo_label = Label.new()
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_combo_label, 14, CuteUI.INK_ACCENT)
	_combo_panel.add_child(_combo_label)

	# --- CUTE CIRCULAR PASTEL CROSSHAIR ---
	_crosshair = CuteUI.make_cute_crosshair()
	root.add_child(_crosshair)

	# --- TINY UNOBTRUSIVE CROSSHAIR TOOLTIP (right below crosshair!) ---
	var prompt_center := CenterContainer.new()
	prompt_center.anchor_left = 0.0
	prompt_center.anchor_right = 1.0
	prompt_center.anchor_top = 0.5
	prompt_center.anchor_bottom = 0.5
	prompt_center.offset_top = 22
	prompt_center.offset_bottom = 72
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.97, 0.96, 0.82), Color(1.0, 0.24, 0.62), 12, 10, 3))
	_prompt_panel.visible = false
	prompt_center.add_child(_prompt_panel)

	var prompt_v := VBoxContainer.new()
	prompt_v.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_v.add_theme_constant_override("separation", 1)
	_prompt_panel.add_child(prompt_v)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_prompt_label, 13, CuteUI.INK_DARK)
	prompt_v.add_child(_prompt_label)

	_subprompt_label = Label.new()
	_subprompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_subprompt_label, 11, CuteUI.INK_MID)
	prompt_v.add_child(_subprompt_label)

	# --- COMPACT TOP-CENTER MICRO-TOAST ---
	var toast_center := CenterContainer.new()
	toast_center.anchor_left = 0.0
	toast_center.anchor_right = 1.0
	toast_center.offset_top = 10
	toast_center.offset_bottom = 44
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.97, 0.86, 0.86), Color(1.0, 0.24, 0.62), 14, 12, 4))
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_toast_label, 12, CuteUI.INK_DARK)
	_toast_panel.add_child(_toast_label)

	# --- AUTO-HIDING COMPACT BOTTOM HAND TRAY (invisible when empty!) ---
	var bot_center := CenterContainer.new()
	bot_center.anchor_left = 0.0
	bot_center.anchor_right = 1.0
	bot_center.anchor_top = 1.0
	bot_center.anchor_bottom = 1.0
	bot_center.offset_top = -62
	bot_center.offset_bottom = -8
	root.add_child(bot_center)

	_bucket_panel = PanelContainer.new()
	_bucket_panel.name = "BucketPanel"
	_bucket_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.97, 0.96, 0.84), Color(1.0, 0.24, 0.62), 14, 8, 4))
	_bucket_panel.visible = false
	bot_center.add_child(_bucket_panel)

	var bot_hbox := HBoxContainer.new()
	bot_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_hbox.add_theme_constant_override("separation", 6)
	_bucket_panel.add_child(bot_hbox)

	_bucket_count_lbl = Label.new()
	_bucket_count_lbl.text = "0/1"
	_bucket_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_bucket_count_lbl, 12, Color(0.90, 0.12, 0.50))
	bot_hbox.add_child(_bucket_count_lbl)

	_bucket_row = HBoxContainer.new()
	_bucket_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bucket_row.add_theme_constant_override("separation", 4)
	bot_hbox.add_child(_bucket_row)


func set_progress(sorted: int, total: int, sets_done: int, _golden: int, _trinkets: int = 0) -> void:
	_progress_bar.max_value = total
	_progress_bar.value = sorted
	_progress_label.text = "♥ %d / %d" % [sorted, total]
	_jars_label.text = "%d/%d Jars" % [sets_done, CandyCatalog.get_variety_count()]


func set_coins(cubes: int) -> void:
	_coins_label.text = "%d" % cubes
	_update_phone_badge()


func set_golden_rush(seconds_left: float) -> void:
	if not _rush_panel:
		return
	if seconds_left > 0.0:
		_rush_panel.visible = true
		_rush_label.text = "⚡ SUGAR RUSH! 2× Cubes & Speed (%ds)" % int(ceil(seconds_left))
	else:
		_rush_panel.visible = false


func _update_phone_badge() -> void:
	if not _phone_notify_dot:
		return
	var can_afford := false
	for k in GameState.UPGRADE_DEFS.keys():
		if GameState.can_buy_upgrade(k):
			can_afford = true
			break
	_phone_notify_dot.visible = can_afford


func set_combo(combo: int, mult: int) -> void:
	if combo < 2:
		_combo_panel.visible = false
		return
	_combo_panel.visible = true
	_combo_label.text = "✦ %d COMBO ×%d" % [combo, mult]
	_combo_scale = 1.18


func set_prompt(main_text: String, sub_text: String = "", accent: Color = CuteUI.PINK_BORDER) -> void:
	if main_text == "" and sub_text == "":
		_prompt_panel.visible = false
		CuteUI.set_crosshair_accent(_crosshair, Color(1.0, 0.34, 0.68))
		return
	_prompt_panel.visible = true
	_prompt_label.text = main_text
	_subprompt_label.text = sub_text
	_subprompt_label.visible = (sub_text != "")
	var border_col := Color(clampf(accent.r, 0.35, 1.0), clampf(accent.g, 0.35, 1.0), clampf(accent.b, 0.35, 1.0), 0.92)
	_prompt_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.97, 0.96, 0.84), border_col, 12, 10, 3))
	CuteUI.set_crosshair_accent(_crosshair, border_col)


func show_toast(msg: String, duration: float = 2.8, border_col: Color = CuteUI.PINK_BORDER) -> void:
	_toast_label.text = "✦ %s ✦" % msg
	_toast_panel.add_theme_stylebox_override("panel", _make_soft_pill(Color(1.0, 0.97, 0.86, 0.88), border_col, 14, 12, 4))
	_toast_panel.visible = true
	_toast_timer = duration


func update_bucket(bucket_by_type: Dictionary, total_held: int, capacity: int, active_type: int) -> void:
	_update_phone_badge()

	for c in _bucket_row.get_children():
		c.queue_free()

	if total_held <= 0:
		_bucket_panel.visible = false
		return

	_bucket_panel.visible = true
	_bucket_count_lbl.text = "%d/%d" % [total_held, capacity]

	var keys: Array[int] = []
	for k in bucket_by_type.keys():
		if not (bucket_by_type[k] as Array).is_empty():
			keys.append(int(k))
	keys.sort()

	for k in keys:
		var info := CandyCatalog.get_by_index(k)
		var cnt: int = (bucket_by_type[k] as Array).size()
		var is_act := (k == active_type)
		var candy_col: Color = info.get("color", Color(1.0, 0.30, 0.65))

		# Color-coded hotbar chip matching the EXACT color of the sparkling Jar glitter & glow!
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(36, 42)
		var border := candy_col if is_act else candy_col.lerp(Color.WHITE, 0.18)
		var bg := candy_col.lerp(Color.WHITE, 0.56) if is_act else candy_col.lerp(Color.WHITE, 0.78)
		var chip_sb := StyleBoxFlat.new()
		chip_sb.bg_color = Color(bg.r, bg.g, bg.b, 0.94)
		chip_sb.border_color = border
		chip_sb.set_border_width_all(3 if is_act else 2)
		chip_sb.set_corner_radius_all(9)
		chip_sb.content_margin_left = 2
		chip_sb.content_margin_right = 2
		chip_sb.content_margin_top = 2
		chip_sb.content_margin_bottom = 2
		slot.add_theme_stylebox_override("panel", chip_sb)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 1)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(vbox)

		# Vivid top color-code swatch bar matching the jar's glitter color!
		var swatch := ColorRect.new()
		swatch.color = candy_col
		swatch.custom_minimum_size = Vector2(26, 4)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(swatch)

		var icon_rect := TextureRect.new()
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ipath := CandyCatalog.get_icon_path(info["id"])
		if not _icon_cache.has(ipath) and ResourceLoader.exists(ipath):
			_icon_cache[ipath] = load(ipath)
		if _icon_cache.has(ipath):
			icon_rect.texture = _icon_cache[ipath]
		vbox.add_child(icon_rect)

		var cnt_lbl := Label.new()
		cnt_lbl.text = "%d" % cnt
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		CuteUI.apply_display_font(cnt_lbl, 10, CuteUI.INK_DARK)
		vbox.add_child(cnt_lbl)

		_bucket_row.add_child(slot)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _combo_panel.visible and _combo_scale > 1.0:
		_combo_scale = lerpf(_combo_scale, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		_combo_panel.pivot_offset = _combo_panel.size * 0.5
		_combo_panel.scale = Vector2(_combo_scale, _combo_scale)
