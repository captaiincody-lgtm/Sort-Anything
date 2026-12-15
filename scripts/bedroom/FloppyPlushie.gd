class_name FloppyPlushie
extends RigidBody3D

## Tactile Gravity-Affected Cute-Goth Plushie with Limp Floppy Limbs & Woven "ALICE ♥" Tag!
##  - Real RigidBody3D affected by gravity: drops, settles, and tumbles softly onto beds, rugs, & furniture!
##  - Every arm, leg, floppy bunny ear, and sewn "ALICE ♥" name tag acts as a damped gravity pendulum:
##    as you rotate the plushie upside-down or sideways, its little limbs fall limp toward the floor!

var plush_name: String = "Plushie"
var is_held: bool = false

var _visual_root: Node3D
var _limbs: Array[Dictionary] = []
var _prev_world_pos: Vector3 = Vector3.ZERO
var _prev_world_vel: Vector3 = Vector3.ZERO
var _squeeze_t: float = 0.0
var _base_scale: float = 1.10


func setup(
	p_name: String,
	body_glb: String,
	arm_glb: String,
	leg_glb: String,
	ear_glb: String = "",
	mesh_scale: float = 1.10
) -> void:
	plush_name = p_name
	_base_scale = mesh_scale
	name = "Plush_%s" % p_name.replace(" ", "")
	collision_layer = 4 | 8
	collision_mask = 1 | 8
	mass = 0.65
	gravity_scale = 1.0
	linear_damp = 1.4
	angular_damp = 2.4
	can_sleep = true
	sleeping = true
	set_meta("plushie", self)

	var pmat := PhysicsMaterial.new()
	pmat.bounce = 0.10
	pmat.friction = 0.88
	physics_material_override = pmat

	# Soft rounded capsule collision covering torso + head so plushies sit & tumble naturally!
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.135 * mesh_scale
	cap.height = 0.44 * mesh_scale
	col.shape = cap
	col.position = Vector3(0.0, 0.04 * mesh_scale, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	_visual_root.scale = Vector3.ONE * mesh_scale
	add_child(_visual_root)

	# Main sculpted torso + head
	var body_node := AssetHelper.instantiate_glb(body_glb, Vector3.ONE)
	_visual_root.add_child(body_node)

	# Articulated limp arms (pivoting from shoulder sockets, with limb length & radius for zero-clipping collision!)
	_add_floppy_limb("ArmL", arm_glb, Vector3(-0.098, 0.005, 0.005), Vector3(-0.34, -0.88, 0.12), 38.0, 7.6, 0.115, 0.032)
	_add_floppy_limb("ArmR", arm_glb, Vector3(0.098, 0.005, 0.005), Vector3(0.34, -0.88, 0.12), 38.0, 7.6, 0.115, 0.032)

	# Articulated limp legs (pivoting from hip sockets!)
	_add_floppy_limb("LegL", leg_glb, Vector3(-0.058, -0.118, 0.015), Vector3(-0.18, -0.92, 0.22), 34.0, 7.0, 0.118, 0.036)
	_add_floppy_limb("LegR", leg_glb, Vector3(0.058, -0.118, 0.015), Vector3(0.18, -0.92, 0.22), 34.0, 7.0, 0.118, 0.036)

	# Optional long floppy bunny ears!
	if ear_glb != "":
		_add_floppy_limb("EarL", ear_glb, Vector3(-0.072, 0.218, -0.012), Vector3(-0.48, -0.82, -0.14), 30.0, 6.4, 0.135, 0.026)
		_add_floppy_limb("EarR", ear_glb, Vector3(0.072, 0.218, -0.012), Vector3(0.48, -0.82, -0.14), 30.0, 6.4, 0.135, 0.026)

	# Woven cream & hot-pink handwritten fabric name tag reading "Alice" w/ heart-dotted 'i' sewn onto the side!
	_add_alice_name_tag(Vector3(0.102, -0.080, -0.014))


func _add_floppy_limb(
	limb_name: String,
	glb_path: String,
	joint_pos: Vector3,
	outward_bias: Vector3,
	stiffness: float,
	damping: float,
	limb_len: float = 0.115,
	limb_rad: float = 0.030
) -> void:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = joint_pos
	var mesh := AssetHelper.instantiate_glb(glb_path, Vector3.ONE)
	pivot.add_child(mesh)
	_visual_root.add_child(pivot)
	_limbs.append({
		"name": limb_name,
		"pivot": pivot,
		"joint": joint_pos,
		"bias": outward_bias.normalized(),
		"dir": outward_bias.normalized(),
		"vel": Vector3.ZERO,
		"stiff": stiffness,
		"damp": damping,
		"len": limb_len,
		"rad": limb_rad,
		"is_tag": false,
	})


func _add_alice_name_tag(joint_pos: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.name = "AlicePlushTag"
	pivot.position = joint_pos

	# Crisp linear-filtered handwritten "Alice" tag with hot-pink heart dot on 'i' (both front & back readable, ZERO cutoff!)
	var tag_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/tag_alice.png"):
		tag_mat.albedo_texture = load("res://assets/textures/props/tag_alice.png")
	tag_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tag_mat.roughness = 0.84
	tag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Render tag as a crisp 2-sided woven cloth card hanging along local -Y (matching pendulum axis!)
	var tag_front := MeshInstance3D.new()
	var qf := QuadMesh.new()
	qf.size = Vector2(0.082, 0.041)
	qf.material = tag_mat
	tag_front.mesh = qf
	# Rotate so the left eyelet hole sits at pivot (0,0,0) and the tag hangs downward along -Y!
	tag_front.rotation_degrees.z = -90.0
	tag_front.position = Vector3(0.0, -0.042, 0.0018)
	pivot.add_child(tag_front)

	var tag_back := MeshInstance3D.new()
	var qb := QuadMesh.new()
	qb.size = Vector2(0.082, 0.041)
	qb.material = tag_mat
	tag_back.mesh = qb
	tag_back.rotation_degrees = Vector3(0.0, 180.0, 90.0)
	tag_back.position = Vector3(0.0, -0.042, -0.0018)
	pivot.add_child(tag_back)

	# Tiny stitched fabric cord loop connecting tag eyelet to plushie seam
	var cord := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(0.004, 0.012, 0.004)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.95, 0.15, 0.55)
	cbm.material = cmat
	cord.mesh = cbm
	cord.position = Vector3(0.0, -0.004, 0.0)
	pivot.add_child(cord)

	_visual_root.add_child(pivot)

	_limbs.append({
		"name": "AlicePlushTag",
		"pivot": pivot,
		"joint": joint_pos,
		"bias": Vector3(0.68, -0.72, 0.05).normalized(),
		"dir": Vector3(0.68, -0.72, 0.05).normalized(),
		"vel": Vector3.ZERO,
		"stiff": 44.0,
		"damp": 8.4,
		"len": 0.082,
		"rad": 0.018,
		"is_tag": true,
	})


func set_held(held: bool) -> void:
	is_held = held
	if held:
		freeze = true
		collision_layer = 0
		collision_mask = 0
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
	else:
		collision_layer = 4 | 8
		collision_mask = 1 | 8
		freeze = false
		sleeping = false
		# Gentle gravity release settle!
		linear_velocity = Vector3(0.0, -0.18, 0.0)
		angular_velocity = Vector3(randf_range(-0.35, 0.35), randf_range(-0.25, 0.25), randf_range(-0.35, 0.35))


func trigger_squeeze() -> void:
	_squeeze_t = 1.0
	# Give the limp limbs a cute little wiggle impulse when squeezed!
	for l in _limbs:
		l["vel"] = (l["vel"] as Vector3) + Vector3(randf_range(-2.4, 2.4), 1.8, randf_range(-2.4, 2.4))


func _ready() -> void:
	_prev_world_pos = global_position


func _resolve_body_collision(joint: Vector3, cur_dir: Vector3, vel: Vector3, limb_len: float, limb_rad: float, outward_bias: Vector3) -> Array:
	"""Analytical multi-point capsule/sphere exclusion against the plushie's torso & head so floppy limbs
	and the sewn 'Alice' tag slide naturally around the body with ZERO clipping at any 360-degree rotation!"""
	# Plushie torso + head exclusion spheres in _visual_root local space (matches all 5 plushie GLBs!)
	const BODY_SPHERES := [
		[Vector3(0.0, -0.032, 0.0), 0.104], # Plump torso core
		[Vector3(0.0,  0.142, 0.0), 0.114], # Big cute plushie head
	]
	var dir := cur_dir.normalized()
	var v := vel

	# Check 3 points along the limb (mid, upper-tip, tip) across 2 solver iterations for rock-solid zero-clipping!
	for _iter in range(2):
		for frac_v in [0.45, 0.75, 1.0]:
			var seg_len: float = limb_len * float(frac_v)
			var pt: Vector3 = joint + dir * seg_len
			for sp in BODY_SPHERES:
				var c: Vector3 = sp[0]
				var min_d: float = float(sp[1]) + limb_rad
				var diff: Vector3 = pt - c
				var dist: float = diff.length()
				if dist < min_d:
					var push_n: Vector3 = diff / dist if dist > 0.0005 else outward_bias
					var pushed_pt: Vector3 = c + push_n * min_d
					var new_vec: Vector3 = pushed_pt - joint
					if new_vec.length_squared() > 0.0001:
						dir = new_vec.normalized()
					# Remove inward velocity component along collision normal so limb rests smoothly on the body!
					var vn: float = v.dot(push_n)
					if vn < 0.0:
						v -= push_n * vn * 1.15
					pt = joint + dir * seg_len

	# Re-project velocity onto unit sphere tangent
	v -= dir * v.dot(dir)
	return [dir, v]


func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0001:
		return

	# Squishy squeeze animation
	if _squeeze_t > 0.0:
		_squeeze_t = maxf(0.0, _squeeze_t - dt * 5.2)
		var sq := sin(_squeeze_t * PI) * 0.16
		_visual_root.scale = Vector3(_base_scale * (1.0 + sq), _base_scale * (1.0 - sq), _base_scale * (1.0 + sq))
	else:
		_visual_root.scale = Vector3.ONE * _base_scale

	# Compute translational inertia so moving/dropping the plushie makes limbs swing naturally!
	var cur_pos := global_position
	var cur_vel := (cur_pos - _prev_world_pos) / dt
	var accel := (cur_vel - _prev_world_vel) / dt
	_prev_world_pos = cur_pos
	_prev_world_vel = cur_vel.clamp(Vector3(-8, -8, -8), Vector3(8, 8, 8))
	var inertia_world := (-accel * 0.045).clamp(Vector3(-0.65, -0.65, -0.65), Vector3(0.65, 0.65, 0.65))

	# Transform world gravity (+ inertia) into the plushie's local coordinate frame!
	var inv_basis := global_transform.basis.inverse()
	var local_grav := (inv_basis * (Vector3.DOWN + inertia_world)).normalized()

	for l in _limbs:
		var pivot: Node3D = l["pivot"]
		var joint: Vector3 = l["joint"]
		var bias: Vector3 = l["bias"]
		var limb_len: float = float(l["len"])
		var limb_rad: float = float(l["rad"])
		# Strong downward gravity (92%) + gentle outward drape (12%) — real body collision prevents all clipping!
		var target_dir := (local_grav * 0.92 + bias * 0.12).normalized()
		var cur_dir: Vector3 = l["dir"]
		var vel: Vector3 = l["vel"]
		var stiff: float = float(l["stiff"])
		var damp: float = float(l["damp"])

		# Geodesic angle-proportional spherical pendulum so limbs immediately drop limp even when inverted!
		var ang := cur_dir.angle_to(target_dir)
		var tangent := target_dir - cur_dir * cur_dir.dot(target_dir)
		var tan_dir := Vector3.ZERO
		if tangent.length_squared() > 0.0004:
			tan_dir = tangent.normalized()
		elif ang > 0.05:
			var nudge := bias - cur_dir * cur_dir.dot(bias)
			tan_dir = nudge.normalized() if nudge.length_squared() > 0.0004 else Vector3.RIGHT
		vel += (tan_dir * (ang * stiff) - vel * damp) * dt
		cur_dir = (cur_dir + vel * dt).normalized()
		vel -= cur_dir * vel.dot(cur_dir)

		# Enforce solid torso & head collision so limbs & tag drape cleanly around the plushie with ZERO clipping!
		var resolved := _resolve_body_collision(joint, cur_dir, vel, limb_len, limb_rad, bias)
		cur_dir = resolved[0]
		vel = resolved[1]

		l["dir"] = cur_dir
		l["vel"] = vel

		# Smooth twist-free orientation so local -Y points straight along cur_dir (limp downward!)
		var up_axis := -cur_dir
		var prev_x := pivot.basis.x.normalized()
		if absf(up_axis.dot(prev_x)) > 0.94:
			prev_x = Vector3.RIGHT if absf(up_axis.dot(Vector3.RIGHT)) < 0.94 else Vector3.FORWARD
		var z_axis := prev_x.cross(up_axis).normalized()
		var x_axis := up_axis.cross(z_axis).normalized()
		pivot.basis = Basis(x_axis, up_axis, z_axis).orthonormalized()
