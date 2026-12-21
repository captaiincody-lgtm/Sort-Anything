extends "res://scripts/moms_house/HouseCraft.gd"

const COVERS := ["4f6763","975c3f","ae8455","87524a","654353","646a49","b6a288","424a58"]
const KRAFT := ["ad7646","bc9467","a17a55","bf9461","997454","af7a4a"]


func carton(x: float,z: float,w: float,d: float,h: float,index: int) -> void:
	var paper: String = KRAFT[index % KRAFT.size()]
	box(x,h*.5,z,w,h,d,paper)
	box(x,h+.001,z,.067,.003,d,"ceb283")
	for s in [-1,1]:
		var face: float = z+s*d*.501
		box(x,h*.82,face,.067,h*.35,.004,"ceb283")
		box(x+.09,h*.41,face,.184,.103,.006,"e4d2a3")
		for j in 8:
			box(x+.025+j*.017,h*.407,face+.005*s,.004+.002*(j%3),.051,.005,"514235")
		for j in 2:
			var p: float = x-.171+j*.053
			box(p,h*.38,face+.005*s,.009,.058,.007,DARK)
			for t in [-1,1]:
				box(p+t*.01,h*.38+.022,face+.005*s,.008,.032,.007,DARK,t*.7)
		box(x+w*.502*s,h*.731,z,.006,.038,.129,"584334")


func periodicals(x: float,y: float,z: float,n: int,w: float,d: float) -> void:
	var base := frame
	for j in n:
		frame = base*Transform3D(Basis(Vector3.UP,rng.randf_range(-.135,.135)),Vector3(x,y+.029*j,z))
		var cover: String = COVERS[rng.randi()%8]
		box(0,.014,0,w,.026,d,"ddc89f")
		box(-w*.49,.014,0,.016,.029,d,cover)
		box(0,.028,0,w+.009,.003,d+.007,cover)
		if j==n-1:
			box(0,.03,-d*.3,w*.83,.003,.045,"f0dda5")
			box(-w*.143,.03,.036,w*.468,.003,d*.41,"bf935a")
			for i in 5:
				box(w*.255,.031,.012+i*.02,w*.24,.003,.006,"ebdbbf")
	frame = base


func sack(x: float,y: float,z: float,w: float,h: float,c: String) -> void:
	oval(x,y+h*.42,z,w,h*.85,w*.93,c)
	for i in 7:
		var a := i*TAU/7
		oval(x+cos(a)*w*.235,y+h*.377,z+sin(a)*w*.23,w*.529,h*.712,w*.528,c,-.27*cos(a))
	tube(x,y+h*.837,z,w*.192,h*.062,"b59b6a")
	for j in 4:
		oval(x+.036*(j-1.5),y+h*.913,z,w*.115,h*.182,w*.181,c,.44*(1.5-j))


# Both columns are supported from below. Each layer is its own save-aware node.
func mound(index: int,level: int) -> void:
	rng.seed = 7331+index*81+level
	var s := 1 if index%2==0 else -1
	var h := .36
	at(0,0,0)
	match level:
		0:
			carton(-s*.213,0,.505,.693,h,index)
			carton(s*.246,-.036,.405,.592,h,index+1)
			periodicals(s*.246,0,.309,3,.319,.099)
		1:
			if index%3==0:
				periodicals(-s*.207,0,-.126,12,.393,.373)
				periodicals(-s*.207,0,.208,10,.376,.245)
			else:
				carton(-s*.206,-.02,.497,.589,h,index+3)
			if index%2==0:
				sack(s*.245,0,.011,.413,.495,"39343c")
			else:
				carton(s*.245,-.019,.391,.52,h,index+2)
		2:
			if index%3==0:
				periodicals(-s*.218,-.012,-.126,5,.331,.326)
			elif index%3==1:
				sack(-s*.211,0,.028,.462,.557,"33363d")
			else:
				carton(-s*.209,.011,.441,.458,.287,index+4)
				periodicals(-s*.207,.286,.007,4,.322,.392)
			if index%2==1:
				periodicals(s*.246,0,.015,6,.294,.381)
				tube(s*.254,.255,.035,.132,.162,"ac633c")
				tube(s*.254,.336,.035,.14,.014,"d2b98e")
	flush()


func scraps(i: int) -> void:
	match i%5:
		0:
			box(0,.004,0,.103,.006,.304,"eadaba")
			for j in 10:
				box(-.006,.009,-.122+j*.023,.063-(j%3)*.01,.004,.005,"655d54")
			part("block",Vector3(0,.027,.171),Vector3(.104,.005,.063),"e9d7af",Vector3(-.76,0,0))
		1:
			box(0,.039,0,.183,.078,.149,"b05e3a")
			box(0,.082,0,.196,.013,.159,"efc58a")
			box(0,.09,0,.051,.005,.158,"903e31")
			oval(0,.095,0,.071,.009,.071,"d5984c")
		2:
			part("tube",Vector3(0,.049,0),Vector3(.098,.202,.098),"577e83",Vector3(0,0,PI/2))
			part("tube",Vector3(0,.049,0),Vector3(.102,.107,.102),"aec2bb",Vector3(0,0,PI/2))
			part("tube",Vector3(.123,.049,0),Vector3(.047,.048,.047),"40717e",Vector3(0,0,PI/2))
			box(.15,.05,0,.023,.048,.049,"a14c36")
		3:
			periodicals(0,0,0,2,.156,.226)
		4:
			box(0,.062,0,.133,.124,.135,"939e62")
			box(0,.063,0,.136,.043,.136,"ede5cd")
			for s in [-1,1]:
				box(s*.032,.157,0,.092,.01,.134,"bfbb99",-.76*s)
			box(0,.194,0,.013,.034,.139,"84914d")
	flush()


func dust(index: int) -> void:
	rng.seed = index+23
	for i in 37:
		var a := rng.randf_range(0,TAU)
		var r := rng.randf_range(.02,.253)
		var w := (.31-r)*rng.randf_range(.083,.4)
		oval(cos(a)*r,.009+w*.185,sin(a)*r,w,w*.54,w*.86,["65584c","b2a18a","897761","c6b295"][i%4])
	flush()


func sketchbook() -> void:
	box(0,.025,0,.332,.038,.245,IVORY)
	box(0,.046,0,.34,.008,.252,"814461")
	box(-.149,.029,0,.032,.058,.26,DARK)
	box(0,.052,0,.219,.004,.13,"ebcb92")
	for i in 4:
		part("tube",Vector3(-.07+.042*i,.066,.015),Vector3(.022,.112,.022),["4192ab","a35874","b24836","3c7449"][i],Vector3(PI/2,.04*i,0))
	flush()


# Family keepsakes share the existing decision targets and disappear with them.
func keepsake(id: String) -> void:
	match id:
		"porcelain_figurines":
			at(0,0,0,PI/2)
			for s in [-1,1]:
				var x: float = .086*s
				var c := "e6cea1" if s>0 else "c4d7ce"
				tube(x,.017,0,.159,.033,GOLD)
				oval(x,.097,0,.123,.173,.107,c)
				oval(x,.19,.012,.119,.106,.1,c)
				oval(x,.177,.063,.029,.019,.022,"a46056")
				for k in [-1,1]:
					oval(x+k*.026,.251,.003,.034,.091,.036,c,-.17*k)
					oval(x+k*.024,.194,.059,.012,.014,.008,DARK)
		"broken_vhs":
			box(0,.052,0,.302,.107,.232,"26232c")
			box(0,.109,0,.278,.017,.205,"584e49")
			box(0,.117,0,.209,.01,.127,"161e24")
			for side in [-1,1]:
				tube(side*.056,.126,0,.071,.012,"aaa392")
				tube(side*.056,.133,0,.029,.009,"474344")
			box(-.077,.061,.119,.096,.012,.011,"bd6352")
			box(.105,.06,.117,.044,.024,.009,"b8a389")
		"old_coupons":
			box(0,.056,0,.426,.112,.254,"b38054")
			for i in 13:
				box(-.18+i*.03,.122,0,.024,rng.randf_range(.05,.142),.202,COVERS[i%8],.12)
			box(0,.058,.131,.196,.053,.011,IVORY)
		"baby_blanket":
			for i in 3:
				oval(0,.043+i*.048,0,.49,.102,.338,"c98580")
			panel(0,.173,0,.395,.009,.267,surface(3,"ffdbd2"))
			for j in 21:
				box(-.185+j*.018,.115,.159,.011,.139,.013,"f8ced0")
	flush()


# Feather a spill with uneven edges and droplets. All parts fade with the same mop material.
static func spill(target: Node3D, index: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for k in 9:
		var offset := Vector3.ZERO
		if k>0:
			offset = Vector3(cos(index+k*2.4),0,sin(index+k*2.4))*(.355+.024*(k%3))
		for i in 40:
			st.add_vertex(offset+Vector3(0,.005,0))
			for j in [i,i+1]:
				var a: float = j*TAU/40
				var r := .299+.052*sin(a*3+index)+.033*sin(a*7+index)+.014*cos(a*13)
				if k>0:
					r *= .058+.031*(k%3)
				st.add_vertex(offset+Vector3(r*cos(a),.005,r*sin(a)*.775))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(mi)
