"""
Blender 4.0.2 procedural asset generator for Mom's House — Section 2 (Trash, Dumpster Runs & Cleaning Tools).
Generates:
  1. trash_bag.glb      — Tied glossy black heavy-duty garbage bag
  2. trash_can.glb      — Indoor plastic trash can with black liner rim
  3. cardboard_box.glb  — Open worn corrugated shipping box with flaps
  4. cardboard_flat.glb — Flattened folded cardboard bundle
  5. broom.glb          — Wooden kitchen broom with angled bristles
  6. mop.glb            — Wooden string mop with damp cotton head
  7. mop_bucket.glb     — Yellow/slate wringer mop bucket with soapy water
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


def build_trash_bag():
    clear_scene()
    plastic = make_mat("TrashBagBlack", (0.07, 0.075, 0.085, 1.0), 0.28, 0.06)
    tie = make_mat("TrashBagTie", (0.76, 0.24, 0.22, 1.0), 0.55)

    # Lumpy organic bag body
    bm = sphere_bm(0.24, 0.23, 0.26, u=22, v=16)
    for v in bm.verts:
        ang = math.atan2(v.co.y, v.co.x)
        v.co.x *= 1.0 + 0.08 * math.sin(ang * 3.0 + v.co.z * 7.0)
        v.co.y *= 1.0 + 0.08 * math.cos(ang * 2.0 - v.co.z * 6.0)
        if v.co.z < -0.14:
            v.co.z = -0.14 + (v.co.z + 0.14) * 0.25
    add_mesh_obj("BagBody", bm, plastic, (0.0, 0.0, 0.20))
    # Cinch neck & drawstring tie
    add_mesh_obj("Neck", cyl_bm(0.08, 0.055, 0.10, 14), plastic, (0.0, 0.0, 0.44))
    add_mesh_obj("Tie", cyl_bm(0.062, 0.062, 0.025, 14), tie, (0.0, 0.0, 0.47))
    # Flared bunny-ear knot flaps on top
    add_mesh_obj("EarL", box_bm(0.09, 0.03, 0.10, bevel=0.01), plastic, (-0.04, 0.0, 0.52), rot=(0.0, -0.45, 0.0))
    add_mesh_obj("EarR", box_bm(0.09, 0.03, 0.10, bevel=0.01), plastic, (0.04, 0.0, 0.52), rot=(0.0, 0.45, 0.0))
    export_glb("trash_bag.glb")


def build_trash_can():
    clear_scene()
    bin_mat = make_mat("BinPlastic", (0.34, 0.35, 0.36, 1.0), 0.55)
    liner = make_mat("BinLiner", (0.08, 0.085, 0.095, 1.0), 0.32)

    add_mesh_obj("CanBody", cyl_bm(0.18, 0.22, 0.62, 20), bin_mat, (0.0, 0.0, 0.31))
    add_mesh_obj("CanRim", cyl_bm(0.235, 0.235, 0.05, 20), liner, (0.0, 0.0, 0.61))
    add_mesh_obj("InnerDark", cyl_bm(0.19, 0.19, 0.04, 18), make_mat("Dark", (0.04, 0.04, 0.045, 1.0), 0.9), (0.0, 0.0, 0.62))
    export_glb("trash_can.glb")


def build_cardboard_box():
    clear_scene()
    cardboard = make_mat("Cardboard", (0.62, 0.46, 0.29, 1.0), 0.88)
    tape = make_mat("PackingTape", (0.76, 0.66, 0.48, 1.0), 0.42)

    add_mesh_obj("BoxMain", box_bm(0.52, 0.42, 0.38, bevel=0.012), cardboard, (0.0, 0.0, 0.19))
    # Slightly open top flaps
    add_mesh_obj("FlapL", box_bm(0.24, 0.41, 0.018), cardboard, (-0.18, 0.0, 0.40), rot=(0.0, -0.35, 0.0))
    add_mesh_obj("FlapR", box_bm(0.24, 0.41, 0.018), cardboard, (0.18, 0.0, 0.40), rot=(0.0, 0.28, 0.0))
    add_mesh_obj("TapeStrip", box_bm(0.53, 0.06, 0.008), tape, (0.0, 0.0, 0.382))
    export_glb("cardboard_box.glb")


def build_cardboard_flat():
    clear_scene()
    cardboard = make_mat("CardboardFlat", (0.58, 0.43, 0.27, 1.0), 0.88)
    add_mesh_obj("FlatSheet1", box_bm(0.68, 0.46, 0.025, bevel=0.005), cardboard, (0.0, 0.0, 0.015))
    add_mesh_obj("FlatSheet2", box_bm(0.64, 0.44, 0.022, bevel=0.005), cardboard, (0.01, -0.01, 0.040), rot=(0.0, 0.0, 0.08))
    export_glb("cardboard_flat.glb")


def build_broom():
    clear_scene()
    wood = make_mat("BroomWood", (0.66, 0.50, 0.32, 1.0), 0.62)
    cap = make_mat("BroomCap", (0.24, 0.34, 0.28, 1.0), 0.45)
    straw = make_mat("BroomStraw", (0.78, 0.66, 0.38, 1.0), 0.90)

    add_mesh_obj("Handle", cyl_bm(0.014, 0.014, 1.18, 12), wood, (0.0, 0.0, 0.72))
    add_mesh_obj("Collar", box_bm(0.24, 0.05, 0.07, bevel=0.01), cap, (0.0, 0.0, 0.16))
    add_mesh_obj("Bristles", box_bm(0.28, 0.045, 0.16, bevel=0.008), straw, (0.0, 0.0, 0.07))
    export_glb("broom.glb")


def build_mop():
    clear_scene()
    wood = make_mat("MopWood", (0.60, 0.46, 0.30, 1.0), 0.62)
    clamp = make_mat("MopClamp", (0.28, 0.40, 0.52, 1.0), 0.42)
    cotton = make_mat("MopCotton", (0.86, 0.86, 0.84, 1.0), 0.92)

    add_mesh_obj("Handle", cyl_bm(0.014, 0.014, 1.18, 12), wood, (0.0, 0.0, 0.72))
    add_mesh_obj("Clamp", box_bm(0.14, 0.06, 0.06, bevel=0.01), clamp, (0.0, 0.0, 0.15))
    for i in range(6):
        ang = i * (math.pi * 2.0 / 6.0)
        add_mesh_obj(f"Strand_{i}", cyl_bm(0.032, 0.022, 0.16, 10), cotton, (math.cos(ang) * 0.045, math.sin(ang) * 0.045, 0.07), rot=(math.sin(ang) * 0.25, -math.cos(ang) * 0.25, 0.0))
    export_glb("mop.glb")


def build_mop_bucket():
    clear_scene()
    bucket = make_mat("BucketYellow", (0.76, 0.64, 0.22, 1.0), 0.42)
    wringer = make_mat("BucketWringer", (0.22, 0.23, 0.25, 1.0), 0.55)
    water = make_mat("SoapyWater", (0.62, 0.78, 0.82, 1.0), 0.12)

    add_mesh_obj("Tub", box_bm(0.42, 0.32, 0.34, bevel=0.03), bucket, (0.0, 0.0, 0.19))
    add_mesh_obj("Water", box_bm(0.36, 0.26, 0.03), water, (0.0, 0.0, 0.28))
    add_mesh_obj("Wringer", box_bm(0.18, 0.24, 0.22, bevel=0.02), wringer, (-0.11, 0.0, 0.42))
    add_mesh_obj("Lever", cyl_bm(0.012, 0.012, 0.26, 10), wringer, (-0.18, 0.12, 0.54), rot=(0.35, 0.0, 0.0))
    export_glb("mop_bucket.glb")


if __name__ == "__main__":
    build_trash_bag()
    build_trash_can()
    build_cardboard_box()
    build_cardboard_flat()
    build_broom()
    build_mop()
    build_mop_bucket()
    print("All Mom's House Section 2 assets generated!")
