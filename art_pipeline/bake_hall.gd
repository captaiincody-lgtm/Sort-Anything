extends Node3D
## Bake the fixed security camera to a compact MJPEG resource. Render from a fresh profile.
## Temporarily copy bake_hall.gd and bake_hall.tscn to tests/ (.gdignore skips art_pipeline).
## godot --path . --fixed-fps 24 --resolution 640x360 res://tests/bake_hall.tscn
func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var hall := preload("res://scenes/Hallway.tscn").instantiate()
	add_child(hall)
	hall.process_mode = Node.PROCESS_MODE_DISABLED
	hall._player.hide()
	hall._player.set_mouse_captured(false)
	for c in hall.get_children():
		if c is CanvasLayer: c.hide()
	for node in hall.find_children("*","Label3D",true,false):
		if node.text=="SORT ANYTHING!": node.hide()
	var view := Camera3D.new()
	add_child(view)
	view.fov = 48.
	view.position = Vector3(-.24,1.55,2.98)
	view.look_at(Vector3(0,1.44,-8.))
	var origin := view.transform
	view.make_current()
	var woman := preload("res://scripts/shared/VeiledVisitor.gd").new()
	add_child(woman)
	woman.appear("edge",-1.)
	woman.hide()
	for i in 8: await RenderingServer.frame_post_draw
	var album := Resource.new()
	var samples := []
	var times := PackedInt32Array()
	for i in 216:
		# Long unbroken take. The camera drops frames before she moves.
		if i<132 and i%6!=0: continue
		if i>=132 and i<188 and i%3!=0: continue
		var t := i/24.
		view.transform = origin
		if i>=60:
			woman.show()
			woman.pose((i-times[-1])/24.)
			var enter := smoothstep(2.5,4.5,t)
			var move := clampf((t-7.83)/1.17,0.,1.)
			var rush := smoothstep(0.,1.,pow(move,1.36))
			var sway := sin(move*TAU*2.45)*.11*sin(move*PI)
			var heel := cos(move*TAU*5.)*.068*sin(move*PI)
			woman.position = Vector3(lerpf(2.1*(1.-enter),-.23,rush)+sway,heel-.24*rush,lerpf(-10.2,2.715,rush))
			woman.look_at(Vector3(view.position.x,woman.position.y,view.position.z),Vector3.UP,true)
			woman.rotation.x += .115*sin(move*PI)
			woman._head.rotation.z += .46*smoothstep(6.35,6.57,t)-.21*rush
			for j in 2:
				woman._arms[j].rotation.x += (.73*sin(move*TAU*2.45+j*PI)*sin(move*PI)-.94*rush)
				woman._arms[j].rotation.z += (1-2*j)*rush*.32
			view.rotation.z += sin(t*56.)*.022*rush
		await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		if OS.get_environment("TAKE")!="": pic.save_png(OS.get_environment("TAKE").path_join(str(i)+".png"))
		samples.append(pic.save_jpg_to_buffer(.75))
		times.append(i)
	album.set_meta("samples",samples)
	album.set_meta("time",times)
	var err := ResourceSaver.save(album,"res://assets/hall_cam.res")
	print("saved ",samples.size()," frames, result ",err)
	get_tree().quit(err)
