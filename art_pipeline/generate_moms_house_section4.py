"""
Blender 4.0.2 procedural asset generator for Mom's House — Section 4 (Kitchen, Fridge, Deep Freezer & Scrub Sponge).
Generates:
  1. expired_carton.glb     — Slightly bloated yellowed milk/broth carton
  2. spoiled_tupperware.glb — Cloudy plastic leftover container with green-brown contents
  3. frost_package.glb      — Frost-caked, freezer-burned butcher-paper package
  4. dirty_dish_stack.glb   — Teetering stack of unwashed plates & mug
  5. expired_can.glb        — Dusty expired pantry tin can
  6. sponge.glb             — Two-tone yellow & green kitchen scrubbing sponge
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


def build_expired_carton():
    clear_scene()
    body = make_mat("CartonYellow", (0.86, 0.83, 0.72, 1.0), 0.72)
    stripe = make_mat("CartonStripe", (0.36, 0.48, 0.56, 1.0), 0.75)
    cap = make_mat("CartonCap", (0.78, 0.28, 0.24, 1.0), 0.45)

    add_mesh_obj("Body", box_bm(0.10, 0.10, 0.20, bevel=0.01), body, (0.0, 0.0, 0.10))
    add_mesh_obj("Stripe", box_bm(0.104, 0.104, 0.05), stripe, (0.0, 0.0, 0.11))
    add_mesh_obj("RoofL", box_bm(0.10, 0.06, 0.05), body, (0.0, -0.025, 0.215), rot=(0.55, 0.0, 0.0))
    add_mesh_obj("RoofR", box_bm(0.10, 0.06, 0.05), body, (0.0, 0.025, 0.215), rot=(-0.55, 0.0, 0.0))
    add_mesh_obj("Ridge", box_bm(0.10, 0.015, 0.025), body, (0.0, 0.0, 0.245))
    add_mesh_obj("Spout", cyl_bm(0.016, 0.016, 0.02, 12), cap, (0.025, -0.032, 0.222), rot=(0.55, 0.0, 0.0))
    export_glb("expired_carton.glb")


def build_spoiled_tupperware():
    clear_scene()
    tub = make_mat("CloudyTub", (0.76, 0.78, 0.72, 1.0), 0.42)
    gunk = make_mat("SpoiledGunk", (0.34, 0.40, 0.22, 1.0), 0.78)
    lid = make_mat("StainedLid", (0.78, 0.46, 0.30, 1.0), 0.48)

    add_mesh_obj("Tub", box_bm(0.18, 0.14, 0.08, bevel=0.014), tub, (0.0, 0.0, 0.04))
    add_mesh_obj("Contents", box_bm(0.15, 0.11, 0.055, bevel=0.01), gunk, (0.0, 0.0, 0.042))
    add_mesh_obj("Lid", box_bm(0.195, 0.155, 0.018, bevel=0.006), lid, (0.0, 0.0, 0.086))
    export_glb("spoiled_tupperware.glb")


def build_frost_package():
    clear_scene()
    paper = make_mat("ButcherPaper", (0.82, 0.84, 0.86, 1.0), 0.85)
    frost = make_mat("FrostCrust", (0.86, 0.93, 0.97, 1.0), 0.38)
    tape = make_mat("FreezerTape", (0.78, 0.72, 0.56, 1.0), 0.65)

    add_mesh_obj("Pack", box_bm(0.24, 0.16, 0.09, bevel=0.022), paper, (0.0, 0.0, 0.045))
    add_mesh_obj("FrostTop", box_bm(0.21, 0.13, 0.022, bevel=0.008), frost, (0.01, -0.01, 0.092))
    add_mesh_obj("Tape", box_bm(0.04, 0.165, 0.095), tape, (0.0, 0.0, 0.046))
    export_glb("frost_package.glb")


def build_dirty_dish_stack():
    clear_scene()
    plate = make_mat("DirtyPlate", (0.84, 0.82, 0.76, 1.0), 0.35)
    grime = make_mat("DishGrime", (0.52, 0.40, 0.28, 1.0), 0.68)
    mug = make_mat("OldMug", (0.48, 0.56, 0.60, 1.0), 0.32)

    for i in range(4):
        z = 0.015 + i * 0.026
        ox = math.sin(i * 1.4) * 0.014
        add_mesh_obj(f"Plate_{i}", cyl_bm(0.13, 0.145, 0.020, 20), plate, (ox, 0.0, z))
        add_mesh_obj(f"Spot_{i}", cyl_bm(0.06, 0.06, 0.004, 12), grime, (ox + 0.02, 0.01, z + 0.011))
    add_mesh_obj("Mug", cyl_bm(0.045, 0.048, 0.095, 16), mug, (0.01, 0.0, 0.155))
    export_glb("dirty_dish_stack.glb")


def build_expired_can():
    clear_scene()
    tin = make_mat("TinMetal", (0.72, 0.73, 0.74, 1.0), 0.36, 0.82)
    label = make_mat("OldLabel", (0.68, 0.32, 0.26, 1.0), 0.82)

    add_mesh_obj("Can", cyl_bm(0.044, 0.044, 0.125, 18), tin, (0.0, 0.0, 0.0625))
    add_mesh_obj("Label", cyl_bm(0.0455, 0.0455, 0.095, 18), label, (0.0, 0.0, 0.0625))
    export_glb("expired_can.glb")


def build_sponge():
    clear_scene()
    yellow = make_mat("SpongeYellow", (0.86, 0.74, 0.24, 1.0), 0.92)
    scour = make_mat("SpongeGreen", (0.20, 0.44, 0.24, 1.0), 0.96)

    add_mesh_obj("Foam", box_bm(0.12, 0.08, 0.032, bevel=0.008), yellow, (0.0, 0.0, 0.016))
    add_mesh_obj("ScourPad", box_bm(0.122, 0.082, 0.010, bevel=0.003), scour, (0.0, 0.0, 0.036))
    export_glb("sponge.glb")


if __name__ == "__main__":
    build_expired_carton()
    build_spoiled_tupperware()
    build_frost_package()
    build_dirty_dish_stack()
    build_expired_can()
    build_sponge()
    print("All Mom's House Section 4 assets generated!")
