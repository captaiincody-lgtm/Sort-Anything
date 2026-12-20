class_name AliceComputerUI
extends CanvasLayer

signal closed_computer()
const Art := preload("res://scripts/ui/NightArt.gd")
const Inbox := preload("res://scripts/ui/AliceInbox.gd")
const Library := preload("res://scripts/ui/AliceMusic.gd")
const Style := preload("res://scripts/ui/RibbonArt.gd")
const APPS := ["mxn","mail","music","folder"]
const Files := preload("res://scripts/ui/AliceFiles.gd")
var _files: Files
const TITLES := ["MXN Messenger","GothMail","My Music","My Files"]
const COLORS := [Art.SKY,Art.PINK,Art.GOLD,Art.SKY]
const MID := Color("442e59")
const PALE := Color("e7dafa")
const PAPER := Color("fff6ec")
var _desktop: Control
var _window: Panel
var _badge: Label
var _status: Label
var _tabs: Array[Button] = []
var _app := ""
var _index := [0,0,0,0]
var _tracks := Library.VINYL_TRACKS + Library.DOWNLOADS
var _playing := -1
var _speaker: AudioStreamPlayer
var _time: Label
var _seek: HSlider
var _play_button: Button
var _disc: Art
var _meter: Control
var _spectrum: AudioEffectSpectrumAnalyzerInstance

# Draw the same skyline and shortcuts once on the physical CRT, even at the title screen.
static func mount_display(crt: Node3D) -> void:
	var screen := SubViewport.new()
	screen.disable_3d = true
	screen.size = Vector2i(1280,720)
	screen.render_target_update_mode = SubViewport.UPDATE_ONCE
	crt.add_child(screen)
	var wallpaper := Art.new("city")
	screen.add_child(wallpaper)
	wallpaper.size = Vector2(1280,720)
	for i in APPS.size():
		var icon := Art.new(APPS[i])
		wallpaper.add_child(icon)
		icon.position = Vector2(50,80+i*172)
		icon.size = Vector2(114,114)
	var glass := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.333,.206)*1.18
	glass.position = Vector3(.04,.259,.144)*1.18
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_texture = screen.get_texture()
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mesh.material = glow
	glass.mesh = mesh
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crt.add_child(glass)

var _list_scroll := [0,0,0,0]
var _list: ScrollContainer
var _log: ScrollContainer

func _put(parent: Node, control: Control, rect: Rect2) -> void:
	parent.add_child(control)
	control.position = rect.position
	control.size = rect.size

func _panel(parent: Node, rect: Rect2, color: Color, edge := Art.INK, radius := 10) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",Style.box(color,edge,radius,2))
	_put(parent,p,rect)
	return p

func _art(parent: Node, rect: Rect2, id: String, idx := 0) -> Art:
	var icon := Art.new(id,idx)
	_put(parent,icon,rect)
	return icon

func _label(parent: Node, rect: Rect2, txt: String, pt := 16, color := Art.INK, bold := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if bold: CuteUI.apply_display_font(l,pt,color)
	else: CuteUI.apply_body_font(l,pt,color)
	_put(parent,l,rect)
	return l

func _button(parent: Node, rect: Rect2, txt: String, cb: Callable, color := MID) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ink := Art.INK if color.get_luminance()>.29 else PAPER
	CuteUI.apply_body_font(btn,16,ink)
	for key in ["font_hover_color","font_pressed_color","font_focus_color"]:
		btn.add_theme_color_override(key,ink)
	btn.add_theme_stylebox_override("normal",Style.box(color,Art.INK,7,2))
	btn.add_theme_stylebox_override("hover",Style.box(color.lightened(.12),Art.GOLD,7,2))
	btn.add_theme_stylebox_override("pressed",Style.box(color.darkened(.12),Art.INK,7,2))
	btn.add_theme_stylebox_override("focus",Style.box(Color.TRANSPARENT,Art.GOLD,7,2))
	btn.pressed.connect(cb)
	_put(parent,btn,rect)
	return btn

func _ready() -> void:
	layer = 40
	visible = false
	_spectrum = AudioServer.get_bus_effect_instance(AudioServer.get_bus_index("Music"),1)
	_speaker = AudioStreamPlayer.new()
	_speaker.bus = "Music"
	_speaker.finished.connect(_skip.bind(1))
	add_child(_speaker)
	_desktop = Art.new("city")
	add_child(_desktop)
	_desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desktop.mouse_filter = Control.MOUSE_FILTER_STOP
	var bar := _panel(_desktop,Rect2(),Art.INK,Art.INK,0)
	bar.anchor_right = 1.
	bar.offset_bottom = 49
	_art(bar,Rect2(19,3,43,43),"cat")
	_label(bar,Rect2(71,0,126,49),"AliceOS",24,Art.PINK,true)
	_label(bar,Rect2(197,1,280,47),"xX_Alice_Xx    /    online",16,Art.SKY)
	var clock := _label(bar,Rect2(-167,0,147,49),"10:42 PM",17,Art.MILK)
	clock.anchor_left = 1.
	clock.anchor_right = 1.
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in APPS.size():
		var icon := _button(_desktop,Rect2(26,80+i*134,132,115),"",_show_app.bind(APPS[i]),Color("261933c4"))
		_art(icon,Rect2(34,7,64,64),APPS[i])
		var caption := _label(icon,Rect2(0,74,132,29),["Messenger","GothMail","My Music","My Files"][i],16,PAPER)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i==1:
			_badge = _label(icon,Rect2(87,10,30,25),"",15)
			_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_badge.add_theme_stylebox_override("normal",Style.box(Art.GOLD,Art.INK,11,2))
	var task := _panel(_desktop,Rect2(),Art.INK,Art.INK,0)
	task.anchor_right = 1.
	task.anchor_bottom = 1.
	task.anchor_top = 1.
	task.offset_top = -60
	_button(task,Rect2(14,9,130,42),"Desktop",_show_app.bind(""),Art.PINK)
	for i in APPS.size():
		var b := _button(task,Rect2(153+159*i,9,154,42),"      "+["Messenger","GothMail","My Music","My Files"][i],_show_app.bind(APPS[i]))
		_art(b,Rect2(9,6,29,29),APPS[i])
		_tabs.append(b)
	_status = _label(task,Rect2(812,0,248,60),"",15,Art.GOLD)
	var exit := _button(task,Rect2(-198,9,182,42),"Stand up    [Esc]",close_computer)
	exit.anchor_left = 1.
	exit.anchor_right = 1.

func open_computer() -> void:
	visible = true
	_show_app("")
	SoundManager.play_sfx("desk_on",1.,-6.)

func close_computer() -> void:
	if is_instance_valid(_files): _files.stop()
	if not visible: return
	visible = false
	_stop()
	SoundManager.play_sfx("key_tap",.89,-5.)
	closed_computer.emit()

func _exit_tree() -> void:
	if is_instance_valid(_files): _files.stop()
	if _playing>=0 and is_instance_valid(SoundManager):
		SoundManager.set_desktop_active(false)

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_files) and _files.playing():
			_files.stop()
		else:
			close_computer()
		get_viewport().set_input_as_handled()

func _refresh_badge() -> void:
	var unread := 0
	for m in Inbox.EMAILS:
		if m.id not in GameState.desktop_read: unread += 1
	_badge.text = str(unread)
	_badge.visible = unread>0

func _show_app(id: String) -> void:
	if is_instance_valid(_files):
		_files.stop()
		_files = null
	if is_instance_valid(_window):
		_list_scroll[APPS.find(_app)] = _list.scroll_vertical
		_desktop.remove_child(_window)
		_window.queue_free()
		_window = null
	if id!=_app: SoundManager.play_sfx("mxn_chime" if id=="mxn" else "key_tap",1.,-9.)
	_app = id
	_refresh_badge()
	for i in APPS.size():
		_tabs[i].add_theme_stylebox_override("normal",Style.box(MID,COLORS[i] if id==APPS[i] else Art.INK,7,2))
	if id.is_empty(): return
	var app := APPS.find(id)
	var current: int = _index[app]
	var accent: Color = COLORS[app]
	_window = _panel(_desktop,Rect2(0,0,992,554),Art.INK,accent,15)
	_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	_window.position += Vector2(50,-6)
	_art(_window,Rect2(17,8,39,39),id)
	_label(_window,Rect2(68,1,323,54),TITLES[app],23,accent,true)
	_label(_window,Rect2(388,1,521,54),["Friends online   /   5","Inbox   /   alice.v@gothmail.net","Local files   /   5 records + 4 downloads","Local disk   /   Alice"][app],16,PALE)
	var close := _button(_window,Rect2(933,10,42,35),"X",_show_app.bind(""),accent)
	close.tooltip_text = "Return to desktop"
	_panel(_window,Rect2(12,56,311,483),MID,MID)
	_list = ScrollContainer.new()
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(_window,_list,Rect2(17,63,300,470))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",4)
	_list.add_child(v)
	if id=="folder":
		_files = Files.new()
		_files.mount(self,_window,v,current)
		return
	var entries: Array = [Inbox.CHATS,Inbox.EMAILS,_tracks][app]
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var row := _button(v,Rect2(),"",_select.bind(i),accent if i==current else MID)
		row.custom_minimum_size = Vector2(281,72)
		var fg := Art.INK if i==current else PAPER
		var sub := MID if i==current else PALE
		var primary: String
		var secondary: String
		var offset := 14
		match id:
			"mxn":
				offset = 63
				_art(row,Rect2(10,15,42,42),"friend",i)
				primary = entry.handle
				secondary = entry.status
			"mail":
				primary = entry.from.split("<")[0].strip_edges()
				secondary = entry.subject
				if entry.id not in GameState.desktop_read and i!=current:
					_panel(row,Rect2(256,17,12,12),Art.GOLD,Art.GOLD,6).mouse_filter = Control.MOUSE_FILTER_IGNORE
			"music":
				primary = "%02d    %s" % [i+1,entry.title]
				secondary = ("Vinyl" if i<5 else "MP3")+"   /   "+entry.genre
		_label(row,Rect2(offset,7,249-offset,29),primary,16,fg,true)
		_label(row,Rect2(offset,36,264-offset,27),secondary,14,sub)
		row.tooltip_text = secondary
	_list_scroll[app] = clampi(_list_scroll[app],(current+1)*76-470,current*76)
	_list.set_deferred("scroll_vertical",_list_scroll[app])
	var pane := _panel(_window,Rect2(332,56,647,483),PAPER)
	match id:
		"mxn": _chat(pane,current)
		"mail": _mail(pane,entries[current])
		"music": _music(pane,current)

func _select(idx: int) -> void:
	_index[APPS.find(_app)] = idx
	SoundManager.play_sfx("key_tap",randf_range(.93,1.07),-8.)
	_show_app(_app)
	if _app=="music": _play(idx)

func _mail(pane: Panel, msg: Dictionary) -> void:
	if msg.id not in GameState.desktop_read:
		GameState.desktop_read.append(msg.id)
		GameState.save_game()
	_refresh_badge()
	var subject := _label(pane,Rect2(25,14,596,65),msg.subject,22,MID,true)
	subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(pane,Rect2(25,84,597,25),msg.from,16)
	_label(pane,Rect2(25,112,597,23),"To   alice.v@gothmail.net     /     "+str(msg.date),15,Color("835170"))
	_panel(pane,Rect2(25,146,595,2),Art.PINK,Art.PINK,0)
	var body := RichTextLabel.new()
	body.add_theme_font_override("normal_font",CuteUI.get_body_font())
	body.add_theme_font_size_override("normal_font_size",18)
	body.add_theme_color_override("default_color",Art.INK)
	body.add_theme_constant_override("line_separation",4)
	body.text = msg.body
	_put(pane,body,Rect2(25,167,602,296))

func _chat(pane: Panel, idx: int) -> void:
	var chat: Dictionary = Inbox.CHATS[idx]
	var lines: Array = chat.lines.duplicate()
	var chosen := int(GameState.desktop_replies.get(chat.handle,-1))
	if chosen>=0 and chosen<chat.choices.size():
		for i in 2: lines.append([i,chat.choices[chosen][i]])
		_label(pane,Rect2(20,430,600,35),"Delivered   /   "+str(chat.name)+" is online",16,MID)
	else:
		for i in 2:
			_button(pane,Rect2(15,379+46*i,616,42),chat.choices[i][0],_reply.bind(idx,i),Color("fbc4dc"))
	_log = ScrollContainer.new()
	_log.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_put(pane,_log,Rect2(12,12,623,354 if chosen<0 else 408))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",8)
	_log.add_child(v)
	for msg in lines:
		var row := HBoxContainer.new()
		v.add_child(row)
		var who := Label.new()
		who.custom_minimum_size.x = 80
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		who.text = chat.name if msg[0] else "Alice"
		CuteUI.apply_display_font(who,15,MID if msg[0] else Color("a42662"))
		who.add_theme_stylebox_override("normal",Style.box(Color.TRANSPARENT,MID,0,0,0,9))
		row.add_child(who)
		var say := Label.new()
		say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		say.add_theme_stylebox_override("normal",Style.box(Color("d7f4ed") if msg[0] else Color("fbd9e6"),MID,9,0,13,9))
		say.text = msg[1]
		CuteUI.apply_body_font(say,17,Art.INK)
		row.add_child(say)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(v) and v.is_inside_tree(): _log.scroll_vertical = 99999

func _reply(idx: int, choice: int) -> void:
	GameState.desktop_replies[Inbox.CHATS[idx].handle] = choice
	GameState.save_game()
	SoundManager.play_sfx("mxn_chime",1.06,-6.)
	_show_app("mxn")


func _music(pane: Panel, idx: int) -> void:
	var track: Dictionary = _tracks[idx]
	_disc = _art(pane,Rect2(53,22,222,222),"disc",idx)
	if idx<5:
		var cover := TextureRect.new()
		cover.texture = load(track.cover)
		cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_put(pane,cover,Rect2(22,48,168,168))
	else:
		_art(pane,Rect2(134,103,60,60),"friend",idx-5)
	_label(pane,Rect2(291,25,333,27),"TRACK  %02d    /    %s" % [idx+1,track.genre],15,MID)
	_label(pane,Rect2(290,55,345,47),track.title,26,Art.INK,true)
	var note := _label(pane,Rect2(291,107,324,124),Library.SLEEVE_NOTES[idx] if idx<5 else track.note,18,MID)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var deck := _panel(pane,Rect2(20,263,607,196),Art.INK,MID,15)
	_time = _label(deck,Rect2(23,13,559,34),"",17,Art.GOLD,true)
	_meter = Control.new()
	_put(deck,_meter,Rect2(325,13,257,35))
	_meter.draw.connect(_draw_meter.bind(_meter))
	_seek = HSlider.new()
	_seek.step = .05
	_seek.max_value = _stream(idx).get_length()
	CuteUI.style_cozy_slider(_seek)
	_seek.value_changed.connect(func(t: float):
		if _playing==idx: _speaker.seek(t)
	)
	_put(deck,_seek,Rect2(23,58,557,32))
	_button(deck,Rect2(22,115,125,56),"Previous",_skip.bind(-1))
	_play_button = _button(deck,Rect2(158,115,152,56),"Play",_toggle,Art.PINK)
	_button(deck,Rect2(321,115,125,56),"Next",_skip.bind(1))
	_button(deck,Rect2(457,115,125,56),"Stop",_stop)
	_process(0.)

func _draw_meter(meter: Control) -> void:
	if _spectrum==null: return
	for i in 32:
		var hz := 45.*pow(1.18,i)
		var peak := _spectrum.get_magnitude_for_frequency_range(hz,hz*1.18).length()
		var level := clampi(int((linear_to_db(maxf(peak,.0001))+72.)/7.),0,8)
		for j in range(level+1 if _playing>=0 else 1):
			meter.draw_rect(Rect2(i*8,32-j*4,6,3),Art.SKY if j<5 else Art.PINK)

func _stream(idx: int) -> AudioStream:
	return load("res://assets/audio/%s.ogg" % _tracks[idx].id)

func _play(idx: int) -> void:
	if not GameState.bgm_enabled: return
	_playing = idx
	SoundManager.set_desktop_active(true)
	# Vinyl also plays on the physical turntable. Never change its loop flag.
	_speaker.stream = _stream(idx).duplicate()
	_speaker.stream.loop = false
	_speaker.stream_paused = false
	_speaker.volume_db = SoundManager.music_level(_tracks[idx].id)
	_speaker.play()

func _skip(step: int) -> void:
	_index[2] = wrapi(_index[2]+step,0,_tracks.size())
	_play(_index[2])
	if _app=="music": _show_app("music")

func _stop() -> void:
	if _playing>=0:
		_speaker.stop()
		_speaker.stream_paused = false
		_playing = -1
		_status.text = ""
		SoundManager.set_desktop_active(false)

func _toggle() -> void:
	if _playing<0:
		_play(_index[2])
		if _playing>=0: _speaker.seek(_seek.value)
	else:
		_speaker.stream_paused = not _speaker.stream_paused

func _stamp(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds/60),int(seconds)%60]

func _process(delta: float) -> void:
	if not visible: return
	var live := _playing>=0 and not _speaker.stream_paused
	if _playing>=0:
		_status.text = ("Playing" if live else "Paused")+"    /    "+_tracks[_playing].title
	if _app!="music": return
	_meter.queue_redraw()
	if live:
		_disc.spin += delta*1.9
		_disc.queue_redraw()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_seek.set_value_no_signal(_speaker.get_playback_position() if _playing>=0 else 0.)
	_play_button.text = "Pause" if live else "Play"
	_seek.editable = _playing>=0
	_play_button.disabled = not GameState.bgm_enabled
	_time.text = ("Playing" if live else ("Paused" if _playing>=0 else "Ready"))+"      "+_stamp(_seek.value)+"    /    "+_stamp(_seek.max_value)
	if not GameState.bgm_enabled: _time.text = "Music is off in Settings"
