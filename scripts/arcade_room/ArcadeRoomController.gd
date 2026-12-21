class_name ArcadeRoomController
extends Node3D

## Room 5: THE ARCADE PRIZE VAULT
##  - 9,999 prizes: 30 kinds in 6 categories (Plush, Toys, Sweets, Gags, Bling, Retro) heaped in a bank vault,
##    plus 99 jackpots that only come out of the three claw machines.
##  - [Hold LMB] the Prize Vac sucks up a mixed sackful. Step up to the TOSS LINE and the sack empties into the
##    Sort-O-Tron 9000, which feeds bundles to your hand one at a time.
##  - Toss each bundle into its category's neon hoop: hits build a combo (x1..x5 tickets), 25 in a row starts
##    FEVER. As the vault empties, the hoops slide and SHUFFLE; a bonus UFO pays x5. Misses roll back to the hopper.
##  - Sorted prizes shoot up pneumatic tubes into the display cases. Tickets buy upgrades from TIX-E and claw plays.

signal exit_to_hallway_requested()

const REACH := 3.6
const KONAMI := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]

var vault: PrizeVault
var mgr: PrizeManager
var station: TossStation
var _player: FirstPersonController
var _hud: ArcadeHUD
var _pause_ui: PauseSettingsUI
var _binder_ui: TrinketBinderUI
var _phone: CellPhoneHUD
var _shop_ui: ArcadeShopUI
var _pixel_overlay: ColorRect
var _ui_open := false
var _is_paused := false
var _claw: ClawMachine = null
var _completed := false
var _in_zone := false
var _vac_sfx := 0.0
var _pop_sfx := 0.0
var _save_t := 0.0
var _tixe_t := 0.0
var _keys: Array[int] = []
var _konami_aim := false
var _popups: Array = []
var _tickets_won := 0
var _hold_sig := ""


func _ready() -> void:
	SoundManager.enter_room("prize_vault", "hallway")
	_setup_environment()
	mgr = PrizeManager.new()
	mgr.name = "Prizes"
	vault = PrizeVault.new()
	vault.name = "PrizeVault"
	add_child(vault)
	vault.build(mgr)
	station = vault.station
	_setup_player()
	_setup_prizes()
	_setup_ui()
	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.tickets_changed.connect(func(_t): _refresh_hud(); if _phone != null: _phone.refresh_badge())
	_sync_pixel_shader()
	_completed = GameState.completed_rooms.has("arcade_vault")
	_sync_story_key()
	PeripheralHaunt.attach(self, [Vector3(-6.5, 0.0, -6.0), Vector3(6.5, 0.0, -6.0), Vector3(-6.5, 0.0, 6.0), Vector3(6.5, 0.0, 6.0)] as Array[Vector3])
	_tickets_won = int(GameState.prize_room_state.get("tickets_won", 0))
	station.best_combo = int(GameState.prize_room_state.get("best_combo", 0))
	for d in vault.displays:
		for t in d.kinds:
			d.set_count(t, mgr.sorted[t])
	_refresh_hud()
	_update_hiscore()
	_hud.show_toast("Welcome to the Prize Vault! [Hold LMB] Vacuum prizes, then step up to the TOSS LINE.", 5.5, Color("4fe3ff"))


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.03, 0.1)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.72, 1.0)
	e.ambient_light_energy = 0.265
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.ssao_radius = 0.21
	e.ssao_intensity = 3.0
	e.ssao_light_affect = 0.72
	e.glow_enabled = true
	e.glow_intensity = 0.63
	e.glow_bloom = 0.025
	e.glow_hdr_threshold = 0.9
	env.environment = e
	add_child(env)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.default_floor_surface = "carpet"
	_player.position = PrizeVault.SPAWN
	_player.held_visual_factory = func(t: int) -> Node3D:
		var n := Node3D.new()
		var mi := PrizeCatalog.make_node(t, 0.42)
		mi.position = -PrizeCatalog.center_of(t) * mi.scale.x
		n.add_child(mi)
		return n
	add_child(_player)


func _setup_prizes() -> void:
	add_child(mgr)
	mgr.setup(_player)
	mgr.sack_changed.connect(_on_sack_changed)
	mgr.hopper_changed.connect(func(): vault.sorter_counter.text = "%d IN HOPPER" % mgr.hopper_total)
	mgr.shelf_filled.connect(_on_shelf_filled)
	vault.sorter_counter.text = "%d IN HOPPER" % mgr.hopper_total
	station.landed.connect(_on_landed)
	station.tossed.connect(func(_t, _n): SoundManager.play_sfx("toss_whoosh", randf_range(0.95, 1.1), -4.0))
	station.parcel_arrived.connect(_on_parcel)
	station.combo_changed.connect(_on_combo)
	station.fever_changed.connect(_on_fever)
	station.shuffle_warning.connect(func():
		SoundManager.play_sfx("shuffle_alarm", 1.0, -2.0)
		_hud.shout("SHUFFLE!", Color("ff3b5c"), 1.6))
	station.shuffled.connect(func(): _hud.show_toast("The hoops have moved! Watch the colors.", 2.0, Color("ff3b5c")))
	station.ufo_changed.connect(func(on: bool):
		if on:
			SoundManager.play_sfx("ufo_warble", 1.0, -4.0)
			_hud.shout("BONUS UFO!", Color("ffe45c"), 1.4))
	for k in vault.claws.size():
		var cm: ClawMachine = vault.claws[k]
		cm.won.connect(_on_jackpot)
		cm.missed.connect(func(reason: String): _hud.show_toast(reason, 2.2, Color("ff6fb1")))
		cm.finished.connect(_on_claw_finished)
		cm.won_key.connect(_on_key_won)
	_level_update()


func _setup_ui() -> void:
	var px_layer := CanvasLayer.new()
	px_layer.layer = 5
	add_child(px_layer)
	_pixel_overlay = ColorRect.new()
	_pixel_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pixel_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/shaders/pixel_retro.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/pixel_retro.gdshader")
		_pixel_overlay.material = sm
	px_layer.add_child(_pixel_overlay)
	_hud = ArcadeHUD.new()
	add_child(_hud)
	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_modals)
	add_child(_binder_ui)
	_phone = CellPhoneHUD.new()
	_phone.accent = Color("4fe3ff")
	_phone.can_afford_fn = func() -> bool:
		for k in GameState.PRIZE_UPGRADE_DEFS.keys():
			var cost := GameState.get_prize_upgrade_cost(k)
			if cost >= 0 and GameState.prize_tickets >= cost:
				return true
		return false
	add_child(_phone)
	_shop_ui = ArcadeShopUI.new()
	_shop_ui.shop_closed.connect(_close_modals)
	add_child(_shop_ui)
	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_close_pause)
	_pause_ui.return_hallway_requested.connect(func():
		_close_pause()
		_leave())
	add_child(_pause_ui)


func _sync_pixel_shader() -> void:
	if _pixel_overlay == null:
		return
	_pixel_overlay.visible = GameState.pixel_camera_enabled
	if _pixel_overlay.material is ShaderMaterial:
		(_pixel_overlay.material as ShaderMaterial).set_shader_parameter("pixel_size", GameState.pixel_size)


func _refresh_hud() -> void:
	if _hud == null or mgr == null:
		return
	_hud.set_progress(mgr.sorted_total(), PrizeCatalog.TOTAL, mgr.shelves_full(), PrizeCatalog.REGULAR)
	_hud.set_tickets(GameState.prize_tickets)
	if mgr.sorted_total() >= PrizeCatalog.TOTAL and not _completed:
		_completed = true
		var unlocked := GameState.complete_room("arcade_vault")
		SoundManager.play_sfx("jackpot", 1.0, 0.0)
		_hud.shout("HIGH SCORE!", Color("ffe45c"), 3.0)
		_hud.show_toast("★ ALL 9,999 PRIZES SORTED! The vault is spotless%s ★" % ("! Unlocked '%s'" % unlocked if unlocked != "" else ""), 6.5, CuteUI.GOLD_BORDER)
		vault.tixe.say("NEW HIGH SCORE! You're the champ, Alice!")
		vault.tixe.cheer()
		_sync_story_key()


func _level_update() -> void:
	station.level = clampf(float(mgr.regular_sorted()) / (PrizeCatalog.REGULAR * PrizeCatalog.PER_TYPE) * 1.35, 0.0, 1.0)


func _update_hiscore() -> void:
	vault.hiscore.text = "HIGH SCORES\n\nBEST COMBO  %d\nTICKETS WON  %s\nPRIZES  %s / 9,999\nJACKPOTS  %d / 99" % [
		station.best_combo, _fmt(_tickets_won), _fmt(mgr.sorted_total()), mgr.sorted[30] + mgr.sorted[31] + mgr.sorted[32]]


static func _fmt(n: int) -> String:
	var s := str(n)
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ",")
	return s


# ── events ─────────────────────────────────────────────────────────────

func _on_sack_changed() -> void:
	_hud.update_sack(mgr)
	_pop_sfx -= 1.0
	if _pop_sfx <= 0.0 and mgr.sack_total > 0:
		_pop_sfx = 4.0
		SoundManager.play_sfx("prize_pop_%d" % (randi() % 3), randf_range(0.95, 1.15), -12.0)
	if not _in_zone:
		_refresh_hold()


func _on_landed(t: int, n: int, result: String, tickets: int, at: Vector3) -> void:
	match result:
		"hit", "bonus", "auto":
			if tickets > 0:
				GameState.add_tickets(tickets)
				_tickets_won += tickets
				vault.spit_tickets(tickets)
				SoundManager.play_sfx("ticket_spit", 1.0, -10.0)
			if result == "auto":
				_popup("TIX-E +%d" % n, at, Color("9be84a"))
			else:
				SoundManager.play_sfx("hoop_score_%d" % mini(station.combo / 10, 2), 1.0 + mini(station.combo, 40) * 0.006, -3.0)
				_popup("+%d" % tickets, at, PrizeCatalog.color(t).lightened(0.3))
			if result == "bonus":
				SoundManager.play_sfx("bonus_hit", 1.0, -2.0)
				_hud.shout("BONUS x5!", Color("ffe45c"))
				GameState.unlock_badge("prize_bonus")
			if mgr.sorted_total() <= n:
				GameState.check_progress_badges()
			_level_update()
		"wrong":
			SoundManager.play_sfx("hoop_wrong", 1.0, -4.0)
			_popup("WRONG HOOP", at, Color("ff3b5c"))
			_hud.show_toast("That's a %s prize! Look for the %s hoop." % [PrizeCatalog.cat_name(PrizeCatalog.cat_of(t)), PrizeCatalog.CATEGORIES[PrizeCatalog.cat_of(t)]["hoop"]], 2.0, Color("ff3b5c"))
		_:
			SoundManager.play_sfx("hoop_miss", 1.0, -4.0)
			_popup("MISS", at, Color("c9c0e8"))
	_refresh_hud()
	_refresh_hold()


func _on_parcel(t: int, _n: int) -> void:
	var c := PrizeCatalog.cat_of(t)
	if c >= 0 and c < vault.displays.size():
		vault.displays[c].set_count(t, mgr.sorted[t], true)


func _on_combo(combo: int, _mult: int) -> void:
	if combo > 0 and combo % 10 == 0:
		SoundManager.play_sfx("combo_up", 1.0, -3.0)
		_hud.shout("COMBO %d!  x%d" % [combo, station.mult()], Color("4fe3ff"))
	if combo >= 50:
		GameState.unlock_badge("prize_combo")


func _on_fever(active: bool) -> void:
	if active:
		SoundManager.play_sfx("fever_start", 1.0, -1.0)
		_hud.shout("FEVER!", Color("ff6fb1"), 1.6)
		GameState.unlock_badge("prize_fever")


func _on_shelf_filled(t: int) -> void:
	SoundManager.play_sfx("shelf_full", 1.0, -2.0)
	GameState.add_tickets(50)
	_hud.show_toast("%s shelf is full! +50 Tickets" % PrizeCatalog.display_name(t), 3.0, CuteUI.GOLD_BORDER)
	_save()


func _on_jackpot(t: int) -> void:
	mgr.add_sorted(t, 1)
	GameState.add_tickets(50)
	GameState.unlock_badge("prize_jackpot")
	SoundManager.play_sfx("jackpot", 1.0, -1.0)
	_hud.shout("JACKPOT!", Color("ffe45c"), 1.8)
	_hud.show_toast("You won a %s! +50 Tickets" % PrizeCatalog.display_name(t), 3.0, CuteUI.GOLD_BORDER)
	_refresh_hud()
	_update_hiscore()
	_save()


func _on_claw_finished() -> void:
	if _claw and _claw.remaining <= 0:
		_hud.show_toast("That machine is cleaned out! Nice clawing.", 3.0, CuteUI.GOLD_BORDER)


func _popup(text: String, at: Vector3, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = CuteUI.get_display_font()
	l.font_size = 96
	l.pixel_size = 0.004
	l.modulate = col
	l.outline_size = 20
	l.outline_modulate = Color("150b26")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at + Vector3(0, 0.3, 0.4)
	add_child(l)
	_popups.append([l, 0.0])


# ── saving & leaving ───────────────────────────────────────────────────

func _state() -> Dictionary:
	var st := mgr.export_state({"claw": vault.claws.map(func(c): return c.remaining), "best_combo": station.best_combo,
		"tickets_won": _tickets_won})
	var h: Array = st["hopper"]
	for b in station.queue:
		h[b.x] += b.y
	for f in station._flights + station._falls:
		h[int(f["type"])] += int(f["n"])
	return st


func _save(write_to_disk := true) -> void:
	GameState.prize_room_state = _state()
	if write_to_disk:
		GameState.save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and mgr != null:
		_save()


func _leave() -> void:
	_save()
	SoundManager.play_sfx("door_open", 1.0, -2.0)
	exit_to_hallway_requested.emit()


# ── modals ─────────────────────────────────────────────────────────────

func _close_modals() -> void:
	if _phone != null:
		_phone.put_away()
	_ui_open = false
	_binder_ui.visible = false
	_shop_ui.visible = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


func _open_shop(via_phone := false) -> void:
	if via_phone and _phone != null:
		_phone.pull_out()
	_ui_open = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_shop_ui.open_shop(not via_phone)


func _open_pause() -> void:
	_save(false)
	_is_paused = true
	_player.input_locked = true
	_player.set_mouse_captured(false)
	_pause_ui.open_menu(true, false)


func _close_pause() -> void:
	_is_paused = false
	get_tree().paused = false
	_pause_ui.visible = false
	_player.input_locked = false
	_player.set_mouse_captured(true)


## Story: once the vault is spotless, a little brass key turns up in the first claw machine.
## It opens the mirrored cabinet in the Potion Pantry. Playing for it is free.
func _sync_story_key() -> void:
	var wants := _completed and not GameState.has_story_item("arcade_key") and not GameState.story_flag("cabinet_open")
	if wants and not vault.claws.is_empty():
		(vault.claws[0] as ClawMachine).add_key()


var _key_scare_at: ClawMachine = null


func _on_key_won() -> void:
	GameState.give_story_item("arcade_key")
	_key_scare_at = _claw
	SoundManager.play_sfx("prize_chute", 0.8, -4.0)
	_hud.show_toast("A little brass key on a paper tag. Just the letter H. That's not a prize.", 4.5, Color("ffe45c"))


func _enter_claw(cm: ClawMachine) -> void:
	if cm.remaining <= 0 and not cm.has_key():
		_hud.show_toast("This claw machine is empty. You got them all!", 2.4)
		return
	var free := cm.has_key()
	if not free and GameState.prize_tickets < ClawMachine.COST:
		_hud.show_toast("A play costs %d tickets. Sink some prizes first!" % ClawMachine.COST, 2.4, Color("ff6fb1"))
		return
	if not free:
		GameState.add_tickets(-ClawMachine.COST)
	_claw = cm
	_player.input_locked = true
	_player.visible = false
	cm.cam.current = true
	cm.start()
	SoundManager.play_sfx("tixe_beep", 1.3, -6.0)
	_hud.set_prompt("CLAW MACHINE", "[WASD] Steer   [Space / Click] Drop   %d left inside" % cm.remaining, Color("3fd8ff"))


func _exit_claw() -> void:
	if _claw == null:
		return
	_player.camera.current = true
	_player.input_locked = false
	_player.visible = true
	_claw = null
	_save()
	if _key_scare_at:
		# stepping back from the machine with the key: the neon stutters and she's beside it
		var cm := _key_scare_at
		_key_scare_at = null
		get_tree().create_timer(1.1).timeout.connect(func():
			StoryScare.play_or_reveal(self, cm.global_transform * Vector3(1.15, 0.0, 1.5)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _konami_aim:
		_keys.append((event as InputEventKey).keycode)
		if _keys.size() > KONAMI.size():
			_keys.pop_front()
		if _keys == KONAMI:
			_keys.clear()
			_konami()
	if event.is_action_pressed("ui_cancel"):
		if _claw:
			if not _claw.playing():
				_exit_claw()
		elif _ui_open:
			_close_modals()
		elif not _is_paused:
			_open_pause()
		get_viewport().set_input_as_handled()
		return
	if _is_paused or _claw:
		return
	if event.is_action_pressed("toggle_shop"):
		if _shop_ui.visible:
			_close_modals()
		elif not _ui_open:
			_open_shop(true)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_binder"):
		if _binder_ui.visible:
			_close_modals()
		elif not _ui_open:
			_ui_open = true
			_player.input_locked = true
			_player.set_mouse_captured(false)
			_binder_ui.open_binder()
		get_viewport().set_input_as_handled()


func _konami() -> void:
	SoundManager.play_sfx("konami_1up", 1.0, 0.0)
	_hud.shout("1UP!", Color("9be84a"), 2.0)
	if GameState.unlock_badge("konami"):
		GameState.add_tickets(300)
		_hud.show_toast("+300 Tickets! Some codes never get old.", 3.0, Color("9be84a"))
	else:
		_hud.show_toast("You already know the code, cheater. ;)", 2.4, Color("9be84a"))


# ── per frame ──────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	_save_t += delta
	if _save_t > 45.0:
		_save_t = 0.0
		_save()
	station.tick(delta)
	vault.animate(delta, station.fever > 0.0, station.shuffle_warn > 0.0)
	vault.tixe.update(delta, _player.global_position)
	_update_popups(delta)
	_tixe_helper(delta)
	if _claw:
		_claw.drive(delta)
		if not _claw.playing():
			_hud.set_prompt("CLAW MACHINE", "[E] Play again (%d tickets)   [Esc] Step away   %d left inside" % [ClawMachine.COST, _claw.remaining], Color("3fd8ff"))
			if Input.is_action_just_pressed("interact") and _claw.can_play() and (_claw.has_key() or GameState.prize_tickets >= ClawMachine.COST):
				if not _claw.has_key():
					GameState.add_tickets(-ClawMachine.COST)
				_claw.start()
		_hud.set_toss(false, station, 0)
		return
	var p := _player.global_position
	var zone := PrizeVault.TOSS_ZONE.has_point(Vector2(p.x, p.z))
	if zone and not _in_zone:
		_enter_zone()
	elif not zone and _in_zone:
		_in_zone = false
		_refresh_hold()
	if _in_zone and mgr.sack_total > 0:
		_dump()
	_hud.set_toss(_in_zone, station, mgr.hopper_total)
	if _is_paused or _ui_open or _player.input_locked:
		_hud.set_prompt("")
		return
	_aim(delta)


func _enter_zone() -> void:
	_in_zone = true
	if mgr.sack_total > 0:
		_dump()
	station.refill()
	_refresh_hold()
	if station.queue.is_empty():
		_hud.show_toast("The hopper's empty! Vacuum up some prizes [Hold LMB] and bring them here.", 3.0)


func _dump() -> void:
	var n := mgr.dump_sack()
	if n > 0:
		SoundManager.play_sfx("sack_dump", 1.0, -3.0)
		station.refill()
		_hud.show_toast("%d prizes into the Sort-O-Tron!" % n, 1.8, Color("4fe3ff"))
		_refresh_hold()


func _refresh_hold() -> void:
	var sig := ""
	if _in_zone:
		var cur := station.current()
		sig = "z%d:%d" % [cur.x, cur.y]
		if sig != _hold_sig:
			_player.update_held_candy_visual(cur.x, cur.y if cur.x >= 0 else 0, false, {})
	else:
		var by := {}
		for i in PrizeCatalog.REGULAR:
			if mgr.sack[i] > 0:
				by[i] = range(mini(mgr.sack[i], 3))
		sig = "s%d" % mgr.sack_total
		if sig != _hold_sig:
			_player.update_held_candy_visual(-1, mini(mgr.sack_total, 10), true, by)
	_hold_sig = sig


func _tixe_helper(delta: float) -> void:
	var iv := GameState.get_prize_tixe_interval()
	if iv <= 0.0 or mgr.hopper_total <= 0:
		return
	_tixe_t += delta
	if _tixe_t >= iv:
		_tixe_t = 0.0
		if station.auto_toss(PrizeVault.PEDESTAL + Vector3(0, 1.2, 0)):
			if randf() < 0.08:
				SoundManager.play_sfx("tixe_beep", randf_range(0.9, 1.2), -12.0)


func _update_popups(delta: float) -> void:
	var keep: Array = []
	for p in _popups:
		p[1] += delta
		var l: Label3D = p[0]
		l.position.y += delta * 0.8
		l.modulate.a = clampf(1.4 - p[1], 0.0, 1.0)
		if p[1] > 1.4:
			l.queue_free()
		else:
			keep.append(p)
	_popups = keep


func _aim(delta: float) -> void:
	var origin := _player.camera.global_position
	var dir := -_player.camera.global_transform.basis.z
	var hit := _player.get_aim_ray(REACH)
	var col = hit.get("collider", null) if not hit.is_empty() else null
	var hit_pos: Vector3 = hit["position"] if not hit.is_empty() else origin + dir * REACH
	_konami_aim = col != null and col.has_meta("arcade_cabinet") and int(col.get_meta("arcade_cabinet")) == 2

	# Tossing comes first when Alice is behind the line.
	if _in_zone:
		var cur := station.current()
		if cur.x >= 0:
			var c := PrizeCatalog.cat_of(cur.x)
			_hud.set_prompt("%s%s" % [PrizeCatalog.display_name(cur.x), " x%d" % cur.y if cur.y > 1 else ""],
				"[LMB] Toss it into the %s hoop" % PrizeCatalog.CATEGORIES[c]["hoop"], PrizeCatalog.cat_color(c))
			if Input.is_action_just_pressed("primary_action") or (Input.is_action_pressed("primary_action") and station.ready_to_toss()):
				var from := _player.get_bucket_world_position()
				if station.toss(from, origin, dir):
					_player.pulse_hand("scoop")
					_refresh_hold()
		else:
			_hud.set_prompt("Hopper empty", "Vacuum more prizes [Hold LMB] out in the vault", Color("c9c0e8"))
		return

	if col and col.has_meta("hallway_exit"):
		_hud.set_prompt("Back to the Hallway", "[E / LMB] Leave the Prize Vault")
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action"):
			_leave()
		return
	if col and col.has_meta("claw"):
		var cm: ClawMachine = vault.claws[int(col.get_meta("claw"))]
		var line := ("[E] Play for %d tickets   (%d left inside)" % [ClawMachine.COST, cm.remaining]) if cm.remaining > 0 else "Cleaned out!"
		if cm.has_key():
			line = "[E] Play  (free)   ...is that a key in there?"
		_hud.set_prompt("Claw Machine: %s" % PrizeCatalog.display_name(cm.jackpot), line, Color("3fd8ff"))
		if Input.is_action_just_pressed("interact"):
			_enter_claw(cm)
		return
	if col and col.has_meta("prize_counter"):
		_hud.set_prompt("TIX-E's Prize Counter", "[E] Spend tickets on upgrades   •   [T] Phone shop", Color("9be84a"))
		if Input.is_action_just_pressed("interact"):
			vault.tixe.say()
			vault.tixe.cheer()
			SoundManager.play_sfx("tixe_beep", 1.0, -6.0)
			_open_shop(false)
		return
	if col and (col.has_meta("sorter") or col.has_meta("pedestal")):
		_hud.set_prompt("Sort-O-Tron 9000", ("[E] Empty your sack (%d)" % mgr.sack_total) if mgr.sack_total > 0 else "%d prizes in the hopper. Stand at the TOSS LINE to throw them." % mgr.hopper_total, Color("8ff0c8"))
		if Input.is_action_just_pressed("interact"):
			_dump()
		return
	if col and col.has_meta("display_case"):
		var c: int = col.get_meta("display_case")
		var done := 0
		for t in PrizeCatalog.types_in(c):
			done += mgr.sorted[t]
		_hud.set_prompt("%s Case" % PrizeCatalog.cat_name(c), "%d / %d sorted" % [done, 5 * PrizeCatalog.PER_TYPE], PrizeCatalog.cat_color(c))
		return
	if col and col.has_meta("arcade_cabinet"):
		var i: int = col.get_meta("arcade_cabinet")
		if i == 2:
			_hud.set_prompt("High-Score Cabinet", "Best combo %d. Rumour says it knows a secret code..." % station.best_combo, Color("9be84a"))
		else:
			_hud.set_prompt(["Star Shooter", "Dot Maze", "", "Neon Racer", "Star Shooter", "Neon Racer"][i], "INSERT COIN. (It's broken. It just plays the demo.)", Color("b07cff"))
		return
	if col and col.has_meta("pinball"):
		_hud.set_prompt("Pinball", "[E] Give it a nudge")
		if Input.is_action_just_pressed("interact"):
			SoundManager.play_sfx("hoop_wrong", 1.6, -8.0)
			_hud.show_toast("TILT! The pinball machine is very offended.", 2.0, Color("ff6fb1"))
		return
	if col and col.has_meta("ticket_machine"):
		_hud.set_prompt("Ticket Dispenser", "Spits out your winnings. %s tickets won here so far." % _fmt(_tickets_won), Color("ffe45c"))
		return

	# Vacuuming
	var on_floor: bool = col != null and hit.get("normal", Vector3.ZERO).y > 0.5
	var near := mgr.count_near(hit_pos, GameState.get_prize_vac_radius()) if on_floor else 0
	if near > 0:
		var room := mgr.capacity() - mgr.sack_total
		_hud.set_prompt("%d prizes here" % near, "[Hold LMB] Prize Vac" if room > 0 else "Sack full! Take it to the TOSS LINE.", Color("4fe3ff") if room > 0 else Color("ff6fb1"))
	elif mgr.sack_total > 0:
		_hud.set_prompt("", "")
	else:
		_hud.set_prompt("")
	if Input.is_action_pressed("primary_action") and on_floor:
		var got := mgr.vacuum(hit_pos, delta)
		_vac_sfx -= delta
		if (got > 0 or near > 0) and _vac_sfx <= 0.0:
			_vac_sfx = 0.3
			SoundManager.play_sfx("prize_vac", randf_range(0.95, 1.05), -8.0)
			_player.pulse_hand("scoop")
		if got == 0 and mgr.room_in_sack() <= 0 and Input.is_action_just_pressed("primary_action"):
			_hud.show_toast("Your sack is full! Head to the TOSS LINE to empty it into the Sort-O-Tron.", 2.4, Color("ff6fb1"))
