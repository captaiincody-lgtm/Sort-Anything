extends "res://scripts/moms_house/HouseCraft.gd"

const LEAVES := ["b96932","943924","d39942","c54e2c","e7a547","834132","ac4325"]
const TRIM := preload("res://scripts/moms_house/HouseTrim.gd")


func build() -> void:
	porch()
	flush()
	garden()
	flush()
	for tree in [[-11.8,14.5],[12.8,15.2],[-10.5,-13.2],[10.8,-13.6],[-18.5,15.5],[19.5,14.8],[-14,31],[14.5,31],[-7,11.35],[3.78,10.58]]:
		at(tree[0],0,tree[1])
		maple(.76 if tree[1]<12 and tree[1]>0 else 1.12)
		flush()


func porch() -> void:
	at(0,Y,7.59)
	# Fascia, gutters and rake boards
	box(0,2.693,.923,19.397,.216,.123,"d6c4a3")
	box(0,2.613,1.006,19.397,.083,.095,GREEN)
	for s in [-1,1]:
		box(s*8.953,1.331,0,.183,2.67,.096,IVORY)
		tube(s*8.75,1.32,.102,.082,2.782,"c4bca5")
		box(s*8.75,2.58,.528,.086,.086,.91,"c4bca5")
	# Windows with paneled shutters
	var frame_trim := TRIM.new(host)
	for x in [-5.8,2.78]:
		var w := 2.8 if x < 0 else 2.4
		frame_trim.at(x,Y,7.62)
		frame_trim.window(w,1.45,1.575)
		for s in [-1,1]:
			var cx: float = x+s*(w*.5+.325)
			box(cx,1.574,.074,.421,1.621,.086,"243b36")
			border(cx,1.574,.116,.42,1.621,.039,.023,"36574a")
			for j in 18:
				box(cx,.85+j*.083,.123,.34,.044,.036,GREEN)
	frame_trim.flush()
	# The same dark green door and amber coach lantern as the Halloween print.
	at(-2.2,Y,7.59)
	for s in [-1,1]:
		box(s*.649,1.1,.049,.111,2.2,.116,"b5996e")
	box(0,2.31,.068,1.62,.143,.178,GREEN)
	box(0,2.394,.074,1.688,.043,.203,IVORY)
	box(.948,1.78,.058,.137,.329,.113,DARK)
	box(.948,1.99,.168,.041,.052,.297,DARK)
	tube(.948,1.962,.302,.054,.115,DARK)
	panel(.948,1.772,.302,.166,.27,.165,glow("ffd188",2.22))
	for s in [-1,1]:
		for k in [-1,1]:
			box(.948+s*.087,1.768,.302+k*.087,.014,.287,.014,DARK)
		box(.948,1.773+s*.148,.302,.234,.032,.234,DARK)
	part("shade",Vector3(.948,1.96,.302),Vector3(.301,.073,.301),DARK)
	lamp(Vector3(.948,1.735,.454),"ffac50",2.95,2.6)
	box(.906,1.16,.045,.077,.144,.043,DARK)
	oval(.906,1.162,.077,.044,.044,.032,IVORY)
	box(0,.009,.297,1.1,.018,.433,"8f5e37")
	for i in 23:
		box((i-11)*.044,.019,.297,.011,.003,.389,"54332a")
	for x in [-2.10,2.2]:
		box(x,.215,1.53,.307,.43,.308,GREEN)
		for y in [.072,.431,.486,2.39,2.509]:
			box(x,y,1.53,.317,.056,.31,IVORY)
		box(x-signf(x)*.27,2.384,1.53,.081,.815,.105,IVORY,signf(x)*.81)
		for j in 6:
			box(x-signf(x)*(.133+.167*j),.451,1.53,.051,.832,.053,IVORY)
		for y in [.126,.886]:
			box(x-signf(x)*.621,y,1.53,1.163,.067,.112,"bfa57c")
	box(.05,2.612,1.823,5,.224,.162,GREEN)
	box(.05,2.519,1.823,5,.067,.177,IVORY)
	vase(1.65,0,.636,.816,"a55430")
	vase(-1.76,0,.266,.664,"92502e")
	# A faded wooden fence with individual boards and rails
	for s in [-1,1]:
		at(s*13.31,0,-5,-s*PI/2)
		for i in 109:
			var x := (i-54)*.21
			box(x,.9,0,.197,rng.randf_range(1.76,1.87),.056,["75614c","675542","816b55"][i%3])
		for y in [.376,1.287]:
			box(0,y,.055,22.84,.114,.107,OAK)


func garden() -> void:
	at(0,0,0)
	for i in 6:
		box(-2.2,.061,10.1+i*1.438,1.54,.003,.017,"514b41")
	for i in 4:
		box(7.6,.061,8.84+i*2.86,5.985,.003,.018,"564f44")
	box(7.6,.061,12,.023,.003,9.1,"625749")
	for bed in [[-6.615,4.28],[2.361,3.882]]:
		var cx: float = bed[0]
		var width: float = bed[1]
		box(cx,.075,8.232,width,.103,1.182,"50362b")
		for j in int(width/.21):
			box(cx-width*.5+.1+.21*j,.111,8.88,.20,.156,.125,"814432",rng.randf_range(-.09,.09))
		for j in 98:
			var x := cx+rng.randf_range(-.45,.45)*width
			var z := rng.randf_range(7.945,8.58)
			var h := rng.randf_range(.292,.754)
			oval(x,.15+h*.46,z,.42,h,.396,["374a29","596031","707238","3c5027"][j%4])
			if j%2 == 0:
				for n in 3:
					oval(x+.073*n,.13+h-.047*n,z+.087*n,.102,.102,.096,LEAVES[(n+j)%7])
	for i in 1110:
		var x := rng.randf_range(-12.6,12.6)
		var z := rng.randf_range(9.41,17.37)
		if absf(x+2.2)<.91 or (x>4.41 and x<10.7):
			continue
		var a := rng.randf_range(-.45,.45)
		var h := rng.randf_range(.046,.263)
		for j in 3:
			box(x+j*.037,.025+h*.416,z,.021,h,.022,["706738","585728","96914f"][j],a+.46*(j-1))
	for i in 678:
		var x := rng.randf_range(-12.6,12.6)
		var z := rng.randf_range(9.85,17.288)
		var on_walk := absf(x+2.2)<.774 or (x>4.6 and x<10.6)
		var rot := rng.randf_range(-PI,PI)
		var y := .064 if on_walk else .034
		var size := rng.randf_range(.049,.128)
		part("block",Vector3(x,y,z), Vector3(size,.006,size*.563),LEAVES[i%7],Vector3(0,rot,0))
		part("block",Vector3(x,y+.001,z), Vector3(size*.65,.005,size*.845),LEAVES[i%7],Vector3(0,rot+.54,0))
	# Mailbox flag and brass catch
	box(-3.117,1.351,17.51,.026,.235,.032,"ac3127")
	box(-3.117,1.441,17.56,.028,.063,.138,"ac3127")
	oval(-3.26,1.276,17.755,.062,.036,.016,GOLD)


func maple(scale: float) -> void:
	frame.basis = frame.basis.scaled(Vector3.ONE*scale)
	part("shade",Vector3(0,1.87,0),Vector3(.442,3.74,.467),"52372c")
	for i in 11:
		var angle := i*2.4
		var length := rng.randf_range(1.62,2.58)
		var base := rng.randf_range(1.817,3.46)
		var rot := Vector3(0,angle,.798)
		var branch := Basis.from_euler(rot).y * length
		var start := Vector3(0,base,0)
		part("shade",start+branch*.5,Vector3(.172,length,.172),"513329",rot)
		for j in 10:
			var offset := Vector3(rng.randf_range(-.91,.91),rng.randf_range(-.589,.909),rng.randf_range(-.917,.917))
			var c: String = LEAVES[(i+rng.randi_range(0,2))%7]
			var spot := start+branch+offset
			part("oval",spot,Vector3(1.66,1.036,1.64),c)
			for k in 6:
				var sprig := spot+Vector3(cos(k),.42*sin(k*2.4),sin(k))*.765
				part("block",sprig,Vector3(.378,.167,.352),LEAVES[(i+k)%7],Vector3(.28,k,.55))
