extends Node
## Run with an empty user data directory. No game scene is needed for layout tests.
const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
var failures := 0
var calls := []


func check(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failures += 1


func _ready() -> void:
	if FileAccess.file_exists(GameState.SAVE_PATH):
		get_tree().quit(2)
		return
	var menu := StartMenuUI.new()
	add_child(menu)
	menu.new_game_requested.connect(func(): calls.append("new"))
	menu.load_game_requested.connect(func(): calls.append("load"))
	menu.settings_requested.connect(func(): calls.append("settings"))
	menu.exit_requested.connect(func(): calls.append("exit"))
	await get_tree().process_frame
	check(menu._load_btn.disabled and menu._stack.get_child(0)==menu._new_btn,"Fresh profile")
	menu._stack.get_node("Settings").pressed.emit()
	menu._stack.get_node("Exit").pressed.emit()
	check(calls==["settings","exit"],"Menu signals")
	GameState.sugar_coins = 231
	GameState.save_game()
	menu.refresh_load_state()
	check(not menu._load_btn.disabled and menu._stack.get_child(0)==menu._load_btn,"Returning profile")
	menu._new_btn.pressed.emit()
	check(menu._confirm.visible and calls.size()==2,"New Game bypassed confirmation")
	menu._cancel.pressed.emit()
	check(not menu._confirm.visible and GameState.sugar_coins==231,"Cancel reset")
	menu._load_btn.pressed.emit()
	menu._load_btn.pressed.emit()
	check(calls==["settings","exit","load"],"Repeated submit")
	await menu.fade_out_and_hide()
	menu.visible = true
	menu._new_btn.pressed.emit()
	menu._confirm.find_child("StartOver",true,false).pressed.emit()
	check(calls.back()=="new","Confirmed reset")
	menu.queue_free()
	for kind in ["candy","fish","buttons","potions"]:
		var hud := Ribbon.new()
		hud.mount(self,kind)
		hud.balance(999999)
		hud.progress(18650,18650,25,25)
		hud.notify("Welcome! ".repeat(17))
		hud.hint("Test","[E] Pick up",Color.SKY_BLUE)
		for j in 5: await get_tree().process_frame
		check(hud._count.text=="18,650 / 18,650" and hud._bar.ratio==1.,kind+" count")
		var counter := hud._bar.get_parent().get_parent() as Control
		check(not counter.get_global_rect().intersects(hud.toast.get_global_rect()),kind+" counter overlap")
		check(hud.prompt.get_global_rect().position.y>hud.aim.get_global_rect().end.y,kind+" prompt covers aim")
		for c in hud.find_children("*","Control",true,false):
			check(c.mouse_filter==Control.MOUSE_FILTER_IGNORE,kind+" blocks clicks")
		hud.queue_free()
	var candy := RoomHUD.new()
	add_child(candy)
	candy.update_bucket({0:[1,2],1:[3]},3,4,1)
	check(candy._view.hand.visible and candy._view.tray.get_child_count()==3,"Mixed hand")
	candy.update_bucket({},0,4,-1)
	check(not candy._view.hand.visible,"Empty hand")
	candy.show_toast("Done",.1)
	candy._process(.2)
	check(not candy._view.toast.visible,"Stale toast")
	candy.set_golden_rush(1.)
	check(candy._view.note.visible,"Missing rush")
	candy.set_golden_rush(0.)
	check(not candy._view.note.visible,"Expired rush")
	print("Ribbon checks finished with %d failures" % failures)
	get_tree().quit(1 if failures else 0)
