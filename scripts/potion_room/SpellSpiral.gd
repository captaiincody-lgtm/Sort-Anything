class_name SpellSpiral
extends Node3D

# Each tapered trail has real depth and a winding direction. Leave the centre
# open at eye level so the wizard's face stays visible between passing bottles.
func _init() -> void:
	var data := SurfaceTool.new()
	data.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		for j in 68:
			var u := float(j)/68.
			var v := float(j+1)/68.
			for pt: Vector2 in [Vector2(u,0),Vector2(u,1),Vector2(v,0),Vector2(v,0),Vector2(u,1),Vector2(v,1)]:
				var a := pt.x*4.73+i*2.39996
				var h := float(i)*.449 + pt.x*.85 + .043*sin(4.*a)
				var r := .827 + h*.457 + .134*sin(a*3.)
				var weight := sin(PI*pt.x)
				var color := Color("c380ff") if i%2 else Color("829dff")
				color.a = (.38 if pt.y==0. else .076)*weight
				data.set_color(color)
				data.add_vertex(Vector3(r*cos(a),h + pt.y*.174*weight,r*sin(a)))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	data.set_material(mat)
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = data.commit()
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)
	var motes := MultiMesh.new()
	motes.transform_format = MultiMesh.TRANSFORM_3D
	var star := PrismMesh.new()
	star.size = Vector3(.031,.076,.031)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color("ffdb7e")
	star.material = light
	motes.mesh = star
	motes.instance_count = 96
	for i in motes.instance_count:
		var a := i*2.39996
		var h := .18 + fmod(i*.753,3.32)
		var r := .746+h*.478+.181*sin(i*.72)
		motes.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD,a),Vector3(r*cos(a),h,r*sin(a))))
	var sparks := MultiMeshInstance3D.new()
	sparks.multimesh = motes
	add_child(sparks)
