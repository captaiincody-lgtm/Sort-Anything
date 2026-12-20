class_name ButtonTin
extends StaticBody3D

## A round blue cookie tin full of buttons (of course it's buttons). [E] tips it out.

var capacity := 520
const LID_POS := Vector3(0.405, 0.023, -0.053)
const LAYER := 17
var visible_top := 5 * LAYER
var poured := false
var _body: Node3D
var _lid: Node3D
var _tip_t := -1.0


func build(body: Node3D, lid: Node3D) -> void:
	collision_layer = 1 | 4
	set_meta("button_tin", true)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.2
	cyl.height = 0.2
	cs.shape = cyl
	cs.position.y = 0.1
	add_child(cs)
	_body = body
	add_child(body)
	_lid = lid
	if lid:
		add_child(lid)
		lid.position = LID_POS
		lid.rotation = Vector3(0.0, 0.6, 0.0)


func top_point(rng: RandomNumberGenerator, slot: int) -> Vector3:
	# Stagger real buttons in five shallow layers, leaving the rolled edge clear.
	var layer := slot / LAYER
	var i := slot % LAYER
	var r := 0.0 if i == 0 else (0.066 if i <= 5 else 0.134)
	var a := layer * 0.75 + TAU * i / (5.0 if i <= 5 else 11.0)
	return global_position + Vector3(cos(a) * r, 0.037 + 0.031 * layer + rng.randf_range(0, 0.006), sin(a) * r)


func spill_point(rng: RandomNumberGenerator) -> Vector3:
	# a fan-shaped heap in front of the tin (its local +Z)
	var fwd := global_basis.z.normalized()
	var side := global_basis.x.normalized()
	var d := rng.randf_range(0.25, 0.95)
	var w := (rng.randf() - 0.5) * (0.25 + d * 0.9)
	var base := global_position + fwd * d + side * w
	var h := 0.09 * (1.0 - absf(d - 0.55) / 0.45) * (1.0 - absf(w) / (0.15 + d * 0.45)) * rng.randf()
	return Vector3(base.x, maxf(0.0, h), base.z)


func refresh() -> void:
	if poured and _body:
		_body.rotation = Vector3(PI * 0.5, 0, 0)
		_body.position = Vector3(0, 0.19, -0.02)


func tip() -> void:
	_tip_t = 0.0


func _process(delta: float) -> void:
	if _tip_t < 0.0 or _body == null:
		return
	_tip_t += delta
	var u := clampf(_tip_t / 0.45, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	_body.rotation = Vector3(PI * 0.5 * e, 0, 0)
	_body.position = Vector3(0, 0.19 * e, -0.02 * e)
	if u >= 1.0:
		_tip_t = -1.0
