class_name DeliveryWindow
extends Node3D

## Left-Wall Gothic Trick-or-Treat Delivery Window!
## - Place a sealed 100% full Candy Jar on the wooden Window Sill
## - A smiling Trick-or-Treater Kid whose favorite candy matches that jar runs up outside!
## - They cheer "Thank you!", grab the jar, and leave a gleaming Halloween Trinket on the sill!
## - Pick up the trinket [E/Click] to hang it on a metal chain in your Trinket Binder [Tab]!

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
var _kid_node: Node3D
var _kid_speech: Label3D
var _sill_hint: Label3D

var _state_t: float = 0.0
var _kid_start_local := Vector3(2.4, -0.92, -1.15)
var _kid_window_local := Vector3(0.0, -0.92, -0.92)
var _kid_exit_local := Vector3(-2.6, -0.92, -1.15)


func _ready() -> void:
	_build_window_architecture()
	_build_props_and_kid()


func _build_window_architecture() -> void:
	# Local +Z faces INTO the room; local -Z is OUTSIDE in the moonlit autumn night!
	var dark_wood := AssetHelper.make_pixel_material("res://assets/textures/props/dark_wood.png", 0.72)
	var iron_mat := AssetHelper.make_pixel_material("res://assets/textures/props/gothic_iron.png", 0.42)

	# Deep moonlit night alcove outside the window (recessed diorama box!)
	var night_mat := StandardMaterial3D.new()
	night_mat.albedo_color = Color(0.05, 0.06, 0.16)
	night_mat.emission_enabled = true
	night_mat.emission = Color(0.07, 0.10, 0.24)
	night_mat.emission_energy_multiplier = 0.9
	night_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var back_sky := MeshInstance3D.new()
	var bsm := BoxMesh.new()
	bsm.size = Vector3(4.2, 3.0, 0.1)
	bsm.material = night_mat
	back_sky.mesh = bsm
	back_sky.position = Vector3(0.0, 0.55, -2.1)
	add_child(back_sky)

	# Glowing Full Moon outside the window!
	var moon := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 0.34
	mm.radial_segments = 12
	mm.rings = 8
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.96, 0.80)
	mmat.emission_enabled = true
	mmat.emission = Color(1.0, 0.94, 0.72)
	mmat.emission_energy_multiplier = 2.4
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.material = mmat
	moon.mesh = mm
	moon.position = Vector3(-0.78, 1.32, -1.9)
	add_child(moon)

	# Cool silvery moonlight pouring through the window into the gothic room!
	var moonlight := OmniLight3D.new()
	moonlight.position = Vector3(0.0, 1.1, -0.55)
	moonlight.light_color = Color(0.68, 0.82, 1.0)
	moonlight.light_energy = 2.1
	moonlight.omni_range = 6.5
	add_child(moonlight)

	# Gothic Window Frame (Left/Right mullions, top arch header, decorative iron bars)
	for part in [
		[Vector3(0.18, 2.05, 0.36), Vector3(-1.02, 0.92, -0.05), dark_wood],
		[Vector3(0.18, 2.05, 0.36), Vector3(1.02, 0.92, -0.05), dark_wood],
		[Vector3(2.26, 0.20, 0.38), Vector3(0.0, 1.98, -0.05), dark_wood],
		[Vector3(0.06, 1.90, 0.06), Vector3(-0.62, 0.92, -0.14), iron_mat],
		[Vector3(0.06, 1.90, 0.06), Vector3(0.62, 0.92, -0.14), iron_mat],
		[Vector3(2.00, 0.06, 0.06), Vector3(0.0, 1.48, -0.14), iron_mat],
	]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		bm.material = part[2]
		mi.mesh = bm
		mi.position = part[1]
		add_child(mi)

	# Wide Interactive Wooden Window Sill!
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

	# Helpful atmospheric sign above sill
	_sill_hint = Label3D.new()
	_sill_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sill_hint.font_size = 22
	_sill_hint.outline_size = 7
	_sill_hint.outline_modulate = Color(0.08, 0.04, 0.14)
	_sill_hint.modulate = Color(0.88, 0.94, 1.0)
	_sill_hint.pixel_size = 0.003
	_sill_hint.position = Vector3(0.0, 1.68, 0.22)
	_sill_hint.text = "TRICK-OR-TREAT WINDOW\nPlace a sealed full Candy Jar on the sill!"
	add_child(_sill_hint)


func _build_props_and_kid() -> void:
	# Sealed Jar visual sitting on the window sill while kid walks up!
	_sill_jar_visual = Node3D.new()
	_sill_jar_visual.position = Vector3(0.0, 0.0, 0.10)
	_sill_jar_visual.visible = false
	var jglass := AssetHelper.instantiate_glb("res://assets/models/props/candy_jar.glb", Vector3.ONE)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.85, 0.94, 1.0, 0.28)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.roughness = 0.08
	_override_mat(jglass, gmat)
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

	var jlid := AssetHelper.instantiate_glb("res://assets/models/props/jar_lid.glb", Vector3.ONE)
	jlid.position = Vector3(0.0, 0.54, 0.0)
	_sill_jar_visual.add_child(jlid)
	add_child(_sill_jar_visual)

	# Glowing Collectible Trinket dropped on the window sill!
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

	# Smiling Trick-or-Treater Kid outside the window!
	_kid_node = AssetHelper.instantiate_glb("res://assets/models/props/trick_or_treater.glb", Vector3(1.18, 1.18, 1.18))
	_kid_node.position = _kid_start_local
	_kid_node.visible = false
	add_child(_kid_node)

	_kid_speech = Label3D.new()
	_kid_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_kid_speech.font_size = 24
	_kid_speech.outline_size = 8
	_kid_speech.outline_modulate = Color(0.12, 0.04, 0.20)
	_kid_speech.modulate = Color(1.0, 0.94, 0.42)
	_kid_speech.pixel_size = 0.0032
	_kid_speech.position = Vector3(0.0, 1.32, -0.42)
	_kid_speech.visible = false
	add_child(_kid_speech)


func _override_mat(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_override_mat(c, mat)


func can_accept_jar() -> bool:
	return state == WinState.IDLE


func has_trinket_waiting() -> bool:
	return state == WinState.TRINKET_READY


func place_jar_on_sill(type_idx: int) -> bool:
	if not can_accept_jar():
		return false
	current_type_idx = type_idx
	pending_trinket = TrinketCatalog.get_for_candy_type(type_idx)
	var candy_info := CandyCatalog.get_by_index(type_idx)

	var fmat := _sill_jar_fill.material_override as StandardMaterial3D
	if fmat and candy_info.has("color"):
		fmat.albedo_color = candy_info["color"]

	_sill_jar_visual.visible = true
	_kid_node.position = _kid_start_local
	_kid_node.rotation.y = 0.0
	_kid_node.visible = true
	_kid_speech.visible = false
	_sill_hint.text = "A Trick-or-Treater spotted their favorite candy!"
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
	_sill_hint.text = "TRICK-OR-TREAT WINDOW\nPlace a sealed full Candy Jar on the sill!"
	SoundManager.play_sfx("trinket_chime", 1.0, -1.0)
	trinket_picked_up.emit(info)
	return info


func _process(delta: float) -> void:
	match state:
		WinState.KID_ARRIVING:
			_state_t += delta * 0.72
			var u := clampf(_state_t, 0.0, 1.0)
			var pos := _kid_start_local.lerp(_kid_window_local, ease(u, 0.6))
			pos.y += absf(sin(u * PI * 6.0)) * 0.09
			_kid_node.position = pos
			_kid_node.rotation.y = lerpf(-0.6, 0.0, u)
			if u >= 1.0:
				state = WinState.KID_HAPPY
				_state_t = 0.0
				_kid_speech.text = "%s:\n\"%s\"" % [pending_trinket.get("kid", "Trick-or-Treater"), pending_trinket.get("quote", "Thank you!!")]
				_kid_speech.visible = true
				SoundManager.play_sfx("kid_thankyou", randf_range(0.96, 1.08), -1.0)

		WinState.KID_HAPPY:
			_state_t += delta
			# Joyful excited bounce & happy smile!
			_kid_node.position = _kid_window_local + Vector3(0.0, absf(sin(_state_t * 9.5)) * 0.14, 0.0)
			_kid_node.rotation.z = sin(_state_t * 7.0) * 0.08
			if _state_t >= 2.6:
				# Kid happily takes the jar & leaves their Halloween trinket on the sill!
				_sill_jar_visual.visible = false
				_spawn_trinket_on_sill()
				_kid_node.rotation.z = 0.0
				state = WinState.KID_LEAVING
				_state_t = 0.0

		WinState.KID_LEAVING:
			_state_t += delta * 0.65
			var u := clampf(_state_t, 0.0, 1.0)
			var pos := _kid_window_local.lerp(_kid_exit_local, ease(u, 1.4))
			pos.y += absf(sin(u * PI * 6.0)) * 0.11
			_kid_node.position = pos
			_kid_node.rotation.y = lerpf(0.0, -0.8, u)
			if u >= 1.0:
				_kid_node.visible = false
				_kid_speech.visible = false
				state = WinState.TRINKET_READY
				_sill_hint.text = "★ %s ★\n[E / Click] Pick up Trinket for Binder!" % pending_trinket.get("name", "Trinket")
				trinket_left_on_sill.emit(pending_trinket)

		WinState.TRINKET_READY:
			_trinket_visual.rotation.y += delta * 1.6
			_trinket_icon.position.y = 0.34 + sin(Time.get_ticks_msec() * 0.005) * 0.04


func _spawn_trinket_on_sill() -> void:
	var tid: String = str(pending_trinket.get("id", ""))
	var ipath := TrinketCatalog.get_icon_path(tid)
	if ResourceLoader.exists(ipath):
		_trinket_icon.texture = load(ipath)
	_trinket_light.light_color = pending_trinket.get("color", Color(1.0, 0.88, 0.35))
	_trinket_visual.visible = true
	SoundManager.play_sfx("chain_jingle", 1.1, -2.0)
