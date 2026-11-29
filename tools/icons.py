# 3D GUI icons for Pizza Tycoon (run inside Blender after exec'ing blib.py).
# Every icon is its own collection "Icon_<name>" built round the origin, facing +Y (the camera).
# Menu tiles are rounded slabs 4.6 x 5.0 with the picture in the top ~70% (the button's label
# is drawn by Roblox over the bottom strip). Stat icons have no tile.
import bpy, math
from mathutils import Vector, Matrix

NAVY = mat("Ico_Navy", (22, 26, 46), "SmoothPlastic", rough=0.35)
GOLD = mat("Ico_Gold", (255, 196, 40), "SmoothPlastic", rough=0.25, metal=0.6)
GOLD_D = mat("Ico_GoldDark", (215, 140, 20), "SmoothPlastic", rough=0.3, metal=0.5)
WHITE = mat("Ico_White", (250, 250, 248), "SmoothPlastic", rough=0.4)
BILL = mat("Ico_Bill", (95, 200, 95), "SmoothPlastic", rough=0.45)
BILL_D = mat("Ico_BillDark", (40, 140, 60), "SmoothPlastic", rough=0.45)
CRUST = mat("Ico_Crust", (232, 168, 84), "SmoothPlastic", rough=0.55)
CHEESE = mat("Ico_Cheese", (255, 210, 80), "SmoothPlastic", rough=0.35)
SAUCE = mat("Ico_Sauce", (215, 60, 35), "SmoothPlastic", rough=0.35)
PEP = mat("Ico_Pep", (180, 35, 35), "SmoothPlastic", rough=0.35)
BASIL = mat("Ico_Basil", (60, 160, 60), "SmoothPlastic", rough=0.45)
WOOD = mat("Ico_Wood", (175, 110, 60), "SmoothPlastic", rough=0.5)
CHECK = mat("Ico_Check", (70, 200, 70), "SmoothPlastic", rough=0.35)
INK = mat("Ico_Ink", (120, 125, 140), "SmoothPlastic", rough=0.5)
ARROW = mat("Ico_Arrow", (80, 220, 70), "SmoothPlastic", rough=0.3)
FLAME = mat("Ico_Flame", (255, 120, 20), "Neon", emit=1.5)
FLAME_Y = mat("Ico_FlameY", (255, 220, 60), "Neon", emit=1.5)
BLUE = mat("Ico_Blue", (40, 150, 255), "SmoothPlastic", rough=0.3)
BLUE_D = mat("Ico_BlueDark", (20, 90, 200), "SmoothPlastic", rough=0.3)
ORANGE = mat("Ico_Orange", (255, 150, 36), "SmoothPlastic", rough=0.3)

def place(o, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    o.matrix_world = Matrix.Translation(loc) @ (Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X')) @ Matrix.Scale(scale, 4) @ o.matrix_world
    return o

def group(objs, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    for o in objs:
        place(o, loc, rot, scale)
    return objs

def since(c, n0):
    return list(c.objects)[n0:]

def text(name, body, size, depth, loc, m, c, rot=(math.pi / 2, 0, math.pi)):
    cu = bpy.data.curves.new(name, 'FONT')
    cu.body = body
    cu.size = size
    cu.extrude = depth
    cu.bevel_depth = depth * 0.3
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    o = bpy.data.objects.new(name, cu)
    o.data.materials.append(m)
    c.objects.link(o)
    from mathutils import Euler
    o.matrix_world = Matrix.Translation(loc) @ Euler(rot, 'XYZ').to_matrix().to_4x4()
    return o

def tile(c, color):
    TM = mat("Ico_Tile_" + c.name, color, "SmoothPlastic", rough=0.3)
    lighter = tuple(min(255, int(v * 1.12 + 18)) for v in color)
    TL = mat("Ico_TileHi_" + c.name, lighter, "SmoothPlastic", rough=0.3)
    rbox("Outline", (4.9, 0.5, 5.3), (0, -0.2, 0), NAVY, c, r=0.75, n=6)
    rbox("Tile", (4.6, 0.6, 5.0), (0, 0, 0), TM, c, r=0.62, n=8)
    rbox("TilePanel", (4.0, 0.2, 3.3), (0, 0.28, 0.65), TL, c, r=0.45, n=6)

def bill(c, w=2.6, h=1.3, d=0.12):
    n0 = len(c.objects)
    rbox("Bill", (w, d, h), (0, 0, 0), BILL, c, r=0.06, n=2)
    rbox("BillBand", (w * 0.86, d + 0.02, h * 0.74), (0, 0.005, 0), BILL_D, c, r=0.05, n=2)
    cyl("BillSeal", 0.36, d + 0.06, (0, 0.01, 0), BILL, c, seg=24, axis='Y', bevel=0.02)
    text("BillSign", "$", 0.5, 0.03, (0, d / 2 + 0.06, -0.02), BILL_D, c)
    return since(c, n0)

def coin(c, r=0.55):
    n0 = len(c.objects)
    cyl("Coin", r, 0.16, (0, 0, 0), GOLD, c, seg=32, axis='Y', bevel=0.05)
    torus("CoinRim", r * 0.82, 0.035, (0, 0.09, 0), GOLD_D, c, seg=32, rseg=6, rot=(math.pi / 2, 0, 0))
    text("CoinSign", "$", r * 0.95, 0.03, (0, 0.1, -0.02), GOLD_D, c)
    return since(c, n0)

def pizza(c, r=1.3):
    """a whole pizza lying flat (XY plane), top facing +Z"""
    n0 = len(c.objects)
    torus("Crust", r, 0.17, (0, 0, 0.1), CRUST, c, seg=40, rseg=10)
    cyl("Base", r, 0.16, (0, 0, 0.02), CRUST, c, seg=40)
    cyl("Sauce", r - 0.06, 0.06, (0, 0, 0.12), SAUCE, c, seg=40, bevel=0.02)
    cyl("Cheese", r - 0.18, 0.06, (0, 0, 0.16), CHEESE, c, seg=40, bevel=0.03)
    for k in range(7):
        a = k / 6 * math.tau
        rr = 0 if k == 6 else r * 0.55
        cyl("Pep", 0.2, 0.05, (math.cos(a) * rr, math.sin(a) * rr, 0.21), PEP, c, seg=20, bevel=0.02)
    for k in range(3):
        a = k / 3 * math.tau + 0.5
        ellipsoid("Basil", (0.14, 0.08, 0.03), (math.cos(a) * r * 0.32, math.sin(a) * r * 0.32, 0.22), BASIL, c, seg=12, ring=6, rot=(0, 0, a))
    return since(c, n0)

def slice_(c, L=2.0, W=1.5):
    """a pizza slice lying flat, tip at -Y... built in XY, top +Z"""
    n0 = len(c.objects)
    tri = [(-W / 2, L / 2), (W / 2, L / 2), (0, -L / 2)]
    prism("SliceBase", tri, 0.16, (0, 0, 0.0), CRUST, c, plane='XY', bevel=0.04)
    tri2 = [(-W / 2 + 0.12, L / 2 - 0.1), (W / 2 - 0.12, L / 2 - 0.1), (0, -L / 2 + 0.22)]
    prism("SliceCheese", tri2, 0.08, (0, 0, 0.11), CHEESE, c, plane='XY', bevel=0.03)
    tube("SliceCrust", [(-W / 2 - 0.05, L / 2, 0.08), (0, L / 2 + 0.08, 0.1), (W / 2 + 0.05, L / 2, 0.08)], 0.17, CRUST, c, rseg=10)
    for (x, y) in ((-0.25, 0.35), (0.28, 0.4), (0.0, -0.15)):
        cyl("SlicePep", 0.17, 0.05, (x, y, 0.17), PEP, c, seg=18, bevel=0.02)
    return since(c, n0)

def curved_arrow(c, R, r, a0, a1, m, head=0.35, rot=(math.pi / 2, 0, 0), loc=(0, 0, 0)):
    """a round arrow: torus arc from a0 to a1 (radians) with a cone head at a1"""
    n0 = len(c.objects)
    torus("ArrowArc", R, r, (0, 0, 0), m, c, seg=28, rseg=10, arc=a1 - a0, rot=(0, 0, 0))
    o = c.objects[-1]
    place(o, rot=(0, 0, a0))
    tip = Vector((math.cos(a1) * R, math.sin(a1) * R, 0))
    tang = Vector((-math.sin(a1), math.cos(a1), 0))
    cone = lathe("ArrowHead", [(r * 2.6, 0), (0.0, head * 2.2)], (0, 0, 0), m, c, seg=16)
    q = tang.to_track_quat('Z', 'Y')
    cone.matrix_world = Matrix.Translation(tip) @ q.to_matrix().to_4x4()
    group(since(c, n0), loc, rot)
    return since(c, n0)

# ---------------------------------------------------------------- the icons
def icon_shop():
    c = coll("Icon_shop")
    tile(c, (70, 190, 55))
    for i, (x, z, rz) in enumerate(((-0.1, 0.25, 0.08), (0.05, 0.55, -0.05), (-0.05, 0.85, 0.12))):
        group(bill(c), loc=(x, 0.55 + i * 0.13, z), rot=(0.25, 0, rz))
    group(coin(c, 0.6), loc=(1.15, 0.95, 0.3), rot=(0.1, 0.3, 0))
    group(coin(c, 0.5), loc=(-1.35, 0.95, 1.35), rot=(0.1, -0.3, 0.2))
    return c

def icon_quests():
    c = coll("Icon_quests")
    tile(c, (34, 150, 240))
    n0 = len(c.objects)
    rbox("Board", (2.5, 0.16, 3.0), (0, 0, 0), WOOD, c, r=0.12, n=2)
    rbox("Paper", (2.15, 0.06, 2.55), (0, 0.1, -0.12), WHITE, c, r=0.05, n=2)
    rbox("Clip", (1.0, 0.22, 0.42), (0, 0.12, 1.4), INK, c, r=0.08, n=2)
    for k in range(3):
        z = 0.75 - k * 0.72
        tube("Tick", [(-0.85, 0.16, z), (-0.68, 0.16, z - 0.17), (-0.38, 0.16, z + 0.18)], 0.07, CHECK, c, rseg=8)
        rbox("Line", (1.05, 0.06, 0.14), (0.35, 0.15, z), INK, c, r=0.05, n=1)
    group(since(c, n0), loc=(0, 0.75, 0.55), rot=(0.18, 0, -0.12), scale=0.95)
    return c

def icon_upgrades():
    c = coll("Icon_upgrades")
    tile(c, (255, 140, 30))
    n0 = len(c.objects)
    # chef hat: a band and a puffy top
    cyl("HatBand", 0.85, 0.75, (0, 0, -0.55), WHITE, c, seg=32, bevel=0.08)
    for (x, z, r) in ((0, 0.45, 0.85), (-0.7, 0.2, 0.62), (0.7, 0.2, 0.62), (-0.38, 0.65, 0.6), (0.4, 0.62, 0.62)):
        ellipsoid("HatPuff", (r, r * 0.9, r), (x, 0, z), WHITE, c, seg=24, ring=14)
    group(since(c, n0), loc=(-0.25, 0.75, 0.45), rot=(0.25, 0, 0), scale=1.05)
    # a fat green up arrow
    n1 = len(c.objects)
    prism("UpArrow", [(-0.3, -0.7), (0.3, -0.7), (0.3, 0.05), (0.62, 0.05), (0, 0.72), (-0.62, 0.05), (-0.3, 0.05)], 0.3, (0, 0, 0), ARROW, c, bevel=0.06)
    group(since(c, n1), loc=(1.15, 1.2, 0.0), rot=(0, 0, 0.0), scale=1.05)
    return c

def icon_rebirth():
    c = coll("Icon_rebirth")
    tile(c, (150, 70, 225))
    group(slice_(c), loc=(0, 0.9, 0.55), rot=(1.25, 0, math.pi), scale=0.95)
    curved_arrow(c, 1.55, 0.13, math.radians(20), math.radians(160), GOLD, loc=(0, 0.6, 0.55))
    curved_arrow(c, 1.55, 0.13, math.radians(200), math.radians(340), GOLD, loc=(0, 0.6, 0.55))
    return c

def icon_pizzas():
    c = coll("Icon_pizzas")
    tile(c, (240, 80, 160))
    group(pizza(c, 1.35), loc=(0, 0.8, 0.55), rot=(-1.15, 0, 0))
    n0 = len(c.objects)
    star = [(math.cos(math.pi / 2 + k * math.pi / 5) * (0.62 if k % 2 == 0 else 0.27), math.sin(math.pi / 2 + k * math.pi / 5) * (0.62 if k % 2 == 0 else 0.27)) for k in range(10)]
    prism("Star", star, 0.25, (0, 0, 0), GOLD, c, bevel=0.05)
    group(since(c, n0), loc=(1.3, 1.5, 1.55), rot=(0, 0, 0.2))
    return c

def gear(c, m, R=1.5, teeth=8, depth=0.5):
    pts = []
    for k in range(teeth * 4):
        a = k / (teeth * 4) * math.tau
        r = R if (k % 4) in (1, 2) else R * 0.78
        pts.append((math.cos(a) * r, math.sin(a) * r))
    o = prism("Gear", pts, depth, (0, 0, 0), m, c, bevel=0.07)
    return o

def icon_settings():
    c = coll("Icon_settings")
    TM = mat("Ico_Tile_settings", (30, 60, 120), "SmoothPlastic", rough=0.3)
    rbox("Outline", (4.9, 0.5, 4.9), (0, -0.2, 0), NAVY, c, r=1.0, n=6)
    rbox("Tile", (4.6, 0.6, 4.6), (0, 0, 0), TM, c, r=0.9, n=8)
    n0 = len(c.objects)
    gear(c, ORANGE, R=1.65)
    cyl("GearHub", 0.62, 0.62, (0, 0, 0), NAVY, c, seg=32, axis='Y', bevel=0.08)
    cyl("GearHubRing", 0.85, 0.56, (0, 0, 0), GOLD_D, c, seg=32, axis='Y', bevel=0.08)
    group(since(c, n0), loc=(0, 0.6, 0), rot=(0.2, 0.15, 0))
    return c

def icon_stat_rebirth():
    c = coll("Icon_stat_rebirth")
    curved_arrow(c, 1.5, 0.3, math.radians(25), math.radians(165), BLUE, head=0.55)
    curved_arrow(c, 1.5, 0.3, math.radians(205), math.radians(345), BLUE_D, head=0.55)
    return c

def icon_stat_cash():
    c = coll("Icon_stat_cash")
    for i, (x, z, rz) in enumerate(((-0.1, -0.35, 0.05), (0.05, -0.05, -0.06), (-0.05, 0.25, 0.1))):
        group(bill(c, 2.9, 1.45), loc=(x, i * 0.14, z), rot=(0.25, 0, rz))
    group(coin(c, 0.62), loc=(1.15, 0.5, -0.4), rot=(0.1, 0.3, 0))
    return c

ICONS = ["shop", "quests", "upgrades", "rebirth", "pizzas", "settings", "stat_rebirth", "stat_cash"]
# how much to blow the picture up on its tile (the builders above lay them out small)
ENLARGE = {"shop": 1.4, "quests": 1.2, "upgrades": 1.3, "rebirth": 1.3, "pizzas": 1.3, "settings": 1.2}

def enlarge(c, f, pivot):
    M = Matrix.Translation(pivot) @ Matrix.Scale(f, 4) @ Matrix.Translation(-Vector(pivot))
    for o in c.objects:
        if o.name.split(".")[0] not in ("Outline", "Tile", "TilePanel"):
            o.matrix_world = M @ o.matrix_world

def build_all():
    for n in ICONS:
        c = globals()["icon_" + n]()
        if n in ENLARGE:
            enlarge(c, ENLARGE[n], (0, 0.6, 0.6 if n != "settings" else 0))
