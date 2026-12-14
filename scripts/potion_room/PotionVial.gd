class_name PotionVial
extends RigidBody3D

## Interactive 3D Physics-Enabled Layered Glass Apothecary Potion Vial!
##  - Seamless continuous sloshing liquid shader (ZERO segmented cylinder bands!)
##  - Cork lid permanently sealed on every vial (never spills!)
##  - RigidBody3D with gravity & tipping: frozen when resting neatly on shelves (0 physics overhead
##    even with 1,000+ vials!), wakes up with realistic tumbling & sloshing when knocked by Mochi
##    or launched by the Evil Wizard's tornado!

const MAX_LAYERS := 6
const LIQUID_SHADER_PATH := "res://assets/shaders/potion_liquid.gdshader"

var shape_idx: int = 2
var shape_id: String = "cylinder"
var shape_name: String = "Erlenmeyer Conical Flask"
var max_layers: int = 4
var layers: Array[int] = [] # Bottom -> Top potion type indices (0..7)
var home_position: Vector3 = Vector3.ZERO
var is_held: bool = false
var is_table_vial: bool = false

var _liquid_mat: ShaderMaterial = null
var _liquid_node: Node3D = null
var _purified_particles: CPUParticles3D = null
var _hover_ring: MeshInstance3D = null
var _hint_ring: MeshInstance3D = null
var _dose_label: Label3D = null
var _visual_root: Node3D = null

var _settle_timer: float = 0.0
var _slosh_tilt: Vector2 = Vector2.ZERO
var _slosh_vel: Vector2 = Vector2.ZERO
var _wave_t: float = 0.0
var _clink_cd: float = 0.0


func setup(initial_layers: Array[int], world_pos: Vector3, p_shape_idx: int = 2, p_is_table: bool = false) -> void:
	shape_idx = clampi(p_shape_idx, 0, PotionCatalog.VIAL_SHAPES.size() - 1)
	var sdef := PotionCatalog.get_shape_def(shape_idx)
	shape_id = str(sdef["id"])
	shape_name = str(sdef["name"])
	max_layers = int(sdef["capacity"])
	is_table_vial = p_is_table

	position = world_pos
	home_position = world_pos
	collision_layer = 4
	collision_mask = 1
	mass = 0.35
	linear_damp = 0.55
	angular_damp = 1.2
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	set_physics_process(false)
	set_meta("potion_vial", self)
	set_meta("footstep_surface", "vial")

	var col_h: float = float(sdef["col_h"])
	var col_r: float = float(sdef["col_r"])
	var col := CollisionShape3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = col_r * 0.92
	cap.height = col_h
	col.shape = cap
	col.position = Vector3(0.0, col_h * 0.5, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Clear glass bottle with permanent cork lid
	var glb_path: String = str(sdef["glb"])
	if not ResourceLoader.exists(glb_path):
		glb_path = "res://assets/models/potions/potion_vial.glb"
	var glass := AssetHelper.instantiate_glb(glb_path, Vector3.ONE)
	_visual_root.add_child(glass)

	# Single continuous interior liquid volume driven by seamless sloshing shader!
	var liq_path: String = str(sdef.get("liquid_glb", ""))
	if liq_path != "" and ResourceLoader.exists(liq_path):
		_liquid_node = AssetHelper.instantiate_glb(liq_path, Vector3.ONE)
		_liquid_mat = ShaderMaterial.new()
		if ResourceLoader.exists(LIQUID_SHADER_PATH):
			_liquid_mat.shader = load(LIQUID_SHADER_PATH)
		_liquid_mat.set_shader_parameter("max_layers", max_layers)
		_liquid_mat.set_shader_parameter("y_min", float(sdef.get("liq_y_min", 0.015)))
		_liquid_mat.set_shader_parameter("y_max", float(sdef.get("liq_y_max", 0.24)))
		_apply_shader_recursive(_liquid_node, _liquid_mat)
		_visual_root.add_child(_liquid_node)

	# Crisp Aim Hover Ring at base
	_hover_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.062
	tm.outer_radius = 0.084
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.88, 0.55)
	tm.material = rmat
	_hover_ring.mesh = tm
	_hover_ring.position = Vector3(0.0, 0.014, 0.0)
	_hover_ring.visible = false
	_visual_root.add_child(_hover_ring)

	# Subtle Matching-Destination Hint Ring
	_hint_ring = MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.056
	hm.outer_radius = 0.072
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color(0.42, 0.96, 0.64, 0.85)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.material = hmat
	_hint_ring.mesh = hm
	_hint_ring.position = Vector3(0.0, 0.010, 0.0)
	_hint_ring.visible = false
	_visual_root.add_child(_hint_ring)

	# QOL Dose Capacity Indicator right above the cork (visible up close <= 3.0m)
	_dose_label = Label3D.new()
	_dose_label.position = Vector3(0.0, float(sdef["badge_y"]), 0.0)
	_dose_label.font_size = 18
	_dose_label.pixel_size = 0.0022
	_dose_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dose_label.modulate = Color(1.0, 0.94, 0.80)
	_dose_label.outline_modulate = Color(0.14, 0.07, 0.04)
	_dose_label.outline_size = 6
	_dose_label.shaded = false
	_dose_label.visibility_range_end = 3.0
	_dose_label.visibility_range_end_margin = 0.5
	_visual_root.add_child(_dose_label)

	layers.clear()
	for i in range(mini(initial_layers.size(), max_layers)):
		layers.append(initial_layers[i])
	refresh_visuals()


func _apply_shader_recursive(node: Node, smat: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = smat
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_apply_shader_recursive(c, smat)


func knock_over(impulse: Vector3, spin: Vector3 = Vector3.ZERO) -> void:
	"""Wakes gravity & rigid-body physics so the vial tips, tumbles & sloshes realistically!"""
	if is_held:
		return
	freeze = false
	sleeping = false
	set_physics_process(true)
	_settle_timer = 5.5
	apply_central_impulse(impulse)
	if spin.length_squared() > 0.0001:
		apply_torque_impulse(spin)
	else:
		apply_torque_impulse(Vector3(randf_range(-0.08, 0.08), randf_range(-0.04, 0.04), randf_range(-0.08, 0.08)))


func _physics_process(delta: float) -> void:
	if is_held or freeze:
		set_physics_process(false)
		return
	_wave_t += delta
	_clink_cd = maxf(0.0, _clink_cd - delta)

	# Keep vials safely inside the library room bounds
	if global_position.y < 0.01:
		global_position.y = 0.02
		if linear_velocity.y < -0.8 and _clink_cd <= 0.0:
			_clink_cd = 0.35
			SoundManager.play_sfx("jar_clink", randf_range(1.12, 1.38), -11.0)
	global_position.x = clampf(global_position.x, -7.8, 7.8)
	global_position.z = clampf(global_position.z, -7.2, 7.8)

	# Drive liquid slosh from real 3D tilt + linear velocity!
	if _liquid_mat:
		var local_up := global_basis.inverse() * Vector3.UP
		var target_slosh := Vector2(-local_up.x * 0.55, -local_up.z * 0.55) + Vector2(linear_velocity.x, linear_velocity.z) * 0.08
		target_slosh = target_slosh.limit_length(0.65)
		var accel := (target_slosh - _slosh_tilt) * 42.0 - _slosh_vel * 6.5
		_slosh_vel += accel * delta
		_slosh_tilt += _slosh_vel * delta
		_liquid_mat.set_shader_parameter("slosh_tilt", _slosh_tilt)
		_liquid_mat.set_shader_parameter("wave_time", _wave_t)

	_settle_timer -= delta
	if _settle_timer <= 0.0 and linear_velocity.length_squared() < 0.02 and angular_velocity.length_squared() < 0.04:
		freeze = true
		set_physics_process(false)


func stand_upright_at(pos: Vector3) -> void:
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_position = pos
	rotation = Vector3.ZERO
	set_physics_process(false)
	if _liquid_mat:
		_slosh_tilt = Vector2.ZERO
		_slosh_vel = Vector2.ZERO
		_liquid_mat.set_shader_parameter("slosh_tilt", Vector2.ZERO)


func is_empty() -> bool:
	return layers.is_empty()


func is_full() -> bool:
	return layers.size() >= max_layers


func free_space() -> int:
	return maxi(0, max_layers - layers.size())


func top_color() -> int:
	return layers[layers.size() - 1] if not layers.is_empty() else -1


func top_run_count() -> int:
	if layers.is_empty():
		return 0
	var c := top_color()
	var n := 0
	for i in range(layers.size() - 1, -1, -1):
		if layers[i] == c:
			n += 1
		else:
			break
	return n


func is_single_color() -> bool:
	if layers.is_empty():
		return false
	var first := layers[0]
	for t in layers:
		if t != first:
			return false
	return true


func is_purified() -> bool:
	return layers.size() >= max_layers and is_single_color()


func can_receive_from(src: PotionVial) -> bool:
	if src == null or src == self or src.is_empty() or is_full():
		return false
	if is_empty():
		return true
	return top_color() == src.top_color()


func preview_pour_count(src: PotionVial) -> int:
	if not can_receive_from(src):
		return 0
	return mini(src.top_run_count(), free_space())


func pour_from(src: PotionVial) -> int:
	if not can_receive_from(src):
		return 0
	var c := src.top_color()
	var poured := 0
	while not src.is_empty() and src.top_color() == c and not is_full():
		src.layers.pop_back()
		layers.append(c)
		poured += 1
	src.refresh_visuals()
	refresh_visuals()
	return poured


func empty_all() -> void:
	layers.clear()
	refresh_visuals()


func set_hovered(active: bool, ring_color: Color = Color(1.0, 0.90, 0.58)) -> void:
	if _hover_ring:
		_hover_ring.visible = active
		if active and _hover_ring.mesh and _hover_ring.mesh.material is StandardMaterial3D:
			(_hover_ring.mesh.material as StandardMaterial3D).albedo_color = ring_color


func set_valid_target_hint(active: bool, hint_color: Color = Color(0.45, 0.98, 0.66, 0.85)) -> void:
	if _hint_ring:
		_hint_ring.visible = active and not is_held
		if active and _hint_ring.mesh and _hint_ring.mesh.material is StandardMaterial3D:
			(_hint_ring.mesh.material as StandardMaterial3D).albedo_color = hint_color


func set_held_state(held: bool) -> void:
	is_held = held
	visible = not held
	collision_layer = 0 if held else 4
	if held:
		freeze = true
		set_physics_process(false)
		set_hovered(false)
		set_valid_target_hint(false)


func format_dose_pips() -> String:
	var s := ""
	for i in range(max_layers):
		s += "●" if i < layers.size() else "○"
	return s


func _ensure_purified_particles() -> void:
	if _purified_particles != null:
		return
	var sdef := PotionCatalog.get_shape_def(shape_idx)
	_purified_particles = CPUParticles3D.new()
	_purified_particles.position = Vector3(0.0, float(sdef["col_h"]) * 0.72, 0.0)
	_purified_particles.amount = 8
	_purified_particles.lifetime = 0.9
	_purified_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_purified_particles.emission_sphere_radius = 0.06
	_purified_particles.direction = Vector3(0.0, 1.0, 0.0)
	_purified_particles.spread = 36.0
	_purified_particles.gravity = Vector3(0.0, 0.30, 0.0)
	_purified_particles.initial_velocity_min = 0.10
	_purified_particles.initial_velocity_max = 0.22
	var spm := SphereMesh.new()
	spm.radius = 0.009
	spm.radial_segments = 6
	spm.rings = 4
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.albedo_color = Color.WHITE
	spm.material = spmat
	_purified_particles.mesh = spm
	_purified_particles.emitting = false
	_visual_root.add_child(_purified_particles)


func refresh_visuals() -> void:
	var pure := is_purified()
	if _liquid_node and _liquid_mat:
		_liquid_node.visible = not layers.is_empty()
		var fill := float(layers.size()) / float(maxi(1, max_layers))
		_liquid_mat.set_shader_parameter("fill_fraction", fill)
		_liquid_mat.set_shader_parameter("layer_count", layers.size())
		_liquid_mat.set_shader_parameter("glow_strength", 1.15 if pure else 0.70)
		for i in range(6):
			var c := PotionCatalog.get_color(layers[mini(i, layers.size() - 1)]) if not layers.is_empty() else Color.WHITE
			_liquid_mat.set_shader_parameter("col%d" % i, c)

	if _dose_label:
		if pure:
			_dose_label.text = "★ %d/%d" % [layers.size(), max_layers]
			_dose_label.modulate = PotionCatalog.get_color(layers[0]).lerp(Color.WHITE, 0.45)
		elif is_empty():
			_dose_label.text = "0/%d" % max_layers
			_dose_label.modulate = Color(0.84, 0.80, 0.74, 0.85)
		else:
			_dose_label.text = "%d/%d" % [layers.size(), max_layers]
			_dose_label.modulate = Color(1.0, 0.94, 0.80)

	if pure:
		_ensure_purified_particles()
		_purified_particles.emitting = true
		var pcol := PotionCatalog.get_color(layers[0]).lerp(Color.WHITE, 0.35)
		(_purified_particles.mesh.material as StandardMaterial3D).albedo_color = pcol
	elif _purified_particles != null:
		_purified_particles.emitting = false
