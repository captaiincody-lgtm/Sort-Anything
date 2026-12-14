class_name EvilWizardEvent
extends Node3D

## Evil Wizard Chaos Event for the Alchemist's Potion Library!
##  - If Alice has NOT bought the Pack of Cigarettes:
##      The Evil Wizard teleports in, cackles, and summons a swirling purple arcane tornado that
##      picks up ~half the loose potions in the room, swirls them around, scrambles their dose layers,
##      and launches them tumbling across the floor!
##  - If Alice HAS bought the Pack of Cigarettes:
##      He walks straight over to the little wooden table by the door, lights a cigarette with glowing
##      cherry & rising smoke, takes a relaxed drag, sighs contentedly, and leaves peacefully!

signal wizard_arrived(smoked_instead: bool)
signal wizard_tornado_finished(scrambled_count: int)
signal wizard_left(peaceful: bool)

enum Phase { IDLE, ENTERING, CASTING_TORNADO, WALK_TO_CIGS, SMOKING, LEAVING }

var phase: Phase = Phase.IDLE
var _wiz_node: Node3D = null
var _tornado_node: Node3D = null
var _smoke_particles: CPUParticles3D = null
var _cig_prop: MeshInstance3D = null

var _vials_ref: Array[PotionVial] = []
var _door_table_pos: Vector3 = Vector3(1.45, 0.0, 7.65)
var _caught_vials: Array[PotionVial] = []
var _caught_angles: Array[float] = []
var _caught_radii: Array[float] = []
var _caught_heights: Array[float] = []
var _timer: float = 0.0
var _smoked_peacefully: bool = false
var _rng := RandomNumberGenerator.new()


func setup(vials_ref: Array[PotionVial], door_table_pos: Vector3) -> void:
	_vials_ref = vials_ref
	_door_table_pos = door_table_pos
	_rng.randomize()

	_wiz_node = AssetHelper.instantiate_glb("res://assets/models/potions/evil_wizard.glb", Vector3(1.08, 1.08, 1.08))
	_wiz_node.visible = false
	add_child(_wiz_node)

	# Glowing cigarette held when smoking peacefully
	_cig_prop = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.006
	cm.bottom_radius = 0.006
	cm.height = 0.085
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.96, 0.94, 0.90)
	cmat.emission_enabled = true
	cmat.emission = Color(1.0, 0.36, 0.08)
	cmat.emission_energy_multiplier = 1.6
	cm.material = cmat
	_cig_prop.mesh = cm
	_cig_prop.position = Vector3(-0.22, 1.24, -0.26)
	_cig_prop.rotation_degrees = Vector3(82.0, 0.0, 14.0)
	_cig_prop.visible = false
	_wiz_node.add_child(_cig_prop)

	# Rising cigarette smoke particles
	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.position = Vector3(-0.22, 1.28, -0.30)
	_smoke_particles.amount = 14
	_smoke_particles.lifetime = 1.6
	_smoke_particles.direction = Vector3(0.0, 1.0, 0.0)
	_smoke_particles.spread = 18.0
	_smoke_particles.gravity = Vector3(0.0, 0.28, 0.0)
	_smoke_particles.initial_velocity_min = 0.16
	_smoke_particles.initial_velocity_max = 0.36
	var sm := SphereMesh.new()
	sm.radius = 0.028
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.84, 0.84, 0.90, 0.42)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	_smoke_particles.mesh = sm
	_smoke_particles.emitting = false
	_wiz_node.add_child(_smoke_particles)

	# Arcane violet swirling tornado funnel mesh!
	_tornado_node = Node3D.new()
	_tornado_node.position = Vector3(0.0, 0.0, 0.0)
	_tornado_node.visible = false
	for ri in range(6):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.45 + float(ri) * 0.32
		tm.outer_radius = 0.56 + float(ri) * 0.36
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.68, 0.24, 1.0, 0.34 - float(ri) * 0.035)
		tmat.emission_enabled = true
		tmat.emission = Color(0.76, 0.28, 1.0)
		tmat.emission_energy_multiplier = 2.0
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.material = tmat
		ring.mesh = tm
		ring.position = Vector3(0.0, 0.35 + float(ri) * 0.52, 0.0)
		_tornado_node.add_child(ring)
	add_child(_tornado_node)


func is_active() -> bool:
	return phase != Phase.IDLE


func trigger_visit() -> void:
	if phase != Phase.IDLE:
		return
	_smoked_peacefully = GameState.has_wizard_cigarettes()
	_wiz_node.visible = true
	_cig_prop.visible = false
	_smoke_particles.emitting = false
	_tornado_node.visible = false

	if _smoked_peacefully:
		_wiz_node.position = Vector3(0.45, 0.0, 7.25)
		_wiz_node.rotation_degrees.y = 0.0
		phase = Phase.WALK_TO_CIGS
		_timer = 1.6
		wizard_arrived.emit(true)
	else:
		_wiz_node.position = Vector3(0.0, 0.0, 0.0)
		_wiz_node.rotation_degrees.y = 0.0
		SoundManager.play_sfx("wizard_laugh", 1.0, -2.5)
		phase = Phase.ENTERING
		_timer = 1.25
		wizard_arrived.emit(false)


func _start_tornado() -> void:
	phase = Phase.CASTING_TORNADO
	_timer = 3.8
	_tornado_node.visible = true
	SoundManager.play_sfx("wizard_tornado", 1.0, -2.0)

	# Pick up ~half of the non-held, non-empty vials in the room (smoothly swirling up to 80 visually
	# while scrambling the potion contents of ~50% of the room's unpurified vials!)
	_caught_vials.clear()
	_caught_angles.clear()
	_caught_radii.clear()
	_caught_heights.clear()

	var eligible: Array[PotionVial] = []
	for v in _vials_ref:
		if is_instance_valid(v) and not v.is_held and not v.is_empty():
			eligible.append(v)

	# Shuffle eligible list
	for i in range(eligible.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := eligible[i]
		eligible[i] = eligible[j]
		eligible[j] = tmp

	var target_half := maxi(1, int(eligible.size() / 2))
	var pool_colors: Array[int] = []
	var affected: Array[PotionVial] = []
	for i in range(mini(target_half, eligible.size())):
		var v := eligible[i]
		affected.append(v)
		for c in v.layers:
			pool_colors.append(c)

	# Scramble dose contents across all affected vials!
	for i in range(pool_colors.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool_colors[i]
		pool_colors[i] = pool_colors[j]
		pool_colors[j] = tmp

	var cur := 0
	for i in range(affected.size()):
		var v := affected[i]
		var n := v.layers.size()
		v.layers.clear()
		for _k in range(n):
			if cur < pool_colors.size():
				v.layers.append(pool_colors[cur])
				cur += 1
		v.refresh_visuals()
		# Visually lift & swirl up to 72 vials in the tornado funnel (plus launch them with gravity!)
		if _caught_vials.size() < 72:
			v.freeze = true
			_caught_vials.append(v)
			_caught_angles.append(_rng.randf() * TAU)
			_caught_radii.append(_rng.randf_range(0.65, 2.85))
			_caught_heights.append(_rng.randf_range(0.55, 3.10))


func _release_tornado_vials() -> void:
	_tornado_node.visible = false
	for v in _caught_vials:
		if is_instance_valid(v) and not v.is_held:
			var ang := _rng.randf() * TAU
			var spd := _rng.randf_range(2.2, 5.4)
			v.knock_over(Vector3(cos(ang) * spd, _rng.randf_range(1.4, 3.6), sin(ang) * spd))
	var cnt := _caught_vials.size()
	_caught_vials.clear()
	wizard_tornado_finished.emit(cnt)


func _process(delta: float) -> void:
	if phase == Phase.IDLE:
		return

	match phase:
		Phase.ENTERING:
			_timer -= delta
			_wiz_node.rotation.y += delta * 2.4
			_wiz_node.position.y = absf(sin(_timer * 8.0)) * 0.14
			if _timer <= 0.0:
				_wiz_node.position.y = 0.0
				_start_tornado()

		Phase.CASTING_TORNADO:
			_timer -= delta
			_wiz_node.rotation.y += delta * 5.2
			_tornado_node.rotation.y += delta * 7.5
			for i in range(_caught_vials.size()):
				var v := _caught_vials[i]
				if not is_instance_valid(v) or v.is_held:
					continue
				_caught_angles[i] += delta * (4.8 + float(i % 5) * 0.45)
				var a := _caught_angles[i]
				var r := _caught_radii[i]
				var h := _caught_heights[i] + sin(a * 1.5) * 0.25
				v.global_position = Vector3(cos(a) * r, h, sin(a) * r)
				v.rotation = Vector3(a * 0.9, a * 1.3, a * 0.7)
			if _timer <= 0.0:
				_release_tornado_vials()
				phase = Phase.LEAVING
				_timer = 1.2

		Phase.WALK_TO_CIGS:
			var tgt := Vector3(_door_table_pos.x - 0.55, 0.0, _door_table_pos.z - 0.15)
			var to_t := tgt - _wiz_node.position
			to_t.y = 0.0
			if to_t.length() < 0.14:
				_wiz_node.look_at(Vector3(_door_table_pos.x, 0.0, _door_table_pos.z), Vector3.UP)
				_cig_prop.visible = true
				_smoke_particles.emitting = true
				SoundManager.play_sfx("wizard_smoke_sigh", 1.0, -3.5)
				phase = Phase.SMOKING
				_timer = 4.6
			else:
				var dir := to_t.normalized()
				_wiz_node.position += dir * 1.45 * delta
				_wiz_node.rotation.y = lerp_angle(_wiz_node.rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 8.0, 0.0, 1.0))

		Phase.SMOKING:
			_timer -= delta
			_wiz_node.position.y = sin(_timer * 2.2) * 0.018
			if _timer <= 0.0:
				_cig_prop.visible = false
				_smoke_particles.emitting = false
				phase = Phase.LEAVING
				_timer = 1.0

		Phase.LEAVING:
			_timer -= delta
			_wiz_node.scale = Vector3.ONE * clampf(_timer, 0.02, 1.08)
			_wiz_node.rotation.y += delta * 6.0
			if _timer <= 0.0:
				_wiz_node.visible = false
				_wiz_node.scale = Vector3(1.08, 1.08, 1.08)
				phase = Phase.IDLE
				wizard_left.emit(_smoked_peacefully)
