extends Node

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		push_error(what)
		failures += 1


func _ready() -> void:
	var original := GameState.trinkets_collected.duplicate()
	GameState.trinkets_collected.clear()
	var book := TrinketBinderUI.new()
	add_child(book)
	book.open_binder()
	await get_tree().process_frame
	await get_tree().process_frame
	var all := TrinketCatalog.get_all()
	check(book._widgets.size()==all.size() and all.size()==18,"Missing hooks")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(47,55)
	for i in all.size():
		var info: Dictionary = all[i]
		var widget := book._widgets[i]
		check(not widget.unlocked,"Gift revealed")
		widget._gui_input(click)
		check(book._inspect_body.text.contains(CandyCatalog.get_by_index(i).name),"Wrong candy hint")
		check(not book._selected_charm,"Locked charm visible")
		check(widget.icon_tex and widget.icon_tex.get_width()==160,"Missing portrait")
		var stand := Curios.display(info.id,.21)
		check(stand.has_node("Keepsake"),"Missing bedroom charm")
		stand.free()
		# Check the selected entry without persisting made-up achievements.
		widget.set_unlocked(true)
		widget._gui_input(click)
		check(widget.selected and book._selected_charm and book._inspect_title.text.contains(info.name),"Wrong selection")
		check(absf(widget._ang_vel)>0.1,"Unresponsive chain")
		await get_tree().process_frame
	for tab in ["badges","stats","trinkets"]:
		book._tab_buttons[tab].pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		check(book._active_tab==tab,"Page switch failed")
		if tab=="stats":
			check(book._count_label.text.contains("/ 3"),"Aquarium missing from stats")
			check(book._stats_left_v.get_child_count()==3 and book._stats_right_v.get_child_count()==4,"Missing stats card")
		if tab=="badges":
			var n := book._badges_left_v.get_child_count()+book._badges_right_v.get_child_count()-2
			check(n==GameState.BADGE_DEFS.size(),"Badge count changed")
	var photos := GameState.discovered_photos.duplicate()
	for pid in GameState.HIDDEN_PHOTO_DEFS:
		if not GameState.discovered_photos.has(pid):
			GameState.discovered_photos.append(pid)
	book._select_tab("stats")
	await get_tree().process_frame
	check(book._stats_left_v.find_children("*","Button",true,false).size()==GameState.HIDDEN_PHOTO_DEFS.size(),"Photo buttons missing")
	book._open_binder_photo_viewer(GameState.HIDDEN_PHOTO_DEFS.values()[0])
	check(book._binder_photo_overlay.visible,"Photo didn't open")
	book._binder_photo_overlay.find_children("*","Button",true,false)[0].pressed.emit()
	check(book._binder_photo_overlay==null,"Photo didn't close")
	book._open_binder_photo_viewer(GameState.MEMORY_DEFS["divorce_folder"])
	var first_page := book._binder_photo_overlay
	first_page.find_children("*","Button",true,false)[0].pressed.emit()
	check(book._binder_photo_overlay != first_page, "Binder did not turn the photo over")
	var print_view := book._binder_photo_overlay.find_children("*","TextureRect",true,false)[0] as TextureRect
	check(print_view.texture.resource_path.ends_with("family_photo.png"), "Wrong print in the folder")
	book._binder_photo_overlay.find_children("*","Button",true,false)[0].pressed.emit()
	check(book._binder_photo_overlay==null,"Family photo didn't close")
	book.close_binder()
	check(not book.visible,"Binder still visible")
	GameState.trinkets_collected.assign(original)
	GameState.discovered_photos.assign(photos)
	print("Curios, 18 portraits and all binder pages checked, ",failures," failures")
	get_tree().quit(1 if failures else 0)
