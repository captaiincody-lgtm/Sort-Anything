class_name FirstPersonController
extends CharacterBody3D

## Cozy First-Person Controller with smooth crouch, subtle headbob, held Pumpkin Bucket viewmodel,
## and interaction raycast.

@export var base_walk_speed: float = 4.6
@export var sprint_multiplier: float = 1.55
@export var jump_velocity: float = 4.5
@export var gravity: float = 13.5
@export var standing_eye_y: float = 1.58
@export var crouch_eye_y: float = 0.92
@export var show_bucket: bool = false

var input_locked: bool = false

var head: Node3D
var camera: Camera3D
var bucket_pivot: Node3D
var bucket_fill_mesh: MeshInstance3D
var _pitch: float = 0.0
var _bob_t: float = 0.0
var _bucket_kick: float = 0.0
var _bucket_base_pos := Vector3(0.36, -0.34, -0.58)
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
	camera.far = 120.0
	camera.current = true
	head.add_child(camera)

	# Held Trick-or-Treat Pumpkin Bucket viewmodel (shown inside Candy Room!)
	bucket_pivot = Node3D.new()
	bucket_pivot.name = "BucketPivot"
	bucket_pivot.position = _bucket_base_pos
	bucket_pivot.visible = show_bucket
	camera.add_child(bucket_pivot)

	var bucket_model := AssetHelper.instantiate_glb("res://assets/models/props/pumpkin_bucket.glb", Vector3(0.75, 0.75, 0.75))
	bucket_model.rotation_degrees = Vector3(10.0, 155.0, -6.0)
	bucket_pivot.add_child(bucket_model)

	# Colorful visual candy mound rising inside the held bucket as you fill it!
	bucket_fill_mesh = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.105
	sph.height = 0.12
	sph.radial_segments = 10
	sph.rings = 5
	bucket_fill_mesh.mesh = sph
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(1.0, 0.45, 0.72)
	fill_mat.roughness = 0.35
	bucket_fill_mesh.material_override = fill_mat
	bucket_fill_mesh.position = Vector3(0.0, 0.06, 0.0)
	bucket_fill_mesh.visible = false
	bucket_pivot.add_child(bucket_fill_mesh)


	call_deferred("set_mouse_captured", true)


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

	# Ensure any click inside the game window immediately captures the mouse if not yet captured!
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := GameState.mouse_sensitivity
		rotate_y(-mm.relative.x * sens)
		_pitch = clampf(_pitch - mm.relative.y * sens, deg_to_rad(-82.0), deg_to_rad(82.0))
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
	if is_on_floor() and horiz_speed > 0.4:
		_bob_t += delta * horiz_speed * 2.1
	else:
		_bob_t = lerpf(_bob_t, 0.0, delta * 4.0)

	var bob_y := sin(_bob_t) * 0.025 if horiz_speed > 0.4 else 0.0
	var bob_x := cos(_bob_t * 0.5) * 0.015 if horiz_speed > 0.4 else 0.0
	head.position = Vector3(bob_x, _eye_y + bob_y, 0.0)

	# Animate held pumpkin bucket bounce & sway
	if bucket_pivot.visible:
		_bucket_kick = lerpf(_bucket_kick, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		bucket_pivot.position = _bucket_base_pos + Vector3(
			-bob_x * 0.8,
			-absf(bob_y) * 0.6 + _bucket_kick * 0.045,
			_bucket_kick * 0.04
		)


func pulse_bucket(amount: float = 1.0) -> void:
	_bucket_kick = clampf(_bucket_kick + amount * 0.55, 0.0, 1.3)


func update_bucket_visual(fill_ratio: float, accent_color: Color) -> void:
	if not bucket_fill_mesh:
		return
	bucket_fill_mesh.visible = fill_ratio > 0.01
	if bucket_fill_mesh.visible:
		bucket_fill_mesh.position.y = lerpf(0.06, 0.16, clampf(fill_ratio, 0.0, 1.0))
		var sc := lerpf(0.75, 1.15, clampf(fill_ratio, 0.0, 1.0))
		bucket_fill_mesh.scale = Vector3(sc, sc * 0.85, sc)
		var mat := bucket_fill_mesh.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = accent_color


func get_bucket_world_position() -> Vector3:
	if bucket_pivot and bucket_pivot.visible:
		return bucket_pivot.global_position + Vector3(0.0, 0.12, 0.0)
	return camera.global_position + (-camera.global_transform.basis.z * 0.45) + Vector3(0.25, -0.25, 0.0)


func get_aim_ray(max_dist: float = 4.8) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var origin := camera.global_position
	var dir := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	query.collide_with_bodies = true
	return space.intersect_ray(query)
