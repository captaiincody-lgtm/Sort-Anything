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
@export var standing_eye_y: float = 1.58
@export var crouch_eye_y: float = 1.06
@export var show_bucket: bool = false # Enables raised sorting hands when holding/interacting with candy

var input_locked: bool = false
var inspect_lock: bool = false
var title_screen_mode: bool = false

var head: Node3D
var camera: Camera3D

var _body_root: Node3D
var _torso_node: Node3D
var _shoulder_l: Node3D
var _shoulder_r: Node3D
var _hip_l: Node3D
var _hip_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D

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
var _title_t: float = 0.0
var _hand_anim_t: float = 0.0
var _hand_anim_mode: String = ""
var _hands_raised_timer: float = 0.0
var _eye_y: float = 1.58


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.825, 0.0)
	add_child(col)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, standing_eye_y, 0.0)
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 74.0
	camera.near = 0.04
	camera.far = 140.0
	camera.current = true
	head.add_child(camera)

	_build_sculpted_pj_body()
	_build_sculpted_hands()
	_build_carried_jar_viewmodel()
	_build_golden_bar_eat_rig()

	if not title_screen_mode and not input_locked:
		call_deferred("set_mouse_captured", true)


func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_shadows_recursive(c)


func _build_sculpted_pj_body() -> void:
	"""Smooth, realistic sculpted Blender body in comfy plaid PJs + barefoot with black-painted toenails!
	Includes relaxed hanging side arms (visible whenever not actively sorting!) and articulated hips/knees."""
	_body_root = Node3D.new()
	_body_root.name = "PlayerBody"
	_body_root.position = Vector3(0.0, 0.0, 0.18)
	add_child(_body_root)

	# Smooth slim androgynous PJ torso (origin at hip/waist y = 0.84)
	_torso_node = Node3D.new()
	_torso_node.position = Vector3(0.0, 0.84, 0.0)
	var torso_mesh := AssetHelper.instantiate_glb("res://assets/models/player/player_torso.glb", Vector3.ONE)
	_disable_shadows_recursive(torso_mesh)
	_torso_node.add_child(torso_mesh)
	_body_root.add_child(_torso_node)

	# Relaxed hanging arms at the sides (visible in Bedroom, Hallway, and Candy Room when idle!)
	_shoulder_l = Node3D.new()
	_shoulder_l.name = "ShoulderL"
	_shoulder_l.position = Vector3(-0.168, 0.452, 0.0)
	var arm_l := AssetHelper.instantiate_glb("res://assets/models/player/player_arm_l.glb", Vector3.ONE)
	_disable_shadows_recursive(arm_l)
	_shoulder_l.add_child(arm_l)
	_torso_node.add_child(_shoulder_l)

	_shoulder_r = Node3D.new()
	_shoulder_r.name = "ShoulderR"
	_shoulder_r.position = Vector3(0.168, 0.452, 0.0)
	var arm_r := AssetHelper.instantiate_glb("res://assets/models/player/player_arm_r.glb", Vector3.ONE)
	_disable_shadows_recursive(arm_r)
	_shoulder_r.add_child(arm_r)
	_torso_node.add_child(_shoulder_r)

	# LEFT LEG (hip -> thigh -> knee -> shin + bare left foot w/ black nails)
	_hip_l = Node3D.new()
	_hip_l.name = "HipL"
	_hip_l.position = Vector3(-0.095, 0.84, 0.0)
	var thigh_l := AssetHelper.instantiate_glb("res://assets/models/player/player_thigh.glb", Vector3.ONE)
	_disable_shadows_recursive(thigh_l)
	_hip_l.add_child(thigh_l)

	_knee_l = Node3D.new()
	_knee_l.name = "KneeL"
	_knee_l.position = Vector3(0.0, -0.42, 0.0)
	var shin_l := AssetHelper.instantiate_glb("res://assets/models/player/player_shin_foot_l.glb", Vector3.ONE)
	_disable_shadows_recursive(shin_l)
	_knee_l.add_child(shin_l)
	_hip_l.add_child(_knee_l)
	_body_root.add_child(_hip_l)

	# RIGHT LEG (hip -> thigh -> knee -> shin + bare right foot w/ black nails)
	_hip_r = Node3D.new()
	_hip_r.name = "HipR"
	_hip_r.position = Vector3(0.095, 0.84, 0.0)
	var thigh_r := AssetHelper.instantiate_glb("res://assets/models/player/player_thigh.glb", Vector3.ONE)
	_disable_shadows_recursive(thigh_r)
	_hip_r.add_child(thigh_r)

	_knee_r = Node3D.new()
	_knee_r.name = "KneeR"
	_knee_r.position = Vector3(0.0, -0.42, 0.0)
	var shin_r := AssetHelper.instantiate_glb("res://assets/models/player/player_shin_foot_r.glb", Vector3.ONE)
	_disable_shadows_recursive(shin_r)
	_knee_r.add_child(shin_r)
	_hip_r.add_child(_knee_r)
	_body_root.add_child(_hip_r)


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

	# Visual cluster of currently held candies right in your sculpted fingertips / cupped hands!
	_held_candy_root = Node3D.new()
	_held_candy_root.name = "HeldCandyCluster"
	_held_candy_root.position = Vector3(-0.025, 0.025, -0.075)
	_hand_r.add_child(_held_candy_root)


func _build_carried_jar_viewmodel() -> void:
	_carried_jar_pivot = Node3D.new()
	_carried_jar_pivot.name = "CarriedJarPivot"
	_carried_jar_pivot.position = Vector3(0.24, -0.32, -0.58)
	_carried_jar_pivot.scale = Vector3(0.62, 0.62, 0.62)
	_carried_jar_pivot.visible = false
	camera.add_child(_carried_jar_pivot)

	var jglass := AssetHelper.instantiate_glb("res://assets/models/props/candy_jar.glb", Vector3.ONE)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.85, 0.95, 1.0, 0.28)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	_apply_mat_recursive(jglass, gmat)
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

	_carried_jar_lid = AssetHelper.instantiate_glb("res://assets/models/props/jar_lid.glb", Vector3.ONE)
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


func _apply_mat_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_apply_mat_recursive(c, mat)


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
	for k in bucket_by_type.keys():
		if not (bucket_by_type[k] as Array).is_empty():
			keys.append(int(k))
	keys.sort()

	var sig := "%d|%d|%d|" % [type_idx, count, 1 if is_scooped else 0]
	for k in keys:
		sig += "%d:%d," % [k, (bucket_by_type[k] as Array).size()]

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
		var remaining: Dictionary = {}
		for k in keys:
			remaining[k] = (bucket_by_type[k] as Array).size()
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
		var info := CandyCatalog.get_by_index(vis_types[i])
		var mpath := CandyCatalog.get_model_path(info["id"])
		var cnode := AssetHelper.instantiate_glb(mpath, Vector3(0.75, 0.75, 0.75))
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


func _physics_process(delta: float) -> void:
	if title_screen_mode:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		# Gentle cozy breathing camera sway inside player's bedroom while Start Menu is visible!
		_title_t += delta
		head.position = Vector3(sin(_title_t * 0.45) * 0.04, standing_eye_y + sin(_title_t * 0.8) * 0.02, 0.0)
		head.rotation = Vector3(-0.08 + sin(_title_t * 0.5) * 0.02, sin(_title_t * 0.32) * 0.14, 0.0)
		return

	if input_locked and not inspect_lock and Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if not is_on_floor():
		velocity.y -= gravity * delta

	var move_dir := Vector3.ZERO
	var is_crouching := false

	if not input_locked and not inspect_lock:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
		is_crouching = Input.is_action_pressed("crouch")

		var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		move_dir = (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

		var speed := base_walk_speed * GameState.get_walk_speed_mult()
		if Input.is_action_pressed("sprint") and not is_crouching:
			speed *= sprint_multiplier
		elif is_crouching:
			speed *= 0.58

		velocity.x = lerpf(velocity.x, move_dir.x * speed, clampf(delta * 14.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, move_dir.z * speed, clampf(delta * 14.0, 0.0, 1.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))

	move_and_slide()

	# Smooth crouch blend (0 = standing, 1 = one-knee pulled-up kneeling crouch!)
	_crouch_blend = lerpf(_crouch_blend, 1.0 if is_crouching else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_eye_y = lerpf(standing_eye_y, crouch_eye_y, _crouch_blend)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var is_moving := is_on_floor() and horiz_speed > 0.22
	var crouch_move_blend := clampf((horiz_speed - 0.18) / 1.15, 0.0, 1.0) * _crouch_blend if is_on_floor() else 0.0
	if is_moving:
		# Careful deliberate cadence when crouch-walking so every step is visibly felt!
		var cadence := lerpf(2.6, 3.8, _crouch_blend)
		_bob_t += delta * horiz_speed * lerpf(2.1, 3.6, _crouch_blend)
		_stride_t += delta * horiz_speed * cadence
	else:
		_bob_t = lerpf(_bob_t, 0.0, delta * 4.0)

	var bob_amp_y := lerpf(0.022, 0.032, _crouch_blend)
	var bob_amp_x := lerpf(0.013, 0.022, _crouch_blend)
	var bob_y := sin(_bob_t) * bob_amp_y if is_moving else 0.0
	var bob_x := cos(_bob_t * 0.5) * bob_amp_x if is_moving else 0.0
	# Keep camera comfortably forward & above shoulders when crouched so you can NEVER look inside your torso!
	head.position = Vector3(bob_x, _eye_y + bob_y, -0.10 * _crouch_blend)

	# Switch seamlessly between relaxed side arms (when not sorting) & raised sorting hands (when holding/interacting)!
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

	# Animate sleek sculpted PJ body, relaxed side arms, standing walk, one-knee kneel, & careful crouch-walk steps!
	if _body_root and _hip_l and _hip_r and _knee_l and _knee_r:
		var walk_swing := sin(_stride_t) * minf(0.42, horiz_speed * 0.085) if is_moving else 0.0
		var walk_knee_l := maxf(0.0, -sin(_stride_t)) * 0.45 if is_moving else 0.0
		var walk_knee_r := maxf(0.0, sin(_stride_t)) * 0.45 if is_moving else 0.0

		# Careful crouch-walk step rhythm: body rises slightly off the kneeling knee as you step foot-by-foot!
		var step_lift := absf(sin(_stride_t)) * 0.055 * crouch_move_blend
		var crouch_y := lerpf(-0.42, -0.34, crouch_move_blend) + step_lift
		_body_root.position.y = lerpf(0.0, crouch_y, _crouch_blend)
		_body_root.position.z = lerpf(0.18, 0.26, _crouch_blend)
		_torso_node.rotation.x = lerpf(0.0, -0.12 - 0.05 * crouch_move_blend, _crouch_blend)
		_torso_node.rotation.z = sin(_stride_t) * 0.045 * crouch_move_blend

		# Relaxed side arms gently swing opposite your walking stride & balance carefully when crouch-walking!
		if _shoulder_l and _shoulder_r and show_side_arms:
			var arm_l_target := lerpf(-walk_swing * 0.65, 0.36 - sin(_stride_t) * 0.32 * crouch_move_blend, _crouch_blend)
			var arm_r_target := lerpf(walk_swing * 0.65, 0.24 + sin(_stride_t) * 0.32 * crouch_move_blend, _crouch_blend)
			_shoulder_l.rotation.x = lerpf(_shoulder_l.rotation.x, arm_l_target, clampf(delta * 10.0, 0.0, 1.0))
			_shoulder_r.rotation.x = lerpf(_shoulder_r.rotation.x, arm_r_target, clampf(delta * 10.0, 0.0, 1.0))
			_shoulder_l.rotation.z = lerpf(-0.06, -0.14 - 0.06 * crouch_move_blend, _crouch_blend)
			_shoulder_r.rotation.z = lerpf(0.06, 0.14 + 0.06 * crouch_move_blend, _crouch_blend)

		# Careful alternating crouch-walk footsteps (zero gliding, both hips strictly locked at z=0.0 in pelvis socket!)
		var s_phase := sin(_stride_t)
		var l_step_lift := maxf(0.0, s_phase)
		var r_step_lift := maxf(0.0, -s_phase)
		# Stationary kneel angles vs careful crouch-walk stepping angles
		var crouch_hip_l := lerpf(1.62, 0.88 + s_phase * 0.56, crouch_move_blend)
		var crouch_knee_l := lerpf(-1.58, -1.28 - l_step_lift * 0.42 + r_step_lift * 0.16, crouch_move_blend)
		var crouch_hip_r := lerpf(-0.05, 0.88 - s_phase * 0.56, crouch_move_blend)
		var crouch_knee_r := lerpf(-1.52, -1.28 - r_step_lift * 0.42 + l_step_lift * 0.16, crouch_move_blend)

		var target_hip_l := lerpf(walk_swing, crouch_hip_l, _crouch_blend)
		var target_knee_l := lerpf(-walk_knee_l, crouch_knee_l, _crouch_blend)
		_hip_l.rotation.x = lerpf(_hip_l.rotation.x, target_hip_l, clampf(delta * 14.0, 0.0, 1.0))
		_knee_l.rotation.x = lerpf(_knee_l.rotation.x, target_knee_l, clampf(delta * 14.0, 0.0, 1.0))
		_hip_l.position = Vector3(-0.095, 0.84, 0.0)

		var target_hip_r := lerpf(-walk_swing, crouch_hip_r, _crouch_blend)
		var target_knee_r := lerpf(-walk_knee_r, crouch_knee_r, _crouch_blend)
		_hip_r.rotation.x = lerpf(_hip_r.rotation.x, target_hip_r, clampf(delta * 14.0, 0.0, 1.0))
		_knee_r.rotation.x = lerpf(_knee_r.rotation.x, target_knee_r, clampf(delta * 14.0, 0.0, 1.0))
		_hip_r.position = Vector3(0.095, 0.84, 0.0)

	# Animate sculpted first-person hands (pinch, cupped scoop, drop, head-pat!)
	if _hands_root and _hands_root.visible:
		_hand_anim_t = maxf(0.0, _hand_anim_t - delta * 4.8)
		var anim_s := sin(_hand_anim_t * PI)

		var cupping := (_held_is_scooped or _held_candy_count >= 6)
		var base_r := Vector3(0.11, -0.21, -0.36) if cupping else Vector3(0.24, -0.23, -0.38)
		var base_l := Vector3(-0.11, -0.21, -0.36) if cupping else Vector3(-0.26, -0.30, -0.42)

		var off_r := Vector3(-bob_x * 0.6, -absf(bob_y) * 0.5, 0.0)
		var off_l := Vector3(-bob_x * 0.6, -absf(bob_y) * 0.5, 0.0)
		var rot_r := Vector3(0.0, 0.0, 0.24 if cupping else 0.05)
		var rot_l := Vector3(0.0, 0.0, -0.24 if cupping else -0.05)

		if _hand_anim_t > 0.0:
			match _hand_anim_mode:
				"pinch":
					off_r += Vector3(-0.04 * anim_s, 0.03 * anim_s, -0.09 * anim_s)
					rot_r.x -= 0.28 * anim_s
				"drop":
					off_r += Vector3(-0.03 * anim_s, -0.04 * anim_s, -0.08 * anim_s)
					rot_r.x += 0.35 * anim_s
				"scoop":
					off_r += Vector3(-0.08 * anim_s, 0.05 * anim_s, -0.10 * anim_s)
					off_l += Vector3(0.08 * anim_s, 0.08 * anim_s, -0.10 * anim_s)
					rot_r.z += 0.35 * anim_s
					rot_l.z -= 0.35 * anim_s
				"pat":
					var pat_bounce := absf(sin(_hand_anim_t * PI * 2.5))
					off_r += Vector3(-0.10 * anim_s, -0.05 * pat_bounce, -0.16 * anim_s)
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


func get_aim_ray(max_dist: float = 4.8) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var origin := camera.global_position
	var dir := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	query.collide_with_bodies = true
	return space.intersect_ray(query)
