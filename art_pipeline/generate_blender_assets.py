#!/usr/bin/env python3
"""
Blender 4.0+ Procedural 3D Asset Pipeline for Sort Anything! (Halloween Candy Edition)
Run via: blender --background --python art_pipeline/generate_blender_assets.py

Generates:
  - blender_src/candies_pack.blend       + 19 individual assets/models/candies/*.glb
  - blender_src/props_halloween.blend    + assets/models/props/*.glb
  - assets/models/pets/chaos_dog.glb & chaos_cat.glb from the edited pets_chaos.blend
  - assets/textures/candies/*.png (run tests/candy_art.tscn -- --icons for labels)

All candy meshes have their origin at bottom-center (Z = 0 in Blender -> Y = 0 in Godot)
for mathematically exact stacking, and use crisp nearest-neighbor pixel-art textures.
"""

import os
import runpy
import sys
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(BASE_DIR, "assets", "textures")
CANDY_TEX = os.path.join(TEX_DIR, "candies")
PROP_TEX = os.path.join(TEX_DIR, "props")

MODEL_DIR = os.path.join(BASE_DIR, "assets", "models")
CANDY_OUT = os.path.join(MODEL_DIR, "candies")
PROP_OUT = os.path.join(MODEL_DIR, "props")
BLEND_OUT = os.path.join(BASE_DIR, "blender_src")

for d in (CANDY_OUT, PROP_OUT, BLEND_OUT):
    os.makedirs(d, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pixel_material(name, tex_path, roughness=0.45, metallic=0.0, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic

    tex = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.load(tex_path, check_existing=True)
    img.pack()
    tex.image = img
    tex.interpolation = "Closest"

    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if emission_strength > 0.0:
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_flat_material(name, rgba, roughness=0.5, metallic=0.0, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def finalize_mesh(bm, name, mat, uv_mode="box", place_bottom_at_zero=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # Shift so min Z == 0 and X/Y centered
    if bm.verts:
        xs = [v.co.x for v in bm.verts]
        ys = [v.co.y for v in bm.verts]
        zs = [v.co.z for v in bm.verts]
        cx = 0.5 * (min(xs) + max(xs))
        cy = 0.5 * (min(ys) + max(ys))
        dz = -min(zs) if place_bottom_at_zero else -0.5 * (min(zs) + max(zs))
        for v in bm.verts:
            v.co.x -= cx
            v.co.y -= cy
            v.co.z += dz

    # Assign clean pixel-friendly UVs
    uv_layer = bm.loops.layers.uv.verify()
    xs = [v.co.x for v in bm.verts] or [0.0]
    ys = [v.co.y for v in bm.verts] or [0.0]
    zs = [v.co.z for v in bm.verts] or [0.0]
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    min_z, max_z = min(zs), max(zs)
    sx = max(max_x - min_x, 1e-4)
    sy = max(max_y - min_y, 1e-4)
    sz = max(max_z - min_z, 1e-4)

    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            nx = (co.x - min_x) / sx
            ny = (co.y - min_y) / sy
            nz = (co.z - min_z) / sz
            if uv_mode == "top_planar":
                u, v = nx, ny
            elif uv_mode == "front_planar":
                u, v = nx, nz
            elif uv_mode == "cylindrical":
                ang = (math.atan2(co.y, co.x) + math.pi) / (2.0 * math.pi)
                u, v = ang, nz
            elif uv_mode == "spherical":
                ang = (math.atan2(co.y, co.x) + math.pi) / (2.0 * math.pi)
                u, v = ang, nz
            else:  # box projection
                if az >= ax and az >= ay:
                    u, v = nx, ny
                elif ay >= ax:
                    u, v = nx, nz
                else:
                    u, v = ny, nz
            loop[uv_layer].uv = (max(0.01, min(0.99, u)), max(0.01, min(0.99, v)))

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    # Keep crisp faceted/chunky pixel shading
    for p in mesh.polygons:
        p.use_smooth = False

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def export_glb(objects, filepath):
    bpy.ops.object.select_all(action="DESELECT")
    saved_locs = {}
    for o in objects:
        o.select_set(True)
        saved_locs[o] = o.location.copy()
    # Export centered at world origin if single object
    if len(objects) == 1:
        objects[0].location = Vector((0.0, 0.0, 0.0))
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    for o, loc in saved_locs.items():
        o.location = loc


# ---------------------------------------------------------------------------
# 1. CANDY MESH BUILDERS (18 varieties + Golden King-Size!)
# ---------------------------------------------------------------------------

def build_all_candies():
    # Build the single-surface meshes and their pixel atlases together.
    runpy.run_path(os.path.join(BASE_DIR, "art_pipeline", "candy_shop.py"), run_name="__main__")


# ---------------------------------------------------------------------------
# 2. HALLOWEEN ROOM & HALLWAY PROPS
# ---------------------------------------------------------------------------

def build_candy_bag(name, tex_file):
    """Giant bulging open-top Halloween candy pillowcase/sack!"""
    bm = bmesh.new()
    segs = 14
    profile = [
        (0.00, 0.44),
        (0.14, 0.56),
        (0.38, 0.58),
        (0.62, 0.50),
        (0.80, 0.44),
        (0.92, 0.54),  # Flared open rolled top cuff!
    ]
    rings = []
    for z, rad in profile:
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            wobble = 1.0 + 0.06 * math.sin(a * 3.0 + z * 4.0)
            ring.append(bm.verts.new((math.cos(a) * rad * wobble, math.sin(a) * rad * wobble, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
    # Bottom cap
    bm.faces.new(rings[0][::-1])
    # Inner bag hollow recess so overflowing candy sits inside!
    inner_top = []
    for v in rings[-1]:
        inner_top.append(bm.verts.new((v.co.x * 0.88, v.co.y * 0.88, v.co.z - 0.02)))
    inner_bot = []
    for v in rings[2]:
        inner_bot.append(bm.verts.new((v.co.x * 0.78, v.co.y * 0.78, 0.34)))
    for s in range(segs):
        s2 = (s + 1) % segs
        bm.faces.new((rings[-1][s], rings[-1][s2], inner_top[s2], inner_top[s]))
        bm.faces.new((inner_top[s], inner_top[s2], inner_bot[s2], inner_bot[s]))
    bm.faces.new(inner_bot)

    mat = make_pixel_material(f"mat_{name}", os.path.join(PROP_TEX, tex_file), roughness=0.78)
    return finalize_mesh(bm, name, mat, uv_mode="cylindrical")


def build_jack_o_lantern():
    bm = bmesh.new()
    body = bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=10, radius=0.28)
    for v in body["verts"]:
        v.co.z *= 0.82
        ang = math.atan2(v.co.y, v.co.x)
        rib = 1.0 + 0.07 * abs(math.cos(ang * 4.0))
        v.co.x *= rib
        v.co.y *= rib
        if v.co.z < -0.20:
            v.co.z = -0.20
    # Cute chunky stem on top
    stem = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6, radius1=0.045, radius2=0.025, depth=0.14)
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.25), verts=stem["verts"])
    mat = make_pixel_material("mat_jack", os.path.join(PROP_TEX, "jack_o_lantern.png"), roughness=0.55, emission_strength=0.35)
    return finalize_mesh(bm, "jack_o_lantern", mat, uv_mode="cylindrical")


def build_sorting_tray():
    """Wooden sorting tray with raised lip & angled front label plaque."""
    bm = bmesh.new()
    # Base slab (1.15m x 0.90m x 0.04m)
    base = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(1.15, 0.90, 0.04), verts=base["verts"])
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.02), verts=base["verts"])
    # 4 raised wooden rim bars
    rims = [
        ((1.15, 0.05, 0.07), (0.0, 0.425, 0.055)),
        ((1.15, 0.05, 0.07), (0.0, -0.425, 0.055)),
        ((0.05, 0.90, 0.07), (0.55, 0.0, 0.055)),
        ((0.05, 0.90, 0.07), (-0.55, 0.0, 0.055)),
    ]
    for sc, tr in rims:
        r = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=sc, verts=r["verts"])
        bmesh.ops.translate(bm, vec=tr, verts=r["verts"])
    mat = make_pixel_material("mat_sorting_tray", os.path.join(PROP_TEX, "sorting_tray.png"), roughness=0.62)
    return finalize_mesh(bm, "sorting_tray", mat, uv_mode="top_planar")


def build_pumpkin_bucket():
    """Held Trick-or-Treat orange pumpkin pail with black arched handle!"""
    bm = bmesh.new()
    segs = 14
    rings = []
    profile = [(0.0, 0.14), (0.07, 0.19), (0.16, 0.20), (0.23, 0.17), (0.26, 0.155)]
    for z, rad in profile:
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            rib = 1.0 + 0.045 * abs(math.cos(a * 4.0))
            ring.append(bm.verts.new((math.cos(a) * rad * rib, math.sin(a) * rad * rib, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
    bm.faces.new(rings[0][::-1])
    # Hollow interior
    inner_top = [bm.verts.new((v.co.x * 0.86, v.co.y * 0.86, 0.25)) for v in rings[-1]]
    inner_bot = [bm.verts.new((v.co.x * 0.78, v.co.y * 0.78, 0.05)) for v in rings[1]]
    for s in range(segs):
        s2 = (s + 1) % segs
        bm.faces.new((rings[-1][s], rings[-1][s2], inner_top[s2], inner_top[s]))
        bm.faces.new((inner_top[s], inner_top[s2], inner_bot[s2], inner_bot[s]))
    bm.faces.new(inner_bot)

    mat = make_pixel_material("mat_pumpkin_bucket", os.path.join(PROP_TEX, "pumpkin_bucket.png"), roughness=0.35)
    bucket_obj = finalize_mesh(bm, "pumpkin_bucket", mat, uv_mode="cylindrical")
    return bucket_obj


def build_candy_cart():
    """Cute striped Candy Shop Upgrade Kiosk Stand!"""
    bm = bmesh.new()
    # Counter box
    box = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(1.6, 0.85, 0.95), verts=box["verts"])
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.475), verts=box["verts"])
    # Two awning poles
    for sx in (-0.72, 0.72):
        pole = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(0.08, 0.08, 1.3), verts=pole["verts"])
        bmesh.ops.translate(bm, vec=(sx, -0.35, 1.6), verts=pole["verts"])
    mat_wood = make_pixel_material("mat_cart_wood", os.path.join(PROP_TEX, "wood_warm.png"), roughness=0.65)
    base_obj = finalize_mesh(bm, "candy_cart_base", mat_wood, uv_mode="box")

    # Striped Awning roof
    bm2 = bmesh.new()
    roof = bmesh.ops.create_cube(bm2, size=1.0)
    bmesh.ops.scale(bm2, vec=(1.85, 1.15, 0.16), verts=roof["verts"])
    bmesh.ops.rotate(bm2, cent=(0, 0, 0), matrix=Matrix.Rotation(0.22, 3, "X"), verts=roof["verts"])
    bmesh.ops.translate(bm2, vec=(0.0, 0.0, 2.25), verts=roof["verts"])
    mat_awn = make_pixel_material("mat_cart_awning", os.path.join(PROP_TEX, "candy_awning.png"), roughness=0.55)
    roof_obj = finalize_mesh(bm2, "candy_cart_roof", mat_awn, uv_mode="top_planar", place_bottom_at_zero=False)
    roof_obj.location = Vector((0.0, 0.0, 2.25))
    return [base_obj, roof_obj]


def build_all_props():
    clear_scene()
    # Export 5 patterned bags!
    bag_files = ["bag_pumpkin", "bag_witch", "bag_ghost", "bag_stripe", "bag_bat"]
    for i, bf in enumerate(bag_files):
        bag = build_candy_bag(bf, f"{bf}.png")
        bag.location = Vector((i * 1.4 - 2.8, 0.0, 0.0))
        export_glb([bag], os.path.join(PROP_OUT, f"{bf}.glb"))

    jack = build_jack_o_lantern()
    jack.location = Vector((-2.0, 2.0, 0.0))
    export_glb([jack], os.path.join(PROP_OUT, "jack_o_lantern.glb"))

    tray = build_sorting_tray()
    tray.location = Vector((0.0, 2.0, 0.0))
    export_glb([tray], os.path.join(PROP_OUT, "sorting_tray.glb"))

    bucket = build_pumpkin_bucket()
    bucket.location = Vector((2.0, 2.0, 0.0))
    export_glb([bucket], os.path.join(PROP_OUT, "pumpkin_bucket.glb"))

    cart_parts = build_candy_cart()
    export_glb(cart_parts, os.path.join(PROP_OUT, "candy_cart.glb"))
    for p in cart_parts:
        p.location.y += 4.2

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_OUT, "props_halloween.blend"))
    print("Saved props_halloween.blend and exported all prop GLBs!")


def build_all_pets():
    # Keep the rigged source intact when regenerating all of the game assets.
    exporter = os.path.join(BASE_DIR, "art_pipeline", "export_chaos_pets.py")
    runpy.run_path(exporter, run_name="__main__")


def main():
    build_all_candies()
    build_all_props()
    build_all_pets()
    runpy.run_path(os.path.join(BASE_DIR, "art_pipeline", "doors.py"), run_name="__main__")
    print("ALL BLENDER ASSETS BUILT AND EXPORTED SUCCESSFULLY!")


if __name__ == "__main__":
    main()
