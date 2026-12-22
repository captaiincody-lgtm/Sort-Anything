class_name MatchGlow
extends MeshInstance3D

## A pulsing glow frame around a box, shown on whatever takes what Alice is holding
## (the aquarium exhibit for a fish in the net basket, the button drawer for buttons in hand).
##
##   var g := MatchGlow.make(Vector3(1.9, 1.24, 0.9)); tank.add_child(g); g.position = ...
##   g.set_on(true, fish_color)

const SHADER := preload("res://assets/shaders/match_glow.gdshader")

var _mat: ShaderMaterial
var _target := 0.0
var _level := 0.0


static func make(size: Vector3, edge_width := 0.035, face_fill := 0.12) -> MatchGlow:
	var g := MatchGlow.new()
	var box := BoxMesh.new()
	box.size = size
	g.mesh = box
	g._mat = ShaderMaterial.new()
	g._mat.shader = SHADER
	g._mat.set_shader_parameter("half_size", size * 0.5)
	g._mat.set_shader_parameter("edge_width", edge_width)
	g._mat.set_shader_parameter("face_fill", face_fill)
	g._mat.set_shader_parameter("strength", 0.0)
	g.material_override = g._mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	g.name = "MatchGlow"
	g.visible = false
	return g


func set_on(on: bool, color := Color(1.0, 0.85, 0.4), strength := 1.0) -> void:
	_target = strength if on else 0.0
	if on:
		_mat.set_shader_parameter("tint", color)
	set_process(true)


func is_on() -> bool:
	return _target > 0.0


func _process(delta: float) -> void:
	_level = move_toward(_level, _target, delta * 4.0)
	_mat.set_shader_parameter("strength", _level)
	visible = _level > 0.001
	if _level == _target:
		set_process(false)
