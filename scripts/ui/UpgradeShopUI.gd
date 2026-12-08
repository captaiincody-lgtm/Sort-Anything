class_name UpgradeShopUI
extends CanvasLayer

## Retro Wall-Telephone Upgrade Order Hotline!
## Pick up the wall telephone [E] (or press [U]), dial 555-SORT, tell them your order,
## and get your sorting upgrades delivered right away!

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
	dim.color = Color(0.06, 0.02, 0.12, 0.68)
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -370
	panel.offset_right = 370
	panel.offset_top = -280
	panel.offset_bottom = 280
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.08, 0.24, 0.97)
	sb.border_color = Color(1.0, 0.52, 0.78)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "☎  SORTING HOTLINE — 555-SORT"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.92))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 21)
	_coins_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
	header.add_child(_coins_lbl)

	_operator_lbl = Label.new()
	_operator_lbl.text = "\"Hey! Thanks for calling 555-SORT! Tell us what upgrade you'd like to order!\""
	_operator_lbl.add_theme_font_size_override("font_size", 14)
	_operator_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 1.0))
	vbox.add_child(_operator_lbl)

	_list_box = VBoxContainer.new()
	_list_box.add_theme_constant_override("separation", 9)
	_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_list_box)

	for key in ["finger_pull", "hand_scoop", "helper_rats", "rat_speed", "tidy_aura", "comfy_socks"]:
		var def: Dictionary = GameState.UPGRADE_DEFS[key]
		var row_panel := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.24, 0.12, 0.34, 0.9)
		rsb.border_color = Color(0.88, 0.48, 0.78, 0.65)
		rsb.set_border_width_all(2)
		rsb.set_corner_radius_all(10)
		rsb.set_content_margin_all(10)
		row_panel.add_theme_stylebox_override("panel", rsb)
		_list_box.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)

		var name_lbl := Label.new()
		name_lbl.text = def["name"]
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
		info_v.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = def["desc"]
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.88, 0.80, 0.96))
		info_v.add_child(desc_lbl)

		var st_lbl := Label.new()
		st_lbl.custom_minimum_size = Vector2(96, 0)
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		st_lbl.add_theme_font_size_override("font_size", 14)
		st_lbl.add_theme_color_override("font_color", Color(0.55, 0.98, 0.78))
		row.add_child(st_lbl)
		_status_labels[key] = st_lbl

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(142, 40)
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(func(): _on_buy(key))
		row.add_child(btn)
		_buttons[key] = btn

	var close_btn := Button.new()
	close_btn.text = "☎  Hang Up Phone  [U / Esc]"
	close_btn.custom_minimum_size = Vector2(260, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_shop)
	vbox.add_child(close_btn)


func open_shop() -> void:
	visible = true
	if _operator_lbl:
		_operator_lbl.text = "\"Hey! Thanks for calling 555-SORT! Tell us what upgrade you'd like to order!\""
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
			_operator_lbl.text = "\"Got it! One '%s' coming right up — enjoy!\"" % def["name"]
		refresh()
