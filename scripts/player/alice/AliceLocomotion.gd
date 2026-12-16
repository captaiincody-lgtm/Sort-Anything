class_name AliceLocomotion
extends RefCounted
## Procedural standing body for Alice: 8-way walk / jog / run, backpedal, strafe, crouch-walk,
## turn-in-place stepping, jump (take-off, tuck, fall, landing squash) and a relaxed idle stance
## with weight shifts and breathing. Feet are placed with two-bone IK so they plant on the floor.
##
## Works in skeleton space (Alice faces +Z, her left is +X). See AliceRig for axis conventions.

const STAND_HIP_DROP := 0.018      # slight knee softness when standing
const FOOT_HALF_WIDTH := 0.112
const TOE_LEN := 0.15               # ankle -> ball of foot, for heel-raise lift
const STEP_TIME := 0.26

var rig: AliceRig
var bi := {}

# ── smoothed inputs ──
var speed := 0.0
var dir := Vector3(0, 0, 1)
var run_w := 0.0
var gait_w := 0.0
var phase := 0.0
var crouch := 0.0
var lower_yaw := 0.0
var accel := Vector3.ZERO
var prev_vel := Vector3.ZERO
var lean_fwd := 0.0
var lean_side := 0.0

# ── airborne / landing ──
var air_w := 0.0
var air_t := 0.0
var vy_s := 0.0
var land_y := 0.0
var land_v := 0.0            # (legacy impulse, still honoured for small dips)
var land_t := 9.0
var land_depth := 0.0
var land_arm := 0.0
var takeoff_t := 1.0
var was_grounded := true
var last_air_vy := 0.0

# ── idle life ──
var t := 0.0
var exertion := 0.0          # rises while running, makes breathing heavier
var weight_side := 1.0
var weight_shift := 0.0
var weight_timer := 4.0
var sway_seed := 0.0

# ── planted feet (world space) ──
var feet := [
	{"pos": Vector3.ZERO, "yaw": 0.0, "step": -1.0, "from": Vector3.ZERO, "to": Vector3.ZERO, "from_yaw": 0.0, "to_yaw": 0.0, "lift": 0.05},
	{"pos": Vector3.ZERO, "yaw": 0.0, "step": -1.0, "from": Vector3.ZERO, "to": Vector3.ZERO, "from_yaw": 0.0, "to_yaw": 0.0, "lift": 0.05},
]
var planted := false
var last_stepper := 1
var last_root_world := Vector3.ZERO

# Exposed for other layers (hair, mannerisms)
var pelvis_offset := Vector3.ZERO
var chest_lean := Vector2.ZERO
var is_stepping := false
var landing_amount := 0.0


func _init(r: AliceRig) -> void:
	rig = r
	for n in ["Hips", "Spine", "Chest", "Neck", "Head", "Clavicle.L", "Clavicle.R",
			"UpperArm.L", "Forearm.L", "Hand.L", "UpperArm.R", "Forearm.R", "Hand.R",
			"Thigh.L", "Shin.L", "Foot.L", "Thigh.R", "Shin.R", "Foot.R"]:
		bi[n] = r.b(n)
	sway_seed = randf() * 100.0


func reset_planting() -> void:
	planted = false


func add_dip(depth: float) -> void:
	"""Bend the knees by `depth` metres (landings, the 'choo!' of a sneeze…)."""
	var current := -land_y
	land_depth = clampf(maxf(depth, current), 0.0, 0.24)
	land_t = 0.0 if current < 0.002 else 0.12 * clampf(current / maxf(land_depth, 0.001), 0.0, 1.0)


func _cadence(spd: float) -> float:
	# cycles (two steps) per second
	if spd < 1.4:
		return lerpf(0.72, 0.92, spd / 1.4)
	if spd < 4.6:
		return lerpf(0.92, 1.38, (spd - 1.4) / 3.2)
	return lerpf(1.38, 1.6, clampf((spd - 4.6) / 3.0, 0.0, 1.0))


func update(ctx: Dictionary) -> void:
	"""ctx: dt, vel (skeleton-space horizontal velocity, full scale), grounded, vy, crouch,
	skel_xform (Skeleton3D global transform), allow_steps"""
	var dt: float = ctx["dt"]
	t += dt
	var vel: Vector3 = ctx["vel"]
	var grounded: bool = ctx["grounded"]
	var vy: float = ctx["vy"]
	crouch = AliceRig.damp(crouch, float(ctx["crouch"]), 12.0, dt)
	var skel_xf: Transform3D = ctx["skel_xform"]

	# ── speed & direction ──
	var raw_speed := Vector2(vel.x, vel.z).length()
	speed = AliceRig.damp(speed, raw_speed, 10.0, dt)
	if raw_speed > 0.15:
		var want := Vector3(vel.x, 0.0, vel.z).normalized()
		dir = dir.slerp(want, 1.0 - exp(-14.0 * dt)).normalized() if dir.dot(want) > -0.95 else want
	var acc_raw := (vel - prev_vel) / maxf(dt, 0.001)
	prev_vel = vel
	accel = AliceRig.damp_v(accel, acc_raw, 6.0, dt)
	run_w = AliceRig.damp(run_w, smoothstep(2.6, 6.4, raw_speed) * (1.0 - crouch * 0.85), 5.0, dt)
	var moving_target := smoothstep(0.12, 0.85, raw_speed) if grounded else gait_w
	gait_w = AliceRig.damp(gait_w, moving_target, 9.0 if moving_target > gait_w else 7.0, dt)
	exertion = clampf(exertion + dt * (0.06 * run_w * gait_w - 0.025), 0.0, 1.0)

	var back := clampf(-dir.z, 0.0, 1.0)
	var lateral := absf(dir.x)
	# Lower-body twist toward the travel direction when strafing (feet run "diagonally", chest stays forward)
	var twist_target := 0.0
	if gait_w > 0.05 and lateral > 0.2:
		var heading := atan2(dir.x, absf(dir.z) + 0.001)   # + = toward her left
		var fwd_sign := 1.0 if dir.z >= -0.15 else -1.0
		twist_target = clampf(heading * 0.55 * fwd_sign, -0.62, 0.62) * gait_w * (1.0 - crouch * 0.4)
	lower_yaw = AliceRig.damp(lower_yaw, twist_target, 7.0, dt)

	# ── cadence & stride ──
	var f := _cadence(speed) * (1.0 + 0.22 * lateral + 0.18 * back) * lerpf(1.0, 1.15, crouch)
	phase = fposmod(phase + f * dt, 1.0)
	var beta := lerpf(0.62, 0.34, run_w)            # stance fraction (running has flight)
	var stance_dist := speed * beta / maxf(f, 0.3)
	var max_range := lerpf(0.36, 0.48, run_w) * (1.0 - 0.38 * lateral) * (1.0 - 0.22 * back) * lerpf(1.0, 0.75, crouch)
	var half_range := minf(stance_dist * 0.5, max_range) * gait_w

	# Direction of travel in the (twisted) lower-body frame
	var d_hip := dir.rotated(Vector3.UP, -lower_yaw)
	var lift := lerpf(0.075, 0.20, run_w) * lerpf(1.0, 0.75, crouch)

	# ── airborne ──
	if not grounded:
		air_t += dt
		last_air_vy = vy   # the controller zeroes vy on the landing frame, so remember it
	var in_air := (not grounded) and air_t > 0.05
	air_w = AliceRig.damp(air_w, 1.0 if in_air else 0.0, 14.0 if in_air else 30.0, dt)
	vy_s = AliceRig.damp(vy_s, vy, 10.0, dt)
	if grounded and not was_grounded:
		var impact := clampf(-last_air_vy / 6.0, 0.0, 1.0) if air_t > 0.12 else 0.0
		add_dip(lerpf(0.04, 0.16, impact) * (0.35 + 0.65 * smoothstep(0.1, 0.45, air_t)))
		land_arm = maxf(land_arm, impact)
		air_t = 0.0
	if not grounded and was_grounded and vy > 0.5:
		takeoff_t = 0.0
	takeoff_t += dt
	if grounded:
		air_t = 0.0
	was_grounded = grounded
	# Landing: knees give over ~0.12 s, then she straightens back up with a tiny overshoot.
	if land_v < -0.01:
		add_dip(-land_v * 0.05)
		land_v = 0.0
	land_t += dt
	var shape := 0.0
	if land_t < 0.12:
		shape = sin(land_t / 0.12 * PI * 0.5)
	elif land_t < 0.58:
		var u := (land_t - 0.12) / 0.46
		shape = (1.0 - u * u * (3.0 - 2.0 * u)) - 0.1 * sin(u * PI)
	land_y = -land_depth * shape
	land_arm = AliceRig.damp(land_arm, 0.0, 3.0, dt)
	landing_amount = clampf(-land_y / 0.2, 0.0, 1.0)

	# ── idle weight shifts ──
	weight_timer -= dt
	if weight_timer <= 0.0:
		weight_timer = randf_range(5.0, 12.0)
		weight_side = -weight_side if randf() < 0.8 else weight_side
	var idle_w := (1.0 - gait_w) * (1.0 - air_w) * (1.0 - crouch)
	weight_shift = AliceRig.damp(weight_shift, weight_side * idle_w, 1.3, dt)

	# ── pelvis ──
	var c2 := cos(TAU * 2.0 * (phase - beta * 0.5))
	var walk_bob := 0.020 * c2 * (1.0 - run_w)
	var run_bob := -0.032 * c2 * run_w - 0.035 * run_w
	var crouch_h := float(ctx.get("crouch_hips", 0.62))
	var base_h: float = lerpf(rig.rpos("Hips").y - STAND_HIP_DROP, crouch_h, crouch)
	var sway := 0.022 * (1.0 - run_w) * gait_w * sin(TAU * (phase - beta * 0.5 + 0.25)) * (1.0 - crouch * 0.5)
	var breath_rate := lerpf(0.26, 0.55, exertion)
	var breath := sin(t * TAU * breath_rate)
	var hips_y := base_h + (walk_bob + run_bob) * gait_w + land_y - absf(weight_shift) * 0.012 - air_w * 0.0
	pelvis_offset = Vector3(sway + weight_shift * 0.032, hips_y - rig.rpos("Hips").y, -0.01 * crouch)
	var hips_rest: Vector3 = rig.rpos("Hips")
	rig.sk.set_bone_pose_position(bi["Hips"], hips_rest + pelvis_offset)

	var osc := cos(TAU * (phase - (1.0 + beta) * 0.5))
	var pel_yaw := lower_yaw - lerpf(0.07, 0.13, run_w) * osc * gait_w * (1.0 - lateral * 0.5)
	var pel_roll := -0.05 * osc * gait_w * (1.0 - run_w * 0.6) + weight_shift * 0.055
	var pel_pitch := 0.06 * run_w * gait_w + 0.22 * crouch - 0.04 * back * gait_w + landing_amount * 0.10
	rig.rotate_euler(bi["Hips"], Vector3(pel_pitch, pel_yaw, pel_roll))

	# ── spine & chest (counter-rotate so the chest keeps facing forward) ──
	lean_fwd = AliceRig.damp(lean_fwd, clampf(accel.z * 0.018, -0.1, 0.14) + run_w * gait_w * 0.10 - back * gait_w * 0.05, 5.0, dt)
	lean_side = AliceRig.damp(lean_side, clampf(-accel.x * 0.012 - dir.x * speed * 0.012 * gait_w, -0.12, 0.12), 5.0, dt)
	var counter := -pel_yaw
	var spine_pitch := lean_fwd * 0.5 + 0.10 * crouch + breath * 0.006 - landing_amount * 0.02
	var chest_pitch := lean_fwd * 0.5 + 0.06 * crouch - breath * lerpf(0.010, 0.022, exertion) + landing_amount * 0.12
	rig.rotate_euler(bi["Spine"], Vector3(spine_pitch, counter * 0.45, lean_side * 0.5 - pel_roll * 0.5), bi["Hips"])
	rig.rotate_euler(bi["Chest"], Vector3(chest_pitch, counter * 0.55, lean_side * 0.5 - pel_roll * 0.45), bi["Spine"])
	chest_lean = Vector2(lean_side, lean_fwd)
	# breathing in the shoulders
	var shrug := breath * lerpf(0.012, 0.03, exertion)
	rig.rotate(bi["Clavicle.L"], Vector3.BACK, shrug, bi["Chest"])
	rig.rotate(bi["Clavicle.R"], Vector3.BACK, -shrug, bi["Chest"])

	# ── legs ──
	var root_yaw := _world_yaw(skel_xf)
	var allow_steps: bool = ctx.get("allow_steps", true)
	_update_feet(dt, d_hip, half_range, beta, lift, skel_xf, root_yaw, idle_w, allow_steps, grounded)

	# ── arms (FK swing; mannerisms may IK over this later) ──
	var arm_amp := lerpf(0.42, 0.95, run_w) * gait_w * (1.0 - 0.55 * lateral) * (1.0 - 0.5 * crouch)
	var swing_l := -arm_amp * osc
	var swing_r := arm_amp * osc
	var sprint_w := smoothstep(0.55, 0.95, run_w) * gait_w
	var elbow := lerpf(0.2, 0.36, gait_w) + 0.62 * sprint_w + 0.3 * crouch
	var abd := 0.09 + 0.06 * run_w * gait_w + 0.06 * lateral * gait_w + 0.12 * crouch
	# airborne arms: rise forward on the way up, spread for balance coming down
	var rising := clampf(vy_s / 4.0, 0.0, 1.0)
	var falling := clampf(-vy_s / 5.0, 0.0, 1.0)
	var air_flex := air_w * (0.55 * rising + 0.15 * falling)
	var air_abd := air_w * (0.22 * rising + 0.62 * falling)
	var land_flex := land_arm * 0.4 + landing_amount * 0.35
	for side in [1.0, -1.0]:
		var ua: int = bi["UpperArm.L"] if side > 0 else bi["UpperArm.R"]
		var fa: int = bi["Forearm.L"] if side > 0 else bi["Forearm.R"]
		var ha: int = bi["Hand.L"] if side > 0 else bi["Hand.R"]
		var swing: float = swing_l if side > 0 else swing_r
		var flex := 0.05 + swing + air_flex + land_flex + 0.25 * crouch
		rig.rotate(ua, Vector3.RIGHT, -flex, bi["Chest"])                 # forward swing
		rig.rotate(ua, Vector3.BACK, side * (abd + air_abd), bi["Chest"])  # out to the side
		rig.rotate(ua, Vector3.UP, side * 0.12, bi["Chest"])               # elbows slightly back, palms in
		var el := elbow + maxf(0.0, swing) * lerpf(0.75, 0.55, sprint_w) - maxf(0.0, -swing) * 0.25 + air_w * 0.35 + breath * 0.01
		var cl: int = bi["Clavicle.L"] if side > 0 else bi["Clavicle.R"]
		rig.rotate(cl, Vector3.UP, -side * swing * 0.12, bi["Chest"])  # shoulder follows the swing
		rig.rotate(fa, Vector3.RIGHT, -el, ua)
		rig.rotate(ha, Vector3.BACK, side * 0.10, fa)                    # relaxed wrist
		rig.rotate(ha, Vector3.RIGHT, -0.12 - 0.1 * run_w, fa)

	# ── neck & head: keep the face level and forward (look layers add on top later) ──
	var head_bob := (walk_bob * 1.5 + run_bob * 0.6) * gait_w
	rig.rotate_euler(bi["Neck"], Vector3(-chest_pitch * 0.4 - spine_pitch * 0.3 - pel_pitch * 0.3, -counter * 0.5, -lean_side * 0.4), bi["Chest"])
	_level_head(head_bob)


func _level_head(bob: float) -> void:
	# Absolute: head upright and facing straight ahead, with a hint of gait bob.
	var h: int = bi["Head"]
	var rest_b: Basis = (rig.rest_global[h] as Transform3D).basis
	rig.set_global_basis(h, Basis(Vector3.RIGHT, -bob * 1.2) * rest_b)


func _world_yaw(xf: Transform3D) -> float:
	var fwd := xf.basis * Vector3.BACK
	return atan2(fwd.x, fwd.z)


func _foot_home(side: float, yaw: float) -> Vector3:
	var hips: Vector3 = rig.sk.get_bone_pose_position(bi["Hips"])
	var p := Vector3(side * lerpf(FOOT_HALF_WIDTH, 0.16, crouch), rig.ankle_rest_height, -0.012)
	p = p.rotated(Vector3.UP, yaw)
	return Vector3(p.x + hips.x * 0.35, p.y, p.z + hips.z)


func _update_feet(dt: float, d_hip: Vector3, half_range: float, beta: float, lift: float,
		skel_xf: Transform3D, root_yaw: float, idle_w: float, allow_steps: bool, grounded: bool) -> void:
	var inv := skel_xf.affine_inverse()
	var root_world := skel_xf.origin
	var teleported := root_world.distance_to(last_root_world) > 0.7
	last_root_world = root_world
	var gait_mode := gait_w > 0.06 or air_w > 0.3 or not grounded
	is_stepping = false

	for li in 2:
		var side := 1.0 if li == 0 else -1.0
		var u := fposmod(phase + (0.0 if li == 0 else 0.5), 1.0)
		var home := _foot_home(side, lower_yaw * 0.7)
		var off := 0.0
		var h := 0.0
		var pitch := 0.0
		if u < beta:
			var p := u / beta
			off = lerpf(1.0, -1.0, p)
			# heel strike (toes up) -> flat -> heel raise / toe off
			pitch = lerpf(-0.18, 0.0, smoothstep(0.0, 0.2, p)) * (1.0 - run_w * 0.6)
			var toe_off := smoothstep(0.7, 1.0, p)
			pitch += toe_off * lerpf(0.45, 0.7, run_w)
		else:
			var q := (u - beta) / (1.0 - beta)
			off = lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, q))
			var shape := pow(q, lerpf(1.0, 0.65, run_w))
			h = lift * sin(PI * clampf(shape, 0.0, 1.0))
			pitch = lerpf(0.55, -0.12, smoothstep(0.0, 0.7, q)) * lerpf(0.6, 1.0, run_w)
		var gait_target := home + d_hip * off * half_range + Vector3(0, h * gait_w, 0)
		gait_target.y += TOE_LEN * sin(maxf(pitch, 0.0)) * 0.55 * gait_w
		pitch *= gait_w

		# Idle stance: the leg NOT carrying weight relaxes (knee soft, heel up a touch, foot a bit forward)
		var free := clampf(-weight_shift * side, 0.0, 1.0)
		var stance_target := home + Vector3(side * 0.01, free * 0.012, free * 0.05)
		var stance_pitch := free * 0.16

		var target := gait_target
		var foot_pitch := pitch
		var foot_yaw := lower_yaw * 0.8 + side * 0.08   # toes slightly out
		var fd: Dictionary = feet[li]
		if not gait_mode and allow_steps:
			if not planted or teleported:
				fd["pos"] = skel_xf * stance_target
				fd["yaw"] = root_yaw + side * 0.08
				fd["step"] = -1.0
			# planted foot in skeleton space
			var planted_local: Vector3 = inv * (fd["pos"] as Vector3)
			var planted_yaw: float = float(fd["yaw"]) - root_yaw
			if float(fd["step"]) >= 0.0:
				fd["step"] = float(fd["step"]) + dt / STEP_TIME
				var s := clampf(float(fd["step"]), 0.0, 1.0)
				var e := smoothstep(0.0, 1.0, s)
				fd["pos"] = (fd["from"] as Vector3).lerp(fd["to"] as Vector3, e)
				fd["yaw"] = lerp_angle(float(fd["from_yaw"]), float(fd["to_yaw"]), e)
				planted_local = inv * (fd["pos"] as Vector3)
				planted_local.y = stance_target.y + float(fd["lift"]) * sin(PI * s)
				planted_yaw = float(fd["yaw"]) - root_yaw
				is_stepping = true
				if s >= 1.0:
					fd["step"] = -1.0
			target = Vector3(planted_local.x, stance_target.y, planted_local.z)
			if float(fd["step"]) >= 0.0:
				target.y = planted_local.y
			foot_pitch = stance_pitch
			foot_yaw = wrapf(planted_yaw, -PI, PI)
		else:
			# keep the plant memory fresh so stopping settles from where the feet actually are
			fd["pos"] = skel_xf * Vector3(gait_target.x, stance_target.y, gait_target.z)
			fd["yaw"] = root_yaw + foot_yaw
			fd["step"] = -1.0

		# Airborne legs: tuck on the way up, reach down on the way down
		if air_w > 0.01:
			var hips_now: Vector3 = rig.sk.get_bone_pose_position(bi["Hips"])
			var rising := clampf(vy_s / 4.0, 0.0, 1.0)
			var asym := 0.08 * side
			var reach := lerpf(0.78, 0.52, rising) - asym * rising
			var air_target := Vector3(side * 0.12, hips_now.y - (rig.thigh_len + rig.shin_len) * reach, hips_now.z + lerpf(0.04, 0.16, rising) + asym * 0.6)
			target = target.lerp(air_target, air_w)
			foot_pitch = lerpf(foot_pitch, lerpf(0.35, 0.55, rising), air_w)
		var th: int = bi["Thigh.L"] if li == 0 else bi["Thigh.R"]
		var sh: int = bi["Shin.L"] if li == 0 else bi["Shin.R"]
		var ft: int = bi["Foot.L"] if li == 0 else bi["Foot.R"]
		var knee_pole := Vector3(side * lerpf(0.12, 0.55, crouch), 0.0, 1.0).rotated(Vector3.UP, foot_yaw * 0.6)
		rig.solve_two_bone(th, sh, ft, target, knee_pole)
		var rest_fb: Basis = (rig.rest_global[ft] as Transform3D).basis
		rig.set_global_basis(ft, Basis(Vector3.UP, foot_yaw) * Basis(Vector3.RIGHT, foot_pitch) * rest_fb)

	planted = not gait_mode
	if not gait_mode and allow_steps:
		_maybe_start_step(skel_xf, root_yaw)


func _maybe_start_step(skel_xf: Transform3D, root_yaw: float) -> void:
	"""Turn-in-place & settle steps: when a planted foot drifts too far from where it belongs
	(because she turned or slid), pick it up and put it back under her."""
	if float(feet[0]["step"]) >= 0.0 or float(feet[1]["step"]) >= 0.0:
		return
	var inv := skel_xf.affine_inverse()
	var worst := -1
	var worst_err := 0.0
	for li in 2:
		var side := 1.0 if li == 0 else -1.0
		var home := _foot_home(side, 0.0)
		var p: Vector3 = inv * (feet[li]["pos"] as Vector3)
		var pos_err := Vector2(p.x - home.x, p.z - home.z).length()
		var yaw_err := absf(wrapf(float(feet[li]["yaw"]) - (root_yaw + side * 0.08), -PI, PI))
		var err := pos_err / 0.16 + yaw_err / 0.55
		if li == last_stepper:
			err *= 0.85 # prefer alternating feet
		if err > worst_err:
			worst_err = err
			worst = li
	if worst >= 0 and worst_err > 1.0:
		var side := 1.0 if worst == 0 else -1.0
		var fd: Dictionary = feet[worst]
		fd["from"] = fd["pos"]
		fd["from_yaw"] = fd["yaw"]
		fd["to"] = skel_xf * _foot_home(side, 0.0)
		fd["to_yaw"] = root_yaw + side * 0.08
		fd["lift"] = 0.045
		fd["step"] = 0.0
		last_stepper = worst
