extends Node
## Bake transparent portraits and side views from the production meshes.
## Attach to a temporary Node in a test scene outside the ignored art directory.
const OUT = "res://assets/textures/merchants/"
var stage: SubViewport
var cam: Camera3D

func picture(model: Node3D, id: String, size: int, crop: bool) -> void:
	stage.add_child(model)
	for j in 4:
		await RenderingServer.frame_post_draw
	var img := stage.get_texture().get_image()
	if crop:
		var rect := img.get_used_rect()
		var dim := maxi(rect.size.x,rect.size.y)+8
		var pad := Image.create_empty(dim,dim,false,Image.FORMAT_RGBA8)
		img.convert(Image.FORMAT_RGBA8)
		pad.blit_rect(img,rect,(Vector2i.ONE*dim-rect.size)/2)
		img = pad
	img.resize(size,size,Image.INTERPOLATE_LANCZOS)
	img.fix_alpha_edges()
	if img.save_png(OUT+id+".png") != OK:
		push_error(id)
	print(id)
	model.queue_free()

func _ready():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	stage=SubViewport.new()
	stage.size=Vector2i(480,480)
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_4X
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(stage)
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.position=Vector3(0,0,2)
	stage.add_child(cam)
	for i in 2:
		var light=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-22,-24+80*i,0)
		light.light_energy=[1.38,.63][i]
		stage.add_child(light)
	var par := Parlour.new()
	var grandma := GrandmaWhite.new()
	par.add_child(grandma)
	grandma.build(par,Vector3(.415,1.034,.509))
	grandma.position.x = -.093
	grandma.rotation_degrees.y = 8
	grandma.head.rotation_degrees.z = 5
	grandma.arm.rotation.x = -.64
	grandma.rabbit.rotation_degrees.y = -18
	grandma.rabbit.scale = Vector3.ONE * 1.09
	par.position.y = -1.57
	cam.size = 1.475
	await picture(par,"grandma_white",384,false)
	if "--notions" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	for k in 3:
		var shop=CaveShop.new()
		shop.kind=k
		shop._build()
		var model=shop.keeper
		shop.remove_child(model)
		shop.free()
		model.position=Vector3(0,-1.73,0)
		model.rotation_degrees=Vector3(0,9,0)
		cam.size=1.842 if k==2 else 1.59
		await picture(model,CaveShop.IDS[k],384,false)
	var room=AquariumRoomController.new()
	room._fish_shader=load(room.FISH_SHADER_PATH)
	for i in AquariumCatalog.FISH_SPECIES.size():
		var fish=room._instantiate_animated_fish(i,Vector3.ONE)
		var model=fish.node
		model.rotation_degrees=Vector3(-8,-79,6)
		cam.size=1.28
		await picture(model,AquariumCatalog.FISH_SPECIES[i].id,144,true)
	room.free()
	get_tree().quit()
