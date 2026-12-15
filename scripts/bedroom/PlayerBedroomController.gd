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
var _computer_ui: AliceComputerUI
var _dad_letter_ui: DadLetterUI
var _puzzle_ui: KittyPuzzleUI
var _sleep_fade: ColorRect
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

# Interactive cute-goth room props & lighting controls!
var _fan_blades: Node3D
var _dream_catcher: Node3D
var _fan_speed_idx: int = 1 # 0=Off, 1=Cozy Slow, 2=Breezy Fast
var _gamer_chair_body: StaticBody3D
var _gamer_chair: Node3D
var _chair_spin_vel: float = 0.0
var _guitar_node: Node3D
var _guitar_shake_t: float = 0.0
var _fairy_bulbs: Array[StandardMaterial3D] = []
var _fairy_mode: int = 0 # 0=Hot Pink, 1=Twinkle, 2=Off
var _ceiling_light: OmniLight3D
var _ceiling_light_on: bool = true
var _ceiling_switch_lever: Node3D
var _fairy_switch_lever: Node3D
var _lamp_light: OmniLight3D
var _lamp_on: bool = true
var _lamp_bulb_mat: StandardMaterial3D
var _bedroom_env: Environment
var _pillow_fluff_nodes: Array[Dictionary] = []
var _coffee_sips: int = 0

# Closet (double outward-swinging doors!) + Working Full-Body Mirror + Floor/Wall Puzzle + Randomized Laundry
var _closet_door_s_pivot: Node3D
var _closet_door_n_pivot: Node3D
var _closet_open: bool = false
var _mirror_viewport: SubViewport
var _mirror_cam: Camera3D
var _floor_puzzle_node: StaticBody3D
var _wall_puzzle_frame: Node3D
var _laundry_root: Node3D
var _saved_stand_pos: Vector3 = Vector3(0.15, 0.1, 1.55)
var _sleeping: bool = false

# Vinyl Record Player & Shelf state
var _held_vinyl_idx: int = -1
var _held_vinyl_viewmodel: Node3D
var _playing_vinyl_idx: int = -1
var _turntable_disc: Node3D
var _turntable_label_mat: StandardMaterial3D
var _shelf_vinyl_nodes: Array[Node3D] = []

# Gravity-affected Floppy Plushie holding, free-placement & toggleable 360-rotate mode
var _held_plush: FloppyPlushie = null
var _plush_rotate_mode: bool = false
var _plush_interact_cd: float = 0.0
var _plush_place_preview: MeshInstance3D
var _plush_place_valid: bool = false
var _plush_place_pos: Vector3 = Vector3.ZERO

var _in_title_menu: bool = false
var _ui_open: bool = false
var _title_cam: Camera3D
var _title_swooping: bool = false
var _title_cam_t: float = 0.0
var _shadow_haunt: ShadowHauntingController = null


func _ready() -> void:
	SoundManager.play_music("hallway")
	_setup_environment()
	_build_bedroom_architecture()
	_build_ceiling_fan_and_dream_catcher()
	_build_personal_bedroom_furniture()
	_build_closet_and_working_mirror()
	_build_floor_and_wall_puzzle()
	_spawn_random_floor_laundry()
	_build_vinyl_shelf_and_record_player()
	_setup_trinket_display_spots()
	_refresh_room_trinkets()
	_setup_player()
	_setup_player_hand_props()
	_setup_ui()

	_shadow_haunt = ShadowHauntingController.new()
	_shadow_haunt.name = "BedroomShadowHaunt"
	add_child(_shadow_haunt)
	_shadow_haunt.setup_spots([
		Vector3(2.45, 0.0, -0.45),
		Vector3(-2.65, 0.0, 2.35),
		Vector3(1.65, 0.0, 2.55),
		Vector3(-0.35, 0.0, -2.55),
	], 62.0, 128.0)

	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.trinkets_changed.connect(_refresh_room_trinkets)
	_sync_pixel_shader()

	if show_start_menu_on_ready:
		_enter_title_mode()
	else:
		_enter_gameplay_mode()


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	_bedroom_env = Environment.new()
	_bedroom_env.background_mode = Environment.BG_COLOR
	_bedroom_env.background_color = Color(0.12, 0.07, 0.16)
	_bedroom_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_bedroom_env.ambient_light_color = Color(0.92, 0.78, 0.88)
	_bedroom_env.ambient_light_energy = 0.62
	_bedroom_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = _bedroom_env
	add_child(env)

	# 1. Main Overhead Ceiling Fan Light (toggled via refined 3D Wall Toggle Light Switch!)
	_ceiling_light = OmniLight3D.new()
	_ceiling_light.name = "CeilingMainLight"
	_ceiling_light.position = Vector3(0.0, 3.65, 0.0)
	_ceiling_light.light_color = Color(1.0, 0.90, 0.92)
	_ceiling_light.light_energy = 1.95
	_ceiling_light.omni_range = 11.5
	add_child(_ceiling_light)

	# 2. Bedside Skull Lamp Warm Hot-Pink Glow (toggled directly by clicking the Bedside Lamp!)
	_lamp_light = OmniLight3D.new()
	_lamp_light.name = "BedsideLampLight"
	_lamp_light.position = Vector3(-1.12, 1.04, -2.80)
	_lamp_light.light_color = Color(1.0, 0.34, 0.68)
	_lamp_light.light_energy = 1.55
	_lamp_light.omni_range = 6.4
	add_child(_lamp_light)

	# 3. Soft CRT Monitor & Vinyl Corner accent lights
	for ldef in [
		[Vector3(2.2, 1.5, -1.8), Color(0.62, 0.86, 1.0), 1.05, 5.0],
		[Vector3(-2.2, 1.6, 1.6), Color(1.0, 0.28, 0.62), 0.75, 4.6],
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


func _set_visual_layers_recursive(node: Node, layer_mask: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layer_mask
	for ch in node.get_children():
		_set_visual_layers_recursive(ch, layer_mask)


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

	# 4 Taller Walls (4.45m tall); East Wall sits on Visual Layer 3 (4) so the Mirror Camera behind it sees cleanly through!
	_make_static_box(Vector3(7.4, 4.45, 0.2), Vector3(0.0, 2.15, -3.4), wall_mat)
	_make_static_box(Vector3(7.4, 4.45, 0.2), Vector3(0.0, 2.15, 3.4), wall_mat)
	_make_static_box(Vector3(0.2, 4.45, 7.0), Vector3(-3.6, 2.15, 0.0), wall_mat)
	var east_wall := _make_static_box(Vector3(0.2, 4.45, 7.0), Vector3(3.6, 2.15, 0.0), wall_mat)
	_set_visual_layers_recursive(east_wall, 4)

	# Baseboards & Raised Crown Molding
	for yt in [0.08, 4.16]:
		_make_decor_box(Vector3(7.1, 0.14, 0.08), Vector3(0.0, yt, -3.28), trim_mat)
		_make_decor_box(Vector3(7.1, 0.14, 0.08), Vector3(0.0, yt, 3.28), trim_mat)
		_make_decor_box(Vector3(0.08, 0.14, 6.7), Vector3(-3.48, yt, 0.0), trim_mat)
		var e_trim := _make_decor_box(Vector3(0.08, 0.14, 6.7), Vector3(3.48, yt, 0.0), trim_mat)
		e_trim.layers = 4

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


func _spawn_floppy_plush(
	plush_name: String,
	body_glb: String,
	arm_glb: String,
	leg_glb: String,
	pos: Vector3,
	rot_y_deg: float,
	sc: float,
	ear_glb: String = ""
) -> FloppyPlushie:
	var plush := FloppyPlushie.new()
	plush.position = pos
	plush.rotation_degrees.y = rot_y_deg
	plush.setup(plush_name, body_glb, arm_glb, leg_glb, ear_glb, sc)
	add_child(plush)
	return plush


func _build_personal_bedroom_furniture() -> void:
	"""Alice's Cute-Goth Teenager Bedroom:
	- Red & black punk plaid comforter + hot-pink & goth black pillows
	- 3 interactive gravity-affected cute-goth plushies w/ limp floppy limbs & woven 'ALICE' tags!
	- Retro CRT PC Desk + Hot-Pink & Black Cat-Ear Gamer-Girl Chair ([E] spin!)
	- Spiky Gothic Electric Guitar ([E] strum power chord!)
	- Avril Lavigne punk-princess poster + Cute-Goth Kitty poster + Death Metal posters
	- Hot-pink fairy string lights ([E] toggle!) & open shelves/dresser for earned Trinkets!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.70)
	var red_plaid := AssetHelper.make_pixel_material("res://assets/textures/props/red_black_plaid.png", 0.90, Vector3(2.2, 2.6, 1.0))

	# 1. SOFT, ROUNDED, LIVED-IN CUTE-GOTH BED (hollow under-bed crawlspace so Alice can crawl prone underneath!)
	var bed_body := StaticBody3D.new()
	bed_body.name = "AlicePlushGothBed"
	bed_body.collision_layer = 1 | 4
	bed_body.position = Vector3(-2.35, 0.0, -1.85)
	bed_body.set_meta("bed_interact", true)
	bed_body.set_meta("footstep_surface", "bed")
	# Elevated mattress & side-rail deck (leaves y = 0.00..0.38 completely OPEN underneath for prone crawling!)
	var bcol_mat := CollisionShape3D.new()
	var bbox_mat := BoxShape3D.new()
	bbox_mat.size = Vector3(1.68, 0.44, 2.14)
	bcol_mat.shape = bbox_mat
	bcol_mat.position = Vector3(0.0, 0.60, 0.0)
	bed_body.add_child(bcol_mat)
	# 4 corner bedpost colliders down to floor
	for px in [-0.82, 0.82]:
		for pz in [-1.06, 1.06]:
			var pcol := CollisionShape3D.new()
			var pbox := BoxShape3D.new()
			pbox.size = Vector3(0.11, 0.78, 0.11)
			pcol.shape = pbox
			pcol.position = Vector3(px, 0.39, pz)
			bed_body.add_child(pcol)
	# Headboard backstop collider
	var bcol_hb := CollisionShape3D.new()
	var bbox_hb := BoxShape3D.new()
	bbox_hb.size = Vector3(1.80, 1.05, 0.14)
	bcol_hb.shape = bbox_hb
	bcol_hb.position = Vector3(0.0, 0.92, -1.08)
	bed_body.add_child(bcol_hb)
	bed_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/goth_bed.glb", Vector3.ONE))
	add_child(bed_body)

	# --- SUBTLE HIDDEN HORROR SECRET (Deep underneath Alice's bed — only visible if you double-tap C & crawl under!) ---
	# 1. Sloppy dried-crimson "HELP" scrawled low on the shadowy West wall underneath the bed!
	var scrawl_mi := MeshInstance3D.new()
	scrawl_mi.name = "UnderbedHelpScrawl"
	var scrawl_q := QuadMesh.new()
	scrawl_q.size = Vector2(0.54, 0.27)
	var scrawl_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/underbed_help_scrawl.png"):
		scrawl_mat.albedo_texture = load("res://assets/textures/props/underbed_help_scrawl.png")
	scrawl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	scrawl_mat.roughness = 0.92
	scrawl_mat.albedo_color = Color(0.86, 0.78, 0.78, 0.92)
	scrawl_q.material = scrawl_mat
	scrawl_mi.mesh = scrawl_q
	scrawl_mi.position = Vector3(-3.44, 0.19, -1.86)
	scrawl_mi.rotation_degrees = Vector3(0.0, 90.0, -4.0)
	add_child(scrawl_mi)

	# 2. Dusty Polaroid photograph of Alice & the tall Shadow Woman tucked on the dark floorboards under her bed!
	var photo_body := StaticBody3D.new()
	photo_body.name = "UnderbedShadowPhoto"
	photo_body.collision_layer = 4
	photo_body.position = Vector3(-2.82, 0.012, -1.84)
	photo_body.rotation_degrees = Vector3(0.0, 62.0, 0.0)
	photo_body.set_meta("underbed_photo", true)
	var ph_col := CollisionShape3D.new()
	var ph_box := BoxShape3D.new()
	ph_box.size = Vector3(0.24, 0.05, 0.28)
	ph_col.shape = ph_box
	photo_body.add_child(ph_col)
	var ph_mi := MeshInstance3D.new()
	var ph_q := QuadMesh.new()
	ph_q.size = Vector2(0.19, 0.23)
	var ph_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/underbed_shadow_photo.png"):
		ph_mat.albedo_texture = load("res://assets/textures/props/underbed_shadow_photo.png")
	ph_mat.roughness = 0.78
	ph_mat.albedo_color = Color(0.92, 0.90, 0.88)
	ph_q.material = ph_mat
	ph_mi.mesh = ph_q
	ph_mi.rotation_degrees.x = -90.0
	photo_body.add_child(ph_mi)
	add_child(photo_body)

	# Subtle dim shadow-pocket bounce light just enough to make out the secret once your eyes are down underneath the bed
	var under_light := OmniLight3D.new()
	under_light.position = Vector3(-2.88, 0.22, -1.84)
	under_light.light_color = Color(0.74, 0.62, 0.70)
	under_light.light_energy = 0.22
	under_light.omni_range = 1.45
	add_child(under_light)

	# 3. Tiny subtle breadcrumb: rough, messy hand-scribbled tally scratches carved low on the North wall beneath the desk!
	var tally_mi := MeshInstance3D.new()
	tally_mi.name = "UnderdeskTally"
	var tally_q := QuadMesh.new()
	tally_q.size = Vector2(0.46, 0.24)
	var tally_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/scribbled_tallies.png"):
		tally_mat.albedo_texture = load("res://assets/textures/props/scribbled_tallies.png")
	tally_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tally_mat.roughness = 0.92
	tally_mat.albedo_color = Color(0.86, 0.80, 0.84, 0.86)
	tally_q.material = tally_mat
	tally_mi.mesh = tally_q
	tally_mi.position = Vector3(2.15, 0.26, -3.285)
	add_child(tally_mi)

	# Gothic bedside nightstand (interactive!) + interactive glowing skull lamp!
	var ns_box := _make_static_box(Vector3(0.54, 0.56, 0.50), Vector3(-1.12, 0.28, -2.85), dark_wood)
	ns_box.collision_layer = 1 | 4
	ns_box.set_meta("nightstand", true)

	var lamp_body := StaticBody3D.new()
	lamp_body.name = "BedsideSkullLamp"
	lamp_body.collision_layer = 4
	lamp_body.position = Vector3(-1.12, 0.56, -2.85)
	lamp_body.set_meta("bedside_lamp", true)
	var lamp_col := CollisionShape3D.new()
	var lamp_cyl := CylinderShape3D.new()
	lamp_cyl.radius = 0.16
	lamp_cyl.height = 0.42
	lamp_col.shape = lamp_cyl
	lamp_col.position = Vector3(0.0, 0.21, 0.0)
	lamp_body.add_child(lamp_col)
	var ns_lamp := AssetHelper.instantiate_glb("res://assets/models/props/nightstand_lamp.glb", Vector3(1.05, 1.05, 1.05))
	lamp_body.add_child(ns_lamp)
	# Warm glowing inner bulb inside the skull lamp shade so ON/OFF state is immediately visible!
	var lbulb := MeshInstance3D.new()
	var lbs := SphereMesh.new()
	lbs.radius = 0.068
	_lamp_bulb_mat = StandardMaterial3D.new()
	_lamp_bulb_mat.albedo_color = Color(1.0, 0.48, 0.78)
	_lamp_bulb_mat.emission_enabled = true
	_lamp_bulb_mat.emission = Color(1.0, 0.34, 0.68)
	_lamp_bulb_mat.emission_energy_multiplier = 2.8
	lbs.material = _lamp_bulb_mat
	lbulb.mesh = lbs
	lbulb.position = Vector3(0.0, 0.28, 0.0)
	lamp_body.add_child(lbulb)
	add_child(lamp_body)

	# Soft, lived-in Blender-sculpted pillows resting cleanly on top of the lifted mattress!
	_pillow_fluff_nodes.clear()
	var pillow_specs := [
		["Hot-Pink Velvet Pillow", "res://assets/models/props/pillow_hotpink.glb", Vector3(-2.68, 0.91, -2.66), Vector3(16.0, 8.0, 0.0)],
		["Charcoal Goth Pillow", "res://assets/models/props/pillow_charcoal.glb", Vector3(-2.00, 0.91, -2.64), Vector3(14.0, -10.0, 0.0)],
		["Plaid Backrest Cushion", "res://assets/models/props/pillow_backrest.glb", Vector3(-2.95, 1.01, -2.26), Vector3(0.0, 6.0, -56.0)],
	]
	for pspec in pillow_specs:
		var pb := StaticBody3D.new()
		pb.collision_layer = 4
		pb.position = pspec[2]
		pb.rotation_degrees = pspec[3]
		var pcol := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3(0.60, 0.22, 0.46)
		pcol.shape = pbox
		pb.add_child(pcol)
		var pmesh := AssetHelper.instantiate_glb(str(pspec[1]), Vector3.ONE)
		pb.add_child(pmesh)
		var entry := {"node": pmesh, "name": str(pspec[0]), "t": 0.0}
		_pillow_fluff_nodes.append(entry)
		pb.set_meta("bed_pillow", _pillow_fluff_nodes.size() - 1)
		add_child(pb)

	# 5 Interactive Gravity-Affected Floppy Cute-Goth Plushies with limp limbs, body collision & handwritten "Alice" tags!
	_spawn_floppy_plush(
		"Goth Bow Kitty Plush",
		"res://assets/models/props/plushies/kitty_bow_body.glb",
		"res://assets/models/props/plushies/kitty_bow_arm.glb",
		"res://assets/models/props/plushies/kitty_bow_leg.glb",
		Vector3(-1.98, 1.022, -1.16), 22.0, 1.12
	)
	_spawn_floppy_plush(
		"Hot-Pink Goth Bunny Plush",
		"res://assets/models/props/plushies/goth_bunny_body.glb",
		"res://assets/models/props/plushies/goth_bunny_arm.glb",
		"res://assets/models/props/plushies/goth_bunny_leg.glb",
		Vector3(-2.74, 1.015, -1.24), 44.0, 1.08,
		"res://assets/models/props/plushies/goth_bunny_ear.glb"
	)
	_spawn_floppy_plush(
		"Spiky Horned Kitty Plush",
		"res://assets/models/props/plushies/horned_kitty_body.glb",
		"res://assets/models/props/plushies/horned_kitty_arm.glb",
		"res://assets/models/props/plushies/horned_kitty_leg.glb",
		Vector3(-1.92, 1.012, -1.78), -32.0, 1.06
	)
	_spawn_floppy_plush(
		"Stitched Goth Bear Plush",
		"res://assets/models/props/plushies/stitched_bear_body.glb",
		"res://assets/models/props/plushies/stitched_bear_arm.glb",
		"res://assets/models/props/plushies/stitched_bear_leg.glb",
		Vector3(3.14, 1.082, -0.18), -80.0, 1.12
	)
	_spawn_floppy_plush(
		"Velvet Goth Bat Plush",
		"res://assets/models/props/plushies/velvet_bat_body.glb",
		"res://assets/models/props/plushies/velvet_bat_arm.glb",
		"res://assets/models/props/plushies/velvet_bat_leg.glb",
		Vector3(-3.06, 0.975, 2.22), 85.0, 1.08
	)

	# 2. COMPUTER DESK WITH INTERACTIVE CRT PC, DAD'S HANDWRITTEN LETTER, INTERACTIVE MUG & SCOOTABLE GAMER CHAIR!
	_make_static_box(Vector3(1.85, 0.08, 0.92), Vector3(2.15, 0.76, -2.55), dark_wood)
	for lx in [1.30, 3.00]:
		for lz in [-2.95, -2.15]:
			_make_static_box(Vector3(0.08, 0.74, 0.08), Vector3(lx, 0.37, lz), dark_wood)

	var pc_body := StaticBody3D.new()
	pc_body.name = "RetroCRTPC"
	pc_body.collision_layer = 4
	pc_body.position = Vector3(2.02, 0.80, -2.58)
	pc_body.rotation_degrees.y = 180.0
	pc_body.set_meta("crt_pc", true)
	var pccol := CollisionShape3D.new()
	var pcbox := BoxShape3D.new()
	pcbox.size = Vector3(1.05, 0.65, 0.62)
	pccol.shape = pcbox
	pccol.position = Vector3(0.0, 0.30, 0.0)
	pc_body.add_child(pccol)
	pc_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/pc_crt_setup.glb", Vector3(1.18, 1.18, 1.18)))
	add_child(pc_body)

	# Physical Handwritten Letter from Alice's Dad resting right on her desk!
	var letter_body := StaticBody3D.new()
	letter_body.name = "DadLetter"
	letter_body.collision_layer = 4
	letter_body.position = Vector3(2.74, 0.802, -2.36)
	letter_body.rotation_degrees.y = -18.0
	letter_body.set_meta("dad_letter", true)
	var lcol := CollisionShape3D.new()
	var lbox := BoxShape3D.new()
	lbox.size = Vector3(0.32, 0.14, 0.32)
	lcol.shape = lbox
	lcol.position = Vector3(0.0, 0.05, 0.0)
	letter_body.add_child(lcol)
	letter_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/dad_letter.glb", Vector3(1.08, 1.08, 1.08)))
	add_child(letter_body)

	# Interactive black ceramic goth coffee mug on left edge of desk!
	var mug_body := StaticBody3D.new()
	mug_body.name = "DeskGothMug"
	mug_body.collision_layer = 4
	mug_body.position = Vector3(1.44, 0.80, -2.28)
	mug_body.set_meta("desk_mug", true)
	var mcol := CollisionShape3D.new()
	var mcyl := CylinderShape3D.new()
	mcyl.radius = 0.09
	mcyl.height = 0.18
	mcol.shape = mcyl
	mcol.position = Vector3(0.0, 0.09, 0.0)
	mug_body.add_child(mcol)
	mug_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/desk_mug.glb", Vector3(1.05, 1.05, 1.05)))
	add_child(mug_body)

	# Hot-Pink & Matte-Black Cat-Ear Gamer-Girl Racing Chair (local -Z faces forward toward desk!)
	_gamer_chair_body = StaticBody3D.new()
	_gamer_chair_body.name = "GamerGirlChair"
	_gamer_chair_body.collision_layer = 1 | 4
	_gamer_chair_body.position = Vector3(2.05, 0.0, -1.62)
	_gamer_chair_body.rotation_degrees.y = -18.0
	_gamer_chair_body.set_meta("gamer_chair", true)
	var chcol := CollisionShape3D.new()
	var chbox := BoxShape3D.new()
	chbox.size = Vector3(0.66, 1.28, 0.66)
	chcol.shape = chbox
	chcol.position = Vector3(0.0, 0.64, 0.0)
	_gamer_chair_body.add_child(chcol)
	_gamer_chair = AssetHelper.instantiate_glb("res://assets/models/props/gamer_chair.glb", Vector3(1.06, 1.06, 1.06))
	_gamer_chair_body.add_child(_gamer_chair)
	add_child(_gamer_chair_body)

	# 3. OPEN TRINKET DISPLAY SHELVES & COMPACT EAST DRESSER (interactive!)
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

	var dresser_box := _make_static_box(Vector3(0.68, 0.88, 1.26), Vector3(3.15, 0.44, -0.60), dark_wood)
	dresser_box.collision_layer = 1 | 4
	dresser_box.set_meta("dresser", true)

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

	# 5. HIGH-RES PIXEL-ART WALL POSTERS (all interactable to admire!)
	var posters := [
		["poster_avril", Vector3(-3.46, 2.15, -1.65), Vector3(0.0, 90.0, -2.0), Vector2(0.98, 1.32), "SK8R PUNK Poster", "Still my favorite pop-punk album from sophomore year."],
		["poster_crypt", Vector3(-3.46, 2.12, 0.25), Vector3(0.0, 90.0, 2.6), Vector2(0.94, 1.26), "VELVET CRYPT Poster", "Can't wait for Velvet Crypt's new LP to drop this Friday!"],
		["poster_kitty_goth", Vector3(3.46, 2.18, -1.85), Vector3(0.0, -90.0, -2.2), Vector2(0.96, 1.28), "GOTH KITTY Poster", "Okay fine, maybe I'll never outgrow cute kitty stuff."],
		["poster_vampire", Vector3(3.46, 2.10, -0.58), Vector3(0.0, -90.0, 2.4), Vector2(0.92, 1.22), "MIDNIGHT FANG Poster", "Got this at the mall goth shop with Maya."],
		["poster_skull", Vector3(1.75, 2.22, 3.26), Vector3(0.0, 180.0, -2.0), Vector2(0.92, 1.24), "PINK SKULLS Poster", "Hot pink and sugar skulls literally never miss."],
	]
	for p in posters:
		var pmat := AssetHelper.make_pixel_material("res://assets/textures/posters/%s.png" % p[0], 0.72)
		var pb := StaticBody3D.new()
		pb.collision_layer = 4
		pb.position = p[1]
		pb.rotation_degrees = p[2]
		pb.set_meta("wall_poster", {"title": str(p[4]), "note": str(p[5])})
		var pcol := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3((p[3] as Vector2).x, (p[3] as Vector2).y, 0.04)
		pcol.shape = pbox
		pb.add_child(pcol)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = p[3]
		q.material = pmat
		mi.mesh = q
		if (p[1] as Vector3).x > 3.3:
			mi.layers = 4
		pb.add_child(mi)
		add_child(pb)

	# 6. HOT-PINK & NEON FAIRY STRING LIGHTS draped high along the North wall!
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

	# 7. REFINED 3D WALL TOGGLE LIGHT SWITCHES right beside the Hallway Door (Ceiling Light + Fairy Lights!)
	_build_wall_light_switches(Vector3(-1.05, 1.32, 3.27))


func _build_wall_light_switches(plate_pos: Vector3) -> void:
	"""Builds a realistic 3D double-toggle bedroom wall switch plate (beveled plate, screws, recessed slots,
	and two physical pivoting toggle levers: Left = Ceiling Light ON/OFF, Right = Fairy Lights Mode)!"""
	var plate_root := Node3D.new()
	plate_root.name = "WallLightSwitchPlate"
	plate_root.position = plate_pos
	# Mounted on South wall (z = 3.27) facing North (-Z) into the bedroom!
	plate_root.rotation_degrees.y = 180.0
	add_child(plate_root)

	var mat_plate := StandardMaterial3D.new()
	mat_plate.albedo_color = Color(0.94, 0.90, 0.94)
	mat_plate.roughness = 0.36
	var mat_trim := StandardMaterial3D.new()
	mat_trim.albedo_color = HOT_PINK
	mat_trim.roughness = 0.32
	var mat_recess := StandardMaterial3D.new()
	mat_recess.albedo_color = Color(0.14, 0.10, 0.16)
	mat_recess.roughness = 0.72
	var mat_lever := StandardMaterial3D.new()
	mat_lever.albedo_color = Color(0.98, 0.96, 0.98)
	mat_lever.roughness = 0.25
	var mat_screw := StandardMaterial3D.new()
	mat_screw.albedo_color = Color(0.76, 0.78, 0.84)
	mat_screw.metallic = 0.85
	mat_screw.roughness = 0.25

	# Outer decorative hot-pink trim backing + cream beveled faceplate
	var trim_mi := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(0.175, 0.175, 0.008)
	tbm.material = mat_trim
	trim_mi.mesh = tbm
	trim_mi.position = Vector3(0.0, 0.0, 0.004)
	plate_root.add_child(trim_mi)

	var face_mi := MeshInstance3D.new()
	var fbm := BoxMesh.new()
	fbm.size = Vector3(0.160, 0.160, 0.012)
	fbm.material = mat_plate
	face_mi.mesh = fbm
	face_mi.position = Vector3(0.0, 0.0, 0.012)
	plate_root.add_child(face_mi)

	# Helper to build one realistic pivoting toggle switch inside the plate
	var specs := [
		[-0.038, "ceiling_switch", "CeilingSwitch"],
		[ 0.038, "fairy_switch", "FairySwitch"],
	]
	for sp in specs:
		var ox: float = sp[0]
		var meta_key: String = sp[1]
		var sname: String = sp[2]

		# Top & bottom mounting screws
		for sy in [-0.056, 0.056]:
			var sc := MeshInstance3D.new()
			var scyl := CylinderMesh.new()
			scyl.top_radius = 0.0055
			scyl.bottom_radius = 0.0055
			scyl.height = 0.005
			scyl.material = mat_screw
			sc.mesh = scyl
			sc.rotation_degrees.x = 90.0
			sc.position = Vector3(ox, sy, 0.019)
			plate_root.add_child(sc)

		# Recessed toggle cutout slot
		var slot := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.022, 0.044, 0.006)
		sbm.material = mat_recess
		slot.mesh = sbm
		slot.position = Vector3(ox, 0.0, 0.018)
		plate_root.add_child(slot)

		# Physical pivoting toggle bat lever (rotates around X: -28 deg = UP/ON, +28 deg = DOWN/OFF!)
		var lever_piv := Node3D.new()
		lever_piv.name = sname + "Lever"
		lever_piv.position = Vector3(ox, 0.0, 0.018)
		lever_piv.rotation_degrees.x = -28.0
		var lmi := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		lbm.size = Vector3(0.015, 0.016, 0.032)
		lbm.material = mat_lever
		lmi.mesh = lbm
		lmi.position = Vector3(0.0, 0.0, 0.016)
		lever_piv.add_child(lmi)
		plate_root.add_child(lever_piv)

		if meta_key == "ceiling_switch":
			_ceiling_switch_lever = lever_piv
		else:
			_fairy_switch_lever = lever_piv

		# Dedicated clickable collider for each toggle switch!
		var sb := StaticBody3D.new()
		sb.name = sname
		sb.collision_layer = 4
		sb.position = Vector3(ox, 0.0, 0.022)
		sb.set_meta(meta_key, true)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.072, 0.17, 0.08)
		col.shape = bs
		sb.add_child(col)
		plate_root.add_child(sb)


func _build_closet_and_working_mirror() -> void:
	"""Builds Alice's Closet (shut by default, hinged door revealing hanging outfits!) right next to a
	real-time WORKING FULL-BODY MIRROR on the East wall where Alice blinks & smiles back at herself!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.68)

	# --- 1. NATIVE SCREEN-SPACE WORKING FULL-BODY GOTHIC MIRROR (1:1 screen resolution — ZERO blur even up close!) ---
	var mirror_pos := Vector3(3.43, 1.05, 0.72)
	var m_frame := AssetHelper.instantiate_glb("res://assets/models/props/goth_mirror_frame.glb", Vector3.ONE)
	m_frame.name = "FullBodyMirrorFrame"
	m_frame.position = mirror_pos
	m_frame.rotation_degrees.y = -90.0
	_set_visual_layers_recursive(m_frame, 4)
	add_child(m_frame)

	_mirror_viewport = SubViewport.new()
	_mirror_viewport.name = "MirrorViewport"
	_mirror_viewport.size = Vector2i(1280, 720) # Dynamically synced 1:1 to main window resolution every frame!
	_mirror_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mirror_viewport.msaa_3d = Viewport.MSAA_4X
	_mirror_viewport.scaling_3d_scale = 1.0
	add_child(_mirror_viewport)

	_mirror_cam = Camera3D.new()
	_mirror_cam.name = "MirrorCamera"
	_mirror_cam.fov = 74.0
	_mirror_cam.near = 0.05
	_mirror_cam.far = 25.0
	_mirror_cam.cull_mask = 1 | 2 # Sees room + Alice's body (Layer 1) + Alice's anime head/hair/smile (Layer 2); ignores Layer 3 East wall & mirror!
	_mirror_viewport.add_child(_mirror_cam)

	var mirror_glass := MeshInstance3D.new()
	mirror_glass.name = "MirrorGlassSurface"
	var mq := QuadMesh.new()
	mq.size = Vector2(0.84, 1.76)
	var mshader := Shader.new()
	mshader.code = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D mirror_tex : source_color, filter_linear, repeat_disable;
void fragment() {
	vec2 suv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y);
	ALBEDO = texture(mirror_tex, suv).rgb;
}
"""
	var mmat := ShaderMaterial.new()
	mmat.shader = mshader
	mmat.set_shader_parameter("mirror_tex", _mirror_viewport.get_texture())
	mq.material = mmat
	mirror_glass.mesh = mq
	mirror_glass.position = mirror_pos + Vector3(-0.02, 0.0, 0.0)
	mirror_glass.rotation_degrees.y = -90.0
	mirror_glass.layers = 4 # Layer 3 only -> invisible to MirrorCamera (zero occlusion & zero feedback)!
	add_child(mirror_glass)

	# --- 2. ALICE'S INTERACTIVE CLOSET (East-South corner, z = 2.08, TWIN DOUBLE DOORS opening OUTWARD!) ---
	_make_static_box(Vector3(0.72, 2.46, 0.08), Vector3(3.14, 1.23, 1.46), dark_wood) # North side
	_make_static_box(Vector3(0.72, 2.46, 0.08), Vector3(3.14, 1.23, 2.70), dark_wood) # South side
	_make_static_box(Vector3(0.72, 0.10, 1.32), Vector3(3.14, 2.44, 2.08), dark_wood) # Top cap

	var rod := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.016
	rcyl.bottom_radius = 0.016
	rcyl.height = 1.18
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.82, 0.84, 0.90)
	rmat.metallic = 0.85
	rmat.roughness = 0.25
	rcyl.material = rmat
	rod.mesh = rcyl
	rod.position = Vector3(3.29, 1.98, 2.08)
	rod.rotation_degrees.x = 90.0
	add_child(rod)

	var cl_light := OmniLight3D.new()
	cl_light.position = Vector3(3.12, 2.22, 2.08)
	cl_light.light_color = Color(1.0, 0.84, 0.94)
	cl_light.light_energy = 0.85
	cl_light.omni_range = 2.4
	add_child(cl_light)

	# 5 Detailed Sculpted Hanging 3D Outfits recessed cleanly behind the closed twin closet doors (x=2.76)!
	var outfit_order := ["pajamas", "casual_goth", "halloween", "potion_witch", "mermaid_diver"]
	for i in range(outfit_order.size()):
		var oid: String = outfit_order[i]
		var oz := 1.62 + float(i) * 0.23
		var h_body := StaticBody3D.new()
		h_body.name = "ClosetOutfit_%s" % oid
		h_body.collision_layer = 4
		h_body.position = Vector3(3.29, 1.98, oz)
		h_body.rotation_degrees.y = -88.0
		h_body.set_meta("closet_outfit", oid)
		var hcol := CollisionShape3D.new()
		var hbox := BoxShape3D.new()
		hbox.size = Vector3(0.22, 0.92, 0.18)
		hcol.shape = hbox
		hcol.position = Vector3(0.0, -0.46, 0.0)
		h_body.add_child(hcol)
		h_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/hanger_%s.glb" % oid, Vector3(0.82, 0.86, 0.82)))
		add_child(h_body)

	# TWIN DOUBLE CLOSET DOORS (hinged at South z=2.66 & North z=1.50; closed flush in center z=2.08, BOTH swing OUTWARD into bedroom -X!)
	_closet_door_s_pivot = Node3D.new()
	_closet_door_s_pivot.name = "ClosetDoorSouthPivot"
	_closet_door_s_pivot.position = Vector3(2.76, 0.0, 2.66)
	_closet_door_s_pivot.rotation_degrees.y = 90.0 # Closed: local +X -> -Z (z=2.66..2.08); Open: +192 deg -> swings OUTWARD (-X)!
	add_child(_closet_door_s_pivot)

	_closet_door_n_pivot = Node3D.new()
	_closet_door_n_pivot.name = "ClosetDoorNorthPivot"
	_closet_door_n_pivot.position = Vector3(2.76, 0.0, 1.50)
	_closet_door_n_pivot.rotation_degrees.y = -90.0 # Closed: local +X -> +Z (z=1.50..2.08); Open: -192 deg -> swings OUTWARD (-X)!
	add_child(_closet_door_n_pivot)

	for pair in [[_closet_door_s_pivot, "ClosetDoorSouth"], [_closet_door_n_pivot, "ClosetDoorNorth"]]:
		var piv: Node3D = pair[0]
		var dname: String = pair[1]
		var door_body := StaticBody3D.new()
		door_body.name = dname
		door_body.collision_layer = 1 | 4
		door_body.set_meta("closet_door", true)
		var dcol := CollisionShape3D.new()
		var dbox := BoxShape3D.new()
		dbox.size = Vector3(0.58, 2.36, 0.08)
		dcol.shape = dbox
		dcol.position = Vector3(0.29, 1.18, 0.0)
		door_body.add_child(dcol)
		door_body.add_child(AssetHelper.instantiate_glb("res://assets/models/props/closet_door_half.glb", Vector3.ONE))
		piv.add_child(door_body)


func _build_floor_and_wall_puzzle() -> void:
	"""Small Goth Hello Kitty Jigsaw Puzzle on the center rug -> once completed, hangs framed on Alice's wall!"""
	var puz_mat := AssetHelper.make_pixel_material("res://assets/textures/props/puzzle_goth_kitty.png", 0.76)

	# Floor puzzle board sitting on the hot-pink checkered rug
	_floor_puzzle_node = StaticBody3D.new()
	_floor_puzzle_node.name = "FloorKittyPuzzle"
	_floor_puzzle_node.collision_layer = 4
	_floor_puzzle_node.position = Vector3(-0.12, 0.016, 0.32)
	_floor_puzzle_node.set_meta("floor_puzzle", true)
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(0.68, 0.14, 0.68)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, 0.05, 0.0)
	_floor_puzzle_node.add_child(fcol)

	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.56, 0.014, 0.56)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.10, 0.24)
	bm.material = bmat
	board.mesh = bm
	_floor_puzzle_node.add_child(board)

	# Scattered little preview puzzle tiles resting on the mat
	var tile_cols := [HOT_PINK, Color(0.95, 0.92, 0.98), Color(0.16, 0.12, 0.22), Color(1.0, 0.56, 0.80)]
	for ti in range(6):
		var tmi := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(0.11, 0.008, 0.11)
		var tm := StandardMaterial3D.new()
		tm.albedo_color = tile_cols[ti % tile_cols.size()]
		tbm.material = tm
		tmi.mesh = tbm
		var ang := float(ti) * 1.1
		tmi.position = Vector3(cos(ang) * 0.16, 0.012, sin(ang) * 0.16)
		tmi.rotation_degrees.y = float(ti) * 24.0
		_floor_puzzle_node.add_child(tmi)
	add_child(_floor_puzzle_node)

	# Finished Framed Goth Hello Kitty Puzzle hanging proudly on the South-West wall!
	_wall_puzzle_frame = Node3D.new()
	_wall_puzzle_frame.name = "WallCompletedKittyPuzzle"
	_wall_puzzle_frame.position = Vector3(-1.95, 2.15, 3.26)
	_wall_puzzle_frame.rotation_degrees.y = 180.0
	var wf_back := MeshInstance3D.new()
	var wfbm := BoxMesh.new()
	wfbm.size = Vector3(0.96, 0.96, 0.04)
	var wfmat := StandardMaterial3D.new()
	wfmat.albedo_color = Color(0.08, 0.05, 0.12)
	wfbm.material = wfmat
	wf_back.mesh = wfbm
	_wall_puzzle_frame.add_child(wf_back)

	var wf_art := MeshInstance3D.new()
	var wfq := QuadMesh.new()
	wfq.size = Vector2(0.84, 0.84)
	wfq.material = puz_mat
	wf_art.mesh = wfq
	wf_art.position = Vector3(0.0, 0.0, 0.024)
	_wall_puzzle_frame.add_child(wf_art)
	add_child(_wall_puzzle_frame)

	_sync_puzzle_visibility()


func _sync_puzzle_visibility() -> void:
	if _floor_puzzle_node:
		_floor_puzzle_node.visible = not GameState.kitty_puzzle_completed
		_floor_puzzle_node.collision_layer = 0 if GameState.kitty_puzzle_completed else 4
	if _wall_puzzle_frame:
		_wall_puzzle_frame.visible = GameState.kitty_puzzle_completed


func _spawn_random_floor_laundry() -> void:
	"""Lived-in realism: spawns 2-3 casual tossed clothing items on the floor (interactive to tidy/toss!)."""
	if _laundry_root:
		_laundry_root.queue_free()
	_laundry_root = Node3D.new()
	_laundry_root.name = "RandomFloorLaundry"
	add_child(_laundry_root)

	var items := [
		["res://assets/models/props/laundry_shirt.glb", "Tossed Band Tee"],
		["res://assets/models/props/laundry_pants.glb", "Tossed Plaid Jeans"],
		["res://assets/models/props/laundry_socks.glb", "Striped Knee Socks"],
	]
	var spots: Array[Vector3] = [
		Vector3(-1.12, 0.0, -1.05),
		Vector3(1.85, 0.0, 1.55),
		Vector3(1.42, 0.0, -0.45),
		Vector3(-1.62, 0.0, 1.85),
		Vector3(0.85, 0.0, -2.15),
	]
	spots.shuffle()
	var count := randi_range(2, 3)
	for i in range(count):
		var item_def: Array = items[i % items.size()]
		var lb := StaticBody3D.new()
		lb.collision_layer = 4
		lb.position = spots[i]
		lb.rotation_degrees.y = randf_range(0.0, 360.0)
		lb.set_meta("floor_laundry", str(item_def[1]))
		var lcol := CollisionShape3D.new()
		var lbox := BoxShape3D.new()
		lbox.size = Vector3(0.46, 0.16, 0.46)
		lcol.shape = lbox
		lcol.position = Vector3(0.0, 0.08, 0.0)
		lb.add_child(lcol)
		var node := AssetHelper.instantiate_glb(str(item_def[0]), Vector3(1.05, 1.05, 1.05))
		lb.add_child(node)
		_laundry_root.add_child(lb)


func _build_vinyl_shelf_and_record_player() -> void:
	"""Builds Alice's Retro-Goth Vinyl Record Player (front facing +X into room!) + Vinyl Record Shelf!"""
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.68)

	# Vinyl Console Table along West-South wall (x = -3.05, z = 1.75)
	_make_static_box(Vector3(0.74, 0.78, 1.65), Vector3(-3.08, 0.39, 1.75), dark_wood)

	# Retro-Goth Hot-Pink & Black Record Player rotated -90 deg so front knobs face +X into the room and hinged lid sits against the West wall!
	var rp_body := StaticBody3D.new()
	rp_body.name = "RecordPlayer"
	rp_body.collision_layer = 4
	rp_body.position = Vector3(-3.04, 0.78, 1.48)
	rp_body.rotation_degrees.y = -90.0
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
	_turntable_disc.position = Vector3(-0.038, 0.175, -0.015)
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
		_trinket_spots.append(Vector3(3.12, 0.89, -1.08 + float(i) * 0.19))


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
	_player.default_floor_surface = "wood"
	_player.footstep_surface_resolver = func(pos: Vector3) -> Dictionary:
		var on_rug := (pos.y < 0.24 and absf(pos.x) <= 1.72 and pos.z >= -1.32 and pos.z <= 1.62)
		return {"surface": "rug" if on_rug else "wood"}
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

	_computer_ui = AliceComputerUI.new()
	_computer_ui.closed_computer.connect(_on_computer_closed)
	add_child(_computer_ui)

	_dad_letter_ui = DadLetterUI.new()
	_dad_letter_ui.closed_letter.connect(_close_modals)
	add_child(_dad_letter_ui)

	_puzzle_ui = KittyPuzzleUI.new()
	_puzzle_ui.puzzle_closed.connect(_on_puzzle_closed)
	_puzzle_ui.puzzle_completed.connect(_on_puzzle_completed)
	add_child(_puzzle_ui)

	# Fullscreen sleep fade overlay (for cozy bed sleeping + gentle snore!)
	var sleep_layer := CanvasLayer.new()
	sleep_layer.layer = 50
	add_child(sleep_layer)
	_sleep_fade = ColorRect.new()
	_sleep_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sleep_fade.color = Color(0.03, 0.01, 0.06, 0.0)
	_sleep_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sleep_layer.add_child(_sleep_fade)


func _ensure_title_camera() -> void:
	if _title_cam != null:
		return
	_title_cam = Camera3D.new()
	_title_cam.name = "TitleShowcaseCamera"
	_title_cam.fov = 60.0
	_title_cam.near = 0.04
	_title_cam.far = 140.0
	_title_cam.cull_mask = 1 | 2 | 4 # Sees world/body (Layer 1), Alice's head (Layer 2) & East mirror wall (Layer 3)!
	add_child(_title_cam)


const BED_SIT_POS := Vector3(-2.54, 0.82, -2.26)
const BED_SIT_YAW_DEG := -86.0 # Faces straight across the bedroom toward Alice's glowing CRT computer!
const TITLE_CAM_BASE := Vector3(-1.12, 1.59, -1.14)
const TITLE_CAM_LOOK := Vector3(-2.12, 1.21, -2.14)


func _enter_title_mode() -> void:
	_in_title_menu = true
	_title_swooping = false
	_title_cam_t = 0.0
	_hud_layer.visible = false
	_start_menu.visible = true
	_start_menu.refresh_load_state()

	# Seat Alice cozily on her red & black plaid bed with her butt tucked right near her pillows,
	# facing her computer with knees pulled up comfortably, wearing her last equipped outfit (default PJs)!
	_player.set_outfit(GameState.equipped_bedroom_outfit)
	_player.global_position = BED_SIT_POS
	_player.rotation_degrees.y = BED_SIT_YAW_DEG
	_player.set_posture("bed_sit")
	_player.set_title_screen_mode(true)
	_player.head.position = Vector3(0.0, 0.61, 0.14)
	_player.head.rotation = Vector3(-0.04, 0.0, 0.0)

	_ensure_title_camera()
	_title_cam.global_position = TITLE_CAM_BASE
	_title_cam.look_at(TITLE_CAM_LOOK, Vector3.UP)
	_title_cam.fov = 56.0
	_title_cam.current = true


func _swoop_title_cam_to_alice_pov() -> void:
	"""Fluidly pivots & glides the Start Menu camera into Alice's first-person POV sitting on her bed!"""
	if _title_cam == null:
		return
	_title_swooping = true
	var start_pos := _title_cam.global_position
	var start_q := _title_cam.global_transform.basis.get_rotation_quaternion()
	var start_fov := _title_cam.fov

	var end_pos := _player.camera.global_position
	var end_q := _player.camera.global_transform.basis.get_rotation_quaternion()
	var end_fov := _player.camera.fov
	# Midpoint arc swings gracefully around her side into her POV facing her computer!
	var mid_pos := start_pos.lerp(end_pos, 0.5) + Vector3(-0.22, 0.22, 0.48)

	var duration := 1.15
	var elapsed := 0.0
	while elapsed < duration and is_inside_tree():
		var dt := get_process_delta_time()
		elapsed = minf(duration, elapsed + dt)
		var u := elapsed / duration
		# Silky cubic ease-in-out
		var s := u * u * (3.0 - 2.0 * u)
		# Quadratic Bezier position arc + smooth quaternion slerp!
		var p1 := start_pos.lerp(mid_pos, s)
		var p2 := mid_pos.lerp(end_pos, s)
		_title_cam.global_position = p1.lerp(p2, s)
		_title_cam.global_transform.basis = Basis(start_q.slerp(end_q, s)).orthonormalized()
		_title_cam.fov = lerpf(start_fov, end_fov, s)
		await get_tree().process_frame

	_title_swooping = false
	_player.camera.current = true
	_title_cam.current = false


func _enter_gameplay_mode(from_title_bed: bool = false) -> void:
	_in_title_menu = false
	_start_menu.visible = false
	_hud_layer.visible = true
	if _title_cam != null:
		_title_cam.current = false
	_player.camera.current = true
	_player.set_title_screen_mode(false)
	_player.set_outfit(GameState.equipped_bedroom_outfit)
	if not from_title_bed:
		_player.set_posture("normal")
	_sync_puzzle_visibility()


func _on_start_new_game() -> void:
	SoundManager.play_sfx("upgrade_buy", 1.12, -3.0)
	GameState.reset_all_progress()
	_player.set_outfit("pajamas")
	_refresh_room_trinkets()
	_sync_puzzle_visibility()
	await _start_menu.fade_out_and_hide()
	await _swoop_title_cam_to_alice_pov()
	_enter_gameplay_mode(true)
	_show_toast("Welcome to Alice's room! Press [E / Space] to hop off bed, or [R] to nap!", 4.2)


func _on_start_load_game() -> void:
	SoundManager.play_sfx("upgrade_buy", 1.0, -3.0)
	GameState.load_game()
	_player.set_outfit(GameState.equipped_bedroom_outfit)
	_refresh_room_trinkets()
	_sync_puzzle_visibility()
	await _start_menu.fade_out_and_hide()
	await _swoop_title_cam_to_alice_pov()
	_enter_gameplay_mode(true)
	_show_toast("Welcome back, Alice! Press [E / Space] to hop off bed!", 3.2)


func _on_title_settings() -> void:
	_ui_open = true
	_pause_ui.open_menu(false)


func _close_modals() -> void:
	get_tree().paused = false
	_pause_ui.visible = false
	_binder_ui.visible = false
	_computer_ui.visible = false
	_dad_letter_ui.visible = false
	_puzzle_ui.visible = false
	_ui_open = false
	if _in_title_menu:
		_player.set_mouse_captured(false)
	else:
		_player.input_locked = false
		_player.set_mouse_captured(true)


# ---------------- Interactive Bedroom Activities (PC, Letter, Bed, Chair, Puzzle, Mirror!) ----------------

func _open_computer() -> void:
	# Seat Alice cleanly facing forward toward her CRT monitor (-Z), then bring desktop into full view!
	if _player.posture_mode == "normal":
		_saved_stand_pos = _player.global_position
	_chair_spin_vel = 0.0
	_gamer_chair.rotation.y = 0.0
	_gamer_chair_body.global_position = Vector3(2.02, 0.0, -1.64)
	_gamer_chair_body.rotation_degrees.y = 0.0
	_gamer_chair_body.collision_layer = 0
	_player.global_position = Vector3(2.02, 0.02, -1.64)
	_player.rotation_degrees.y = 0.0
	_player.set_posture("chair_scoot")
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_computer_ui.open_computer()


func _on_computer_closed() -> void:
	_gamer_chair_body.collision_layer = 1 | 4
	_player.set_posture("normal")
	_player.global_position = Vector3(2.02, 0.05, -0.95)
	_close_modals()


func _open_dad_letter() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_dad_letter_ui.open_letter()


func _sit_on_bed() -> void:
	_saved_stand_pos = _player.global_position
	_player.global_position = BED_SIT_POS
	_player.rotation_degrees.y = BED_SIT_YAW_DEG
	_player.set_posture("bed_sit")
	SoundManager.play_sfx("candy_drop", 0.85, -7.0)
	_show_toast("Cozy knees-to-chest sit! [R] Lay Down & Sleep  •  [E / Space] Stand Up", 3.5)


var _photo_overlay: CanvasLayer = null


func _open_shadow_photo_overlay() -> void:
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	GameState.mark_underbed_secret_found()
	SoundManager.abrupt_stop_music()
	SoundManager.play_sfx("paper_rustle", 0.72, -6.0)
	if _photo_overlay != null and is_instance_valid(_photo_overlay):
		_photo_overlay.queue_free()
	_photo_overlay = CanvasLayer.new()
	_photo_overlay.layer = 30
	add_child(_photo_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.02, 0.05, 0.88)
	_photo_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_photo_overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var tr := TextureRect.new()
	if ResourceLoader.exists("res://assets/textures/props/underbed_shadow_photo.png"):
		tr.texture = load("res://assets/textures/props/underbed_shadow_photo.png")
	tr.custom_minimum_size = Vector2(360, 432)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(tr)

	var cap := Label.new()
	cap.text = "...I don't remember taking this."
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CuteUI.apply_body_font(cap, 15, Color(0.78, 0.74, 0.80))
	vbox.add_child(cap)

	var close_btn := Button.new()
	close_btn.text = "Put Photo Back Down"
	close_btn.custom_minimum_size = Vector2(220, 42)
	CuteUI.style_jelly_button(close_btn, Color(0.24, 0.16, 0.28), Color(0.55, 0.36, 0.50), 14, false, 16)
	close_btn.pressed.connect(func():
		if _photo_overlay != null and is_instance_valid(_photo_overlay):
			_photo_overlay.queue_free()
			_photo_overlay = null
		_ui_open = false
		_player.input_locked = false
		_player.set_mouse_captured(true)
		SoundManager.fade_in_music(2.8)
	)
	var btn_c := CenterContainer.new()
	btn_c.add_child(close_btn)
	vbox.add_child(btn_c)


func _lay_and_sleep() -> void:
	if _sleeping:
		return
	_sleeping = true
	if _player.posture_mode == "normal":
		_saved_stand_pos = _player.global_position
	_player.global_position = Vector3(-2.32, 0.73, -2.25)
	_player.rotation_degrees.y = 180.0
	_player.set_posture("bed_lay")
	_player.input_locked = true

	var tw := create_tween()
	tw.tween_property(_sleep_fade, "color:a", 1.0, 1.1)
	await tw.finished
	SoundManager.play_sfx("sleep_snore", 1.0, -3.5)
	await get_tree().create_timer(2.0).timeout
	# Fresh morning: subtly randomize floor laundry & sit Alice up facing across the room!
	_spawn_random_floor_laundry()
	_player.set_posture("bed_sit")
	_player.global_position = BED_SIT_POS
	_player.rotation_degrees.y = BED_SIT_YAW_DEG
	if _player.head:
		_player.head.rotation.x = deg_to_rad(-2.0)

	# Wake-up opening -> Blink #1 (silhouette appears across the room!) -> Blink #2 (vanishes cleanly!)
	var tw_open0 := create_tween()
	tw_open0.tween_property(_sleep_fade, "color:a", 0.0, 0.55)
	await tw_open0.finished
	await get_tree().create_timer(0.22).timeout

	# Blink #1 close -> spawn silhouette directly in Alice's waking sightline -> open!
	var b1_close := create_tween()
	b1_close.tween_property(_sleep_fade, "color:a", 1.0, 0.13)
	await b1_close.finished
	if _shadow_haunt:
		_shadow_haunt.show_scripted(Vector3(1.55, 0.0, -1.35), BED_SIT_POS)
	var b1_open := create_tween()
	b1_open.tween_property(_sleep_fade, "color:a", 0.0, 0.16)
	await b1_open.finished
	await get_tree().create_timer(0.68).timeout

	# Blink #2 close -> silhouette vanishes completely -> open!
	var b2_close := create_tween()
	b2_close.tween_property(_sleep_fade, "color:a", 1.0, 0.12)
	await b2_close.finished
	if _shadow_haunt:
		_shadow_haunt.hide_scripted()
	var b2_open := create_tween()
	b2_open.tween_property(_sleep_fade, "color:a", 0.0, 0.22)
	await b2_open.finished

	_player.input_locked = false
	_player.set_mouse_captured(true)
	_sleeping = false
	SoundManager.play_sfx("happy_sigh", 1.04, -5.0)
	_show_toast("Alice feels well-rested! ♥", 2.6)


func _sit_in_gamer_chair() -> void:
	_saved_stand_pos = _player.global_position
	_chair_spin_vel = 0.0
	# Merge any visual spin into the chair body and face Alice straight out the FRONT (-Z) of the chair!
	_gamer_chair_body.rotation.y += _gamer_chair.rotation.y
	_gamer_chair.rotation.y = 0.0
	_gamer_chair_body.collision_layer = 0
	_player.global_position = Vector3(_gamer_chair_body.global_position.x, 0.05, _gamer_chair_body.global_position.z)
	_player.rotation.y = _gamer_chair_body.rotation.y
	_player.set_posture("chair_scoot")
	SoundManager.play_sfx("hand_scoop", 1.12, -6.0)
	_show_toast("Scooting in Gamer Chair! [WASD] Roll Around  •  [E / Space] Stand Up", 3.2)


func _open_floor_puzzle() -> void:
	if GameState.kitty_puzzle_completed:
		return
	_saved_stand_pos = _player.global_position
	_player.global_position = Vector3(-0.12, 0.05, 1.02)
	_player.rotation_degrees.y = 0.0
	_player.set_posture("tummy_puzzle")
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_puzzle_ui.open_puzzle()


func _on_puzzle_closed() -> void:
	_player.set_posture("normal")
	_player.global_position = _saved_stand_pos
	_close_modals()


func _on_puzzle_completed() -> void:
	_sync_puzzle_visibility()
	_player.set_posture("normal")
	_player.global_position = _saved_stand_pos
	_close_modals()
	_show_toast("♥ Finished the Goth Kitty puzzle & hung it proudly on your wall! ♥", 4.0)


func _stand_up_from_posture() -> void:
	if _player.posture_mode == "chair_scoot":
		_gamer_chair_body.collision_layer = 1 | 4
		var side_off := _player.global_transform.basis.x * 0.72
		var dest := _player.global_position + side_off
		dest.x = clampf(dest.x, -2.9, 2.5)
		dest.z = clampf(dest.z, -2.5, 2.7)
		_player.global_position = Vector3(dest.x, 0.08, dest.z)
	elif _player.posture_mode == "bed_sit" or _player.posture_mode == "bed_lay":
		_player.global_position = Vector3(-1.12, 0.08, -1.65)
	_player.set_posture("normal")
	SoundManager.play_sfx("candy_pickup", 0.92, -7.0)


func _update_working_mirror() -> void:
	if not _mirror_cam or not _mirror_viewport or not _player or not _player.camera:
		return
	const MIRROR_GLASS_X := 3.41
	const MIRROR_Y := 1.05
	const MIRROR_Z := 0.72
	const MIRROR_CENTER := Vector3(MIRROR_GLASS_X, MIRROR_Y, MIRROR_Z)

	# 1. Keep MirrorViewport synced 1:1 to the true physical window resolution (ZERO blur even right up against the glass!)
	var win_sz := Vector2i.ZERO
	var tree := get_tree()
	if tree and tree.root:
		win_sz = tree.root.size
	if win_sz.x <= 0 or win_sz.y <= 0:
		var main_vp := get_viewport()
		if main_vp:
			win_sz = Vector2i(main_vp.get_visible_rect().size)
	if win_sz.x > 0 and win_sz.y > 0:
		var target_sz := Vector2i(clampi(win_sz.x, 256, 2560), clampi(win_sz.y, 256, 1440))
		if _mirror_viewport.size != target_sz:
			_mirror_viewport.size = target_sz

	# 2. Exact optical screen-space planar reflection of the active camera across x = MIRROR_GLASS_X!
	var active_cam: Camera3D = _title_cam if (_in_title_menu and _title_cam != null and _title_cam.current) else _player.camera
	var p := active_cam.global_position
	var cb := active_cam.global_transform.basis
	var pm := Vector3(2.0 * MIRROR_GLASS_X - p.x, p.y, p.z)
	var b_back := Vector3(-cb.z.x, cb.z.y, cb.z.z).normalized()
	var b_up := Vector3(-cb.y.x, cb.y.y, cb.y.z).normalized()
	var b_right := b_up.cross(b_back).normalized()
	b_up = b_back.cross(b_right).normalized()

	_mirror_cam.fov = active_cam.fov
	_mirror_cam.keep_aspect = active_cam.keep_aspect
	_mirror_cam.near = 0.05
	_mirror_cam.far = 25.0
	_mirror_cam.global_transform = Transform3D(Basis(b_right, b_up, b_back), pm)

	var to_mirror := (MIRROR_CENTER - _player.camera.global_position)
	var dist := to_mirror.length()
	var cam_fwd := -_player.camera.global_transform.basis.z
	var looking := (dist < 3.4) and (cam_fwd.dot(to_mirror.normalized()) > 0.52)
	var reflected_eye := Vector3(2.0 * MIRROR_GLASS_X - p.x, p.y, p.z)
	_player.set_looking_in_mirror(looking, reflected_eye)


func _show_toast(msg: String, dur: float = 2.8) -> void:
	_toast_label.text = "✦ %s ✦" % msg
	_toast_panel.visible = true
	_toast_timer = dur


func _sync_pixel_shader() -> void:
	if _pixel_overlay and _pixel_overlay.material is ShaderMaterial:
		var sm := _pixel_overlay.material as ShaderMaterial
		sm.set_shader_parameter("enabled", GameState.pixel_camera_enabled)
		sm.set_shader_parameter("pixel_size", GameState.pixel_size)


func _update_bedroom_ambient_lighting() -> void:
	"""Smoothly updates bedroom lighting & ambient mood whenever Ceiling Light or Bedside Lamp is toggled!"""
	if _ceiling_light:
		_ceiling_light.visible = _ceiling_light_on
		_ceiling_light.light_energy = 1.95 if _ceiling_light_on else 0.0
	if _ceiling_switch_lever:
		_ceiling_switch_lever.rotation_degrees.x = -28.0 if _ceiling_light_on else 28.0
	if _lamp_light:
		_lamp_light.visible = _lamp_on
		_lamp_light.light_energy = 1.55 if _lamp_on else 0.0
	if _lamp_bulb_mat:
		_lamp_bulb_mat.emission_enabled = _lamp_on
		_lamp_bulb_mat.emission_energy_multiplier = 2.8 if _lamp_on else 0.0
		_lamp_bulb_mat.albedo_color = Color(1.0, 0.48, 0.78) if _lamp_on else Color(0.24, 0.20, 0.26)
	if _bedroom_env:
		var amb := 0.24
		if _ceiling_light_on:
			amb += 0.30
		if _lamp_on:
			amb += 0.12
		if _fairy_mode != 2:
			amb += 0.08
		_bedroom_env.ambient_light_energy = amb


func _toggle_ceiling_light() -> void:
	_ceiling_light_on = not _ceiling_light_on
	_update_bedroom_ambient_lighting()
	SoundManager.play_sfx("light_switch", 1.05 if _ceiling_light_on else 0.92, -3.0)
	_show_toast("Ceiling Light: %s" % ("ON" if _ceiling_light_on else "OFF"), 1.6)


func _toggle_bedside_lamp() -> void:
	_lamp_on = not _lamp_on
	_update_bedroom_ambient_lighting()
	SoundManager.play_sfx("light_switch", 1.18 if _lamp_on else 0.86, -4.0)
	_show_toast("Skull Lamp: %s" % ("ON" if _lamp_on else "OFF"), 1.6)


func _toggle_fairy_lights() -> void:
	_fairy_mode = (_fairy_mode + 1) % 3
	for fm in _fairy_bulbs:
		fm.emission_enabled = (_fairy_mode != 2)
		fm.emission_energy_multiplier = 3.2 if _fairy_mode == 0 else (2.6 if _fairy_mode == 1 else 0.0)
	if _fairy_switch_lever:
		_fairy_switch_lever.rotation_degrees.x = 28.0 if _fairy_mode == 2 else -28.0
	_update_bedroom_ambient_lighting()
	SoundManager.play_sfx("light_switch", 1.12, -4.0)
	var m_names := ["Hot Pink Glow", "Party Twinkle", "Off"]
	_show_toast("Fairy Lights: %s" % m_names[_fairy_mode], 1.8)


# ---------------- Gravity-Affected Floppy Plushie Carry, Free-Place & Rotate Mode ----------------

func _ensure_plush_place_preview() -> void:
	if _plush_place_preview != null and is_instance_valid(_plush_place_preview):
		return
	_plush_place_preview = MeshInstance3D.new()
	_plush_place_preview.name = "PlushPlacePreviewRing"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.13
	tm.outer_radius = 0.165
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.34, 0.72, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = mat
	_plush_place_preview.mesh = tm
	_plush_place_preview.visible = false
	add_child(_plush_place_preview)


func _start_inspect_plush(plush: FloppyPlushie) -> void:
	if _held_plush != null:
		_stop_inspect_plush()
	_ensure_plush_place_preview()
	_held_plush = plush
	_plush_rotate_mode = false
	_plush_interact_cd = 0.22
	_held_plush.set_held(true)

	# Face the plushie upright toward Alice on pickup so you immediately see its cute face
	var cam_b := _player.camera.global_transform.basis
	var flat_to_cam := Vector3(cam_b.z.x, 0.0, cam_b.z.z)
	if flat_to_cam.length_squared() > 0.001:
		var z_ax := flat_to_cam.normalized()
		var x_ax := Vector3.UP.cross(z_ax).normalized()
		_held_plush.global_transform.basis = Basis(x_ax, Vector3.UP, z_ax)

	# Start in normal Free-Carry & Free-Place Mode (WASD + look freely); press [R] anytime to toggle Rotate Mode!
	_player.inspect_lock = false
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		_player.set_mouse_captured(true)
	SoundManager.play_sfx("plush_scrunch_%d" % randi_range(0, 2), randf_range(0.95, 1.08), -5.0)


func _toggle_plush_rotate_mode() -> void:
	if _held_plush == null:
		return
	_plush_rotate_mode = not _plush_rotate_mode
	_player.inspect_lock = _plush_rotate_mode
	if _plush_place_preview:
		_plush_place_preview.visible = not _plush_rotate_mode and _plush_place_valid
	SoundManager.play_sfx("candy_pickup", 1.15 if _plush_rotate_mode else 0.96, -8.0)


func _stop_inspect_plush(place_at_aim: bool = true) -> void:
	if _held_plush == null:
		return
	if is_instance_valid(_held_plush):
		if place_at_aim and _plush_place_valid:
			_held_plush.global_position = _plush_place_pos + Vector3(0.0, 0.18, 0.0)
		_held_plush.set_held(false)
	_held_plush = null
	_plush_rotate_mode = false
	_plush_place_valid = false
	if _plush_place_preview:
		_plush_place_preview.visible = false
	_plush_interact_cd = 0.22
	_player.inspect_lock = false
	SoundManager.play_sfx("plush_scrunch_%d" % randi_range(0, 2), randf_range(0.88, 1.0), -6.0)


# ---------------- Vinyl Record Pickup & Record Player ----------------

func _pick_up_vinyl(idx: int) -> void:
	if idx < 0 or idx >= VINYL_TRACKS.size():
		return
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
	# FloppyPlushie Free-Carry/Place + Toggleable [R] Rotate Mode!
	if _held_plush != null and is_instance_valid(_held_plush):
		# Only intercept mouse look when Rotate Mode is toggled ON!
		if _plush_rotate_mode and event is InputEventMouseMotion:
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
				var mm := event as InputEventMouseMotion
				var cam_b := _player.camera.global_transform.basis
				var rot_y := Basis(cam_b.y.normalized(), mm.relative.x * 0.0095)
				var rot_x := Basis(cam_b.x.normalized(), mm.relative.y * 0.0095)
				_held_plush.global_transform.basis = (rot_y * rot_x * _held_plush.global_transform.basis).orthonormalized()
				get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("scoop_pile"): # [R] Toggle Rotate Mode ON/OFF!
			_toggle_plush_rotate_mode()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			var mb := event as InputEventMouseButton
			if _plush_interact_cd <= 0.0:
				if mb.button_index == MOUSE_BUTTON_LEFT:
					_held_plush.trigger_squeeze()
					SoundManager.play_sfx("plush_scrunch_%d" % randi_range(0, 2), randf_range(0.92, 1.12), -3.5)
				elif mb.button_index == MOUSE_BUTTON_RIGHT:
					if _plush_rotate_mode:
						_toggle_plush_rotate_mode()
					else:
						_stop_inspect_plush(true)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("interact") or event.is_action_pressed("drop_candy"):
			if _plush_interact_cd <= 0.0:
				_stop_inspect_plush(not _plush_rotate_mode)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_cancel"):
			if _plush_rotate_mode:
				_toggle_plush_rotate_mode()
			else:
				_stop_inspect_plush(false)
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if _held_plush != null or _sleeping:
		return

	if event.is_action_pressed("ui_cancel"):
		if _computer_ui.visible:
			_computer_ui.close_computer()
		elif _dad_letter_ui.visible:
			_dad_letter_ui.close_letter()
		elif _puzzle_ui.visible:
			_puzzle_ui.close_puzzle()
		elif _pause_ui.visible or _binder_ui.visible:
			_close_modals()
		elif _player.posture_mode != "normal":
			_stand_up_from_posture()
		elif not _in_title_menu:
			_ui_open = true
			_player.input_locked = true
			_player.set_mouse_captured(false)
			_pause_ui.open_menu(false)
		get_viewport().set_input_as_handled()
		return

	if _in_title_menu or _ui_open:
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
	_plush_interact_cd = maxf(0.0, _plush_interact_cd - delta)
	_update_working_mirror()
	if _shadow_haunt and _player and _player.camera:
		_shadow_haunt.update_haunting(delta, _player.camera, _in_title_menu or _ui_open or _sleeping or _held_plush != null)

	if _in_title_menu and not _title_swooping and _title_cam != null:
		_title_cam_t += delta
		_title_cam.global_position = TITLE_CAM_BASE + Vector3(
			sin(_title_cam_t * 0.42) * 0.07,
			sin(_title_cam_t * 0.72) * 0.025,
			cos(_title_cam_t * 0.35) * 0.06
		)
		_title_cam.look_at(TITLE_CAM_LOOK, Vector3.UP)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	var t := Time.get_ticks_msec() * 0.003

	# Smoothly swing BOTH double Closet Doors OUTWARD into the bedroom (-X) when opened!
	if _closet_door_s_pivot:
		var target_s := 192.0 if _closet_open else 90.0
		_closet_door_s_pivot.rotation_degrees.y = lerpf(_closet_door_s_pivot.rotation_degrees.y, target_s, clampf(delta * 8.0, 0.0, 1.0))
	if _closet_door_n_pivot:
		var target_n := -192.0 if _closet_open else -90.0
		_closet_door_n_pivot.rotation_degrees.y = lerpf(_closet_door_n_pivot.rotation_degrees.y, target_n, clampf(delta * 8.0, 0.0, 1.0))

	# Keep Gamer Chair rolling right underneath Alice facing FORWARD (-Z == _player.rotation.y, NO +PI!)
	if _player.posture_mode == "chair_scoot" and not _ui_open and _gamer_chair_body:
		_gamer_chair_body.global_position = Vector3(_player.global_position.x, 0.0, _player.global_position.z)
		_gamer_chair_body.rotation.y = _player.rotation.y

	# Animate sculpted pillow fluff bounce!
	for pf in _pillow_fluff_nodes:
		var ft: float = float(pf["t"])
		if ft > 0.0:
			ft = maxf(0.0, ft - delta * 4.5)
			pf["t"] = ft
			var pnode: Node3D = pf["node"]
			var sq := sin(ft * PI) * 0.14
			pnode.scale = Vector3(1.0 + sq, 1.0 - sq * 0.85, 1.0 + sq)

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

	# Hold FloppyPlushie cleanly in front of Alice's camera (Carry/Place OR Rotate Mode!)
	if _held_plush != null and is_instance_valid(_held_plush):
		var cam := _player.camera
		var hold_offset := Vector3(0.0, -0.04, -0.54) if _plush_rotate_mode else Vector3(0.24, -0.14, -0.60)
		var target_pos := cam.global_transform * hold_offset
		target_pos.x = clampf(target_pos.x, -3.28, 3.28)
		target_pos.y = clampf(target_pos.y, 0.28, 3.95)
		target_pos.z = clampf(target_pos.z, -3.08, 3.08)
		_held_plush.global_position = _held_plush.global_position.lerp(target_pos, clampf(delta * 20.0, 0.0, 1.0))

		# Live free-placement preview ring when not in Rotate Mode!
		_plush_place_valid = false
		if not _plush_rotate_mode:
			var phit := _player.get_aim_ray(3.8, 1)
			if not phit.is_empty():
				var nrm: Vector3 = phit.get("normal", Vector3.ZERO)
				var pt: Vector3 = phit.get("position", Vector3.ZERO)
				if nrm.y > 0.55 and pt.y < 3.4:
					_plush_place_valid = true
					_plush_place_pos = pt
		if _plush_place_preview:
			_plush_place_preview.visible = (not _plush_rotate_mode) and _plush_place_valid
			if _plush_place_preview.visible:
				_plush_place_preview.global_position = _plush_place_pos + Vector3(0.0, 0.015, 0.0)
				_plush_place_preview.rotation.y += delta * 2.2

		_prompt_panel.visible = true
		_hud_sub.visible = true
		_hud_prompt.text = _held_plush.plush_name
		if _plush_rotate_mode:
			_hud_sub.text = "[R] Back to Place  •  [LMB] Squeeze  •  [E] Set Down"
		else:
			_hud_sub.text = "[R] Rotate  •  [LMB] Squeeze  •  [RMB / E] Place Here" if _plush_place_valid else "[R] Rotate  •  [LMB] Squeeze  •  [RMB / E] Drop"
		return

	if _in_title_menu or _ui_open or _sleeping:
		_prompt_panel.visible = false
		return

	# Active seated/bed posture controls!
	if _player.posture_mode == "bed_sit":
		_prompt_panel.visible = true
		_hud_sub.visible = true
		_hud_prompt.text = "Sitting on Bed"
		_hud_sub.text = "[R] Lay Down & Sleep  •  [E / Space] Stand Up"
		if Input.is_action_just_pressed("scoop_pile"):
			_lay_and_sleep()
		elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
			_stand_up_from_posture()
		return
	elif _player.posture_mode == "chair_scoot":
		_prompt_panel.visible = true
		_hud_sub.visible = true
		_hud_prompt.text = "Gamer Chair"
		_hud_sub.text = "[WASD] Scoot Around  •  [E / Space] Stand Up"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
			_stand_up_from_posture()
		return

	var hit := _player.get_aim_ray(4.5)
	var col = hit.get("collider", null) if not hit.is_empty() else null
	if col == null:
		_prompt_panel.visible = false
		return

	_hud_sub.visible = true
	if col.has_meta("hallway_exit"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Bedroom Door"
		_hud_sub.text = "[E] Head to The Sorting Hallway"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("door_open", 0.96, -2.0)
			exit_to_hallway_requested.emit()
	elif col.has_meta("plushie"):
		var plush = col.get_meta("plushie")
		if plush is FloppyPlushie:
			_prompt_panel.visible = true
			_hud_prompt.text = plush.plush_name
			_hud_sub.text = "[E] Pick Up"
			if _plush_interact_cd <= 0.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action")):
				_start_inspect_plush(plush)
	elif col.has_meta("ceiling_switch"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Ceiling Light Switch (%s)" % ("ON" if _ceiling_light_on else "OFF")
		_hud_sub.text = "[E] Flip Switch"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_toggle_ceiling_light()
	elif col.has_meta("fairy_switch"):
		var m_names := ["Hot Pink Glow", "Party Twinkle", "Off"]
		_prompt_panel.visible = true
		_hud_prompt.text = "Fairy Lights Switch (%s)" % m_names[_fairy_mode]
		_hud_sub.text = "[E] Flip Switch"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_toggle_fairy_lights()
	elif col.has_meta("bedside_lamp"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Bedside Skull Lamp (%s)" % ("ON" if _lamp_on else "OFF")
		_hud_sub.text = "[E] Turn %s" % ("Off" if _lamp_on else "On")
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_toggle_bedside_lamp()
	elif col.has_meta("desk_mug"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alice's Goth Coffee Mug"
		_hud_sub.text = "[E] Take a Sip"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_coffee_sips += 1
			SoundManager.play_sfx("coffee_sip", randf_range(0.95, 1.08), -3.5)
			var lines := [
				"Mmm... iced caramel coffee with way too much sugar.",
				"Still cold, still delicious. Peak late-night study fuel.",
				"Just a tiny sip left — totally counts as breakfast.",
			]
			_show_toast(lines[_coffee_sips % lines.size()], 2.4)
	elif col.has_meta("bed_pillow"):
		var pidx: int = int(col.get_meta("bed_pillow"))
		if pidx >= 0 and pidx < _pillow_fluff_nodes.size():
			_prompt_panel.visible = true
			_hud_prompt.text = str(_pillow_fluff_nodes[pidx]["name"])
			_hud_sub.text = "[E] Fluff Pillow"
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
				_pillow_fluff_nodes[pidx]["t"] = 1.0
				SoundManager.play_sfx("plush_scrunch_%d" % randi_range(0, 2), randf_range(0.86, 1.02), -4.5)
	elif col.has_meta("nightstand"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Bedside Nightstand"
		_hud_sub.text = "[E] Check Drawer"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("closet_creak", 1.25, -6.0)
			_show_toast("Spare black eyeliner, guitar picks, and an old concert ticket stub.", 2.8)
	elif col.has_meta("dresser"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Gothic Dresser"
		_hud_sub.text = "[E] Peek Inside"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("closet_creak", 0.94, -5.0)
			_show_toast("Stacks of band tees, striped tights, and hot-pink hair ribbons!", 2.8)
	elif col.has_meta("floor_laundry"):
		var lname: String = str(col.get_meta("floor_laundry"))
		_prompt_panel.visible = true
		_hud_prompt.text = lname
		_hud_sub.text = "[E] Tidy Up"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("paper_rustle", randf_range(0.95, 1.15), -4.0)
			col.queue_free()
			_show_toast("Tossed %s neatly into the hamper!" % lname, 2.0)
	elif col.has_meta("wall_poster"):
		var pinfo: Dictionary = col.get_meta("wall_poster")
		_prompt_panel.visible = true
		_hud_prompt.text = str(pinfo.get("title", "Wall Poster"))
		_hud_sub.text = "[E] Look Closer"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			SoundManager.play_sfx("paper_rustle", 1.18, -7.0)
			_show_toast(str(pinfo.get("note", "Nice poster!")), 3.0)
	elif col.has_meta("crt_pc"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alice's Retro CRT PC"
		_hud_sub.text = "[E] Sit & Use Computer (MXN / GothMail)"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_computer()
	elif col.has_meta("underbed_photo"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Dusty Polaroid Photo"
		_hud_sub.text = "[E] Look Closer"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_shadow_photo_overlay()
	elif col.has_meta("dad_letter"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Handwritten Letter From Dad"
		_hud_sub.text = "[E] Read Letter"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_dad_letter()
	elif col.has_meta("closet_door"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alice's Closet"
		_hud_sub.text = "[E] Close Closet" if _closet_open else "[E] Open Closet"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_closet_open = not _closet_open
			SoundManager.play_sfx("closet_creak", 1.05 if _closet_open else 0.90, -3.0)
	elif col.has_meta("closet_outfit"):
		var oid: String = str(col.get_meta("closet_outfit"))
		var def: Dictionary = GameState.OUTFIT_DEFS.get(oid, {})
		var oname: String = str(def.get("name", oid))
		var unlocked := GameState.is_outfit_unlocked(oid)
		_prompt_panel.visible = true
		_hud_prompt.text = oname
		if unlocked:
			if GameState.equipped_bedroom_outfit == oid:
				_hud_sub.text = "♥ Currently Wearing (Check the Mirror!)"
			else:
				_hud_sub.text = "[E] Wear Outfit"
		else:
			_hud_sub.text = "🔒 Complete %s to Unlock" % str(def.get("room_label", "Room"))
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			if unlocked:
				GameState.equip_bedroom_outfit(oid)
				_player.set_outfit(oid)
				SoundManager.play_sfx("paper_rustle", 1.12, -3.0)
				_show_toast("Wearing: %s! Check yourself out in the mirror ♥" % oname, 2.8)
			else:
				SoundManager.play_sfx("door_knock", 0.85, -5.0)
				_show_toast("Finish %s to permanently unlock %s!" % [str(def.get("room_label", "the room")), oname], 3.0)
	elif col.has_meta("bed_interact"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Alice's Plaid Bed"
		_hud_sub.text = "[E] Sit (Knees to Chest)  •  [R] Lay Down & Sleep"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_sit_on_bed()
		elif Input.is_action_just_pressed("scoop_pile"):
			_lay_and_sleep()
	elif col.has_meta("gamer_chair"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Hot-Pink Cat-Ear Gamer Chair"
		_hud_sub.text = "[E] Sit & Scoot Around  •  [R] Spin Chair"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_sit_in_gamer_chair()
		elif Input.is_action_just_pressed("scoop_pile"):
			_chair_spin_vel = 11.5
			SoundManager.play_sfx("hand_scoop", 1.25, -6.0)
	elif col.has_meta("floor_puzzle"):
		_prompt_panel.visible = true
		_hud_prompt.text = "Goth Kitty Floor Puzzle"
		_hud_sub.text = "[E] Lay on Tummy & Work on Puzzle"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_open_floor_puzzle()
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
	elif col.has_meta("ceiling_fan"):
		var f_names := ["Off", "Cozy Slow", "Breezy Fast"]
		_prompt_panel.visible = true
		_hud_prompt.text = "Ceiling Fan & Dream Catcher (%s)" % f_names[_fan_speed_idx]
		_hud_sub.text = "[E] Change Fan Speed"
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_fan_speed_idx = (_fan_speed_idx + 1) % 3
			SoundManager.play_sfx("light_switch", 1.30, -6.0)
			_show_toast("Ceiling Fan: %s" % f_names[_fan_speed_idx], 1.8)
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
