extends Node
## Colorblind support checks. Run: godot --headless --path . res://tests/color_vision.tscn
## (Keeps the real save file untouched.)

var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _ready() -> void:
	var had_save := FileAccess.file_exists(GameState.SAVE_PATH)
	var save_bytes := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if had_save else PackedByteArray()
	var mode0: String = GameState.colorblind_mode
	var strength0: float = GameState.colorblind_strength

	check(ColorVision.layer == 128, "Filter must draw above every other CanvasLayer")
	check(ColorVision.ORDER.size() == 9, "Expected Off + 8 color vision types")
	for id in ColorVision.ORDER:
		check(ColorVision.TYPES.has(id), "Missing type data for " + id)
	# ◀ ▶ visits every type and wraps around
	var seen := {}
	var id := "off"
	for i in ColorVision.ORDER.size():
		id = ColorVision.cycle(id, 1)
		seen[id] = true
	check(seen.size() == ColorVision.ORDER.size() and id == "off", "Cycling should visit all types and wrap")
	check(ColorVision.cycle("off", -1) == "achromatopsia", "Cycling backwards should wrap")

	GameState.set_color_vision("off", 1.0)
	ColorVision.set_preview(false)
	check(not ColorVision.visible, "Filter should cost nothing when off")
	GameState.set_color_vision("deuteranopia", 1.25)
	check(ColorVision.visible, "Filter should turn on for deuteranopia")
	var mat := (ColorVision.get_node("ColorVisionFilter") as ColorRect).material as ShaderMaterial
	check(int(mat.get_shader_parameter("axis")) == 1 and is_equal_approx(float(mat.get_shader_parameter("strength")), 1.25), "Shader params not applied")
	GameState.set_color_vision("deuteranopia", 0.0)
	check(not ColorVision.visible, "0% strength without preview should disable the pass")
	ColorVision.set_preview(true)
	check(ColorVision.visible and bool(mat.get_shader_parameter("simulate")), "Preview should simulate even at 0%")
	ColorVision.set_preview(false)
	GameState.set_color_vision("tritanopia", 5.0)
	check(is_equal_approx(GameState.colorblind_strength, 2.0), "Strength should clamp to 200%")

	# Persists through save/load (preview is session-only)
	GameState.set_color_vision("protanomaly", 0.65)
	GameState.colorblind_mode = "off"
	GameState.colorblind_strength = 1.0
	GameState.load_game()
	check(GameState.colorblind_mode == "protanomaly" and is_equal_approx(GameState.colorblind_strength, 0.65), "Color vision settings did not persist")

	# Pause menu controls
	var ui := PauseSettingsUI.new()
	add_child(ui)
	ui.open_menu(false)
	check(ui._cv_name.text == "Protanomaly" and ui._cv_pct.text == "65%", "Menu should show the saved type & strength")
	ui._cycle_color_vision(1)
	check(GameState.colorblind_mode == "protanopia" and ui._cv_name.text == "Protanopia", "Menu ▶ should advance the type")
	ui._cv_slider.value = 1.5
	check(is_equal_approx(GameState.colorblind_strength, 1.5) and ui._cv_pct.text == "150%", "Strength slider should update the setting")
	get_tree().paused = false

	# restore
	GameState.colorblind_mode = mode0
	GameState.colorblind_strength = strength0
	ColorVision.set_preview(false)
	ColorVision.apply()
	if had_save:
		var f := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(save_bytes)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("Color vision checks finished with %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
