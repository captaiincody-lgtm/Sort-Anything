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
	collision_layer = 4
	collision_mask = 1 | 4
	mass = 0.65
	gravity_scale = 1.0
	linear_damp = 1.4
	angular_damp = 2.4
	can_sleep = true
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

	# Articulated limp arms (pivoting from shoulder sockets!)
	_add_floppy_limb("ArmL", arm_glb, Vector3(-0.095, 0.005, 0.005), Vector3(-0.34, -0.88, 0.12), 38.0, 7.6)
	_add_floppy_limb("ArmR", arm_glb, Vector3(0.095, 0.005, 0.005), Vector3(0.34, -0.88, 0.12), 38.0, 7.6)

	# Articulated limp legs (pivoting from hip sockets!)
	_add_floppy_limb("LegL", leg_glb, Vector3(-0.056, -0.115, 0.015), Vector3(-0.18, -0.92, 0.22), 34.0, 7.0)
	_add_floppy_limb("LegR", leg_glb, Vector3(0.056, -0.115, 0.015), Vector3(0.18, -0.92, 0.22), 34.0, 7.0)

	# Optional long floppy bunny ears!
	if ear_glb != "":
		_add_floppy_limb("EarL", ear_glb, Vector3(-0.068, 0.215, -0.012), Vector3(-0.44, -0.82, -0.12), 30.0, 6.4)
		_add_floppy_limb("EarR", ear_glb, Vector3(0.068, 0.215, -0.012), Vector3(0.44, -0.82, -0.12), 30.0, 6.4)

	# Woven cream & hot-pink fabric name tag reading "ALICE ♥" sewn onto the side!
	_add_alice_name_tag(Vector3(0.095, -0.082, -0.018))


func _add_floppy_limb(
	limb_name: String,
	glb_path: String,
	joint_pos: Vector3,
	outward_bias: Vector3,
	stiffness: float,
	damping: float
) -> void:
	var pivot := Node3D.new()
	pivot.name = limb_name
	pivot.position = joint_pos
	var mesh := AssetHelper.instantiate_glb(glb_path, Vector3.ONE)
	pivot.add_child(mesh)
	_visual_root.add_child(pivot)
	_limbs.append({
		"pivot": pivot,
		"bias": outward_bias.normalized(),
		"dir": outward_bias.normalized(),
		"vel": Vector3.ZERO,
		"stiff": stiffness,
		"damp": damping,
	})


func _add_alice_name_tag(joint_pos: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.name = "AlicePlushTag"
	pivot.position = joint_pos

	var tag_mat := AssetHelper.make_pixel_material("res://assets/textures/props/tag_alice.png", 0.85)
	tag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tag_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.072, 0.036, 0.004)
	bm.material = tag_mat
	tag_mi.mesh = bm
	tag_mi.position = Vector3(0.036, -0.012, 0.0)
	pivot.add_child(tag_mi)
	_visual_root.add_child(pivot)

	_limbs.append({
		"pivot": pivot,
		"bias": Vector3(0.65, -0.75, 0.0).normalized(),
		"dir": Vector3(0.65, -0.75, 0.0).normalized(),
		"vel": Vector3.ZERO,
		"stiff": 42.0,
		"damp": 8.2,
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
		collision_layer = 4
		collision_mask = 1 | 4
		freeze = false
		sleeping = false
		# Gentle gravity release drop!
		linear_velocity = Vector3(0.0, -0.25, 0.0)
		angular_velocity = Vector3(randf_range(-1.2, 1.2), randf_range(-1.0, 1.0), randf_range(-1.2, 1.2))


func trigger_squeeze() -> void:
	_squeeze_t = 1.0
	# Give the limp limbs a cute little wiggle impulse when squeezed!
	for l in _limbs:
		l["vel"] = (l["vel"] as Vector3) + Vector3(randf_range(-2.6, 2.6), 1.9, randf_range(-2.6, 2.6))


func _ready() -> void:
	_prev_world_pos = global_position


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
		var bias: Vector3 = l["bias"]
		# Strong downward gravity (90%) + subtle outward drape (16%) so arms, legs, ears & tag
		# fall visibly limp toward the floor at any orientation without clipping straight into the torso!
		var target_dir := (local_grav * 0.90 + bias * 0.16).normalized()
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
