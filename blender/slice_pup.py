# "Slice Pup": a low-poly pizza-slice pet for the egg collection. A thick slice standing on its
# tip (rounded), a puffy crust crown along the top, sauce + melted cheese on the front with drips
# down the sides, pepperoni discs, little green pepper cubes, big glossy eyes with shine dots,
# a happy smile and two stubby paws. Flat colours, one material per part role so Roblox can tint
# each pizza differently (Crust, Sauce, Cheese, Pepperoni, Pepper, Paw ...).
# Front faces +Y, origin at the base (between the paws), 1 unit = 1 stud. Under 2.5K triangles.
# Run: blender --background ThemedFurniture.blend --python slice_pup.py
import os
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
W = os.path.dirname(os.path.abspath(__file__))  # this folder
exec(open(W + r"\blib.py").read())
for c in bpy.data.collections:
    for o in c.objects:
        o.hide_render = True
        o.hide_viewport = True

CRUST = mat("Crust", (214, 160, 84), "SmoothPlastic", rough=0.7)
PAW = mat("Paw", (196, 140, 70), "SmoothPlastic", rough=0.7)
SAUCE = mat("Sauce", (196, 44, 32), "SmoothPlastic", rough=0.4)
CHEESE = mat("Cheese", (255, 206, 70), "SmoothPlastic", rough=0.2)
PEPP = mat("Pepperoni", (165, 30, 30), "SmoothPlastic", rough=0.35)
PEPPER = mat("Pepper", (70, 165, 60), "SmoothPlastic", rough=0.4)
EYE = mat("Eye", (22, 18, 24), "SmoothPlastic", rough=0.05)
SHINE = mat("Shine", (255, 255, 255), "Neon", emit=2)
MOUTH = mat("Mouth", (100, 30, 30), "SmoothPlastic", rough=0.5)
CHEEK = mat("Cheek", (255, 140, 140), "SmoothPlastic", rough=0.6)

c = coll("SlicePup")
TOP, TIP, HALF, DEPTH = 2.35, 0.22, 1.12, 0.62


def slice_shape(name, inset, y0, y1, m, top=TOP, tip=TIP, bevel=0.14):
    """the triangular slice (point down), inset from the outline, from y0 to y1"""
    h = HALF - inset
    b = max(0.0, 0.16 - inset * 0.7)  # a blunt bottom so the paws can tuck under it
    pts = [(-h, top - inset * 0.6), (h, top - inset * 0.6), (b, tip + inset * 1.6), (-b, tip + inset * 1.6)]
    o = prism(name, pts, y1 - y0, (0, (y0 + y1) / 2, 0), m, c, plane='XZ', bevel=0)
    md = o.modifiers.new("round", 'BEVEL')
    md.width = bevel
    md.segments = 2
    md.limit_method = 'ANGLE'
    return o


def cheese_half(z):
    """half-width of the cheese layer at height z (to keep toppings on it)"""
    top, tip = TOP - 0.12, TIP + 0.32
    return (HALF - 0.2) * (z - tip) / (top - tip)


# the dough body, then a sauce layer and a cheese layer on the front
slice_shape("Body", 0.0, -DEPTH / 2, DEPTH / 2, CRUST, bevel=0.2)
slice_shape("SauceLayer", 0.1, DEPTH / 2 - 0.02, DEPTH / 2 + 0.06, SAUCE, bevel=0.05)
slice_shape("CheeseLayer", 0.2, DEPTH / 2 + 0.04, DEPTH / 2 + 0.11, CHEESE, bevel=0.04)
fy = DEPTH / 2 + 0.11  # the front surface

# the puffy crust crown along the top edge
pts = []
for i in range(9):
    t = i / 8
    x = -HALF - 0.05 + t * (2 * HALF + 0.1)
    pts.append((x, 0.02, TOP + 0.05 + math.sin(t * math.pi) * 0.08))
tube("Crown", pts, 0.36, CRUST, c, rseg=10, taper=[0.8, 0.95, 1, 1, 1, 1, 1, 0.95, 0.8])
for (x, y, z) in [(-0.6, -0.05, 0.36), (0.05, -0.05, 0.4), (0.62, -0.05, 0.36), (-0.3, 0.26, 0.24), (0.36, 0.26, 0.26)]:
    ellipsoid("Bubble", (0.15, 0.13, 0.11), (x, y, TOP + z), PAW, c, seg=7, ring=4)

# melted cheese: short fat drips hanging off the slanted edges and over the sauce rim
for (z, s, length) in [(1.95, -1, 0.2), (1.55, 1, 0.26), (1.15, -1, 0.17)]:
    x = s * (cheese_half(z) + 0.04)
    tube("Drip", [(x - s * 0.12, fy - 0.02, z + 0.06), (x, fy - 0.04, z - length * 0.5), (x, fy - 0.06, z - length)], 0.1, CHEESE, c, rseg=6, taper=[1.4, 1.0, 0.8])
    ellipsoid("DripEnd", (0.11, 0.09, 0.12), (x, fy - 0.06, z - length - 0.03), CHEESE, c, seg=7, ring=4)

# pepperoni discs and little green pepper cubes (kept on the cheese, clear of the face)
for (x, z, r) in [(-0.55, 2.0, 0.19), (0.55, 1.98, 0.18), (0.0, 1.0, 0.13)]:
    cyl("Pep", r, 0.08, (x, fy + 0.03, z), PEPP, c, seg=12, axis='Y')
for (x, z) in [(0.24, 2.1), (-0.2, 2.08), (0.16, 0.86), (-0.62, 1.72)]:
    rbox("Pepper", (0.12, 0.08, 0.12), (x, fy + 0.04, z), PEPPER, c, r=0.025, n=1)

# the face: big glossy eyes with shine dots, rosy cheeks, a happy smile
EY = 1.62
for s in (-1, 1):
    ellipsoid("Eye", (0.17, 0.1, 0.2), (s * 0.28, fy + 0.04, EY), EYE, c, seg=10, ring=7)
    ellipsoid("Shine", (0.05, 0.03, 0.05), (s * 0.28 - 0.05, fy + 0.13, EY + 0.08), SHINE, c, seg=6, ring=4)
    ellipsoid("Cheek", (0.08, 0.03, 0.05), (s * 0.36, fy + 0.02, EY - 0.27), CHEEK, c, seg=7, ring=4)
smile = [(-0.16, fy + 0.04, EY - 0.27), (-0.08, fy + 0.05, EY - 0.35), (0.0, fy + 0.05, EY - 0.37), (0.08, fy + 0.05, EY - 0.35), (0.16, fy + 0.04, EY - 0.27)]
tube("Smile", smile, 0.035, MOUTH, c, rseg=6)

# stubby paws hugging the rounded tip (own material so they can waddle)
for s in (-1, 1):
    ellipsoid("Paw", (0.2, 0.27, 0.16), (s * 0.2, 0.08, 0.16), PAW, c, seg=10, ring=6)

for o in c.objects:
    o.hide_viewport = False
    o.hide_render = False
bpy.context.view_layer.update()

# triangle count
dg = bpy.context.evaluated_depsgraph_get()
tris = 0
for o in c.objects:
    me = o.evaluated_get(dg).to_mesh()
    me.calc_loop_triangles()
    tris += len(me.loop_triangles)
    o.evaluated_get(dg).to_mesh_clear()

# a preview from the front-left
sc = bpy.context.scene
cam = bpy.data.objects["Camera"]
sc.camera = cam
cam.data.type = 'PERSP'
cam.data.lens = 55
cam.location = (2.6, 6.5, 2.4)
cam.rotation_euler = (Vector((0, 0, 1.25)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.resolution_x, sc.render.resolution_y = 800, 800
sc.render.film_transparent = False
for o in bpy.data.objects:
    if o.type == 'LIGHT':
        o.hide_render = o.name not in ("KeyLight", "FillLight")
k = bpy.data.objects.get("KeyLight")
if k:
    k.location = (3, 6, 6)
    k.rotation_euler = (Vector((0, 0, 1)) - k.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = W + r"\prev_slicepup.png"
info = {"tris": tris}
try:
    bpy.ops.render.render(write_still=True)
    info["render"] = "ok"
except Exception as e:
    info["render"] = str(e)[:200]

info["json"] = [(p[0], p[2]) for p in export("SlicePup", W + r"\SlicePup.json")]
ex = bpy.data.collections.get("ExportPup") or bpy.data.collections.new("ExportPup")
if ex.name not in bpy.context.scene.collection.children:
    bpy.context.scene.collection.children.link(ex)
for o in list(ex.objects):
    bpy.data.objects.remove(o, do_unlink=True)
groups = {}
for o in c.objects:
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
    me.transform(o.matrix_world)
    groups.setdefault(o.material_slots[0].material.name, []).append(me)
for mname, meshes in groups.items():
    bm = bmesh.new()
    for me in meshes:
        bm.from_mesh(me)
    nm = "SlicePup__" + mname
    me = bpy.data.meshes.new(nm)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(nm, me)
    o.data.materials.append(bpy.data.materials[mname])
    ex.objects.link(o)
for o in bpy.context.view_layer.objects:
    o.select_set(False)
for o in ex.objects:
    o.hide_viewport = False
    o.select_set(True)
bpy.context.view_layer.objects.active = ex.objects[0]
bpy.ops.export_scene.fbx(filepath=W + r"\SlicePup.fbx", use_selection=True, object_types={'MESH'}, global_scale=1.0, apply_unit_scale=True, axis_forward='-Z', axis_up='Y', mesh_smooth_type='OFF', bake_space_transform=True)
for o in ex.objects:
    o.hide_viewport = True
    o.hide_render = True
for o in c.objects:
    o.hide_viewport = True
    o.hide_render = True
bpy.ops.wm.save_mainfile()
print("RESULT " + json.dumps(info))
