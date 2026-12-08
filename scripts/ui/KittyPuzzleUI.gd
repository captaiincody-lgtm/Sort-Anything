class_name KittyPuzzleUI
extends CanvasLayer

## Interactive 3x3 Goth Hello Kitty Floor Jigsaw Puzzle!
## Played while Alice lies comfortably on her tummy on the hot-pink checkered rug.
## Click a scattered puzzle piece to pick it up, then click its matching slot on the 3x3 board!
## Completing all 9 pieces frames and hangs the artwork permanently on Alice's bedroom wall!

signal puzzle_closed()
signal puzzle_completed()

const GRID_N := 3
const TILE_PX := 112

var _src_tex: Texture2D
var _selected_piece: int = -1
var _placed: Dictionary = {} # slot_idx (0..8) -> bool
var _slot_btns: Array[Button] = []
var _tray_btns: Dictionary = {} # piece_idx -> Button
var _status_lbl: Label
var _tray_grid: GridContainer


func _ready() -> void:
	layer = 41
	visible = false
	if ResourceLoader.exists("res://assets/textures/props/puzzle_goth_kitty.png"):
		_src_tex = load("res://assets/textures/props/puzzle_goth_kitty.png")
	_build_ui()


func open_puzzle() -> void:
	visible = true
	_selected_piece = -1
	_placed.clear()
	_rebuild_pieces()


func close_puzzle() -> void:
	visible = false
	puzzle_closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close_puzzle()
		get_viewport().set_input_as_handled()


func _make_tile_atlas(idx: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	if _src_tex:
		at.atlas = _src_tex
		var sz := _src_tex.get_size()
		var cw := sz.x / float(GRID_N)
		var ch := sz.y / float(GRID_N)
		var gx := idx % GRID_N
		var gy := idx / GRID_N
		at.region = Rect2(gx * cw, gy * ch, cw, ch)
	return at


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.14, 0.07, 0.20, 0.90)
	fsb.border_color = Color(1.0, 0.22, 0.62)
	fsb.set_border_width_all(3)
	fsb.set_corner_radius_all(18)
	fsb.content_margin_left = 20
	fsb.content_margin_right = 20
	fsb.content_margin_top = 16
	fsb.content_margin_bottom = 16
	frame.add_theme_stylebox_override("panel", fsb)
	center.add_child(frame)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	frame.add_child(root_v)

	var top_h := HBoxContainer.new()
	root_v.add_child(top_h)

	var title := Label.new()
	title.text = "♥ Goth Kitty Floor Puzzle ♥"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_display_font(title, 18, Color(1.0, 0.84, 0.94))
	top_h.add_child(title)

	var close_b := Button.new()
	close_b.text = "Get Up [Esc]"
	CuteUI.style_pill_button(close_b, Color(0.72, 0.16, 0.40), Color(1.0, 0.62, 0.80), Color.WHITE, 12)
	close_b.pressed.connect(close_puzzle)
	top_h.add_child(close_b)

	_status_lbl = Label.new()
	_status_lbl.text = "Click a puzzle piece on the right, then click where it belongs on the board!"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_status_lbl, 12, Color(0.96, 0.80, 0.92))
	root_v.add_child(_status_lbl)

	var main_h := HBoxContainer.new()
	main_h.add_theme_constant_override("separation", 24)
	root_v.add_child(main_h)

	# Left: 3x3 Puzzle Board (with subtle translucent guide image!)
	var board_panel := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.20, 0.11, 0.28)
	bsb.border_color = Color(1.0, 0.50, 0.78)
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(10)
	bsb.content_margin_left = 6
	bsb.content_margin_right = 6
	bsb.content_margin_top = 6
	bsb.content_margin_bottom = 6
	board_panel.add_theme_stylebox_override("panel", bsb)
	main_h.add_child(board_panel)

	var board_grid := GridContainer.new()
	board_grid.columns = GRID_N
	board_grid.add_theme_constant_override("h_separation", 4)
	board_grid.add_theme_constant_override("v_separation", 4)
	board_panel.add_child(board_grid)

	_slot_btns.clear()
	for s in range(GRID_N * GRID_N):
		var slot_idx := s
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(TILE_PX, TILE_PX)
		sb.expand_icon = true
		sb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.pressed.connect(func(): _on_slot_clicked(slot_idx))
		board_grid.add_child(sb)
		_slot_btns.append(sb)

	# Right: Scattered Pieces Tray
	var tray_panel := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.18, 0.09, 0.24)
	tsb.border_color = Color(0.76, 0.42, 0.72)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(10)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 8
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	tray_panel.add_theme_stylebox_override("panel", tsb)
	main_h.add_child(tray_panel)

	_tray_grid = GridContainer.new()
	_tray_grid.columns = 3
	_tray_grid.add_theme_constant_override("h_separation", 6)
	_tray_grid.add_theme_constant_override("v_separation", 6)
	tray_panel.add_child(_tray_grid)


func _rebuild_pieces() -> void:
	for c in _tray_grid.get_children():
		c.queue_free()
	_tray_btns.clear()

	# Reset board slots
	for s in range(GRID_N * GRID_N):
		var sb := _slot_btns[s]
		sb.icon = null
		sb.text = ""
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.28, 0.16, 0.36, 0.85)
		style.border_color = Color(0.58, 0.36, 0.66)
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		sb.add_theme_stylebox_override("normal", style)
		var hstyle := style.duplicate() as StyleBoxFlat
		hstyle.border_color = Color(1.0, 0.36, 0.72)
		sb.add_theme_stylebox_override("hover", hstyle)
		sb.add_theme_stylebox_override("pressed", hstyle)

	# Create shuffled order of all 9 pieces
	var order: Array[int] = []
	for i in range(GRID_N * GRID_N):
		order.append(i)
	order.shuffle()

	for p_idx in order:
		var piece_id := p_idx
		var pb := Button.new()
		pb.custom_minimum_size = Vector2(92, 92)
		pb.expand_icon = true
		pb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pb.icon = _make_tile_atlas(piece_id)
		_style_tray_btn(pb, false)
		pb.pressed.connect(func(): _on_piece_picked(piece_id))
		_tray_grid.add_child(pb)
		_tray_btns[piece_id] = pb

	_status_lbl.text = "0 / 9 pieces placed — pick a piece on the right!"


func _style_tray_btn(btn: Button, selected: bool) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.24, 0.64) if selected else Color(0.26, 0.14, 0.34)
	st.border_color = Color(1.0, 0.92, 0.45) if selected else Color(0.86, 0.46, 0.78)
	st.set_border_width_all(3 if selected else 2)
	st.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)


func _on_piece_picked(piece_id: int) -> void:
	if _placed.get(piece_id, false):
		return
	_selected_piece = piece_id
	for k in _tray_btns.keys():
		_style_tray_btn(_tray_btns[k], int(k) == piece_id)
	SoundManager.play_sfx("candy_pickup", 1.18, -5.0)
	_status_lbl.text = "Now click the spot on the board where this piece fits!"


func _on_slot_clicked(slot_idx: int) -> void:
	if _placed.get(slot_idx, false):
		return
	if _selected_piece < 0:
		_status_lbl.text = "Pick a piece from the tray on the right first!"
		return
	if _selected_piece == slot_idx:
		# Perfect snap!
		_placed[slot_idx] = true
		var sb := _slot_btns[slot_idx]
		sb.icon = _make_tile_atlas(slot_idx)
		var done_st := StyleBoxFlat.new()
		done_st.bg_color = Color(0.18, 0.10, 0.26)
		done_st.border_color = Color(1.0, 0.44, 0.78)
		done_st.set_border_width_all(1)
		sb.add_theme_stylebox_override("normal", done_st)
		sb.add_theme_stylebox_override("hover", done_st)

		if _tray_btns.has(_selected_piece):
			var tb: Button = _tray_btns[_selected_piece]
			tb.disabled = true
			tb.modulate = Color(1, 1, 1, 0.15)
		_selected_piece = -1
		SoundManager.play_sfx("puzzle_snap", 0.95 + float(_placed.size()) * 0.04, -2.0)

		if _placed.size() >= GRID_N * GRID_N:
			_status_lbl.text = "★ Puzzle Complete! Hanging it on your wall... ♥"
			GameState.mark_kitty_puzzle_completed()
			SoundManager.play_sfx("trinket_chime", 1.05, -2.0)
			await get_tree().create_timer(0.85).timeout
			visible = false
			puzzle_completed.emit()
		else:
			_status_lbl.text = "%d / 9 pieces placed!" % _placed.size()
	else:
		SoundManager.play_sfx("door_knock", 0.75, -8.0)
		_status_lbl.text = "Not quite there — try another spot!"
