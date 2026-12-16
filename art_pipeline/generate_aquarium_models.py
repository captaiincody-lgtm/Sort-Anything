"""Blender 4.0 procedural sculptor for:
1) 10 anatomically distinct, smooth-shaded, UV-painted 3D Aquarium Fish species (fish_*.glb)
2) 4 Mermaid-themed Ocean Gallery 3D decorations (mermaid_statue.glb, giant_pearl_clam.glb,
   seashell_sconce.glb, mermaid_arch_relief.glb)

Coordinate note: Blender (+X right, +Y forward -> Godot -Z forward, +Z up -> Godot +Y up).
Snout is at +Y_blender (-> -Z_godot), Caudal Tail is at -Y_blender (-> +Z_godot)!
"""
import json
import runpy
import math
import struct
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "assets" / "models" / "aquarium"
TEX_DIR = ROOT / "assets" / "textures" / "aquarium"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(name: str, color=(1, 1, 1, 1), rough=0.35, metal=0.0, emission=None, emission_strength=0.0, alpha=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emission is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission[:3], 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
        elif "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = (*emission[:3], 1.0)
    if alpha < 0.999:
        if "Alpha" in bsdf.inputs:
            bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    return mat


def shade_smooth_obj(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = True


def add_sculpted_fin_sheet(bm: bmesh.types.BMesh, root_pts, tip_pts, thickness: float = 0.005, ruffle_amp: float = 0.0, ruffle_freq: float = 4.0):
    """Builds a smooth 3D double-sided tapered fin sheet between root_pts and tip_pts (each list of Vector)."""
    n = len(root_pts)
    assert len(tip_pts) == n and n >= 2
    cols_L = []
    cols_R = []
    rows = 5
    for i in range(n):
        u = i / (n - 1.0)
        p0 = Vector(root_pts[i])
        p1 = Vector(tip_pts[i])
        col_l = []
        col_r = []
        for r in range(rows):
            v = r / (rows - 1.0)
            p = p0.lerp(p1, v)
            ruffle = math.sin(u * math.pi * ruffle_freq) * ruffle_amp * (v ** 1.5)
            half_t = thickness * (1.0 - 0.78 * v) * math.sin(max(0.08, min(0.92, u)) * math.pi)
            col_l.append(bm.verts.new((p.x - half_t + ruffle, p.y, p.z)))
            col_r.append(bm.verts.new((p.x + half_t + ruffle, p.y, p.z)))
        cols_L.append(col_l)
        cols_R.append(col_r)

    for i in range(n - 1):
        for r in range(rows - 1):
            bm.faces.new((cols_L[i][r], cols_L[i + 1][r], cols_L[i + 1][r + 1], cols_L[i][r + 1]))
            bm.faces.new((cols_R[i][r], cols_R[i][r + 1], cols_R[i + 1][r + 1], cols_R[i + 1][r]))
        # Stitch outer tip edge & root edge so fin is a closed manifold
        bm.faces.new((cols_L[i][rows - 1], cols_L[i + 1][rows - 1], cols_R[i + 1][rows - 1], cols_R[i][rows - 1]))
        bm.faces.new((cols_R[i][0], cols_R[i + 1][0], cols_L[i + 1][0], cols_L[i][0]))
    for r in range(rows - 1):
        bm.faces.new((cols_R[0][r], cols_L[0][r], cols_L[0][r + 1], cols_R[0][r + 1]))
        bm.faces.new((cols_L[n - 1][r], cols_R[n - 1][r], cols_R[n - 1][r + 1], cols_L[n - 1][r + 1]))


def build_all_ten_fish():
    # The fin UVs, eye atlas and body markings must be built as a matched set.
    runpy.run_path(str(ROOT / "art_pipeline" / "reef.py"))["build"]()


def build_mermaid_gallery_props():
    # 1. SCULPTED MERMAID STATUE ON FLUTED SEA-STONE PEDESTAL (mermaid_statue.glb)
    clear_scene()
    mat_stone = make_pbr_mat("SeaMarble", (0.78, 0.88, 0.92, 1.0), rough=0.35, metal=0.05)
    mat_scales = make_pbr_mat("IridescentTail", (0.22, 0.82, 0.86, 1.0), rough=0.18, metal=0.45, emission=(0.10, 0.55, 0.65), emission_strength=0.25)
    mat_gold = make_pbr_mat("SeaGold", (0.96, 0.80, 0.42, 1.0), rough=0.24, metal=0.82)
    mat_pearl = make_pbr_mat("LuminousPearl", (0.98, 0.78, 0.94, 1.0), rough=0.08, metal=0.1, emission=(0.75, 0.88, 1.0), emission_strength=1.8)

    objs = []
    # Fluted pedestal base (Z = 0..0.72)
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.56, depth=0.18, location=(0, 0, 0.09))
    b1 = bpy.context.active_object; b1.data.materials.append(mat_stone); shade_smooth_obj(b1); objs.append(b1)
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.40, depth=0.46, location=(0, 0, 0.40))
    b2 = bpy.context.active_object; b2.data.materials.append(mat_stone); shade_smooth_obj(b2); objs.append(b2)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.43, minor_radius=0.055, location=(0, 0, 0.64))
    b3 = bpy.context.active_object; b3.data.materials.append(mat_gold); shade_smooth_obj(b3); objs.append(b3)

    # Graceful S-curved Mermaid Tail + Torso + Fluke Fin sculpted along spline!
    t_mesh = bpy.data.meshes.new("MermaidSculpt")
    t_obj = bpy.data.objects.new("MermaidFigure", t_mesh)
    bpy.context.collection.objects.link(t_obj)
    t_obj.data.materials.append(mat_scales)  # 0: scaled tail & fluke
    t_obj.data.materials.append(mat_stone)   # 1: marble torso/head/arms/hair
    t_obj.data.materials.append(mat_gold)    # 2: seashell bodice & crown

    bm = bmesh.new()
    # Curved mermaid tail path from coiled rock seat up to waist
    tail_pts = [
        (Vector(( 0.24, -0.18, 0.74)), 0.035, 0.025, 0),
        (Vector(( 0.20, -0.04, 0.72)), 0.075, 0.065, 0),
        (Vector(( 0.08,  0.10, 0.76)), 0.115, 0.100, 0),
        (Vector((-0.04,  0.12, 0.90)), 0.135, 0.115, 0),
        (Vector((-0.02,  0.04, 1.08)), 0.125, 0.100, 0),
        (Vector(( 0.00,  0.00, 1.24)), 0.105, 0.082, 1),  # Waist
        (Vector(( 0.00,  0.02, 1.44)), 0.132, 0.096, 1),  # Chest
        (Vector(( 0.00,  0.01, 1.58)), 0.056, 0.056, 1),  # Neck
    ]
    rings = []
    segs = 18
    for (pt, rx, ry, midx) in tail_pts:
        ring = []
        for si in range(segs):
            a = (si / segs) * math.tau
            ring.append(bm.verts.new((pt.x + math.cos(a) * rx, pt.y + math.sin(a) * ry, pt.z)))
        rings.append((ring, midx))
    for i in range(len(rings) - 1):
        r0, m0 = rings[i]
        r1, _ = rings[i + 1]
        for si in range(segs):
            sn = (si + 1) % segs
            f = bm.faces.new((r0[si], r0[sn], r1[sn], r1[si]))
            f.material_index = m0

    # Split crescent Mermaid Tail Fluke Fin at tail tip (0.24, -0.18, 0.74)!
    add_sculpted_fin_sheet(
        bm,
        [Vector((0.23, -0.16, 0.75)), Vector((0.24, -0.18, 0.74)), Vector((0.23, -0.16, 0.73))],
        [Vector((0.46, -0.34, 0.94)), Vector((0.36, -0.28, 0.74)), Vector((0.44, -0.36, 0.58))],
        thickness=0.010, ruffle_amp=0.012
    )

    # Head + Flowing Sea-Hair + Seashell Bodice + Tiara
    res_h = bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=12, radius=0.105)
    h_set = set(res_h["verts"])
    for v in res_h["verts"]:
        v.co = Vector((v.co.x * 0.88, v.co.y * 0.95 + 0.02, v.co.z * 1.08 + 1.70))
    for f in bm.faces:
        if all(v in h_set for v in f.verts):
            f.material_index = 1

    # Flowing sculpted hair cascade down back
    add_sculpted_fin_sheet(
        bm,
        [Vector((-0.08, -0.03, 1.75)), Vector((0.0, -0.06, 1.78)), Vector((0.08, -0.03, 1.75))],
        [Vector((-0.18, -0.22, 1.18)), Vector((0.0, -0.28, 1.12)), Vector((0.18, -0.22, 1.18))],
        thickness=0.025, ruffle_amp=0.02
    )

    # Golden seashell bodice cups + tiara crest
    for sx in (-0.062, 0.062):
        rc = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.052)
        cset = set(rc["verts"])
        for v in rc["verts"]:
            v.co = Vector((v.co.x + sx, v.co.y * 0.65 + 0.095, v.co.z * 0.85 + 1.44))
        for f in bm.faces:
            if all(v in cset for v in f.verts):
                f.material_index = 2

    # Graceful arms cradling the glowing pearl forward (+Y = +0.26, Z = 1.48)
    for sx in (-1.0, 1.0):
        arm_pts = [
            Vector((sx * 0.13, 0.02, 1.50)),
            Vector((sx * 0.18, 0.14, 1.42)),
            Vector((sx * 0.09, 0.25, 1.47)),
        ]
        arings = []
        for ai, ap in enumerate(arm_pts):
            rr = 0.036 - ai * 0.008
            arings.append([bm.verts.new((ap.x + math.cos(k * math.tau / 10) * rr, ap.y + math.sin(k * math.tau / 10) * rr, ap.z + math.sin(k * math.tau / 10) * rr * 0.5)) for k in range(10)])
        for ai in range(2):
            for k in range(10):
                kn = (k + 1) % 10
                f = bm.faces.new((arings[ai][k], arings[ai][kn], arings[ai + 1][kn], arings[ai + 1][k]))
                f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(t_mesh)
    bm.free()
    mod = t_obj.modifiers.new("Sub", "SUBSURF"); mod.levels = 1
    bpy.context.view_layer.objects.active = t_obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    shade_smooth_obj(t_obj)
    objs.append(t_obj)

    # Levitating Glowing Aqua-Rose Pearl held in her hands!
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=0.095, location=(0.0, 0.26, 1.52))
    prl = bpy.context.active_object; prl.data.materials.append(mat_pearl); shade_smooth_obj(prl); objs.append(prl)

    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    p_statue = OUT_DIR / "mermaid_statue.glb"
    bpy.ops.export_scene.gltf(filepath=str(p_statue), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    print(f"Exported {p_statue.name}")

    # 2. GIANT FLUTED MOTHER-OF-PEARL CLAMSHELL (giant_pearl_clam.glb)
    clear_scene()
    mat_shell_out = make_pbr_mat("ClamOuter", (0.88, 0.72, 0.84, 1.0), rough=0.42, metal=0.12)
    mat_nacre = make_pbr_mat("MotherOfPearl", (0.86, 0.96, 1.0, 1.0), rough=0.14, metal=0.35, emission=(0.35, 0.78, 0.92), emission_strength=0.30)
    mat_big_pearl = make_pbr_mat("ClamPearl", (1.0, 0.86, 0.96, 1.0), rough=0.05, metal=0.15, emission=(0.85, 0.65, 1.0), emission_strength=2.0)

    clam_objs = []
    for is_top in (False, True):
        cm = bpy.data.meshes.new("ClamValve")
        co = bpy.data.objects.new("ClamTop" if is_top else "ClamBottom", cm)
        bpy.context.collection.objects.link(co)
        co.data.materials.append(mat_nacre)
        co.data.materials.append(mat_shell_out)
        cbm = bmesh.new()
        ribs = 29
        rings_n = 10
        g_in = []
        g_out = []
        for ri in range(rings_n):
            v = ri / (rings_n - 1.0)
            rad = 0.08 + v * 0.68
            cin = []
            cout = []
            for ki in range(ribs):
                u = (ki / (ribs - 1.0)) - 0.5
                ang = u * math.pi * 0.86
                flute = math.cos(ki * math.pi) * 0.032 * (v ** 1.3)
                cup = -math.sin(v * math.pi) * 0.14
                x = math.sin(ang) * rad * 1.15
                y = -0.34 + math.cos(ang) * rad
                z_in = 0.14 + cup + flute
                cin.append(cbm.verts.new((x, y, z_in)))
                cout.append(cbm.verts.new((x, y, z_in - 0.038)))
            g_in.append(cin)
            g_out.append(cout)
        for ri in range(rings_n - 1):
            for ki in range(ribs - 1):
                f1 = cbm.faces.new((g_in[ri][ki], g_in[ri + 1][ki], g_in[ri + 1][ki + 1], g_in[ri][ki + 1]))
                f1.material_index = 0
                f2 = cbm.faces.new((g_out[ri][ki], g_out[ri][ki + 1], g_out[ri + 1][ki + 1], g_out[ri + 1][ki]))
                f2.material_index = 1
        for ki in range(ribs - 1):
            f = cbm.faces.new((g_in[-1][ki], g_out[-1][ki], g_out[-1][ki + 1], g_in[-1][ki + 1]))
            f.material_index = 0
        bmesh.ops.recalc_face_normals(cbm, faces=cbm.faces)
        cbm.to_mesh(cm); cbm.free()
        if is_top:
            co.location = (0.0, -0.30, 0.16)
            co.rotation_euler = Euler((math.radians(-68.0), 0.0, 0.0))
        shade_smooth_obj(co)
        clam_objs.append(co)

    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=0.19, location=(0.0, 0.02, 0.28))
    cp = bpy.context.active_object; cp.data.materials.append(mat_big_pearl); shade_smooth_obj(cp); clam_objs.append(cp)

    bpy.ops.object.select_all(action="DESELECT")
    for o in clam_objs:
        o.select_set(True)
    p_clam = OUT_DIR / "giant_pearl_clam.glb"
    bpy.ops.export_scene.gltf(filepath=str(p_clam), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    print(f"Exported {p_clam.name}")

    # 3. GOLDEN SEASHELL WALL SCONCE (seashell_sconce.glb)
    clear_scene()
    m_sgold = make_pbr_mat("SconceGold", (0.98, 0.78, 0.42, 1.0), rough=0.25, metal=0.78)
    m_sglow = make_pbr_mat("SconcePearl", (0.80, 0.96, 1.0, 1.0), rough=0.1, emission=(0.55, 0.92, 1.0), emission_strength=2.6)
    s_objs = []
    sm = bpy.data.meshes.new("SconceShell")
    so = bpy.data.objects.new("ShellFan", sm)
    bpy.context.collection.objects.link(so)
    so.data.materials.append(m_sgold)
    sbm = bmesh.new()
    ribs = 19
    g_f = []
    g_b = []
    for ri in range(6):
        v = ri / 5.0
        rad = 0.05 + v * 0.28
        cf, cb = [], []
        for ki in range(ribs):
            ang = ((ki / (ribs - 1.0)) - 0.5) * math.pi * 0.85
            fl = math.cos(ki * math.pi) * 0.016 * v
            x = math.sin(ang) * rad
            z = math.cos(ang) * rad - 0.08
            y = 0.04 + v * 0.11 + fl
            cf.append(sbm.verts.new((x, y, z)))
            cb.append(sbm.verts.new((x, y - 0.018, z)))
        g_f.append(cf); g_b.append(cb)
    for ri in range(5):
        for ki in range(ribs - 1):
            sbm.faces.new((g_f[ri][ki], g_f[ri + 1][ki], g_f[ri + 1][ki + 1], g_f[ri][ki + 1]))
            sbm.faces.new((g_b[ri][ki], g_b[ri][ki + 1], g_b[ri + 1][ki + 1], g_b[ri + 1][ki]))
    bmesh.ops.recalc_face_normals(sbm, faces=sbm.faces)
    sbm.to_mesh(sm); sbm.free(); shade_smooth_obj(so); s_objs.append(so)

    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.075, location=(0.0, 0.07, 0.02))
    sp = bpy.context.active_object; sp.data.materials.append(m_sglow); shade_smooth_obj(sp); s_objs.append(sp)
    bpy.ops.object.select_all(action="DESELECT")
    for o in s_objs:
        o.select_set(True)
    p_sconce = OUT_DIR / "seashell_sconce.glb"
    bpy.ops.export_scene.gltf(filepath=str(p_sconce), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    print(f"Exported {p_sconce.name}")

    # 4. MERMAID TAIL & STARFISH CREST MEDALLION (mermaid_arch_relief.glb)
    clear_scene()
    m_aqua = make_pbr_mat("CrestAqua", (0.20, 0.86, 0.92, 1.0), rough=0.20, metal=0.5, emission=(0.15, 0.72, 0.86), emission_strength=0.65)
    m_pink = make_pbr_mat("CrestCoralPink", (1.0, 0.42, 0.74, 1.0), rough=0.25, metal=0.25, emission=(0.95, 0.28, 0.62), emission_strength=0.55)
    m_cgold = make_pbr_mat("CrestGold", (0.98, 0.82, 0.44, 1.0), rough=0.22, metal=0.85)
    c_objs = []
    bpy.ops.mesh.primitive_torus_add(major_radius=0.62, minor_radius=0.055, location=(0, 0, 0), rotation=(math.pi * 0.5, 0, 0))
    ring = bpy.context.active_object; ring.data.materials.append(m_cgold); shade_smooth_obj(ring); c_objs.append(ring)

    # Crossed twin mermaid flukes + center 5-arm starfish!
    st_m = bpy.data.meshes.new("Starfish")
    st_o = bpy.data.objects.new("CenterStarfish", st_m)
    bpy.context.collection.objects.link(st_o)
    st_o.data.materials.append(m_pink)
    stbm = bmesh.new()
    c_front = stbm.verts.new((0, 0.06, 0))
    c_back = stbm.verts.new((0, -0.02, 0))
    ring_v = []
    for i in range(10):
        ang = (i / 10.0) * math.tau - math.pi * 0.5
        r = 0.42 if (i % 2 == 0) else 0.16
        ring_v.append(stbm.verts.new((math.cos(ang) * r, 0.015, math.sin(ang) * r)))
    for i in range(10):
        inext = (i + 1) % 10
        stbm.faces.new((c_front, ring_v[i], ring_v[inext]))
        stbm.faces.new((c_back, ring_v[inext], ring_v[i]))
    bmesh.ops.recalc_face_normals(stbm, faces=stbm.faces)
    stbm.to_mesh(st_m); stbm.free(); shade_smooth_obj(st_o); c_objs.append(st_o)

    for side in (-1.0, 1.0):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.28, minor_radius=0.04, location=(side * 0.42, 0.02, 0.18), rotation=(math.pi * 0.5, 0, 0))
        fl = bpy.context.active_object; fl.scale = (1.2, 0.5, 0.7); fl.data.materials.append(m_aqua); shade_smooth_obj(fl); c_objs.append(fl)

    bpy.ops.object.select_all(action="DESELECT")
    for o in c_objs:
        o.select_set(True)
    p_crest = OUT_DIR / "mermaid_arch_relief.glb"
    bpy.ops.export_scene.gltf(filepath=str(p_crest), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    print(f"Exported {p_crest.name}")


if __name__ == "__main__":
    build_all_ten_fish()
    build_mermaid_gallery_props()

    # Verify exported glTF axis orientation: Snout at Godot -Z (< -0.13), Tail at Godot +Z (> +0.18)!
    sample = (OUT_DIR / "fish_clownfish.glb").read_bytes()
    doc = json.loads(sample[20:20 + struct.unpack_from("<I", sample, 12)[0]])
    z_min, z_max = 999.0, -999.0
    for m in doc["meshes"]:
        if "FishMesh" in m.get("name", "") or len(doc["meshes"]) >= 1:
            for p in m["primitives"]:
                acc = doc["accessors"][p["attributes"]["POSITION"]]
                z_min = min(z_min, acc["min"][2])
                z_max = max(z_max, acc["max"][2])
    print(f"Verified Clownfish Godot Z bounds: [{z_min:.3f} (snout), {z_max:.3f} (tail)]")
    assert z_min < -0.14 and z_max > 0.20, f"Unexpected Z bounds: {z_min}..{z_max}"
