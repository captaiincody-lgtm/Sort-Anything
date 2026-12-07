class_name FirstPersonController
extends CharacterBody3D

## Cozy First-Person Controller with:
##  - Visible androgynous character body in comfy plaid PJs, barefoot with glossy black toenails!
##  - Visible first-person PJ sleeves & hands holding pinched candies / cupped-hand piles / sealed jars
##  - Tactile animations for finger-pinch, drop, two-hand scoop, head-patting helper rats, and
##    a 3-bite Golden King-Size Bar eating animation + warm androgynous happy sigh!

@export var base_walk_speed: float = 4.6
@export var sprint_multiplier: float = 1.55
@export var jump_velocity: float = 4.5
@export var gravity: float = 13.5
@export var standing_eye_y: float = 1.58
@export var crouch_eye_y: float = 0.92
@export var show_bucket: bool = false # Controls showing interactive sorting hands in Candy Room!

var input_locked: bool = false

var head: Node3D
var camera: Camera3D

var _body_root: Node3D
var _torso_node: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

var _hands_root: Node3D
var _hand_r: Node3D
var _hand_l: Node3D
var _held_candy_root: Node3D
var _held_candy_type: int = -1
var _held_candy_count: int = 0
var _held_is_scooped: bool = false

var _carried_jar_pivot: Node3D
var _carried_jar_fill: MeshInstance3D

var _eat_pivot: Node3D
var _eat_bar_node: Node3D
var _eat_crumbs: CPUParticles3D
var _eat_timer: float = -1.0
var _eat_sigh_played: bool = false

var _pitch: float = 0.0
var _bob_t: float = 0.0
var _stride_t: float = 0.0
var _hand_anim_t: float = 0.0
var _hand_anim_mode: String = ""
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

	_build_visible_pj_body()
	_build_first_person_hands()
	_build_carried_jar_viewmodel()
	_build_golden_bar_eat_rig()

	call_deferred("set_mouse_captured", true)


func _make_skin_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.74, 0.64)
	m.roughness = 0.62
	return m


func _make_pj_mat(uv_scale: Vector3 = Vector3(2.0, 2.0, 1.0)) -> StandardMaterial3D:
	return AssetHelper.make_pixel_material("res://assets/textures/props/pajama_plaid.png", 0.85, uv_scale)


func _build_visible_pj_body() -> void:
	"""Visible androgynous character body: comfy flannel plaid PJs, barefoot with glossy black toenails!"""
	var pj_top_mat := _make_pj_mat(Vector3(2.2, 2.2, 1.0))
	var pj_pants_mat := _make_pj_mat(Vector3(1.8, 2.8, 1.0))
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.82, 0.70, 0.96)
	trim_mat.roughness = 0.82
	var skin_mat := _make_skin_mat()
	var black_nail_mat := StandardMaterial3D.new()
	black_nail_mat.albedo_color = Color(0.03, 0.02, 0.05)
	black_nail_mat.roughness = 0.12
	black_nail_mat.metallic = 0.18

	_body_root = Node3D.new()
	_body_root.name = "PlayerBody"
	# Slight backward offset so looking down reveals chest, comfy PJs & bare feet cleanly!
	_body_root.position = Vector3(0.0, 0.0, 0.15)
	add_child(_body_root)

	# Cozy oversized PJ shirt torso (androgynous relaxed fit!)
	_torso_node = Node3D.new()
	_torso_node.position = Vector3(0.0, 1.06, 0.0)
	_body_root.add_child(_torso_node)

	var shirt := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.38, 0.54, 0.24)
	sm.material = pj_top_mat
	shirt.mesh = sm
	shirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torso_node.add_child(shirt)

	# Soft pajama shirt placket & cute button line down the front
	var placket := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(0.045, 0.50, 0.02)
	plm.material = trim_mat
	placket.mesh = plm
	placket.position = Vector3(0.0, 0.0, -0.122)
	placket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torso_node.add_child(placket)

	for bi in range(4):
		var btn := MeshInstance3D.new()
		var btm := BoxMesh.new()
		btm.size = Vector3(0.022, 0.022, 0.025)
		btm.material = black_nail_mat
		btn.mesh = btm
		btn.position = Vector3(0.0, 0.14 - float(bi) * 0.11, -0.13)
		btn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_torso_node.add_child(btn)

	# Left & Right loose plaid PJ pants legs + bare feet with 5 black-painted toenails each!
	_leg_l = _build_pj_leg_and_foot(-0.11, pj_pants_mat, trim_mat, skin_mat, black_nail_mat, true)
	_leg_r = _build_pj_leg_and_foot(0.11, pj_pants_mat, trim_mat, skin_mat, black_nail_mat, false)
	_body_root.add_child(_leg_l)
	_body_root.add_child(_leg_r)


func _build_pj_leg_and_foot(hip_x: float, pj_mat: Material, cuff_mat: Material, skin_mat: Material, nail_mat: Material, is_left: bool) -> Node3D:
	var hip := Node3D.new()
	hip.position = Vector3(hip_x, 0.80, 0.0)

	# Loose comfy pajama trouser leg
	var pant := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.165, 0.68, 0.18)
	pm.material = pj_mat
	pant.mesh = pm
	pant.position = Vector3(0.0, -0.35, 0.0)
	pant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hip.add_child(pant)

	# Cozy turned-up PJ cuff just above ankle
	var cuff := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.175, 0.045, 0.19)
	cm.material = cuff_mat
	cuff.mesh = cm
	cuff.position = Vector3(0.0, -0.68, 0.0)
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hip.add_child(cuff)

	# Bare ankle
	var ankle := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.085, 0.09, 0.09)
	am.material = skin_mat
	ankle.mesh = am
	ankle.position = Vector3(0.0, -0.73, 0.0)
	ankle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hip.add_child(ankle)

	# Bare foot extending forward (-Z is forward!)
	var foot := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.105, 0.048, 0.21)
	fm.material = skin_mat
	foot.mesh = fm
	foot.position = Vector3(0.0, -0.775, -0.075)
	foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hip.add_child(foot)

	# 5 cute distinct bare toes with glossy BLACK painted toenails!
	# Big toe sits on the inner edge of each foot!
	var dir_sign := 1.0 if is_left else -1.0 # inner side toward x=0
	var toe_specs := [
		[0.036 * dir_sign, 0.025, 0.046],   # big toe
		[0.013 * dir_sign, 0.019, 0.044],   # 2nd toe
		[-0.008 * dir_sign, 0.017, 0.039],  # 3rd toe
		[-0.026 * dir_sign, 0.015, 0.033],  # 4th toe
		[-0.042 * dir_sign, 0.014, 0.026],  # pinky toe
	]
	for spec in toe_specs:
		var tx: float = spec[0]
		var tw: float = spec[1]
		var tl: float = spec[2]

		var toe := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(tw, 0.026, tl)
		tm.material = skin_mat
		toe.mesh = tm
		toe.position = Vector3(tx, -0.785, -0.180 - tl * 0.35)
		toe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hip.add_child(toe)

		# Glossy jet-black toenail right on top of each toe tip!
		var nail := MeshInstance3D.new()
		var nm := BoxMesh.new()
		nm.size = Vector3(tw * 0.78, 0.009, tl * 0.55)
		nm.material = nail_mat
		nail.mesh = nm
		nail.position = Vector3(tx, -0.768, -0.184 - tl * 0.45)
		nail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hip.add_child(nail)

	return hip


func _build_first_person_hands() -> void:
	"""Androgynous first-person arms in rolled-up comfy PJ sleeves + tactile pinching/cupping hands!"""
	var pj_mat := _make_pj_mat(Vector3(1.6, 1.6, 1.0))
	var skin_mat := _make_skin_mat()
	var black_nail_mat := StandardMaterial3D.new()
	black_nail_mat.albedo_color = Color(0.04, 0.03, 0.06)
	black_nail_mat.roughness = 0.15

	_hands_root = Node3D.new()
	_hands_root.name = "FirstPersonHands"
	_hands_root.visible = show_bucket
	camera.add_child(_hands_root)

	_hand_r = _make_hand_arm(1.0, pj_mat, skin_mat, black_nail_mat)
	_hand_r.position = Vector3(0.28, -0.26, -0.42)
	_hands_root.add_child(_hand_r)

	_hand_l = _make_hand_arm(-1.0, pj_mat, skin_mat, black_nail_mat)
	_hand_l.position = Vector3(-0.30, -0.32, -0.44)
	_hands_root.add_child(_hand_l)

	# Visual cluster of currently held candies right in your fingertips / cupped hands!
	_held_candy_root = Node3D.new()
	_held_candy_root.name = "HeldCandyCluster"
	_held_candy_root.position = Vector3(-0.04, 0.04, -0.09)
	_hand_r.add_child(_held_candy_root)


func _make_hand_arm(side: float, pj_mat: Material, skin_mat: Material, nail_mat: Material) -> Node3D:
	var root := Node3D.new()

	# Rolled-up PJ sleeve forearm
	var sleeve := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.11, 0.11, 0.30)
	sm.material = pj_mat
	sleeve.mesh = sm
	sleeve.position = Vector3(side * 0.05, -0.05, 0.22)
	sleeve.rotation_degrees = Vector3(12.0, -side * 10.0, 0.0)
	sleeve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sleeve)

	# Wrist & palm
	var palm := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.088, 0.042, 0.11)
	pm.material = skin_mat
	palm.mesh = pm
	palm.position = Vector3(0.0, 0.0, 0.01)
	palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(palm)

	# 4 articulated stylized pixel fingers + thumb
	for fi in range(4):
		var fx := (-0.032 + float(fi) * 0.021) * side
		var f := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.017, 0.022, 0.068)
		fm.material = skin_mat
		f.mesh = fm
		f.position = Vector3(fx, 0.004, -0.072)
		f.rotation_degrees.x = -12.0
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(f)

		var fn := MeshInstance3D.new()
		var fnm := BoxMesh.new()
		fnm.size = Vector3(0.013, 0.007, 0.018)
		fnm.material = nail_mat
		fn.mesh = fnm
		fn.position = Vector3(fx, 0.018, -0.102)
		fn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fn)

	var thumb := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.022, 0.024, 0.058)
	tm.material = skin_mat
	thumb.mesh = tm
	thumb.position = Vector3(-0.048 * side, 0.012, -0.024)
	thumb.rotation_degrees = Vector3(-10.0, side * 26.0, 0.0)
	thumb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(thumb)

	return root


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

	var lid := AssetHelper.instantiate_glb("res://assets/models/props/jar_lid.glb", Vector3.ONE)
	lid.position = Vector3(0.0, 0.54, 0.0)
	_carried_jar_pivot.add_child(lid)


func _build_golden_bar_eat_rig() -> void:
	"""First-person Golden King-Size Bar eating animation rig + chocolate-gold crumb particles!"""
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


func play_eat_golden_bar() -> void:
	"""Triggers the joyful 3-bite Golden Bar eating animation + crunch + warm androgynous happy sigh!"""
	_eat_timer = 0.0
	_eat_sigh_played = false
	if _eat_pivot:
		_eat_pivot.visible = true
		_eat_bar_node.scale = Vector3(1.15, 1.15, 1.15)
		_eat_crumbs.emitting = true
	SoundManager.play_sfx("candy_eat_crunch", randf_range(0.97, 1.04), -1.0)


func is_eating_golden_bar() -> bool:
	return _eat_timer >= 0.0


func update_held_candy_visual(type_idx: int, count: int, is_scooped: bool = false) -> void:
	if type_idx == _held_candy_type and count == _held_candy_count and is_scooped == _held_is_scooped:
		return
	_held_candy_type = type_idx
	_held_candy_count = count
	_held_is_scooped = is_scooped

	if not _held_candy_root:
		return
	for c in _held_candy_root.get_children():
		c.queue_free()

	if type_idx < 0 or count <= 0:
		return

	var info := CandyCatalog.get_by_index(type_idx)
	var mpath := CandyCatalog.get_model_path(info["id"])
	var vis_n := mini(count, 10)
	for i in range(vis_n):
		var cnode := AssetHelper.instantiate_glb(mpath, Vector3(0.75, 0.75, 0.75))
		if vis_n == 1:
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


func pulse_bucket(amount: float = 1.0) -> void:
	pulse_hand("scoop" if amount >= 0.75 else "pinch")


func update_bucket_visual(_fill_ratio: float, _accent_color: Color) -> void:
	pass


func set_carried_jar_visual(carrying: bool, candy_color: Color = Color.WHITE) -> void:
	if _carried_jar_pivot:
		_carried_jar_pivot.visible = carrying
		if carrying and _carried_jar_fill:
			var m := _carried_jar_fill.material_override as StandardMaterial3D
			if m:
				m.albedo_color = candy_color
	if _hands_root:
		_hands_root.visible = show_bucket and not carrying


func set_mouse_captured(captured: bool) -> void:
	if captured:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_IN and not input_locked:
		call_deferred("set_mouse_captured", true)


func _input(event: InputEvent) -> void:
	if input_locked:
		return

	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := GameState.mouse_sensitivity
		rotate_y(-mm.relative.x * sens)
		_pitch = clampf(_pitch - mm.relative.y * sens, deg_to_rad(-84.0), deg_to_rad(82.0))
		head.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var move_dir := Vector3.ZERO
	var is_crouching := false

	if not input_locked:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
		is_crouching = Input.is_action_pressed("crouch")

		var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		move_dir = (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

		var speed := base_walk_speed * GameState.get_walk_speed_mult()
		if Input.is_action_pressed("sprint") and not is_crouching:
			speed *= sprint_multiplier
		elif is_crouching:
			speed *= 0.62

		velocity.x = lerpf(velocity.x, move_dir.x * speed, clampf(delta * 14.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, move_dir.z * speed, clampf(delta * 14.0, 0.0, 1.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))

	move_and_slide()

	# Smooth crouch & gentle cozy headbob
	var target_eye := crouch_eye_y if is_crouching else standing_eye_y
	_eye_y = lerpf(_eye_y, target_eye, clampf(delta * 10.0, 0.0, 1.0))
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.35:
		_bob_t += delta * horiz_speed * 2.1
		_stride_t += delta * horiz_speed * 2.6
	else:
		_bob_t = lerpf(_bob_t, 0.0, delta * 4.0)

	var bob_y := sin(_bob_t) * 0.022 if horiz_speed > 0.35 else 0.0
	var bob_x := cos(_bob_t * 0.5) * 0.013 if horiz_speed > 0.35 else 0.0
	head.position = Vector3(bob_x, _eye_y + bob_y, 0.0)

	# Animate visible comfy PJ legs & barefoot stride!
	if _body_root:
		var crouch_drop := -0.34 if is_crouching else 0.0
		_body_root.position.y = lerpf(_body_root.position.y, crouch_drop, clampf(delta * 10.0, 0.0, 1.0))
		var swing := sin(_stride_t) * minf(0.42, horiz_speed * 0.085) if horiz_speed > 0.35 else 0.0
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, swing, clampf(delta * 12.0, 0.0, 1.0))
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -swing, clampf(delta * 12.0, 0.0, 1.0))

	# Animate first-person tactile hands (pinch, cupped-hand scoop, head-pat!)
	if _hands_root and _hands_root.visible:
		_hand_anim_t = maxf(0.0, _hand_anim_t - delta * 4.8)
		var anim_s := sin(_hand_anim_t * PI)

		var cupping := (_held_is_scooped or _held_candy_count >= 6)
		var base_r := Vector3(0.11, -0.22, -0.38) if cupping else Vector3(0.24, -0.24, -0.40)
		var base_l := Vector3(-0.11, -0.22, -0.38) if cupping else Vector3(-0.28, -0.32, -0.44)

		var off_r := Vector3(-bob_x * 0.6, -absf(bob_y) * 0.5, 0.0)
		var off_l := Vector3(-bob_x * 0.6, -absf(bob_y) * 0.5, 0.0)
		var rot_r := Vector3(0.0, 0.0, 0.22 if cupping else 0.0)
		var rot_l := Vector3(0.0, 0.0, -0.22 if cupping else 0.0)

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
					# Gentle double-pat forward on the helper rat's head!
					var pat_bounce := absf(sin(_hand_anim_t * PI * 2.5))
					off_r += Vector3(-0.10 * anim_s, -0.05 * pat_bounce, -0.16 * anim_s)
					rot_r.x += 0.38 * pat_bounce

		_hand_r.position = _hand_r.position.lerp(base_r + off_r, clampf(delta * 16.0, 0.0, 1.0))
		_hand_l.position = _hand_l.position.lerp(base_l + off_l, clampf(delta * 16.0, 0.0, 1.0))
		_hand_r.rotation = _hand_r.rotation.lerp(rot_r, clampf(delta * 16.0, 0.0, 1.0))
		_hand_l.rotation = _hand_l.rotation.lerp(rot_l, clampf(delta * 16.0, 0.0, 1.0))

	# Animate Golden King-Size Bar eating sequence!
	if _eat_timer >= 0.0:
		_eat_timer += delta
		if _eat_timer < 1.15:
			# Raise bar to mouth and take 3 crunchy bites!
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
			# Finished eating! Hide bar, stop crumbs, play cozy androgynous happy sigh!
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
