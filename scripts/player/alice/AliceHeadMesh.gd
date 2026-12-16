class_name AliceHeadMesh
extends RefCounted
## Editable copy of Alice's head mesh (face + hair). AliceHair edits skin weights, AliceFace adds
## blend shapes and new surfaces (mouth, teeth, tongue, blush); commit() rebuilds the mesh once.

var head: MeshInstance3D
var skin: Skin
var surfaces: Array = []          # each: {arrays, blends (Array of shape arrays), material, prim, name}
var shape_names: Array[String] = []
var _new_shapes: Dictionary = {}  # name -> {surface_idx -> PackedVector3Array of shape positions}


static func extract(mi: MeshInstance3D) -> AliceHeadMesh:
	var d := AliceHeadMesh.new()
	d.head = mi
	d.skin = mi.skin
	var mesh := mi.mesh as ArrayMesh
	for i in mesh.get_blend_shape_count():
		d.shape_names.append(str(mesh.get_blend_shape_name(i)))
	for s in mesh.get_surface_count():
		var mat := mi.get_surface_override_material(s)
		if mat == null:
			mat = mesh.surface_get_material(s)
		d.surfaces.append({
			"arrays": mesh.surface_get_arrays(s),
			"blends": mesh.surface_get_blend_shape_arrays(s),
			"material": mat,
			"prim": mesh.surface_get_primitive_type(s),
			"name": mat.resource_name if mat else "",
		})
	return d


func bind_index(bone_name: String) -> int:
	for i in skin.get_bind_count():
		if str(skin.get_bind_name(i)) == bone_name:
			return i
	return -1


func verts(s: int) -> PackedVector3Array:
	return surfaces[s]["arrays"][Mesh.ARRAY_VERTEX]


func shape_verts(s: int, shape: String) -> PackedVector3Array:
	"""Positions of an existing blend shape for a surface (normalized/absolute positions)."""
	var si := shape_names.find(shape)
	if si < 0:
		return verts(s)
	if _new_shapes.has(shape) and (_new_shapes[shape] as Dictionary).has(s):
		return _new_shapes[shape][s]
	var bl: Array = surfaces[s]["blends"]
	if si < bl.size():
		return (bl[si] as Array)[Mesh.ARRAY_VERTEX]
	return verts(s)


func add_shape(shape: String) -> void:
	if shape_names.find(shape) < 0:
		shape_names.append(shape)
		_new_shapes[shape] = {}


func set_shape_verts(shape: String, s: int, positions: PackedVector3Array) -> void:
	add_shape(shape)
	_new_shapes[shape][s] = positions


func add_surface(arrays: Array, material: Material, name: String) -> int:
	surfaces.append({"arrays": arrays, "blends": [], "material": material,
		"prim": Mesh.PRIMITIVE_TRIANGLES, "name": name})
	return surfaces.size() - 1


func find_surface(material_prefix: String) -> int:
	for i in surfaces.size():
		if str(surfaces[i]["name"]).begins_with(material_prefix):
			return i
	return -1


func commit() -> void:
	var old := head.mesh as ArrayMesh
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = old.blend_shape_mode
	for n in shape_names:
		mesh.add_blend_shape(n)
	for s in surfaces.size():
		var sd: Dictionary = surfaces[s]
		var arrays: Array = sd["arrays"]
		var base_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var old_blends: Array = sd["blends"]
		var blends: Array = []
		for si in shape_names.size():
			var shape := shape_names[si]
			var sa: Array = []
			sa.resize(Mesh.ARRAY_MAX)
			var pos: PackedVector3Array
			if _new_shapes.has(shape) and (_new_shapes[shape] as Dictionary).has(s):
				pos = _new_shapes[shape][s]
			elif si < old_blends.size():
				pos = (old_blends[si] as Array)[Mesh.ARRAY_VERTEX]
			else:
				pos = base_v
			sa[Mesh.ARRAY_VERTEX] = pos
			if arrays[Mesh.ARRAY_NORMAL] != null:
				sa[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL] if si >= old_blends.size() or (old_blends[si] as Array)[Mesh.ARRAY_NORMAL] == null else (old_blends[si] as Array)[Mesh.ARRAY_NORMAL]
			if arrays[Mesh.ARRAY_TANGENT] != null:
				sa[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT] if si >= old_blends.size() or (old_blends[si] as Array)[Mesh.ARRAY_TANGENT] == null else (old_blends[si] as Array)[Mesh.ARRAY_TANGENT]
			blends.append(sa)
		mesh.add_surface_from_arrays(int(sd["prim"]), arrays, blends)
		mesh.surface_set_material(s, sd["material"])
	head.mesh = mesh
	head.skin = skin


static func make_skinned_arrays(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, bind: int) -> Array:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(v.size() * 4)
	weights.resize(v.size() * 4)
	for i in v.size():
		bones[i * 4] = bind
		weights[i * 4] = 1.0
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	return arr
