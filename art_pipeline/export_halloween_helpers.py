"""Run with blender -b --factory-startup --python-exit-code 1 -P art_pipeline/export_halloween_helpers.py

Edit rat.blend and jumping_spider.blend in blender_src. Their local origin is
the floor contact point and forward is -Y. The color attribute Col supplies
the gradients. Only the exported copies are joined, preserving editable parts.
"""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parents[1]
SCARF = "HelperBandana"


def export(asset, body_name):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "blender_src" / (asset + ".blend")))
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    scarf = bpy.context.scene.objects.get(SCARF)
    if asset == "rat" and scarf is None:
        raise RuntimeError("The rat needs a separate HelperBandana mesh for hire and candy colors.")
    body = [obj for obj in meshes if obj != scarf]
    for obj in body:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = body[0]
    bpy.ops.object.join()
    bpy.context.object.name = body_name
    # Godot 4.7 ignores vertex albedo on the first imported surface.
    # Keep the solid white eye catchlights there so every gradient survives.
    obj = bpy.context.object
    obj.active_material_index = obj.data.materials.find("05 | Highlights")
    while obj.active_material_index > 0:
        bpy.ops.object.material_slot_move(direction="UP")
    if obj.data.materials[0].name != "05 | Highlights":
        raise RuntimeError("Missing white highlight material")
    if scarf:
        scarf.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    path = ROOT / "assets" / "models" / "props" / (asset + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        use_selection=True,
        export_animations=False,
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
    )


if __name__ == "__main__":
    export("rat", "VampireRat")
    export("jumping_spider", "PumpkinSpider")
