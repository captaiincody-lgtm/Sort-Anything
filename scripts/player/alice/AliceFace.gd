class_name AliceFace
extends RefCounted
## Alice's facial rig, built at load time from the existing head geometry.
##
## New blend shapes (on top of the authored Blink & Smile):
##   WinkL / WinkR        – one eye closed (from Blink, masked per side)
##   SmileL / SmileR      – one-sided smirk (from Smile, masked per side)
##   Frown, Pout          – corners down / lower lip pushed out
##   MouthOpen, Grin      – jaw drop / lips parted over clenched teeth
##   Pucker               – duck-face / kissy lips
##   TongueOut            – tongue poked out over the lower lip
##   LookL/R/U/D          – irises rotate inside the eye whites (eye contact & glances)
## New surfaces (skinned to the head): mouth interior, upper & lower teeth, tongue, cheek blush.
##
## Behaviors write expression targets into `want` each frame; update() smooths them, runs natural
## blinking (incl. double blinks and blinks on fast head turns), micro-saccades and eye aiming.

const CHANNELS := ["smile", "smile_l", "smile_r", "frown", "pout", "open", "grin", "pucker", "tongue",
	"wink_l", "wink_r", "blink", "squint", "blush", "look_x", "look_y"]
const SHAPES := ["WinkL", "WinkR", "SmileL", "SmileR", "Frown", "Pout", "MouthOpen", "Grin", "Pucker",
	"TongueOut", "LookL", "LookR", "LookU", "LookD"]

const MOUTH_W := 0.0186
const MOUTH_Y0 := 1.6284
const EYE_YAW_RANGE := 0.30    # gaze angle that maps to a full LookL/LookR
const EYE_PITCH_RANGE := 0.22

var head: MeshInstance3D
var skeleton: Skeleton3D
var want: Dictionary = {}
var cur: Dictionary = {}
var _shape_idx: Dictionary = {}
var _blush_mat: StandardMaterial3D
var _ok := false

# blinking & eyes
var _blink_t := 2.0
var _blink_phase := -1.0
var _double_pending := false
var _turn_blink_cd := 0.0
var _saccade_t := 1.0
var _saccade := Vector2.ZERO
var _gaze := Vector2.ZERO
var eye_offset := Vector3(0.0, 0.041, 0.0734)


static func _mouth_y(x: float) -> float:
	return MOUTH_Y0 + 5.5 * x * x


static func _skin_z(x: float) -> float:
	# depth of the back face of the lips (they sit on the skin); mouth layers go just in front of it
	return 0.0723 - 14.5 * x * x


static func _env(x: float) -> float:
	return pow(clampf(1.0 - (x / MOUTH_W) * (x / MOUTH_W), 0.0, 1.0), 0.8)


static func _env_flat(x: float) -> float:
	var r := x / MOUTH_W
	return clampf(1.0 - r * r * r * r, 0.0, 1.0)


func build(mi: MeshInstance3D, sk: Skeleton3D, data: AliceHeadMesh) -> void:
	head = mi
	skeleton = sk
	for c in CHANNELS:
		want[c] = 0.0
		cur[c] = 0.0
	var upper := data.find_surface("Muted mulberry upper lip")
	var lower := data.find_surface("Rose lower lip")
	var seam := data.find_surface("Soft berry lip seam")
	if upper < 0 or lower < 0 or seam < 0 or data.shape_names.find("Blink") < 0:
		push_warning("AliceFace: unexpected head mesh, expressions disabled")
		return
	var lips := [upper, lower, seam]

	# ── per-side copies of Blink & Smile ──
	for s in data.surfaces.size():
		var base := data.verts(s)
		var bl := data.shape_verts(s, "Blink")
		var sm := data.shape_verts(s, "Smile")
		var wl := base.duplicate()
		var wr := base.duplicate()
		var sl := base.duplicate()
		var sr := base.duplicate()
		var any_b := false
		var any_s := false
		for i in base.size():
			var x := base[i].x
			if bl[i] != base[i]:
				any_b = true
				if x > 0.0:
					wl[i] = bl[i]
				else:
					wr[i] = bl[i]
			if sm[i] != base[i]:
				any_s = true
				var m := smoothstep(-0.004, 0.004, x)
				sl[i] = base[i].lerp(sm[i], m)
				sr[i] = base[i].lerp(sm[i], 1.0 - m)
		if any_b:
			data.set_shape_verts("WinkL", s, wl)
			data.set_shape_verts("WinkR", s, wr)
		if any_s:
			data.set_shape_verts("SmileL", s, sl)
			data.set_shape_verts("SmileR", s, sr)

	# ── lips ──
	for s in lips:
		var base := data.verts(s)
		var op := base.duplicate()
		var gr := base.duplicate()
		var pk := base.duplicate()
		var fr := base.duplicate()
		var po := base.duplicate()
		for i in base.size():
			var p := base[i]
			var e := _env(p.x)
			var ef := _env_flat(p.x)
			var is_low: bool = (s == lower)
			if s == seam:
				# the dark seam line rides up with the upper lip and tucks behind it (never stretches)
				op[i] = p + Vector3(0, 0.0011 * e, -0.0016 * e)
				gr[i] = Vector3(p.x * 1.06, p.y + 0.0017 * ef, p.z - 0.0016 * ef)
				po[i] = p + Vector3(0, -0.0003 * e, 0.0010 * e)
			elif is_low:
				op[i] = p + Vector3(0, -0.0086 * e, -0.0004 * e)
				gr[i] = Vector3(p.x * 1.06, p.y - 0.0043 * ef, p.z)
				po[i] = p + Vector3(0, -0.0007 * e, 0.0019 * e)
			else:
				op[i] = p + Vector3(0, 0.0011 * e, 0)
				gr[i] = Vector3(p.x * 1.06, p.y + 0.0017 * ef, p.z)
				po[i] = p + Vector3(0, 0, 0.0006 * e)
			var nx := p.x * 0.58
			var off := p.y - _mouth_y(p.x)
			pk[i] = Vector3(nx, _mouth_y(0.0) + off * 1.3 + 0.0003, p.z + 0.0046 * e + 0.0012)
			var r := p.x / MOUTH_W
			fr[i] = p + Vector3(0, -0.0028 * r * r, 0)
		data.set_shape_verts("MouthOpen", s, op)
		data.set_shape_verts("Grin", s, gr)
		data.set_shape_verts("Pucker", s, pk)
		data.set_shape_verts("Frown", s, fr)
		data.set_shape_verts("Pout", s, po)

	# ── eyes: rotate irises & glints about an eyeball pivot ──
	for s in data.surfaces.size():
		var nm := str(data.surfaces[s]["name"])
		if not (nm.begins_with("Iris") or nm.begins_with("Eye glints")):
			continue
		var base := data.verts(s)
		var shapes := {"LookL": Basis(Vector3.UP, 0.10), "LookR": Basis(Vector3.UP, -0.10),
			"LookU": Basis(Vector3.RIGHT, -0.05), "LookD": Basis(Vector3.RIGHT, 0.06)}
		for sh in shapes:
			var out := base.duplicate()
			var rb: Basis = shapes[sh]
			for i in base.size():
				var pivot := Vector3(0.045 * signf(base[i].x), 1.6999, 0.036)
				out[i] = pivot + rb * (base[i] - pivot)
			data.set_shape_verts(sh, s, out)

	# ── new surfaces: mouth interior, teeth, tongue, blush ──
	var head_bind := data.bind_index("Head")
	_add_mouth_surfaces(data, head_bind)
	_add_blush(data, head_bind)
	for sh in SHAPES:
		data.add_shape(sh)
	_ok = true


func _grid(nu: int, nv: int, fn: Callable) -> Dictionary:
	"""Builds a (nu x nv) quad grid. fn(u in [-1,1], v in [0,1]) -> Vector3."""
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in nv + 1:
		for i in nu + 1:
			var u := -1.0 + 2.0 * float(i) / float(nu)
			var vv := float(j) / float(nv)
			v.append(fn.call(u, vv))
			n.append(Vector3.BACK)
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			var b := a + 1
			var c := a + (nu + 1)
			var d := c + 1
			idx.append_array([a, b, c, b, d, c]) # clockwise = front-facing in Godot
	return {"v": v, "n": n, "i": idx}


func _mat(col: Color, rough: float = 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _add_surface_with_shapes(data: AliceHeadMesh, g: Dictionary, bind: int, mat: Material, name: String, shapes: Dictionary) -> void:
	var arr := AliceHeadMesh.make_skinned_arrays(g["v"], g["n"], g["i"], bind)
	var s := data.add_surface(arr, mat, name)
	for sh in shapes:
		var fn: Callable = shapes[sh]
		var base: PackedVector3Array = g["v"]
		var out := base.duplicate()
		for k in base.size():
			out[k] = fn.call(base[k])
		data.set_shape_verts(sh, s, out)


func _add_mouth_surfaces(data: AliceHeadMesh, bind: int) -> void:
	var W := MOUTH_W
	# Mouth interior: collapsed to the lip line when closed; opens downward with the jaw.
	var interior := _grid(14, 4, func(u: float, v: float) -> Vector3:
		var x := u * W * 0.97
		return Vector3(x, _mouth_y(x) + v * 0.00001, _skin_z(x) + 0.0001))
	var iv: PackedVector3Array = interior["v"]
	var open_fn := func(p: Vector3) -> Vector3:
		var e := _env(p.x)
		var v := clampf((p.y - _mouth_y(p.x)) / 0.00001, 0.0, 1.0)
		return Vector3(p.x, _mouth_y(p.x) + 0.0013 * e - v * 0.0098 * e, p.z)
	var grin_fn := func(p: Vector3) -> Vector3:
		var e := _env_flat(p.x)
		var v := clampf((p.y - _mouth_y(p.x)) / 0.00001, 0.0, 1.0)
		return Vector3(p.x * 1.06, _mouth_y(p.x) + 0.0018 * e - v * 0.0063 * e, p.z)
	var pk_fn := func(p: Vector3) -> Vector3:
		return Vector3(p.x * 0.58, p.y, p.z + 0.003)
	_add_surface_with_shapes(data, interior, bind, _mat(Color(0.20, 0.04, 0.09), 0.9), "AliceMouthInterior",
		{"MouthOpen": open_fn, "Grin": grin_fn, "Pucker": pk_fn})

	# Upper teeth: fixed to the skull, hidden behind the closed lips.
	var tw := W * 0.64
	var upper := _grid(10, 2, func(u: float, v: float) -> Vector3:
		var x := u * tw
		var round_off := 0.0009 * u * u * u * u
		return Vector3(x, _mouth_y(x) + 0.0006 - v * (0.0033 - round_off), _skin_z(x) + 0.0005))
	_add_surface_with_shapes(data, upper, bind, _mat(Color(0.97, 0.96, 0.93), 0.35), "AliceTeethUpper",
		{"Pucker": pk_fn, "Grin": func(p: Vector3) -> Vector3: return Vector3(p.x * 1.06, p.y, p.z)})

	# Lower teeth: ride the jaw.
	var lw := W * 0.58
	var lower := _grid(10, 2, func(u: float, v: float) -> Vector3:
		var x := u * lw
		return Vector3(x, _mouth_y(x) - 0.0031 - v * 0.0028, _skin_z(x) + 0.0005))
	_add_surface_with_shapes(data, lower, bind, _mat(Color(0.95, 0.94, 0.91), 0.35), "AliceTeethLower", {
		"MouthOpen": func(p: Vector3) -> Vector3: return p + Vector3(0, -0.0080 * _env(p.x), -0.0002),
		"Grin": func(p: Vector3) -> Vector3: return Vector3(p.x * 1.06, p.y + 0.0003, p.z),
		"Pucker": pk_fn})

	# Tongue: a soft rounded blob tucked behind the lower lip.
	var tc := Vector3(0.0, _mouth_y(0.0) - 0.0046, _skin_z(0.0) - 0.0066)
	var rad := Vector3(0.0080, 0.0023, 0.0070)
	var sv := PackedVector3Array()
	var sn := PackedVector3Array()
	var si := PackedInt32Array()
	var rings := 8
	var segs := 14
	for r in rings + 1:
		var th := PI * float(r) / float(rings)
		for s in segs + 1:
			var ph := TAU * float(s) / float(segs)
			var unit := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			sv.append(tc + unit * rad)
			sn.append(unit)
	for r in rings:
		for s in segs:
			var a := r * (segs + 1) + s
			var b := a + segs + 1
			si.append_array([a, b, a + 1, a + 1, b, b + 1])
	var tongue := {"v": sv, "n": sn, "i": si}
	_add_surface_with_shapes(data, tongue, bind, _mat(Color(0.86, 0.36, 0.45), 0.45), "AliceTongue", {
		"MouthOpen": func(p: Vector3) -> Vector3: return p + Vector3(0, -0.0040, 0.0036),
		"TongueOut": func(p: Vector3) -> Vector3:
			var front := clampf((p.z - tc.z) / rad.z, -1.0, 1.0)
			var tip := front * 0.5 + 0.5
			var reach := 0.0080 + 0.0042 * tip
			return Vector3(p.x * (1.0 + 0.12 * tip), p.y - 0.0016 - 0.0034 * tip * tip, p.z + reach),
	})


func _add_blush(data: AliceHeadMesh, bind: int) -> void:
	var skin_s := data.find_surface("Alice skin")
	if skin_s < 0:
		return
	var skin_v := data.verts(skin_s)
	var bv := PackedVector3Array()
	var bn := PackedVector3Array()
	var bc := PackedColorArray()
	var bi := PackedInt32Array()
	for side in [1.0, -1.0]:
		var c := Vector3(side * 0.047, 1.664, 0.0)
		var nu := 6
		var nv := 4
		var start := bv.size()
		for j in nv + 1:
			for i in nu + 1:
				var u := -1.0 + 2.0 * i / nu
				var v := -1.0 + 2.0 * j / nv
				var p := Vector3(c.x + u * 0.016, c.y + v * 0.0075, 0.0)
				# sit just on top of the cheek: average depth of the nearest skin vertices
				var best := -1.0
				for q in skin_v:
					if q.z > 0.0 and absf(q.x - p.x) < 0.005 and absf(q.y - p.y) < 0.005:
						best = maxf(best, q.z)
				p.z = (best if best > 0.0 else 0.06) + 0.0012
				bv.append(p)
				bn.append(Vector3.BACK)
				var r := clampf(1.0 - sqrt(u * u + v * v), 0.0, 1.0)
				bc.append(Color(1, 1, 1, r * r))
		for j in nv:
			for i in nu:
				var a := start + j * (nu + 1) + i
				bi.append_array([a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2])
	var arr := AliceHeadMesh.make_skinned_arrays(bv, bn, bi, bind)
	arr[Mesh.ARRAY_COLOR] = bc
	_blush_mat = StandardMaterial3D.new()
	_blush_mat.albedo_color = Color(0.98, 0.42, 0.55, 0.0)
	_blush_mat.vertex_color_use_as_albedo = true
	_blush_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blush_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blush_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_blush_mat.render_priority = 2
	data.add_surface(arr, _blush_mat, "AliceBlush")


func on_committed() -> void:
	"""Call after the head mesh has been rebuilt."""
	_shape_idx.clear()
	for sh in SHAPES + ["Blink", "Smile"]:
		_shape_idx[sh] = head.find_blend_shape_by_name(sh)


func is_ready() -> bool:
	return _ok


func reset_want() -> void:
	for c in CHANNELS:
		want[c] = 0.0


func _put(sh: String, v: float) -> void:
	var i: int = int(_shape_idx.get(sh, -1))
	if i >= 0:
		head.set_blend_shape_value(i, clampf(v, 0.0, 1.0))


func trigger_blink(double := false) -> void:
	if _blink_phase < 0.0:
		_blink_phase = 0.0
		_double_pending = double


func update(dt: float, ctx: Dictionary) -> void:
	if head == null:
		return
	var base_smile: float = ctx.get("smile", 0.0)
	# ── smooth channels ──
	for c in CHANNELS:
		var target: float = want[c]
		if c == "smile":
			target = maxf(target, base_smile) * (1.0 - float(want["frown"]) * 0.8)
		var rate := 16.0 if c in ["wink_l", "wink_r", "blink"] else 9.0
		if c in ["look_x", "look_y"]:
			rate = 20.0
		cur[c] = AliceRig.damp(float(cur[c]), target, rate, dt)

	# ── natural blinking ──
	_turn_blink_cd -= dt
	var yaw_rate: float = absf(float(ctx.get("yaw_rate", 0.0)))
	if yaw_rate > 2.6 and _turn_blink_cd <= 0.0:
		trigger_blink()
		_turn_blink_cd = 1.2
	_blink_t -= dt
	if _blink_phase < 0.0 and _blink_t <= 0.0:
		trigger_blink(randf() < 0.16)
	var auto_blink := 0.0
	if _blink_phase >= 0.0:
		_blink_phase += dt / 0.15
		auto_blink = sin(clampf(_blink_phase, 0.0, 1.0) * PI)
		if _blink_phase >= 1.0:
			_blink_phase = -1.0
			auto_blink = 0.0
			if _double_pending:
				_double_pending = false
				_blink_t = 0.09
			else:
				_blink_t = randf_range(2.0, 5.8)

	# ── eye gaze ──
	var gaze: Vector3 = ctx.get("gaze", Vector3.INF)
	var want_gaze := Vector2(float(cur["look_x"]), float(cur["look_y"]))
	_saccade_t -= dt
	if _saccade_t <= 0.0:
		_saccade_t = randf_range(0.5, 2.4)
		_saccade = Vector2(randf_range(-0.10, 0.10), randf_range(-0.06, 0.05)) if randf() < 0.75 else Vector2.ZERO
	if gaze != Vector3.INF and ctx.has("skel_xform"):
		var hb := int(ctx["head_bone"])
		var hx: Transform3D = (ctx["skel_xform"] as Transform3D) * skeleton.get_bone_global_pose(hb)
		var eye := hx * eye_offset
		var d := hx.basis.orthonormalized().inverse() * (gaze - eye)
		if d.length_squared() > 1e-6:
			var yaw := atan2(d.x, d.z)
			var pitch := atan2(d.y, Vector2(d.x, d.z).length())
			want_gaze = Vector2(yaw / EYE_YAW_RANGE, pitch / EYE_PITCH_RANGE) + _saccade * 0.15
	else:
		want_gaze += _saccade
	_gaze = _gaze.lerp(want_gaze.clamp(Vector2(-1, -1), Vector2(1, 1)), 1.0 - exp(-24.0 * dt))

	# ── write blend shapes ──
	var squint: float = cur["squint"]
	var look_down := clampf(-_gaze.y, 0.0, 1.0)
	var blink_both := maxf(auto_blink, float(cur["blink"])) + squint * 0.32 + look_down * 0.22
	var wl: float = cur["wink_l"]
	var wr: float = cur["wink_r"]
	_put("Blink", blink_both)
	_put("WinkL", wl * (1.0 - clampf(blink_both, 0.0, 1.0)))
	_put("WinkR", wr * (1.0 - clampf(blink_both, 0.0, 1.0)))
	var smile: float = cur["smile"]
	_put("Smile", smile)
	_put("SmileL", float(cur["smile_l"]))
	_put("SmileR", float(cur["smile_r"]))
	_put("Frown", float(cur["frown"]))
	_put("Pout", float(cur["pout"]))
	var pucker: float = cur["pucker"]
	var tongue: float = cur["tongue"]
	_put("Pucker", pucker)
	_put("MouthOpen", maxf(float(cur["open"]), tongue * 0.42) * (1.0 - pucker))
	_put("Grin", float(cur["grin"]) * (1.0 - pucker))
	_put("TongueOut", tongue)
	_put("LookL", maxf(_gaze.x, 0.0))
	_put("LookR", maxf(-_gaze.x, 0.0))
	_put("LookU", maxf(_gaze.y, 0.0))
	_put("LookD", look_down)
	if _blush_mat:
		_blush_mat.albedo_color.a = clampf(float(cur["blush"]), 0.0, 1.0) * 0.6
