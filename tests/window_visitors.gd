extends Node3D

var failures := 0
var gifts := 0


func check(ok: bool, msg: String) -> void:
	if not ok:
		push_error(msg)
		failures += 1


func _ready() -> void:
	var w := DeliveryWindow.new()
	add_child(w)
	w.setup()
	w.set_process(false)
	w.trinket_left_on_sill.connect(func(_info): gifts += 1)
	var kid := w._visitor
	check(not kid.visible, "Visitor visible before cooldown")
	check(not w.place_jar_on_sill(-1) and not w.place_jar_on_sill(18), "Invalid candy accepted")
	w._process(6.6)
	w._process(2.35)
	check(kid.visible and kid._lids[1].visible and kid._eyes[0].visible, "Missing wink")
	check(kid._palms[0].visible or kid._palms[1].visible, "Missing wave")
	for index in TrinketCatalog.get_all().size():
		var expected := TrinketCatalog.get_for_candy_type(index)
		# Include mid-wave handoffs as well as ordinary visits.
		if index % 2 == 1:
			w._process(6.6)
			w._process(2.12)
		check(w.place_jar_on_sill(index), "Jar refused")
		check(not w.place_jar_on_sill(index), "Double delivery")
		check(w._sill_jar_visual.position == WindowVisitor.SILL, "Jar failed to reset")
		var dt: float = 1.0 / [24., 30., 60.][index % 3]
		for step in 400:
			w._process(dt)
			if w.state == DeliveryWindow.WinState.KID_HAPPY:
				check(kid._costumes[index].visible, "Wrong outfit for %s" % expected.kid)
				check(kid._costumes.filter(func(h): return h.visible).size() == 1, "Overlapping costumes")
			if w.state == DeliveryWindow.WinState.KID_LEAVING:
				check(w._sill_jar_visual.visible, "Dropped jar")
				for hand in kid._fists:
					check(hand.visible and hand.position.distance_to(w._sill_jar_visual.position) < .37, "Lost grip")
			if w.has_trinket_waiting():
				break
		check(not kid.visible and not w._sill_jar_visual.visible, "Exit failed")
		check(w.collect_trinket_from_sill() == expected, "Wrong gift")
		check(w.collect_trinket_from_sill().is_empty(), "Duplicate gift")
	check(gifts == 18, "Missing or extra trinket")
	w._process(6.6)
	w._process(1.)
	w.trigger_post_completion_lightning_apparition()
	w._process(.1)
	check(not kid.visible and w._window_shadow.visible, "Child blocked the apparition")
	w._process(22.)
	check(not kid.visible and not w._window_shadow.visible, "Unexpected visitor on unlocked porch")
	print("Window visitors: 18 delivery cycles, %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)
