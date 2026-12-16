class_name AliceRoom
extends Node3D
## The four sets are authored relative to the inside face of their wall.
## The east set is hidden from the mirror's camera, just like the east wall.

const MODEL_ROOT := "res://assets/models/alice_room/"
const TEX_ROOT := "res://assets/textures/alice_room/"
const SKY := preload("res://assets/shaders/alice_window.gdshader")
var _string: MultiMeshInstance3D
var _garland_lights: Array[OmniLight3D] = []


func furnish() -> void:
	_wall("window_wall", Vector3(0,0,-3.3), 0)
	_wall("music_wall", Vector3(-3.5,0,0), 90)
	_wall("mirror_wall", Vector3(3.5,0,0), -90, 4)
	_wall("door_wall", Vector3(0,0,3.3), 180)
	_window()
	_garlands()
	_shadows()


func _wall(id: String, pos: Vector3, yaw: float, layer: int = 1) -> void:
	var wall := AssetHelper.instantiate_glb(MODEL_ROOT + id + ".glb")
	wall.position = pos
	wall.rotation_degrees.y = yaw
	for m in wall.find_children("*", "MeshInstance3D", true, false):
		m.layers = layer
	add_child(wall)


func _window() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SKY
	mat.set_shader_parameter("skyline", load(TEX_ROOT + "midnight.png"))
	mat.set_shader_parameter("village", load(TEX_ROOT + "roofs.png"))
	mat.set_shader_parameter("trees", load(TEX_ROOT + "pines.png"))
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.76, 2.25)
	quad.material = mat
	pane.mesh = quad
	pane.position = Vector3(-2.30, 2.56, -3.203)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	var moonlight := SpotLight3D.new()
	moonlight.position = Vector3(-2.3,2.64,-3.06)
	moonlight.light_color = Color("869eff")
	moonlight.light_energy = 4.5
	moonlight.spot_range = 7.2
	moonlight.spot_angle = 56.0
	moonlight.spot_attenuation = 0.75
	moonlight.shadow_enabled = true
	moonlight.shadow_blur = 2.0
	add_child(moonlight)
	moonlight.look_at(Vector3(-1.75,0.64,-0.31))


func _garlands() -> void:
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color("28142d")
	var wire := ImmediateMesh.new()
	wire.surface_begin(Mesh.PRIMITIVE_TRIANGLES,cord)
	var colors := [Color("ffc073"),Color("ff608d"),Color("ffb395"),Color("ff78ba")]
	var runs := [
		[Vector3(-3.44,3.99,-2.96),Vector3(-1.17,3.95,-2.96),0.34,12],
		[Vector3(-1.17,3.95,-2.96),Vector3(1.08,3.97,-2.96),0.56,12],
		[Vector3(1.08,3.97,-2.96),Vector3(3.41,3.91,-2.96),0.63,12],
		[Vector3(-3.41,3.97,-2.97),Vector3(-3.41,3.92,0.29),0.41,14],
		[Vector3(-3.41,3.92,0.29),Vector3(-3.41,3.9,3.21),0.61,14],
		[Vector3(3.41,3.91,-2.96),Vector3(3.41,3.92,0.23),0.43,14],
		[Vector3(3.41,3.92,0.23),Vector3(3.41,3.92,3.21),0.46,14],
	]
	var lights := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.032
	sphere.height = 0.079
	sphere.radial_segments = 8
	sphere.rings = 4
	var glass := StandardMaterial3D.new()
	glass.vertex_color_use_as_albedo = true
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = glass
	batch.mesh = sphere
	var points: Array[Vector3] = []
	for run in runs:
		var start: Vector3 = run[0]
		var finish: Vector3 = run[1]
		var count: int = run[3]
		var last := start
		for i in range(1,count+1):
			var u := float(i)/count
			var next := start.lerp(finish,u) - Vector3.UP * (float(run[2])*sin(u*PI))
			for delta in [Vector3.UP*.008, (finish-start).normalized().cross(Vector3.UP)*.007]:
				for vertex in [last-delta, next-delta, last+delta, last+delta, next-delta, next+delta]:
					wire.surface_add_vertex(vertex)
			last = next
			if i<count:
				points.append(next-Vector3.UP*.039)
	wire.surface_end()
	cord.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cables := MeshInstance3D.new()
	cables.mesh = wire
	add_child(cables)
	batch.instance_count = points.size()
	for i in points.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
		batch.set_instance_color(i,colors[i%colors.size()])
	lights.multimesh = batch
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lights)
	_string = lights
	for p in [Vector3(-.1,3.25,-2.7),Vector3(2.2,3.15,-2.83),Vector3(-3.1,3.15,1.8)]:
		var bulb := OmniLight3D.new()
		bulb.position = p
		bulb.light_color = Color("ff7d88")
		bulb.omni_range = 2.5
		bulb.light_energy = .69
		add_child(bulb)
		_garland_lights.append(bulb)


func fairy_mode(mode: int) -> void:
	_string.visible = mode != 2
	for light in _garland_lights:
		light.visible = mode != 2
	set_process(mode == 1)
	if mode == 0:
		_process(0.0)


func _process(_delta: float) -> void:
	if not _string:
		return
	var t := Time.get_ticks_msec() * .0024
	var batch := _string.multimesh
	var palette := [Color("ffc073"),Color("ff608d"),Color("ffb395"),Color("ff78ba")]
	for i in batch.instance_count:
		var power := 1.0 if _delta==0.0 else .7+.44*sin(t+.83*i)
		batch.set_instance_color(i,palette[i%4]*power)


func _shadows() -> void:
	# Shared feathered contact patches keep the crawl space and mirror unobstructed.
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(.04,.01,.09,.86),Color(.04,.01,.09,0)])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(.5,0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for patch in [Vector4(-2.35,-1.84,2.65,3.25), Vector4(-1.12,-2.87,1.2,1.22),
			Vector4(2.16,-2.67,2.80,1.88),Vector4(-3.06,1.74,1.6,2.4),Vector4(3.14,2.07,1.7,2.02),
			Vector4(3.13,-.63,1.52,1.92),Vector4(2.08,-1.63,1.04,.95)]:
		var plane := PlaneMesh.new()
		plane.size = Vector2(patch.z,patch.w)
		plane.material = mat
		var shadow := MeshInstance3D.new()
		shadow.mesh = plane
		shadow.position = Vector3(patch.x, .003, patch.y)
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
