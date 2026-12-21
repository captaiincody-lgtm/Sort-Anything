extends Node

## Master feeds the listener. Room beds, music and one-shot effects have independent trims.
var tone := preload("res://scripts/autoload/RoomTone.gd").new()
var _hushed := false
var _last_hit := {}
const FX_TRIM := {
	"fish_catch":-9., "bubble_pop":-4., "pellet_plop":-4., "diving_board_boing":-5.,
	"diving_board_creak":-4., "button_plink":-4., "button_rattle":-2., "tin_pour":-3.,
	"shrink_down":-8., "grow_up":-8., "giant_grow":-5., "shrink_sip":-3., "clock_chime":-3.,
	"dog_bark":-5., "cat_meow":-4., "guitar_strum":-4., "rat_squeak":-3.,
	"phone_unlock":-3., "phone_lock":-3., "lid_pop":-3., "wizard_tornado":-3.,
	"wizard_laugh":-3., "supper_ready":4., "plush_scrunch":-3., "frank_buzz":-5.
}
# Avoid stacking identical transients when a whole handful lands in one physics tick.
const SPACING_MS := {"button_plink":48, "button_click":36, "candy_pickup":32,
	"candy_jar_drop":39,"drawer_slide":220,"button_rattle":120,"flask":65}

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
var _bgm_fade_tween: Tween = null
const BGM_NORMAL_DB := -10.5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in GameState.mix_levels:
		if AudioServer.get_bus_index(key)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,key)
	add_child(tone)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"),AudioEffectSpectrumAnalyzer.new())
	var guard := AudioEffectHardLimiter.new()
	guard.ceiling_db = -1.
	AudioServer.add_bus_effect(0,guard)
	_load_streams()
	_load_music()

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_pool.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = "Music"
	_bgm_player.volume_db = BGM_NORMAL_DB
	add_child(_bgm_player)

	GameState.settings_changed.connect(_apply_audio_settings)
	_apply_audio_settings()



func _load_music() -> void:
	var tracks := {
		"bedroom": "res://assets/audio/bgm_bedroom.ogg",
		"aquarium": "res://assets/audio/bgm_aquarium.ogg",
		"hallway": "res://assets/audio/bgm_hallway_cozy.ogg",
		"halloween": "res://assets/audio/bgm_halloween_upbeat.ogg",
		"potion_pantry": "res://assets/audio/bgm_potion_pantry.ogg",
		"parlour": "res://assets/audio/bgm_parlour_waltz.ogg",
		"prize_vault": "res://assets/audio/bgm_prize_vault.ogg",
		"vinyl_punk_sk8r": "res://assets/audio/vinyl_punk_sk8r.ogg",
		"vinyl_metal_crypt": "res://assets/audio/vinyl_metal_crypt.ogg",
		"vinyl_emo_anthem": "res://assets/audio/vinyl_emo_anthem.ogg",
		"vinyl_kawaii_pop": "res://assets/audio/vinyl_kawaii_pop.ogg",
		"vinyl_dreamy_girl": "res://assets/audio/vinyl_dreamy_girl.ogg",
		"bookshop": "res://assets/audio/bookshop_theme.wav",
	}
	for key in tracks.keys():
		var path: String = tracks[key]
		if ResourceLoader.exists(path):
			var stream := load(path)
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = true
			elif stream is AudioStreamWAV:
				(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
				(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * float((stream as AudioStreamWAV).mix_rate))
			_music_streams[key] = stream


func _cancel_bgm_fade() -> void:
	if _bgm_fade_tween != null and _bgm_fade_tween.is_valid():
		_bgm_fade_tween.kill()
	_bgm_fade_tween = null


func enter_room(key: String, ambience := "") -> void:
	tone.enter(key if ambience.is_empty() else ambience)
	_hushed = false
	play_music(key)
	if GameState.bgm_enabled:
		fade_in_music(.62)


func music_level(key: String) -> float:
	# Source averages range from -40 dBFS (pantry) to -17 (waltz).
	match key:
		"potion_pantry": return 7.
		"parlour","vinyl_dreamy_girl": return -14.
		"hallway","halloween": return BGM_NORMAL_DB
		_: return -12.


func play_music(track_key: String) -> void:
	if track_key == _current_music_key and _bgm_player.playing:
		_cancel_bgm_fade()
		_bgm_player.volume_db = music_level(track_key)
		return
	if not _music_streams.has(track_key):
		return
	_cancel_bgm_fade()
	_current_music_key = track_key
	_bgm_player.stream = _music_streams[track_key]
	_bgm_player.volume_db = music_level(track_key)
	if GameState.bgm_enabled and not _hushed:
		_bgm_player.play()
	else:
		_bgm_player.stop()


func abrupt_stop_music() -> void:
	"""Instantly cuts background music dead silent (used when inspecting hidden horror Polaroids)."""
	_hushed = true
	tone.hush(true)
	_cancel_bgm_fade()
	if _bgm_player:
		_bgm_player.stop()


func fade_in_music(duration: float = 2.6) -> void:
	"""Gradually fades the current room's background music back up to normal volume."""
	_hushed = false
	tone.hush(false)
	_cancel_bgm_fade()
	if not _bgm_player or not GameState.bgm_enabled:
		return
	if _bgm_player.stream == null and _current_music_key != "" and _music_streams.has(_current_music_key):
		_bgm_player.stream = _music_streams[_current_music_key]
	if _bgm_player.stream == null:
		return
	_bgm_player.volume_db = -42.0
	if not _bgm_player.playing:
		_bgm_player.play()
	_bgm_fade_tween = create_tween()
	_bgm_fade_tween.tween_property(_bgm_player, "volume_db", music_level(_current_music_key), maxf(0.25, duration)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func is_music_playing() -> bool:
	return _bgm_player != null and _bgm_player.playing


func _load_streams() -> void:
	var names := [
		"step_rug","ui_click","desk_on","key_tap","drawer_slide","needle","flask","paper_sleeve",
		"candy_pickup",
		"supper_ready", "supper_turntable", "supper_latch",
		"candy_stack",
		"candy_drop",
		"hand_scoop",
		"candy_eat_crunch",
		"happy_sigh",
		"thunder_rumble",
		"rat_pat",
		"phone_dial",
		"phone_hangup",
		"phone_unlock",
		"phone_lock",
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
		"plush_scrunch_0", "plush_scrunch_1", "plush_scrunch_2",
		"light_switch",
		"coffee_sip",
		"step_bare_wood_0", "step_bare_wood_1", "step_bare_wood_2",
		"step_bare_rug_0", "step_bare_rug_1", "step_bare_rug_2",
		"step_bare_bed_0", "step_bare_bed_1", "step_bare_bed_2",
		"step_bare_stone_0", "step_bare_stone_1", "step_bare_stone_2",
		"step_shoe_wood_0", "step_shoe_wood_1", "step_shoe_wood_2",
		"step_shoe_rug_0", "step_shoe_rug_1", "step_shoe_rug_2",
		"step_shoe_bed_0", "step_shoe_bed_1", "step_shoe_bed_2",
		"step_shoe_stone_0", "step_shoe_stone_1", "step_shoe_stone_2",
		"step_candy_crinkle_0", "step_candy_crinkle_1", "step_candy_crinkle_2",
		"step_vial_clink_0", "step_vial_clink_1", "step_vial_clink_2",
		"alice_sniffle_0", "alice_sniffle_1",
		"alice_sneeze_0", "alice_sneeze_1", "alice_sigh", "alice_yawn", "alice_giggle",
		"candy_jar_drop_0", "candy_jar_drop_1", "candy_jar_drop_2",
		"candy_jar_drop_3", "candy_jar_drop_4", "candy_jar_drop_5",
		"cat_purr_0", "cat_purr_1",
		"water_splash_in", "water_splash_out",
		"water_drip_0", "water_drip_1", "water_drip_2",
		"bubble_pop_0", "bubble_pop_1",
		"net_swoosh", "fish_catch", "pellet_plop",
		"diving_board_boing", "diving_board_creak", "dive_splash_big",
		"ladder_rung_0", "ladder_rung_1", "ladder_rung_2",
		"button_click_0", "button_click_1", "button_click_2",
		"button_plink_0", "button_plink_1", "button_plink_2",
		"button_rattle", "tin_pour", "giant_grow", "clock_chime",
		"prize_vac", "prize_pop_0", "prize_pop_1", "prize_pop_2", "sack_dump", "toss_whoosh",
		"hoop_score_0", "hoop_score_1", "hoop_score_2", "hoop_wrong", "hoop_miss",
		"combo_up", "fever_start", "shuffle_alarm", "ufo_warble", "bonus_hit", "ticket_spit",
		"claw_drop", "claw_grab", "prize_chute", "jackpot", "tixe_beep", "shelf_full", "konami_1up",
		"wizard_laugh", "wizard_tornado", "wizard_smoke_sigh",
		"shrink_sip", "shrink_down", "grow_up",
		"book_thwack_0", "book_thwack_1", "book_thwack_2",
		"page_flutter_0", "page_flutter_1",
		"owl_hoot", "cart_roll",
		"phone_ring", "phone_answer", "phone_end", "text_chime",
		"keypad_beep", "keypad_ok", "keypad_no", "key_turn", "cabinet_creak", "pill_rattle",
		"murky_glug", "flicker_hum", "garage_door",
		"tool_clank_0", "tool_clank_1", "tool_clank_2", "screw_rattle",
		"trash_bag", "bin_drop", "tape_rip", "marker_squeak", "idea_ding", "broom_sweep",
		"shadow_sting", "light_pop", "breath",
	]
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)


func get_stream(name: String) -> AudioStream:
	return _streams.get(name, null)


func _apply_audio_settings() -> void:
	for key in GameState.mix_levels:
		var bus := AudioServer.get_bus_index(key)
		var level := float(GameState.mix_levels[key])
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,level)))
		AudioServer.set_bus_mute(bus,level<=0.)
	AudioServer.set_bus_mute(0,GameState.master_volume<=0.)
	var vol := clampf(GameState.master_volume, 0.0001, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(vol))
	if _bgm_player and _bgm_player.stream:
		if GameState.bgm_enabled and not _hushed:
			if not _bgm_player.playing:
				_bgm_player.play()
		else:
			_bgm_player.stop()


func play_sfx(name: String, pitch: float = 1.0, volume_db: float = -4.0) -> void:
	if not _streams.has(name):
		return
	var group := name.rsplit("_",true,1)[0] if name.right(1).is_valid_int() else name
	if SPACING_MS.has(group):
		var now := Time.get_ticks_msec()
		if now - int(_last_hit.get(group,-1000)) < SPACING_MS[group]: return
		_last_hit[group] = now
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[name]
	p.pitch_scale = clampf(pitch, 0.4, 3.6)
	p.volume_db = volume_db + float(FX_TRIM.get(group,0.))
	p.play()


var _last_step_var: Dictionary = {}


func _pick_variation(prefix: String, count: int) -> String:
	var prev: int = int(_last_step_var.get(prefix, -1))
	var idx := randi() % count
	if count > 1 and idx == prev:
		idx = (idx + 1 + (randi() % (count - 1))) % count
	_last_step_var[prefix] = idx
	return "%s_%d" % [prefix, idx]


func play_footstep(surface: String, is_barefoot: bool, intensity: float = 1.0, on_candy: bool = false, on_vial: bool = false) -> void:
	var surf := surface
	if surf != "wood" and surf != "rug" and surf != "bed" and surf != "stone":
		surf = "wood"
	var footwear := "bare" if is_barefoot else "shoe"
	var key := _pick_variation("step_%s_%s" % [footwear, surf], 3)

	# Light cozy padding when barefoot; firmer crisp heel/sole when wearing goth boots!
	var base_db := -13.0 if is_barefoot else -8.5
	if surf == "rug":
		base_db -= 1.8
	elif surf == "bed":
		base_db += 0.8
	var db_mod := lerpf(-5.5, 2.5, clampf((intensity - 0.55) / 0.85, 0.0, 1.0))
	var pitch := randf_range(0.94, 1.07) * lerpf(0.95, 1.04, clampf(intensity - 0.5, 0.0, 1.0))
	play_sfx(key, pitch, base_db + db_mod)

	if on_candy:
		play_candy_squish(intensity < 0.78)
	if on_vial:
		play_vial_step(intensity < 0.78)


func play_candy_squish(soft: bool = false) -> void:
	var key := _pick_variation("step_candy_crinkle", 3)
	var db := -12.5 if soft else -7.2
	play_sfx(key, randf_range(0.92, 1.10), db)


func play_vial_step(soft: bool = false) -> void:
	var key := _pick_variation("step_vial_clink", 3)
	var db := -12.0 if soft else -7.5
	play_sfx(key, randf_range(0.93, 1.12), db)


func play_sniffle() -> void:
	var key := _pick_variation("alice_sniffle", 2)
	play_sfx(key, randf_range(0.97, 1.04), -11.5)


func play_pickup(streak: int = 0) -> void:
	var p := 0.94 + randf_range(-0.06, 0.08)
	play_sfx("candy_pickup", p, -5.0)


func play_candy_jar_drop() -> void:
	"""Plays one of 6 organic, realistic candy-into-glass-jar sound variations with gentle pitch/volume variance."""
	var key := _pick_variation("candy_jar_drop", 6)
	if _streams.has(key):
		play_sfx(key, randf_range(0.93, 1.08), randf_range(-5.2, -3.2))
	else:
		play_sfx("jar_clink", randf_range(0.92, 1.10), -4.5)


func play_cat_purr(vol_db: float = -6.0) -> void:
	var key := _pick_variation("cat_purr", 2)
	play_sfx(key, randf_range(0.95, 1.06), vol_db)


func play_jar_combo(_combo: int = 0) -> void:
	play_candy_jar_drop()


func play_stack_combo(_combo: int = 0) -> void:
	play_candy_jar_drop()


func set_desktop_active(active: bool) -> void:
	_bgm_player.stream_paused = active
