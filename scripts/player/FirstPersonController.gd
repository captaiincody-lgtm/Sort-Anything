class_name FirstPersonController
extends CharacterBody3D

## Cozy First-Person Controller with:
##  - Smooth sculpted Blender androgynous character body in comfy plaid PJs, barefoot w/ glossy black toenails!
##  - Articulated hip + knee joints with realistic ONE-KNEE PULLED-UP KNEELING crouch animation!
##  - Smooth sculpted Blender forearms & rounded hands with black fingernails holding pinched/scooped candies
##  - Tactile animations for finger-pinch, drop, two-hand scoop, rat head-patting, and
##    a 3-bite Golden King-Size Bar eating animation + warm androgynous happy sigh!
##  - Seamless Title-Screen breathing camera mode -> instant control handoff on New/Load Game!

@export var base_walk_speed: float = 4.6
@export var sprint_multiplier: float = 1.55
@export var jump_velocity: float = 4.5
@export var gravity: float = 13.5
@export var standing_eye_y: float = 1.413
@export var crouch_eye_y: float = 0.92
@export var prone_eye_y: float = 0.21
@export var show_bucket: bool = false # Enables raised sorting hands when holding/interacting with candy
const AliceAvatar = preload("res://scripts/player/AliceAvatar.gd")

@export var enable_rigged_wardrobe := true
@export var initial_outfit: String = "" # Empty -> uses GameState.equipped_bedroom_outfit

var input_locked: bool = false
var inspect_lock: bool = false
var title_screen_mode: bool = false
var current_outfit: String = "pajamas"
var posture_mode: String = "normal" # "normal", "bed_sit", "bed_lay", "tummy_puzzle", "chair_scoot"
var is_prone: bool = false
var is_shrunk: bool = false
## Eat-Me cake: Alice grows so big she has to crawl (the parlour ceiling is far too low).
var is_giant: bool = false
const GIANT_SCALE := 2.4
## Rooms can supply their own little models for what Alice holds (e.g. buttons): type_idx -> Node3D.
var held_visual_factory: Callable = Callable()
var is_underwater: bool = false
var is_on_ladder: bool = false
## Rooms set this while a held tool (the aquarium net) owns the first-person view: no swinging arms.
var hide_fp_arms: bool = false
## A horizontal shove that lasts while airborne (diving board launches).
var air_push: Vector3 = Vector3.ZERO
var air_push_t: float = 0.0
var _prone_wall_blocked := false
var ladder_forward: Vector3 = Vector3.FORWARD
## Set by the room while climbing: a point on the ladder plane, its rung spacing and its ends.
var ladder_anchor: Vector3 = Vector3.ZERO
var ladder_bottom_y: float = 0.0
var ladder_top_y: float = 0.0
var ladder_rung: float = 0.30
var _climb_phase := 0.0
var _climb_rung := -1
var _climb_turn_t := 0.0
var _was_climbing := false
const LADDER_STAND_OFF := 0.36 # capsule centre distance from the rails while climbing
var swim_speed_mult: float = 1.0
var _standing_capsule_h: float = 1.58
var _shrink_scale: float = 1.0
var _shrink_tween: Tween = null
var _shrink_hud_layer: CanvasLayer = null
var _shrink_hud_panel: PanelContainer = null
var _shrink_hud_lbl: Label = null
var _shrink_msg_timer: float = 0.0

var head: Node3D
var camera: Camera3D

var _col_shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _standing_height := 1.58
var _crouching_height := 1.08
var _tiny_scale := 0.14
var _alice_avatar: AliceAvatar
var _body_root: Node3D
var _torso_node: Node3D
var _torso_mesh_slot: Node3D
var _head_visual_root: Node3D
var _head_mesh_parent: Node3D
var _head_accessory_slot: Node3D
var _eyelid_l: Node3D
var _eyelid_r: Node3D
var _mouth_neutral: Node3D
var _mouth_smile: Node3D
var _shoulder_l: Node3D
var _shoulder_r: Node3D
var _hip_l: Node3D
var _hip_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D

var _looking_in_mirror: bool = false
var _mirror_eye_world_target: Vector3 = Vector3.ZERO
var _blink_timer: float = 2.6
var _blink_phase: float = -1.0
var _life_t: float = 0.0

var _hands_root: Node3D
var _hand_r: Node3D
var _hand_l: Node3D
var _held_candy_root: Node3D
var _held_candy_type: int = -1
var _held_candy_count: int = 0
var _held_is_scooped: bool = false
var _held_visual_sig: String = ""

var _carried_jar_pivot: Node3D
var _carried_jar_fill: MeshInstance3D
var _carried_jar_lid: Node3D
var _carried_jar_label: Node3D
var _carried_jar_label_border: MeshInstance3D
var _carried_jar_label_icon: Sprite3D

var _eat_pivot: Node3D
var _eat_bar_node: Node3D
var _eat_crumbs: CPUParticles3D
var _eat_timer: float = -1.0
var _eat_sigh_played: bool = false

var _pitch: float = 0.0
var _bob_t: float = 0.0
var _stride_t: float = 0.0
var _crouch_blend: float = 0.0
var _prone_blend: float = 0.0
var _last_c_tap_ms: int = -9999
var _title_t: float = 0.0
var _hand_anim_t: float = 0.0
var _hand_anim_mode: String = ""
var _hands_raised_timer: float = 0.0
var _eye_y: float = 1.413

# Tactile footstep surface tracking & Alice's very rare gentle sniffle!
var default_floor_surface: String = "wood" # "wood" or "stone"
var footstep_surface_resolver: Callable = Callable()
var _step_dist_accum: float = 1.15
var _was_on_floor: bool = true
var _air_time: float = 0.0
var _was_on_candy: bool = false
var _was_on_vial: bool = false
var _candy_shift_cd: float = 0.0
var _last_shift_yaw: float = 0.0
var _sniffle_timer: float = 95.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	_col_shape = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.28
	_col_shape.shape = _capsule
	add_child(_col_shape)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, standing_eye_y, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 74.0
	camera.near = 0.03
	camera.far = 140.0
	camera.cull_mask = 1 | 4 # Sees world/body (Layer 1) + East mirror wall (Layer 3); Layer 2 head/hair renders in Mirror!
	camera.current = true
	head.add_child(camera)

	if enable_rigged_wardrobe and ResourceLoader.exists(AliceAvatar.SCENE_PATH):
		var avatar := AliceAvatar.take_spare() as AliceAvatar
		var reused := avatar != null
		if reused:
			avatar.reset_for_reuse()
		else:
			avatar = AliceAvatar.new()
		avatar.name = "AliceAvatar"
		if reused or avatar.build():
			_alice_avatar = avatar
			add_child(avatar)
			_standing_height = AliceAvatar.STANDING_HEIGHT
			_crouching_height = AliceAvatar.CROUCH_HEIGHT
			standing_eye_y = AliceAvatar.EYE_HEIGHT
			crouch_eye_y = AliceAvatar.CROUCH_HEIGHT - 0.15
			_eye_y = standing_eye_y
			# Keep her shrunken height at 22 cm for the 24 cm mouse holes.
			_tiny_scale = 0.22 / _standing_height
			head.position.y = AliceAvatar.EYE_HEIGHT
		else:
			avatar.free()
	_capsule.height = _standing_height
	_col_shape.position.y = _standing_height * 0.5
	if _alice_avatar == null:
		_build_sculpted_pj_body()
	_build_sculpted_hands()
	_build_carried_jar_viewmodel()
	_build_golden_bar_eat_rig()
	_build_shrink_potion_hud()

	var start_outfit := initial_outfit if initial_outfit != "" else GameState.equipped_bedroom_outfit
	set_outfit(start_outfit)
	_sniffle_timer = randf_range(75.0, 155.0)
	_last_shift_yaw = rotation.y

	if not title_screen_mode and not input_locked:
		call_deferred("set_mouse_captured", true)


func _configure_visual_recursive(node: Node, layer_mask: int) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.layers = layer_mask
	for c in node.get_children():
		_configure_visual_recursive(c, layer_mask)


func _disable_shadows_recursive(node: Node) -> void:
	_configure_visual_recursive(node, 1)


func _build_sculpted_pj_body() -> void:
	"""Alice's smooth, detailed full-body cutesy anime-goth character rig!
	- Body/limbs on Layers 1|2 (visible both in first-person & in the working full-body mirror!)
	- Anime head, long dyed black hair, black eyeliner, blinking eyelids & mirror smile on Layer 2!"""
	_body_root = Node3D.new()
	_body_root.name = "PlayerBody"
	_body_root.position = Vector3(0.0, 0.0, 0.16)
	add_child(_body_root)

	# Feminine torso slot (origin at sleek V4 hip/pelvis y = 0.90)
	_torso_node = Node3D.new()
	_torso_node.position = Vector3(0.0, 0.90, 0.0)
	_body_root.add_child(_torso_node)

	_torso_mesh_slot = Node3D.new()
	_torso_mesh_slot.name = "TorsoMeshSlot"
	_torso_node.add_child(_torso_mesh_slot)

	# Alice's sleek anime-goth head + long dyed black hair + blinking eyelids + mirror smile (Layer 2!)
	_head_visual_root = Node3D.new()
	_head_visual_root.name = "AliceHeadRoot"
	_head_visual_root.position = Vector3(0.0, 0.425, 0.0)
	_torso_node.add_child(_head_visual_root)

	_head_mesh_parent = Node3D.new()
	_head_mesh_parent.name = "AliceHeadOrient"
	_head_mesh_parent.rotation.y = PI # Face forward along -Z!
	_head_visual_root.add_child(_head_mesh_parent)

	var head_m := AssetHelper.instantiate_glb("res://assets/models/player/alice_head.glb", Vector3.ONE)
	_configure_visual_recursive(head_m, 2)
	_head_mesh_parent.add_child(head_m)

	var hair_m := AssetHelper.instantiate_glb("res://assets/models/player/alice_hair.glb", Vector3.ONE)
	_configure_visual_recursive(hair_m, 2)
	_head_mesh_parent.add_child(hair_m)

	_eyelid_l = Node3D.new()
	_eyelid_l.name = "EyelidL"
	_eyelid_l.position = Vector3(-0.0295, 0.1295, 0.0715)
	_eyelid_l.scale = Vector3(1.0, 0.02, 1.0)
	_eyelid_l.visible = false
	var lid_l := AssetHelper.instantiate_glb("res://assets/models/player/alice_eyelid_l.glb", Vector3.ONE)
	_configure_visual_recursive(lid_l, 2)
	_eyelid_l.add_child(lid_l)
	_head_mesh_parent.add_child(_eyelid_l)

	_eyelid_r = Node3D.new()
	_eyelid_r.name = "EyelidR"
	_eyelid_r.position = Vector3(0.0295, 0.1295, 0.0715)
	_eyelid_r.scale = Vector3(1.0, 0.02, 1.0)
	_eyelid_r.visible = false
	var lid_r := AssetHelper.instantiate_glb("res://assets/models/player/alice_eyelid_r.glb", Vector3.ONE)
	_configure_visual_recursive(lid_r, 2)
	_eyelid_r.add_child(lid_r)
	_head_mesh_parent.add_child(_eyelid_r)

	_mouth_neutral = Node3D.new()
	_mouth_neutral.name = "MouthNeutral"
	_mouth_neutral.position = Vector3(0.0, 0.079, 0.0685)
	var mn := AssetHelper.instantiate_glb("res://assets/models/player/alice_mouth_neutral.glb", Vector3.ONE)
	_configure_visual_recursive(mn, 2)
	_mouth_neutral.add_child(mn)
	_head_mesh_parent.add_child(_mouth_neutral)

	_mouth_smile = Node3D.new()
	_mouth_smile.name = "MouthSmile"
	_mouth_smile.position = Vector3(0.0, 0.079, 0.0685)
	_mouth_smile.visible = false
	var ms := AssetHelper.instantiate_glb("res://assets/models/player/alice_mouth_smile.glb", Vector3.ONE)
	_configure_visual_recursive(ms, 2)
	_mouth_smile.add_child(ms)
	_head_mesh_parent.add_child(_mouth_smile)

	_head_accessory_slot = Node3D.new()
	_head_accessory_slot.name = "HeadAccessorySlot"
	_head_accessory_slot.position = Vector3.ZERO
	_head_mesh_parent.add_child(_head_accessory_slot)

	# Delicate narrow feminine shoulders w/ relaxed hanging arms outside hips!
	_shoulder_l = Node3D.new()
	_shoulder_l.name = "ShoulderL"
	_shoulder_l.position = Vector3(-0.122, 0.372, 0.004)
	_torso_node.add_child(_shoulder_l)

	_shoulder_r = Node3D.new()
	_shoulder_r.name = "ShoulderR"
	_shoulder_r.position = Vector3(0.122, 0.372, 0.004)
	_torso_node.add_child(_shoulder_r)

	# LEFT LEG (long graceful anime proportions: hip y=0.90, knee y=0.515, ground y=0.0!)
	_hip_l = Node3D.new()
	_hip_l.name = "HipL"
	_hip_l.position = Vector3(-0.068, 0.90, 0.0)
	_body_root.add_child(_hip_l)

	_knee_l = Node3D.new()
	_knee_l.name = "KneeL"
	_knee_l.position = Vector3(0.0, -0.385, 0.0)
	_hip_l.add_child(_knee_l)

	# RIGHT LEG
	_hip_r = Node3D.new()
	_hip_r.name = "HipR"
	_hip_r.position = Vector3(0.068, 0.90, 0.0)
	_body_root.add_child(_hip_r)

	_knee_r = Node3D.new()
	_knee_r.name = "KneeR"
	_knee_r.position = Vector3(0.0, -0.385, 0.0)
	_hip_r.add_child(_knee_r)


func _clear_slot_children(slot: Node3D, preserve: Array = []) -> void:
	for c in slot.get_children():
		if not preserve.has(c):
			c.queue_free()


func set_outfit(outfit_id: String) -> void:
	"""Change Alice's outfit on the live rig and her first-person sorting hands."""
	if not GameState.OUTFIT_DEFS.has(outfit_id):
		outfit_id = "pajamas"
	current_outfit = outfit_id
	_style_sorting_sleeves(outfit_id)
	if _alice_avatar != null:
		_alice_avatar.equip(outfit_id)
		return
	# Use the original segmented meshes if the wardrobe is disabled or unavailable.
	var base := "res://assets/models/player/outfits/%s" % outfit_id

	_clear_slot_children(_torso_mesh_slot)
	var t_m := AssetHelper.instantiate_glb("%s/torso.glb" % base, Vector3.ONE)
	t_m.rotation.y = PI
	_configure_visual_recursive(t_m, 3)
	_torso_mesh_slot.add_child(t_m)

	_clear_slot_children(_shoulder_l)
	var al_m := AssetHelper.instantiate_glb("%s/arm_r.glb" % base, Vector3.ONE)
	al_m.rotation.y = PI
	_configure_visual_recursive(al_m, 3)
	_shoulder_l.add_child(al_m)

	_clear_slot_children(_shoulder_r)
	var ar_m := AssetHelper.instantiate_glb("%s/arm_l.glb" % base, Vector3.ONE)
	ar_m.rotation.y = PI
	_configure_visual_recursive(ar_m, 3)
	_shoulder_r.add_child(ar_m)

	_clear_slot_children(_hip_l, [_knee_l])
	var tl_m := AssetHelper.instantiate_glb("%s/thigh.glb" % base, Vector3.ONE)
	tl_m.rotation.y = PI
	_configure_visual_recursive(tl_m, 3)
	_hip_l.add_child(tl_m)

	_clear_slot_children(_knee_l)
	var sl_m := AssetHelper.instantiate_glb("%s/shin_foot_r.glb" % base, Vector3.ONE)
	sl_m.rotation.y = PI
	_configure_visual_recursive(sl_m, 3)
	_knee_l.add_child(sl_m)

	_clear_slot_children(_hip_r, [_knee_r])
	var tr_m := AssetHelper.instantiate_glb("%s/thigh.glb" % base, Vector3.ONE)
	tr_m.rotation.y = PI
	_configure_visual_recursive(tr_m, 3)
	_hip_r.add_child(tr_m)

	_clear_slot_children(_knee_r)
	var sr_m := AssetHelper.instantiate_glb("%s/shin_foot_l.glb" % base, Vector3.ONE)
	sr_m.rotation.y = PI
	_configure_visual_recursive(sr_m, 3)
	_knee_r.add_child(sr_m)

	_clear_slot_children(_head_accessory_slot)
	var acc_path := "%s/head_accessory.glb" % base
	if ResourceLoader.exists(acc_path):
		var acc := AssetHelper.instantiate_glb(acc_path, Vector3.ONE)
		_configure_visual_recursive(acc, 2) # Layer 2 so witch hat/horns show cleanly in the mirror!
		_head_accessory_slot.add_child(acc)


func set_looking_in_mirror(looking: bool, mirror_eye_target: Vector3 = Vector3.ZERO) -> void:
	_looking_in_mirror = looking
	_mirror_eye_world_target = mirror_eye_target if looking else Vector3.ZERO


func set_posture(mode: String) -> void:
	posture_mode = mode
	if mode == "bed_lay":
		_pitch = deg_to_rad(52.0)
		head.rotation.x = _pitch
	elif mode == "tummy_puzzle":
		_pitch = deg_to_rad(-58.0)
		head.rotation.x = _pitch
	elif mode == "normal":
		_pitch = clampf(_pitch, deg_to_rad(-80.0), deg_to_rad(82.0))
		head.rotation.x = _pitch


# The sorting hands are camera attachments, separate from Alice's skinned arms.
const SORTING_COLORS := {
	"casual_goth": [Color("211b29"), Color("be1539")],
	"halloween": [Color("100d18"), Color("f41e83")],
	"potion_witch": [Color("391853"), Color("ffbd5b")],
}


func _style_sorting_sleeves(outfit_id: String) -> void:
	var colors: Array = SORTING_COLORS.get(outfit_id, [])
	var sleeveless := outfit_id in AliceAvatar.SLEEVELESS_OUTFITS
	for part in _hands_root.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		if mesh.name == &"Bare_Wrist":
			# The wrist starts at the palm and extends 10.5 cm along +Z. Cover the full 34 cm forearm.
			mesh.scale.z = 0.34 / 0.105 if sleeveless else 1.0
			continue
		var index := ["PJ_Sleeve", "Sleeve_Cuff"].find(String(mesh.name))
		if index < 0:
			continue
		mesh.visible = not sleeveless
		if colors.is_empty():
			mesh.material_override = null
		else:
			var cloth := StandardMaterial3D.new()
			cloth.albedo_color = colors[index]
			cloth.roughness = 0.78
			mesh.material_override = cloth


## Hand the rigged avatar on to the next room's player (see AliceAvatar.stash).
func release_avatar() -> void:
	if _alice_avatar != null:
		AliceAvatar.stash(_alice_avatar)
		_alice_avatar = null


func _build_sculpted_hands() -> void:
	"""Smooth, rounded sculpted Blender forearms in rolled PJ sleeves + anatomical hands w/ black nails!"""
	_hands_root = Node3D.new()
	_hands_root.name = "FirstPersonHands"
	_hands_root.visible = show_bucket
	camera.add_child(_hands_root)

	_hand_r = Node3D.new()
	_hand_r.name = "RightHand"
	_hand_r.position = Vector3(0.24, -0.24, -0.38)
	var hr_mesh := AssetHelper.instantiate_glb("res://assets/models/player/player_hand_r.glb", Vector3.ONE)
	_disable_shadows_recursive(hr_mesh)
	_hand_r.add_child(hr_mesh)
	_hands_root.add_child(_hand_r)

	_hand_l = Node3D.new()
	_hand_l.name = "LeftHand"
	_hand_l.position = Vector3(-0.26, -0.30, -0.42)
	var hl_mesh := AssetHelper.instantiate_glb("res://assets/models/player/player_hand_l.glb", Vector3.ONE)
	_disable_shadows_recursive(hl_mesh)
	_hand_l.add_child(hl_mesh)
	_hands_root.add_child(_hand_l)

	# Visual cluster of currently held candies resting snugly inside Alice's open cupped palm!
	_held_candy_root = Node3D.new()
	_held_candy_root.name = "HeldCandyCluster"
	_held_candy_root.position = Vector3(-0.004, -0.015, -0.068)
	_held_candy_root.rotation.z = PI
	_hand_r.add_child(_held_candy_root)


func _build_carried_jar_viewmodel() -> void:
	_carried_jar_pivot = Node3D.new()
	_carried_jar_pivot.name = "CarriedJarPivot"
	_carried_jar_pivot.position = Vector3(0.24, -0.32, -0.58)
	_carried_jar_pivot.scale = Vector3(0.62, 0.62, 0.62)
	_carried_jar_pivot.visible = false
	camera.add_child(_carried_jar_pivot)

	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.85, 0.95, 1.0, 0.28)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	var jglass := Hallows.glass(gmat)
	_carried_jar_pivot.add_child(jglass)

	_carried_jar_fill = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.175
	cyl.bottom_radius = 0.175
	cyl.height = 0.44
	_carried_jar_fill.mesh = cyl
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.52, 0.18)
	_carried_jar_fill.material_override = fmat
	_carried_jar_fill.position = Vector3(0.0, 0.25, 0.0)
	_carried_jar_pivot.add_child(_carried_jar_fill)

	_carried_jar_lid = Hallows.piece("lid")
	_carried_jar_lid.position = Vector3(0.0, 0.54, 0.0)
	_carried_jar_pivot.add_child(_carried_jar_lid)

	# Matching cream paper sticker label on the carried jar facing back toward you!
	_carried_jar_label = Node3D.new()
	_carried_jar_label.name = "CarriedJarPaperLabel"
	_carried_jar_label.position = Vector3(0.0, 0.27, 0.212)
	_carried_jar_label.visible = false
	_carried_jar_pivot.add_child(_carried_jar_label)

	_carried_jar_label_border = MeshInstance3D.new()
	var bq := BoxMesh.new()
	bq.size = Vector3(0.20, 0.165, 0.004)
	_carried_jar_label_border.mesh = bq
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.84, 0.62, 0.46)
	bm.roughness = 0.88
	_carried_jar_label_border.material_override = bm
	_carried_jar_label_border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carried_jar_label.add_child(_carried_jar_label_border)

	var pm := MeshInstance3D.new()
	var pq := BoxMesh.new()
	pq.size = Vector3(0.182, 0.146, 0.005)
	pm.mesh = pq
	pm.position = Vector3(0.0, 0.0, 0.0015)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.99, 0.96, 0.89)
	pmat.roughness = 0.92
	pm.material_override = pmat
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carried_jar_label.add_child(pm)

	_carried_jar_label_icon = Sprite3D.new()
	_carried_jar_label_icon.pixel_size = 0.0034
	_carried_jar_label_icon.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_carried_jar_label_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_carried_jar_label_icon.position = Vector3(0.0, 0.0, 0.006)
	_carried_jar_label_icon.shaded = false
	_carried_jar_label.add_child(_carried_jar_label_icon)


func _build_golden_bar_eat_rig() -> void:
	_eat_pivot = Node3D.new()
	_eat_pivot.name = "GoldenBarEatPivot"
	_eat_pivot.position = Vector3(0.0, -0.35, -0.45)
	_eat_pivot.visible = false
	camera.add_child(_eat_pivot)

	_eat_bar_node = AssetHelper.instantiate_glb(CandyCatalog.get_model_path(CandyCatalog.GOLDEN_ID), Vector3(1.15, 1.15, 1.15))
	_eat_bar_node.rotation_degrees = Vector3(18.0, -28.0, 14.0)
	_eat_pivot.add_child(_eat_bar_node)

	_eat_crumbs = CPUParticles3D.new()
	_eat_crumbs.emitting = false
	_eat_crumbs.one_shot = false
	_eat_crumbs.amount = 24
	_eat_crumbs.lifetime = 0.55
	_eat_crumbs.direction = Vector3(0.0, -0.4, -0.4)
	_eat_crumbs.spread = 55.0
	_eat_crumbs.initial_velocity_min = 0.4
	_eat_crumbs.initial_velocity_max = 1.1
	_eat_crumbs.gravity = Vector3(0.0, -4.5, 0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, 0.012)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.92, 0.68, 0.18)
	bm.material = bmat
	_eat_crumbs.mesh = bm
	_eat_pivot.add_child(_eat_crumbs)


func set_title_screen_mode(active: bool) -> void:
	title_screen_mode = active
	input_locked = active
	if active:
		set_mouse_captured(false)
	else:
		_pitch = 0.0
		if head:
			head.rotation = Vector3.ZERO
		set_mouse_captured(true)


func play_eat_golden_bar() -> void:
	_eat_timer = 0.0
	_eat_sigh_played = false
	if _eat_pivot:
		_eat_pivot.visible = true
		_eat_bar_node.scale = Vector3(1.15, 1.15, 1.15)
		_eat_crumbs.emitting = true
	SoundManager.play_sfx("candy_eat_crunch", randf_range(0.97, 1.04), -1.0)


func is_eating_golden_bar() -> bool:
	return _eat_timer >= 0.0


func update_held_candy_visual(type_idx: int, count: int, is_scooped: bool = false, bucket_by_type: Dictionary = {}) -> void:
	# Build deterministic signature so the 3D mix in your hand updates whenever types or counts change!
	var keys: Array[int] = []
	var remaining: Dictionary = {}
	for k in bucket_by_type:
		# Bookshop genres hold counts, while candy buckets contain individual items.
		var bucket = bucket_by_type[k]
		var amount: int = bucket if bucket is int else bucket.size()
		if amount > 0:
			keys.append(int(k))
			remaining[int(k)] = amount
	keys.sort()

	var sig := "%d|%d|%d|" % [type_idx, count, 1 if is_scooped else 0]
	for k in keys:
		sig += "%d:%d," % [k, remaining[k]]

	if sig == _held_visual_sig:
		return
	_held_visual_sig = sig
	_held_candy_type = type_idx
	_held_candy_count = count
	_held_is_scooped = is_scooped

	if not _held_candy_root:
		return
	for c in _held_candy_root.get_children():
		c.queue_free()

	if count <= 0 or (type_idx < 0 and keys.is_empty()):
		return

	# Round-robin sample up to 10 real 3D candy models across all held types so mixed hands look colorful!
	var vis_types: Array[int] = []
	var vis_n := mini(count, 10)
	if keys.is_empty():
		for _i in range(vis_n):
			vis_types.append(type_idx)
	else:
		while vis_types.size() < vis_n:
			var added_any := false
			for k in keys:
				if int(remaining[k]) > 0:
					vis_types.append(k)
					remaining[k] = int(remaining[k]) - 1
					added_any = true
					if vis_types.size() >= vis_n:
						break
			if not added_any:
				break

	for i in range(vis_types.size()):
		var cnode: Node3D
		if held_visual_factory.is_valid():
			cnode = held_visual_factory.call(vis_types[i])
		else:
			var info := CandyCatalog.get_by_index(vis_types[i])
			var mpath := CandyCatalog.get_model_path(info["id"])
			cnode = AssetHelper.instantiate_glb(mpath, Vector3(0.75, 0.75, 0.75))
		_disable_shadows_recursive(cnode)
		if vis_types.size() == 1:
			cnode.position = Vector3(0.0, 0.015, 0.0)
			cnode.rotation_degrees = Vector3(14.0, 24.0, -8.0)
		else:
			var ang := float(i) * 2.399
			var r := 0.028 + float(i % 3) * 0.018
			cnode.position = Vector3(cos(ang) * r, 0.01 + float(i / 4) * 0.025, sin(ang) * r)
			cnode.rotation = Vector3(0.25 * i, ang, -0.2 * i)
		_held_candy_root.add_child(cnode)


func pulse_hand(mode: String = "pinch") -> void:
	_hand_anim_mode = mode
	_hand_anim_t = 1.0
	_hands_raised_timer = 1.8


func pulse_bucket(amount: float = 1.0) -> void:
	pulse_hand("scoop" if amount >= 0.75 else "pinch")


func update_bucket_visual(_fill_ratio: float, _accent_color: Color) -> void:
	pass


func set_carried_jar_visual(carrying: bool, candy_color: Color = Color.WHITE, fill_ratio: float = 1.0, has_lid: bool = true, type_idx: int = -1) -> void:
	if _carried_jar_pivot:
		_carried_jar_pivot.visible = carrying
		if carrying:
			if _carried_jar_fill:
				var clamped_r := clampf(fill_ratio, 0.0, 1.0)
				_carried_jar_fill.visible = clamped_r > 0.0001
				if clamped_r > 0.0001:
					var vis_h := maxf(0.06, clamped_r)
					_carried_jar_fill.scale = Vector3(1.0, vis_h, 1.0)
					_carried_jar_fill.position = Vector3(0.0, 0.04 + 0.22 * vis_h, 0.0)
					var m := _carried_jar_fill.material_override as StandardMaterial3D
					if m:
						m.albedo_color = candy_color
			if _carried_jar_lid:
				_carried_jar_lid.visible = has_lid
			if _carried_jar_label:
				if type_idx >= 0:
					var info := CandyCatalog.get_by_index(type_idx)
					var ipath := CandyCatalog.get_icon_path(info.get("id", ""))
					if _carried_jar_label_icon and ResourceLoader.exists(ipath):
						_carried_jar_label_icon.texture = load(ipath)
					if _carried_jar_label_border and _carried_jar_label_border.material_override is StandardMaterial3D:
						(_carried_jar_label_border.material_override as StandardMaterial3D).albedo_color = candy_color.lerp(Color(0.72, 0.52, 0.44), 0.35)
					_carried_jar_label.visible = true
				else:
					_carried_jar_label.visible = false
	if _hands_root:
		_hands_root.visible = show_bucket and not carrying and (_held_candy_count > 0 or _hands_raised_timer > 0.0)


func set_mouse_captured(captured: bool) -> void:
	if captured and not input_locked and not title_screen_mode:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and not input_locked and not title_screen_mode:
		call_deferred("set_mouse_captured", true)


func _input(event: InputEvent) -> void:
	if input_locked or title_screen_mode:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return

	# During 3D object inspection, pause first-person camera look cleanly without fighting mouse mode!
	if inspect_lock:
		return

	if event is InputEventKey and not (event as InputEventKey).echo and (event as InputEventKey).pressed:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_1 and posture_mode == "normal" and GameState.shrink_potion_unlocked:
			toggle_shrink_potion()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_C and posture_mode == "normal" and not is_underwater:
			var now := Time.get_ticks_msec()
			if is_prone:
				if _has_headroom(_crouching_height * _shrink_scale):
					is_prone = false
					SoundManager.play_sfx("step_rug", 1.05, -10.0)
				_last_c_tap_ms = -9999
			else:
				if (now - _last_c_tap_ms) <= 340:
					is_prone = true
					_last_c_tap_ms = -9999
					SoundManager.play_sfx("step_rug", 0.78, -9.0)
				else:
					_last_c_tap_ms = now
		elif kc == KEY_SPACE and is_prone and posture_mode == "normal" and not is_underwater:
			if _has_headroom(_standing_height * _shrink_scale):
				is_prone = false
				SoundManager.play_sfx("step_rug", 1.05, -10.0)

	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := GameState.mouse_sensitivity
		rotate_y(-mm.relative.x * sens)
		_pitch = clampf(_pitch - mm.relative.y * sens, deg_to_rad(-80.0), deg_to_rad(82.0))
		head.rotation.x = _pitch


func _build_shrink_potion_hud() -> void:
	_shrink_hud_layer = CanvasLayer.new()
	_shrink_hud_layer.layer = 12
	add_child(_shrink_hud_layer)
	var wrap := Control.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shrink_hud_layer.add_child(wrap)

	_shrink_hud_panel = PanelContainer.new()
	_shrink_hud_panel.anchor_left = 0.0
	_shrink_hud_panel.anchor_top = 1.0
	_shrink_hud_panel.anchor_bottom = 1.0
	_shrink_hud_panel.offset_left = 14
	_shrink_hud_panel.offset_top = -54
	_shrink_hud_panel.offset_bottom = -14
	_shrink_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	const Ribbon = preload("res://scripts/ui/RibbonHUD.gd")
	_shrink_hud_panel.add_theme_stylebox_override("panel", Ribbon.panel_style(Color("d7aeff"),12,6))
	wrap.add_child(_shrink_hud_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shrink_hud_panel.add_child(hb)

	if ResourceLoader.exists("res://assets/textures/ui/icon_shrink_potion.png"):
		var ico := TextureRect.new()
		ico.texture = load("res://assets/textures/ui/icon_shrink_potion.png")
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)

	_shrink_hud_lbl = Label.new()
	_shrink_hud_lbl.text = "[1] Shrink Elixir"
	_shrink_hud_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CuteUI.apply_display_font(_shrink_hud_lbl, 12, Color(0.95, 0.85, 1.0))
	hb.add_child(_shrink_hud_lbl)

	_shrink_hud_panel.visible = GameState.shrink_potion_unlocked and not title_screen_mode
	GameState.shrink_potion_unlocked_changed.connect(func(u: bool):
		if _shrink_hud_panel:
			_shrink_hud_panel.visible = u and not title_screen_mode
	)


func _get_shrunk_target_scale() -> float:
	# Always shrinks Alice to ~0.20m eye height so mouse holes & under-beds fit regardless of base model height!
	return clampf(0.198 / maxf(1.0, standing_eye_y), 0.08, 0.18)


func grow_giant() -> bool:
	"""Eat Me: tiny -> normal, normal -> giant (forced to crawl under a low ceiling)."""
	if is_giant:
		return false
	if is_shrunk:
		toggle_shrink_potion()
		return true
	is_giant = true
	is_prone = true
	SoundManager.play_sfx("giant_grow", 1.0, -2.0)
	_tween_body_scale(GIANT_SCALE)
	if _shrink_hud_lbl:
		_shrink_hud_lbl.text = "[1] Shrink Back to Size"
	return true


func return_to_normal_size() -> bool:
	"""Drink Me / the shrink elixir while giant: back to Alice-sized."""
	if not is_giant:
		return false
	is_giant = false
	SoundManager.play_sfx("shrink_sip", 1.05, -4.0)
	SoundManager.play_sfx("shrink_down", 1.15, -4.0)
	_tween_body_scale(1.0)
	if _shrink_hud_lbl:
		_shrink_hud_lbl.text = "[1] Shrink Elixir"
	return true


func _tween_body_scale(target_s: float) -> void:
	if _shrink_tween != null and _shrink_tween.is_valid():
		_shrink_tween.kill()
	_shrink_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shrink_tween.tween_method(func(v: float):
		_shrink_scale = v
		scale = Vector3.ONE * v
		if camera:
			camera.near = lerpf(0.006, 0.03, clampf(inverse_lerp(_tiny_scale, 1.0, v), 0.0, 1.0))
	, _shrink_scale, target_s, 0.7 if target_s > 1.0 else 0.52)


func toggle_shrink_potion() -> void:
	"""Sips Alice's permanent Shrinking Elixir to smoothly change between mouse-hole size and full height."""
	if is_giant:
		return_to_normal_size()
		return
	if is_shrunk:
		if not _has_headroom(_standing_height):
			SoundManager.play_sfx("door_knock", 0.92, -7.0)
			if _shrink_hud_lbl:
				_shrink_hud_lbl.text = "[1] Not enough headroom to grow!"
				_shrink_msg_timer = 2.0
			return
		is_shrunk = false
		SoundManager.play_sfx("shrink_sip", 1.05, -4.0)
		SoundManager.play_sfx("grow_up", 1.0, -3.0)
	else:
		is_prone = false
		is_shrunk = true
		SoundManager.play_sfx("shrink_sip", 0.96, -4.0)
		SoundManager.play_sfx("shrink_down", 1.0, -3.0)

	var target_s := _tiny_scale if is_shrunk else 1.0
	if _shrink_tween != null and _shrink_tween.is_valid():
		_shrink_tween.kill()
	_shrink_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shrink_tween.tween_method(func(v: float):
		_shrink_scale = v
		scale = Vector3.ONE * v
		if camera:
			camera.near = lerpf(0.006, 0.03, clampf(inverse_lerp(_tiny_scale, 1.0, v), 0.0, 1.0))
	, _shrink_scale, target_s, 0.52)
	if _shrink_hud_lbl:
		_shrink_hud_lbl.text = "[1] Grow Back" if is_shrunk else ("[1] Shrink Back to Size" if is_giant else "[1] Shrink Elixir")


func _has_headroom(needed_height: float) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var r := 0.14 if not is_shrunk else 0.04
	for off: Vector3 in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		var from_p: Vector3 = global_position + off + Vector3(0.0, 0.08, 0.0)
		var to_p: Vector3 = global_position + off + Vector3(0.0, needed_height, 0.0)
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
		q.exclude = [get_rid()]
		if not space.intersect_ray(q).is_empty():
			return false
	return true


const OVERHEAD_MARGIN := 0.10 # keeps the near plane clear of furniture whose mesh sits a little below its collider


func _overhead_clearance(local_eye: Vector3) -> float:
	"""Highest world Y the first-person eye may reach at (and just ahead of) the eye position."""
	var space := get_world_3d().direct_space_state
	var eye := global_transform * local_eye
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() * 0.22
	var limit := INF
	for off in [Vector3.ZERO, fwd]:
		var from := Vector3(eye.x + off.x, global_position.y + 0.06, eye.z + off.z)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 0.9)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			limit = minf(limit, (hit["position"] as Vector3).y - OVERHEAD_MARGIN)
	return maxf(limit, global_position.y + 0.14)


func _pull_back_from_walls(local_eye: Vector3) -> Vector3:
	"""The prone eye sits ahead of the capsule; slide it back if a wall / headboard is in the way."""
	var space := get_world_3d().direct_space_state
	var from := global_transform * Vector3(0.0, local_eye.y, 0.0)
	var to := global_transform * Vector3(local_eye.x, local_eye.y, local_eye.z - OVERHEAD_MARGIN)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return local_eye
	var back := (global_transform.affine_inverse() * (hit["position"] as Vector3)).z + OVERHEAD_MARGIN
	return Vector3(local_eye.x, local_eye.y, minf(back, 0.0) if back > local_eye.z else local_eye.z)


func _ladder_grips() -> Dictionary:
	"""World-space hand & foot targets on the ladder for the climbing pose: diagonal pairs
	(left hand + right foot, then right hand + left foot) reach up in turn."""
	var fwd := Vector3(ladder_forward.x, 0.0, ladder_forward.z).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var plane := ladder_anchor
	var feet := global_position.y
	var on_plane := Vector3(plane.x, 0.0, plane.z)
	var s := sin(_climb_phase)
	var hand_y := feet + 1.40
	var top := ladder_top_y + 0.55
	return {
		"hand_l": on_plane - fwd * 0.04 - right * 0.27 + Vector3.UP * minf(top, hand_y + 0.16 * s),
		"hand_r": on_plane - fwd * 0.04 + right * 0.27 + Vector3.UP * minf(top, hand_y - 0.16 * s),
		"foot_l": on_plane - fwd * 0.13 - right * 0.13 + Vector3.UP * (feet + 0.14 + 0.26 * maxf(0.0, -s)),
		"foot_r": on_plane - fwd * 0.13 + right * 0.13 + Vector3.UP * (feet + 0.14 + 0.26 * maxf(0.0, s)),
	}


func _physics_process(delta: float) -> void:
	if _shrink_hud_panel:
		_shrink_hud_panel.visible = GameState.shrink_potion_unlocked and not title_screen_mode
	if _shrink_msg_timer > 0.0:
		_shrink_msg_timer -= delta
		if _shrink_msg_timer <= 0.0 and _shrink_hud_lbl:
			_shrink_hud_lbl.text = "[1] Grow Back" if is_shrunk else ("[1] Shrink Back to Size" if is_giant else "[1] Shrink Elixir")

	if title_screen_mode:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_title_t += delta

	_life_t += delta
	# Lively anime breathing, occasional blinking & warm mirror smile!
	if _eyelid_l and _eyelid_r:
		if _blink_phase >= 0.0:
			_blink_phase += delta * 6.5
			if _blink_phase >= 1.0:
				_blink_phase = -1.0
				_eyelid_l.visible = false
				_eyelid_r.visible = false
				_eyelid_l.scale.y = 0.02
				_eyelid_r.scale.y = 0.02
				_blink_timer = randf_range(2.4, 5.4)
			else:
				var cl := sin(_blink_phase * PI)
				_eyelid_l.visible = cl > 0.08
				_eyelid_r.visible = cl > 0.08
				_eyelid_l.scale.y = lerpf(0.05, 1.04, cl)
				_eyelid_r.scale.y = lerpf(0.05, 1.04, cl)
		else:
			_eyelid_l.visible = false
			_eyelid_r.visible = false
			_blink_timer -= delta
			if _blink_timer <= 0.0:
				_blink_phase = 0.0
	if _mouth_smile and _mouth_neutral:
		var show_smile := _looking_in_mirror or title_screen_mode
		_mouth_smile.visible = show_smile
		_mouth_neutral.visible = not show_smile
	if _head_visual_root:
		var target_tilt := sin(_life_t * 1.1) * 0.055 if _looking_in_mirror else sin(_life_t * 0.65) * 0.028
		var target_pitch := -0.14 if posture_mode == "bed_sit" else _pitch * 0.62
		var target_yaw := sin(_life_t * 0.42) * 0.07 if title_screen_mode else 0.0
		_head_visual_root.rotation.x = lerpf(_head_visual_root.rotation.x, target_pitch, clampf(delta * 10.0, 0.0, 1.0))
		_head_visual_root.rotation.y = lerpf(_head_visual_root.rotation.y, target_yaw, clampf(delta * 5.0, 0.0, 1.0))
		_head_visual_root.rotation.z = lerpf(_head_visual_root.rotation.z, target_tilt, clampf(delta * 6.0, 0.0, 1.0))
	if _torso_mesh_slot:
		var br := 1.0 + sin(_life_t * 2.1) * 0.012
		_torso_mesh_slot.scale = Vector3(1.0, br, br)

	if input_locked and not inspect_lock and Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	var seated_static := (posture_mode == "bed_sit" or posture_mode == "bed_lay" or posture_mode == "tummy_puzzle")
	var scooting_chair := (posture_mode == "chair_scoot")
	if seated_static or scooting_chair or is_underwater or is_on_ladder:
		is_prone = false

	var size_blend := clampf(inverse_lerp(_tiny_scale, 1.0, _shrink_scale), 0.0, 1.0)
	var scale_move_mult := lerpf(0.28, 1.0, size_blend)

	if is_on_ladder and not seated_static:
		# Hand-over-hand ladder climbing: held against the rails, moving in rung-by-rung pulls.
		var fwd := Vector3(ladder_forward.x, 0.0, ladder_forward.z).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		if not _was_climbing:
			_climb_turn_t = 0.35
			_climb_rung = -1
		var climb_v := Vector3.ZERO
		if not input_locked and not inspect_lock:
			var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			var up_in := -iv.y
			if Input.is_action_pressed("jump"):
				up_in = 1.0
			elif Input.is_action_pressed("crouch"):
				up_in = -1.0
			var spd := (2.75 if Input.is_action_pressed("sprint") else 2.05) * scale_move_mult
			_climb_phase += up_in * spd * delta / maxf(0.1, ladder_rung) * PI
			var surge := 0.45 + 1.1 * pow(sin(_climb_phase), 2.0) # pull, reach, pull...
			var feet := global_position.y
			var rel := global_position - ladder_anchor
			rel.y = 0.0
			var side_off := rel.dot(right)
			var depth := -rel.dot(fwd)
			climb_v.y = up_in * spd * surge
			if feet > ladder_top_y - 0.45 and up_in > 0.0:
				# Over the top: step forward onto the deck / over the rim.
				climb_v = fwd * 2.3 + Vector3.UP * maxf(1.4, climb_v.y)
			else:
				var want_depth := LADDER_STAND_OFF
				climb_v += fwd * clampf((depth - want_depth) * 9.0, -2.0, 2.0)
				climb_v += right * (clampf(-side_off * 7.0, -1.5, 1.5) + iv.x * 1.8 * scale_move_mult)
				if is_on_floor() and up_in < 0.0:
					climb_v = -fwd * 1.6
			var rung_i := int(floor((feet - ladder_bottom_y) / maxf(0.1, ladder_rung)))
			if _climb_rung >= 0 and rung_i != _climb_rung and absf(up_in) > 0.1:
				SoundManager.play_sfx("ladder_rung_%d" % (absi(rung_i) % 3), randf_range(0.92, 1.1), -11.0)
			_climb_rung = rung_i
		velocity = velocity.lerp(climb_v, clampf(delta * 14.0, 0.0, 1.0))
		# Turn to face the ladder as she grabs it.
		if _climb_turn_t > 0.0:
			_climb_turn_t -= delta
			rotation.y = lerp_angle(rotation.y, atan2(-fwd.x, -fwd.z), clampf(delta * 9.0, 0.0, 1.0))
	elif is_underwater and not seated_static:
		# Cozy 3D underwater swimming with gentle buoyancy!
		var swim_v := Vector3.ZERO
		if not input_locked and not inspect_lock:
			var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			var cam_fwd := -camera.global_transform.basis.z
			var cam_right := camera.global_transform.basis.x
			swim_v = (cam_fwd * (-iv.y) + cam_right * iv.x)
			if Input.is_action_pressed("jump"):
				swim_v.y += 1.0
			if Input.is_action_pressed("crouch"):
				swim_v.y -= 1.0
			if swim_v.length_squared() > 0.001:
				swim_v = swim_v.normalized()
			var sw_spd := 4.15 * swim_speed_mult * scale_move_mult
			if Input.is_action_pressed("sprint"):
				sw_spd *= 1.38
			velocity = velocity.lerp(swim_v * sw_spd, clampf(delta * 6.5, 0.0, 1.0))
			if swim_v.length_squared() < 0.01:
				velocity.y = lerpf(velocity.y, -0.14, clampf(delta * 2.5, 0.0, 1.0))
			elif is_on_floor():
				# push off the sand when she starts swimming, so she never drags along the floor
				# (and can't wedge herself on the edge of the reef shelf)
				velocity.y = maxf(velocity.y, 0.45)
		else:
			velocity = velocity.lerp(Vector3.ZERO, clampf(delta * 5.0, 0.0, 1.0))
	elif not seated_static:
		if not is_on_floor():
			velocity.y -= gravity * scale_move_mult * delta
	else:
		velocity = Vector3.ZERO

	var move_dir := Vector3.ZERO
	var is_crouching := false

	if not is_underwater and not is_on_ladder and not input_locked and not inspect_lock and not seated_static:
		if not scooting_chair and not is_prone and Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity * lerpf(0.42, 1.0, size_blend)
		is_crouching = (not scooting_chair) and (not is_prone) and Input.is_action_pressed("crouch")
		if not is_crouching and not scooting_chair and not is_prone and (_crouch_blend > 0.5 or _prone_blend > 0.05):
			is_crouching = not _has_headroom(_standing_height * _shrink_scale)

		var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		move_dir = (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

		var speed := (3.1 if scooting_chair else base_walk_speed * GameState.get_walk_speed_mult()) * scale_move_mult
		if is_prone:
			speed = 1.42 * scale_move_mult * (1.75 if is_giant else 1.0)
		elif not scooting_chair and Input.is_action_pressed("sprint") and not is_crouching:
			speed *= sprint_multiplier
		elif is_crouching:
			speed *= 0.58

		var accel_rate := 5.5 if scooting_chair else (9.5 if is_prone else 14.0)
		velocity.x = lerpf(velocity.x, move_dir.x * speed, clampf(delta * accel_rate, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, move_dir.z * speed, clampf(delta * accel_rate, 0.0, 1.0))
		if air_push_t > 0.0:
			air_push_t -= delta
			if is_on_floor() and velocity.y <= 0.0:
				air_push_t = 0.0
			else:
				var along := Vector3(velocity.x, 0.0, velocity.z).dot(air_push.normalized())
				if along < air_push.length():
					var add := air_push.normalized() * (air_push.length() - along)
					velocity.x += add.x
					velocity.z += add.z
	elif not is_underwater and not is_on_ladder:
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))

	# Smoothly adapt capsule collider height & radius so Alice fits under beds & desks while prone!
	_crouch_blend = lerpf(_crouch_blend, 1.0 if is_crouching else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_prone_blend = lerpf(_prone_blend, 1.0 if is_prone else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	if _capsule and _col_shape:
		var target_h := lerpf(lerpf(_standing_height, _crouching_height, _crouch_blend), 0.32, _prone_blend)
		var target_r := lerpf(0.28, 0.15, _prone_blend)
		_capsule.radius = target_r
		_capsule.height = maxf(target_h, target_r * 2.02)
		_col_shape.position.y = _capsule.height * 0.5

	_was_climbing = is_on_ladder
	if not seated_static:
		move_and_slide()

	_eye_y = lerpf(lerpf(standing_eye_y, crouch_eye_y, _crouch_blend), prone_eye_y, _prone_blend)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var swim_moving := is_underwater and velocity.length() > 0.30
	var is_moving := (not seated_static) and (not scooting_chair) and ((is_on_floor() and horiz_speed > 0.22) or swim_moving)
	var crouch_move_blend := clampf((horiz_speed - 0.18) / 1.15, 0.0, 1.0) * _crouch_blend if is_on_floor() else 0.0
	if is_moving and not is_underwater:
		var cadence := 4.4 if is_prone else lerpf(2.6, 3.8, _crouch_blend)
		_bob_t += delta * horiz_speed * (4.2 if is_prone else lerpf(2.1, 3.6, _crouch_blend))
		_stride_t += delta * horiz_speed * cadence
	else:
		_bob_t = lerpf(_bob_t, 0.0, delta * 4.0)

	_update_footsteps_and_sniffle(delta, horiz_speed, is_moving and not is_underwater, seated_static, scooting_chair)

	var bob_amp_y := 0.012 if is_prone else lerpf(0.020, 0.028, _crouch_blend)
	var bob_amp_x := 0.024 if is_prone else lerpf(0.012, 0.020, _crouch_blend)
	var bob_y := sin(_bob_t) * bob_amp_y if (is_moving and not is_underwater) else 0.0
	var bob_x := cos(_bob_t * 0.5) * bob_amp_x if (is_moving and not is_underwater) else 0.0

	if is_on_ladder:
		bob_y = sin(_climb_phase * 2.0) * 0.016
		bob_x = sin(_climb_phase) * 0.018

	# Switch seamlessly between relaxed side arms & raised sorting hands
	_hands_raised_timer = maxf(0.0, _hands_raised_timer - delta)
	var carrying_jar := (_carried_jar_pivot != null and _carried_jar_pivot.visible)
	var eating_bar := is_eating_golden_bar()
	var actively_sorting := show_bucket and (_held_candy_count > 0 or _hands_raised_timer > 0.0)
	if _hands_root:
		_hands_root.visible = actively_sorting and not carrying_jar and not eating_bar
	var show_side_arms := (not actively_sorting) and (not carrying_jar) and (not eating_bar)
	if _shoulder_l and _shoulder_r:
		_shoulder_l.visible = show_side_arms
		_shoulder_r.visible = show_side_arms

	# Update Alice rig BEFORE placing camera so head.position locks straight onto her live eyes!
	var avatar_posture := posture_mode
	if posture_mode == "normal":
		if is_prone:
			avatar_posture = "prone_crawl"
		elif is_on_ladder:
			avatar_posture = "climbing"
		elif is_underwater:
			avatar_posture = "swimming"
	if _alice_avatar != null and _alice_avatar.visible:
		_alice_avatar.fp_hide_arms = (hide_fp_arms and not is_on_ladder) or (is_prone and _prone_wall_blocked)
		_alice_avatar.climb_targets = _ladder_grips() if is_on_ladder else {}
		var local_velocity := global_basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
		var mirror_look_local := Vector3.ZERO
		if _looking_in_mirror and _mirror_eye_world_target != Vector3.ZERO:
			var eye_world := global_transform * _alice_avatar.get_eye_local_position()
			mirror_look_local = global_basis.inverse() * (_mirror_eye_world_target - eye_world)
		_alice_avatar.update_pose(
			delta, local_velocity, is_moving and not is_on_ladder, is_on_floor() or is_on_ladder, _crouch_blend, show_side_arms or is_on_ladder,
			_pitch, avatar_posture, _looking_in_mirror or title_screen_mode, mirror_look_local
		)

	# Place first-person camera directly at Alice's live animated eye height!
	if _alice_avatar != null and _alice_avatar.visible:
		var live_eye := _alice_avatar.get_eye_local_position()
		if posture_mode == "bed_sit" or posture_mode == "bed_lay" or posture_mode == "tummy_puzzle" or posture_mode == "chair_scoot":
			head.position = head.position.lerp(live_eye, clampf(delta * 12.0, 0.0, 1.0))
		elif is_prone:
			# Frame Alice's eyes cleanly above the floor so her crawling arms & flat palms ahead are visible in 1st-person POV!
			var prone_target := Vector3(bob_x, clampf(live_eye.y, 0.22, 0.36) + bob_y, live_eye.z + 0.04)
			# Never let the eye rise into a bed frame / desk underside she is crawling beneath.
			prone_target.y = minf(prone_target.y, _overhead_clearance(prone_target) - global_position.y)
			var free_z := prone_target.z
			prone_target = _pull_back_from_walls(prone_target)
			_prone_wall_blocked = prone_target.z > free_z + 0.01
			head.position = head.position.lerp(prone_target, clampf(delta * 12.0, 0.0, 1.0))
			head.position.y = minf(head.position.y, prone_target.y)
			head.position.z = maxf(head.position.z, prone_target.z)
		elif is_underwater and not is_on_ladder:
			# Swimming: the camera sits right at her eyes (a touch forward so looking down never
			# peeks into the neck / collar from behind).
			var swim_target := Vector3(live_eye.x, live_eye.y, live_eye.z - 0.05)
			head.position = head.position.lerp(swim_target, clampf(delta * 10.0, 0.0, 1.0))
		else:
			# Lean over the item when looking down so the neckline stays below the sorting reticle.
			var lean := 0.125 * smoothstep(0.76, 1.39, -_pitch)
			var stand_target := Vector3(bob_x, live_eye.y + bob_y, live_eye.z - lean)
			head.position = head.position.lerp(stand_target, clampf(delta * 18.0, 0.0, 1.0))
	else:
		if posture_mode == "bed_sit":
			head.position = head.position.lerp(Vector3(0.0, 0.61, 0.14), clampf(delta * 10.0, 0.0, 1.0))
		elif posture_mode == "bed_lay":
			head.position = head.position.lerp(Vector3(0.0, 0.86, 0.10), clampf(delta * 10.0, 0.0, 1.0))
		elif posture_mode == "tummy_puzzle":
			head.position = head.position.lerp(Vector3(0.0, 0.52, -0.18), clampf(delta * 10.0, 0.0, 1.0))
		elif posture_mode == "chair_scoot":
			head.position = head.position.lerp(Vector3(0.0, 1.22, -0.02), clampf(delta * 10.0, 0.0, 1.0))
		else:
			head.position = Vector3(bob_x, _eye_y + bob_y, -0.10 * _crouch_blend)

	# Segmented fallback for projects running without the wardrobe GLB.
	if _body_root and _hip_l and _hip_r and _knee_l and _knee_r:
		var lerp_t := clampf(delta * 12.0, 0.0, 1.0)
		_hip_l.position = Vector3(-0.068, 0.90, 0.0)
		_hip_r.position = Vector3(0.068, 0.90, 0.0)

		if posture_mode == "bed_sit":
			_body_root.position = _body_root.position.lerp(Vector3(0.0, -0.84, 0.06), lerp_t)
			_body_root.rotation.x = lerpf(_body_root.rotation.x, 0.0, lerp_t)
			var breathe_lean := 0.14 + sin(_life_t * 1.45) * 0.014
			_torso_node.rotation = _torso_node.rotation.lerp(Vector3(breathe_lean, 0.0, 0.028), lerp_t)
			_hip_l.rotation = _hip_l.rotation.lerp(Vector3(2.38, 0.16, -0.10), lerp_t)
			_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -1.55, lerp_t)
			_hip_r.rotation = _hip_r.rotation.lerp(Vector3(2.26, -0.20, 0.12), lerp_t)
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -1.34, lerp_t)
			if _shoulder_l and _shoulder_r:
				_shoulder_l.rotation = _shoulder_l.rotation.lerp(Vector3(0.95, -0.18, 0.22), lerp_t)
				_shoulder_r.rotation = _shoulder_r.rotation.lerp(Vector3(0.88, 0.20, -0.20), lerp_t)
		elif posture_mode == "bed_lay":
			_body_root.position = _body_root.position.lerp(Vector3(0.0, 0.72, 0.45), lerp_t)
			_body_root.rotation.x = lerpf(_body_root.rotation.x, -1.48, lerp_t)
			_torso_node.rotation = _torso_node.rotation.lerp(Vector3.ZERO, lerp_t)
			_hip_l.rotation = _hip_l.rotation.lerp(Vector3(0.08, 0.0, 0.0), lerp_t)
			_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -0.14, lerp_t)
			_hip_r.rotation = _hip_r.rotation.lerp(Vector3(0.12, 0.0, 0.0), lerp_t)
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -0.20, lerp_t)
			if _shoulder_l and _shoulder_r:
				_shoulder_l.rotation = _shoulder_l.rotation.lerp(Vector3(0.0, 0.0, -0.22), lerp_t)
				_shoulder_r.rotation = _shoulder_r.rotation.lerp(Vector3(0.0, 0.0, 0.22), lerp_t)
		elif posture_mode == "tummy_puzzle" or is_prone:
			_body_root.position = _body_root.position.lerp(Vector3(0.0, 0.14, 0.55), lerp_t)
			_body_root.rotation.x = lerpf(_body_root.rotation.x, 1.44, lerp_t)
			_torso_node.rotation = _torso_node.rotation.lerp(Vector3(-0.25, 0.0, 0.0), lerp_t)
			_hip_l.rotation = _hip_l.rotation.lerp(Vector3(-0.05, 0.0, 0.0), lerp_t)
			_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -0.35, lerp_t)
			_hip_r.rotation = _hip_r.rotation.lerp(Vector3(-0.05, 0.0, 0.0), lerp_t)
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -0.35, lerp_t)
			if _shoulder_l and _shoulder_r:
				_shoulder_l.rotation = _shoulder_l.rotation.lerp(Vector3(0.85, 0.0, -0.22), lerp_t)
				_shoulder_r.rotation = _shoulder_r.rotation.lerp(Vector3(0.85, 0.0, 0.22), lerp_t)
		elif posture_mode == "chair_scoot":
			_body_root.position = _body_root.position.lerp(Vector3(0.0, -0.38, 0.16), lerp_t)
			_body_root.rotation.x = lerpf(_body_root.rotation.x, 0.0, lerp_t)
			_torso_node.rotation = _torso_node.rotation.lerp(Vector3(0.05, 0.0, 0.0), lerp_t)
			var kick := sin(_life_t * 6.0) * minf(0.18, horiz_speed * 0.06)
			_hip_l.rotation = _hip_l.rotation.lerp(Vector3(1.48 + kick, 0.0, 0.0), lerp_t)
			_knee_l.rotation.x = lerpf(_knee_l.rotation.x, -1.48 - kick * 0.5, lerp_t)
			_hip_r.rotation = _hip_r.rotation.lerp(Vector3(1.48 - kick, 0.0, 0.0), lerp_t)
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, -1.48 + kick * 0.5, lerp_t)
			if _shoulder_l and _shoulder_r:
				_shoulder_l.rotation = _shoulder_l.rotation.lerp(Vector3(0.55, 0.0, -0.18), lerp_t)
				_shoulder_r.rotation = _shoulder_r.rotation.lerp(Vector3(0.55, 0.0, 0.18), lerp_t)
		else:
			_body_root.rotation.x = lerpf(_body_root.rotation.x, 0.0, lerp_t)
			var walk_swing := sin(_stride_t) * minf(0.42, horiz_speed * 0.085) if is_moving else 0.0
			var walk_knee_l := maxf(0.0, -sin(_stride_t)) * 0.45 if is_moving else 0.0
			var walk_knee_r := maxf(0.0, sin(_stride_t)) * 0.45 if is_moving else 0.0

			var step_lift := absf(sin(_stride_t)) * 0.055 * crouch_move_blend
			var crouch_y := lerpf(-0.46, -0.38, crouch_move_blend) + step_lift
			_body_root.position.y = lerpf(0.0, crouch_y, _crouch_blend)
			_body_root.position.z = lerpf(0.16, 0.26, _crouch_blend)
			_torso_node.rotation.x = lerpf(0.0, -0.12 - 0.05 * crouch_move_blend, _crouch_blend)
			_torso_node.rotation.z = sin(_stride_t) * 0.045 * crouch_move_blend

			if _shoulder_l and _shoulder_r and show_side_arms:
				var arm_l_target := lerpf(-walk_swing * 0.65, 0.36 - sin(_stride_t) * 0.32 * crouch_move_blend, _crouch_blend)
				var arm_r_target := lerpf(walk_swing * 0.65, 0.24 + sin(_stride_t) * 0.32 * crouch_move_blend, _crouch_blend)
				_shoulder_l.rotation.x = lerpf(_shoulder_l.rotation.x, arm_l_target, clampf(delta * 10.0, 0.0, 1.0))
				_shoulder_r.rotation.x = lerpf(_shoulder_r.rotation.x, arm_r_target, clampf(delta * 10.0, 0.0, 1.0))
				_shoulder_l.rotation.y = lerpf(_shoulder_l.rotation.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
				_shoulder_r.rotation.y = lerpf(_shoulder_r.rotation.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
				_shoulder_l.rotation.z = lerpf(-0.13, -0.18 - 0.06 * crouch_move_blend, _crouch_blend)
				_shoulder_r.rotation.z = lerpf(0.13, 0.18 + 0.06 * crouch_move_blend, _crouch_blend)

			var s_phase := sin(_stride_t)
			var l_step_lift := maxf(0.0, s_phase)
			var r_step_lift := maxf(0.0, -s_phase)
			var crouch_hip_l := lerpf(1.62, 0.88 + s_phase * 0.56, crouch_move_blend)
			var crouch_knee_l := lerpf(-1.58, -1.28 - l_step_lift * 0.42 + r_step_lift * 0.16, crouch_move_blend)
			var crouch_hip_r := lerpf(-0.05, 0.88 - s_phase * 0.56, crouch_move_blend)
			var crouch_knee_r := lerpf(-1.52, -1.28 - r_step_lift * 0.42 + l_step_lift * 0.16, crouch_move_blend)

			var target_hip_l := lerpf(walk_swing, crouch_hip_l, _crouch_blend)
			var target_knee_l := lerpf(-walk_knee_l, crouch_knee_l, _crouch_blend)
			_hip_l.rotation.x = lerpf(_hip_l.rotation.x, target_hip_l, clampf(delta * 14.0, 0.0, 1.0))
			_hip_l.rotation.y = lerpf(_hip_l.rotation.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			_hip_l.rotation.z = lerpf(_hip_l.rotation.z, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			_knee_l.rotation.x = lerpf(_knee_l.rotation.x, target_knee_l, clampf(delta * 14.0, 0.0, 1.0))

			var target_hip_r := lerpf(-walk_swing, crouch_hip_r, _crouch_blend)
			var target_knee_r := lerpf(-walk_knee_r, crouch_knee_r, _crouch_blend)
			_hip_r.rotation.x = lerpf(_hip_r.rotation.x, target_hip_r, clampf(delta * 14.0, 0.0, 1.0))
			_hip_r.rotation.y = lerpf(_hip_r.rotation.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			_hip_r.rotation.z = lerpf(_hip_r.rotation.z, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			_knee_r.rotation.x = lerpf(_knee_r.rotation.x, target_knee_r, clampf(delta * 14.0, 0.0, 1.0))

	# Animate sculpted first-person hands (palm-UP candy cradling, cupped scoop, drop, palm-down head-pat!)
	if _hands_root and _hands_root.visible:
		_hand_anim_t = maxf(0.0, _hand_anim_t - delta * 4.8)
		var anim_s := sin(_hand_anim_t * PI)

		var cupping := (_held_is_scooped or _held_candy_count >= 4)
		var patting_empty := (_hand_anim_t > 0.0 and _hand_anim_mode == "pat" and _held_candy_count <= 0)
		var palm_up_r := (_held_candy_count > 0 or (_hand_anim_t > 0.0 and _hand_anim_mode == "scoop")) and not patting_empty
		var palm_up_l := cupping or (_hand_anim_t > 0.0 and _hand_anim_mode == "scoop")

		var base_r := Vector3(0.095, -0.22, -0.37) if cupping else Vector3(0.22, -0.23, -0.38)
		var base_l := Vector3(-0.095, -0.22, -0.37) if cupping else Vector3(-0.26, -0.30, -0.42)

		var off_r := Vector3(-bob_x * 0.6, -absf(bob_y) * 0.5, 0.0)
		var off_l := Vector3(-bob_x * 0.6, -absf(bob_y) * 0.5, 0.0)
		# In player_hand_r.glb rest pose, palm faces -Y and nails face +Y.
		# Supinating around Z by -2.88 rad (-165 deg) turns the open palm UP (+Y) & slightly cupped inward!
		var rot_r := Vector3(0.14, 0.06, -2.86 if cupping else -2.96) if palm_up_r else Vector3(0.0, 0.0, 0.05)
		var rot_l := Vector3(0.14, -0.06, 2.86) if palm_up_l else Vector3(0.0, 0.0, -0.05)

		if _hand_anim_t > 0.0:
			match _hand_anim_mode:
				"pinch":
					off_r += Vector3(-0.04 * anim_s, 0.03 * anim_s, -0.09 * anim_s)
					rot_r.x += (0.24 if palm_up_r else -0.28) * anim_s
				"drop":
					off_r += Vector3(-0.03 * anim_s, -0.04 * anim_s, -0.08 * anim_s)
					rot_r.x += (-0.30 if palm_up_r else 0.35) * anim_s
				"scoop":
					off_r += Vector3(-0.06 * anim_s, 0.05 * anim_s, -0.10 * anim_s)
					off_l += Vector3(0.06 * anim_s, 0.06 * anim_s, -0.10 * anim_s)
					rot_r.z += 0.22 * anim_s
					rot_l.z -= 0.22 * anim_s
				"pat":
					var pat_bounce := absf(sin(_hand_anim_t * PI * 2.5))
					off_r += Vector3(-0.10 * anim_s, -0.05 * pat_bounce, -0.16 * anim_s)
					if not palm_up_r:
						rot_r.x += 0.38 * pat_bounce

		_hand_r.position = _hand_r.position.lerp(base_r + off_r, clampf(delta * 16.0, 0.0, 1.0))
		_hand_l.position = _hand_l.position.lerp(base_l + off_l, clampf(delta * 16.0, 0.0, 1.0))
		_hand_r.rotation = _hand_r.rotation.lerp(rot_r, clampf(delta * 16.0, 0.0, 1.0))
		_hand_l.rotation = _hand_l.rotation.lerp(rot_l, clampf(delta * 16.0, 0.0, 1.0))

	# Animate Golden King-Size Bar 3-bite eating sequence + warm androgynous happy sigh!
	if _eat_timer >= 0.0:
		_eat_timer += delta
		if _eat_timer < 1.15:
			var raise_u := clampf(_eat_timer / 0.22, 0.0, 1.0)
			var bite_phase := maxf(0.0, _eat_timer - 0.20)
			var bite_chomps := absf(sin(bite_phase * PI * 3.2))
			var shrink := clampf(1.15 - bite_phase * 0.85, 0.28, 1.15)
			_eat_pivot.position = Vector3(
				lerpf(0.24, 0.0, raise_u),
				lerpf(-0.34, -0.09, raise_u) + bite_chomps * 0.035,
				lerpf(-0.46, -0.24, raise_u) + bite_chomps * 0.02
			)
			_eat_bar_node.scale = Vector3(shrink, shrink, shrink)
			_eat_bar_node.rotation_degrees = Vector3(18.0 + bite_chomps * 14.0, -24.0, 12.0 - bite_chomps * 10.0)
		elif _eat_timer < 1.95:
			if not _eat_sigh_played:
				_eat_sigh_played = true
				_eat_crumbs.emitting = false
				_eat_bar_node.visible = false
				SoundManager.play_sfx("happy_sigh", randf_range(0.97, 1.03), -0.5)
		else:
			_eat_timer = -1.0
			_eat_pivot.visible = false
			_eat_bar_node.visible = true


func get_bucket_world_position() -> Vector3:
	if _held_candy_root and _hands_root and _hands_root.visible:
		return _held_candy_root.global_position
	return camera.global_position + (-camera.global_transform.basis.z * 0.40) + Vector3(0.18, -0.22, 0.0)


func get_aim_ray(max_dist: float = 4.8, mask: int = 0xFFFFFFFF) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var origin := camera.global_position
	var dir := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist, mask)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	query.collide_with_bodies = true
	return space.intersect_ray(query)


func is_barefoot() -> bool:
	return current_outfit in AliceAvatar.BAREFOOT_OUTFITS


func _sample_foot_surface() -> Dictionary:
	"""Detects exact surface under Alice's feet (bed, rug, wood, stone) plus candy/vial overlays!"""
	var result := {
		"surface": default_floor_surface,
		"candy": false,
		"vial": false,
	}

	# 1. Check direct collider underfoot (catches bed mattresses, shelf/giant vials, elevated furniture!)
	var space := get_world_3d().direct_space_state
	if space:
		var ray_from := global_position + Vector3(0.0, 0.22, 0.0)
		var ray_to := global_position + Vector3(0.0, -0.28, 0.0)
		var q := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
		q.exclude = [get_rid()]
		q.collide_with_areas = true
		q.collide_with_bodies = true
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var col = hit.get("collider")
			if col is Object and col.has_meta("footstep_surface"):
				var tag := str(col.get_meta("footstep_surface"))
				if tag == "vial":
					result["vial"] = true
				elif tag != "":
					result["surface"] = tag

	# 2. Query room-specific surface resolver (rugs, loose floor candies, loose floor potion vials!)
	if footstep_surface_resolver.is_valid():
		var room_info = footstep_surface_resolver.call(global_position)
		if room_info is Dictionary:
			if result["surface"] == default_floor_surface and room_info.has("surface") and str(room_info["surface"]) != "":
				result["surface"] = str(room_info["surface"])
			if bool(room_info.get("candy", false)):
				result["candy"] = true
			if bool(room_info.get("vial", false)):
				result["vial"] = true
		elif room_info is String and room_info != "" and result["surface"] == default_floor_surface:
			result["surface"] = room_info

	return result


func _update_footsteps_and_sniffle(delta: float, horiz_speed: float, is_moving: bool, seated_static: bool, scooting_chair: bool) -> void:
	# Very occasional, soft, natural sniffle (every ~85-175s during active gameplay, never in menus/sleep!)
	if not title_screen_mode and posture_mode != "bed_lay":
		_sniffle_timer -= delta
		if _sniffle_timer <= 0.0:
			SoundManager.play_sniffle()
			_sniffle_timer = randf_range(85.0, 175.0)

	_candy_shift_cd = maxf(0.0, _candy_shift_cd - delta)

	if seated_static or scooting_chair or title_screen_mode:
		_was_on_floor = is_on_floor()
		_air_time = 0.0
		return

	var on_floor := is_on_floor()
	var bare := is_barefoot()

	# Landing footstep after a hop/jump!
	if not on_floor:
		_air_time += delta
	else:
		if not _was_on_floor and _air_time >= 0.14:
			var land_info := _sample_foot_surface()
			SoundManager.play_footstep(
				str(land_info["surface"]),
				bare,
				1.32,
				bool(land_info["candy"]),
				bool(land_info["vial"])
			)
			_step_dist_accum = 0.0
			_was_on_candy = bool(land_info["candy"])
			_was_on_vial = bool(land_info["vial"])
			_candy_shift_cd = 0.45
		_air_time = 0.0

	_was_on_floor = on_floor
	if not on_floor:
		return

	# Natural distance-synced footsteps (barefoot light padding vs. goth boots across wood/rug/bed/stone/candy/vials!)
	if is_moving:
		var sprinting := (not input_locked) and Input.is_action_pressed("sprint") and _crouch_blend < 0.25
		var stride_len := lerpf(1.68, 1.05, _crouch_blend) * (1.16 if sprinting else 1.0)
		if _alice_avatar and not is_prone:
			stride_len *= AliceAvatar.STRIDE_SCALE
		_step_dist_accum += horiz_speed * delta
		if _step_dist_accum >= stride_len:
			_step_dist_accum -= stride_len
			var info := _sample_foot_surface()
			var intensity := lerpf(1.0, 0.62, _crouch_blend) * (1.22 if sprinting else 1.0)
			SoundManager.play_footstep(
				str(info["surface"]),
				bare,
				intensity,
				bool(info["candy"]),
				bool(info["vial"])
			)
			_was_on_candy = bool(info["candy"])
			_was_on_vial = bool(info["vial"])
			_candy_shift_cd = 0.65
			_last_shift_yaw = rotation.y
	else:
		# Prime step accumulator so the very first step when starting to walk responds quickly!
		_step_dist_accum = maxf(_step_dist_accum, 1.15)
		# Standing/shifting on candies or vials: subtle wrapper crinkle / glass clink when pivoting or stepping onto them!
		if _candy_shift_cd <= 0.0:
			var yaw_delta := absf(angle_difference(_last_shift_yaw, rotation.y))
			if yaw_delta >= 0.38:
				_last_shift_yaw = rotation.y
				var stand_info := _sample_foot_surface()
				if bool(stand_info["candy"]):
					SoundManager.play_candy_squish(true)
					_candy_shift_cd = randf_range(1.4, 2.6)
				elif bool(stand_info["vial"]):
					SoundManager.play_vial_step(true)
					_candy_shift_cd = randf_range(1.6, 2.8)
				elif str(stand_info["surface"]) == "bed":
					SoundManager.play_footstep("bed", bare, 0.65, false, false)
					_candy_shift_cd = randf_range(1.8, 3.0)
