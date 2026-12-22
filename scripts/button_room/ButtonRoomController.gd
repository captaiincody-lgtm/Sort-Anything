class_name ButtonRoomController
extends Node3D

## Room 4: GRANDMA WHITE'S BUTTON PARLOUR
##  - A quaint living room with a mad tea party laid out in the middle and 18,650 buttons
##    (25 kinds: colors, shapes, sizes) heaped on the rugs, spilled over furniture and packed in cookie tins.
##  - Grandma White sews behind the counter; her White Rabbit (plaid waistcoat, pocket watch)
##    sits on it. Her shop takes Thimbles, earned one per button sorted.
##  - Sort into the 25 drawers of the sewing cabinet. Wonderland nods everywhere: flamingos, a card-soldier plush,
##    the Dormouse in the teapot, the Hatter's hat, a Cheshire grin, a tiny door, painted roses.
##  - EAT ME cake (eat as often as you like) grows Alice too big to stand under the ceiling; she crawls
##    until she drinks the DRINK ME bottle or her shrink elixir [1].

signal exit_to_hallway_requested()

const REACH := 3.4
const TINS := [[Vector3(-5.0, 0, -4.6), 40.0], [Vector3(4.9, 0, -4.5), -40.0], [Vector3(-5.6, 0, 3.4), 140.0],
	[Vector3(5.4, 0, 3.4), -120.0], [Vector3(0.0, 0, -3.0), 180.0], [Vector3(0.3, 0, 3.3), 10.0]]
const MOUNDS := [Vector4(-3.6, -3.4, 1.0, 0.17), Vector4(-1.2, -3.9, 0.85, 0.14), Vector4(1.4, -3.6, 0.95, 0.16),
	Vector4(3.8, -3.2, 0.9, 0.15), Vector4(-4.2, 2.9, 0.9, 0.15), Vector4(-1.9, 3.6, 0.8, 0.13),
	Vector4(1.8, 3.4, 0.85, 0.14), Vector4(4.0, 3.2, 0.8, 0.13)]

var parlour: Parlour
var mgr: ButtonManager
var _player: FirstPersonController
var _hud: ButtonHUD
var _pause_ui: PauseSettingsUI
var _binder_ui: TrinketBinderUI
var _phone: CellPhoneHUD
var _shop_ui: ButtonShopUI
var _pixel_overlay: ColorRect
var _ui_open := false
var _is_paused := false
var _pull_cd := 0.0
var _ping_cd := 0.0
var _save_t := 0.0
var _completed := false
var _held_sig := ""
var _sfx_t := 0.0


func _ready() -> void:
	SoundManager.enter_room("parlour")
	_setup_environment()
	parlour = Parlour.new()
	add_child(parlour)
	parlour.build()
	_setup_player()
	_setup_buttons()
	_setup_ui()
	GameState.settings_changed.connect(_sync_pixel_shader)
	GameState.thimbles_changed.connect(func(_t): _refresh_hud(); if _phone != null: _phone.refresh_badge())
	GameState.button_progress_updated.connect(func(_s, _t): _refresh_hud())
	_sync_pixel_shader()
	_completed = GameState.completed_rooms.has("button_tin")
	# story: the Wonderland book on Grandma's top shelf, once every button is home
	wonderland = WonderlandBook.new()
	wonderland.name = "WonderlandBook"
	wonderland.position = Vector3(2.3, 1.535, -6.24)
	add_child(wonderland)
	PeripheralHaunt.attach(self, [Vector3(-5.6, 0.0, -5.0), Vector3(5.6, 0.0, -5.2), Vector3(-5.8, 0.0, 4.6), Vector3(5.8, 0.0, 4.2)] as Array[Vector3])
	_refresh_hud()
	_hud.show_toast("Welcome to Grandma White's parlour! [LMB] Pick up buttons and file them in the sewing cabinet. Mind the cake...", 5.5)


var wonderland: WonderlandBook


func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.12, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.97, 0.84, 0.98)
	e.ambient_light_energy = 0.41
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.06
	env.environment = e
	add_child(env)


func _setup_player() -> void:
	_player = FirstPersonController.new()
	_player.show_bucket = true
	_player.default_floor_surface = "wood"
	_player.position = Vector3(0.0, 0.1, 5.2)
	_player.held_visual_factory = func(t: int) -> Node3D:
		var mi := MeshInstance3D.new()
		mi.mesh = ButtonShapes.mesh_for(t)
		mi.material_override = ButtonShapes.material_for(t)
		mi.scale = Vector3.ONE * clampf(float(ButtonCatalog.get_type(t)["size"]) * 1.15, 0.022, 0.042)
		return mi
	add_child(_player)


func _setup_buttons() -> void:
	mgr = ButtonManager.new()
	for i in parlour.jar_slots.size():
		var jar := ButtonJar.new()
		jar.index = i
		jar.transform = parlour.jar_slots[i]
		parlour.add_child(jar)
		jar.build()
		mgr.jars.append(jar)
	for spec in TINS:
		var tin := ButtonTin.new()
		tin.position = spec[0]
		tin.rotation_degrees.y = spec[1]
		parlour.add_child(tin)
		tin.build(Parlour.piece("biscuit_tin"), Parlour.piece("biscuit_lid"))
		mgr.tins.append(tin)
		var lid := tin.position + tin.basis * ButtonTin.LID_POS
		mgr.blockers.append(Rect2(lid.x - 0.22, lid.z - 0.22, 0.44, 0.44))
		mgr.blockers.append(Rect2(spec[0].x - 0.32, spec[0].z - 0.32, 0.64, 0.64))
	var table := Parlour.SEWING_TABLE_POS
	for r in [Rect2(-2.45, -0.25, 4.9, 1.7), Rect2(table.x - 0.48, table.z - 0.48, 0.96, 0.96), Rect2(-1.45, -6.5, 2.9, 0.62),
			Rect2(-2.55, -6.5, 0.8, 0.5), Rect2(1.7, -6.5, 1.25, 0.5), Rect2(6.25, -1.25, 0.75, 2.5),
			Rect2(4.55, -2.45, 1.3, 1.4), Rect2(4.55, 1.05, 1.3, 1.4), Rect2(-4.8, 5.45, 2.5, 1.05),
			Rect2(-5.5, 5.6, 0.7, 0.8), Rect2(-1.0, 5.6, 2.0, 0.9), Rect2(-7, -3.31, 1.11, 1.39),
			Rect2(-7, 0.73, 0.9, 1.4), Rect2(6.1, -3.05, 0.6, 0.6), Rect2(6.05, 4.1, 0.6, 0.6),
			Rect2(3.25, 5.25, 0.7, 0.7), Rect2(1.05, 5.9, 0.5, 0.5), Rect2(-2.2, 5.9, 0.5, 0.5)]:
		mgr.blockers.append(r)
	mgr.surfaces = [
		{"rect": Rect2(-1.5, 0.22, 3.0, 0.76), "y": 0.757, "tea": true, "count": 220},
		{"rect": Rect2(table.x - 0.297, table.z + 0.058, 0.198, 0.19), "y": 0.752, "count": 30},
		{"rect": Rect2(-4.126, 5.69, 0.719, 0.383), "y": 0.585, "count": 70},
		{"rect": Rect2(5.02, -1.92, 0.34, 0.34), "y": 0.575, "count": 35},
		{"rect": Rect2(5.02, 1.58, 0.34, 0.34), "y": 0.575, "count": 35},
	]
	for m in MOUNDS:
		mgr.mounds.append(m)
	add_child(mgr)
	mgr.setup(_player)
	mgr.held_changed.connect(_on_held_changed)
	mgr.button_jarred.connect(_on_button_jarred)
	mgr.jar_filled.connect(_on_jar_filled)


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
	_hud = ButtonHUD.new()
	add_child(_hud)
	_binder_ui = TrinketBinderUI.new()
	_binder_ui.binder_closed.connect(_close_modals)
	add_child(_binder_ui)
	_phone = CellPhoneHUD.new()
	_phone.accent = Color(1.0, 0.45, 0.68)
	_phone.can_afford_fn = func() -> bool:
		for k in GameState.BUTTON_UPGRADE_DEFS.keys():
			var cost := GameState.get_button_upgrade_cost(k)
			if cost >= 0 and GameState.button_thimbles >= cost:
				return true
		return false
	add_child(_phone)
	_shop_ui = ButtonShopUI.new()
	_shop_ui.shop_closed.connect(_close_modals)
	add_child(_shop_ui)
	_pause_ui = PauseSettingsUI.new()
	_pause_ui.resume_requested.connect(_close_pause)
	_pause_ui.return_hallway_requested.connect(func():
		_close_pause()
		_leave()
	)
	add_child(_pause_ui)


func _sync_pixel_shader() -> void:
	if _pixel_overlay == null:
		return
	_pixel_overlay.visible = GameState.pixel_camera_enabled
	if _pixel_overlay.material is ShaderMaterial:
		(_pixel_overlay.material as ShaderMaterial).set_shader_parameter("pixel_size", GameState.pixel_size)


func _jars_done() -> int:
	var n := 0
	for j in mgr.jars:
		if j.type_idx >= 0 and j.count >= ButtonCatalog.PER_TYPE:
			n += 1
	return n


func _refresh_hud() -> void:
	if _hud == null or mgr == null:
		return
	_hud.set_progress(GameState.button_sorted, mgr.total, _jars_done(), mgr.jars.size())
	_hud.set_thimbles(GameState.button_thimbles)
	if _player.is_giant:
		_hud.set_size_note("You're enormous! Drink Me (or [1]) to shrink back.")
	elif _player.is_shrunk:
		_hud.set_size_note("Tiny Alice! A bite of cake will set you right.")
	else:
		_hud.set_size_note("")
	if GameState.button_sorted >= mgr.total and not _completed:
		_completed = true
		var unlocked := GameState.complete_room("button_tin")
		SoundManager.play_sfx("set_complete", 1.0, 0.0)
		_hud.show_toast("★ EVERY BUTTON IN ITS DRAWER! Grandma White is delighted%s ★" % ("! Unlocked '%s'" % unlocked if unlocked != "" else ""), 6.5, CuteUI.GOLD_BORDER)
		parlour.grandma.say("Every last one! You're a dear.")
		if wonderland:
			# the lamps stutter, she's standing by Grandma's bookshelf, lights out... and a book is glowing
			get_tree().create_timer(3.0).timeout.connect(func():
				StoryScare.play_or_reveal(self, Vector3(1.05, 0.0, -5.35), wonderland.sync))


func _on_held_changed() -> void:
	var t := mgr.active_type
	_player.update_held_candy_visual(t, mgr.held_total, false, mgr.held)
	_hud.update_held(mgr)


func _on_button_jarred(_t: int, jar: ButtonJar) -> void:
	_sfx_t -= 1.0
	if _sfx_t <= 0.0:
		_sfx_t = 3.0
		SoundManager.play_sfx("button_plink_%d" % (randi() % 3), randf_range(0.92, 1.12), -6.0)
	jar.pulse()
	if GameState.button_sorted == 1:
		GameState.check_progress_badges()


func _on_jar_filled(jar: ButtonJar) -> void:
	GameState.add_thimbles(50)
	GameState.unlock_badge("button_jar")
	SoundManager.play_sfx("trinket_chime", 1.0, -2.0)
	_hud.show_toast("%s drawer is full! +50 Thimbles" % ButtonCatalog.display_name(jar.type_idx), 3.2, CuteUI.GOLD_BORDER)
	_save_room_state()


func _save_room_state(write_to_disk := true) -> void:
	GameState.button_room_state = mgr.export_state()
	if write_to_disk:
		GameState.save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and mgr != null:
		_save_room_state()


func _leave() -> void:
	_save_room_state()
	SoundManager.play_sfx("door_open", 1.0, -2.0)
	exit_to_hallway_requested.emit()


# ── modals ────────────────────────────────────────────────────────────────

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
	_save_room_state(false)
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _ui_open:
			_close_modals()
		elif not _is_paused:
			_open_pause()
		get_viewport().set_input_as_handled()
		return
	if _is_paused:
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
		return
	if _ui_open:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and mgr.held_types().size() > 1:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			mgr.cycle_active(-1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			SoundManager.play_sfx("ui_click", 1.1, -10.0)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("radar_ping") and _ping_cd <= 0.0:
		_spectacles()
		get_viewport().set_input_as_handled()


func _spectacles() -> void:
	var t := mgr.active_type
	if t < 0:
		var hit := _player.get_aim_ray(REACH * _reach_scale())
		if not hit.is_empty():
			var bi := mgr.find_aimed(_player.camera.global_position, -_player.camera.global_transform.basis.z, _player.camera.global_position.distance_to(hit["position"]))
			if bi >= 0:
				t = mgr.b_type[bi]
	if t < 0:
		_hud.show_toast("Grandma's spectacles: hold or aim at a button to look for its friends.", 2.4)
		return
	_ping_cd = 1.5
	var found := mgr.ping(t, GameState.get_button_spectacles_time())
	SoundManager.play_sfx("radar_ping", 1.15, -6.0)
	_hud.show_toast("Spectacles on! %d loose %s buttons twinkle." % [found, ButtonCatalog.display_name(t)] if found > 0 else "No loose %s buttons left!" % ButtonCatalog.display_name(t), 2.6)


func _reach_scale() -> float:
	return 1.6 if _player.is_giant else (0.5 if _player.is_shrunk else 1.0)


# ── per frame ─────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	_pull_cd -= delta
	_ping_cd -= delta
	_save_t += delta
	if _save_t > 45.0:
		_save_t = 0.0
		_save_room_state()
	parlour.grandma.update(delta, _player.global_position)
	_glow_t -= delta
	if _glow_t <= 0.0:
		_glow_t = 0.15
		update_match_glows()
	if _is_paused or _ui_open or _player.input_locked:
		_hud.set_prompt("")
		return
	_aim()


var _glow_t := 0.0


## Lights the drawer for each kind of button in Alice's hands (or the nearest empty drawer
## for a kind that has none yet).
func update_match_glows() -> void:
	var kinds := mgr.held_types()
	var open_for := -1
	for t in kinds:
		if not mgr.type_claimed(int(t)):
			open_for = int(t)
			break
	var nearest: ButtonJar = null
	if open_for >= 0:
		var best := INF
		for j in mgr.jars:
			if j.type_idx < 0:
				var d := j.global_position.distance_squared_to(_player.global_position)
				if d < best:
					best = d
					nearest = j
	for j in mgr.jars:
		if j.glow == null:
			continue
		if j.type_idx >= 0 and kinds.has(j.type_idx) and not j.full():
			j.glow.set_on(true, ButtonCatalog.color(j.type_idx).lightened(0.2))
		elif j == nearest:
			j.glow.set_on(true, ButtonCatalog.color(open_for).lightened(0.4), 0.6)
		else:
			j.glow.set_on(false)


func _pressed() -> bool:
	return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action")


func _aim() -> void:
	var origin := _player.camera.global_position
	var dir := -_player.camera.global_transform.basis.z
	var reach := REACH * _reach_scale()
	var hit := _player.get_aim_ray(reach)
	var col = hit.get("collider", null) if not hit.is_empty() else null
	var hit_pos: Vector3 = hit["position"] if not hit.is_empty() else origin + dir * reach
	var hit_t := origin.distance_to(hit_pos)

	if col and col.has_meta("hallway_exit"):
		if _player.is_giant:
			_hud.set_prompt("Back to the Hallway", "You're far too big to fit through the door!", CuteUI.PEACH_BORDER)
		else:
			_hud.set_prompt("Back to the Hallway", "[E / LMB] Leave Grandma White's parlour")
			if _pressed():
				_leave()
		return
	if col is ButtonJar:
		_jar_prompt(col as ButtonJar)
		return
	if col and col.has_meta("grandma_shop"):
		_hud.set_prompt("Grandma White's Notions", "[E] Browse upgrades (Thimbles)  •  [T] Phone shop", Color("e86a86"))
		if Input.is_action_just_pressed("interact"):
			parlour.grandma.say()
			_open_shop(false)
		return
	if col and col.has_meta("white_rabbit"):
		_hud.set_prompt("The White Rabbit", "[E] Pat his head")
		if Input.is_action_just_pressed("interact"):
			_player.pulse_hand("pat")
			SoundManager.play_sfx("clock_chime", 1.6, -12.0)
			_hud.show_toast(parlour.grandma.pet_rabbit(), 2.6, CuteUI.SKY_BORDER)
		return
	if col and col.has_meta("eat_me"):
		_cake_prompt()
		return
	if col and col.has_meta("drink_me"):
		_bottle_prompt()
		return
	if col is ButtonTin and not (col as ButtonTin).poured:
		_hud.set_prompt("Blue Cookie Tin", "[E] Tip it out  (of course it's full of buttons)  •  [LMB] Pick from the top")
		if Input.is_action_just_pressed("interact"):
			var n := mgr.pour_tin(col as ButtonTin)
			SoundManager.play_sfx("tin_pour", randf_range(0.95, 1.05), -2.0)
			_hud.show_toast("%d buttons came tumbling out!" % n, 2.2)
			_save_room_state(false)
			return
	elif col and _curio(col):
		return

	# buttons
	var aimed := mgr.find_aimed(origin, dir, hit_t)
	var surface_ok: bool = col != null and not (col is ButtonJar) and hit.get("normal", Vector3.ZERO).y > 0.6
	if aimed >= 0:
		var held_n := mgr.held_total
		var cap := mgr.capacity()
		var sub := "[LMB] Pick up"
		if GameState.get_button_pull_count() > 0:
			sub += " (+%d nearby)" % GameState.get_button_pull_count()
		sub += "  •  [R] Scoop matching  •  [Q] Spectacles"
		if held_n > 0:
			sub += "  •  [F] Drop"
		_hud.set_prompt("%s Button" % ButtonCatalog.display_name(mgr.b_type[aimed]), sub if held_n < cap else "Hands full! Pop them in a drawer first.", ButtonCatalog.color(mgr.b_type[aimed]))
		if Input.is_action_just_pressed("primary_action") or (Input.is_action_pressed("primary_action") and _pull_cd <= 0.0):
			_pull_cd = 0.14
			var got := mgr.pick(aimed, GameState.get_button_pull_count(), GameState.get_button_pull_radius())
			if got > 0:
				_player.pulse_hand("pinch")
				SoundManager.play_sfx("button_click_%d" % (randi() % 3), randf_range(0.9, 1.15), -5.0)
			elif held_n >= cap:
				_hud.show_toast("Your hands are full! Upgrade the Apron Pocket at Grandma's.", 2.0, CuteUI.PEACH_BORDER)
	elif mgr.held_total > 0 and surface_ok:
		_hud.set_prompt("Holding %d buttons" % mgr.held_total, "[F / RMB] Drop %s here  •  [Scroll] Switch kind" % ButtonCatalog.display_name(mgr.active_type))
	else:
		_hud.set_prompt("")
	if Input.is_action_just_pressed("scoop_pile"):
		var t := mgr.b_type[aimed] if aimed >= 0 else mgr.active_type
		if t >= 0:
			var n := mgr.scoop(hit_pos, t, GameState.get_button_scoop_radius(), GameState.get_button_scoop_cap())
			if n > 0:
				_player.pulse_hand("scoop")
				SoundManager.play_sfx("button_rattle", randf_range(0.95, 1.1), -4.0)
	if (Input.is_action_just_pressed("drop_candy") or Input.is_action_just_pressed("secondary_action")) and mgr.held_total > 0 and surface_ok:
		var drop := hit_pos + Vector3(0, 0.004, 0)
		var bounds := Rect2()
		if hit_pos.x < Parlour.ENTRY.x + 0.55 and absf(hit_pos.z - Parlour.ENTRY.z) < 1.36:
			bounds = Rect2(Parlour.ENTRY.x - 1.78, Parlour.ENTRY.z - 1.29, 2.96, 2.58)
			drop.y = maxf(drop.y, 0.018)
		var n := mgr.drop_active(drop, bounds, col.has_meta("tea_table"))
		if n > 0:
			SoundManager.play_sfx("button_rattle", 0.85, -6.0)


func _jar_prompt(jar: ButtonJar) -> void:
	jar.focus()
	var t := mgr.active_type
	if jar.type_idx < 0:
		if t >= 0 and mgr.type_claimed(t):
			_hud.set_prompt("Empty Drawer", "%s already has a drawer." % ButtonCatalog.display_name(t), CuteUI.PEACH_BORDER)
			return
		_hud.set_prompt("Empty Drawer", "[LMB / E] Start a %s drawer" % ButtonCatalog.display_name(t) if t >= 0 else "Bring a button to claim this drawer")
	elif jar.full():
		_hud.set_prompt("%s Drawer ★" % ButtonCatalog.display_name(jar.type_idx), "Complete!", CuteUI.GOLD_BORDER)
		return
	else:
		var have := mgr.held_count(jar.type_idx)
		_hud.set_prompt("%s Drawer  %d / %d" % [ButtonCatalog.display_name(jar.type_idx), jar.count, ButtonCatalog.PER_TYPE],
				"[LMB / E] File %d" % have if have > 0 else "Holding none of these", ButtonCatalog.color(jar.type_idx))
	if _pressed():
		var n := mgr.deposit(jar)
		if n > 0:
			_player.pulse_hand("scoop")
			SoundManager.play_sfx("button_rattle", randf_range(1.05, 1.2), -4.0)


func _cake_prompt() -> void:
	_hud.set_prompt("A Slice of Cake", "EAT ME, says the little card.  [E] Take a bite", Color("e86a86"))
	if not Input.is_action_just_pressed("interact"):
		return
	_player.pulse_hand("pinch")
	SoundManager.play_sfx("candy_eat_crunch", 0.9, -3.0)
	if _player.is_giant:
		_hud.show_toast("Curiouser and curiouser... but you can't get any bigger!", 2.4)
		return
	var was_tiny := _player.is_shrunk
	if _player.grow_giant():
		GameState.unlock_badge("eat_me")
		if was_tiny:
			_hud.show_toast("You grow back to your proper size!", 2.4)
		else:
			_hud.show_toast("Curiouser and curiouser! Alice shoots up to the ceiling. Crawl about, or Drink Me to shrink.", 4.0, CuteUI.PEACH_BORDER)
			parlour.grandma.say("Oh my! Mind my teacups, dearie!")
	_refresh_hud.call_deferred()


func _bottle_prompt() -> void:
	_hud.set_prompt("A Little Bottle", "DRINK ME, says the paper label.  [E] Take a sip", Color("8f7ad6"))
	if not Input.is_action_just_pressed("interact"):
		return
	SoundManager.play_sfx("shrink_sip", 1.0, -3.0)
	if _player.is_giant:
		_player.return_to_normal_size()
		_hud.show_toast("Down, down you go, back to your proper size.", 2.6)
	elif not _player.is_shrunk:
		_player.toggle_shrink_potion()
		_hud.show_toast("You shrink right down! A bite of cake will grow you back.", 3.0)
	else:
		_hud.show_toast("You're quite small enough already.", 2.0)
	_refresh_hud.call_deferred()


func _curio(col: Object) -> bool:
	var spec := {
		"card_plush": ["Card Soldier Plush", "[E] Give it a squeeze", "plush_scrunch_0", "Squeak! He's still painting the roses red."],
		"dormouse": ["The Teapot", "[E] Peek inside", "cat_purr_0", "A sleepy dormouse mumbles: \"Twinkle, twinkle...\" and dozes off again."],
		"top_hat": ["A Rather Tall Hat", "[E] Read the tag", "ui_click", "In this style, 10/6. Somebody left in a hurry."],
		"parlour_clock": ["Grandfather Clock", "[E] Listen", "clock_chime", "It's always six o'clock here. Always tea-time!"],
		"cheshire_painting": ["A Painted Cat", "[E] Look closer", "cat_purr_1", "The grin lingers a little after the cat seems to fade. \"We're all mad here.\""],
		"roses": ["White Roses (mostly red)", "[E] Smell them", "plush_scrunch_1", "Somebody has painted these white roses red. The paint is still wet!"],
		"caterpillar": ["A Blue Caterpillar", "[E] Say hello", "bubble_pop_0", "\"Who... are... YOU?\" it asks, blowing a smoke ring of soap bubbles."],
		"tiny_door": ["A Very Small Door", "[E] Try the handle", "door_knock", ""],
		"tea_table": ["", "", "", ""],
	}
	for key in spec.keys():
		if not col.has_meta(key):
			continue
		if key == "tea_table":
			return false
		var s: Array = spec[key]
		_hud.set_prompt(s[0], s[1], Color("c77dde"))
		if Input.is_action_just_pressed("interact"):
			SoundManager.play_sfx(s[2], randf_range(0.95, 1.08), -5.0)
			var msg: String = s[3]
			if key == "tiny_door":
				msg = "Locked. If only you were small enough... and had the key." if not _player.is_shrunk else "Still locked! The key must be somewhere up on a table."
			_hud.show_toast(msg, 3.0)
		return true
	return false
