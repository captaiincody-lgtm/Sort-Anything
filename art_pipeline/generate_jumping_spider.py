#!/usr/bin/env python3
"""
Legacy blockout and textures for the original box-shaped jumping spider.
Use export_halloween_helpers.py to re-export the playable spider from Blender.
Run via:
  python3 art_pipeline/generate_jumping_spider.py  (or inside Blender: blender --background --python ...)
"""

import os
import math
from PIL import Image

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROP_TEX = os.path.join(BASE_DIR, "assets", "textures", "props")
PROP_OUT = os.path.join(BASE_DIR, "assets", "models", "props")
BLEND_OUT = os.path.join(BASE_DIR, "blender_src")


def make_jumping_spider_textures():
    # Fuzzy warm-cocoa & soft-lavender striped jumping spider fur!
    fur = Image.new("RGBA", (32, 32), (76, 62, 86, 255))
    for y in range(32):
        for x in range(32):
            band = (y // 4) % 2
            if band == 0:
                c = (84, 68, 96, 255) if ((x + y) % 2 == 0) else (70, 56, 82, 255)
            else:
                c = (158, 126, 112, 255) if ((x + y) % 2 == 0) else (138, 108, 94, 255)
            fur.putpixel((x, y), c)
    fur.save(os.path.join(PROP_TEX, "jumping_spider_fur.png"))

    # ULTRA-CUTE Jumping Spider Face: huge glossy black puppy-eyes with bright white catchlights + rosy cheeks!
    face = Image.new("RGBA", (32, 32), (82, 68, 94, 255))
    for y in range(32):
        for x in range(32):
            c = (86, 70, 98, 255) if ((x + y) % 2 == 0) else (74, 60, 86, 255)
            face.putpixel((x, y), c)

    def rect(x0, y0, x1, y1, col):
        for yy in range(y0, y1):
            for xx in range(x0, x1):
                if 0 <= xx < 32 and 0 <= yy < 32:
                    face.putpixel((xx, yy), col)

    # Fluffy cream brow tuft!
    rect(8, 4, 24, 8, (225, 206, 192, 255))
    # TWO BIG CENTER GLOSSY PUPPY EYES!
    rect(8, 10, 15, 18, (16, 14, 22, 255))
    rect(17, 10, 24, 18, (16, 14, 22, 255))
    # Big adorable white eye sparkles!
    rect(9, 11, 12, 14, (255, 255, 255, 255))
    rect(18, 11, 21, 14, (255, 255, 255, 255))
    rect(13, 15, 14, 16, (215, 235, 255, 255))
    rect(22, 15, 23, 16, (215, 235, 255, 255))
    # Two cute smaller outer jumping-spider eyes!
    rect(3, 12, 7, 16, (18, 16, 24, 255))
    rect(25, 12, 29, 16, (18, 16, 24, 255))
    rect(4, 13, 5, 14, (255, 255, 255, 255))
    rect(26, 13, 27, 14, (255, 255, 255, 255))
    # Soft rosy pixel cheeks & cute fuzzy palps!
    rect(4, 18, 8, 21, (255, 150, 185, 255))
    rect(24, 18, 28, 21, (255, 150, 185, 255))
    rect(11, 21, 15, 27, (198, 172, 158, 255))
    rect(17, 21, 21, 27, (198, 172, 158, 255))
    face.save(os.path.join(PROP_TEX, "jumping_spider_face.png"))
    print("Generated adorable Jumping Spider textures!")


def build_jumping_spider_glb():
    import bpy
    import bmesh
    from mathutils import Vector

    bpy.ops.wm.read_factory_settings(use_empty=True)

    def make_mat(name, tex_path):
        mat = bpy.data.materials.new(name=name)
        mat.use_nodes = True
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.inputs["Roughness"].default_value = 0.65
        tex = nt.nodes.new("ShaderNodeTexImage")
        img = bpy.data.images.load(tex_path, check_existing=True)
        img.pack()
        tex.image = img
        tex.interpolation = "Closest"
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    def box_part(name, size, center, mat, uv_mode="box", rot=(0, 0, 0)):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        uv_layer = bm.loops.layers.uv.verify()
        xs = [v.co.x for v in bm.verts]
        ys = [v.co.y for v in bm.verts]
        zs = [v.co.z for v in bm.verts]
        sx, sy, sz = max(max(xs) - min(xs), 1e-4), max(max(ys) - min(ys), 1e-4), max(max(zs) - min(zs), 1e-4)
        for f in bm.faces:
            n = f.normal
            ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
            for l in f.loops:
                co = l.vert.co
                nx, ny, nz = (co.x - min(xs)) / sx, (co.y - min(ys)) / sy, (co.z - min(zs)) / sz
                if uv_mode == "front_planar":
                    u, v = nx, nz
                elif az >= ax and az >= ay:
                    u, v = nx, ny
                elif ay >= ax:
                    u, v = nx, nz
                else:
                    u, v = ny, nz
                l[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        for p in mesh.polygons:
            p.use_smooth = False
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        obj.location = Vector(center)
        obj.rotation_euler = rot
        return obj

    mat_fur = make_mat("mat_jspider_fur", os.path.join(PROP_TEX, "jumping_spider_fur.png"))
    mat_face = make_mat("mat_jspider_face", os.path.join(PROP_TEX, "jumping_spider_face.png"))

    # Plump, chubby, adorable jumping spider proportions! (Faces -Y in Blender -> +Z in Godot!)
    parts = [
        # Big cute boxy jumping-spider head with giant puppy eyes on front!
        box_part("JSpider_Head", (0.16, 0.14, 0.14), (0.0, -0.06, 0.10), mat_face, uv_mode="front_planar"),
        # Plump round fuzzy abdomen!
        box_part("JSpider_Abdomen", (0.17, 0.16, 0.14), (0.0, 0.08, 0.11), mat_fur),
        # Cute little fluffy front pedipalps!
        box_part("JSpider_PalpL", (0.036, 0.055, 0.045), (-0.045, -0.145, 0.065), mat_fur),
        box_part("JSpider_PalpR", (0.036, 0.055, 0.045), (0.045, -0.145, 0.065), mat_fur),
    ]
    # 8 stubby, cute arched jumping-spider legs!
    for side in (-1.0, 1.0):
        for i, y_off in enumerate((-0.07, -0.02, 0.03, 0.08)):
            ang = (i - 1.5) * 0.28
            parts.append(box_part(
                f"JSpider_Leg_{'L' if side < 0 else 'R'}_{i}",
                (0.11, 0.030, 0.030),
                (side * 0.115, y_off, 0.075),
                mat_fur,
                rot=(0.0, side * 0.42, -side * ang)
            ))

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.export_scene.gltf(
        # Preserve this blockout without replacing the playable Blender model.
        filepath=os.path.join(BLEND_OUT, "jumping_spider_blockout.glb"),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_OUT, "jumping_spider_blockout.blend"))
    print("Exported legacy spider blockout. Use export_halloween_helpers.py for the in-game models.")


if __name__ == "__main__":
    make_jumping_spider_textures()
    try:
        import bpy  # noqa: F401
        build_jumping_spider_glb()
    except ImportError:
        pass
