extends "res://scripts/moms_house/HouseCraft.gd"

## Wall spans have their own finish on each side. Leave the door and glass openings clear.
func wall(x: float,z: float,yaw: float,width: float,kind: int,shade: String,base: String,low := 0.0,high := 2.75) -> void:
	at(x,Y,z,yaw)
	var h := high-low
	panel(0,low+h*.5,.083,width,h,.005,surface(kind,shade,1.68 if kind != 5 else .19))
	if low == 0.0:
		box(0,.073,.106,width,.146,.05,base)
		box(0,.143,.111,width,.023,.06,"ac8457")
		if high >= 1.0:
			box(0,.452,.093,width,.61,.014,base)
			box(0,.772,.112,width,.052,.06,base)
			box(0,.811,.109,width,.03,.052,"bc9566")
			var n := maxi(1,roundi(width/.69))
			for i in n:
				var step := width/n
				border(-width*.5+step*(i+.5),.45,.105,step-.09,.48,.022,.016,"9a7855" if base == OAK else "8c8e74")
	if high == 2.75:
		box(0,2.69,.109,width,.12,.055,base)
		box(0,2.61,.12,width,.043,.054,"c4a477")
		box(0,2.735,.142,width,.03,.058,IVORY)


func build() -> void:
	# Living room and central passage
	var right := PI/2
	wall(-5.5,1,0,7,0,"f9dfbd",OAK)
	wall(.35,1,0,1.3,0,"f9dfbd",OAK)
	wall(-1.15,1,0,1.7,0,"f9dfbd",OAK,2.2)
	wall(-9,4.25,right,6.5,0,"f9dfbd",OAK)
	wall(-8.1,7.5,PI,1.8,0,"f9dfbd",OAK)
	wall(-5.8,7.5,PI,2.8,0,"f9dfbd",OAK,0,.85)
	wall(-5.8,7.5,PI,2.8,0,"f9dfbd",OAK,2.3)
	wall(-3.575,7.5,PI,1.65,0,"f9dfbd",OAK)
	wall(-2.2,7.5,PI,1.1,0,"f9dfbd",OAK,2.12)
	wall(-.325,7.5,PI,2.65,0,"f9dfbd",OAK)
	for side in [-1,1]:
		var yaw: float = right*side
		var tint := "f9dfbd" if side == -1 else "d5e3be"
		wall(1,2.1,yaw,2.2,0,tint,OAK)
		wall(1,6.45,yaw,2.1,0,tint,OAK)
		wall(1,4.3,yaw,2.2,0,tint,OAK,2.2)
	for opening in [[-1.15,1,0,1.7],[1,4.3,right,2.2]]:
		at(opening[0],Y,opening[1],opening[2])
		box(0,2.24,0,opening[3]+.25,.12,.3,OAK)
		for s in [-1,1]:
			box(s*(opening[3]*.5+.034),1.1,0,.11,2.2,.28,OAK)
			box(s*(opening[3]*.5+.034),2.1,0,.16,.09,.32,GOLD)
	at(-5.8,Y,7.37,PI)
	window(2.8,1.45,1.575)
	curtain(-1.29,1.49,.125,.54,1.89,"883e36",7)
	curtain(1.29,1.49,.125,.54,1.89,"883e36",7)
	tube(0,2.48,.125,.038,3.38,GOLD,PI/2)
	flush()
	# Hall and bedroom doors
	for sign_x in [-1,1]:
		var yaw: float = right*sign_x
		var print_id := 1 if sign_x == -1 else 0
		var wood := "745668" if sign_x == -1 else OAK
		wall(-2,-6.11,yaw,2.78,print_id,"eee8dc",wood)
		wall(-2,-1.34,yaw,4.68,print_id,"eee8dc",wood)
		wall(-2,-4.2,yaw,1.04,print_id,"eee8dc",wood,2.12)
	wall(1,-5.65,-right,3.7,0,"edd4ac",OAK)
	wall(1,-.6,-right,3.2,0,"edd4ac",OAK)
	wall(-.5,-7.5,0,3,0,"edd4ac",OAK)
	wall(2.6,-2.2,PI,3.2,0,"edd4ac",OAK)
	wall(1.425,-3.8,0,.85,0,"edd4ac",OAK)
	wall(3.525,-3.8,0,1.35,0,"edd4ac",OAK)
	wall(2.35,-3.8,0,1,0,"edd4ac",OAK,2.12)
	at(-2,Y,0,right)
	for p in [1.2,2.5]:
		oval(p,1.77,.117,.023,.023,.021,DARK)
	flush()
	# Kitchen and utility
	wall(1.29,7.5,PI,.58,0,"d5e3be",GREEN)
	wall(2.78,7.5,PI,2.4,0,"d5e3be",GREEN,0,.85)
	wall(2.78,7.5,PI,2.4,0,"d5e3be",GREEN,2.3)
	wall(6.49,7.5,PI,5.02,0,"d5e3be",GREEN)
	wall(9,4,-right,7,5,"dfd4aa",GREEN)
	wall(3.34,.5,0,4.68,0,"d5e3be",GREEN)
	wall(7.86,.5,0,2.28,0,"d5e3be",GREEN)
	wall(6.2,.5,0,1.04,0,"d5e3be",GREEN,2.12)
	at(2.78,Y,7.39,PI)
	window(2.4,1.45,1.575)
	tube(0,2.43,.15,.032,2.723,GOLD,PI/2)
	curtain(0,2.23,.15,2.56,.322,"728468",24)
	lamp(Vector3(0,1.66,.41),"e1ecff",1.15,4.2)
	flush()
	# Alice's room
	wall(-5.5,1,PI,7,1,"fff4ef","745668")
	wall(-5.5,-7.5,0,7,1,"fff4ef","745668")
	wall(-9,-5.75,right,3.5,1,"fff4ef","745668")
	wall(-9,-.5,right,3,1,"fff4ef","745668")
	wall(-9,-3,right,2,1,"fff4ef","745668",0,.85)
	wall(-9,-3,right,2,1,"fff4ef","745668",2.3)
	at(-8.88,Y,-3,right)
	window(2,1.45,1.575)
	for s in [-1,1]:
		curtain(s*.92,1.45,.15,.54,1.96,"a16679",7)
	tube(0,2.47,.15,.038,2.54,GOLD,PI/2)
	lamp(Vector3(0,1.7,.48),"abcaff",1.2,4.6)
	flush()
	# Helen's room
	wall(6.6,-7.5,0,4.8,0,"dec6b3",GREEN)
	wall(6.6,-2.5,PI,4.8,0,"dec6b3",GREEN)
	wall(4.2,-5.65,right,3.7,0,"dec6b3",GREEN)
	wall(9,-6.5,-right,2,0,"dec6b3",GREEN)
	wall(9,-3.1,-right,1.2,0,"dec6b3",GREEN)
	wall(9,-4.6,-right,1.8,0,"dec6b3",GREEN,0,.85)
	wall(9,-4.6,-right,1.8,0,"dec6b3",GREEN,2.3)
	at(8.88,Y,-4.6,-right)
	window(1.8,1.45,1.575)
	tube(0,2.46,.137,.046,2.42,GOLD,PI/2)
	flush()
	# Bathroom
	wall(2.6,-7.5,0,3.2,5,"e4f1dd",GREEN)
	wall(1,-5.65,right,3.7,5,"e4f1dd",GREEN)
	wall(4.2,-5.65,-right,3.7,5,"e4f1dd",GREEN)
	flush()


func window(w: float,h: float,y: float) -> void:
	border(0,y,0,w+.17,h+.17,.095,.107,IVORY)
	border(0,y,.025,w,h,.037,.083,DARK)
	for s in [-1,1]:
		box(s*w*.175,y,0,.041,h,.069,IVORY)
	box(0,y+.12,0,w,.044,.083,IVORY)
	box(0,y-h*.5-.047,0,w+.23,.09,.22,"ad7951")


func door(pivot: Node3D,w: float,front: bool) -> void:
	var color := "224638" if front else OAK
	var light := "456351" if front else "986042"
	var old := host
	host = pivot
	at(0,0,0)
	for side in [-1,1]:
		box(w*.5,1.06,side*.032,w,2.12,.01,color)
		for x in [w*.26,w*.74]:
			for r in [[.48,.68],[1.33,.75],[1.91,.205]]:
				border(x,r[0],side*.047,w*.39,r[1],.037,.023,light)
				box(x,r[0],side*.041,w*.39-.09,r[1]-.09,.012,color)
		box(w-.1,.98,side*.056,.085,.215,.02,GOLD)
		oval(w-.1,.96,side*.09,.078,.078,.075,GOLD)
		if front:
			oval(w*.5,1.52,side*.056,.045,.045,.023,GOLD)
	flush()
	host = old
	frame = pivot.transform
	for x in [-.05,w+.05]:
		box(x,1.09,0,.105,2.18,.245,IVORY)
	box(w*.5,2.18,0,w+.24,.115,.26,IVORY)
	box(w*.5,.018,0,w,.036,.183,GOLD)
	flush()
