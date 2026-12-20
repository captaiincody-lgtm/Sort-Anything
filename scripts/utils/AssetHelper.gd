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


## One nearest-filtered copy per source material, shared by every instance of the model.
## (A copy per instance made every vial, candy and prop its own material: slow to build and
## impossible for the renderer to batch.)
static var _nearest_cache := {}


static func nearest_material(mat: Material) -> Material:
	if not (mat is StandardMaterial3D):
		return mat
	var sm := mat as StandardMaterial3D
	if sm.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST:
		return sm
	var key := sm.get_instance_id()
	var cached: StandardMaterial3D = _nearest_cache.get(key)
	if cached == null:
		cached = sm.duplicate() as StandardMaterial3D
		cached.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_nearest_cache[key] = cached
		cached.set_meta("_nearest_src", sm)  # keeps the source alive so its id can't be reused
	return cached


static func enforce_nearest_filter(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D and (mat as StandardMaterial3D).texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST:
					mi.set_surface_override_material(s, nearest_material(mat))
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


## A static GLB (only meshes, no skeletons or animation) flattened into one mesh with one surface per
## material, built once per path. One draw per material instead of one per Blender object: worth it
## for props that appear hundreds of times (potion vials).
static var _merged_cache := {}


static func merged_mesh(glb_path: String) -> Mesh:
	if _merged_cache.has(glb_path):
		return _merged_cache[glb_path]
	var packed := load(glb_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	var tools := {}   # material -> SurfaceTool
	var mats := {}
	var order: Array = []
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.skeleton != NodePath() and mi.skin != null:
			continue
		var xf := Transform3D()
		var n: Node = mi
		while n != inst and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		for si in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := nearest_material(mi.get_active_material(si))
			var key := mat.get_instance_id() if mat else 0
			if not tools.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[key] = st
				mats[key] = mat
				order.append(key)
			(tools[key] as SurfaceTool).append_from(mi.mesh, si, xf)
	inst.free()
	var out := ArrayMesh.new()
	for key in order:
		var st: SurfaceTool = tools[key]
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mats[key])
	_merged_cache[glb_path] = out
	return out


static func instantiate_merged(glb_path: String, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	var root := Node3D.new()
	root.scale = scale_vec
	var mesh := merged_mesh(glb_path) if ResourceLoader.exists(glb_path) else null
	if mesh == null:
		return root
	var mi := MeshInstance3D.new()
	mi.name = "Merged"
	mi.mesh = mesh
	root.add_child(mi)
	return root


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
