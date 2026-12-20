extends Control
## Folder IDs address the in-game archive only. Nothing on the host PC is enumerated.
const Art := preload("res://scripts/ui/NightArt.gd")
const TREE := [
	["My Files",-1,""],
	["School",0,""],
	["Printmaking",1,""],
	["exhibit.txt",2,"Leave One Light On\n\nNine prints. Same window, different summers.\nDad says I can have the old ones back if I make him a tenth."],
	["Things to keep",0,""],
	["Mix CDs",4,""],
	["side_b.txt",5,"For the drive back\n\n01   Last Bus Home\n02   Cherry Static\n03   Porch Light\n04   Porch Light\n\nYes, twice."],
	["Old computer",4,""],
	["Desktop backup",7,""],
	["readme.txt",8,"Copied everything except the games.\n\nCheck the camera folder before you erase the old drive. There’s a file in there with no date.\n\nI thought we unplugged that thing."],
	["Camera",8,""],
	["Auto saves",10,""],
	["HALL_0317.AVI",11,""],
]
const END := 9.
var pc
var selected := 0
var _tree: VBoxContainer
var _pane: Control
var _cover: Panel
var _image: TextureRect
var _tape: Resource
var _picture: ImageTexture
var _audio: AudioStreamPlayer
var _stamp: Label
var _elapsed := 0.
var _frame := -1
var _resume_song := false

func mount(owner_pc, window: Control, list: VBoxContainer, start: int) -> void:
	pc = owner_pc
	_tree = list
	window.add_child(self)
	position = Vector2(332,56)
	size = Vector2(647,483)
	set_process(false)
	browse(start)

func _folder(idx: int) -> bool:
	return TREE[idx][2]=="" and idx!=TREE.size()-1

func _children(idx: int) -> Array[int]:
	var children: Array[int] = []
	for i in TREE.size():
		if TREE[i][1]==idx: children.append(i)
	return children

func _clear(parent: Node) -> void:
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()

func _entry(parent: Node, id: int, row: Rect2, indent: int) -> Button:
	var active := id==selected
	var folder := _folder(id)
	var b: Button = pc._button(parent,row,"",browse.bind(id),Art.SKY if active else pc.MID)
	var glyph := "folder" if folder else ("tape" if id==TREE.size()-1 else "note")
	pc._art(b,Rect2(10+indent,6,28,28),glyph)
	pc._label(b,Rect2(45+indent,0,row.size.x-52-indent,40),TREE[id][0],15,Art.INK if active else Art.MILK)
	return b

func _branch(id: int, level: int, path: Array) -> void:
	var b := _entry(_tree,id,Rect2(0,0,281,40),level*14)
	b.custom_minimum_size = Vector2(281,40)
	if id in path:
		for child in _children(id): _branch(child,level+1,path)

func browse(idx: int) -> void:
	selected = idx
	pc._index[3] = idx
	SoundManager.play_sfx("key_tap",.96,-9.)
	_clear(_tree)
	_clear(self)
	var path := []
	var at := idx
	while at>=0:
		path.push_front(at)
		at = TREE[at][1]
	_branch(0,0,path)
	_pane = pc._panel(self,Rect2(0,0,647,483),pc.PAPER)
	pc._art(_pane,Rect2(22,17,58,58),"folder" if _folder(idx) else ("tape" if idx==TREE.size()-1 else "note"))
	pc._label(_pane,Rect2(92,16,408,55),TREE[idx][0],24,Art.INK,true)
	if idx>0:
		pc._button(_pane,Rect2(517,25,107,40),"Up one",browse.bind(TREE[idx][1]),Art.SKY)
	var crumbs := PackedStringArray()
	for i in path: crumbs.append(TREE[i][0])
	if crumbs.size()>5: crumbs = crumbs.slice(-5)
	pc._label(_pane,Rect2(25,80,597,33),"   /   ".join(crumbs),14,pc.MID)
	var y := 126
	for child in _children(idx):
		_entry(_pane,child,Rect2(22,y,600,40),0)
		y += 48
	if idx==TREE.size()-1:
		pc._label(_pane,Rect2(26,149,596,42),"Hall camera     /     00:09     /     Date unknown",17,pc.MID)
		pc._button(_pane,Rect2(26,220,246,54),"Play recording",play,Art.PINK)
	elif not _folder(idx):
		var l: Label = pc._label(_pane,Rect2(26,125,590,315),TREE[idx][2],19,Art.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	else:
		pc._label(_pane,Rect2(24,426,596,32),"Local disk    /    "+str(_children(idx).size())+(" item" if _children(idx).size()==1 else " items"),15,pc.MID)

func playing() -> bool:
	return is_instance_valid(_cover)

func play() -> void:
	if playing(): return
	_tape = load("res://assets/hall_cam.res")
	_resume_song = pc._playing>=0 and not pc._speaker.stream_paused
	if _resume_song: pc._speaker.stream_paused = true
	SoundManager.set_desktop_active(true)
	SoundManager.tone.hush(true)
	_cover = pc._panel(pc._desktop,Rect2(),Color.BLACK,Color.BLACK,0)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := AspectRatioContainer.new()
	_cover.add_child(view)
	view.ratio = 16./9.
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var canvas := Control.new()
	view.add_child(canvas)
	_image = TextureRect.new()
	canvas.add_child(_image)
	_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://assets/shaders/home_tape.gdshader")
	_image.material = shader
	var rec: Label = pc._label(_image,Rect2(38,29,198,41),"REC     CAM  01",23,Color("ceffed"))
	rec.add_theme_color_override("font_outline_color",Color.BLACK)
	rec.add_theme_constant_override("outline_size",5)
	_stamp = pc._label(_image,Rect2(38,-80,420,40),"",24,Color("ceffed"))
	_stamp.anchor_top = 1.
	_stamp.anchor_bottom = 1.
	_stamp.add_theme_color_override("font_outline_color",Color.BLACK)
	_stamp.add_theme_constant_override("outline_size",5)
	var close: Button = pc._button(_image,Rect2(-130,29,94,36),"Esc",stop,Color("10202685"))
	close.anchor_left = 1.
	close.anchor_right = 1.
	close.grab_focus()
	_audio = AudioStreamPlayer.new()
	_audio.bus = "Effects"
	_audio.stream = preload("res://assets/audio/hall_cam.ogg")
	_cover.add_child(_audio)
	_elapsed = 0.
	_frame = -1
	_show_frame(0.)
	_audio.play()
	set_process(true)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed>=END+.48:
		stop()
	elif _elapsed>=END:
		_image.hide()
		_audio.stop()
	else:
		_show_frame(_elapsed)

func _show_frame(t: float) -> void:
	var num := mini(215,int(t*24))
	_image.material.set_shader_parameter("seconds",t)
	_stamp.text = "03 : 17 : %02d    AM" % (12+int(t))
	var times: PackedInt32Array = _tape.get_meta("time")
	var i := times.bsearch(num,false)-1
	if i==_frame: return
	_frame = i
	var pic := Image.new()
	if pic.load_jpg_from_buffer(_tape.get_meta("samples")[i])!=OK:
		stop()
		return
	if _picture==null:
		_picture = ImageTexture.create_from_image(pic)
		_image.texture = _picture
	else:
		_picture.update(pic)

func stop() -> void:
	if not playing(): return
	set_process(false)
	_audio.stop()
	_cover.hide()
	_cover.queue_free()
	_cover = null
	_tape = null
	_picture = null
	SoundManager.tone.hush(false)
	SoundManager.set_desktop_active(pc._playing>=0)
	if _resume_song: pc._speaker.stream_paused = false
