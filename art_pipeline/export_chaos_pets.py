"""Run with blender -b --factory-startup --python-exit-code 1 -P art_pipeline/export_chaos_pets.py.

Edit the Barnaby and Mochi collections in blender_src/pets_chaos.blend.
The rigs face -Y in Blender and +Z in Godot. PetMotion drives the bones.
Joining and centering happen only in the exported copy.
"""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parents[1]


def export(name, filename):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "blender_src/pets_chaos.blend"))
    bpy.ops.object.select_all(action="DESELECT")
    rig = bpy.data.objects[name + "Rig"]
    rig.location = (0, 0, 0)
    meshes = [obj for obj in bpy.data.collections[name].all_objects if obj.type == "MESH"]
    for obj in meshes:
        if obj.find_armature() != rig or not obj.data.color_attributes.get("Col"):
            raise ValueError(f"Check skin weights and vertex paint on {obj.name}")
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    body = bpy.context.object
    body.name = name
    # Put the white eye glints on surface zero, as in export_halloween_helpers.
    glints = body.data.materials.find("05 | Highlights")
    if glints < 0:
        raise ValueError("Missing eye glints")
    body.active_material_index = glints
    while body.active_material_index > 0:
        bpy.ops.object.material_slot_move(direction="UP")
    rig.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / "assets/models/pets" / filename),
        export_format="GLB", use_selection=True, export_animations=False,
        export_skins=True, export_apply=True, export_yup=True, export_materials="EXPORT",
    )


if __name__ == "__main__":
    export("Barnaby", "chaos_dog.glb")
    export("Mochi", "chaos_cat.glb")
