"""
Blender 4.0.2 procedural asset generator for Mom's House — Section 5 (Bathroom & Alice's Old Childhood Bedroom).
Generates:
  1. toilet_brush.glb        — Bathroom toilet brush & white plastic caddy
  2. old_aquarium_dry.glb    — Dusty, dry glass 10-gallon tank with gravel & small castle (Aquarium echo)
  3. childhood_plush.glb     — Worn childhood bunny plushie for Alice's old bed
  4. laundry_pile.glb        — Rumpled heap of towels / clothes for bathroom & bedroom floor
  5. medicine_bottle_row.glb — Amber pill bottle & expired OTC bottle for bathroom vanity/cabinet
"""

import bpy
import bmesh
import math
import os

OUT_DIR = "/home/antigravity/captaiincody-lgtm/Sort-Anything/assets/models/moms_house"
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, rough=0.65, metal=0.0):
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


def cyl_bm(r1, r2, depth, segs=18):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
    return bm


def sphere_bm(rx, ry, rz, u=18, v=12):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1.0)
    bmesh.ops.scale(bm, vec=(rx, ry, rz), verts=bm.verts)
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


def build_toilet_brush():
    clear_scene()
    caddy = make_mat("CaddyWhite", (0.88, 0.88, 0.86, 1.0), 0.35)
    handle = make_mat("BrushHandle", (0.76, 0.78, 0.80, 1.0), 0.30, 0.40)
    add_mesh_obj("Caddy", cyl_bm(0.068, 0.075, 0.16, 18), caddy, (0.0, 0.0, 0.08))
    add_mesh_obj("Handle", cyl_bm(0.011, 0.011, 0.38, 12), handle, (0.0, 0.0, 0.25))
    add_mesh_obj("Grip", cyl_bm(0.016, 0.015, 0.08, 12), caddy, (0.0, 0.0, 0.42))
    export_glb("toilet_brush.glb")


def build_old_aquarium_dry():
    clear_scene()
    frame = make_mat("TankFrame", (0.14, 0.14, 0.15, 1.0), 0.55)
    gravel = make_mat("DryGravel", (0.52, 0.49, 0.44, 1.0), 0.94)
    castle = make_mat("ToyCastle", (0.64, 0.58, 0.52, 1.0), 0.85)
    algae = make_mat("AlgaeRing", (0.36, 0.44, 0.30, 1.0), 0.88)

    # Bottom & top black plastic rims (0.72m x 0.36m x 0.42m)
    add_mesh_obj("RimBottom", box_bm(0.72, 0.36, 0.035), frame, (0.0, 0.0, 0.018))
    add_mesh_obj("RimTop", box_bm(0.72, 0.36, 0.035), frame, (0.0, 0.0, 0.405))
    for sx in (-0.345, 0.345):
        for sy in (-0.165, 0.165):
            add_mesh_obj(f"Post_{sx}_{sy}", box_bm(0.025, 0.025, 0.39), frame, (sx, sy, 0.21))
    # Dry gravel bed + faint dried algae waterline + little tilted plastic castle
    add_mesh_obj("Gravel", box_bm(0.67, 0.31, 0.045, bevel=0.008), gravel, (0.0, 0.0, 0.048))
    add_mesh_obj("Waterline", box_bm(0.69, 0.33, 0.022), algae, (0.0, 0.0, 0.28))
    add_mesh_obj("CastleBase", box_bm(0.11, 0.09, 0.12, bevel=0.006), castle, (-0.14, 0.02, 0.11), rot=(0.0, 0.2, 0.22))
    add_mesh_obj("CastleTower", cyl_bm(0.032, 0.032, 0.16, 12), castle, (-0.11, 0.03, 0.14), rot=(0.0, 0.2, 0.22))
    export_glb("old_aquarium_dry.glb")


def build_childhood_plush():
    clear_scene()
    fur = make_mat("PlushLavender", (0.72, 0.64, 0.78, 1.0), 0.94)
    ear_in = make_mat("PlushPink", (0.86, 0.68, 0.74, 1.0), 0.92)
    eye = make_mat("PlushEye", (0.09, 0.08, 0.10, 1.0), 0.20)

    add_mesh_obj("Torso", sphere_bm(0.095, 0.085, 0.115), fur, (0.0, 0.0, 0.12))
    add_mesh_obj("Head", sphere_bm(0.088, 0.085, 0.082), fur, (0.0, -0.01, 0.27))
    for sx in (-0.052, 0.052):
        add_mesh_obj(f"Ear_{sx}", cyl_bm(0.020, 0.014, 0.14, 12), fur, (sx, 0.01, 0.39), rot=(0.15, sx * 2.4, 0.0))
        add_mesh_obj(f"EarIn_{sx}", cyl_bm(0.011, 0.008, 0.11, 10), ear_in, (sx, -0.005, 0.385), rot=(0.15, sx * 2.4, 0.0))
        add_mesh_obj(f"Foot_{sx}", sphere_bm(0.042, 0.062, 0.032), fur, (sx * 1.15, -0.055, 0.035))
        add_mesh_obj(f"Eye_{sx}", sphere_bm(0.012, 0.010, 0.012), eye, (sx * 0.65, -0.082, 0.28))
    export_glb("childhood_plush.glb")


def build_laundry_pile():
    clear_scene()
    cloth1 = make_mat("ClothBlue", (0.42, 0.50, 0.58, 1.0), 0.94)
    cloth2 = make_mat("ClothCream", (0.78, 0.75, 0.68, 1.0), 0.95)
    cloth3 = make_mat("ClothPlum", (0.52, 0.38, 0.46, 1.0), 0.94)

    add_mesh_obj("Heap1", sphere_bm(0.28, 0.24, 0.11), cloth1, (0.0, 0.0, 0.07))
    add_mesh_obj("Heap2", sphere_bm(0.20, 0.18, 0.09), cloth2, (0.09, -0.06, 0.12), rot=(0.1, 0.2, 0.4))
    add_mesh_obj("Heap3", sphere_bm(0.17, 0.16, 0.08), cloth3, (-0.08, 0.05, 0.14), rot=(-0.15, 0.1, 0.8))
    export_glb("laundry_pile.glb")


def build_medicine_bottle_row():
    clear_scene()
    amber = make_mat("AmberPlastic", (0.68, 0.30, 0.08, 1.0), 0.25)
    cap = make_mat("RxCapWhite", (0.94, 0.93, 0.90, 1.0), 0.38)
    label = make_mat("RxLabel", (0.92, 0.91, 0.87, 1.0), 0.82)

    add_mesh_obj("Bottle", cyl_bm(0.024, 0.024, 0.085, 16), amber, (0.0, 0.0, 0.0425))
    add_mesh_obj("Label", cyl_bm(0.025, 0.025, 0.052, 16), label, (0.0, 0.0, 0.042))
    add_mesh_obj("Cap", cyl_bm(0.026, 0.026, 0.018, 16), cap, (0.0, 0.0, 0.092))
    export_glb("medicine_bottle_row.glb")


if __name__ == "__main__":
    build_toilet_brush()
    build_old_aquarium_dry()
    build_childhood_plush()
    build_laundry_pile()
    build_medicine_bottle_row()
    print("All Mom's House Section 5 assets generated!")
