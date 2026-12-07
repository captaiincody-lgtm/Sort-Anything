#!/usr/bin/env python3
"""
Blender 4.0+ Procedural 3D Asset Pipeline for Sort Anything! (Halloween Candy Edition)
Run via: blender --background --python art_pipeline/generate_blender_assets.py

Generates:
  - blender_src/candies_pack.blend       + 19 individual assets/models/candies/*.glb
  - blender_src/props_halloween.blend    + assets/models/props/*.glb
  - blender_src/pets_chaos.blend         + assets/models/pets/chaos_dog.glb & chaos_cat.glb
  - art_pipeline/candy_lineup_preview.png (Cycles/Workbench visual check!)

All candy meshes have their origin at bottom-center (Z = 0 in Blender -> Y = 0 in Godot)
for mathematically exact stacking, and use crisp nearest-neighbor pixel-art textures.
"""

import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX_DIR = os.path.join(BASE_DIR, "assets", "textures")
CANDY_TEX = os.path.join(TEX_DIR, "candies")
PROP_TEX = os.path.join(TEX_DIR, "props")
PET_TEX = os.path.join(TEX_DIR, "pets")

MODEL_DIR = os.path.join(BASE_DIR, "assets", "models")
CANDY_OUT = os.path.join(MODEL_DIR, "candies")
PROP_OUT = os.path.join(MODEL_DIR, "props")
PET_OUT = os.path.join(MODEL_DIR, "pets")
BLEND_OUT = os.path.join(BASE_DIR, "blender_src")

for d in (CANDY_OUT, PROP_OUT, PET_OUT, BLEND_OUT):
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

def build_wrapper_bar(name, tex_file, length=0.14, width=0.068, height=0.032, metallic=0.08):
    """Chocolate bar with crimped triangular wrapper ends!"""
    bm = bmesh.new()
    # Main bar body
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(length * 0.72, width, height), verts=bm.verts)
    # Add crimped foil flaps on both X ends
    half_body = length * 0.36
    flap_len = length * 0.16
    for side in (-1.0, 1.0):
        x_in = side * half_body
        x_out = side * (half_body + flap_len)
        v1 = bm.verts.new((x_in, -width * 0.42, -height * 0.25))
        v2 = bm.verts.new((x_in, width * 0.42, -height * 0.25))
        v3 = bm.verts.new((x_in, width * 0.42, height * 0.25))
        v4 = bm.verts.new((x_in, -width * 0.42, height * 0.25))
        v5 = bm.verts.new((x_out, -width * 0.54, -height * 0.07))
        v6 = bm.verts.new((x_out, width * 0.54, -height * 0.07))
        v7 = bm.verts.new((x_out, width * 0.54, height * 0.07))
        v8 = bm.verts.new((x_out, -width * 0.54, height * 0.07))
        for quad in [(v1, v2, v6, v5), (v4, v8, v7, v3), (v2, v3, v7, v6), (v1, v5, v8, v4), (v5, v6, v7, v8)]:
            try:
                bm.faces.new(quad)
            except ValueError:
                pass
    mat = make_pixel_material(f"mat_{name}", os.path.join(CANDY_TEX, tex_file), roughness=0.35, metallic=metallic)
    return finalize_mesh(bm, name, mat, uv_mode="box")


def build_pb_cup():
    """Fluted ridged peanut butter cup (wide flat disc, stacks great!)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=16,
        radius1=0.044, radius2=0.056, depth=0.032
    )
    # Flute every alternating perimeter vertex slightly for iconic crinkle wrapper look!
    for v in bm.verts:
        r = math.hypot(v.co.x, v.co.y)
        if r > 0.03:
            ang = math.atan2(v.co.y, v.co.x)
            flute = 1.0 + 0.06 * math.cos(ang * 8.0)
            v.co.x *= flute
            v.co.y *= flute
    mat = make_pixel_material("mat_pb_cup", os.path.join(CANDY_TEX, "pb_cup.png"), roughness=0.5)
    return finalize_mesh(bm, "pb_cup", mat, uv_mode="cylindrical")


def build_gummy_worm():
    """Chunky S-curved segmented gummy worm lying flat so it stacks nicely."""
    bm = bmesh.new()
    steps = 11
    rings = []
    segs = 8
    radius = 0.017
    for i in range(steps):
        u = i / (steps - 1)
        x = (u - 0.5) * 0.145
        y = math.sin(u * math.pi * 2.0) * 0.026
        z = 0.018
        # Tangent
        dx = 0.145
        dy = math.cos(u * math.pi * 2.0) * 0.026 * math.pi * 2.0
        tang = Vector((dx, dy, 0.0)).normalized()
        side = Vector((-tang.y, tang.x, 0.0))
        up = Vector((0.0, 0.0, 1.0))
        # Slightly pinched segments for gummy ring charm
        r = radius * (0.72 if i in (0, steps - 1) else (1.06 if i % 2 == 0 else 0.92))
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            p = Vector((x, y, z)) + side * (math.cos(a) * r) + up * (math.sin(a) * r)
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for i in range(steps - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    mat = make_pixel_material("mat_gummy_worm", os.path.join(CANDY_TEX, "gummy_worm.png"), roughness=0.25)
    return finalize_mesh(bm, "gummy_worm", mat, uv_mode="top_planar")


def build_lollipop():
    """Chunky rainbow swirl disc lollipop lying flat with white pixel stick."""
    bm = bmesh.new()
    # Flat disc head
    res = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=14, radius1=0.044, radius2=0.044, depth=0.022)
    bmesh.ops.translate(bm, vec=(0.032, 0.0, 0.011), verts=res["verts"])
    # Stick
    stick = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6, radius1=0.006, radius2=0.006, depth=0.088)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2.0, 3, "Y"), verts=stick["verts"])
    bmesh.ops.translate(bm, vec=(-0.036, 0.0, 0.011), verts=stick["verts"])
    mat = make_pixel_material("mat_lollipop", os.path.join(CANDY_TEX, "lollipop.png"), roughness=0.2)
    return finalize_mesh(bm, "lollipop", mat, uv_mode="top_planar")


def build_candy_corn():
    """Chunky iconic 3-band triangular pyramid candy corn!"""
    bm = bmesh.new()
    # Bottom trapezoid base + rounded top tip
    b_verts = [
        bm.verts.new((-0.038, -0.022, 0.0)),
        bm.verts.new((0.038, -0.022, 0.0)),
        bm.verts.new((0.038, 0.022, 0.0)),
        bm.verts.new((-0.038, 0.022, 0.0)),
    ]
    m_verts = [
        bm.verts.new((-0.024, -0.019, 0.045)),
        bm.verts.new((0.024, -0.019, 0.045)),
        bm.verts.new((0.024, 0.019, 0.045)),
        bm.verts.new((-0.024, 0.019, 0.045)),
    ]
    t_verts = [
        bm.verts.new((-0.010, -0.011, 0.084)),
        bm.verts.new((0.010, -0.011, 0.084)),
        bm.verts.new((0.010, 0.011, 0.084)),
        bm.verts.new((-0.010, 0.011, 0.084)),
    ]
    bm.faces.new(b_verts[::-1])
    bm.faces.new(t_verts)
    for ring_a, ring_b in ((b_verts, m_verts), (m_verts, t_verts)):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((ring_a[i], ring_a[j], ring_b[j], ring_b[i]))
    mat = make_pixel_material("mat_candy_corn", os.path.join(CANDY_TEX, "candy_corn.png"), roughness=0.35)
    return finalize_mesh(bm, "candy_corn", mat, uv_mode="front_planar")


def build_sphere_candy(name, tex_file, radius=0.044, roughness=0.22):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=radius)
    # Slightly flatten bottom so spheres sit neatly when stacked!
    for v in bm.verts:
        if v.co.z < -radius * 0.78:
            v.co.z = -radius * 0.78
    mat = make_pixel_material(f"mat_{name}", os.path.join(CANDY_TEX, tex_file), roughness=roughness)
    return finalize_mesh(bm, name, mat, uv_mode="front_planar" if name == "eyeball_gum" else "spherical")


def build_fizz_rocket():
    """Pastel roll of fizzy tablets with twisted cellophane bow ends!"""
    bm = bmesh.new()
    body = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=10, radius1=0.021, radius2=0.021, depth=0.095)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2.0, 3, "Y"), verts=body["verts"])
    for side in (-1.0, 1.0):
        flare = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.006, radius2=0.024, depth=0.024)
        rot_ang = math.pi / 2.0 if side > 0 else -math.pi / 2.0
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(rot_ang, 3, "Y"), verts=flare["verts"])
        bmesh.ops.translate(bm, vec=(side * 0.058, 0.0, 0.0), verts=flare["verts"])
    mat = make_pixel_material("mat_fizz_rocket", os.path.join(CANDY_TEX, "fizz_rocket.png"), roughness=0.28)
    return finalize_mesh(bm, "fizz_rocket", mat, uv_mode="box")


def build_sour_belt():
    """Wavy rainbow sugar-dusted flat sour belt ribbon."""
    bm = bmesh.new()
    segs = 10
    length = 0.145
    width = 0.056
    thick = 0.011
    top_rings = []
    bot_rings = []
    for i in range(segs + 1):
        u = i / segs
        x = (u - 0.5) * length
        z = math.sin(u * math.pi * 2.5) * 0.008 + 0.012
        t0 = bm.verts.new((x, -width * 0.5, z + thick * 0.5))
        t1 = bm.verts.new((x, width * 0.5, z + thick * 0.5))
        b0 = bm.verts.new((x, -width * 0.5, z - thick * 0.5))
        b1 = bm.verts.new((x, width * 0.5, z - thick * 0.5))
        top_rings.append((t0, t1))
        bot_rings.append((b0, b1))
    for i in range(segs):
        bm.faces.new((top_rings[i][0], top_rings[i + 1][0], top_rings[i + 1][1], top_rings[i][1]))
        bm.faces.new((bot_rings[i][1], bot_rings[i + 1][1], bot_rings[i + 1][0], bot_rings[i][0]))
        bm.faces.new((bot_rings[i][0], bot_rings[i + 1][0], top_rings[i + 1][0], top_rings[i][0]))
        bm.faces.new((top_rings[i][1], top_rings[i + 1][1], bot_rings[i + 1][1], bot_rings[i][1]))
    bm.faces.new((bot_rings[0][0], top_rings[0][0], top_rings[0][1], bot_rings[0][1]))
    bm.faces.new((bot_rings[-1][1], top_rings[-1][1], top_rings[-1][0], bot_rings[-1][0]))
    mat = make_pixel_material("mat_sour_belt", os.path.join(CANDY_TEX, "sour_belt.png"), roughness=0.65)
    return finalize_mesh(bm, "sour_belt", mat, uv_mode="top_planar")


def build_boo_mallow():
    """Adorable puffy marshmallow ghost!"""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=10, radius=0.044)
    for v in bm.verts:
        if v.co.z < 0.0:
            # Stretch lower half into cute ghost skirt with scalloped waves
            v.co.z = max(-0.046, v.co.z * 1.15)
            ang = math.atan2(v.co.y, v.co.x)
            wave = 1.0 + 0.12 * math.cos(ang * 6.0)
            v.co.x *= wave
            v.co.y *= wave
            if v.co.z < -0.04:
                v.co.z = -0.044
    mat = make_pixel_material("mat_boo_mallow", os.path.join(CANDY_TEX, "boo_mallow.png"), roughness=0.75)
    return finalize_mesh(bm, "boo_mallow", mat, uv_mode="front_planar")


def build_taffy_squish():
    """Plump twisted-end taffy pillow!"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(0.072, 0.056, 0.038), verts=bm.verts)
    for side in (-1.0, 1.0):
        bow = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6, radius1=0.008, radius2=0.028, depth=0.028)
        rot_ang = math.pi / 2.0 if side > 0 else -math.pi / 2.0
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(rot_ang, 3, "Y"), verts=bow["verts"])
        bmesh.ops.translate(bm, vec=(side * 0.048, 0.0, 0.0), verts=bow["verts"])
    mat = make_pixel_material("mat_taffy_squish", os.path.join(CANDY_TEX, "taffy_squish.png"), roughness=0.35)
    return finalize_mesh(bm, "taffy_squish", mat, uv_mode="box")


def build_caramel_apple():
    """Glossy dipped mini caramel apple on a chunky wooden stick!"""
    bm = bmesh.new()
    apple = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=0.045)
    for v in apple["verts"]:
        v.co.z *= 0.92
        if v.co.z < -0.036:
            v.co.z = -0.036
    stick = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6, radius1=0.007, radius2=0.008, depth=0.055)
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.058), verts=stick["verts"])
    mat = make_pixel_material("mat_caramel_apple", os.path.join(CANDY_TEX, "caramel_apple.png"), roughness=0.18)
    return finalize_mesh(bm, "caramel_apple", mat, uv_mode="cylindrical")


def build_licorice_twist():
    """Glossy twisted ruby licorice rope."""
    bm = bmesh.new()
    steps = 10
    segs = 6
    rings = []
    for i in range(steps):
        u = i / (steps - 1)
        x = (u - 0.5) * 0.145
        twist = u * math.pi * 3.0
        ring = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs + twist
            r = 0.017 * (1.16 if s % 2 == 0 else 0.82)
            ring.append(bm.verts.new((x, math.cos(a) * r, math.sin(a) * r)))
        rings.append(ring)
    for i in range(steps - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    mat = make_pixel_material("mat_licorice_twist", os.path.join(CANDY_TEX, "licorice_twist.png"), roughness=0.2)
    return finalize_mesh(bm, "licorice_twist", mat, uv_mode="box")


def build_wrapped_disc(name, tex_file):
    """Flat mint/butterscotch disc with clear twisted cellophane side wings!"""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=12, radius1=0.040, radius2=0.040, depth=0.022)
    for side in (-1.0, 1.0):
        wing = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6, radius1=0.007, radius2=0.026, depth=0.024)
        rot_ang = math.pi / 2.0 if side > 0 else -math.pi / 2.0
        bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(rot_ang, 3, "Y"), verts=wing["verts"])
        bmesh.ops.translate(bm, vec=(side * 0.048, 0.0, 0.0), verts=wing["verts"])
    mat = make_pixel_material(f"mat_{name}", os.path.join(CANDY_TEX, tex_file), roughness=0.22)
    return finalize_mesh(bm, name, mat, uv_mode="top_planar")


def build_gold_coin():
    """Chunky shiny embossed chocolate gold coin!"""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=14, radius1=0.046, radius2=0.046, depth=0.016)
    mat = make_pixel_material("mat_gold_coin", os.path.join(CANDY_TEX, "gold_coin.png"), roughness=0.28, metallic=0.65)
    return finalize_mesh(bm, "gold_coin", mat, uv_mode="top_planar")


def build_sour_skull():
    """Chunky stylized 3D pixel-skull hard candy!"""
    bm = bmesh.new()
    # Cranium
    cranium = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(0.072, 0.068, 0.052), verts=cranium["verts"])
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.052), verts=cranium["verts"])
    # Jaw
    jaw = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(0.048, 0.054, 0.028), verts=jaw["verts"])
    bmesh.ops.translate(bm, vec=(0.0, -0.004, 0.014), verts=jaw["verts"])
    mat = make_pixel_material("mat_sour_skull", os.path.join(CANDY_TEX, "sour_skull.png"), roughness=0.3)
    return finalize_mesh(bm, "sour_skull", mat, uv_mode="front_planar")


def build_all_candies():
    clear_scene()
    builders = [
        ("snockers", lambda: build_wrapper_bar("snockers", "snockers.png", 0.145, 0.064, 0.032, 0.1)),
        ("pb_cup", build_pb_cup),
        ("gummy_worm", build_gummy_worm),
        ("lollipop", build_lollipop),
        ("candy_corn", build_candy_corn),
        ("jawbreaker", lambda: build_sphere_candy("jawbreaker", "jawbreaker.png", 0.042, 0.18)),
        ("fizz_rocket", build_fizz_rocket),
        ("sour_belt", build_sour_belt),
        ("eyeball_gum", lambda: build_sphere_candy("eyeball_gum", "eyeball_gum.png", 0.043, 0.15)),
        ("boo_mallow", build_boo_mallow),
        ("astro_crunch", lambda: build_wrapper_bar("astro_crunch", "astro_crunch.png", 0.142, 0.062, 0.030, 0.25)),
        ("taffy_squish", build_taffy_squish),
        ("caramel_apple", build_caramel_apple),
        ("licorice_twist", build_licorice_twist),
        ("mint_disc", lambda: build_wrapped_disc("mint_disc", "mint_disc.png")),
        ("gold_coin", build_gold_coin),
        ("sour_skull", build_sour_skull),
        ("butter_drop", lambda: build_wrapped_disc("butter_drop", "butter_drop.png")),
        ("golden_king", lambda: build_wrapper_bar("golden_king", "golden_king.png", 0.22, 0.095, 0.044, 0.72)),
    ]

    objs = []
    for idx, (cid, fn) in enumerate(builders):
        obj = fn()
        # Arrange nicely in a grid inside the .blend source file!
        col = idx % 6
        row = idx // 6
        obj.location = Vector((col * 0.24 - 0.6, row * 0.24 - 0.24, 0.0))
        export_glb([obj], os.path.join(CANDY_OUT, f"{cid}.glb"))
        objs.append(obj)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_OUT, "candies_pack.blend"))
    print(f"Saved candies_pack.blend and exported {len(objs)} candy GLBs!")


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


def build_hallway_door():
    """Chunky paneled wooden door with brass doorknob."""
    bm = bmesh.new()
    panel = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(1.35, 0.12, 2.45), verts=panel["verts"])
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 1.225), verts=panel["verts"])
    mat_door = make_pixel_material("mat_hall_door", os.path.join(PROP_TEX, "hallway_door.png"), roughness=0.62)
    door_obj = finalize_mesh(bm, "hallway_door_panel", mat_door, uv_mode="front_planar")

    bm2 = bmesh.new()
    knob = bmesh.ops.create_uvsphere(bm2, u_segments=8, v_segments=6, radius=0.065)
    bmesh.ops.translate(bm2, vec=(0.48, -0.10, 1.12), verts=knob["verts"])
    mat_brass = make_flat_material("mat_brass", (0.95, 0.76, 0.22, 1.0), roughness=0.25, metallic=0.8)
    knob_obj = finalize_mesh(bm2, "hallway_door_knob", mat_brass, uv_mode="box", place_bottom_at_zero=False)
    knob_obj.location = Vector((0.48, -0.10, 1.12))
    return [door_obj, knob_obj]


def build_halloween_candy_door():
    """Showstopping Halloween Candy Door: candy-motif plum panel, striped candy-shop frame,
    candy-corn doorknob, and festive overhanging striped candy awning!"""
    # Main candy-painted door panel
    bm = bmesh.new()
    panel = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(1.38, 0.12, 2.46), verts=panel["verts"])
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 1.23), verts=panel["verts"])
    mat_panel = make_pixel_material("mat_hc_door_panel", os.path.join(PROP_TEX, "door_halloween_candy.png"), roughness=0.52)
    panel_obj = finalize_mesh(bm, "hc_door_panel", mat_panel, uv_mode="front_planar")

    # Candy-striped arch frame (left post, right post, top header)
    bm_f = bmesh.new()
    frame_parts = [
        ((0.18, 0.22, 2.58), (-0.75, -0.04, 1.29)),
        ((0.18, 0.22, 2.58), (0.75, -0.04, 1.29)),
        ((1.72, 0.24, 0.22), (0.0, -0.05, 2.56)),
    ]
    for sc, tr in frame_parts:
        c = bmesh.ops.create_cube(bm_f, size=1.0)
        bmesh.ops.scale(bm_f, vec=sc, verts=c["verts"])
        bmesh.ops.translate(bm_f, vec=tr, verts=c["verts"])
    mat_frame = make_pixel_material("mat_hc_door_frame", os.path.join(PROP_TEX, "candy_frame_stripe.png"), roughness=0.42)
    frame_obj = finalize_mesh(bm_f, "hc_door_frame", mat_frame, uv_mode="box")

    # Striped pink-and-white Candy Shop Mini Awning jutting out over the door (-Y in Blender -> +Z in Godot!)
    bm_a = bmesh.new()
    awn = bmesh.ops.create_cube(bm_a, size=1.0)
    bmesh.ops.scale(bm_a, vec=(1.88, 0.68, 0.12), verts=awn["verts"])
    bmesh.ops.rotate(bm_a, cent=(0, 0, 0), matrix=Matrix.Rotation(-0.32, 3, "X"), verts=awn["verts"])
    mat_awn = make_pixel_material("mat_hc_door_awning", os.path.join(PROP_TEX, "candy_awning.png"), roughness=0.45)
    awn_obj = finalize_mesh(bm_a, "hc_door_awning", mat_awn, uv_mode="top_planar", place_bottom_at_zero=False)
    awn_obj.location = Vector((0.0, -0.34, 2.55))

    # Giant Candy-Corn Doorknob!
    bm_k = bmesh.new()
    knob = bmesh.ops.create_cone(bm_k, cap_ends=True, cap_tris=False, segments=8, radius1=0.075, radius2=0.02, depth=0.14)
    bmesh.ops.rotate(bm_k, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2.0, 3, "X"), verts=knob["verts"])
    mat_corn = make_pixel_material("mat_hc_knob", os.path.join(CANDY_TEX, "candy_corn.png"), roughness=0.28)
    knob_obj = finalize_mesh(bm_k, "hc_door_knob", mat_corn, uv_mode="front_planar", place_bottom_at_zero=False)
    knob_obj.location = Vector((0.48, -0.11, 1.12))

    return [panel_obj, frame_obj, awn_obj, knob_obj]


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

    door_parts = build_hallway_door()
    export_glb(door_parts, os.path.join(PROP_OUT, "hallway_door.glb"))
    for p in door_parts:
        p.location.x += 3.0
        p.location.y += 4.2

    hc_door_parts = build_halloween_candy_door()
    export_glb(hc_door_parts, os.path.join(PROP_OUT, "halloween_candy_door.glb"))
    for p in hc_door_parts:
        p.location.x -= 3.0
        p.location.y += 4.2

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_OUT, "props_halloween.blend"))
    print("Saved props_halloween.blend and exported all prop GLBs!")


# ---------------------------------------------------------------------------
# 3. CHAOS PETS: BARNABY THE ZOOMIES PUP & MOCHI THE CHAOS CAT!
# ---------------------------------------------------------------------------

def make_box_part(name, size, center, mat, uv_mode="box"):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    obj = finalize_mesh(bm, name, mat, uv_mode=uv_mode, place_bottom_at_zero=False)
    obj.location = Vector(center)
    return obj


def build_chaos_dog():
    """Barnaby the Zoomies Pup — chunky pixelated-3D golden pup with floppy ears & wagging tail!"""
    mat_fur = make_pixel_material("mat_dog_fur", os.path.join(PET_TEX, "dog_fur.png"), roughness=0.72)
    mat_face = make_pixel_material("mat_dog_face", os.path.join(PET_TEX, "dog_face.png"), roughness=0.68)
    parts = [
        # Torso
        make_box_part("Dog_Body", (0.38, 0.62, 0.30), (0.0, 0.0, 0.34), mat_fur),
        # Head (+Y forward in Blender -> -Z in Godot? Let's face -Y in Blender so front faces +Z in Godot!)
        make_box_part("Dog_Head", (0.34, 0.32, 0.30), (0.0, -0.34, 0.52), mat_face, uv_mode="front_planar"),
        # Snout
        make_box_part("Dog_Snout", (0.18, 0.14, 0.13), (0.0, -0.53, 0.46), mat_fur),
        # Floppy Ears
        make_box_part("Dog_EarL", (0.08, 0.14, 0.20), (-0.19, -0.32, 0.50), mat_fur),
        make_box_part("Dog_EarR", (0.08, 0.14, 0.20), (0.19, -0.32, 0.50), mat_fur),
        # 4 stubby legs
        make_box_part("Dog_LegFL", (0.11, 0.11, 0.22), (-0.13, -0.21, 0.11), mat_fur),
        make_box_part("Dog_LegFR", (0.11, 0.11, 0.22), (0.13, -0.21, 0.11), mat_fur),
        make_box_part("Dog_LegBL", (0.11, 0.11, 0.22), (-0.13, 0.21, 0.11), mat_fur),
        make_box_part("Dog_LegBR", (0.11, 0.11, 0.22), (0.13, 0.21, 0.11), mat_fur),
        # Happy upright wagging tail
        make_box_part("Dog_Tail", (0.09, 0.10, 0.26), (0.0, 0.34, 0.52), mat_fur),
    ]
    return parts


def build_chaos_cat():
    """Mochi the Chaos Cat — sleek chunky calico pixel cat with pointy ears & arched tail!"""
    mat_fur = make_pixel_material("mat_cat_fur", os.path.join(PET_TEX, "cat_fur.png"), roughness=0.65)
    mat_face = make_pixel_material("mat_cat_face", os.path.join(PET_TEX, "cat_face.png"), roughness=0.62)
    parts = [
        make_box_part("Cat_Body", (0.28, 0.50, 0.24), (0.0, 0.0, 0.28), mat_fur),
        make_box_part("Cat_Head", (0.28, 0.26, 0.24), (0.0, -0.28, 0.44), mat_face, uv_mode="front_planar"),
        # Pointy ears
        make_box_part("Cat_EarL", (0.08, 0.08, 0.11), (-0.10, -0.27, 0.60), mat_fur),
        make_box_part("Cat_EarR", (0.08, 0.08, 0.11), (0.10, -0.27, 0.60), mat_fur),
        # 4 nimble legs
        make_box_part("Cat_LegFL", (0.08, 0.08, 0.18), (-0.10, -0.17, 0.09), mat_fur),
        make_box_part("Cat_LegFR", (0.08, 0.08, 0.18), (0.10, -0.17, 0.09), mat_fur),
        make_box_part("Cat_LegBL", (0.08, 0.08, 0.18), (-0.10, 0.17, 0.09), mat_fur),
        make_box_part("Cat_LegBR", (0.08, 0.08, 0.18), (0.10, 0.17, 0.09), mat_fur),
        # Tall swishing question-mark tail
        make_box_part("Cat_Tail1", (0.06, 0.06, 0.30), (0.0, 0.28, 0.48), mat_fur),
        make_box_part("Cat_Tail2", (0.06, 0.12, 0.06), (0.0, 0.33, 0.62), mat_fur),
    ]
    return parts


def build_all_pets():
    clear_scene()
    dog_parts = build_chaos_dog()
    export_glb(dog_parts, os.path.join(PET_OUT, "chaos_dog.glb"))
    for p in dog_parts:
        p.location.x -= 0.7

    cat_parts = build_chaos_cat()
    export_glb(cat_parts, os.path.join(PET_OUT, "chaos_cat.glb"))
    for p in cat_parts:
        p.location.x += 0.7

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_OUT, "pets_chaos.blend"))
    print("Saved pets_chaos.blend and exported chaos_dog.glb & chaos_cat.glb!")


def main():
    build_all_candies()
    build_all_props()
    build_all_pets()
    print("ALL BLENDER ASSETS BUILT AND EXPORTED SUCCESSFULLY!")


if __name__ == "__main__":
    main()
