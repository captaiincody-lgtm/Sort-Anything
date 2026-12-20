extends Node
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var s := SoundManager
	var tone := s.tone
	for key in ["bedroom","hallway","potion_pantry","halloween","parlour","aquarium"]:
		s.enter_room(key)
		tone._process(2.)
		check(tone._voices.has(key) and tone._voices[key].playing and tone._voices[key].stream.loop,key+" tone")
		check(s._current_music_key==key and s.is_music_playing(),key+" music")
		check(tone._voices.size()==(2 if key=="aquarium" else 1),key+" stale ambience")
	tone.dive(true,.85)
	tone._process(2.)
	check(tone._voices.deep.volume_db > -16 and tone._voices.aquarium.volume_db < -58,"Dive crossfade")
	check(tone._low_pass.cutoff_hz<1800.,"Depth filter")
	s.abrupt_stop_music()
	s._apply_audio_settings()
	check(not s.is_music_playing() and tone._voices.deep.volume_db < -60,"Photo silence")
	s.fade_in_music()
	s.enter_room("hallway")
	tone._process(2.)
	check(not AudioServer.is_bus_effect_enabled(tone._music_bus,0) and tone._voices.size()==1,"Leaving tank")
	GameState.bgm_enabled = false
	s._apply_audio_settings()
	check(not s.is_music_playing() and tone._voices.hallway.playing,"Music switch stopped ambience")
	for bus in ["Music","Effects","Ambience"]:
		GameState.mix_levels[bus] = 0.
		s._apply_audio_settings()
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index(bus)),bus+" mute")
		GameState.mix_levels[bus] = 1.
	for cue in ["flask","step_rug","ui_click","drawer_slide","desk_on","key_tap","needle","paper_sleeve"]:
		check(s.get_stream(cue)!=null,cue)
	var idx := s._pool_idx
	for j in 20: s.play_sfx("candy_jar_drop_%d" % (j%6))
	check(s._pool_idx==idx+1,"Repeated sounds stacked")
	print("Room audio checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
