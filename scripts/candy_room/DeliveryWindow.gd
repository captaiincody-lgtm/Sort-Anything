class_name DeliveryWindow
extends Node3D

## Left-Wall Gothic Bedroom Trick-or-Treat Delivery Window + Full 3D Rainy Night Diorama!
## Outside the window:
##  - Wooden front porch extending from the window with posts, railings, overhang & lantern
##  - Rainy moonlit grassy yard, crooked fence, gnarled trees, twinkling stars & glowing Full Moon
##  - Continuous 3D falling rain streaks + occasional dramatic lightning flashes & distant thunder!
##  - An eager Trick-or-Treater Kid occasionally peeks around the window corner anticipating candy!
##  - Place a sealed 100% full Candy Jar on the sill -> Kid runs up, cheers "Thank you!", takes jar,
##    and leaves a gleaming Halloween Trinket for your Binder [Tab]!

signal delivery_started(type_idx: int, kid_name: String, quote: String)
signal trinket_left_on_sill(trinket_info: Dictionary)
signal trinket_picked_up(trinket_info: Dictionary)

enum WinState {
	IDLE,
	KID_ARRIVING,
	KID_HAPPY,
	KID_LEAVING,
	TRINKET_READY,
}

var state: WinState = WinState.IDLE
var current_type_idx: int = -1
var pending_trinket: Dictionary = {}

var _sill_body: StaticBody3D
var _sill_jar_visual: Node3D
var _sill_jar_fill: MeshInstance3D
var _trinket_visual: Node3D
var _trinket_icon: Sprite3D
var _trinket_light: OmniLight3D
var _visitor: WindowVisitor
var _peek_variant := 0

# Exterior atmospheric effects (Rain, Lightning & Peeking Kid!)
var _rain_mmi: MultiMeshInstance3D
var _rain_positions: PackedVector3Array = PackedVector3Array()
var _rain_speeds: PackedFloat32Array = PackedFloat32Array()
var _lightning_light: OmniLight3D
var _lightning_bolt: MeshInstance3D
var _lightning_cd: float = 9.0
var _lightning_flash_t: float = 0.0
var _thunder_delay: float = -1.0

var _peek_cd: float = 6.5
var _peek_timer: float = -1.0
var _peek_side: float = 1.0

# Post-completion horror event: loud lightning flash + silhouette in window (~0.5s) -> climb out onto porch -> 2nd creepy Polaroid on the left!
var _window_shadow: Node3D = null
var _window_shadow_timer: float = -1.0
var _horror_triggered: bool = false
var window_climb_unlocked: bool = false
var _porch_photo_body: StaticBody3D = null

var _world_labels: WorldLabelOverlay = null
var _sill_label_id: int = -1
var _speech_label_id: int = -1

var _state_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(world_labels: WorldLabelOverlay = null) -> void:
	_world_labels = world_labels
	_rng.seed = 103199
	_build_window_architecture()
	_build_outdoor_3d_diorama()
	_build_rain_and_lightning()
	_build_props_and_kids()
	_build_post_completion_porch_secret()


func _build_window_architecture() -> void:
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)
	Hallows.put(self,"valance",Vector3.ZERO)
	var iron_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_iron.png", 0.42)

	var moonlight := OmniLight3D.new()
	moonlight.position = Vector3(0.0, 1.35, -1.8)
	moonlight.light_color = Color(0.62, 0.78, 1.0)
	moonlight.light_energy = 2.0
	moonlight.omni_range = 10.5
	add_child(moonlight)

	# Heavy gothic window frame & mullions
	for part in [
		[Vector3(0.18, 2.05, 0.36), Vector3(-1.02, 0.92, -0.05), dark_wood],
		[Vector3(0.18, 2.05, 0.36), Vector3(1.02, 0.92, -0.05), dark_wood],
		[Vector3(2.26, 0.20, 0.38), Vector3(0.0, 1.98, -0.05), dark_wood],
		[Vector3(0.05, 1.90, 0.05), Vector3(-0.62, 0.92, -0.14), iron_mat],
		[Vector3(0.05, 1.90, 0.05), Vector3(0.62, 0.92, -0.14), iron_mat],
		[Vector3(2.00, 0.05, 0.05), Vector3(0.0, 1.48, -0.14), iron_mat],
	]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		bm.material = part[2]
		mi.mesh = bm
		mi.position = part[1]
		add_child(mi)

	_sill_body = StaticBody3D.new()
	_sill_body.collision_layer = 1 | 4
	_sill_body.set_meta("delivery_window", self)
	var scol := CollisionShape3D.new()
	var sbox := BoxShape3D.new()
	sbox.size = Vector3(2.25, 0.65, 0.85)
	scol.shape = sbox
	scol.position = Vector3(0.0, 0.12, 0.16)
	_sill_body.add_child(scol)

	var sill_mesh := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.32, 0.14, 0.72)
	sm.material = dark_wood
	sill_mesh.mesh = sm
	sill_mesh.position = Vector3(0.0, -0.07, 0.12)
	_sill_body.add_child(sill_mesh)
	add_child(_sill_body)

	if _world_labels != null:
		_sill_label_id = _world_labels.register_label(self, Vector3(0.0, 1.72, 0.22), "TRICK-OR-TREAT WINDOW\nPlace a sealed full Candy Jar on the sill!", 13, Color(0.88, 0.94, 1.0), 8.5, true)


func _build_outdoor_3d_diorama() -> void:
	"""Full 3D Halloween night exterior: wooden porch, grassy yard, crooked fence, gnarled trees, stars & Full Moon!"""
	var porch_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.78, Vector3(4.0, 2.0, 1.0))
	var grass_mat := AssetHelper.make_pixel_material("res://assets/textures/props/grass_night.png", 0.92, Vector3(8.0, 6.0, 1.0))

	# 1. Deep dark Halloween night sky box wrapping outside (-Z)
	var sky_mat := StandardMaterial3D.new()
	sky_mat.albedo_color = Color(0.127, 0.082, 0.28)
	sky_mat.emission_enabled = true
	sky_mat.emission = Color(0.15, 0.094, 0.262)
	sky_mat.emission_energy_multiplier = 0.85
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for wall_def in [
		[Vector3(24.0, 14.0, 0.2), Vector3(0.0, 4.5, -13.5)],
		[Vector3(0.2, 14.0, 15.0), Vector3(-11.8, 4.5, -6.5)],
		[Vector3(0.2, 14.0, 15.0), Vector3(11.8, 4.5, -6.5)],
		[Vector3(24.0, 0.2, 15.0), Vector3(0.0, 11.2, -6.5)],
	]:
		var sw := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = wall_def[0]
		swm.material = sky_mat
		sw.mesh = swm
		sw.position = wall_def[1]
		add_child(sw)

	# 2. Glowing 3D Full Moon + soft atmospheric halo + twinkling stars!
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 1.05
	mm.height = 2.1
	mm.radial_segments = 16
	mm.rings = 10
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.97, 0.84)
	mmat.emission_enabled = true
	mmat.emission = Color(1.0, 0.95, 0.78)
	mmat.emission_energy_multiplier = 2.6
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.material = mmat
	moon.mesh = mm
	moon.position = Vector3(-1.55, 4.17, -12.4)
	add_child(moon)

	var star_mat := StandardMaterial3D.new()
	star_mat.albedo_color = Color(0.92, 0.96, 1.0)
	star_mat.emission_enabled = true
	star_mat.emission = Color(0.90, 0.95, 1.0)
	star_mat.emission_energy_multiplier = 2.2
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for _si in range(32):
		var st := MeshInstance3D.new()
		var stm := BoxMesh.new()
		var sz := _rng.randf_range(0.04, 0.09)
		stm.size = Vector3(sz, sz, sz)
		stm.material = star_mat
		st.mesh = stm
		st.position = Vector3(_rng.randf_range(-8.5, 8.5), _rng.randf_range(1.6, 6.2), _rng.randf_range(-13.0, -12.2))
		add_child(st)

	# 3. Wooden Porch extending right out from under the window sill!
	# Keep the deck and its side rails clear of Pip and Cheddar behind this wall.
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(3.8, 0.16, 2.75)
	dm.material = porch_wood
	deck.mesh = dm
	deck.position = Vector3(0.0, -0.98, -1.52)
	add_child(deck)

	# Porch roof overhang above window
	var overhang := MeshInstance3D.new()
	var om := BoxMesh.new()
	om.size = Vector3(4.08, 0.16, 2.95)
	om.material = porch_wood
	overhang.mesh = om
	overhang.position = Vector3(0.0, 2.45, -1.62)
	overhang.rotation_degrees.x = 7.0
	add_child(overhang)

	# Porch posts & wooden railing + balusters
	for px in [-1.81, -1.02, 1.02, 1.81]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.16, 3.35, 0.16)
		pm.material = porch_wood
		post.mesh = pm
		post.position = Vector3(px, 0.72, -2.78)
		add_child(post)

	# Front railing top & bottom rails (gap in center for porch steps!)
	for rx in [-1.415, 1.415]:
		for ry in [-0.18, -0.78]:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(0.79, 0.08, 0.08)
			rm.material = porch_wood
			rail.mesh = rm
			rail.position = Vector3(rx, ry, -2.78)
			add_child(rail)
		for bi in range(4):
			var bal := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.05, 0.62, 0.05)
			bm.material = porch_wood
			bal.mesh = bm
			bal.position = Vector3(rx - 0.255 + float(bi) * 0.17, -0.48, -2.78)
			add_child(bal)

	# Warm cozy porch lantern hanging under overhang + tiny porch pumpkin
	var porch_lamp := OmniLight3D.new()
	porch_lamp.position = Vector3(1.35, 1.88, -1.65)
	porch_lamp.light_color = Color(1.0, 0.74, 0.36)
	porch_lamp.light_energy = 1.65
	porch_lamp.omni_range = 6.2
	add_child(porch_lamp)

	# 4. Dark Moonlit Grassy Yard extending beyond the porch!
	var yard := MeshInstance3D.new()
	var ym := BoxMesh.new()
	ym.size = Vector3(22.0, 0.2, 12.5)
	ym.material = grass_mat
	yard.mesh = ym
	yard.position = Vector3(0.0, -1.24, -7.8)
	add_child(yard)

	# Stepping stones leading from yard onto the porch
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.24, 0.25, 0.30)
	stone_mat.roughness = 0.9
	for si in range(4):
		var stn := MeshInstance3D.new()
		var stm := CylinderMesh.new()
		stm.top_radius = 0.36
		stm.bottom_radius = 0.40
		stm.height = 0.06
		stm.material = stone_mat
		stn.mesh = stm
		stn.position = Vector3(sin(float(si) * 0.8) * 0.22, -1.12, -3.5 - float(si) * 0.95)
		add_child(stn)

	# Spooky crooked wooden picket fence across the mid-yard
	var fence_mat := StandardMaterial3D.new()
	fence_mat.albedo_color = Color(0.14, 0.12, 0.17)
	fence_mat.roughness = 0.92
	for fi in range(-10, 11):
		if abs(fi) <= 1:
			continue # Gate opening!
		var picket := MeshInstance3D.new()
		var pkm := BoxMesh.new()
		pkm.size = Vector3(0.14, 1.05, 0.06)
		pkm.material = fence_mat
		picket.mesh = pkm
		picket.position = Vector3(float(fi) * 0.56, -0.68, -6.9)
		picket.rotation_degrees.z = _rng.randf_range(-6.0, 6.0)
		add_child(picket)

	Hallows.put(self,"street",Vector3.ZERO)


func _build_rain_and_lightning() -> void:
	"""3D slanted falling rain streaks outside the window + occasional dramatic lightning & thunder!"""
	var drop_count := 160
	_rain_mmi = MultiMeshInstance3D.new()
	_rain_mmi.name = "ExteriorRain"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = drop_count
	var streak := BoxMesh.new()
	streak.size = Vector3(0.012, 0.34, 0.012)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.72, 0.84, 1.0, 0.42)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material = rmat
	mm.mesh = streak
	_rain_mmi.multimesh = mm
	_rain_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rain_mmi)

	_rain_positions.resize(drop_count)
	_rain_speeds.resize(drop_count)
	for i in range(drop_count):
		_rain_positions[i] = Vector3(
			_rng.randf_range(-4.8, 4.8),
			_rng.randf_range(-1.1, 4.6),
			_rng.randf_range(-9.5, -2.2)
		)
		_rain_speeds[i] = _rng.randf_range(7.5, 11.5)

	# Lightning flash exterior light + sky bolt visual
	_lightning_light = OmniLight3D.new()
	_lightning_light.position = Vector3(0.0, 3.8, -6.5)
	_lightning_light.light_color = Color(0.78, 0.88, 1.0)
	_lightning_light.light_energy = 0.0
	_lightning_light.omni_range = 24.0
	add_child(_lightning_light)

	_lightning_bolt = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 5.2, 0.08)
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.92, 0.97, 1.0)
	lmat.emission_enabled = true
	lmat.emission = Color(0.84, 0.94, 1.0)
	lmat.emission_energy_multiplier = 6.5
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = lmat
	_lightning_bolt.mesh = bm
	_lightning_bolt.position = Vector3(1.8, 3.5, -11.5)
	_lightning_bolt.rotation_degrees.z = 14.0
	_lightning_bolt.visible = false
	add_child(_lightning_bolt)


func _build_props_and_kids() -> void:
	_sill_jar_visual = Node3D.new()
	_sill_jar_visual.position = WindowVisitor.SILL
	_sill_jar_visual.visible = false
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.85, 0.94, 1.0, 0.28)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	var jglass := Hallows.glass(gmat)
	_sill_jar_visual.add_child(jglass)

	_sill_jar_fill = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.175
	cyl.bottom_radius = 0.175
	cyl.height = 0.44
	_sill_jar_fill.mesh = cyl
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.55, 0.18)
	_sill_jar_fill.material_override = fmat
	_sill_jar_fill.position = Vector3(0.0, 0.25, 0.0)
	_sill_jar_visual.add_child(_sill_jar_fill)

	var jlid := Hallows.piece("lid")
	jlid.position = Vector3(0.0, 0.54, 0.0)
	_sill_jar_visual.add_child(jlid)
	add_child(_sill_jar_visual)

	_trinket_visual = Node3D.new()
	_trinket_visual.position = Vector3(0.0, 0.02, 0.16)
	_trinket_visual.visible = false
	_trinket_visual.add_child(AssetHelper.instantiate_glb("res://assets/models/props/trinket_drop.glb", Vector3(1.4, 1.4, 1.4)))

	_trinket_icon = Sprite3D.new()
	_trinket_icon.pixel_size = 0.0052
	_trinket_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_trinket_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_trinket_icon.position = Vector3(0.0, 0.34, 0.0)
	_trinket_visual.add_child(_trinket_icon)

	_trinket_light = OmniLight3D.new()
	_trinket_light.light_color = Color(1.0, 0.88, 0.35)
	_trinket_light.light_energy = 1.6
	_trinket_light.omni_range = 2.2
	_trinket_light.position = Vector3(0.0, 0.25, 0.0)
	_trinket_visual.add_child(_trinket_light)
	add_child(_trinket_visual)

	_visitor = WindowVisitor.new()
	_visitor.name = "TrickOrTreater"
	add_child(_visitor)

	if _world_labels != null:
		_speech_label_id = _world_labels.register_label(self, Vector3(0.0, 1.49, -0.35), "", 15, Color(1.0, 0.94, 0.42), 12.0, true)
		_world_labels.update_label(_speech_label_id, "", Color(-1, -1, -1), false)


func can_accept_jar() -> bool:
	return state == WinState.IDLE


func has_trinket_waiting() -> bool:
	return state == WinState.TRINKET_READY


func place_jar_on_sill(type_idx: int) -> bool:
	if not can_accept_jar() or type_idx < 0 or type_idx >= TrinketCatalog.get_all().size():
		return false
	current_type_idx = type_idx
	pending_trinket = TrinketCatalog.get_for_candy_type(type_idx)
	var candy_info := CandyCatalog.get_by_index(type_idx)

	var fmat := _sill_jar_fill.material_override as StandardMaterial3D
	if fmat and candy_info.has("color"):
		fmat.albedo_color = candy_info["color"]

	_peek_timer = -1.0
	_peek_cd = 6.5
	_sill_jar_visual.position = WindowVisitor.SILL
	_sill_jar_visual.visible = true
	_visitor.start_delivery(type_idx)
	if _world_labels != null:
		_world_labels.update_label(_speech_label_id, "", Color(-1, -1, -1), false)
		_world_labels.update_label(_sill_label_id, "A Trick-or-Treater spotted their favorite candy!")
	state = WinState.KID_ARRIVING
	_state_t = 0.0

	SoundManager.play_sfx("jar_clink", 0.95, -2.0)
	delivery_started.emit(type_idx, str(pending_trinket.get("kid", "Kid")), str(pending_trinket.get("quote", "Thank you!")))
	return true


func collect_trinket_from_sill() -> Dictionary:
	if state != WinState.TRINKET_READY:
		return {}
	var info := pending_trinket
	_trinket_visual.visible = false
	state = WinState.IDLE
	pending_trinket = {}
	if _world_labels != null:
		_world_labels.update_label(_sill_label_id, "TRICK-OR-TREAT WINDOW\nPlace a sealed full Candy Jar on the sill!")
	SoundManager.play_sfx("trinket_chime", 1.0, -1.0)
	trinket_picked_up.emit(info)
	return info


func _process(delta: float) -> void:
	_step_rain(delta)
	_step_lightning(delta)
	_step_peeking_kid(delta)

	match state:
		WinState.KID_ARRIVING:
			_state_t += delta * 0.72
			var u := clampf(_state_t, 0.0, 1.0)
			_visitor.approach(u, current_type_idx)
			if u >= 1.0:
				state = WinState.KID_HAPPY
				_state_t = 0.0
				if _world_labels != null:
					_world_labels.update_label(_sill_label_id, "", Color.WHITE, false)
					_world_labels.update_label(_speech_label_id, "%s:\n\"%s\"" % [pending_trinket.get("kid", "Trick-or-Treater"), pending_trinket.get("quote", "Thank you!!")], Color(1.0, 0.94, 0.42), true)
				SoundManager.play_sfx("kid_thankyou", randf_range(0.96, 1.08), -1.0)

		WinState.KID_HAPPY:
			_state_t += delta
			_visitor.celebrate(minf(_state_t, 2.6), _sill_jar_visual)
			if _state_t >= 2.6:
				_spawn_trinket_on_sill()
				state = WinState.KID_LEAVING
				_state_t = 0.0

		WinState.KID_LEAVING:
			_state_t += delta * 0.65
			var u := clampf(_state_t, 0.0, 1.0)
			_visitor.depart(u, _sill_jar_visual)
			if u >= 1.0:
				_visitor.hide()
				_sill_jar_visual.visible = false
				if _world_labels != null:
					_world_labels.update_label(_speech_label_id, "", Color(-1, -1, -1), false)
					_world_labels.update_label(_sill_label_id, "★ %s ★\n[E / Click] Pick up Trinket for Binder!" % pending_trinket.get("name", "Trinket"), Color(1.0, 0.90, 0.30), true)
				state = WinState.TRINKET_READY
				trinket_left_on_sill.emit(pending_trinket)

		WinState.TRINKET_READY:
			_trinket_visual.rotation.y += delta * 1.6
			_trinket_icon.position.y = 0.34 + sin(Time.get_ticks_msec() * 0.005) * 0.04


func _step_rain(delta: float) -> void:
	if not _rain_mmi:
		return
	var mm := _rain_mmi.multimesh
	var slant := Basis.from_euler(Vector3(0.0, 0.0, -0.14))
	for i in range(_rain_positions.size()):
		var p := _rain_positions[i]
		p.y -= _rain_speeds[i] * delta
		p.x += 1.15 * delta
		if p.y < -1.2:
			p.y = 4.6
			p.x = _rng.randf_range(-4.8, 4.8)
		_rain_positions[i] = p
		mm.set_instance_transform(i, Transform3D(slant, p))


func _build_post_completion_porch_secret() -> void:
	"""Walkable rainy porch deck & safety rails + post-completion lightning shadow entity + 2nd creepy Polaroid to the left!"""
	# Walkable porch deck collider (local y top = -0.90 -> world y = 0.06m) + invisible porch perimeter rails so Alice stays safely on the porch!
	var porch_col_body := StaticBody3D.new()
	porch_col_body.name = "PorchWalkableBounds"
	porch_col_body.collision_layer = 1
	for cdef in [
		[Vector3(3.8, 0.16, 2.75), Vector3(0.0, -0.98, -1.52)],   # porch wooden deck floor
		[Vector3(3.8, 2.2, 0.18),  Vector3(0.0, 0.20, -2.85)],   # front porch railing boundary
		[Vector3(0.18, 2.2, 2.95), Vector3(-1.81, 0.20, -1.52)], # left porch edge boundary
		[Vector3(0.18, 2.2, 2.95), Vector3( 1.81, 0.20, -1.52)], # right porch edge boundary
	]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = cdef[0]
		cs.shape = bx
		cs.position = cdef[1]
		porch_col_body.add_child(cs)
	add_child(porch_col_body)

	# Shadow Silhouette standing just outside the window glass — revealed for ~0.5s on post-completion lightning!
	_window_shadow = AssetHelper.instantiate_glb("res://assets/models/props/shadow_entity.glb", Vector3(1.06, 1.06, 1.06))
	_window_shadow.name = "WindowLightningSilhouette"
	_window_shadow.position = Vector3(0.0, -0.90, -1.02)
	_window_shadow.rotation.y = 0.0 # Faces +Z straight into the bedroom window!
	_window_shadow.visible = false
	add_child(_window_shadow)

	# 2nd Creepy Polaroid resting on the rainy wooden porch floor to Alice's LEFT (-X local == South +Z world)!
	_porch_photo_body = StaticBody3D.new()
	_porch_photo_body.name = "HalloweenPorchPolaroid"
	_porch_photo_body.collision_layer = 0 # Enabled to 4 once post-completion lightning unlocks window climb-out!
	_porch_photo_body.position = Vector3(-1.38, -0.892, -1.52)
	_porch_photo_body.rotation_degrees.y = 22.0
	_porch_photo_body.visible = false
	_porch_photo_body.set_meta("halloween_porch_photo", true)

	var pcol := CollisionShape3D.new()
	var pbox := BoxShape3D.new()
	pbox.size = Vector3(0.42, 0.22, 0.48)
	pcol.shape = pbox
	pcol.position = Vector3(0.0, 0.08, 0.0)
	_porch_photo_body.add_child(pcol)

	var pmi := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(0.21, 0.27)
	var pmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/props/halloween_window_photo.png"):
		pmat.albedo_texture = load("res://assets/textures/props/halloween_window_photo.png")
	pmat.roughness = 0.72
	pmat.albedo_color = Color(0.95, 0.94, 0.96)
	pq.material = pmat
	pmi.mesh = pq
	pmi.rotation_degrees.x = -90.0
	_porch_photo_body.add_child(pmi)

	var p_glint := OmniLight3D.new()
	p_glint.position = Vector3(0.0, 0.25, 0.0)
	p_glint.light_color = Color(0.76, 0.84, 1.0)
	p_glint.light_energy = 0.42
	p_glint.omni_range = 1.6
	_porch_photo_body.add_child(p_glint)
	add_child(_porch_photo_body)

	# If player already completed Halloween room on a previous session, keep climb-out & porch photo available!
	if GameState.is_room_completed("halloween") and GameState.has_discovered_photo("halloween_window_polaroid"):
		window_climb_unlocked = true
		_horror_triggered = true
		_porch_photo_body.visible = true
		_porch_photo_body.collision_layer = 4


func is_post_completion_horror_ready() -> bool:
	return GameState.is_room_completed("halloween") and not _horror_triggered


func trigger_post_completion_lightning_apparition() -> bool:
	"""Fires once when the player completes the Halloween room and looks toward the Left Window:
	LOUD lightning strike + shadow silhouette in the window for ~0.5 seconds, then unlocks climbing outside!"""
	if _horror_triggered:
		return false
	_horror_triggered = true
	window_climb_unlocked = true
	if _porch_photo_body:
		_porch_photo_body.visible = true
		_porch_photo_body.collision_layer = 4
	# Dramatic lightning flash + immediate loud thunder crack!
	_lightning_flash_t = 0.56
	_thunder_delay = -1.0
	if _lightning_bolt:
		_lightning_bolt.position.x = 0.2
		_lightning_bolt.rotation_degrees.z = -8.0
		_lightning_bolt.visible = true
	if _lightning_light:
		_lightning_light.light_energy = 16.0
	SoundManager.play_sfx("thunder_rumble", 0.84, 2.0)
	# Reveal silhouette in the window for ~0.50 seconds, then vanish into the dark!
	if _window_shadow:
		_window_shadow.visible = true
		_window_shadow_timer = 0.50
	return true


func _step_lightning(delta: float) -> void:
	if _window_shadow_timer > 0.0:
		_window_shadow_timer -= delta
		if _window_shadow_timer <= 0.0 and _window_shadow:
			_window_shadow.visible = false

	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay <= 0.0:
			_thunder_delay = -1.0
			SoundManager.play_sfx("thunder_rumble", randf_range(0.92, 1.08), -7.5)

	if _lightning_flash_t > 0.0:
		_lightning_flash_t -= delta
		# Realistic double-strobe lightning flicker!
		var flicker := 1.0 if (_lightning_flash_t > 0.24 or (_lightning_flash_t > 0.08 and _lightning_flash_t < 0.16)) else 0.18
		_lightning_light.light_energy = 11.5 * flicker * clampf(_lightning_flash_t / 0.36, 0.0, 1.0)
		_lightning_bolt.visible = (flicker > 0.5)
		if _lightning_flash_t <= 0.0:
			_lightning_light.light_energy = 0.0
			_lightning_bolt.visible = false
	else:
		_lightning_cd -= delta
		if _lightning_cd <= 0.0:
			_lightning_cd = _rng.randf_range(13.0, 26.0)
			_lightning_flash_t = 0.38
			_thunder_delay = _rng.randf_range(0.28, 0.55)
			_lightning_bolt.position.x = _rng.randf_range(-3.5, 3.5)
			_lightning_bolt.rotation_degrees.z = _rng.randf_range(-20.0, 20.0)


func _step_peeking_kid(delta: float) -> void:
	if state != WinState.IDLE:
		return
	if _horror_triggered or GameState.is_room_completed("halloween"):
		_visitor.hide()
		_peek_timer = -1.0
		return
	if _peek_timer < 0.0:
		_peek_cd -= delta
		if _peek_cd > 0.0:
			return
		_peek_side = -1.0 if _rng.randf() < 0.5 else 1.0
		_peek_timer = 0.0
	else:
		_peek_timer += delta
	if _peek_timer >= WindowVisitor.PEEK_SECONDS:
		_peek_timer = -1.0
		_visitor.hide()
		_peek_variant = (_peek_variant + 1) % 3
		_peek_cd = _rng.randf_range(10.0, 19.0)
		return

	var focus := Vector2.ZERO
	var camera := get_viewport().get_camera_3d()
	if camera:
		var eye := to_local(camera.global_position)
		var distance := maxf(.6, eye.z + .59)
		focus = Vector2((eye.x - .3*_peek_side)/distance, (eye.y - .59)/distance).limit_length()
	_visitor.peek(_peek_timer, _peek_side, _peek_variant, focus)


func _spawn_trinket_on_sill() -> void:
	var tid: String = str(pending_trinket.get("id", ""))
	var ipath := TrinketCatalog.get_icon_path(tid)
	if ResourceLoader.exists(ipath):
		_trinket_icon.texture = load(ipath)
	_trinket_light.light_color = pending_trinket.get("color", Color(1.0, 0.88, 0.35))
	_trinket_visual.visible = true
	SoundManager.play_sfx("chain_jingle", 1.1, -2.0)
