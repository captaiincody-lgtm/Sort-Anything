"""Run in background Blender 3.6 with blender_src/alice_wardrobe.blend loaded.

blender -b blender_src/alice_wardrobe.blend --python-exit-code 1 -P art_pipeline/export_alice_wardrobe.py
The saved file previews one outfit. Export all variants on the shared skeleton.
"""
import json
import struct
from pathlib import Path

import bpy
from mathutils import Matrix

destination = Path(bpy.data.filepath).resolve().parents[1] / "assets/models/player/alice_wardrobe.glb"
armature = bpy.data.objects["AliceRig"]
pieces = [obj for obj in armature.children if obj.type == "MESH" and not obj.get("editor_only")]
clips = {track.name for track in armature.animation_data.nla_tracks}
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = armature
armature.select_set(True)
for obj in pieces:
    obj.hide_set(False)
    obj.hide_render = False
    obj.select_set(True)
    assert any(m.type == "ARMATURE" and m.object == armature for m in obj.modifiers), obj.name
    assert all(abs(sum(g.weight for g in v.groups) - 1) < .001 for v in obj.data.vertices), obj.name

assert {"AliceFoundation", "AliceFeet", "AliceArms", "AliceHead"} <= {obj.name for obj in pieces}
armature.animation_data.action = None
bpy.context.scene.frame_set(1)
for bone in armature.pose.bones:
    bone.matrix_basis = Matrix.Identity(4)
for track in armature.animation_data.nla_tracks:
    track.mute = False
bpy.ops.export_scene.gltf(
    filepath=str(destination),
    export_format="GLB", use_selection=True, export_animations=True,
    export_nla_strips=True, export_frame_range=False, export_force_sampling=True,
    export_morph=True, export_morph_normal=False,
)
data = destination.read_bytes()
doc = json.loads(data[20:20 + struct.unpack_from("<I", data, 12)[0]])
assert {a["name"] for a in doc["animations"]} == clips
assert len(doc["skins"]) == 1 and len(doc["skins"][0]["joints"]) == 23
assert {n["name"] for n in doc["nodes"] if "skin" in n} == {obj.name for obj in pieces}
assert any(m.get("extras", {}).get("targetNames") == ["Blink", "Smile"] for m in doc["meshes"])
print(f"Verified {len(pieces)} wardrobe meshes, {len(clips)} clips and facial shapes in {destination}")
