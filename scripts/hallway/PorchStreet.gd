extends "res://scripts/moms_house/HouseCraft.gd"
## The porch and the neighborhood seen from the driveway. +Z faces the street.
## Each section batches its detail by mesh. Collision and story triggers live in HouseExterior.
const CREAM := "f2deb5"
const SEA := "30505a"
const RUST := "984735"
const SLATE := "293445"
const IRON := "202635"
const LEAF := ["37594b","526941","28493d","668254","849056"]
const FALL := ["b14c27","bd6335","cc803c","e8a144","914034","86392b"]
const STREET := ["4e576a","6a5755","484c62","6d695f","49586b"]


var leaves := preload("res://scripts/hallway/MapleLeaves.gd").new()


func build() -> void:
	host.add_child(leaves)
	porch()
	flush()
	garage()
	flush()
	yard()
	flush()
	street()
	flush()
	leaves.start()


func timbers(a: Vector3,b: Vector3,width: float,c: String) -> void:
	var delta := b-a
	var yaw := atan2(delta.x,delta.z)
	var pitch := atan2(Vector2(delta.x,delta.z).length(),delta.y)
	part("tube",(a+b)*.5,Vector3(width,delta.length(),width),c,Vector3(pitch,yaw,0))


func gable(w: float,h: float,base: float,depth: float,front: float,c: String) -> void:
	var rise := atan2(h,w*.5)
	var length := Vector2(w*.5,h).length()
	for j in 14:
		var t := (j+.5)/14.
		box(0,base+t*h,front-.175,(1.-t)*w,h/14.+.005,.17,c)
	for side in [-1,1]:
		var angle: float = -side*rise
		var x: float = side*w*.25
		box(x,base+h*.5,front-depth*.5,length+.19,.16,depth,SLATE,angle)
		box(x,base+h*.5,front+.005,length+.2,.173,.084,CREAM,angle)
		box(x,base+h*.5+.095,front+.017,length+.255,.053,.11,SEA,angle)
		box(x,base+h*.5-.093,front-.032,length+.105,.062,.05,SEA,angle)
		for k in 9:
			var u := (k+.45)/9.
			box(side*u*w*.5,base+h*(1.-u)+.105,front-depth*.5,length*.107,.035,depth-.025,"384358",angle)
	box(0,base-.049,front-.034,w-.024,.135,.17,CREAM)
	box(0,base-.123,front-.023,w-.072,.036,.169,SEA)


func window(x: float,y: float,w: float,h: float,warm: bool) -> void:
	box(x,y,.036,w+.185,h+.165,.094,SEA)
	border(x,y,.101,w+.129,h+.117,.085,.061,CREAM)
	if warm:
		panel(x,y,.11,w-.044,h-.045,.013,glow("ef9959",.66))
	else:
		box(x,y,.11,w-.04,h-.04,.013,"263653")
	for side in [-1,1]:
		var cx: float=x+side*(w*.5+.246)
		box(cx,y,.082,.307,h+.14,.095,SEA)
		for j in 15:
			box(cx,y-h*.47+h*.067*j,.139,.263,h*.043,.044,"4c686a")
		for j in 4:
			box(x+side*(w*.5-.06-.055*j),y,.134,.058,h-.055,.019,["a1654b","93544a","c9875f","985c4a"][j] if warm else "4b4d66")
	for j in range(1,4):
		box(x-w*.5+w*.25*j,y,.159,.031,h,.047,CREAM)
	box(x,y,.162,w,.061,.048,CREAM)
	box(x,y-h*.5-.081,.148,w+.236,.089,.238,CREAM)
	box(x,y+h*.5+.097,.116,w+.242,.085,.189,CREAM)


func lantern(x: float,y: float,z: float) -> void:
	box(x,y,z,.143,.326,.058,IRON)
	box(x,y+.16,z+.1,.046,.051,.245,IRON)
	panel(x,y,z+.205,.139,.243,.141,glow("ffd489",2.35))
	for side in [-1,1]:
		box(x,y+side*.131,z+.205,.205,.041,.205,IRON)
		for t in [-1,1]:
			box(x+side*.076,y,z+.205+t*.076,.016,.249,.016,IRON)
	part("shade",Vector3(x,y+.185,z+.205),Vector3(.29,.103,.29),IRON)
	tube(x,y+.244,z+.205,.044,.071,GOLD)
	oval(x,y-.18,z+.205,.06,.087,.06,GOLD)


func porch() -> void:
	at(6.923,0,-17.3,PI*.5)
	# Wrap the old exposed end wall, then run one continuous cornice and gutter.
	box(-.73,3.914,.273,22.71,.151,.614,IVORY)
	box(-.73,3.864,.578,22.76,.212,.086,SEA)
	box(-.73,3.943,.631,22.75,.083,.063,CREAM)
	for i in 27:
		box(-11.77+i*.86,3.778,.226,.1,.153,.471,OAK)
	for x in [-10.66,-3.02,5.72]:
		tube(x,1.806,.143,.117,3.603,SEA)
		for h in [.31,1.42,2.55,3.58]:
			tube(x,h,.143,.137,.051,IVORY)
		timbers(Vector3(x,3.58,.143),Vector3(x,3.883,.53),.119,SEA)
	for j in 3:
		for k in 47:
			var cx := -12.+k*.475+(j%2)*.22
			if absf(cx) > .858:
				box(cx,.07+j*.145,.028,.466,.136,.085,["835142","66433d","885849","9b6049"][rng.randi()%4])
	box(-5.78,.436,.054,10.16,.072,.143,CREAM)
	box(5.3,.436,.054,9.2,.072,.143,CREAM)
	box(0,.171,.118,1.29,.029,.131,OAK)
	window(2.997,1.728,1.463,1.465,true)
	window(-4.43,1.702,1.685,1.462,false)
	window(-8.37,1.702,1.685,1.462,true)
	# Door surround and stepped header.
	for side in [-1,1]:
		box(side*.709,1.362,.079,.124,2.474,.143,IVORY)
		box(side*.709,.36,.102,.165,.457,.154,CREAM)
	box(0,2.579,.097,1.655,.149,.211,CREAM)
	box(0,2.682,.105,1.735,.062,.228,SEA)
	lantern(-.991,2.016,.028)
	box(.882,1.34,.04,.091,.167,.06,IRON)
	oval(.882,1.348,.081,.041,.052,.019,GOLD)
	# Portico on squared, stepped piers, with diagonal braces.
	gable(3.13,.759,2.936,1.95,1.932,SEA)
	for side in [-1,1]:
		var x: float=side*1.269
		box(x,1.555,1.357,.151,2.65,.151,CREAM)
		box(x,.388,1.357,.284,.769,.281,SEA)
		box(x,2.837,.812,.141,.17,1.71,IVORY)
		for y in [.098,.769,.852,2.613,2.774]:
			box(x,y,1.357,.277,.077,.274,IVORY)
		box(x-side*.192,2.576,1.356,.091,.574,.099,CREAM,-side*PI*.25)
		for j in 3:
			box(x-side*(.28+j*.23),3.012,1.803,.077,.23+j*.129,.081,IVORY)
	# Woven black cat doormat.
	box(0,.175,.593,1.04,.03,.658,"482d38")
	for i in 25:
		box(0,.192,.295+i*.025,.995,.006,.017,"a97146")
	oval(0,.2,.607,.422,.014,.322,IRON)
	for side in [-1,1]:
		part("block",Vector3(side*.131,.2,.482),Vector3(.132,.013,.123),IRON,Vector3(0,.7,0))
		oval(side*.086,.21,.61,.054,.009,.046,"e7bd62")
		oval(side*.086,.216,.61,.012,.006,.041,IRON)
	vase(-1.02,.16,.435,.677,"ac694b")
	vase(1.034,.16,.452,.479,"527781")
	for j in 7:
		box(2.14+j*.321,.477,.276,.294,.135,.386,"934e3c")
	for i in 4:
		vase(2.326+i*.436,.524,.251,.378,"a96543")
	# Short brass wind chime under the right eave.
	tube(1.076,2.444,.793,.013,.703,IRON)
	tube(1.076,2.247,.793,.178,.03,OAK)
	for j in 6:
		var x := 1.076+.072*sin(j*TAU/6)
		var z := .793+.072*cos(j*TAU/6)
		tube(x,2.154,z,.007,.214,IRON)
		tube(x,2.05-j*.012,z,.022,.237+.019*j,GOLD)
	oval(1.076,1.852,.793,.048,.097,.038,SEA)
	# Hanging planter with trailing vines
	for i in 3:
		var a := i*TAU/3.
		timbers(Vector3(-1.188,2.79,.96),Vector3(-1.188+.169*sin(a),2.122,.96+.169*cos(a)),.012,IRON)
	vase(-1.188,1.975,.96,.529,"8f4c39")
	for j in 6:
		for k in range(4+j%3):
			oval(-1.188+.144*sin(j)+.03*cos(k*3.),2.239-.095*k,.96+.162*cos(j),.115,.154,.092,LEAF[(j+k)%5],.49*cos(k*3.))


func garage() -> void:
	at(10.1,0,-23.19)
	gable(7.37,1.74,3.235,7.945,.462,"58707a")
	for j in range(1,10):
		var y := 3.338+j*.136
		box(0,y,.347,6.42-j*.585,.04,.04,"394c57")
	border(0,3.969,.389,.756,.602,.061,.087,CREAM)
	box(0,3.969,.371,.693,.551,.048,IRON)
	for j in 7:
		box(0,3.759+j*.067,.414,.65,.034,.038,"839195")
	for side in [-1,1]:
		box(side*3.283,1.55,.044,.132,3.211,.153,CREAM)
		box(side*1.612,1.206,.068,.107,2.415,.169,SEA)
		box(side*1.612,.349,.113,.185,.711,.236,CREAM)
		lantern(side*2.235,2.257,.063)
		for j in 4:
			for i in 4:
				var x: float=side*(1.851+i*.397)
				box(x,.074+.154*j,.049,.387,.144,.106,["774537","704234","945646"][(i+j)%3])
		box(side*2.44,.631,.072,1.62,.086,.156,IVORY)
		tube(side*3.078,1.52,.124,.106,3.,SEA)
		for i in 4:
			tube(side*3.078,.396+i*.812,.124,.12,.059,IVORY)
	box(0,2.465,.112,3.469,.138,.275,CREAM)
	box(0,2.533,.133,3.534,.037,.337,SEA)
	# Keypad surround, hood and cable. The interactive keypad stays in front.
	box(1.95,1.301,.034,.247,.337,.027,SEA)
	box(1.95,1.495,.098,.27,.042,.197,IRON)
	tube(1.95,.876,.034,.027,.556,IRON)
	for j in 4:
		box(1.95,1.41-j*.074,.048,.177,.006,.007,"96a2a1")
	# Side windows and trim, visible when walking past the garage.
	at(13.506,0,-26.76,PI*.5)
	window(-1.79,1.743,1.16,.747,false)
	window(1.57,1.743,1.16,.747,false)
	box(0,3.149,.161,7.891,.197,.322,CREAM)
	box(0,3.217,.328,7.923,.114,.113,SEA)
	box(0,.228,.032,7.307,.49,.119,"70534c")


func tree(sz: float,autumn: bool,close := false) -> void:
	var tips: Array[Vector3] = []
	frame.basis = frame.basis.scaled(Vector3.ONE*sz)
	part("shade",Vector3(0,1.84,0),Vector3(.539,3.68,.51),"493638")
	for j in 8:
		var a := j*2.4
		timbers(Vector3(0,.422,0),Vector3(.697*sin(a),.018,.697*cos(a)),.142,"483438")
	for i in 13:
		var angle := i*2.4
		var base := Vector3(0,rng.randf_range(1.718,3.28),0)
		var fork := base+Vector3(cos(angle),.86,sin(angle))*.883
		timbers(base,fork,.209,"59403b")
		for j in 3:
			var a := angle-.56+j*.524
			var end := fork+Vector3(cos(a)*1.173,rng.randf_range(.56,1.764),sin(a)*1.173)
			timbers(fork,end,.094,"543938")
			var palette := FALL if autumn else LEAF
			var tone := rng.randi()%palette.size()
			for leaf_group in 4:
				var b := leaf_group*2.4 + a
				var spot := end+Vector3(.325*cos(b),.231*sin(2.*b),.323*sin(b))
				oval(spot.x,spot.y,spot.z,.801,.669,.792,palette[(tone+leaf_group)%palette.size()])
			tips.append(end)
	leaves.crown(frame,tips,autumn,close)


func yard() -> void:
	# Dark timber boundary fence, lichen and a broken line of overgrown shrubs.
	for side in [[19.46,-18.718,-PI*.5,24.94],[13.2,-31.53,0.,12.67],[7.273,-10.481,PI*.5,7.68]]:
		at(side[0],0,side[1],side[2])
		var w: float=side[3]
		for y in [.417,1.265]:
			box(0,y,.051,w,.113,.065,"5c4040")
		for i in int(w/.164):
			var x := -w*.5+i*.164+.086
			var h := rng.randf_range(1.46,1.557)
			box(x,h*.5,0,.155,h,.058,["785446","67473e","805949"][i%3])
			if i%11==0:
				box(x,.838,.134,.142,1.675,.14,"714a3a")
				box(x,1.674,.134,.188,.066,.187,"a7835b")
			if i%3==0:
				var hy := rng.randf_range(.599,1.245)
				oval(x,hy*.41,.414,.976,hy,.892,LEAF[(i+1)%5])
				for k in 4:
					oval(x+.256*sin(k*2.),hy*.787+.151*sin(k),.49+.264*cos(k*2.),.488,.358,.525,LEAF[(i+k)%5])
	flush()
	for loc in [[16.51,-13.08,1.097],[16.94,-25.12,.916],[16.26,-17.74,.693]]:
		at(loc[0],-.021,loc[1])
		tree(loc[2],loc[1]!=-17.74,true)
		flush()
	at(0,0,0)
	# Tangled edge to the lawn with pockets of asters, seed heads and fallen leaves.
	for j in 560:
		var x := rng.randf_range(11.89,18.68)
		var z := rng.randf_range(-29.94,-7.375)
		if x < 13.71 and z < -22.01: continue
		if j%2==0:
			x = rng.randf_range(11.88,12.295)
			if z < -21.1 or z > -8.: continue
		var h := rng.randf_range(.035,.129)
		for side in [-1,1]:
			part("block",Vector3(x+.018*side,h*.26,z),Vector3(.017,h,.018),LEAF[j%5],Vector3(.19,j,-side*.496))
			oval(x+.036*side,h*.38,z,.065,.035,.065,LEAF[(j+2)%5],side*.45)
		if j%13==0:
			tube(x,.083,z,.008,.217,"54764e")
			oval(x,.187,z,.071,.063,.077,["ddb049","de9b7c","977db1"][j%3])
	var litter: Array[Transform3D] = []
	for i in 532:
		var x := rng.randf_range(7.61,18.87)
		var z := rng.randf_range(-22.53,-6.08)
		if x < 8.92 and z < -15.33: continue
		var y := -.012
		if x>8.4 and x<11.8: y=.028
		if z> -7.3: y=.033
		var size := rng.randf_range(.076,.164)
		litter.append(Transform3D(Basis(Vector3.UP,i*2.39).scaled(Vector3.ONE*size),Vector3(x,y,z)))
	leaves.litter(litter)
	# Streetlight, mail post with flag and a planter bed.
	at(15.4,0,-6.428)
	tube(0,2.165,0,.105,4.33,IRON)
	tube(0,.25,0,.254,.5,SEA)
	for y in [.142,.483,.596,3.639,4.252]:
		tube(0,y,0,.202,.064,GOLD)
	timbers(Vector3(0,3.62,0),Vector3(-.561,4.201,0),.069,IRON)
	box(-.418,4.229,0,1.096,.077,.082,IRON)
	part("shade",Vector3(-.8,4.139,0),Vector3(.564,.158,.564),SEA)
	oval(-.8,4.051,0,.396,.047,.396,GOLD)
	at(12.48,0,-7.579,-PI*.5)
	box(0,.588,-.157,.133,1.173,.133,OAK)
	box(0,1.015,.048,.18,.109,.754,"bb8952")
	box(0,.779,.043,.107,.493,.104,OAK)
	timbers(Vector3(0,.624,-.157),Vector3(0,1.023,.245),.084,OAK)
	box(0,1.207,.054,.317,.279,.594,SEA)
	oval(0,1.319,.054,.319,.246,.59,SEA)
	box(0,1.205,.359,.304,.25,.021,"5e8082")
	box(0,1.347,.38,.087,.028,.071,GOLD)
	oval(.166,1.227,.161,.024,.087,.087,GOLD)
	box(.179,1.398,.161,.017,.334,.034,RUST)
	box(.18,1.546,.097,.021,.101,.146,"cc342e")
	for i in 10:
		var x := .47*cos(i*.628)
		var z := .469*sin(i*.628)
		box(x,.049,z,.254,.102,.22,"805048")
		oval(x*.613,.157,z*.613,.256,.355,.312,LEAF[i%5])
		oval(x*.66,.338,z*.64,.112,.154,.112,"eca55f")


func street() -> void:
	at(0,0,0)
	box(16,-.224,-9,129,.318,107,"233837")
	for z in [-5.91,.047]:
		box(12,-.055,z,95,.163,.153,"949197")
	for x in range(-24,58,4):
		box(x,-.026,-2.96,1.75,.009,.082,"d2af75")
		box(x,-.04,.844,3.985,.104,1.47,"a69990")
	for j in range(-2,5):
		at(j*11.7,0,.485)
		tube(0,3.325,0,.192,6.65,"4d3934")
		box(0,6.132,0,.151,.134,1.689,"49393b")
		for k in [-1,0,1]:
			tube(0,6.246,.691*k,.083,.245,SLATE)
			if j==4: continue
			for t in 9:
				timbers(Vector3(t*1.3,6.34-.459*sin(t*PI/9.),k*.691),Vector3((t+1)*1.3,6.34-.459*sin((t+1)*PI/9.),k*.691),.027,IRON)
		if j%2==0:
			timbers(Vector3(0,4.95,0),Vector3(0,5.442,-1.38),.061,IRON)
			box(0,5.442,-1.44,.392,.121,.777,SLATE)
			panel(0,5.367,-1.477,.291,.034,.621,glow("ffc27a",1.61))
			lamp(Vector3(0,5.142,-1.46),"ffc080",1.4,9.3)
	flush()
	for i in 12:
		if i<6:
			at(-14+i*10.31,0,8.94+.878*sin(i),PI)
		elif i<10:
			at(29.3+1.16*sin(i),0,-33.0+(i-6)*10.075,-PI*.5)
		else:
			at(14.13+(i-10)*11.5,0,-40.6)
		var h := 5.406 if i%3==1 else 3.198
		box(0,h*.5,-3.87,8.438,h,7.724,STREET[i%5])
		gable(9.023,1.869,h,8.583,.484,STREET[i%5])
		box(0,1.09,.047,1.15,2.182,.101,"473337")
		border(0,1.112,.116,1.284,2.284,.081,.1,"c8b498")
		box(0,2.439,.516,3.683,.19,1.468,SLATE)
		box(0,.099,.495,3.64,.245,1.575,"84786f")
		for side in [-1,1]:
			box(side*1.65,1.25,1.123,.128,2.431,.128,"c8b498")
			box(side*4.176,h*.5,.024,.118,h,.108,"b5a399")
			for level in (2 if h>4 else 1):
				var x: float = side*2.713
				var y := 1.58+level*2.42
				border(x,y,.057,1.81,1.39,.087,.153,"caaf99")
				box(x,y,.045,1.72,1.29,.052,"19243b")
				if (i+side+level)%4!=1:
					panel(x,y,.081,1.653,1.26,.019,glow("d78c5a" if level==0 else "ffca8e",.41))
				box(x,y,.118,.041,1.29,.044,SLATE)
				box(x,y,.121,1.724,.043,.046,SLATE)
				for k in [-1,1]:
					box(x+k*.941,y,.088,.22,1.43,.087,SLATE)
		box(2.149,h+1.1,-3,.763,2.22,.763,"73423a")
		box(2.149,h+2.224,-3,.913,.203,.915,IRON)
		flush()
	# Several rows of dark conifers break up the skyline behind the rooftops.
	for i in 96:
		var a := i*2.4
		var r := rng.randf_range(34.,46.)
		at(13+r*sin(a),0,-16+r*cos(a))
		var h := rng.randf_range(6.,15.)
		for j in 3:
			oval(0,h*(.29+.215*j),0,7.75-1.35*j,h*.53,7.75-1.35*j,["14273a","243341","172632"][j])
	flush()
	for i in 10:
		if i<5:
			at(-8.97+i*10.219,0,5.94)
		else:
			at(23.64,0,-34.26+(i-5)*8.33)
		tree(rng.randf_range(1.04,1.552),i%3==1)
		flush()
