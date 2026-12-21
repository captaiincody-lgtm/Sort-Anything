extends Node3D

## Shared dimensions for landings, the moving carriage and the catalogue.
const RISE := 4.15
const LEVELS := ["Hearth Hall", "Fern Gallery", "Star Loft", "Clock Gallery", "Rain Archive", "Dawn Roost"]
const COLORS := ["b84739","26997c","7360cb","af682a","266193","a43f67"]
const FRONT := -8.25
const TOP := RISE * 5. + 5.7

var car := StaticBody3D.new()
var gates: Array[StaticBody3D] = []
var selectors: Array[Label3D] = []
var lamps: Array[MeshInstance3D] = []
var _batches := {}
var _unit := BoxMesh.new()
var _wood := _surface("70432d")
var _dark := _surface("38202a")
var _rail := _surface("512932")
var _brass := _surface("d39848",0.56)
var _gold := _surface("efb761",0.35,0.2)
var _glow := _surface("ffce78",0.1,1.9)
var _ink := _surface("202333")
var _planks := _timber("865138")
var _floor_body := StaticBody3D.new()

func _surface(hex: String, metal := 0.0, light := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = metal
	m.roughness = 0.7 - 0.5 * metal
	m.emission_enabled = light > 0.0
	m.emission = Color(hex)
	m.emission_energy_multiplier = light
	return m

func _timber(hex: String, wall := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/bookshop_room/MoonTimber.gdshader")
	m.set_shader_parameter("dye", Color(hex))
	m.set_shader_parameter("wall",wall)
	return m

# Batch the many small pieces of joinery by material.
func _box(p: Vector3, size: Vector3, mat: Material, angle := 0.0) -> void:
	if not _batches.has(mat):
		_batches[mat] = []
	_batches[mat].append(Transform3D(Basis(Vector3.FORWARD,angle) * Basis.from_scale(size),p))

func _solid(p: Vector3, size: Vector3, body := _floor_body) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = p
	body.add_child(col)

func _part(parent: Node3D, p: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit
	mi.material_override = mat
	mi.position = p
	mi.scale = size
	parent.add_child(mi)
	return mi

func _sign(parent: Node3D, p: Vector3, title: String, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font = preload("res://assets/fonts/VarelaRound-Regular.ttf")
	label.font_size = 52
	label.pixel_size = height / 52.
	label.outline_size = 5
	label.outline_modulate = Color("241423")
	label.modulate = Color("ffda94")
	label.no_depth_test = false
	label.position = p
	parent.add_child(label)
	return label

func _light(parent: Node3D, p: Vector3, tint: Color, energy: float, radius: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = radius
	parent.add_child(l)

func _deck(x: float, z: float, width: float, depth: float, y: float) -> void:
	var pos := Vector3(x,y-0.13,z)
	var size := Vector3(width,0.26,depth)
	_solid(pos,size)
	_box(pos,size,_planks)

func _rail_run(p: Vector3, along: Vector3, length: float, velvet: Material) -> void:
	var mid := p+along*length*0.5
	_solid(mid+Vector3.UP*0.72,along*length+Vector3(0.11,1.44,0.11))
	for trim in [[-0.26,0.38,0.22,_dark],[-0.34,0.052,0.245,_brass],[-0.13,0.14,0.25,velvet],[0.08,0.15,0.17,_rail],[1.02,0.11,0.19,_wood],[1.09,0.04,0.21,_gold]]:
		_box(mid+Vector3.UP*float(trim[0]),along*length + Vector3(trim[2],trim[1],trim[2]),trim[3])
	var n := ceili(length/1.8)*6
	for j in range(n+1):
		var v := p+along*length*float(j)/n
		var post := j%6==0
		var w := 0.14 if post else 0.036
		_box(v+Vector3.UP*0.55,Vector3(w,1.0,w),_rail if post else _brass)
		_box(v+Vector3.UP*0.56,Vector3(w*1.55,0.14,w*1.55),_gold)
		if post:
			_box(v+Vector3.UP*1.146,Vector3(0.19,0.09,0.19),_brass)

func _roundel(p: Vector3, radius: float, tint: Color, yaw := 0.0) -> void:
	var frame := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius*0.95
	ring.outer_radius = radius*1.07
	ring.material = _brass
	frame.mesh = ring
	frame.position = p
	frame.rotation = Vector3(PI/2,yaw,0)
	add_child(frame)
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius * 2.0
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/bookshop_room/MothGlass.gdshader")
	m.set_shader_parameter("gem",tint)
	m.set_shader_parameter("floor_id",floori(p.y/RISE) if absf(p.x)<.1 or floori(p.y/RISE)==4 else 0)
	q.material = m
	glass.mesh = q
	glass.position = p
	glass.rotation.y = yaw
	add_child(glass)

func _gallery(i: int) -> void:
	var y := RISE*i
	var height := TOP-y if i==LEVELS.size()-1 else RISE
	var fabric := _surface(["782826","145747","463672","834027","244e74","803050"][i])
	var wall := _timber(["623039","17453e","303058","593325","193751","532441"][i],true)
	var tint := Color(["ffaf62","7bffcd","a496ff","ffb352","80cafa","ffa9cc"][i])
	for side in [-1.0,1.0]:
		var x: float = side*12.96
		var h := y+height*0.5
		_box(Vector3(x,h,0),Vector3(0.22,height,24),wall)
		_box(Vector3(0,h,11.96*side),Vector3(25.8,height,0.22),wall)
		for band in [[0.5,1.,_rail],[1.03,0.055,_brass],[height-0.22,0.35,_dark],[height-0.43,0.05,_brass]]:
			_box(Vector3(x-side*0.14,y+float(band[0]),0),Vector3(.15,band[1],23.8),band[2])
			_box(Vector3(0,y+float(band[0]),side*11.81),Vector3(25.7,band[1],.15),band[2])
		if i>0:
			_deck(side*9.95,0,5.9,23.7,y)
			_deck(side*4.625,-10.05,4.75,3.6,y)
			_rail_run(Vector3(side*7,y,-4.85),Vector3.BACK,11.4,fabric)
			# Weave the borders into the runner. Separate coplanar strips fought for depth.
			var runner := ShaderMaterial.new()
			runner.shader = preload("res://scripts/bookshop_room/BookRunner.gdshader")
			runner.set_shader_parameter("cloth",fabric.albedo_color)
			_box(Vector3(side*9.38,y+.006,0),Vector3(2.08,.012,17.6),runner)
		for z in [-4.95,0.8,6.65]:
			var base := Vector3(7.1*side,y,z)
			_box(base+Vector3.UP*height/2,Vector3(0.31,height,0.31),_wood)
			_solid(base+Vector3.UP*height/2,Vector3(0.31,height,0.31))
			for tier in [[0.19,0.38,0.53,_dark],[0.42,0.08,0.49,_brass],[height-0.65,0.06,0.43,_brass],[height-0.39,0.43,0.51,_dark],[height-0.13,0.14,0.73,_wood]]:
				_box(base+Vector3.UP*float(tier[0]),Vector3(tier[2],tier[1],tier[2]),tier[3])
			for d in [-1.,1.]:
				_box(base+Vector3(d*0.59,height-0.67,0),Vector3(.18,1.54,.24),_rail,d*0.81)
			_box(base+Vector3(-0.19*side,2.25,0),Vector3(.18,.49,.21),_glow)
			for dy in [-0.27,0.27]:
				_box(base+Vector3(-0.19*side,2.25+dy,0),Vector3(.24,.08,.28),_brass)
		_roundel(Vector3(side*6.6,y+height*0.50,-11.68),minf(1.62,height*0.36),tint)
		_roundel(Vector3(side*12.63,y+height*0.5,-0.6),1.37,tint,-side*PI/2)
		_light(self,Vector3(side*9.55,y+2.64,-2.3),tint,1.4,8.)
		_light(self,Vector3(side*9.55,y+2.68,4.8),Color("ffce86"),1.7,7.8)
		_light(self,Vector3(side*5.2,y+2.4,-9.2),tint,1.2,7.)
		for z in [-9.8,-6.9,-3.2,2.1,5.95,9.8]:
			_box(Vector3(side*12.67,h,z),Vector3(0.28,height,0.24),_wood)
			_box(Vector3(side*12.52,h,z),Vector3(0.025,height,0.053),_brass)
	if i>0:
		_deck(0,-6.55,14,3.4,y)
		_deck(0,9.2,14,5.3,y)
		_rail_run(Vector3(-7,y,-4.85),Vector3.RIGHT,14.,fabric)
		_rail_run(Vector3(-7,y,6.55),Vector3.RIGHT,14.,fabric)
		_roundel(Vector3(0,y+height*0.52,11.65),height*0.38,tint,PI)
		_light(self,Vector3(0,y+2.5,9),tint,1.9,10.)
		for side in [-1.,1.]:
			# Tall reading alcoves bookend the rear gallery.
			_archives(y,side)
			_roundel(Vector3(side*3.42,y+2.22,11.66),1.16,tint,PI)
			_light(self,Vector3(side*6,y+2.45,9.5),Color("ffbc78"),1.3,8.)
	_landing(i, fabric)
	_details(i)

func _landing(i: int, fabric: Material) -> void:
	var p := Vector3(0,RISE*i,FRONT)
	var gate := StaticBody3D.new()
	gate.position = p
	add_child(gate)
	gates.append(gate)
	_solid(Vector3(0,1.53,0),Vector3(3.86,3.06,0.1),gate)
	for j in range(-8,9):
		_part(gate,Vector3(j*.22,1.51,0),Vector3(.034,3.,.045),_brass)
	for h in [.08,1.,1.13,2.94]:
		_part(gate,Vector3(0,h,0),Vector3(3.88,.072,.085),_rail)
	_part(gate,Vector3(0,1.55,0),Vector3(1.78,.41,.12),_ink)
	_sign(gate,Vector3(0,1.55,.067),"[ E ]   CALL  LIFT",.16)
	for side in [-1.,1.]:
		var post := p+Vector3(side*2.08,0,0)
		_box(post+Vector3.UP*2.05,Vector3(.38,4.1,.46),_rail)
		_box(post+Vector3(0,2.05,.25),Vector3(.068,4.,.05),_brass)
		_box(post+Vector3(0,1.63,.33),Vector3(.28,.55,.15),_glow)
		for h in [0.18,1.28,1.96,3.04,3.82]:
			_box(post+Vector3.UP*h,Vector3(.5,.13,.54),_brass)
	_box(p+Vector3.UP*3.49,Vector3(4.23,.87,.34),_dark)
	_box(p+Vector3(0,3.48,.185),Vector3(3.88,.64,.05),fabric)
	for h in [3.12,3.85]:
		_box(p+Vector3(0,h,.21),Vector3(4.34,.055,.096),_gold)
	_sign(self,p+Vector3(0,3.48,.23),"%02d    /    %s" % [i+1, LEVELS[i].to_upper()],.29)
	lamps.append(_part(self,p+Vector3(0,3.04,.23),Vector3(.87,.065,.085),_glow))
	_light(self,p+Vector3(0,2.65,1.42),Color("ffd68a"),2.0,6.)

func _lift() -> void:
	car.position.z = -10.05
	add_child(car)
	_part(car,Vector3(0,-.11,0),Vector3(4.42,.22,3.6),_planks)
	_solid(Vector3(0,-.11,0),Vector3(4.42,.22,3.6),car)
	_part(car,Vector3(0,.005,0),Vector3(3.93,.008,3.36),_brass)
	_part(car,Vector3(0,.011,0),Vector3(3.83,.008,3.25),_rail)
	_part(car,Vector3(0,3.12,0),Vector3(4.39,.16,3.55),_wood)
	_part(car,Vector3(0,3.,0),Vector3(2.45,.07,1.26),_glow)
	_light(car,Vector3(0,2.55,0),Color("ffda98"),1.8,5.)
	for side in [-1.,1.]:
		# The shaft walls remain sealed even if the car is on another floor.
		var shaft := Vector3(2.16*side,TOP/2,-10.05)
		_solid(shaft,Vector3(.2,TOP,3.78))
		_box(shaft,Vector3(.2,TOP,3.65),_dark)
		_solid(Vector3(2.075*side,TOP/2,FRONT),Vector3(.39,TOP,.46))
		for z in [-1.49,0.,1.49]:
			_part(car,Vector3(1.98*side,1.51,z),Vector3(.13,3.04,.1),_gold)
		for h in [.16,1.01,2.8]:
			_part(car,Vector3(1.96*side,h,0),Vector3(.1,.08,3.21),_brass)
	_part(car,Vector3(0,1.54,-1.68),Vector3(4.,3.13,.13),_rail)
	_part(car,Vector3(0,1.62,-1.59),Vector3(3.13,2.46,.1),_brass)
	_part(car,Vector3(0,1.62,-1.52),Vector3(3.04,2.38,.06),_ink)
	_sign(car,Vector3(0,2.585,-1.48),"M O O N    &    M O T H",.18)
	_sign(car,Vector3(0,.673,-1.48),"SCROLL TO SELECT     /     E TO RIDE",.098)
	for i in LEVELS.size():
		var y := .91+i*.278
		_part(car,Vector3(0,y,-1.46),Vector3(2.63,.249,.046),_surface(COLORS[i]))
		selectors.append(_sign(car,Vector3(0,y,-1.425),"",.163))

func select(level: int, dest: int) -> void:
	for i in LEVELS.size():
		selectors[i].text = "%s   %02d    %s   %s" % [">" if i==dest else " ",i+1,LEVELS[i],"<" if i==dest else " "]
		selectors[i].modulate = Color.WHITE if i==dest else Color("d8bb91")
		lamps[i].material_override = _glow if level==i else _brass

func set_open(level: int, amount: float) -> void:
	var gate := gates[level]
	gate.visible = amount<1.
	gate.collision_layer = 0 if amount>=1. else 1
	gate.scale.y = maxf(.01,1.-amount)
	gate.position.y = level*RISE + 3.0*amount

func build() -> void:
	add_child(_floor_body)
	_deck(0,0,25.8,23.7,0.)
	_solid(Vector3(0,TOP+.1,0),Vector3(26,.2,24))
	_box(Vector3(0,TOP+.1,0),Vector3(26,.2,24),_timber("472a2b"))
	for side in [-1.,1.]:
		_solid(Vector3(12.96*side,TOP/2,0),Vector3(.22,TOP,24))
		_solid(Vector3(0,TOP/2,11.96*side),Vector3(26,TOP,.22))
	for z in [-9.,-4.95,.8,6.65,10.]:
		_box(Vector3(0,TOP-.18,z),Vector3(25.8,.36,.32),_wood)
		_box(Vector3(0,TOP-.38,z),Vector3(25.8,.045,.17),_brass)
	for i in LEVELS.size():
		_gallery(i)
	_lift()
	_hearth()
	for mat in _batches:
		var inst := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _unit
		mm.instance_count = _batches[mat].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,_batches[mat][j])
		inst.multimesh = mm
		inst.material_override = mat
		add_child(inst)
	_batches.clear()


func _archives(y: float, side: float) -> void:
	# Locked reference stacks on the far wall, separate from Alice's open cases.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(390.0+y*100+side)
	var leather := [_rail,_ink,_wood,_surface("64323b"),_surface("304943"),_surface("584564")]
	for j in [0,1]:
		var p := Vector3(side*(6.9+j*3.52),y,11.34)
		_solid(p+Vector3.UP*1.71,Vector3(3.45,3.42,.69))
		_box(p+Vector3(0,1.72,0.19),Vector3(3.45,3.43,.28),_ink)
		for d in [-1.,1.]:
			_box(p+Vector3(1.68*d,1.72,0),Vector3(.15,3.45,.6),_wood)
			_box(p+Vector3(1.68*d,1.72,-.31),Vector3(.05,3.35,.05),_gold)
		for row in 7:
			var base := p+Vector3(0,.22+row*.51,0)
			_box(base,Vector3(3.34,.082,.55),_rail)
			if row==6:
				continue
			for k in 30:
				var h := rng.randf_range(.25,.43)
				var book := base+Vector3((k-14.5)*.105,.041+h*.5,-.058)
				_box(book,Vector3(.101,h,.244),leather[rng.randi()%leather.size()])
				_box(book+Vector3(0,h*.28,-.123),Vector3(.083,.021,.01),_brass)
		for x in range(-4,5):
			_box(p+Vector3(x*.37,1.75,-.27),Vector3(.024,3.16,.025),_brass)
		for h in [.13,1.69,3.37]:
			_box(p+Vector3(0,h,-.21),Vector3(3.54,.17,.32),_dark)
			_box(p+Vector3(0,h,-.38),Vector3(3.57,.037,.035),_gold)
		_box(p+Vector3(0,1.69,-.42),Vector3(.18,.25,.08),_brass)


func _hearth() -> void:
	var base := Vector3(-7.65,0,10.61)
	_box(base+Vector3.UP*1.06,Vector3(2.32,2.12,.13),_ink)
	for side in [-1.,1.]:
		for i in 9:
			_box(base+Vector3(side*1.34,.123+i*.247,0),Vector3(.53,.231,.39),_rail if i%2 else _wood)
		_box(base+Vector3(side*1.35,2.22,0),Vector3(.72,.18,.51),_brass)
		var seat := base+Vector3(side*2.35,0,-1.11)
		var wine := _surface("783148")
		_box(seat+Vector3.UP*.55,Vector3(.92,.19,.89),wine)
		for d in [-1.,1.]:
			_box(seat+Vector3(d*.51,.6,0),Vector3(.17,.33,.97),wine)
	for i in 14:
		var angle := (i+.5)*PI/14.
		_box(base+Vector3(1.15*cos(angle),1.13+sin(angle),-.09),Vector3(.38,.22,.4),_wood,-angle)
	_box(base+Vector3(0,2.38,-.07),Vector3(3.59,.18,.48),_dark)
	_box(base+Vector3(0,2.45,-.09),Vector3(3.7,.062,.55),_gold)
	_box(base+Vector3(0,.081,-.18),Vector3(3.47,.16,.89),_dark)
	for i in range(-4,5):
		_box(base+Vector3(i*.18,.29,-.44),Vector3(.036,.53,.042),_ink)
		_box(base+Vector3(i*.18,.57,-.44),Vector3(.079,.063,.067),_brass)
	_box(base+Vector3(0,.41,-.44),Vector3(1.73,.056,.08),_ink)
	for i in range(-2,3):
		_box(base+Vector3(i*.26,.54,-.16),Vector3(.245,.72+cos(i)*.35,.19),_glow,sin(i*4)*.47)
	_box(base+Vector3(0,.27,-.26),Vector3(1.52,.17,.31),_rail,.085)


const NOTES := [
	"The fire likes mysteries.\nKeep the endings out of reach.",
	"Water the ferns on Tuesdays.\nThe one on the left lies.",
	"Found, one small planet.\nPlease describe the rings.",
	"Clock runs eleven minutes fast.\nBarnaby likes to close early.",
	"Umbrellas go in the stand.\nClouds go back outside.",
	"Quiet, please.\nThe night shift is asleep."
]

func _details(i: int) -> void:
	var y := i*RISE
	var note := Node3D.new()
	add_child(note)
	note.position = Vector3(-3.28,y+1.49,-8.78)
	note.rotation.z = -.056
	_part(note,Vector3(0,-.09,-.061),Vector3(.96,1.76,.12),_rail)
	_part(note,Vector3(0,.025,.012),Vector3(.87,.622,.055),_brass)
	_part(note,Vector3(0,.025,.054),Vector3(.81,.57,.035),_surface("ebcf92"))
	var memo := _sign(note,Vector3(0,.02,.077),NOTES[i],.071)
	memo.font = preload("res://assets/fonts/dad_handwriting.ttf")
	memo.modulate = Color("462230")
	memo.outline_size = 0
	for line in NOTES[i].split("\n"):
		var length := memo.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,memo.font_size).x
		memo.pixel_size = minf(memo.pixel_size,.746/length)
	_part(note,Vector3(0,.27,.087),Vector3(.055,.055,.022),_surface("b92c2d"))
	_solid(Vector3(-3.28,y+.943,-8.84),Vector3(.96,1.89,.19))
	if i==0:
		return
	var green := _surface("456844")
	var mint := _surface("7ca251")
	for side in [-1.,1.]:
		var base := Vector3(side*2.72,y,10.995)
		var pos := base+Vector3(0,1.67,0)
		match i:
			1:
				# A pair of leafy brass pots.
				_box(base+Vector3.UP*.327,Vector3(.71,.65,.62),_rail)
				_box(base+Vector3.UP*.617,Vector3(.77,.084,.69),_brass)
				_solid(base+Vector3.UP*.34,Vector3(.77,.68,.69))
				for j in 7:
					var tilt := (j-3)*.36
					var stem := Vector3(sin(tilt),cos(tilt),0)
					var offset := base+Vector3(0,.623,.034*j-.105)
					var h := 1.31-.124*absf(j-3)
					_box(offset+stem*h*.5,Vector3(.024,h,.027),green,tilt)
					for k in 7:
						var d := -1. if k%2==0 else 1.
						var leaf := offset+stem*h*(.28+k*.104)+Vector3(.081*d,.056,0.)
						_box(leaf,Vector3(.082,.239,.053),green if k%3 else mint,tilt+d*.91)
			2:
				for j in 3:
					var drop := 1.37+.62*cos(j*2.+side)
					var anchor := Vector3(side*(1.65+j*1.42),y+RISE-.27,9.57)
					_box(anchor-Vector3.UP*drop*.5,Vector3(.014,drop,.014),_brass)
					var ball := MeshInstance3D.new()
					var mesh := SphereMesh.new()
					mesh.radius = .19+.065*j
					mesh.height = mesh.radius*2.
					mesh.material = [_gold,_surface("8f76cb"),_surface("64b8b9")][j]
					ball.mesh = mesh
					ball.position = anchor-Vector3.UP*drop
					add_child(ball)
					var orbit := MeshInstance3D.new()
					var hoop := TorusMesh.new()
					hoop.inner_radius = mesh.radius*1.46
					hoop.outer_radius = hoop.inner_radius+.038
					hoop.material = _gold
					orbit.mesh = hoop
					orbit.position = ball.position
					orbit.rotation = Vector3(.24,0.,.42*side)
					add_child(orbit)
			3:
				# Brass weights either side of the astronomical dial.
				for k in 3:
					var span := 1.93+.42*sin(k*3.42+side)
					var top := Vector3(side*(2.13+.39*k),y+RISE-.26,11.31)
					_box(top-Vector3.UP*span*.5,Vector3(.023,span,.023),_brass)
					_box(top-Vector3.UP*span,Vector3(.13,.61,.15),_gold)
			4:
				# Forgotten umbrellas beside the rain glass.
				_box(base+Vector3.UP*.291,Vector3(.55,.58,.55),_wood)
				_box(base+Vector3.UP*.57,Vector3(.59,.069,.59),_brass)
				_solid(base+Vector3.UP*.3,Vector3(.59,.6,.59))
				for k in 3:
					var at := base+Vector3(.16*(k-1),.6,.08*k)
					var slope := (k-1)*.22
					var shaft := Vector3(sin(slope),cos(slope),0)
					_box(at+shaft*.39,Vector3(.04,.82,.04),_brass,slope)
					_box(at+shaft*.251,Vector3(.135,.64,.145),[_rail,green,_ink][k],slope)
					_box(at+shaft*.78+Vector3(.048,0,0),Vector3(.131,.06,.062),_wood)
			5:
				# Little numbered roosts with a sleeping owl peeking out.
				for k in 3:
					var nest := pos+Vector3((k-1)*.91,k%2*.74,0)
					_box(nest+Vector3(0,0,.443),Vector3(.17,.38,.856),_rail)
					_box(nest+Vector3(0,-.391,-.351),Vector3(.106,.1,.073),_brass)
					_box(nest,Vector3(.78,.78,.68),_wood)
					_box(nest+Vector3(0,0,-.36),Vector3(.6,.59,.055),_ink)
					for d in [-1.,1.]:
						_box(nest+Vector3(d*.216,.453,0),Vector3(.61,.092,.86),_rail,d*.601)
						_box(nest+Vector3(d*.091,-.02,-.402),Vector3(.134,.026,.023),_gold,d*.24)
					_box(nest+Vector3(0,-.361,-.41),Vector3(.93,.083,.4),_brass)
					var label := _sign(self,nest+Vector3(0,-.225,-.401),"0%d"%(k+(1 if side>0. else 4)),.088)
					label.rotation.y = PI
