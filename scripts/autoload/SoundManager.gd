extends Node

## Global SoundManager autoload: pooled tactile ASMR SFX + per-scene studio FluidSynth BGM!
## - Hallway Hub: lighthearted, sunny, non-Halloween cozy theme (bgm_hallway_cozy.ogg)
## - Halloween Candy Room: upbeat, fun, bouncy Halloween theme (bgm_halloween_upbeat.ogg)

const SFX_POOL_SIZE := 16

const PENTATONIC_RATIOS: Array[float] = [
	1.000, 1.122, 1.260, 1.498, 1.682,
	2.000, 2.245, 2.520, 2.997, 3.364,
]

var _streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _bgm_player: AudioStreamPlayer
var _current_music_key: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_streams()
	_load_music()

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Master"
	_bgm_player.volume_db = -10.5
	add_child(_bgm_player)

	GameState.settings_changed.connect(_apply_audio_settings)
	_apply_audio_settings()
	play_music("hallway")


func _load_music() -> void:
	var tracks := {
		"hallway": "res://assets/audio/bgm_hallway_cozy.ogg",
		"halloween": "res://assets/audio/bgm_halloween_upbeat.ogg",
		"potion_pantry": "res://assets/audio/bgm_potion_pantry.ogg",
		"vinyl_punk_sk8r": "res://assets/audio/vinyl_punk_sk8r.ogg",
		"vinyl_metal_crypt": "res://assets/audio/vinyl_metal_crypt.ogg",
		"vinyl_emo_anthem": "res://assets/audio/vinyl_emo_anthem.ogg",
		"vinyl_kawaii_pop": "res://assets/audio/vinyl_kawaii_pop.ogg",
		"vinyl_dreamy_girl": "res://assets/audio/vinyl_dreamy_girl.ogg",
	}
	for key in tracks.keys():
		var path: String = tracks[key]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			_music_streams[key] = stream


func play_music(track_key: String) -> void:
	if track_key == _current_music_key and _bgm_player.playing:
		return
	if not _music_streams.has(track_key):
		return
	_current_music_key = track_key
	_bgm_player.stream = _music_streams[track_key]
	if GameState.bgm_enabled:
		_bgm_player.play()
	else:
		_bgm_player.stop()


func _load_streams() -> void:
	var names := [
		"candy_pickup",
		"candy_stack",
		"candy_drop",
		"hand_scoop",
		"candy_eat_crunch",
		"happy_sigh",
		"thunder_rumble",
		"rat_pat",
		"phone_dial",
		"phone_hangup",
		"guitar_strum",
		"jar_clink",
		"lid_pop",
		"chain_jingle",
		"trinket_chime",
		"kid_thankyou",
		"crt_static",
		"frank_buzz",
		"rat_squeak",
		"bag_pour",
		"set_complete",
		"radar_ping",
		"dog_bark",
		"cat_meow",
		"pet_happy",
		"upgrade_buy",
		"door_open",
		"door_knock",
		"sleep_snore",
		"mxn_chime",
		"paper_rustle",
		"closet_creak",
		"puzzle_snap",
		"potion_pour",
		"potion_purify",
	]
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)


func get_stream(name: String) -> AudioStream:
	return _streams.get(name, null)


func _apply_audio_settings() -> void:
	var vol := clampf(GameState.master_volume, 0.0001, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(vol))
	if _bgm_player and _bgm_player.stream:
		if GameState.bgm_enabled:
			if not _bgm_player.playing:
				_bgm_player.play()
		else:
			_bgm_player.stop()


func play_sfx(name: String, pitch: float = 1.0, volume_db: float = -4.0) -> void:
	if not _streams.has(name):
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[name]
	p.pitch_scale = clampf(pitch, 0.4, 3.6)
	p.volume_db = volume_db
	p.play()


func play_pickup(streak: int = 0) -> void:
	var p := 0.92 + float(streak % 8) * 0.055 + randf_range(-0.03, 0.03)
	play_sfx("candy_pickup", p, -5.0)


func play_jar_combo(combo: int) -> void:
	var idx := clampi(combo % PENTATONIC_RATIOS.size(), 0, PENTATONIC_RATIOS.size() - 1)
	var ratio := PENTATONIC_RATIOS[idx]
	play_sfx("jar_clink", ratio, -3.5)
	play_sfx("candy_stack", ratio * 0.5, -9.0)


func play_stack_combo(combo: int) -> void:
	play_jar_combo(combo)
