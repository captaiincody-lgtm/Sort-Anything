class_name HallwayController
extends Node3D

## First-Person Mode-Selection Hallway Hub!
## Door 1: Halloween Candy (OPEN & PLAYABLE!)
## Doors 2-6: Future Themed Rooms (playable knock + cozy preview!)

signal enter_room_requested(room_id: String)

var _player: FirstPersonController
var _pause_ui: PauseSettingsUI
var _pixel_overlay: ColorRect
var _hud_prompt: Label
var _hud_sub: Label
var _toast_label: Label
var _toast_panel: PanelContainer
var _toast_timer: float = 0.0
var _is_paused: bool = false

const DOOR_DEFS: Array[Dictionary] = [
	{
		"id": "halloween_candy",
		"title": "DOOR 1: HALLOWEEN CANDY",
		"subtitle": "2,500+ Spooky-Sweet Candies!",
		"playable": true,
		"side": -1,
		"z": -1.5,
		"accent": Color(1.0, 0.52, 0.12),
	},
	{
		"id": "retro_toys",
		"title": "DOOR 2: RETRO TOY BOX",
		"subtitle": "Coming Soon — Pixel Blocks & Ducks!",
		"playable": false,
		"side": 1,
		"z": -1.5,
		"accent": Color(0.24, 0.82, 0.98),
	},
	{
		"id": "potion_pantry",
		"title": "DOOR 3: POTION PANTRY",
		"subtitle": "Coming Soon — Glowing Vials & Crystals!",
		"playable": false,
		"side": -1,
		"z": -6.0,
		"accent": Color(0.68, 0.32, 0.98),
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
	_setup_environment()
	_build_hallway_architecture()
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


func _build_hallway_architecture() -> void:
	var wood_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(4.0, 12.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hallway_wallpaper.png", 0.85, Vector3(8.0, 1.0, 1.0))
	var end_wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hallway_wallpaper.png", 0.85, Vector3(3.0, 1.0, 1.0))
	var runner_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hallway_runner.png", 0.9, Vector3(1.0, 8.0, 1.0))
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.24, 0.17, 0.30)
	ceil_mat.roughness = 0.9

	# Hallway spans Z = +3.5 (back behind player) to Z = -14.5 (far end), width = 5.4m, height = 3.6m
	_make_static_box(Vector3(5.8, 0.2, 18.6), Vector3(0.0, -0.1, -5.5), wood_mat)
	_make_static_box(Vector3(5.8, 0.2, 18.6), Vector3(0.0, 3.7, -5.5), ceil_mat)
	_make_static_box(Vector3(0.2, 3.8, 18.6), Vector3(-2.8, 1.8, -5.5), wall_mat)
	_make_static_box(Vector3(0.2, 3.8, 18.6), Vector3(2.8, 1.8, -5.5), wall_mat)
	_make_static_box(Vector3(5.8, 3.8, 0.2), Vector3(0.0, 1.8, 3.7), end_wall_mat)
	_make_static_box(Vector3(5.8, 3.8, 0.2), Vector3(0.0, 1.8, -14.7), end_wall_mat)

	# Plush hallway carpet runner
	var runner := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(2.3, 16.8)
	rm.material = runner_mat
	runner.mesh = rm
	runner.position = Vector3(0.0, 0.012, -5.5)
	add_child(runner)

	# Warm hanging ceiling lantern lights down the hallway!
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

	# Welcome Banner at the far end & overhead sign
	var title_sign := Label3D.new()
	title_sign.text = "★ SORT ANYTHING! ★\nWalk to Door 1 (Halloween Candy) on your left!"
	title_sign.font_size = 38
	title_sign.outline_size = 10
	title_sign.outline_modulate = Color(0.14, 0.06, 0.22)
	title_sign.modulate = Color(1.0, 0.92, 0.48)
	title_sign.pixel_size = 0.005
	title_sign.position = Vector3(0.0, 2.35, -14.4)
	add_child(title_sign)


func _build_doors() -> void:
	for d in DOOR_DEFS:
		var side: int = int(d["side"])
		var z_pos: float = float(d["z"])
		var x_pos := float(side) * 2.64
		# rot_y makes local +Z point INWARD toward the center of the hallway for BOTH sides!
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
		var door_glb := "res://assets/models/props/halloween_candy_door.glb" if is_halloween else "res://assets/models/props/hallway_door.glb"
		var model := AssetHelper.instantiate_glb(door_glb, Vector3.ONE)
		door_root.add_child(model)

		if not is_halloween:
			# Subtle colored arch header on teaser doors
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

		# Door plaque label facing +Z (INWARD into hallway!)
		var lbl := Label3D.new()
		var subtitle_txt: String = d["subtitle"]
		if is_halloween:
			subtitle_txt = "Sorted: %d / %d  •  [E / Click] ENTER!" % [GameState.halloween_sorted, GameState.halloween_total]
		lbl.text = "%s\n%s" % [d["title"], subtitle_txt]
		lbl.font_size = 24
		lbl.outline_size = 8
		lbl.outline_modulate = Color(0.12, 0.05, 0.18)
		lbl.modulate = Color(1.0, 0.94, 0.45) if d["playable"] else Color(0.88, 0.85, 0.92)
		lbl.pixel_size = 0.0034
		lbl.position = Vector3(0.0, 3.04 if is_halloween else 2.84, 0.18)
		door_root.add_child(lbl)

		# Showstopping Candy-Focused Halloween Door Decorations!
		if is_halloween:
			_decorate_halloween_candy_door(door_root)

		add_child(door_root)


func _decorate_halloween_candy_door(door_root: Node3D) -> void:
	# Sleek, gothic, uncluttered candy indication!
	# The gothic dark-oak & wrought-iron door already features a built-in stained-glass candy-jar emblem;
	# accent it cleanly with ONE glowing glass apothecary candy jar on a small dark-wood pedestal beside
	# the door, a single carved pumpkin lantern on the other side, and warm gothic porch light!
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)

	# Small gothic pedestal + glowing display glass jar filled with colorful candies on the right!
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

	# A few vivid 3D candies visible right inside the pedestal display jar!
	var showcase := ["candy_corn", "lollipop", "pb_cup", "gummy_worm", "snockers", "eyeball_gum"]
	for i in range(showcase.size()):
		var ang := (float(i) / float(showcase.size())) * TAU
		var cnode := AssetHelper.instantiate_glb(CandyCatalog.get_model_path(showcase[i]), Vector3(0.78, 0.78, 0.78))
		cnode.position = Vector3(0.98 + cos(ang) * 0.08, 0.70 + float(i) * 0.045, 0.30 + sin(ang) * 0.08)
		cnode.rotation = Vector3(0.3, ang, 0.2)
		door_root.add_child(cnode)

	# One tasteful subtle gothic candy icon crest centered cleanly on the door front
	var crest := AssetHelper.instantiate_glb(CandyCatalog.get_model_path("candy_corn"), Vector3(1.65, 1.65, 1.65))
	crest.position = Vector3(0.0, 2.66, 0.14)
	door_root.add_child(crest)

	# Single glowing Jack-o'-Lantern on the left side for moody gothic symmetry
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

	# Top title bar
	var header := PanelContainer.new()
	header.anchor_left = 0.5
	header.anchor_right = 0.5
	header.offset_left = -280
	header.offset_right = 280
	header.offset_top = 16
	header.offset_bottom = 72
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.08, 0.24, 0.86)
	sb.border_color = Color(1.0, 0.65, 0.22)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(10)
	header.add_theme_stylebox_override("panel", sb)
	root.add_child(header)

	var hlbl := Label.new()
	hlbl.text = "THE SORTING HALLWAY  •  ★ %d Coins  •  [WASD] Walk  [E/Click] Open Door  [Esc] Menu" % GameState.sugar_coins
	hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hlbl.add_theme_font_size_override("font_size", 14)
	hlbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	header.add_child(hlbl)

	var cross := ColorRect.new()
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -4
	cross.offset_right = 4
	cross.offset_top = -4
	cross.offset_bottom = 4
	cross.color = Color(1.0, 0.95, 0.80, 0.9)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cross)

	_hud_prompt = Label.new()
	_hud_prompt.anchor_left = 0.5
	_hud_prompt.anchor_right = 0.5
	_hud_prompt.anchor_top = 0.5
	_hud_prompt.anchor_bottom = 0.5
	_hud_prompt.offset_left = -280
	_hud_prompt.offset_right = 280
	_hud_prompt.offset_top = 20
	_hud_prompt.offset_bottom = 52
	_hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_prompt.add_theme_font_size_override("font_size", 20)
	_hud_prompt.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.20))
	_hud_prompt.add_theme_constant_override("outline_size", 5)
	root.add_child(_hud_prompt)

	_hud_sub = Label.new()
	_hud_sub.anchor_left = 0.5
	_hud_sub.anchor_right = 0.5
	_hud_sub.anchor_top = 0.5
	_hud_sub.anchor_bottom = 0.5
	_hud_sub.offset_left = -280
	_hud_sub.offset_right = 280
	_hud_sub.offset_top = 48
	_hud_sub.offset_bottom = 76
	_hud_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_sub.add_theme_font_size_override("font_size", 15)
	_hud_sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	root.add_child(_hud_sub)

	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -290
	_toast_panel.offset_right = 290
	_toast_panel.offset_top = 92
	_toast_panel.offset_bottom = 142
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", sb)
	_toast_panel.visible = false
	root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.add_theme_font_size_override("font_size", 17)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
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
		_pause_ui.visible = false


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _is_paused:
		return

	var hit := _player.get_aim_ray(4.0)
	var aimed_door: Dictionary = {}
	if not hit.is_empty():
		var col = hit.get("collider")
		if col and col.has_meta("hall_door"):
			aimed_door = col.get_meta("hall_door")

	if not aimed_door.is_empty():
		_hud_prompt.text = aimed_door["title"]
		if aimed_door["playable"]:
			_hud_sub.text = "[E] or [Left-Click] Step Inside to Sort 2,500 Halloween Candies!"
		else:
			_hud_sub.text = "%s — [E / Click] Knock" % aimed_door["subtitle"]

		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			if aimed_door["playable"]:
				SoundManager.play_sfx("door_open", 1.0, -2.0)
				_player.input_locked = true
				enter_room_requested.emit(aimed_door["id"])
			else:
				SoundManager.play_sfx("door_knock", randf_range(0.95, 1.06), -2.0)
				_toast_label.text = "%s — %s!" % [aimed_door["title"], aimed_door["subtitle"]]
				_toast_panel.visible = true
				_toast_timer = 3.0
	else:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			_hud_prompt.text = "Click anywhere to look around"
			_hud_sub.text = "[WASD] Walk  •  [Esc] Pause & Settings"
		else:
			_hud_prompt.text = ""
			_hud_sub.text = ""
