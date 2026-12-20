class_name AliceBehavior
extends RefCounted
## Alice's mannerisms: little keyframed "actions" layered over whatever her body is doing.
##
##  • In front of the mirror: holds eye contact with her reflection, and every few seconds pulls a
##    face or checks herself out: smiles, winks, tongue out, duck face & blown kiss, toothy grin,
##    teeth / skin / profile checks, fixing her bangs, pouting, hair flips… and very occasionally a
##    long blank stare that ends in a smile she doesn't quite mean.
##  • Standing idle: checks her nails, crosses her arms, hand on hip, tucks her hair behind her ear,
##    stretches & yawns, rubs her arms, sighs, rolls her neck, scuffs a toe on the floor.
##  • Sitting on her bed: hugs her knees, rocks a little, rests her chin / cheek on her knees, looks
##    around, taps her toes, plays with her hair, scrolls her phone (title screen), stretches.
##  • Anywhere, rarely: a proper build-up sneeze into her elbow, then a sniffle.
##
## Any player input interrupts an idle action immediately (it fades out in ~0.25 s).

const CHEST := "Chest"
const MOUTH := Vector3(0.0, 0.221, 0.107)      # chest-frame landmarks (her left = +X)
const FOREHEAD := Vector3(0.0, 0.33, 0.095)

var rig: AliceRig
var face: AliceFace
var gaze_override := Vector3.INF

var _act: Dictionary = {}
var _fade := 1.0
var _fading := false
var _vals: Dictionary = {}
var _ctx: Dictionary = {}
var _t := 0.0

var _idle_cd := 7.0
var _mirror_cd := 1.2
var _sit_cd := 2.5
var _sneeze_cd := 0.0
var _mirror_time := 0.0
var _recent: Array[String] = []
var _sit_w := 0.0
var _mirror_w := 0.0
var _phone_root: Node3D
var _phone_light: OmniLight3D
var _phone_w := 0.0
var _events_done: Dictionary = {}
var _force := ""   # debug / tests: force the next pick
var hands_near_face := false   # avatar hides the arms from the first-person camera while true


func _init(r: AliceRig, f: AliceFace) -> void:
	rig = r
	face = f
	_sneeze_cd = randf_range(150.0, 420.0)


func is_busy() -> bool:
	return not _act.is_empty()


func current_action() -> String:
	return str(_act.get("name", ""))


func on_posture_changed(_p: String) -> void:
	_stop(true)
	_sit_cd = randf_range(2.0, 5.0)


# ─────────────────────────────────────────────────────────────────────────────
# Timeline helpers
# ─────────────────────────────────────────────────────────────────────────────

static func _sample(keys: Array, t: float) -> Variant:
	if keys.is_empty():
		return 0.0
	if t <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		var t1 := float(keys[i][0])
		if t <= t1:
			var t0 := float(keys[i - 1][0])
			var u := smoothstep(0.0, 1.0, (t - t0) / maxf(t1 - t0, 0.0001))
			var a: Variant = keys[i - 1][1]
			var b: Variant = keys[i][1]
			if a is Vector3:
				return (a as Vector3).lerp(b as Vector3, u)
			return lerpf(float(a), float(b), u)
	return keys[keys.size() - 1][1]


func _start(a: Dictionary) -> void:
	_act = a
	_act["t"] = 0.0
	_fade = 1.0
	_fading = false
	_events_done.clear()
	_recent.push_front(str(a["name"]))
	if _recent.size() > 3:
		_recent.pop_back()


func _stop(immediate := false) -> void:
	if _act.is_empty():
		return
	if immediate:
		_act = {}
		_fading = false
	else:
		_fading = true


func _pick(options: Array) -> String:
	"""options: [[name, weight], ...] — avoids repeating the last couple of picks."""
	if _force != "":
		var f := _force
		_force = ""
		return f
	var total := 0.0
	for o in options:
		if str(o[0]) in _recent:
			continue
		total += float(o[1])
	if total <= 0.0:
		return str(options[0][0])
	var r := randf() * total
	for o in options:
		if str(o[0]) in _recent:
			continue
		r -= float(o[1])
		if r <= 0.0:
			return str(o[0])
	return str(options[0][0])


# Wrist position that puts the PALM on a point (hand is ~7.5 cm from wrist to palm centre)
static func _wrist_for(point: Vector3, fing: Vector3, palm: Vector3) -> Vector3:
	return point - fing.normalized() * 0.075 - palm.normalized() * 0.022


# ─────────────────────────────────────────────────────────────────────────────
# Per-frame
# ─────────────────────────────────────────────────────────────────────────────

func update(dt: float, ctx: Dictionary) -> void:
	_ctx = ctx
	_t += dt
	face.reset_want()
	gaze_override = Vector3.INF
	_vals.clear()
	var posture: String = ctx["posture"]
	var moving: bool = ctx["moving"]
	var mirror_mode := float(ctx["mirror"]) > 0.55 and bool(ctx["mirror_facing"]) and posture == "normal" and not moving and float(ctx["crouch"]) < 0.1
	_mirror_time = _mirror_time + dt if mirror_mode else 0.0
	_mirror_w = AliceRig.damp(_mirror_w, 1.0 if mirror_mode else 0.0, 5.0, dt)
	_sit_w = AliceRig.damp(_sit_w, 1.0 if posture == "bed_sit" else 0.0, 6.0, dt)
	var standing_idle := posture == "normal" and bool(ctx["free_arms"]) and bool(ctx["grounded"]) and float(ctx["crouch"]) < 0.05 and not moving
	var idle_time: float = ctx["idle_time"]

	# ── interruptions ──
	if not _act.is_empty() and not _fading:
		match str(_act["kind"]):
			"idle":
				if not standing_idle or idle_time < 0.05 or mirror_mode:
					_stop()
			"mirror":
				if not mirror_mode:
					_stop()
			"sit":
				if posture != "bed_sit":
					_stop()
			"sneeze":
				if bool(ctx["underwater"]) or bool(ctx["prone"]):
					_stop()

	# ── sneeze (rare, almost anywhere) ──
	_sneeze_cd -= dt
	if _sneeze_cd <= 0.0:
		_sneeze_cd = randf_range(240.0, 600.0)
		if not bool(ctx["underwater"]) and not bool(ctx["prone"]) and posture != "bed_lay" and str(_act.get("kind", "")) != "sneeze":
			_stop(true)
			_start(_act_sneeze(posture == "normal" and bool(ctx["free_arms"]) or posture == "bed_sit"))

	# ── choose something new ──
	if _act.is_empty():
		if mirror_mode:
			_mirror_cd -= dt
			if _mirror_cd <= 0.0 and _mirror_time > 1.0:
				_start(_mirror_action())
				_mirror_cd = randf_range(1.4, 3.8)
		elif standing_idle and idle_time > 6.5:
			_idle_cd -= dt
			if _idle_cd <= 0.0:
				_start(_idle_action())
				_idle_cd = randf_range(4.0, 10.0)
		elif posture == "bed_sit":
			_sit_cd -= dt
			if _sit_cd <= 0.0:
				_start(_sit_action(bool(ctx["title"])))
				_sit_cd = randf_range(1.5, 4.5)
		else:
			_idle_cd = maxf(_idle_cd, 2.5)

	# ── advance & evaluate ──
	if not _act.is_empty():
		_act["t"] = float(_act["t"]) + dt
		var at: float = _act["t"]
		if _fading:
			_fade -= dt / 0.28
			if _fade <= 0.0:
				_act = {}
				_fading = false
		elif at >= float(_act["dur"]):
			_act = {}
		if not _act.is_empty():
			var tracks: Dictionary = _act["tracks"]
			for ch in tracks:
				_vals[ch] = _sample(tracks[ch], at)
			for ev in _act.get("events", []):
				var key := str(ev[1]) + str(ev[0])
				if at >= float(ev[0]) and not _events_done.has(key):
					_events_done[key] = true
					_fire(str(ev[1]))

	_apply_face()


func _fire(ev: String) -> void:
	if ev.begins_with("sfx:"):
		var parts := ev.substr(4).split(",")
		var vol := -9.0 if parts.size() < 2 else float(parts[1])
		SoundManager.play_sfx(parts[0], randf_range(0.97, 1.04), vol)
	elif ev.begins_with("dip:"):
		var loco: AliceLocomotion = _ctx.get("loco")
		if loco:
			loco.add_dip(float(ev.substr(4)) * 0.05)
	elif ev == "blink":
		face.trigger_blink()
	elif ev == "sniffle":
		SoundManager.play_sniffle()


func _v(ch: String, def: Variant = 0.0) -> Variant:
	if not _vals.has(ch):
		return def
	var v: Variant = _vals[ch]
	if v is Vector3:
		return (v as Vector3) * _fade
	return float(v) * _fade


func _apply_face() -> void:
	# continuous base expressions
	for ch in AliceFace.CHANNELS:
		if _vals.has(ch):
			face.want[ch] = maxf(float(face.want[ch]), float(_v(ch))) if ch != "look_x" and ch != "look_y" else float(_v(ch))


# Called by the avatar BEFORE the head looks at the camera / mirror
func apply_body() -> void:
	var chest := rig.b("Chest")
	var spine := rig.b("Spine")
	var hips := rig.b("Hips")
	if _sit_w > 0.01:
		# rounded, cosy back while sitting with her knees up, rocking very slightly
		var rock := sin(_t * 0.85) * 0.025 + float(_v("rock")) * sin(_t * 2.4) * 0.06
		rig.rotate(spine, Vector3.RIGHT, (0.12 + rock) * _sit_w, hips)
		rig.rotate(chest, Vector3.RIGHT, 0.10 * _sit_w, spine)
	var c: Vector3 = _v("chest", Vector3.ZERO)
	var s: Vector3 = _v("spine", Vector3.ZERO)
	if s != Vector3.ZERO:
		rig.rotate_euler(spine, s, hips)
	if c != Vector3.ZERO:
		rig.rotate_euler(chest, c, spine)
	var sh: float = _v("shrug")
	if absf(sh) > 0.001:
		rig.rotate(rig.b("Clavicle.L"), Vector3.BACK, sh, chest)
		rig.rotate(rig.b("Clavicle.R"), Vector3.BACK, -sh, chest)


# Called AFTER the look layer: head offsets, arms, feet, gaze & props
func apply_after_look() -> void:
	var head := rig.b("Head")
	var neck := rig.b("Neck")
	var hv: Vector3 = _v("head", Vector3.ZERO)
	if _mirror_w > 0.01:
		# the little head tilt people do when they look at themselves
		hv += Vector3(0.0, 0.0, (0.07 + sin(_t * 0.6) * 0.04) * _mirror_w)
	if _sit_w > 0.01:
		hv += Vector3(0.05, 0.0, 0.06 + sin(_t * 0.37) * 0.03) * _sit_w
	if hv != Vector3.ZERO:
		rig.rotate_euler(neck, hv * 0.35, rig.b("Chest"))
		rig.rotate_euler(head, hv * 0.65, head)

	# ── arms ──
	hands_near_face = false
	var sit_hug := _sit_w * (1.0 - float(_v("no_hug")))
	for side in ["l", "r"]:
		var w: float = _v("arm_" + side)
		var hug_w := sit_hug * (1.0 - w)
		if hug_w > 0.01:
			_hug_knee(side, hug_w)
		if w > 0.01:
			_ik_arm(side, w)

	# ── feet (toe taps / scuffs) ──
	for side in ["l", "r"]:
		var tp: float = _v("toe_" + side)
		if absf(tp) > 0.001:
			var ft := rig.b("Foot.L" if side == "l" else "Foot.R")
			rig.rotate(ft, Vector3.RIGHT, tp, rig.b("Shin.L" if side == "l" else "Shin.R"))

	# ── gaze ──
	var lh: float = _v("look_hand")
	if lh > 0.3:
		var side := str(_act.get("look_side", "r"))
		var hb := rig.b("Hand.L" if side == "l" else "Hand.R")
		var hx := rig.gpose(hb)
		var skel_xf: Transform3D = _ctx["skel_xform"]
		gaze_override = skel_xf * (hx * Vector3(0, 0.08, 0))

	_update_phone()


func _frame_point(frame_name: String, off: Vector3) -> Vector3:
	var fb := rig.b(frame_name)
	return rig.gpose(fb).origin + rig.frame_delta(fb) * off


func _ik_arm(side: String, w: float) -> void:
	var left := side == "l"
	var ua := rig.b("UpperArm.L" if left else "UpperArm.R")
	var fa := rig.b("Forearm.L" if left else "Forearm.R")
	var ha := rig.b("Hand.L" if left else "Hand.R")
	var frame := str(_act.get("frame_" + side, CHEST))
	var fdelta := rig.frame_delta(rig.b(frame))
	var target := _frame_point(frame, _vals.get("hand_" + side, Vector3(0.15 if left else -0.15, -0.3, 0.05)))
	if w > 0.15 and target.distance_to(rig.gpose(rig.b("Head")).origin) < 0.34:
		hands_near_face = true
	var pole: Vector3 = fdelta * (_vals.get("pole_" + side, Vector3(0.6 if left else -0.6, -0.6, -0.4)) as Vector3)
	# lift the collarbone for high reaches
	var shoulder_y := rig.gpose(ua).origin.y
	var lift := clampf((target.y - shoulder_y) / 0.4, 0.0, 1.0) * w
	var cl := rig.b("Clavicle.L" if left else "Clavicle.R")
	rig.rotate(cl, Vector3.BACK, (0.18 if left else -0.18) * lift, rig.b("Chest"))
	rig.solve_two_bone(ua, fa, ha, target, pole, w)
	var fing: Vector3 = fdelta * (_vals.get("fing_" + side, Vector3(0, -1, 0)) as Vector3)
	var palm: Vector3 = fdelta * (_vals.get("palm_" + side, Vector3(-1 if left else 1, 0, 0)) as Vector3)
	var want := rig.hand_basis(left, fing, palm)
	var cur := rig.gpose(ha).basis.orthonormalized()
	rig.set_global_basis(ha, Basis(cur.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), w)))


func _hug_knee(side: String, w: float) -> void:
	"""While sitting with knees up: wrap the arm round the front of the opposite shin."""
	var left := side == "l"
	var ua := rig.b("UpperArm.L" if left else "UpperArm.R")
	var fa := rig.b("Forearm.L" if left else "Forearm.R")
	var ha := rig.b("Hand.L" if left else "Hand.R")
	var shin := rig.b("Shin.R" if left else "Shin.L")
	var rest_pull: float = _v("hug_tight")
	var off := Vector3(0.0, -0.12 - (0.03 if left else 0.0), 0.085 + (0.0 if left else 0.03)) + Vector3(0, 0.04, -0.02) * rest_pull
	var target := rig.gpose(shin).origin + rig.frame_delta(shin) * off
	var pole := Vector3(0.9 if left else -0.9, -0.5, 0.2)
	rig.solve_two_bone(ua, fa, ha, target, pole, w)
	var fing := Vector3(-1.0 if left else 1.0, -0.35, 0.15)
	var palm := Vector3(0.0, 0.0, -1.0)
	var want := rig.hand_basis(left, fing, palm)
	var cur := rig.gpose(ha).basis.orthonormalized()
	rig.set_global_basis(ha, Basis(cur.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), w)))


# ─────────────────────────────────────────────────────────────────────────────
# Phone prop (title screen bed-sit scrolling)
# ─────────────────────────────────────────────────────────────────────────────

func _ensure_phone() -> void:
	if _phone_root != null:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = "Hand.R"
	rig.sk.add_child(att)
	_phone_root = Node3D.new()
	att.add_child(_phone_root)
	# phone lies in her palm: screen faces the same way as the palm (+X for the right hand)
	_phone_root.position = Vector3(0.028, 0.085, 0.0)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.009, 0.145, 0.07)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("b55b93")
	bmat.metallic = .34
	bmat.roughness = 0.35
	bm.material = bmat
	body.mesh = bm
	_phone_root.add_child(body)
	var screen := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.062, 0.13)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.66, 0.95)
	smat.emission_enabled = true
	smat.emission = Color(0.7, 0.62, 0.95)
	smat.emission_energy_multiplier = 1.15
	var display := Image.create(62,130,false,Image.FORMAT_RGBA8)
	display.fill(Color("452952"))
	display.fill_rect(Rect2i(1,3,60,16),Color("bf79bf"))
	display.fill_rect(Rect2i(20,5,22,4),Color("221933"))
	for i in 7:
		var own := i%2==0
		var x := 16 if own else 4
		display.fill_rect(Rect2i(x,23+i*14,42,11),Color("f5acd8") if own else Color("91d5d9"))
		display.fill_rect(Rect2i(x+4,26+i*14,24+i,2),Color("62365f"))
		display.fill_rect(Rect2i(x+4,30+i*14,13+i,1),Color("62365f"))
	display.fill_rect(Rect2i(17,124,28,2),Color.WHITE)
	smat.emission_texture = ImageTexture.create_from_image(display)
	smat.albedo_texture = smat.emission_texture
	qm.material = smat
	screen.mesh = qm
	screen.position = Vector3(0.0046, 0, 0)
	screen.rotation_degrees = Vector3(0, 90, 0)
	_phone_root.add_child(screen)
	# Camera island, inlaid crescent, gold rivets and a beaded phone strap.
	for detail in [
		[Vector3(-.005,.052,.017),.012,"342443"],[Vector3(-.009,.055,.019),.006,"17122d"],
		[Vector3(-.004,0,0),.017,"ffde98"],[Vector3(-.007,.005,.005),.014,"b55b93"],
		[Vector3(0,-.071,.031),.003,"ffda94"],[Vector3(0,-.076,.031),.003,"faf1df"]]:
		var stud := MeshInstance3D.new()
		var bead := SphereMesh.new()
		bead.radius = detail[1]
		bead.height = bead.radius*2
		bead.radial_segments = 20
		bead.rings = 10
		var finish := StandardMaterial3D.new()
		finish.albedo_color = Color(detail[2])
		bead.material = finish
		stud.mesh = bead
		stud.position = detail[0]
		stud.scale.x = .24 if detail[0].y>-.07 else 1.
		stud.layers = 2
		stud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_phone_root.add_child(stud)
	# Pendant
	var charm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.008
	sm.height = 0.016
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.35, 0.65)
	sm.material = cmat
	charm.mesh = sm
	charm.position = Vector3(-0.002, -0.08, 0.03)
	_phone_root.add_child(charm)
	_phone_light = OmniLight3D.new()
	_phone_light.light_color = Color(0.75, 0.7, 1.0)
	_phone_light.omni_range = 0.6
	_phone_light.light_energy = 0.0
	_phone_light.position = Vector3(0.12, 0, 0)
	_phone_light.light_cull_mask = 2
	_phone_root.add_child(_phone_light)
	for g in [body, screen, charm]:
		(g as GeometryInstance3D).layers = 2
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_phone_root.visible = false


func _update_phone() -> void:
	var w: float = _v("phone")
	_phone_w = w
	if w < 0.02:
		if _phone_root:
			_phone_root.visible = false
		return
	_ensure_phone()
	_phone_root.visible = true
	_phone_root.scale = Vector3.ONE * clampf(w * 1.5, 0.01, 1.0)
	_phone_light.light_energy = 0.35 * w


# ─────────────────────────────────────────────────────────────────────────────
# Action library
# ─────────────────────────────────────────────────────────────────────────────

func _act_base(name: String, kind: String, dur: float) -> Dictionary:
	return {"name": name, "kind": kind, "dur": dur, "tracks": {}, "events": []}


func _mirror_action() -> Dictionary:
	var pick := _pick([
		["smile", 3.0], ["wink", 2.5], ["tongue", 2.0], ["duck", 2.0], ["kiss", 1.2], ["grin", 2.0],
		["teeth", 1.5], ["skin", 1.5], ["profile", 1.8], ["bangs", 1.6], ["pout", 1.5], ["silly", 1.2],
		["flip", 1.2], ["blank", 0.5], ["brows", 1.0],
	])
	var a := _act_base("mirror_" + pick, "mirror", 2.4)
	var tr: Dictionary = a["tracks"]
	match pick:
		"smile":
			a["dur"] = 2.6
			tr["smile"] = [[0, 0], [0.4, 0.9], [2.0, 0.85], [2.6, 0]]
			tr["squint"] = [[0, 0], [0.5, 0.35], [2.0, 0.3], [2.6, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.5, Vector3(0.02, 0, 0.16)], [2.0, Vector3(0.02, 0, 0.13)], [2.6, Vector3.ZERO]]
		"wink":
			a["dur"] = 2.0
			var s := "l" if randf() < 0.6 else "r"
			tr["smile"] = [[0, 0], [0.3, 0.6], [1.6, 0.6], [2.0, 0]]
			tr["smile_" + s] = [[0, 0], [0.4, 0.9], [1.4, 0.8], [2.0, 0]]
			tr["wink_" + s] = [[0, 0], [0.45, 0], [0.6, 1], [0.95, 1], [1.1, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.5, Vector3(0.05, 0, 0.14 if s == "l" else -0.14)], [1.5, Vector3(0.03, 0, 0.1)], [2.0, Vector3.ZERO]]
			tr["blush"] = [[0, 0], [0.9, 0.0], [1.3, 0.55], [2.0, 0]]
		"tongue":
			a["dur"] = 2.2
			tr["tongue"] = [[0, 0], [0.3, 1], [1.6, 1], [1.9, 0]]
			tr["squint"] = [[0, 0], [0.3, 0.55], [1.6, 0.5], [2.0, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.3, Vector3(0, 0, -0.14)], [1.0, Vector3(0, 0, -0.1)], [1.6, Vector3(0, 0, -0.16)], [2.2, Vector3.ZERO]]
			a["events"] = [[1.75, "sfx:alice_giggle,-12"]]
		"duck":
			a["dur"] = 2.8
			tr["pucker"] = [[0, 0], [0.4, 1], [2.3, 1], [2.7, 0]]
			tr["squint"] = [[0, 0], [0.5, 0.25], [2.3, 0.25], [2.7, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.5, Vector3(0.08, 0.12, 0.18)], [1.6, Vector3(0.06, -0.08, 0.12)], [2.3, Vector3(0.07, 0.06, 0.16)], [2.8, Vector3.ZERO]]
		"kiss":
			a["dur"] = 2.6
			var lips := MOUTH + Vector3(-0.005, 0.0, 0.02)
			var fing := Vector3(0.3, 1.0, 0.25)
			var palm := Vector3(0.2, -0.1, -1.0)
			tr["pucker"] = [[0, 0], [0.35, 1], [1.05, 1], [1.3, 0]]
			tr["smile"] = [[0, 0], [1.2, 0], [1.5, 0.8], [2.4, 0.5], [2.6, 0]]
			tr["arm_r"] = [[0, 0], [0.45, 1], [1.55, 1], [2.3, 0]]
			tr["hand_r"] = [[0, _wrist_for(lips + Vector3(-0.08, -0.25, 0.1), fing, palm)], [0.55, _wrist_for(lips, fing, palm)],
				[0.95, _wrist_for(lips, fing, palm)], [1.4, _wrist_for(lips + Vector3(-0.07, 0.02, 0.3), fing, Vector3(0, 0.6, 1))], [2.3, Vector3(-0.17, -0.25, 0.1)]]
			tr["fing_r"] = [[0, fing], [1.0, fing], [1.4, Vector3(0.0, 1.0, 0.4)]]
			tr["palm_r"] = [[0, palm], [1.0, palm], [1.4, Vector3(0.1, 0.5, 1.0)]]
			tr["pole_r"] = [[0, Vector3(-0.8, -0.8, 0.0)]]
			tr["head"] = [[0, Vector3.ZERO], [0.6, Vector3(0.04, 0, 0.12)], [1.4, Vector3(-0.04, 0, 0.08)], [2.6, Vector3.ZERO]]
			tr["blush"] = [[0, 0], [1.4, 0.0], [1.8, 0.6], [2.6, 0]]
		"grin":
			a["dur"] = 1.9
			tr["grin"] = [[0, 0], [0.3, 1], [1.4, 1], [1.8, 0]]
			tr["smile"] = [[0, 0], [0.3, 1], [1.4, 1], [1.8, 0]]
			tr["squint"] = [[0, 0], [0.3, 0.6], [1.4, 0.55], [1.8, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.3, Vector3(-0.06, 0, 0.05)], [1.4, Vector3(-0.04, 0, 0.08)], [1.9, Vector3.ZERO]]
		"teeth":
			a["dur"] = 3.0
			tr["grin"] = [[0, 0], [0.5, 1], [2.4, 1], [2.8, 0]]
			tr["chest"] = [[0, Vector3.ZERO], [0.6, Vector3(0.14, 0, 0)], [2.4, Vector3(0.14, 0, 0)], [3.0, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [0.7, Vector3(-0.1, 0.18, 0)], [1.4, Vector3(-0.1, -0.18, 0)], [2.1, Vector3(-0.08, 0.05, 0)], [3.0, Vector3.ZERO]]
			tr["frown"] = [[0, 0], [2.4, 0], [2.7, 0.2], [3.0, 0]]
		"skin":
			a["dur"] = 3.6
			var cheek := Vector3(-0.06, 0.245, 0.085)
			var fing := Vector3(0.15, 1.0, 0.1)
			var palm := Vector3(0.9, 0.0, -0.3)
			tr["chest"] = [[0, Vector3.ZERO], [0.7, Vector3(0.2, 0, 0)], [3.0, Vector3(0.2, 0, 0)], [3.6, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [0.7, Vector3(-0.08, -0.25, 0.05)], [1.8, Vector3(-0.08, -0.2, 0.08)], [3.6, Vector3.ZERO]]
			tr["frown"] = [[0, 0], [0.9, 0.45], [2.9, 0.4], [3.4, 0]]
			tr["arm_r"] = [[0, 0], [0.8, 1], [2.8, 1], [3.4, 0]]
			tr["hand_r"] = [[0, Vector3(-0.17, -0.2, 0.1)], [0.8, _wrist_for(cheek, fing, palm)], [1.6, _wrist_for(cheek + Vector3(0, -0.012, 0), fing, palm)],
				[2.4, _wrist_for(cheek + Vector3(0, 0.004, 0), fing, palm)], [2.8, _wrist_for(cheek, fing, palm)], [3.4, Vector3(-0.17, -0.25, 0.1)]]
			tr["fing_r"] = [[0, fing]]
			tr["palm_r"] = [[0, palm]]
			tr["pole_r"] = [[0, Vector3(-0.6, -1.0, 0.1)]]
			a["events"] = [[3.0, "sfx:alice_sigh,-14"]]
		"profile":
			a["dur"] = 3.8
			tr["head"] = [[0, Vector3.ZERO], [0.6, Vector3(-0.06, 0.55, 0.0)], [1.5, Vector3(-0.06, 0.55, 0.0)], [2.2, Vector3(-0.06, -0.55, 0.0)], [3.1, Vector3(-0.06, -0.55, 0.0)], [3.8, Vector3.ZERO]]
			tr["smile"] = [[0, 0], [0.5, 0.35], [3.2, 0.35], [3.8, 0]]
		"bangs":
			a["dur"] = 2.8
			var fing := Vector3(1.0, 0.25, -0.2)
			var palm := Vector3(0.0, -0.3, -1.0)
			var p0 := FOREHEAD + Vector3(-0.04, 0.0, 0.02)
			tr["arm_r"] = [[0, 0], [0.6, 1], [2.2, 1], [2.8, 0]]
			tr["hand_r"] = [[0, Vector3(-0.17, -0.2, 0.1)], [0.6, _wrist_for(p0, fing, palm)], [1.0, _wrist_for(p0 + Vector3(0.03, 0.004, 0), fing, palm)],
				[1.4, _wrist_for(p0 + Vector3(-0.005, 0, 0), fing, palm)], [1.8, _wrist_for(p0 + Vector3(0.035, 0.005, 0), fing, palm)], [2.8, Vector3(-0.17, -0.25, 0.1)]]
			tr["fing_r"] = [[0, fing]]
			tr["palm_r"] = [[0, palm]]
			tr["pole_r"] = [[0, Vector3(-1.0, -0.3, 0.2)]]
			tr["head"] = [[0, Vector3.ZERO], [0.6, Vector3(-0.03, 0, 0.06)], [2.2, Vector3(-0.03, 0, 0.06)], [2.8, Vector3.ZERO]]
			tr["smile"] = [[0, 0], [2.0, 0.1], [2.4, 0.5], [2.8, 0]]
		"pout":
			a["dur"] = 2.4
			tr["pout"] = [[0, 0], [0.3, 1], [1.9, 1], [2.3, 0]]
			tr["frown"] = [[0, 0], [0.3, 0.5], [1.9, 0.5], [2.3, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.4, Vector3(0.1, 0.0, -0.08)], [2.0, Vector3(0.1, 0.0, -0.1)], [2.4, Vector3.ZERO]]
		"silly":
			a["dur"] = 2.0
			var s := "l" if randf() < 0.5 else "r"
			tr["tongue"] = [[0, 0], [0.25, 1], [1.5, 1], [1.8, 0]]
			tr["wink_" + s] = [[0, 0], [0.25, 1], [1.5, 1], [1.7, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.3, Vector3(0.0, 0.0, 0.25 if s == "l" else -0.25)], [1.5, Vector3(0.0, 0.0, 0.22 if s == "l" else -0.22)], [2.0, Vector3.ZERO]]
			a["events"] = [[1.55, "sfx:alice_giggle,-11"]]
		"flip":
			a["dur"] = 1.8
			tr["head"] = [[0, Vector3.ZERO], [0.25, Vector3(0.12, -0.25, 0.1)], [0.5, Vector3(-0.12, 0.35, -0.15)], [0.9, Vector3(-0.04, 0.05, -0.05)], [1.8, Vector3.ZERO]]
			tr["smile"] = [[0, 0], [0.6, 0.7], [1.5, 0.6], [1.8, 0]]
			tr["squint"] = [[0, 0], [0.6, 0.3], [1.8, 0]]
		"brows":
			a["dur"] = 2.0
			tr["smile_l"] = [[0, 0], [0.3, 0.9], [1.6, 0.85], [2.0, 0]]
			tr["squint"] = [[0, 0], [0.3, 0.4], [1.6, 0.35], [2.0, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.3, Vector3(-0.12, 0.08, 0.05)], [1.6, Vector3(-0.1, 0.08, 0.05)], [2.0, Vector3.ZERO]]
		"blank":
			# a long, empty look… then a smile that doesn't quite reach her eyes
			a["dur"] = 6.5
			tr["blink"] = [[0, 0], [1.2, 0.0], [1.6, 0.3], [4.0, 0.3], [4.3, 0.0]]
			tr["head"] = [[0, Vector3.ZERO], [1.0, Vector3(0.06, 0, 0)], [4.0, Vector3(0.08, 0, 0.03)], [6.5, Vector3.ZERO]]
			tr["smile"] = [[0, 0], [4.2, 0], [4.8, 0.55], [5.6, 0.2], [6.5, 0]]
			tr["frown"] = [[0, 0], [1.5, 0.15], [4.0, 0.2], [4.4, 0]]
			a["events"] = [[3.4, "sfx:alice_sigh,-13"]]
	return a


func _idle_action_named(n: String) -> Dictionary:
	_force = n
	return _idle_action()


func _mirror_action_named(n: String) -> Dictionary:
	_force = n
	return _mirror_action()


func _sit_action_named(n: String, title := true) -> Dictionary:
	_force = n
	return _sit_action(title)


func _idle_action() -> Dictionary:
	var pick := _pick([
		["nails", 3.0], ["cross", 2.6], ["hip", 1.4], ["tuck", 1.8], ["stretch", 0.9], ["hug", 1.0],
		["sigh", 1.2], ["neck", 1.0], ["scuff", 1.0], ["look", 1.4],
	])
	var a := _act_base("idle_" + pick, "idle", 3.0)
	var tr: Dictionary = a["tracks"]
	var down_l := Vector3(0.17, -0.28, 0.06)
	var down_r := Vector3(-0.17, -0.28, 0.06)
	match pick:
		"nails":
			# hold one hand out, back of the hand toward her face, and inspect the polish
			var s := "r" if randf() < 0.6 else "l"
			var sg := -1.0 if s == "r" else 1.0
			a["dur"] = randf_range(4.5, 6.5)
			var d: float = a["dur"]
			var p := Vector3(sg * 0.02, 0.02, 0.27)
			var fing := Vector3(-sg * 0.55, 0.75, 0.15)
			var palm := Vector3(-sg * 0.15, 0.1, 1.0)
			tr["arm_" + s] = [[0, 0], [0.7, 1], [d - 0.7, 1], [d, 0]]
			tr["hand_" + s] = [[0, down_l if s == "l" else down_r], [0.7, p], [d * 0.45, p + Vector3(sg * 0.01, 0.015, 0.0)], [d - 0.8, p], [d, down_l if s == "l" else down_r]]
			tr["fing_" + s] = [[0, Vector3(0, -1, 0)], [0.7, fing], [d * 0.5, fing + Vector3(sg * 0.3, -0.15, 0.0)], [d - 0.8, fing], [d, Vector3(0, -1, 0)]]
			tr["palm_" + s] = [[0, Vector3(-sg, 0, 0)], [0.7, palm], [d * 0.5, palm + Vector3(sg * 0.4, 0.0, 0.0)], [d - 0.8, palm], [d, Vector3(-sg, 0, 0)]]
			tr["pole_" + s] = [[0, Vector3(sg * 0.7, -0.9, -0.2)]]
			tr["head"] = [[0, Vector3.ZERO], [0.8, Vector3(0.32, sg * 0.15, sg * -0.05)], [d - 0.7, Vector3(0.3, sg * 0.15, 0.0)], [d, Vector3.ZERO]]
			tr["look_hand"] = [[0, 0], [0.6, 1], [d - 0.6, 1], [d, 0]]
			tr["frown"] = [[0, 0], [1.5, 0.15], [d * 0.6, 0.0]]
			tr["smile"] = [[0, 0], [d * 0.6, 0.0], [d * 0.7, 0.35], [d, 0]]
			a["look_side"] = s
		"cross":
			a["dur"] = randf_range(7.0, 13.0)
			var d: float = a["dur"]
			var pl := Vector3(-0.085, -0.135, 0.175)
			var pr := Vector3(0.09, -0.115, 0.205)
			tr["arm_l"] = [[0, 0], [0.8, 1], [d - 0.7, 1], [d, 0]]
			tr["arm_r"] = [[0, 0], [0.9, 1], [d - 0.6, 1], [d, 0]]
			tr["hand_l"] = [[0, down_l], [0.8, pl], [d - 0.7, pl], [d, down_l]]
			tr["hand_r"] = [[0, down_r], [0.9, pr], [d - 0.6, pr], [d, down_r]]
			tr["fing_l"] = [[0, Vector3(0, -1, 0)], [0.8, Vector3(-1.0, 0.1, -0.35)], [d - 0.7, Vector3(-1.0, 0.1, -0.35)], [d, Vector3(0, -1, 0)]]
			tr["palm_l"] = [[0, Vector3(-1, 0, 0)], [0.8, Vector3(0, 0, -1)]]
			tr["fing_r"] = [[0, Vector3(0, -1, 0)], [0.9, Vector3(1.0, 0.15, -0.4)], [d - 0.6, Vector3(1.0, 0.15, -0.4)], [d, Vector3(0, -1, 0)]]
			tr["palm_r"] = [[0, Vector3(1, 0, 0)], [0.9, Vector3(0, 0, -1)]]
			tr["pole_l"] = [[0, Vector3(1.0, -0.8, 0.5)]]
			tr["pole_r"] = [[0, Vector3(-1.0, -0.6, 0.6)]]
			tr["shrug"] = [[0, 0], [0.9, 0.05], [d - 0.6, 0.05], [d, 0]]
			tr["head"] = [[0, Vector3.ZERO], [1.0, Vector3(0.04, 0, 0.06)], [d * 0.5, Vector3(0.02, 0.0, -0.05)], [d - 0.5, Vector3(0.03, 0, 0.04)], [d, Vector3.ZERO]]
			tr["frown"] = [[0, 0], [1.0, 0.12], [d - 0.5, 0.1], [d, 0]]
			if randf() < 0.5:
				a["events"] = [[d * 0.55, "sfx:alice_sigh,-15"]]
				tr["chest"] = [[0, Vector3.ZERO], [d * 0.5, Vector3.ZERO], [d * 0.55, Vector3(-0.04, 0, 0)], [d * 0.62, Vector3(0.05, 0, 0)], [d * 0.75, Vector3.ZERO]]
		"hip":
			var s := "l" if randf() < 0.5 else "r"
			var sg := 1.0 if s == "l" else -1.0
			a["dur"] = randf_range(4.0, 7.0)
			var d: float = a["dur"]
			var p := Vector3(sg * 0.2, -0.27, -0.02)
			tr["arm_" + s] = [[0, 0], [0.6, 1], [d - 0.6, 1], [d, 0]]
			tr["hand_" + s] = [[0, down_l if s == "l" else down_r], [0.6, p], [d - 0.6, p], [d, down_l if s == "l" else down_r]]
			tr["fing_" + s] = [[0, Vector3(0, -1, 0)], [0.6, Vector3(-sg * 0.2, -0.6, 1.0)]]
			tr["palm_" + s] = [[0, Vector3(-sg, 0, 0)], [0.6, Vector3(-sg, 0.2, 0.0)]]
			tr["pole_" + s] = [[0, Vector3(sg * 1.0, 0.1, -0.5)]]
			tr["chest"] = [[0, Vector3.ZERO], [0.7, Vector3(0, 0, -sg * 0.05)], [d - 0.6, Vector3(0, 0, -sg * 0.05)], [d, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [0.7, Vector3(0, 0, -sg * 0.08)], [d - 0.5, Vector3(0, 0, -sg * 0.08)], [d, Vector3.ZERO]]
		"tuck":
			var s := "r" if randf() < 0.55 else "l"
			var sg := -1.0 if s == "r" else 1.0
			a["dur"] = 2.6
			var ear := Vector3(sg * 0.085, 0.27, 0.0)
			var fing := Vector3(sg * 0.2, 0.7, -0.7)
			var palm := Vector3(-sg, 0.0, 0.0)
			tr["arm_" + s] = [[0, 0], [0.6, 1], [1.6, 1], [2.4, 0]]
			tr["hand_" + s] = [[0, down_l if s == "l" else down_r], [0.6, _wrist_for(ear + Vector3(0, -0.02, 0.07), fing, palm)], [1.2, _wrist_for(ear + Vector3(0, 0.0, -0.03), fing, palm)],
				[1.6, _wrist_for(ear + Vector3(0.0, -0.05, -0.05), Vector3(sg * 0.1, -0.2, -1), palm)], [2.4, down_l if s == "l" else down_r]]
			tr["fing_" + s] = [[0, Vector3(0, -1, 0)], [0.6, fing], [1.3, fing], [1.6, Vector3(sg * 0.1, -0.6, -0.8)], [2.4, Vector3(0, -1, 0)]]
			tr["palm_" + s] = [[0, palm]]
			tr["pole_" + s] = [[0, Vector3(sg * 0.8, -0.3, 0.4)]]
			tr["head"] = [[0, Vector3.ZERO], [0.6, Vector3(0.0, 0.0, -sg * 0.12)], [1.6, Vector3(0.0, 0.0, -sg * 0.1)], [2.6, Vector3.ZERO]]
		"stretch":
			a["dur"] = 4.2
			var up_l := Vector3(0.12, 0.78, 0.06)
			var up_r := Vector3(-0.12, 0.78, 0.06)
			for s in ["l", "r"]:
				var sg := 1.0 if s == "l" else -1.0
				tr["arm_" + s] = [[0, 0], [0.9, 1], [2.6, 1], [3.6, 0]]
				tr["hand_" + s] = [[0, down_l if s == "l" else down_r], [0.9, up_l if s == "l" else up_r], [2.0, (up_l if s == "l" else up_r) + Vector3(sg * 0.03, 0.04, -0.02)], [2.6, up_l if s == "l" else up_r], [3.6, down_l if s == "l" else down_r]]
				tr["fing_" + s] = [[0, Vector3(0, -1, 0)], [0.9, Vector3(-sg * 0.3, 1, 0)], [2.6, Vector3(-sg * 0.3, 1, 0)], [3.6, Vector3(0, -1, 0)]]
				tr["palm_" + s] = [[0, Vector3(-sg, 0, 0)], [0.9, Vector3(0, 0.4, 1)]]
				tr["pole_" + s] = [[0, Vector3(sg, 0.0, -0.5)]]
			tr["chest"] = [[0, Vector3.ZERO], [1.0, Vector3(-0.14, 0, 0)], [2.6, Vector3(-0.16, 0, 0)], [3.6, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [1.0, Vector3(-0.22, 0, 0)], [2.6, Vector3(-0.2, 0, 0.05)], [3.6, Vector3.ZERO]]
			tr["open"] = [[0, 0], [0.8, 0.2], [1.4, 1], [2.3, 1], [2.8, 0]]
			tr["blink"] = [[0, 0], [1.1, 0.95], [2.5, 0.95], [2.8, 0]]
			a["events"] = [[0.85, "sfx:alice_yawn,-10"]]
		"hug":
			# rubs her own arms like she's cold (or just anxious)
			a["dur"] = randf_range(4.0, 6.0)
			var d: float = a["dur"]
			tr["arm_l"] = [[0, 0], [0.7, 1], [d - 0.6, 1], [d, 0]]
			tr["arm_r"] = [[0, 0], [0.7, 1], [d - 0.6, 1], [d, 0]]
			var keys_l: Array = [[0, down_l]]
			var keys_r: Array = [[0, down_r]]
			var tt := 0.7
			var k := 0
			while tt < d - 0.7:
				var dy := 0.025 if k % 2 == 0 else -0.025
				keys_l.append([tt, Vector3(-0.15, -0.02 + dy, 0.08)])
				keys_r.append([tt, Vector3(0.15, -0.03 - dy, 0.1)])
				tt += 0.45
				k += 1
			keys_l.append([d, down_l])
			keys_r.append([d, down_r])
			tr["hand_l"] = keys_l
			tr["hand_r"] = keys_r
			tr["fing_l"] = [[0, Vector3(0, -1, 0)], [0.7, Vector3(-0.6, 0.6, -0.5)], [d - 0.6, Vector3(-0.6, 0.6, -0.5)], [d, Vector3(0, -1, 0)]]
			tr["fing_r"] = [[0, Vector3(0, -1, 0)], [0.7, Vector3(0.6, 0.6, -0.5)], [d - 0.6, Vector3(0.6, 0.6, -0.5)], [d, Vector3(0, -1, 0)]]
			tr["palm_l"] = [[0, Vector3(-1, 0, 0)], [0.7, Vector3(-1, 0, -0.2)]]
			tr["palm_r"] = [[0, Vector3(1, 0, 0)], [0.7, Vector3(1, 0, -0.2)]]
			tr["pole_l"] = [[0, Vector3(0.8, -1.0, 0.3)]]
			tr["pole_r"] = [[0, Vector3(-0.8, -1.0, 0.3)]]
			tr["shrug"] = [[0, 0], [0.8, 0.08], [d - 0.6, 0.08], [d, 0]]
			tr["chest"] = [[0, Vector3.ZERO], [0.8, Vector3(0.06, 0, 0)], [d - 0.5, Vector3(0.06, 0, 0)], [d, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [0.8, Vector3(0.12, 0, 0.0)], [d - 0.5, Vector3(0.12, 0, 0.0)], [d, Vector3.ZERO]]
			tr["frown"] = [[0, 0], [0.8, 0.25], [d - 0.5, 0.25], [d, 0]]
		"sigh":
			a["dur"] = 2.6
			tr["chest"] = [[0, Vector3.ZERO], [0.7, Vector3(-0.06, 0, 0)], [1.5, Vector3(0.09, 0, 0)], [2.6, Vector3.ZERO]]
			tr["shrug"] = [[0, 0], [0.7, 0.12], [1.4, -0.03], [2.6, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.7, Vector3(-0.08, 0, 0)], [1.6, Vector3(0.14, 0, 0.04)], [2.6, Vector3.ZERO]]
			tr["blink"] = [[0, 0], [0.9, 0], [1.2, 0.9], [1.8, 0.9], [2.1, 0]]
			tr["frown"] = [[0, 0], [1.0, 0.25], [2.4, 0]]
			a["events"] = [[0.75, "sfx:alice_sigh,-11"]]
		"neck":
			a["dur"] = 2.6
			tr["head"] = [[0, Vector3.ZERO], [0.5, Vector3(0.2, 0, 0.25)], [1.1, Vector3(0.35, 0, 0)], [1.7, Vector3(0.2, 0, -0.25)], [2.6, Vector3.ZERO]]
			tr["shrug"] = [[0, 0], [1.0, 0.06], [2.0, 0]]
			tr["blink"] = [[0, 0], [0.5, 0.8], [1.8, 0.8], [2.1, 0]]
		"scuff":
			var s := "l" if randf() < 0.5 else "r"
			a["dur"] = 2.8
			tr["toe_" + s] = [[0, 0], [0.5, 0.55], [0.9, 0.2], [1.3, 0.6], [1.7, 0.2], [2.2, 0.45], [2.8, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.5, Vector3(0.4, 0, 0)], [2.3, Vector3(0.38, 0, 0.05)], [2.8, Vector3.ZERO]]
			tr["look_y"] = [[0, 0], [0.5, -1.0], [2.3, -1.0], [2.8, 0]]
		"look":
			# glances off to one side, then back
			var sg := 1.0 if randf() < 0.5 else -1.0
			a["dur"] = 2.4
			tr["look_x"] = [[0, 0], [0.15, sg * 0.9], [1.6, sg * 0.85], [1.8, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.4, Vector3(0, sg * 0.3, 0)], [1.6, Vector3(0, sg * 0.28, 0)], [2.4, Vector3.ZERO]]
	return a


func _sit_action(title: bool) -> Dictionary:
	# In first person only the gentle ones (big head moves would shift the camera); everything on the title screen.
	var options := [["rock", 1.5], ["toes", 1.8], ["tight", 1.4]]
	if title:
		options += [["chin", 2.0], ["cheek", 1.6], ["around", 2.0], ["twirl", 1.2], ["phone", 3.0], ["stretch", 0.8]]
	var pick := _pick(options)
	var a := _act_base("sit_" + pick, "sit", 4.0)
	var tr: Dictionary = a["tracks"]
	match pick:
		"chin":
			a["dur"] = randf_range(4.0, 6.0)
			var d: float = a["dur"]
			tr["chest"] = [[0, Vector3.ZERO], [1.0, Vector3(0.2, 0, 0)], [d - 0.8, Vector3(0.2, 0, 0)], [d, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [1.0, Vector3(0.25, 0, 0)], [d - 0.8, Vector3(0.25, 0, 0.02)], [d, Vector3.ZERO]]
			tr["hug_tight"] = [[0, 0], [1.0, 1], [d - 0.8, 1], [d, 0]]
			tr["blink"] = [[0, 0], [1.5, 0.35], [d - 1.0, 0.35], [d, 0]]
		"cheek":
			var sg := 1.0 if randf() < 0.5 else -1.0
			a["dur"] = randf_range(4.0, 6.0)
			var d: float = a["dur"]
			tr["chest"] = [[0, Vector3.ZERO], [1.0, Vector3(0.18, sg * 0.1, 0)], [d - 0.8, Vector3(0.18, sg * 0.1, 0)], [d, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [1.0, Vector3(0.1, sg * 0.5, -sg * 0.4)], [d - 0.8, Vector3(0.1, sg * 0.5, -sg * 0.4)], [d, Vector3.ZERO]]
			tr["hug_tight"] = [[0, 0], [1.0, 1], [d - 0.8, 1], [d, 0]]
			tr["smile"] = [[0, 0], [1.5, 0.2], [d, 0]]
		"rock":
			a["dur"] = randf_range(4.0, 7.0)
			var d: float = a["dur"]
			tr["rock"] = [[0, 0], [0.8, 1], [d - 0.8, 1], [d, 0]]
			tr["hug_tight"] = [[0, 0], [0.6, 0.7], [d - 0.6, 0.7], [d, 0]]
		"around":
			var sg := 1.0 if randf() < 0.5 else -1.0
			a["dur"] = 4.2
			tr["head"] = [[0, Vector3.ZERO], [0.7, Vector3(-0.05, sg * 0.55, 0)], [1.8, Vector3(-0.05, sg * 0.5, 0)], [2.6, Vector3(0.0, -sg * 0.35, 0)], [3.5, Vector3(0.0, -sg * 0.3, 0)], [4.2, Vector3.ZERO]]
			tr["look_x"] = [[0, 0], [0.4, sg * 0.8], [1.8, sg * 0.6], [2.3, -sg * 0.7], [3.5, -sg * 0.5], [4.2, 0]]
		"toes":
			a["dur"] = randf_range(3.0, 5.0)
			var d: float = a["dur"]
			var kl: Array = [[0, 0]]
			var kr: Array = [[0, 0]]
			var tt := 0.3
			var k := 0
			while tt < d - 0.3:
				kl.append([tt, 0.35 if k % 2 == 0 else 0.0])
				kr.append([tt, 0.0 if k % 2 == 0 else 0.35])
				tt += 0.28
				k += 1
			kl.append([d, 0])
			kr.append([d, 0])
			tr["toe_l"] = kl
			tr["toe_r"] = kr
			tr["head"] = [[0, Vector3.ZERO], [0.5, Vector3(0.1, 0, 0)], [d - 0.4, Vector3(0.1, 0, 0)], [d, Vector3.ZERO]]
		"twirl":
			a["dur"] = 4.0
			var ear := Vector3(-0.1, 0.2, 0.0)
			var fing := Vector3(-0.2, 0.6, 0.6)
			var palm := Vector3(1.0, 0.0, 0.0)
			var keys: Array = [[0, Vector3(-0.15, -0.25, 0.15)]]
			for i in 6:
				var ang := i * 1.2
				keys.append([0.8 + i * 0.4, _wrist_for(ear + Vector3(0.0, cos(ang) * 0.012 - i * 0.008, 0.06 + sin(ang) * 0.012), fing, palm)])
			keys.append([4.0, Vector3(-0.15, -0.25, 0.15)])
			tr["arm_r"] = [[0, 0], [0.8, 1], [3.2, 1], [4.0, 0]]
			tr["hand_r"] = keys
			tr["fing_r"] = [[0, fing]]
			tr["palm_r"] = [[0, palm]]
			tr["pole_r"] = [[0, Vector3(-1.0, -0.5, 0.2)]]
			tr["head"] = [[0, Vector3.ZERO], [0.8, Vector3(0.05, -0.15, 0.1)], [3.2, Vector3(0.05, -0.15, 0.1)], [4.0, Vector3.ZERO]]
			tr["look_x"] = [[0, 0], [0.8, 0.5], [3.2, 0.5], [4.0, 0]]
		"tight":
			a["dur"] = 3.0
			tr["hug_tight"] = [[0, 0], [0.7, 1], [2.2, 1], [3.0, 0]]
			tr["shrug"] = [[0, 0], [0.7, 0.1], [2.2, 0.1], [3.0, 0]]
			tr["blink"] = [[0, 0], [0.7, 0.9], [2.0, 0.9], [2.3, 0]]
			tr["smile"] = [[0, 0], [0.7, 0.3], [2.2, 0.3], [3.0, 0]]
		"phone":
			a["dur"] = randf_range(8.0, 13.0)
			var d: float = a["dur"]
			var pr := Vector3(-0.05, -0.05, 0.29)
			var pl := Vector3(0.0, -0.08, 0.27)
			tr["no_hug"] = [[0, 0], [0.6, 1], [d - 0.6, 1], [d, 0]]
			tr["arm_r"] = [[0, 0], [0.9, 1], [d - 0.7, 1], [d, 0]]
			tr["arm_l"] = [[0, 0], [1.1, 1], [d - 0.8, 1], [d, 0]]
			tr["hand_r"] = [[0, Vector3(-0.15, -0.25, 0.2)], [0.9, pr], [d - 0.7, pr], [d, Vector3(-0.15, -0.25, 0.2)]]
			tr["fing_r"] = [[0, Vector3(0.5, 0.2, 1.0)]]
			tr["palm_r"] = [[0, Vector3(0.1, 1.0, -0.5)]]
			tr["pole_r"] = [[0, Vector3(-0.8, -0.8, 0.0)]]
			var kl: Array = [[0, Vector3(0.15, -0.25, 0.2)]]
			var tt := 1.1
			var k := 0
			while tt < d - 0.8:
				kl.append([tt, pl + Vector3(0.0, 0.0, 0.012 if k % 2 == 0 else -0.006)])
				tt += randf_range(0.35, 1.1)
				k += 1
			kl.append([d, Vector3(0.15, -0.25, 0.2)])
			tr["hand_l"] = kl
			tr["fing_l"] = [[0, Vector3(-0.8, -0.1, 0.6)]]
			tr["palm_l"] = [[0, Vector3(0.0, -1.0, 0.0)]]
			tr["pole_l"] = [[0, Vector3(0.8, -0.8, 0.0)]]
			tr["phone"] = [[0, 0], [0.7, 0], [0.9, 1], [d - 0.8, 1], [d - 0.6, 0]]
			tr["head"] = [[0, Vector3.ZERO], [0.9, Vector3(0.35, 0, 0.04)], [d - 0.6, Vector3(0.33, 0, 0.0)], [d, Vector3.ZERO]]
			tr["look_hand"] = [[0, 0], [0.9, 1], [d - 0.6, 1], [d, 0]]
			a["look_side"] = "r"
			if randf() < 0.55:
				var tl := randf_range(2.5, d - 2.5)
				tr["smile"] = [[0, 0], [tl, 0], [tl + 0.3, 0.9], [tl + 1.6, 0.6], [tl + 2.2, 0]]
				tr["squint"] = [[0, 0], [tl, 0], [tl + 0.3, 0.5], [tl + 1.6, 0.3], [tl + 2.2, 0]]
				a["events"] = [[tl + 0.25, "sfx:alice_giggle,-13"]]
		"stretch":
			a["dur"] = 4.0
			for s in ["l", "r"]:
				var sg := 1.0 if s == "l" else -1.0
				tr["arm_" + s] = [[0, 0], [0.9, 1], [2.6, 1], [3.6, 0]]
				tr["hand_" + s] = [[0, Vector3(sg * 0.15, -0.2, 0.2)], [0.9, Vector3(sg * 0.12, 0.78, 0.08)], [2.6, Vector3(sg * 0.14, 0.8, 0.06)], [3.6, Vector3(sg * 0.15, -0.2, 0.2)]]
				tr["fing_" + s] = [[0, Vector3(0, 1, 0)]]
				tr["palm_" + s] = [[0, Vector3(0, 0.4, 1)]]
				tr["pole_" + s] = [[0, Vector3(sg, 0.0, -0.5)]]
			tr["no_hug"] = [[0, 0], [0.5, 1], [3.4, 1], [3.9, 0]]
			tr["chest"] = [[0, Vector3.ZERO], [1.0, Vector3(-0.2, 0, 0)], [2.6, Vector3(-0.2, 0, 0)], [3.6, Vector3.ZERO]]
			tr["head"] = [[0, Vector3.ZERO], [1.0, Vector3(-0.2, 0, 0)], [2.6, Vector3(-0.18, 0, 0.05)], [3.6, Vector3.ZERO]]
			tr["open"] = [[0, 0], [0.8, 0.2], [1.3, 1], [2.2, 1], [2.7, 0]]
			tr["blink"] = [[0, 0], [1.0, 0.95], [2.4, 0.95], [2.7, 0]]
			a["events"] = [[0.8, "sfx:alice_yawn,-10"]]
	return a


func _act_sneeze(with_arm: bool) -> Dictionary:
	"""Two building 'ah's with her head tipping back, then a sharp 'choo!' into her elbow."""
	var a := _act_base("sneeze", "sneeze", 3.4)
	var tr: Dictionary = a["tracks"]
	tr["head"] = [[0, Vector3.ZERO], [0.35, Vector3(-0.12, 0, 0.0)], [0.55, Vector3(-0.08, 0, 0)], [0.95, Vector3(-0.26, 0, 0.04)],
		[1.08, Vector3(-0.3, 0, 0.04)], [1.16, Vector3(0.4, 0.0, -0.05)], [1.4, Vector3(0.3, 0.0, 0.0)], [2.2, Vector3(0.05, 0, 0)], [3.4, Vector3.ZERO]]
	tr["chest"] = [[0, Vector3.ZERO], [0.95, Vector3(-0.12, 0, 0)], [1.08, Vector3(-0.14, 0, 0)], [1.16, Vector3(0.28, 0, 0)], [1.5, Vector3(0.18, 0, 0)], [2.4, Vector3.ZERO]]
	tr["shrug"] = [[0, 0], [1.0, 0.12], [1.16, -0.04], [1.6, 0]]
	tr["open"] = [[0, 0], [0.3, 0.35], [0.5, 0.1], [0.9, 0.55], [1.08, 0.6], [1.12, 0.0]]
	tr["squint"] = [[0, 0], [0.3, 0.4], [0.9, 0.9]]
	tr["blink"] = [[0, 0], [0.95, 0.6], [1.1, 1.0], [1.6, 1.0], [1.9, 0.0]]
	tr["pucker"] = [[0, 0], [1.1, 0], [1.13, 0.6], [1.3, 0.0]]
	tr["frown"] = [[0, 0], [1.6, 0.0], [2.0, 0.35], [3.0, 0.2], [3.4, 0]]
	if with_arm:
		# sneeze into the crook of her right elbow
		var elbow_pt := Vector3(0.03, 0.2, 0.2)
		tr["arm_r"] = [[0, 0], [0.7, 0.3], [1.05, 1], [1.7, 1], [2.4, 0]]
		tr["hand_r"] = [[0, Vector3(-0.17, -0.25, 0.1)], [1.05, Vector3(0.17, 0.25, 0.17)], [1.7, Vector3(0.17, 0.24, 0.17)], [2.4, Vector3(-0.17, -0.25, 0.1)]]
		tr["fing_r"] = [[0, Vector3(0, -1, 0)], [1.05, Vector3(1, 0.2, -0.3)]]
		tr["palm_r"] = [[0, Vector3(1, 0, 0)], [1.05, Vector3(0, -1, 0)]]
		tr["pole_r"] = [[0, Vector3(-0.3, -0.2, 1.0)]]
		a["frame_r"] = "Chest"
		var _unused := elbow_pt
	a["events"] = [[0.1, "sfx:alice_sneeze_%d,-6" % (randi() % 2)], [1.12, "dip:0.9"], [2.75, "sniffle"]]
	return a
