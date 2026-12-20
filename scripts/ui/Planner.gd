extends Control
const Art := preload("res://scripts/ui/RibbonArt.gd")
const Night := preload("res://scripts/ui/NightArt.gd")
const BINDING := Color("804466")

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var sticker := Night.new("cat")
	add_child(sticker)
	sticker.size = Vector2(82,82)
	sticker.position = Vector2(47,9)
	sticker.rotation = -.07
	var music := Night.new("music")
	add_child(music)
	music.size = Vector2(64,64)
	music.position = Vector2(910,18)
	music.rotation = .14

func _draw() -> void:
	draw_style_box(Art.box(Color("120a2388"),Art.INK,30,0),Rect2(-6,11,1040,667))
	draw_style_box(Art.box(BINDING,Art.INK,30,4),Rect2(0,0,1028,662))
	for side in 2:
		var x := 15+side*501
		var paper := Art.INK if side else Color("fff1de")
		draw_style_box(Art.box(Color("e993aa"),Art.PLUM,18,2),Rect2(x,22,497,625))
		draw_style_box(Art.box(paper,Art.PLUM,18,2),Rect2(x,14,497,625))
		for i in 35:
			draw_line(Vector2(x+25+i*13,629),Vector2(x+32+i*13,629),Color("c17d93"),2)
		for i in 4:
			Art.gem(self,Vector2(x+393+i*21,48+sin(i*3.)*20),[8,5,10,6][i],Art.PINK if i%2==0 else Art.GOLD)
		draw_line(Vector2(x+34,94),Vector2(x+456,94),BINDING,2)
	for i in 12:
		var y := 47+50*i
		for x in [491,537]:
			draw_circle(Vector2(x,y),9,Color("ce7991"))
			draw_circle(Vector2(x,y),6,Art.INK)
		draw_style_box(Art.box(Color("f1af67"),Art.PLUM,5,1),Rect2(486,y-4,56,11))
		draw_line(Vector2(490,y-1),Vector2(536,y-1),Art.MILK,3,true)
	draw_colored_polygon(PackedVector2Array([Vector2(811,624),Vector2(852,624),Vector2(852,678),Vector2(831,664),Vector2(811,678)]),Art.PINK)
	Art.gem(self,Vector2(831,647),10,Art.PLUM)
