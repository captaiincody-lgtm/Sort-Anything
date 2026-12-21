class_name MemoryViewer
extends CanvasLayer

## Full-screen close-up for story moments: a found memory, a note, or a short run of pages.
## Pauses the room while it's open and gives the mouse back to the room when it closes.
##
##   MemoryViewer.show_memory(self, "wet_phone_number")
##   MemoryViewer.show_pages(self, [{"text": "Before placing the book..."}, {"memory": "birthday_bookmark"}], done_callable)
##
## A page is {"title", "text", "texture", "memory", "header"}; "memory" fills the rest from
## GameState.MEMORY_DEFS. Close or advance with [E], [Space], [Esc] or the button.

signal closed()

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
const PAPER := Color("fff6e6")
const INK := Color("2b1933")
const SCRIPT_FONT := "res://assets/fonts/alice_script.otf"

static var _open_count := 0

var _pages: Array = []
var _index := 0
var _was_paused := false
var _mouse_mode := Input.MOUSE_MODE_CAPTURED
var _closing := false
var _image: TextureRect
var _header: Label
var _title: Label
var _body: Label
var _button: Button
var _card: PanelContainer
var _age := 0.0


static func is_open() -> bool:
	return _open_count > 0


static func show_memory(host: Node, memory_id: String, on_closed := Callable()) -> MemoryViewer:
	var pages := [{"memory": memory_id, "header": "A memory"}]
	var def: Dictionary = GameState.MEMORY_DEFS.get(memory_id, {})
	if def.has("enclosure"):
		pages[0]["button"] = "Turn the photo over  [E]"
		var photo: Dictionary = def["enclosure"].duplicate()
		photo["text"] = photo["caption"]
		photo["header"] = "Inside the folder"
		photo["button"] = "Put it away  [E]"
		pages.append(photo)
	return show_pages(host, pages, on_closed)


static func show_pages(host: Node, pages: Array, on_closed := Callable()) -> MemoryViewer:
	var v := MemoryViewer.new()
	v._pages = pages
	if on_closed.is_valid():
		v.closed.connect(on_closed)
	host.add_child(v)
	return v


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_open_count += 1
	_was_paused = get_tree().paused
	_mouse_mode = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_show_page(0)
	SoundManager.play_sfx("paper_rustle", 0.9, -4.0)


func _exit_tree() -> void:
	_open_count = maxi(0, _open_count - 1)


func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.02, 0.07, 0.86)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Ribbon.panel_style(Color("ffcf7a"), 26, 20))
	center.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(col)
	_header = Ribbon.label(col, 13, Color("ffcf7a"))
	_image = TextureRect.new()
	_image.custom_minimum_size = Vector2(340, 440)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(_image)
	_title = Ribbon.label(col, 22, Color("fff1d8"), true)
	_body = Label.new()
	_body.custom_minimum_size = Vector2(560, 0)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(_body, 17, Color("f3e4f2"))
	col.add_child(_body)
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	CuteUI.style_pill_button(_button, Color("ffe1a8"), Color("c98a2e"), INK, 14)
	_button.pressed.connect(_advance)
	var bc := CenterContainer.new()
	bc.add_child(_button)
	col.add_child(bc)


func _show_page(i: int) -> void:
	_index = i
	var page: Dictionary = _pages[i]
	var def: Dictionary = {}
	if page.has("memory"):
		def = GameState.MEMORY_DEFS.get(str(page["memory"]), {})
	var tex_path := str(page.get("texture", def.get("texture", "")))
	_image.visible = tex_path != "" and ResourceLoader.exists(tex_path)
	if _image.visible:
		_image.texture = load(tex_path)
	_header.text = str(page.get("header", ""))
	_header.visible = _header.text != ""
	_title.text = str(page.get("title", def.get("title", "")))
	_title.visible = _title.text != ""
	_body.text = str(page.get("text", def.get("caption", "")))
	# text-only pages read like narration: a little larger, no picture
	CuteUI.apply_body_font(_body, 19 if not _image.visible else 17, Color("f3e4f2"))
	if i < _pages.size() - 1:
		_button.text = str(page.get("button", "Continue  [E]"))
	else:
		_button.text = str(page.get("button", "Keep it  [E]" if page.has("memory") else "Close  [E]"))
	_age = 0.0
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.25)


func _process(delta: float) -> void:
	_age += delta


func _input(event: InputEvent) -> void:
	if _closing:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _age > 0.3:
			_advance()


func _advance() -> void:
	if _closing:
		return
	if _index < _pages.size() - 1:
		SoundManager.play_sfx("paper_rustle", 1.05, -8.0)
		_show_page(_index + 1)
		return
	_closing = true
	SoundManager.play_sfx("paper_rustle", 0.8, -8.0)
	var tw := create_tween()
	tw.tween_property(_card, "modulate:a", 0.0, 0.18)
	# Hand control back a beat later so the key that closed this doesn't also act in the room.
	tw.tween_interval(0.15)
	tw.tween_callback(_finish)


func _finish() -> void:
	get_tree().paused = _was_paused
	Input.mouse_mode = _mouse_mode
	closed.emit()
	queue_free()
