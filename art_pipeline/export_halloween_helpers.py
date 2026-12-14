"""Run with blender -b --factory-startup --python-exit-code 1 -P art_pipeline/export_halloween_helpers.py

Edit rat.blend and jumping_spider.blend in blender_src. Their local origin is
the floor contact point and forward is -Y. The color attribute Col supplies
the original gradients. Paint the other two looks on the named point color
layers below. The CandyRig bones are posed by Godot. Only the exported
copies are joined, preserving editable parts and vertex groups.
"""
from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parents[1]
SCARF = "HelperBandana"
LOOKS = {"rat": ("Cheddar", "Bramble"), "jumping_spider": ("Ghostlight", "CandyApple")}


def bake_looks(mesh, asset):
    """Put both alternate paints in one palette, sharing the original skinned mesh.

    UVs address the first paint. The second paint is exactly half a texture below
    it. Sampling in the vertex shader preserves the painted gradients across faces.
    """
    layers = [mesh.color_attributes[name] for name in LOOKS[asset]]
    if mesh.uv_layers or any(layer.domain != "POINT" for layer in layers):
        raise ValueError("Expected point colors and a free UV channel for " + asset)
    palette = {}
    indices = []
    for pair in zip(*(layer.data for layer in layers)):
        colors = tuple(tuple(round(c * 255) for c in point.color_srgb[:3]) for point in pair)
        indices.append(palette.setdefault(colors, len(palette)))
    width = 128
    rows = (len(palette) + width - 1) // width
    image = bpy.data.images.new(asset + "_looks", width, rows * 2, alpha=False)
    pixels = [0.0] * (width * rows * 2 * 4)
    for pair, index in palette.items():
        # Blender's pixel buffer starts at the bottom of the image.
        for variant, rgb in enumerate(reversed(pair)):
            start = 4 * (index + variant * rows * width)
            pixels[start:start + 4] = [c / 255 for c in rgb] + [1.0]
    image.pixels.foreach_set(pixels)
    image.file_format = "PNG"
    image.filepath_raw = str(ROOT / "assets" / "textures" / "props" / (asset + "_looks.png"))
    image.save()
    for name in LOOKS[asset]:
        mesh.color_attributes.remove(mesh.color_attributes[name])
    uv = mesh.uv_layers.new(name="Palette")
    for loop in mesh.loops:
        row, col = divmod(indices[loop.vertex_index], width)
        uv.data[loop.index].uv = ((col + 0.5) / width, 0.5 + (row + 0.5) / (2 * rows))


def export(asset, body_name):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "blender_src" / (asset + ".blend")))
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    rig = bpy.context.scene.objects["CandyRig"]
    if any(obj.find_armature() != rig for obj in meshes):
        raise RuntimeError("Every part, including the bandana, must use CandyRig.")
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
    bake_looks(obj.data, asset)
    if scarf:
        scarf.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    rig.select_set(True)
    path = ROOT / "assets" / "models" / "props" / (asset + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        use_selection=True,
        export_animations=False,
        export_skins=True,
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
    )


if __name__ == "__main__":
    export("rat", "VampireRat")
    export("jumping_spider", "PumpkinSpider")
