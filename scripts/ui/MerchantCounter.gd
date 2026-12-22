extends CanvasLayer
## One counter layout for the three keepers. Purchases always go through GameState.
signal shop_closed()

const GOODS := preload("res://assets/textures/merchants/goods.svg")
const KEEPERS := ["Patch","Vesper","Captain Clink","Grandma White","Barnaby Quill","TIX-E"]
const TITLES := ["Patch's Sweet Shop","Vesper's Remedies","Captain Clink's Dive Shop","Grandma White's Notions","Barnaby's Moon & Moth","TIX-E's Prize Counter"]
const CURRENCY := ["Sugar Cubes","Crystals","Doubloons","Thimbles","Bookmarks","Tickets"]
const PORTRAITS := ["patch","vesper","clink","grandma_white","barnaby_quill","tixe"]
const GREET := [
	"I tried taking chocolate as payment once. Ate the profits.",
	"Gloves for the spills, a monocle for the shelves. What troubles you, Alice?",
	"Three pellets to a pack. Toss one with right click and watch who comes to supper.",
	"Come in, dearie, mind the buttons. A thimble for every one you put away.",
	"Hoo-hoo! Watch the rafters, Alice—the spellbooks have wings tonight.",
	"BEEP BOOP! Tickets in, upgrades out. Every prize you sink pays out, combos pay double!"
]
const STOCK := [
	["finger_pull","hand_scoop","helper_rats","rat_speed","tidy_aura","comfy_socks",
	"rat_buckets","lucky_shot","selective_grab","pet_distraction","spider_helpers"],
	["cigarettes","pour_gloves","crystal_sight","alchemist_boots","steady_tray","crystal_bonus"],
	["wide_net","swim_fins","net_basket","water_door"],
	["nimble_fingers","apron_pocket","teacup_scoop","spectacles","pocket_watch"],
	["armful_strap","book_cart","bookmark_magnet","reading_lantern","quell_chime","owl_assistants"],
	["prize_vac","prize_sack","bundle_bags","magnet_hoops","grippy_claw","tixe_helper"]
]
const DEPARTMENTS := [["Sorting","Helpers"],["Apothecary"],["Fish pellets","Dive gear"],["Notions"],["Bookshop"],["Upgrades"]]
const HINTS := {
	"finger_pull":"Hold LMB to collect a mix of different sweets.",
	"hand_scoop":"Scoop a whole pile of matching sweets at once.",
	"helper_rats":"Unlock a helper slot, then pat a rat with E to recruit it.",
	"rat_speed":"Feed the crew cheddar for faster trips and bigger loads.",
	"tidy_aura":"Pull dropped sweets into nearby matching piles.",
	"comfy_socks":"Move faster between the piles, jars and window.",
	"rat_buckets":"Give each rat a tiny pumpkin bucket for extra sweets.",
	"lucky_shot":"A lucky pick sends a sweet straight to its jar.",
	"selective_grab":"Pull matching sweets with LMB, up to half a scoop.",
	"pet_distraction":"Keep Mochi and Barnaby busy and your piles intact.",
	"spider_helpers":"Let spiders bundle matching sweets for easy picking.",
	"cigarettes":"Leave a pack by the door to send the wizard away in peace.",
	"pour_gloves":"Pour potions and swap hands faster.",
	"crystal_sight":"Spot matching vials from farther away.",
	"alchemist_boots":"Move faster between the library shelves.",
	"steady_tray":"Reach farther for vials on the shelves and floor.",
	"crystal_bonus":"Earn extra crystals for every purified pour into a giant vessel.",
	"wide_net":"Widen the catch radius to scoop up darting fish.",
	"swim_fins":"Swim faster through the main tank.",
	"net_basket":"Carry more fish between visits to the exhibits.",
	"water_door":"A door in the front glass. Walk right into the tank, no ladder.",
	"nimble_fingers":"Click a button and its matching neighbours come along too.",
	"apron_pocket":"Deeper pockets carry more buttons between the heaps and the hutch.",
	"teacup_scoop":"R scoops a handful of the kind you're looking at.",
	"spectacles":"Q makes every button of a kind glow, for longer.",
	"pocket_watch":"Wind it up and the White Rabbit puts buttons in their drawers.",
	"armful_strap":"Carry taller stacks of grimoires and scrolls in your arms.",
	"book_cart":"Expand the rolling mahogany cart. Press R to summon it.",
	"bookmark_magnet":"LMB pulls nearby matching volumes straight into your stack.",
	"reading_lantern":"Q illuminates matching tomes and guides you to their shelf.",
	"quell_chime":"A silver owl chime calms and lowers runaway flying tomes.",
	"owl_assistants":"Recruit cozy owlets to swoop and shelve claimed genres.",
	"prize_vac":"Hold LMB to vacuum prizes faster and from farther around.",
	"prize_sack":"Carry more prizes to the Sort-O-Tron in one trip.",
	"bundle_bags":"Toss several of the same prize at once. Bigger bundles, bigger payouts.",
	"magnet_hoops":"Near misses get pulled into the matching hoop.",
	"grippy_claw":"The claw grabs (and holds on to) jackpots more often.",
	"tixe_helper":"TIX-E works overtime, tossing bundles from the hopper for you."
}
const PALETTES := [
	["31142a","60203c","ff9467","ffd887","fff0da","a8314d"],
	["1f1736","463169","c6a6ff","ffe09e","f6edff","694294"],
	["0d2338","134761","79e4d8","ffd287","e2f6f4","116174"],
	["2e1a2c","5a3a6e","f7a8c4","ffe08a","fff4e8","8f4a6e"],
	["16241f","264237","5be296","ffd87a","f5f2e6","2e6e52"],
	["140c2e","35206e","4fe3ff","ffe45c","f2fbff","6b3fd6"]
]
var kind: int
var _base: Color
var _mid: Color
var _accent: Color
var _gold: Color
var _paper: Color
var _ink: Color
var _title: Label
var _balance: Label
var _dialogue: Label
var _portrait: TextureRect
var _close: Button
var _tabs: Array[Button] = []
var _shelf: Control
var _cards := {}
var _toss: Tween
var _case: Control
var _alcove: Arcade
var _call_strip: Control
var _timer: Label
var _started := 0
var _hangup: Button
var _location: Label


class Arcade extends Control:
	var kind: int
	var gold: Color
	var accent: Color
	var sky: Color

	func _draw() -> void:
		var c := Vector2(140,142)
		draw_circle(c,136,gold)
		draw_circle(c,132,sky)
		draw_rect(Rect2(4,142,272,142),sky)
		for side in [-1,1]:
			draw_line(Vector2(6 if side<0 else 274,142),Vector2(6 if side<0 else 274,284),gold,4)
		for i in 24:
			var v := Vector2.from_angle(PI+i*PI/24.)
			var w := Vector2.from_angle(PI+(i+1)*PI/24.)
			draw_colored_polygon(PackedVector2Array([c,c+v*128,c+w*128]),accent*Color(1,1,1,.065 if i%2==0 else .18))
			if i%2: draw_circle(c+v*123,2.4,gold)
		for i in 8:
			var p := Vector2(29 if i%2==0 else 251,120+19*i)
			var r := 8. if i%3==0 else 4.
			if kind==5:
				draw_rect(Rect2(p-Vector2(r,r*.6),Vector2(r*2,r*1.2)),gold)
				draw_circle(p,r*.25,accent)
			elif kind==3:
				draw_circle(p,r*.9,accent)
				for h in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
					draw_circle(p+h*r*.25,r*.12,sky)
			elif kind==2:
				draw_arc(p,r,0,TAU,18,accent,1.6,true)
				draw_circle(p+Vector2(2,-2),1.3,Color.WHITE)
			else:
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(3,0),p+Vector2(0,r),p+Vector2(-3,0)]),gold)
		if kind==1:
			draw_circle(Vector2(75,77),24,gold)
			draw_circle(Vector2(84,69),22,sky)
		if kind==0:
			for i in 9:
				draw_rect(Rect2(9+i*29,241,29,23),accent if i%2==0 else gold)
				draw_circle(Vector2(23+i*29,264),14.6,accent if i%2==0 else gold)


func _ready() -> void:
	layer = 25
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var colors: Array = PALETTES[kind]
	_base = Color(colors[0])
	_mid = Color(colors[1])
	_accent = Color(colors[2])
	_gold = Color(colors[3])
	_paper = Color(colors[4])
	_ink = Color(colors[5])
	_build()
	GameState.upgrades_changed.connect(refresh)
	match kind:
		0: GameState.coins_changed.connect(_money_changed)
		1: GameState.potion_crystals_changed.connect(_money_changed)
		2: GameState.doubloons_changed.connect(_money_changed)
		3: GameState.thimbles_changed.connect(_money_changed)
		4: GameState.bookmarks_changed.connect(_money_changed)
		5: GameState.tickets_changed.connect(_money_changed)


func _money_changed(_amount: int) -> void:
	refresh()


func _box(fill: Color, border: Color, radius: int, width := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box


func _put(parent: Node, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size


func _panel(parent: Node, rect: Rect2, fill: Color, edge: Color, r := 14) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _box(fill,edge,r))
	_put(parent,p,rect)
	return p


func _label(parent: Node, rect: Rect2, caption: String, points: int, color: Color, bold := false, center := false) -> Label:
	var l := Label.new()
	if bold: CuteUI.apply_display_font(l,points,color)
	else: CuteUI.apply_body_font(l,points,color)
	l.text = caption
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent,l,rect)
	return l


func _button(parent: Node, rect: Rect2, caption: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",CuteUI.get_body_font())
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_stylebox_override("normal",_box(_ink,_ink,10))
	b.add_theme_stylebox_override("hover",_box(_mid,_gold,10))
	b.add_theme_stylebox_override("pressed",_box(_base,_accent,10))
	b.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,_gold,10,3))
	b.add_theme_stylebox_override("disabled",_box(_paper.darkened(.11),_paper.darkened(.22),10))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,Color.WHITE)
	b.add_theme_color_override("font_disabled_color",_base.lightened(.14))
	_put(parent,b,rect)
	return b


func _texture(parent: Node, rect: Rect2, tex: Texture2D) -> TextureRect:
	var image := TextureRect.new()
	image.texture = tex
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(parent,image,rect)
	return image


func _badge(index: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = GOODS
	tex.region = Rect2((index%6)*128,floori(index/6.)*128,128,128)
	tex.filter_clip = true
	return tex


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(.04,.019,.09,.63)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var board := _panel(dim,Rect2(0,0,1156,636),_base,_gold,24)
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	_panel(board,Rect2(9,9,1138,618),Color.TRANSPARENT,_mid,18)
	_title = _label(board,Rect2(35,23,627,53),TITLES[kind],31,_paper,true)
	_panel(board,Rect2(677,24,258,52),_mid,_ink,26)
	var cur_tex: Texture2D = load("res://assets/textures/ui/icon_bookmark.png") if kind==4 else (_badge(29) if kind==5 else _badge(20+kind))
	_texture(board,Rect2(692,29,42,42),cur_tex)
	_balance = _label(board,Rect2(736,25,193,49),"",18,_gold,false,true)
	_close = _button(board,Rect2(952,26,174,47),"Leave   [T / Esc]")
	_close.pressed.connect(close_shop)
	_panel(board,Rect2(30,93,1096,2),_gold,_gold,0)
	_case = _panel(board,Rect2(16,103,300,517),Color("241833"),Color("f89bc6"),30)
	_panel(_case,Rect2(7,7,286,503),_mid,Color("482451"),24)
	_panel(_case,Rect2(298,64,5,52),_accent,_accent,2)
	_panel(_case,Rect2(-3,94,5,27),_accent,_accent,2)
	_panel(_case,Rect2(-3,128,5,27),_accent,_accent,2)
	_panel(_case,Rect2(98,497,104,4),_paper,_paper,2)
	_call_strip = Control.new()
	_put(board,_call_strip,Rect2(24,110,284,50))
	_panel(_call_strip,Rect2(92,3,100,18),Color("241833"),Color("241833"),9)
	_panel(_call_strip,Rect2(113,10,47,4),_mid,_mid,2)
	_panel(_call_strip,Rect2(170,9,6,6),Color("9ef6c6"),Color("9ef6c6"),3)
	for i in 4:
		_panel(_call_strip,Rect2(20+i*6,18-i*3,3,4+i*3),_paper,_paper,1)
	_panel(_call_strip,Rect2(240,10,23,12),Color("9ef6c6"),_paper,3)
	_panel(_call_strip,Rect2(263,13,2,6),_paper,_paper,1)
	_label(_call_strip,Rect2(15,29,254,23),"Alice   /   555-SORT",14,_paper,false,true)
	_timer = _label(board,Rect2(950,26,182,47),"",16,Color("aafad5"),false,true)
	_hangup = _button(board,Rect2(59,552,213,40),"End call   [T / Esc]")
	_hangup.add_theme_stylebox_override("normal",_box(Color("aa3154"),Color("ffafbf"),18))
	_hangup.pressed.connect(close_shop)
	var alcove := Arcade.new()
	_alcove = alcove
	alcove.kind = kind
	alcove.gold = _gold
	alcove.accent = _accent
	alcove.sky = _mid
	_put(board,alcove,Rect2(26,109,280,285))
	var keeper: String = PORTRAITS[kind]
	_portrait = _texture(alcove,Rect2(10,24,260,260),load("res://assets/textures/merchants/"+keeper+".png"))
	_portrait.pivot_offset = Vector2(130,260)
	_panel(board,Rect2(28,377,276,48),_mid,_gold,12)
	_label(board,Rect2(28,377,276,48),KEEPERS[kind],21,_gold,true,true)
	_dialogue = _label(board,Rect2(40,436,255,110),"",18,_paper,false,true)
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_location = _label(board,Rect2(30,566,272,32),["MIDNIGHT SWEETS","MOONLIT APOTHECARY","THE TIDE GALLERY","THE BUTTON PARLOUR","THE MOON & MOTH","THE PRIZE VAULT"][kind],14,_accent,false,true)
	var sections: Array = DEPARTMENTS[kind]
	for i in sections.size():
		if sections.size()==1:
			_label(board,Rect2(331,110,350,42),"Tools & curiosities",20,_accent,true)
			break
		var tab := _button(board,Rect2(329+i*178,111,166,40),sections[i])
		tab.pressed.connect(_select.bind(i))
		_tabs.append(tab)
	_label(board,Rect2(698,114,421,34),["Prices in Sugar Cubes","Prices in Crystals","Prices in Doubloons","Prices in Thimbles","Prices in Bookmarks","Prices in Tickets"][kind],16,_paper).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_shelf = Control.new()
	_put(board,_shelf,Rect2(328,167,798,438))


func _process(_delta: float) -> void:
	if not visible or not _case.visible: return
	var elapsed := int((Time.get_ticks_msec()-_started)*.001)
	_timer.text = "Connected     %02d:%02d" % [floori(elapsed/60.),elapsed%60]

func open_shop(at_counter := false) -> void:
	visible = true
	for part in [_case,_call_strip,_hangup]: part.visible = not at_counter
	_location.visible = at_counter
	_started = Time.get_ticks_msec()
	_alcove.position = Vector2(26,109) if at_counter else Vector2(61,162)
	_alcove.scale = Vector2.ONE if at_counter else Vector2(.75,.75)
	_title.text = TITLES[kind] if at_counter else ("Sorting Hotline  555-SORT" if kind==0 else "On call with "+KEEPERS[kind])
	_close.visible = at_counter
	_timer.visible = not at_counter
	_timer.text = "Connected     00:00"
	_select(0)


func close_shop() -> void:
	visible = false
	shop_closed.emit()


func _select(page: int) -> void:
	_dialogue.text = GREET[kind]
	if page==1:
		_dialogue.text = "Pat a rat with E after you hire it. They insist on a proper introduction." if kind==0 else "A wider net for the quick ones. A bigger basket for the long swim home."
	for i in _tabs.size():
		var tab := _tabs[i]
		tab.add_theme_stylebox_override("normal",_box(_accent if page==i else _mid,_accent if page==i else _mid,12))
		tab.add_theme_color_override("font_color",_base if page==i else _paper)
		tab.add_theme_color_override("font_focus_color",_base if page==i else _paper)
		tab.add_theme_stylebox_override("hover",_box(_mid,_accent if page==i else _gold,12))
	for node in _shelf.get_children():
		_shelf.remove_child(node)
		node.queue_free()
	_cards.clear()
	if kind==2 and page==0:
		for i in AquariumCatalog.FISH_SPECIES.size():
			_pellet(i,AquariumCatalog.FISH_SPECIES[i])
	else:
		var keys: Array = STOCK[kind]
		if kind==2:
			keys = ["water_door","wide_net","swim_fins","net_basket"]
		if kind==0:
			keys = ["finger_pull","hand_scoop","tidy_aura","comfy_socks","lucky_shot","selective_grab"] if page==0 else ["helper_rats","rat_speed","rat_buckets","spider_helpers","pet_distraction"]
		for i in keys.size(): _upgrade(i,keys[i])
		if kind==0 and page==1:
			_label(_shelf,Rect2(430,309,333,104),"The rats work the floor.\nThe spiders take the ceiling.",17,_accent,false,true)
	refresh()


func _pellet(i: int, sp: Dictionary) -> void:
	var key: String = sp.id
	var card := _panel(_shelf,Rect2((i%2)*405,floori(i/2.)*89,393,80),_paper,_accent)
	_texture(card,Rect2(9,4,78,72),load("res://assets/textures/merchants/"+key+".png"))
	_label(card,Rect2(95,10,201,27),sp.name,15,_base,true)
	var stock := _label(card,Rect2(95,38,201,29),"",14,_ink)
	var buy := _button(card,Rect2(298,17,83,46),"")
	buy.pressed.connect(_buy.bind(key))
	_cards[key] = {"buy":buy,"state":stock,"pellet":sp}


func _definition(key: String) -> Dictionary:
	match kind:
		0: return GameState.UPGRADE_DEFS[key]
		1: return GameState.POTION_UPGRADE_DEFS[key]
		3: return GameState.BUTTON_UPGRADE_DEFS[key]
		4: return GameState.BOOKSHOP_UPGRADE_DEFS[key]
		5: return GameState.PRIZE_UPGRADE_DEFS[key]
	return GameState.AQUARIUM_UPGRADE_DEFS[key]


func _upgrade(i: int, key: String) -> void:
	var info := _definition(key)
	var wide: bool = kind==2 and (STOCK[kind] as Array).size() <= 3
	var rect := Rect2(0,i*149,798,137) if wide else Rect2((i%2)*405,floori(i/2.)*149,393,137)
	var card := _panel(_shelf,rect,_paper,_accent)
	var icon_id: int
	if kind == 4:
		var book_icons := [1, 6, 8, 13, 15, 28]
		icon_id = book_icons[clampi(STOCK[4].find(key), 0, book_icons.size() - 1)]
	else:
		icon_id = [0,11,17,24,0,30][kind] + STOCK[kind].find(key)
	var offset := 113 if wide else 81
	var icon_rect := Rect2(15,23,89,89) if wide else Rect2(9,12,65,65)
	_texture(card,icon_rect,load("res://assets/textures/merchants/water_door.svg") if key == "water_door" else _badge(icon_id))
	_label(card,Rect2(offset,10,rect.size.x-offset-6,26),info.name,16,_base,true)
	var desc := _label(card,Rect2(offset,39,rect.size.x-offset-12,40),"",15,_base.lightened(.13))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size = Vector2(480 if wide else rect.size.x-offset-12,40)
	desc.text = HINTS[key]
	var stock := _label(card,Rect2(offset if wide else 15,86,254,39),"",14,_ink)
	var buy := _button(card,Rect2(621,42,154,52) if wide else Rect2(rect.size.x-117,85,104,40),"")
	buy.pressed.connect(_buy.bind(key))
	_cards[key] = {"buy":buy,"state":stock}


func _wallet() -> int:
	return [GameState.sugar_coins,GameState.potion_crystals,GameState.aquarium_doubloons,GameState.button_thimbles,GameState.book_bookmarks,GameState.prize_tickets][kind]


func _level(key: String) -> int:
	var upgrades: Dictionary = [GameState.upgrades,GameState.potion_upgrades,GameState.aquarium_upgrades,GameState.button_upgrades,GameState.bookshop_upgrades,GameState.prize_upgrades][kind]
	return int(upgrades.get(key,0))


func _cost(key: String) -> int:
	match kind:
		0: return GameState.get_upgrade_cost(key)
		1: return GameState.get_potion_upgrade_cost(key)
		3: return GameState.get_button_upgrade_cost(key)
		4: return GameState.get_bookshop_upgrade_cost(key)
		5: return GameState.get_prize_upgrade_cost(key)
	return GameState.get_aquarium_upgrade_cost(key)


func refresh() -> void:
	if not visible: return
	var cash := _wallet()
	_balance.text = "%d %s" % [cash,CURRENCY[kind]]
	for key in _cards:
		var entry: Dictionary = _cards[key]
		var buy: Button = entry.buy
		var stock: Label = entry.state
		var cost: int
		if entry.has("pellet"):
			cost = entry.pellet.pellet_cost
			stock.text = "Pack of 3    /    %d held" % GameState.get_pellet_count(key)
		else:
			var info := _definition(key)
			var level := _level(key)
			var labels: Array = info.values_label
			if key == "selective_grab":
				labels = labels.duplicate()
				labels[-1] = "Half a scoop"
			cost = _cost(key)
			stock.text = "Lv %d/%d    %s" % [level,info.max,labels[level]]
			if cost >= 0: stock.text += "  \u2192  "+str(labels[level+1])

			if int(info.max)==1: stock.text = "Permanent upgrade" if cost>=0 else "Already equipped"
		buy.text = "Buy  %d" % cost if cost>=0 else "Owned"
		buy.disabled = cost<0 or cash<cost
		buy.tooltip_text = ""
		if cost>=0:
			buy.tooltip_text = "Buy for %d %s" % [cost,CURRENCY[kind]] if cash>=cost else "Need %d more %s" % [cost-cash,CURRENCY[kind]]


func _buy(key: String) -> void:
	var entry: Dictionary = _cards[key]
	if entry.buy.disabled: return
	var bought := false
	var reply := ""
	if entry.has("pellet"):
		bought = GameState.buy_fish_pellet(key,entry.pellet.pellet_cost,3)
		reply = "Three %s pellets, ready to toss. Use the wheel to pick your bait." % entry.pellet.name
	else:
		match kind:
			0: bought = GameState.buy_upgrade(key)
			1: bought = GameState.buy_potion_upgrade(key)
			2: bought = GameState.buy_aquarium_upgrade(key)
			3: bought = GameState.buy_button_upgrade(key)
			4: bought = GameState.buy_bookshop_upgrade(key)
			5: bought = GameState.buy_prize_upgrade(key)
		reply = "%s is yours, Alice." % _definition(key).name
		match key:
			"helper_rats": reply = "One more spot on the crew! Pat a rat with E to recruit it."
			"rat_buckets": reply = "Each rat can carry %d sweets now. Mind the tails!" % GameState.get_rat_bucket_capacity()
			"spider_helpers": reply = "Look up! Each web can hold %d sweets. Show a spider a sweet with E to pick what she webs." % GameState.get_spider_bundle_size()
			"selective_grab": reply = "Hold LMB near a pile to pull up to %d matching sweets." % GameState.get_selective_grab_limit()
			"cigarettes": reply = "I've left the pack on the table. Let's hope he takes the hint."
			"net_basket": reply = "Room for %d fish. Don't forget to come up for air." % GameState.get_aquarium_basket_cap()
			"water_door": reply = "There's a door in the front glass now. Walk right in. The water knows to stay put."
			"nimble_fingers": reply = "Quick fingers! Up to %d matching buttons come along with every pick." % GameState.get_button_pull_count()
			"apron_pocket": reply = "There. Room for %d buttons in those pockets now." % GameState.get_button_hand_capacity()
			"teacup_scoop": reply = "Mind you don't drink from it. %d buttons to a scoop." % GameState.get_button_scoop_cap()
			"spectacles": reply = "My old reading glasses. Press Q and look for the glow, dearie."
			"pocket_watch": reply = "He's always late, but he does hurry. Watch him go!"
			"armful_strap": reply = "Buckled snug! You can carry %d volumes in your arms now." % GameState.get_book_hand_capacity()
			"book_cart": reply = "More walnut shelving on the trolley—holds %d books! Press R to call it." % GameState.get_book_cart_capacity()
			"bookmark_magnet": reply = "A clever brass clasp! Up to %d matching volumes leap into your stack." % GameState.get_book_pull_count()
			"reading_lantern": reply = "Moon-moth glass! Press Q and matching tomes will glow for %ds." % int(GameState.get_book_lantern_duration())
			"quell_chime": reply = "Hear that silver note? The runaway spellbooks are already fluttering lower."
			"owl_assistants": reply = "Hoo-hoo! %d owlet helper(s) now swooping to shelve claimed genres!" % GameState.get_book_owl_count()
			"prize_vac": reply = "VRRRMMM! %d prizes a second now. Mind your socks!" % int(GameState.get_prize_vac_rate())
			"prize_sack": reply = "A bigger sack! Room for %d prizes." % GameState.get_prize_sack_capacity()
			"bundle_bags": reply = "Up to %d of a kind in every toss. Combo city!" % GameState.get_prize_bundle_size()
			"magnet_hoops": reply = "Hoops are magnetized. Close counts now!"
			"grippy_claw": reply = "Grippy grippy! The claws should hold on tighter now."
			"tixe_helper": reply = "Overtime approved! I'll toss from the hopper while you vacuum. BEEP!"
	if bought:
		_dialogue.text = reply
		SoundManager.play_sfx("upgrade_buy",1.0,-3.0)
		if _toss: _toss.kill()
		_toss = create_tween()
		_toss.tween_property(_portrait,"rotation",-.073,.09)
		_toss.tween_property(_portrait,"rotation",0.,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		refresh()
