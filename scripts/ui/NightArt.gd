extends Control
## Alice's cut-paper desk, contact badges and record sleeves.
const Ribbon := preload("res://scripts/ui/RibbonArt.gd")
const INK := Color("211730")
const PINK := Color("ff86ad")
const GOLD := Color("ffdb91")
const SKY := Color("95ede1")
const MILK := Color("fff0dd")
var motif := ""
var variant := 0
var spin := 0.

func _init(what: String, index := 0) -> void:
	motif = what
	variant = index
	mouse_filter = MOUSE_FILTER_IGNORE

func _box(x: float,y: float,w: float,h: float,c: Color,r := 0) -> void:
	draw_style_box(Ribbon.box(c,c,r,0),Rect2(x,y,w,h))

func _shape(points: Array, color: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(0,points.size(),2):
		poly.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(poly,color)

func _moon(p: Vector2, r: float, fill: Color, cut: Color) -> void:
	draw_circle(p,r,fill)
	draw_circle(p+Vector2(.37,-.27)*r,r*.87,cut)

func _cat() -> void:
	# A crooked set of headphones and one clipped ear.
	draw_circle(Vector2(50,50),41,INK)
	draw_arc(Vector2(50,50),36,PI,TAU,44,PINK,5,true)
	_shape([13,53,16,14,39,32,64,30,83,13,83,57],INK)
	_shape([21,37,21,24,32,34],Color("ab477c"))
	_shape([66,33,79,23,77,38],Color("ab477c"))
	_box(14,33,72,50,INK,23)
	for x in [33,67]:
		draw_circle(Vector2(x,53),9,GOLD)
		draw_circle(Vector2(x+1,52),5,INK)
		draw_circle(Vector2(x-3,49),2,Color.WHITE)
		_box(x-7,64,11,3,Color("e17499"),2)
	for x in [4,82]:
		_box(x,40,14,29,Color("ae4687"),6)
		_box(x+1,41,10,23,PINK,5)
		_box(x+3,45,3,10,MILK,2)
	_shape([46,59,54,59,50,63],PINK)
	for x in [46,54]:
		draw_arc(Vector2(x,62),4,0,PI,9,MILK,1.3,true)
	_box(27,78,46,6,PINK,3)
	Ribbon.gem(self,Vector2(50,87),9,GOLD)
	Ribbon.gem(self,Vector2(51,34),6,PINK)

func _city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1988
	var w := size.x
	var h := size.y
	for i in 96:
		draw_rect(Rect2(0,i*h/96.,w,h/96.+1),Color("201942").lerp(Color("eb729b"),pow(i/96.,1.8)))
	for i in 180:
		var p := Vector2(rng.randf()*w,rng.randf()*h*.76)
		if i%7==0: Ribbon.gem(self,p,rng.randf_range(3,9),MILK)
		else: draw_rect(Rect2(p,Vector2(2,2)),MILK)
	var center := Vector2(w*.615,h*.386)
	var radius := minf(h*.274,190.)
	for i in 5:
		draw_circle(center,radius+10+i*14,Color("ffb8980c"))
	draw_circle(center,radius,GOLD)
	draw_circle(center,radius-7,Color("fff1cb"))
	for i in 17:
		var x := rng.randf()*w
		var y := rng.randf_range(.29,.65)*h
		for j in 4:
			_box(x+rng.randf_range(-57,52),y+j*6,rng.randf_range(70,188),5,Color("ffa6c542"),2)
	for depth in 3:
		var x := -36.
		while x<w:
			var width := rng.randi_range(38,93)
			var top := int(h*(rng.randf_range(.56,.78)+depth*.105))
			var c: Color = [Color("6c447b"),Color("432e61"),INK][depth]
			_box(x,top,width,h-top,c)
			if rng.randf()>.48:
				_shape([x,top+1,x+width*.5,top-width*.78,x+width,top+1],c)
				_box(x+width*.49,top-width,3,width,c)
			else:
				_box(x+10,top-17,16,18,c)
			for col in range(8,width-6,13):
				for row in range(top+8,int(h),21):
					if rng.randf()>.55: _box(x+col,row,6,10,GOLD if rng.randf()>.5 else PINK)
			x += width-1
	var s := radius/117.
	draw_set_transform(center+Vector2(-99,-56)*s,0,Vector2.ONE*s*2)
	_box(30,69,40,42,INK,15)
	draw_arc(Vector2(82,89),18,-PI*.7,PI*.86,44,INK,8,true)
	_cat()
	draw_set_transform(Vector2.ZERO)
	var sill := center.y+144*s
	_box(center.x-156*s,sill,312*s,h-sill,INK)
	_box(center.x-172*s,sill,344*s,11,Color("a65b8c"),4)
	_box(center.x-172*s,sill+10,344*s,11,INK,4)
	for i in 3:
		var x := center.x+(151+i*46)*s
		var y := center.y+(22-i*39)*s
		draw_circle(Vector2(x,y),7,PINK)
		_box(x+4,y-24,3,24,PINK)
		_shape([x+5,y-24,x+19,y-17,x+5,y-15],PINK)
	for i in range(0,int(h),4):
		draw_line(Vector2(0,i),Vector2(w,i),Color("220c3314"))

func _disc(accent: Color) -> void:
	draw_circle(Vector2(50,50),48,INK)
	for r in range(24,47,3):
		draw_arc(Vector2(50,50),r,0,TAU,90,Color("493357"),.6,true)
	for j in 2:
		for r in range(23,47):
			draw_arc(Vector2(50,50),r,spin+PI*j,spin+.46+PI*j,16,Color("eddaf326"),1.1)
	draw_circle(Vector2(50,50),21,accent)
	draw_arc(Vector2(50,50),17,0,TAU,40,INK,.8,true)
	draw_circle(Vector2(50,50),4,INK)

func _draw() -> void:
	if motif=="city":
		_city()
		return
	draw_set_transform(Vector2.ZERO,0,size/100.)
	match motif:
		"cat": _cat()
		"disc": _disc([PINK,GOLD,SKY][variant%3])
		"mail":
			_box(4,22,92,65,INK,8)
			_box(8,26,84,56,PINK,5)
			_shape([9,28,91,28,50,65],MILK)
			_shape([37,55,43,49,50,53,57,49,63,55,50,69],Color("b62e62"))
		"mxn":
			_box(5,10,76,54,INK,17)
			_box(8,13,69,47,SKY,15)
			_shape([18,53,18,78,43,56],SKY)
			for i in 3: draw_circle(Vector2(25+i*16,35),4,INK)
			_box(39,46,56,38,INK,12)
			_box(42,49,50,32,PINK,10)
			_shape([83,74,83,94,60,74],PINK)
			Ribbon.gem(self,Vector2(67,65),11,MILK)
		"folder":
			_box(3,17,49,31,SKY,7)
			_box(3,27,94,59,Color("3e8b9d"),8)
			_box(11,34,78,46,MILK,3)
			_box(3,41,94,47,SKY,8)
			_shape([39,56,70,56,72,68,52,80,32,68],INK)
			Ribbon.gem(self,Vector2(51,65),9,GOLD)
		"note":
			_box(14,6,72,89,MILK,5)
			for j in 4: _box(25,24+14*j,48 if j<3 else 27,5,INK)
		"tape":
			_box(2,19,96,62,Color("6e567e"),8)
			_box(9,29,82,30,MILK,4)
			for x in [26,74]:
				draw_circle(Vector2(x,44),13,INK)
				draw_circle(Vector2(x,44),5,SKY)
			_box(27,65,46,7,INK)
		"music":
			_box(4,25,49,34,GOLD,6)
			_box(4,34,92,53,Color("e48966"),6)
			draw_circle(Vector2(63,38),32,INK)
			draw_circle(Vector2(63,38),14,PINK)
			draw_circle(Vector2(63,38),4,INK)
			_box(4,45,92,42,GOLD,7)
			draw_circle(Vector2(43,72),8,INK)
			_box(48,54,4,19,INK)
			_box(48,54,14,5,INK)
		"friend":
			var hue: Color = [PINK,SKY,GOLD,Color("9fb2ff"),Color("ef9b79")][variant]
			_box(0,0,100,100,hue,12)
			draw_circle(Vector2(50,56),36,INK)
			match variant:
				0: _moon(Vector2(45,55),24,hue,INK)
				1: _shape([16,40,40,53,45,40,55,40,60,53,84,40,73,65,61,62,50,76,40,62,27,65],hue)
				2:
					_shape([21,37,49,49,78,37,78,74,50,61,21,74],hue)
					draw_circle(Vector2(50,55),9,MILK)
				3: _disc(hue)
				4: Ribbon.gem(self,Vector2(50,55),28,hue)
		"phone":
			_box(19,1,62,94,INK,11)
			_box(22,3,56,90,PINK,10)
			_box(26,8,48,75,Color("432d62"),7)
			_box(40,6,20,7,INK,3)
			_moon(Vector2(47,44),17,GOLD,Color("432d62"))
			Ribbon.gem(self,Vector2(60,45),7,MILK)
			_box(41,86,18,3,MILK,2)
			draw_line(Vector2(77,57),Vector2(90,78),MILK,3)
			Ribbon.gem(self,Vector2(90,82),10,GOLD)
	draw_set_transform(Vector2.ZERO)
