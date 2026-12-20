extends Node
## Bakes assets/textures/arcade/prize_icons.png (33 prize thumbnails + 6 category emblems)
## and assets/textures/merchants/tixe.png. Attach to a Node in a scratch scene and run with a display.
const ATLAS := "res://assets/textures/arcade/prize_icons.png"
var stage: SubViewport
var cam: Camera3D


class Emblem extends Control:
	var cat := 0
	func _draw() -> void:
		var c := PrizeCatalog.cat_color(cat)
		draw_circle(size * 0.5, size.x * 0.47, Color("150b26"))
		draw_circle(size * 0.5, size.x * 0.43, c.darkened(0.55))
		draw_arc(size * 0.5, size.x * 0.43, 0, TAU, 48, c, 5.0, true)
		PrizeCatalog.draw_cat_icon(self, size * 0.5, size.x * 0.3, cat, c.lightened(0.15))


func _shot(model: Node3D) -> Image:
	stage.add_child(model)
	for j in 4:
		await RenderingServer.frame_post_draw
	var img := stage.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	model.queue_free()
	return img


func _ready() -> void:
	stage = SubViewport.new()
	stage.size = Vector2i(256, 256)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 0.95, 1)
	e.ambient_light_energy = 0.9
	env.environment = e
	stage.add_child(env)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	for i in 2:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-30, -30 + 70 * i, 0)
		light.light_energy = [1.2, 0.5][i]
		stage.add_child(light)
	var atlas := Image.create_empty(768, 896, false, Image.FORMAT_RGBA8)
	for i in PrizeCatalog.count():
		var holder := Node3D.new()
		var mi := PrizeCatalog.make_node(i, 1.0)
		mi.scale = Vector3.ONE
		var aabb := mi.mesh.get_aabb()
		mi.position = -aabb.get_center()
		var spin := Node3D.new()
		var long := aabb.size.z > maxf(aabb.size.x, aabb.size.y) * 1.5
		spin.rotation_degrees = Vector3(28 if long else 12, -72 if long else -24, 0)
		spin.add_child(mi)
		holder.add_child(spin)
		var span := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
		cam.size = span * 1.25
		cam.position = Vector3(0, 0, 3)
		var img := await _shot(holder)
		img.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		atlas.blit_rect(img, Rect2i(0, 0, 128, 128), Vector2i((i % 6) * 128, (i / 6) * 128))
	# category emblems in row 6
	var canvas := SubViewport.new()
	canvas.size = Vector2i(128, 128)
	canvas.transparent_bg = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(canvas)
	for c in 6:
		var em := Emblem.new()
		em.cat = c
		em.size = Vector2(128, 128)
		canvas.add_child(em)
		for j in 3:
			await RenderingServer.frame_post_draw
		var img := canvas.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		atlas.blit_rect(img, Rect2i(0, 0, 128, 128), Vector2i(c * 128, 6 * 128))
		em.queue_free()
	atlas.save_png(ATLAS)
	print("icons")
	# TIX-E portrait
	stage.size = Vector2i(480, 480)
	var bot := TixeBot.new()
	bot.build()
	bot.face_mat.set_shader_parameter("happy", 1.0)
	bot.arm.rotation.z = 2.1
	bot.rotation_degrees.y = -12
	bot.position.y = -0.86
	cam.size = 1.25
	cam.position = Vector3(0, 0, 3)
	var pimg := await _shot(bot)
	pimg.resize(384, 384, Image.INTERPOLATE_LANCZOS)
	pimg.fix_alpha_edges()
	pimg.save_png("res://assets/textures/merchants/tixe.png")
	print("tixe")
	get_tree().quit()
