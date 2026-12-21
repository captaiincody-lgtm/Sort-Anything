extends Node3D

# Each leaf pivots at the spine, trailing its cover on the upstroke.
var covers: Array[Node3D] = []
var leaves: Array[Node3D] = []
var ribbon: Node3D
var phase := 0.
var lap := 0.
var rate := 1.
var beat := 0.
var direction := 1.
var lane := 0.
var _unit := BoxMesh.new()

func _part(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _unit
	mi.material_override = mat
	mi.scale = size
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func build(index: int, cover: Material, trim: Material, paper: Material) -> void:
	phase = fposmod(index*3.81966,10.)
	lap = index*2.39996
	rate = .93+.14*sin(index*5.)
	direction = -1. if index%2 else 1.
	lane = .28*cos(index*3.)
	beat = index*4.45
	_part(self,Vector3.ZERO,Vector3(.056,.058,.36),cover)
	for d in [-1.,1.]:
		var board := Node3D.new()
		add_child(board)
		covers.append(board)
		_part(board,Vector3(d*.124,0,0),Vector3(.248,.027,.354),cover)
		_part(board,Vector3(d*.122,.039,0),Vector3(.223,.053,.328),paper)
		_part(board,Vector3(d*.19,-.016,0),Vector3(.01,.009,.32),trim)
		_part(board,Vector3(d*.109,-.017,0),Vector3(.064,.013,.064),trim).rotation.y = .785
		var leaf := Node3D.new()
		add_child(leaf)
		leaves.append(leaf)
		leaf.position.y = .061
		_part(leaf,Vector3(d*.119,0,0),Vector3(.225,.007,.324),paper)
		for j in range(3):
			_part(leaf,Vector3(d*.114,.005,-.08+j*.046),Vector3(.123,.006,.01),cover)
	ribbon = _part(self,Vector3(0,-.055,-.214),Vector3(.031,.012,.172),trim)

func fly(dt: float, calm: int, height: float, top: int) -> void:
	# A helical circuit up and down the open well. Slowing the crossing never
	# removes a landing from the circuit, even with the final chime upgrade.
	phase = fposmod(phase+dt*rate*.355,2.*top)
	lap += direction*dt*rate*(.65-.118*calm)
	beat += dt*rate*8.4
	var step := top-absf(phase-top)
	var level := floorf(step)+smoothstep(.16,.84,fposmod(step,1.))
	var altitude := level*height+2.30-calm*.19+.115*sin(beat)+.165*sin(lap*2.)
	position = Vector3((6.19+lane)*cos(lap),altitude,.85+(4.98+lane)*sin(lap))
	rotation.y = atan2(-direction*sin(lap),direction*cos(lap))
	rotation.z = direction*.18+.07*sin(lap*3.)
	rotation.x = -.1*cos(beat)
	for i in 2:
		var side := -1. if i==0 else 1.
		covers[i].rotation.z = side*(.23+.54*sin(beat))
		leaves[i].rotation.z = side*(.44+.48*sin(beat-.43))
	ribbon.rotation.x = -.43+.23*cos(beat-.45)
