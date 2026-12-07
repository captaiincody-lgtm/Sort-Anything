class_name AssetHelper
extends RefCounted

## Utility helpers for loading Blender .glb models & crisp nearest-neighbor pixel materials.


static func make_pixel_material(tex_path: String, roughness: float = 0.65, uv_scale: Vector3 = Vector3.ONE, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if ResourceLoader.exists(tex_path):
		var tex: Texture2D = load(tex_path)
		mat.albedo_texture = tex
		if emission_energy > 0.0:
			mat.emission_enabled = true
			mat.emission_texture = tex
			mat.emission_energy_multiplier = emission_energy
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = roughness
	mat.uv1_scale = uv_scale
	return mat


static func enforce_nearest_filter(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					mi.set_surface_override_material(s, dup)
	for child in node.get_children():
		enforce_nearest_filter(child)


static func instantiate_glb(glb_path: String, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(glb_path):
		push_warning("AssetHelper: Missing GLB at %s" % glb_path)
		return Node3D.new()
	var packed := load(glb_path) as PackedScene
	if not packed:
		return Node3D.new()
	var inst := packed.instantiate() as Node3D
	inst.scale = scale_vec
	enforce_nearest_filter(inst)
	return inst


static func extract_first_mesh(glb_path: String, fallback_tex_path: String = "") -> Mesh:
	if not ResourceLoader.exists(glb_path):
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 0.04, 0.08)
		return box
	var packed := load(glb_path) as PackedScene
	if not packed:
		return BoxMesh.new()
	var inst := packed.instantiate()
	var found := _find_mesh_recursive(inst)
	var out_mesh: Mesh = null
	if found and found.mesh:
		out_mesh = found.mesh.duplicate() as Mesh
		for s in range(out_mesh.get_surface_count()):
			var mat := out_mesh.surface_get_material(s)
			if mat is StandardMaterial3D:
				var sm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				if fallback_tex_path != "" and sm.albedo_texture == null and ResourceLoader.exists(fallback_tex_path):
					sm.albedo_texture = load(fallback_tex_path)
				out_mesh.surface_set_material(s, sm)
			elif fallback_tex_path != "":
				out_mesh.surface_set_material(s, make_pixel_material(fallback_tex_path, 0.35))
	inst.free()
	if out_mesh == null:
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 0.04, 0.08)
		return box
	return out_mesh


static func _find_mesh_recursive(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node as MeshInstance3D
	for c in node.get_children():
		var res := _find_mesh_recursive(c)
		if res != null:
			return res
	return null
