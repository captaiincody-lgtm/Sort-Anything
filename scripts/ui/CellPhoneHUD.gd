class_name CellPhoneHUD
extends CanvasLayer

## Alice's Cell Phone — the shop in every sorting room!
##  - Top-right phone icon with a [T] key badge (matches the Candy Room HUD phone)
##  - Gold notification dot when something in this room's shop is affordable
##  - Unlock chime + little wiggle when you pull it out, lock click when you put it away
##
## Usage: add as a child, set `can_afford_fn` to a Callable returning bool, then call
## `pull_out()` when opening the room's shop from [T] and `put_away()` when it closes.

const UNLOCK_SFX := "phone_unlock"
const LOCK_SFX := "phone_lock"

var can_afford_fn: Callable = Callable()
var accent: Color = Color(1.0, 0.24, 0.62)

var _wrap: Control
var _card: PanelContainer
var _dot: Panel
var _is_out: bool = false
var _wiggle_tween: Tween


func _ready() -> void:
	layer = 11
	_build()
	refresh_badge()


static func play_unlock() -> void:
	"""Shared sound so every room's phone sounds the same (Candy Room uses this too)."""
	SoundManager.play_sfx(UNLOCK_SFX, randf_range(0.98, 1.04), -4.0)


static func play_lock() -> void:
	SoundManager.play_sfx(LOCK_SFX, randf_range(0.98, 1.04), -6.0)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_wrap = Control.new()
	_wrap.anchor_left = 1.0
	_wrap.anchor_right = 1.0
	_wrap.offset_left = -66
	_wrap.offset_right = -12
	_wrap.offset_top = 10
	_wrap.offset_bottom = 72
	_wrap.pivot_offset = Vector2(27, 31)
	_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_wrap)

	_card = PanelContainer.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.96, 0.98, 0.86)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 5; sb.content_margin_right = 5
	sb.content_margin_top = 4; sb.content_margin_bottom = 4
	sb.shadow_color = Color(0.28, 0.14, 0.30, 0.14)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	_card.add_theme_stylebox_override("panel", sb)
	_wrap.add_child(_card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(v)

	var tex := TextureRect.new()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.custom_minimum_size = Vector2(32, 32)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/textures/ui/icon_cell_phone.png"):
		tex.texture = load("res://assets/textures/ui/icon_cell_phone.png")
	v.add_child(tex)

	var key_lbl := Label.new()
	key_lbl.text = "T"
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(key_lbl, 12, Color(0.92, 0.12, 0.52))
	v.add_child(key_lbl)

	_dot = Panel.new()
	_dot.position = Vector2(42, -2)
	_dot.size = Vector2(12, 12)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(1.0, 0.84, 0.24)
	dsb.border_color = Color(1.0, 0.98, 0.94)
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(6)
	_dot.add_theme_stylebox_override("panel", dsb)
	_dot.visible = false
	_wrap.add_child(_dot)


func refresh_badge() -> void:
	if _dot == null:
		return
	_dot.visible = can_afford_fn.is_valid() and bool(can_afford_fn.call())


func is_out() -> bool:
	return _is_out


func pull_out() -> void:
	_is_out = true
	play_unlock()
	_wiggle()


func put_away() -> void:
	if not _is_out:
		return
	_is_out = false
	play_lock()
	refresh_badge()


func _wiggle() -> void:
	if _wiggle_tween != null and _wiggle_tween.is_valid():
		_wiggle_tween.kill()
	_wrap.rotation = 0.0
	_wrap.scale = Vector2.ONE
	_wiggle_tween = create_tween()
	_wiggle_tween.tween_property(_wrap, "scale", Vector2(1.18, 1.18), 0.07)
	_wiggle_tween.parallel().tween_property(_wrap, "rotation", 0.16, 0.07)
	_wiggle_tween.tween_property(_wrap, "rotation", -0.12, 0.08)
	_wiggle_tween.tween_property(_wrap, "rotation", 0.0, 0.08)
	_wiggle_tween.parallel().tween_property(_wrap, "scale", Vector2.ONE, 0.12)
