extends Node
## Run tests/candy_art.tscn with -- --icons to bake 64px jar and tray labels.
## --sheet <directory> also writes individual orthographic renders for inspection.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var sheet := args.find("--sheet")
	var bake := args.has("--icons")
	var render := bake or sheet >= 0
	if (sheet >= 0 and sheet + 1 == args.size()) or (render and DisplayServer.get_name() == "headless"):
		push_error("Candy renders require a graphical renderer and --sheet needs an output directory")
		get_tree().quit(1)
		return
	var ids := CandyCatalog.get_varieties().map(func(v): return v.id)
	ids.append(CandyCatalog.GOLDEN_ID)
	var triangles := 0
	var failures := 0
	var view := SubViewport.new()
	view.size = Vector2i(384, 384)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.01
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff0fa")
	camera.environment.ambient_light_energy = 0.51
	view.add_child(camera)
	for p in [Vector3(-0.55, 1.1, 0.42), Vector3(0.48, 0.46, -0.95)]:
		var light := DirectionalLight3D.new()
		view.add_child(light)
		light.position = p
		light.look_at(Vector3.ZERO)
		light.light_color = Color("fff1d9") if p.x < 0 else Color("ccdcff")
		light.light_energy = 1.04 if p.x < 0 else 0.62
	var item := MeshInstance3D.new()
	view.add_child(item)
	for id in ids:
		var path := CandyCatalog.get_model_path(id)
		item.mesh = AssetHelper.extract_first_mesh(path, CandyCatalog.get_texture_path(id))
		var box := item.mesh.get_aabb()
		var mat := item.mesh.surface_get_material(0) as StandardMaterial3D
		var arrays := item.mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_INDEX].size() / 3
		var index := CandyCatalog.get_index_by_id(id)
		if index >= 0:
			var spec := CandyCatalog.get_by_index(index)
			triangles += count * spec.count
			if box.size.x > spec.dx or box.size.y > spec.dy + 0.0001 or box.size.z > spec.dz:
				push_error("Tray spacing exceeded by " + id + " " + str(box.size))
				failures += 1
		var valid := item.mesh is ArrayMesh and item.mesh.get_surface_count() == 1 and mat != null and mat.albedo_texture != null
		if not valid or arrays[Mesh.ARRAY_TEX_UV] == null or absf(box.position.y) > 0.0001 or box.size[box.size.min_axis_index()] <= 0.0:
			push_error("Check candy mesh, UVs and origin for " + id)
			failures += 1
		if not render:
			var label := load(CandyCatalog.get_icon_path(id)) as Texture2D
			if label == null or label.get_size() != Vector2(64,64):
				push_error("Missing or incorrectly sized label for " + id)
				failures += 1
			continue
		var angle := 56.0
		if id in ["candy_corn", "boo_mallow", "sour_skull", "eyeball_gum", "lollipop", "gold_coin"]:
			angle = 66.0
		if id == "taffy_squish":
			angle = 66.0
		if id == "gummy_worm":
			angle = 71.0
		if id == "caramel_apple":
			angle = 28.0
		var tilt := deg_to_rad(angle)
		item.rotation.y = deg_to_rad(12.0 if id not in ["sour_skull", "boo_mallow", "caramel_apple", "candy_corn"] else -9.0)
		camera.position = Vector3(0, sin(tilt), cos(tilt))
		camera.look_at(Vector3.ZERO)
		var points := item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var rect := Rect2()
		for point in points:
			var local := camera.global_basis.inverse() * (item.global_basis * point)
			rect = rect.expand(Vector2(local.x, local.y))
		camera.size = maxf(rect.size.x, rect.size.y) * 1.12
		camera.position += camera.global_basis * Vector3(rect.get_center().x, rect.get_center().y, 0.0)
		for frame in 3:
			await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		if sheet >= 0:
			if image.save_png(args[sheet+1].path_join(id + ".png")) != OK:
				failures += 1
		if bake:
			image.resize(64, 64, Image.INTERPOLATE_LANCZOS)
			var src := image.duplicate() as Image
			for y in range(1,63):
				for x in range(1,63):
					var col := src.get_pixel(x,y)
					if col.a > 0.48:
						col.a = 1.0
						image.set_pixel(x,y,col)
					else:
						var outline := false
						for v in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
							if src.get_pixel(x+v.x,y+v.y).a > 0.48:
								outline = true
								break
						image.set_pixel(x,y,Color("36162f") if outline else Color.TRANSPARENT)
			image.fix_alpha_edges()
			if image.save_png(CandyCatalog.get_icon_path(id)) != OK:
				failures += 1
	print("Candy art: ",ids.size()," pieces, ",triangles," triangles at full count, ",failures," failures")
	view.queue_free()
	for child in SoundManager.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	for frame in 8:
		await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
