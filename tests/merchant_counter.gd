extends Node
var failures := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failures += 1

func _ready() -> void:
	# Never overwrite an existing save. Run these purchase tests under a fresh profile.
	if FileAccess.file_exists(GameState.SAVE_PATH):
		print("Use a blank user data directory for purchase tests.")
		get_tree().quit(2)
		return
	var count := 0
	for shop in [UpgradeShopUI.new(), PotionShopUI.new(), AquariumShopUI.new(), ButtonShopUI.new()]:
		add_child(shop)
		shop.open_shop(true)
		for i in shop.DEPARTMENTS[shop.kind].size():
			if i>0: shop._tabs[i].pressed.emit()
			GameState.sugar_coins = 0
			GameState.potion_crystals = 0
			GameState.aquarium_doubloons = 0
			GameState.button_thimbles = 0
			shop.refresh()
			await get_tree().process_frame
			for id in shop._cards:
				var card: Dictionary = shop._cards[id]
				check(card.buy.disabled,id+" is available for free")
				var bounds: Rect2 = card.buy.get_parent().get_global_rect()
				for node in card.buy.get_parent().get_children():
					check(bounds.grow(1).encloses(node.get_global_rect()),id+" label exceeds card")
					if node is Label:
						if node.autowrap_mode != TextServer.AUTOWRAP_OFF:
							check(node.get_line_count() <= 2,id+" description overlaps level")
							check(not node.get_global_rect().intersects(card.state.get_global_rect()),id+" description covers level")
						check(not node.get_global_rect().intersects(card.buy.get_global_rect()),id+" text over price")
			GameState.sugar_coins = 200000
			GameState.potion_crystals = 200000
			GameState.aquarium_doubloons = 200000
			GameState.button_thimbles = 200000
			shop.refresh()
			for id in shop._cards:
				count += 1
				var card: Dictionary = shop._cards[id]
				if card.has("pellet"):
					var qty := GameState.get_pellet_count(id)
					var cash := GameState.aquarium_doubloons
					card.buy.pressed.emit()
					card.buy.pressed.emit()
					check(GameState.get_pellet_count(id)==qty+6,id+" pack size")
					check(GameState.aquarium_doubloons==cash-2*int(card.pellet.pellet_cost),id+" price")
					continue
				var maximum: int = shop._definition(id).max
				for level in maximum:
					var before: int = shop._wallet()
					var cost: int = shop._cost(id)
					check(not card.buy.disabled,id+" buy disabled")
					card.buy.pressed.emit()
					check(shop._level(id)==level+1 and shop._wallet()==before-cost,id+" sale")
					await get_tree().process_frame
					check(not card.state.get_global_rect().intersects(card.buy.get_global_rect()),id+" long level over price")
				check(card.buy.disabled and card.buy.text=="Owned",id+" missing owned state")
				var after: int = shop._wallet()
				card.buy.pressed.emit()
				check(shop._wallet()==after,id+" duplicate purchase")
		shop.close_shop()
		shop.queue_free()
		await get_tree().process_frame
	await get_tree().create_timer(.5).timeout
	check(count==36,"Check inventory size")
	if FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print(count," items tested, ",failures," failures")
	get_tree().quit(1 if failures else 0)
