class_name AliceComputerUI
extends CanvasLayer

## Alice's Full-Screen Retro Y2K CRT Desktop!
##  - Desktop Wallpaper: Gothic Hello Kitty holding a gleaming clean silver knife (NO BLOOD!)
##  - MXN Messenger (classic MSN-inspired chat app) with 3 goth friends + live quick replies!
##  - GothMail (Email client) with 2 University Acceptance Letters + sweet emails from Jack (at Blackwood State)!

signal closed_computer()

const HOT_PINK := Color(1.0, 0.18, 0.58)
const WIN_BG := Color(0.95, 0.93, 0.97)
const WIN_DARK := Color(0.14, 0.08, 0.20)
const TITLE_BAR := Color(0.24, 0.10, 0.34)

var _window_container: Control
var _mxn_window: PanelContainer
var _mail_window: PanelContainer
var _mxn_chat_box: VBoxContainer
var _mxn_scroll: ScrollContainer
var _mxn_reply_bar: HBoxContainer
var _mxn_active_idx: int = 0
var _mxn_replied: Dictionary = {}

var _mail_subject: Label
var _mail_meta: Label
var _mail_body: RichTextLabel
var _mail_read: Dictionary = {}

var _chats: Array[Dictionary] = [
	{
		"handle": "xX_RavenDark_Xx",
		"status": "♫ Velvet Crypt - Crimson Lace",
		"messages": [
			["Raven", "ugh my mom literally just lectured me for 40 minutes about my grades and my eyeliner lol"],
			["Alice", "classic. mine threatened to throw out my platform boots yesterday"],
			["Raven", "WAIT did you see Velvet Crypt just dropped the tracklist for Crimson Lace?? midnight release!!"],
			["Alice", "YES i already pre-saved it, that teaser riff sounded insane"],
			["Raven", "also ep 14 of Obsidian Seraph ruined my whole week, no spoilers if u havent watched yet"],
		],
		"quick_replies": [
			["I just finished ep 14!! That ending??", "RIGHT?! i literally stared at my ceiling for an hour after"],
			["Stay up for the Velvet Crypt drop?", "100% yes, blasting it on headphones at 12:01"],
		],
	},
	{
		"handle": "Mika_BatWings",
		"status": "watching Obsidian Seraph ★",
		"messages": [
			["Mika", "tell me why mr henderson assigned a 6 page essay TWO WEEKS before senior finals"],
			["Alice", "he genuinely hates joy"],
			["Mika", "fr. anyway i'm procrastinating by rewatching Obsidian Seraph from ep 1"],
			["Mika", "are we still hitting the mall saturday? i need new safety pins and fingerless gloves"],
		],
		"quick_replies": [
			["Yes!! Mall Saturday is mandatory", "yesss okay bringing my allowance, see u then <3"],
			["Only if we stop by the record shop too", "obviously, we're getting that new metal vinyl"],
		],
	},
	{
		"handle": "Skull_Ribbon99",
		"status": "grounded again :/",
		"messages": [
			["Chloe", "my dad saw the hot pink streak in my bangs and grounded me from the car for a week"],
			["Alice", "nooo it looked so good tho!!"],
			["Chloe", "ty!! worth it tbh. hey did you get any college letters back yet?"],
			["Chloe", "kinda terrified we're actually graduating soon ngl"],
		],
		"quick_replies": [
			["Got two acceptances!! Still deciding", "OMG CONGRATS ALICE!! proud of u, dont forget us when ur famous"],
			["Same, lowkey feels unreal", "fr we're gonna survive tho, goth girls always do"],
		],
	},
]

const EMAILS: Array[Dictionary] = [
	{
		"id": "blackwood_accept",
		"from": "Office of Admissions <admissions@blackwood.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Today, 9:14 AM",
		"subject": "Congratulations, Alice! Welcome to Blackwood State University",
		"body": "Dear Alice,\n\nOn behalf of the Admissions Committee, it is our pleasure to offer you admission to Blackwood State University for the upcoming Fall semester!\n\nYour portfolio, essays, and academic record stood out to our reviewers. We believe your creativity and thoughtful perspective will thrive on our campus.\n\nPlease review your admitted student checklist in your portal and confirm your enrollment decision by May 1st.\n\nCongratulations again — we can't wait to welcome you to Blackwood!\n\nWarm regards,\nDean Rebecca Lin\nOffice of Undergraduate Admissions\nBlackwood State University",
	},
	{
		"id": "jack_2",
		"from": "Jack Morales <jack.m@blackwood.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Today, 1:42 PM",
		"subject": "Re: Did you hear back yet??",
		"body": "Hey Alice,\n\nA bunch of people on campus said Blackwood sent out the Fall decision batch this morning — did you get yours yet?? Keeping my fingers crossed so hard over here.\n\nSeriously though, no pressure at all on where you end up picking. I know you applied to some awesome places and you should go wherever feels right for you. Just figured I'd say... if you do end up coming to Blackwood, there's this tiny vinyl & coffee place two blocks off campus I've been saving to show you, and a quiet spot on the library terrace with the best sunset view.\n\nHonestly I'd just be really, really glad to see your face again. Let me know when you get a minute!\n\n- Jack",
	},
	{
		"id": "ravencrest_accept",
		"from": "Ravencrest University <admissions@ravencrest.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Yesterday, 4:05 PM",
		"subject": "Offer of Admission — Ravencrest University Class of Fall",
		"body": "Dear Alice,\n\nCongratulations! We are delighted to inform you that you have been accepted to Ravencrest University for the upcoming academic year.\n\nIn recognition of your strong application and visual arts submission, you have also been awarded the Ravencrest Creative Merit Scholarship ($4,500/year, renewable).\n\nTake your time exploring your options — we would be thrilled to have you join our community this Fall.\n\nBest wishes,\nRavencrest University Admissions",
	},
	{
		"id": "jack_1",
		"from": "Jack Morales <jack.m@blackwood.edu>",
		"to": "alice.v@gothmail.net",
		"date": "4 days ago",
		"subject": "Blackwood update + how are you?",
		"body": "Hey Al,\n\nSorry it took me a few days to write back, midterms were brutal this week. I'm finally surviving on iced coffee and sheer stubbornness.\n\nI honestly love it here at Blackwood way more than I expected. My dorm hallway is full of weird art majors, the late-night campus radio actually plays decent punk and metal, and nobody even blinks if you wear all black to an 8 AM lecture.\n\nStill feels kinda weird walking around campus without you roasting everyone's outfits beside me though. I really miss hanging out with you, Alice. Hope senior year isn't driving you too crazy.\n\nWrite back whenever you're free!\n- Jack",
	},
	{
		"id": "northshore_status",
		"from": "Northshore College <apply@northshore.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Last week",
		"subject": "Your Northshore College Application Status",
		"body": "Dear Alice,\n\nThank you for applying to Northshore College. Due to a record number of applications this year, we have placed your application on our Spring Priority Waitlist.\n\nIf you wish to remain on the waitlist, please reply via your student portal within 14 days.\n\nSincerely,\nNorthshore College Admissions",
	},
]


func _ready() -> void:
	layer = 40
	visible = false
	_build_ui()


func open_computer() -> void:
	visible = true
	_show_app("desktop")
	SoundManager.play_sfx("phone_dial", 1.15, -6.0)


func close_computer() -> void:
	visible = false
	closed_computer.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close_computer()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# Dark CRT monitor outer bezel framing the full-view screen!
	var bezel := ColorRect.new()
	bezel.set_anchors_preset(Control.PRESET_FULL_RECT)
	bezel.color = Color(0.06, 0.04, 0.08, 0.96)
	add_child(bezel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	bezel.add_child(margin)

	var monitor_frame := PanelContainer.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.10, 0.06, 0.14)
	msb.border_color = HOT_PINK
	msb.set_border_width_all(4)
	msb.set_corner_radius_all(18)
	msb.content_margin_left = 4
	msb.content_margin_right = 4
	msb.content_margin_top = 4
	msb.content_margin_bottom = 4
	monitor_frame.add_theme_stylebox_override("panel", msb)
	margin.add_child(monitor_frame)

	var screen_root := Control.new()
	screen_root.clip_contents = true
	monitor_frame.add_child(screen_root)

	# 1. GOTHIC HELLO KITTY WALLPAPER (holding clean silver knife, NO BLOOD!)
	var wp := TextureRect.new()
	wp.set_anchors_preset(Control.PRESET_FULL_RECT)
	wp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/textures/ui/wallpaper_goth_kitty.png"):
		wp.texture = load("res://assets/textures/ui/wallpaper_goth_kitty.png")
	screen_root.add_child(wp)

	# 2. DESKTOP SHORTCUT ICONS (Left Column)
	var icons_col := VBoxContainer.new()
	icons_col.position = Vector2(24, 24)
	icons_col.add_theme_constant_override("separation", 18)
	screen_root.add_child(icons_col)

	icons_col.add_child(_make_desktop_icon("💬", "MXN\nMessenger", Color(0.28, 0.86, 0.56), func():
		SoundManager.play_sfx("mxn_chime", 1.0, -5.0)
		_show_app("mxn")
	))
	icons_col.add_child(_make_desktop_icon("✉", "GothMail\n(5 Inbox)", HOT_PINK, func():
		SoundManager.play_sfx("candy_pickup", 1.1, -6.0)
		_show_app("mail")
	))

	# 3. APPLICATION WINDOWS AREA
	_window_container = Control.new()
	_window_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window_container.offset_bottom = -46
	_window_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_root.add_child(_window_container)

	_build_mxn_window()
	_build_mail_window()

	# 4. RETRO Y2K TASKBAR AT BOTTOM
	var taskbar := PanelContainer.new()
	taskbar.anchor_left = 0.0
	taskbar.anchor_right = 1.0
	taskbar.anchor_top = 1.0
	taskbar.anchor_bottom = 1.0
	taskbar.offset_top = -44
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.14, 0.07, 0.22, 0.96)
	tsb.border_color = HOT_PINK
	tsb.border_width_top = 2
	tsb.content_margin_left = 10
	tsb.content_margin_right = 12
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	taskbar.add_theme_stylebox_override("panel", tsb)
	screen_root.add_child(taskbar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	taskbar.add_child(th)

	var start_b := Button.new()
	start_b.text = "♥ AliceOS"
	CuteUI.style_pill_button(start_b, HOT_PINK, Color(1.0, 0.72, 0.88), Color.WHITE, 13)
	start_b.pressed.connect(func(): _show_app("desktop"))
	th.add_child(start_b)

	var mxn_tb := Button.new()
	mxn_tb.text = "💬 MXN Messenger"
	CuteUI.style_pill_button(mxn_tb, Color(0.24, 0.14, 0.34), Color(0.60, 0.36, 0.78), Color.WHITE, 12)
	mxn_tb.pressed.connect(func(): _show_app("mxn"))
	th.add_child(mxn_tb)

	var mail_tb := Button.new()
	mail_tb.text = "✉ GothMail"
	CuteUI.style_pill_button(mail_tb, Color(0.24, 0.14, 0.34), Color(0.60, 0.36, 0.78), Color.WHITE, 12)
	mail_tb.pressed.connect(func(): _show_app("mail"))
	th.add_child(mail_tb)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(sp)

	var clock := Label.new()
	clock.text = "10:42 PM  •  CRT-2004"
	CuteUI.apply_body_font(clock, 12, Color(0.95, 0.78, 0.90))
	th.add_child(clock)

	var exit_b := Button.new()
	exit_b.text = "✕ Stand Up [Esc]"
	CuteUI.style_pill_button(exit_b, Color(0.74, 0.16, 0.34), Color(1.0, 0.60, 0.74), Color.WHITE, 12)
	exit_b.pressed.connect(close_computer)
	th.add_child(exit_b)


func _make_desktop_icon(glyph: String, label_txt: String, badge_col: Color, cb: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(96, 86)
	btn.text = "%s\n%s" % [glyph, label_txt]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.06, 0.18, 0.78)
	sb.border_color = badge_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", sb)
	var hsb := sb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color(0.24, 0.10, 0.32, 0.92)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)
	CuteUI.apply_body_font(btn, 12, Color(1.0, 0.94, 0.98))
	btn.pressed.connect(cb)
	return btn


func _make_app_window(title: String, accent: Color, w_frac: float, h_frac: float) -> Array:
	var win := PanelContainer.new()
	win.anchor_left = (1.0 - w_frac) * 0.5 + 0.04
	win.anchor_right = win.anchor_left + w_frac
	win.anchor_top = (1.0 - h_frac) * 0.5
	win.anchor_bottom = win.anchor_top + h_frac
	var sb := StyleBoxFlat.new()
	sb.bg_color = WIN_BG
	sb.border_color = accent
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	win.add_theme_stylebox_override("panel", sb)
	win.visible = false
	_window_container.add_child(win)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	win.add_child(vbox)

	# Retro Title Bar
	var bar := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = TITLE_BAR
	bsb.corner_radius_top_left = 9
	bsb.corner_radius_top_right = 9
	bsb.content_margin_left = 12
	bsb.content_margin_right = 8
	bsb.content_margin_top = 6
	bsb.content_margin_bottom = 6
	bar.add_theme_stylebox_override("panel", bsb)
	vbox.add_child(bar)

	var bh := HBoxContainer.new()
	bar.add_child(bh)
	var tlbl := Label.new()
	tlbl.text = title
	tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CuteUI.apply_display_font(tlbl, 15, Color(1.0, 0.90, 0.96))
	bh.add_child(tlbl)

	var xbtn := Button.new()
	xbtn.text = "✕"
	CuteUI.style_pill_button(xbtn, HOT_PINK, Color(1.0, 0.72, 0.88), Color.WHITE, 12)
	xbtn.pressed.connect(func(): win.visible = false)
	bh.add_child(xbtn)

	var body := MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("margin_left", 10)
	body.add_theme_constant_override("margin_right", 10)
	body.add_theme_constant_override("margin_top", 8)
	body.add_theme_constant_override("margin_bottom", 8)
	vbox.add_child(body)
	return [win, body]


func _build_mxn_window() -> void:
	var res := _make_app_window("💬 MXN Messenger — ~*xX_Alice_Xx*~ (Online)", Color(0.32, 0.84, 0.62), 0.74, 0.78)
	_mxn_window = res[0]
	var body: MarginContainer = res[1]

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	body.add_child(split)

	# Left: Buddy List
	var buddy_panel := PanelContainer.new()
	buddy_panel.custom_minimum_size = Vector2(215, 0)
	var bp_sb := StyleBoxFlat.new()
	bp_sb.bg_color = Color(0.90, 0.87, 0.95)
	bp_sb.border_color = Color(0.68, 0.56, 0.82)
	bp_sb.set_border_width_all(2)
	bp_sb.set_corner_radius_all(8)
	bp_sb.content_margin_left = 8
	bp_sb.content_margin_right = 8
	bp_sb.content_margin_top = 8
	bp_sb.content_margin_bottom = 8
	buddy_panel.add_theme_stylebox_override("panel", bp_sb)
	split.add_child(buddy_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	buddy_panel.add_child(bv)

	var hdr := Label.new()
	hdr.text = "● Online Friends (3)"
	CuteUI.apply_display_font(hdr, 13, Color(0.16, 0.56, 0.34))
	bv.add_child(hdr)

	for i in range(_chats.size()):
		var c: Dictionary = _chats[i]
		var idx := i
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "🟢 %s\n   %s" % [c["handle"], c["status"]]
		CuteUI.style_pill_button(b, Color(1.0, 0.98, 1.0), Color(0.76, 0.60, 0.88), WIN_DARK, 11)
		b.pressed.connect(func():
			SoundManager.play_sfx("candy_pickup", 1.15, -7.0)
			_open_mxn_chat(idx)
		)
		bv.add_child(b)

	# Right: Active Chat Conversation + Quick Reply Bar
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	split.add_child(right)

	var chat_frame := PanelContainer.new()
	chat_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cf_sb := StyleBoxFlat.new()
	cf_sb.bg_color = Color(0.99, 0.98, 1.0)
	cf_sb.border_color = Color(0.74, 0.62, 0.86)
	cf_sb.set_border_width_all(2)
	cf_sb.set_corner_radius_all(8)
	cf_sb.content_margin_left = 10
	cf_sb.content_margin_right = 10
	cf_sb.content_margin_top = 8
	cf_sb.content_margin_bottom = 8
	chat_frame.add_theme_stylebox_override("panel", cf_sb)
	right.add_child(chat_frame)

	_mxn_scroll = ScrollContainer.new()
	_mxn_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_frame.add_child(_mxn_scroll)

	_mxn_chat_box = VBoxContainer.new()
	_mxn_chat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mxn_chat_box.add_theme_constant_override("separation", 6)
	_mxn_scroll.add_child(_mxn_chat_box)

	_mxn_reply_bar = HBoxContainer.new()
	_mxn_reply_bar.add_theme_constant_override("separation", 8)
	right.add_child(_mxn_reply_bar)

	_open_mxn_chat(0)


func _open_mxn_chat(idx: int) -> void:
	_mxn_active_idx = idx
	for c in _mxn_chat_box.get_children():
		c.queue_free()
	for c in _mxn_reply_bar.get_children():
		c.queue_free()

	var chat: Dictionary = _chats[idx]
	var title_l := Label.new()
	title_l.text = "Chatting with %s  —  %s" % [chat["handle"], chat["status"]]
	CuteUI.apply_display_font(title_l, 13, Color(0.50, 0.14, 0.46))
	_mxn_chat_box.add_child(title_l)

	for msg in chat["messages"]:
		var who: String = msg[0]
		var txt: String = msg[1]
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s says:\n   %s" % [who, txt]
		var col := Color(0.84, 0.12, 0.48) if who == "Alice" else Color(0.18, 0.14, 0.28)
		CuteUI.apply_body_font(lbl, 13, col)
		_mxn_chat_box.add_child(lbl)

	if not _mxn_replied.get(idx, false):
		for rep in chat["quick_replies"]:
			var alice_line: String = rep[0]
			var friend_line: String = rep[1]
			var rb := Button.new()
			rb.text = "Send: \"%s\"" % alice_line
			rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			CuteUI.style_pill_button(rb, Color(0.98, 0.86, 0.94), HOT_PINK, WIN_DARK, 11)
			rb.pressed.connect(func():
				_mxn_replied[idx] = true
				chat["messages"].append(["Alice", alice_line])
				chat["messages"].append([str(chat["handle"]).split("_")[1] if "_" in str(chat["handle"]) else "Friend", friend_line])
				SoundManager.play_sfx("mxn_chime", 1.06, -4.0)
				_open_mxn_chat(idx)
			)
			_mxn_reply_bar.add_child(rb)
	else:
		var done_l := Label.new()
		done_l.text = "✓ Reply sent!"
		CuteUI.apply_body_font(done_l, 12, Color(0.28, 0.56, 0.36))
		_mxn_reply_bar.add_child(done_l)


func _build_mail_window() -> void:
	var res := _make_app_window("✉ GothMail — alice.v@gothmail.net", HOT_PINK, 0.82, 0.82)
	_mail_window = res[0]
	var body: MarginContainer = res[1]

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	body.add_child(split)

	# Left: Inbox List
	var inbox_scroll := ScrollContainer.new()
	inbox_scroll.custom_minimum_size = Vector2(275, 0)
	split.add_child(inbox_scroll)

	var inbox_v := VBoxContainer.new()
	inbox_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inbox_v.add_theme_constant_override("separation", 6)
	inbox_scroll.add_child(inbox_v)

	for i in range(EMAILS.size()):
		var em: Dictionary = EMAILS[i]
		var idx := i
		var eb := Button.new()
		eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		eb.clip_text = true
		var sender_short := str(em["from"]).split("<")[0].strip_edges()
		eb.text = "★ %s\n%s\n%s" % [sender_short, em["subject"], em["date"]]
		CuteUI.style_pill_button(eb, Color(1.0, 0.96, 0.99), Color(0.84, 0.52, 0.72), WIN_DARK, 11)
		eb.pressed.connect(func():
			SoundManager.play_sfx("candy_pickup", 1.05, -7.0)
			_open_email(idx)
		)
		inbox_v.add_child(eb)

	# Right: Email Reader Pane
	var reader := PanelContainer.new()
	reader.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(1.0, 0.99, 1.0)
	rsb.border_color = Color(0.82, 0.58, 0.76)
	rsb.set_border_width_all(2)
	rsb.set_corner_radius_all(8)
	rsb.content_margin_left = 14
	rsb.content_margin_right = 14
	rsb.content_margin_top = 12
	rsb.content_margin_bottom = 12
	reader.add_theme_stylebox_override("panel", rsb)
	split.add_child(reader)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	reader.add_child(rv)

	_mail_subject = Label.new()
	_mail_subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_display_font(_mail_subject, 16, Color(0.24, 0.08, 0.28))
	rv.add_child(_mail_subject)

	_mail_meta = Label.new()
	_mail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CuteUI.apply_body_font(_mail_meta, 12, Color(0.46, 0.28, 0.44))
	rv.add_child(_mail_meta)

	var sep := HSeparator.new()
	rv.add_child(sep)

	_mail_body = RichTextLabel.new()
	_mail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mail_body.add_theme_color_override("default_color", Color(0.16, 0.12, 0.22))
	_mail_body.add_theme_font_size_override("normal_font_size", 14)
	rv.add_child(_mail_body)

	_open_email(0)


func _open_email(idx: int) -> void:
	var em: Dictionary = EMAILS[idx]
	_mail_read[em["id"]] = true
	_mail_subject.text = str(em["subject"])
	_mail_meta.text = "From: %s\nTo: %s   •   %s" % [em["from"], em["to"], em["date"]]
	_mail_body.text = str(em["body"])


func _show_app(app_name: String) -> void:
	_mxn_window.visible = (app_name == "mxn")
	_mail_window.visible = (app_name == "mail")
