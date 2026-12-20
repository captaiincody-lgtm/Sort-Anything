extends Node
## Use an empty APPDATA. Set NIGHT_SHOTS to an existing directory for rendered QA.
var errors := 0

func check(pass_test: bool, msg: String) -> void:
	if not pass_test:
		errors += 1
		push_error(msg)

func shot(id: String) -> void:
	for j in 4: await get_tree().process_frame
	var folder := OS.get_environment("NIGHT_SHOTS")
	if not folder.is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join(id+".png"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var pc := AliceComputerUI.new()
	add_child(pc)
	pc.open_computer()
	await shot("desktop")
	check(GameState.desktop_read.is_empty(),"Opening the desktop read mail")
	pc._show_app("mail")
	await shot("mail")
	check(GameState.desktop_read.size()==1,"Unread count")
	pc._select(3)
	await shot("letter")
	pc._show_app("mxn")
	await shot("chat")
	pc._select(3)
	pc._reply(3,1)
	await shot("sent")
	GameState.desktop_replies = {}
	GameState.load_game()
	check(GameState.desktop_replies.get("jack_fm")==1 and GameState.desktop_read.size()==2,"Reply or mail not saved")
	SoundManager.play_music("vinyl_punk_sk8r")
	pc._show_app("music")
	for idx in pc._tracks.size():
		pc._select(idx)
		await get_tree().process_frame
		check(pc._speaker.playing and pc._speaker.stream.get_length()>20 and not pc._speaker.stream.loop,"Track %d" % idx)
		check(SoundManager._bgm_player.stream_paused,"Two music players")
		if idx==1: await shot("vinyl")
		if idx==7: await shot("music")
	pc._toggle()
	check(pc._speaker.stream_paused,"Pause")
	pc._toggle()
	pc._speaker.finished.emit()
	check(pc._playing==0 and SoundManager._bgm_player.stream.loop,"Wraparound and vinyl loop")
	pc._show_app("mail")
	check(pc._speaker.playing,"Background playback")
	pc.close_computer()
	check(not pc._speaker.playing and not SoundManager._bgm_player.stream_paused and SoundManager._current_music_key=="vinyl_punk_sk8r","Record resume")
	var pause := PauseSettingsUI.new()
	add_child(pause)
	pause.open_menu(false)
	await shot("pause")
	pause._show_sheet(1)
	pause._mix["Effects"].value = .55
	check(is_equal_approx(GameState.mix_levels.Effects,.55),"Mix slider")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects"))),.55),"Effects bus")
	GameState.load_game()
	check(is_equal_approx(GameState.mix_levels.Effects,.55),"Mixer save")
	await shot("audio")
	get_tree().paused = false
	pause.visible = false
	var shop := ButtonShopUI.new()
	add_child(shop)
	shop.open_shop(false)
	await shot("phone")
	shop.close_shop()
	shop.open_shop(true)
	await shot("shop")
	print("After hours checks finished with %d failures" % errors)
	get_tree().quit(1 if errors else 0)
