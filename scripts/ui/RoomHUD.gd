class_name RoomHUD
extends CanvasLayer

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
var _view := Ribbon.new()
var _phone := CellPhoneHUD.new()
var _toast_timer := 0.
var _icons := {}


func _ready() -> void:
	layer = 10
	_view.mount(self,"candy")
	_phone.accent = _view.accent
	_phone.can_afford_fn = _can_upgrade
	add_child(_phone)


func _can_upgrade() -> bool:
	for k in GameState.UPGRADE_DEFS:
		if GameState.can_buy_upgrade(k): return true
	return false


func set_progress(sorted: int, total: int, sets_done: int, _golden: int, _trinkets: int = 0) -> void:
	_view.progress(sorted,total,sets_done,CandyCatalog.get_variety_count())


func set_coins(cubes: int) -> void:
	_view.balance(cubes)
	_phone.refresh_badge()


func set_golden_rush(seconds_left: float) -> void:
	_view.note.visible = seconds_left > 0.
	if _view.note.visible:
		_view.note.text = "Sugar Rush   2x cubes & speed   %ds" % ceili(seconds_left)


func wiggle_phone() -> void:
	_phone.wiggle()


func set_prompt(main_text: String, sub_text := "", accent: Color = CuteUI.PINK_BORDER) -> void:
	_view.hint(main_text,sub_text,accent)


func show_toast(msg: String, duration := 2.8, border_col: Color = CuteUI.PINK_BORDER) -> void:
	_view.notify(msg,border_col)
	_toast_timer = duration


func update_bucket(bucket_by_type: Dictionary, total_held: int, capacity: int, active_type: int) -> void:
	_phone.refresh_badge()
	_view.clear_hand()
	if total_held <= 0: return
	_view.held.text = "%d / %d " % [total_held,capacity]
	var keys := bucket_by_type.keys()
	keys.sort()
	for k in keys:
		var n := (bucket_by_type[k] as Array).size()
		if not n: continue
		var info := CandyCatalog.get_by_index(k)
		var col := _view.slot(k==active_type,info["color"],n)
		var path := CandyCatalog.get_icon_path(info["id"])
		if not _icons.has(path) and ResourceLoader.exists(path):
			_icons[path] = load(path)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(30,30)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = _icons.get(path)
		col.add_child(icon)
		col.move_child(icon,0)


func _process(delta: float) -> void:
	if _toast_timer > 0.:
		_toast_timer -= delta
		if _toast_timer <= 0.: _view.toast.hide()
