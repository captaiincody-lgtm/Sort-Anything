"""Blender 4.0 procedural sculptor for:
1) 10 anatomically distinct, smooth-shaded, UV-painted 3D Aquarium Fish species (fish_*.glb)
2) 4 Mermaid-themed Ocean Gallery 3D decorations (mermaid_statue.glb, giant_pearl_clam.glb,
   seashell_sconce.glb, mermaid_arch_relief.glb)

Coordinate note: Blender (+X right, +Y forward -> Godot -Z forward, +Z up -> Godot +Y up).
Snout is at +Y_blender (-> -Z_godot), Caudal Tail is at -Y_blender (-> +Z_godot)!
"""
import json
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


def make_tex_mat(name: str, png_path: Path, rough=0.25, metal=0.10):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    tex_node = nt.nodes.new("ShaderNodeTexImage")
    tex_node.image = bpy.data.images.load(str(png_path))
    nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def shade_smooth_obj(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = True


def apply_planar_side_uv(obj, y_snout: float, y_tail: float, z_belly: float, z_dorsal: float):
    """Maps snout (+Y_blender) -> u=0.0, tail (-Y_blender) -> u=1.0,
    belly (z_belly) -> v=0.0, dorsal (z_dorsal) -> v=1.0!"""
    mesh = obj.data
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data
    span_y = max(0.01, y_snout - y_tail)
    span_z = max(0.01, z_dorsal - z_belly)
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index].co
            u = (y_snout - v.y) / span_y
            vv = (v.z - z_belly) / span_z
            uv_layer[li].uv = (max(0.002, min(0.998, u)), max(0.002, min(0.998, vv)))


def build_lofted_body(bm: bmesh.types.BMesh, stations, radial_segs: int = 24):
    """stations: list of (y_pos, half_width_x, half_height_z, z_center, pinch_power)"""
    rings = []
    for (yp, rx, rz, zc, pwr) in stations:
        ring = []
        for si in range(radial_segs):
            ang = (si / radial_segs) * math.tau
            ca = math.cos(ang)
            sa = math.sin(ang)
            # Superellipse cross-section for natural tapered fish dorsal/ventral keel
            sx = math.copysign(abs(ca) ** pwr, ca) * rx
            sz = zc + math.copysign(abs(sa) ** (0.92), sa) * rz
            ring.append(bm.verts.new((sx, yp, sz)))
        rings.append(ring)

    # Cap snout & tail tip cleanly
    snout_v = bm.verts.new((0.0, stations[0][0] + 0.010, stations[0][3]))
    for si in range(radial_segs):
        bm.faces.new((snout_v, rings[0][(si + 1) % radial_segs], rings[0][si]))

    for ri in range(len(rings) - 1):
        r0 = rings[ri]
        r1 = rings[ri + 1]
        for si in range(radial_segs):
            sn = (si + 1) % radial_segs
            bm.faces.new((r0[si], r0[sn], r1[sn], r1[si]))

    tail_v = bm.verts.new((0.0, stations[-1][0] - 0.006, stations[-1][3]))
    for si in range(radial_segs):
        bm.faces.new((rings[-1][si], rings[-1][(si + 1) % radial_segs], tail_v))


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


def add_paired_pectoral_fins(bm: bmesh.types.BMesh, y_root: float, z_root: float, x_body: float, span_x: float, sweep_y: float, drop_z: float, ruffle: float = 0.0):
    for side in (-1.0, 1.0):
        # Build 4-ray fan fin angled gracefully outward & backward
        roots = []
        tips = []
        for k in range(5):
            u = k / 4.0
            roots.append(Vector((side * (x_body * 0.88), y_root - u * 0.024, z_root - u * 0.018)))
            ang_flare = (u - 0.35) * 0.045
            tips.append(Vector((
                side * (x_body + span_x * (1.0 - 0.25 * abs(u - 0.3))),
                y_root - sweep_y - u * 0.032,
                z_root + drop_z - u * 0.052 + ang_flare
            )))
        # Custom horizontal/angled sheet
        rows = 4
        grid_top = []
        grid_bot = []
        for i in range(5):
            ct = []
            cb = []
            for r in range(rows):
                v = r / (rows - 1.0)
                p = roots[i].lerp(tips[i], v)
                dz = 0.0028 * (1.0 - 0.7 * v)
                rw = math.sin(i * 1.3) * ruffle * (v ** 1.4)
                ct.append(bm.verts.new((p.x, p.y, p.z + dz + rw)))
                cb.append(bm.verts.new((p.x, p.y, p.z - dz + rw)))
            grid_top.append(ct)
            grid_bot.append(cb)
        for i in range(4):
            for r in range(rows - 1):
                if side > 0:
                    bm.faces.new((grid_top[i][r], grid_top[i][r + 1], grid_top[i + 1][r + 1], grid_top[i + 1][r]))
                    bm.faces.new((grid_bot[i][r], grid_bot[i + 1][r], grid_bot[i + 1][r + 1], grid_bot[i][r + 1]))
                else:
                    bm.faces.new((grid_top[i][r], grid_top[i + 1][r], grid_top[i + 1][r + 1], grid_top[i][r + 1]))
                    bm.faces.new((grid_bot[i][r], grid_bot[i][r + 1], grid_bot[i + 1][r + 1], grid_bot[i + 1][r]))


def create_fish_eyes_and_extras(species_id: str, eye_pos, eye_r: float, iris_col, add_barbels=False, barbel_col=(1.0, 0.78, 0.3, 1.0), add_spines=False, puffer_rad=0.11, add_beak=False, beak_col=(0.4, 0.96, 0.88, 1.0)):
    """Creates glossy 3-part 3D eyes + optional koi barbels / puffer 3D spines / parrotfish beak."""
    mat_iris = make_pbr_mat(f"Iris_{species_id}", iris_col, rough=0.12, metal=0.1)
    mat_pupil = make_pbr_mat(f"Pupil_{species_id}", (0.02, 0.02, 0.03, 1.0), rough=0.04)
    mat_spec = make_pbr_mat(f"Catchlight_{species_id}", (1.0, 1.0, 1.0, 1.0), rough=0.02, emission=(1, 1, 1), emission_strength=1.4)

    mesh = bpy.data.meshes.new(f"FishEyes_{species_id}")
    obj = bpy.data.objects.new("FishEyes", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_iris)   # 0
    obj.data.materials.append(mat_pupil)  # 1
    obj.data.materials.append(mat_spec)   # 2

    mat_extra_idx = -1
    if add_barbels:
        m_b = make_pbr_mat(f"Barbel_{species_id}", barbel_col, rough=0.35)
        obj.data.materials.append(m_b)
        mat_extra_idx = len(obj.data.materials) - 1
    elif add_spines:
        m_s = make_pbr_mat(f"Spine_{species_id}", (0.98, 0.92, 0.68, 1.0), rough=0.32)
        obj.data.materials.append(m_s)
        mat_extra_idx = len(obj.data.materials) - 1
    elif add_beak:
        m_k = make_pbr_mat(f"Beak_{species_id}", beak_col, rough=0.22)
        obj.data.materials.append(m_k)
        mat_extra_idx = len(obj.data.materials) - 1

    bm = bmesh.new()
    ex, ey, ez = eye_pos
    for side in (-1.0, 1.0):
        # Iris dome
        res_i = bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=10, radius=eye_r)
        for v in res_i["verts"]:
            v.co.x = v.co.x * 0.52 + side * ex
            v.co.y += ey
            v.co.z += ez
        for f in bm.faces:
            if f.material_index == 0 and any(v in res_i["verts"] for v in f.verts):
                f.material_index = 0

        # Glossy black pupil shifted slightly outward & forward
        res_p = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=eye_r * 0.68)
        p_set = set(res_p["verts"])
        for v in res_p["verts"]:
            v.co.x = v.co.x * 0.48 + side * (ex + eye_r * 0.24)
            v.co.y += ey + eye_r * 0.14
            v.co.z += ez
        for f in bm.faces:
            if all(v in p_set for v in f.verts):
                f.material_index = 1

        # Tiny bright anime specular catchlight
        res_c = bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=eye_r * 0.26)
        c_set = set(res_c["verts"])
        for v in res_c["verts"]:
            v.co.x = v.co.x * 0.45 + side * (ex + eye_r * 0.44)
            v.co.y += ey + eye_r * 0.26
            v.co.z += ez + eye_r * 0.28
        for f in bm.faces:
            if all(v in c_set for v in f.verts):
                f.material_index = 2

    if add_barbels and mat_extra_idx >= 0:
        # 2 pairs of graceful curved koi sensory barbels (whiskers) at mouth corners!
        for side in (-1.0, 1.0):
            for pair_i, (blen, rad0) in enumerate([(0.068, 0.0042), (0.042, 0.0030)]):
                segs = 7
                rings = []
                for si in range(segs):
                    t = si / (segs - 1.0)
                    cx = side * (0.022 + t * 0.036 + pair_i * 0.006)
                    cy = ey + 0.035 - t * blen * 0.65
                    cz = -0.016 - (t ** 1.3) * blen * (0.75 if pair_i == 0 else 0.5)
                    rr = rad0 * (1.0 - 0.82 * t)
                    ring = []
                    for k in range(6):
                        a = (k / 6.0) * math.tau
                        ring.append(bm.verts.new((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.5, cz + math.sin(a) * rr)))
                    rings.append(ring)
                for si in range(segs - 1):
                    for k in range(6):
                        kn = (k + 1) % 6
                        f = bm.faces.new((rings[si][k], rings[si][kn], rings[si + 1][kn], rings[si + 1][k]))
                        f.material_index = mat_extra_idx

    if add_spines and mat_extra_idx >= 0:
        # 34 cute 3D conical porcupine-puffer spines radiating from the round body!
        golden_ang = math.pi * (3.0 - math.sqrt(5.0))
        for si in range(34):
            u = (si + 0.5) / 34.0
            phi = math.acos(1.0 - 1.55 * u)  # Cover body while sparing snout tip & tail
            theta = si * golden_ang
            nx = math.sin(phi) * math.cos(theta)
            nz = math.sin(phi) * math.sin(theta)
            ny = math.cos(phi) * 0.72 - 0.02
            if ny > 0.095 and abs(nx) < 0.06:
                continue
            nvec = Vector((nx * 0.96, ny, nz * 0.92)).normalized()
            base_p = Vector((nvec.x * puffer_rad * 0.94, nvec.y * (puffer_rad * 1.12), nvec.z * puffer_rad * 0.90))
            tip_p = base_p + nvec * 0.030
            # Build 5-sided cone spine
            up_ref = Vector((0, 0, 1)) if abs(nvec.z) < 0.9 else Vector((1, 0, 0))
            t1 = nvec.cross(up_ref).normalized() * 0.0075
            t2 = nvec.cross(t1).normalized() * 0.0075
            ring = [bm.verts.new(base_p + t1 * math.cos(k * math.tau / 5) + t2 * math.sin(k * math.tau / 5)) for k in range(5)]
            tv = bm.verts.new(tip_p)
            for k in range(5):
                f = bm.faces.new((ring[k], ring[(k + 1) % 5], tv))
                f.material_index = mat_extra_idx

    if add_beak and mat_extra_idx >= 0:
        # Sculpted upper & lower coral-crunching parrotfish beak plates at snout!
        for z_off, z_sc in [(0.007, 1.0), (-0.009, 0.82)]:
            res_bk = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.018)
            bk_set = set(res_bk["verts"])
            for v in res_bk["verts"]:
                v.co.x *= 0.85
                v.co.y = v.co.y * 1.25 + ey + 0.048
                v.co.z = v.co.z * 0.65 * z_sc + z_off
            for f in bm.faces:
                if all(v in bk_set for v in f.verts):
                    f.material_index = mat_extra_idx

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    shade_smooth_obj(obj)
    return obj


def export_species_fish(species_id: str, stations, dorsal_spec, anal_spec, caudal_spec, pect_spec, eye_spec, subdiv=1, fantail_double=False, extra_kwargs=None):
    clear_scene()
    mesh = bpy.data.meshes.new(f"FishMesh_{species_id}")
    body_obj = bpy.data.objects.new("FishBody", mesh)
    bpy.context.collection.objects.link(body_obj)

    bm = bmesh.new()
    build_lofted_body(bm, stations, radial_segs=26)

    # Dorsal fin(s)
    for d_roots, d_tips, d_ruff in dorsal_spec:
        add_sculpted_fin_sheet(bm, d_roots, d_tips, thickness=0.0045, ruffle_amp=d_ruff, ruffle_freq=5.0)

    # Anal / Ventral fin(s)
    for a_roots, a_tips, a_ruff in anal_spec:
        add_sculpted_fin_sheet(bm, a_roots, a_tips, thickness=0.0040, ruffle_amp=a_ruff, ruffle_freq=4.5)

    # Caudal tail fin (single sculpted sheet OR double split Ryukin fantail!)
    c_roots, c_tips, c_ruff = caudal_spec
    if fantail_double:
        for side in (-1.0, 1.0):
            sr = [Vector((p.x + side * 0.004, p.y, p.z)) for p in c_roots]
            st = [Vector((p.x + side * (0.048 if abs(p.z) < 0.09 else 0.032), p.y, p.z)) for p in c_tips]
            add_sculpted_fin_sheet(bm, sr, st, thickness=0.0035, ruffle_amp=0.008, ruffle_freq=3.5)
    else:
        add_sculpted_fin_sheet(bm, c_roots, c_tips, thickness=0.0042, ruffle_amp=c_ruff, ruffle_freq=6.0)

    # Paired Pectoral Fins
    add_paired_pectoral_fins(bm, *pect_spec)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    if subdiv > 0:
        mod = body_obj.modifiers.new("Subsurf", "SUBSURF")
        mod.levels = subdiv
        mod.render_levels = subdiv
        bpy.context.view_layer.objects.active = body_obj
        bpy.ops.object.modifier_apply(modifier=mod.name)

    shade_smooth_obj(body_obj)

    # Compute exact bounding range for planar side UV mapping so texture bands align 1:1!
    ys = [v.co.y for v in body_obj.data.vertices]
    zs = [v.co.z for v in body_obj.data.vertices]
    apply_planar_side_uv(body_obj, max(ys), min(ys), min(zs), max(zs))

    tmat = make_tex_mat(f"Mat_{species_id}", TEX_DIR / f"fish_{species_id}.png", rough=0.22, metal=0.10)
    body_obj.data.materials.append(tmat)

    kw = extra_kwargs or {}
    eyes_obj = create_fish_eyes_and_extras(species_id, *eye_spec, **kw)

    bpy.ops.object.select_all(action="DESELECT")
    body_obj.select_set(True)
    eyes_obj.select_set(True)
    out_path = OUT_DIR / f"fish_{species_id}.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
    )
    print(f"Exported sculpted fish: {out_path.name} ({out_path.stat().st_size // 1024} KB)")


def build_all_ten_fish():
    # 1. CLOWNFISH: Plump reef body, dual rounded dorsal crests, rounded paddle tail!
    export_species_fish(
        "clownfish",
        stations=[
            (0.165, 0.020, 0.024, -0.004, 0.90),
            (0.130, 0.038, 0.052,  0.002, 0.92),
            (0.065, 0.048, 0.072,  0.005, 0.95),
            (-0.015, 0.044, 0.068, 0.004, 0.95),
            (-0.090, 0.028, 0.046, 0.001, 0.95),
            (-0.145, 0.012, 0.026, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, 0.09, 0.058)), Vector((0, 0.04, 0.070)), Vector((0, -0.01, 0.064))],
             [Vector((0, 0.07, 0.102)), Vector((0, 0.02, 0.116)), Vector((0, -0.02, 0.084))], 0.004),
            ([Vector((0, -0.02, 0.064)), Vector((0, -0.07, 0.054)), Vector((0, -0.12, 0.034))],
             [Vector((0, -0.03, 0.098)), Vector((0, -0.09, 0.106)), Vector((0, -0.14, 0.058))], 0.005),
        ],
        anal_spec=[
            ([Vector((0, -0.02, -0.060)), Vector((0, -0.07, -0.048)), Vector((0, -0.12, -0.028))],
             [Vector((0, -0.04, -0.096)), Vector((0, -0.09, -0.098)), Vector((0, -0.14, -0.054))], 0.004),
        ],
        caudal_spec=(
            [Vector((0, -0.140, 0.024)), Vector((0, -0.146, 0.010)), Vector((0, -0.148, 0.0)), Vector((0, -0.146, -0.010)), Vector((0, -0.140, -0.024))],
            [Vector((0, -0.225, 0.064)), Vector((0, -0.246, 0.036)), Vector((0, -0.252, 0.0)), Vector((0, -0.246, -0.036)), Vector((0, -0.225, -0.064))],
            0.006
        ),
        pect_spec=(0.088, -0.014, 0.044, 0.064, 0.045, -0.012, 0.003),
        eye_spec=((0.034, 0.122, 0.018), 0.015, (0.98, 0.62, 0.12, 1.0)),
    )

    # 2. ROYAL BLUE TANG: Laterally compressed tall oval surgeonfish disc + crisp wedge tail!
    export_species_fish(
        "blue_tang",
        stations=[
            (0.180, 0.014, 0.024, -0.004, 0.88),
            (0.135, 0.026, 0.068,  0.006, 0.88),
            (0.055, 0.032, 0.096,  0.008, 0.90),
            (-0.035, 0.028, 0.088, 0.006, 0.90),
            (-0.115, 0.018, 0.048, 0.002, 0.94),
            (-0.160, 0.009, 0.022, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, 0.11, 0.072)), Vector((0, 0.03, 0.094)), Vector((0, -0.06, 0.082)), Vector((0, -0.14, 0.034))],
             [Vector((0, 0.08, 0.118)), Vector((0, 0.00, 0.134)), Vector((0, -0.09, 0.122)), Vector((0, -0.16, 0.062))], 0.003),
        ],
        anal_spec=[
            ([Vector((0, 0.04, -0.082)), Vector((0, -0.05, -0.076)), Vector((0, -0.14, -0.030))],
             [Vector((0, 0.01, -0.118)), Vector((0, -0.08, -0.116)), Vector((0, -0.16, -0.058))], 0.003),
        ],
        caudal_spec=(
            [Vector((0, -0.156, 0.020)), Vector((0, -0.162, 0.0)), Vector((0, -0.156, -0.020))],
            [Vector((0, -0.256, 0.078)), Vector((0, -0.236, 0.0)), Vector((0, -0.256, -0.078))],
            0.004
        ),
        pect_spec=(0.095, -0.018, 0.028, 0.058, 0.048, 0.005, 0.002),
        eye_spec=((0.024, 0.132, 0.028), 0.014, (0.95, 0.85, 0.25, 1.0)),
    )

    # 3. GOLDEN KOI: Regal elongated 0.50m carp silhouette, broad horizontal fan pectorals, sensory barbels, forked tail!
    export_species_fish(
        "golden_koi",
        stations=[
            (0.235, 0.026, 0.022, -0.008, 0.95),
            (0.180, 0.048, 0.048,  0.002, 0.94),
            (0.095, 0.062, 0.068,  0.010, 0.92),
            (-0.010, 0.054, 0.062, 0.008, 0.94),
            (-0.115, 0.034, 0.042, 0.003, 0.96),
            (-0.195, 0.015, 0.024, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, 0.08, 0.066)), Vector((0, 0.01, 0.064)), Vector((0, -0.07, 0.052)), Vector((0, -0.13, 0.036))],
             [Vector((0, 0.04, 0.132)), Vector((0, -0.03, 0.118)), Vector((0, -0.10, 0.096)), Vector((0, -0.16, 0.066))], 0.006),
        ],
        anal_spec=[
            ([Vector((0, -0.08, -0.044)), Vector((0, -0.14, -0.028))],
             [Vector((0, -0.11, -0.092)), Vector((0, -0.17, -0.062))], 0.004),
        ],
        caudal_spec=(
            [Vector((0, -0.190, 0.022)), Vector((0, -0.196, 0.008)), Vector((0, -0.198, 0.0)), Vector((0, -0.196, -0.008)), Vector((0, -0.190, -0.022))],
            [Vector((0, -0.315, 0.096)), Vector((0, -0.285, 0.042)), Vector((0, -0.248, 0.0)), Vector((0, -0.285, -0.042)), Vector((0, -0.315, -0.096))],
            0.010
        ),
        pect_spec=(0.125, -0.032, 0.052, 0.092, 0.065, -0.022, 0.005),
        eye_spec=((0.042, 0.184, 0.016), 0.014, (0.95, 0.72, 0.18, 1.0)),
        extra_kwargs={"add_barbels": True, "barbel_col": (1.0, 0.65, 0.22, 1.0)},
    )

    # 4. NEON TETRA: Sleek jewel torpedo characin with forked tail & delicate adipose fin!
    export_species_fish(
        "neon_tetra",
        stations=[
            (0.155, 0.014, 0.016, -0.002, 0.95),
            (0.115, 0.025, 0.036,  0.002, 0.95),
            (0.045, 0.030, 0.048,  0.003, 0.95),
            (-0.040, 0.024, 0.040, 0.002, 0.96),
            (-0.115, 0.012, 0.020, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, 0.04, 0.046)), Vector((0, -0.01, 0.042))],
             [Vector((0, 0.01, 0.096)), Vector((0, -0.04, 0.074))], 0.002),
            ([Vector((0, -0.08, 0.028)), Vector((0, -0.098, 0.023))],
             [Vector((0, -0.088, 0.042)), Vector((0, -0.106, 0.036))], 0.0),
        ],
        anal_spec=[
            ([Vector((0, -0.01, -0.040)), Vector((0, -0.08, -0.024))],
             [Vector((0, -0.03, -0.078)), Vector((0, -0.10, -0.046))], 0.002),
        ],
        caudal_spec=(
            [Vector((0, -0.112, 0.018)), Vector((0, -0.116, 0.0)), Vector((0, -0.112, -0.018))],
            [Vector((0, -0.195, 0.064)), Vector((0, -0.156, 0.0)), Vector((0, -0.195, -0.064))],
            0.003
        ),
        pect_spec=(0.078, -0.014, 0.026, 0.044, 0.035, -0.010, 0.001),
        eye_spec=((0.022, 0.118, 0.010), 0.013, (0.15, 0.96, 1.0, 1.0)),
    )

    # 5. STRIPED ANGELFISH: Tall dramatic diamond-disc body + towering swept sickle dorsal & anal streamers!
    export_species_fish(
        "angelfish",
        stations=[
            (0.145, 0.012, 0.020,  0.000, 0.88),
            (0.095, 0.022, 0.068,  0.004, 0.86),
            (0.020, 0.026, 0.125,  0.006, 0.85),
            (-0.055, 0.022, 0.095, 0.003, 0.88),
            (-0.115, 0.011, 0.026, 0.000, 0.96),
        ],
        dorsal_spec=[
            ([Vector((0, 0.045, 0.108)), Vector((0, 0.00, 0.122)), Vector((0, -0.055, 0.092))],
             [Vector((0, -0.04, 0.235)), Vector((0, -0.12, 0.275)), Vector((0, -0.165, 0.165))], 0.005),
        ],
        anal_spec=[
            ([Vector((0, 0.025, -0.105)), Vector((0, -0.02, -0.116)), Vector((0, -0.07, -0.078))],
             [Vector((0, -0.05, -0.220)), Vector((0, -0.13, -0.262)), Vector((0, -0.165, -0.148))], 0.005),
            # Long trailing ventral feeler whiskers!
            ([Vector((0, 0.075, -0.068)), Vector((0, 0.060, -0.078))],
             [Vector((0, -0.06, -0.205)), Vector((0, -0.08, -0.215))], 0.004),
        ],
        caudal_spec=(
            [Vector((0, -0.112, 0.022)), Vector((0, -0.116, 0.0)), Vector((0, -0.112, -0.022))],
            [Vector((0, -0.215, 0.078)), Vector((0, -0.188, 0.0)), Vector((0, -0.215, -0.078))],
            0.005
        ),
        pect_spec=(0.068, -0.012, 0.024, 0.054, 0.042, -0.006, 0.002),
        eye_spec=((0.020, 0.102, 0.020), 0.014, (0.96, 0.24, 0.18, 1.0)),
    )

    # 6. SUNNY PUFFERFISH: Plump round inflated porcupine puffer with 34 3D conical spines & big cute eyes!
    export_species_fish(
        "pufferfish",
        stations=[
            (0.145, 0.036, 0.034, -0.004, 0.98),
            (0.105, 0.084, 0.080,  0.000, 0.98),
            (0.025, 0.112, 0.106,  0.002, 1.00),
            (-0.055, 0.092, 0.088, 0.002, 0.98),
            (-0.115, 0.038, 0.036, 0.000, 0.98),
            (-0.150, 0.014, 0.018, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, -0.075, 0.068)), Vector((0, -0.110, 0.038))],
             [Vector((0, -0.095, 0.108)), Vector((0, -0.135, 0.068))], 0.002),
        ],
        anal_spec=[
            ([Vector((0, -0.075, -0.064)), Vector((0, -0.110, -0.036))],
             [Vector((0, -0.095, -0.102)), Vector((0, -0.135, -0.064))], 0.002),
        ],
        caudal_spec=(
            [Vector((0, -0.146, 0.016)), Vector((0, -0.150, 0.0)), Vector((0, -0.146, -0.016))],
            [Vector((0, -0.215, 0.048)), Vector((0, -0.224, 0.0)), Vector((0, -0.215, -0.048))],
            0.004
        ),
        pect_spec=(0.058, -0.005, 0.098, 0.052, 0.032, 0.008, 0.003),
        eye_spec=((0.066, 0.106, 0.034), 0.020, (0.22, 0.88, 0.92, 1.0)),
        extra_kwargs={"add_spines": True, "puffer_rad": 0.108},
    )

    # 7. CRIMSON HALFMOON BETTA: Sleek body + extravagant ruffled 180-deg Halfmoon veil caudal, sail dorsal & curtain anal fin!
    export_species_fish(
        "crimson_betta",
        stations=[
            (0.155, 0.015, 0.016,  0.004, 0.92),
            (0.115, 0.026, 0.034,  0.002, 0.92),
            (0.045, 0.030, 0.044,  0.000, 0.92),
            (-0.035, 0.024, 0.038, 0.000, 0.94),
            (-0.105, 0.012, 0.024, 0.000, 0.96),
        ],
        dorsal_spec=[
            ([Vector((0, 0.03, 0.042)), Vector((0, -0.02, 0.040)), Vector((0, -0.07, 0.032)), Vector((0, -0.10, 0.024))],
             [Vector((0, 0.01, 0.135)), Vector((0, -0.06, 0.168)), Vector((0, -0.13, 0.162)), Vector((0, -0.17, 0.125))], 0.016),
        ],
        anal_spec=[
            ([Vector((0, 0.05, -0.038)), Vector((0, -0.01, -0.038)), Vector((0, -0.06, -0.030)), Vector((0, -0.10, -0.022))],
             [Vector((0, 0.02, -0.125)), Vector((0, -0.05, -0.152)), Vector((0, -0.12, -0.148)), Vector((0, -0.17, -0.118))], 0.015),
        ],
        caudal_spec=(
            [Vector((0, -0.100, 0.022)), Vector((0, -0.104, 0.011)), Vector((0, -0.106, 0.0)), Vector((0, -0.104, -0.011)), Vector((0, -0.100, -0.022))],
            [Vector((0, -0.175, 0.155)), Vector((0, -0.255, 0.105)), Vector((0, -0.285, 0.0)), Vector((0, -0.255, -0.105)), Vector((0, -0.175, -0.155))],
            0.020
        ),
        pect_spec=(0.082, -0.012, 0.026, 0.068, 0.048, -0.025, 0.010),
        eye_spec=((0.022, 0.122, 0.012), 0.013, (0.98, 0.25, 0.55, 1.0)),
    )

    # 8. EMERALD PARROTFISH: Robust reef wrasse body, sculpted turquoise coral-beak, long ribbon dorsal & lunate crescent tail!
    export_species_fish(
        "parrotfish",
        stations=[
            (0.185, 0.022, 0.030, -0.002, 0.92),
            (0.135, 0.040, 0.062,  0.004, 0.92),
            (0.050, 0.046, 0.076,  0.006, 0.94),
            (-0.045, 0.040, 0.068, 0.004, 0.94),
            (-0.125, 0.024, 0.042, 0.000, 0.96),
            (-0.165, 0.012, 0.026, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, 0.10, 0.064)), Vector((0, 0.02, 0.075)), Vector((0, -0.06, 0.068)), Vector((0, -0.13, 0.042))],
             [Vector((0, 0.08, 0.104)), Vector((0, 0.00, 0.112)), Vector((0, -0.08, 0.106)), Vector((0, -0.16, 0.074))], 0.003),
        ],
        anal_spec=[
            ([Vector((0, -0.02, -0.064)), Vector((0, -0.08, -0.052)), Vector((0, -0.14, -0.032))],
             [Vector((0, -0.04, -0.100)), Vector((0, -0.10, -0.092)), Vector((0, -0.16, -0.062))], 0.003),
        ],
        caudal_spec=(
            [Vector((0, -0.160, 0.024)), Vector((0, -0.165, 0.008)), Vector((0, -0.166, 0.0)), Vector((0, -0.165, -0.008)), Vector((0, -0.160, -0.024))],
            [Vector((0, -0.285, 0.092)), Vector((0, -0.232, 0.036)), Vector((0, -0.216, 0.0)), Vector((0, -0.232, -0.036)), Vector((0, -0.285, -0.092))],
            0.004
        ),
        pect_spec=(0.096, -0.014, 0.042, 0.068, 0.052, -0.008, 0.003),
        eye_spec=((0.034, 0.142, 0.024), 0.014, (1.0, 0.55, 0.25, 1.0)),
        extra_kwargs={"add_beak": True, "beak_col": (0.45, 0.98, 0.88, 1.0)},
    )

    # 9. SUNBURST FANTAIL GOLDFISH: Rotund Ryukin arched body + double-split 4-lobed gossamer fantail!
    export_species_fish(
        "goldfish",
        stations=[
            (0.145, 0.022, 0.024, -0.004, 0.95),
            (0.100, 0.048, 0.064,  0.004, 0.96),
            (0.030, 0.064, 0.086, -0.004, 0.98),
            (-0.045, 0.050, 0.070, -0.002, 0.96),
            (-0.105, 0.020, 0.028, 0.002, 0.98),
        ],
        dorsal_spec=[
            ([Vector((0, 0.05, 0.080)), Vector((0, 0.00, 0.082)), Vector((0, -0.06, 0.058))],
             [Vector((0, 0.02, 0.155)), Vector((0, -0.05, 0.152)), Vector((0, -0.11, 0.112))], 0.008),
        ],
        anal_spec=[
            ([Vector((0, -0.03, -0.068)), Vector((0, -0.08, -0.042))],
             [Vector((0, -0.06, -0.118)), Vector((0, -0.12, -0.086))], 0.006),
        ],
        caudal_spec=(
            [Vector((0, -0.102, 0.022)), Vector((0, -0.106, 0.0)), Vector((0, -0.102, -0.022))],
            [Vector((0, -0.235, 0.108)), Vector((0, -0.195, 0.0)), Vector((0, -0.245, -0.118))],
            0.010
        ),
        pect_spec=(0.076, -0.024, 0.054, 0.066, 0.048, -0.022, 0.006),
        eye_spec=((0.038, 0.108, 0.016), 0.016, (1.0, 0.72, 0.15, 1.0)),
        fantail_double=True,
    )

    # 10. PHANTOM VIOLET GOTHIC KOI: Long 0.54m butterfly ghost-koi with glowing violet eyes, silver barbels & sweeping veil fins!
    export_species_fish(
        "phantom_koi",
        stations=[
            (0.240, 0.024, 0.022, -0.006, 0.95),
            (0.185, 0.046, 0.046,  0.002, 0.94),
            (0.095, 0.058, 0.066,  0.008, 0.92),
            (-0.015, 0.050, 0.060, 0.006, 0.94),
            (-0.120, 0.030, 0.040, 0.002, 0.96),
            (-0.200, 0.014, 0.022, 0.000, 1.00),
        ],
        dorsal_spec=[
            ([Vector((0, 0.09, 0.064)), Vector((0, 0.01, 0.062)), Vector((0, -0.08, 0.050)), Vector((0, -0.15, 0.032))],
             [Vector((0, 0.03, 0.158)), Vector((0, -0.06, 0.164)), Vector((0, -0.14, 0.136)), Vector((0, -0.21, 0.092))], 0.014),
        ],
        anal_spec=[
            ([Vector((0, -0.06, -0.046)), Vector((0, -0.14, -0.028))],
             [Vector((0, -0.11, -0.118)), Vector((0, -0.19, -0.086))], 0.010),
        ],
        caudal_spec=(
            [Vector((0, -0.196, 0.020)), Vector((0, -0.200, 0.008)), Vector((0, -0.202, 0.0)), Vector((0, -0.200, -0.008)), Vector((0, -0.196, -0.020))],
            [Vector((0, -0.355, 0.128)), Vector((0, -0.320, 0.055)), Vector((0, -0.258, 0.0)), Vector((0, -0.320, -0.055)), Vector((0, -0.355, -0.128))],
            0.018
        ),
        pect_spec=(0.125, -0.030, 0.048, 0.115, 0.085, -0.028, 0.012),
        eye_spec=((0.040, 0.188, 0.016), 0.014, (0.86, 0.36, 1.0, 1.0)),
        extra_kwargs={"add_barbels": True, "barbel_col": (0.86, 0.72, 1.0, 1.0)},
    )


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
