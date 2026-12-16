class_name BedroomDetails
extends RefCounted

const PROP := "res://assets/models/props/"


static func drawers(owner: Node3D, bedside: bool) -> void:
	var bank := Node3D.new()
	bank.name = "BedsideDrawers" if bedside else "DresserDrawers"
	bank.position = Vector3(-1.12,0,-2.581) if bedside else Vector3(2.787,0,-.60)
	bank.rotation.y = 0.0 if bedside else -PI/2
	owner.add_child(bank)
	var prefix := "bedside_" if bedside else "dresser_"
	var depth := .327 if bedside else .464
	for i in (2 if bedside else 3):
		var tray := AnimatableBody3D.new()
		tray.name = prefix + str(i)
		tray.sync_to_physics = false
		tray.collision_layer = 4
		tray.collision_mask = 0
		tray.position.y = .153+.252*i if bedside else .153+.281*i
		tray.set_meta("drawer",depth)
		tray.set_meta("open",false)
		var hit := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(.525 if bedside else 1.20,.24,depth+.08)
		hit.shape = shape
		hit.position.z = .04-depth*.5
		tray.add_child(hit)
		tray.add_child(AssetHelper.instantiate_glb(PROP+tray.name+".glb"))
		bank.add_child(tray)


static func slide(tray: Node3D) -> void:
	var opening := not bool(tray.get_meta("open"))
	# Shut the other drawers in the bank so the clothes can be seen from above.
	for other in tray.get_parent().get_children():
		var active: bool = other == tray and opening
		if active == other.get_meta("open"):
			continue
		other.set_meta("open",active)
		var old: Tween = other.get_meta("motion") if other.has_meta("motion") else null
		if old and old.is_valid():
			old.kill()
		var tw: Tween = other.create_tween()
		other.set_meta("motion",tw)
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(other,"position:z",other.get_meta("drawer") if active else 0.0,.36)


static func puzzle(board: Node3D, material: Material) -> void:
	# The nine die-cut pieces share a single image with the interactive puzzle.
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("a75c45")
	for i in 9:
		var x := i%3
		var y := i/3
		var line := PackedVector2Array()
		for side in 4:
			var center := Vector2(0,-.5).rotated(side*PI/2)
			var tangent := Vector2.RIGHT.rotated(side*PI/2)
			line.append(center-tangent*.5)
			if [y>0,x<2,y<2,x>0][side]:
				var sign := 1 if side<2 else -1
				for pt in [Vector2(-.085,0),Vector2(-.127,.116),Vector2(-.084,.18),Vector2(.084,.18),Vector2(.127,.116),Vector2(.085,0)]:
					line.append(center + tangent*pt.x + center*2*sign*pt.y)
		var mesh := ArrayMesh.new()
		var face := SurfaceTool.new()
		face.begin(Mesh.PRIMITIVE_TRIANGLES)
		face.set_material(material)
		for idx in Geometry2D.triangulate_polygon(line):
			var p := line[idx]
			face.set_uv((p+Vector2(x+.5,y+.5))/3)
			face.set_normal(Vector3.UP)
			face.add_vertex(Vector3(p.x,.063,p.y))
		face.commit(mesh)
		var edge := SurfaceTool.new()
		edge.begin(Mesh.PRIMITIVE_TRIANGLES)
		edge.set_material(wood)
		for j in line.size():
			var a := Vector3(line[j].x,0,line[j].y)
			var b := Vector3(line[j-1].x,0,line[j-1].y)
			var up := Vector3.UP*.063
			for v in [a,b,b+up,b+up,a+up,a]:
				edge.add_vertex(v)
		edge.generate_normals()
		edge.commit(mesh)
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.scale = Vector3.ONE*.159
		piece.position = Vector3((x-1)*.164,.008,(y-1)*.164)
		if i in [2,6,8]:
			piece.position = {2:Vector3(.405,.001,-.195),6:Vector3(-.412,.001,.139),8:Vector3(.373,.001,.207)}[i]
			piece.rotation.y = i*.41
		board.add_child(piece)


static func grooves(disc: Node3D) -> void:
	var marks := AssetHelper.instantiate_glb(PROP+"record_grooves.glb")
	disc.add_child(marks)
