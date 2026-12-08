class_name PlayerBedroomController
extends Node3D

## The Player's Personal Bedroom! (Also serves as the live 3D background for the Start Menu!)
##  - NO seasonal/Halloween theme: pure cozy-angsty androgynous teenager personality!
##  - Pink plaid comforter, pastel-pink & black checkered rug, pink fairy lights,
##    unmistakable spiky Death Metal posters, 2 edgy pink/black plushies, and a Retro CRT Computer Desk!
##  - Purposefully open display shelves & desk/dresser surfaces where EVERY earned Trinket
##    automatically pops up as an interactive 3D decorative item in your room!
##  - Seamless Start Menu handoff: click New Game or Load Game -> menu fades -> you immediately
##    assume first-person control in your bedroom and walk out your door into The Sorting Hallway!

signal exit_to_hallway_requested()

var show_start_menu_on_ready: bool = false

var _player: FirstPersonController
var _start_menu: StartMenuUI
var _pause_ui: PauseSettingsUI
var _binder_ui: TrinketBinderUI
var _pixel_overlay: ColorRect
var _hud_layer: CanvasLayer
var _prompt_panel: PanelContainer
var _hud_prompt: Label
var _hud_sub: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _trinket_shelf_root: Node3D
var _trinket_spots: Array[Vector3] = []
var _displayed_trinkets: Array[Dictionary] = []

var _in_title_menu: bool = false
var _ui_open: bool = false


func _ready() -> void:
	SoundManager.play_music("hallway")
	_setup_environment()
	_build_bedroom_architecture()
	_build_personal_bedroom_furniture()
	_setup_trinket_display_spots()
	_refresh_room_trinkets()
	_setup_player()
	_setup_ui()

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.trinkets_changed.connect(_refresh_room_trinkets)
	_sync_pixel_shader()

	if show_start_menu_on_ready:
		_enter_title_mode()
	else:
		_enter_gameplay_mode()


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.14, 0.10, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.82, 0.90)
	e.ambient_light_energy = 0.64
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	# Warm cozy bedroom lighting with a subtle rosy-pink glow!
	for ldef in [
		[Vector3(0.0, 3.0, 0.0), Color(1.0, 0.88, 0.84), 1.85, 9.5],
		[Vector3(-2.4, 1.8, -1.6), Color(1.0, 0.62, 0.84), 1.25, 5.5], # Pink fairy/lamp cozy accent
		[Vector3(2.2, 1.5, -1.8), Color(0.62, 0.86, 1.0), 1.05, 4.8],  # Soft retro CRT monitor glow!
	]:
		var ol := OmniLight3D.new()
		ol.position = ldef[0]
		ol.light_color = ldef[1]
		ol.light_energy = ldef[2]
		ol.omni_range = ldef[3]
		add_child(ol)


func _make_static_box(size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	col.shape = bs
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	sb.add_child(mi)
	add_child(sb)
	return sb


func _make_decor_box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	add_child(mi)
	return mi


func _build_bedroom_architecture() -> void:
	"""Cozy 7.2m x 6.8m teenager's personal bedroom — warm oak floor, dusty-plum walls with pink trim,
	coffered plank ceiling, pink checkered rug, and exit door leading straight out into the Hallway!"""
	var floor_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(5.0, 5.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/bedroom_wall.png", 0.86, Vector3(4.0, 1.0, 1.0))
	var ceil_mat := AssetHelper.make_pixel_material("res://assets/textures/props/ceiling_planks.png", 0.84, Vector3(4.0, 4.0, 1.0))
	var trim_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72, Vector3(4.0, 1.0, 1.0))

	# Floor & Ceiling
	_make_static_box(Vector3(7.4, 0.2, 7.0), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(7.4, 0.2, 7.0), Vector3(0.0, 3.6, 0.0), ceil_mat)

	# 4 Walls (North = -3.4, South = +3.4, West = -3.6, East = +3.6)
	_make_static_box(Vector3(7.4, 3.7, 0.2), Vector3(0.0, 1.75, -3.4), wall_mat)
	_make_static_box(Vector3(7.4, 3.7, 0.2), Vector3(0.0, 1.75, 3.4), wall_mat)
	_make_static_box(Vector3(0.2, 3.7, 7.0), Vector3(-3.6, 1.75, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 3.7, 7.0), Vector3(3.6, 1.75, 0.0), wall_mat)

	# Baseboards & Crown Molding
	for yt in [0.08, 3.44]:
		_make_decor_box(Vector3(7.1, 0.14, 0.08), Vector3(0.0, yt, -3.28), trim_mat)
		_make_decor_box(Vector3(7.1, 0.14, 0.08), Vector3(0.0, yt, 3.28), trim_mat)
		_make_decor_box(Vector3(0.08, 0.14, 6.7), Vector3(-3.48, yt, 0.0), trim_mat)
		_make_decor_box(Vector3(0.08, 0.14, 6.7), Vector3(3.48, yt, 0.0), trim_mat)

	# Cozy pastel-pink & black checkered rug in center of room!
	var rug_mat := AssetHelper.make_pixel_material("res://assets/textures/props/pink_rug.png", 0.94, Vector3(1.0, 1.0, 1.0))
	var rug := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(3.4, 2.8)
	rm.material = rug_mat
	rug.mesh = rm
	rug.position = Vector3(0.0, 0.008, 0.2)
	add_child(rug)

	# Exit Bedroom Door on South Wall (leads out into the Hallway!)
	var door := StaticBody3D.new()
	door.collision_layer = 1 | 4
	door.position = Vector3(0.0, 0.0, 3.24)
	door.rotation.y = PI
	door.set_meta("hallway_exit", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.5, 2.5, 0.35)
	dcol.shape = dbox
	dcol.position = Vector3(0.0, 1.25, 0.0)
	door.add_child(dcol)
	door.add_child(AssetHelper.instantiate_glb("res://assets/models/props/hallway_door.glb", Vector3.ONE))

	# Cute pink trim bar & small 3D sign above your bedroom door
	var pink_trim := StandardMaterial3D.new()
	pink_trim.albedo_color = Color(0.98, 0.56, 0.78)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.55, 0.12, 0.16)
	bm.material = pink_trim
	bar.mesh = bm
	bar.position = Vector3(0.0, 2.52, 0.05)
	door.add_child(bar)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "TO THE HALLWAY →"
	sign_lbl.position = Vector3(0.0, 2.75, 0.12)
	sign_lbl.font_size = 24
	sign_lbl.pixel_size = 0.0042
	sign_lbl.modulate = Color(1.0, 0.90, 0.96)
	sign_lbl.outline_modulate = Color(0.16, 0.08, 0.22)
	sign_lbl.outline_size = 6
	sign_lbl.shaded = false
	door.add_child(sign_lbl)
	add_child(door)


func _build_personal_bedroom_furniture() -> void:
	"""Angsty androgynous teenager's cozy bedroom:
	- Bed w/ pink & charcoal plaid comforter + 2 edgy plushies (pink bunny + black/pink horned kitty!)
	- Retro CRT Computer Desk (monitor + PC tower + keyboard & mouse + desk chair)
	- Purposefully OPEN floating wall shelves & clean dresser top reserved for your earned Trinkets!
	- Unmistakable spiky Death Metal posters + pink fairy string lights!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.70)
	var pink_quilt := AssetHelper.make_pixel_material("res://assets/textures/props/pink_quilt.png", 0.90, Vector3(2.0, 2.4, 1.0))

	# 1. COZY BED (West-North corner: x = -2.25, z = -1.65)
	_make_static_box(Vector3(1.75, 0.30, 2.25), Vector3(-2.35, 0.22, -1.85), dark_wood)
	_make_static_box(Vector3(1.85, 1.15, 0.14), Vector3(-2.35, 0.62, -3.02), dark_wood) # headboard
	_make_decor_box(Vector3(1.62, 0.26, 2.08), Vector3(-2.35, 0.48, -1.85), pink_quilt)

	# Soft pink & charcoal pillows
	var p_pink := StandardMaterial3D.new()
	p_pink.albedo_color = Color(0.98, 0.62, 0.82)
	p_pink.roughness = 0.92
	var p_dark := StandardMaterial3D.new()
	p_dark.albedo_color = Color(0.18, 0.14, 0.24)
	p_dark.roughness = 0.92
	_make_decor_box(Vector3(0.62, 0.16, 0.42), Vector3(-2.68, 0.68, -2.68), p_pink, Vector3(14.0, 8.0, 0.0))
	_make_decor_box(Vector3(0.62, 0.16, 0.42), Vector3(-2.00, 0.68, -2.65), p_dark, Vector3(12.0, -10.0, 0.0))

	# Two adorable-edgy plushies sitting right on the bed!
	var bunny := AssetHelper.instantiate_glb("res://assets/models/props/edgy_plush_bunny.glb", Vector3(1.15, 1.15, 1.15))
	bunny.position = Vector3(-2.72, 0.61, -2.18)
	bunny.rotation_degrees.y = 32.0
	add_child(bunny)

	var kitty := AssetHelper.instantiate_glb("res://assets/models/props/edgy_plush_kitty.glb", Vector3(1.12, 1.12, 1.12))
	kitty.position = Vector3(-1.88, 0.61, -2.10)
	kitty.rotation_degrees.y = -24.0
	add_child(kitty)

	# 2. COMPUTER DESK WITH OLD RETRO CRT MONITOR & PC TOWER (East-North corner: x = 2.15, z = -2.45)
	_make_static_box(Vector3(1.85, 0.08, 0.92), Vector3(2.15, 0.76, -2.55), dark_wood) # desk top
	for lx in [1.30, 3.00]:
		for lz in [-2.95, -2.15]:
			_make_static_box(Vector3(0.08, 0.74, 0.08), Vector3(lx, 0.37, lz), dark_wood)

	var pc := AssetHelper.instantiate_glb("res://assets/models/props/pc_crt_setup.glb", Vector3(1.18, 1.18, 1.18))
	pc.position = Vector3(2.05, 0.80, -2.58)
	pc.rotation_degrees.y = 180.0 # Monitor faces +Z toward room!
	add_child(pc)

	# Cozy pink-cushioned desk chair tucked in front of computer
	_make_static_box(Vector3(0.52, 0.08, 0.52), Vector3(2.05, 0.46, -1.68), p_pink, 0.25)
	_make_static_box(Vector3(0.50, 0.54, 0.08), Vector3(2.12, 0.75, -1.42), p_pink, 0.25)
	_make_decor_box(Vector3(0.08, 0.42, 0.08), Vector3(2.05, 0.23, -1.68), p_dark)

	# 3. OPEN TRINKET DISPLAY SHELVES & DRESSER (kept intentionally bare/open so earned trinkets pop up here!)
	# Two floating wooden wall shelves on the North wall right between the bed & PC desk!
	_make_static_box(Vector3(2.10, 0.07, 0.36), Vector3(-0.08, 1.56, -3.14), dark_wood)
	_make_static_box(Vector3(2.10, 0.07, 0.36), Vector3(-0.08, 2.08, -3.14), dark_wood)

	var shelf_sign := Label3D.new()
	shelf_sign.text = "★ TRINKET SHELF ★"
	shelf_sign.position = Vector3(-0.08, 2.48, -3.26)
	shelf_sign.font_size = 20
	shelf_sign.pixel_size = 0.0038
	shelf_sign.modulate = Color(1.0, 0.78, 0.92)
	shelf_sign.outline_modulate = Color(0.16, 0.08, 0.22)
	shelf_sign.outline_size = 5
	shelf_sign.shaded = false
	add_child(shelf_sign)

	# Clean open dresser on the East wall (ready to hold more earned trinkets!)
	_make_static_box(Vector3(0.68, 0.88, 1.85), Vector3(3.15, 0.44, 0.65), dark_wood)

	# Boyish / androgynous teen touches balancing the pink & plushies:
	# - Matte-black & cobalt metal electric guitar leaning by the posters!
	var guitar := AssetHelper.instantiate_glb("res://assets/models/props/bedroom_guitar.glb", Vector3(1.12, 1.12, 1.12))
	guitar.name = "BedroomGuitar"
	guitar.position = Vector3(-3.20, 0.0, 0.35)
	guitar.rotation_degrees = Vector3(-11.0, 78.0, 0.0)
	add_child(guitar)

	# - Beat-up graphic skateboard leaning casually by the bedroom door!
	var skate := AssetHelper.instantiate_glb("res://assets/models/props/bedroom_skateboard.glb", Vector3(1.08, 1.08, 1.08))
	skate.name = "BedroomSkateboard"
	skate.position = Vector3(3.24, 0.0, 2.25)
	skate.rotation_degrees = Vector3(-12.0, -76.0, 0.0)
	add_child(skate)

	# - Classic basketball resting on the floor beside the skateboard!
	var bball := AssetHelper.instantiate_glb("res://assets/models/props/bedroom_basketball.glb", Vector3(1.15, 1.15, 1.15))
	bball.name = "BedroomBasketball"
	bball.position = Vector3(2.74, 0.0, 2.52)
	bball.rotation_degrees = Vector3(14.0, 32.0, -18.0)
	add_child(bball)

	# 4. UNMISTAKABLE DEATH METAL / HEAVY METAL WALL POSTERS (wild spiky metal fonts!)
	var posters := [
		["poster_crypt", Vector3(-3.46, 2.05, -1.65), Vector3(0.0, 90.0, -2.5), Vector2(0.95, 1.28)],
		["poster_skull", Vector3(-3.46, 1.98, 0.45), Vector3(0.0, 90.0, 3.0), Vector2(0.92, 1.24)],
		["poster_neon", Vector3(3.46, 2.15, -1.85), Vector3(0.0, -90.0, -2.2), Vector2(0.92, 1.24)],
		["poster_vampire", Vector3(3.46, 2.02, 0.65), Vector3(0.0, -90.0, 2.6), Vector2(0.95, 1.28)],
	]
	for p in posters:
		var pmat := AssetHelper.make_pixel_material("res://assets/textures/posters/%s.png" % p[0], 0.72)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = p[3]
		q.material = pmat
		mi.mesh = q
		mi.position = p[1]
		mi.rotation_degrees = p[2]
		add_child(mi)

	# 5. COZY PINK & LAVENDER FAIRY STRING LIGHTS draped along the North & West walls!
	var fairy_cols := [Color(1.0, 0.56, 0.82), Color(1.0, 0.86, 0.94), Color(0.82, 0.60, 1.0)]
	for fi in range(16):
		var u := float(fi) / 15.0
		var fx := lerpf(-3.2, 3.2, u)
		var sag := absf(sin(u * PI * 3.0)) * 0.24
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.028
		sm.radial_segments = 6
		sm.rings = 4
		var fm := StandardMaterial3D.new()
		var fc: Color = fairy_cols[fi % fairy_cols.size()]
		fm.albedo_color = fc
		fm.emission_enabled = true
		fm.emission = fc
		fm.emission_energy_multiplier = 3.0
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = fm
		b.mesh = sm
		b.position = Vector3(fx, 3.10 - sag, -3.25)
		add_child(b)


func _setup_trinket_display_spots() -> void:
	"""18 dedicated open display spots on the bedroom's floating wall shelves, dresser top, and desk edge!
	Whenever you earn a Trinket in any sorting room, it pops up right here as a 3D decoration!"""
	_trinket_shelf_root = Node3D.new()
	_trinket_shelf_root.name = "EarnedRoomTrinkets"
	add_child(_trinket_shelf_root)

	_trinket_spots.clear()
	# 6 spots on Upper North Wall Shelf (y = 2.12)
	for i in range(6):
		_trinket_spots.append(Vector3(-0.92 + float(i) * 0.34, 2.12, -3.10))
	# 6 spots on Lower North Wall Shelf (y = 1.60)
	for i in range(6):
		_trinket_spots.append(Vector3(-0.92 + float(i) * 0.34, 1.60, -3.10))
	# 6 spots along the open East Dresser Top (y = 0.89)
	for i in range(6):
		_trinket_spots.append(Vector3(3.12, 0.89, -0.08 + float(i) * 0.29))


func _refresh_room_trinkets() -> void:
	if not _trinket_shelf_root:
		return
	for c in _trinket_shelf_root.get_children():
		c.queue_free()
	_displayed_trinkets.clear()

	var all_trinkets := TrinketCatalog.get_all()
	for i in range(mini(all_trinkets.size(), _trinket_spots.size())):
		var info: Dictionary = all_trinkets[i]
		var tid: String = str(info.get("id", ""))
		if not GameState.has_trinket(tid):
			continue

		var t_body := StaticBody3D.new()
		t_body.collision_layer = 4
		t_body.position = _trinket_spots[i]
		t_body.set_meta("room_trinket", info)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.24, 0.32, 0.24)
		col.shape = bs
		col.position = Vector3(0.0, 0.16, 0.0)
		t_body.add_child(col)

		var base_model := AssetHelper.instantiate_glb("res://assets/models/props/trinket_drop.glb", Vector3(0.85, 0.85, 0.85))
		t_body.add_child(base_model)

		var icon := Sprite3D.new()
		icon.pixel_size = 0.0042
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		icon.position = Vector3(0.0, 0.20, 0.0)
		var ipath := TrinketCatalog.get_icon_path(tid)
		if ResourceLoader.exists(ipath):
			icon.texture = load(ipath)
		t_body.add_child(icon)

		_trinket_shelf_root.add_child(t_body)
		_displayed_trinkets.append({"node": t_body, "icon": icon, "info": info, "phase": float(i) * 0.9})


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.title_screen_mode = show_start_menu_on_ready
	_player.input_locked = show_start_menu_on_ready
	# Spawn inside bedroom looking toward the cozy bed, pink rug, open trinket shelves & CRT PC!
	_player.position = Vector3(0.15, 0.1, 1.55)
	add_child(_player)


func _setup_ui() -> void:
	var px_layer := CanvasLayer.new()
	px_layer.layer = 5
	add_child(px_layer)
	_pixel_overlay = ColorRect.new()
	_pixel_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/shaders/pixel_retro.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/pixel_retro.gdshader")
		_pixel_overlay.material = sm
	px_layer.add_child(_pixel_overlay)

	# Lightweight Bedroom HUD (hidden during Start Menu!)
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	var cross := CuteUI.make_cute_crosshair()
	root.add_child(cross)

	var prompt_center := CenterContainer.new()
	prompt_center.anchor_left = 0.0
	prompt_center.anchor_right = 1.0
	prompt_center.anchor_top = 0.5
	prompt_center.anchor_bottom = 0.5
	prompt_center.offset_top = 20
	prompt_center.offset_bottom = 104
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PINK_BORDER, 20, 3, 5, 18, 7))
	_prompt_panel.visible = false
	prompt_center.add_child(_prompt_panel)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 2)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(pv)

	_hud_prompt = Label.new()
	_hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_hud_prompt, 19, CuteUI.INK_DARK)
	pv.add_child(_hud_prompt)

	_hud_sub = Label.new()
	_hud_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_hud_sub, 14, CuteUI.INK_ACCENT)
	pv.add_child(_hud_sub)

	var toast_center := CenterContainer.new()
	toast_center.anchor_left = 0.0
	toast_center.anchor_right = 1.0
	toast_center.offset_top = 20
	toast_center.offset_bottom = 78
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.BUTTER_BG, CuteUI.PINK_BORDER, 22, 3, 6, 22, 8))
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_toast_label, 17, CuteUI.INK_DARK)
	_toast_panel.add_child(_toast_label)

	# Cozy Start Menu UI!
	_start_menu = StartMenuUI.new()
	_start_menu.new_game_requested.connect(_on_start_new_game)
	_start_menu.load_game_requested.connect(_on_start_load_game)
	_start_menu.settings_requested.connect(_on_title_settings)
	_start_menu.exit_requested.connect(func():
		GameState.save_game()
		get_tree().quit()
	)
	add_child(_start_menu)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_close_modals)
	add_child(_pause_ui)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_modals)
	add_child(_binder_ui)


func _enter_title_mode() -> void:
	_in_title_menu = true
	_hud_layer.visible = false
	_start_menu.visible = true
	_start_menu.refresh_load_state()
	_player.set_title_screen_mode(true)


func _enter_gameplay_mode() -> void:
	_in_title_menu = false
	_start_menu.visible = false
	_hud_layer.visible = true
	_player.set_title_screen_mode(false)


func _on_start_new_game() -> void:
	SoundManager.play_sfx("upgrade_buy", 1.12, -3.0)
	GameState.reset_all_progress()
	_refresh_room_trinkets()
	await _start_menu.fade_out_and_hide()
	_enter_gameplay_mode()
	_show_toast("Welcome to your room! Turn around & open your door to head into The Sorting Hallway!", 4.5)


func _on_start_load_game() -> void:
	SoundManager.play_sfx("upgrade_buy", 1.0, -3.0)
	GameState.load_game()
	_refresh_room_trinkets()
	await _start_menu.fade_out_and_hide()
	_enter_gameplay_mode()
	_show_toast("Welcome back! Head out your door to The Sorting Hallway — earned trinkets display on your shelves!", 4.2)


func _on_title_settings() -> void:
	_ui_open = true
	_pause_ui.open_menu(false)


func _close_modals() -> void:
	_pause_ui.visible = false
	_binder_ui.visible = false
	_ui_open = false
	if _in_title_menu:
		_player.set_mouse_captured(false)
	else:
		_player.input_locked = false
		_player.set_mouse_captured(true)


func _show_toast(msg: String, dur: float = 3.2) -> void:
	_toast_label.text = "✦  %s  ✦" % msg
	_toast_panel.visible = true
	_toast_timer = dur


func _sync_pixel_shader() -> void:
	if _pixel_overlay and _pixel_overlay.material is ShaderMaterial:
		var sm := _pixel_overlay.material as ShaderMaterial
		sm.set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		sm.set_shader_parameter("pixel_size", GameState.pixel_size)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _pause_ui.visible or _binder_ui.visible:
			_close_modals()
		elif not _in_title_menu:
			_ui_open = true
			_player.input_locked = true
			_player.set_mouse_captured(false)
			_pause_ui.open_menu(false)
		get_viewport().set_input_as_handled()
		return

	if _in_title_menu:
		return

	if event.is_action_pressed("toggle_binder"):
		if _binder_ui.visible:
			_close_modals()
		elif not _pause_ui.visible:
			_ui_open = true
			_player.input_locked = true
			_player.set_mouse_captured(false)
			_binder_ui.open_binder()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	# Gentle cozy bob on earned trinkets displayed in your bedroom!
	var t := Time.get_ticks_msec() * 0.003
	for dt in _displayed_trinkets:
		var icon: Sprite3D = dt["icon"]
		icon.position.y = 0.20 + sin(t + float(dt["phase"])) * 0.015

	if _in_title_menu or _ui_open:
		_prompt_panel.visible = false
		return

	var hit := _player.get_aim_ray(4.2)
	var col = hit.get("collider", null) if not hit.is_empty() else null
	if col and col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "♥ My Bedroom Door ♥"
		_hud_sub.text = "[E] or [Left-Click] Step Out Into The Sorting Hallway"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("door_open", 1.0, -2.0)
			_player.input_locked = true
			exit_to_hallway_requested.emit()
	elif col and col.has_meta("room_trinket"):
		var tinfo: Dictionary = col.get_meta("room_trinket")
		_prompt_panel.visible = true
		_hud_prompt.text = "★ %s ★" % str(tinfo.get("name", "Trinket"))
		_hud_sub.text = "[E] Inspect  ✦  Gift from %s  ✦  Also in your Binder [Tab]" % str(tinfo.get("kid", "a Trick-or-Treater"))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("chain_jingle", randf_range(0.95, 1.15), -2.0)
			_show_toast("★ %s: %s" % [str(tinfo.get("name", "")), str(tinfo.get("desc", "A prized sorting trinket!"))], 3.8)
	else:
		_prompt_panel.visible = false
		_hud_prompt.text = ""
		_hud_sub.text = ""
