class_name KitchenMeals
extends Node3D

## One active dinner at a time. The same tray moves between all three anchors.
enum Stage { STORED, PICKING_UP, COLD, RETURNING, LOADING, COOKING, READY, TAKING, HOT, EATING }
const COOK_SECONDS := 5.0
const FRIDGE := Vector3(2.79,0,-28.78)
const OVEN := Vector3(1.46,.911,-28.442)
const ACTION_RANGE := 2.55
var stage := Stage.STORED
var freezer: Node3D
var fridge: Node3D
var oven: Node3D
var _oven_door: Node3D
var _hinges := {}
var _open := { "fridge": false, "freezer": false }
var _moving := {}
var _lights := {}
var _oven_light: OmniLight3D
var _glass := ShaderMaterial.new()
var _display: Label3D
var _plate: Node3D
var _slot: Node3D
var _tray: Node3D
var _lid: Node3D
var _servings: Array[Node3D] = []
var _steam: CPUParticles3D
var _camera: Camera3D
var _hum: AudioStreamPlayer3D
var _elapsed := 0.
var _clock := 0.
var _motion := 0.
signal thought(message: String)


static func model(parent: Node3D, asset: String, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var obj := AssetHelper.instantiate_glb("res://assets/models/kitchen/%s.glb" % asset)
	obj.name = asset.to_pascal_case()
	obj.position = pos
	obj.rotation_degrees.y = yaw
	parent.add_child(obj)
	return obj


func _anchor(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func _target(parent: Node3D, id: String, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("kitchen_use",id)
	body.position = at
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	body.add_child(hit)
	parent.add_child(body)
	return body


func _light(parent: Node3D, at: Vector3, hue: Color, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = hue
	light.omni_range = radius
	light.light_energy = 0.
	parent.add_child(light)
	return light


func _ready() -> void:
	var shell := model(self,"larder",FRIDGE)
	Hearth.solid(shell,Vector3(0,1.071,.362),Vector3(1.033,2.14,.704))
	for id in ["freezer","fridge"]:
		var frozen: bool = id=="freezer"
		var y := 1.752 if frozen else .755
		var h := .735 if frozen else 1.22
		var pivot := _anchor(shell,Vector3(.497,y,.774))
		_hinges[id] = pivot
		var door := model(pivot,"ice_door" if frozen else "chill_door",Vector3(-.497,0,0))
		if frozen:
			freezer = door
		else:
			fridge = door
		_target(door,id,Vector3(0,0,.012),Vector3(1.,h,.14))
		_target(shell,id,Vector3(0,y,.725),Vector3(1.,h,.03))
		_lights[id] = _light(shell,Vector3(0,y+.14,.678),Color("c0edff"),.94)
	_slot = _anchor(shell,Vector3(-.174,1.437,.425))
	# This trigger reaches just in front of the shelves, behind the shut door.
	_target(shell,"meal",Vector3(-.142,1.569,.76),Vector3(.526,.313,.032))
	oven = model(self,"microwave",OVEN)
	_oven_door = _anchor(oven,Vector3(-.4,.252,.264))
	var leaf := model(_oven_door,"micro_door",Vector3(.304,0,0))
	_glass.shader = preload("res://assets/shaders/microwave_glass.gdshader")
	Hearth.pane(leaf,Vector3.ZERO,Vector2(.495,.307),_glass)
	_display = Label3D.new()
	_display.name = "MicrowaveClock"
	_display.position = Vector3(.3,.377,.276)
	_display.font_size = 56
	_display.pixel_size = .00081
	_display.modulate = Color("98ffe8")
	_display.shaded = false
	_display.outline_size = 0
	oven.add_child(_display)
	_target(oven,"microwave",Vector3(0,.251,.063),Vector3(.834,.5,.665))
	_oven_light = _light(oven,Vector3(-.08,.317,.103),Color("ffae50"),.57)
	_plate = _anchor(oven,Vector3(-.059,.135,.012))
	_hum = AudioStreamPlayer3D.new()
	_hum.bus = "Effects"
	_hum.stream = preload("res://assets/audio/supper_turntable.wav")
	_hum.max_distance = 6.
	oven.add_child(_hum)
	_tray = model(self,"tray")
	_lid = model(_tray,"sleeve")
	var label := Label3D.new()
	label.text = "LASAGNA"
	label.font_size = 56
	label.pixel_size = .00045
	label.modulate = Color("682033")
	label.outline_size = 0
	label.shaded = false
	label.position = Vector3(.023,.056,.115)
	_lid.add_child(label)
	for item in ["lasagna","peas","toast"]:
		_servings.append(model(_tray,item))
	_steam = _make_steam()
	_return_to_shelf()


func _make_steam() -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.amount = 14
	steam.lifetime = .92
	steam.direction = Vector3.UP
	steam.spread = 18.
	steam.gravity = Vector3(.018,.075,0)
	steam.initial_velocity_min = .076
	steam.initial_velocity_max = .135
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = .042
	steam.local_coords = true
	var puff := SphereMesh.new()
	puff.radius = .011
	puff.height = .03
	puff.radial_segments = 6
	puff.rings = 4
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	puff.material = mat
	steam.mesh = puff
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1,.87,.74,.28),Color(1,.97,.92,0.)])
	steam.color_ramp = fade
	steam.position = Vector3(-.039,.098,0)
	steam.emitting = false
	_tray.add_child(steam)
	return steam


func _return_to_shelf() -> void:
	_tray.global_transform = _slot.global_transform
	_lid.visible = true
	for item in _servings:
		item.visible = true
	_steam.emitting = false
	_tray.visible = true
	stage = Stage.STORED


func _toggle(id: String) -> void:
	if _moving.has(id):
		return
	var opening: bool = not _open[id]
	var pivot: Node3D = _hinges[id]
	_moving[id] = true
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(pivot,"rotation:y",deg_to_rad(89.0) if opening else 0.,.46)
	tween.tween_property(_lights[id],"light_energy",.29 if opening else 0.,.36)
	SoundManager.play_sfx("supper_latch",.88 if opening else 1.09,-5.)
	tween.finished.connect(func():
		_open[id] = opening
		_moving.erase(id)
	)


func _hand() -> Transform3D:
	# Positions are camera-relative so the tray follows movement, turning and crouching.
	var lift := 0.
	var bite := 0.
	if stage == Stage.EATING:
		lift = smoothstep(0.,.21,_motion) * (1.-smoothstep(.74,1.,_motion))
		bite = pow(maxf(0., cos(TAU*_motion*1.92/.46)),2.) * lift
	# Slightly foreshorten carried items so they fit below the reticle in first person.
	var basis := Basis.from_euler(Vector3(.134+.056*bite,-.12,0.)).scaled(Vector3.ONE*.78)
	return _camera.global_transform * Transform3D(basis,Vector3(
		.133-.109*lift,-.185+.026*lift+.016*bite,-.303+.059*lift+.013*bite))


func _slide(from: Transform3D, to: Transform3D, t: float) -> void:
	_tray.global_transform = from.interpolate_with(to,smoothstep(0.,1.,t))


func _transfer(next: Stage, duration: float, finished: Callable) -> void:
	stage = next
	_motion = 0.
	var t := create_tween()
	t.tween_property(self,"_motion",1.,duration)
	t.tween_callback(finished)


func _oven_hinge(opening: bool) -> void:
	var angle := -1.62 if opening else 0.
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_oven_door,"rotation:y",angle,.31)
	SoundManager.play_sfx("supper_latch",1.36,-7.)


func _load_meal() -> void:
	stage = Stage.LOADING
	_motion = 0.
	_lid.visible = false
	_oven_hinge(true)
	var t := create_tween()
	t.tween_interval(.34)
	t.tween_property(self,"_motion",1.,.62)
	t.tween_callback(_oven_hinge.bind(false))
	t.tween_interval(.34)
	t.tween_callback(_start_cooking)


func _start_cooking() -> void:
	_elapsed = 0.
	stage = Stage.COOKING
	_glass.set_shader_parameter("running",true)
	_oven_light.light_energy = .55
	_hum.play()


func _take_dinner() -> void:
	stage = Stage.TAKING
	_motion = 0.
	_oven_hinge(true)
	var t := create_tween()
	t.tween_interval(.34)
	t.tween_property(self,"_motion",1.,.64)
	t.tween_callback(_oven_hinge.bind(false))
	t.tween_interval(.34)
	t.tween_callback(func():
		_oven_light.light_energy = 0.
		_glass.set_shader_parameter("running",false)
		stage = Stage.HOT
	)


func eat() -> void:
	if stage != Stage.HOT:
		return
	_transfer(Stage.EATING,1.92,_finish_meal)
	var bites := create_tween()
	for piece in _servings:
		bites.tween_interval(.46)
		bites.tween_callback(piece.hide)
		bites.tween_callback(SoundManager.play_sfx.bind("candy_eat_crunch",.78,-13.))
	bites.tween_callback(_steam.set_emitting.bind(false))


func _finish_meal() -> void:
	SoundManager.play_sfx("happy_sigh",1.,-7.)
	thought.emit("Crispy corners. Best part of the whole thing.")
	_return_to_shelf()


func _process(delta: float) -> void:
	_clock += delta
	var text := "12:00" if fmod(_clock,1.4)<.94 else ""
	if stage == Stage.COOKING:
		_elapsed = minf(COOK_SECONDS,_elapsed+delta)
		_plate.rotation.y = TAU*_elapsed/COOK_SECONDS
		_oven_light.light_energy = .51+.05*sin(_elapsed*7.)
		text = "0:%02d" % ceili(COOK_SECONDS-_elapsed)
		if _elapsed >= COOK_SECONDS:
			stage = Stage.READY
			_plate.rotation.y = 0.
			_hum.stop()
			_steam.emitting = true
			_oven_light.light_energy = .29
			SoundManager.play_sfx("supper_ready",1.,-4.)
			thought.emit("Dinner's ready.")
	if stage in [Stage.READY,Stage.TAKING]:
		text = "DONE"
	_display.text = text
	match stage:
		Stage.COLD,Stage.HOT,Stage.EATING:
			_tray.global_transform = _hand()
		Stage.PICKING_UP:
			_slide(_slot.global_transform,_hand(),_motion)
		Stage.RETURNING:
			_slide(_hand(),_slot.global_transform,_motion)
		Stage.LOADING,Stage.TAKING:
			var t := _motion if stage == Stage.LOADING else 1.-_motion
			var front := _plate.global_transform.translated(Vector3(0,.018,.44))
			if t<.6:
				_slide(_hand(),front,t/.6)
			else:
				_slide(front,_plate.global_transform,(t-.6)/.4)
		Stage.COOKING,Stage.READY:
			_tray.global_transform = _plate.global_transform


func prompt(id: String) -> Array:
	if stage == Stage.HOT:
		return ["Hot lasagna", "[E / Click] Eat dinner"]
	if stage == Stage.EATING:
		return ["Dinner", "Eating…"]
	if id=="meal" and stage not in [Stage.STORED, Stage.COLD]:
		id = "freezer"
	if id in ["fridge","freezer","meal"]:
		var key := "freezer" if id=="meal" else id
		if _moving.has(key):
			return [key.capitalize(),"…"]
		if key=="freezer" and _open[key] and stage in [Stage.STORED,Stage.COLD] and id=="meal":
			return ["Frozen lasagna", "[E / Click] Take meal" if stage==Stage.STORED else "[E / Click] Put back"]
		return [key.capitalize(), "[E / Click] Close" if _open[key] else "[E / Click] Open"]
	if id=="microwave":
		match stage:
			Stage.COLD: return ["Microwave","[E / Click] Heat lasagna"]
			Stage.COOKING: return ["Heating dinner",_display.text]
			Stage.READY: return ["Dinner's ready","[E / Click] Take hot meal"]
			Stage.STORED: return ["Microwave","[E / Click] Look   ·   Meals in the freezer"]
			_: return ["Microwave","…"]
	if stage==Stage.COLD:
		return ["Frozen lasagna","Take it to the microwave or return it to the freezer"]
	return []


func use(id: String, camera: Camera3D) -> void:
	if stage==Stage.HOT:
		eat()
		return
	if stage not in [Stage.STORED,Stage.COLD,Stage.COOKING,Stage.READY]:
		return
	if id=="meal":
		if _moving.has("freezer"):
			return
		if _open.freezer and stage in [Stage.STORED,Stage.COLD]:
			_camera = camera
			SoundManager.play_sfx("paper_rustle")
			if stage==Stage.COLD:
				_transfer(Stage.RETURNING,.54,_return_to_shelf)
			else:
				_transfer(Stage.PICKING_UP,.58,func(): stage = Stage.COLD)
			return
		id = "freezer"
	if id=="fridge" or id=="freezer":
		_toggle(id)
	elif id=="microwave":
		match stage:
			Stage.COLD: _load_meal()
			Stage.READY: _take_dinner()
			Stage.STORED: thought.emit("Blinking 12:00 since the power went out. Dinner every night.")
