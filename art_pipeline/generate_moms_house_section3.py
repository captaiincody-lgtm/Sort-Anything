"""
Blender 4.0.2 procedural asset generator for Mom's House — Section 3 (Living Room Hoard & Collaborative Sorting).
Generates:
  1. keep_box.glb       — Sturdy labeled KEEP sorting box (warm olive/cream trim)
  2. donate_box.glb     — Sturdy labeled DONATE sorting box (soft slate-blue trim)
  3. mail_stack.glb     — Leaning stack of yellowed newspapers & unopened envelopes
  4. magazine_pile.glb  — Crooked tower of old magazines & catalogs
  5. keepsake_frame.glb — Slightly dusty wooden photo frame keepsake
  6. sewing_tin_real.glb — Classic round blue Danish butter cookie tin (Button Parlour real-world echo)
"""

import bpy
import bmesh
import math
import os

OUT_DIR = "/home/antigravity/captaiincody-lgtm/Sort-Anything/assets/models/moms_house"
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, rough=0.72, metal=0.0):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return m


def add_mesh_obj(name, bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    if mat:
        obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def box_bm(sx, sy, sz, bevel=0.0, segs=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=segs, affect='EDGES', clamp_overlap=True)
    return bm


def cyl_bm(r1, r2, depth, segs=20):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
    return bm


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format='GLB',
        use_selection=False,
        export_apply=True,
        export_materials='EXPORT',
    )
    print(f"Exported {path} ({os.path.getsize(path)} bytes)")


def build_sorting_box(filename, body_rgba, trim_rgba):
    clear_scene()
    body = make_mat("BoxBody", body_rgba, 0.80)
    trim = make_mat("BoxTrim", trim_rgba, 0.55)
    inner = make_mat("BoxInner", (body_rgba[0] * 0.65, body_rgba[1] * 0.65, body_rgba[2] * 0.65, 1.0), 0.90)

    # Open-top sturdy sorting tote (0.64m x 0.46m x 0.36m)
    add_mesh_obj("Bottom", box_bm(0.64, 0.46, 0.04, bevel=0.01), body, (0.0, 0.0, 0.02))
    add_mesh_obj("WallF", box_bm(0.64, 0.04, 0.34, bevel=0.008), body, (0.0, -0.21, 0.19))
    add_mesh_obj("WallB", box_bm(0.64, 0.04, 0.34, bevel=0.008), body, (0.0, 0.21, 0.19))
    add_mesh_obj("WallL", box_bm(0.04, 0.46, 0.34, bevel=0.008), body, (-0.30, 0.0, 0.19))
    add_mesh_obj("WallR", box_bm(0.04, 0.46, 0.34, bevel=0.008), body, (0.30, 0.0, 0.19))
    add_mesh_obj("FloorPad", box_bm(0.56, 0.38, 0.02), inner, (0.0, 0.0, 0.05))
    # Colored label tape strip on front & back
    add_mesh_obj("LabelF", box_bm(0.34, 0.012, 0.11, bevel=0.003), trim, (0.0, -0.232, 0.20))
    add_mesh_obj("LabelB", box_bm(0.34, 0.012, 0.11, bevel=0.003), trim, (0.0, 0.232, 0.20))
    export_glb(filename)


def build_mail_stack():
    clear_scene()
    news = make_mat("YellowedNews", (0.79, 0.75, 0.64, 1.0), 0.92)
    env = make_mat("Envelope", (0.88, 0.85, 0.78, 1.0), 0.86)
    band = make_mat("RubberBand", (0.68, 0.28, 0.24, 1.0), 0.72)

    for i in range(6):
        z = 0.02 + i * 0.036
        yaw = math.sin(i * 1.3) * 0.16
        mat = news if i < 4 else env
        sx = 0.32 if i < 4 else 0.24
        sy = 0.24 if i < 4 else 0.13
        add_mesh_obj(f"Layer_{i}", box_bm(sx, sy, 0.032, bevel=0.004), mat, (math.cos(i) * 0.012, math.sin(i) * 0.01, z), rot=(0.0, 0.0, yaw))
    add_mesh_obj("Band", box_bm(0.03, 0.25, 0.22, bevel=0.004), band, (0.0, 0.0, 0.12))
    export_glb("mail_stack.glb")


def build_magazine_pile():
    clear_scene()
    colors = [
        (0.68, 0.36, 0.34, 1.0),
        (0.36, 0.50, 0.58, 1.0),
        (0.76, 0.66, 0.42, 1.0),
        (0.46, 0.56, 0.42, 1.0),
        (0.62, 0.48, 0.54, 1.0),
    ]
    for i in range(8):
        z = 0.018 + i * 0.032
        mat = make_mat(f"Mag_{i}", colors[i % len(colors)], 0.45)
        add_mesh_obj(f"Mag_{i}", box_bm(0.26, 0.34, 0.028, bevel=0.004), mat, (math.sin(i * 0.9) * 0.025, math.cos(i * 1.1) * 0.02, z), rot=(0.0, 0.0, math.sin(i * 1.7) * 0.24))
    export_glb("magazine_pile.glb")


def build_keepsake_frame():
    clear_scene()
    wood = make_mat("FrameWood", (0.42, 0.28, 0.18, 1.0), 0.62)
    photo = make_mat("FadedPhoto", (0.84, 0.80, 0.72, 1.0), 0.38)
    add_mesh_obj("Frame", box_bm(0.24, 0.03, 0.29, bevel=0.008), wood, (0.0, 0.0, 0.15), rot=(-0.18, 0.0, 0.0))
    add_mesh_obj("Photo", box_bm(0.19, 0.01, 0.24), photo, (0.0, -0.014, 0.15), rot=(-0.18, 0.0, 0.0))
    add_mesh_obj("Stand", box_bm(0.06, 0.02, 0.18), wood, (0.0, 0.06, 0.09), rot=(0.45, 0.0, 0.0))
    export_glb("keepsake_frame.glb")


def build_sewing_tin_real():
    clear_scene()
    tin_blue = make_mat("CookieTinBlue", (0.14, 0.28, 0.54, 1.0), 0.28, 0.72)
    tin_gold = make_mat("CookieTinGold", (0.82, 0.68, 0.32, 1.0), 0.25, 0.82)
    add_mesh_obj("TinBody", cyl_bm(0.135, 0.135, 0.085, 24), tin_blue, (0.0, 0.0, 0.042))
    add_mesh_obj("TinLid", cyl_bm(0.140, 0.140, 0.024, 24), tin_blue, (0.0, 0.0, 0.086))
    add_mesh_obj("TinRim", cyl_bm(0.142, 0.142, 0.008, 24), tin_gold, (0.0, 0.0, 0.098))
    export_glb("sewing_tin_real.glb")


if __name__ == "__main__":
    build_sorting_box("keep_box.glb", (0.64, 0.50, 0.34, 1.0), (0.38, 0.56, 0.42, 1.0))
    build_sorting_box("donate_box.glb", (0.60, 0.48, 0.34, 1.0), (0.36, 0.52, 0.66, 1.0))
    build_mail_stack()
    build_magazine_pile()
    build_keepsake_frame()
    build_sewing_tin_real()
    print("All Mom's House Section 3 assets generated!")
