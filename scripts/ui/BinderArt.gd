class_name BinderArt
extends Control

## Cover, brass hardware and paper edges, drawn at the same resolution as the text.
const GOLD := Color("e3ad67")
const BRASS := Color("9e583a")
const VELLUM := Color("ffe7bb")
const INK := Color("21131f")
const VELVET := Color("401d36")

static func box(bg: Color, edge: Color, radius: int, line := 1, pad := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(line)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


static func star(p: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for j in 8:
		pts.append(c+Vector2.UP.rotated(j*PI/4.)*r*(.272 if j%2 else 1.))
	p.draw_colored_polygon(pts,color)


static func moon(p: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for j in 25:
		pts.append(c+r*Vector2.RIGHT.rotated(.385*PI+1.23*PI*j/24.))
	# The inner arc returns to the tips without crossing the outer contour.
	for j in range(23,0,-1):
		var t := PI*j/24.
		pts.append(c+Vector2((.354-.817*sin(t))*r,.935*cos(t)*r))
	p.draw_colored_polygon(pts,color)
	star(p,c+Vector2(.37,-.06)*r,r*.46,color)


func _draw() -> void:
	draw_style_box(box(Color("140d19ae"),INK,25,0),Rect2(-3,10,1038,661))
	draw_style_box(box(VELVET,INK,22,5),Rect2(0,0,1032,662))
	draw_style_box(box(Color("361a30"),BRASS,17,2),Rect2(6,6,1020,650))
	for line in [13,649]:
		draw_dashed_line(Vector2(39,line),Vector2(992,line),Color("af6959"),1.,5.)
	for x in [13,1019]:
		draw_dashed_line(Vector2(x,39),Vector2(x,623),Color("af6959"),1.,5.)
	for x in [0,1032]:
		for y in [0,662]:
			var s := -1 if x else 1
			var t := -1 if y else 1
			var at := Vector2(x,y)
			draw_colored_polygon(PackedVector2Array([at+Vector2(5*s,35*t),at+Vector2(5*s,17*t),at+Vector2(17*s,5*t),at+Vector2(35*s,5*t)]),GOLD)
			draw_circle(at+Vector2(15*s,15*t),3,BRASS)
	moon(self,Vector2(53,42),18,GOLD)
	star(self,Vector2(72,29),4,VELLUM)
	for j in range(2):
		var x := 26+j*488
		for i in [3,2,1]:
			draw_style_box(box(Color("d19e79") if i%2 else VELLUM,BRASS,10),Rect2(x-i,76+3*i,492+i*2,448))
	draw_style_box(box(Color("251625"),Color("865046"),10),Rect2(26,547,980,91))
	for x in [43,989]:
		star(self,Vector2(x,592),6,GOLD)


class Spine extends Control:
	func _draw() -> void:
		var rect := Rect2(0,0,size.x,size.y)
		draw_style_box(BinderArt.box(Color("341d2e"),BinderArt.BRASS,5,2),rect)
		var mid := size.x*.5
		draw_line(Vector2(mid,0),Vector2(mid,size.y),Color("80534c"),2.)
		for y in [17.,size.y-17.]:
			draw_circle(Vector2(mid,y),5,BinderArt.GOLD)
			draw_line(Vector2(mid-2,y),Vector2(mid+2,y),BinderArt.BRASS,2.)
		for i in 5:
			var y := 55.+i*(size.y-110.)/4.
			for x in [-7.,size.x+7.]:
				draw_circle(Vector2(x,y),7.,BinderArt.GOLD)
				draw_circle(Vector2(x,y),5.,BinderArt.INK)
			for j in 4:
				var color: Color = [Color("432231"),BinderArt.BRASS,BinderArt.GOLD,Color("ffebaa")][j]
				draw_line(Vector2(-7,y+3-j*1.7),Vector2(size.x+7,y+3-j*1.7),color,4.-j*.6,true)


class TabMark extends Control:
	var index := 0
	func _draw() -> void:
		var c := Vector2(20,20)
		var col := Color("ffdf9b")
		if index==0:
			BinderArt.moon(self,c,15,col)
		elif index==1:
			for s in [-1,1]:
				draw_line(c+Vector2(s*3,5),c+Vector2(s*8,18),col,5.)
			draw_arc(c,12.,0,TAU,24,col,2.,true)
			BinderArt.star(self,c,9.,col)
		else:
			for i in 3:
				draw_rect(Rect2(6+i*11,20-6*i,6,12+6*i),col)
