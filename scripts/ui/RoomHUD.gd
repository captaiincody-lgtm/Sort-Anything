class_name RoomHUD
extends CanvasLayer

## Super-Bubbly, Cutesy, Cozy Pastel Sorting HUD:
##  - Warm marshmallow-cream Top Cloud Card with plump strawberry-pink pill progress bar & golden Coins badge
##  - Bouncy Sniglet Combo pop badge
##  - Cute glowing circular pastel crosshair + floating cream speech-bubble context prompt
##  - Cozy buttercream Bottom Hands Tray with rounded pastel candy micro-chips (fits all 18 cleanly!)
##  - Sweet celebratory pastel Toast Banner

var _progress_bar: ProgressBar
var _progress_label: Label
var _coins_label: Label
var _stats_label: Label
var _combo_panel: PanelContainer
var _combo_label: Label
var _crosshair: Panel
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _subprompt_label: Label
var _bucket_title: Label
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


func _ignore_mouse_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in node.get_children():
		_ignore_mouse_recursive(c)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP COZY CLOUD CARD: Progress + Sugar Coins ---
	var top_panel := PanelContainer.new()
	top_panel.anchor_left = 0.5
	top_panel.anchor_right = 0.5
	top_panel.offset_left = -355
	top_panel.offset_right = 355
	top_panel.offset_top = 12
	top_panel.offset_bottom = 96
	top_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PINK_BORDER, 24, 3, 6, 18, 8))
	root.add_child(top_panel)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 5)
	top_panel.add_child(top_vbox)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_vbox.add_child(top_row)

	_progress_label = Label.new()
	_progress_label.text = "♥ Halloween Candy: 0 / 10,000 (0.0%)"
	CuteUI.apply_display_font(_progress_label, 19, CuteUI.INK_DARK)
	_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_progress_label)

	# Cute Butter-Yellow Sugar Coins Pill Badge!
	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", CuteUI.make_pill_box(Color(1.0, 0.93, 0.62), CuteUI.GOLD_BORDER, 16, 2, 12, 3))
	top_row.add_child(coin_pill)

	_coins_label = Label.new()
	_coins_label.text = "★ 0 Coins"
	CuteUI.apply_display_font(_coins_label, 17, CuteUI.INK_GOLD)
	coin_pill.add_child(_coins_label)

	# Plump Strawberry-Cream Pill Progress Bar!
	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0
	_progress_bar.max_value = 10000
	_progress_bar.value = 0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 16)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(1.00, 0.50, 0.74)
	fill_sb.border_color = Color(1.00, 0.80, 0.90)
	fill_sb.border_width_top = 2
	fill_sb.set_corner_radius_all(10)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.96, 0.88, 0.94)
	bg_sb.border_color = Color(0.92, 0.72, 0.86)
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(10)
	_progress_bar.add_theme_stylebox_override("fill", fill_sb)
	_progress_bar.add_theme_stylebox_override("background", bg_sb)
	top_vbox.add_child(_progress_bar)

	_stats_label = Label.new()
	_stats_label.text = "Jars Sealed: 0 / 18  ✦  Trinkets: 0 / 18  ✦  Golden Bars: 0 / 8  ✦  Helper Rats: 0 / 3"
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_stats_label, 12, CuteUI.INK_MID)
	top_vbox.add_child(_stats_label)

	# --- TOP-RIGHT BOUNCY COMBO BUBBLE ---
	_combo_panel = PanelContainer.new()
	_combo_panel.anchor_left = 1.0
	_combo_panel.anchor_right = 1.0
	_combo_panel.offset_left = -220
	_combo_panel.offset_right = -18
	_combo_panel.offset_top = 18
	_combo_panel.offset_bottom = 92
	_combo_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.BUTTER_BG, CuteUI.GOLD_BORDER, 22, 3, 6, 14, 6))
	_combo_panel.visible = false
	root.add_child(_combo_panel)

	_combo_label = Label.new()
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_combo_label, 22, CuteUI.INK_ACCENT, Color(1.0, 0.98, 0.94), 4)
	_combo_panel.add_child(_combo_label)

	# --- CUTE CIRCULAR PASTEL CROSSHAIR ---
	_crosshair = CuteUI.make_cute_crosshair()
	root.add_child(_crosshair)

	# --- FLOATING CREAM CONTEXT PROMPT BUBBLE (hides neatly when empty!) ---
	var prompt_center := CenterContainer.new()
	prompt_center.anchor_left = 0.0
	prompt_center.anchor_right = 1.0
	prompt_center.anchor_top = 0.5
	prompt_center.anchor_bottom = 0.5
	prompt_center.offset_top = 20
	prompt_center.offset_bottom = 104
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PINK_BORDER, 20, 3, 5, 18, 7))
	_prompt_panel.visible = false
	prompt_center.add_child(_prompt_panel)

	var prompt_v := VBoxContainer.new()
	prompt_v.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_v.add_theme_constant_override("separation", 2)
	_prompt_panel.add_child(prompt_v)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_prompt_label, 18, CuteUI.INK_DARK)
	prompt_v.add_child(_prompt_label)

	_subprompt_label = Label.new()
	_subprompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_subprompt_label, 13, CuteUI.INK_ACCENT)
	prompt_v.add_child(_subprompt_label)

	# --- SWEET TOAST CELEBRATION BANNER ---
	var toast_center := CenterContainer.new()
	toast_center.anchor_left = 0.0
	toast_center.anchor_right = 1.0
	toast_center.offset_top = 106
	toast_center.offset_bottom = 166
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.BUTTER_BG, CuteUI.PINK_BORDER, 22, 3, 6, 22, 9))
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(_toast_label, 17, CuteUI.INK_DARK)
	_toast_panel.add_child(_toast_label)

	# --- BOTTOM COZY HANDS TRAY (centered & compact — all 18 chips fit effortlessly!) ---
	var bot_center := CenterContainer.new()
	bot_center.anchor_left = 0.0
	bot_center.anchor_right = 1.0
	bot_center.anchor_top = 1.0
	bot_center.anchor_bottom = 1.0
	bot_center.offset_left = 10
	bot_center.offset_right = -10
	bot_center.offset_top = -104
	bot_center.offset_bottom = -10
	root.add_child(bot_center)

	var bot_panel := PanelContainer.new()
	bot_panel.name = "BucketPanel"
	bot_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.LAVENDER_BORDER, 22, 3, 6, 16, 6))
	bot_center.add_child(bot_panel)

	var bot_vbox := VBoxContainer.new()
	bot_vbox.add_theme_constant_override("separation", 4)
	bot_panel.add_child(bot_vbox)

	_bucket_title = Label.new()
	_bucket_title.text = "♥ Hands: Empty  ✦  Finger Pull: 1  ✦  Pile Scoop: 12  ✦  [Esc] Controls"
	_bucket_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_bucket_title, 13, CuteUI.INK_MID)
	bot_vbox.add_child(_bucket_title)

	_bucket_row = HBoxContainer.new()
	_bucket_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bucket_row.add_theme_constant_override("separation", 4)
	bot_vbox.add_child(_bucket_row)


func set_progress(sorted: int, total: int, sets_done: int, golden: int, trinkets: int = 0) -> void:
	var pct := (float(sorted) / maxf(1.0, float(total))) * 100.0
	_progress_bar.max_value = total
	_progress_bar.value = sorted
	_progress_label.text = "♥ Halloween Candy: %d / %d (%.1f%%)" % [sorted, total, pct]
	_stats_label.text = "Jars Sealed: %d / %d  ✦  Trinkets: %d / 18  ✦  Golden Bars: %d / 8  ✦  Helper Rats: %d / 3" % [sets_done, CandyCatalog.get_variety_count(), trinkets, golden, GameState.get_helper_rat_count()]


func set_coins(coins: int) -> void:
	_coins_label.text = "★ %d Coins" % coins


func set_combo(combo: int, mult: int) -> void:
	if combo < 2:
		_combo_panel.visible = false
		return
	_combo_panel.visible = true
	_combo_label.text = "✦ %d COMBO! ✦\n×%d Sugar Coins" % [combo, mult]
	_combo_scale = 1.24


func set_prompt(main_text: String, sub_text: String = "", accent: Color = CuteUI.PINK_BORDER) -> void:
	if main_text == "" and sub_text == "":
		_prompt_panel.visible = false
		CuteUI.set_crosshair_accent(_crosshair, Color(1.0, 0.74, 0.88))
		return
	_prompt_panel.visible = true
	_prompt_label.text = main_text
	_subprompt_label.text = sub_text
	_subprompt_label.visible = (sub_text != "")
	var border_col := Color(clampf(accent.r, 0.35, 1.0), clampf(accent.g, 0.35, 1.0), clampf(accent.b, 0.35, 1.0), 1.0)
	_prompt_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, border_col, 20, 3, 5, 18, 7))
	CuteUI.set_crosshair_accent(_crosshair, border_col)


func show_toast(msg: String, duration: float = 3.6, border_col: Color = CuteUI.PINK_BORDER) -> void:
	_toast_label.text = "✦  %s  ✦" % msg
	_toast_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.BUTTER_BG, border_col, 22, 3, 6, 22, 9))
	_toast_panel.visible = true
	_toast_timer = duration


func update_bucket(bucket_by_type: Dictionary, total_held: int, capacity: int, active_type: int) -> void:
	var f_lim := GameState.get_finger_pull_limit()
	var s_lim := GameState.get_hand_scoop_capacity()
	var type_cnt := 0
	for k in bucket_by_type.keys():
		if not (bucket_by_type[k] as Array).is_empty():
			type_cnt += 1
	if total_held <= 0:
		_bucket_title.text = "♥ Hands: Empty (0 / %d)  ✦  Finger Pull: %d  ✦  [E] Move Any Jar  ✦  [Esc] Controls" % [s_lim, f_lim]
	else:
		var active_name := ""
		if active_type >= 0:
			active_name = "  ✦  %s" % CandyCatalog.get_by_index(active_type).get("name", "")
		if type_cnt > 1:
			_bucket_title.text = "♥ Holding: %d / %d (%d types)%s  ✦  [Scroll] Switch  ✦  [LMB on Jar] Pour Matching" % [total_held, capacity, type_cnt, active_name]
		else:
			_bucket_title.text = "♥ Holding: %d / %d%s  ✦  [LMB on Jar] Pour  ✦  [RMB / F] Place in Pile" % [total_held, capacity, active_name]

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

		# Cute rounded pastel micro-chip (42x46px) — all 18 fit easily inside 1280px!
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(42, 46)
		var border := CuteUI.PINK_BORDER if is_act else Color(0.86, 0.72, 0.94, 0.90)
		var bg := Color(1.0, 0.90, 0.95) if is_act else Color(0.97, 0.93, 1.00)
		var chip_sb := StyleBoxFlat.new()
		chip_sb.bg_color = bg
		chip_sb.border_color = border
		chip_sb.border_width_left = 2 if is_act else 1
		chip_sb.border_width_right = 2 if is_act else 1
		chip_sb.border_width_top = 2 if is_act else 1
		chip_sb.border_width_bottom = 4 if is_act else 2
		chip_sb.set_corner_radius_all(12)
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
		CuteUI.apply_display_font(cnt_lbl, 11, CuteUI.INK_ACCENT if is_act else CuteUI.INK_DARK)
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
