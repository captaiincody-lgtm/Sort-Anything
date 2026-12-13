class_name TrinketBinderUI
extends CanvasLayer

## Cozy Gothic Two-Page Spread Binder (openable anytime via Tab)!
## Features staggered physical colored Binder Divider Tabs sticking out the right edge:
##  1. TRINKETS (Hot-Pink Tab) — Interactive swinging metal-chain hanging charms!
##  2. BADGES   (Golden Tab)   — 14 Achievements across Halloween Candy, Potion Pantry & Secret!
##  3. STATS    (Mint Tab)     — Room progress bars, completion stamps & lifetime sorting ledger!

signal binder_closed()


class HangingTrinketWidget extends Control:
	signal trinket_interacted(info: Dictionary)

	var trinket_info: Dictionary = {}
	var candy_name: String = ""
	var unlocked: bool = false
	var icon_tex: Texture2D = null

	var _angle: float = 0.0
	var _ang_vel: float = 0.0
	var _glow_t: float = 0.0
	var _hovered: bool = false
	var _sparkle_phase: float = 0.0

	func setup(info: Dictionary, c_name: String, is_unlocked: bool) -> void:
		trinket_info = info
		candy_name = c_name
		unlocked = is_unlocked
		custom_minimum_size = Vector2(110, 124)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW

		var ipath := TrinketCatalog.get_icon_path(str(info.get("id", "")))
		if ResourceLoader.exists(ipath):
			icon_tex = load(ipath)

		mouse_entered.connect(_on_hover)
		mouse_exited.connect(func(): _hovered = false; queue_redraw())

	func set_unlocked(is_unlocked: bool) -> void:
		unlocked = is_unlocked
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
		queue_redraw()

	func _on_hover() -> void:
		_hovered = true
		if unlocked:
			_ang_vel += randf_range(-2.6, 2.6)
			if absf(_ang_vel) < 1.2:
				_ang_vel = 1.8
			SoundManager.play_sfx("chain_jingle", randf_range(1.1, 1.35), -11.0)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				if unlocked:
					var dir := 1.0 if (event.position.x < size.x * 0.5) else -1.0
					_ang_vel = clampf(_ang_vel + dir * 7.8, -11.5, 11.5)
					_glow_t = 1.0
					var p := float(trinket_info.get("pitch", 1.15)) + randf_range(-0.06, 0.06)
					SoundManager.play_sfx("chain_jingle", p, -3.5)
					SoundManager.play_sfx("jar_clink", p, -8.5)
					trinket_interacted.emit(trinket_info)
					accept_event()

	func _process(delta: float) -> void:
		if absf(_angle) > 0.001 or absf(_ang_vel) > 0.001 or _glow_t > 0.0:
			var gravity_k := 34.0
			var damping := 2.4
			var acc := -gravity_k * sin(_angle) - damping * _ang_vel
			_ang_vel += acc * delta
			_angle = clampf(_angle + _ang_vel * delta, -0.82, 0.82)
			if absf(_angle) < 0.002 and absf(_ang_vel) < 0.008:
				_angle = 0.0
				_ang_vel = 0.0
			_glow_t = maxf(0.0, _glow_t - delta * 1.4)
			_sparkle_phase += delta * 10.0
			queue_redraw()

	func _draw() -> void:
		var pivot := Vector2(size.x * 0.5, 14.0)
		var chain_len := 34.0
		var bob := pivot + Vector2(sin(_angle), cos(_angle)) * chain_len

		var pocket := Rect2(5, 4, size.x - 10, size.y - 8)
		var fill_col := Color(1.00, 0.93, 0.97, 0.92) if unlocked else Color(0.95, 0.90, 0.96, 0.72)
		draw_rect(pocket, fill_col, true)
		var border_col := CuteUI.PINK_BORDER if (_hovered and unlocked) else Color(0.90, 0.72, 0.86, 0.88)
		draw_rect(pocket, border_col, false, 2.5 if (_hovered and unlocked) else 2.0)

		draw_circle(pivot, 5.5, Color(1.00, 0.72, 0.44))
		draw_circle(pivot, 2.4, Color(0.55, 0.28, 0.42))

		var links := 5
		for i in range(links):
			var t0 := float(i) / float(links)
			var t1 := float(i + 1) / float(links)
			var p0 := pivot.lerp(bob, t0)
			var p1 := pivot.lerp(bob, t1)
			var mid := (p0 + p1) * 0.5
			var link_col := Color(0.76, 0.78, 0.88) if (i % 2 == 0) else Color(0.56, 0.58, 0.70)
			draw_line(p0, p1, link_col, 2.8 if (i % 2 == 0) else 1.8)
			draw_circle(mid, 2.2, link_col)

		var icon_sz := Vector2(52, 52)
		var icon_center := bob + Vector2(sin(_angle), cos(_angle)) * 21.0

		if unlocked and _glow_t > 0.01:
			var acc: Color = trinket_info.get("color", Color(1.0, 0.66, 0.84))
			draw_circle(icon_center, 28.0 + _glow_t * 8.0, Color(acc.r, acc.g, acc.b, _glow_t * 0.40))
			for s_i in range(4):
				var sa := _sparkle_phase + float(s_i) * PI * 0.5
				var sp := icon_center + Vector2(cos(sa), sin(sa)) * (24.0 + (1.0 - _glow_t) * 14.0)
				draw_circle(sp, 3.0, Color(1.0, 0.86, 0.35, _glow_t))

		if icon_tex:
			draw_set_transform(icon_center, -_angle, Vector2.ONE)
			var tint := Color.WHITE if unlocked else Color(0.58, 0.46, 0.64, 0.34)
			draw_texture_rect(icon_tex, Rect2(-icon_sz * 0.5, icon_sz), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var font := CuteUI.get_body_font()
		var lbl := str(trinket_info.get("name", "???")) if unlocked else "???"
		if lbl.length() > 14:
			lbl = lbl.substr(0, 13) + "…"
		var col := CuteUI.INK_DARK if unlocked else Color(0.62, 0.50, 0.66)
		draw_string(font, Vector2(6, size.y - 10), lbl, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, 11, col)


var _active_tab: String = "trinkets" # "trinkets", "badges", "stats"
var _cover_panel: PanelContainer
var _tab_buttons: Dictionary = {}
var _tab_badge_lbl: Label
var _count_label: Label
var _inspect_title: Label
var _inspect_body: Label
var _inspect_action: Label

var _trinkets_spread: Control
var _badges_spread: Control
var _stats_spread: Control

var _widgets: Array[HangingTrinketWidget] = []
var _badges_left_v: VBoxContainer
var _badges_right_v: VBoxContainer
var _stats_left_v: VBoxContainer
var _stats_right_v: VBoxContainer

const TAB_DEFS := [
	{"id": "trinkets", "label": "Trinkets", "bg": Color(1.00, 0.46, 0.74), "border": Color(0.82, 0.22, 0.52), "cover": Color(1.00, 0.84, 0.92, 0.98)},
	{"id": "badges",   "label": "Badges",   "bg": Color(1.00, 0.78, 0.28), "border": Color(0.84, 0.54, 0.12), "cover": Color(1.00, 0.92, 0.76, 0.98)},
	{"id": "stats",    "label": "Stats",    "bg": Color(0.36, 0.84, 0.74), "border": Color(0.18, 0.58, 0.50), "cover": Color(0.84, 0.96, 0.93, 0.98)},
]


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	GameState.trinkets_changed.connect(refresh)
	GameState.badges_changed.connect(refresh)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.18, 0.08, 0.22, 0.62)
	root.add_child(dim)

	# Centered anchor frame holding the Binder Cover + protruding Right-Edge Physical Binder Divider Tabs!
	var binder_frame := Control.new()
	binder_frame.anchor_left = 0.5
	binder_frame.anchor_right = 0.5
	binder_frame.anchor_top = 0.5
	binder_frame.anchor_bottom = 0.5
	binder_frame.offset_left = -520
	binder_frame.offset_right = 545
	binder_frame.offset_top = -330
	binder_frame.offset_bottom = 330
	root.add_child(binder_frame)

	# Physical Staggered Colored Divider Tabs protruding from the RIGHT side of the binder (just like real binder dividers!)
	_tab_buttons.clear()
	for ti in range(TAB_DEFS.size()):
		var td: Dictionary = TAB_DEFS[ti]
		var tid: String = str(td["id"])
		var tbtn := Button.new()
		tbtn.name = "BinderTab_%s" % tid
		tbtn.position = Vector2(954, 62 + ti * 136)
		tbtn.size = Vector2(102, 118)
		tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tbtn.text = ""
		tbtn.pressed.connect(func(): _select_tab(tid))
		binder_frame.add_child(tbtn)

		# Crisp white paper insert label mounted on the colored plastic divider tab!
		var insert_panel := PanelContainer.new()
		insert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		insert_panel.position = Vector2(16, 14)
		insert_panel.size = Vector2(74, 90)
		var isb := StyleBoxFlat.new()
		isb.bg_color = Color(0.99, 0.98, 0.96, 0.95)
		isb.border_color = Color(0.75, 0.72, 0.78, 0.55)
		isb.set_border_width_all(1)
		isb.set_corner_radius_all(6)
		insert_panel.add_theme_stylebox_override("panel", isb)
		tbtn.add_child(insert_panel)

		var tlbl := Label.new()
		tlbl.text = str(td["label"])
		tlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		CuteUI.apply_display_font(tlbl, 14, CuteUI.INK_DARK)
		insert_panel.add_child(tlbl)

		_tab_buttons[tid] = tbtn

	# Plush Binder Cover (sits cleanly over left edges of the protruding divider tabs!)
	_cover_panel = PanelContainer.new()
	_cover_panel.position = Vector2(0, 0)
	_cover_panel.size = Vector2(968, 660)
	_cover_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(Color(1.00, 0.84, 0.92, 0.98), CuteUI.PINK_BORDER, 28, 5, 10, 18, 14))
	binder_frame.add_child(_cover_panel)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 9)
	_cover_panel.add_child(outer_v)

	# Header bar
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	outer_v.add_child(header)

	_tab_badge_lbl = Label.new()
	_tab_badge_lbl.text = "♥  Trinkets — Halloween Candy Charms  ♥"
	CuteUI.apply_display_font(_tab_badge_lbl, 22, CuteUI.INK_ACCENT)
	_tab_badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_tab_badge_lbl)

	var count_pill := PanelContainer.new()
	count_pill.add_theme_stylebox_override("panel", CuteUI.make_pill_box(CuteUI.BUTTER_BG, CuteUI.GOLD_BORDER, 16, 2, 14, 4))
	header.add_child(count_pill)

	_count_label = Label.new()
	_count_label.text = "Collected: 0 / 18"
	CuteUI.apply_display_font(_count_label, 16, CuteUI.INK_GOLD)
	count_pill.add_child(_count_label)

	# Stacked container for the 3 Two-Page Binder Spreads!
	var page_stack := Control.new()
	page_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_v.add_child(page_stack)

	_trinkets_spread = _build_trinkets_spread()
	_badges_spread = _build_badges_spread()
	_stats_spread = _build_stats_spread()
	for sp in [_trinkets_spread, _badges_spread, _stats_spread]:
		sp.set_anchors_preset(Control.PRESET_FULL_RECT)
		page_stack.add_child(sp)

	# Bottom Inspection & Close Strip
	var foot_panel := PanelContainer.new()
	foot_panel.add_theme_stylebox_override("panel", CuteUI.make_pill_box(CuteUI.CREAM_BG, CuteUI.LAVENDER_BORDER, 20, 3, 16, 8))
	outer_v.add_child(foot_panel)

	var foot_h := HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 14)
	foot_panel.add_child(foot_h)

	var text_v := VBoxContainer.new()
	text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_h.add_child(text_v)

	_inspect_title = Label.new()
	_inspect_title.text = "✦ Click any hanging trinket to flick its metal chain & inspect it!"
	CuteUI.apply_display_font(_inspect_title, 16, CuteUI.INK_ACCENT)
	text_v.add_child(_inspect_title)

	_inspect_body = Label.new()
	_inspect_body.text = "Use the colored binder tabs on the right to switch between Trinkets, Badges, and Statistics!"
	CuteUI.apply_body_font(_inspect_body, 12, CuteUI.INK_DARK)
	text_v.add_child(_inspect_body)

	_inspect_action = Label.new()
	_inspect_action.text = ""
	CuteUI.apply_display_font(_inspect_action, 13, Color(0.18, 0.58, 0.42))
	text_v.add_child(_inspect_action)

	var close_btn := Button.new()
	close_btn.text = "♥ Close Binder [Tab]"
	close_btn.custom_minimum_size = Vector2(200, 44)
	CuteUI.style_jelly_button(close_btn, Color(1.00, 0.78, 0.88), CuteUI.PINK_BORDER, 15, true, 22)
	close_btn.pressed.connect(close_binder)
	foot_h.add_child(close_btn)

	_select_tab("trinkets")


func _make_binder_spine(spine_col: Color) -> PanelContainer:
	var spine := PanelContainer.new()
	spine.custom_minimum_size = Vector2(34, 0)
	var spine_sb := StyleBoxFlat.new()
	spine_sb.bg_color = spine_col
	spine_sb.set_corner_radius_all(8)
	spine.add_theme_stylebox_override("panel", spine_sb)
	var rings_v := VBoxContainer.new()
	rings_v.alignment = BoxContainer.ALIGNMENT_CENTER
	rings_v.add_theme_constant_override("separation", 68)
	spine.add_child(rings_v)
	for _r in range(4):
		var ring := Panel.new()
		ring.custom_minimum_size = Vector2(28, 13)
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(1.0, 0.96, 0.92)
		rsb.border_color = spine_col.darkened(0.22)
		rsb.set_border_width_all(2)
		rsb.set_corner_radius_all(6)
		ring.add_theme_stylebox_override("panel", rsb)
		rings_v.add_child(ring)
	return spine


func _build_trinkets_spread() -> Control:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	var page_sb := CuteUI.make_cloud_box(CuteUI.CREAM_BG, Color(0.95, 0.76, 0.88), 20, 3, 5, 10, 8)

	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(left_page)

	var left_grid := GridContainer.new()
	left_grid.columns = 3
	left_grid.add_theme_constant_override("h_separation", 10)
	left_grid.add_theme_constant_override("v_separation", 6)
	left_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_page.add_child(left_grid)

	spread.add_child(_make_binder_spine(Color(0.94, 0.66, 0.80)))

	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(right_page)

	var right_grid := GridContainer.new()
	right_grid.columns = 3
	right_grid.add_theme_constant_override("h_separation", 10)
	right_grid.add_theme_constant_override("v_separation", 6)
	right_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_page.add_child(right_grid)

	var all_trinkets := TrinketCatalog.get_all()
	_widgets.clear()
	for i in range(all_trinkets.size()):
		var tinfo := all_trinkets[i]
		var cinfo := CandyCatalog.get_by_index(i)
		var w := HangingTrinketWidget.new()
		w.setup(tinfo, str(cinfo.get("name", "")), GameState.has_trinket(str(tinfo["id"])))
		w.trinket_interacted.connect(_on_trinket_clicked)
		if i < 9:
			left_grid.add_child(w)
		else:
			right_grid.add_child(w)
		_widgets.append(w)

	return spread


func _build_badges_spread() -> Control:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	var page_sb := CuteUI.make_cloud_box(CuteUI.CREAM_BG, Color(0.94, 0.78, 0.44), 20, 3, 5, 14, 12)

	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(left_page)
	_badges_left_v = VBoxContainer.new()
	_badges_left_v.add_theme_constant_override("separation", 7)
	left_page.add_child(_badges_left_v)

	spread.add_child(_make_binder_spine(Color(0.94, 0.76, 0.36)))

	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(right_page)
	_badges_right_v = VBoxContainer.new()
	_badges_right_v.add_theme_constant_override("separation", 7)
	right_page.add_child(_badges_right_v)

	return spread


func _build_stats_spread() -> Control:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	var page_sb := CuteUI.make_cloud_box(CuteUI.CREAM_BG, Color(0.54, 0.84, 0.76), 20, 3, 5, 16, 14)

	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(left_page)
	_stats_left_v = VBoxContainer.new()
	_stats_left_v.add_theme_constant_override("separation", 10)
	left_page.add_child(_stats_left_v)

	spread.add_child(_make_binder_spine(Color(0.46, 0.82, 0.74)))

	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(right_page)
	_stats_right_v = VBoxContainer.new()
	_stats_right_v.add_theme_constant_override("separation", 10)
	right_page.add_child(_stats_right_v)

	return spread


func _select_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_trinkets_spread.visible = (tab_id == "trinkets")
	_badges_spread.visible = (tab_id == "badges")
	_stats_spread.visible = (tab_id == "stats")

	for ti in range(TAB_DEFS.size()):
		var td: Dictionary = TAB_DEFS[ti]
		var tid: String = str(td["id"])
		var btn: Button = _tab_buttons[tid]
		var active := (tid == tab_id)
		btn.position = Vector2(960 if active else 948, 62 + ti * 136)
		btn.size = Vector2(106 if active else 94, 118)
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = td["bg"] if active else (td["bg"] as Color).darkened(0.14)
		tsb.border_color = td["border"]
		tsb.set_border_width_all(3 if active else 2)
		tsb.corner_radius_top_right = 16
		tsb.corner_radius_bottom_right = 16
		tsb.corner_radius_top_left = 4
		tsb.corner_radius_bottom_left = 4
		btn.add_theme_stylebox_override("normal", tsb)
		btn.add_theme_stylebox_override("hover", tsb)
		btn.add_theme_stylebox_override("pressed", tsb)
		btn.add_theme_stylebox_override("focus", tsb)
		if active:
			_cover_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(td["cover"], td["border"], 28, 5, 10, 18, 14))

	if visible:
		SoundManager.play_sfx("paper_rustle", randf_range(0.96, 1.08), -5.0)
	refresh()


func open_binder(default_tab: String = "") -> void:
	if default_tab != "":
		_active_tab = default_tab
	_select_tab(_active_tab)
	visible = true
	SoundManager.play_sfx("chain_jingle", 1.0, -5.0)


func close_binder() -> void:
	visible = false
	binder_closed.emit()


func refresh() -> void:
	GameState.check_progress_badges()
	# 1. Refresh Trinkets tab
	var unlocked_cnt := 0
	var all_trinkets := TrinketCatalog.get_all()
	for i in range(mini(_widgets.size(), all_trinkets.size())):
		var has_it := GameState.has_trinket(str(all_trinkets[i]["id"]))
		_widgets[i].set_unlocked(has_it)
		if has_it:
			unlocked_cnt += 1

	# 2. Refresh Badges tab
	_rebuild_badges_pages()

	# 3. Refresh Stats tab
	_rebuild_stats_pages()

	# Update header badge & count pill for the active tab
	match _active_tab:
		"trinkets":
			_tab_badge_lbl.text = "♥  Trinkets — Halloween Candy Charms  ♥"
			_count_label.text = "Collected: %d / %d Trinkets" % [unlocked_cnt, all_trinkets.size()]
			_inspect_title.text = "✦ Click any hanging trinket to flick its metal chain & inspect it!"
			_inspect_body.text = "Fill a Candy Jar to 100%, carry it to the Left Window, and collect each kid's thank-you trinket!"
			_inspect_action.text = ""
		"badges":
			_tab_badge_lbl.text = "★  Badges — Achievements & Secrets  ★"
			_count_label.text = "Unlocked: %d / %d Badges" % [GameState.unlocked_badges.size(), GameState.BADGE_DEFS.size()]
			_inspect_title.text = "★ Click any badge to inspect its unlock condition!"
			_inspect_body.text = "Complete room milestones across Halloween Candy, the Potion Pantry, and Alice's Bedroom."
			_inspect_action.text = ""
		"stats":
			_tab_badge_lbl.text = "✦  Statistics — Room Progress Ledger  ✦"
			_count_label.text = "Rooms Done: %d / 2" % GameState.completed_rooms.size()
			_inspect_title.text = "✦ Alice's Lifetime Sorting Statistics"
			_inspect_body.text = "Track candies sorted, potions purified, currencies earned, and room completion status!"
			_inspect_action.text = ""


func _rebuild_badges_pages() -> void:
	for c in _badges_left_v.get_children():
		c.queue_free()
	for c in _badges_right_v.get_children():
		c.queue_free()

	var l_hdr := Label.new()
	l_hdr.text = "🎃 Halloween Candy Room Badges"
	CuteUI.apply_display_font(l_hdr, 16, Color(0.76, 0.34, 0.08))
	_badges_left_v.add_child(l_hdr)

	var r_hdr := Label.new()
	r_hdr.text = "🧪 Potion Pantry & Secret Badges"
	CuteUI.apply_display_font(r_hdr, 16, Color(0.42, 0.22, 0.72))
	_badges_right_v.add_child(r_hdr)

	for i in range(GameState.BADGE_DEFS.size()):
		var b: Dictionary = GameState.BADGE_DEFS[i]
		var bid: String = str(b["id"])
		var unlocked := GameState.has_badge(bid)
		var is_secret := bool(b.get("secret", false))

		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 48)
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var bg_c := Color(1.00, 0.96, 0.84) if unlocked else Color(0.93, 0.90, 0.94)
		var bd_c := Color(0.92, 0.66, 0.16) if unlocked else Color(0.76, 0.70, 0.80)
		var csb := StyleBoxFlat.new()
		csb.bg_color = bg_c
		csb.border_color = bd_c
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(12)
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 4
		csb.content_margin_bottom = 4
		card.add_theme_stylebox_override("normal", csb)
		card.add_theme_stylebox_override("hover", csb)
		card.add_theme_stylebox_override("pressed", csb)

		var title_txt := str(b["name"]) if (unlocked or not is_secret) else "??? (Hidden Secret)"
		var icon_txt := str(b["icon"]) if unlocked else ("🔒" if not is_secret else "❓")
		var status_txt := "✓" if unlocked else ""
		card.text = "%s  %s   %s" % [icon_txt, title_txt, status_txt]
		CuteUI.apply_display_font(card, 14, CuteUI.INK_DARK if unlocked else Color(0.52, 0.46, 0.58))

		var b_copy := b.duplicate()
		card.pressed.connect(func():
			SoundManager.play_sfx("jar_clink", 1.15 if unlocked else 0.78, -7.0)
			if unlocked:
				_inspect_title.text = "★ %s %s — UNLOCKED!" % [str(b_copy["icon"]), str(b_copy["name"])]
				_inspect_body.text = str(b_copy["desc"])
				_inspect_action.text = "Category: %s" % str(b_copy["room"])
			elif is_secret:
				_inspect_title.text = "❓ Hidden Secret Badge"
				_inspect_body.text = "Look very closely around Alice's bedroom... maybe somewhere low."
				_inspect_action.text = "Status: Locked"
			else:
				_inspect_title.text = "🔒 %s (Locked)" % str(b_copy["name"])
				_inspect_body.text = str(b_copy["desc"])
				_inspect_action.text = "Category: %s" % str(b_copy["room"])
		)

		if i < 8:
			_badges_left_v.add_child(card)
		else:
			_badges_right_v.add_child(card)


func _make_stat_progress_card(title: String, completed: bool, cur_val: int, max_val: int, bar_col: Color, lines: Array[String]) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.99, 0.97)
	sb.border_color = Color(0.28, 0.76, 0.56) if completed else bar_col
	sb.set_border_width_all(3 if completed else 2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var top_h := HBoxContainer.new()
	v.add_child(top_h)

	var tlbl := Label.new()
	tlbl.text = title
	tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_display_font(tlbl, 16, CuteUI.INK_DARK)
	top_h.add_child(tlbl)

	var stamp := PanelContainer.new()
	var st_col := Color(0.24, 0.76, 0.52) if completed else Color(0.76, 0.62, 0.84)
	stamp.add_theme_stylebox_override("panel", CuteUI.make_pill_box(st_col.lightened(0.75), st_col, 10, 2, 10, 2))
	var slbl := Label.new()
	slbl.text = "★ COMPLETED ★" if completed else "IN PROGRESS"
	CuteUI.apply_display_font(slbl, 11, st_col.darkened(0.32))
	stamp.add_child(slbl)
	top_h.add_child(stamp)

	var pct := clampf(float(cur_val) / float(maxi(1, max_val)), 0.0, 1.0)
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = float(maxi(1, max_val))
	pb.value = float(clampi(cur_val, 0, max_val))
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 18)
	var bg_s := StyleBoxFlat.new()
	bg_s.bg_color = Color(0.90, 0.87, 0.92)
	bg_s.set_corner_radius_all(9)
	var fg_s := StyleBoxFlat.new()
	fg_s.bg_color = bar_col
	fg_s.set_corner_radius_all(9)
	pb.add_theme_stylebox_override("background", bg_s)
	pb.add_theme_stylebox_override("fill", fg_s)
	v.add_child(pb)

	var plbl := Label.new()
	plbl.text = "%d / %d  (%.1f%%)" % [cur_val, max_val, pct * 100.0]
	CuteUI.apply_display_font(plbl, 13, bar_col.darkened(0.28))
	v.add_child(plbl)

	for ln in lines:
		var ll := Label.new()
		ll.text = "• " + ln
		CuteUI.apply_body_font(ll, 13, CuteUI.INK_DARK)
		v.add_child(ll)

	return card


func _rebuild_stats_pages() -> void:
	for c in _stats_left_v.get_children():
		c.queue_free()
	for c in _stats_right_v.get_children():
		c.queue_free()

	# Left Page: Room 1 (Halloween Candy Room) + Currency & Collection Overview
	var hw_done := GameState.is_room_completed("halloween")
	_stats_left_v.add_child(_make_stat_progress_card(
		"🎃 Room 1: Halloween Candy",
		hw_done,
		GameState.halloween_sorted,
		GameState.halloween_total,
		Color(1.0, 0.54, 0.16),
		[
			"Jars Sealed: %d / %d" % [GameState.halloween_sets_completed, CandyCatalog.get_variety_count()],
			"Jars Delivered at Window: %d / %d" % [GameState.delivered_types.size(), CandyCatalog.get_variety_count()],
			"Golden Candy Bars Found: %d / 8" % GameState.golden_candies_found,
			"Helper Rats Recruited: %d / 3" % GameState.hired_rat_indices.size(),
			"Best Sorting Combo: %dx" % GameState.best_combo,
			"Sugar Cubes Balance: %d" % GameState.sugar_coins,
		]
	))

	# Right Page: Room 2 (Potion Pantry) + Overall Alice Profile
	var pot_done := GameState.is_room_completed("potion_pantry")
	_stats_right_v.add_child(_make_stat_progress_card(
		"🧪 Room 2: Potion Pantry",
		pot_done,
		GameState.potions_purified,
		GameState.potions_total,
		Color(0.68, 0.36, 0.96),
		[
			"Giant Vessels Filled: %d / 8" % GameState.vessels_filled_count,
			"Vial Shapes Purified: %d / 5" % GameState.purified_vial_shapes.size(),
			"Total Potion Pours: %d" % GameState.potions_doses_poured,
			"Moon Drops Balance: %d" % GameState.moon_drops,
		]
	))

	_stats_right_v.add_child(_make_stat_progress_card(
		"🖤 Alice's Collection",
		GameState.completed_rooms.size() >= 2,
		GameState.unlocked_badges.size(),
		GameState.BADGE_DEFS.size(),
		Color(1.0, 0.36, 0.68),
		[
			"Trinkets Collected: %d / %d" % [GameState.trinkets_collected.size(), TrinketCatalog.get_all().size()],
			"Outfits Unlocked: %d / %d" % [GameState.unlocked_outfits.size(), GameState.OUTFIT_DEFS.size()],
			"Goth Kitty Puzzle: %s" % ("Framed on Wall ★" if GameState.kitty_puzzle_completed else "On the Rug"),
		]
	))


func _on_trinket_clicked(info: Dictionary) -> void:
	_inspect_title.text = "★ %s — Gift from %s" % [info.get("name", ""), info.get("kid", "")]
	_inspect_body.text = str(info.get("flavor", ""))
	_inspect_action.text = str(info.get("interact_msg", ""))
