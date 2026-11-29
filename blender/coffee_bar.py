# The floor-2 coffee bar kit, after Good Coffee, Great Coffee: a mint retro two-group espresso machine,
# a burr grinder full of beans, the moving bits for the minigame (portafilter, tamper, milk pitcher,
# cups), thermoses, an ice bin, syrups, a cup stack, a pastry case, a register and bar stools.
# Each model is its own collection, centred on x/y, standing on z = 0, front facing +Y.
# Run: blender --background ThemedFurniture.blend --python coffee_bar.py
import os
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
W = os.path.dirname(os.path.abspath(__file__))  # this folder
exec(open(W + r"\blib.py").read())
for c in bpy.data.collections:
    for o in c.objects:
        o.hide_render = True
        o.hide_viewport = True

MINT = mat("CB_Mint", (176, 214, 170), "SmoothPlastic", rough=0.35)
MINT_D = mat("CB_MintDark", (118, 168, 118), "SmoothPlastic", rough=0.4)
CHROME = mat("CB_Chrome", (214, 218, 224), "SmoothPlastic", rough=0.15, metal=0.9)
STEEL = mat("CB_Steel", (150, 156, 164), "SmoothPlastic", rough=0.3, metal=0.8)
DARK = mat("CB_Dark", (48, 44, 46), "SmoothPlastic", rough=0.5)
CREAM = mat("CB_Cream", (247, 240, 226), "SmoothPlastic", rough=0.5)
CUPW = mat("CB_Cup", (252, 250, 246), "SmoothPlastic", rough=0.3)
WOOD = mat("CB_Wood", (158, 106, 70), "Wood", rough=0.6)
WOOD_D = mat("CB_WoodDark", (96, 60, 40), "Wood", rough=0.6)
BEAN = mat("CB_Bean", (92, 52, 32), "SmoothPlastic", rough=0.6)
GLASS = mat("CB_Glass", (220, 236, 240), "Glass", rough=0.05, alpha=0.45)
GAUGE = mat("CB_Gauge", (250, 248, 240), "SmoothPlastic", rough=0.4)
RED = mat("CB_Red", (210, 64, 56), "SmoothPlastic", rough=0.4)
PINK = mat("CB_Pink", (238, 160, 170), "SmoothPlastic", rough=0.5)
ICE = mat("CB_Ice", (210, 236, 248), "Glass", rough=0.05, alpha=0.6)
CARAMEL = mat("CB_Caramel", (200, 128, 52), "SmoothPlastic", rough=0.3)
CHOC = mat("CB_Choc", (90, 50, 34), "SmoothPlastic", rough=0.3)
VANILLA = mat("CB_Vanilla", (240, 220, 160), "SmoothPlastic", rough=0.3)
CROISSANT = mat("CB_Pastry", (222, 160, 80), "SmoothPlastic", rough=0.6)
FROST = mat("CB_Frosting", (250, 196, 210), "SmoothPlastic", rough=0.5)
SCREEN = mat("CB_Screen", (120, 190, 160), "Neon", emit=1.5)

FLAT_X = (0, math.pi / 2, 0)


def cyl_y(name, r, h, loc, m, c, seg=24, bevel=0.03):
    return cyl(name, r, h, loc, m, c, seg=seg, axis='Y', bevel=bevel)


# ------------------------------------------------------------------ espresso machine
def machine():
    c = coll("CoffeeMachine")
    W2, D, H = 4.4, 1.9, 2.3
    rbox("Body", (W2, D, 1.55), (0, 0, 0.95), MINT, c, r=0.22, n=10)
    rbox("Base", (W2 + 0.1, D + 0.1, 0.18), (0, 0, 0.09), MINT_D, c, r=0.06, n=4)
    rbox("TopRail", (W2 - 0.1, D - 0.2, 0.16), (0, 0, 1.8), CHROME, c, r=0.06, n=4)
    # the cup warmer rack on top + upside-down cups
    for x in (-1.6, -0.6, 0.4, 1.4):
        tube("Rail", [(x - 0.4, -0.7, 1.95), (x - 0.4, 0.7, 1.95)], 0.025, CHROME, c, rseg=6)
    for x in (-1.3, -0.3, 0.7, 1.6):
        lathe("WarmCup", [(0.0, 1.88), (0.26, 1.88), (0.28, 2.0), (0.24, 2.3), (0.0, 2.3)], (x, 0.0, 0.0), CUPW, c, seg=20)
    # front panel: gauge in the middle, two knobs, a drip tray
    cyl_y("GaugeRim", 0.32, 0.12, (0, D / 2 + 0.03, 1.25), CHROME, c, seg=28)
    cyl_y("GaugeFace", 0.26, 0.04, (0, D / 2 + 0.1, 1.25), GAUGE, c, seg=28)
    tube("GaugeNeedle", [(0, D / 2 + 0.13, 1.25), (0.14, D / 2 + 0.13, 1.38)], 0.018, RED, c, rseg=5)
    for x in (-1.1, 1.1):
        cyl_y("Knob", 0.16, 0.14, (x, D / 2 + 0.05, 1.4), CHROME, c, seg=20)
        cyl_y("KnobCap", 0.1, 0.06, (x, D / 2 + 0.14, 1.4), MINT_D, c, seg=16)
    rbox("DripTray", (W2 - 0.6, 0.9, 0.12), (0, D / 2 + 0.35, 0.26), STEEL, c, r=0.04, n=4)
    for x in [i * 0.24 - 1.68 for i in range(15)]:
        tube("Grate", [(x, D / 2 - 0.05, 0.33), (x, D / 2 + 0.75, 0.33)], 0.018, CHROME, c, rseg=4)
    # two group heads (the portafilters are separate so they can move)
    for x in (-1.0, 1.0):
        cyl("GroupHead", 0.3, 0.28, (x, D / 2 + 0.2, 0.95), CHROME, c, seg=24)
        cyl("GroupRing", 0.34, 0.06, (x, D / 2 + 0.2, 0.8), STEEL, c, seg=24)
    # steam wand on the right side, hot-water tap on the left
    tube("SteamWand", [(W2 / 2 - 0.1, 0.5, 1.4), (W2 / 2 + 0.25, 0.7, 1.35), (W2 / 2 + 0.3, 0.75, 0.9), (W2 / 2 + 0.25, 0.8, 0.55)], 0.05, CHROME, c, rseg=8)
    cyl("SteamKnob", 0.13, 0.18, (W2 / 2 - 0.25, 0.55, 1.62), CHROME, c, seg=16)
    tube("WaterTap", [(-W2 / 2 + 0.1, 0.5, 1.4), (-W2 / 2 - 0.15, 0.7, 1.3), (-W2 / 2 - 0.2, 0.75, 0.95)], 0.05, CHROME, c, rseg=8)
    return c


def portafilter():
    c = coll("Portafilter")
    lathe("Basket", [(0.0, -0.12), (0.26, -0.12), (0.3, 0.0), (0.32, 0.06), (0.0, 0.06)], (0, 0, 0), CHROME, c, seg=24)
    cyl("Grounds", 0.25, 0.04, (0, 0, 0.05), BEAN, c, seg=20, bevel=0.01)
    tube("Handle", [(0, 0.3, -0.02), (0, 0.6, -0.05), (0, 1.05, -0.1)], 0.07, DARK, c, rseg=10)
    for s in (-1, 1):
        tube("Spout", [(s * 0.06, 0, -0.12), (s * 0.08, 0, -0.26)], 0.03, CHROME, c, rseg=6)
    return c


def tamper():
    c = coll("Tamper")
    cyl("TampBase", 0.26, 0.14, (0, 0, 0.07), CHROME, c, seg=24)
    lathe("TampHandle", [(0.0, 0.14), (0.08, 0.14), (0.06, 0.35), (0.14, 0.55), (0.14, 0.62), (0.0, 0.66)], (0, 0, 0), WOOD_D, c, seg=18)
    return c


def grinder():
    c = coll("Grinder")
    rbox("Body", (1.0, 1.0, 1.3), (0, 0, 0.75), DARK, c, r=0.12, n=8)
    rbox("Foot", (1.1, 1.2, 0.12), (0, 0.05, 0.06), MINT_D, c, r=0.04, n=4)
    rbox("Panel", (0.6, 0.06, 0.35), (0, 0.52, 1.05), MINT, c, r=0.04, n=4)
    rbox("Display", (0.4, 0.04, 0.16), (0, 0.56, 1.08), SCREEN, c, r=0.02, n=2)
    cyl_y("Dial", 0.12, 0.08, (0.32, 0.53, 0.75), CHROME, c, seg=16)
    lathe("Hopper", [(0.18, 1.45), (0.45, 1.75), (0.55, 2.4), (0.55, 2.45), (0.0, 2.45)], (0, 0, 0), GLASS, c, seg=28)
    lathe("Beans", [(0.0, 1.5), (0.2, 1.5), (0.43, 1.8), (0.5, 2.15), (0.0, 2.2)], (0, 0, 0), BEAN, c, seg=24)
    lathe("Lid", [(0.0, 2.45), (0.58, 2.45), (0.58, 2.55), (0.12, 2.62), (0.1, 2.72), (0.0, 2.72)], (0, 0, 0), DARK, c, seg=24)
    rbox("Chute", (0.2, 0.25, 0.25), (0, 0.55, 0.6), CHROME, c, r=0.05, n=3)
    rbox("Fork", (0.5, 0.35, 0.05), (0, 0.6, 0.4), CHROME, c, r=0.02, n=3)
    return c


def pitcher():
    c = coll("MilkPitcher")
    lathe("Jug", [(0.0, 0.0), (0.3, 0.0), (0.34, 0.15), (0.3, 0.55), (0.32, 0.62), (0.0, 0.62)], (0, 0, 0), STEEL, c, seg=24)
    tube("JugHandle", [(0.3, 0, 0.5), (0.5, 0, 0.45), (0.5, 0, 0.15), (0.31, 0, 0.12)], 0.035, STEEL, c, rseg=6)
    cyl("Milk", 0.29, 0.02, (0, 0, 0.45), CREAM, c, seg=20, bevel=0.0)
    return c


def latte_cup():
    c = coll("LatteCup")
    lathe("Cup", [(0.0, 0.0), (0.2, 0.0), (0.24, 0.05), (0.34, 0.45), (0.36, 0.5), (0.0, 0.5)], (0, 0, 0), CUPW, c, seg=24)
    tube("CupHandle", [(0.3, 0, 0.38), (0.48, 0, 0.32), (0.45, 0, 0.16), (0.27, 0, 0.14)], 0.03, CUPW, c, rseg=6)
    cyl("Saucer", 0.48, 0.05, (0, 0, 0.0), CUPW, c, seg=28, bevel=0.02)
    return c


def iced_glass():
    c = coll("IcedGlass")
    lathe("Glass", [(0.0, 0.0), (0.24, 0.0), (0.3, 0.9), (0.0, 0.9)], (0, 0, 0), GLASS, c, seg=24)
    return c


def thermos():
    c = coll("Thermos")
    for x, cap in ((-0.4, RED), (0.4, MINT_D)):
        lathe("Flask", [(0.0, 0.0), (0.28, 0.0), (0.3, 0.1), (0.3, 1.0), (0.2, 1.15), (0.0, 1.15)], (x, 0, 0), CHROME, c, seg=24)
        cyl("Cap", 0.2, 0.18, (x, 0, 1.22), cap, c, seg=20)
        tube("Spout", [(x, 0.15, 1.15), (x, 0.32, 1.1)], 0.05, DARK, c, rseg=6)
        cyl_y("Label", 0.15, 0.03, (x, 0.3, 0.6), CREAM if cap is RED else CREAM, c, seg=16)
    return c


def ice_bin():
    c = coll("IceBin")
    rbox("Bin", (1.3, 1.0, 0.8), (0, 0, 0.4), STEEL, c, r=0.06, n=4)
    rbox("Inside", (1.15, 0.85, 0.05), (0, 0, 0.72), DARK, c, r=0.02, n=2)
    import random as _r
    rnd = _r.Random(3)
    for i in range(14):
        rbox("Cube", (0.18, 0.18, 0.18), (rnd.uniform(-0.45, 0.45), rnd.uniform(-0.3, 0.3), 0.8 + rnd.uniform(0, 0.08)), ICE, c, r=0.04, n=2)
    tube("ScoopHandle", [(0.3, 0.1, 0.95), (0.55, 0.25, 1.25)], 0.04, STEEL, c, rseg=6)
    lathe("Scoop", [(0.0, 0.0), (0.12, 0.0), (0.14, 0.25), (0.0, 0.25)], (0.2, 0.0, 0.8), STEEL, c, seg=14)
    return c


def syrups():
    c = coll("Syrups")
    for x, m in ((-0.45, CARAMEL), (0.0, CHOC), (0.45, VANILLA)):
        lathe("Bottle", [(0.0, 0.0), (0.16, 0.0), (0.16, 0.6), (0.06, 0.75), (0.06, 0.85), (0.0, 0.85)], (x, 0, 0), m, c, seg=18)
        cyl("Pump", 0.05, 0.25, (x, 0, 0.95), DARK, c, seg=10)
        tube("Nozzle", [(x, 0, 1.06), (x, 0.15, 1.06)], 0.025, DARK, c, rseg=5)
        cyl_y("Tag", 0.1, 0.02, (x, 0.16, 0.35), CREAM, c, seg=12)
    return c


def cup_stack():
    c = coll("CupStack")
    for x in (-0.35, 0.35):
        for k in range(4):
            lathe("Stacked", [(0.0, k * 0.18), (0.2, k * 0.18), (0.3, k * 0.18 + 0.5), (0.0, k * 0.18 + 0.5)], (x, 0, 0), CUPW if x < 0 else GLASS, c, seg=20)
    return c


def pastry_case():
    c = coll("PastryCase")
    rbox("CaseBase", (3.0, 1.4, 0.25), (0, 0, 0.12), WOOD, c, r=0.05, n=4)
    rbox("CaseGlass", (3.0, 1.4, 1.1), (0, 0, 0.8), GLASS, c, r=0.08, n=6)
    rbox("Shelf", (2.8, 1.2, 0.05), (0, 0, 0.75), CHROME, c, r=0.02, n=2)
    for x in (-0.9, 0.0, 0.9):
        ellipsoid("Croissant", (0.32, 0.16, 0.12), (x, 0.1, 0.38), CROISSANT, c, seg=16, ring=8)
        cyl("Donut", 0.18, 0.1, (x, -0.15, 0.85), CROISSANT, c, seg=16)
        cyl("Frosting", 0.17, 0.04, (x, -0.15, 0.91), FROST, c, seg=16)
        lathe("Muffin", [(0.0, 0.78), (0.14, 0.78), (0.17, 0.95), (0.0, 1.06)], (x + 0.3, 0.25, 0), CHOC, c, seg=14)
    return c


def register():
    c = coll("Register")
    rbox("RegBase", (1.0, 0.8, 0.35), (0, 0, 0.17), DARK, c, r=0.06, n=4)
    rbox("Drawer", (0.9, 0.05, 0.2), (0, 0.41, 0.15), MINT_D, c, r=0.02, n=2)
    rbox("Screen", (0.8, 0.08, 0.55), (0, -0.1, 0.75), DARK, c, r=0.05, n=4)
    rbox("ScreenGlow", (0.7, 0.02, 0.45), (0, -0.05, 0.75), SCREEN, c, r=0.02, n=2)
    tube("Stand", [(0, -0.1, 0.35), (0, -0.1, 0.5)], 0.06, CHROME, c, rseg=6)
    lathe("TipJar", [(0.0, 0.0), (0.16, 0.0), (0.18, 0.35), (0.12, 0.42), (0.0, 0.42)], (0.75, 0.15, 0), GLASS, c, seg=16)
    return c


def stool():
    c = coll("CafeStool")
    cyl("Seat", 0.55, 0.22, (0, 0, 2.5), PINK, c, seg=24, bevel=0.08)
    cyl("SeatRim", 0.57, 0.06, (0, 0, 2.37), CHROME, c, seg=24)
    cyl("Pole", 0.08, 2.3, (0, 0, 1.2), CHROME, c, seg=12)
    cyl("FootRing", 0.42, 0.05, (0, 0, 0.8), CHROME, c, seg=20)
    cyl("Foot", 0.45, 0.08, (0, 0, 0.04), CHROME, c, seg=20)
    return c


models = [machine(), portafilter(), tamper(), grinder(), pitcher(), latte_cup(), iced_glass(), thermos(), ice_bin(), syrups(), cup_stack(), pastry_case(), register(), stool()]
for cl in models:
    for o in cl.objects:
        o.hide_viewport = False
        o.hide_render = False
bpy.context.view_layer.update()

# preview: everything laid out on a counter
sc = bpy.context.scene
offs = []
x = -11.0
for cl in models:
    xs = [v.co.x for o in cl.objects for v in o.data.vertices] if cl.objects else [0]
    w = (max(xs) - min(xs)) if xs else 1
    offs.append(x + w / 2)
    x += w + 0.6
for ox, cl in zip(offs, models):
    for o in cl.objects:
        o.location.x += ox
cam = bpy.data.objects["Camera"]
sc.camera = cam
cam.data.type = 'ORTHO'
cam.data.ortho_scale = x + 13
cam.location = (offs[len(offs) // 2] - 1, 30, 9)
cam.rotation_euler = (Vector((offs[len(offs) // 2] - 1, 0, 1.2)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.resolution_x, sc.render.resolution_y = 1800, 500
for o in bpy.data.objects:
    if o.type == 'LIGHT':
        o.hide_render = o.name not in ("KeyLight", "FillLight")
k = bpy.data.objects.get("KeyLight")
if k:
    k.location = (0, 20, 15)
    k.rotation_euler = (Vector((0, 0, 0)) - k.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = W + r"\prev_coffeebar.png"
info = {}
try:
    bpy.ops.render.render(write_still=True)
    info["render"] = "ok"
except Exception as e:
    info["render"] = str(e)[:200]
for ox, cl in zip(offs, models):
    for o in cl.objects:
        o.location.x -= ox
bpy.context.view_layer.update()

for cl in models:
    info[cl.name] = [(p[0], p[2]) for p in export(cl.name, W + "\\" + cl.name + ".json")]

ex = bpy.data.collections.get("ExportCoffee") or bpy.data.collections.new("ExportCoffee")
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
    o.hide_viewport = False
    o.select_set(True)
bpy.context.view_layer.objects.active = ex.objects[0]
bpy.ops.export_scene.fbx(filepath=W + r"\CoffeeBar.fbx", use_selection=True, object_types={'MESH'}, apply_unit_scale=True, axis_forward='-Z', axis_up='Y', mesh_smooth_type='OFF', bake_space_transform=True)
for o in ex.objects:
    o.hide_viewport = True
    o.hide_render = True
for cl in models:
    for o in cl.objects:
        o.hide_viewport = True
        o.hide_render = True
bpy.ops.wm.save_mainfile()
print("RESULT " + json.dumps(info))
