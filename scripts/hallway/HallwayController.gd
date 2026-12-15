class_name HallwayController
extends Node3D

## First-Person Mode-Selection Hallway Hub!
## Door 1: Halloween Candy (OPEN & PLAYABLE!)
## Doors 2-6: Future Themed Rooms (playable knock + cozy preview!)
## North end: archway into Alice's Living Room & Kitchen (see HouseInterior.gd)

signal enter_room_requested(room_id: String)

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _hud_prompt: Label
var _hud_sub: Label
var _prompt_panel: PanelContainer
var _toast_label: Label
var _toast_panel: PanelContainer
var _toast_timer: float = 0.0
var _is_paused: bool = false
var _house: HouseInterior

const DOOR_DEFS: Array[Dictionary] = [
	{
		"id": "halloween_candy",
		"title": "DOOR 1: HALLOWEEN CANDY",
		"subtitle": "10,000 Spooky-Sweet Candies!",
		"playable": true,
		"side": -1,
		"z": -1.5,
		"accent": Color(1.0, 0.52, 0.12),
	},
	{
		"id": "potion_pantry",
		"title": "DOOR 2: POTION PANTRY",
		"subtitle": "Un-Mix Layered Potions & Fill 8 Giant Vessels!",
		"playable": true,
		"side": 1,
		"z": -1.5,
		"accent": Color(0.68, 0.32, 0.98),
	},
	{
		"id": "aquarium_gallery",
		"title": "DOOR 3: AQUARIUM GALLERY",
		"subtitle": "Dive In, Catch 10 Fish Species & Fill Exhibit Tanks!",
		"playable": true,
		"side": -1,
		"z": -6.0,
		"accent": Color(0.14, 0.86, 0.92),
	},
	{
		"id": "button_tin",
		"title": "DOOR 4: GRANDMA'S BUTTON TIN",
		"subtitle": "Coming Soon — Vintage Buttons & Spools!",
		"playable": false,
		"side": 1,
		"z": -6.0,
		"accent": Color(1.0, 0.45, 0.68),
	},
	{
		"id": "arcade_vault",
		"title": "DOOR 5: ARCADE PRIZE VAULT",
		"subtitle": "Coming Soon — Plushies & Tokens!",
		"playable": false,
		"side": -1,
		"z": -10.5,
		"accent": Color(1.0, 0.86, 0.22),
	},
	{
		"id": "cozy_bookshop",
		"title": "DOOR 6: COZY BOOKSHOP",
		"subtitle": "Coming Soon — Tomes & Bookmarks!",
		"playable": false,
		"side": 1,
		"z": -10.5,
		"accent": Color(0.32, 0.88, 0.52),
	},
]


func _ready() -> void:
	SoundManager.play_music("hallway")
	_setup_environment()
	_build_hallway_architecture()
	_house = HouseInterior.new()
	_house.name = "HouseInterior"
	add_child(_house)
	_build_doors()
	_setup_player()
	_setup_ui()
	GameState.settings_changed.connect(_sync_pixel_shader)
	_sync_pixel_shader()


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.11, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.95, 0.86, 0.78)
	e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)


func _make_static_box(size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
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


func _make_3d_plaque(parent: Node3D, pos: Vector3, plaque_size: Vector2, text: String, text_col: Color, font_px: int = 24) -> void:
	"""Physical 3D framed wooden sign mounted in world space (naturally readable up close, never a floating popup!)."""
	var sign_root := Node3D.new()
	sign_root.position = pos
	parent.add_child(sign_root)

	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(plaque_size.x, plaque_size.y, 0.06)
	bm.material = AssetHelper.make_pixel_material("res://assets/textures/props/wood_sign.png", 0.65)
	board.mesh = bm
	sign_root.add_child(board)

	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = Vector3(0.0, 0.0, 0.036)
	lbl.font_size = font_px
	lbl.pixel_size = 0.0042
	lbl.modulate = text_col
	lbl.outline_modulate = Color(0.08, 0.04, 0.12)
	lbl.outline_size = 6
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.no_depth_test = false
	lbl.shaded = false
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign_root.add_child(lbl)


func _build_hallway_architecture() -> void:
	var wood_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(4.0, 12.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hallway_wallpaper.png", 0.85, Vector3(8.0, 1.0, 1.0))
	var end_wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hallway_wallpaper.png", 0.85, Vector3(3.0, 1.0, 1.0))
	var runner_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hallway_runner.png", 0.9, Vector3(1.0, 8.0, 1.0))
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.24, 0.17, 0.30)
	ceil_mat.roughness = 0.9

	_make_static_box(Vector3(5.8, 0.2, 18.6), Vector3(0.0, -0.1, -5.5), wood_mat)
	_make_static_box(Vector3(5.8, 0.2, 18.6), Vector3(0.0, 3.7, -5.5), ceil_mat)
	_make_static_box(Vector3(0.2, 3.8, 18.6), Vector3(-2.8, 1.8, -5.5), wall_mat)
	_make_static_box(Vector3(0.2, 3.8, 18.6), Vector3(2.8, 1.8, -5.5), wall_mat)
	_make_static_box(Vector3(5.8, 3.8, 0.2), Vector3(0.0, 1.8, 3.7), end_wall_mat)
	# (North end wall is now the archway into the living room — built by HouseInterior.)

	var runner := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(2.3, 16.8)
	rm.material = runner_mat
	runner.mesh = rm
	runner.position = Vector3(0.0, 0.012, -5.5)
	add_child(runner)

	for lz in [1.2, -2.5, -6.5, -10.5]:
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, 3.1, lz)
		light.light_color = Color(1.0, 0.88, 0.68)
		light.light_energy = 1.65
		light.omni_range = 7.5
		add_child(light)

		var fixture := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.32, 0.22, 0.32)
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.90, 0.55)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.82, 0.42)
		fmat.emission_energy_multiplier = 2.2
		fm.material = fmat
		fixture.mesh = fm
		fixture.position = Vector3(0.0, 3.45, lz)
		add_child(fixture)

	# Physical 3D wooden welcome plaque mounted above the archway at the far end of the hallway!
	_make_3d_plaque(
		self,
		Vector3(0.0, 3.2, -14.58),
		Vector2(2.2, 0.48),
		"SORT ANYTHING!  ✦  PICK A DOOR",
		Color(1.0, 0.92, 0.52),
		22
	)


func _build_doors() -> void:
	for d in DOOR_DEFS:
		var side: int = int(d["side"])
		var z_pos: float = float(d["z"])
		var x_pos := float(side) * 2.64
		var rot_y := -PI * 0.5 if side > 0 else PI * 0.5
		var accent: Color = d["accent"]

		var door_root := StaticBody3D.new()
		door_root.collision_layer = 1 | 4
		door_root.position = Vector3(x_pos, 0.0, z_pos)
		door_root.rotation.y = rot_y
		door_root.set_meta("hall_door", d)

		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.6, 2.6, 0.42)
		col.shape = bs
		col.position = Vector3(0.0, 1.28, 0.05)
		door_root.add_child(col)

		var is_halloween: bool = (d["id"] == "halloween_candy")
		var is_potion: bool = (d["id"] == "potion_pantry")
		var is_aquarium: bool = (d["id"] == "aquarium_gallery")
		var door_glb := "res://assets/models/props/halloween_candy_door.glb" if is_halloween else ("res://assets/models/props/potion_pantry_door.glb" if is_potion else ("res://assets/models/props/aquarium_door.glb" if is_aquarium else "res://assets/models/props/hallway_door.glb"))
		var model := AssetHelper.instantiate_glb(door_glb, Vector3.ONE)
		door_root.add_child(model)

		if not is_halloween and not is_potion and not is_aquarium:
			var trim_mat := StandardMaterial3D.new()
			trim_mat.albedo_color = accent
			trim_mat.roughness = 0.55
			var top_bar := MeshInstance3D.new()
			var tb_m := BoxMesh.new()
			tb_m.size = Vector3(1.56, 0.14, 0.20)
			tb_m.material = trim_mat
			top_bar.mesh = tb_m
			top_bar.position = Vector3(0.0, 2.52, 0.04)
			door_root.add_child(top_bar)

		if is_halloween:
			_decorate_halloween_candy_door(door_root)
		elif is_potion:
			var pl := OmniLight3D.new()
			pl.position = Vector3(0.0, 2.2, 0.85)
			pl.light_color = Color(0.76, 0.40, 1.0)
			pl.light_energy = 1.9
			pl.omni_range = 4.6
			door_root.add_child(pl)
		elif is_aquarium:
			var al := OmniLight3D.new()
			al.position = Vector3(0.0, 1.95, 0.90)
			al.light_color = Color(0.18, 0.88, 0.96)
			al.light_energy = 2.0
			al.omni_range = 4.8
			door_root.add_child(al)

		add_child(door_root)

		# Clean physical 3D wooden sign mounted right above each door (NO floating pop-up UI!)
		var sign_txt: String = str(d["title"]).replace("DOOR ", "#")
		if is_halloween:
			sign_txt += "\n%d / %d" % [GameState.halloween_sorted, GameState.halloween_total]
		elif is_potion:
			sign_txt += "\n%d / %d DOSES" % [GameState.potions_purified, GameState.potions_total]
		elif is_aquarium:
			sign_txt += "\n%d / %d FISH" % [GameState.aquarium_sorted, GameState.aquarium_total]
		else:
			sign_txt += "\nCOMING SOON"
		_make_3d_plaque(
			door_root,
			Vector3(0.0, 2.92 if (is_halloween or is_potion or is_aquarium) else 2.80, 0.14),
			Vector2(1.54, 0.40),
			sign_txt,
			Color(1.0, 0.90, 0.45) if d["playable"] else (Color(0.55, 0.96, 1.0) if is_aquarium else Color(0.88, 0.84, 0.92)),
			19
		)

	_build_player_bedroom_door()


func _build_player_bedroom_door() -> void:
	"""The player's own bedroom door mounted on the South end-wall right behind spawn (Picture 2 location)!"""
	var door_root := StaticBody3D.new()
	door_root.collision_layer = 1 | 4
	door_root.position = Vector3(0.0, 0.0, 3.54)
	door_root.rotation.y = PI
	door_root.set_meta("hall_door", {
		"id": "player_bedroom",
		"title": "MY BEDROOM",
		"subtitle": "Your Cozy Room & Trinket Display Shelves",
		"playable": true,
	})

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 2.6, 0.42)
	col.shape = bs
	col.position = Vector3(0.0, 1.28, 0.05)
	door_root.add_child(col)

	door_root.add_child(AssetHelper.instantiate_glb("res://assets/models/props/hallway_door.glb", Vector3.ONE))

	# Cute pastel-pink trim bar matching the player's room personality!
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.98, 0.56, 0.78)
	trim_mat.roughness = 0.55
	var top_bar := MeshInstance3D.new()
	var tb_m := BoxMesh.new()
	tb_m.size = Vector3(1.56, 0.14, 0.20)
	tb_m.material = trim_mat
	top_bar.mesh = tb_m
	top_bar.position = Vector3(0.0, 2.52, 0.04)
	door_root.add_child(top_bar)

	add_child(door_root)
	_make_3d_plaque(
		door_root,
		Vector3(0.0, 2.82, 0.14),
		Vector2(1.42, 0.36),
		"MY BEDROOM\n★ TRINKET ROOM ★",
		Color(1.0, 0.82, 0.94),
		20
	)


func _decorate_halloween_candy_door(door_root: Node3D) -> void:
	# Clean 2D wrapped pastel-rainbow candy emblem baked right onto the gothic door panel (NO 3D protrusion!),
	# balanced symmetrically by the decorative Glass Candy Jar pedestal on the RIGHT and Jack-o'-Lantern on the LEFT!
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)

	# Decorative dark-wood pedestal + clear Glass Candy Jar filled with colorful candies on the RIGHT side!
	var ped := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.42, 0.62, 0.42)
	pm.material = dark_wood
	ped.mesh = pm
	ped.position = Vector3(0.98, 0.31, 0.30)
	door_root.add_child(ped)

	var disp_jar := AssetHelper.instantiate_glb("res://assets/models/props/candy_jar.glb", Vector3(0.75, 0.75, 0.75))
	disp_jar.position = Vector3(0.98, 0.62, 0.30)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.84, 0.94, 1.0, 0.28)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	_apply_mat_rec(disp_jar, gmat)
	door_root.add_child(disp_jar)

	var disp_lid := AssetHelper.instantiate_glb("res://assets/models/props/jar_lid.glb", Vector3(0.75, 0.75, 0.75))
	disp_lid.position = Vector3(0.98, 1.02, 0.30)
	door_root.add_child(disp_lid)

	var showcase := ["candy_corn", "lollipop", "pb_cup", "gummy_worm", "snockers", "eyeball_gum"]
	for i in range(showcase.size()):
		var ang := (float(i) / float(showcase.size())) * TAU
		var cnode := AssetHelper.instantiate_glb(CandyCatalog.get_model_path(showcase[i]), Vector3(0.78, 0.78, 0.78))
		cnode.position = Vector3(0.98 + cos(ang) * 0.08, 0.70 + float(i) * 0.045, 0.30 + sin(ang) * 0.08)
		cnode.rotation = Vector3(0.3, ang, 0.2)
		door_root.add_child(cnode)

	# Glowing Jack-o'-Lantern on the LEFT side balancing the display jar!
	var jack := AssetHelper.instantiate_glb("res://assets/models/props/jack_o_lantern.glb", Vector3(0.78, 0.78, 0.78))
	jack.position = Vector3(-0.98, 0.0, 0.30)
	door_root.add_child(jack)

	# Moody amber-violet gothic sconce glow
	var warm := OmniLight3D.new()
	warm.position = Vector3(0.0, 2.2, 0.85)
	warm.light_color = Color(1.0, 0.56, 0.22)
	warm.light_energy = 1.9
	warm.omni_range = 4.6
	door_root.add_child(warm)


func _apply_mat_rec(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_apply_mat_rec(c, mat)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = false
	_player.default_floor_surface = "wood"
	_player.footstep_surface_resolver = func(pos: Vector3) -> Dictionary:
		if HouseInterior.contains(pos):
			return {"surface": _house.get_floor_surface(pos)}
		var on_rug := (pos.y < 0.24 and absf(pos.x) <= 1.18 and pos.z >= -13.9 and pos.z <= 2.95)
		return {"surface": "rug" if on_rug else "wood"}
	_player.position = Vector3(0.0, 0.1, 1.8)
	add_child(_player)


func _setup_ui() -> void:
	# Optional Retro Pixel Shader Layer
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

	# Simple cozy Hallway HUD (ALL controls set MOUSE_FILTER_IGNORE so mouse look is NEVER blocked!)
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	# Top bubbly cozy cloud bar!
	var header_center := CenterContainer.new()
	header_center.anchor_left = 0.0
	header_center.anchor_right = 1.0
	header_center.offset_top = 14
	header_center.offset_bottom = 68
	header_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(header_center)

	var header := PanelContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.CREAM_BG, CuteUI.PEACH_BORDER, 22, 3, 6, 22, 8))
	header_center.add_child(header)

	var hlbl := Label.new()
	hlbl.text = "♥  The Sorting Hallway  ✦  ★ %d Coins  ✦  [WASD] Walk  [E / Click] Open Door  [Esc] Menu" % GameState.sugar_coins
	hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(hlbl, 14, CuteUI.INK_DARK)
	header.add_child(hlbl)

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
	toast_center.offset_top = 82
	toast_center.offset_bottom = 138
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", CuteUI.make_cloud_box(CuteUI.BUTTER_BG, CuteUI.PINK_BORDER, 22, 3, 6, 20, 8))
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_toast_label, 17, CuteUI.INK_DARK)
	_toast_panel.add_child(_toast_label)

	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_toggle_pause)
	add_child(_pause_ui)

	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_binder)
	add_child(_binder_ui)


var _binder_ui: TrinketBinderUI


func _sync_pixel_shader() -> void:
	if _pixel_overlay and _pixel_overlay.material is ShaderMaterial:
		var sm := _pixel_overlay.material as ShaderMaterial
		sm.set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		sm.set_shader_parameter("pixel_size", GameState.pixel_size)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _binder_ui and _binder_ui.visible:
			_close_binder()
		else:
			_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_binder"):
		if _binder_ui and _binder_ui.visible:
			_close_binder()
		elif not _is_paused:
			_open_binder()
		get_viewport().set_input_as_handled()
		return
	if not _is_paused and not (_binder_ui and _binder_ui.visible) and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			_player.set_mouse_captured(true)


func _open_binder() -> void:
	_is_paused = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_binder_ui.open_binder()


func _close_binder() -> void:
	_binder_ui.visible = false
	_is_paused = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _toggle_pause() -> void:
	_is_paused = not _is_paused
	_player.input_locked = _is_paused
	_player.set_mouse_captured(not _is_paused)
	if _is_paused:
		_pause_ui.open_menu(false)
	else:
		get_tree().paused = false
		_pause_ui.visible = false


func _show_toast(msg: String, dur: float, wrap: bool = false) -> void:
	"""wrap=true for Alice's longer inspect thoughts (keeps them to a readable column)."""
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	_toast_label.custom_minimum_size = Vector2(560, 0) if wrap else Vector2.ZERO
	if wrap:
		CuteUI.apply_body_font(_toast_label, 15, CuteUI.INK_DARK)
	else:
		CuteUI.apply_display_font(_toast_label, 17, CuteUI.INK_DARK)
	_toast_label.text = msg
	_toast_panel.reset_size()
	_toast_panel.visible = true
	_toast_timer = dur


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _is_paused:
		return

	var hit := _player.get_aim_ray(4.0)
	var aimed_door: Dictionary = {}
	var aimed_inspect: Dictionary = {}
	if not hit.is_empty():
		var col = hit.get("collider")
		if col and col.has_meta("hall_door"):
			aimed_door = col.get_meta("hall_door")
		elif col and col.has_meta("house_inspect"):
			aimed_inspect = col.get_meta("house_inspect")

	if not aimed_inspect.is_empty():
		_prompt_panel.visible = true
		_hud_prompt.text = str(aimed_inspect["title"])
		_hud_sub.text = "[E] Look"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_show_toast(str(aimed_inspect["text"]), 5.5, true)
			SoundManager.play_sfx("paper_rustle", randf_range(1.05, 1.2), -14.0)
		return

	if not aimed_door.is_empty():
		_prompt_panel.visible = true
		_hud_prompt.text = aimed_door["title"]
		if aimed_door["id"] == "player_bedroom":
			_hud_sub.text = "[E] or [Left-Click] Go Back Inside Alice's Bedroom"
		elif aimed_door["id"] == "potion_pantry":
			_hud_sub.text = "[E] or [Left-Click] Enter the Potion Pantry (Un-Mix & Purify Potions!)"
		elif aimed_door["playable"]:
			_hud_sub.text = "[E] or [Left-Click] Step Inside to Sort 10,000 Halloween Candies!"
		else:
			_hud_sub.text = "%s — [E / Click] Knock" % aimed_door["subtitle"]

		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			if aimed_door["playable"]:
				SoundManager.play_sfx("door_open", 1.0, -2.0)
				_player.input_locked = true
				enter_room_requested.emit(aimed_door["id"])
			else:
				SoundManager.play_sfx("door_knock", randf_range(0.95, 1.06), -2.0)
				_show_toast("✦  %s — %s!  ✦" % [aimed_door["title"], aimed_door["subtitle"]], 3.0)
	else:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			_prompt_panel.visible = true
			_hud_prompt.text = "Click anywhere to look around ♥"
			_hud_sub.text = "[WASD] Walk  ✦  [Esc] Pause & Settings"
		else:
			_prompt_panel.visible = false
			_hud_prompt.text = ""
			_hud_sub.text = ""
