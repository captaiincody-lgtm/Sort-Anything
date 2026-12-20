extends Node
var failures := 0
func check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func shot(id: String) -> void:
	for j in 3: await get_tree().process_frame
	if OS.get_environment("TAKE")!="":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("TAKE").path_join(id+".png"))

func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	SoundManager.enter_room("bedroom")
	var pc := AliceComputerUI.new()
	add_child(pc)
	pc.open_computer()
	pc._show_app("music")
	pc._select(5)
	pc._show_app("folder")
	var archive := pc._files
	await shot("home")
	for id in [4,7,8,9,10,11,12]:
		archive.browse(id)
		await get_tree().process_frame
	await shot("tree")
	archive.play()
	check(pc._speaker.stream_paused,"Music was not interrupted")
	await shot("start")
	archive._elapsed = 5.6
	await shot("wait")
	archive._elapsed = 8.67
	await shot("rush")
	archive._elapsed = 9.
	await shot("black")
	check(not archive._image.visible,"Camera did not cut")
	archive._process(.52)
	check(not archive.playing() and not pc._speaker.stream_paused,"Song did not resume")
	archive.play()
	pc.close_computer()
	check(not SoundManager._bgm_player.stream_paused and not archive.playing(),"Closing computer left the tape active")
	print("Recording checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
