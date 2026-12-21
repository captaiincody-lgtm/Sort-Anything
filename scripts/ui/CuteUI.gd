class_name CuteUI
extends Object

## Unified Bubbly, Cozy, Cutesy Pastel UI Design System for Sort Anything!
## Cream-cloud cards, plump 3D toy-lip borders, pastel jelly buttons with bouncy hover,
## and rounded bubbly typography (Sniglet ExtraBold + Varela Round).

const FONT_DISPLAY_PATH := "res://assets/fonts/Sniglet-ExtraBold.ttf"
const FONT_BODY_PATH := "res://assets/fonts/VarelaRound-Regular.ttf"

# Signature Cozy Pastel Palette
const CREAM_BG := Color(1.00, 0.97, 0.94, 0.96)
const CREAM_SOFT := Color(1.00, 0.95, 0.97, 0.94)
const BUTTER_BG := Color(1.00, 0.96, 0.84, 0.96)
const LAVENDER_CARD := Color(0.96, 0.92, 1.00, 0.96)
const MINT_CARD := Color(0.90, 0.99, 0.95, 0.96)
const PEACH_CARD := Color(1.00, 0.94, 0.90, 0.96)

const PINK_BORDER := Color(1.00, 0.22, 0.62, 1.0)
const PINK_DARK := Color(0.86, 0.10, 0.48, 1.0)
const PEACH_BORDER := Color(1.00, 0.66, 0.44, 1.0)
const MINT_BORDER := Color(0.36, 0.82, 0.64, 1.0)
const SKY_BORDER := Color(0.46, 0.74, 0.98, 1.0)
const LAVENDER_BORDER := Color(0.72, 0.54, 0.96, 1.0)
const GOLD_BORDER := Color(0.98, 0.74, 0.24, 1.0)

const INK_DARK := Color(0.28, 0.12, 0.26, 1.0)     # Rich cozy berry-cocoa text
const INK_MID := Color(0.48, 0.28, 0.48, 1.0)      # Soft plum secondary text
const INK_ACCENT := Color(0.92, 0.14, 0.54, 1.0)   # Hot-pink highlight text
const INK_GOLD := Color(0.72, 0.44, 0.04, 1.0)     # Warm honey-gold text on cream
const SHADOW_SOFT := Color(0.32, 0.14, 0.28, 0.24)

static var _display_font: Font = null
static var _body_font: Font = null


static func get_display_font() -> Font:
	if _display_font == null and ResourceLoader.exists(FONT_DISPLAY_PATH):
		_display_font = load(FONT_DISPLAY_PATH) as Font
	return _display_font if _display_font != null else ThemeDB.fallback_font


static func get_body_font() -> Font:
	if _body_font == null and ResourceLoader.exists(FONT_BODY_PATH):
		_body_font = load(FONT_BODY_PATH) as Font
	return _body_font if _body_font != null else ThemeDB.fallback_font


static func apply_display_font(ctrl: Control, size: int, color: Color = INK_DARK, outline_col: Color = Color(1, 1, 1, 0), outline_sz: int = 0) -> void:
	ctrl.add_theme_font_override("font", get_display_font())
	ctrl.add_theme_font_size_override("font_size", size)
	ctrl.add_theme_color_override("font_color", color)
	if outline_sz > 0:
		ctrl.add_theme_color_override("font_outline_color", outline_col)
		ctrl.add_theme_constant_override("outline_size", outline_sz)


static func apply_body_font(ctrl: Control, size: int, color: Color = INK_DARK, outline_col: Color = Color(1, 1, 1, 0), outline_sz: int = 0) -> void:
	ctrl.add_theme_font_override("font", get_body_font())
	ctrl.add_theme_font_size_override("font_size", size)
	ctrl.add_theme_color_override("font_color", color)
	if outline_sz > 0:
		ctrl.add_theme_color_override("font_outline_color", outline_col)
		ctrl.add_theme_constant_override("outline_size", outline_sz)


static func make_cloud_box(
	bg: Color = CREAM_BG,
	border: Color = PINK_BORDER,
	radius: int = 24,
	border_w: int = 4,
	bottom_lip: int = 7,
	pad_h: int = 16,
	pad_v: int = 12
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = bottom_lip
	sb.set_corner_radius_all(radius)
	sb.shadow_color = SHADOW_SOFT
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_pill_box(bg: Color, border: Color, radius: int = 18, border_w: int = 3, pad_h: int = 12, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w + 2
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.32, 0.14, 0.28, 0.18)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_jelly_button(
	btn: Button,
	bg: Color,
	border: Color,
	font_size: int = 17,
	use_display_font: bool = true,
	radius: int = 20
) -> void:
	btn.add_theme_font_override("font", get_display_font() if use_display_font else get_body_font())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", INK_DARK)
	btn.add_theme_color_override("font_hover_color", Color(0.20, 0.08, 0.22))
	btn.add_theme_color_override("font_pressed_color", INK_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.56, 0.48, 0.58, 0.78))

	var normal := make_cloud_box(bg, border, radius, 3, 6, 16, 8)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 3)

	var hover := make_cloud_box(bg.lightened(0.08), Color(1.0, 0.99, 0.96), radius, 4, 7, 16, 8)
	hover.shadow_color = Color(border.r, border.g, border.b, 0.42)
	hover.shadow_size = 9
	hover.shadow_offset = Vector2(0, 4)

	var pressed := make_cloud_box(bg.darkened(0.06), border, radius, 3, 3, 16, 10)
	pressed.shadow_size = 2
	pressed.shadow_offset = Vector2(0, 1)

	var disabled := make_cloud_box(Color(0.90, 0.87, 0.91, 0.76), Color(0.76, 0.70, 0.80, 0.85), radius, 2, 4, 16, 8)
	disabled.shadow_size = 2

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	attach_bouncy_hover(btn)


static func style_pill_button(
	btn: Button,
	bg: Color,
	border: Color,
	text_col: Color = INK_DARK,
	font_size: int = 13
) -> void:
	apply_body_font(btn, font_size, text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_hover_pressed_color", text_col)
	var normal := make_pill_box(bg, border, 12, 2, 10, 5)
	var hover := make_pill_box(bg.lightened(0.08), border.lightened(0.15), 12, 2, 10, 5)
	var pressed := make_pill_box(bg.darkened(0.08), border, 12, 2, 10, 6)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_cozy_check(chk: CheckButton, font_size: int = 15) -> void:
	apply_body_font(chk, font_size, INK_DARK)
	chk.add_theme_color_override("font_hover_color", INK_ACCENT)
	chk.add_theme_color_override("font_pressed_color", INK_DARK)
	chk.add_theme_color_override("font_hover_pressed_color", INK_ACCENT)
	var bg := make_pill_box(Color(1.0, 0.95, 0.98, 0.85), Color(0.96, 0.76, 0.88), 16, 2, 12, 6)
	var bg_h := make_pill_box(Color(1.0, 0.92, 0.97, 0.95), PINK_BORDER, 16, 2, 12, 6)
	chk.add_theme_stylebox_override("normal", bg)
	chk.add_theme_stylebox_override("hover", bg_h)
	chk.add_theme_stylebox_override("pressed", bg)
	chk.add_theme_stylebox_override("hover_pressed", bg_h)
	chk.add_theme_stylebox_override("focus", bg_h)
	chk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_cozy_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.94, 0.86, 0.95)
	track.border_color = Color(0.88, 0.68, 0.86)
	track.set_border_width_all(2)
	track.set_corner_radius_all(8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6

	var fill := StyleBoxFlat.new()
	fill.bg_color = PINK_BORDER
	fill.set_corner_radius_all(8)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static var _cur_arrow: Texture2D = null
static var _cur_arrow_click: Texture2D = null
static var _cur_hand: Texture2D = null
static var _cur_hand_click: Texture2D = null
static var _cur_pressed: bool = false


static func apply_custom_cursors() -> void:
	if _cur_arrow == null and ResourceLoader.exists("res://assets/textures/ui/cursor_cute_arrow.png"):
		_cur_arrow = load("res://assets/textures/ui/cursor_cute_arrow.png") as Texture2D
	if _cur_arrow_click == null and ResourceLoader.exists("res://assets/textures/ui/cursor_cute_arrow_click.png"):
		_cur_arrow_click = load("res://assets/textures/ui/cursor_cute_arrow_click.png") as Texture2D
	if _cur_hand == null and ResourceLoader.exists("res://assets/textures/ui/cursor_cute_hand.png"):
		_cur_hand = load("res://assets/textures/ui/cursor_cute_hand.png") as Texture2D
	if _cur_hand_click == null and ResourceLoader.exists("res://assets/textures/ui/cursor_cute_hand_click.png"):
		_cur_hand_click = load("res://assets/textures/ui/cursor_cute_hand_click.png") as Texture2D
	_cur_pressed = false
	_apply_cursor_textures(false)


static func set_cursor_pressed(pressed: bool) -> void:
	if pressed == _cur_pressed:
		return
	_cur_pressed = pressed
	_apply_cursor_textures(pressed)


static func _apply_cursor_textures(pressed: bool) -> void:
	var a_tex := _cur_arrow_click if (pressed and _cur_arrow_click != null) else _cur_arrow
	var h_tex := _cur_hand_click if (pressed and _cur_hand_click != null) else _cur_hand
	if a_tex != null:
		Input.set_custom_mouse_cursor(a_tex, Input.CURSOR_ARROW, Vector2(3, 2))
	if h_tex != null:
		Input.set_custom_mouse_cursor(h_tex, Input.CURSOR_POINTING_HAND, Vector2(10, 4))


static func make_cute_crosshair() -> Panel:
	var dot := Panel.new()
	dot.anchor_left = 0.5
	dot.anchor_right = 0.5
	dot.anchor_top = 0.5
	dot.anchor_bottom = 0.5
	dot.offset_left = -6
	dot.offset_right = 6
	dot.offset_top = -6
	dot.offset_bottom = 6
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_crosshair_accent(dot, Color(1.0, 0.74, 0.88))
	return dot


static func set_crosshair_accent(dot: Panel, accent: Color) -> void:
	var sb := dot.get_theme_stylebox("panel") as StyleBoxFlat if dot.has_theme_stylebox_override("panel") else null
	if sb and sb.border_color == accent:
		return
	if not sb:
		sb = StyleBoxFlat.new()
		dot.add_theme_stylebox_override("panel",sb)
	sb.bg_color = Color(1.0, 0.98, 0.96, 0.94)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(99)
	sb.shadow_color = Color("190e28d9")
	sb.shadow_size = 3


static func attach_bouncy_hover(ctrl: Control) -> void:
	ctrl.mouse_entered.connect(func():
		if ctrl is BaseButton and (ctrl as BaseButton).disabled:
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		var tw := ctrl.create_tween()
		tw.tween_property(ctrl, "scale", Vector2(1.045, 1.045), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	ctrl.mouse_exited.connect(func():
		ctrl.pivot_offset = ctrl.size * 0.5
		var tw := ctrl.create_tween()
		tw.tween_property(ctrl, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
