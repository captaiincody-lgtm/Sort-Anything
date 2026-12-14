class_name AquariumShopUI
extends CanvasLayer

## Cozy Ocean-Themed Doubloon Shop for the Aquarium Gallery!
## Spend Doubloons on species-specific Fish Pellets (lure any of the 10 fish types right to you!)
## plus cozy diving & net QOL upgrades!

signal shop_closed()

var _doubloons_lbl: Label
var _list_v: VBoxContainer


func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()
	GameState.doubloons_changed.connect(func(_d): if visible: _refresh())
	GameState.upgrades_changed.connect(func(): if visible: _refresh())


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.14, 0.22, 0.62)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5; panel.anchor_right = 0.5
	panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -380; panel.offset_right = 380
	panel.offset_top = -285; panel.offset_bottom = 285
	panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(0.95, 0.99, 1.0), Color(0.18, 0.78, 0.88), 26, 4, 8, 22, 18))
	root.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var header := HBoxContainer.new()
	v.add_child(header)

	var title := Label.new()
	title.text = "✦ Aquarium Bait & Dive Shop ✦"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_display_font(title, 22, Color(0.08, 0.36, 0.48))
	header.add_child(title)

	_doubloons_lbl = Label.new()
	CuteUI.apply_display_font(_doubloons_lbl, 16, Color(0.76, 0.48, 0.06))
	header.add_child(_doubloons_lbl)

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
	CuteUI.style_jelly_button(close_btn, Color(0.72, 0.96, 0.96), CuteUI.MINT_BORDER, 15, true, 16)
	close_btn.pressed.connect(close_shop)
	v.add_child(close_btn)


func open_shop() -> void:
	visible = true
	_refresh()


func close_shop() -> void:
	visible = false
	shop_closed.emit()


func _refresh() -> void:
	_doubloons_lbl.text = "🪙 %d Doubloons" % GameState.aquarium_doubloons
	for c in _list_v.get_children():
		c.queue_free()

	# Section 1: Species-Specific Fish Pellets (10 types — throw [RMB] into water to lure!)
	var sec1 := Label.new()
	sec1.text = "★ FISH PELLETS (Pack of 3 — Toss [RMB] in tank to lure that exact species!) ★"
	CuteUI.apply_display_font(sec1, 13, Color(0.10, 0.42, 0.56))
	_list_v.add_child(sec1)

	for sp in AquariumCatalog.FISH_SPECIES:
		var fid: String = str(sp["id"])
		var fname: String = str(sp["name"])
		var cost: int = int(sp["pellet_cost"])
		var owned: int = GameState.get_pellet_count(fid)
		var fcol: Color = sp["color"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(1.0, 1.0, 1.0), fcol.lerp(Color.WHITE, 0.25), 14, 2, 3, 12, 8))
		_list_v.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var lbl := Label.new()
		lbl.text = "%s Pellets   (Owned: %d)" % [fname, owned]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CuteUI.apply_display_font(lbl, 14, CuteUI.INK_DARK)
		row.add_child(lbl)

		var btn := Button.new()
		btn.text = "🪙 %d (+3)" % cost
		btn.custom_minimum_size = Vector2(124, 34)
		btn.disabled = (GameState.aquarium_doubloons < cost)
		CuteUI.style_jelly_button(btn, Color(1.0, 0.92, 0.58) if not btn.disabled else Color(0.90, 0.90, 0.92), CuteUI.GOLD_BORDER, 13, not btn.disabled, 12)
		var fid_cap := fid
		var cost_cap := cost
		btn.pressed.connect(func():
			if GameState.buy_fish_pellet(fid_cap, cost_cap, 3):
				SoundManager.play_sfx("upgrade_buy", 1.10, -4.0)
				_refresh()
		)
		row.add_child(btn)

	# Section 2: Dive & Net QOL Upgrades
	var sec2 := Label.new()
	sec2.text = "★ DIVING & NET UPGRADES ★"
	CuteUI.apply_display_font(sec2, 13, Color(0.10, 0.42, 0.56))
	_list_v.add_child(sec2)

	for key in ["wide_net", "swim_fins", "net_basket"]:
		var def: Dictionary = GameState.AQUARIUM_UPGRADE_DEFS[key]
		var lvl: int = int(GameState.aquarium_upgrades.get(key, 0))
		var mx: int = int(def["max"])
		var cost := GameState.get_aquarium_upgrade_cost(key)
		var labels: Array = def["values_label"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(0.98, 1.0, 1.0), CuteUI.SKY_BORDER, 14, 2, 3, 12, 8))
		_list_v.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(iv)

		var nl := Label.new()
		nl.text = "%s (Lv.%d/%d • %s)" % [str(def["name"]), lvl, mx, str(labels[mini(lvl, labels.size() - 1)])]
		CuteUI.apply_display_font(nl, 14, CuteUI.INK_DARK)
		iv.add_child(nl)

		var dl := Label.new()
		dl.text = str(def["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		CuteUI.apply_body_font(dl, 11, CuteUI.INK_MID)
		iv.add_child(dl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(124, 34)
		if cost < 0:
			btn.text = "★ MAXED"
			btn.disabled = true
			CuteUI.style_jelly_button(btn, Color(0.84, 0.96, 0.88), CuteUI.MINT_BORDER, 13, false, 12)
		else:
			btn.text = "🪙 %d" % cost
			btn.disabled = (GameState.aquarium_doubloons < cost)
			CuteUI.style_jelly_button(btn, Color(0.74, 0.94, 1.0) if not btn.disabled else Color(0.90, 0.90, 0.92), CuteUI.SKY_BORDER, 13, not btn.disabled, 12)
			var k_cap: String = str(key)
			btn.pressed.connect(func():
				if GameState.buy_aquarium_upgrade(k_cap):
					SoundManager.play_sfx("upgrade_buy", 1.05, -3.0)
					_refresh()
			)
		row.add_child(btn)
