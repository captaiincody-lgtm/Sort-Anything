@static_unload
class_name PotionLiquid
extends MeshInstance3D

## A liquid shell with a volume of instanced spheres in its local coordinate system.
## All bottles share one sphere batch. Only the fill, motion and profile vary.
static var _batch: MultiMesh
static var _bubble_materials := {}
var surface := ShaderMaterial.new()
var bubbles := MultiMeshInstance3D.new()


func _init(info: Dictionary, capacity: int, phase: float) -> void:
	var bottom: float = info.get("liq_y_min", .139)
	var top: float = info.get("liq_y_max", .788)
	var span := top - bottom
	mesh = PotionCatalog.profile(info)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	surface.shader = preload("res://assets/shaders/potion_liquid.gdshader")
	PotionCatalog.configure_liquid(surface, info, bottom, top)
	surface.set_shader_parameter("max_layers", capacity)
	material_override = surface

	if not _batch:
		_batch = _make_batch()
	var path: String = info["liquid_glb"]
	if not _bubble_materials.has(path):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://assets/shaders/potion_bubbles.gdshader")
		mat.set_shader_parameter("inner_radius", surface.get_shader_parameter("inner_radius"))
		_bubble_materials[path] = mat
	bubbles.name = "AirPockets"
	bubbles.multimesh = _batch
	bubbles.material_override = _bubble_materials[path]
	bubbles.cast_shadow = SHADOW_CASTING_SETTING_OFF
	bubbles.position.y = bottom
	bubbles.scale = Vector3.ONE * span
	bubbles.visibility_range_end = 14.0 * span
	add_child(bubbles)
	set_phase(phase)
	set_fill(0.0)


static func _make_batch() -> MultiMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 7
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = sphere
	batch.instance_count = 38
	batch.custom_aabb = AABB(Vector3(-.7, 0, -.7), Vector3(1.4, 1, 1.4))
	for i in batch.instance_count:
		# Stratify the full cross section, including the far side and center.
		var angle := i * 2.399963
		var radius := sqrt(fposmod(i * .44721 + .16, 1.0))
		var anchor := Vector3(cos(angle) * radius, fposmod(i * .56984 + .04, 1.0), sin(angle) * radius)
		var size := fposmod(i * .754878 + .23, 1.0)
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, anchor))
		# Mirror the rest position for the vertex stage, which runs before the instance transform.
		batch.set_instance_custom_data(i, Color(anchor.x, anchor.y, anchor.z, size))
	return batch


func set_phase(value: float) -> void:
	surface.set_shader_parameter("phase", value)
	bubbles.set_instance_shader_parameter("phase", value)


func set_fill(fraction: float) -> void:
	visible = fraction > .001
	surface.set_shader_parameter("fill_fraction", fraction)
	bubbles.set_instance_shader_parameter("fill_fraction", fraction)


func set_tilt(tilt: Vector2) -> void:
	surface.set_shader_parameter("slosh_tilt", tilt)
	bubbles.set_instance_shader_parameter("slosh_tilt", tilt)
