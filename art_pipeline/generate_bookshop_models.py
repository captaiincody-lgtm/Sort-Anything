"""Blender 4.0 sculptor for Door 6: The Moon & Moth Cozy Fantasy Bookshop!
Exports clean, smooth-shaded GLBs into assets/models/bookshop/:
  - book_grimoire.glb  : thick leather fantasy grimoire w/ raised spine bands, brass corner clasps & parchment page block
  - book_scroll.glb    : rolled ancient parchment scroll w/ carved wooden rods, ribbon tie & crimson wax seal
  - book_folio.glb     : tall gilded fairy-tale hardcover w/ silk ribbon bookmark
  - book_pocket.glb    : cozy vintage pocket verse book
  - book_flying.glb    : open arched-wing enchanted flying spellbook!
  - book_cart.glb      : 2-tier mahogany & brass rolling library trolley w/ spoked caster wheels
  - bookshop_owl.glb   : cute sculpted barn owl w/ round brass spectacles & emerald scarf (Barnaby Quill + owlets!)
"""
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "assets" / "models" / "bookshop"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat_pbr(name, col, rough=0.5, metal=0.0, emit=None, emit_s=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None and emit_s > 0.0 and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = (*emit[:3], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_s
    return m


def smooth(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


def export_sel(objs, filename: str):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    out = OUT_DIR / filename
    bpy.ops.export_scene.gltf(
        filepath=str(out),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
    )
    print(f"Exported {filename} ({out.stat().st_size // 1024} KB)")


def add_box(name, size, loc, mat, rot=(0, 0, 0), bevel=0.004):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0.0:
        bv = o.modifiers.new("Bevel", "BEVEL")
        bv.width = bevel
        bv.segments = 2
        bpy.ops.object.modifier_apply(modifier=bv.name)
    o.data.materials.append(mat)
    smooth(o)
    return o


def build_books():
    # Cover material is pure white so MultiMeshInstance3D per-instance COLOR tints each of the 12 genres vividly!
    # 1. GRIMOIRE (thick upright book: X=thickness 0.056, Y=depth 0.21, Z=height 0.28, origin at bottom center!)
    clear_scene()
    m_cov = mat_pbr("BookCover", (1.0, 1.0, 1.0, 1.0), rough=0.58)
    m_page = mat_pbr("Parchment", (0.94, 0.89, 0.76, 1.0), rough=0.88)
    m_brass = mat_pbr("BrassTrim", (0.94, 0.78, 0.36, 1.0), rough=0.26, metal=0.82)
    objs = [
        # Spine (-Y is spine facing outward toward shelf front? Let's put spine at +Y_blender -> -Z_godot,
        # wait: in Blender +Y -> -Z_godot, -Y -> +Z_godot. When sitting on a shelf facing +Z_godot, spine at -Y_blender faces +Z_godot!)
        add_box("CoverL", (0.008, 0.215, 0.285), (-0.025, 0.0, 0.1425), m_cov, bevel=0.002),
        add_box("CoverR", (0.008, 0.215, 0.285), ( 0.025, 0.0, 0.1425), m_cov, bevel=0.002),
        add_box("Spine",  (0.058, 0.012, 0.286), (0.0, -0.104, 0.143), m_cov, bevel=0.003),
        add_box("Pages",  (0.044, 0.198, 0.268), (0.0,  0.004, 0.142), m_page, bevel=0.001),
    ]
    # Raised golden spine bands + corner clasps
    for bz in (0.055, 0.115, 0.175, 0.235):
        objs.append(add_box(f"Band_{bz}", (0.062, 0.010, 0.011), (0.0, -0.107, bz), m_brass, bevel=0.002))
    objs.append(add_box("Clasp", (0.056, 0.016, 0.026), (0.0, 0.106, 0.142), m_brass, bevel=0.002))
    export_sel(objs, "book_grimoire.glb")

    # 2. ANCIENT SCROLL (rolled parchment cylinder with turned wooden rods & wax seal)
    clear_scene()
    m_cov = mat_pbr("ScrollTint", (1.0, 1.0, 1.0, 1.0), rough=0.72)
    m_wood = mat_pbr("ScrollWood", (0.42, 0.24, 0.14, 1.0), rough=0.45)
    m_seal = mat_pbr("WaxSeal", (0.86, 0.16, 0.24, 1.0), rough=0.30)
    objs = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.026, depth=0.24, location=(0, 0, 0.026), rotation=(math.pi * 0.5, 0, 0))
    sc = bpy.context.active_object; sc.data.materials.append(m_cov); smooth(sc); objs.append(sc)
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.010, depth=0.285, location=(0, 0, 0.026), rotation=(math.pi * 0.5, 0, 0))
    rod = bpy.context.active_object; rod.data.materials.append(m_wood); smooth(rod); objs.append(rod)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.027, minor_radius=0.0045, location=(0, 0, 0.026), rotation=(math.pi * 0.5, 0, 0))
    rib = bpy.context.active_object; rib.data.materials.append(m_seal); smooth(rib); objs.append(rib)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.014, location=(0, 0, 0.052))
    sl = bpy.context.active_object; sl.scale = (1.0, 1.0, 0.45); bpy.ops.object.transform_apply(scale=True); sl.data.materials.append(m_seal); smooth(sl); objs.append(sl)
    export_sel(objs, "book_scroll.glb")

    # 3. GILDED FAIRY-TALE FOLIO (tall elegant hardcover w/ gold spine frame & bookmark ribbon)
    clear_scene()
    m_cov = mat_pbr("FolioCover", (1.0, 1.0, 1.0, 1.0), rough=0.44)
    m_page = mat_pbr("CreamPages", (0.98, 0.95, 0.86, 1.0), rough=0.84)
    m_gold = mat_pbr("FolioGold", (0.98, 0.84, 0.38, 1.0), rough=0.22, metal=0.86)
    objs = [
        add_box("CoverL", (0.006, 0.225, 0.325), (-0.018, 0.0, 0.1625), m_cov, bevel=0.002),
        add_box("CoverR", (0.006, 0.225, 0.325), ( 0.018, 0.0, 0.1625), m_cov, bevel=0.002),
        add_box("Spine",  (0.042, 0.010, 0.326), (0.0, -0.109, 0.163), m_cov, bevel=0.002),
        add_box("Pages",  (0.031, 0.210, 0.308), (0.0,  0.003, 0.162), m_page, bevel=0.001),
        add_box("GoldCrest", (0.044, 0.008, 0.055), (0.0, -0.112, 0.22), m_gold, bevel=0.002),
        add_box("Ribbon", (0.012, 0.003, 0.065), (0.0, 0.06, 0.018), m_gold, bevel=0.001),
    ]
    export_sel(objs, "book_folio.glb")

    # 4. POCKET VERSE BOOK (compact cozy poetry / lore book)
    clear_scene()
    m_cov = mat_pbr("PocketCover", (1.0, 1.0, 1.0, 1.0), rough=0.62)
    m_page = mat_pbr("PocketPages", (0.95, 0.92, 0.82, 1.0), rough=0.90)
    m_silv = mat_pbr("SilverTrim", (0.86, 0.88, 0.94, 1.0), rough=0.25, metal=0.80)
    objs = [
        add_box("CoverL", (0.005, 0.155, 0.215), (-0.014, 0.0, 0.1075), m_cov, bevel=0.002),
        add_box("CoverR", (0.005, 0.155, 0.215), ( 0.014, 0.0, 0.1075), m_cov, bevel=0.002),
        add_box("Spine",  (0.034, 0.008, 0.216), (0.0, -0.075, 0.108), m_cov, bevel=0.002),
        add_box("Pages",  (0.024, 0.144, 0.202), (0.0,  0.003, 0.107), m_page, bevel=0.001),
        add_box("MoonBand", (0.036, 0.007, 0.012), (0.0, -0.077, 0.152), m_silv, bevel=0.001),
    ]
    export_sel(objs, "book_pocket.glb")

    # 5. ENCHANTED FLYING SPELLBOOK (open arched-wing grimoire with glowing rune pages!)
    clear_scene()
    m_cov = mat_pbr("FlyCover", (1.0, 1.0, 1.0, 1.0), rough=0.42)
    m_glow = mat_pbr("RunePages", (1.0, 0.96, 0.82, 1.0), rough=0.40, emit=(1.0, 0.86, 0.45), emit_s=1.4)
    m_gold = mat_pbr("FlyGold", (0.98, 0.82, 0.36, 1.0), rough=0.22, metal=0.85)
    objs = [
        add_box("Spine", (0.034, 0.25, 0.018), (0.0, 0.0, 0.0), m_gold, bevel=0.003),
        add_box("WingL", (0.18, 0.24, 0.012), (-0.10, 0.0, 0.042), m_cov, rot=(0, -0.42, 0), bevel=0.002),
        add_box("WingR", (0.18, 0.24, 0.012), ( 0.10, 0.0, 0.042), m_cov, rot=(0,  0.42, 0), bevel=0.002),
        add_box("PageL", (0.165, 0.22, 0.018), (-0.095, 0.0, 0.056), m_glow, rot=(0, -0.36, 0), bevel=0.002),
        add_box("PageR", (0.165, 0.22, 0.018), ( 0.095, 0.0, 0.056), m_glow, rot=(0,  0.36, 0), bevel=0.002),
    ]
    export_sel(objs, "book_flying.glb")


def build_cart_and_owl():
    # 6. ROLLING MAHOGANY & BRASS BOOK CART (book_cart.glb — 0.96m long x 0.56m wide x 0.92m tall)
    clear_scene()
    m_wood = mat_pbr("Mahogany", (0.34, 0.16, 0.10, 1.0), rough=0.42)
    m_brass = mat_pbr("CartBrass", (0.92, 0.76, 0.38, 1.0), rough=0.24, metal=0.84)
    m_wheel = mat_pbr("WheelDark", (0.14, 0.12, 0.14, 1.0), rough=0.65)
    objs = [
        # Bottom & upper mahogany shelves
        add_box("BottomDeck", (0.54, 0.92, 0.04), (0.0, 0.0, 0.22), m_wood, bevel=0.006),
        add_box("TopDeck",    (0.54, 0.92, 0.04), (0.0, 0.0, 0.68), m_wood, bevel=0.006),
        # Side wooden bookends on top & bottom shelves
        add_box("EndN", (0.52, 0.04, 0.52), (0.0, -0.45, 0.46), m_wood, bevel=0.005),
        add_box("EndS", (0.52, 0.04, 0.52), (0.0,  0.45, 0.46), m_wood, bevel=0.005),
    ]
    # 4 corner brass posts + curved push handle
    for sx in (-0.25, 0.25):
        for sy in (-0.44, 0.44):
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.016, depth=0.86, location=(sx, sy, 0.50))
            p = bpy.context.active_object; p.data.materials.append(m_brass); smooth(p); objs.append(p)
            # Caster wheel
            bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.065, depth=0.032, location=(sx, sy, 0.065), rotation=(0, math.pi * 0.5, 0))
            w = bpy.context.active_object; w.data.materials.append(m_wheel); smooth(w); objs.append(w)
    # Push handlebar at +Y end
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.018, depth=0.52, location=(0.0, 0.46, 0.92), rotation=(0, math.pi * 0.5, 0))
    hb = bpy.context.active_object; hb.data.materials.append(m_brass); smooth(hb); objs.append(hb)
    export_sel(objs, "book_cart.glb")

    # 7. SCULPTED BARN OWL SHOPKEEPER / OWLET HELPER (bookshop_owl.glb — cute plump owl w/ glasses & emerald scarf!)
    clear_scene()
    m_cream = mat_pbr("OwlCream", (0.96, 0.91, 0.82, 1.0), rough=0.72)
    m_tawny = mat_pbr("OwlTawny", (0.64, 0.42, 0.26, 1.0), rough=0.68)
    m_scarf = mat_pbr("OwlScarf", (0.14, 0.52, 0.36, 1.0), rough=0.75)
    m_gold = mat_pbr("OwlBrass", (0.96, 0.80, 0.36, 1.0), rough=0.22, metal=0.84)
    m_eye = mat_pbr("OwlEye", (0.04, 0.03, 0.06, 1.0), rough=0.06)
    objs = []
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.18, location=(0, 0, 0.19))
    bd = bpy.context.active_object; bd.scale = (0.92, 0.86, 1.15); bpy.ops.object.transform_apply(scale=True); bd.data.materials.append(m_cream); smooth(bd); objs.append(bd)
    for sx in (-1.0, 1.0):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.14, location=(sx * 0.135, -0.02, 0.19))
        wg = bpy.context.active_object; wg.scale = (0.45, 0.95, 1.18); bpy.ops.object.transform_apply(scale=True); wg.data.materials.append(m_tawny); smooth(wg); objs.append(wg)
    # Scarf ring
    bpy.ops.mesh.primitive_torus_add(major_radius=0.125, minor_radius=0.036, location=(0, 0, 0.35))
    sc = bpy.context.active_object; sc.data.materials.append(m_scarf); smooth(sc); objs.append(sc)
    # Head
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.145, location=(0, 0.01, 0.48))
    hd = bpy.context.active_object; hd.scale = (1.05, 0.94, 0.96); bpy.ops.object.transform_apply(scale=True); hd.data.materials.append(m_tawny); smooth(hd); objs.append(hd)
    # Cream facial disc facing +Y_blender -> -Z_godot? Wait: let's face +Y_blender (-Z_godot) or -Y_blender (+Z_godot) -> +Y_blender (-Z_godot) so rotation_y = 0 looks -Z, or +Z?
    # Standard Godot props face +Z when placed on North wall; let's face -Y_blender -> +Z_godot!
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.115, location=(0, -0.06, 0.47))
    fd = bpy.context.active_object; fd.scale = (1.06, 0.55, 0.88); bpy.ops.object.transform_apply(scale=True); fd.data.materials.append(m_cream); smooth(fd); objs.append(fd)
    # Eyes & brass spectacles facing -Y_blender (+Z_godot)
    for sx in (-0.052, 0.052):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.026, location=(sx, -0.115, 0.49))
        ey = bpy.context.active_object; ey.data.materials.append(m_eye); smooth(ey); objs.append(ey)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.036, minor_radius=0.005, location=(sx, -0.128, 0.49), rotation=(math.pi * 0.5, 0, 0))
        gl = bpy.context.active_object; gl.data.materials.append(m_gold); smooth(gl); objs.append(gl)
    # Beak
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.024, depth=0.052, location=(0, -0.135, 0.445), rotation=(math.pi * 0.55, 0, 0))
    bk = bpy.context.active_object; bk.data.materials.append(m_gold); smooth(bk); objs.append(bk)
    # Little scholar hat
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.11, depth=0.045, location=(0, 0, 0.615))
    ht = bpy.context.active_object; ht.data.materials.append(m_scarf); smooth(ht); objs.append(ht)
    export_sel(objs, "bookshop_owl.glb")


if __name__ == "__main__":
    build_books()
    build_cart_and_owl()
