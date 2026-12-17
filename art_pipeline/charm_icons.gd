extends SceneTree
## Run with the Godot renderer after importing the GLBs.
## godot --path . --script res://art_pipeline/charm_icons.gd

func _initialize() -> void:
	bake.call_deferred()


func bake() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(224,224)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.085
	cam.position = Vector3(0,.012,2)
	stage.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-21,-20,0)
	light.light_energy=1.32
	stage.add_child(light)
	for info in TrinketCatalog.get_all():
		var charm := Curios.piece(info.id,2)
		charm.rotation_degrees = Vector3(5,-7,0)
		stage.add_child(charm)
		for j in 3: await RenderingServer.frame_post_draw
		var img := stage.get_texture().get_image()
		img.resize(160,160,Image.INTERPOLATE_LANCZOS)
		img.fix_alpha_edges()
		var err := img.save_png(TrinketCatalog.get_icon_path(info.id))
		if err != OK:
			push_error("Unable to render "+info.id)
			quit(1)
			return
		charm.queue_free()
	print("Baked all charm portraits")
	quit()
