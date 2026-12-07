class_name RoomHUD
extends CanvasLayer

## Cozy, colorful Candy-Shop HUD:
##  - Top Progress Bar (X / 10,000 Sorted + Jars Sealed + Trinkets + Golden Bars + Sugar Coins)
##  - Dynamic Sorting Combo badge (x2 up to x8!)
##  - Center Crosshair + Context Prompt (candy name, jar count, bag shake, pet interaction)
##  - Bottom Trick-or-Treat Bucket Hotbar showing compact pixel-art icons & counts of held candies
##  - Celebration Toast Banner (Jar Sealed!, Golden King-Size Found!, Pet Chaos Alert!)

var _progress_bar: ProgressBar
var _progress_label: Label
var _coins_label: Label
var _stats_label: Label
var _combo_label: Label
var _crosshair: ColorRect
var _prompt_label: Label
var _subprompt_label: Label
var _bucket_title: Label
var _bucket_row: HBoxContainer
var _toast_panel: PanelContainer
var _toast_label: Label
var _controls_hint: Label

var _toast_timer: float = 0.0
var _combo_scale: float = 1.0
var _icon_cache: Dictionary = {}


func _ready() -> void:
	layer = 10
	_build_ui()
	_ignore_mouse_recursive(self)


func _ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		_ignore_mouse_recursive(c)


func _make_panel_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP BAR: Progress + Sugar Coins ---
	var top_panel := PanelContainer.new()
	top_panel.anchor_left = 0.5
	top_panel.anchor_right = 0.5
	top_panel.offset_left = -330
	top_panel.offset_right = 330
	top_panel.offset_top = 14
	top_panel.offset_bottom = 84
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.16, 0.08, 0.24, 0.86), Color(1.0, 0.62, 0.16, 0.95), 12))
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_panel)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 4)
	top_panel.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_vbox.add_child(top_row)

	_progress_label = Label.new()
	_progress_label.text = "HALLOWEEN CANDY: 0 / 10,000 (0.0%)"
	_progress_label.add_theme_font_size_override("font_size", 18)
	_progress_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
	_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_progress_label)

	_coins_label = Label.new()
	_coins_label.text = "★ 0 Coins"
	_coins_label.add_theme_font_size_override("font_size", 18)
	_coins_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24))
	top_row.add_child(_coins_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0
	_progress_bar.max_value = 10000
	_progress_bar.value = 0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 14)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(1.0, 0.56, 0.14)
	fill_sb.set_corner_radius_all(6)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.09, 0.04, 0.15)
	bg_sb.set_corner_radius_all(6)
	_progress_bar.add_theme_stylebox_override("fill", fill_sb)
	_progress_bar.add_theme_stylebox_override("background", bg_sb)
	top_vbox.add_child(_progress_bar)

	_stats_label = Label.new()
	_stats_label.text = "Jars Sealed: 0 / 18   •   Binder Trinkets: 0 / 18   •   Golden Bars: 0 / 8"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_size_override("font_size", 13)
	_stats_label.add_theme_color_override("font_color", Color(0.92, 0.78, 1.0))
	top_vbox.add_child(_stats_label)

	# --- TOP-RIGHT COMBO DISPLAY ---
	_combo_label = Label.new()
	_combo_label.anchor_left = 1.0
	_combo_label.anchor_right = 1.0
	_combo_label.offset_left = -260
	_combo_label.offset_right = -20
	_combo_label.offset_top = 20
	_combo_label.offset_bottom = 86
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", 28)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_combo_label.add_theme_color_override("font_outline_color", Color(0.28, 0.06, 0.36))
	_combo_label.add_theme_constant_override("outline_size", 6)
	_combo_label.visible = false
	root.add_child(_combo_label)

	# --- TOP-LEFT CONTROLS QUICK CHEAT-SHEET ---
	var hint_panel := PanelContainer.new()
	hint_panel.offset_left = 16
	hint_panel.offset_top = 16
	hint_panel.offset_right = 266
	hint_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.06, 0.20, 0.72), Color(0.62, 0.38, 0.88, 0.7), 10))
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hint_panel)

	_controls_hint = Label.new()
	_controls_hint.text = "[LMB] Scoop / Fill Candy Jar\n[RMB] Same-Type Magnet\n[Scroll] Pick Active Candy\n[E] Carry Full Jar / Window / TV / Bag\n[Tab] Trinket Binder   [U] Shop\n[Q] Radar   [C] Crouch   [Esc] Menu"
	_controls_hint.add_theme_font_size_override("font_size", 13)
	_controls_hint.add_theme_color_override("font_color", Color(0.95, 0.90, 1.0))
	hint_panel.add_child(_controls_hint)

	# --- CENTER CROSSHAIR & PROMPT ---
	_crosshair = ColorRect.new()
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.offset_left = -4
	_crosshair.offset_right = 4
	_crosshair.offset_top = -4
	_crosshair.offset_bottom = 4
	_crosshair.color = Color(1.0, 0.96, 0.82, 0.92)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_crosshair)

	_prompt_label = Label.new()
	_prompt_label.anchor_left = 0.5
	_prompt_label.anchor_right = 0.5
	_prompt_label.anchor_top = 0.5
	_prompt_label.anchor_bottom = 0.5
	_prompt_label.offset_left = -280
	_prompt_label.offset_right = 280
	_prompt_label.offset_top = 20
	_prompt_label.offset_bottom = 52
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 19)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.22))
	_prompt_label.add_theme_constant_override("outline_size", 5)
	root.add_child(_prompt_label)

	_subprompt_label = Label.new()
	_subprompt_label.anchor_left = 0.5
	_subprompt_label.anchor_right = 0.5
	_subprompt_label.anchor_top = 0.5
	_subprompt_label.anchor_bottom = 0.5
	_subprompt_label.offset_left = -280
	_subprompt_label.offset_right = 280
	_subprompt_label.offset_top = 48
	_subprompt_label.offset_bottom = 74
	_subprompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subprompt_label.add_theme_font_size_override("font_size", 14)
	_subprompt_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	_subprompt_label.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.22))
	_subprompt_label.add_theme_constant_override("outline_size", 4)
	root.add_child(_subprompt_label)

	# --- TOAST CELEBRATION / PET ALERT BANNER ---
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -310
	_toast_panel.offset_right = 310
	_toast_panel.offset_top = 104
	_toast_panel.offset_bottom = 158
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.08, 0.34, 0.92), Color(1.0, 0.84, 0.22, 1.0), 12))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 20)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72))
	_toast_panel.add_child(_toast_label)

	# --- BOTTOM BUCKET INVENTORY BAR (always centered & compact — all 18 types fit cleanly inside frame!) ---
	var bot_center := CenterContainer.new()
	bot_center.anchor_left = 0.0
	bot_center.anchor_right = 1.0
	bot_center.anchor_top = 1.0
	bot_center.anchor_bottom = 1.0
	bot_center.offset_left = 10
	bot_center.offset_right = -10
	bot_center.offset_top = -96
	bot_center.offset_bottom = -10
	bot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bot_center)

	var bot_panel := PanelContainer.new()
	bot_panel.name = "BucketPanel"
	var bot_sb := _make_panel_style(Color(0.14, 0.07, 0.22, 0.90), Color(1.0, 0.55, 0.16, 0.92), 10)
	bot_sb.content_margin_left = 10
	bot_sb.content_margin_right = 10
	bot_sb.content_margin_top = 5
	bot_sb.content_margin_bottom = 5
	bot_panel.add_theme_stylebox_override("panel", bot_sb)
	bot_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_center.add_child(bot_panel)

	var bot_vbox := VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 3)
	bot_panel.add_child(bot_vbox)

	_bucket_title = Label.new()
	_bucket_title.text = "PUMPKIN BUCKET: 0 / 40  (Empty — Scoop candy from the overflowing bags!)"
	_bucket_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bucket_title.add_theme_font_size_override("font_size", 13)
	_bucket_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.65))
	bot_vbox.add_child(_bucket_title)

	_bucket_row = HBoxContainer.new()
	_bucket_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bucket_row.add_theme_constant_override("separation", 3)
	bot_vbox.add_child(_bucket_row)


func set_progress(sorted: int, total: int, sets_done: int, golden: int, trinkets: int = 0) -> void:
	var pct := (float(sorted) / maxf(1.0, float(total))) * 100.0
	_progress_bar.max_value = total
	_progress_bar.value = sorted
	_progress_label.text = "HALLOWEEN CANDY: %d / %d (%.1f%%)" % [sorted, total, pct]
	_stats_label.text = "Jars Sealed: %d / %d   •   Binder Trinkets: %d / 18   •   Golden Bars: %d / 8" % [sets_done, CandyCatalog.get_variety_count(), trinkets, golden]


func set_coins(coins: int) -> void:
	_coins_label.text = "★ %d Sugar Coins" % coins


func set_combo(combo: int, mult: int) -> void:
	if combo < 2:
		_combo_label.visible = false
		return
	_combo_label.visible = true
	_combo_label.text = "%d COMBO!\n×%d Coins" % [combo, mult]
	_combo_scale = 1.28


func set_prompt(main_text: String, sub_text: String = "", accent: Color = Color(1.0, 0.96, 0.86)) -> void:
	_prompt_label.text = main_text
	_prompt_label.add_theme_color_override("font_color", accent)
	_subprompt_label.text = sub_text
	_crosshair.color = accent if main_text != "" else Color(1.0, 0.96, 0.82, 0.85)


func show_toast(msg: String, duration: float = 3.6, border_col: Color = Color(1.0, 0.84, 0.22)) -> void:
	_toast_label.text = msg
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.08, 0.34, 0.94), border_col, 12))
	_toast_panel.visible = true
	_toast_timer = duration


func update_bucket(bucket_by_type: Dictionary, total_held: int, capacity: int, active_type: int) -> void:
	if total_held <= 0:
		_bucket_title.text = "PUMPKIN BUCKET: 0 / %d  (Hold Left-Click on loose candy to scoop!)" % capacity
	else:
		var active_name := ""
		if active_type >= 0:
			active_name = "  •  Active: %s" % CandyCatalog.get_by_index(active_type).get("name", "")
		_bucket_title.text = "PUMPKIN BUCKET: %d / %d%s" % [total_held, capacity, active_name]

	for c in _bucket_row.get_children():
		c.queue_free()

	var keys: Array[int] = []
	for k in bucket_by_type.keys():
		if not (bucket_by_type[k] as Array).is_empty():
			keys.append(int(k))
	keys.sort()

	for k in keys:
		var info := CandyCatalog.get_by_index(k)
		var cnt: int = (bucket_by_type[k] as Array).size()
		var is_act := (k == active_type)

		# Ultra-compact micro-chip (40x44px) so ALL 18 varieties fit simultaneously inside the screen!
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(40, 44)
		var border := Color(1.0, 0.90, 0.25) if is_act else Color(0.55, 0.35, 0.72, 0.65)
		var bg := Color(0.36, 0.18, 0.50, 0.96) if is_act else Color(0.14, 0.07, 0.22, 0.84)
		var chip_sb := StyleBoxFlat.new()
		chip_sb.bg_color = bg
		chip_sb.border_color = border
		chip_sb.set_border_width_all(2 if is_act else 1)
		chip_sb.set_corner_radius_all(6)
		chip_sb.content_margin_left = 2
		chip_sb.content_margin_right = 2
		chip_sb.content_margin_top = 2
		chip_sb.content_margin_bottom = 2
		slot.add_theme_stylebox_override("panel", chip_sb)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 0)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(vbox)

		var icon_rect := TextureRect.new()
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.custom_minimum_size = Vector2(24, 24)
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
		cnt_lbl.add_theme_font_size_override("font_size", 11)
		cnt_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45) if is_act else Color.WHITE)
		vbox.add_child(cnt_lbl)

		_bucket_row.add_child(slot)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _combo_label.visible and _combo_scale > 1.0:
		_combo_scale = lerpf(_combo_scale, 1.0, clampf(delta * 10.0, 0.0, 1.0))
		_combo_label.scale = Vector2(_combo_scale, _combo_scale)
