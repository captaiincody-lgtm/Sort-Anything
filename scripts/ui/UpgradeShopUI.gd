class_name UpgradeShopUI
extends CanvasLayer

## Super-Cute Pastel Wall-Telephone Upgrade Order Hotline!
## Pick up the wall telephone [E] (or press [U]), dial 555-SORT, chat with the friendly operator,
## and order your cozy sorting upgrades!

signal shop_closed()

var _root: Control
var _coins_lbl: Label
var _operator_lbl: Label
var _list_box: VBoxContainer
var _buttons: Dictionary = {}
var _status_labels: Dictionary = {}


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	GameState.coins_changed.connect(func(_c): refresh())
	GameState.upgrades_changed.connect(refresh)


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.24, 0.10, 0.28, 0.56)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -395
	panel.offset_right = 395
	panel.offset_top = -305
	panel.offset_bottom = 305
	panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PINK_BORDER, 30, 5, 9, 24, 18))
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "☎  Sorting Hotline — 555-SORT  ♥"
	CuteUI.apply_display_font(title, 26, CuteUI.INK_ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", CuteUI.make_pill_box(Color(1.0, 0.93, 0.62), CuteUI.GOLD_BORDER, 18, 2, 14, 5))
	header.add_child(coin_pill)

	_coins_lbl = Label.new()
	CuteUI.apply_display_font(_coins_lbl, 20, CuteUI.INK_GOLD)
	coin_pill.add_child(_coins_lbl)

	# Cute Operator Speech Bubble!
	var op_bubble := PanelContainer.new()
	op_bubble.add_theme_stylebox_override("panel", CuteUI.make_pill_box(Color(1.0, 0.92, 0.97), Color(1.0, 0.72, 0.86), 18, 2, 14, 8))
	vbox.add_child(op_bubble)

	_operator_lbl = Label.new()
	_operator_lbl.text = "\"Hiya! Thanks for calling 555-SORT! Tell us what cozy upgrade you'd like to order! ♥\""
	_operator_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_operator_lbl, 14, CuteUI.INK_DARK)
	op_bubble.add_child(_operator_lbl)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 8)
	_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_list_box)

	var row_palettes := [
		[CuteUI.PEACH_CARD, CuteUI.PEACH_BORDER],
		[CuteUI.MINT_CARD, CuteUI.MINT_BORDER],
		[CuteUI.LAVENDER_CARD, CuteUI.LAVENDER_BORDER],
		[CuteUI.BUTTER_BG, CuteUI.GOLD_BORDER],
		[CuteUI.CREAM_SOFT, CuteUI.PINK_BORDER],
		[Color(0.92, 0.96, 1.00, 0.96), CuteUI.SKY_BORDER],
	]
	var keys := ["finger_pull", "hand_scoop", "helper_rats", "rat_speed", "tidy_aura", "comfy_socks"]
	for idx in range(keys.size()):
		var key: String = keys[idx]
		var def: Dictionary = GameState.UPGRADE_DEFS[key]
		var pal: Array = row_palettes[idx % row_palettes.size()]

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", CuteUI.make_pill_box(pal[0], pal[1], 18, 2, 14, 8))
		_list_box.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 2)
		row.add_child(info_v)

		var name_lbl := Label.new()
		name_lbl.text = "✦ " + str(def["name"])
		CuteUI.apply_display_font(name_lbl, 17, CuteUI.INK_DARK)
		info_v.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = def["desc"]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		CuteUI.apply_body_font(desc_lbl, 12, CuteUI.INK_MID)
		info_v.add_child(desc_lbl)

		var st_lbl := Label.new()
		st_lbl.custom_minimum_size = Vector2(108, 0)
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		CuteUI.apply_display_font(st_lbl, 14, Color(0.18, 0.56, 0.42))
		row.add_child(st_lbl)
		_status_labels[key] = st_lbl

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 42)
		CuteUI.style_jelly_button(btn, Color(0.66, 0.96, 0.80), CuteUI.MINT_BORDER, 15, true, 18)
		btn.pressed.connect(func(): _on_buy(key))
		row.add_child(btn)
		_buttons[key] = btn

	var close_btn := Button.new()
	close_btn.text = "☎  Hang Up Phone  [U / Esc]"
	close_btn.custom_minimum_size = Vector2(280, 46)
	CuteUI.style_jelly_button(close_btn, Color(1.00, 0.78, 0.88), CuteUI.PINK_BORDER, 18, true, 22)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_shop)
	vbox.add_child(close_btn)


func open_shop() -> void:
	visible = true
	if _operator_lbl:
		_operator_lbl.text = "\"Hiya! Thanks for calling 555-SORT! Tell us what cozy upgrade you'd like to order! ♥\""
	refresh()


func close_shop() -> void:
	visible = false
	shop_closed.emit()


func refresh() -> void:
	if not _coins_lbl:
		return
	_coins_lbl.text = "★ %d Coins" % GameState.sugar_coins
	for key in _buttons.keys():
		var def: Dictionary = GameState.UPGRADE_DEFS[key]
		var lvl: int = int(GameState.upgrades.get(key, 0))
		var max_lvl: int = int(def["max"])
		var vals: Array = def["values_label"]
		var st_lbl: Label = _status_labels[key]
		var btn: Button = _buttons[key]

		if lvl >= max_lvl:
			st_lbl.text = "%s (MAX)" % vals[vals.size() - 1]
			btn.text = "MAXED ★"
			btn.disabled = true
		else:
			st_lbl.text = "%s → %s" % [vals[lvl], vals[lvl + 1]]
			var cost := GameState.get_upgrade_cost(key)
			btn.text = "Order (%d ★)" % cost
			btn.disabled = not GameState.can_buy_upgrade(key)


func _on_buy(key: String) -> void:
	if GameState.buy_upgrade(key):
		SoundManager.play_sfx("upgrade_buy", 1.0, -2.0)
		var def: Dictionary = GameState.UPGRADE_DEFS[key]
		if _operator_lbl:
			if key == "helper_rats":
				_operator_lbl.text = "\"Yay!! Helper Rat slot #%d unlocked — go pat Cheddar on the dresser (or any rat) on the head [E] to recruit them! ♥\"" % GameState.get_helper_rat_count()
			else:
				_operator_lbl.text = "\"Got it!! One '%s' coming right up — have fun sorting! ♥\"" % def["name"]
		refresh()
