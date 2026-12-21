class_name TrinketBinderUI
extends CanvasLayer

## Alice's two-page collection binder. The HUD owns the Tab shortcut.
signal binder_closed()


class HangingTrinketWidget extends Control:
	signal trinket_interacted(info: Dictionary)

	var trinket_info: Dictionary = {}
	var selected := false
	var slot := 0
	signal hint_requested(candy: String)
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
		custom_minimum_size = Vector2(145,138)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var ipath := TrinketCatalog.get_icon_path(str(info.get("id", "")))
		if ResourceLoader.exists(ipath):
			icon_tex = load(ipath)

		mouse_entered.connect(_on_hover)
		mouse_exited.connect(func(): _hovered = false; queue_redraw())

	func set_unlocked(is_unlocked: bool) -> void:
		unlocked = is_unlocked
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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
				if not unlocked:
					hint_requested.emit(candy_name)
					accept_event()
				else:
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
			_angle = clampf(_angle + _ang_vel * delta, -.49, .49)
			if absf(_angle) < 0.002 and absf(_ang_vel) < 0.008:
				_angle = 0.0
				_ang_vel = 0.0
			_glow_t = maxf(0.0, _glow_t - delta * 1.4)
			_sparkle_phase += delta * 10.0
			queue_redraw()

	func _draw() -> void:
		var focus := _hovered or selected
		var color := Color("f6c67c") if focus else Color("946158")
		var bg := Color("542845") if focus else Color("342137" if unlocked else "382938")
		draw_style_box(BinderArt.box(bg,color,11,2 if focus else 1),Rect2(Vector2.ZERO,size))
		var line := Color("9e6c59" if unlocked else "644658")
		draw_style_box(BinderArt.box(Color.TRANSPARENT,line,8),Rect2(4,4,size.x-8,size.y-8))
		var font := CuteUI.get_body_font()
		draw_string(font,Vector2(10,19),"%02d" % (slot+1),HORIZONTAL_ALIGNMENT_LEFT,26,11,Color("e2ba8f"))
		var pivot := Vector2(size.x*.5,9.)
		draw_circle(pivot,5.,BinderArt.GOLD)
		draw_circle(pivot,2.5,BinderArt.INK)
		var down := Vector2(sin(_angle),cos(_angle))
		var center := pivot+down*51.
		for i in 4:
			var pt := pivot+down*(i*4.+3.)
			draw_arc(pt,2.64,0,TAU,12,BinderArt.GOLD if i%2 else BinderArt.VELLUM,1.3,true)
		var r := 42. if focus else 40.
		if unlocked:
			draw_circle(center,42,Color("16101c5e"))
		if icon_tex:
			draw_set_transform(center+Vector2(1,2),-_angle,Vector2.ONE)
			var rect := Rect2(-r,-r,r*2,r*2)
			draw_texture_rect(icon_tex,rect,false,Color("130c1c"))
			draw_set_transform(center,-_angle,Vector2.ONE)
			draw_texture_rect(icon_tex,rect,false,Color.WHITE if unlocked else Color("100916"))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if unlocked and _glow_t>0:
			for j in 5:
				var star := center+Vector2.RIGHT.rotated(_sparkle_phase*.34+j*TAU/5.)*(38.+(1.-_glow_t)*14.)
				BinderArt.star(self,star,_glow_t*7.,BinderArt.VELLUM)
		if not unlocked:
			draw_string(font,center+Vector2(-9,6),"?",HORIZONTAL_ALIGNMENT_CENTER,18,18,BinderArt.GOLD)
		var title := str(trinket_info.name) if unlocked else ("Locked" if not focus else candy_name)
		var fs := 13
		while fs>9 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>size.x-10:
			fs-=1
		draw_line(Vector2(16,size.y-28),Vector2(size.x-16,size.y-28),line,1.)
		draw_string(font,Vector2(4,size.y-10),title,HORIZONTAL_ALIGNMENT_CENTER,size.x-8,fs,BinderArt.VELLUM if unlocked else Color("cdabac"))
		if selected:
			BinderArt.star(self,Vector2(size.x-15,15),7.,BinderArt.GOLD)


var _active_tab: String = "trinkets" # "trinkets", "badges", "stats"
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
	{"id":"trinkets","label":"Trinkets","bg":Color("9c385b")},
	{"id":"badges","label":"Badges","bg":Color("995330")},
	{"id":"stats","label":"Stats","bg":Color("16615c")}
]
var _preview: SubViewport
var _selected_charm: Node3D
var _turn := 0.0
var _portrait: TextureRect


func _ready() -> void:
	visibility_changed.connect(func():
		if not visible and is_instance_valid(_binder_photo_overlay):
			_binder_photo_overlay.queue_free()
			_binder_photo_overlay = null
			SoundManager.fade_in_music()
	)
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	GameState.trinkets_changed.connect(refresh)
	GameState.badges_changed.connect(refresh)


func _label(parent: Control, rect: Rect2, fs: int, color: Color, title := false) -> Label:
	var label := Label.new()
	if title:
		CuteUI.apply_display_font(label,fs,color)
	else:
		CuteUI.apply_body_font(label,fs,color)
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _build_ui() -> void:
	var root := ColorRect.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.color = Color("12091dc4")
	add_child(root)
	var frame := Control.new()
	root.add_child(frame)
	frame.anchor_left = .5
	frame.anchor_top = .5
	frame.position = root.size*.5-Vector2(565,331)
	frame.size = Vector2(1130,662)
	for i in TAB_DEFS.size():
		var td: Dictionary = TAB_DEFS[i]
		var id: String = td.id
		var button := Button.new()
		button.name = "BinderTab_"+id
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.size = Vector2(117,102)
		frame.add_child(button)
		button.pressed.connect(func(): _select_tab(id))
		_tab_buttons[id] = button
		var mark := BinderArt.TabMark.new()
		mark.index = i
		mark.position = Vector2(47,15)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(mark)
		var caption := _label(button,Rect2(20,60,94,26),15,BinderArt.VELLUM)
		caption.text = td.label
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cover := BinderArt.new()
	cover.size = Vector2(1032,662)
	frame.add_child(cover)
	_tab_badge_lbl = _label(cover,Rect2(88,15,662,54),26,BinderArt.VELLUM,true)
	_count_label = _label(cover,Rect2(738,20,252,44),17,BinderArt.GOLD)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_trinkets_spread = _build_trinkets_spread()
	_badges_spread = _build_badges_spread()
	_stats_spread = _build_stats_spread()
	for sp in [_trinkets_spread,_badges_spread,_stats_spread]:
		sp.position = Vector2(26,76)
		sp.size = Vector2(980,448)
		cover.add_child(sp)

	_preview = SubViewport.new()
	_preview.size = Vector2i(160,160)
	_preview.transparent_bg = true
	_preview.own_world_3d = true
	_preview.msaa_3d = Viewport.MSAA_2X
	_preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	cover.add_child(_preview)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.08
	cam.position.z = 2.
	_preview.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-19,-22,0)
	light.light_energy = 1.47
	_preview.add_child(light)
	var portrait := TextureRect.new()
	_portrait = portrait
	portrait.name = "CharmPortrait"
	portrait.texture = _preview.get_texture()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(55,551)
	portrait.size = Vector2(84,84)
	cover.add_child(portrait)
	_inspect_title = _label(cover,Rect2(152,551,660,29),16,BinderArt.GOLD,true)
	_inspect_body = _label(cover,Rect2(152,579,666,35),14,Color("ffede0"))
	_inspect_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_action = _label(cover,Rect2(152,612,660,21),13,Color("eeacc4"))
	var close := Button.new()
	close.position = Vector2(834,570)
	close.size = Vector2(138,44)
	close.text = "Close   [Tab]"
	close.add_theme_font_override("font",CuteUI.get_body_font())
	close.add_theme_font_size_override("font_size",16)
	close.add_theme_color_override("font_color",BinderArt.VELLUM)
	close.add_theme_stylebox_override("normal",BinderArt.box(Color("67304b"),Color("bc8060"),10,2))
	close.add_theme_stylebox_override("hover",BinderArt.box(Color("913a5a"),BinderArt.GOLD,10,2))
	close.pressed.connect(close_binder)
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cover.add_child(close)
	_select_tab("trinkets")


func _make_binder_spine() -> Control:
	var spine := BinderArt.Spine.new()
	spine.custom_minimum_size.x = 34
	spine.z_index = 1
	return spine


func _select_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_trinkets_spread.visible = tab_id=="trinkets"
	_badges_spread.visible = tab_id=="badges"
	_stats_spread.visible = tab_id=="stats"
	for i in TAB_DEFS.size():
		var td: Dictionary = TAB_DEFS[i]
		var btn: Button = _tab_buttons[td.id]
		var active: bool = td.id==tab_id
		btn.position = Vector2(1015 if active else 1006,90+i*122)
		var color: Color = td.bg
		var style := BinderArt.box(color if active else color.darkened(.32),BinderArt.GOLD if active else BinderArt.BRASS,12,2)
		btn.add_theme_stylebox_override("normal",style)
		btn.add_theme_stylebox_override("pressed",style)
		btn.add_theme_stylebox_override("hover",BinderArt.box(color.lightened(.09),BinderArt.GOLD,12,2))
	if visible:
		SoundManager.play_sfx("paper_rustle",randf_range(.96,1.08),-5.)
	refresh()


func _preview_charm(id: String) -> void:
	if _selected_charm:
		_selected_charm.queue_free()
		_selected_charm = null
	for w in _widgets:
		w.selected = w.trinket_info.id==id
		w.queue_redraw()
	_portrait.visible = not id.is_empty()
	for label in [_inspect_title,_inspect_body,_inspect_action]:
		label.position.x = 152 if _portrait.visible else 68
		label.size.x = 666 if _portrait.visible else 742
	if not id.is_empty():
		_selected_charm = Curios.piece(id,2)
		_preview.add_child(_selected_charm)
		_turn = 0.


func _process(delta: float) -> void:
	if visible and _selected_charm:
		_turn += delta*2.43
		_selected_charm.rotation = Vector3(.07,.56*sin(_turn),.11*cos(_turn))


func _locked(candy: String) -> void:
	_preview_charm("")
	_inspect_title.text = "An empty hook"
	_inspect_body.text = "Deliver a full jar of %s to the window." % candy
	_inspect_action.text = "Pick up the gift the visitor leaves on the sill."


func _build_trinkets_spread() -> Control:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	var page_sb := BinderArt.box(Color("6a3949"),BinderArt.BRASS,10,2,10)

	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(left_page)

	var left_grid := GridContainer.new()
	left_grid.columns = 3
	left_grid.add_theme_constant_override("h_separation", 6)
	left_grid.add_theme_constant_override("v_separation", 6)
	left_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_page.add_child(left_grid)

	spread.add_child(_make_binder_spine())

	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(right_page)

	var right_grid := GridContainer.new()
	right_grid.columns = 3
	right_grid.add_theme_constant_override("h_separation", 6)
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
		w.slot = i
		w.hint_requested.connect(_locked)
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
	var page_sb := BinderArt.box(Color("f7dfbe"),BinderArt.BRASS,10,2,10)

	var left_page := PanelContainer.new()
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(left_page)
	_badges_left_v = VBoxContainer.new()
	_badges_left_v.add_theme_constant_override("separation", 5)
	left_page.add_child(_badges_left_v)

	spread.add_child(_make_binder_spine())

	var right_page := PanelContainer.new()
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", page_sb)
	spread.add_child(right_page)
	_badges_right_v = VBoxContainer.new()
	_badges_right_v.add_theme_constant_override("separation", 5)
	right_page.add_child(_badges_right_v)

	return spread


func _build_stats_spread() -> Control:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	var page_sb := BinderArt.box(Color("f7dfbe"),BinderArt.BRASS,10,2,10)

	var pages: Array[VBoxContainer] = []
	for i in 2:
		if i: spread.add_child(_make_binder_spine())
		var page := PanelContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_stylebox_override("panel",page_sb)
		spread.add_child(page)
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation",9)
		scroll.add_child(list)
		pages.append(list)
	_stats_left_v = pages[0]
	_stats_right_v = pages[1]
	return spread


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
	var found := 0
	for w in _widgets:
		w.set_unlocked(GameState.has_trinket(w.trinket_info.id))
		if w.unlocked:
			found+=1
	_preview_charm("")
	_inspect_action.text = ""
	match _active_tab:
		"trinkets":
			_tab_badge_lbl.text = "Alice's Keepsakes"
			_count_label.text = "%02d / %02d   COLLECTED" % [found,_widgets.size()]
			_inspect_title.text = "Gifts from the window"
			_inspect_body.text = "Flick a charm to hear it jingle. Select an empty hook for a clue."
			for w in _widgets:
				if w.unlocked:
					_preview_charm(w.trinket_info.id)
					break
		"badges":
			_rebuild_badges_pages()
			_tab_badge_lbl.text = "Badges & Secrets"
			_count_label.text = "%02d / %02d   EARNED" % [GameState.unlocked_badges.size(),GameState.BADGE_DEFS.size()]
			_inspect_title.text = "Achievement pins"
			_inspect_body.text = "Select a badge to see how to earn it."
		"stats":
			_rebuild_stats_pages()
			_tab_badge_lbl.text = "Sorting Ledger"
			_count_label.text = "%d / 3   ROOMS COMPLETE" % GameState.completed_rooms.size()
			_inspect_title.text = "Alice's records"
			_inspect_body.text = "Room progress, collections and photographs."


var _binder_photo_overlay: Control = null


func _rebuild_badges_pages() -> void:
	_clear_container(_badges_left_v)
	_clear_container(_badges_right_v)

	var l_hdr := Label.new()
	l_hdr.text = "Halloween Candy"
	CuteUI.apply_display_font(l_hdr, 15, Color(0.76, 0.34, 0.08))
	_badges_left_v.add_child(l_hdr)

	var r_hdr := Label.new()
	r_hdr.text = "Potions, bedroom & secrets"
	CuteUI.apply_display_font(r_hdr, 15, Color(0.42, 0.22, 0.72))
	_badges_right_v.add_child(r_hdr)

	for i in range(GameState.BADGE_DEFS.size()):
		var b: Dictionary = GameState.BADGE_DEFS[i]
		var bid: String = str(b["id"])
		var unlocked := GameState.has_badge(bid)
		var is_secret := bool(b.get("secret", false))

		var card := Button.new()
		card.name = "BadgeCard_%s" % bid
		card.custom_minimum_size = Vector2(0, 43)
		card.text = ""
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var bg_c := Color("ffefbf") if unlocked else Color("edcfaa")
		var bd_c := Color("bc702a") if unlocked else Color("d3a480")
		if unlocked and is_secret:
			bg_c = Color(0.18, 0.12, 0.22)
			bd_c = Color(0.74, 0.20, 0.34)
		var csb := StyleBoxFlat.new()
		csb.bg_color = bg_c
		csb.border_color = bd_c
		csb.set_border_width_all(2)
		csb.set_corner_radius_all(12)
		csb.content_margin_left = 8
		csb.content_margin_right = 10
		csb.content_margin_top = 3
		csb.content_margin_bottom = 3
		card.add_theme_stylebox_override("normal", csb)
		var hsb := csb.duplicate() as StyleBoxFlat
		hsb.border_color = CuteUI.PINK_BORDER if not is_secret else Color(0.92, 0.32, 0.44)
		card.add_theme_stylebox_override("hover", hsb)
		card.add_theme_stylebox_override("pressed", hsb)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -10
		row.offset_top = 3
		row.offset_bottom = -3
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		# Custom cutesy enamel-pin badge graphic!
		var badge_tex_path := "res://assets/textures/ui/badges/badge_%s.png" % bid
		var icon_rect := TextureRect.new()
		icon_rect.name = "BadgeGraphic_%s" % bid
		icon_rect.custom_minimum_size = Vector2(35,35)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(badge_tex_path):
			icon_rect.texture = load(badge_tex_path)
		if unlocked:
			icon_rect.modulate = Color.WHITE
		elif is_secret:
			icon_rect.modulate = Color(0.14, 0.10, 0.18, 0.55)
		else:
			icon_rect.modulate = Color("816671c7")
		row.add_child(icon_rect)

		var title_txt := str(b["name"]) if (unlocked or not is_secret) else "???"
		var name_lbl := Label.new()
		name_lbl.text = title_txt
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_col := (Color(0.96, 0.88, 0.92) if is_secret else CuteUI.INK_DARK) if unlocked else Color("654253")
		CuteUI.apply_display_font(name_lbl, 14, name_col)
		row.add_child(name_lbl)

		var status_lbl := Label.new()
		status_lbl.text = "Earned" if unlocked else ("?" if is_secret else "Locked")
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		CuteUI.apply_body_font(status_lbl, 12, Color("9a561a") if unlocked else Color("714852"))
		row.add_child(status_lbl)

		var b_copy := b.duplicate()
		card.pressed.connect(func():
			SoundManager.play_sfx("jar_clink", 1.15 if unlocked else 0.78, -7.0)
			if unlocked:
				_inspect_title.text = "★ %s — UNLOCKED!" % str(b_copy["name"])
				_inspect_body.text = str(b_copy["desc"])
				_inspect_action.text = "Category: %s" % str(b_copy["room"])
			elif is_secret:
				_inspect_title.text = "???"
				_inspect_body.text = "Locked secret."
				_inspect_action.text = ""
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
	sb.bg_color = Color("fff4df")
	sb.border_color = Color("36836c") if completed else Color("c99160")
	sb.set_border_width_all(3 if completed else 2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)

	var top_h := HBoxContainer.new()
	v.add_child(top_h)

	var tlbl := Label.new()
	tlbl.text = title
	tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_display_font(tlbl, 15, CuteUI.INK_DARK)
	top_h.add_child(tlbl)

	var stamp := PanelContainer.new()
	var st_col := Color(0.24, 0.76, 0.52) if completed else Color("986b7a")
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
	pb.custom_minimum_size = Vector2(0, 15)
	var bg_s := StyleBoxFlat.new()
	bg_s.bg_color = Color("ead6ba")
	bg_s.set_corner_radius_all(8)
	var fg_s := StyleBoxFlat.new()
	fg_s.bg_color = bar_col
	fg_s.set_corner_radius_all(8)
	pb.add_theme_stylebox_override("background", bg_s)
	pb.add_theme_stylebox_override("fill", fg_s)
	v.add_child(pb)

	var plbl := Label.new()
	plbl.text = "%d / %d  (%.1f%%)" % [cur_val, max_val, pct * 100.0]
	CuteUI.apply_display_font(plbl, 12, bar_col.darkened(0.28))
	v.add_child(plbl)

	for ln in lines:
		var ll := Label.new()
		ll.text = "• " + ln
		CuteUI.apply_body_font(ll, 12, CuteUI.INK_DARK)
		v.add_child(ll)

	return card


func _make_mystery_stats_card() -> PanelContainer:
	## Memories: the real things hidden in Alice's rooms. Found ones open on click; the rest show
	## which room still hides one. Finding them all is what brings Mom's call.
	var found := GameState.memories_found_count()
	var total := GameState.memories_total()
	var unlocked := found > 0

	var card := PanelContainer.new()
	card.name = "MysteryStatsCard"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.14) if unlocked else Color("472839")
	sb.border_color = Color(0.68, 0.16, 0.28) if unlocked else Color("c69161")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 5
	sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "Memories  %d / %d" % [found, total] if unlocked else "Sealed memories"
	if not unlocked:
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_display_font(hdr, 14 if unlocked else 16, Color(0.95, 0.56, 0.64) if unlocked else BinderArt.VELLUM)
	v.add_child(hdr)
	if not unlocked:
		return card

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	v.add_child(row)
	var hidden_rooms: Array[String] = []
	for mid in GameState.MEMORY_DEFS:
		var mdef: Dictionary = GameState.MEMORY_DEFS[mid]
		if GameState.has_discovered_photo(mid):
			var b := Button.new()
			b.custom_minimum_size = Vector2(38, 46)
			b.focus_mode = Control.FOCUS_NONE
			b.tooltip_text = str(mdef.get("title", ""))
			var bs := StyleBoxFlat.new()
			bs.bg_color = Color("f5ecd9")
			bs.set_corner_radius_all(3)
			bs.content_margin_left = 3
			bs.content_margin_right = 3
			bs.content_margin_top = 3
			bs.content_margin_bottom = 7
			b.add_theme_stylebox_override("normal", bs)
			var hv := bs.duplicate() as StyleBoxFlat
			hv.bg_color = Color("ffd2c0")
			b.add_theme_stylebox_override("hover", hv)
			b.add_theme_stylebox_override("pressed", hv)
			var thumb := TextureRect.new()
			thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
			thumb.offset_left = 3
			thumb.offset_top = 3
			thumb.offset_right = -3
			thumb.offset_bottom = -7
			thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tpath: String = str(mdef.get("texture", ""))
			if ResourceLoader.exists(tpath):
				thumb.texture = load(tpath)
			b.add_child(thumb)
			var mcopy := mdef.duplicate()
			b.pressed.connect(func(): _open_binder_photo_viewer(mcopy))
			row.add_child(b)
		else:
			hidden_rooms.append(str(mdef.get("room", "?")))
			var slot := Label.new()
			slot.text = "?"
			slot.custom_minimum_size = Vector2(38, 46)
			slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.tooltip_text = str(mdef.get("room", ""))
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			var ss := StyleBoxFlat.new()
			ss.bg_color = Color(1, 1, 1, 0.06)
			ss.border_color = Color(0.68, 0.16, 0.28, 0.6)
			ss.set_border_width_all(1)
			ss.set_corner_radius_all(3)
			slot.add_theme_stylebox_override("normal", ss)
			CuteUI.apply_display_font(slot, 16, Color(0.7, 0.5, 0.6))
			row.add_child(slot)

	var foot := Label.new()
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if hidden_rooms.is_empty():
		foot.text = "Mom called." if GameState.story_flag("helen_called") else "Seven memories. I know that handwriting now."
	else:
		foot.text = "Still hidden in: " + ", ".join(hidden_rooms)
	CuteUI.apply_body_font(foot, 10, Color(0.76, 0.68, 0.78))
	v.add_child(foot)
	return card


func _open_binder_photo_viewer(pdef: Dictionary) -> void:
	if _binder_photo_overlay != null and is_instance_valid(_binder_photo_overlay):
		_binder_photo_overlay.queue_free()
	SoundManager.abrupt_stop_music()
	SoundManager.play_sfx("paper_rustle", 0.72, -6.0)

	_binder_photo_overlay = ColorRect.new()
	_binder_photo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	(_binder_photo_overlay as ColorRect).color = Color(0.02, 0.01, 0.04, 0.92)
	add_child(_binder_photo_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_binder_photo_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	center.add_child(vbox)

	var tr := TextureRect.new()
	var tpath := str(pdef.get("texture", ""))
	if ResourceLoader.exists(tpath):
		tr.texture = load(tpath)
	tr.custom_minimum_size = Vector2(340, 440)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(tr)

	var cap := Label.new()
	cap.text = str(pdef.get("caption", "..."))
	cap.custom_minimum_size.x = 540
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(cap, 14, Color(0.84, 0.78, 0.86))
	vbox.add_child(cap)

	var close_btn := Button.new()
	close_btn.text = "Turn the Photo Over" if pdef.has("enclosure") else "Put It Away"
	close_btn.custom_minimum_size = Vector2(190, 40)
	CuteUI.style_jelly_button(close_btn, Color("ffd2c0"), Color(0.62, 0.28, 0.44), 13, false, 14)
	close_btn.pressed.connect(func():
		if pdef.has("enclosure"):
			_open_binder_photo_viewer(pdef["enclosure"])
			return
		if _binder_photo_overlay != null and is_instance_valid(_binder_photo_overlay):
			_binder_photo_overlay.queue_free()
			_binder_photo_overlay = null
		SoundManager.fade_in_music(2.6)
	)
	var bc := CenterContainer.new()
	bc.add_child(close_btn)
	vbox.add_child(bc)


func _clear_container(box: Container) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _rebuild_stats_pages() -> void:
	_clear_container(_stats_left_v)
	_clear_container(_stats_right_v)

	# Track each playable room with the same counters as its HUD.
	var hw_done := GameState.is_room_completed("halloween")
	_stats_left_v.add_child(_make_stat_progress_card(
		"Halloween Candy",
		hw_done,
		GameState.halloween_sorted,
		GameState.halloween_total,
		Color(1.0, 0.54, 0.16),
		[
			"Jars Sealed: %d / %d" % [GameState.halloween_sets_completed, CandyCatalog.get_variety_count()],
			"Jars Delivered at Window: %d / %d" % [GameState.delivered_types.size(), CandyCatalog.get_variety_count()],
			"Golden Candy Bars Found: %d / 8" % GameState.golden_candies_found,
			"Helper Rats Recruited: %d / 3" % GameState.hired_rat_indices.size(),
			"Sugar Cubes Balance: %d" % GameState.sugar_coins,
		]
	))


	var pot_done := GameState.is_room_completed("potion_pantry")
	_stats_right_v.add_child(_make_stat_progress_card(
		"Potion Pantry",
		pot_done,
		GameState.potions_purified,
		GameState.potions_total,
		Color(0.68, 0.36, 0.96),
		[
			"Giant Vessels Filled: %d / 8" % GameState.vessels_filled_count,
			"Vial Shapes Purified: %d / 5" % GameState.purified_vial_shapes.size(),
			"Total Potion Pours: %d" % GameState.potions_doses_poured,
			"Crystals: %d" % GameState.potion_crystals,
			"Moon Drops: %d" % GameState.moon_drops,
		]
	))

	_stats_left_v.add_child(_make_stat_progress_card(
		"Mermaid Aquarium",
		GameState.is_room_completed("aquarium_gallery"),
		GameState.aquarium_sorted,
		GameState.aquarium_total,
		Color("16877e"),
		["Doubloons: %d" % GameState.aquarium_doubloons, "Basket capacity: %d" % GameState.get_aquarium_basket_cap()]
	))
	_stats_right_v.add_child(_make_stat_progress_card(
		"Alice's Collection",
		GameState.unlocked_badges.size() >= GameState.BADGE_DEFS.size(),
		GameState.unlocked_badges.size(),
		GameState.BADGE_DEFS.size(),
		Color(1.0, 0.36, 0.68),
		[
			"Trinkets Collected: %d / %d" % [GameState.trinkets_collected.size(), TrinketCatalog.get_all().size()],
			"Outfits Unlocked: %d / %d" % [GameState.unlocked_outfits.size(), GameState.OUTFIT_DEFS.size()],
			"Goth Kitty Puzzle: %s" % ("Framed on Wall ★" if GameState.kitty_puzzle_completed else "On the Rug"),
		]
	))


	_stats_right_v.add_child(_make_stat_progress_card(
		"Cozy Bookshop",
		GameState.is_room_completed("cozy_bookshop"),
		GameState.book_sorted,
		GameState.book_total,
		Color("3eb87a"),
		[
			"Flying Tomes Caught: %d" % GameState.book_flying_caught,
			"Bookmarks: %d" % GameState.book_bookmarks,
			"Owlet Assistants: %d / 3" % GameState.get_book_owl_count(),
		]
	))

	_stats_right_v.add_child(_make_stat_progress_card(
		"Arcade Prize Vault",
		GameState.is_room_completed("arcade_vault"),
		GameState.prize_sorted,
		GameState.prize_total,
		Color("4fc3e6"),
		[
			"Tickets: %d" % GameState.prize_tickets,
			"Bundle size: up to %d" % GameState.get_prize_bundle_size(),
		]
	))

	_stats_left_v.add_child(_make_mystery_stats_card())


func _on_trinket_clicked(info: Dictionary) -> void:
	_preview_charm(info.id)
	_inspect_title.text = "★ %s — Gift from %s" % [info.get("name", ""), info.get("kid", "")]
	_inspect_body.text = str(info.get("flavor", ""))
	_inspect_action.text = str(info.get("interact_msg", ""))
