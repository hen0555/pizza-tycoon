# Pizza Tycoon V6 thumbnail: the round pizzeria with its striped awning and giant slice sign,
# three Slice Pups in front, gold coins, and a chunky 3D "PIZZA TYCOON" title with a "V6" badge.
# Run: blender --background ThemedFurniture.blend --python thumbnail_v6.py
import os
import bpy, math, random
from mathutils import Vector
W = os.path.dirname(os.path.abspath(__file__))  # this folder
exec(open(W + r"\blib.py").read())

# hide everything that's already in the file except the Slice Pup (we copy it)
for c in bpy.data.collections:
    for o in c.objects:
        o.hide_render = True
        o.hide_viewport = True

c = coll("ThumbV6")
for o in list(c.objects):
    bpy.data.objects.remove(o, do_unlink=True)


def M(name, rgb, rough=0.5, metal=0.0, emit=0.0):
    return mat("TV6_" + name, rgb, "SmoothPlastic", rough=rough, metal=metal, emit=emit)


GRASS = M("Grass", (96, 196, 80), 0.8)
PATH = M("Path", (236, 214, 170), 0.8)
WALL = M("Wall", (250, 236, 210), 0.6)
STONE = M("Stone", (200, 190, 176), 0.8)
ROOF = M("Roof", (64, 60, 72), 0.5)
RED = M("Red", (226, 52, 44), 0.4)
WHITE = M("White", (250, 248, 244), 0.4)
GLASS = M("Glass", (150, 215, 255), 0.05, emit=0.4)
GOLD = M("Gold", (255, 196, 40), 0.25, metal=0.8)
CRUST = M("Crust", (232, 170, 84), 0.6)
CHEESE = M("Cheese", (255, 210, 80), 0.4)
SAUCE = M("Sauce", (200, 46, 34), 0.4)
PEPP = M("Pep", (170, 34, 30), 0.4)
WOOD = M("Wood", (150, 98, 58), 0.7)
TREE = M("Tree", (70, 170, 70), 0.8)
TITLE = M("Title", (255, 214, 48), 0.3, emit=0.15)
TITLE_EDGE = M("TitleEdge", (176, 44, 26), 0.4)
V6 = M("V6", (255, 255, 255), 0.3, emit=0.2)
V6BG = M("V6bg", (60, 140, 255), 0.35)

# ground + path
cyl("Ground", 90, 0.4, (0, 0, -0.2), GRASS, c, seg=64, bevel=0)
rbox("Path", (8, 40, 0.1), (0, 22, 0.05), PATH, c, r=0.04, n=1)

# the round shop
R = 13
cyl("Base", R + 1.2, 0.8, (0, 0, 0.4), STONE, c, seg=64, bevel=0.1)
cyl("Walls", R, 9, (0, 0, 5.3), WALL, c, seg=64, bevel=0.1)
for k in range(10):  # big round windows along the front
    a = math.radians(-60 + k * 13.3)
    if abs(k - 4.5) < 0.6:
        continue
    pos = (math.sin(a) * (R + 0.05), math.cos(a) * (R + 0.05), 5.5)
    o = rbox("Window", (2.4, 0.3, 3.6), pos, GLASS, c, r=0.3, n=3)
    o.rotation_euler = (0, 0, -a)
# door
o = rbox("Door", (4, 0.4, 6.2), (0, R + 0.1, 4.0), WOOD, c, r=0.2, n=2)
rbox("DoorGlass", (2.8, 0.45, 3.4), (0, R + 0.2, 5.0), GLASS, c, r=0.2, n=2)
# a red + white striped band round the top of the wall
for k in range(56):
    a = k / 56 * math.tau
    m = RED if k % 2 == 0 else WHITE
    o = rbox("Awning", (1.5, 0.5, 2.2), (math.sin(a) * (R + 0.25), math.cos(a) * (R + 0.25), 8.6), m, c, r=0.05, n=1)
    o.rotation_euler = (0, 0, -a)# roof dome + trim
cyl("RoofTrim", R + 0.6, 0.8, (0, 0, 10.2), RED, c, seg=64, bevel=0.1)
ellipsoid("Roof", (R, R, 3.2), (0, 0, 10.4), ROOF, c, seg=48, ring=16)

# the giant pizza slice sign on the roof (a wedge + crust + pepperoni)
def slice_sign(origin, scale):
    x, y, z = origin
    pts = [(-3 * scale, z + 9 * scale), (3 * scale, z + 9 * scale), (0, z)]
    prism("Slice", pts, 1.0 * scale, (x, y, 0), CHEESE, c, plane='XZ', bevel=0.1)
    o = cyl("SliceCrust", 0.75 * scale, 7 * scale, (x, y, z + 9.2 * scale), CRUST, c, seg=20, axis='X', bevel=0.1)
    for (px, pz) in [(-1.2, 6.8), (1.1, 6.4), (0, 3.8), (-0.4, 1.8)]:
        cyl("SlicePep", 0.6 * scale, 0.2, (x + px * scale, y + 0.6 * scale, z + pz * scale), PEPP, c, seg=18, axis='Y', bevel=0.04)


slice_sign((0, 0, 12.6), 1.0)

# trees round the back
random.seed(3)
for k in range(9):
    a = math.radians(110 + k * 18)
    d = random.uniform(24, 34)
    x, y = math.cos(a) * d, math.sin(a) * d - 6
    cyl("Trunk", 0.6, 4, (x, y, 2), WOOD, c, seg=10, bevel=0)
    ellipsoid("Leaves", (3.4, 3.4, 3.8), (x, y, 6.2), TREE, c, seg=16, ring=10)

# three Slice Pups in front (copied from the SlicePup collection), each recoloured
src = bpy.data.collections.get("SlicePup")
PUPS = [
    ((-6.5, 26, 0), 1.9, 25, None),
    ((0, 29, 0), 2.3, 0, None),
    ((6.5, 26, 0), 1.9, -25, (95, 200, 60)),  # a green "Verity" pup
]
if src:
    for (pos, s, yaw, crust) in PUPS:
        for o in src.objects:
            n = o.copy()
            n.data = o.data.copy()
            if crust and n.material_slots and n.material_slots[0].material and n.material_slots[0].material.name in ("Crust", "Paw"):
                n.data.materials[0] = M("PupGreen", crust, 0.6)
            n.hide_render = False
            n.hide_viewport = False
            c.objects.link(n)
            n.location = Vector(pos) + Vector((o.location.x * s, o.location.y * s, o.location.z * s))
            n.scale = (o.scale.x * s, o.scale.y * s, o.scale.z * s)
            # turn round the pup's own origin (the pups face +Y = toward the camera)
            rel = n.location - Vector(pos)
            ang = math.radians(yaw)
            n.location = Vector(pos) + Vector((rel.x * math.cos(ang) - rel.y * math.sin(ang), rel.x * math.sin(ang) + rel.y * math.cos(ang), rel.z))
            n.rotation_euler = (o.rotation_euler.x, o.rotation_euler.y, o.rotation_euler.z + ang)

# coins flying about
for k in range(16):
    x = random.uniform(-16, 16)
    y = random.uniform(18, 34)
    z = random.uniform(1.5, 12)
    o = cyl("Coin", 0.9, 0.22, (x, y, z), GOLD, c, seg=20, axis='Y', bevel=0.05)
    o.rotation_euler = (random.uniform(-0.8, 0.8), 0, random.uniform(-1, 1))

# the title in big chunky 3D letters, and the V6 badge
FONT = None
for f in (r"C:\Windows\Fonts\ariblk.ttf", r"C:\Windows\Fonts\impact.ttf", r"C:\Windows\Fonts\arialbd.ttf"):
    try:
        FONT = bpy.data.fonts.load(f, check_existing=True)
        break
    except Exception:
        pass


def text3d(name, body, loc, size, m_face, m_edge, extrude=0.6, rot=(math.radians(84), 0, 0)):
    cu = bpy.data.curves.new(name, 'FONT')
    cu.body = body
    if FONT:
        cu.font = FONT
    cu.size = size
    cu.extrude = extrude
    cu.bevel_depth = 0.12
    cu.bevel_resolution = 2
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    o = bpy.data.objects.new(name, cu)
    c.objects.link(o)
    o.location = loc
    o.rotation_euler = rot
    o.data.materials.append(m_face)
    o.data.materials.append(m_edge)
    # bevel/extrude sides get the second material
    o.data.bevel_mode = 'ROUND'
    return o


# (the camera looks down -Y, so the text is turned round to face it; +X is on screen LEFT)
FACE = (math.radians(86), 0, math.pi)
t1 = text3d("TitlePizza", "PIZZA", (2.5, 30, 23.2), 7.4, TITLE, TITLE_EDGE, extrude=0.9, rot=(math.radians(86), 0, math.pi + math.radians(-3)))
t2 = text3d("TitleTycoon", "TYCOON", (0.5, 30, 16.6), 6.2, TITLE, TITLE_EDGE, extrude=0.9, rot=(math.radians(86), 0, math.pi + math.radians(2)))
badge = cyl("V6Badge", 3.8, 1.0, (-16.5, 30, 22.5), V6BG, c, seg=40, axis='Y', bevel=0.3)
rbox("TitlePlate", (25, 0.8, 13.5), (1.5, 27.6, 21.0), TITLE_EDGE, c, r=1.2, n=4)  # a red plate behind the title so it pops
badge.rotation_euler = (0, math.radians(-10), 0)
text3d("V6", "V6", (-16.5, 31.3, 21.6), 4.4, V6, V6BG, extrude=0.5, rot=(math.radians(90), math.radians(10), math.pi))

# camera + lights + sky
sc = bpy.context.scene
cam = bpy.data.objects["Camera"]
sc.camera = cam
cam.data.type = 'PERSP'
cam.data.lens = 27
cam.location = (1, 64, 8)
cam.rotation_euler = (Vector((0.5, 10, 15.5)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.resolution_x, sc.render.resolution_y = 1920, 1080
sc.render.film_transparent = False
world = sc.world or bpy.data.worlds.new("World")
sc.world = world
world.use_nodes = True
nt = world.node_tree
bg = nt.nodes.get("Background")
for l in list(bg.inputs["Color"].links):
    nt.links.remove(l)
bg.inputs["Color"].default_value = (0.28, 0.58, 1.0, 1)  # a clear blue sky
bg.inputs["Strength"].default_value = 0.9
sc.view_settings.view_transform = 'Standard'  # punchy cartoon colours (not washed-out filmic)
sc.view_settings.look = 'None'
sc.view_settings.exposure = 0.0
# no haze: drop any world volume, and light it with a bright sun
out = next((n for n in nt.nodes if n.type == 'OUTPUT_WORLD'), None)
if out:
    for l in list(out.inputs["Volume"].links):
        nt.links.remove(l)
sun = bpy.data.objects.get("ThumbSun")
if not sun:
    sun = bpy.data.objects.new("ThumbSun", bpy.data.lights.new("ThumbSun", 'SUN'))
    c.objects.link(sun)
sun.data.energy = 4.5
sun.data.angle = math.radians(8)
sun.rotation_euler = (math.radians(50), 0, math.radians(200))
for o in bpy.data.objects:
    if o.type == 'LIGHT':
        o.hide_render = o.name not in ("FillLight", "ThumbSun")
k = bpy.data.objects.get("KeyLight")
if k:
    k.location = (30, 70, 60)
    k.rotation_euler = (Vector((0, 10, 0)) - k.location).to_track_quat('-Z', 'Y').to_euler()
    k.data.energy = k.data.energy * 1.2 if hasattr(k.data, "energy") else 1
for o in c.objects:
    o.hide_render = False
    o.hide_viewport = False
sc.render.filepath = W + r"\thumbnail_v6.png"
bpy.ops.render.render(write_still=True)
print("RESULT rendered")
