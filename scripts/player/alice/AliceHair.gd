class_name AliceHair
extends RefCounted
## Spring physics for Alice's long hair and skirt.
##
## At load time eight hair chains are grown around her head (left & right front locks, sides, back),
## each following the actual hair surface. The long hair below her ears is re-skinned from the single
## rigid "Hair" bone onto those chains. Every frame each chain is a verlet rope pinned to the head:
## inertia, gravity, a gentle pull back toward its styled shape, and collision with her head, neck,
## shoulders and back. Skirt.L / Skirt.R get a lighter pendulum that also gets nudged by the thighs.

const ROOT_Y := 1.60
const NODE_YS := [1.60, 1.46, 1.32, 1.18, 1.04]
const CHAIN_AZ := [-152.0, -112.0, -66.0, -22.0, 22.0, 66.0, 112.0, 152.0]   # 0 = straight back, + = her left
const HEAD_CENTER_Z := -0.03
const AZ_WINDOW := 24.0

var sk: Skeleton3D
var head_bone := -1
var chains: Array = []      # each: {bones: [idx], nodes_rest: [Vector3 skel], rel: [Vector3 head-local], az, p: [], pp: [], len: []}
var colliders: Array = []   # {bone, off (bone-local), r}
var skirt: Array = []       # {bone, len, tip, tip_prev, thigh}
var _ok := false
var _first := true
var _last_head := Vector3.ZERO
var stiffness_mult := 1.0
var underwater := 0.0       # 0..1: hair turns buoyant, floats and drifts instead of hanging
var _float_t := 0.0


func _az(p: Vector3) -> float:
	return rad_to_deg(atan2(p.x, -(p.z - HEAD_CENTER_Z)))


func build(_head_mi: MeshInstance3D, skeleton: Skeleton3D, _model: Node3D, data: AliceHeadMesh) -> void:
	sk = skeleton
	head_bone = sk.find_bone("Head")
	var hair_surfs: Array[int] = []
	for s in data.surfaces.size():
		var nm := str(data.surfaces[s]["name"])
		if nm.begins_with("Nightshade") or nm.begins_with("Dark hair"):
			hair_surfs.append(s)
	if head_bone < 0 or hair_surfs.is_empty():
		push_warning("AliceHair: no hair surfaces found")
		return

	# ── 1. grow chains along the real hair surface (one pass over the hair vertices) ──
	var nc := CHAIN_AZ.size()
	var nh := NODE_YS.size()
	var sums: Array = []
	var cnts: Array = []
	for i in nc * nh:
		sums.append(Vector3.ZERO)
		cnts.append(0)
	var win := deg_to_rad(AZ_WINDOW)
	for s in hair_surfs:
		for p in data.verts(s):
			for h in nh:
				if absf(p.y - float(NODE_YS[h])) >= 0.035:
					continue
				var a := deg_to_rad(_az(p))
				for c in nc:
					if absf(angle_difference(a, deg_to_rad(float(CHAIN_AZ[c])))) < win:
						sums[c * nh + h] += p
						cnts[c * nh + h] += 1
	for c in nc:
		var nodes: Array = []
		for h in nh:
			if int(cnts[c * nh + h]) < 6:
				break
			nodes.append((sums[c * nh + h] as Vector3) / float(cnts[c * nh + h]))
		if nodes.size() < 2:
			continue
		chains.append({"az": float(CHAIN_AZ[c]), "nodes_rest": nodes, "bones": []})

	# ── 2. add bones + skin binds ──
	data.skin = data.skin.duplicate()
	var head_rest := sk.get_bone_global_rest(head_bone)
	var head_bind_i := data.bind_index("Head")
	var head_bind := data.skin.get_bind_pose(head_bind_i)
	var ci := 0
	for ch in chains:
		var nodes: Array = ch["nodes_rest"]
		var parent := head_bone
		var parent_rest := head_rest
		for k in nodes.size() - 1:
			var a: Vector3 = nodes[k]
			var b: Vector3 = nodes[k + 1]
			var y := (b - a).normalized()
			var x := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK
			var z := x.cross(y).normalized()
			x = y.cross(z).normalized()
			var g := Transform3D(Basis(x, y, z), a)
			var bname := "HairC%d_%d" % [ci, k]
			var bi := sk.get_bone_count()
			sk.add_bone(bname)
			sk.set_bone_parent(bi, parent)
			sk.set_bone_rest(bi, parent_rest.affine_inverse() * g)
			sk.reset_bone_pose(bi)
			data.skin.add_named_bind(bname, g.affine_inverse() * head_rest * head_bind)
			(ch["bones"] as Array).append({"bone": bi, "bind": data.skin.get_bind_count() - 1, "len": a.distance_to(b)})
			parent = bi
			parent_rest = g
		# head-local rest offsets of every node (for the pin & the shape spring)
		var rel: Array = []
		for p in nodes:
			rel.append(head_rest.affine_inverse() * (p as Vector3))
		ch["rel"] = rel
		ci += 1

	# ── 3. re-skin long hair onto the chains ──
	for s in hair_surfs:
		_reskin_surface(data, s)

	# ── 4. colliders (bone-local offsets), shrunk so no rest node starts inside one ──
	var spec := [["Head", Vector3(0, 0.07, -0.005), 0.112], ["Neck", Vector3(0, 0.03, -0.01), 0.07],
		["Chest", Vector3(0, 0.03, -0.025), 0.125], ["Spine", Vector3(0, 0.05, -0.02), 0.115],
		["UpperArm.L", Vector3(0, -0.03, 0), 0.058], ["UpperArm.R", Vector3(0, -0.03, 0), 0.058],
		["Clavicle.L", Vector3(0, 0.05, 0), 0.05], ["Clavicle.R", Vector3(0, 0.05, 0), 0.05]]
	for sp in spec:
		var bi := sk.find_bone(sp[0])
		if bi < 0:
			continue
		var rest := sk.get_bone_global_rest(bi)
		var c: Vector3 = rest * (sp[1] as Vector3)
		var r: float = sp[2]
		for ch in chains:
			var nodes: Array = ch["nodes_rest"]
			for k in range(1, nodes.size()):
				r = minf(r, c.distance_to(nodes[k]) - 0.012)
		if r > 0.02:
			colliders.append({"bone": bi, "off": rest.affine_inverse() * c, "r": r})

	# ── 5. skirt pendulums ──
	for side in ["L", "R"]:
		var sb := sk.find_bone("Skirt." + side)
		var th := sk.find_bone("Thigh." + side)
		if sb >= 0 and th >= 0:
			skirt.append({"bone": sb, "thigh": th, "len": 0.30, "tip": Vector3.ZERO, "pp": Vector3.ZERO})
	_ok = not chains.is_empty()


func _reskin_surface(data: AliceHeadMesh, s: int) -> void:
	var arr: Array = data.surfaces[s]["arrays"]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / maxi(1, v.size())
	if per != 4:
		return
	# chains sorted by azimuth for bracketing
	var order: Array = range(chains.size())
	order.sort_custom(func(a, b): return float(chains[a]["az"]) < float(chains[b]["az"]))
	for i in v.size():
		var p := v[i]
		if p.y > ROOT_Y + 0.06:
			continue
		var blend := smoothstep(ROOT_Y + 0.06, ROOT_Y - 0.08, p.y)
		if blend <= 0.0:
			continue
		var az := _az(p)
		# bracketing chains
		var ca := -1
		var cb := -1
		var t := 0.0
		for k in order.size():
			var c1: int = order[k]
			var c2: int = order[(k + 1) % order.size()]
			var a1: float = chains[c1]["az"]
			var a2: float = chains[c2]["az"]
			var span := fposmod(a2 - a1, 360.0)
			var into := fposmod(az - a1, 360.0)
			if into <= span:
				ca = c1
				cb = c2
				t = into / maxf(span, 0.001)
				break
		if ca < 0:
			continue
		var acc := {}
		for pair in [[ca, 1.0 - t], [cb, t]]:
			var cw: float = pair[1]
			if cw <= 0.001:
				continue
			var ch: Dictionary = chains[pair[0]]
			var nodes: Array = ch["nodes_rest"]
			var bl: Array = ch["bones"]
			# continuous position along the chain in bone units (0 = top of first bone)
			var sval := 0.0
			for k in nodes.size() - 1:
				var ya: float = (nodes[k] as Vector3).y
				var yb: float = (nodes[k + 1] as Vector3).y
				if p.y <= ya and (p.y >= yb or k == nodes.size() - 2):
					sval = k + clampf((ya - p.y) / maxf(ya - yb, 0.001), 0.0, 1.0)
					break
				if p.y > ya and k == 0:
					sval = 0.0
					break
			var nb := bl.size()
			var sv := clampf(sval - 0.5, 0.0, float(nb - 1))
			var k0 := int(floor(sv))
			var k1 := mini(k0 + 1, nb - 1)
			var f := sv - k0
			var b0: int = bl[k0]["bind"]
			var b1: int = bl[k1]["bind"]
			acc[b0] = float(acc.get(b0, 0.0)) + cw * (1.0 - f) * blend
			acc[b1] = float(acc.get(b1, 0.0)) + cw * f * blend
		# keep some of the original (head) skinning near the roots
		for k in per:
			var ob := bones[i * per + k]
			var ow := weights[i * per + k]
			if ow > 0.0:
				acc[ob] = float(acc.get(ob, 0.0)) + ow * (1.0 - blend)
		var items: Array = []
		for key in acc:
			items.append([key, acc[key]])
		items.sort_custom(func(a, b): return a[1] > b[1])
		var total := 0.0
		for k in mini(4, items.size()):
			total += float(items[k][1])
		for k in 4:
			if k < items.size() and total > 0.0:
				bones[i * per + k] = int(items[k][0])
				weights[i * per + k] = float(items[k][1]) / total
			else:
				bones[i * per + k] = 0
				weights[i * per + k] = 0.0
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights


func set_outfit(_id: String) -> void:
	# Hats are rigid on the head; hair keeps simulating underneath.
	pass


func is_ready() -> bool:
	return _ok


func reset() -> void:
	_first = true


func update(dt: float, skel_xf: Transform3D, ctrl: Node3D) -> void:
	if not _ok:
		return
	dt = clampf(dt, 0.001, 0.05)
	var head_xf := skel_xf * sk.get_bone_global_pose(head_bone)
	if _first or head_xf.origin.distance_to(_last_head) > 0.6:
		_snap_to_rest(head_xf)
		_first = false
	_last_head = head_xf.origin
	var floor_y := ctrl.global_position.y + 0.02 if ctrl else -1000.0
	var uw := clampf(underwater, 0.0, 1.0)
	_float_t += dt
	var grav := Vector3(0, lerpf(-9.8 * 0.85, 0.35, uw), 0) * dt * dt
	var damping := pow(lerpf(0.86, 0.83, uw), dt * 60.0)

	# world-space colliders for this frame
	var cols: Array = []
	for c in colliders:
		var bx := skel_xf * sk.get_bone_global_pose(int(c["bone"]))
		cols.append([bx * (c["off"] as Vector3), float(c["r"])])

	for ch in chains:
		var rel: Array = ch["rel"]
		var p: Array = ch["p"]
		var pp: Array = ch["pp"]
		var bl: Array = ch["bones"]
		var n := rel.size()
		p[0] = head_xf * (rel[0] as Vector3)
		pp[0] = p[0]
		var hb := head_xf.basis.orthonormalized()
		for k in range(1, n):
			var cur: Vector3 = p[k]
			var vel: Vector3 = (cur - (pp[k] as Vector3)) * damping
			pp[k] = cur
			# Shape target: roots keep their styled direction (relative to the head); further down,
			# each segment hangs more and more under gravity, so tilting her head lets the hair fall.
			var u := float(k - 1) / maxf(1.0, n - 2)
			var style_dir := (hb * ((rel[k] as Vector3) - (rel[k - 1] as Vector3))).normalized()
			var hang := lerpf(0.25, 0.8, u) * (1.0 - uw)
			var seg_dir := style_dir.lerp(Vector3.DOWN, hang).normalized()
			if uw > 0.0:
				# slow underwater sway, stronger toward the tips
				var az := float(ch["az"])
				var sway := Vector3(sin(_float_t * 1.1 + az * 0.05 + k * 0.7), sin(_float_t * 0.8 + az * 0.03 + k) * 0.6, cos(_float_t * 0.9 + k * 0.5))
				seg_dir = (seg_dir + sway * 0.35 * u * uw).normalized()
			var target: Vector3 = (p[k - 1] as Vector3) + seg_dir * float(bl[k - 1]["len"])
			var stiff := lerpf(0.24, 0.09, u) * stiffness_mult
			var s_eff := 1.0 - pow(1.0 - stiff, dt * 60.0)
			cur += vel + grav
			cur = cur.lerp(target, s_eff)
			p[k] = cur
		# length constraints (top-down) + collisions
		for it in 2:
			for k in range(1, n):
				var a: Vector3 = p[k - 1]
				var b: Vector3 = p[k]
				var L: float = bl[k - 1]["len"]
				var d := b - a
				var dl := d.length()
				if dl > 0.0001:
					b = a + d * (L / dl)
				for c in cols:
					var cc: Vector3 = c[0]
					var r: float = c[1]
					var off := b - cc
					var ol := off.length()
					if ol < r and ol > 0.0001:
						b = cc + off * (r / ol)
				if b.y < floor_y and uw < 0.5:
					b.y = floor_y
				p[k] = b

	# write bones: aim each hair bone at its next node
	var inv := skel_xf.affine_inverse()
	for ch in chains:
		var p: Array = ch["p"]
		var bl: Array = ch["bones"]
		var parent_g := sk.get_bone_global_pose(head_bone)
		for k in bl.size():
			var bi: int = bl[k]["bone"]
			var rest_local := sk.get_bone_rest(bi)
			var g := parent_g * rest_local
			var a := inv * (p[k] as Vector3)
			var b := inv * (p[k + 1] as Vector3)
			var cur_dir := g.basis.y.normalized()
			var want := (b - a).normalized()
			var q := Quaternion(cur_dir, want) if cur_dir.dot(want) < 0.99999 else Quaternion.IDENTITY
			var new_b := (Basis(q) * g.basis).orthonormalized()
			sk.set_bone_pose_rotation(bi, (parent_g.basis.orthonormalized().inverse() * new_b).get_rotation_quaternion())
			parent_g = Transform3D(new_b, g.origin)

	_update_skirt(dt, skel_xf, inv, damping)


func _snap_to_rest(head_xf: Transform3D) -> void:
	for ch in chains:
		var rel: Array = ch["rel"]
		var p: Array = []
		var pp: Array = []
		for r in rel:
			var w := head_xf * (r as Vector3)
			p.append(w)
			pp.append(w)
		ch["p"] = p
		ch["pp"] = pp
	for s in skirt:
		s["tip"] = Vector3.INF


func _update_skirt(dt: float, skel_xf: Transform3D, inv: Transform3D, damping: float) -> void:
	for s in skirt:
		var bi: int = s["bone"]
		var g := sk.get_bone_global_pose(bi)
		var root := skel_xf * g.origin
		var pose_tip := skel_xf * (g * Vector3(0, float(s["len"]), 0))
		# thighs push the skirt forward when they swing
		var th := sk.get_bone_global_pose(int(s["thigh"]))
		var knee := skel_xf * (th * Vector3(0, 0.3, 0))
		var hip := skel_xf * th.origin
		var thigh_dir := (knee - hip).normalized()
		var pose_dir := (pose_tip - root).normalized()
		var fwd := (skel_xf.basis * Vector3.BACK).normalized()
		var push := maxf(0.0, thigh_dir.dot(fwd) - pose_dir.dot(fwd))
		var target := root + (pose_dir + fwd * push * 0.9).normalized() * float(s["len"])
		var tip: Vector3 = s["tip"]
		if tip == Vector3.INF:
			tip = target
			s["pp"] = target
		var vel := (tip - (s["pp"] as Vector3)) * damping
		s["pp"] = tip
		tip += vel + Vector3(0, -9.8, 0) * 0.3 * dt * dt
		tip = tip.lerp(target, 1.0 - pow(1.0 - 0.22, dt * 60.0))
		tip = root + (tip - root).normalized() * float(s["len"])
		s["tip"] = tip
		var cur_dir := g.basis.y.normalized()
		var want := (inv * tip - g.origin).normalized()
		var q := Quaternion(cur_dir, want) if cur_dir.dot(want) < 0.99999 else Quaternion.IDENTITY
		var p := sk.get_bone_parent(bi)
		var pb := sk.get_bone_global_pose(p).basis.orthonormalized()
		sk.set_bone_pose_rotation(bi, (pb.inverse() * (Basis(q) * g.basis).orthonormalized()).get_rotation_quaternion())
