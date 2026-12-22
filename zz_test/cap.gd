extends Node
## Generic scene capture: args scene=res://... out=/tmp/x ; scenario at res://zz_test/cvscn.gd with func run(s)
var out := "/tmp/cv"
var fi := 0
var room: Node
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	out = str(args.get("out", out))
	room = load(str(args.get("scene", "res://scenes/PotionRoom.tscn"))).instantiate()
	if "show_start_menu_on_ready" in room:
		room.show_start_menu_on_ready = false
	add_child(room)
	await frames(30)
	var scen = load("res://zz_test/cvscn.gd").new()
	await scen.run(self)
	get_tree().quit()
func frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func snap(tag: String = "") -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%03d%s.png" % [out, fi, tag])
	fi += 1
func find_type(n: Node, cls) -> Node:
	for c in n.get_children():
		if is_instance_of(c, cls): return c
		var r = find_type(c, cls)
		if r: return r
	return null
