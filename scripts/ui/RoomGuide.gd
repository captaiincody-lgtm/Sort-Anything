class_name RoomGuide
extends CanvasLayer

## "How this room works": a short card shown the first time Alice walks into each sorting room,
## and again any time from Pause → Controls → How this room works.
## Keys in the step text are written {LIKE_THIS} and drawn as little key chips.

signal closed()

const Art := preload("res://scripts/ui/RibbonArt.gd")

const GUIDES := {
	"CandyRoom": {
		"title": "Halloween candy room",
		"goal": "Sort every candy into its own jar, then hand full jars to the trick-or-treaters.",
		"steps": [
			"Pick candy off the floor with {LMB}. {E} shakes an overflowing bag out. {Scroll} picks which kind you're holding.",
			"Aim at a jar and {LMB} to pour. An empty jar takes the first kind poured in. The jar for what you're holding sparkles.",
			"Put 2 or more of the same candy together and {R} scoops the whole pile. {F} or {RMB} puts candy down.",
			"A full jar gets a lid. Carry it with {E} to the window and a trick-or-treater swaps it for a trinket.",
			"{T} calls the shop. Rats and spiders fetch whatever candy you show them with {E}. {RMB} on a jar takes one out to show them.",
		],
	},
	"PotionRoom": {
		"title": "The potion library",
		"goal": "Untangle the layered potions until each vial is one colour, then pour them into the giant vessels.",
		"steps": [
			"Alice holds two vials, one in each hand. {LMB} picks one up, {E} takes one into the left hand, {Scroll} swaps hands.",
			"{LMB} on another vial pours your right hand's top colour onto it. It only lands on the same colour or an empty space.",
			"{E} pours right into left. {RMB} sets the right vial down. {Z} undoes a pour.",
			"A vial that's one colour all the way up is purified. Pour it into the giant vessel that glows for it.",
			"Crystals from purifying buy upgrades on the phone, {T}. A pack of cigarettes keeps the wizard calm.",
		],
	},
	"AquariumRoom": {
		"title": "Mermaid aquarium",
		"goal": "Catch all 500 fish and give each kind its own exhibit along the gallery walls.",
		"steps": [
			"Climb a ladder to the catwalk ({W} / {Space}) and dive in. The Mermaid's Water Door ({T}, cheap) lets you walk straight in.",
			"Swing the net with {LMB}. Caught fish go in your basket.",
			"Fish too quick? {RMB} tosses pellets they love. {Scroll} picks the kind.",
			"Back in the gallery, {LMB} on an exhibit drops fish in. The tank for what's in your basket glows.",
			"Every fish earns Doubloons for gear on the phone, {T}.",
		],
	},
	"ButtonRoom": {
		"title": "Grandma White's parlour",
		"goal": "File every button into the 25 drawers of the sewing cabinet, one kind per drawer.",
		"steps": [
			"{LMB} picks up buttons. {Scroll} switches which kind you're holding. {E} tips a cookie tin out.",
			"{LMB} or {E} on a drawer files the buttons. The first kind in claims an empty drawer.",
			"The drawer for what you're holding glows.",
			"Thimbles buy Grandma's upgrades: {E} at her table or {T} anywhere. Her spectacles make {Q} light up a kind.",
			"Mind the cake marked EAT ME.",
		],
	},
	"ArcadeRoom": {
		"title": "Prize vault",
		"goal": "Toss every prize into its matching neon hoop.",
		"steps": [
			"Hold {LMB} on the floor to vacuum up a sack of prizes.",
			"Step behind the TOSS LINE. The machine hands you one bundle at a time (NEXT UP, bottom right).",
			"Aim and click to throw it into the hoop with the matching tag colour. Hits in a row build a combo. 25 sets off FEVER.",
			"A miss rolls the prize back into the hopper. Watch for sliding hoops, shuffles and the bonus UFO.",
			"{E} plays a claw machine. TIX-E's counter ({E} or {T}) sells upgrades for tickets.",
		],
	},
	"BookshopRoom": {
		"title": "Moon & Moth bookshop",
		"goal": "Shelve every book with its genre, one genre to a bookcase.",
		"steps": [
			"{LMB} picks up books and shelves them. The first genre shelved claims an empty bookcase.",
			"{R} summons the book cart. {E} loads it and unloads it at a bookcase.",
			"{Q} lights the reading lantern: matching books glow and their bookcase shows a beacon.",
			"Catch flying books for extra Bookmarks. {E} rides the brass lift with your cart.",
			"Barnaby's counter ({E} or {T}) sells upgrades, including owlets that shelve for you.",
		],
	},
	"GarageRoom": {
		"title": "Dad's garage",
		"goal": "Put everything away. No shop here: sorting gives Alice ideas, and ideas make the job easier.",
		"steps": [
			"{LMB} or {E} picks something up. Aim at where it belongs and {LMB} / {E} puts it away. {RMB} sets it down.",
			"Junk goes in the trash can, keepsakes in the KEEP box. Hold {E} on a stain to clean it.",
			"Putting things away earns ideas. {T} opens the notebook to use them (a muffin tin for screws, labels, a pegboard...).",
			"When it's spotless, look where the big heap was.",
		],
	},
}

const KEY_BG := "54334f"
const KEY_FG := "ffd98a"

var room := ""
var _was_paused := false
var _prev_mouse := Input.MOUSE_MODE_VISIBLE


static func has_guide(room_key: String) -> bool:
	return GUIDES.has(room_key)


static func room_key_for(scene: Node) -> String:
	return scene.scene_file_path.get_file().get_basename() if scene else ""


## First visit to a room: show its card and remember it's been seen. Returns the card or null.
static func show_if_new(parent: Node, scene: Node) -> RoomGuide:
	var key := room_key_for(scene)
	if not GUIDES.has(key) or GameState.guides_seen.has(key):
		return null
	GameState.guides_seen.append(key)
	GameState.save_game()
	return open(parent, key)


static func open(parent: Node, room_key: String) -> RoomGuide:
	if not GUIDES.has(room_key):
		return null
	var g := RoomGuide.new()
	g.room = room_key
	parent.add_child(g)
	return g


static func _bb(text: String) -> String:
	var out := ""
	var i := 0
	while i < text.length():
		var c := text[i]
		if c == "{":
			var j := text.find("}", i)
			if j > i:
				var k := text.substr(i + 1, j - i - 1)
				out += "[bgcolor=#%s][color=#%s][b] %s [/b][/color][/bgcolor]" % [KEY_BG, KEY_FG, k]
				i = j + 1
				continue
		elif c == "[":
			out += "[lb]"
			i += 1
			continue
		out += c
		i += 1
	return out


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	_prev_mouse = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g: Dictionary = GUIDES[room]

	var dim := ColorRect.new()
	dim.color = Color("120b1ecc")
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Art.box(Color("fbf3ea"), Color("b58aa8"), 18, 3, 36, 26))
	card.custom_minimum_size = Vector2(700, 0)
	dim.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var over := Label.new()
	over.text = "HOW THIS ROOM WORKS"
	CuteUI.apply_body_font(over, 13, Color("a0729a"))
	v.add_child(over)
	var t := Label.new()
	t.text = str(g["title"])
	CuteUI.apply_display_font(t, 28, Art.PLUM)
	v.add_child(t)
	var goal := Label.new()
	goal.text = str(g["goal"])
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.custom_minimum_size = Vector2(628, 0)
	CuteUI.apply_body_font(goal, 17, Color("6a3f63"))
	v.add_child(goal)

	var steps: Array = g["steps"]
	for i in steps.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var num := Label.new()
		num.text = str(i + 1)
		num.custom_minimum_size = Vector2(30, 30)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		num.add_theme_stylebox_override("normal", Art.box(Color("f3c9dd"), Color("d48fb0"), 15, 2, 0, 0))
		CuteUI.apply_body_font(num, 15, Art.PLUM)
		row.add_child(num)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rt.custom_minimum_size = Vector2(586, 0)
		rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.add_theme_font_override("normal_font", CuteUI.get_body_font())
		rt.add_theme_font_override("bold_font", CuteUI.get_body_font())
		rt.add_theme_font_size_override("normal_font_size", 16)
		rt.add_theme_font_size_override("bold_font_size", 14)
		rt.add_theme_color_override("default_color", CuteUI.INK_DARK)
		rt.add_theme_constant_override("line_separation", 4)
		rt.add_theme_constant_override("text_highlight_h_padding", 0)
		rt.add_theme_constant_override("text_highlight_v_padding", 1)
		rt.text = _bb(str(steps[i]))
		row.add_child(rt)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	var hint := Label.new()
	hint.text = "See this again: Pause → Controls"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(hint, 13, Color("a0729a"))
	foot.add_child(hint)
	var ok := Button.new()
	ok.text = "Got it"
	ok.custom_minimum_size = Vector2(140, 42)
	CuteUI.style_pill_button(ok, Color("bfe6d8"), CuteUI.MINT_BORDER, CuteUI.INK_DARK, 17)
	ok.pressed.connect(close)
	foot.add_child(ok)
	ok.call_deferred("grab_focus")

	dim.modulate.a = 0.0
	create_tween().tween_property(dim, "modulate:a", 1.0, 0.25)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
			close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = _was_paused
	Input.mouse_mode = _prev_mouse
	SoundManager.play_sfx("paper_rustle", 1.1, -12.0)
	closed.emit()
	queue_free()
