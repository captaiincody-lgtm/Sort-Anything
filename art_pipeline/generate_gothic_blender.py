#!/usr/bin/env python3
"""
Blender 4.0+ Gothic Room & Candy Jar Asset Builder for Sort Anything!
Run via: blender --background --python art_pipeline/generate_gothic_blender.py

Builds & exports:
  - assets/models/props/candy_jar.glb            (Clear wide-mouth apothecary glass jar)
  - assets/models/props/jar_lid.glb              (Vintage brass & cork lid for sealed 100% jars)
  - assets/models/props/halloween_candy_door.glb (Sleek gothic dark-oak & wrought-iron candy door)
  - assets/models/props/animatronic_frank.glb    (Chunky animatronic Frankenstein decoration)
  - assets/models/props/crt_tv.glb               (Retro 1980s CRT TV with bunny ears)
  - assets/models/props/spider.glb               (Chunky 8-legged crawling pixel spider)
  - The playable rat is exported separately by export_halloween_helpers.py.
  - assets/models/props/trick_or_treater.glb     (Smiling Halloween trick-or-treater kid)
  - assets/models/props/trinket_drop.glb         (Gleaming miniature trinket charm on window sill)
Saves source blend to blender_src/gothic_room_pack.blend.
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROP_TEX = os.path.join(BASE_DIR, "assets", "textures", "props")
PROP_OUT = os.path.join(BASE_DIR, "assets", "models", "props")
BLEND_OUT = os.path.join(BASE_DIR, "blender_src")
os.makedirs(PROP_OUT, exist_ok=True)
os.makedirs(BLEND_OUT, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pixel_mat(name, tex_path, roughness=0.55, metallic=0.0, emission_strength=0.0):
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


def make_flat_mat(name, rgba, roughness=0.45, metallic=0.0, alpha=1.0, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    if emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def finalize_mesh(bm, name, mat, uv_mode="box", place_bottom_at_zero=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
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
            if uv_mode == "front_planar":
                u, v = nx, nz
            elif uv_mode == "top_planar":
                u, v = nx, ny
            elif uv_mode == "cylindrical":
                u = (math.atan2(co.y, co.x) + math.pi) / (2.0 * math.pi)
                v = nz
            else:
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
    for p in mesh.polygons:
        p.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat:
        obj.data.materials.append(mat)
    return obj


def box_part(name, size, center, mat, uv_mode="box", rot_euler=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    obj = finalize_mesh(bm, name, mat, uv_mode=uv_mode, place_bottom_at_zero=False)
    obj.location = Vector(center)
    obj.rotation_euler = rot_euler
    return obj


def export_glb(objects, filepath):
    bpy.ops.object.select_all(action="DESELECT")
    saved = {o: o.location.copy() for o in objects}
    for o in objects:
        o.select_set(True)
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
    for o, loc in saved.items():
        o.location = loc


def build_candy_jar():
    """Clear wide-mouth glass apothecary candy jar (radius ~0.23m, height ~0.58m)."""
    bm = bmesh.new()
    segs = 14
    profile = [
        (0.00, 0.20),
        (0.03, 0.24),
        (0.45, 0.24),
        (0.50, 0.20),
        (0.54, 0.19),
        (0.58, 0.215),  # Flared glass jar rim!
    ]
    rings = []
    for z, rad in profile:
        ring = [bm.verts.new((math.cos(2 * math.pi * s / segs) * rad, math.sin(2 * math.pi * s / segs) * rad, z)) for s in range(segs)]
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[i][s], rings[i][s2], rings[i + 1][s2], rings[i + 1][s]))
    # Bottom glass disc
    bm.faces.new(rings[0][::-1])
    # Rim thickness lip
    inner_top = [bm.verts.new((v.co.x * 0.90, v.co.y * 0.90, 0.58)) for v in rings[-1]]
    for s in range(segs):
        s2 = (s + 1) % segs
        bm.faces.new((rings[-1][s], rings[-1][s2], inner_top[s2], inner_top[s]))

    mat_glass = make_flat_mat("mat_jar_glass", (0.82, 0.93, 1.0, 1.0), roughness=0.12, metallic=0.05, alpha=0.28)
    return finalize_mesh(bm, "candy_jar", mat_glass, uv_mode="cylindrical")


def build_jar_lid():
    """Vintage brass & cork apothecary jar stopper lid with top finial knob!"""
    bm = bmesh.new()
    # Lower cork plug
    cork = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=14, radius1=0.17, radius2=0.185, depth=0.05)
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.025), verts=cork["verts"])
    # Wide brass flange cap
    cap = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=14, radius1=0.225, radius2=0.21, depth=0.055)
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.075), verts=cap["verts"])
    # Cute rounded finial knob handle on top!
    knob = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=0.052)
    bmesh.ops.translate(bm, vec=(0.0, 0.0, 0.14), verts=knob["verts"])

    mat_lid = make_pixel_mat("mat_jar_lid", os.path.join(PROP_TEX, "jar_lid_brass.png"), roughness=0.32, metallic=0.55)
    return finalize_mesh(bm, "jar_lid", mat_lid, uv_mode="cylindrical")


def build_gothic_halloween_door():
    """Sleek, less cluttered, gothic dark-oak & wrought-iron door with clean candy-jar emblem!"""
    mat_panel = make_pixel_mat("mat_gothic_hdoor", os.path.join(PROP_TEX, "gothic_door_halloween.png"), roughness=0.6)
    mat_iron = make_pixel_mat("mat_gothic_iron", os.path.join(PROP_TEX, "gothic_iron.png"), roughness=0.42, metallic=0.65)
    mat_brass = make_flat_mat("mat_gothic_brass", (0.85, 0.65, 0.24, 1.0), roughness=0.3, metallic=0.75)

    panel = box_part("GothicDoor_Panel", (1.36, 0.12, 2.46), (0.0, 0.0, 1.23), mat_panel, uv_mode="front_planar")
    # Refined dark wrought-iron gothic door frame & pointed peak trim!
    left_p = box_part("GothicDoor_FrameL", (0.14, 0.20, 2.58), (-0.74, -0.03, 1.29), mat_iron)
    right_p = box_part("GothicDoor_FrameR", (0.14, 0.20, 2.58), (0.74, -0.03, 1.29), mat_iron)
    top_p = box_part("GothicDoor_FrameT", (1.66, 0.22, 0.16), (0.0, -0.04, 2.54), mat_iron)
    peak_l = box_part("GothicDoor_PeakL", (0.85, 0.18, 0.12), (-0.34, -0.04, 2.74), mat_iron, rot_euler=(0, -0.42, 0))
    peak_r = box_part("GothicDoor_PeakR", (0.85, 0.18, 0.12), (0.34, -0.04, 2.74), mat_iron, rot_euler=(0, 0.42, 0))
    # Classic ornate brass ring handle on front (-Y in Blender -> +Z in Godot!)
    handle = box_part("GothicDoor_Handle", (0.08, 0.10, 0.16), (0.48, -0.10, 1.12), mat_brass)
    return [panel, left_p, right_p, top_p, peak_l, peak_r, handle]


def build_animatronic_frank():
    """Chunky pixelated-3D Animatronic Frankenstein on a haunted wooden display base!"""
    mat_face = make_pixel_mat("mat_frank_face", os.path.join(PROP_TEX, "frank_face.png"), roughness=0.65)
    mat_suit = make_pixel_mat("mat_frank_suit", os.path.join(PROP_TEX, "frank_suit.png"), roughness=0.75)
    mat_skin = make_flat_mat("mat_frank_skin", (0.38, 0.65, 0.30, 1.0), roughness=0.65)
    mat_iron = make_pixel_mat("mat_frank_bolt", os.path.join(PROP_TEX, "gothic_iron.png"), roughness=0.35, metallic=0.8)
    mat_base = make_pixel_mat("mat_frank_base", os.path.join(PROP_TEX, "dark_wood.png"), roughness=0.72)

    parts = [
        # Display pedestal base
        box_part("Frank_Pedestal", (0.95, 0.85, 0.14), (0.0, 0.0, 0.07), mat_base),
        # Chunky boots & legs
        box_part("Frank_LegL", (0.20, 0.22, 0.68), (-0.17, 0.0, 0.48), mat_suit),
        box_part("Frank_LegR", (0.20, 0.22, 0.68), (0.17, 0.0, 0.48), mat_suit),
        # Broad boxy haunted jacket torso
        box_part("Frank_Torso", (0.64, 0.36, 0.72), (0.0, 0.0, 1.16), mat_suit, uv_mode="front_planar"),
        # Iconic boxy flat-top stitched head (faces -Y -> +Z in Godot!)
        box_part("Frank_Head", (0.42, 0.38, 0.46), (0.0, -0.02, 1.78), mat_face, uv_mode="front_planar"),
        # Neck bolts sticking out both sides!
        box_part("Frank_BoltL", (0.14, 0.07, 0.07), (-0.26, -0.02, 1.62), mat_iron),
        box_part("Frank_BoltR", (0.14, 0.07, 0.07), (0.26, -0.02, 1.62), mat_iron),
        # Outstretched spooky animatronic arms!
        box_part("Frank_ArmL", (0.18, 0.64, 0.18), (-0.42, -0.28, 1.36), mat_suit),
        box_part("Frank_HandL", (0.15, 0.16, 0.15), (-0.42, -0.64, 1.36), mat_skin),
        box_part("Frank_ArmR", (0.18, 0.64, 0.18), (0.42, -0.28, 1.36), mat_suit),
        box_part("Frank_HandR", (0.15, 0.16, 0.15), (0.42, -0.64, 1.36), mat_skin),
    ]
    return parts


def build_crt_tv():
    """Chunky 1980s retro CRT TV with rabbit-ear antennas (screen overlay added live in Godot!)."""
    mat_case = make_pixel_mat("mat_crt_case", os.path.join(PROP_TEX, "crt_casing.png"), roughness=0.55)
    mat_iron = make_pixel_mat("mat_crt_ant", os.path.join(PROP_TEX, "gothic_iron.png"), roughness=0.3, metallic=0.8)
    parts = [
        # Main boxy CRT shell
        box_part("CRT_Body", (0.76, 0.56, 0.62), (0.0, 0.0, 0.31), mat_case, uv_mode="front_planar"),
        # Rear cathode-ray bulge
        box_part("CRT_Back", (0.50, 0.24, 0.44), (0.0, 0.36, 0.31), mat_case),
        # Rabbit-ear antennas!
        box_part("CRT_AntBase", (0.14, 0.12, 0.06), (0.0, -0.08, 0.65), mat_iron),
        box_part("CRT_AntL", (0.02, 0.02, 0.48), (-0.16, -0.08, 0.86), mat_iron, rot_euler=(0, -0.58, 0)),
        box_part("CRT_AntR", (0.02, 0.02, 0.48), (0.16, -0.08, 0.86), mat_iron, rot_euler=(0, 0.58, 0)),
    ]
    return parts


def build_spider():
    """Chunky pixelated-3D 8-legged Halloween spider (~0.24m wide)."""
    mat_sp = make_pixel_mat("mat_spider", os.path.join(PROP_TEX, "spider_tex.png"), roughness=0.55)
    parts = [
        box_part("Spider_Abdomen", (0.12, 0.14, 0.10), (0.0, 0.06, 0.08), mat_sp),
        box_part("Spider_Head", (0.09, 0.08, 0.07), (0.0, -0.05, 0.065), mat_sp, uv_mode="front_planar"),
    ]
    # 8 chunky bent pixel legs (4 per side)
    for side in (-1.0, 1.0):
        for i, y_off in enumerate((-0.05, -0.01, 0.03, 0.07)):
            ang = (i - 1.5) * 0.34
            parts.append(box_part(
                f"Spider_Leg_{'L' if side < 0 else 'R'}_{i}",
                (0.14, 0.022, 0.022),
                (side * 0.10, y_off, 0.06),
                mat_sp,
                rot_euler=(0.0, side * 0.38, -side * ang)
            ))
    return parts


def build_rat():
    """Mischievous chunky pixelated-3D scurrying rat (~0.32m nose to tail)."""
    mat_rat = make_pixel_mat("mat_rat", os.path.join(PROP_TEX, "rat_tex.png"), roughness=0.7)
    mat_pink = make_flat_mat("mat_rat_pink", (0.92, 0.58, 0.64, 1.0), roughness=0.6)
    parts = [
        box_part("Rat_Body", (0.14, 0.24, 0.11), (0.0, 0.0, 0.075), mat_rat),
        box_part("Rat_Head", (0.11, 0.12, 0.09), (0.0, -0.15, 0.08), mat_rat, uv_mode="front_planar"),
        box_part("Rat_Nose", (0.04, 0.04, 0.035), (0.0, -0.22, 0.065), mat_pink),
        box_part("Rat_EarL", (0.045, 0.02, 0.055), (-0.06, -0.13, 0.135), mat_pink),
        box_part("Rat_EarR", (0.045, 0.02, 0.055), (0.06, -0.13, 0.135), mat_pink),
        box_part("Rat_Tail", (0.025, 0.26, 0.025), (0.0, 0.23, 0.045), mat_pink, rot_euler=(0.12, 0, 0)),
    ]
    return parts


def build_trick_or_treater():
    """Cute chunky pixelated-3D Halloween Trick-or-Treater kid with beaming smile & witch hat!"""
    mat_face = make_pixel_mat("mat_kid_face", os.path.join(PROP_TEX, "kid_face_happy.png"), roughness=0.6)
    mat_costume = make_pixel_mat("mat_kid_costume", os.path.join(PROP_TEX, "kid_costume.png"), roughness=0.7)
    mat_hat = make_flat_mat("mat_kid_hat", (0.26, 0.12, 0.44, 1.0), roughness=0.65)
    mat_band = make_flat_mat("mat_kid_band", (1.0, 0.56, 0.12, 1.0), roughness=0.5)

    parts = [
        box_part("Kid_Body", (0.42, 0.28, 0.56), (0.0, 0.0, 0.54), mat_costume, uv_mode="front_planar"),
        box_part("Kid_LegL", (0.14, 0.14, 0.28), (-0.11, 0.0, 0.14), mat_hat),
        box_part("Kid_LegR", (0.14, 0.14, 0.28), (0.11, 0.0, 0.14), mat_hat),
        # Smiling head facing -Y -> +Z in Godot!
        box_part("Kid_Head", (0.36, 0.34, 0.34), (0.0, 0.0, 1.00), mat_face, uv_mode="front_planar"),
        # Cute arms reaching happily!
        box_part("Kid_ArmL", (0.12, 0.32, 0.12), (-0.27, -0.12, 0.68), mat_costume),
        box_part("Kid_ArmR", (0.12, 0.32, 0.12), (0.27, -0.12, 0.68), mat_costume),
        # Pointy witch hat brim & cone!
        box_part("Kid_HatBrim", (0.56, 0.54, 0.05), (0.0, 0.0, 1.19), mat_hat),
        box_part("Kid_HatBand", (0.34, 0.34, 0.08), (0.0, 0.0, 1.25), mat_band),
    ]
    # Pointy hat cone
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.17, radius2=0.02, depth=0.38)
    cone_obj = finalize_mesh(bm, "Kid_HatCone", mat_hat, uv_mode="cylindrical", place_bottom_at_zero=False)
    cone_obj.location = Vector((0.0, 0.0, 1.46))
    parts.append(cone_obj)
    return parts


def build_trinket_drop():
    """Gleaming golden miniature Halloween trinket charm sitting on the window sill!"""
    mat_gold = make_flat_mat("mat_trinket_gold", (1.0, 0.84, 0.24, 1.0), roughness=0.22, metallic=0.82, emission_strength=0.45)
    mat_gem = make_flat_mat("mat_trinket_gem", (0.72, 0.32, 1.0, 1.0), roughness=0.15, metallic=0.1, emission_strength=0.85)
    parts = [
        box_part("Trinket_Base", (0.12, 0.12, 0.045), (0.0, 0.0, 0.025), mat_gold, rot_euler=(0, 0, math.pi / 4.0)),
        box_part("Trinket_Gem", (0.065, 0.065, 0.065), (0.0, 0.0, 0.068), mat_gem, rot_euler=(0.4, 0.4, 0.4)),
    ]
    return parts


def main():
    clear_scene()

    jar = build_candy_jar()
    export_glb([jar], os.path.join(PROP_OUT, "candy_jar.glb"))
    jar.location = Vector((-3.0, 0.0, 0.0))

    lid = build_jar_lid()
    export_glb([lid], os.path.join(PROP_OUT, "jar_lid.glb"))
    lid.location = Vector((-3.0, 0.0, 0.65))

    gdoor = build_gothic_halloween_door()
    export_glb(gdoor, os.path.join(PROP_OUT, "halloween_candy_door.glb"))
    for p in gdoor:
        p.location.x -= 1.0
        p.location.y += 2.2

    frank = build_animatronic_frank()
    export_glb(frank, os.path.join(PROP_OUT, "animatronic_frank.glb"))
    for p in frank:
        p.location.x += 1.5
        p.location.y += 2.2

    crt = build_crt_tv()
    export_glb(crt, os.path.join(PROP_OUT, "crt_tv.glb"))
    for p in crt:
        p.location.x += 3.2

    spider = build_spider()
    export_glb(spider, os.path.join(PROP_OUT, "spider.glb"))
    for p in spider:
        p.location.x -= 1.5

    rat = build_rat()
    # Keep this placeholder in the room pack only. The helper has a fitted bandana.
    for p in rat:
        p.location.x -= 0.4

    kid = build_trick_or_treater()
    export_glb(kid, os.path.join(PROP_OUT, "trick_or_treater.glb"))
    for p in kid:
        p.location.x += 1.2

    trink = build_trinket_drop()
    export_glb(trink, os.path.join(PROP_OUT, "trinket_drop.glb"))
    for p in trink:
        p.location.x += 2.4

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_OUT, "gothic_room_pack.blend"))
    print("ALL GOTHIC ROOM & JAR BLENDER ASSETS BUILT AND EXPORTED!")


if __name__ == "__main__":
    main()
