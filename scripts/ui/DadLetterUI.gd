class_name DadLetterUI
extends CanvasLayer

## Warm, heartfelt handwritten physical letter from Alice's Dad resting on her bedroom desk.

signal closed_letter()


func _ready() -> void:
	layer = 42
	visible = false
	_build_ui()


func open_letter() -> void:
	visible = true
	SoundManager.play_sfx("paper_rustle", 1.0, -3.0)


func close_letter() -> void:
	visible = false
	SoundManager.play_sfx("paper_rustle", 0.92, -5.0)
	closed_letter.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_letter()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.05, 0.12, 0.72)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Warm cream folded stationery paper with handwritten ink font!
	var paper := PanelContainer.new()
	paper.custom_minimum_size = Vector2(610, 580)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.99, 0.96, 0.89)
	psb.border_color = Color(0.76, 0.62, 0.46)
	psb.set_border_width_all(3)
	psb.set_corner_radius_all(12)
	psb.content_margin_left = 40
	psb.content_margin_right = 40
	psb.content_margin_top = 26
	psb.content_margin_bottom = 22
	psb.shadow_color = Color(0.04, 0.02, 0.08, 0.48)
	psb.shadow_size = 20
	paper.add_theme_stylebox_override("panel", psb)
	center.add_child(paper)

	var dad_font: Font = null
	if ResourceLoader.exists("res://assets/fonts/dad_handwriting.ttf"):
		var fv := FontVariation.new()
		fv.base_font = load("res://assets/fonts/dad_handwriting.ttf")
		fv.spacing_glyph = 0
		fv.spacing_top = 2
		fv.spacing_bottom = 3
		dad_font = fv
	var sig_font: Font = null
	if ResourceLoader.exists("res://assets/fonts/alice_script.otf"):
		sig_font = load("res://assets/fonts/alice_script.otf")

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	paper.add_child(v)

	var header := Label.new()
	header.text = "✉  A Letter From Dad"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if sig_font:
		header.add_theme_font_override("font", sig_font)
		header.add_theme_font_size_override("font_size", 28)
		header.add_theme_color_override("font_color", Color(0.32, 0.20, 0.16))
	else:
		CuteUI.apply_display_font(header, 20, Color(0.34, 0.22, 0.18))
	v.add_child(header)

	var sep := HSeparator.new()
	v.add_child(sep)

	var body := RichTextLabel.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.fit_content = false
	body.add_theme_color_override("default_color", Color(0.18, 0.16, 0.28))
	if dad_font:
		body.add_theme_font_override("normal_font", dad_font)
		body.add_theme_font_size_override("normal_font_size", 20)
	else:
		body.add_theme_font_size_override("normal_font_size", 16)
	body.text = """Hey kiddo,

I left this on your desk before heading back out on the road. I know we don't get nearly as much time together as I wish we did, and if I could trade half those long work weeks just to sit at the kitchen table with you and hear about your bands and your friends, I'd do it in a heartbeat.

I hope you know how genuinely proud of you I am, Alice. Watching you grow into who you are - creative, sharp, kind, and unapologetically yourself - has been the greatest gift of my life. Even when I can't be right there in person, you are on my mind every single day.

I know senior year and college letters can feel like a lot of pressure, so take a deep breath. You don't have to have everything figured out right now. Whatever school you pick, or whatever path you decide to take next, I know you're going to do great things.

No matter where you go, you'll always have a home with me, and I will always have your back. Call me anytime, day or night."""
	v.add_child(body)

	var sig := Label.new()
	sig.text = "Love always,  Dad"
	sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if sig_font:
		sig.add_theme_font_override("font", sig_font)
		sig.add_theme_font_size_override("font_size", 27)
	elif dad_font:
		sig.add_theme_font_override("font", dad_font)
		sig.add_theme_font_size_override("font_size", 22)
	sig.add_theme_color_override("font_color", Color(0.18, 0.16, 0.28))
	v.add_child(sig)

	var close_btn := Button.new()
	close_btn.text = "Set Letter Back Down  [Esc / E]"
	CuteUI.style_pill_button(close_btn, Color(0.92, 0.84, 0.72), Color(0.68, 0.50, 0.36), Color(0.26, 0.18, 0.14), 13)
	close_btn.pressed.connect(close_letter)
	v.add_child(close_btn)
