extends "res://scripts/moms_house/HouseCraft.gd"

const SPINES := ["71423a","48575d","b58c59","6b7453","aa5e41","3e4749","8c6553","855063"]


func build() -> void:
	living()
	flush()
	kitchen()
	flush()
	bath()
	flush()
	bedrooms()
	flush()
	lighting()
	flush()


func rug(w: float,d: float) -> void:
	box(0,.021,0,w,.002,d,DARK)
	box(0,.022,0,w-.054,.002,d,"cc9f65")
	panel(0,.023,0,w-.077,.002,d-.077,surface(2,"ead9c5",1.45))
	for i in int(w/.039):
		for s in [-1,1]:
			box(-w*.5+i*.039,.022,s*(d*.5+.021),.019,.003,rng.randf_range(.04,.078),"be9e73")


func living() -> void:
	at(-4.72,Y,4.35)
	rug(4.45,2.85)
	at(-.53,Y,-3.13)
	rug(1.18,7.17)
	# Firebox, smoked brass screen and mantel brackets
	at(-8.17,Y,4.2,PI/2)
	box(0,.56,.014,1.43,1.08,.04,"241c22")
	border(0,.565,.05,1.53,1.12,.077,.077,"422d2a")
	border(0,.565,.094,1.43,1.04,.015,.02,GOLD)
	for i in 4:
		box(0,.165+i*.088,.067,1.10-i*.135,.083,.069,"503324",.07 if i%2 else -.07)
	for i in 23:
		box((i-11)*.059,.56,.116,.013,.945,.015,"292226")
	for s in [-1,1]:
		box(.88*s,1.21,.048,.135,.273,.128,DARK)
		box(.88*s,1.285,.088,.181,.085,.17,OAK)
		box(.88*s,1.47,-.17,.17,.04,.18,GOLD)
		tube(.88*s,1.61,-.17,.062,.25,GOLD)
		tube(.88*s,1.77,-.17,.082,.162,IVORY)
	box(0,.059,.12,2.22,.074,.32,DARK)
	box(0,1.42,.164,2.46,.028,.018,"b97a45")
	at(-8.87,Y,4.2,PI/2)
	border(0,2.02,.036,1.30,.84,.085,.085,DARK)
	border(0,2.02,.079,1.20,.74,.023,.03,GOLD)
	# A little landscape painted on the panel
	box(0,2.02,.029,1.15,.69,.031,"9e8980")
	oval(.25,2.14,.054,.23,.23,.02,"f4c980")
	box(0,1.83,.059,1.15,.31,.018,"596558")
	for i in 15:
		var h := rng.randf_range(.095,.36)
		part("shade",Vector3(-.51+i*.072,1.94,.074),Vector3(.088,h,.041),"374842")
	# Leave two rows empty in each bookcase for the books the player actually sorts.
	for z in [1.85,6.35]:
		at(-8.9,Y,z,PI/2)
		box(0,1.05,.072,1.51,2.09,.054,"402a23")
		for s in [-1,1]:
			box(s*.735,1.05,.218,.066,2.1,.437,OAK)
			box(s*.735,1.05,.44,.036,2.085,.025,GOLD)
		for y in [.11,.502, .982,1.462,2.08]:
			box(0,y,.223,1.54,.046,.442,OAK)
			box(0,y,.449,1.54,.025,.021,"b57e4d")
		box(0,2.13,.222,1.64,.076,.484,DARK)
		for y in [.133,1.485]:
			for i in 17:
				var x := -.649+.077*i
				var h := rng.randf_range(.24,.35)
				var depth := rng.randf_range(.348,.416)
				box(x,y+h*.5,depth-.105,.07,h,.21,SPINES[rng.randi()%8])
				box(x,y+h*.75,depth+.002,.045,.028,.004,IVORY)
				box(x,y+.041,depth+.002,.065,.011,.004,GOLD)
		vase(.35,2.168,.2,.4,"aa5741")
	# CRT display and tuning knobs
	at(-2.6,Y,1.785)
	border(0,.87,0,.73,.56,.036,.035,"544942")
	oval(-.047,.88,.009,.56,.436,.077,"334047")
	box(-.047,.88,.015,.51,.38,.026,"344248")
	for i in 2:
		oval(.278,.995-i*.10,.025,.067,.067,.037,"a89676")
	for i in 6:
		box(.278,.69+i*.022,.018,.065,.008,.015,"0f1013")
	at(-2.6,Y,1.83)
	for s in [-1,1]:
		border(s*.276,.31,.015,.534,.44,.036,.037,OAK)
		oval(s*.138,.31,.062,.064,.064,.07,GOLD)
	# Rolled arms and tufted back
	at(-6.2,Y,5.2,PI)
	for s in [-1,1]:
		oval(s*.422,.492,0,.202,.379,1.04,"885244")
		box(s*.422,.445,0,.17,.34,.86,"774439")
	oval(0,.8,-.332,1.01,.84,.336,"835045")
	for i in 3:
		oval(.235*(i-1),.88,-.171,.047,.051,.022,"4d312e")
	at(-5.98,Y,1.74)
	standing_lamp()


func standing_lamp() -> void:
	tube(0,.069,0,.365,.108,DARK)
	tube(0,.765,0,.042,1.37,GOLD)
	oval(0,1.273,0,.14,.208,.14,OAK)
	part("shade",Vector3(0,1.58,0),Vector3(.565,.406,.565),"ffca82")
	tube(0,1.38,0,.573,.027,"a2683c")
	tube(0,1.784,0,.349,.026,"ae7249")
	lamp(Vector3(0,1.43,.19),"ffac56",1.73,2.93)


func door_panel(x: float,y: float,w: float,h: float,c: String,side: int) -> void:
	box(x,y,.018,w,h,.036,c)
	border(x,y,.044,w-.052,h-.053,.033,.023,"aa7448")
	border(x,y,.043,w-.135,h-.13,.014,.019,DARK)
	oval(x+side*(w*.5-.088),y+.108,.087,.054,.054,.067,GOLD)


func kitchen() -> void:
	at(8.18,Y,4.3,-PI/2)
	for i in 8:
		if i in [1,2]:
			continue
		var cx := -2.04+i*.61
		door_panel(cx,.376,.60,.58,OAK,1 if i%2==0 else -1)
		box(cx,.759,.023,.60,.176,.052,"976445")
		box(cx,.759,.069,.20,.022,.031,GOLD)
	for i in 6:
		at(8.47,Y,4.07+i*.525,-PI/2)
		door_panel(0,1.88,.515,.806,OAK,1 if i%2==0 else -1)
		box(0,2.332,0,.532,.064,.115,DARK)
		box(0,1.469,0,.532,.042,.098,DARK)
	# Hob and oven
	at(8.09,Y,2.9,-PI/2)
	box(0,.491,0,.843,.79,.087,"e4dac4")
	box(0,.43,.051,.684,.473,.025,"2e2c30")
	box(0,.435,.065,.55,.31,.01,"3d4040")
	box(0,.689,.116,.711,.045,.067,"aba9a0")
	box(0,.93,-.383,.87,.039,.775,"ddd7bf")
	for i in 4:
		oval(-.294+i*.195,.806,.073,.073,.073,.059,"393236")
		tube(.20*(1-i%2*2),.967,-.2-.346*floori(i/2.0),.301,.027,"373235")
		tube(.20*(1-i%2*2),.983,-.2-.346*floori(i/2.0),.236,.007,"655959")
	at(8.5,Y,4.6,-PI/2)
	faucet()
	at(6.4,Y,6.68,PI)
	for i in 6:
		door_panel(-1.43+i*.63,.475,.618,.744,OAK,1 if i%2==0 else -1)
	# Spice shelf with mismatched caps, a quiet echo of the potion room.
	at(6.41,Y,7.325,PI)
	for j in 2:
		box(0,1.374+j*.377,.092,2.7,.068,.225,DARK)
		for i in 13:
			var x := -1.18+.192*i
			var y := 1.408+j*.377
			var h := rng.randf_range(.151,.262)
			tube(x,y+h*.5,.095,.141,h,SPINES[rng.randi()%8])
			tube(x,y+h*.48,.095,.143,.061,"e8cc99")
			tube(x,y+h,.095,.15,.033,GOLD if i%3 else DARK)
	for s in [-1,1]:
		box(s*1.27,1.62,.017,.074,.919,.089,OAK)
	# Two chairs pushed in under opposite ends of the table
	for s in [-1,1]:
		at(4.2+s*.96,Y,4.8,-s*PI/2)
		box(0,.45,0,.48,.067,.46,OAK)
		for side in [-1,1]:
			box(side*.202,.52,-.194,.047,1.04,.047,DARK)
			box(side*.202,.224,.194,.047,.448,.047,DARK)
		for i in 4:
			tube(-.126+i*.084,.725,-.195,.022,.49,OAK)
		box(0,.98,-.195,.47,.12,.071,OAK)
	at(4.2,Y,4.8)
	panel(0,.802,0,.421,.004,1.034,surface(2,"e4d0a6",.60))
	vase(0,.804,-.28,.279,"b66039")
	at(3.12,Y,.61)
	border(0,1.734,.02,1.65,.96,.062,.06,DARK)
	box(0,1.734,.003,1.56,.889,.024,"ae804e")
	for i in 7:
		var x := -.573+(i%4)*.372
		var y := 1.916-.374*floori(i/4.0)
		box(x,y,.033,.269,.306,.016,["fff0bf","eed99e","f4e3cc"][i%3],rng.randf_range(-.12,.12))
		oval(x,y+.116,.054,.026,.026,.027,"ad3c2b")
		for r in 5:
			box(x,y+.057-r*.037,.044,.185-.05*(r%2),.005,.004,"82543e")


func faucet() -> void:
	for s in [-1,1]:
		box(s*.223,.949,0,.388,.012,.45,"586163")
		box(s*.223,.957,0,.338,.008,.405,"303e44")
		tube(s*.124,.99,-.213,.049,.109,"adaca3")
	tube(0,1.081,-.209,.045,.294,"c4c4b7")
	box(0,1.219,-.102,.046,.044,.237,"c4c4b7")
	tube(0,1.195,0,.057,.073,"9ba19f")


func bath() -> void:
	at(3.45,Y,-4.5,PI)
	for s in [-1,1]:
		door_panel(s*.25,.435,.482,.72,GREEN,-s)
	at(3.45,Y,-4.22,PI)
	oval(0,.873,0,.64,.038,.397,"8eb5ac")
	tube(0,.951,-.177,.036,.165,GOLD)
	box(0,1.02,-.13,.039,.038,.115,GOLD)
	border(0,1.56,-.218,.801,.908,.056,.064,IVORY)
	for i in 3:
		oval(.247*(i-1),2.194,-.178,.133,.129,.132,"fff4c8")
	at(2.6,Y,-6.39)
	tube(0,2.284,0,.032,2.898,GOLD,PI/2)
	curtain(-.975,1.393,0,.866,1.68,"7caaa4",9)
	curtain(1.07,1.393,0,.682,1.68,"7caaa4",7)
	box(0,.544,-.53,2.55,.012,.688,"799991")
	tube(1.26,1.46,-.5,.024,1.52,"989e93")
	oval(1.18,2.169,-.5,.197,.093,.169,"a1a298",.41)
	box(0,.28,-.015,2.862,.064,.062,"90b6ae")
	at(1.131,Y,-5.5,PI/2)
	tube(0,1.51,.091,.03,.926,GOLD,PI/2)
	for i in 2:
		box(i*.39-.2,1.219,.117,.355,.613,.055,"dfb496" if i==0 else GREEN)
		box(i*.39-.2,.991,.151,.356,.023,.01,IVORY)


func dresser(x: float,z: float,w: float,h: float) -> void:
	at(x,Y,z)
	for i in 3:
		var y := .089+(h-.122)*(i+.5)/3.0
		box(0,y,.018,w-.048,(h-.154)/3,.045,OAK)
		border(0,y,.047,w-.113,(h-.32)/3,.021,.021,"bb8955")
		for s in [-1,1]:
			oval(s*w*.262,y,.076,.081,.047,.045,GOLD)
	box(0,h-.016,-.234,w+.063,.032,.613,DARK)


func bedrooms() -> void:
	dresser(-5.6,-6.85,1.25,.88)
	dresser(-3.2,-6.69,1.05,.78)
	dresser(5.3,-6.8,1.45,.92)
	for bed in [[-7.9,-6.827,1.18],[7.45,-6.995,1.85]]:
		at(bed[0],Y,bed[1])
		var w: float = bed[2]
		for s in [-1,1]:
			box(s*(w*.5-.05),.626,0,.105,1.24,.105,OAK)
			oval(s*(w*.5-.05),1.268,0,.156,.169,.156,GOLD)
			box(s*(w*.5-.047),.244,2.067,.106,.45,.095,OAK)
		for i in 11:
			tube((i-5)*(w-.264)/10,.857,0,.042,.456,OAK)
		box(0,1.109,0,w,.118,.093,OAK)
		box(0,1.172,0,w-.09,.017,.091,GOLD)
	at(-7.9,Y,-5.8)
	quilt(1.14,.612,false)
	oval(0,.667,-.753,.892,.159,.447,"ddacbf")
	at(-6.86,Y,-6.515)
	side_table()
	at(6.219,Y,-6.459)
	side_table()
	at(-7.3,Y,-3.423)
	rug(2.04,1.715)
	# Faded adhesive stars, like the tin on the dresser.
	at(-7.45,Y,-5.65)
	for i in 36:
		var x := rng.randf_range(-1.21,1.955)
		var z := rng.randf_range(-1.49,1.95)
		var radius := rng.randf_range(.032,.082)
		for j in 3:
			part("block",Vector3(x,2.744,z),Vector3(radius*2,.004,radius*.35),"a4bd76",Vector3(0,j*PI/3,0))
	at(-5.6,Y,-7.37)
	# Shelf of childhood picture books above the dresser
	box(0,1.65,.132,1.59,.058,.295,OAK)
	for i in 12:
		var h := rng.randf_range(.183,.301)
		box(-.647+i*.059,1.68+h*.5,.14,.055,h,.137,SPINES[i%8])
		box(-.647+i*.059,1.71,.215,.044,.017,.016,GOLD)
	vase(.464,1.68,.132,.365,"d78b61")
	at(5.3,Y,-7.353)
	border(0,1.589,0,1.142,1.088,.084,.065,OAK)
	border(0,1.589,.034,1.007,.947,.019,.023,GOLD)
	box(0,1.589,0,.958,.917,.009,"74807b")


func side_table() -> void:
	box(0,.334,0,.56,.626,.497,OAK)
	box(0,.655,0,.602,.043,.533,DARK)
	for i in 2:
		border(0,.229+i*.243,.258,.5,.201,.02,.038,DARK)
		oval(0,.229+i*.243,.286,.061,.059,.045,GOLD)
	tube(0,.701,0,.221,.052,GOLD)
	oval(0,.81,0,.189,.261,.189,GREEN)
	tube(0,.991,0,.048,.165,GOLD)
	part("shade",Vector3(0,1.114,0),Vector3(.377,.27,.377),"ffce92")
	tube(0,.98,0,.38,.017,"8c5532")
	lamp(Vector3(0,1.079,.174),"ffad62",1.37,2.01)


# Curved cloth over the sides and foot, bunched off-centre until Alice makes the bed.
func quilt(w: float,y: float,messy: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 40
	var rows := 36
	for j in rows+1:
		for i in cols+1:
			var u := float(i)/cols
			var v := float(j)/rows
			var sx := (u-.5)*(w+.48)
			var fold := maxf(absf(sx)-w*.49,0.0)
			var depth := -.551+1.847*v
			var foot := maxf(depth-.995,0.0)
			var x := clampf(sx,-w*.49,w*.49)+signf(sx)*.066*(1-exp(-fold*27))
			var z := minf(depth,.995)+.076*(1-exp(-foot*25))
			var wave := sin(u*16.0+v*7.0)*.014+sin(v*20.0-u*9.0)*.011
			var rise := .064+wave*.43-maxf(fold,foot)
			if messy:
				z += (.275+.205*sin(u*6.1))*(1.0-v)
				rise += (wave*3.0+.231*exp(-(v-.33)*(v-.33)*36.0))*sin(u*PI)
			st.set_uv(Vector2(u,v))
			st.add_vertex(frame*Vector3(x,y+rise,z))
			if i>0 and j>0:
				var idx := j*(cols+1)+i
				for t in [idx-cols-2,idx-cols-1,idx,idx-cols-2,idx,idx-1]:
					st.add_index(t)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = surface(3,"fff2e5")
	host.add_child(mi)


func master_bedding(messy: bool) -> void:
	quilt(1.80,-.02,messy)
	for i in [-1,1]:
		oval(.427*i,.057,-.741+.186*i if messy else -.741,.849,.206,.485,"f3e0bf",.14*i if messy else 0)
	flush()


func lighting() -> void:
	for pos in [[-4.2,4.2],[5.2,4.2],[-.5,-2.8],[2.6,-5.4],[-5.5,-4.2],[6.6,-4.8],[6.5,-1]]:
		at(pos[0],Y,pos[1])
		tube(0,2.716,0,.453,.055,DARK)
		tube(0,2.67,0,.384,.037,GOLD)
		tube(0,2.626,0,.367,.045,"b17f4e")
		tube(0,2.535,0,.045,.031,GOLD)
	at(-5.8,Y,6.63)
	lamp(Vector3(0,1.5,0),"b6ccff",1.65,4.9)
