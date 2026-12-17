class_name UpgradeShopUI
extends CanvasLayer

## Super-Cute Pastel Wall-Telephone Upgrade Order Hotline!
## Pick up the wall telephone [E] (or press [U]), dial 555-SORT, chat with the friendly operator,
## and order your cozy sorting upgrades!

signal shop_closed()

var _root: Control
var _coins_lbl: Label
var _operator_lbl: Label
var _title: Label
var _close: Button
var _grid: GridContainer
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
	dim.color = Color(0.24, 0.10, 0.28, 0.54)
	_root.add_child(dim)

	# Centered container so the shop ALWAYS fits inside 720p with generous margin & zero cutoff!
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 0)
	panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PINK_BORDER, 26, 4, 8, 20, 14))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "☎  Sorting Hotline — 555-SORT  ♥"
	CuteUI.apply_display_font(title, 23, CuteUI.INK_ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_title = title

	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override("panel", CuteUI.make_pill_box(Color(1.0, 0.94, 0.98), Color(1.0, 0.24, 0.62), 16, 2, 12, 4))
	header.add_child(coin_pill)

	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 6)
	coin_pill.add_child(coin_row)

	var sc_tex := TextureRect.new()
	sc_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sc_tex.custom_minimum_size = Vector2(20, 20)
	sc_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sc_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/textures/ui/icon_sugar_cube.png"):
		sc_tex.texture = load("res://assets/textures/ui/icon_sugar_cube.png")
	coin_row.add_child(sc_tex)

	_coins_lbl = Label.new()
	CuteUI.apply_display_font(_coins_lbl, 16, Color(0.56, 0.16, 0.48))
	coin_row.add_child(_coins_lbl)

	# Cute Operator Speech Bubble!
	var op_bubble := PanelContainer.new()
	op_bubble.add_theme_stylebox_override("panel", CuteUI.make_pill_box(Color(1.0, 0.92, 0.97), Color(1.0, 0.42, 0.72), 14, 2, 12, 6))
	vbox.add_child(op_bubble)

	_operator_lbl = Label.new()
	_operator_lbl.text = "\"Hiya Alice! Thanks for calling 555-SORT! Spend your Sugar Cubes on cozy upgrades! ♥\""
	_operator_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_operator_lbl, 13, CuteUI.INK_DARK)
	op_bubble.add_child(_operator_lbl)

	# Scrollable 2-Column Grid of all 11 Upgrades — fits cleanly inside 720p with smooth scrolling!
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(748, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var row_palettes := [
		[CuteUI.PEACH_CARD, CuteUI.PEACH_BORDER],
		[CuteUI.MINT_CARD, CuteUI.MINT_BORDER],
		[CuteUI.LAVENDER_CARD, CuteUI.LAVENDER_BORDER],
		[CuteUI.BUTTER_BG, CuteUI.GOLD_BORDER],
		[CuteUI.CREAM_SOFT, Color(1.0, 0.28, 0.64)],
		[Color(0.92, 0.96, 1.00, 0.96), CuteUI.SKY_BORDER],
		[Color(1.00, 0.91, 0.80, 0.96), Color(0.95, 0.45, 0.14)],
		[Color(1.00, 0.96, 0.80, 0.96), Color(0.94, 0.68, 0.12)],
		[Color(0.98, 0.88, 0.96, 0.96), Color(0.92, 0.24, 0.62)],
		[Color(0.88, 0.98, 0.92, 0.96), Color(0.24, 0.74, 0.56)],
		[Color(0.92, 0.89, 1.00, 0.96), Color(0.56, 0.34, 0.88)],
	]
	var keys := [
		"finger_pull", "hand_scoop", "helper_rats", "rat_speed", "tidy_aura", "comfy_socks",
		"rat_buckets", "lucky_shot", "selective_grab", "pet_distraction", "spider_helpers",
	]
	for idx in range(keys.size()):
		var key: String = keys[idx]
		var def: Dictionary = GameState.UPGRADE_DEFS[key]
		var pal: Array = row_palettes[idx % row_palettes.size()]

		var card_panel := PanelContainer.new()
		card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_panel.custom_minimum_size = Vector2(354, 0)
		card_panel.add_theme_stylebox_override("panel", CuteUI.make_pill_box(pal[0], pal[1], 16, 2, 12, 8))
		_grid.add_child(card_panel)

		var card_v := VBoxContainer.new()
		card_v.add_theme_constant_override("separation", 4)
		card_panel.add_child(card_v)

		var name_lbl := Label.new()
		name_lbl.text = "✦ " + str(def["name"])
		CuteUI.apply_display_font(name_lbl, 15, CuteUI.INK_DARK)
		card_v.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = def["desc"]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(0, 34)
		CuteUI.apply_body_font(desc_lbl, 11, CuteUI.INK_MID)
		card_v.add_child(desc_lbl)

		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 8)
		card_v.add_child(foot)

		var st_lbl := Label.new()
		st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		CuteUI.apply_display_font(st_lbl, 12, Color(0.18, 0.56, 0.42))
		foot.add_child(st_lbl)
		_status_labels[key] = st_lbl

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 32)
		CuteUI.style_jelly_button(btn, Color(0.66, 0.96, 0.80), CuteUI.MINT_BORDER, 12, true, 14)
		btn.pressed.connect(func(): _on_buy(key))
		foot.add_child(btn)
		_buttons[key] = btn

	var close_btn := Button.new()
	close_btn.text = "☎  Hang Up Phone  [T / Esc]"
	close_btn.custom_minimum_size = Vector2(250, 40)
	CuteUI.style_jelly_button(close_btn, Color(1.00, 0.44, 0.76), Color(0.92, 0.14, 0.52), 16, true, 18)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_shop)
	vbox.add_child(close_btn)
	_close = close_btn


func open_shop(at_counter := false) -> void:
	visible = true
	_title.text = "Patch's Sweet Shop" if at_counter else "Sorting Hotline - 555-SORT"
	_close.text = "Leave Shop  [T / Esc]" if at_counter else "Hang Up Phone  [T / Esc]"
	if at_counter:
		_operator_lbl.text = "Patch   /   I take Sugar Cubes, Alice. Tried taking chocolate once. Ate the profits."
	else:
		_operator_lbl.text = "\"Hiya Alice! Thanks for calling 555-SORT! Spend your Sugar Cubes on cozy upgrades! ♥\""
	refresh()


func close_shop() -> void:
	visible = false
	shop_closed.emit()


func refresh() -> void:
	if not _coins_lbl:
		return
	_coins_lbl.text = "%d Sugar Cubes" % GameState.sugar_coins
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
			btn.text = "%d Cubes" % cost
			btn.disabled = not GameState.can_buy_upgrade(key)


func _on_buy(key: String) -> void:
	if GameState.buy_upgrade(key):
		SoundManager.play_sfx("upgrade_buy", 1.0, -2.0)
		var def: Dictionary = GameState.UPGRADE_DEFS[key]
		if _operator_lbl:
			match key:
				"helper_rats":
					_operator_lbl.text = "\"Yay!! Helper Rat slot #%d unlocked — go pat Cheddar on the dresser (or any rat) [E] to recruit them! ♥\"" % GameState.get_helper_rat_count()
				"rat_buckets":
					_operator_lbl.text = "\"OMG tiny pumpkin buckets!! Your Helper Rats can carry up to %d candies at once now! 🎃\"" % GameState.get_rat_bucket_capacity()
				"lucky_shot":
					_operator_lbl.text = "\"Ooh, Lucky Shot Charm! Now there's a %.0f%% chance any candy zips straight into its jar! ✨\"" % (GameState.get_lucky_shot_chance() * 100.0)
				"selective_grab":
					_operator_lbl.text = "\"Selective Magnet Grab ready! LMB pulls up to %d matching candies at once (always ≤ ½ Scoop)! ♥\"" % GameState.get_selective_grab_limit()
				"pet_distraction":
					_operator_lbl.text = "\"Delivered a goth Cat Tree for Mochi & a floppy Stuffed Goose for Barnaby! No more pet candy-chaos! 🐾\""
				"spider_helpers":
					_operator_lbl.text = "\"Your ceiling jumping spiders are spinning bundles of %d matching candies for easy scooping! 🕷\"" % GameState.get_spider_bundle_size()
				_:
					_operator_lbl.text = "\"Got it!! One '%s' coming right up — have fun sorting! ♥\"" % def["name"]
		refresh()
