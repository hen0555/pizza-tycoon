# Builds the four themed chairs (run inside Blender after exec'ing blib.py).
import bpy, math, random
from mathutils import Vector

def spline(P, per=6):
    P = [Vector(p) for p in P]; out = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-1]); return out

# ------------------------------------------------ 5: leather club chair (parlor)
c = coll("Chair5")
LEATHER = mat("Leather_Brown", (128, 70, 38), "Leather", rough=0.45, collide=True)
SEATL = mat("Leather_Seat", (150, 86, 48), "Leather", rough=0.45, collide=True)
WOOD = mat("Wood_Dark", (78, 46, 26), "Wood", rough=0.5)
BRASS = mat("Brass", (220, 175, 85), "Metal", rough=0.3, metal=0.8)
rbox("Base", (2.3, 2.0, 0.75), (0, 0.05, 1.0), LEATHER, c, r=0.12, n=4)
rbox("Skirt", (2.38, 2.08, 0.16), (0, 0.05, 0.62), WOOD, c, r=0.05, n=2)
for lx in (-0.95, 0.95):
    for ly in (-0.78, 0.88):
        lathe("Leg", [(0.07, 0), (0.12, 0.05), (0.14, 0.14), (0.09, 0.3), (0.13, 0.44), (0.15, 0.55)], (lx, ly, 0), WOOD, c, seg=12)
rbox("Cushion", (1.66, 1.62, 0.36), (0, 0.26, 1.53), SEATL, c, r=0.16, n=5)
back = rbox("Back", (2.3, 0.55, 2.3), (0, -0.78, 2.55), LEATHER, c, r=0.2, n=16)
rows = [(2.0, (-0.6, 0, 0.6)), (2.45, (-0.3, 0.3)), (2.9, (-0.6, 0, 0.6)), (3.35, (-0.3, 0.3))]
pts = [(x, z) for z, xs in rows for x in xs]
tuft(back, +1, pts, depth=0.14, rad=0.15, puff=0.03)
arch(back, 0.35, 1.15, 3.2)
for (x, z) in pts:
    dz = 0.35 * (1 - (x / 1.15) ** 2) * min(1, max(0, (z - 3.2) / 0.6)) if z > 3.2 else 0
    ellipsoid("Button", (0.055, 0.035, 0.055), (x, -0.6, z + dz), BRASS, c, seg=8, ring=5)
for ax in (-1, 1):
    cyl("ArmRoll", 0.3, 2.0, (ax * 1.0, 0.1, 1.95), LEATHER, c, seg=18, axis='Y', bevel=0.12)
    rbox("ArmPanel", (0.44, 2.0, 0.7), (ax * 1.0, 0.1, 1.55), LEATHER, c, r=0.1, n=3)
    for k in range(6):
        a = k / 6 * math.tau
        ellipsoid("Nail", (0.04, 0.025, 0.04), (ax * 1.0 + math.cos(a) * 0.2, 1.115, 1.95 + math.sin(a) * 0.2), BRASS, c, seg=6, ring=4)
xs = [(-1.05 + 2.1 * i / 14) for i in range(15)]
tube("Crest", [(x, -0.78, 3.66 + 0.29 * (1 - (x / 1.15) ** 2)) for x in xs], 0.075, WOOD, c, rseg=8)

# ------------------------------------------------ 6: calico cat chair
c = coll("Chair6")
CREAM = mat("Cat_Cream", (250, 238, 218), "Fabric", rough=0.9, collide=True)
ORANGE = mat("Cat_Orange", (232, 150, 70), "Fabric", rough=0.9)
BLACKF = mat("Cat_Black", (62, 56, 60), "Fabric", rough=0.9)
PINK = mat("Cat_Pink", (245, 168, 178), "SmoothPlastic", rough=0.6)
PAW = mat("Cat_Paw", (150, 98, 72), "SmoothPlastic", rough=0.6)
LWOOD = mat("Wood_Light", (222, 188, 138), "Wood", rough=0.6)
for lx in (-0.82, 0.82):
    for ly in (-0.7, 0.75):
        lathe("Leg", [(0.13, 0), (0.15, 0.06), (0.15, 0.9), (0.17, 1.0)], (lx, ly, 0), LWOOD, c, seg=10)
rbox("Frame", (2.2, 1.95, 0.3), (0, 0.02, 1.12), LWOOD, c, r=0.1, n=3)
seat = rbox("Seat", (2.2, 1.95, 0.62), (0, 0.05, 1.56), CREAM, c, r=0.28, n=16)
paint(seat, [ORANGE, BLACKF], blob_rule([((-0.75, 0.85, 1.8), 0.62, 2), ((0.6, 0.15, 1.95), 0.48, 1)]))
back = rbox("Back", (2.2, 0.7, 2.25), (0, -0.72, 2.97), CREAM, c, r=0.42, n=18)
pts = [(x, z) for z, xs in ((2.4, (-0.55, 0, 0.55)), (2.85, (-0.28, 0.28)), (3.3, (-0.55, 0, 0.55))) for x in xs]
tuft(back, +1, pts, depth=0.16, rad=0.17, puff=0.06)
arch(back, 0.12, 1.1, 3.4)
paint(back, [ORANGE, BLACKF], blob_rule([((-0.7, -0.5, 3.7), 0.6, 1), ((0.95, -0.5, 2.3), 0.52, 2), ((0.45, -1.1, 3.7), 0.45, 1), ((-0.5, -1.1, 2.4), 0.4, 2)]))
for (x, z) in pts:
    y = -0.47
    ellipsoid("PawPad", (0.1, 0.04, 0.08), (x, y, z - 0.035), PAW, c, seg=10, ring=5)
    for tx, tz in ((-0.095, 0.085), (0, 0.12), (0.095, 0.085)):
        ellipsoid("PawToe", (0.038, 0.035, 0.042), (x + tx, y - 0.005, z + tz), PAW, c, seg=6, ring=4)
for ax, m in ((-1, BLACKF), (1, ORANGE)):
    prism("Ear", [(-0.42, 0), (0.42, 0), (0.08 * ax, 0.78)], 0.38, (ax * 0.62, -0.72, 3.82), m, c, bevel=0.13)
    prism("EarInner", [(-0.24, 0.07), (0.24, 0.07), (0.06 * ax, 0.52)], 0.04, (ax * 0.62, -0.525, 3.86), PINK, c, bevel=0.0)
tail = spline([(0.55, -1.12, 1.95), (1.0, -1.25, 2.2), (1.3, -1.25, 2.7), (1.35, -1.2, 3.2), (1.2, -1.15, 3.55), (1.0, -1.1, 3.6), (0.95, -1.08, 3.42)], 4)
n = len(tail)
tube("Tail", tail, 0.15, ORANGE, c, rseg=10, taper=[1 - 0.35 * i / (n - 1) for i in range(n)])

# ------------------------------------------------ 7: seal chair
c = coll("Chair7")
WHITE = mat("Seal_White", (240, 236, 228), "Fabric", rough=0.9, collide=True)
SPOT = mat("Seal_Spot", (168, 164, 160), "Fabric", rough=0.9)
DARK = mat("Seal_Dark", (42, 38, 40), "SmoothPlastic", rough=0.3)
SHINE = mat("Seal_Shine", (255, 255, 255), "SmoothPlastic", rough=0.3)
PINKS = mat("Seal_Pink", (246, 178, 178), "SmoothPlastic", rough=0.6)
LEG = mat("Seal_Leg", (205, 200, 192), "SmoothPlastic", rough=0.6)
for lx in (-0.85, 0.85):
    for ly in (-0.7, 0.75):
        lathe("Leg", [(0.2, 0), (0.24, 0.05), (0.24, 0.32), (0.2, 0.42)], (lx, ly, 0), LEG, c, seg=12)
body = rbox("Body", (2.4, 2.1, 1.1), (0, 0.05, 0.92), WHITE, c, r=0.48, n=8)
rbox("Seat", (1.78, 1.55, 0.32), (0, 0.32, 1.58), WHITE, c, r=0.15, n=5)
head = ellipsoid("Head", (1.22, 0.52, 1.18), (0, -0.78, 2.8), WHITE, c, seg=32, ring=20)
for ex in (-0.42, 0.42):
    ellipsoid("Eye", (0.17, 0.08, 0.2), (ex, -0.315, 3.1), DARK, c, seg=14, ring=8)
    ellipsoid("EyeShine", (0.05, 0.03, 0.05), (ex + 0.06, -0.245, 3.19), SHINE, c, seg=8, ring=4)
    ellipsoid("Cheek", (0.14, 0.03, 0.08), (ex * 1.5, -0.33, 2.75), PINKS, c, seg=10, ring=5)
for mx in (-0.13, 0.13):
    ellipsoid("Muzzle", (0.17, 0.1, 0.13), (mx, -0.26, 2.68), WHITE, c, seg=12, ring=7)
ellipsoid("Nose", (0.14, 0.08, 0.095), (0, -0.215, 2.83), DARK, c, seg=12, ring=7)
for sx in (-1, 1):
    for dz in (0.0, -0.08):
        tube("Whisker", [(sx * 0.27, -0.2, 2.71 + dz), (sx * 0.45, -0.24, 2.74 + dz * 1.5), (sx * 0.62, -0.27, 2.78 + dz * 2)], 0.016, DARK, c, rseg=4)
fls = []
for ax in (-1, 1):
    fls.append(ellipsoid("Flipper", (0.3, 0.9, 0.2), (ax * 1.17, 0.15, 1.68), WHITE, c, seg=16, ring=10, rot=(0.15, ax * 0.45, 0)))
for tx in (-0.25, 0.25):
    ellipsoid("TailFlip", (0.28, 0.35, 0.1), (tx, -1.3, 0.7), LEG, c, seg=12, ring=6, rot=(0.5, tx * 1.6, 0))
bpy.context.view_layer.update()
stick_spots(head, 16, SPOT, c, keep=lambda h, n: not (abs(h.x) < 0.8 and 2.25 < h.z < 3.45 and n.y > 0.2), seed=3)
stick_spots(body, 14, SPOT, c, keep=lambda h, n: n.z > -0.4 and not (n.z > 0.7 and abs(h.x) < 1.0), seed=5)
for i, f in enumerate(fls):
    stick_spots(f, 3, SPOT, c, rmin=0.07, rmax=0.11, keep=lambda h, n: n.z > 0, seed=9 + i)

# ------------------------------------------------ 8: coffin chair (spooky)
c = coll("Chair8")
PURPLE = mat("Spooky_Purple", (112, 62, 150), "Fabric", rough=0.85, collide=True)
PURPLED = mat("Spooky_PurpleDark", (66, 34, 92), "Fabric", rough=0.85)
WOODD = mat("Spooky_Wood", (52, 36, 34), "Wood", rough=0.6, collide=True)
SLIME = mat("Spooky_Slime", (125, 210, 70), "SmoothPlastic", rough=0.15)
PUMP = mat("Spooky_Pumpkin", (255, 140, 30), "Neon", rough=0.4, emit=2.0)
BAT = mat("Spooky_Bat", (28, 22, 34), "SmoothPlastic", rough=0.5)
def hw(z):
    if z <= 3.55:
        t = max(0, min(1, (z - 1.85) / 1.7)); return 0.6 + 0.45 * t
    t = max(0, min(1, (z - 3.55) / 1.0)); return 1.05 - 0.35 * t
def coffin(o, inset, half):
    for v in o.data.vertices:
        v.co.x *= (hw(v.co.z) + inset) / half
    o.data.update()
for lx in (-0.85, 0.85):
    for ly in (-0.7, 0.75):
        lathe("Leg", [(0.12, 0), (0.16, 0.05), (0.15, 0.14), (0.09, 0.3), (0.11, 0.8), (0.15, 1.05)], (lx, ly, 0), WOODD, c, seg=10)
rbox("SeatFrame", (2.25, 1.98, 0.28), (0, 0.02, 1.18), WOODD, c, r=0.07, n=2)
rbox("Seat", (2.1, 1.85, 0.46), (0, 0.06, 1.55), PURPLE, c, r=0.2, n=5)
fr = rbox("CoffinFrame", (2.3, 0.42, 2.95), (0, -0.82, 3.2), WOODD, c, r=0.08, n=8)
coffin(fr, 0.12, 1.15)
pn = rbox("CoffinPad", (2.1, 0.3, 2.6), (0, -0.62, 3.2), PURPLE, c, r=0.13, n=16)
pts = [(-0.33, 2.35), (0.33, 2.35), (0, 2.7), (-0.55, 3.05), (0.55, 3.05), (0, 3.4)]
tuft(pn, +1, pts, depth=0.12, rad=0.15, puff=0.03)
coffin(pn, -0.1, 1.05)
for (x, z) in pts:
    ellipsoid("Button", (0.055, 0.035, 0.055), (x * (hw(z) - 0.1) / 1.05, -0.57, z), PURPLED, c, seg=8, ring=5)
top = rbox("SlimeTop", (1.6, 0.62, 0.22), (0, -0.78, 4.66), SLIME, c, r=0.1, n=8)
for v in top.data.vertices:
    v.co.x *= (hw(4.55) + 0.1) / 0.8
    v.co.z += 0.05 * math.sin(v.co.x * 7)
top.data.update()
for (x, zb, r) in ((-0.55, 4.05, 0.075), (-0.2, 3.75, 0.07), (0.15, 4.2, 0.06), (0.48, 3.9, 0.075), (0.72, 4.35, 0.06)):
    tube("Drip", [(x, -0.47, 4.62), (x, -0.44, 4.45), (x, -0.43, zb + 0.1)], r, SLIME, c, rseg=8, taper=[1.3, 1.0, 0.85])
    ellipsoid("DripBulb", (r * 1.3, r * 1.1, r * 1.5), (x, -0.43, zb), SLIME, c, seg=10, ring=6)
for (x, zb) in ((-0.9, 3.4), (0.95, 3.2)):
    tube("SideDrip", [(x, -0.82, 4.6), (x * 1.12, -0.82, 4.2), (x * 1.18, -0.8, zb + 0.08)], 0.07, SLIME, c, rseg=8, taper=[1.2, 1, 0.85])
    ellipsoid("DripBulb", (0.09, 0.08, 0.11), (x * 1.18, -0.8, zb), SLIME, c, seg=10, ring=6)
bat = [(-0.36, 0.02), (-0.27, 0.11), (-0.17, 0.05), (-0.09, 0.12), (-0.05, 0.07), (-0.03, 0.13), (0, 0.09), (0.03, 0.13), (0.05, 0.07), (0.09, 0.12), (0.17, 0.05), (0.27, 0.11), (0.36, 0.02), (0.24, -0.02), (0.16, -0.08), (0.08, -0.03), (0, -0.09), (-0.08, -0.03), (-0.16, -0.08), (-0.24, -0.02)]
for (bx, bz, s) in ((-0.38, 3.85, 1.6), (0.36, 3.6, 1.3)):
    prism("Bat", [(x * s + bx, z * s + bz) for x, z in bat], 0.03, (0, -0.41, 0), BAT, c, bevel=0.0)
for px in (-0.6, 0, 0.6):
    lathe("Pumpkin", [(0.0, -0.09), (0.09, -0.08), (0.12, 0), (0.09, 0.08), (0.0, 0.09)], (px, 0.99, 1.55), PUMP, c, seg=10, axis='Y')

for name in ("Chair5", "Chair6", "Chair7", "Chair8"):
    uv_all(bpy.data.collections[name])
