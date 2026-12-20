class_name ButtonHUD
extends CanvasLayer

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
var _view := Ribbon.new()
var _toast_t := 0.


class Chip extends Control:
	var type_idx := 0

	func _draw() -> void:
		ButtonShapes.draw_icon(self,size*.5,26.,type_idx)


func _ready() -> void:
	layer = 10
	_view.mount(self,"buttons")


func set_progress(sorted: int, total: int, jars_done: int, jars_total: int) -> void:
	_view.progress(sorted,total,jars_done,jars_total,"drawers")


func set_thimbles(n: int) -> void:
	_view.balance(n)


func set_size_note(text: String) -> void:
	_view.note.visible = not text.is_empty()
	_view.note.text = text


func set_prompt(main: String, sub := "", accent := Color("ffa189")) -> void:
	_view.hint(main,sub,accent)


func show_toast(msg: String, dur := 2.6, accent := CuteUI.LAVENDER_BORDER) -> void:
	_view.notify(msg,accent)
	_toast_t = dur


func update_held(mgr: ButtonManager) -> void:
	_view.clear_hand()
	_view.held.text = "%d / %d " % [mgr.held_total,mgr.capacity()]
	for k in mgr.held_types():
		var col := _view.slot(k==mgr.active_type,ButtonCatalog.color(k),mgr.held_count(k))
		var chip := Chip.new()
		chip.custom_minimum_size = Vector2(30,30)
		chip.type_idx = k
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(chip)
		col.move_child(chip,0)


func _process(delta: float) -> void:
	if _toast_t > 0.:
		_toast_t -= delta
		if _toast_t <= 0.: _view.toast.hide()
