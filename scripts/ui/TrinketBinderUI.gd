class_name TrinketBinderUI
extends CanvasLayer

## Cozy Gothic Two-Page Spread Trinket Binder (openable anytime via Tab)!
## - Displays Room 1: Halloween Candy across a Left Page (9 slots) and Right Page (9 slots)
## - Each collected trinket hangs visibly from a brass eyelet via a drawn multi-link METAL CHAIN!
## - Fully INTERACTABLE: hover or click/flick any trinket to swing it with realistic pendulum physics,
##   hear a delicate metallic chain jingle, sparkle, and trigger its unique playful reaction!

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
		custom_minimum_size = Vector2(114, 128)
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
			# Gentle nudge swing when brushing mouse past the hanging trinket!
			_ang_vel += randf_range(-2.6, 2.6)
			if absf(_ang_vel) < 1.2:
				_ang_vel = 1.8
			SoundManager.play_sfx("chain_jingle", randf_range(1.1, 1.35), -11.0)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				if unlocked:
					# Playful flick! Swings vigorously on its metal chain + plays unique pitch!
					var dir := 1.0 if (event.position.x < size.x * 0.5) else -1.0
					_ang_vel = clampf(_ang_vel + dir * 7.8, -11.5, 11.5)
					_glow_t = 1.0
					var p := float(trinket_info.get("pitch", 1.15)) + randf_range(-0.06, 0.06)
					SoundManager.play_sfx("chain_jingle", p, -3.5)
					SoundManager.play_sfx("jar_clink", p, -8.5)
					trinket_interacted.emit(trinket_info)
					accept_event()

	func _process(delta: float) -> void:
		# Damped pendulum physics!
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
		var chain_len := 36.0
		var bob := pivot + Vector2(sin(_angle), cos(_angle)) * chain_len

		# Recessed dark parchment pocket shadow behind hanging trinket
		draw_rect(Rect2(6, 4, size.x - 12, size.y - 8), Color(0.16, 0.11, 0.20, 0.55), true)
		var border_col := Color(1.0, 0.84, 0.34, 0.85) if (_hovered and unlocked) else Color(0.45, 0.34, 0.52, 0.5)
		draw_rect(Rect2(6, 4, size.x - 12, size.y - 8), border_col, false, 2.0)

		# Brass Mounting Grommet / Eyelet at top of slot
		draw_circle(pivot, 5.5, Color(0.86, 0.68, 0.28))
		draw_circle(pivot, 2.5, Color(0.18, 0.12, 0.22))

		# Segmented Metal Chain Links from pivot down to trinket!
		var links := 5
		for i in range(links):
			var t0 := float(i) / float(links)
			var t1 := float(i + 1) / float(links)
			var p0 := pivot.lerp(bob, t0)
			var p1 := pivot.lerp(bob, t1)
			var mid := (p0 + p1) * 0.5
			var link_col := Color(0.76, 0.78, 0.86) if (i % 2 == 0) else Color(0.55, 0.58, 0.68)
			draw_line(p0, p1, link_col, 3.0 if (i % 2 == 0) else 2.0)
			draw_circle(mid, 2.4, link_col)

		# Draw the hanging Trinket (or mysterious locked silhouette!)
		var icon_sz := Vector2(54, 54)
		var icon_center := bob + Vector2(sin(_angle), cos(_angle)) * 22.0

		if unlocked and _glow_t > 0.01:
			var acc: Color = trinket_info.get("color", Color(1.0, 0.86, 0.3))
			draw_circle(icon_center, 30.0 + _glow_t * 8.0, Color(acc.r, acc.g, acc.b, _glow_t * 0.42))
			# Cute tiny orbiting sparkle pixels!
			for s_i in range(4):
				var sa := _sparkle_phase + float(s_i) * PI * 0.5
				var sp := icon_center + Vector2(cos(sa), sin(sa)) * (26.0 + (1.0 - _glow_t) * 14.0)
				draw_rect(Rect2(sp - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.96, 0.55, _glow_t))

		if icon_tex:
			draw_set_transform(icon_center, -_angle, Vector2.ONE)
			var tint := Color.WHITE if unlocked else Color(0.08, 0.05, 0.12, 0.52)
			draw_texture_rect(icon_tex, Rect2(-icon_sz * 0.5, icon_sz), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Tiny label along bottom of slot
		var font := ThemeDB.fallback_font
		var lbl := str(trinket_info.get("name", "???")) if unlocked else "???"
		if lbl.length() > 15:
			lbl = lbl.substr(0, 14) + "…"
		var col := Color(1.0, 0.95, 0.80) if unlocked else Color(0.55, 0.48, 0.62)
		draw_string(font, Vector2(8, size.y - 12), lbl, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 11, col)


var _widgets: Array[HangingTrinketWidget] = []
var _count_label: Label
var _inspect_title: Label
var _inspect_body: Label
var _inspect_action: Label


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	GameState.trinkets_changed.connect(refresh)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.08, 0.78)
	root.add_child(dim)

	# Outer Leather-Bound Gothic Binder Cover!
	var cover := PanelContainer.new()
	cover.anchor_left = 0.5
	cover.anchor_right = 0.5
	cover.anchor_top = 0.5
	cover.anchor_bottom = 0.5
	cover.offset_left = -480
	cover.offset_right = 480
	cover.offset_top = -315
	cover.offset_bottom = 315
	var cover_sb := StyleBoxFlat.new()
	cover_sb.bg_color = Color(0.20, 0.10, 0.16, 0.98)
	cover_sb.border_color = Color(0.84, 0.64, 0.24)
	cover_sb.set_border_width_all(5)
	cover_sb.set_corner_radius_all(18)
	cover_sb.set_content_margin_all(16)
	cover.add_theme_stylebox_override("panel", cover_sb)
	root.add_child(cover)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 10)
	cover.add_child(outer_v)

	# Header bar
	var header := HBoxContainer.new()
	outer_v.add_child(header)

	var tab_badge := Label.new()
	tab_badge.text = "  ★ SPREAD 1: HALLOWEEN CANDY TRINKETS ★"
	tab_badge.add_theme_font_size_override("font_size", 22)
	tab_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	tab_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(tab_badge)

	_count_label = Label.new()
	_count_label.text = "Collected: 0 / 18"
	_count_label.add_theme_font_size_override("font_size", 18)
	_count_label.add_theme_color_override("font_color", Color(0.86, 0.78, 1.0))
	header.add_child(_count_label)

	# Two-Page Open Spread (Left Page | Metallic Ring Spine | Right Page)
	var spread := HBoxContainer.new()
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 0)
	outer_v.add_child(spread)

	var page_sb := StyleBoxFlat.new()
	page_sb.bg_color = Color(0.24, 0.18, 0.28, 0.96)
	page_sb.border_color = Color(0.56, 0.42, 0.62)
	page_sb.set_border_width_all(2)
	page_sb.set_corner_radius_all(8)
	page_sb.set_content_margin_all(12)

	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(left_page)

	var left_grid := GridContainer.new()
	left_grid.columns = 3
	left_grid.add_theme_constant_override("h_separation", 12)
	left_grid.add_theme_constant_override("v_separation", 8)
	left_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_page.add_child(left_grid)

	# Metallic 3-Ring Binder Spine down the middle!
	var spine := PanelContainer.new()
	spine.custom_minimum_size = Vector2(36, 0)
	var spine_sb := StyleBoxFlat.new()
	spine_sb.bg_color = Color(0.11, 0.06, 0.14)
	spine.add_theme_stylebox_override("panel", spine_sb)
	spread.add_child(spine)

	var rings_v := VBoxContainer.new()
	rings_v.alignment = BoxContainer.ALIGNMENT_CENTER
	rings_v.add_theme_constant_override("separation", 72)
	spine.add_child(rings_v)
	for _r in range(4):
		var ring := ColorRect.new()
		ring.custom_minimum_size = Vector2(28, 12)
		ring.color = Color(0.82, 0.80, 0.88)
		rings_v.add_child(ring)

	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(right_page)

	var right_grid := GridContainer.new()
	right_grid.columns = 3
	right_grid.add_theme_constant_override("h_separation", 12)
	right_grid.add_theme_constant_override("v_separation", 8)
	right_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_page.add_child(right_grid)

	# Populate 9 trinkets on Left Page + 9 trinkets on Right Page!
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

	# Bottom Inspection & Interactive Reaction Strip!
	var foot_panel := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.14, 0.08, 0.20, 0.95)
	fsb.border_color = Color(0.86, 0.62, 0.24, 0.8)
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(10)
	fsb.set_content_margin_all(10)
	foot_panel.add_theme_stylebox_override("panel", fsb)
	outer_v.add_child(foot_panel)

	var foot_h := HBoxContainer.new()
	foot_h.add_theme_constant_override("separation", 14)
	foot_panel.add_child(foot_h)

	var text_v := VBoxContainer.new()
	text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_h.add_child(text_v)

	_inspect_title = Label.new()
	_inspect_title.text = "Click any hanging trinket to flick its metal chain & inspect it!"
	_inspect_title.add_theme_font_size_override("font_size", 16)
	_inspect_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	text_v.add_child(_inspect_title)

	_inspect_body = Label.new()
	_inspect_body.text = "Fill a Candy Jar to 100%, carry the sealed jar to the Left Window, and collect each kid's thank-you trinket!"
	_inspect_body.add_theme_font_size_override("font_size", 13)
	_inspect_body.add_theme_color_override("font_color", Color(0.88, 0.84, 0.95))
	text_v.add_child(_inspect_body)

	_inspect_action = Label.new()
	_inspect_action.text = ""
	_inspect_action.add_theme_font_size_override("font_size", 14)
	_inspect_action.add_theme_color_override("font_color", Color(0.58, 1.0, 0.72))
	text_v.add_child(_inspect_action)

	var close_btn := Button.new()
	close_btn.text = "Close Binder  [Tab / Esc]"
	close_btn.custom_minimum_size = Vector2(200, 44)
	close_btn.pressed.connect(close_binder)
	foot_h.add_child(close_btn)


func open_binder() -> void:
	refresh()
	visible = true
	SoundManager.play_sfx("chain_jingle", 1.0, -5.0)


func close_binder() -> void:
	visible = false
	binder_closed.emit()


func refresh() -> void:
	var unlocked_cnt := 0
	var all_trinkets := TrinketCatalog.get_all()
	for i in range(mini(_widgets.size(), all_trinkets.size())):
		var has_it := GameState.has_trinket(str(all_trinkets[i]["id"]))
		_widgets[i].set_unlocked(has_it)
		if has_it:
			unlocked_cnt += 1
	if _count_label:
		_count_label.text = "Collected: %d / %d Trinkets" % [unlocked_cnt, all_trinkets.size()]


func _on_trinket_clicked(info: Dictionary) -> void:
	_inspect_title.text = "★ %s — Gift from %s" % [info.get("name", ""), info.get("kid", "")]
	_inspect_body.text = str(info.get("flavor", ""))
	_inspect_action.text = str(info.get("interact_msg", ""))
