class_name PetChaosEvent
extends CharacterBody3D

## Barnaby the Zoomies Pup & Mochi the Chaos Cat!
## Periodically busts into the room, does hilarious zoomies through the UNSORTED candy bags & floor,
## scattering loose candies everywhere — NEVER ruins your neatly stacked trays!
## Press [E] near them to pet / toss a Golden Treat for bonus Sugar Coins!

signal pet_arrived(pet_name: String, is_dog: bool)
signal pet_calmed(pet_name: String, bonus_coins: int)
signal pet_left(pet_name: String)

enum PetPhase {
	INACTIVE,
	ZOOMIES,
	PLAYING_WITH_TOY,
	HAPPY_SPIN,
	LEAVING,
}

var phase: PetPhase = PetPhase.INACTIVE
var is_dog: bool = true
var pet_name: String = "Barnaby"

var _candy_manager: CandyManager
var _door_spawn: Vector3 = Vector3(0.0, 0.0, 6.2)
var _cat_tree_pos: Vector3 = Vector3(4.15, 0.0, 5.25)
var _goose_pos: Vector3 = Vector3(-4.65, 0.0, 5.25)
var _waypoints: Array[Vector3] = []
var _wp_idx: int = 0
var _phase_timer: float = 0.0
var _scatter_cd: float = 0.0
var _sound_cd: float = 0.0
var _hop_t: float = 0.0

var _dog_visual: Node3D
var _cat_visual: Node3D
var _active_visual: Node3D
var _tag_label: Label3D
var _hearts: CPUParticles3D
var _collider: CollisionShape3D


func setup(candy_mgr: CandyManager, door_pos: Vector3, cat_tree_pos: Vector3 = Vector3(4.15, 0.0, 5.25), goose_pos: Vector3 = Vector3(-4.65, 0.0, 5.25)) -> void:
	_candy_manager = candy_mgr
	_door_spawn = door_pos
	_cat_tree_pos = cat_tree_pos
	_goose_pos = goose_pos
	collision_layer = 4 # Interactable
	collision_mask = 0
	set_meta("chaos_pet", self)

	_collider = CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.95
	_collider.shape = sph
	_collider.position = Vector3(0.0, 0.52, 0.0)
	_collider.disabled = true
	add_child(_collider)

	_dog_visual = AssetHelper.instantiate_glb("res://assets/models/pets/chaos_dog.glb", Vector3(1.25, 1.25, 1.25))
	_dog_visual.visible = false
	add_child(_dog_visual)

	_cat_visual = AssetHelper.instantiate_glb("res://assets/models/pets/chaos_cat.glb", Vector3(1.25, 1.25, 1.25))
	_cat_visual.visible = false
	add_child(_cat_visual)

	_tag_label = Label3D.new()
	_tag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag_label.font_size = 26
	_tag_label.outline_size = 8
	_tag_label.outline_modulate = Color(0.15, 0.05, 0.22)
	_tag_label.modulate = Color(1.0, 0.90, 0.35)
	_tag_label.pixel_size = 0.0036
	_tag_label.position = Vector3(0.0, 1.05, 0.0)
	_tag_label.visible = false
	add_child(_tag_label)

	# Joyful heart/star burst when petted!
	_hearts = CPUParticles3D.new()
	_hearts.emitting = false
	_hearts.one_shot = true
	_hearts.amount = 28
	_hearts.lifetime = 1.2
	_hearts.explosiveness = 0.85
	_hearts.direction = Vector3(0.0, 1.0, 0.0)
	_hearts.spread = 50.0
	_hearts.initial_velocity_min = 1.8
	_hearts.initial_velocity_max = 3.2
	_hearts.gravity = Vector3(0.0, -2.5, 0.0)
	_hearts.position = Vector3(0.0, 0.65, 0.0)
	var hm := BoxMesh.new()
	hm.size = Vector3(0.07, 0.07, 0.07)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.32, 0.62)
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.35, 0.68)
	hmat.emission_energy_multiplier = 1.6
	hm.material = hmat
	_hearts.mesh = hm
	add_child(_hearts)

	visible = false


func is_active() -> bool:
	return phase != PetPhase.INACTIVE


func is_distracted_by_toy() -> bool:
	return phase == PetPhase.PLAYING_WITH_TOY


func trigger_visit(force_dog: int = -1) -> void:
	if phase != PetPhase.INACTIVE:
		return
	if force_dog == 1:
		is_dog = true
	elif force_dog == 0:
		is_dog = false
	else:
		is_dog = not is_dog

	pet_name = "Barnaby the Zoomies Pup" if is_dog else "Mochi the Chaos Cat"
	_dog_visual.visible = is_dog
	_cat_visual.visible = not is_dog
	_active_visual = _dog_visual if is_dog else _cat_visual

	global_position = _door_spawn
	visible = true
	_collider.disabled = false
	_tag_label.visible = true

	if GameState.has_pet_distraction():
		# Automatically route straight to Barnaby's Stuffed Goose or Mochi's Cat Tree (NO candy chaos!)
		phase = PetPhase.PLAYING_WITH_TOY
		_phase_timer = 14.0
		_sound_cd = 3.2
		_tag_label.text = "%s\n♥ %s! [E] Pet ♥" % [
			"BARNABY" if is_dog else "MOCHI",
			"Playing w/ Goose" if is_dog else "Lounging on Cat Tree"
		]
	else:
		_tag_label.text = "%s!\n[E] Pet / Give Treat!" % ("BARNABY" if is_dog else "MOCHI")
		# Build a wild, funny figure-eight zoomies path right through the overflowing bags!
		_waypoints = [
			Vector3(-1.8, 0.0, 2.2),
			Vector3(1.9, 0.0, 0.8),
			Vector3(-2.4, 0.0, -1.6),
			Vector3(2.2, 0.0, -2.1),
			Vector3(0.0, 0.0, 0.0),
			Vector3(-2.6, 0.0, 1.5),
			Vector3(2.6, 0.0, 1.6),
			Vector3(0.2, 0.0, -2.4),
		]
		_waypoints.shuffle()
		_wp_idx = 0
		phase = PetPhase.ZOOMIES
		_phase_timer = 18.0
		_scatter_cd = 0.25
		_sound_cd = 2.6

	SoundManager.play_sfx("door_open", 1.15, -2.0)
	if is_dog:
		SoundManager.play_sfx("dog_bark", randf_range(0.95, 1.1), 0.0)
	else:
		SoundManager.play_sfx("cat_meow", randf_range(0.95, 1.12), 0.0)

	pet_arrived.emit(pet_name, is_dog)


func pet_and_calm() -> void:
	if phase != PetPhase.ZOOMIES and phase != PetPhase.PLAYING_WITH_TOY:
		return
	phase = PetPhase.HAPPY_SPIN
	_phase_timer = 1.6
	_tag_label.text = "♥ HAPPY %s! ♥" % ("GOOD BOY" if is_dog else "KITTY")
	_hearts.restart()
	_hearts.emitting = true
	SoundManager.play_sfx("pet_happy", 1.0, -1.0)
	var bonus := GameState.get_pet_treat_bonus()
	GameState.add_coins(bonus)
	pet_calmed.emit(pet_name, bonus)


func _physics_process(delta: float) -> void:
	if phase == PetPhase.INACTIVE:
		return

	_hop_t += delta * (14.0 if is_dog else 17.5)

	match phase:
		PetPhase.PLAYING_WITH_TOY:
			_phase_timer -= delta
			_sound_cd -= delta
			var toy_target := (_goose_pos + Vector3(0.45, 0.0, -0.35)) if is_dog else (_cat_tree_pos + Vector3(-0.48, 0.0, -0.32))
			var to_toy := toy_target - global_position
			to_toy.y = 0.0
			if to_toy.length() > 0.22:
				var dir := to_toy.normalized()
				global_position += dir * 4.8 * delta
				rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
				if _active_visual:
					_active_visual.position.y = absf(sin(_hop_t * 0.9)) * 0.16
					_active_visual.rotation.z = sin(_hop_t * 0.5) * 0.08
			else:
				# Happily play right beside the Stuffed Goose or Cat Tree!
				var face_toy := (_goose_pos if is_dog else _cat_tree_pos) - global_position
				rotation.y = lerp_angle(rotation.y, atan2(face_toy.x, face_toy.z), clampf(delta * 8.0, 0.0, 1.0))
				if _active_visual:
					_active_visual.position.y = absf(sin(_hop_t * 0.45)) * (0.12 if is_dog else 0.18)
					_active_visual.rotation.z = sin(_hop_t * 0.35) * 0.10
			if _sound_cd <= 0.0:
				_sound_cd = randf_range(3.6, 5.4)
				SoundManager.play_sfx("pet_happy", randf_range(0.95, 1.12), -6.0)
			if _phase_timer <= 0.0:
				phase = PetPhase.LEAVING
				_tag_label.text = "%s had fun!" % ("Barnaby" if is_dog else "Mochi")

		PetPhase.ZOOMIES:
			_phase_timer -= delta
			_scatter_cd -= delta
			_sound_cd -= delta

			var target := _waypoints[_wp_idx]
			var to_t := target - global_position
			to_t.y = 0.0
			if to_t.length() < 0.45:
				_wp_idx = (_wp_idx + 1) % _waypoints.size()
			else:
				var dir := to_t.normalized()
				var spd := 5.4 if is_dog else 6.2
				global_position += dir * spd * delta
				var yaw := atan2(dir.x, dir.z)
				rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 10.0, 0.0, 1.0))

			# Bouncy playful zoomies hop!
			if _active_visual:
				_active_visual.position.y = absf(sin(_hop_t)) * (0.22 if is_dog else 0.30)
				_active_visual.rotation.z = sin(_hop_t * 0.5) * 0.14

			# Kick up joyful fountains of UNSORTED candy as the pet zooms past bags!
			if _scatter_cd <= 0.0:
				_scatter_cd = 0.42 if is_dog else 0.35
				var kicked := _candy_manager.scatter_unsorted_near(global_position, 2.5, 4.8 if is_dog else 5.5, 55)
				if kicked > 0:
					SoundManager.play_sfx("bag_pour", randf_range(1.15, 1.45), -8.0)

			if _sound_cd <= 0.0:
				_sound_cd = randf_range(2.8, 4.4)
				if is_dog:
					SoundManager.play_sfx("dog_bark", randf_range(0.92, 1.15), -3.0)
				else:
					SoundManager.play_sfx("cat_meow", randf_range(0.95, 1.18), -3.0)

			if _phase_timer <= 0.0:
				phase = PetPhase.LEAVING
				_tag_label.text = "%s is tired!" % ("Barnaby" if is_dog else "Mochi")

		PetPhase.HAPPY_SPIN:
			_phase_timer -= delta
			rotation.y += delta * 10.5
			if _active_visual:
				_active_visual.position.y = absf(sin(_hop_t * 1.2)) * 0.28
				_active_visual.rotation.z = 0.0
			if _phase_timer <= 0.0:
				phase = PetPhase.LEAVING

		PetPhase.LEAVING:
			var to_door := _door_spawn - global_position
			to_door.y = 0.0
			if to_door.length() < 0.5:
				phase = PetPhase.INACTIVE
				visible = false
				_collider.disabled = true
				_tag_label.visible = false
				pet_left.emit(pet_name)
			else:
				var dir := to_door.normalized()
				global_position += dir * 4.5 * delta
				rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
				if _active_visual:
					_active_visual.position.y = absf(sin(_hop_t * 0.8)) * 0.14
