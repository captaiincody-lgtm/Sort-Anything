class_name AliceRig
extends RefCounted
## Small animation toolkit for Alice's skeleton.
##
## Conventions (skeleton space, rest pose): Alice faces +Z, her LEFT side is +X, up is +Y.
## All "anatomical" rotations here are expressed in that frame so motions read naturally:
##   +X rotation  : spine/head bend forward, thigh/arm swing BACK, foot toes DOWN
##   +Y rotation  : twist/turn toward her left
##   +Z rotation  : lean/tilt toward her right; LEFT arm/leg moves outward (abduction)
##
## Every bone gets a cached global REST transform, so a rotation can be expressed relative to the
## *current* orientation of a "frame" bone (e.g. swing an arm relative to the chest as it twists).

var sk: Skeleton3D
var idx: Dictionary = {}          # bone name -> index
var rest_global: Array = []       # bone index -> Transform3D (skeleton space)
var bone_count: int = 0

# Leg / arm segment lengths measured from the rest pose
var thigh_len := 0.44
var shin_len := 0.48
var upper_arm_len := 0.25
var forearm_len := 0.28
var ankle_rest_height := 0.162


func _init(skeleton: Skeleton3D) -> void:
	sk = skeleton
	refresh_rest_cache()


func refresh_rest_cache() -> void:
	bone_count = sk.get_bone_count()
	idx.clear()
	rest_global.clear()
	for i in bone_count:
		idx[sk.get_bone_name(i)] = i
		rest_global.append(sk.get_bone_global_rest(i))
	if has("Thigh.L"):
		thigh_len = rpos("Shin.L").distance_to(rpos("Thigh.L"))
		shin_len = rpos("Foot.L").distance_to(rpos("Shin.L"))
		ankle_rest_height = rpos("Foot.L").y
	if has("UpperArm.L"):
		upper_arm_len = rpos("Forearm.L").distance_to(rpos("UpperArm.L"))
		forearm_len = rpos("Hand.L").distance_to(rpos("Forearm.L"))


func has(bname: String) -> bool:
	return idx.has(bname)


func b(bname: String) -> int:
	return int(idx.get(bname, -1))


func rpos(bname: String) -> Vector3:
	var i := b(bname)
	return (rest_global[i] as Transform3D).origin if i >= 0 else Vector3.ZERO


func gpose(i: int) -> Transform3D:
	return sk.get_bone_global_pose(i)


func gpos(bname: String) -> Vector3:
	return sk.get_bone_global_pose(b(bname)).origin


# ── Writing rotations ───────────────────────────────────────────────────────

func set_global_basis(i: int, basis: Basis) -> void:
	"""Make bone i have this orientation in skeleton space (keeps its joint position)."""
	if i < 0:
		return
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * basis.orthonormalized()).get_rotation_quaternion())


func frame_delta(frame_bone: int) -> Basis:
	"""How far a bone has rotated away from its rest orientation (skeleton space)."""
	if frame_bone < 0:
		return Basis()
	var cur := sk.get_bone_global_pose(frame_bone).basis.orthonormalized()
	var rst := (rest_global[frame_bone] as Transform3D).basis.orthonormalized()
	return cur * rst.inverse()


func rotate(i: int, axis: Vector3, angle: float, frame_bone: int = -1) -> void:
	"""Rotate bone i about an anatomical axis. The axis follows frame_bone's current rotation
	(use the parent / chest for natural relative motion). frame_bone = -1 -> plain skeleton axis."""
	if i < 0 or absf(angle) < 0.00001:
		return
	var ax := axis
	if frame_bone >= 0:
		ax = frame_delta(frame_bone) * axis
	var g := sk.get_bone_global_pose(i).basis.orthonormalized()
	set_global_basis(i, Basis(ax.normalized(), angle) * g)


func rotate_euler(i: int, e: Vector3, frame_bone: int = -1) -> void:
	"""Apply pitch (x), yaw (y), roll (z) in that order about anatomical axes."""
	if e.length_squared() < 1e-10:
		return
	var ax_basis := frame_delta(frame_bone) if frame_bone >= 0 else Basis()
	var q := Basis(ax_basis * Vector3.UP, e.y) * Basis(ax_basis * Vector3.RIGHT, e.x) * Basis(ax_basis * Vector3.BACK, e.z)
	var g := sk.get_bone_global_pose(i).basis.orthonormalized()
	set_global_basis(i, q * g)


func aim_bone(i: int, child_point: Vector3, target: Vector3, weight: float = 1.0) -> void:
	"""Shortest-arc rotate bone i so the direction (joint -> child_point) points at target."""
	if i < 0:
		return
	var o := sk.get_bone_global_pose(i).origin
	var cur := (child_point - o)
	var want := (target - o)
	if cur.length_squared() < 1e-8 or want.length_squared() < 1e-8:
		return
	var q := Quaternion(cur.normalized(), want.normalized())
	if weight < 0.999:
		q = Quaternion.IDENTITY.slerp(q, clampf(weight, 0.0, 1.0))
	set_global_basis(i, Basis(q) * sk.get_bone_global_pose(i).basis.orthonormalized())


# ── Two-bone IK ─────────────────────────────────────────────────────────────

func solve_two_bone(upper: int, lower: int, end: int, target: Vector3, pole: Vector3, weight: float = 1.0) -> void:
	"""Classic analytic two-bone IK (hip-knee-ankle or shoulder-elbow-wrist), skeleton space.
	pole = the direction the middle joint should bend toward."""
	if upper < 0 or lower < 0 or end < 0 or weight <= 0.001:
		return
	var a := sk.get_bone_global_pose(upper).origin
	var m := sk.get_bone_global_pose(lower).origin
	var e := sk.get_bone_global_pose(end).origin
	var l1 := a.distance_to(m)
	var l2 := m.distance_to(e)
	var goal := e.lerp(target, clampf(weight, 0.0, 1.0))
	var to_t := goal - a
	var d := clampf(to_t.length(), absf(l1 - l2) + 0.002, l1 + l2 - 0.0015)
	var dir := to_t.normalized() if to_t.length_squared() > 1e-8 else Vector3.DOWN
	var bend_axis := dir.cross(pole)
	if bend_axis.length_squared() < 1e-8:
		bend_axis = dir.cross(Vector3.BACK if absf(dir.z) < 0.9 else Vector3.RIGHT)
	bend_axis = bend_axis.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var upper_dir := dir.rotated(bend_axis, acos(cos_a))
	aim_bone(upper, m, a + upper_dir * l1)
	var m2 := sk.get_bone_global_pose(lower).origin
	var e2 := sk.get_bone_global_pose(end).origin
	aim_bone(lower, e2, a + dir * d)
	if m2.distance_to(a + upper_dir * l1) > 0.05:
		pass # numerical safety: nothing else to do; next frame re-solves from the base pose


func hand_basis(left: bool, finger_dir: Vector3, palm_normal: Vector3) -> Basis:
	"""Orientation for a hand bone: fingers along finger_dir, palm facing palm_normal (skeleton space).
	Hand bones point their local Y along the fingers; the palm faces local -X (left) / +X (right)."""
	var y := finger_dir.normalized()
	var n := (palm_normal - y * palm_normal.dot(y))
	if n.length_squared() < 1e-6:
		n = Vector3.BACK
	n = n.normalized()
	var x := -n if left else n
	var z := x.cross(y).normalized()
	x = y.cross(z).normalized()
	return Basis(x, y, z)


# ── Clip sampling ───────────────────────────────────────────────────────────

func clip_tracks(anim: Animation) -> Dictionary:
	"""Map bone index -> {rot: track, pos: track} for fast sampling."""
	var out := {}
	for t in anim.get_track_count():
		var path := str(anim.track_get_path(t))
		var bname := path.get_slice(":", 1)
		var bi := b(bname)
		if bi < 0:
			continue
		if not out.has(bi):
			out[bi] = {"rot": -1, "pos": -1}
		match anim.track_get_type(t):
			Animation.TYPE_ROTATION_3D:
				out[bi]["rot"] = t
			Animation.TYPE_POSITION_3D:
				out[bi]["pos"] = t
	return out


func sample_clip(anim: Animation, tracks: Dictionary, time: float, rot_out: Array, hips_out: Array, hips_idx: int) -> void:
	"""Fill rot_out[bone] with the clip's local rotation at time; hips_out[0] with the hips position."""
	for bi in tracks:
		var tr: Dictionary = tracks[bi]
		if int(tr["rot"]) >= 0:
			rot_out[int(bi)] = anim.rotation_track_interpolate(int(tr["rot"]), time)
		if int(bi) == hips_idx and int(tr["pos"]) >= 0:
			hips_out[0] = anim.position_track_interpolate(int(tr["pos"]), time)


func read_pose(rot_out: Array) -> void:
	for i in mini(rot_out.size(), bone_count):
		rot_out[i] = sk.get_bone_pose_rotation(i)


func write_pose(rots: Array, count: int) -> void:
	for i in mini(count, bone_count):
		sk.set_bone_pose_rotation(i, rots[i])


static func blend_pose(a: Array, b_pose: Array, t: float, count: int) -> void:
	"""a = slerp(a, b, t) in place."""
	if t <= 0.0001:
		return
	for i in count:
		var qa: Quaternion = a[i]
		var qb: Quaternion = b_pose[i]
		a[i] = qb if t >= 0.9999 else qa.slerp(qb, t)


# ── Spring helpers ──────────────────────────────────────────────────────────

static func spring(x: float, v: float, target: float, freq: float, damping: float, dt: float) -> Vector2:
	"""Semi-implicit damped spring. Returns (new_x, new_v). freq in Hz, damping ratio ~0.4..1."""
	var w := TAU * freq
	var a := -w * w * (x - target) - 2.0 * damping * w * v
	v += a * dt
	x += v * dt
	return Vector2(x, v)


static func damp(current: float, target: float, rate: float, dt: float) -> float:
	return lerpf(current, target, 1.0 - exp(-rate * dt))


static func damp_v(current: Vector3, target: Vector3, rate: float, dt: float) -> Vector3:
	return current.lerp(target, 1.0 - exp(-rate * dt))
