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
const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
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
	_wrap.offset_left = -177
	_wrap.offset_right = -18
	_wrap.offset_top = 16
	_wrap.offset_bottom = 60
	_wrap.pivot_offset = Vector2(80,22)
	_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_wrap)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wrap.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_theme_stylebox_override("panel", Ribbon.panel_style(accent,10,7))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",7)
	card.add_child(row)
	var phone := TextureRect.new()
	phone.texture = preload("res://assets/textures/ui/icon_cell_phone.png")
	phone.custom_minimum_size = Vector2(24,28)
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	phone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(phone)
	var key := Ribbon.label(row,15,Ribbon.Art.INK,true)
	key.text = "T"
	key.add_theme_stylebox_override("normal",Ribbon.Art.box(accent.lightened(.25),accent,6,1,7,2))
	Ribbon.label(row,16,Ribbon.Art.MILK,true).text = "Shop"
	var binder := Ribbon.label(root,14,Ribbon.Art.MILK)
	binder.text = "[Tab]  Binder"
	binder.add_theme_stylebox_override("normal",Ribbon.panel_style(Color("ae91ac"),12,5))
	binder.anchor_left = 1.
	binder.anchor_right = 1.
	binder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	binder.offset_right = -18
	binder.offset_top = 69
	_dot = Panel.new()
	_dot.position = Vector2(150, -3)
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
	wiggle()


func put_away() -> void:
	if not _is_out:
		return
	_is_out = false
	play_lock()
	refresh_badge()


func wiggle() -> void:
	if _wiggle_tween != null and _wiggle_tween.is_valid():
		_wiggle_tween.kill()
	_wrap.rotation = 0.0
	_wrap.scale = Vector2.ONE
	_wiggle_tween = create_tween()
	_wiggle_tween.tween_property(_wrap, "scale", Vector2(1.07, 1.07), 0.07)
	_wiggle_tween.parallel().tween_property(_wrap, "rotation", 0.07, 0.07)
	_wiggle_tween.tween_property(_wrap, "rotation", -0.055, 0.08)
	_wiggle_tween.tween_property(_wrap, "rotation", 0.0, 0.08)
	_wiggle_tween.parallel().tween_property(_wrap, "scale", Vector2.ONE, 0.12)
