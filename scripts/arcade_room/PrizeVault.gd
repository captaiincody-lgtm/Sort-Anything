class_name PrizeVault
extends Node3D

## The Arcade Prize Vault: a bank vault turned after-hours arcade back room.
## North: the PRIZE TOSS backboard with the toss rail, Sort-O-Tron and display cases down both walls.
## South: the prize mountain, the round vault door, claw machines (west), TIX-E's prize counter (east),
## arcade cabinets, a pinball table and a stack of glowing TVs.

const HALF_X := 8.0
const HALF_Z := 9.0
const CEIL := 6.0
const BOARD_Z := -8.55
const RAIL_Z := -1.2
const TOSS_ZONE := Rect2(-3.2, -1.15, 6.4, 2.3)
const PEDESTAL := Vector3(-3.75, 0.0, -0.55)
const SORTER := Vector3(-5.45, 0.0, -0.35)
const TICKETS := Vector3(3.75, 0.0, -0.75)
const CASE_Z := [-7.05, -4.85, -2.65]
const CLAW_Z := [2.4, 3.85, 5.3]
const COUNTER := Vector3(6.55, 0.0, 4.0)
const SPAWN := Vector3(0.0, 0.1, 7.4)

static var _finishes := {}

var station: TossStation
var displays: Array[PrizeDisplay] = []
var claws: Array[ClawMachine] = []
var tixe: TixeBot
var exit_door: StaticBody3D
var sorter_counter: Label3D
var hiscore: Label3D
var _screens: Array[ShaderMaterial] = []
var _bulbs: Array = []           # [MultiMesh, phase]
var _spin: Array[Node3D] = []
var _clock := 0.0
var _rotor: Node3D
var ticket_strip: MeshInstance3D
var _strip_t := 0.0
var shuffle_light: OmniLight3D
var fever_light: OmniLight3D


static func finish(id: int) -> ShaderMaterial:
	if not _finishes.has(id):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/arcade_finish.gdshader")
		m.set_shader_parameter("finish", id)
		_finishes[id] = m
	return _finishes[id]


func put(id: String, at: Vector3, yaw_deg := 0.0) -> Node3D:
	var p := ArcadePieces.piece(id)
	p.position = at
	p.rotation_degrees.y = yaw_deg
	add_child(p)
	return p


func solid(size: Vector3, at: Vector3, yaw_deg := 0.0, meta := "", value: Variant = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation_degrees.y = yaw_deg
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	if meta != "":
		body.collision_layer = 1 | 4
		body.set_meta(meta, value)
	add_child(body)
	return body


func _slab(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = at
	add_child(mi)
	return mi


func neon_sign(text: String, size: int, col: Color, at: Vector3, yaw_deg := 0.0) -> Label3D:
	var l := ArcadePieces.label(text, size, col, at, self, 20)
	l.rotation_degrees.y = yaw_deg
	return l


func build(mgr: PrizeManager) -> void:
	_architecture()
	_toss_lane(mgr)
	_display_cases()
	_tubes()
	_claw_zone()
	_counter()
	_decor()
	_lights()


# ── shell ──────────────────────────────────────────────────────────────

func _architecture() -> void:
	var w := HALF_X * 2.0
	var d := HALF_Z * 2.0
	var fl := solid(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, -0.1, 0))
	fl.set_meta("footstep_surface", "carpet")
	_slab(Vector3(w, 0.2, d), Vector3(0, -0.1, 0), finish(0))
	solid(Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, CEIL + 0.1, 0))
	_slab(Vector3(w, 0.2, d), Vector3(0, CEIL + 0.1, 0), finish(2))
	# north, east, west walls
	for spec in [[Vector3(w, CEIL, 0.3), Vector3(0, CEIL / 2, -HALF_Z - 0.15)],
			[Vector3(0.3, CEIL, d), Vector3(HALF_X + 0.15, CEIL / 2, 0)],
			[Vector3(0.3, CEIL, d), Vector3(-HALF_X - 0.15, CEIL / 2, 0)]]:
		solid(spec[0], spec[1])
		_slab(spec[0], spec[1], finish(1))
	# south wall: the vault opening (Blender piece) + colliders around the hole
	var vw := put("vault_wall", Vector3(0, 0, HALF_Z), 180.0)
	vw.name = "VaultWall"
	var hole_r := 1.45
	solid(Vector3(HALF_X - hole_r, CEIL, 0.3), Vector3(-(HALF_X + hole_r) / 2, CEIL / 2, HALF_Z + 0.15))
	solid(Vector3(HALF_X - hole_r, CEIL, 0.3), Vector3((HALF_X + hole_r) / 2, CEIL / 2, HALF_Z + 0.15))
	solid(Vector3(hole_r * 2, CEIL - 2.95, 0.3), Vector3(0, 2.95 + (CEIL - 2.95) / 2, HALF_Z + 0.15))
	# vault wall art above 5.2 m (the Blender wall is 5.2 tall)
	_slab(Vector3(w, CEIL - 5.2, 0.1), Vector3(0, 5.2 + (CEIL - 5.2) / 2, HALF_Z + 0.06), finish(1))
	# tunnel floor and sides, then the hallway door at its end
	solid(Vector3(3.0, 0.2, 1.5), Vector3(0, -0.1, HALF_Z + 0.75))
	_slab(Vector3(2.9, 0.02, 1.4), Vector3(0, 0.0, HALF_Z + 0.7), finish(3))
	for sx in [-1.0, 1.0]:
		solid(Vector3(0.3, 3.0, 1.4), Vector3(sx * 1.32, 1.5, HALF_Z + 0.7))
	exit_door = StaticBody3D.new()
	exit_door.collision_layer = 1 | 4
	exit_door.position = Vector3(0, 0, HALF_Z + 1.25)
	exit_door.rotation.y = PI
	exit_door.set_meta("hallway_exit", true)
	var dcol := CollisionShape3D.new()
	var dbox := BoxShape3D.new()
	dbox.size = Vector3(1.6, 2.6, 0.3)
	dcol.shape = dbox
	dcol.position = Vector3(0, 1.3, 0)
	exit_door.add_child(dcol)
	DoorDesign.mount(exit_door, "arcade_vault", "BACK TO THE HALLWAY", "", Color(1.0, 0.86, 0.22))
	add_child(exit_door)
	# the great round door, swung open against the wall
	var door := put("vault_door", Vector3(2.0, 0, HALF_Z - 0.25), 28.0)
	door.name = "VaultDoor"
	solid(Vector3(3.4, 3.2, 0.9), door.position + Vector3(1.45, 1.5, -0.75), 28.0)
	for side in [-1, 1]:
		put("orbit_wall", Vector3(side * HALF_X, 0, 0), -90.0 * side)
		put("orbit_relief", Vector3(side * HALF_X, 0, 0), -90.0 * side)
	put("orbit_roof", Vector3.ZERO)
	put("orbit_exit", Vector3(0, 0, HALF_Z), 180)
	# Carry the skyline over the south wall without filling in the vault opening.
	for side in [-1, 1]:
		_slab(Vector3(6.10, 5.22, 0.012), Vector3(side * 4.95, 2.61, HALF_Z - 0.017), finish(1))
	_slab(Vector3(3.80, 1.92, 0.012), Vector3(0, 4.26, HALF_Z - 0.017), finish(1))
	var wheel := ArcadePieces.piece("orbit_wheel")
	door.add_child(wheel)
	wheel.position = Vector3(2.12, 1.5, -0.636)
	wheel.rotation.y = PI


# ── the Prize Toss ─────────────────────────────────────────────────────

func _toss_lane(mgr: PrizeManager) -> void:
	put("orbit_stage", Vector3(0, 0, BOARD_Z))
	solid(Vector3(10.4, 5.0, 0.8), Vector3(0, 2.5, BOARD_Z - 0.05))
	neon_sign("Match the tag to the hoop!", 56, Color("ffe8ae"), Vector3(0, 0.57, BOARD_Z + 0.87)).pixel_size = 0.004
	# chasing bulbs around the board
	_bulb_frame(Rect2(-4.35, 0.85, 8.7, 4.0), BOARD_Z + 0.1, 0.22)
	# the lane
	var lane := _slab(Vector3(8.6, 0.01, BOARD_Z * -1.0 + RAIL_Z - 0.6), Vector3(0, 0.006, (BOARD_Z + 0.6 + RAIL_Z) / 2), finish(3))
	lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# toss rail and the glowing line
	put("toss_rail", Vector3(0, 0, RAIL_Z))
	put("orbit_line", Vector3(0, 0, RAIL_Z))
	solid(Vector3(6.1, 0.6, 0.12), Vector3(0, 0.3, RAIL_Z))
	var line := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(6.2, 0.012, 0.08)
	line.mesh = lb
	line.material_override = TossStation.neon(Color("ff6fb1"), 3.0)
	line.position = Vector3(0, 0.008, RAIL_Z + 0.12)
	add_child(line)
	var tl := neon_sign("TOSS LINE", 70, Color("ff6fb1"), Vector3(0, 0.02, RAIL_Z + 0.6))
	tl.rotation_degrees.x = -90
	tl.pixel_size = 0.005
	# Sort-O-Tron, pedestal, ticket machine
	put("sorter", SORTER, 90.0).add_child(ArcadePieces.piece("orbit_sorter"))
	solid(Vector3(1.0, 2.0, 1.4), SORTER + Vector3(0, 1.0, 0), 0.0, "sorter")
	var s1 := neon_sign("SORT-O-TRON 9000", 46, Color("8ff0c8"), SORTER + Vector3(0.412, 1.367, 0), 90.0)
	s1.pixel_size = 0.00215
	sorter_counter = neon_sign("0", 40, Color("ffe45c"), SORTER + Vector3(0.412, 1.13, 0), 90.0)
	sorter_counter.pixel_size = 0.0026
	_rotor = put("orbit_rotor", SORTER + Vector3(0.504, 0.5, 0.22), 90.0)
	ArcadePieces.pane(Vector2(0.442, 0.442), SORTER + Vector3(0.55, 0.5, 0.22), 90.0, self)
	put("pedestal", PEDESTAL)
	solid(Vector3(0.75, 1.1, 0.75), PEDESTAL + Vector3(0, 0.55, 0), 0.0, "pedestal")
	put("ticket_machine", TICKETS, -20.0).add_child(ArcadePieces.piece("orbit_pay"))
	solid(Vector3(0.45, 1.2, 0.4), TICKETS + Vector3(0, 0.6, 0), -20.0, "ticket_machine")
	ticket_strip = MeshInstance3D.new()
	var tq := QuadMesh.new()
	tq.size = Vector2(0.09, 1.0)
	tq.center_offset = Vector3(0, -0.5, 0)
	ticket_strip.mesh = tq
	var tmat := ShaderMaterial.new()
	tmat.shader = preload("res://assets/shaders/arcade_tickets.gdshader")
	ticket_strip.material_override = tmat
	var mach := Node3D.new()
	mach.position = TICKETS
	mach.rotation_degrees.y = -20.0
	add_child(mach)
	ticket_strip.position = Vector3(0, 0.62, 0.213)
	ticket_strip.scale = Vector3(1, 0.001, 1)
	mach.add_child(ticket_strip)
	# glass tube from the Sort-O-Tron outlet over to the pedestal cradle
	var c := Curve3D.new()
	var out := SORTER + Vector3(0, 1.1, 0.85)
	c.add_point(out, Vector3.ZERO, Vector3(0, 0.6, 0.2))
	c.add_point(PEDESTAL + Vector3(0, 1.45, 0), Vector3(-0.6, 0.4, 0), Vector3.ZERO)
	c.add_point(PEDESTAL + Vector3(0, 1.08, 0))
	_tube_mesh(c, 0.09)
	# the hoops
	station = TossStation.new()
	station.name = "PrizeToss"
	station.board_z = BOARD_Z + 0.05
	station.trough = Vector3(0, 0.75, BOARD_Z + 0.4)
	station.mgr = mgr
	add_child(station)
	station.build()


func _bulb_frame(r: Rect2, z: float, spacing: float) -> void:
	var pts: Array[Vector3] = []
	var nx := int(r.size.x / spacing)
	var ny := int(r.size.y / spacing)
	for i in nx:
		pts.append(Vector3(r.position.x + i * spacing, r.position.y, z))
		pts.append(Vector3(r.position.x + i * spacing, r.end.y, z))
	for j in ny:
		pts.append(Vector3(r.position.x, r.position.y + j * spacing, z))
		pts.append(Vector3(r.end.x, r.position.y + j * spacing, z))
	_bulbs_at(pts)


func _bulbs_at(pts: Array[Vector3]) -> void:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 0.045
	sm.height = 0.09
	sm.radial_segments = 8
	sm.rings = 4
	mm.mesh = sm
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
		mm.set_instance_color(i, Color("ffe9a0"))
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(1, 1, 1)
	mat.emission_energy_multiplier = 0.0
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_bulbs.append([mm, pts])


func _tube_mesh(curve: Curve3D, radius: float, col := Color(0.7, 0.95, 1.0, 0.22)) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := curve.get_baked_points()
	var seg := 10
	var rings: Array = []
	for i in pts.size():
		var p := pts[i]
		var fwd := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var up := Vector3.UP if absf(fwd.y) < 0.95 else Vector3.RIGHT
		var right := fwd.cross(up).normalized()
		up = right.cross(fwd).normalized()
		var ring := []
		for k in seg:
			var a := k * TAU / seg
			ring.append(p + (right * cos(a) + up * sin(a)) * radius)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in seg:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % seg]
			var c2: Vector3 = rings[i + 1][(k + 1) % seg]
			var d: Vector3 = rings[i + 1][k]
			for v in [a, b, c2, a, c2, d]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ArcadePieces.glass(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# chrome collars every couple of metres
	var L := curve.get_baked_length()
	var n := int(L / 1.6)
	for k in range(1, n):
		var p := curve.sample_baked(k * L / n)
		var collar := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radius * 0.95
		tm.outer_radius = radius * 1.25
		tm.rings = 16
		tm.ring_segments = 6
		collar.mesh = tm
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color("c9d0dd")
		cm.metallic = 0.8
		cm.roughness = 0.3
		collar.material_override = cm
		var fwd := (curve.sample_baked(minf(k * L / n + 0.05, L)) - p).normalized()
		collar.position = p
		if fwd.length() > 0.5:
			collar.basis = Basis(Quaternion(Vector3.UP, fwd))
		add_child(collar)
	return mi


# ── display cases & pneumatic tubes ────────────────────────────────────

func _display_cases() -> void:
	for c in 6:
		var west := c < 3
		var disp := PrizeDisplay.new()
		disp.name = "Case_%s" % PrizeCatalog.CATEGORIES[c]["id"]
		var z: float = CASE_Z[c % 3]
		disp.position = Vector3((-HALF_X + 0.32) if west else (HALF_X - 0.32), 0, z)
		disp.rotation_degrees.y = 90.0 if west else -90.0
		add_child(disp)
		disp.build(c)
		displays.append(disp)
		solid(Vector3(1.95, 2.9, 0.65), disp.position + Vector3(0, 1.45, 0), disp.rotation_degrees.y, "display_case", c)


func _tubes() -> void:
	var manifold := Vector3(0, 5.85, BOARD_Z - 0.04)
	var hub := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.5
	hub.mesh = sm
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color("c9d0dd")
	hm.metallic = 0.85
	hm.roughness = 0.25
	hub.material_override = hm
	hub.position = manifold
	add_child(hub)
	var curves: Array = []
	for c in 6:
		var disp: PrizeDisplay = displays[c]
		var inlet := disp.inlet_world()
		var west := c < 3
		var cv := Curve3D.new()
		# rise out of the hoop's side of the board, run along the ceiling, drop into the case
		var start := Vector3([-2.7, 0.0, 2.7][c % 3] * 0.6, 5.43, BOARD_Z - 0.15)
		cv.add_point(start, Vector3.ZERO, Vector3(0, 0.45, 0))
		cv.add_point(manifold + Vector3((-0.25 if west else 0.25) * (c % 3 + 1), -0.05, 0.3), Vector3(0, 0, -0.4), Vector3((-1.0 if west else 1.0), 0, 0.6))
		cv.add_point(Vector3(inlet.x * 0.55, 5.7, inlet.z * 0.7 + BOARD_Z * 0.3), Vector3((1.0 if west else -1.0), 0, -0.5), Vector3((-1.0 if west else 1.0), 0, 0.5))
		cv.add_point(inlet + Vector3(0, 1.2, 0), Vector3(0, 0.6, 0), Vector3(0, -0.6, 0))
		cv.add_point(inlet)
		curves.append(cv)
		var col := PrizeCatalog.cat_color(c)
		_tube_mesh(cv, 0.12, Color(col.r * 0.5 + 0.5, col.g * 0.5 + 0.5, col.b * 0.5 + 0.5, 0.22))
	station.tube_curves = curves


# ── claws, counter, decor ──────────────────────────────────────────────

func _claw_zone() -> void:
	var left := (GameState.prize_room_state.get("claw", [33, 33, 33]) as Array)
	for k in 3:
		var cm := ClawMachine.new()
		cm.name = "Claw_%d" % k
		cm.position = Vector3(-HALF_X + 0.75, 0, CLAW_Z[k])
		cm.rotation_degrees.y = 90.0
		add_child(cm)
		var n := int(left[k]) if k < left.size() else PrizeCatalog.PER_JACKPOT
		cm.build(PrizeCatalog.REGULAR + k, k, clampi(n, 0, PrizeCatalog.PER_JACKPOT))
		claws.append(cm)
		solid(Vector3(1.15, 2.6, 1.1), cm.position + Vector3(0, 1.3, 0), 90.0, "claw", k)
	put("orbit_cranes", Vector3(-HALF_X + 0.09, 0, CLAW_Z[1]), 90.0)


func _counter() -> void:
	put("prize_wall", Vector3(HALF_X - 0.2, 0, COUNTER.z), -90.0)
	put("prize_counter", COUNTER, -90.0)
	solid(Vector3(0.8, 1.4, 3.5), COUNTER + Vector3(0, 0.7, 0), 0.0, "prize_counter")
	ArcadePieces.pane(Vector2(3.3, 0.42), COUNTER + Vector3(-0.37, 1.12, 0), 90.0, self)
	ArcadePieces.pane(Vector2(3.3, 0.72), COUNTER + Vector3(0, 1.345, 0), 0.0, self).rotation_degrees = Vector3(-90, 90, 0)
	put("orbit_booth", Vector3(HALF_X - 0.2, 0, COUNTER.z), -90.0)
	_slab(Vector3(0.69, 0.84, 0.95), COUNTER + Vector3(0.79, 0.42, -0.4), finish(2))
	# real prizes on the wall shelves and in the glass case
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	for shelf in 4:
		var y: float = [0.51, 1.11, 1.71, 2.31][shelf]
		for k in 12:
			var t := r.randi_range(0, PrizeCatalog.REGULAR - 1)
			if shelf >= 2 and k in [3, 4, 5]: continue  # Leave the space behind TIX-E clear.
			var extents := PrizeCatalog.mesh_for(t).get_aabb().size * PrizeCatalog.scale_of(t)
			var p := PrizeCatalog.make_node(t, minf(1.25, 0.26 / maxf(extents.x, extents.z)))
			p.position = Vector3(HALF_X - 0.39, y, COUNTER.z - 1.6 + k * 0.29)
			p.rotation_degrees.y = -90.0 + r.randf_range(-20, 20)
			add_child(p)
	for k in 9:
		var t := r.randi_range(0, PrizeCatalog.REGULAR - 1)
		var p := PrizeCatalog.make_node(t, 1.0)
		p.position = COUNTER + Vector3(r.randf_range(-0.2, 0.15), 0.94, -1.4 + k * 0.33)
		p.rotation_degrees.y = -90.0 + r.randf_range(-30, 30)
		add_child(p)
	# TIX-E stands on the raised platform behind the case.
	tixe = TixeBot.new()
	tixe.position = COUNTER + Vector3(0.75, 0.84, -0.4)
	tixe.rotation_degrees.y = -90.0
	tixe.scale = Vector3.ONE * 1.3
	add_child(tixe)
	tixe.build()
	for z in [COUNTER.z - 2.3, COUNTER.z + 2.3]:
		put("stanchion", Vector3(COUNTER.x - 1.1, 0, z))
	var rope := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.02
	cm.height = 4.6
	rope.mesh = cm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("d8203f")
	rope.material_override = rmat
	rope.rotation.x = PI * 0.5
	rope.position = Vector3(COUNTER.x - 1.1, 0.86, COUNTER.z)
	add_child(rope)


func _decor() -> void:
	# arcade cabinets along the south wall, facing into the room
	var spots := [[Vector3(-6.9, 0, 8.45), 180.0, 0], [Vector3(-6.05, 0, 8.45), 180.0, 1], [Vector3(-4.2, 0, 8.45), 180.0, 2],
		[Vector3(-5.12, 0, 8.45), 180.0, 3], [Vector3(-3.29, 0, 8.45), 180.0, 0], [Vector3(-HALF_X + 0.5, 0, 7.2), 90.0, 3]]
	for i in spots.size():
		var sp: Array = spots[i]
		var cabinet := put("arcade_cabinet_%d" % sp[2], sp[0], sp[1])
		cabinet.add_child(ArcadePieces.piece("orbit_cab%d" % sp[2]))
		solid(Vector3(0.76, 1.9, 0.82), sp[0] + Vector3(0, 0.95, 0), sp[1], "arcade_cabinet", i)
		_screen(cabinet, Vector3(0, 1.21, 0.302), Vector2(0.61, 0.377), 4 if i == 2 else sp[2], i, 17.0)
	hiscore = Label3D.new()
	hiscore.font = CuteUI.get_display_font()
	hiscore.font_size = 30
	hiscore.pixel_size = 0.00132
	hiscore.modulate = Color("9be84a")
	hiscore.outline_size = 0
	var hs_cab: Vector3 = spots[2][0]
	hiscore.position = hs_cab + Vector3(0, 1.215, -0.312)
	hiscore.rotation_degrees = Vector3(17, 180, 0)
	add_child(hiscore)
	put("pinball", Vector3(-6.4, 0, 0.9), 70.0).add_child(ArcadePieces.piece("orbit_pin"))
	solid(Vector3(0.75, 1.7, 1.45), Vector3(-6.4, 0.85, 0.9), 70.0, "pinball")
	var tvs := put("crt_bank", Vector3(HALF_X - 0.6, 0, 7.9), -135.0)
	var faces := [Vector3(-0.42, 0.3, 0.26), Vector3(0.32, 0.28, 0.28), Vector3(-0.1, 0.8, 0.26),
		Vector3(0.5, 0.74, 0.24), Vector3(0.2, 1.24, 0.26)]
	var sizes := [Vector2(0.46, 0.36), Vector2(0.42, 0.331), Vector2(0.5, 0.37), Vector2(0.341, 0.284), Vector2(0.393, 0.3)]
	for k in faces.size():
		_screen(tvs, faces[k], sizes[k], k % 4, 6 + k)
	solid(Vector3(1.4, 1.5, 0.8), Vector3(HALF_X - 0.6, 0.75, 7.9), -135.0)
	for spec in [[Vector3(-4.6, 0, 6.6), 20.0], [Vector3(5.0, 0, 0.6), 160.0]]:
		put("prize_bin", spec[0], spec[1])
		solid(Vector3(1.0, 0.95, 0.95), spec[0] + Vector3(0, 0.45, 0), spec[1])


func _screen(holder: Node3D, at: Vector3, size: Vector2, game: int, i: int, tilt := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/arcade_screen.gdshader")
	mat.set_shader_parameter("game", game)
	mat.set_shader_parameter("seed", float(i) * 1.7)
	mi.material_override = mat
	mi.position = at
	mi.rotation_degrees.x = tilt
	holder.add_child(mi)
	_screens.append(mat)


func _lights() -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-62, 25, 0)
	key.light_color = Color(0.85, 0.8, 1.0)
	key.light_energy = 0.23
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 26.0
	add_child(key)
	for spec in [[Vector3(-4.5, 4.6, -5.5), Color("ff5fa2"), 2.0, 8.0], [Vector3(4.5, 4.6, -5.5), Color("3fd8ff"), 2.0, 8.0],
			[Vector3(0, 4.8, -2.0), Color("a7b5ff"), 1.3, 9.0], [Vector3(-4.0, 4.6, 4.0), Color("b07cff"), 1.6, 8.0],
			[Vector3(4.0, 4.6, 4.0), Color("ff528c"), 1.5, 8.0], [Vector3(0, 4.6, 6.5), Color("94dafe"), 1.32, 8.0],
			[Vector3(0, 2.4, 3.6), Color("ffd0f0"), 0.69, 6.0]]:
		var l := OmniLight3D.new()
		l.position = spec[0]
		l.light_color = spec[1]
		l.light_energy = spec[2]
		l.omni_range = spec[3]
		add_child(l)
	for x in [-3.0, 3.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, 5.6, -3.0)
		spot.light_color = Color("fff4e0")
		spot.light_energy = 1.28
		spot.spot_range = 9.0
		spot.spot_angle = 28.0
		spot.shadow_enabled = false
		add_child(spot)
		spot.look_at(Vector3(x * 0.6, 2.6, BOARD_Z))
	shuffle_light = OmniLight3D.new()
	shuffle_light.position = Vector3(0, 3.0, BOARD_Z + 1.5)
	shuffle_light.light_color = Color("ff2a3a")
	shuffle_light.light_energy = 0.0
	shuffle_light.omni_range = 9.0
	add_child(shuffle_light)
	fever_light = OmniLight3D.new()
	fever_light.position = Vector3(0, 4.0, -4.0)
	fever_light.light_energy = 0.0
	fever_light.omni_range = 12.0
	add_child(fever_light)
	_spin.append(put("orbit_saturn", Vector3(0, CEIL - 1.19, 3.4)))


# ── animation ──────────────────────────────────────────────────────────

func spit_tickets(n: int) -> void:
	_strip_t = clampf(_strip_t + 0.25 + n * 0.02, 0.0, 1.6)


func animate(delta: float, fever: bool, shuffle_warn: bool) -> void:
	_clock += delta
	for b in _bulbs:
		var mm: MultiMesh = b[0]
		for i in mm.instance_count:
			var on := fposmod(floorf(i * 0.5) - _clock * (14.0 if fever else 6.0), 6.0) < 3.0
			var col := Color("ffe9a0")
			if fever:
				col = Color.from_hsv(fposmod(float(i) * 0.05 + _clock * 0.6, 1.0), 0.7, 1.0)
			if shuffle_warn:
				col = Color("ff2a3a") if fmod(_clock, 0.25) < 0.12 else Color("3a0a10")
				on = true
			mm.set_instance_color(i, col * (2.4 if on else 0.35))
	for s in _spin:
		s.rotation.y += delta * 0.6
	for mat in _screens:
		mat.set_shader_parameter("clock", _clock)
	_rotor.rotate_object_local(Vector3.BACK, delta * (2.1 if station.mgr.hopper_total > 0 else 0.37))
	_strip_t = maxf(0.0, _strip_t - delta * 0.35)
	if ticket_strip:
		ticket_strip.scale.y = maxf(0.001, minf(_strip_t, 0.58))
	shuffle_light.light_energy = (3.0 if fmod(_clock, 0.25) < 0.12 else 0.0) if shuffle_warn else 0.0
	fever_light.light_energy = 1.6 if fever else 0.0
	if fever:
		fever_light.light_color = Color.from_hsv(fposmod(_clock * 0.4, 1.0), 0.6, 1.0)
