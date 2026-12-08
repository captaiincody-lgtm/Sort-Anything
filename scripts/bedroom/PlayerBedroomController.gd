class_name PlayerBedroomController
extends Node3D

## Alice's Cute-Goth Teenager Personal Bedroom! (Also serves as the live 3D Start Menu background!)
##  - Heavy cute-goth aesthetic: red & black punk plaid bed, hot-pink Hello Kitty-inspired checkered rug,
##    hot-pink accents, Avril Lavigne punk-princess & goth-kitty posters, spiky gothic electric guitar,
##    hot-pink & black cat-ear gamer-girl chair, raised ceiling w/ spinning ceiling fan & hanging dream catcher!
##  - Almost EVERYTHING is interactable:
##     * 3 Cute-Goth Plushies (with woven "ALICE ♥" name tags!) -> full 360-degree free mouse trackball inspection + squeeze!
##     * Retro-Goth Vinyl Record Player + Vinyl Shelf w/ 5 playable punk/metal & cutesy-girl vinyl records!
##     * Spiky Gothic Electric Guitar ([E] strum distorted power chord!)
##     * Hot-Pink Gamer Chair ([E] spin!), Ceiling Fan ([E] cycle speed!), CRT PC ([E] check desktop!), Fairy Lights ([E] toggle!)
##     * 18 dedicated open spots on shelves & dresser where earned Trinkets pop up as 3D decorations!

signal exit_to_hallway_requested()

const VINYL_TRACKS: Array[Dictionary] = [
	{
		"id": "vinyl_punk_sk8r",
		"title": "Pink Plaid Riot",
		"genre": "2000s Pop-Punk",
		"color": Color(1.0, 0.14, 0.56),
		"cover": "res://assets/textures/vinyls/vinyl_punk_sk8r.png",
	},
	{
		"id": "vinyl_metal_crypt",
		"title": "Velvet Crypt",
		"genre": "Gothic Heavy Metal",
		"color": Color(0.76, 0.08, 0.22),
		"cover": "res://assets/textures/vinyls/vinyl_metal_crypt.png",
	},
	{
		"id": "vinyl_emo_anthem",
		"title": "Black Eyeliner",
		"genre": "Emo / Post-Hardcore",
		"color": Color(0.62, 0.16, 0.92),
		"cover": "res://assets/textures/vinyls/vinyl_emo_anthem.png",
	},
	{
		"id": "vinyl_kawaii_pop",
		"title": "Strawberry Ribbon",
		"genre": "Cutesy Kawaii Pop",
		"color": Color(1.0, 0.54, 0.82),
		"cover": "res://assets/textures/vinyls/vinyl_kawaii_pop.png",
	},
	{
		"id": "vinyl_dreamy_girl",
		"title": "Plushie Daydream",
		"genre": "Cute Bedroom Pop",
		"color": Color(0.74, 0.62, 1.0),
		"cover": "res://assets/textures/vinyls/vinyl_dreamy_girl.png",
	},
]

const HOT_PINK := Color(1.0, 0.16, 0.58)
const HOT_PINK_SOFT := Color(1.0, 0.44, 0.74)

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

# Interactive cute-goth room props!
var _fan_blades: Node3D
var _dream_catcher: Node3D
var _fan_speed_idx: int = 1 # 0=Off, 1=Cozy Slow, 2=Breezy Fast
var _gamer_chair: Node3D
var _chair_spin_vel: float = 0.0
var _guitar_node: Node3D
var _guitar_shake_t: float = 0.0
var _fairy_bulbs: Array[StandardMaterial3D] = []
var _fairy_mode: int = 0 # 0=Hot Pink, 1=Twinkle, 2=Dim Goth
var _pc_msg_idx: int = 0

# Vinyl Record Player & Shelf state
var _held_vinyl_idx: int = -1
var _held_vinyl_viewmodel: Node3D
var _playing_vinyl_idx: int = -1
var _turntable_disc: Node3D
var _turntable_label_mat: StandardMaterial3D
var _shelf_vinyl_nodes: Array[Node3D] = []

# Full 360-degree Plushie Inspection state (with woven "ALICE" name tags!)
var _inspecting_plush: Dictionary = {}
var _inspect_pivot: Node3D
var _inspect_squeeze_t: float = 0.0

var _in_title_menu: bool = false
var _ui_open: bool = false


func _ready() -> void:
	SoundManager.play_music("hallway")
	_setup_environment()
	_build_bedroom_architecture()
	_build_ceiling_fan_and_dream_catcher()
	_build_personal_bedroom_furniture()
	_build_vinyl_shelf_and_record_player()
	_setup_trinket_display_spots()
	_refresh_room_trinkets()
	_setup_player()
	_setup_player_hand_props()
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
	e.background_color = Color(0.12, 0.07, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.92, 0.78, 0.88)
	e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	# Warm ceiling fan lamp + vibrant hot-pink goth bedroom glow + CRT monitor glow!
	for ldef in [
		[Vector3(0.0, 3.65, 0.0), Color(1.0, 0.88, 0.90), 1.95, 11.0],
		[Vector3(-2.4, 2.0, -1.6), Color(1.0, 0.24, 0.64), 1.40, 6.2],
		[Vector3(2.2, 1.5, -1.8), Color(0.62, 0.86, 1.0), 1.05, 5.0],
		[Vector3(-2.2, 1.6, 1.6), Color(1.0, 0.28, 0.62), 0.90, 4.8],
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
	"""Raised 4.25m-ceiling cute-goth teenager bedroom for Alice!
	Dark wood floor, gothic plum walls, hot-pink & black Hello Kitty rug, and Hallway exit door."""
	var floor_mat := AssetHelper.make_pixel_material("res://assets/textures/props/wood_warm.png", 0.72, Vector3(5.0, 5.0, 1.0))
	var wall_mat := AssetHelper.make_pixel_material("res://assets/textures/props/bedroom_wall.png", 0.86, Vector3(4.0, 1.2, 1.0))
	var ceil_mat := AssetHelper.make_pixel_material("res://assets/textures/props/ceiling_planks.png", 0.84, Vector3(4.0, 4.0, 1.0))
	var trim_mat := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.70, Vector3(4.0, 1.0, 1.0))

	# Floor & RAISED Ceiling (Y = 4.25 so ceiling fan + dream catcher fit gracefully!)
	_make_static_box(Vector3(7.4, 0.2, 7.0), Vector3(0.0, -0.1, 0.0), floor_mat)
	_make_static_box(Vector3(7.4, 0.2, 7.0), Vector3(0.0, 4.35, 0.0), ceil_mat)

	# 4 Taller Walls (4.45m tall)
	_make_static_box(Vector3(7.4, 4.45, 0.2), Vector3(0.0, 2.15, -3.4), wall_mat)
	_make_static_box(Vector3(7.4, 4.45, 0.2), Vector3(0.0, 2.15, 3.4), wall_mat)
	_make_static_box(Vector3(0.2, 4.45, 7.0), Vector3(-3.6, 2.15, 0.0), wall_mat)
	_make_static_box(Vector3(0.2, 4.45, 7.0), Vector3(3.6, 2.15, 0.0), wall_mat)

	# Baseboards & Raised Crown Molding
	for yt in [0.08, 4.16]:
		_make_decor_box(Vector3(7.1, 0.14, 0.08), Vector3(0.0, yt, -3.28), trim_mat)
		_make_decor_box(Vector3(7.1, 0.14, 0.08), Vector3(0.0, yt, 3.28), trim_mat)
		_make_decor_box(Vector3(0.08, 0.14, 6.7), Vector3(-3.48, yt, 0.0), trim_mat)
		_make_decor_box(Vector3(0.08, 0.14, 6.7), Vector3(3.48, yt, 0.0), trim_mat)

	# Hot-Pink & Black Checkered Hello Kitty-Inspired Rug in the center of Alice's room!
	var rug_mat := AssetHelper.make_pixel_material("res://assets/textures/props/hotpink_kitty_rug.png", 0.94, Vector3(1.0, 1.0, 1.0))
	var rug := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(3.4, 2.9)
	rm.material = rug_mat
	rug.mesh = rm
	rug.position = Vector3(0.0, 0.008, 0.15)
	add_child(rug)

	# Exit Bedroom Door on South Wall (leads out into The Sorting Hallway!)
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

	# Vibrant Hot-Pink trim bar & 3D sign above Alice's bedroom door
	var pink_trim := StandardMaterial3D.new()
	pink_trim.albedo_color = HOT_PINK
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.55, 0.12, 0.16)
	bm.material = pink_trim
	bar.mesh = bm
	bar.position = Vector3(0.0, 2.52, 0.05)
	door.add_child(bar)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "ALICE'S ROOM  →  HALLWAY"
	sign_lbl.position = Vector3(0.0, 2.75, 0.12)
	sign_lbl.font_size = 22
	sign_lbl.pixel_size = 0.0040
	sign_lbl.modulate = Color(1.0, 0.86, 0.94)
	sign_lbl.outline_modulate = Color(0.14, 0.05, 0.18)
	sign_lbl.outline_size = 6
	sign_lbl.shaded = false
	door.add_child(sign_lbl)
	add_child(door)


func _build_ceiling_fan_and_dream_catcher() -> void:
	"""Center-room matte-black & hot-pink Ceiling Fan with a Goth-Cute Dream Catcher hanging right beneath it!"""
	var fan_root := StaticBody3D.new()
	fan_root.name = "CeilingFan"
	fan_root.collision_layer = 4
	fan_root.position = Vector3(0.0, 4.25, 0.0)
	fan_root.set_meta("ceiling_fan", true)
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(1.1, 1.5, 1.1)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, -0.75, 0.0)
	fan_root.add_child(fcol)

	var mount := AssetHelper.instantiate_glb("res://assets/models/props/ceiling_fan_mount.glb", Vector3(1.18, 1.18, 1.18))
	fan_root.add_child(mount)

	_fan_blades = AssetHelper.instantiate_glb("res://assets/models/props/ceiling_fan_blades.glb", Vector3(1.18, 1.18, 1.18))
	_fan_blades.position = Vector3(0.0, -0.34, 0.0)
	fan_root.add_child(_fan_blades)

	# Dream Catcher dangling gracefully right from the center of the ceiling fan!
	_dream_catcher = AssetHelper.instantiate_glb("res://assets/models/props/dream_catcher.glb", Vector3(1.15, 1.15, 1.15))
	_dream_catcher.name = "DreamCatcher"
	_dream_catcher.position = Vector3(0.0, -0.54, 0.0)
	fan_root.add_child(_dream_catcher)

	add_child(fan_root)


func _attach_alice_tag(plush_root: Node3D, local_pos: Vector3) -> void:
	"""Attaches a crisp woven cream-and-hot-pink fabric tag reading 'ALICE ♥' right onto the plushie!"""
	var tag_mat := AssetHelper.make_pixel_material("res://assets/textures/props/tag_alice.png", 0.85)
	tag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tag_mi := MeshInstance3D.new()
	tag_mi.name = "AlicePlushTag"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.072, 0.036, 0.004)
	bm.material = tag_mat
	tag_mi.mesh = bm
	tag_mi.position = local_pos
	tag_mi.rotation_degrees = Vector3(8.0, 22.0, -14.0)
	plush_root.add_child(tag_mi)


func _spawn_interactive_plush(plush_name: String, glb_path: String, pos: Vector3, rot_y_deg: float, sc: float, tag_offset: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Plush_%s" % plush_name.replace(" ", "")
	body.collision_layer = 4
	body.position = pos
	body.rotation_degrees.y = rot_y_deg

	var col := CollisionShape3D.new()
	var bs := SphereShape3D.new()
	bs.radius = 0.24
	col.shape = bs
	col.position = Vector3(0.0, 0.22, 0.0)
	body.add_child(col)

	var visual := Node3D.new()
	visual.name = "Visual"
	var mesh_node := AssetHelper.instantiate_glb(glb_path, Vector3(sc, sc, sc))
	visual.add_child(mesh_node)
	_attach_alice_tag(visual, tag_offset)
	body.add_child(visual)

	body.set_meta("plushie", {
		"name": plush_name,
		"glb": glb_path,
		"scale": sc,
		"tag_offset": tag_offset,
		"body": body,
		"visual": visual,
	})
	add_child(body)


func _build_personal_bedroom_furniture() -> void:
	"""Alice's Cute-Goth Teenager Bedroom:
	- Red & black punk plaid comforter + hot-pink & goth black pillows
	- 3 interactive cute-goth plushies (Hello Kitty-style Bow Kitty, Goth Bunny, Horned Kitty) w/ 'ALICE' tags!
	- Retro CRT PC Desk + Hot-Pink & Black Cat-Ear Gamer-Girl Chair ([E] spin!)
	- Spiky Gothic Electric Guitar ([E] strum power chord!)
	- Avril Lavigne punk-princess poster + Cute-Goth Kitty poster + Death Metal posters
	- Hot-pink fairy string lights ([E] toggle!) & open shelves/dresser for earned Trinkets!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.70)
	var red_plaid := AssetHelper.make_pixel_material("res://assets/textures/props/red_black_plaid.png", 0.90, Vector3(2.2, 2.6, 1.0))

	# 1. CUTE-GOTH BED (West-North corner: red & black punk plaid comforter!)
	_make_static_box(Vector3(1.75, 0.30, 2.25), Vector3(-2.35, 0.22, -1.85), dark_wood)
	_make_static_box(Vector3(1.85, 1.18, 0.14), Vector3(-2.35, 0.62, -3.02), dark_wood)
	_make_decor_box(Vector3(1.62, 0.26, 2.08), Vector3(-2.35, 0.48, -1.85), red_plaid)

	# Hot-pink & gothic charcoal pillows
	var p_hotpink := StandardMaterial3D.new()
	p_hotpink.albedo_color = HOT_PINK
	p_hotpink.roughness = 0.88
	var p_dark := StandardMaterial3D.new()
	p_dark.albedo_color = Color(0.11, 0.08, 0.14)
	p_dark.roughness = 0.90
	_make_decor_box(Vector3(0.62, 0.16, 0.42), Vector3(-2.68, 0.68, -2.68), p_hotpink, Vector3(14.0, 8.0, 0.0))
	_make_decor_box(Vector3(0.62, 0.16, 0.42), Vector3(-2.00, 0.68, -2.65), p_dark, Vector3(12.0, -10.0, 0.0))

	# 3 Interactive Cute-Goth Plushies with woven "ALICE ♥" tags (pick up & full 360° rotate!)
	_spawn_interactive_plush("Goth Bow Kitty Plush", "res://assets/models/props/kitty_bow_plush.glb", Vector3(-2.32, 0.61, -2.02), 16.0, 1.12, Vector3(0.125, 0.12, -0.02))
	_spawn_interactive_plush("Hot-Pink Goth Bunny Plush", "res://assets/models/props/edgy_plush_bunny.glb", Vector3(-2.82, 0.61, -2.26), 36.0, 1.08, Vector3(0.115, 0.14, 0.02))
	_spawn_interactive_plush("Spiky Horned Kitty Plush", "res://assets/models/props/edgy_plush_kitty.glb", Vector3(-1.82, 0.61, -2.22), -26.0, 1.06, Vector3(0.115, 0.13, 0.02))

	# 2. COMPUTER DESK WITH INTERACTIVE CRT PC & HOT-PINK CAT-EAR GAMER-GIRL CHAIR!
	_make_static_box(Vector3(1.85, 0.08, 0.92), Vector3(2.15, 0.76, -2.55), dark_wood)
	for lx in [1.30, 3.00]:
		for lz in [-2.95, -2.15]:
			_make_static_box(Vector3(0.08, 0.74, 0.08), Vector3(lx, 0.37, lz), dark_wood)

	var pc_body := StaticBody3D.new()
	pc_body.name = "RetroCRTPC"
	pc_body.collision_layer = 4
	pc_body.position = Vector3(2.05, 0.80, -2.58)
	pc_body.rotation_degrees.y = 180.0
	pc_body.set_meta("crt_pc", true)
	var pccol := CollisionShape3D.new()
	var pcbox := BoxShape3D.new()
	pcbox.size = Vector3(1.1, 0.65, 0.65)
	pccol.shape = pcbox
	pccol.position = Vector3(0.0, 0.30, 0.0)
	pc_body.add_child(pccol)
	pc_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/pc_crt_setup.glb", Vector3(1.18, 1.18, 1.18)))
	add_child(pc_body)

	# Hot-Pink & Matte-Black Cat-Ear Gamer-Girl Racing Chair ([E] spin!)
	var chair_body := StaticBody3D.new()
	chair_body.name = "GamerGirlChair"
	chair_body.collision_layer = 1 | 4
	chair_body.position = Vector3(2.05, 0.0, -1.62)
	chair_body.rotation_degrees.y = 165.0
	chair_body.set_meta("gamer_chair", true)
	var chcol := CollisionShape3D.new()
	var chbox := BoxShape3D.new()
	chbox.size = Vector3(0.68, 1.32, 0.68)
	chcol.shape = chbox
	chcol.position = Vector3(0.0, 0.66, 0.0)
	chair_body.add_child(chcol)
	_gamer_chair = AssetHelper.instantiate_glb("res://assets/models/props/gamer_chair.glb", Vector3(1.06, 1.06, 1.06))
	chair_body.add_child(_gamer_chair)
	add_child(chair_body)

	# 3. OPEN TRINKET DISPLAY SHELVES & DRESSER (ready to showcase earned Trinkets!)
	_make_static_box(Vector3(2.10, 0.07, 0.36), Vector3(-0.08, 1.56, -3.14), dark_wood)
	_make_static_box(Vector3(2.10, 0.07, 0.36), Vector3(-0.08, 2.08, -3.14), dark_wood)

	var shelf_sign := Label3D.new()
	shelf_sign.text = "♥ ALICE'S TRINKETS ♥"
	shelf_sign.position = Vector3(-0.08, 2.48, -3.26)
	shelf_sign.font_size = 20
	shelf_sign.pixel_size = 0.0038
	shelf_sign.modulate = HOT_PINK_SOFT
	shelf_sign.outline_modulate = Color(0.14, 0.05, 0.18)
	shelf_sign.outline_size = 5
	shelf_sign.shaded = false
	add_child(shelf_sign)

	# Clean open dresser on East wall
	_make_static_box(Vector3(0.68, 0.88, 1.85), Vector3(3.15, 0.44, 0.65), dark_wood)

	# 4. RAZOR-SHARP SPIKY GOTHIC ELECTRIC GUITAR ([E] strum distorted power chord!)
	var guitar_body := StaticBody3D.new()
	guitar_body.name = "GothicGuitar"
	guitar_body.collision_layer = 4
	guitar_body.position = Vector3(-3.18, 0.0, -0.05)
	guitar_body.rotation_degrees = Vector3(-10.0, 82.0, 0.0)
	guitar_body.set_meta("gothic_guitar", true)
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(0.46, 1.18, 0.24)
	gcol.shape = gbox
	gcol.position = Vector3(0.0, 0.56, 0.0)
	guitar_body.add_child(gcol)
	_guitar_node = AssetHelper.instantiate_glb("res://assets/models/props/bedroom_guitar.glb", Vector3(1.16, 1.16, 1.16))
	guitar_body.add_child(_guitar_node)
	add_child(guitar_body)

	# 5. AVRIL LAVIGNE + CUTE-GOTH KITTY + SPIKY DEATH METAL WALL POSTERS!
	var posters := [
		["poster_avril", Vector3(-3.46, 2.15, -1.65), Vector3(0.0, 90.0, -2.0), Vector2(0.98, 1.32)],
		["poster_crypt", Vector3(-3.46, 2.12, 0.25), Vector3(0.0, 90.0, 2.6), Vector2(0.94, 1.26)],
		["poster_kitty_goth", Vector3(3.46, 2.18, -1.85), Vector3(0.0, -90.0, -2.2), Vector2(0.96, 1.28)],
		["poster_vampire", Vector3(3.46, 2.10, 0.65), Vector3(0.0, -90.0, 2.4), Vector2(0.94, 1.26)],
		["poster_skull", Vector3(1.85, 2.22, 3.26), Vector3(0.0, 180.0, -2.0), Vector2(0.92, 1.24)],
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

	# 6. HOT-PINK & NEON FAIRY STRING LIGHTS draped high along the North wall + interactive Light Switch!
	_fairy_bulbs.clear()
	var fairy_cols := [HOT_PINK, Color(1.0, 0.55, 0.85), Color(0.96, 0.14, 0.42)]
	for fi in range(18):
		var u := float(fi) / 17.0
		var fx := lerpf(-3.25, 3.25, u)
		var sag := absf(sin(u * PI * 3.0)) * 0.26
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.030
		sm.radial_segments = 6
		sm.rings = 4
		var fm := StandardMaterial3D.new()
		var fc: Color = fairy_cols[fi % fairy_cols.size()]
		fm.albedo_color = fc
		fm.emission_enabled = true
		fm.emission = fc
		fm.emission_energy_multiplier = 3.2
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = fm
		b.mesh = sm
		b.position = Vector3(fx, 3.68 - sag, -3.25)
		add_child(b)
		_fairy_bulbs.append(fm)

	# Interactive Wall Light Switch right beside the Hallway Door!
	var sw := StaticBody3D.new()
	sw.name = "FairyLightSwitch"
	sw.collision_layer = 4
	sw.position = Vector3(-1.05, 1.32, 3.26)
	sw.set_meta("fairy_switch", true)
	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(0.22, 0.28, 0.12)
	scol.shape = sbox
	sw.add_child(scol)
	var plate := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(0.10, 0.15, 0.025)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = HOT_PINK
	pbm.material = pmat
	plate.mesh = pbm
	sw.add_child(plate)
	add_child(sw)


func _build_vinyl_shelf_and_record_player() -> void:
	"""Builds Alice's Retro-Goth Vinyl Record Player + Vinyl Record Shelf holding 5 playable records!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.68)

	# Vinyl Console Table along West-South wall (x = -3.05, z = 1.75)
	_make_static_box(Vector3(0.74, 0.78, 1.65), Vector3(-3.08, 0.39, 1.75), dark_wood)

	# Retro-Goth Hot-Pink & Black Record Player sitting on the console!
	var rp_body := StaticBody3D.new()
	rp_body.name = "RecordPlayer"
	rp_body.collision_layer = 4
	rp_body.position = Vector3(-3.04, 0.78, 1.48)
	rp_body.rotation_degrees.y = 90.0
	rp_body.set_meta("record_player", true)
	var rpcol := CollisionShape3D.new()
	var rpbox := BoxShape3D.new()
	rpbox.size = Vector3(0.56, 0.38, 0.48)
	rpcol.shape = rpbox
	rpcol.position = Vector3(0.0, 0.18, 0.0)
	rp_body.add_child(rpcol)
	rp_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/record_player.glb", Vector3(1.12, 1.12, 1.12)))

	# Spinning vinyl disc on the turntable platter (visible when playing a record!)
	_turntable_disc = Node3D.new()
	_turntable_disc.position = Vector3(-0.04, 0.18, 0.01)
	_turntable_disc.visible = false
	var d_mi := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.165
	dcyl.bottom_radius = 0.165
	dcyl.height = 0.008
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.05, 0.04, 0.06)
	dmat.roughness = 0.22
	dcyl.material = dmat
	d_mi.mesh = dcyl
	_turntable_disc.add_child(d_mi)

	var lbl_mi := MeshInstance3D.new()
	var lcyl := CylinderMesh.new()
	lcyl.top_radius = 0.058
	lcyl.bottom_radius = 0.058
	lcyl.height = 0.010
	_turntable_label_mat = StandardMaterial3D.new()
	_turntable_label_mat.albedo_color = HOT_PINK
	lcyl.material = _turntable_label_mat
	lbl_mi.mesh = lcyl
	_turntable_disc.add_child(lbl_mi)
	rp_body.add_child(_turntable_disc)
	add_child(rp_body)

	# Floating Vinyl Record Shelf right above the Record Player displaying all 5 colorful vinyl sleeves!
	_make_static_box(Vector3(0.32, 0.06, 1.95), Vector3(-3.36, 1.48, 1.75), dark_wood)

	var v_lbl := Label3D.new()
	v_lbl.text = "♫ VINYL SHELF ♫"
	v_lbl.position = Vector3(-3.45, 2.02, 1.75)
	v_lbl.rotation_degrees.y = 90.0
	v_lbl.font_size = 18
	v_lbl.pixel_size = 0.0038
	v_lbl.modulate = HOT_PINK_SOFT
	v_lbl.outline_modulate = Color(0.14, 0.05, 0.18)
	v_lbl.outline_size = 5
	v_lbl.shaded = false
	add_child(v_lbl)

	_shelf_vinyl_nodes.clear()
	for i in range(VINYL_TRACKS.size()):
		var vinfo: Dictionary = VINYL_TRACKS[i]
		var vz := 0.98 + float(i) * 0.37
		var vbody := StaticBody3D.new()
		vbody.name = "Vinyl_%s" % vinfo["id"]
		vbody.collision_layer = 4
		vbody.position = Vector3(-3.36, 1.70, vz)
		vbody.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		vbody.set_meta("vinyl_record", i)

		var vcol := CollisionShape3D.new()
		var vbox := BoxShape3D.new()
		vbox.size = Vector3(0.34, 0.34, 0.10)
		vcol.shape = vbox
		vbody.add_child(vcol)

		# Colorful album jacket sleeve with crisp cover art!
		var sleeve := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.32, 0.32, 0.018)
		var smat := AssetHelper.make_pixel_material(str(vinfo["cover"]), 0.65)
		sbm.material = smat
		sleeve.mesh = sbm
		vbody.add_child(sleeve)

		# Black vinyl disc peeking stylishly out the right side of the sleeve!
		var peek := MeshInstance3D.new()
		var pcyl := CylinderMesh.new()
		pcyl.top_radius = 0.14
		pcyl.bottom_radius = 0.14
		pcyl.height = 0.008
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.06, 0.05, 0.08)
		pmat.roughness = 0.20
		pcyl.material = pmat
		peek.mesh = pcyl
		peek.position = Vector3(0.065, 0.0, -0.002)
		peek.rotation_degrees.x = 90.0
		vbody.add_child(peek)

		add_child(vbody)
		_shelf_vinyl_nodes.append(vbody)


func _setup_trinket_display_spots() -> void:
	"""18 dedicated open display spots on Alice's floating wall shelves and East dresser!"""
	_trinket_shelf_root = Node3D.new()
	_trinket_shelf_root.name = "EarnedRoomTrinkets"
	add_child(_trinket_shelf_root)

	_trinket_spots.clear()
	for i in range(6):
		_trinket_spots.append(Vector3(-0.92 + float(i) * 0.34, 2.12, -3.10))
	for i in range(6):
		_trinket_spots.append(Vector3(-0.92 + float(i) * 0.34, 1.60, -3.10))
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
	_player.position = Vector3(0.15, 0.1, 1.55)
	add_child(_player)


func _setup_player_hand_props() -> void:
	# Held Vinyl Record viewmodel (shown when carrying a vinyl from shelf to Record Player!)
	_held_vinyl_viewmodel = Node3D.new()
	_held_vinyl_viewmodel.name = "HeldVinylViewmodel"
	_held_vinyl_viewmodel.position = Vector3(0.24, -0.22, -0.46)
	_held_vinyl_viewmodel.rotation_degrees = Vector3(22.0, -24.0, 8.0)
	_held_vinyl_viewmodel.visible = false
	_player.camera.add_child(_held_vinyl_viewmodel)

	var disc := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.155
	dcyl.bottom_radius = 0.155
	dcyl.height = 0.008
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.06, 0.05, 0.08)
	dmat.roughness = 0.20
	dcyl.material = dmat
	disc.mesh = dcyl
	disc.rotation_degrees.x = 90.0
	_held_vinyl_viewmodel.add_child(disc)

	var lbl := MeshInstance3D.new()
	lbl.name = "HeldVinylLabel"
	var lcyl := CylinderMesh.new()
	lcyl.top_radius = 0.056
	lcyl.bottom_radius = 0.056
	lcyl.height = 0.011
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = HOT_PINK
	lcyl.material = lmat
	lbl.mesh = lcyl
	lbl.rotation_degrees.x = 90.0
	_held_vinyl_viewmodel.add_child(lbl)

	# Full 360-degree Plushie Inspection Pivot right in front of Alice's camera!
	_inspect_pivot = Node3D.new()
	_inspect_pivot.name = "PlushInspectPivot"
	_inspect_pivot.position = Vector3(0.0, -0.04, -0.58)
	_inspect_pivot.visible = false
	_player.camera.add_child(_inspect_pivot)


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

	# Minimalist Cozy Bedroom HUD (hidden during Start Menu!)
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
	prompt_center.offset_top = 24
	prompt_center.offset_bottom = 76
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(1.0, 0.96, 0.98, 0.84)
	psb.border_color = HOT_PINK
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(12)
	psb.content_margin_left = 10
	psb.content_margin_right = 10
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
	_prompt_panel.add_theme_stylebox_override("panel", psb)
	_prompt_panel.visible = false
	prompt_center.add_child(_prompt_panel)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 1)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(pv)

	_hud_prompt = Label.new()
	_hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_hud_prompt, 13, CuteUI.INK_DARK)
	pv.add_child(_hud_prompt)

	_hud_sub = Label.new()
	_hud_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_hud_sub, 11, CuteUI.INK_ACCENT)
	pv.add_child(_hud_sub)

	var toast_center := CenterContainer.new()
	toast_center.anchor_left = 0.0
	toast_center.anchor_right = 1.0
	toast_center.offset_top = 12
	toast_center.offset_bottom = 46
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(1.0, 0.96, 0.88, 0.88)
	tsb.border_color = HOT_PINK
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(14)
	tsb.content_margin_left = 12
	tsb.content_margin_right = 12
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 4
	_toast_panel.add_theme_stylebox_override("panel", tsb)
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_body_font(_toast_label, 12, CuteUI.INK_DARK)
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
	_show_toast("Welcome to Alice's room! Try the record player, plushies, guitar, or head out to the Hallway!", 4.0)


func _on_start_load_game() -> void:
	SoundManager.play_sfx("upgrade_buy", 1.0, -3.0)
	GameState.load_game()
	_refresh_room_trinkets()
	await _start_menu.fade_out_and_hide()
	_enter_gameplay_mode()
	_show_toast("Welcome back, Alice! Head out your door to The Sorting Hallway!", 3.2)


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


func _show_toast(msg: String, dur: float = 2.8) -> void:
	_toast_label.text = "✦ %s ✦" % msg
	_toast_panel.visible = true
	_toast_timer = dur


func _sync_pixel_shader() -> void:
	if _pixel_overlay and _pixel_overlay.material is ShaderMaterial:
		var sm := _pixel_overlay.material as ShaderMaterial
		sm.set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		sm.set_shader_parameter("pixel_size", GameState.pixel_size)


# ---------------- Full 360-Degree Plushie Inspection ----------------

func _start_inspect_plush(pinfo: Dictionary) -> void:
	if not _inspecting_plush.is_empty():
		_stop_inspect_plush()
	_inspecting_plush = pinfo
	(pinfo["body"] as StaticBody3D).visible = false
	for c in _inspect_pivot.get_children():
		c.queue_free()

	var holder := Node3D.new()
	var sc: float = float(pinfo["scale"]) * 0.92
	var m := AssetHelper.instantiate_glb(str(pinfo["glb"]), Vector3(sc, sc, sc))
	m.position = Vector3(0.0, -0.20, 0.0) # Center plush around trackball pivot!
	holder.add_child(m)
	_attach_alice_tag(holder, (pinfo["tag_offset"] as Vector3) - Vector3(0.0, 0.20, 0.0))
	_inspect_pivot.add_child(holder)
	_inspect_pivot.transform.basis = Basis.IDENTITY
	_inspect_pivot.visible = true
	_inspect_squeeze_t = 0.0

	_player.input_locked = true
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	SoundManager.play_sfx("candy_pickup", 1.15, -4.0)


func _stop_inspect_plush() -> void:
	if _inspecting_plush.is_empty():
		return
	var body: StaticBody3D = _inspecting_plush["body"]
	if is_instance_valid(body):
		body.visible = true
	_inspecting_plush = {}
	_inspect_pivot.visible = false
	for c in _inspect_pivot.get_children():
		c.queue_free()
	_player.input_locked = false
	_player.set_mouse_captured(true)
	SoundManager.play_sfx("candy_drop", 1.05, -5.0)


# ---------------- Vinyl Record Pickup & Record Player ----------------

func _pick_up_vinyl(idx: int) -> void:
	if idx < 0 or idx >= VINYL_TRACKS.size():
		return
	# Return previously held vinyl to shelf first
	if _held_vinyl_idx >= 0 and _held_vinyl_idx < _shelf_vinyl_nodes.size():
		_shelf_vinyl_nodes[_held_vinyl_idx].visible = true
	_held_vinyl_idx = idx
	_shelf_vinyl_nodes[idx].visible = false
	_held_vinyl_viewmodel.visible = true
	var lbl := _held_vinyl_viewmodel.get_node_or_null("HeldVinylLabel") as MeshInstance3D
	if lbl and lbl.mesh and lbl.mesh.material is StandardMaterial3D:
		(lbl.mesh.material as StandardMaterial3D).albedo_color = VINYL_TRACKS[idx]["color"]
	SoundManager.play_sfx("candy_pickup", 0.90, -4.0)
	var v: Dictionary = VINYL_TRACKS[idx]
	_show_toast("Holding '%s' (%s) — place on Record Player [E]!" % [v["title"], v["genre"]], 2.8)


func _interact_record_player() -> void:
	if _held_vinyl_idx >= 0:
		# Put previous playing vinyl back on shelf if swapping!
		if _playing_vinyl_idx >= 0 and _playing_vinyl_idx < _shelf_vinyl_nodes.size():
			_shelf_vinyl_nodes[_playing_vinyl_idx].visible = true
		_playing_vinyl_idx = _held_vinyl_idx
		_held_vinyl_idx = -1
		_held_vinyl_viewmodel.visible = false
		_turntable_disc.visible = true
		var v: Dictionary = VINYL_TRACKS[_playing_vinyl_idx]
		_turntable_label_mat.albedo_color = v["color"]
		SoundManager.play_sfx("lid_pop", 1.15, -4.0)
		SoundManager.play_music(str(v["id"]))
		_show_toast("♫ Now Playing: '%s' (%s) ♫" % [v["title"], v["genre"]], 3.4)
	elif _playing_vinyl_idx >= 0:
		var old_v: Dictionary = VINYL_TRACKS[_playing_vinyl_idx]
		if _playing_vinyl_idx < _shelf_vinyl_nodes.size():
			_shelf_vinyl_nodes[_playing_vinyl_idx].visible = true
		_playing_vinyl_idx = -1
		_turntable_disc.visible = false
		SoundManager.play_sfx("jar_clink", 0.90, -5.0)
		SoundManager.play_music("hallway")
		_show_toast("Stopped '%s' & returned vinyl to shelf!" % old_v["title"], 2.4)
	else:
		_show_toast("Pick a vinyl from the Vinyl Shelf [E] to play!", 2.4)


func _input(event: InputEvent) -> void:
	# Full 360-degree trackball rotation while inspecting a plushie!
	if not _inspecting_plush.is_empty():
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		if event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			# True free 360° camera-space rotation (yaw around camera up + pitch around camera right!)
			_inspect_pivot.rotate(Vector3.UP, mm.relative.x * 0.011)
			_inspect_pivot.rotate(Vector3.RIGHT, mm.relative.y * 0.011)
			_inspect_pivot.transform.basis = _inspect_pivot.transform.basis.orthonormalized()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_inspect_squeeze_t = 1.0
				SoundManager.play_sfx("rat_squeak", randf_range(1.12, 1.32), -4.0)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_stop_inspect_plush()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			_stop_inspect_plush()
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if not _inspecting_plush.is_empty():
		return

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

	var t := Time.get_ticks_msec() * 0.003

	# Animate ceiling fan blades + gently swaying dream catcher!
	if _fan_blades:
		var fan_spd := 0.0 if _fan_speed_idx == 0 else (1.8 if _fan_speed_idx == 1 else 5.2)
		_fan_blades.rotation.y += delta * fan_spd
	if _dream_catcher:
		var sway_amp := 0.02 if _fan_speed_idx == 0 else (0.06 if _fan_speed_idx == 1 else 0.14)
		_dream_catcher.rotation.y += delta * (0.25 if _fan_speed_idx == 0 else 0.65)
		_dream_catcher.rotation.z = sin(t * 0.9) * sway_amp
		_dream_catcher.rotation.x = cos(t * 0.7) * sway_amp * 0.7

	# Animate spinning gamer chair & guitar strum vibration!
	if _chair_spin_vel > 0.01 and _gamer_chair:
		_gamer_chair.rotation.y += _chair_spin_vel * delta
		_chair_spin_vel = maxf(0.0, _chair_spin_vel - delta * 4.5)
	if _guitar_shake_t > 0.0 and _guitar_node:
		_guitar_shake_t = maxf(0.0, _guitar_shake_t - delta * 2.2)
		_guitar_node.rotation.z = sin(_guitar_shake_t * 36.0) * 0.04 * _guitar_shake_t
	elif _guitar_node:
		_guitar_node.rotation.z = 0.0

	# Spin vinyl record on turntable!
	if _playing_vinyl_idx >= 0 and _turntable_disc:
		_turntable_disc.rotation.y -= delta * 2.6

	# Twinkle fairy lights in party mode!
	if _fairy_mode == 1:
		for i in range(_fairy_bulbs.size()):
			_fairy_bulbs[i].emission_energy_multiplier = 1.6 + 2.4 * (0.5 + 0.5 * sin(t * 2.6 + float(i) * 0.8))

	# Gentle cozy bob on earned trinkets!
	for dt in _displayed_trinkets:
		var icon: Sprite3D = dt["icon"]
		icon.position.y = 0.20 + sin(t + float(dt["phase"])) * 0.015

	# Squishy plushie squeeze bounce during 360° inspection!
	if not _inspecting_plush.is_empty():
		if _inspect_squeeze_t > 0.0:
			_inspect_squeeze_t = maxf(0.0, _inspect_squeeze_t - delta * 5.0)
			var sq := sin(_inspect_squeeze_t * PI) * 0.16
			_inspect_pivot.scale = Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
		else:
			_inspect_pivot.scale = Vector3.ONE
		_prompt_panel.visible = true
		_hud_prompt.text = str(_inspecting_plush["name"])
		_hud_sub.text = "Move Mouse: 360° Rotate  •  [LMB] Squeeze  •  [E / RMB] Put Back"
		return

	if _in_title_menu or _ui_open:
		_prompt_panel.visible = false
		return

	var hit := _player.get_aim_ray(4.5)
	var col = hit.get("collider", null) if not hit.is_empty() else null
	if col == null:
		_prompt_panel.visible = false
		return

	if col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Bedroom Door"
		_hud_sub.text = "[E] Head to The Sorting Hallway"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("door_open", 0.96, -2.0)
			exit_to_hallway_requested.emit()
	elif col.has_meta("plushie"):
		var pinfo: Dictionary = col.get_meta("plushie")
		_prompt_panel.visible = true
		_hud_prompt.text = str(pinfo["name"])
		_hud_sub.text = "[E] Pick Up & 360° Inspect"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_start_inspect_plush(pinfo)
	elif col.has_meta("vinyl_record"):
		var vidx: int = int(col.get_meta("vinyl_record"))
		var vinfo: Dictionary = VINYL_TRACKS[vidx]
		_prompt_panel.visible = true
		_hud_prompt.text = "♫ %s (%s)" % [vinfo["title"], vinfo["genre"]]
		_hud_sub.text = "[E] Pick Up Vinyl"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_pick_up_vinyl(vidx)
	elif col.has_meta("record_player"):
		_prompt_panel.visible = true
		if _held_vinyl_idx >= 0:
			var vinfo: Dictionary = VINYL_TRACKS[_held_vinyl_idx]
			_hud_prompt.text = "Record Player"
			_hud_sub.text = "[E] Play '%s'" % vinfo["title"]
		elif _playing_vinyl_idx >= 0:
			var pinfo: Dictionary = VINYL_TRACKS[_playing_vinyl_idx]
			_hud_prompt.text = "♫ Playing: %s" % pinfo["title"]
			_hud_sub.text = "[E] Stop & Eject Vinyl"
		else:
			_hud_prompt.text = "Record Player"
			_hud_sub.text = "Grab a vinyl from the shelf [E]!"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_interact_record_player()
	elif col.has_meta("gothic_guitar"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alice's Gothic Electric Guitar"
		_hud_sub.text = "[E] Strum Power Chord!"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_guitar_shake_t = 1.0
			SoundManager.play_sfx("guitar_strum", randf_range(0.92, 1.12), -3.0)
	elif col.has_meta("gamer_chair"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Hot-Pink Cat-Ear Gamer Chair"
		_hud_sub.text = "[E] Spin Chair!"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_chair_spin_vel = 11.5
			SoundManager.play_sfx("hand_scoop", 1.25, -6.0)
	elif col.has_meta("ceiling_fan"):
		var f_names := ["Off", "Cozy Slow", "Breezy Fast"]
		_prompt_panel.visible = true
		_hud_prompt.text = "Ceiling Fan & Dream Catcher (%s)" % f_names[_fan_speed_idx]
		_hud_sub.text = "[E] Change Fan Speed"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_fan_speed_idx = (_fan_speed_idx + 1) % 3
			SoundManager.play_sfx("jar_clink", 1.35, -6.0)
			_show_toast("Ceiling Fan: %s" % f_names[_fan_speed_idx], 1.8)
	elif col.has_meta("fairy_switch"):
		var m_names := ["Hot Pink Glow", "Party Twinkle", "Cozy Goth Dim"]
		_prompt_panel.visible = true
		_hud_prompt.text = "Fairy Lights (%s)" % m_names[_fairy_mode]
		_hud_sub.text = "[E] Switch Mode"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_fairy_mode = (_fairy_mode + 1) % 3
			for fm in _fairy_bulbs:
				fm.emission_energy_multiplier = 3.2 if _fairy_mode == 0 else (0.55 if _fairy_mode == 2 else 2.6)
			SoundManager.play_sfx("jar_clink", 1.25, -6.0)
			_show_toast("Fairy Lights: %s" % m_names[_fairy_mode], 1.8)
	elif col.has_meta("crt_pc"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alice's Retro CRT PC"
		_hud_sub.text = "[E] Check Desktop"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			var msgs := [
				"AIM Away Message: ~*xX_Alice_Xx sorting candy brb*~ ♥",
				"Burning Mix CD: 'Punk, Metal & Plushies Vol. 2'",
				"Desktop Wallpaper: Hot-Pink Plaid Skull Kitty ★",
			]
			SoundManager.play_sfx("phone_dial", 1.25, -6.0)
			_show_toast(msgs[_pc_msg_idx % msgs.size()], 2.8)
			_pc_msg_idx += 1
	elif col.has_meta("room_trinket"):
		var info: Dictionary = col.get_meta("room_trinket")
		_prompt_panel.visible = true
		_hud_prompt.text = "★ %s ★" % str(info.get("name", "Trinket"))
		_hud_sub.text = "[E] Open in Trinket Binder"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("chain_jingle", 1.05, -4.0)
			_ui_open = true
			_player.input_locked = true
			_player.set_mouse_captured(false)
			_binder_ui.open_binder()
	else:
		_prompt_panel.visible = false
