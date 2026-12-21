extends Node3D

## The shop is authored facing +Z, then rotated into the south wall recess.
var _cube := BoxMesh.new()
var _orb := SphereMesh.new()
var _cylinder := CylinderMesh.new()
var _hoop := TorusMesh.new()
var _finishes := {}
var _eyes: Array[Node3D] = []
var _head: Node3D
var _owl: Node3D
var _owl_head: Node3D
var _wings: Array[Node3D] = []
var _plume: Node3D
var _near := false
const WALNUT := "51252a"
const HONEY := "bc7040"
const INK := "221729"
const GILT := "e8ae51"
const JADE := "15534b"
const CREAM := "f4d799"
const GLOW := "ffcd6b"
const TWEED := "613854"
const SKIN := "d79065"
const HAIR := "562833"

func _mat(key: String) -> StandardMaterial3D:
	if not _finishes.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(key)
		m.roughness = .68
		if key == GILT:
			m.metallic = .54
			m.roughness = .34
		if key == GLOW:
			m.emission_enabled = true
			m.emission = Color(key)
			m.emission_energy_multiplier = 1.4
		_finishes[key] = m
	return _finishes[key]

func _group(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n

func _shape(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, dye: String, tilt := 0.) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = _mat(dye)
	n.position = at
	n.scale = size
	n.rotation.z = tilt
	parent.add_child(n)
	return n

func _ball(n: Node3D, p: Vector3, size: Vector3, dye: String, tilt := 0.) -> Node3D:
	return _shape(n,_orb,p,size,dye,tilt)

func _box(n: Node3D, p: Vector3, size: Vector3, dye: String, tilt := 0.) -> Node3D:
	return _shape(n,_cube,p,size,dye,tilt)

func _ring(n: Node3D, p: Vector3, diameter: float, dye: String) -> void:
	_shape(n,_hoop,p,Vector3.ONE*diameter,dye).rotation.x = PI/2

func _type(n: Node3D, p: Vector3, words: String, h: float, col := "ffda8f") -> void:
	var l := Label3D.new()
	l.font = preload("res://assets/fonts/VarelaRound-Regular.ttf")
	l.font_size = 64
	l.text = words
	l.pixel_size = h/64.
	l.position = p
	l.outline_size = 1
	l.modulate = Color(col)
	n.add_child(l)

func _bookseller() -> void:
	var coat := _group(self,Vector3(.21,1.04,.65))
	_ball(coat,Vector3(0,.09,0),Vector3(.59,.92,.39),JADE)
	_ball(coat,Vector3(0,.27,0),Vector3(.61,.46,.38),TWEED)
	_ball(coat,Vector3(0,.45,0),Vector3(.195,.35,.184),SKIN)
	for side in [-1.,1.]:
		_ball(coat,Vector3(side*.28,.23,.008),Vector3(.217,.365,.269),"98505a",side*.3)
		_ball(coat,Vector3(side*.33,.108,.217),Vector3(.177,.233,.457),TWEED).rotation.x = -.36
		_ball(coat,Vector3(side*.33,.072,.415),Vector3(.172,.148,.105),CREAM)
		_ball(coat,Vector3(side*.317,.061,.509),Vector3(.144,.092,.18),SKIN)
		for i in 4:
			_ball(coat,Vector3(side*(.263+i*.031),.05,.586),Vector3(.035,.055,.142-i*.008),SKIN)
		_ball(coat,Vector3(side*.237,.079,.526),Vector3(.072,.058,.11),SKIN,side*.3)
		_ball(coat,Vector3(side*.087,.378,.148),Vector3(.135,.242,.074),CREAM,-side*.69)
		_ball(coat,Vector3(side*.084,.325,.18),Vector3(.17,.075,.054),JADE,side*.35)
	_ball(coat,Vector3(0,.3,.205),Vector3(.077,.087,.041),GILT)
	_ball(coat,Vector3(0,.3,.224),Vector3(.047,.057,.022),"57cfa7")
	for i in 3:
		_ball(coat,Vector3(0,.224-i*.064,.19),Vector3.ONE*.027,GILT)
	_head = _group(coat,Vector3(0,.687,.044))
	var n := _head
	_ball(n,Vector3(0,.018,-.06),Vector3(.535,.617,.486),HAIR)
	_ball(n,Vector3(0,0,.014),Vector3(.451,.53,.419),SKIN)
	_ball(n,Vector3(0,-.127,.049),Vector3(.355,.277,.31),SKIN)
	_ball(n,Vector3(.02,.307,-.128),Vector3(.373,.297,.335),HAIR)
	_ball(n,Vector3(.02,.249,-.129),Vector3(.399,.103,.325),JADE)
	_box(n,Vector3(.05,.308,-.079),Vector3(.546,.016,.016),GILT,.394)
	_ball(n,Vector3(.303,.413,-.079),Vector3.ONE*.052,"62bf97")
	for side in [-1.,1.]:
		var d: float = side
		_ball(n,Vector3(d*.213,-.044,.011),Vector3(.082,.145,.082),SKIN)
		_ball(n,Vector3(d*.232,-.141,.054),Vector3(.037,.078,.036),GILT)
		_ball(n,Vector3(d*.232,-.177,.054),Vector3(.052,.065,.042),"48b193")
		for j in 4:
			_ball(n,Vector3(d*(.196+j*.014),.099-j*.046,.057-j*.018),Vector3(.107,.26,.16),HAIR,d*.39)
		_ball(n,Vector3(d*.109,.194,.138),Vector3(.324,.162,.159),HAIR,-d*.49)
		_ball(n,Vector3(d*.124,.213,.181),Vector3(.263,.032,.048),"a2615c",-d*.53)
		_ball(n,Vector3(d*.211,.092,.119),Vector3(.039,.186,.065),"bea395",d*.33)
		_ball(n,Vector3(d*.209,-.017,.122),Vector3(.047,.146,.057),HAIR,-d*.13)
		_ball(n,Vector3(d*.096,.063,.206),Vector3(.093,.019,.016),HAIR,-d*.18)
		var eye := _group(n,Vector3(d*.091,-.009,.205))
		_eyes.append(eye)
		_ball(eye,Vector3.ZERO,Vector3(.085,.066,.026),"fff3de")
		_ball(eye,Vector3(0,0,.016),Vector3(.049,.064,.017),"43584a")
		_ball(eye,Vector3(0,0,.023),Vector3(.031,.049,.013),INK)
		_ball(eye,Vector3(-.008,.01,.03),Vector3.ONE*.014,"ffffff")
		_ball(eye,Vector3(0,.031,.012),Vector3(.101,.015,.018),INK,d*.09)
		_ring(n,Vector3(d*.092,-.02,.248),.161,GILT)
		_box(n,Vector3(d*.194,-.01,.141),Vector3(.008,.011,.224),GILT).rotation.y = -d*.25
		_ball(n,Vector3(d*.134,-.071,.18),Vector3(.073,.027,.013),"ce715d").rotation.y=d*.5
	_ball(n,Vector3(0,-.064,.216),Vector3(.061,.082,.072),"db8d64")
	_ball(n,Vector3(0,-.014,.245),Vector3(.041,.012,.011),GILT)
	_ball(n,Vector3(0,-.144,.203),Vector3(.084,.021,.013),"872f3a")
	for d in [-1.,1.]:
		_ball(n,Vector3(d*.039,-.139,.201),Vector3(.029,.01,.013),"7c2935",d*.51)
	_ball(n,Vector3(.095,-.115,.19),Vector3.ONE*.009,HAIR)

func _barnaby() -> void:
	_owl = _group(self,Vector3(-.84,1.218,1.26))
	_ball(_owl,Vector3(0,.214,0),Vector3(.405,.45,.32),"ab6038")
	_ball(_owl,Vector3(0,.19,.045),Vector3(.323,.337,.29),"e8bf81")
	for j in 3:
		for k in 4:
			_ball(_owl,Vector3((k-1.5)*.049,.13+.044*j,.178-.007*absf(k-1.5)),Vector3(.022,.032,.013),HONEY,.29)
	_owl_head = _group(_owl,Vector3(0,.492,0))
	var n := _owl_head
	_ball(n,Vector3.ZERO,Vector3(.487,.435,.395),"955032")
	_ball(n,Vector3(0,-.089,.131),Vector3(.25,.203,.136),CREAM)
	for d in [-1.,1.]:
		var wing := _group(_owl,Vector3(d*.158,.316,0))
		_wings.append(wing)
		_ball(wing,Vector3(d*.029,-.118,-.023),Vector3(.135,.359,.236),"84442c",d*.27)
		for j in 4:
			_ball(wing,Vector3(d*.072,-.14+j*.012,.075-j*.05),Vector3(.055,.203,.064),"b96b39" if j%2 else "e0a254",d*.11)
		for j in 3:
			_ball(_owl,Vector3(d*(.059+j*.032),.022,.094),Vector3(.037,.05,.108),GILT)
		_ball(n,Vector3(d*.195,.134,-.025),Vector3(.08,.213,.131),"874427",-d*.49)
		_ball(n,Vector3(d*.096,0,.146),Vector3(.247,.312,.156),CREAM,-d*.23)
		var eye := _group(n,Vector3(d*.094,.008,.219))
		_eyes.append(eye)
		_ball(eye,Vector3.ZERO,Vector3(.116,.13,.044),INK)
		_ball(eye,Vector3(-.019,.019,.022),Vector3.ONE*.035,"fff8da")
		_ball(eye,Vector3(.026,-.022,.023),Vector3.ONE*.014,GILT)
		_ring(n,Vector3(d*.094,.007,.25),.167,GILT)
		_box(n,Vector3(d*.19,.007,.166),Vector3(.011,.011,.18),GILT).rotation.y=-d*.18
	_box(n,Vector3(0,.008,.246),Vector3(.037,.012,.014),GILT)
	_ball(n,Vector3(0,-.065,.224),Vector3(.058,.089,.062),"f19b27").rotation.x=-.46
	_ball(n,Vector3(0,.191,0),Vector3(.329,.112,.282),"4a2752",-.12)
	_plume = _ball(n,Vector3(.136,.273,0),Vector3(.05,.228,.063),GILT,-.81)
	_ball(_owl,Vector3(0,.321,0),Vector3(.441,.103,.386),JADE)
	_box(_owl,Vector3(.096,.224,.188),Vector3(.075,.192,.042),JADE,-.16)
	for j in 2:
		_box(_owl,Vector3(.102,.154+.024*j,.211),Vector3(.075,.01,.01),GILT,-.16)

func build() -> void:
	_orb.radial_segments = 16
	_orb.rings = 9
	_cylinder.height = 1.
	_hoop.outer_radius = .5
	_hoop.inner_radius = .443
	_hoop.rings = 32
	_hoop.ring_segments = 8
	var counter := StaticBody3D.new()
	add_child(counter)
	counter.collision_layer = 5
	counter.set_meta("bookshop_counter",true)
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.38,3.42,1.98)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0,1.71,.89)
	counter.add_child(collider)
	_box(self,Vector3(0,1.85,0),Vector3(5.42,3.7,.21),INK)
	_box(self,Vector3(0,.49,1.37),Vector3(5.34,.98,.73),WALNUT)
	_box(self,Vector3(0,.987,1.35),Vector3(5.52,.108,.97),HONEY)
	_box(self,Vector3(0,.914,1.37),Vector3(5.42,.045,.92),GILT)
	_box(self,Vector3(0,.11,1.37),Vector3(5.49,.2,.87),INK)
	for j in range(-3,4):
		_box(self,Vector3(j*.74,.546,1.75),Vector3(.703,.618,.036),HONEY)
		_box(self,Vector3(j*.74,.546,1.779),Vector3(.644,.565,.044),JADE)
		_box(self,Vector3(j*.74,.546,1.81),Vector3(.182,.182,.018),GILT,.785)
		_box(self,Vector3(j*.74,.546,1.828),Vector3(.142,.142,.021),WALNUT,.785)
	for row in 4:
		var h := .986+row*.453
		_box(self,Vector3(0,h,.207),Vector3(5.2,.064,.355),WALNUT)
		for j in range(-22,23):
			if abs(j)<6 and row in [1,2]:
				continue
			var colors := ["83374c",JADE,"364460",HONEY,"805437","774472"]
			var height := .31+.067*sin(j*23.1+row)
			_box(self,Vector3(j*.106,h+.032+height/2.,.23),Vector3(.102,height,.23),colors[posmod(j*7+row,6)])
			_box(self,Vector3(j*.106,h+.104,.349),Vector3(.091,.014,.011),GILT)
	_box(self,Vector3(0,3.317,1.61),Vector3(5.72,.825,.34),WALNUT)
	_box(self,Vector3(0,3.311,1.793),Vector3(5.44,.686,.066),GILT)
	_box(self,Vector3(0,3.311,1.832),Vector3(5.38,.627,.041),JADE)
	_type(self,Vector3(0,3.331,1.861),"M O O N   &   M O T H",.325)
	for d in [-1.,1.]:
		_box(self,Vector3(d*2.58,1.95,.84),Vector3(.29,3.88,1.78),WALNUT)
		_box(self,Vector3(d*2.58,1.94,1.75),Vector3(.058,3.84,.059),GILT)
		_box(self,Vector3(d*2.193,2.74,1.69),Vector3(1.22,.193,.14),WALNUT,d*.755)
		_box(self,Vector3(d*2.07,3.314,1.86),Vector3(.211,.211,.047),GILT,.785)
		_box(self,Vector3(d*1.57,2.74,1.3),Vector3(.022,.722,.022),GILT)
		_ball(self,Vector3(d*1.57,2.316,1.3),Vector3(.292,.365,.292),GLOW)
		for h in [2.143,2.489]:
			_shape(self,_cylinder,Vector3(d*1.57,h,1.3),Vector3(.231,.052,.231),GILT)
		var light := OmniLight3D.new()
		light.position = Vector3(d*1.4,2.13,1.62)
		light.light_color = Color("ffda9c")
		light.light_energy = .92
		light.omni_range = 3.3
		add_child(light)
	for j in 3:
		_box(self,Vector3(-.84,1.07+j*.059,1.26),Vector3(.64,.058,.406),[JADE,TWEED,INK][j]).rotation.y = j*.095
		_box(self,Vector3(-.84,1.07+j*.059,1.261),Vector3(.63,.041,.413),CREAM).rotation.y = j*.095
	for d in [-1.,1.]:
		_box(self,Vector3(.21+d*.137,1.064,1.473),Vector3(.277,.046,.297),CREAM,d*.065)
		for j in 6:
			_box(self,Vector3(.21+d*.137,1.089,1.37+.037*j),Vector3(.203,.003,.006),HONEY,d*.065)
	for j in range(5):
		_box(self,Vector3(1.866,1.101+j*.122,1.32),Vector3(.72,.114,.442),WALNUT)
		_box(self,Vector3(1.866,1.101+j*.122,1.554),Vector3(.68,.098,.035),HONEY)
		_box(self,Vector3(1.866,1.101+j*.122,1.589),Vector3(.208,.044,.027),GILT)
	_ball(self,Vector3(.927,1.052,1.496),Vector3(.29,.04,.29),INK)
	_ball(self,Vector3(.927,1.101,1.496),Vector3(.204,.133,.204),GILT)
	_ball(self,Vector3(.927,1.182,1.496),Vector3(.048,.053,.048),GILT)
	_shape(self,_cylinder,Vector3(-1.602,1.138,1.342),Vector3(.18,.193,.18),JADE)
	_shape(self,_cylinder,Vector3(-1.602,1.235,1.342),Vector3(.155,.006,.155),INK)
	_ring(self,Vector3(-1.694,1.15,1.34),.123,GILT)
	_box(self,Vector3(.187,.53,1.861),Vector3(1.77,.407,.07),GILT)
	_box(self,Vector3(.187,.53,1.903),Vector3(1.712,.364,.033),INK)
	_type(self,Vector3(.187,.531,1.926),"MISS FINCH   /   BOOKSELLER",.101)
	_bookseller()
	_barnaby()

func tend(t: float, visitor: Vector3) -> void:
	var p := to_local(visitor)
	var close := p.length()<5. and absf(p.y)<2.
	if close and not _near:
		SoundManager.play_sfx("owl_hoot",1.08,-9.)
	_near = close
	_head.rotation.y = lerp_angle(_head.rotation.y,clampf(atan2(p.x-.21,p.z-.65),-.66,.66) if close else -.14,.065)
	_head.rotation.x = lerpf(_head.rotation.x,.055 if close else .34+.05*sin(t*1.9),.075)
	_head.rotation.z = .052*sin(t*1.55)
	_owl_head.rotation.z = .185*sin(t*1.54)+.113*sin(t*2.11)
	_owl_head.rotation.y = lerp_angle(_owl_head.rotation.y,clampf(atan2(p.x+.84,p.z-1.26),-.85,.85) if close else .51*cos(t*1.5),.09)
	_plume.rotation.z = -.81+.092*sin(4.*t)
	for i in 2:
		_wings[i].rotation.z = (i*2-1)*(.12+.33*pow(maxf(sin(1.42*t),0.),16.))
	for i in _eyes.size():
		var blink := fposmod(t+(1.26 if i>1 else 0.),3.85 if i>1 else 4.9)
		_eyes[i].scale.y = clampf(absf(blink-.15)*10.,.06,1.)
