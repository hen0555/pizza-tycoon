# The themed sets' booth art as real 3D (replaces the tiled PNG cushions and banner decals):
# for each set a padded seat-back cushion (Panel_<set>) and a 3D emblem (Emblem_<set>).
# Panels are made for a 5.6 x 3.6 stud face and get stretched to fit; emblems are scaled evenly.
# Everything faces +Y (front) with its back flat on y = 0, centred on x = z = 0.
# Run: blender --background ThemedFurniture.blend --python theme_art.py
import os
import bpy, bmesh, math, json, sys
from mathutils import Vector, Matrix
W = os.path.dirname(os.path.abspath(__file__))  # this folder
exec(open(W + r"\blib.py").read())
for c in bpy.data.collections:
    for o in c.objects:
        o.hide_render = True
        o.hide_viewport = True

PW, PH = 5.6, 3.6  # the face a panel is made for

# "Cushion" takes the booth's own (theme) colour in Roblox; the rest keep these colours
CUSH = mat("Cushion", (230, 140, 70), "Leather", rough=0.4)
CUSH_F = mat("CushionFabric", (230, 140, 70), "Fabric", rough=0.8)
BRASS = mat("Brass", (214, 170, 72), "SmoothPlastic", rough=0.3, metal=0.8)
WOOD = mat("DarkWood", (70, 42, 28), "Wood", rough=0.5)
WHITE = mat("Piping", (250, 246, 238), "SmoothPlastic", rough=0.5)
PINK = mat("Pink", (255, 150, 175), "SmoothPlastic", rough=0.5)
BLACK = mat("Black", (30, 26, 30), "SmoothPlastic", rough=0.4)
CREAM = mat("Cream", (255, 240, 214), "SmoothPlastic", rough=0.6)
ORANGE = mat("CatOrange", (240, 150, 60), "SmoothPlastic", rough=0.6)
CHEESE = mat("Cheese", (255, 206, 70), "SmoothPlastic", rough=0.5)
CRUST = mat("Crust", (214, 140, 62), "SmoothPlastic", rough=0.7)
PEPP = mat("Pepperoni", (200, 40, 36), "SmoothPlastic", rough=0.5)
BASIL = mat("Basil", (60, 150, 60), "SmoothPlastic", rough=0.6)
SEAL = mat("SealGrey", (176, 186, 198), "SmoothPlastic", rough=0.5)
SEAL_B = mat("SealBelly", (232, 236, 240), "SmoothPlastic", rough=0.5)
BLUE = mat("Bubble", (150, 210, 245), "Glass", rough=0.1, alpha=0.6)
BALL_R = mat("BallRed", (230, 60, 60), "SmoothPlastic", rough=0.4)
BALL_Y = mat("BallYellow", (255, 214, 60), "SmoothPlastic", rough=0.4)
PUMPKIN = mat("Pumpkin", (245, 128, 30), "SmoothPlastic", rough=0.6)
STEM = mat("Stem", (80, 110, 40), "Wood", rough=0.7)
GLOW = mat("Glow", (255, 190, 60), "Neon", emit=4)
BONE = mat("Bone", (236, 228, 210), "SmoothPlastic", rough=0.6)
SILVER = mat("Silver", (200, 204, 212), "SmoothPlastic", rough=0.3, metal=0.8)


def grid(nx, nz, w, h, stagger=True):
    pts = []
    for j in range(nz):
        for i in range(nx):
            off = 0.5 if (stagger and j % 2) else 0.0
            x = -w / 2 + (i + 0.5 + off) * w / nx
            if abs(x) < w / 2 - 0.05:
                pts.append((x, -h / 2 + (j + 0.5) * h / nz))
    return pts


def cushion(name, m, c, w, h, d, pts, r=0.22, depth=0.09):
    o = rbox(name, (w, d, h), (0, d / 2 + 0.06, 0), m, c, r=r, n=24)
    tuft(o, 1, pts, depth=depth, rad=0.2, puff=0.02)
    return o


def border(name, m, c, w, h, y, r):
    hw, hh = w / 2, h / 2
    pts = [(-hw, y, -hh), (hw, y, -hh), (hw, y, hh), (-hw, y, hh), (-hw, y, -hh + 0.001)]
    # round the corners a little
    rr = 0.2
    path = []
    for (ax, az), (bx, bz) in [((-hw, -hh), (hw, -hh)), ((hw, -hh), (hw, hh)), ((hw, hh), (-hw, hh)), ((-hw, hh), (-hw, -hh))]:
        for t in (0.0, 0.5):
            path.append((ax + (bx - ax) * t, y, az + (bz - az) * t))
    path.append(path[0])
    return tube(name, path, r, m, c, rseg=8)


def buttons(c, pts, y, m, rad=0.075):
    for (x, z) in pts:
        ellipsoid("Button", (rad, rad * 0.7, rad), (x, y, z), m, c, seg=10, ring=6)


def backboard(c, w, h, m=WOOD):
    rbox("Board", (w, 0.08, h), (0, 0.04, 0), m, c, r=0.04, n=4)


SEAM = mat("Seam", (80, 44, 26), "SmoothPlastic", rough=0.6)
FUR = mat("SealFur", (238, 228, 208), "Fabric", rough=0.9)
SPOT = mat("SealSpot", (150, 138, 126), "Fabric", rough=0.9)
SLIME = mat("Slime", (128, 190, 60), "SmoothPlastic", rough=0.15)
WEB = mat("Web", (220, 220, 228), "SmoothPlastic", rough=0.5)
SKULL = mat("Skull", (240, 236, 222), "SmoothPlastic", rough=0.5)
PATCH_O = mat("CalicoOrange", (232, 150, 64), "Fabric", rough=0.9)
PATCH_B = mat("CalicoBlack", (52, 48, 52), "Fabric", rough=0.9)
BONE_B = mat("FishBone", (150, 120, 100), "SmoothPlastic", rough=0.6)


def diamond_pts(w, h, rows, cols):
    pts = []
    for j in range(rows):
        for i in range(cols + (1 if j % 2 else 0)):
            x = -w / 2 + (i + (0.0 if j % 2 else 0.5)) * w / cols
            if abs(x) <= w / 2 - 0.15:
                pts.append((x, -h / 2 + (j + 0.5) * h / rows))
    return pts


def surface_y(o):
    return max(v.co.y for v in o.data.vertices)


def fishbone(c, x, y, z, s=1.0, rot=0.0, m=None):
    m = m or BONE_B
    R = Matrix.Rotation(rot, 3, 'Y')
    def P(dx, dz):
        v = R @ Vector((dx * s, 0, dz * s))
        return (x + v.x, y, z + v.z)
    tube("Spine", [P(-0.55, 0), P(0.35, 0)], 0.035 * s, m, c, rseg=6)
    for k in range(4):
        dx = -0.4 + k * 0.2
        tube("Rib", [P(dx, -0.2), P(dx + 0.08, 0), P(dx, 0.2)], 0.025 * s, m, c, rseg=5)
    ellipsoid("FishHead", (0.17 * s, 0.03, 0.13 * s), P(0.47, 0), m, c, seg=12, ring=6)
    tube("Tail", [P(-0.55, 0), P(-0.72, 0.15)], 0.03 * s, m, c, rseg=5)
    tube("Tail", [P(-0.55, 0), P(-0.72, -0.15)], 0.03 * s, m, c, rseg=5)


def bat(c, x, y, z, s, m=None):
    shape = [(0, 0.1), (0.08, 0.2), (0.12, 0.08), (0.3, 0.15), (0.5, 0.32), (0.55, 0.05), (0.66, 0.12), (0.74, -0.08), (0.42, -0.1), (0.15, -0.06), (0, -0.2), (-0.15, -0.06), (-0.42, -0.1), (-0.74, -0.08), (-0.66, 0.12), (-0.55, 0.05), (-0.5, 0.32), (-0.3, 0.15), (-0.12, 0.08), (-0.08, 0.2)]
    prism("Bat", [(x + a * s, z + b * s) for (a, b) in shape], 0.05, (0, y, 0), m or BLACK, c, bevel=0.0)


# ------------------------------------------------------------------ PARLOR (reference: brown leather booth in a
# wooden frame with a curved crest, diamond tufting with stitched seams)
def panel_parlor():
    c = coll("Panel_parlor")
    fr = rbox("Frame", (PW, 0.14, PH), (0, 0.07, 0), WOOD, c, r=0.05, n=20)
    arch(fr, 0.55, PW / 2, 1.2)  # the curved crest on top
    for s in (-1, 1):
        rbox("Post", (0.3, 0.34, 3.7), (s * 2.72, 0.17, -0.05), WOOD, c, r=0.06, n=4)
        ellipsoid("Finial", (0.2, 0.2, 0.16), (s * 2.72, 0.17, 1.85), WOOD, c, seg=14, ring=8)
    pts = diamond_pts(4.8, 2.9, 4, 5)
    o = cushion("Cush", CUSH, c, 5.0, 3.1, 0.34, pts)
    arch(o, 0.35, 2.5, 1.0)
    fy = surface_y(o)
    buttons(c, pts, fy - 0.1, SEAM, rad=0.07)
    # stitched seams joining the buttons into diamonds
    rows = {}
    for (x, z) in pts:
        rows.setdefault(round(z, 3), []).append(x)
    zs = sorted(rows)
    for a, b in zip(zs, zs[1:]):
        for xa in rows[a]:
            for xb in rows[b]:
                if abs(xa - xb) < 0.62:
                    tube("Seam", [(xa, fy - 0.11, a), ((xa + xb) / 2, fy - 0.05, (a + b) / 2), (xb, fy - 0.11, b)], 0.018, SEAM, c, rseg=5)
    return c


def seat_parlor():
    c = coll("Seat_parlor")
    for s in (-1, 1):
        o = rbox("SeatCush", (2.6, 0.3, 2.3), (s * 1.36, 0.18, 0), CUSH, c, r=0.14, n=14)
        tube("Piping", [(s * 1.36 - 1.25, 0.31, -1.1), (s * 1.36 + 1.25, 0.31, -1.1)], 0.03, SEAM, c, rseg=6)
        tube("Piping", [(s * 1.36 - 1.25, 0.31, 1.1), (s * 1.36 + 1.25, 0.31, 1.1)], 0.03, SEAM, c, rseg=6)
    rbox("SeatBase", (5.6, 0.06, 2.6), (0, 0.03, 0), WOOD, c, r=0.02, n=3)
    return c


def emblem_parlor():
    c = coll("Emblem_parlor")
    cyl("Plaque", 1.25, 0.12, (0, 0.06, 0), WOOD, c, seg=40, axis='Y', bevel=0.04)
    torus("PlaqueRim", 1.25, 0.06, (0, 0.12, 0), BRASS, c, seg=40, rseg=6, rot=(math.pi / 2, 0, 0))
    # a slice, point down
    tri = [(-0.85, 0.6), (0.85, 0.6), (0.0, -0.95)]
    prism("Slice", tri, 0.16, (0, 0.22, 0), CHEESE, c, bevel=0.04)
    tube("CrustEdge", [(-0.9, 0.24, 0.66), (-0.3, 0.24, 0.74), (0.3, 0.24, 0.74), (0.9, 0.24, 0.66)], 0.13, CRUST, c, rseg=10)
    for (x, z) in [(-0.3, 0.25), (0.32, 0.18), (0.0, -0.3), (-0.05, 0.42)]:
        cyl("Pep", 0.17, 0.06, (x, 0.31, z), PEPP, c, seg=18, axis='Y', bevel=0.02)
    for (x, z) in [(0.25, -0.05), (-0.25, -0.05)]:
        ellipsoid("Basil", (0.09, 0.03, 0.06), (x, 0.32, z), BASIL, c, seg=10, ring=5)
    return c


# ------------------------------------------------------------------ CAT: ears on the cushion + cat face
def panel_cat():
    c = coll("Panel_cat")
    backboard(c, PW, PH, CREAM)
    pts = grid(5, 3, 4.8, 2.8)
    cushion("Cush", CUSH_F, c, 5.2, 3.2, 0.32, pts)
    buttons(c, pts, 0.31, CREAM)
    border("Piping", WHITE, c, 5.3, 3.3, 0.23, 0.06)
    for s in (-1, 1):
        ear = [(s * 1.35, 1.5), (s * 2.35, 1.5), (s * 2.05, 2.45)]
        prism("Ear", ear, 0.3, (0, 0.2, 0), CUSH_F, c, bevel=0.08)
        inner = [(s * 1.6, 1.62), (s * 2.15, 1.62), (s * 2.0, 2.18)]
        prism("EarInner", inner, 0.06, (0, 0.38, 0), PINK, c, bevel=0.02)
    # little paw prints in the corners
    for (x, z) in [(-2.2, -1.15), (2.2, -1.15)]:
        ellipsoid("Pad", (0.2, 0.05, 0.16), (x, 0.38, z), PINK, c, seg=14, ring=6)
        for k in range(4):
            a = math.radians(-60 + k * 40)
            ellipsoid("Toe", (0.07, 0.04, 0.07), (x + math.sin(a) * 0.27, 0.38, z + math.cos(a) * 0.25), PINK, c, seg=10, ring=5)
    return c


def seat_cat():
    # (reference: calico seat, cream with orange and black patches, paw prints and a fish bone)
    c = coll("Seat_cat")
    o = rbox("SeatCush", (5.3, 0.3, 2.4), (0, 0.17, 0), CREAM, c, r=0.14, n=20)
    stick_spots(o, 3, PATCH_O, c, rmin=0.45, rmax=0.7, keep=lambda h, n: n.y > 0.7 and abs(h.x) > 0.9, seed=3, name="Patch", thick=0.03)
    stick_spots(o, 2, PATCH_B, c, rmin=0.4, rmax=0.6, keep=lambda h, n: n.y > 0.7 and abs(h.x) > 1.2, seed=9, name="Patch", thick=0.035)
    fy = surface_y(o) + 0.02
    for (x, z) in [(-0.6, 0.45), (0.7, -0.5)]:
        ellipsoid("Pad", (0.17, 0.04, 0.14), (x, fy, z), SEAM, c, seg=14, ring=6)
        for k in range(4):
            a = math.radians(-60 + k * 40)
            ellipsoid("Toe", (0.06, 0.035, 0.06), (x + math.sin(a) * 0.23, fy, z + math.cos(a) * 0.21), SEAM, c, seg=10, ring=5)
    fishbone(c, 0.1, fy, 0.05, 0.9, 0.2)
    return c


def emblem_cat():
    c = coll("Emblem_cat")
    ellipsoid("Head", (1.0, 0.4, 0.82), (0, 0.4, -0.05), ORANGE, c, seg=36, ring=20)
    for s in (-1, 1):
        prism("Ear", [(s * 0.35, 0.45), (s * 0.95, 0.35), (s * 0.82, 1.05)], 0.3, (0, 0.32, 0), ORANGE, c, bevel=0.07)
        prism("EarInner", [(s * 0.5, 0.5), (s * 0.84, 0.45), (s * 0.77, 0.86)], 0.06, (0, 0.5, 0), PINK, c, bevel=0.02)
        ellipsoid("Eye", (0.13, 0.06, 0.17), (s * 0.36, 0.76, 0.12), BLACK, c, seg=14, ring=8)
        ellipsoid("EyeShine", (0.04, 0.02, 0.04), (s * 0.33, 0.81, 0.19), WHITE, c, seg=8, ring=4)
        ellipsoid("Cheek", (0.14, 0.03, 0.08), (s * 0.58, 0.7, -0.2), PINK, c, seg=12, ring=5)
        for k in (-1, 1):
            tube("Whisker", [(s * 0.45, 0.78, -0.22 + k * 0.05), (s * 1.15, 0.72, -0.18 + k * 0.16)], 0.018, BLACK, c, rseg=5)
    ellipsoid("Muzzle", (0.42, 0.18, 0.28), (0, 0.7, -0.32), CREAM, c, seg=20, ring=10)
    prism("Nose", [(-0.1, -0.12), (0.1, -0.12), (0.0, -0.24)], 0.06, (0, 0.88, 0), PINK, c, bevel=0.02)
    # tabby stripes on the forehead
    for x in (-0.18, 0.0, 0.18):
        ellipsoid("Stripe", (0.05, 0.03, 0.18), (x, 0.73, 0.52), CRUST, c, seg=8, ring=5)
    return c


# ------------------------------------------------------------------ SEAL: wavy cushion + seal with a ball
def seal_face(c, y, cx=0.0, cz=0.0, s=1.0, dark=SPOT):
    """big glossy eyes, round nose, a w-mouth and whiskers, facing +Y at depth y"""
    for k in (-1, 1):
        ellipsoid("Eye", (0.3 * s, 0.12, 0.36 * s), (cx + k * 0.78 * s, y, cz + 0.45 * s), BLACK, c, seg=20, ring=10)
        ellipsoid("EyeShine", (0.09 * s, 0.04, 0.1 * s), (cx + k * 0.78 * s - 0.08 * s, y + 0.1, cz + 0.58 * s), WHITE, c, seg=10, ring=5)
        tube("Brow", [(cx + k * 1.15 * s, y, cz + 0.95 * s), (cx + k * 1.3 * s, y, cz + 1.05 * s), (cx + k * 1.45 * s, y, cz + 0.95 * s)], 0.03 * s, dark, c, rseg=5)
        for w in (-1, 0, 1):
            tube("Whisker", [(cx + k * 0.42 * s, y + 0.02, cz - 0.15 * s + w * 0.08 * s), (cx + k * 1.2 * s, y, cz - 0.08 * s + w * 0.2 * s)], 0.022 * s, dark, c, rseg=5)
    ellipsoid("Muzzle", (0.55 * s, 0.1, 0.35 * s), (cx, y - 0.02, cz - 0.25 * s), FUR, c, seg=20, ring=10)
    ellipsoid("Nose", (0.24 * s, 0.1, 0.16 * s), (cx, y + 0.07, cz - 0.05 * s), BLACK, c, seg=16, ring=8)
    tube("Mouth", [(cx - 0.42 * s, y + 0.06, cz - 0.38 * s), (cx - 0.2 * s, y + 0.07, cz - 0.5 * s), (cx, y + 0.07, cz - 0.3 * s), (cx + 0.2 * s, y + 0.07, cz - 0.5 * s), (cx + 0.42 * s, y + 0.06, cz - 0.38 * s)], 0.035 * s, dark, c, rseg=6)


# ------------------------------------------------------------------ SEAL (reference: the whole back is a spotty
# cream seal's head with big eyes, flipper arms, a fish bone and waves on the seat)
def panel_seal():
    c = coll("Panel_seal")
    o = rbox("Head", (5.3, 0.5, 3.3), (0, 0.27, -0.1), FUR, c, r=0.24, n=24)
    arch(o, 0.6, 2.65, 0.4)  # a round head
    fy = surface_y(o)
    stick_spots(o, 22, SPOT, c, rmin=0.08, rmax=0.2, keep=lambda h, n: n.y > 0.4 and (abs(h.x) > 1.7 or h.z > 1.35 or h.z < -1.2), seed=5, name="Spot", thick=0.02)
    seal_face(c, fy - 0.04, 0, 0.05, 0.85)
    for s in (-1, 1):  # the flipper arms at the bottom corners
        f = ellipsoid("Flipper", (0.55, 0.42, 0.8), (s * 2.45, 0.42, -1.25), FUR, c, seg=22, ring=12, rot=(0, s * 0.35, 0))
        stick_spots(f, 4, SPOT, c, rmin=0.06, rmax=0.12, keep=lambda h, n: n.y > 0.3, seed=11 + s, name="Spot", thick=0.02)
    return c


def emblem_seal():
    # (reference banner: a seal face between curling waves, with little fish)
    c = coll("Emblem_seal")
    o = ellipsoid("Head", (1.15, 0.3, 0.85), (0, 0.3, 0), FUR, c, seg=32, ring=16)
    stick_spots(o, 8, SPOT, c, rmin=0.06, rmax=0.12, keep=lambda h, n: n.y > 0.2 and (abs(h.x) > 0.75 or h.z > 0.55), seed=21, name="Spot", thick=0.02)
    seal_face(c, 0.56, 0, 0.0, 0.5)
    for s in (-1, 1):
        pts = []
        for k in range(14):  # a curling wave
            a = k / 13 * math.tau * 0.85
            r = 0.38 - k * 0.022
            pts.append((s * (1.55 + math.cos(a) * r), 0.3, -0.25 + math.sin(a) * r))
        tube("Wave", pts, 0.06, SEAL, c, rseg=6)
        fishbone(c, s * 1.55, 0.36, 0.55, 0.45, 0.0, SEAL)
    return c


def seat_seal():
    c = coll("Seat_seal")
    o = rbox("SeatCush", (5.3, 0.3, 2.4), (0, 0.17, 0), FUR, c, r=0.14, n=20)
    fy = surface_y(o) + 0.01
    stick_spots(o, 10, SPOT, c, rmin=0.07, rmax=0.15, keep=lambda h, n: n.y > 0.7 and abs(h.x) > 1.0, seed=31, name="Spot", thick=0.02)
    fishbone(c, 0.0, fy, 0.0, 1.0, 0.0, SPOT)
    for (x, z) in [(-1.6, -0.6), (1.5, 0.55), (-1.4, 0.6), (1.7, -0.55)]:
        tube("WaveMark", [(x - 0.25, fy, z), (x - 0.12, fy, z + 0.12), (x, fy, z), (x + 0.12, fy, z - 0.12), (x + 0.25, fy, z)], 0.03, SPOT, c, rseg=5)
    return c


# ------------------------------------------------------------------ SPOOKY: coffin cushion + jack-o'-lantern
def skull(c, x, y, z, s):
    ellipsoid("Skull", (0.3 * s, 0.08, 0.27 * s), (x, y, z + 0.05 * s), SKULL, c, seg=16, ring=8)
    rbox("Jaw", (0.32 * s, 0.1, 0.16 * s), (x, y, z - 0.2 * s), SKULL, c, r=0.04 * s, n=3)
    for k in (-1, 1):
        ellipsoid("Socket", (0.08 * s, 0.04, 0.09 * s), (x + k * 0.11 * s, y + 0.07, z + 0.02 * s), BLACK, c, seg=10, ring=5)


def mini_pumpkin(c, x, y, z, s):
    ellipsoid("MiniPumpkin", (0.24 * s, 0.14, 0.2 * s), (x, y, z), PUMPKIN, c, seg=16, ring=8)
    for k in (-1, 1):
        prism("MiniEye", [(x + k * 0.04 * s, z + 0.02 * s), (x + k * 0.14 * s, z + 0.02 * s), (x + k * 0.09 * s, z + 0.1 * s)], 0.03, (0, y + 0.13, 0), GLOW, c, bevel=0.0)
    prism("MiniMouth", [(x - 0.13 * s, z - 0.06 * s), (x + 0.13 * s, z - 0.06 * s), (x, z - 0.13 * s)], 0.03, (0, y + 0.13, 0), GLOW, c, bevel=0.0)


def slime_edge(c, y, xs, top, drips=True, seed=4):
    rnd = random.Random(seed)
    for x in xs:
        z = top(x)
        ellipsoid("Slime", (0.24, 0.3, 0.22), (x, y, z), SLIME, c, seg=12, ring=8)
        if drips and rnd.random() < 0.45:
            L = rnd.uniform(0.3, 0.9)
            tube("Drip", [(x, y + 0.24, z), (x, y + 0.26, z - L * 0.6), (x, y + 0.26, z - L)], 0.09, SLIME, c, rseg=8, taper=[1.2, 0.9, 0.75])
            ellipsoid("DripEnd", (0.09, 0.08, 0.11), (x, y + 0.26, z - L - 0.05), SLIME, c, seg=10, ring=6)


# ------------------------------------------------------------------ SPOOKY (reference: a purple velvet sofa with a
# double-hump back, green slime dripping over the top, bats, skulls, pumpkins, a cobweb)
def panel_spooky():
    c = coll("Panel_spooky")
    def humps(o, z_from, amount):
        for v in o.data.vertices:
            if v.co.z > z_from:
                b = max(math.cos(min(abs(v.co.x - 1.3), 1.3) * math.pi / 2.6), math.cos(min(abs(v.co.x + 1.3), 1.3) * math.pi / 2.6))
                v.co.z += amount * b * min(1, (v.co.z - z_from) / 0.6)
        o.data.update()
    b = rbox("Board", (PW, 0.1, PH), (0, 0.05, 0), BLACK, c, r=0.05, n=20)
    humps(b, 1.0, 0.4)
    o = rbox("Cush", (5.2, 0.42, 3.2), (0, 0.27, 0), CUSH_F, c, r=0.3, n=24)
    humps(o, 0.9, 0.4)
    fy = surface_y(o)
    def top(x):
        b = max(math.cos(min(abs(x - 1.3), 1.3) * math.pi / 2.6), math.cos(min(abs(x + 1.3), 1.3) * math.pi / 2.6))
        return 1.5 + 0.4 * b
    slime_edge(c, fy - 0.12, [x * 0.24 - 2.52 for x in range(22)], top)
    for (x, z, s) in [(-1.7, 0.6, 0.9), (-0.7, 0.2, 0.7), (0.9, 0.55, 0.85), (1.9, -0.1, 0.65), (-1.3, -0.6, 0.6), (0.4, -0.7, 0.7)]:
        bat(c, x, fy - 0.02, z, s)
    skull(c, -0.05, fy - 0.02, -0.15, 1.0)
    mini_pumpkin(c, 1.75, fy - 0.06, -0.95, 1.1)
    mini_pumpkin(c, -2.0, fy - 0.06, -1.0, 0.9)
    # a cobweb in the top-right corner
    o0 = Vector((2.55, fy - 0.02, 1.35))
    spokes = [Vector((-math.cos(a), 0, -math.sin(a))) for a in (0.05, 0.55, 1.05, 1.52)]
    for d in spokes:
        tube("Web", [o0, o0 + d * 0.9], 0.012, WEB, c, rseg=4)
    for r in (0.3, 0.55, 0.8):
        tube("Web", [o0 + d * r for d in spokes], 0.01, WEB, c, rseg=4)
    return c


def seat_spooky():
    c = coll("Seat_spooky")
    o = rbox("SeatCush", (5.3, 0.32, 2.4), (0, 0.18, 0), CUSH_F, c, r=0.15, n=20)
    fy = surface_y(o) - 0.04
    for i, x in enumerate([-2.0, -1.0, 0.0, 1.0, 2.0]):
        for j, z in enumerate([-0.5, 0.5]):
            if (i + j) % 2 == 0:
                mini_pumpkin(c, x, fy, z, 1.0)
            else:
                # a little black cat sitting
                prism("Cat", [(x - 0.15, z - 0.22), (x + 0.15, z - 0.22), (x + 0.12, z + 0.05), (x + 0.14, z + 0.22), (x + 0.06, z + 0.12), (x - 0.06, z + 0.12), (x - 0.14, z + 0.22), (x - 0.12, z + 0.05)], 0.05, (0, fy + 0.04, 0), BLACK, c, bevel=0.0)
                ellipsoid("CatEye", (0.025, 0.02, 0.02), (x - 0.05, fy + 0.07, z + 0.08), GLOW, c, seg=8, ring=4)
                ellipsoid("CatEye", (0.025, 0.02, 0.02), (x + 0.05, fy + 0.07, z + 0.08), GLOW, c, seg=8, ring=4)
    return c


def emblem_spooky():
    c = coll("Emblem_spooky")
    o = ellipsoid("Pumpkin", (1.0, 0.55, 0.78), (0, 0.55, -0.1), PUMPKIN, c, seg=48, ring=24)
    ctr = Vector((0, 0.55, -0.1))
    for v in o.data.vertices:  # ribs
        d = v.co - ctr
        a = math.atan2(d.y, d.x)
        k = 1 - 0.07 * (0.5 + 0.5 * math.cos(a * 8))
        v.co = ctr + Vector((d.x * k, d.y * k, d.z))
    o.data.update()
    tube("Stem", [(0, 0.55, 0.6), (0.05, 0.55, 0.85), (0.18, 0.55, 0.98)], 0.1, STEM, c, rseg=8, taper=[1.2, 1.0, 0.8])
    for s in (-1, 1):
        prism("EyeHole", [(s * 0.2, 0.05), (s * 0.55, 0.05), (s * 0.38, 0.38)], 0.08, (0, 1.08, 0), GLOW, c, bevel=0.0)
    prism("NoseHole", [(-0.1, -0.12), (0.1, -0.12), (0.0, 0.05)], 0.08, (0, 1.1, 0), GLOW, c, bevel=0.0)
    mouth = [(-0.6, -0.3), (-0.4, -0.38), (-0.3, -0.3), (-0.15, -0.42), (0.0, -0.32), (0.15, -0.42), (0.3, -0.3), (0.4, -0.38), (0.6, -0.3), (0.45, -0.6), (0.0, -0.7), (-0.45, -0.6)]
    prism("Mouth", mouth, 0.08, (0, 1.07, 0), GLOW, c, bevel=0.0)
    return c


models = [panel_parlor(), emblem_parlor(), seat_parlor(), panel_cat(), emblem_cat(), seat_cat(), panel_seal(), emblem_seal(), seat_seal(), panel_spooky(), emblem_spooky(), seat_spooky()]
for cl in models:
    for o in cl.objects:
        o.hide_viewport = False
        o.hide_render = False
bpy.context.view_layer.update()

# preview: panels in a row with their emblem in front of each
sc = bpy.context.scene
offs = []
for i, cl in enumerate(models):
    ox = (i // 3) * 6.6 - 9.9
    oz = (0, -3.6, -6.6)[i % 3]
    offs.append((ox, oz))
    for o in cl.objects:
        o.location.x += ox
        o.location.z += oz
cam = bpy.data.objects["Camera"]
sc.camera = cam
cam.location = (3, 26, 4)
cam.rotation_euler = (Vector((0, 0, -2.6)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 28
sc.render.resolution_x, sc.render.resolution_y = 1500, 1000
sc.render.film_transparent = False
for o in bpy.data.objects:
    if o.type == 'LIGHT':
        o.hide_render = o.name not in ("KeyLight", "FillLight")
k = bpy.data.objects.get("KeyLight")
if k:
    k.location = (6, 20, 12)
    k.rotation_euler = (Vector((0, 0, 0)) - k.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = W + r"\prev_themeart.png"
info = {}
try:
    bpy.ops.render.render(write_still=True)
    info["render"] = "ok"
except Exception as e:
    info["render"] = str(e)[:200]
for (ox, oz), cl in zip(offs, models):
    for o in cl.objects:
        o.location.x -= ox
        o.location.z -= oz
bpy.context.view_layer.update()

for cl in models:
    info[cl.name] = [(p[0], p[2]) for p in export(cl.name, W + "\\" + cl.name + ".json")]

ex = bpy.data.collections.get("ExportThemeArt") or bpy.data.collections.new("ExportThemeArt")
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
        # split multi-material objects (the beach ball) per material
        for mi, slot in enumerate(o.material_slots):
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != mi], context='FACES')
            part = bpy.data.meshes.new("tmp")
            bm.to_mesh(part)
            bm.free()
            if len(part.polygons):
                groups.setdefault(slot.material.name, []).append(part)
    for mname, meshes in groups.items():
        bm = bmesh.new()
        for me in meshes:
            bm.from_mesh(me)
        for f in bm.faces:
            f.material_index = 0
        nm = cl.name + "__" + mname
        me = bpy.data.meshes.new(nm)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(nm, me)
        o.data.materials.clear()
        o.data.materials.append(bpy.data.materials[mname])
        ex.objects.link(o)
for o in bpy.context.view_layer.objects:
    o.select_set(False)
for o in ex.objects:
    o.hide_viewport = False
    o.select_set(True)
bpy.context.view_layer.objects.active = ex.objects[0]
bpy.ops.export_scene.fbx(filepath=W + r"\ThemeArt.fbx", use_selection=True, object_types={'MESH'}, apply_unit_scale=True, axis_forward='-Z', axis_up='Y', mesh_smooth_type='OFF', bake_space_transform=True)
for o in ex.objects:
    o.hide_viewport = True
    o.hide_render = True
for cl in models:
    for o in cl.objects:
        o.hide_viewport = True
        o.hide_render = True
bpy.ops.wm.save_mainfile()
print("RESULT " + json.dumps(info))
