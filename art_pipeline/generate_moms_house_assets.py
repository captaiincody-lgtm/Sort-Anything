"""
Blender 4.0.2 procedural asset generator for Mom's House (Section 1: Foundation).
Generates clean, stylized-grounded GLB assets matching Alice's anime-cozy proportions:
  1. helen.glb        — Alice's mother Helen (~1.64m tall, cardigan, low silver-streaked bun,
                        separate Head/Body/Eyelids meshes for live blinking & head-tracking)
  2. dumpster.glb     — Forest-green rental roll-off dumpster with twin black lids & side pockets
  3. alice_car.glb    — Modest early-2000s dark-slate hatchback sedan
  4. toilet.glb       — Porcelain bathroom toilet (tank, curved bowl, seat, lid, chrome handle)
  5. fridge.glb       — Classic top-freezer suburban refrigerator with handles
  6. deep_freezer.glb — Chest deep freezer for the back utility porch
  7. sofa.glb         — Lived-in plush 3-cushion fabric living room sofa
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector, Euler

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


def add_mesh_obj(name, bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, smooth=True):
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
    if parent:
        obj.parent = parent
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


def sphere_bm(rx, ry, rz, u=20, v=14):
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


# -------------------------------------------------------------------------
# 1. HELEN (Alice's mother — ~1.64m tall, grounded anime proportions)
# -------------------------------------------------------------------------
def build_helen():
    clear_scene()
    skin = make_mat("HelenSkin", (0.93, 0.80, 0.72, 1.0), 0.58)
    tired = make_mat("HelenUnderEye", (0.80, 0.66, 0.63, 1.0), 0.65)
    hair_dark = make_mat("HelenHair", (0.12, 0.10, 0.11, 1.0), 0.52)
    hair_silver = make_mat("HelenSilver", (0.58, 0.58, 0.62, 1.0), 0.45)
    cardigan = make_mat("HelenCardigan", (0.38, 0.44, 0.39, 1.0), 0.88)
    tee = make_mat("HelenTee", (0.86, 0.83, 0.77, 1.0), 0.82)
    pants = make_mat("HelenPants", (0.20, 0.21, 0.24, 1.0), 0.85)
    slipper = make_mat("HelenSlipper", (0.48, 0.34, 0.36, 1.0), 0.90)
    sclera = make_mat("HelenSclera", (0.96, 0.95, 0.94, 1.0), 0.20)
    iris = make_mat("HelenIris", (0.22, 0.28, 0.24, 1.0), 0.15)
    lip = make_mat("HelenLip", (0.74, 0.50, 0.48, 1.0), 0.50)

    root = bpy.data.objects.new("HelenRoot", None)
    bpy.context.collection.objects.link(root)

    body = bpy.data.objects.new("Body", None)
    body.parent = root
    bpy.context.collection.objects.link(body)

    # Note: In Blender Z is up, -Y is forward; glTF exporter maps Blender Z -> Godot Y, -Y -> +Z.
    # Feet & Slippers (z = 0.0..0.08)
    for sx in (-0.095, 0.095):
        add_mesh_obj(f"Slipper_{sx}", sphere_bm(0.052, 0.115, 0.042), slipper, (sx, -0.02, 0.042), parent=body)
        # Ankles + Relaxed Sweatpants legs (z = 0.07..0.82)
        add_mesh_obj(f"LowerLeg_{sx}", cyl_bm(0.056, 0.072, 0.38), pants, (sx, 0.0, 0.26), parent=body)
        add_mesh_obj(f"UpperLeg_{sx}", cyl_bm(0.074, 0.096, 0.42), pants, (sx, 0.0, 0.63), parent=body)

    # Hips & Pelvis
    add_mesh_obj("Hips", sphere_bm(0.175, 0.125, 0.13), pants, (0.0, 0.0, 0.84), parent=body)

    # Inner Tee Torso
    add_mesh_obj("TorsoTee", cyl_bm(0.135, 0.155, 0.44), tee, (0.0, 0.0, 1.09), parent=body)
    add_mesh_obj("Chest", sphere_bm(0.155, 0.122, 0.135), tee, (0.0, -0.02, 1.19), parent=body)

    # Oversized Faded Sage Cardigan (open front drape + back + hem)
    add_mesh_obj("CardiganBack", cyl_bm(0.168, 0.178, 0.54), cardigan, (0.0, 0.025, 1.06), parent=body)
    for sx in (-0.115, 0.115):
        add_mesh_obj(f"CardiganFront_{sx}", box_bm(0.11, 0.12, 0.54, bevel=0.035), cardigan, (sx, -0.068, 1.05), parent=body)
    add_mesh_obj("CardiganShoulders", sphere_bm(0.215, 0.115, 0.095), cardigan, (0.0, 0.0, 1.29), parent=body)

    # Arms gently resting / folded slightly forward in a quiet, guarded posture
    for sx in (-1.0, 1.0):
        add_mesh_obj(
            f"UpperArm_{sx}",
            cyl_bm(0.052, 0.064, 0.28),
            cardigan,
            (sx * 0.205, -0.01, 1.15),
            rot=(0.14, sx * 0.12, 0.0),
            parent=body,
        )
        add_mesh_obj(
            f"Forearm_{sx}",
            cyl_bm(0.044, 0.052, 0.25),
            cardigan,
            (sx * 0.185, -0.09, 0.96),
            rot=(0.72, -sx * 0.35, 0.0),
            parent=body,
        )
        add_mesh_obj(
            f"Hand_{sx}",
            sphere_bm(0.036, 0.052, 0.028),
            skin,
            (sx * 0.095, -0.175, 0.89),
            parent=body,
        )

    # Neck
    add_mesh_obj("Neck", cyl_bm(0.050, 0.054, 0.11), skin, (0.0, 0.0, 1.37), parent=body)

    # Head Pivot (at neck base z = 1.40 so Godot can smoothly rotate Head to look at Alice!)
    head = bpy.data.objects.new("Head", None)
    head.location = (0.0, 0.0, 1.40)
    head.parent = root
    bpy.context.collection.objects.link(head)

    # Cranium + soft pointy-cute jaw (shared family resemblance with Alice)
    add_mesh_obj("Cranium", sphere_bm(0.106, 0.112, 0.118), skin, (0.0, -0.005, 0.115), parent=head)
    add_mesh_obj("Jaw", sphere_bm(0.078, 0.088, 0.072), skin, (0.0, -0.024, 0.058), parent=head)
    add_mesh_obj("Nose", sphere_bm(0.014, 0.022, 0.018), skin, (0.0, -0.112, 0.092), parent=head)
    add_mesh_obj("Mouth", sphere_bm(0.024, 0.010, 0.008), lip, (0.0, -0.100, 0.056), parent=head)

    # Eyes + subtle tired under-eye crescent
    for sx in (-0.040, 0.040):
        add_mesh_obj(f"Sclera_{sx}", sphere_bm(0.022, 0.012, 0.017), sclera, (sx, -0.102, 0.110), parent=head)
        add_mesh_obj(f"Iris_{sx}", sphere_bm(0.013, 0.010, 0.014), iris, (sx, -0.110, 0.109), parent=head)
        add_mesh_obj(f"UnderEye_{sx}", sphere_bm(0.021, 0.008, 0.006), tired, (sx, -0.102, 0.091), parent=head)
        add_mesh_obj(f"Brow_{sx}", box_bm(0.036, 0.008, 0.006, bevel=0.002), hair_dark, (sx, -0.106, 0.134), rot=(0.0, sx * 1.4, 0.0), parent=head)

    # Eyelids container (scaled vertically in Godot for natural blinking!)
    eyelids = bpy.data.objects.new("Eyelids", None)
    eyelids.location = (0.0, -0.106, 0.112)
    eyelids.parent = head
    bpy.context.collection.objects.link(eyelids)
    for sx in (-0.040, 0.040):
        add_mesh_obj(f"Lid_{sx}", sphere_bm(0.024, 0.012, 0.018), skin, (sx, 0.0, 0.0), parent=eyelids)

    # Hair cap + loose low bun + silver streaks + framing wisps
    add_mesh_obj("HairCap", sphere_bm(0.116, 0.122, 0.122), hair_dark, (0.0, 0.010, 0.132), parent=head)
    add_mesh_obj("HairBun", sphere_bm(0.068, 0.062, 0.064), hair_dark, (0.0, 0.138, 0.088), parent=head)
    add_mesh_obj("HairBunSilver", sphere_bm(0.032, 0.045, 0.028), hair_silver, (0.028, 0.145, 0.105), parent=head)
    # Framing side bangs & soft silver wisps
    for sx in (-1.0, 1.0):
        add_mesh_obj(
            f"HairWisp_{sx}",
            cyl_bm(0.016, 0.028, 0.18),
            hair_dark,
            (sx * 0.092, -0.042, 0.068),
            rot=(0.18, -sx * 0.22, 0.0),
            parent=head,
        )
    add_mesh_obj("SilverStreakL", cyl_bm(0.010, 0.015, 0.14), hair_silver, (-0.075, -0.065, 0.135), rot=(0.45, 0.35, 0.0), parent=head)

    export_glb("helen.glb")


# -------------------------------------------------------------------------
# 2. FOREST-GREEN RENTAL DUMPSTER
# -------------------------------------------------------------------------
def build_dumpster():
    clear_scene()
    steel = make_mat("DumpsterGreen", (0.14, 0.28, 0.20, 1.0), 0.58, 0.25)
    rim = make_mat("DumpsterRim", (0.10, 0.20, 0.14, 1.0), 0.52, 0.35)
    lid_mat = make_mat("DumpsterLid", (0.09, 0.09, 0.10, 1.0), 0.62)

    # Main body (2.4m wide x 1.55m deep x 1.28m tall)
    add_mesh_obj("Body", box_bm(2.36, 1.48, 1.18, bevel=0.03), steel, (0.0, 0.0, 0.64))
    # Top reinforced lip
    add_mesh_obj("TopLip", box_bm(2.48, 1.58, 0.10, bevel=0.02), rim, (0.0, 0.0, 1.24))
    # Side fork-lift pockets
    for sx in (-1.24, 1.24):
        add_mesh_obj(f"Pocket_{sx}", box_bm(0.14, 0.34, 0.22, bevel=0.01), rim, (sx, 0.0, 0.72))
    # Twin slightly-propped black plastic lids
    for sx in (-0.58, 0.58):
        add_mesh_obj(f"Lid_{sx}", box_bm(1.14, 1.52, 0.06, bevel=0.02), lid_mat, (sx, 0.04, 1.33), rot=(-0.06, 0.0, 0.0))
    # Caster feet
    for sx in (-0.98, 0.98):
        for sy in (-0.58, 0.58):
            add_mesh_obj(f"Foot_{sx}_{sy}", box_bm(0.14, 0.14, 0.08), lid_mat, (sx, sy, 0.04))

    export_glb("dumpster.glb")


# -------------------------------------------------------------------------
# 3. ALICE'S PARKED HATCHBACK CAR
# -------------------------------------------------------------------------
def build_alice_car():
    clear_scene()
    paint = make_mat("CarPaint", (0.22, 0.24, 0.30, 1.0), 0.32, 0.38)
    glass = make_mat("CarGlass", (0.14, 0.18, 0.22, 1.0), 0.12, 0.15)
    trim = make_mat("CarTrim", (0.11, 0.11, 0.12, 1.0), 0.72)
    tire = make_mat("CarTire", (0.08, 0.08, 0.09, 1.0), 0.85)
    hub = make_mat("CarHub", (0.68, 0.70, 0.73, 1.0), 0.30, 0.78)
    headlight = make_mat("Headlight", (0.94, 0.92, 0.82, 1.0), 0.18)
    taillight = make_mat("Taillight", (0.72, 0.12, 0.14, 1.0), 0.20)

    # Lower body chassis
    add_mesh_obj("Chassis", box_bm(1.76, 4.05, 0.64, bevel=0.11), paint, (0.0, 0.0, 0.60))
    # Upper greenhouse cabin
    add_mesh_obj("Cabin", box_bm(1.52, 2.15, 0.58, bevel=0.14), paint, (0.0, 0.25, 1.14))
    # Windshield & rear glass
    add_mesh_obj("FrontGlass", box_bm(1.42, 0.10, 0.46, bevel=0.02), glass, (0.0, -0.78, 1.12), rot=(0.45, 0.0, 0.0))
    add_mesh_obj("RearGlass", box_bm(1.40, 0.10, 0.44, bevel=0.02), glass, (0.0, 1.28, 1.12), rot=(-0.38, 0.0, 0.0))
    add_mesh_obj("SideGlass", box_bm(1.55, 1.65, 0.40, bevel=0.02), glass, (0.0, 0.24, 1.14))
    # Bumpers
    add_mesh_obj("FrontBumper", box_bm(1.78, 0.22, 0.26, bevel=0.05), trim, (0.0, -1.98, 0.40))
    add_mesh_obj("RearBumper", box_bm(1.78, 0.22, 0.26, bevel=0.05), trim, (0.0, 1.98, 0.40))
    # Headlights & taillights
    for sx in (-0.62, 0.62):
        add_mesh_obj(f"HL_{sx}", box_bm(0.32, 0.08, 0.14, bevel=0.02), headlight, (sx, -2.01, 0.68))
        add_mesh_obj(f"TL_{sx}", box_bm(0.34, 0.08, 0.16, bevel=0.02), taillight, (sx, 2.01, 0.70))
    # 4 Wheels
    for sx in (-0.86, 0.86):
        for sy in (-1.26, 1.26):
            add_mesh_obj(f"Tire_{sx}_{sy}", cyl_bm(0.32, 0.32, 0.22, 20), tire, (sx, sy, 0.32), rot=(0.0, math.pi * 0.5, 0.0))
            add_mesh_obj(f"Hub_{sx}_{sy}", cyl_bm(0.18, 0.18, 0.24, 14), hub, (sx, sy, 0.32), rot=(0.0, math.pi * 0.5, 0.0))

    export_glb("alice_car.glb")


# -------------------------------------------------------------------------
# 4. BATHROOM TOILET
# -------------------------------------------------------------------------
def build_toilet():
    clear_scene()
    porcelain = make_mat("Porcelain", (0.93, 0.92, 0.89, 1.0), 0.18)
    chrome = make_mat("Chrome", (0.82, 0.84, 0.86, 1.0), 0.15, 0.92)

    add_mesh_obj("Base", cyl_bm(0.16, 0.13, 0.24), porcelain, (0.0, -0.06, 0.12))
    add_mesh_obj("Bowl", sphere_bm(0.20, 0.25, 0.15), porcelain, (0.0, -0.09, 0.34))
    add_mesh_obj("Seat", sphere_bm(0.205, 0.255, 0.028), porcelain, (0.0, -0.09, 0.44))
    add_mesh_obj("Tank", box_bm(0.42, 0.19, 0.42, bevel=0.03), porcelain, (0.0, 0.20, 0.62))
    add_mesh_obj("TankLid", box_bm(0.45, 0.21, 0.04, bevel=0.015), porcelain, (0.0, 0.20, 0.84))
    add_mesh_obj("Handle", box_bm(0.08, 0.025, 0.025, bevel=0.005), chrome, (-0.19, 0.10, 0.77))

    export_glb("toilet.glb")


# -------------------------------------------------------------------------
# 5. REFRIGERATOR & 6. CHEST DEEP FREEZER & 7. LIVING ROOM SOFA
# -------------------------------------------------------------------------
def build_fridge():
    clear_scene()
    enamel = make_mat("FridgeCream", (0.87, 0.85, 0.78, 1.0), 0.26, 0.08)
    chrome = make_mat("FridgeHandle", (0.76, 0.78, 0.80, 1.0), 0.22, 0.85)
    seal = make_mat("FridgeSeal", (0.28, 0.28, 0.28, 1.0), 0.80)

    add_mesh_obj("Cabinet", box_bm(0.84, 0.78, 1.72, bevel=0.03), enamel, (0.0, 0.0, 0.86))
    add_mesh_obj("Seam", box_bm(0.85, 0.04, 0.03), seal, (0.0, -0.39, 1.24))
    add_mesh_obj("FreezerHandle", box_bm(0.035, 0.06, 0.26, bevel=0.01), chrome, (-0.32, -0.42, 1.44))
    add_mesh_obj("FridgeHandle", box_bm(0.035, 0.06, 0.42, bevel=0.01), chrome, (-0.32, -0.42, 0.96))

    export_glb("fridge.glb")


def build_deep_freezer():
    clear_scene()
    enamel = make_mat("FreezerWhite", (0.86, 0.86, 0.83, 1.0), 0.30, 0.08)
    trim = make_mat("FreezerTrim", (0.34, 0.35, 0.36, 1.0), 0.65)

    add_mesh_obj("Chest", box_bm(1.36, 0.72, 0.80, bevel=0.03), enamel, (0.0, 0.0, 0.40))
    add_mesh_obj("Lid", box_bm(1.38, 0.74, 0.09, bevel=0.025), enamel, (0.0, 0.0, 0.85))
    add_mesh_obj("Handle", box_bm(0.28, 0.05, 0.04, bevel=0.01), trim, (0.0, -0.38, 0.85))

    export_glb("deep_freezer.glb")


def build_sofa():
    clear_scene()
    fabric = make_mat("SofaFabric", (0.44, 0.38, 0.34, 1.0), 0.92)
    cushion = make_mat("SofaCushion", (0.49, 0.42, 0.37, 1.0), 0.94)
    wood = make_mat("SofaLegs", (0.26, 0.16, 0.10, 1.0), 0.62)

    add_mesh_obj("Base", box_bm(2.24, 0.90, 0.26, bevel=0.04), fabric, (0.0, 0.0, 0.24))
    add_mesh_obj("Back", box_bm(2.24, 0.24, 0.78, bevel=0.06), fabric, (0.0, 0.34, 0.56))
    for sx in (-1.04, 1.04):
        add_mesh_obj(f"Arm_{sx}", box_bm(0.22, 0.88, 0.52, bevel=0.06), fabric, (sx, 0.0, 0.44))
    for cx in (-0.62, 0.0, 0.62):
        add_mesh_obj(f"Seat_{cx}", box_bm(0.60, 0.72, 0.18, bevel=0.05), cushion, (cx, -0.06, 0.44))
        add_mesh_obj(f"BackCush_{cx}", box_bm(0.60, 0.20, 0.46, bevel=0.06), cushion, (cx, 0.22, 0.70), rot=(-0.14, 0.0, 0.0))
    for sx in (-0.98, 0.98):
        for sy in (-0.36, 0.36):
            add_mesh_obj(f"Leg_{sx}_{sy}", cyl_bm(0.03, 0.025, 0.12), wood, (sx, sy, 0.06))

    export_glb("sofa.glb")


if __name__ == "__main__":
    build_helen()
    build_dumpster()
    build_alice_car()
    build_toilet()
    build_fridge()
    build_deep_freezer()
    build_sofa()
    print("All Mom's House Section 1 assets generated!")
