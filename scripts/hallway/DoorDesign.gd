class_name DoorDesign
extends RefCounted
## Door artwork faces local +Z. Game controllers own the collision and interaction.

const MODELS := {
	"halloween_candy": "halloween_candy_door",
	"potion_pantry": "potion_pantry_door",
	"aquarium_gallery": "aquarium_door",
	"button_tin": "button_tin_door",
	"arcade_vault": "arcade_vault_door",
	"cozy_bookshop": "cozy_bookshop_door",
	"player_bedroom": "alice_door",
}


static func mount(parent: Node3D, id: String, title: String, detail: String, accent: Color) -> void:
	var model := AssetHelper.instantiate_glb("res://assets/models/props/%s.glb" % MODELS[id])
	model.name = "DoorArtwork"
	parent.add_child(model)
	if id == "player_bedroom":
		return
	var sign_root := Node3D.new()
	sign_root.name = "EnamelSign"
	sign_root.position = Vector3(0.0, 2.85, 0.09)
	parent.add_child(sign_root)
	_plate(sign_root, 1.73, 0.42, -0.06, Color("281927"), 0.20)
	_plate(sign_root, 1.69, 0.38, 0.016, accent)
	_plate(sign_root, 1.655, 0.345, 0.027, Color("261a30"))
	_label(sign_root, title, 0.062 if not detail.is_empty() else 0.0, Color("fff1ce"), 0.106)
	if not detail.is_empty():
		_label(sign_root, detail, -0.072, accent.lightened(0.32), 0.085)


static func _plate(parent: Node3D, width: float, height: float, depth: float, color: Color, thickness: float = 0.08) -> void:
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, height, thickness)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	box.material = mat
	board.mesh = box
	board.position.z = depth
	parent.add_child(board)


static func _label(parent: Node3D, text: String, y: float, color: Color, height: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 56
	label.pixel_size = height / label.font_size
	label.position = Vector3(0.0, y, 0.072)
	label.modulate = color
	label.outline_modulate = Color("140f20")
	label.outline_size = 8
	label.shaded = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(label)
