# Stylised flowers (daisy, tulip, poppy, bluebell, flower bush) + a patio umbrella table set + a
# barrel planter, for the outside of the pizza shops. Run headless:
#   blender --background ThemedFurniture.blend --python exterior_kit.py
# Each model is a collection; petals are white so Roblox can tint every flower its own colour.
import os
import bpy, bmesh, math, json, random
from mathutils import Vector
W = os.path.dirname(os.path.abspath(__file__))  # this folder
exec(open(W + r"\blib.py").read())
for c in bpy.data.collections:
    for o in c.objects:
        o.hide_render = True
        o.hide_viewport = True

GREEN = mat("Flower_Green", (78, 160, 62), "SmoothPlastic", rough=0.6)
PETAL = mat("Flower_Petal", (250, 250, 248), "SmoothPlastic", rough=0.5)
CENTER = mat("Flower_Center", (255, 200, 40), "SmoothPlastic", rough=0.5)
DARK = mat("Flower_Dark", (40, 30, 30), "SmoothPlastic", rough=0.5)
rnd = random.Random(4)


def stem(c, top, bend=0.15, r=0.06):
    pts = [Vector((0, 0, 0)), Vector((bend * 0.5, 0, top * 0.5)), Vector((bend, 0, top))]
    tube("Stem", pts, r, GREEN, c, rseg=6)
    return pts[-1]


def leaf(c, base, angle, length=0.9, width=0.28, tilt=0.9):
    ellipsoid("Leaf", (width, length * 0.5, 0.05), base + Vector((math.cos(angle) * length * 0.4, math.sin(angle) * length * 0.4, length * 0.25)), GREEN, c, seg=12, ring=6, rot=(tilt, 0, angle - math.pi / 2))


def daisy():
    c = coll("Flower_Daisy")
    top = stem(c, 1.7)
    leaf(c, Vector((0, 0, 0.2)), 0.4)
    leaf(c, Vector((0, 0, 0.35)), 3.3)
    for k in range(12):
        a = k / 12 * math.tau
        ellipsoid("Petal", (0.09, 0.3, 0.03), top + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0)), PETAL, c, seg=10, ring=5, rot=(0.25, 0, a - math.pi / 2))
    ellipsoid("Center", (0.17, 0.17, 0.09), top + Vector((0, 0, 0.04)), CENTER, c, seg=14, ring=8)
    return c


def tulip():
    c = coll("Flower_Tulip")
    top = stem(c, 1.5, bend=0.05)
    leaf(c, Vector((0, 0, 0.1)), 0.2, length=1.3, width=0.22, tilt=0.5)
    leaf(c, Vector((0, 0, 0.1)), 3.4, length=1.2, width=0.22, tilt=0.5)
    for k in range(5):
        a = k / 5 * math.tau
        ellipsoid("Petal", (0.17, 0.12, 0.36), top + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.3)), PETAL, c, seg=12, ring=8, rot=(0, 0, a))
    return c


def poppy():
    c = coll("Flower_Poppy")
    top = stem(c, 1.6, bend=0.2, r=0.05)
    leaf(c, Vector((0, 0, 0.15)), 1.0, length=0.8)
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        ellipsoid("Petal", (0.3, 0.3, 0.08), top + Vector((math.cos(a) * 0.24, math.sin(a) * 0.24, 0.12)), PETAL, c, seg=14, ring=8, rot=(math.cos(a) * 0.6, -math.sin(a) * 0.6, 0))
    ellipsoid("Center", (0.11, 0.11, 0.1), top + Vector((0, 0, 0.14)), DARK, c, seg=12, ring=6)
    return c


def bluebell():
    c = coll("Flower_Bluebell")
    pts = [Vector((0, 0, 0)), Vector((0.05, 0, 1.2)), Vector((0.25, 0, 2.2)), Vector((0.5, 0, 2.5))]
    tube("Stem", pts, 0.055, GREEN, c, rseg=6)
    leaf(c, Vector((0, 0, 0.1)), 0.6, length=1.4, width=0.2, tilt=0.45)
    leaf(c, Vector((0, 0, 0.1)), 2.6, length=1.3, width=0.2, tilt=0.45)
    for k in range(6):
        t = 0.35 + k * 0.11
        p = Vector((0.05 + 0.45 * t * t, (0.18 if k % 2 else -0.18), 0.9 + 1.55 * t))
        lathe("Bell", [(0.0, 0.25), (0.12, 0.22), (0.16, 0.08), (0.2, -0.05), (0.15, -0.08), (0.0, -0.05)], p - Vector((0, 0, 0.25)), PETAL, c, seg=12)
    return c


def flowerbush():
    c = coll("Flower_Bush")
    for (x, y, z, r) in ((0, 0, 0.45, 0.75), (0.45, 0.2, 0.35, 0.55), (-0.45, -0.15, 0.35, 0.55), (0.1, -0.45, 0.32, 0.5), (-0.1, 0.45, 0.32, 0.5)):
        ellipsoid("Mound", (r, r, r * 0.8), (x, y, z), GREEN, c, seg=16, ring=10)
    for k in range(9):
        a = k * 2.4
        rr = 0.25 + (k % 3) * 0.2
        p = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.95 - rr * 0.35))
        for j in range(5):
            b = j / 5 * math.tau
            ellipsoid("Petal", (0.08, 0.11, 0.03), p + Vector((math.cos(b) * 0.1, math.sin(b) * 0.1, 0)), PETAL, c, seg=8, ring=4, rot=(0, 0, b))
        ellipsoid("Center", (0.05, 0.05, 0.04), p + Vector((0, 0, 0.02)), CENTER, c, seg=8, ring=4)
    return c


def patio_set():
    c = coll("PatioSet")
    WOODT = mat("Patio_Wood", (176, 118, 66), "WoodPlanks", rough=0.5, collide=True)
    METAL = mat("Patio_Metal", (46, 48, 54), "Metal", rough=0.4, metal=0.7)
    CA = mat("Patio_CanopyA", (210, 40, 48), "Fabric", rough=0.8)
    CB = mat("Patio_CanopyB", (250, 240, 222), "Fabric", rough=0.8)
    # table
    lathe("TableBase", [(0, 0), (0.8, 0), (0.8, 0.08), (0.2, 0.2), (0.12, 0.3), (0.12, 2.3), (0.3, 2.4), (0, 2.4)], (0, 0, 0), METAL, c, seg=24)
    cyl("TableTop", 1.6, 0.14, (0, 0, 2.46), WOODT, c, seg=40, bevel=0.04)
    # umbrella: pole + 8 striped panels + a finial
    cyl("Pole", 0.07, 6.2, (0, 0, 3.1), METAL, c, seg=10, bevel=0.0)
    R, H0, H1 = 3.4, 5.1, 6.1
    for k in range(8):
        a0, a1 = k / 8 * math.tau, (k + 1) / 8 * math.tau
        bm = bmesh.new()
        tip = bm.verts.new((0, 0, H1))
        n = 6
        edge = [bm.verts.new((math.cos(a0 + (a1 - a0) * i / n) * R, math.sin(a0 + (a1 - a0) * i / n) * R, H0 - 0.12 * math.sin(math.pi * i / n))) for i in range(n + 1)]
        for i in range(n):
            bm.faces.new((tip, edge[i], edge[i + 1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        o = obj_from_bm("Canopy", bm, CA if k % 2 == 0 else CB, c, smooth=False)
        md = o.modifiers.new("solid", 'SOLIDIFY')
        md.thickness = 0.06
        # a scalloped valance under each panel
        for i in range(3):
            a = a0 + (a1 - a0) * (i + 0.5) / 3
            ellipsoid("Valance", (0.45, 0.06, 0.22), (math.cos(a) * (R - 0.02), math.sin(a) * (R - 0.02), H0 - 0.25), CA if k % 2 == 0 else CB, c, seg=10, ring=5, rot=(0, 0, a + math.pi / 2))
    ellipsoid("Finial", (0.14, 0.14, 0.2), (0, 0, H1 + 0.15), METAL, c, seg=12, ring=6)
    # two bistro chairs facing the table
    for side in (-1, 1):
        x = side * 2.6
        seat = Vector((x, 0, 1.7))
        cyl("ChairSeat", 0.75, 0.12, tuple(seat), WOODT, c, seg=24, bevel=0.03)
        for (lx, ly) in ((0.5, 0.5), (0.5, -0.5), (-0.5, 0.5), (-0.5, -0.5)):
            tube("ChairLeg", [(x + lx, ly, 0), (x + lx * 0.85, ly * 0.85, 1.65)], 0.05, METAL, c, rseg=6)
        bx = x + side * 0.65
        tube("ChairBack", [(bx, -0.55, 1.7), (bx + side * 0.15, -0.6, 2.9), (bx + side * 0.18, 0, 3.15), (bx + side * 0.15, 0.6, 2.9), (bx, 0.55, 1.7)], 0.05, METAL, c, rseg=6)
        tube("ChairRail", [(bx + side * 0.12, -0.5, 2.5), (bx + side * 0.15, 0, 2.6), (bx + side * 0.12, 0.5, 2.5)], 0.04, METAL, c, rseg=6)
    return c


def barrel_planter():
    c = coll("BarrelPlanter")
    WOODB = mat("Barrel_Wood", (150, 96, 52), "Wood", rough=0.6, collide=True)
    BAND = mat("Barrel_Band", (60, 60, 64), "Metal", rough=0.4, metal=0.7)
    SOIL = mat("Barrel_Soil", (70, 48, 34), "Ground", rough=0.9)
    prof = [(0, 0), (0.95, 0), (1.05, 0.4), (1.12, 0.9), (1.08, 1.5), (0.98, 1.85), (0.9, 1.85), (0, 1.85)]
    o = lathe("Barrel", prof, (0, 0, 0), WOODB, c, seg=28)
    for z, r in ((0.35, 1.06), (1.5, 1.1)):
        torus("Band", r, 0.05, (0, 0, z), BAND, c, seg=32, rseg=6)
    cyl("Soil", 0.92, 0.1, (0, 0, 1.78), SOIL, c, seg=28)
    for (x, y, z, r) in ((0, 0, 2.1, 0.7), (0.4, 0.3, 2.0, 0.5), (-0.4, -0.25, 2.0, 0.5), (0.2, -0.45, 1.95, 0.45), (-0.25, 0.45, 1.95, 0.45)):
        ellipsoid("Mound", (r, r, r * 0.8), (x, y, z), GREEN, c, seg=14, ring=8)
    for k in range(10):
        a = k * 2.4
        rr = 0.25 + (k % 3) * 0.2
        p = Vector((math.cos(a) * rr, math.sin(a) * rr, 2.62 - rr * 0.4))
        for j in range(5):
            b = j / 5 * math.tau
            ellipsoid("Petal", (0.08, 0.11, 0.03), p + Vector((math.cos(b) * 0.1, math.sin(b) * 0.1, 0)), PETAL, c, seg=8, ring=4, rot=(0, 0, b))
        ellipsoid("Center", (0.05, 0.05, 0.04), p + Vector((0, 0, 0.02)), CENTER, c, seg=8, ring=4)
    return c


models = [daisy(), tulip(), poppy(), bluebell(), flowerbush(), patio_set(), barrel_planter()]
bpy.context.view_layer.update()

# preview: everything in a row (petals tinted here just for the picture)
TINTS = [(255, 255, 255), (235, 60, 80), (230, 40, 40), (110, 120, 235), (255, 150, 200)]
offs = [0, 2, 4, 6, 8.5, 13.5, 19]
for i, cl in enumerate(models):
    for o in cl.objects:
        o.location.x += offs[i]
        o.hide_render = False
sc = bpy.context.scene
cam = bpy.data.objects["Camera"]
sc.camera = cam
cam.location = (10, -22, 7)
cam.rotation_euler = (Vector((10, 0, 2)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.type = 'PERSP'
cam.data.lens = 40
sc.render.resolution_x, sc.render.resolution_y = 1100, 520
for o in bpy.data.objects:
    if o.type == 'LIGHT':
        o.hide_render = o.name not in ("KeyLight", "FillLight")
petal = bpy.data.materials["Flower_Petal"]
sc.render.filepath = W + r"\prev_exterior.png"
bpy.ops.render.render(write_still=True)
for i, cl in enumerate(models):
    for o in cl.objects:
        o.location.x -= offs[i]
        if abs(o.location.x) < 1e-5:
            o.location.x = 0
bpy.context.view_layer.update()

info = {}
for cl in models:
    info[cl.name] = [(p[0], p[2]) for p in export(cl.name, W + "\\" + cl.name + ".json")]

# one FBX with every model, one object per (model, material)
ex = bpy.data.collections.get("ExportExterior") or bpy.data.collections.new("ExportExterior")
if ex.name not in bpy.context.scene.collection.children:
    bpy.context.scene.collection.children.link(ex)
for o in list(ex.objects):
    bpy.data.objects.remove(o, do_unlink=True)
dg = bpy.context.evaluated_depsgraph_get()
for cl in models:
    groups = {}
    for o in cl.objects:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
        me.transform(o.matrix_world)
        groups.setdefault(o.material_slots[0].material.name, []).append(me)
    for mname, meshes in groups.items():
        bm = bmesh.new()
        for me in meshes:
            bm.from_mesh(me)
        nm = cl.name + "__" + mname
        me = bpy.data.meshes.new(nm)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(nm, me)
        o.data.materials.append(bpy.data.materials[mname])
        ex.objects.link(o)
for o in bpy.context.view_layer.objects:
    o.select_set(False)
for o in ex.objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = ex.objects[0]
bpy.ops.export_scene.fbx(filepath=W + r"\ExteriorKit.fbx", use_selection=True, object_types={'MESH'}, apply_unit_scale=True, axis_forward='-Z', axis_up='Y', mesh_smooth_type='OFF', bake_space_transform=True)
for o in ex.objects:
    o.hide_viewport = True
    o.hide_render = True
bpy.ops.wm.save_mainfile()
print("RESULT " + json.dumps(info))
