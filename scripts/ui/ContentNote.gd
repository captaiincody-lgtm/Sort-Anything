class_name ContentNote
extends CanvasLayer

## The note shown over the title screen at launch, before anything else.
## Gentle, short, and skippable for good with "Don't show this again".

signal dismissed()

const Art := preload("res://scripts/ui/RibbonArt.gd")

const TITLE := "Before you start"
const BODY := "Sort Anything is a cozy game about tidying up. It's also a story about a family that is struggling.\n\nAlong the way it touches on depression, a parent's mental illness, prescription medication, hoarding, and divorce. Nothing is graphic, but some moments are sad.\n\nThere are a few unsettling moments too: lights that flicker, and a figure you might glimpse at the edge of your vision.\n\nTake a break whenever you need one."

var _check: CheckButton
var _go: Button


## Shows the note unless the player has turned it off. Returns null if it isn't shown.
static func show_if_needed(parent: Node) -> ContentNote:
	if GameState.content_note_hidden:
		return null
	var n := ContentNote.new()
	parent.add_child(n)
	return n


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color("120b1ee6")
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Art.box(Color("fbf3ea"), Color("b58aa8"), 18, 3, 40, 30))
	card.custom_minimum_size = Vector2(620, 0)
	dim.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	card.add_child(v)

	var t := Label.new()
	t.text = TITLE
	CuteUI.apply_display_font(t, 28, Art.PLUM)
	v.add_child(t)

	var b := Label.new()
	b.text = BODY
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(540, 0)
	CuteUI.apply_body_font(b, 17, CuteUI.INK_DARK)
	b.add_theme_constant_override("line_spacing", 3)
	v.add_child(b)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	_check = CheckButton.new()
	_check.text = "Don't show this again"
	CuteUI.style_cozy_check(_check, 15)
	_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_check)
	_go = Button.new()
	_go.text = "Continue"
	_go.custom_minimum_size = Vector2(150, 44)
	CuteUI.style_pill_button(_go, Color("bfe6d8"), CuteUI.MINT_BORDER, CuteUI.INK_DARK, 17)
	_go.pressed.connect(close)
	row.add_child(_go)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_go.call_deferred("grab_focus")
	dim.modulate.a = 0.0
	create_tween().tween_property(dim, "modulate:a", 1.0, 0.4)


func _input(event: InputEvent) -> void:
	# keep keys from reaching the title screen behind the note
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if is_queued_for_deletion():
		return
	if _check.button_pressed:
		GameState.set_content_note_hidden(true)
	SoundManager.play_sfx("paper_rustle", 1.0, -12.0)
	dismissed.emit()
	queue_free()
