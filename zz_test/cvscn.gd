extends RefCounted
var s
func run(sc) -> void:
	s = sc
	await s.frames(10)
	GameState.aquarium_doubloons = 30
	s.room._shop_ui.open_shop(true)
	await s.frames(40)
	s.room._shop_ui._select(1)
	await s.frames(20)
	await s.snap("_shop")
