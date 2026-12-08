#!/usr/bin/env python3
"""
Blender 4.0+ Smooth Realistic Stylized First-Person Player Model (Non-Blobby, Slender Hands & Feet,
Relaxed Side Arms), Boyish/Androgynous Bedroom Props, Wall Telephone, CRT PC & Edgy Plushies!

Run via: blender --background --python art_pipeline/generate_player_blender.py

Exports:
  - assets/models/player/player_torso.glb       (Seamless sculpted slim androgynous PJ torso, closed collar cap)
  - assets/models/player/player_arm_l.glb       (Full relaxed left arm + slender hand at side when not sorting)
  - assets/models/player/player_arm_r.glb       (Full relaxed right arm + slender hand at side when not sorting)
  - assets/models/player/player_thigh.glb       (Smooth draped PJ thigh)
  - assets/models/player/player_shin_foot_l.glb (Smooth PJ shin, slender ankle, continuous lofted bare left foot & sleek toes w/ black nails)
  - assets/models/player/player_shin_foot_r.glb (Mirrored right shin & bare right foot w/ black nails)
  - assets/models/player/player_hand_l.glb      (Slender rolled-sleeve forearm + sleek sculpted left hand & tapered fingers w/ black nails)
  - assets/models/player/player_hand_r.glb      (Mirrored right forearm & hand)
  - assets/models/props/bedroom_guitar.glb      (Matte-black & cobalt metal electric guitar on stand!)
  - assets/models/props/bedroom_skateboard.glb  (Beat-up graphic skateboard w/ trucks & wheels!)
  - assets/models/props/bedroom_basketball.glb  (Classic ribbed orange-brown basketball!)
  - assets/models/props/wall_phone.glb / wall_phone_handset.glb
  - assets/models/props/edgy_plush_bunny.glb / edgy_plush_kitty.glb
  - assets/models/props/pc_crt_setup.glb
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROP_TEX = os.path.join(BASE_DIR, "assets", "textures", "props")
PLAYER_OUT = os.path.join(BASE_DIR, "assets", "models", "player")
PROP_OUT = os.path.join(BASE_DIR, "assets", "models", "props")
for d in (PLAYER_OUT, PROP_OUT):
    os.makedirs(d, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pixel_mat(name, tex_path, roughness=0.76, metallic=0.0):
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


def make_smooth_mat(name, rgba, roughness=0.52, metallic=0.0, emission=0.0):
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


def make_sculpted_loft(name, ring_points_list, mat=None, cap_start=True, cap_end=True, subdiv=2):
    """Builds a single continuous smooth organic mesh from explicit cross-section vertex rings!"""
    bm = bmesh.new()
    rings = []
    for pts in ring_points_list:
        rings.append([bm.verts.new(p) for p in pts])

    segs = len(rings[0])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    if cap_start:
        avg = sum((v.co for v in rings[0]), Vector((0, 0, 0))) / segs
        c0 = bm.verts.new(avg)
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[0][sn], rings[0][s], c0))

    if cap_end:
        avg = sum((v.co for v in rings[-1]), Vector((0, 0, 0))) / segs
        c1 = bm.verts.new(avg)
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[-1][s], rings[-1][sn], c1))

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


def make_tube_along_points(name, points_and_radii, segs=16, mat=None, cap_start=True, cap_end=True, subdiv=2):
    """Lofts a super-smooth continuous tapered anatomical tube (finger, toe, arm, leg, foot) along a 3D spine!
    points_and_radii: list of (Vector(x,y,z), rx, ry_or_rz) where rx is local-X width, rz is local-normal depth."""
    rings = []
    n_pts = len(points_and_radii)
    for i, (pt, rx, rz) in enumerate(points_and_radii):
        if i == 0:
            tang = (points_and_radii[1][0] - pt).normalized()
        elif i == n_pts - 1:
            tang = (pt - points_and_radii[i - 1][0]).normalized()
        else:
            tang = (points_and_radii[i + 1][0] - points_and_radii[i - 1][0]).normalized()

        # Construct stable orthonormal frame (side_x close to world X, side_up perpendicular)
        ref = Vector((1.0, 0.0, 0.0))
        if abs(tang.dot(ref)) > 0.9:
            ref = Vector((0.0, 1.0, 0.0))
        up_axis = tang.cross(ref).normalized()
        side_axis = up_axis.cross(tang).normalized()

        ring = []
        for s in range(segs):
            a = (s / segs) * math.tau
            offset = side_axis * (math.cos(a) * rx) + up_axis * (math.sin(a) * rz)
            ring.append(pt + offset)
        rings.append(ring)

    return make_sculpted_loft(name, rings, mat=mat, cap_start=cap_start, cap_end=cap_end, subdiv=subdiv)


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


def make_box(name, loc, sz, mat, rot_euler=(0.0, 0.0, 0.0), bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= sz[0]
        v.co.y *= sz[1]
        v.co.z *= sz[2]
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot_euler
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    set_smooth_and_uv(obj, subdiv=0)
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


# =============================================================================
# 1. REALISTIC SLEEK SCULPTED PLAYER MODEL (NON-BLOBBY, SLENDER HANDS & FEET!)
# =============================================================================

def build_player_torso():
    """Single continuous smoothly-sculpted slim androgynous PJ torso (NO stuck-on blobs!).
    Subtle chest shaping is smoothly modulated right into the cross-section rings,
    and the collar interior is capped cleanly so camera NEVER sees inside the torso."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Top", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.84)
    trim_mat = make_smooth_mat("PJ_Trim", (0.86, 0.62, 0.84, 1.0), roughness=0.78)
    inner_mat = make_smooth_mat("Inner_Shadow", (0.12, 0.08, 0.14, 1.0), roughness=0.95)
    btn_mat = make_smooth_mat("Button", (0.07, 0.05, 0.09, 1.0), roughness=0.18, metallic=0.1)

    segs = 28
    # (z, rx, ry_front, ry_back, chest_bump)
    specs = [
        (-0.07, 0.148, 0.092, 0.094, 0.000),  # relaxed pajama hem
        ( 0.00, 0.140, 0.088, 0.092, 0.000),  # hip
        ( 0.11, 0.126, 0.084, 0.086, 0.000),  # slim natural waist
        ( 0.22, 0.136, 0.090, 0.090, 0.003),  # lower ribcage
        ( 0.32, 0.148, 0.098, 0.094, 0.011),  # very subtle soft androgynous chest contour!
        ( 0.38, 0.154, 0.096, 0.092, 0.008),  # upper chest
        ( 0.46, 0.168, 0.084, 0.084, 0.000),  # natural shoulders
        ( 0.51, 0.112, 0.068, 0.068, 0.000),  # collarbone taper
        ( 0.53, 0.072, 0.056, 0.056, 0.000),  # collar opening (capped cleanly!)
    ]
    rings = []
    for (z, rx, ry_f, ry_b, bump) in specs:
        ring = []
        for s in range(segs):
            a = (s / segs) * math.tau
            ca, sa = math.cos(a), math.sin(a)
            # Slightly squarer realistic shoulder/ribcage profile (superellipse)
            vx = ca * rx * (1.0 + 0.04 * (ca * ca))
            ry = ry_f if sa >= 0.0 else ry_b
            vy = sa * ry
            # Seamless subtle soft chest contour on front (+Y)
            if sa > 0.15 and bump > 0.0:
                lobe = math.exp(-((abs(ca) - 0.42) / 0.30) ** 2) * (sa ** 1.4)
                vy += bump * lobe
            ring.append(Vector((vx, vy, z)))
        rings.append(ring)

    torso = make_sculpted_loft("Torso_Shirt", rings, mat=pj_mat, cap_start=True, cap_end=True, subdiv=2)

    # Neat rounded PJ lapel/collar trim
    collar_pts = []
    for (z, rx, ry) in [(0.505, 0.084, 0.066), (0.532, 0.074, 0.058)]:
        collar_pts.append([Vector((math.cos(s / 24 * math.tau) * rx, math.sin(s / 24 * math.tau) * ry, z)) for s in range(24)])
    collar = make_sculpted_loft("PJ_Collar", collar_pts, mat=trim_mat, cap_start=False, cap_end=True, subdiv=1)

    # Solid dark interior cap right at Z=0.525 so even extreme camera angles never see hollow insides
    cap = make_ellipsoid("Collar_Cap", (0.0, 0.0, 0.515), (0.068, 0.054, 0.015), inner_mat, segs=14, rings=6, subdiv=0)

    objs = [torso, collar, cap]
    # Small flat realistic PJ buttons down the front (+Y)
    for bi in range(4):
        bz = 0.08 + bi * 0.11
        by = 0.091 + (0.010 if bi == 2 else (0.005 if bi == 3 else 0.0))
        btn = make_ellipsoid(f"PJ_Btn_{bi}", (0.0, by, bz), (0.0085, 0.0035, 0.0085), btn_mat, segs=12, rings=6, subdiv=0)
        objs.append(btn)

    export_glb(objs, os.path.join(PLAYER_OUT, "player_torso.glb"))


def build_slender_hand_parts(skin_mat, nail_mat, is_right: bool, origin: Vector, forward_dir: Vector, down_dir: Vector, side_dir: Vector):
    """Reusable helper that builds a genuinely SLENDER, realistic stylized human hand
    (continuous flat-arched palm + 5 tapered multi-segment lofted fingers w/ thin glossy black nails)
    in any orientation (raised sorting hand OR relaxed hanging side arm!)."""
    objs = []
    thumb_sign = -1.0 if is_right else 1.0  # right hand thumb is toward -side_dir (inner)

    def to_w(lx, ly, lz):
        # lx: lateral (thumb_sign side is thumb), ly: along palm->fingertips, lz: palm back (+lz) vs palm front (-lz)
        return origin + side_dir * lx + forward_dir * ly + (-down_dir) * lz

    # 1. Continuous sculpted slender palm (wrist -> mid-palm -> knuckle ridge)
    # Note: flat & anatomically slender (thickness ~16-20mm, width ~68mm!)
    palm_specs = [
        # (ly, width_x, thick_z, arch_z)
        (-0.010, 0.024, 0.014, 0.000),  # slender wrist junction
        ( 0.018, 0.031, 0.013, 0.001),  # heel of palm
        ( 0.048, 0.036, 0.012, 0.002),  # mid palm (graceful slight arch)
        ( 0.076, 0.035, 0.010, 0.001),  # knuckle line
        ( 0.086, 0.031, 0.008, -0.001), # finger web edge
    ]
    segs = 20
    palm_rings = []
    for (ly, wx, tz, az) in palm_specs:
        ring = []
        for s in range(segs):
            a = (s / segs) * math.tau
            ca, sa = math.cos(a), math.sin(a)
            # Subtle rectangular-oval realistic cross section (flatter palm!)
            lx = ca * wx
            lz = az + sa * tz * (0.85 if sa < 0 else 1.0)
            # Slight soft thumb-pad bulge on palm underside
            if sa < 0 and (lx * thumb_sign) > 0.008 and ly < 0.055:
                lz -= 0.004 * (1.0 - ly / 0.06)
            ring.append(to_w(lx, ly, lz))
        palm_rings.append(ring)

    palm = make_sculpted_loft("Sculpted_Palm", palm_rings, mat=skin_mat, cap_start=True, cap_end=True, subdiv=2)
    objs.append(palm)

    # 2. 4 Slender, realistically proportioned continuous lofted fingers (index -> pinky)!
    # Each finger has 5 smooth spine points: base -> knuckle -> mid phalanx -> distal -> graceful rounded tip!
    finger_specs = [
        # (lx_base, length, base_rx, base_rz, curl_rad, splay_x)
        (thumb_sign *  0.024, 0.074, 0.0074, 0.0068, 0.24,  0.003 * thumb_sign),  # Index
        (thumb_sign *  0.007, 0.082, 0.0076, 0.0070, 0.27,  0.000),               # Middle
        (thumb_sign * -0.010, 0.075, 0.0072, 0.0066, 0.30, -0.002 * thumb_sign),  # Ring
        (thumb_sign * -0.025, 0.059, 0.0062, 0.0058, 0.34, -0.004 * thumb_sign),  # Pinky
    ]
    for fi, (fx, flen, rx0, rz0, curl, splay) in enumerate(finger_specs):
        pts = [
            (to_w(fx, 0.078, 0.000), rx0 * 1.05, rz0 * 1.05),
            (to_w(fx + splay * 0.3, 0.078 + flen * 0.36, -flen * 0.03 * curl), rx0 * 0.94, rz0 * 0.92),
            (to_w(fx + splay * 0.7, 0.078 + flen * 0.70, -flen * 0.14 * curl), rx0 * 0.84, rz0 * 0.82),
            (to_w(fx + splay * 0.95, 0.078 + flen * 0.92, -flen * 0.28 * curl), rx0 * 0.72, rz0 * 0.68),
            (to_w(fx + splay, 0.078 + flen * 1.00, -flen * 0.34 * curl), rx0 * 0.42, rz0 * 0.38),
        ]
        f_obj = make_tube_along_points(f"Finger_{fi}", pts, segs=12, mat=skin_mat, cap_start=True, cap_end=True, subdiv=1)
        objs.append(f_obj)

        # Sleek flat glossy black fingernail resting smoothly on top of the distal phalanx!
        n_p0 = to_w(fx + splay * 0.82, 0.078 + flen * 0.80, -flen * 0.20 * curl + rz0 * 0.78)
        n_p1 = to_w(fx + splay * 0.98, 0.078 + flen * 0.98, -flen * 0.31 * curl + rz0 * 0.66)
        nail = make_tube_along_points(
            f"FingerNail_{fi}",
            [(n_p0, rx0 * 0.56, 0.0014), ((n_p0 + n_p1) * 0.5, rx0 * 0.58, 0.0016), (n_p1, rx0 * 0.40, 0.0011)],
            segs=8, mat=nail_mat, cap_start=True, cap_end=True, subdiv=0,
        )
        objs.append(nail)

    # 3. Slender opposable thumb lofted organically from the base of the palm!
    th_pts = [
        (to_w(thumb_sign * 0.024, 0.022, -0.005), 0.0110, 0.0095),
        (to_w(thumb_sign * 0.044, 0.044, -0.008), 0.0086, 0.0080),
        (to_w(thumb_sign * 0.056, 0.068, -0.011), 0.0076, 0.0070),
        (to_w(thumb_sign * 0.060, 0.086, -0.015), 0.0064, 0.0058),
        (to_w(thumb_sign * 0.061, 0.093, -0.017), 0.0038, 0.0034),
    ]
    thumb = make_tube_along_points("Thumb", th_pts, segs=12, mat=skin_mat, cap_start=True, cap_end=True, subdiv=1)
    objs.append(thumb)

    tn0 = to_w(thumb_sign * 0.058, 0.076, -0.007)
    tn1 = to_w(thumb_sign * 0.061, 0.091, -0.012)
    t_nail = make_tube_along_points(
        "Thumb_Nail",
        [(tn0, 0.0046, 0.0014), (tn1, 0.0036, 0.0011)],
        segs=8, mat=nail_mat, cap_start=True, cap_end=True, subdiv=0,
    )
    objs.append(t_nail)

    return objs


def build_player_hand(is_right: bool):
    """Sleek first-person forearm in rolled PJ sleeve + realistic slender sculpted hand w/ black nails!
    Origin at wrist (0, 0, 0); forearm back toward -Y, fingers forward toward +Y (= Godot -Z)."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Sleeve", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.84)
    cuff_mat = make_smooth_mat("PJ_Cuff", (0.86, 0.62, 0.84, 1.0), roughness=0.80)
    skin_mat = make_smooth_mat("Skin", (0.91, 0.75, 0.66, 1.0), roughness=0.54)
    nail_mat = make_smooth_mat("Black_Nail", (0.03, 0.02, 0.04, 1.0), roughness=0.09, metallic=0.18)

    # Smooth slender forearm & rolled pajama sleeve along Y
    sleeve = make_tube_along_points("PJ_Sleeve", [
        (Vector((0.0, -0.34, -0.008)), 0.044, 0.042),
        (Vector((0.0, -0.22, -0.004)), 0.041, 0.039),
        (Vector((0.0, -0.11,  0.000)), 0.038, 0.036),
    ], segs=20, mat=pj_mat, subdiv=2)

    cuff = make_tube_along_points("Sleeve_Cuff", [
        (Vector((0.0, -0.125, 0.0)), 0.041, 0.039),
        (Vector((0.0, -0.092, 0.0)), 0.040, 0.038),
    ], segs=20, mat=cuff_mat, subdiv=1)

    wrist = make_tube_along_points("Bare_Wrist", [
        (Vector((0.0, -0.105, 0.0)), 0.030, 0.024),
        (Vector((0.0, -0.050, 0.0)), 0.026, 0.020),
        (Vector((0.0,  0.000, 0.0)), 0.025, 0.016),
    ], segs=18, mat=skin_mat, subdiv=2)

    hand_objs = build_slender_hand_parts(
        skin_mat, nail_mat, is_right,
        origin=Vector((0.0, 0.0, 0.0)),
        forward_dir=Vector((0.0, 1.0, 0.0)),
        down_dir=Vector((0.0, 0.0, -1.0)),
        side_dir=Vector((1.0, 0.0, 0.0)),
    )
    fname = "player_hand_r.glb" if is_right else "player_hand_l.glb"
    export_glb([sleeve, cuff, wrist] + hand_objs, os.path.join(PLAYER_OUT, fname))


def build_player_side_arm(is_right: bool):
    """Full relaxed side arm attached at the shoulder (origin Z=0, hanging naturally down to Z=-0.62)
    so your arms are visibly resting at your sides whenever you aren't sorting!"""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Sleeve", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.84)
    cuff_mat = make_smooth_mat("PJ_Cuff", (0.86, 0.62, 0.84, 1.0), roughness=0.80)
    skin_mat = make_smooth_mat("Skin", (0.91, 0.75, 0.66, 1.0), roughness=0.54)
    nail_mat = make_smooth_mat("Black_Nail", (0.03, 0.02, 0.04, 1.0), roughness=0.09, metallic=0.18)

    out_sign = 1.0 if is_right else -1.0
    # Relaxed upper arm -> slightly bent elbow -> forearm angled slightly forward (+Y)
    arm_sleeve = make_tube_along_points("Side_Arm_Sleeve", [
        (Vector((0.0, 0.0, 0.015)), 0.048, 0.048),                        # shoulder cap
        (Vector((out_sign * 0.020, -0.005, -0.14)), 0.045, 0.044),        # upper arm
        (Vector((out_sign * 0.028, 0.005, -0.27)), 0.041, 0.040),         # natural relaxed elbow
        (Vector((out_sign * 0.024, 0.048, -0.41)), 0.037, 0.036),         # mid forearm sleeve
    ], segs=20, mat=pj_mat, subdiv=2)

    cuff = make_tube_along_points("Side_Arm_Cuff", [
        (Vector((out_sign * 0.024, 0.042, -0.395)), 0.040, 0.039),
        (Vector((out_sign * 0.021, 0.056, -0.430)), 0.039, 0.038),
    ], segs=20, mat=cuff_mat, subdiv=1)

    wrist_pos = Vector((out_sign * 0.014, 0.088, -0.525))
    forearm_bare = make_tube_along_points("Side_Forearm_Bare", [
        (Vector((out_sign * 0.022, 0.052, -0.420)), 0.028, 0.025),
        (Vector((out_sign * 0.018, 0.072, -0.478)), 0.024, 0.021),
        (wrist_pos, 0.022, 0.016),
    ], segs=18, mat=skin_mat, subdiv=2)

    # Relaxed hanging slender hand at the wrist (palm facing inward toward thigh, fingers pointing down-forward!)
    fwd = Vector((0.0, 0.28, -0.96)).normalized()
    # Palm faces inward (-out_sign * X) -> down_dir (palm face direction) = Vector((-out_sign, 0, 0))
    palm_in = Vector((-out_sign, 0.0, 0.0))
    side_vec = palm_in.cross(fwd).normalized()
    # Make thumb point forward (+Y) on both hands!
    if side_vec.y < 0.0:
        side_vec = -side_vec
    # For build_slender_hand_parts: thumb is along `thumb_sign * side_dir` where thumb_sign = -1 if is_right else +1.
    # So pass side_dir = -side_vec if is_right else side_vec so thumb ALWAYS points forward (+Y)!
    hand_side = -side_vec if is_right else side_vec
    hand_objs = build_slender_hand_parts(
        skin_mat, nail_mat, is_right,
        origin=wrist_pos,
        forward_dir=fwd,
        down_dir=palm_in,
        side_dir=hand_side,
    )

    fname = "player_arm_r.glb" if is_right else "player_arm_l.glb"
    export_glb([arm_sleeve, cuff, forearm_bare] + hand_objs, os.path.join(PLAYER_OUT, fname))


def build_player_thigh():
    """Smooth, sleek draped PJ pajama thigh (origin at hip Z=0, knee at Z=-0.42)."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Pants", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.85)
    thigh = make_tube_along_points("PJ_Thigh", [
        (Vector((0.0, 0.0,  0.03)), 0.078, 0.078),
        (Vector((0.0, 0.002, -0.10)), 0.076, 0.078),
        (Vector((0.0, 0.004, -0.26)), 0.068, 0.070),
        (Vector((0.0, 0.002, -0.42)), 0.060, 0.062),
        (Vector((0.0, 0.000, -0.45)), 0.056, 0.058),
    ], segs=24, mat=pj_mat, subdiv=2)
    export_glb([thigh], os.path.join(PLAYER_OUT, "player_thigh.glb"))


def build_player_shin_and_foot(is_left: bool):
    """Smooth sleek PJ lower leg + slender Achilles ankle + SINGLE continuous sculpted slender bare foot
    + 5 realistic tapered slender toes with flat glossy black toenails!
    Origin at knee joint Z=0, sole rests at Z=-0.42. Toes point toward +Y (= Godot -Z forward)."""
    clear_scene()
    pj_mat = make_pixel_mat("PJ_Pants", os.path.join(PROP_TEX, "pajama_plaid.png"), roughness=0.85)
    cuff_mat = make_smooth_mat("PJ_Cuff", (0.86, 0.62, 0.84, 1.0), roughness=0.80)
    skin_mat = make_smooth_mat("Skin", (0.91, 0.75, 0.66, 1.0), roughness=0.54)
    nail_mat = make_smooth_mat("Black_Nail", (0.03, 0.02, 0.04, 1.0), roughness=0.09, metallic=0.18)

    shin = make_tube_along_points("PJ_Shin", [
        (Vector((0.0,  0.000,  0.02)), 0.060, 0.062),
        (Vector((0.0, -0.006, -0.12)), 0.065, 0.068),  # subtle natural calf curve
        (Vector((0.0, -0.002, -0.25)), 0.058, 0.060),
        (Vector((0.0,  0.000, -0.32)), 0.054, 0.056),
    ], segs=24, mat=pj_mat, subdiv=2)

    cuff = make_tube_along_points("PJ_Cuff", [
        (Vector((0.0, 0.0, -0.305)), 0.058, 0.060),
        (Vector((0.0, 0.0, -0.338)), 0.056, 0.058),
    ], segs=22, mat=cuff_mat, subdiv=1)

    # Slender realistic Achilles ankle
    ankle = make_tube_along_points("Bare_Ankle", [
        (Vector((0.0,  0.000, -0.315)), 0.036, 0.038),
        (Vector((0.0, -0.004, -0.365)), 0.029, 0.033),
        (Vector((0.0,  0.000, -0.402)), 0.029, 0.035),
    ], segs=20, mat=skin_mat, subdiv=2)

    # SINGLE continuous slender sculpted bare foot (heel -> arch -> instep -> flat forefoot)!
    # Flat bottom along sole (z=-0.420), graceful curved top instep, NO puffy balloon spheres!
    inner_sign = 1.0 if is_left else -1.0  # big toe is on inner side (+X for left, -X for right)
    foot_specs = [
        # (y, center_x, half_w, bottom_z, top_z, arch_lift)
        (-0.044,  0.000,              0.024, -0.415, -0.382, 0.000),  # back of heel
        (-0.014,  0.000,              0.030, -0.420, -0.368, 0.000),  # heel pad
        ( 0.032, -0.002 * inner_sign, 0.031, -0.418, -0.364, 0.008),  # sculpted instep arch!
        ( 0.078,  0.000,              0.035, -0.418, -0.376, 0.005),  # midfoot bridge
        ( 0.120,  0.002 * inner_sign, 0.040, -0.420, -0.390, 0.000),  # ball of foot
        ( 0.146,  0.003 * inner_sign, 0.038, -0.418, -0.398, 0.000),  # toe base line
    ]
    segs = 20
    foot_rings = []
    for (fy, cx, hw, bz, tz, arch) in foot_specs:
        mid_z = (bz + tz) * 0.5
        hz = (tz - bz) * 0.5
        ring = []
        for s in range(segs):
            a = (s / segs) * math.tau
            ca, sa = math.cos(a), math.sin(a)
            vx = cx + ca * hw
            # Flatten bottom sole cleanly & gently lift inner arch!
            if sa < 0.0:
                vz = mid_z + (sa * 0.72) * hz
                if (ca * inner_sign) > 0.15 and arch > 0.0:
                    vz += arch * (ca * inner_sign)
            else:
                vz = mid_z + sa * hz
            ring.append(Vector((vx, fy, vz)))
        foot_rings.append(ring)

    foot = make_sculpted_loft("Sculpted_Foot", foot_rings, mat=skin_mat, cap_start=True, cap_end=True, subdiv=2)
    objs = [shin, cuff, ankle, foot]

    # 5 slender, realistically proportioned lofted toes with sleek glossy BLACK painted toenails!
    toe_specs = [
        # (x_off, base_y, length, rx, rz)
        ( 0.025 * inner_sign, 0.142, 0.038, 0.0098, 0.0076),  # Big toe (sleek, NOT pudgy!)
        ( 0.008 * inner_sign, 0.144, 0.036, 0.0068, 0.0062),  # 2nd toe
        (-0.007 * inner_sign, 0.141, 0.032, 0.0062, 0.0058),  # 3rd toe
        (-0.020 * inner_sign, 0.136, 0.027, 0.0056, 0.0054),  # 4th toe
        (-0.031 * inner_sign, 0.129, 0.021, 0.0050, 0.0048),  # Pinky toe
    ]
    for idx, (tx, ty, tlen, rx, rz) in enumerate(toe_specs):
        z0 = -0.410
        t_pts = [
            (Vector((tx, ty, z0)), rx * 1.05, rz * 1.02),
            (Vector((tx, ty + tlen * 0.55, z0 - 0.001)), rx * 0.90, rz * 0.88),
            (Vector((tx, ty + tlen * 0.92, z0 - 0.002)), rx * 0.78, rz * 0.74),
            (Vector((tx, ty + tlen, z0 - 0.003)), rx * 0.45, rz * 0.42),
        ]
        toe = make_tube_along_points(f"Toe_{idx}", t_pts, segs=10, mat=skin_mat, subdiv=1)
        # Sleek flat glossy black toenail nestled cleanly on top of toe!
        nail = make_tube_along_points(
            f"BlackNail_{idx}",
            [
                (Vector((tx, ty + tlen * 0.52, z0 + rz * 0.78)), rx * 0.68, 0.0015),
                (Vector((tx, ty + tlen * 0.94, z0 + rz * 0.62)), rx * 0.56, 0.0013),
            ],
            segs=8, mat=nail_mat, subdiv=0,
        )
        objs.extend([toe, nail])

    fname = "player_shin_foot_l.glb" if is_left else "player_shin_foot_r.glb"
    export_glb(objs, os.path.join(PLAYER_OUT, fname))


# =============================================================================
# 2. BOYISH / ANDROGYNOUS BEDROOM PROPS (GUITAR, SKATEBOARD, BASKETBALL!)
# =============================================================================

def build_bedroom_guitar():
    """Chunky angular matte-black & cobalt electric metal guitar leaning on a minimal stand!"""
    clear_scene()
    body_mat = make_smooth_mat("Guitar_Black", (0.09, 0.09, 0.12, 1.0), roughness=0.22, metallic=0.18)
    stripe_mat = make_smooth_mat("Guitar_Cobalt", (0.16, 0.48, 0.94, 1.0), roughness=0.25, metallic=0.25)
    neck_mat = make_smooth_mat("Guitar_Neck", (0.42, 0.28, 0.18, 1.0), roughness=0.55)
    metal_mat = make_smooth_mat("Guitar_Chrome", (0.82, 0.84, 0.88, 1.0), roughness=0.18, metallic=0.90)

    # Double-cutaway electric guitar body (origin at bottom Z=0, facing +Y)
    b_low = make_ellipsoid("G_Low", (0.0, 0.0, 0.18), (0.165, 0.026, 0.16), body_mat, segs=18, rings=10, subdiv=1)
    b_mid = make_ellipsoid("G_Mid", (0.0, 0.0, 0.32), (0.120, 0.025, 0.11), body_mat, segs=16, rings=8, subdiv=1)
    horn_l = make_ellipsoid("G_HornL", (-0.115, 0.0, 0.41), (0.042, 0.022, 0.095), body_mat, rot_euler=(0.0, 0.25, 0.0), subdiv=1)
    horn_r = make_ellipsoid("G_HornR", ( 0.105, 0.0, 0.39), (0.038, 0.022, 0.080), body_mat, rot_euler=(0.0, -0.28, 0.0), subdiv=1)
    pickguard = make_box("G_Guard", (0.02, 0.024, 0.25), (0.15, 0.008, 0.22), stripe_mat, bevel=0.002)
    # Pickups, bridge & knobs
    pu1 = make_box("G_PU1", (0.0, 0.030, 0.22), (0.078, 0.012, 0.034), metal_mat)
    pu2 = make_box("G_PU2", (0.0, 0.030, 0.30), (0.078, 0.012, 0.034), metal_mat)
    bridge = make_box("G_Bridge", (0.0, 0.030, 0.14), (0.085, 0.012, 0.026), metal_mat)
    # Long fretboard neck + angular metal headstock + 6 chrome tuning pegs
    neck = make_box("G_Neck", (0.0, 0.008, 0.65), (0.052, 0.022, 0.56), neck_mat)
    head = make_box("G_Head", (0.014, 0.008, 0.99), (0.082, 0.020, 0.16), body_mat, rot_euler=(0.0, -0.18, 0.0))
    objs = [b_low, b_mid, horn_l, horn_r, pickguard, pu1, pu2, bridge, neck, head]
    for pi in range(6):
        peg = make_ellipsoid(f"Peg_{pi}", (-0.038, 0.010, 0.93 + pi * 0.022), (0.014, 0.007, 0.007), metal_mat, segs=8, rings=6, subdiv=0)
        objs.append(peg)
    export_glb(objs, os.path.join(PROP_OUT, "bedroom_guitar.glb"))


def build_bedroom_skateboard():
    """Worn-in graphic skateboard deck with kicktails, aluminum trucks, and teal urethane wheels!"""
    clear_scene()
    grip_mat = make_smooth_mat("Skate_Grip", (0.10, 0.10, 0.13, 1.0), roughness=0.92)
    deck_mat = make_smooth_mat("Skate_Graphic", (0.14, 0.64, 0.72, 1.0), roughness=0.42)
    stripe_mat = make_smooth_mat("Skate_Flame", (0.98, 0.44, 0.16, 1.0), roughness=0.38)
    metal_mat = make_smooth_mat("Skate_Truck", (0.76, 0.78, 0.82, 1.0), roughness=0.24, metallic=0.88)
    wheel_mat = make_smooth_mat("Skate_Wheel", (0.95, 0.88, 0.30, 1.0), roughness=0.45)

    # Standing upright along Z (length ~0.82m) so it leans cleanly against a bedroom wall!
    deck = make_box("Deck_Mid", (0.0, 0.0, 0.42), (0.21, 0.016, 0.54), deck_mat, bevel=0.004)
    grip = make_box("Deck_Grip", (0.0, 0.007, 0.42), (0.20, 0.006, 0.54), grip_mat)
    nose = make_ellipsoid("Deck_Nose", (0.0, 0.018, 0.72), (0.102, 0.010, 0.115), deck_mat, rot_euler=(-0.26, 0.0, 0.0), subdiv=1)
    tail = make_ellipsoid("Deck_Tail", (0.0, 0.018, 0.12), (0.102, 0.010, 0.115), deck_mat, rot_euler=( 0.26, 0.0, 0.0), subdiv=1)
    stripe = make_box("Deck_Stripe", (0.0, -0.010, 0.42), (0.08, 0.004, 0.48), stripe_mat)

    objs = [deck, grip, nose, tail, stripe]
    for tz in (0.22, 0.62):
        axle = make_box(f"Truck_{tz}", (0.0, -0.042, tz), (0.18, 0.022, 0.024), metal_mat)
        base = make_box(f"TBase_{tz}", (0.0, -0.022, tz), (0.05, 0.028, 0.055), metal_mat)
        objs.extend([axle, base])
        for wx in (-0.095, 0.095):
            w = make_ellipsoid(f"Wheel_{tz}_{wx}", (wx, -0.045, tz), (0.022, 0.032, 0.032), wheel_mat, segs=12, rings=8, subdiv=0)
            objs.append(w)

    export_glb(objs, os.path.join(PROP_OUT, "bedroom_skateboard.glb"))


def build_bedroom_basketball():
    """Classic textured orange-leather basketball with black seam ribs!"""
    clear_scene()
    ball_mat = make_smooth_mat("BBall_Orange", (0.86, 0.36, 0.10, 1.0), roughness=0.72)
    rib_mat = make_smooth_mat("BBall_Rib", (0.08, 0.07, 0.08, 1.0), roughness=0.55)
    r = 0.125
    ball = make_ellipsoid("Basketball", (0.0, 0.0, r), (r, r, r), ball_mat, segs=22, rings=14, subdiv=1)
    # Crisp dark seam bands
    seam1 = make_ellipsoid("Seam_H", (0.0, 0.0, r), (r * 1.012, r * 1.012, 0.006), rib_mat, segs=20, rings=6, subdiv=0)
    seam2 = make_ellipsoid("Seam_V", (0.0, 0.0, r), (0.006, r * 1.012, r * 1.012), rib_mat, segs=20, rings=6, subdiv=0)
    seam3 = make_ellipsoid("Seam_V2", (0.0, 0.0, r), (r * 1.012, 0.006, r * 1.012), rib_mat, segs=20, rings=6, subdiv=0)
    export_glb([ball, seam1, seam2, seam3], os.path.join(PROP_OUT, "bedroom_basketball.glb"))


if __name__ == "__main__":
    build_player_torso()
    build_player_thigh()
    build_player_shin_and_foot(True)
    build_player_shin_and_foot(False)
    build_player_hand(True)
    build_player_hand(False)
    build_player_side_arm(True)
    build_player_side_arm(False)
    build_bedroom_guitar()
    build_bedroom_skateboard()
    build_bedroom_basketball()
    print("[OK] Exported sleek realistic Blender player model (torso, side arms, slender hands & feet) + boyish bedroom props!")
