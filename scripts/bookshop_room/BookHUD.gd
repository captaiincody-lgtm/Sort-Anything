class_name BookHUD
extends CanvasLayer

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
var _view := Ribbon.new()
var _toast_t := 0.0


class BookChip extends Control:
	var genre_idx := 0

	func _draw() -> void:
		BookCatalog.draw_book_icon(self, size * 0.5, 26.0, genre_idx)


func _ready() -> void:
	layer = 10
	_view.mount(self, "books")


func set_progress(sorted: int, total: int, cases_done: int, cases_total: int) -> void:
	_view.progress(sorted, total, cases_done, cases_total, "bookcases")


func set_bookmarks(n: int) -> void:
	_view.balance(n)


func set_cart_note(text: String) -> void:
	_view.note.visible = not text.is_empty()
	_view.note.text = text


func set_prompt(main: String, sub := "", accent := Color("5be296")) -> void:
	_view.hint(main, sub, accent)


func show_toast(msg: String, dur := 2.8, accent := CuteUI.GOLD_BORDER) -> void:
	_view.notify(msg, accent)
	_toast_t = dur


func update_held(held_counts: Dictionary, active_genre: int, total_held: int, cap: int) -> void:
	_view.clear_hand()
	if total_held <= 0:
		return
	_view.held.text = "%d / %d " % [total_held, cap]
	var keys: Array[int] = []
	for k in held_counts.keys():
		if int(held_counts[k]) > 0:
			keys.append(int(k))
	keys.sort()
	for k in keys:
		var col := _view.slot(k == active_genre, BookCatalog.color(k), int(held_counts[k]))
		var chip := BookChip.new()
		chip.custom_minimum_size = Vector2(30, 30)
		chip.genre_idx = k
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(chip)
		col.move_child(chip, 0)


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_view.toast.hide()
