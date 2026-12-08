#!/usr/bin/env python3
"""
Blender 4.0+ Smooth Sculpted First-Person Player Model, Retro Wall Telephone,
CRT Computer Setup, and Edgy Cute Plushies for Sort Anything!

Run via: blender --background --python art_pipeline/generate_player_blender.py

Exports:
  - assets/models/player/player_torso.glb       (Slim, smooth rounded androgynous torso in comfy PJ shirt)
  - assets/models/player/player_thigh.glb       (Smooth rounded PJ thigh from hip down to knee)
  - assets/models/player/player_shin_foot_l.glb (Smooth rounded PJ lower leg, cuff, sculpted bare left foot, 5 rounded toes w/ black nails)
  - assets/models/player/player_shin_foot_r.glb (Mirrored right leg & sculpted bare right foot w/ black nails)
  - assets/models/player/player_hand_l.glb      (Smooth rolled PJ sleeve forearm + anatomically rounded hand & fingers w/ black nails)
  - assets/models/player/player_hand_r.glb      (Mirrored right forearm & hand)
  - assets/models/props/wall_phone.glb          (Retro wall-mounted corded telephone base & keypad)
  - assets/models/props/wall_phone_handset.glb  (Separate retro telephone handset that lifts off cradle!)
  - assets/models/props/edgy_plush_bunny.glb    (Pastel-pink edgy stitched bunny plushie w/ spikes!)
  - assets/models/props/edgy_plush_kitty.glb    (Angsty black-and-pink horned goth kitty plushie!)
  - assets/models/props/pc_crt_setup.glb        (Retro CRT computer monitor + PC tower + keyboard & mouse!)
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROP_TEX = os.path.join(BASE_DIR, "assets", "textures", "props")
PLAYER_OUT = os.path.join(BASE_DIR, "assets", "models", "player")
PROP_OUT = os.path.join(BASE_DIR, "assets", "models", "props")
BLEND_OUT = os.path.join(BASE_DIR, "blender_src")
for d in (PLAYER_OUT, PROP_OUT, BLEND_OUT):
    os.makedirs(d, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pixel_mat(name, tex_path, roughness=0.72, metallic=0.0):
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
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_smooth_mat(name, rgba, roughness=0.55, metallic=0.0, emission=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission > 0.0:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def set_smooth_and_uv(obj, subdiv=2, uv_scale=1.0):
    bpy.context.view_layer.objects.active = obj
    if subdiv > 0:
        mod = obj.modifiers.new(name="Subsurf", type="SUBSURF")
        mod.levels = subdiv
        mod.render_levels = subdiv
        bpy.ops.object.modifier_apply(modifier=mod.name)

    mesh = obj.data
    for poly in mesh.polygons:
        poly.use_smooth = True

    # Clean triplanar-style box UV projection so pajama plaid & textures map seamlessly!
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co * uv_scale
            if az >= ax and az >= ay:
                u, v = co.x, co.y
            elif ay >= ax:
                u, v = co.x, co.z
            else:
                u, v = co.y, co.z
            loop[uv_layer].uv = (u * 2.5 + 0.5, v * 2.5 + 0.5)
    bm.to_mesh(mesh)
    bm.free()


def make_loft_tube(name, ring_specs, segments=16, mat=None, cap_ends=True, subdiv=1):
    """Creates a smooth organic lofted surface from a list of (z, cx, cy, rx, ry, twist_rad)."""
    bm = bmesh.new()
    rings = []
    for (z, cx, cy, rx, ry) in ring_specs:
        ring = []
        for s in range(segments):
            a = (s / segments) * math.tau
            vx = cx + math.cos(a) * rx
            vy = cy + math.sin(a) * ry
            ring.append(bm.verts.new((vx, vy, z)))
        rings.append(ring)

    for r_i in range(len(rings) - 1):
        r0, r1 = rings[r_i], rings[r_i + 1]
        for s in range(segments):
            sn = (s + 1) % segments
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    if cap_ends and len(rings) >= 2:
        c_bot = bm.verts.new((ring_specs[0][1], ring_specs[0][2], ring_specs[0][0] - 0.004))
        c_top = bm.verts.new((ring_specs[-1][1], ring_specs[-1][2], ring_specs[-1][0] + 0.004))
        for s in range(segments):
            sn = (s + 1) % segments
            bm.faces.new((rings[0][sn], rings[0][s], c_bot))
            bm.faces.new((rings[-1][s], rings[-1][sn], c_top))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat:
        obj.data.materials.append(mat)
    set_smooth_and_uv(obj, subdiv=subdiv)
    return obj


def make_ellipsoid(name, center, radii, mat, rot_euler=(0.0, 0.0, 0.0), segs=16, rings=10, subdiv=1):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co.x *= radii[0]
        v.co.y *= radii[1]
        v.co.z *= radii[2]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = center
    obj.rotation_euler = rot_euler
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    set_smooth_and_uv(obj, subdiv=subdiv)
    return obj


def export_glb(objs, out_path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        export_yup=True,
    )


def build_player_torso():
    """Smooth, slim, rounded androgynous torso in a comfy PJ shirt (origin at hip/waist level Z=0,
    extending up to collar at Z=0.56). Slim chest with just a very subtle soft bump — completely androgynous!"""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Top", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.84)
    trim_mat = make_smooth_mat("PJ_Trim", (0.86, 0.62, 0.84, 1.0), roughness=0.78)
    skin_mat = make_smooth_mat("Skin", (0.91, 0.75, 0.66, 1.0), roughness=0.58)
    btn_mat = make_smooth_mat("Button", (0.08, 0.06, 0.10, 1.0), roughness=0.20, metallic=0.1)

    # Note: In Blender +Y is forward (after glTF Y-up export, Blender +Y becomes Godot -Z = forward!)
    # Wait: glTF export maps Blender (+X, +Y, +Z) -> Godot (+X, -Z, +Y)!
    # Let's verify: in Blender Z is UP, -Y is FRONT (facing camera/forward in Godot -Z)!
    # Wait: Blender (X, Y, Z) -> glTF (X, Z, -Y). So Blender +Y -> glTF -Z (Godot FORWARD)!
    # That means Blender +Y is FORWARD (chest front, toes pointing +Y, fingers pointing +Y)!
    rings = [
        # (z, cx, cy, rx, ry)
        (-0.06, 0.0, 0.0, 0.155, 0.105),   # relaxed lower PJ shirt hem over hips
        (0.02, 0.0, 0.0, 0.145, 0.098),    # hip curve
        (0.14, 0.0, 0.004, 0.132, 0.092),  # slim tapered natural waist
        (0.26, 0.0, 0.008, 0.144, 0.102),  # ribcage
        (0.37, 0.0, 0.018, 0.156, 0.114),  # slim chest with a gentle, subtle androgynous contour!
        (0.47, 0.0, 0.008, 0.172, 0.098),  # natural rounded shoulders
        (0.53, 0.0, 0.0, 0.095, 0.072),    # collar base
    ]
    torso = make_loft_tube("Torso_Shirt", rings, segments=20, mat=pj_mat, cap_ends=True, subdiv=1)

    # Very subtle soft chest shaping (slim & androgynous — barely-there natural contour under soft PJ fabric)
    c_l = make_ellipsoid("ChestSoft_L", (-0.058, 0.098, 0.365), (0.056, 0.032, 0.048), pj_mat, subdiv=1)
    c_r = make_ellipsoid("ChestSoft_R", (0.058, 0.098, 0.365), (0.056, 0.032, 0.048), pj_mat, subdiv=1)

    # Soft rounded PJ collar & gentle neck base
    collar = make_loft_tube("PJ_Collar", [
        (0.50, 0.0, 0.008, 0.088, 0.075),
        (0.54, 0.0, 0.004, 0.076, 0.066),
    ], segments=18, mat=trim_mat, cap_ends=False, subdiv=1)

    neck = make_loft_tube("Neck", [
        (0.51, 0.0, 0.0, 0.052, 0.050),
        (0.57, 0.0, 0.004, 0.048, 0.048),
    ], segments=14, mat=skin_mat, cap_ends=True, subdiv=1)

    # Cute rounded pajama buttons down the front (+Y is forward!)
    objs = [torso, c_l, c_r, collar, neck]
    for bi in range(4):
        bz = 0.12 + bi * 0.105
        by = 0.095 + (0.022 if bi == 2 else (0.012 if bi in (1, 3) else 0.0))
        btn = make_ellipsoid(f"PJ_Btn_{bi}", (0.0, by, bz), (0.011, 0.006, 0.011), btn_mat, segs=10, rings=6, subdiv=0)
        objs.append(btn)

    export_glb(objs, os.path.join(PLAYER_OUT, "player_torso.glb"))


def build_player_thigh():
    """Smooth rounded PJ pajama thigh (origin at hip Z=0, extending down to knee at Z=-0.42)."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Pants", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.85)
    rings = [
        (-0.43, 0.0, 0.0, 0.068, 0.070),   # knee joint
        (-0.32, 0.0, 0.004, 0.076, 0.078), # lower thigh
        (-0.16, 0.0, 0.004, 0.086, 0.088), # mid thigh (relaxed comfy PJ fit)
        (0.00, 0.0, 0.0, 0.092, 0.092),    # hip joint ball
    ]
    thigh = make_loft_tube("PJ_Thigh", rings, segments=18, mat=pj_mat, cap_ends=True, subdiv=1)
    # Rounded hip & knee caps so bending at any angle never shows a seam!
    hip_cap = make_ellipsoid("Hip_Cap", (0.0, 0.0, 0.0), (0.088, 0.088, 0.082), pj_mat, subdiv=1)
    knee_cap = make_ellipsoid("Knee_Cap", (0.0, 0.004, -0.42), (0.068, 0.070, 0.066), pj_mat, subdiv=1)
    export_glb([thigh, hip_cap, knee_cap], os.path.join(PLAYER_OUT, "player_thigh.glb"))


def build_player_shin_and_foot(is_left: bool):
    """Smooth rounded PJ lower leg + soft pink-trimmed cuff + organically sculpted bare ankle/foot
    with 5 rounded toes and glossy BLACK painted toenails!
    Origin at knee joint Z=0, sole of bare foot rests at Z=-0.42. Toes point toward +Y (= Godot -Z forward)."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Pants", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.85)
    cuff_mat = make_smooth_mat("PJ_Cuff", (0.86, 0.62, 0.84, 1.0), roughness=0.80)
    skin_mat = make_smooth_mat("Skin", (0.91, 0.75, 0.66, 1.0), roughness=0.56)
    nail_mat = make_smooth_mat("Black_Nail", (0.03, 0.02, 0.04, 1.0), roughness=0.10, metallic=0.18)

    # Smooth tapered PJ calf down to cozy cuff
    shin = make_loft_tube("PJ_Shin", [
        (-0.31, 0.0, 0.0, 0.064, 0.066),
        (-0.20, 0.0, -0.006, 0.074, 0.078),  # soft calf curve
        (-0.08, 0.0, 0.0, 0.072, 0.074),
        (0.00, 0.0, 0.0, 0.068, 0.070),
    ], segments=18, mat=pj_mat, cap_ends=True, subdiv=1)

    cuff = make_loft_tube("PJ_Cuff", [
        (-0.335, 0.0, 0.0, 0.068, 0.070),
        (-0.295, 0.0, 0.0, 0.070, 0.072),
    ], segments=18, mat=cuff_mat, cap_ends=True, subdiv=1)

    # Smooth tapered bare ankle
    ankle = make_loft_tube("Bare_Ankle", [
        (-0.395, 0.0, 0.0, 0.036, 0.042),
        (-0.355, 0.0, 0.0, 0.038, 0.042),
        (-0.315, 0.0, 0.0, 0.044, 0.046),
    ], segments=16, mat=skin_mat, cap_ends=True, subdiv=1)

    # Sculpted organic bare foot (rounded heel, smooth arch/instep, gently flared forefoot)
    heel = make_ellipsoid("Foot_Heel", (0.0, -0.015, -0.395), (0.038, 0.046, 0.028), skin_mat, subdiv=1)
    instep = make_ellipsoid("Foot_Instep", (0.0, 0.048, -0.394), (0.044, 0.072, 0.027), skin_mat, rot_euler=(-0.10, 0.0, 0.0), subdiv=1)
    forefoot = make_ellipsoid("Foot_Forefoot", (0.0, 0.118, -0.402), (0.049, 0.048, 0.020), skin_mat, subdiv=1)

    objs = [shin, cuff, ankle, heel, instep, forefoot]

    # 5 smooth rounded anatomical toes with glossy jet-black painted toenails!
    # Big toe on the INNER side: left foot inner is +X, right foot inner is -X
    inner_sign = 1.0 if is_left else -1.0
    toe_specs = [
        # (x_offset, y_tip_base, rx, ry, rz)
        (0.033 * inner_sign, 0.168, 0.0145, 0.024, 0.0125),   # Big toe
        (0.012 * inner_sign, 0.172, 0.0105, 0.022, 0.0105),   # 2nd toe
        (-0.007 * inner_sign, 0.166, 0.0095, 0.019, 0.0098),  # 3rd toe
        (-0.024 * inner_sign, 0.156, 0.0086, 0.016, 0.0090),  # 4th toe
        (-0.039 * inner_sign, 0.144, 0.0078, 0.013, 0.0082),  # Pinky toe
    ]
    for idx, (tx, ty, rx, ry, rz) in enumerate(toe_specs):
        toe = make_ellipsoid(f"Toe_{idx}", (tx, ty, -0.406), (rx, ry, rz), skin_mat, segs=12, rings=8, subdiv=1)
        # Sleek curved glossy black toenail nestled cleanly on top of each toe!
        nail = make_ellipsoid(
            f"BlackNail_{idx}",
            (tx, ty + ry * 0.25, -0.406 + rz * 0.78),
            (rx * 0.74, ry * 0.56, 0.0038),
            nail_mat,
            segs=10,
            rings=6,
            subdiv=0,
        )
        objs.extend([toe, nail])

    fname = "player_shin_foot_l.glb" if is_left else "player_shin_foot_r.glb"
    export_glb(objs, os.path.join(PLAYER_OUT, fname))


def build_player_hand(is_right: bool):
    """Smooth, rounded, anatomically stylized first-person forearm in a rolled PJ sleeve + sculpted hand,
    rounded palm, 4 tapered fingers & opposable thumb with glossy black fingernails!
    Origin at wrist (0, 0, 0); forearm extends back toward -Y, fingers reach forward toward +Y (= Godot -Z)."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Sleeve", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.84)
    cuff_mat = make_smooth_mat("PJ_Cuff", (0.86, 0.62, 0.84, 1.0), roughness=0.80)
    skin_mat = make_smooth_mat("Skin", (0.91, 0.75, 0.66, 1.0), roughness=0.55)
    nail_mat = make_smooth_mat("Black_Nail", (0.03, 0.02, 0.04, 1.0), roughness=0.10, metallic=0.18)

    # Mirror sign: for RIGHT hand thumb is on the LEFT (-X); for LEFT hand thumb is on the RIGHT (+X)
    thumb_side = -1.0 if is_right else 1.0

    # Smooth rounded forearm (lofted along Y from elbow -0.30 to wrist 0.0)
    def loft_y(name, specs, mat, segs=16, subdiv=1):
        bm = bmesh.new()
        rings = []
        for (y, cx, cz, rx, rz) in specs:
            ring = []
            for s in range(segs):
                a = (s / segs) * math.tau
                ring.append(bm.verts.new((cx + math.cos(a) * rx, y, cz + math.sin(a) * rz)))
            rings.append(ring)
        for ri in range(len(rings) - 1):
            r0, r1 = rings[ri], rings[ri + 1]
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new((r0[s], r1[s], r1[sn], r0[sn]))
        c0 = bm.verts.new((specs[0][1], specs[0][0] - 0.003, specs[0][2]))
        c1 = bm.verts.new((specs[-1][1], specs[-1][0] + 0.003, specs[-1][2]))
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[0][s], rings[0][sn], c0))
            bm.faces.new((rings[-1][sn], rings[-1][s], c1))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        set_smooth_and_uv(obj, subdiv=subdiv)
        return obj

    sleeve = loft_y("PJ_Sleeve", [
        (-0.34, 0.0, -0.01, 0.056, 0.054),
        (-0.22, 0.0, -0.005, 0.052, 0.050),
        (-0.12, 0.0, 0.0, 0.048, 0.046),
    ], pj_mat, segs=18, subdiv=1)

    sleeve_cuff = loft_y("Sleeve_Cuff", [
        (-0.135, 0.0, 0.0, 0.052, 0.050),
        (-0.095, 0.0, 0.0, 0.050, 0.048),
    ], cuff_mat, segs=18, subdiv=1)

    wrist = loft_y("Bare_Wrist", [
        (-0.11, 0.0, 0.0, 0.036, 0.030),
        (-0.05, 0.0, 0.0, 0.033, 0.026),
        (0.00, 0.0, 0.0, 0.036, 0.025),
    ], skin_mat, segs=16, subdiv=1)

    # Smooth rounded sculpted palm (slightly arched, soft thumb-pad!)
    palm = make_ellipsoid("Hand_Palm", (0.0, 0.046, 0.0), (0.044, 0.050, 0.020), skin_mat, subdiv=1)
    thumb_pad = make_ellipsoid("Thumb_Pad", (thumb_side * 0.028, 0.026, -0.008), (0.024, 0.028, 0.017), skin_mat, subdiv=1)

    objs = [sleeve, sleeve_cuff, wrist, palm, thumb_pad]

    # 4 smooth, softly curved anatomical fingers (index -> pinky) with glossy black fingernails!
    finger_specs = [
        # (x_off_from_center_signed, len_scale, radius, curl_x)
        (thumb_side * 0.028, 0.072, 0.0092, -0.14),   # Index
        (thumb_side * 0.009, 0.078, 0.0094, -0.16),   # Middle
        (thumb_side * -0.010, 0.072, 0.0088, -0.18),  # Ring
        (thumb_side * -0.028, 0.058, 0.0078, -0.20),  # Pinky
    ]
    for fi, (fx, flen, frad, curl) in enumerate(finger_specs):
        # Proximal phalanx
        p1 = make_ellipsoid(
            f"Finger_{fi}_P1",
            (fx, 0.088 + flen * 0.24, -0.002),
            (frad, flen * 0.34, frad * 0.92),
            skin_mat,
            rot_euler=(curl * 0.5, 0.0, 0.0),
            segs=12, rings=8, subdiv=1,
        )
        # Distal fingertip (gently curled downward for natural cozy relaxed pose!)
        tip_y = 0.088 + flen * 0.72
        tip_z = -0.002 + math.sin(curl) * (flen * 0.36)
        p2 = make_ellipsoid(
            f"Finger_{fi}_P2",
            (fx, tip_y, tip_z),
            (frad * 0.88, flen * 0.32, frad * 0.82),
            skin_mat,
            rot_euler=(curl * 1.4, 0.0, 0.0),
            segs=12, rings=8, subdiv=1,
        )
        nail = make_ellipsoid(
            f"FingerNail_{fi}",
            (fx, tip_y + flen * 0.14, tip_z + frad * 0.72),
            (frad * 0.65, flen * 0.15, 0.0028),
            nail_mat,
            rot_euler=(curl * 1.4, 0.0, 0.0),
            segs=8, rings=6, subdiv=0,
        )
        objs.extend([p1, p2, nail])

    # Smooth opposable thumb with black nail
    th1 = make_ellipsoid(
        "Thumb_P1",
        (thumb_side * 0.052, 0.046, -0.006),
        (0.0105, 0.024, 0.010),
        skin_mat,
        rot_euler=(-0.10, 0.0, -thumb_side * 0.45),
        segs=12, rings=8, subdiv=1,
    )
    th2 = make_ellipsoid(
        "Thumb_P2",
        (thumb_side * 0.068, 0.068, -0.010),
        (0.0095, 0.020, 0.0092),
        skin_mat,
        rot_euler=(-0.18, 0.0, -thumb_side * 0.30),
        segs=12, rings=8, subdiv=1,
    )
    th_nail = make_ellipsoid(
        "Thumb_Nail",
        (thumb_side * 0.072, 0.078, -0.003),
        (0.0072, 0.011, 0.0028),
        nail_mat,
        rot_euler=(-0.18, 0.0, -thumb_side * 0.30),
        segs=8, rings=6, subdiv=0,
    )
    objs.extend([th1, th2, th_nail])

    fname = "player_hand_r.glb" if is_right else "player_hand_l.glb"
    export_glb(objs, os.path.join(PLAYER_OUT, fname))


def build_wall_telephone():
    """Retro wall-mounted corded telephone (base + separate liftable handset!) for ordering upgrades!"""
    clear_scene()
    body_mat = make_smooth_mat("Phone_Body", (0.14, 0.11, 0.18, 1.0), roughness=0.32)
    accent_mat = make_smooth_mat("Phone_Accent", (0.86, 0.36, 0.62, 1.0), roughness=0.35)
    key_mat = make_smooth_mat("Phone_Keys", (0.94, 0.90, 0.84, 1.0), roughness=0.40)
    metal_mat = make_smooth_mat("Phone_Metal", (0.72, 0.70, 0.76, 1.0), roughness=0.25, metallic=0.75)

    # Rounded retro wall box mounted flush to wall (back at Y=0, front facing +Y = Godot -Z)
    base = make_ellipsoid("Phone_Base", (0.0, 0.055, 0.0), (0.125, 0.065, 0.175), body_mat, subdiv=1)
    face = make_ellipsoid("Phone_Face", (0.0, 0.105, -0.01), (0.095, 0.025, 0.125), accent_mat, subdiv=1)
    hook_l = make_ellipsoid("Hook_L", (-0.055, 0.125, 0.12), (0.018, 0.032, 0.014), metal_mat, subdiv=0)
    hook_r = make_ellipsoid("Hook_R", (0.055, 0.125, 0.12), (0.018, 0.032, 0.014), metal_mat, subdiv=0)

    objs = [base, face, hook_l, hook_r]
    # 3x4 Retro Push-Button Keypad!
    for row in range(4):
        for col in range(3):
            kx = -0.040 + col * 0.040
            kz = 0.042 - row * 0.034
            k = make_ellipsoid(f"Key_{row}_{col}", (kx, 0.128, kz), (0.013, 0.008, 0.011), key_mat, segs=8, rings=6, subdiv=0)
            objs.append(k)

    # Cute hanging coiled cord loops on the left side
    for ci in range(6):
        cz = -0.06 - ci * 0.028
        cx = -0.105 - math.sin(ci * 0.8) * 0.015
        loop = make_ellipsoid(f"Cord_{ci}", (cx, 0.075, cz), (0.016, 0.016, 0.010), body_mat, segs=8, rings=6, subdiv=0)
        objs.append(loop)

    export_glb(objs, os.path.join(PROP_OUT, "wall_phone.glb"))

    # Separate curved retro handset (so it visibly lifts off the cradle when you dial!)
    clear_scene()
    h_mat = make_smooth_mat("Handset_Body", (0.16, 0.12, 0.20, 1.0), roughness=0.28)
    cap_mat = make_smooth_mat("Handset_Cap", (0.92, 0.42, 0.68, 1.0), roughness=0.35)
    handle = make_ellipsoid("Handset_Bar", (0.0, 0.0, 0.0), (0.145, 0.022, 0.026), h_mat, subdiv=1)
    ear_l = make_ellipsoid("Handset_EarL", (-0.125, -0.022, 0.0), (0.040, 0.036, 0.040), cap_mat, subdiv=1)
    ear_r = make_ellipsoid("Handset_EarR", (0.125, -0.022, 0.0), (0.040, 0.036, 0.040), cap_mat, subdiv=1)
    export_glb([handle, ear_l, ear_r], os.path.join(PROP_OUT, "wall_phone_handset.glb"))


def build_edgy_plushies():
    """Two adorable-angsty teen bedroom plushies:
    1) Pastel-Pink Edgy Stitched Bunny Plushie w/ black spikes & button/X eyes
    2) Black-and-Pink Horned Goth Kitty Plushie!"""
    # 1. Edgy Pink Bunny Plushie
    clear_scene()
    pink = make_smooth_mat("Plush_Pink", (0.96, 0.56, 0.78, 1.0), roughness=0.92)
    dark = make_smooth_mat("Plush_Dark", (0.08, 0.06, 0.10, 1.0), roughness=0.45)
    silver = make_smooth_mat("Plush_Spike", (0.82, 0.84, 0.90, 1.0), roughness=0.25, metallic=0.8)
    hotpink = make_smooth_mat("Plush_Heart", (0.98, 0.22, 0.55, 1.0), roughness=0.85)

    body = make_ellipsoid("Bunny_Body", (0.0, 0.0, 0.13), (0.11, 0.095, 0.13), pink, subdiv=1)
    head = make_ellipsoid("Bunny_Head", (0.0, 0.01, 0.30), (0.105, 0.095, 0.095), pink, subdiv=1)
    ear_l = make_ellipsoid("Bunny_EarL", (-0.055, 0.0, 0.46), (0.030, 0.022, 0.105), pink, rot_euler=(0.15, 0.0, 0.22), subdiv=1)
    ear_r = make_ellipsoid("Bunny_EarR", (0.058, 0.01, 0.43), (0.030, 0.022, 0.105), pink, rot_euler=(0.45, 0.0, -0.45), subdiv=1) # floppy edgy ear!
    arm_l = make_ellipsoid("Bunny_ArmL", (-0.11, 0.02, 0.16), (0.038, 0.035, 0.075), pink, rot_euler=(0.3, 0.0, 0.45), subdiv=1)
    arm_r = make_ellipsoid("Bunny_ArmR", (0.11, 0.02, 0.16), (0.038, 0.035, 0.075), pink, rot_euler=(0.3, 0.0, -0.45), subdiv=1)
    leg_l = make_ellipsoid("Bunny_LegL", (-0.06, 0.06, 0.04), (0.042, 0.072, 0.038), pink, subdiv=1)
    leg_r = make_ellipsoid("Bunny_LegR", (0.06, 0.06, 0.04), (0.042, 0.072, 0.038), pink, subdiv=1)
    eye_l = make_ellipsoid("Bunny_EyeL", (-0.042, 0.094, 0.315), (0.016, 0.008, 0.016), dark, subdiv=0)
    eye_r = make_ellipsoid("Bunny_EyeR", (0.042, 0.094, 0.315), (0.018, 0.008, 0.006), dark, rot_euler=(0.0, 0.65, 0.0), subdiv=0)
    eye_r2 = make_ellipsoid("Bunny_EyeR2", (0.042, 0.094, 0.315), (0.018, 0.008, 0.006), dark, rot_euler=(0.0, -0.65, 0.0), subdiv=0)
    collar = make_ellipsoid("Bunny_Collar", (0.0, 0.005, 0.22), (0.088, 0.082, 0.018), dark, subdiv=1)
    heart = make_ellipsoid("Bunny_Heart", (0.0, 0.096, 0.13), (0.032, 0.012, 0.032), hotpink, subdiv=0)
    objs = [body, head, ear_l, ear_r, arm_l, arm_r, leg_l, leg_r, eye_l, eye_r, eye_r2, collar, heart]
    for si in range(5):
        a = -0.8 + si * 0.4
        sp = make_ellipsoid(f"Spike_{si}", (math.sin(a) * 0.092, math.cos(a) * 0.088, 0.22), (0.009, 0.016, 0.009), silver, subdiv=0)
        objs.append(sp)
    export_glb(objs, os.path.join(PROP_OUT, "edgy_plush_bunny.glb"))

    # 2. Angsty Black-and-Pink Horned Goth Kitty Plushie
    clear_scene()
    black = make_smooth_mat("Kitty_Black", (0.10, 0.08, 0.14, 1.0), roughness=0.90)
    pink2 = make_smooth_mat("Kitty_Pink", (0.98, 0.42, 0.72, 1.0), roughness=0.80)
    glow_eye = make_smooth_mat("Kitty_Eye", (1.0, 0.48, 0.78, 1.0), roughness=0.20, emission=1.2)

    kbody = make_ellipsoid("Kitty_Body", (0.0, 0.0, 0.11), (0.105, 0.092, 0.115), black, subdiv=1)
    khead = make_ellipsoid("Kitty_Head", (0.0, 0.01, 0.27), (0.11, 0.095, 0.092), black, subdiv=1)
    kear_l = make_ellipsoid("Kitty_EarL", (-0.072, 0.0, 0.36), (0.032, 0.025, 0.058), black, rot_euler=(0.0, 0.0, 0.35), subdiv=1)
    kear_r = make_ellipsoid("Kitty_EarR", (0.072, 0.0, 0.36), (0.032, 0.025, 0.058), black, rot_euler=(0.0, 0.0, -0.35), subdiv=1)
    khorn_l = make_ellipsoid("Kitty_HornL", (-0.032, 0.03, 0.365), (0.014, 0.014, 0.042), pink2, rot_euler=(0.25, 0.0, 0.25), subdiv=1)
    khorn_r = make_ellipsoid("Kitty_HornR", (0.032, 0.03, 0.365), (0.014, 0.014, 0.042), pink2, rot_euler=(0.25, 0.0, -0.25), subdiv=1)
    keye_l = make_ellipsoid("Kitty_EyeL", (-0.042, 0.095, 0.275), (0.018, 0.008, 0.013), glow_eye, subdiv=0)
    keye_r = make_ellipsoid("Kitty_EyeR", (0.042, 0.095, 0.275), (0.018, 0.008, 0.013), glow_eye, subdiv=0)
    kbow = make_ellipsoid("Kitty_Bow", (0.0, 0.088, 0.185), (0.048, 0.016, 0.022), pink2, subdiv=1)
    kbelly = make_ellipsoid("Kitty_Belly", (0.0, 0.080, 0.105), (0.062, 0.022, 0.065), pink2, subdiv=1)
    export_glb([kbody, khead, kear_l, kear_r, khorn_l, khorn_r, keye_l, keye_r, kbow, kbelly], os.path.join(PROP_OUT, "edgy_plush_kitty.glb"))


def build_pc_crt_setup():
    """Retro late-90s/Y2K CRT Computer Monitor + Chunky PC Tower + Keyboard & Mouse for Player's Bedroom!"""
    clear_scene()
    beige = make_smooth_mat("PC_Beige", (0.76, 0.73, 0.68, 1.0), roughness=0.58)
    dark_trim = make_smooth_mat("PC_Dark", (0.20, 0.18, 0.24, 1.0), roughness=0.45)
    screen_mat = make_smooth_mat("PC_Screen", (0.28, 0.62, 0.85, 1.0), roughness=0.12, emission=0.85)
    led_pink = make_smooth_mat("PC_LED", (1.0, 0.40, 0.78, 1.0), roughness=0.2, emission=2.2)

    def add_box(name, loc, sz, mat):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co.x *= sz[0]; v.co.y *= sz[1]; v.co.z *= sz[2]
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        o = bpy.data.objects.new(name, mesh)
        o.location = loc
        bpy.context.collection.objects.link(o)
        o.data.materials.append(mat)
        return o

    # Monitor swivel stand + chunky CRT bezel + tapered tube back + glowing desktop screen!
    stand = make_ellipsoid("CRT_Stand", (0.0, 0.0, 0.03), (0.16, 0.14, 0.035), beige, subdiv=1)
    front_bezel = add_box("CRT_Front", (0.0, 0.04, 0.24), (0.44, 0.18, 0.38), beige)
    back_tube = make_ellipsoid("CRT_Back", (0.0, -0.10, 0.24), (0.17, 0.18, 0.15), beige, subdiv=1)
    screen = add_box("CRT_Glass", (0.0, 0.132, 0.25), (0.35, 0.012, 0.27), screen_mat)
    pwr_led = make_ellipsoid("CRT_LED", (0.16, 0.135, 0.08), (0.010, 0.008, 0.010), led_pink, subdiv=0)

    # Chunky PC Tower sitting beside the monitor (+X)
    tower = add_box("PC_Tower", (0.39, -0.02, 0.22), (0.20, 0.38, 0.44), beige)
    cd_drive = add_box("PC_CD", (0.39, 0.172, 0.35), (0.16, 0.012, 0.042), dark_trim)
    floppy = add_box("PC_Floppy", (0.39, 0.172, 0.27), (0.11, 0.012, 0.022), dark_trim)
    tower_led = make_ellipsoid("PC_LED", (0.34, 0.175, 0.15), (0.009, 0.008, 0.009), led_pink, subdiv=0)

    # Retro Keyboard & Mouse in front (+Y)
    kb = add_box("PC_Keyboard", (-0.02, 0.28, 0.018), (0.42, 0.15, 0.032), beige)
    keys = add_box("PC_Keys", (-0.02, 0.28, 0.038), (0.37, 0.11, 0.012), dark_trim)
    mouse = make_ellipsoid("PC_Mouse", (0.26, 0.28, 0.018), (0.035, 0.052, 0.018), beige, subdiv=1)

    export_glb([stand, front_bezel, back_tube, screen, pwr_led, tower, cd_drive, floppy, tower_led, kb, keys, mouse], os.path.join(PROP_OUT, "pc_crt_setup.glb"))


if __name__ == "__main__":
    build_player_torso()
    build_player_thigh()
    build_player_shin_and_foot(True)
    build_player_shin_and_foot(False)
    build_player_hand(True)
    build_player_hand(False)
    build_wall_telephone()
    build_edgy_plushies()
    build_pc_crt_setup()
    print("[OK] Exported smooth sculpted Blender player body parts, hands, wall telephone, edgy plushies & retro CRT PC!")
