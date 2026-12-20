extends RefCounted
## Drawn at UI resolution, independent of the bedroom's pixel filter.
const INK := Color("321934")
const PLUM := Color("512542")
const MILK := Color("fff4da")
const GOLD := Color("ffcd68")
const PINK := Color("ff86ac")
const TEAL := Color("93e8dc")
const BERRY := Color("bd3667")


static func box(color: Color, edge: Color, radius: int, weight: int, x := 0, y := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = edge
	b.set_border_width_all(weight)
	b.set_corner_radius_all(radius)
	b.content_margin_left = x
	b.content_margin_right = x
	b.content_margin_top = y
	b.content_margin_bottom = y
	return b


static func gem(canvas: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for j in 8:
		pts.append(p + Vector2.from_angle(j * PI / 4.) * r * (1. if j % 2 == 0 else .34))
	canvas.draw_colored_polygon(pts, c)


static func icon(canvas: CanvasItem, id: String, p: Vector2, scale_factor: float, color: Color) -> void:
	canvas.draw_set_transform(p, 0., Vector2.ONE * scale_factor)
	match id:
		"new":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-8,-12), Vector2(12,0), Vector2(-8,12)]), color)
		"load":
			canvas.draw_arc(Vector2.ZERO, 10., -1.4, 3.3, 30, color, 3., true)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-15,-1), Vector2(-10,-9), Vector2(-5,-1)]), color)
			canvas.draw_polyline(PackedVector2Array([Vector2(0,-6),Vector2.ZERO,Vector2(5,3)]),color,2.5,true)
		"locked":
			canvas.draw_arc(Vector2(0,-3), 6., PI, TAU, 16, color, 3., true)
			canvas.draw_style_box(box(color,color,3,0),Rect2(-9,-3,18,14))
			canvas.draw_circle(Vector2(0,3),2.,MILK)
		"settings":
			for j in 8:
				var v := Vector2.from_angle(j * TAU / 8)
				canvas.draw_line(v * 8, v * 12, color, 4., true)
			canvas.draw_arc(Vector2.ZERO, 7., 0, TAU, 32, color, 5., true)
		"exit":
			canvas.draw_arc(Vector2(0,1), 10., -1.02, 4.16, 32, color, 3., true)
			canvas.draw_line(Vector2(0,-12), Vector2(0,1), color, 3., true)
		"candy":
			for s in [-1,1]:
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(5*s,0),Vector2(14*s,-7),Vector2(14*s,7)]),color)
			canvas.draw_circle(Vector2.ZERO,8.,color)
			canvas.draw_arc(Vector2.ZERO,5.,-2.95,-1.32,12,MILK,2.,true)
		"fish":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-4,0),Vector2(-13,-8),Vector2(-13,8)]),color)
			canvas.draw_circle(Vector2(3,0),8.5,color)
			canvas.draw_circle(Vector2(6,-2),2.,INK)
			canvas.draw_arc(Vector2(10,-7),2.,0,TAU,10,MILK,1.,true)
		"buttons":
			canvas.draw_circle(Vector2.ZERO,11.,color)
			canvas.draw_arc(Vector2.ZERO,8.5,0,TAU,32,MILK,1.5,true)
			for x in [-3,3]:
				for y in [-3,3]: canvas.draw_circle(Vector2(x,y),1.6,INK)
		"potions":
			canvas.draw_circle(Vector2(0,3),9.,color)
			canvas.draw_rect(Rect2(-4,-10,8,11),color)
			canvas.draw_rect(Rect2(-6,-12,12,3),GOLD)
			canvas.draw_arc(Vector2(0,3),6.,-3.2,-2.,10,MILK,2.,true)
			canvas.draw_circle(Vector2(3,5),1.6,MILK)
		"prizes":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-12,-8),Vector2(12,-8),Vector2(12,-3),Vector2(9,0),Vector2(12,3),Vector2(12,8),Vector2(-12,8),Vector2(-12,3),Vector2(-9,0),Vector2(-12,-3)]),color)
			gem(canvas,Vector2(0,0),5.,MILK)
		"home":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(0,-12),Vector2(13,0)]),color)
			canvas.draw_rect(Rect2(-9,0,18,10),color)
			canvas.draw_rect(Rect2(-3,3,6,7),INK)
		"garage":
			# an open-end wrench
			canvas.draw_line(Vector2(-9,9),Vector2(6,-6),color,5.,true)
			canvas.draw_circle(Vector2(8,-8),6.,color)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(7,-9),Vector2(13,-15),Vector2(15,-13),Vector2(9,-7)]),INK)
			canvas.draw_circle(Vector2(-10,10),4.,color)
		"idea":
			canvas.draw_circle(Vector2(0,-3),8.,color)
			canvas.draw_rect(Rect2(-4,4,8,6),GOLD.darkened(0.3))
			canvas.draw_line(Vector2(-4,7),Vector2(4,7),INK,1.,true)
			canvas.draw_arc(Vector2(0,-3),4.5,-2.6,-1.2,10,MILK,2.,true)
		"books":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-12,-7),Vector2(-1,-4),Vector2(-1,9),Vector2(-12,6)]),color)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(12,-7),Vector2(1,-4),Vector2(1,9),Vector2(12,6)]),color.lightened(0.18))
			canvas.draw_line(Vector2(0,-5),Vector2(0,9),GOLD,2.,true)
			canvas.draw_line(Vector2(-9,-2),Vector2(-3,0),MILK,1.5,true)
			canvas.draw_line(Vector2(3,0),Vector2(9,-2),MILK,1.5,true)
	canvas.draw_set_transform(Vector2.ZERO)


static func cat(c: CanvasItem, blink: bool) -> void:
	# Two pointed ears, a moon blaze, ribbon, paws and a tiny fang.
	for side in [-1,1]:
		var ear := PackedVector2Array([Vector2(11*side,-21),Vector2(42*side,-48),Vector2(44*side,-3)])
		c.draw_polyline(PackedVector2Array([ear[0],ear[1],ear[2]]),MILK,9.,true)
		c.draw_colored_polygon(ear,INK)
		c.draw_colored_polygon(PackedVector2Array([Vector2(23*side,-21),Vector2(37*side,-36),Vector2(38*side,-12)]),PINK)
	c.draw_style_box(box(INK,MILK,34,4),Rect2(-50,-29,100,70))
	for side in [-1,1]:
		var eye := Vector2(side*21,4)
		if blink:
			c.draw_arc(eye,7,PI,TAU,12,GOLD,3.,true)
		else:
			c.draw_circle(eye,7.,GOLD)
			c.draw_circle(eye+Vector2(1,0),4.,INK)
			c.draw_circle(eye+Vector2(-2,-3),2.,MILK)
		c.draw_line(Vector2(side*26,15),Vector2(side*36,15),PINK,4.,true)
		c.draw_arc(Vector2(side*5,12),5,0,PI,14,MILK,2.,true)
		for j in 2:
			c.draw_line(Vector2(side*40,12+j*5),Vector2(side*59,8+j*12),MILK,2.,true)
		c.draw_style_box(box(INK,MILK,9,3),Rect2(side*30-12,27,24,19))
		c.draw_line(Vector2(side*30,37),Vector2(side*30,43),Color("a57898"),2.,true)
	c.draw_circle(Vector2(0,-12),8.,GOLD)
	c.draw_circle(Vector2(3,-15),7.,INK)
	c.draw_circle(Vector2(0,11),2.4,PINK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(3,17),Vector2(8,16),Vector2(6,22)]),MILK)
	for s in [-1,1]:
		c.draw_circle(Vector2(36+s*10,-25+s*4),10.,INK)
		c.draw_circle(Vector2(36+s*10,-25+s*4),8.,PINK)
	c.draw_circle(Vector2(36,-25),6.,BERRY)
	gem(c,Vector2(36,-25),5.,MILK)
