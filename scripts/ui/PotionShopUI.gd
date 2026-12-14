class_name PotionShopUI
extends CanvasLayer

## Cozy Candlelit Alchemist's Crystal Shop for the Potion Library!
## Spend Crystals earned from purifying potions on QOL upgrades & the Pack of Cigarettes!

signal shop_closed()

var _crystals_lbl: Label
var _list_v: VBoxContainer


func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()
	GameState.potion_crystals_changed.connect(func(_c): if visible: _refresh())
	GameState.upgrades_changed.connect(func(): if visible: _refresh())


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.10, 0.06, 0.14, 0.62)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5; panel.anchor_right = 0.5
	panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -360; panel.offset_right = 360
	panel.offset_top = -270; panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(0.99, 0.96, 0.93), Color(0.54, 0.72, 0.98), 26, 4, 8, 22, 18))
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var header := HBoxContainer.new()
	v.add_child(header)

	var title := Label.new()
	title.text = "✦ Alchemist's Crystal Apothecary ✦"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_display_font(title, 22, Color(0.32, 0.18, 0.52))
	header.add_child(title)

	_crystals_lbl = Label.new()
	CuteUI.apply_display_font(_crystals_lbl, 16, Color(0.18, 0.44, 0.78))
	header.add_child(_crystals_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_list_v = VBoxContainer.new()
	_list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_v.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_v)

	var close_btn := Button.new()
	close_btn.text = "Close Shop  [T / Esc]"
	close_btn.custom_minimum_size = Vector2(0, 40)
	CuteUI.style_jelly_button(close_btn, Color(0.84, 0.92, 1.0), CuteUI.SKY_BORDER, 15, true, 16)
	close_btn.pressed.connect(close_shop)
	v.add_child(close_btn)


func open_shop() -> void:
	visible = true
	_refresh()


func close_shop() -> void:
	visible = false
	shop_closed.emit()


func _refresh() -> void:
	_crystals_lbl.text = "💎 %d Crystals" % GameState.potion_crystals
	for c in _list_v.get_children():
		c.queue_free()

	for key in ["cigarettes", "pour_gloves", "crystal_sight", "alchemist_boots", "steady_tray", "crystal_bonus"]:
		var def: Dictionary = GameState.POTION_UPGRADE_DEFS[key]
		var lvl: int = int(GameState.potion_upgrades.get(key, 0))
		var mx: int = int(def["max"])
		var cost := GameState.get_potion_upgrade_cost(key)
		var labels: Array = def["values_label"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(1.0, 0.98, 0.96), CuteUI.LAVENDER_BORDER, 16, 2, 4, 14, 10))
		_list_v.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)

		var name_lbl := Label.new()
		name_lbl.text = "%s  (Lv.%d/%d • %s)" % [str(def["name"]), lvl, mx, str(labels[mini(lvl, labels.size() - 1)])]
		CuteUI.apply_display_font(name_lbl, 15, CuteUI.INK_DARK)
		info_v.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(def["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		CuteUI.apply_body_font(desc_lbl, 12, CuteUI.INK_MID)
		info_v.add_child(desc_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 38)
		if cost < 0:
			btn.text = "★ OWNED" if mx == 1 else "★ MAXED"
			btn.disabled = true
			CuteUI.style_jelly_button(btn, Color(0.84, 0.96, 0.88), CuteUI.MINT_BORDER, 13, false, 14)
		else:
			btn.text = "💎 %d" % cost
			btn.disabled = (GameState.potion_crystals < cost)
			CuteUI.style_jelly_button(btn, Color(0.76, 0.88, 1.0) if not btn.disabled else Color(0.90, 0.88, 0.92), CuteUI.SKY_BORDER, 14, not btn.disabled, 14)
			var k_cap: String = str(key)
			btn.pressed.connect(func():
				if GameState.buy_potion_upgrade(k_cap):
					SoundManager.play_sfx("upgrade_buy", 1.06, -3.0)
					_refresh()
			)
		row.add_child(btn)
