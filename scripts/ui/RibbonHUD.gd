extends Control
## One layout for the four sorting rooms, the bedroom and the hallway.
## Gameplay still owns the counters, prompts and message lifetimes.
const Art := preload("res://scripts/ui/RibbonArt.gd")
const ACCENTS := {"candy":Art.PINK, "fish":Art.TEAL, "buttons":Color("ffa189"),
	"potions":Color("d7aeff"), "books":Color("5be296"), "prizes":Color("4fe3ff"), "home":Art.GOLD, "bedroom":Art.PINK, "garage":Color("f0a85a")}
const TITLES := {"candy":"Candy", "fish":"Fish", "buttons":"Buttons", "potions":"Doses", "books":"Books", "prizes":"Prizes", "garage":"Put away"}
const CURRENCY := {"candy":"Sugar cubes","fish":"Doubloons","buttons":"Thimbles","potions":"Crystals","books":"Bookmarks","prizes":"Tickets","garage":"Ideas"}
const ICONS := {"candy":"icon_sugar_cube","fish":"icon_doubloon","potions":"icon_crystal","books":"icon_bookmark"}
const FRAME := Color("2b1933f5")

var accent: Color
var prompt: PanelContainer
var main: Label
var sub: Label
var toast: PanelContainer
var message: Label
var hand: PanelContainer
var tray: HBoxContainer
var held: Label
var note: Label
var aim: Panel
var _bar: ProgressBar
var _count: Label
var _currency: Label
var _sets: Label
var _kind: String


class Badge extends Control:
	var id: String
	var dye: Color

	func _draw() -> void:
		if id=="star":
			Art.gem(self,size*.5,8.,dye)
		elif id=="ticket":
			var p := size*.5
			var pts := PackedVector2Array([p+Vector2(-11,-7),p+Vector2(11,-7),p+Vector2(11,-3),p+Vector2(8,0),p+Vector2(11,3),
				p+Vector2(11,7),p+Vector2(-11,7),p+Vector2(-11,3),p+Vector2(-8,0),p+Vector2(-11,-3)])
			draw_colored_polygon(pts,Art.GOLD)
			draw_polyline(pts+PackedVector2Array([pts[0]]),Art.PLUM,1.5,true)
			for j in 3: draw_line(p+Vector2(-4,-5+j*4),p+Vector2(-4,-3+j*4),Art.PLUM,1.2)
			Art.gem(self,p+Vector2(3,0),3.5,Art.PINK)
		elif id=="thimble":
			var p := size*.5
			var pts := PackedVector2Array([p+Vector2(-8,8),p+Vector2(-6,-6),p+Vector2(0,-10),p+Vector2(6,-6),p+Vector2(8,8)])
			draw_colored_polygon(pts,Color("eadfff"))
			draw_rect(Rect2(p+Vector2(-10,6),Vector2(20,4)),Art.GOLD)
			for j in 6:
				draw_circle(p+Vector2((j%3-1)*4,-3 if j<3 else 2),1.2,Art.PLUM)
		else:
			Art.icon(self,id,size*.5,.95,dye)


static func number(n: int) -> String:
	var s := str(n)
	for i in range(s.length()-3,0,-3):
		s = s.insert(i,",")
	return s


static func label(parent: Control, font_size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	if bold: CuteUI.apply_display_font(l,font_size,color)
	else: CuteUI.apply_body_font(l,font_size,color)
	parent.add_child(l)
	return l


static func panel_style(edge: Color, x := 14, y := 8) -> StyleBoxFlat:
	var b := Art.box(FRAME,edge,16,2,x,y)
	b.shadow_size = 4
	b.shadow_color = Color("1a09277a")
	b.shadow_offset = Vector2(0,3)
	return b


func _panel(parent: Control, edge: Color, x := 14, y := 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",panel_style(edge,x,y))
	parent.add_child(p)
	return p


func _row(parent: Control, gap := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",gap)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	return row


func _badge(parent: Control, id: String, dye: Color, w := 26) -> void:
	var badge := Badge.new()
	badge.id = id
	badge.dye = dye
	badge.custom_minimum_size = Vector2(w,w)
	parent.add_child(badge)


func _center(anchor: float, offset: float) -> CenterContainer:
	var center := CenterContainer.new()
	center.anchor_right = 1.
	center.anchor_top = anchor
	center.anchor_bottom = anchor
	center.offset_top = offset
	center.offset_bottom = offset
	if anchor == 1.: center.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(center)
	return center


func _pass_mouse(node: Control) -> void:
	node.mouse_filter = MOUSE_FILTER_IGNORE
	for child in node.get_children():
		if child is Control: _pass_mouse(child)


func mount(parent: Node, kind: String) -> void:
	_kind = kind
	accent = ACCENTS[kind]
	name = "RibbonHUD"
	parent.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if TITLES.has(kind):
		_counters()
	elif kind=="home":
		var home := _panel(self,accent)
		home.position = Vector2(18,16)
		var line := _row(home,12)
		_badge(line,kind,accent)
		label(line,17,Art.MILK,true).text = "Sorting Hallway"
		_money(line,"candy")
		_currency.text = number(GameState.sugar_coins)
		var help := _panel(_center(1.,-18),accent)
		label(help,15,Art.MILK).text = "[WASD] Walk      [E / Click] Interact      [Tab] Binder      [Esc] Menu"
	aim = CuteUI.make_cute_crosshair()
	add_child(aim)
	CuteUI.set_crosshair_accent(aim,accent)
	prompt = _panel(_center(.5,26),accent,18,8)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation",2)
	prompt.add_child(lines)
	main = label(lines,17,Art.MILK,true)
	sub = label(lines,15,Color("ffe1ee"))
	prompt.hide()
	toast = _panel(_center(0.,16),Art.GOLD,13,9)
	var row := _row(toast,9)
	_badge(row,"star",Art.GOLD,16)
	message = label(row,15,Art.MILK)
	_badge(row,"star",Art.GOLD,16)
	toast.hide()
	hand = _panel(_center(1.,-16),accent,12,8)
	tray = _row(hand,6)
	if kind in ["candy","buttons","books","prizes"]:
		held = label(tray,16,Art.MILK,true)
	hand.hide()
	_pass_mouse(self)


func _money(row: HBoxContainer, kind: String) -> void:
	if kind=="buttons":
		_badge(row,"thimble",Art.GOLD,22)
	elif kind=="prizes":
		_badge(row,"ticket",Art.GOLD,24)
	elif kind=="garage":
		_badge(row,"idea",Color("ffe9a0"),22)
	else:
		var tex := TextureRect.new()
		tex.texture = load("res://assets/textures/ui/%s.png" % ICONS[kind])
		tex.custom_minimum_size = Vector2(22,22)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(tex)
	_currency = label(row,16,Art.GOLD,true)


func _counters() -> void:
	var left := VBoxContainer.new()
	left.position = Vector2(18,16)
	left.add_theme_constant_override("separation",7)
	add_child(left)
	var card := _panel(left,accent)
	card.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 268
	v.add_theme_constant_override("separation",6)
	card.add_child(v)
	var row := _row(v)
	_badge(row,_kind,accent)
	label(row,17,accent,true).text = TITLES[_kind]
	row.add_spacer(false)
	_count = label(row,17,Art.MILK,true)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 8
	_bar.add_theme_stylebox_override("background",Art.box(Color("62506a"),FRAME,5,0))
	_bar.add_theme_stylebox_override("fill",Art.box(accent,accent,5,0))
	v.add_child(_bar)
	var lower := _row(v,5)
	_money(lower,_kind)
	label(lower,13,Art.MILK).text = CURRENCY[_kind]
	lower.add_spacer(false)
	_sets = label(lower,14,Art.MILK)
	note = label(left,14,Art.INK)
	note.add_theme_stylebox_override("normal",Art.box(Art.GOLD,Art.INK,12,2,12,5))
	note.size_flags_horizontal = SIZE_SHRINK_BEGIN
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 296
	note.hide()


func progress(done: int, total: int, sets: int, target: int, noun := "jars") -> void:
	_bar.max_value = maxi(total,1)
	_bar.value = done
	_count.text = number(done)+" / "+number(total)
	_sets.text = "%d / %d %s" % [sets,target,noun]


func balance(n: int) -> void:
	_currency.text = number(n)


func notify(msg: String, tint := Art.GOLD) -> void:
	# Keep a clear lane for the counters and the phone at 1280x720.
	var limit := 470. if _kind!="bedroom" else 628.
	var width := CuteUI.get_body_font().get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if width>limit else TextServer.AUTOWRAP_OFF
	message.custom_minimum_size.x = limit if width>limit else 0.
	message.text = msg
	(toast.get_theme_stylebox("panel") as StyleBoxFlat).border_color = tint
	toast.show()


func hint(title: String, action: String, dye: Color) -> void:
	prompt.visible = not (title.is_empty() and action.is_empty())
	main.text = title
	sub.text = action
	sub.visible = not action.is_empty()
	var line := prompt.get_theme_stylebox("panel") as StyleBoxFlat
	if line.border_color != dye: line.border_color = dye
	CuteUI.set_crosshair_accent(aim,dye if prompt.visible else accent)


func clear_hand() -> void:
	for child in tray.get_children():
		if child != held:
			tray.remove_child(child)
			child.queue_free()
	hand.hide()


func slot(active: bool, dye: Color, count: int) -> VBoxContainer:
	var card := PanelContainer.new()
	tray.add_child(card)
	var b := Art.box(Art.MILK if active else Color("573952"),Art.GOLD if active else dye,11,3 if active else 2,5,4)
	card.add_theme_stylebox_override("panel",b)
	card.mouse_filter = MOUSE_FILTER_IGNORE
	var col := VBoxContainer.new()
	col.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation",1)
	card.add_child(col)
	var amount := label(col,13,Art.INK if active else Art.MILK,true)
	amount.text = str(count)
	if active:
		var tab := ColorRect.new()
		tab.color = dye
		tab.custom_minimum_size = Vector2(28,4)
		tab.mouse_filter = MOUSE_FILTER_IGNORE
		col.add_child(tab)
	hand.show()
	return col
