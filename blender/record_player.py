# The floor-4 "jukebox" redone as a vinyl corner: a white cube shelf (records in the left cubby, a warm
# glowing poster in the right one), a layered bamboo plinth, a white turntable deck on little feet,
# the black platter and record (own materials so Roblox can spin them) and a tonearm.
# One collection "RecordPlayer", centred on x/y, standing on z = 0, front facing +Y. 1 unit = 1 stud.
# Run: blender --background ThemedFurniture.blend --python record_player.py
import os
import bpy, bmesh, math, json, random
from mathutils import Vector, Matrix
W = os.path.dirname(os.path.abspath(__file__))  # this folder
exec(open(W + r"\blib.py").read())
for c in bpy.data.collections:
    for o in c.objects:
        o.hide_render = True
        o.hide_viewport = True

WHITE = mat("RP_White", (238, 238, 236), "SmoothPlastic", rough=0.45)
SHADE = mat("RP_Inside", (214, 212, 208), "SmoothPlastic", rough=0.6)
BAMBOO = mat("RP_Bamboo", (214, 178, 120), "Wood", rough=0.6)
BAMBOO_D = mat("RP_BambooDark", (178, 138, 84), "Wood", rough=0.6)
VINYL = mat("RP_Vinyl", (22, 22, 24), "SmoothPlastic", rough=0.15)
GROOVE = mat("RP_Groove", (48, 48, 52), "SmoothPlastic", rough=0.2)
LABEL = mat("RP_Label", (214, 70, 60), "SmoothPlastic", rough=0.5)
METAL = mat("RP_Metal", (190, 194, 200), "SmoothPlastic", rough=0.2, metal=0.9)
BLACK = mat("RP_Black", (34, 34, 36), "SmoothPlastic", rough=0.4)
GLOW = mat("RP_Glow", (255, 196, 128), "SmoothPlastic", rough=0.8)
SLEEVES = [mat("RP_Sleeve%d" % i, rgb, "SmoothPlastic", rough=0.6) for i, rgb in enumerate([(230, 120, 140), (90, 150, 220), (240, 200, 90), (120, 190, 140), (70, 60, 80)])]

c = coll("RecordPlayer")
CW, CD, CH = 4.4, 3.0, 3.3  # the cube shelf
T = 0.16                    # board thickness

# the shelf: top, bottom, sides, back, middle divider; open at the front
rbox("ShelfTop", (CW, CD, T), (0, 0, CH - T / 2), WHITE, c, r=0.03, n=2)
rbox("ShelfBottom", (CW, CD, T), (0, 0, 0.12 + T / 2), WHITE, c, r=0.03, n=2)
for s in (-1, 1):
    rbox("ShelfSide", (T, CD, CH - 0.12), (s * (CW / 2 - T / 2), 0, 0.12 + (CH - 0.12) / 2), WHITE, c, r=0.03, n=2)
    rbox("Foot", (0.3, 0.3, 0.14), (s * (CW / 2 - 0.3), CD / 2 - 0.3, 0.07), SHADE, c, r=0.02, n=1)
    rbox("Foot", (0.3, 0.3, 0.14), (s * (CW / 2 - 0.3), -CD / 2 + 0.3, 0.07), SHADE, c, r=0.02, n=1)
rbox("ShelfBack", (CW - 2 * T, 0.08, CH - 0.12 - 2 * T), (0, -CD / 2 + 0.06, 0.12 + CH / 2), SHADE, c, r=0.01, n=1)
rbox("Divider", (T, CD - 0.1, CH - 0.12 - 2 * T), (0, -0.05, 0.12 + CH / 2), WHITE, c, r=0.02, n=1)
inner_bottom = 0.12 + T
inner_h = CH - 0.12 - 2 * T

# left cubby: a row of record sleeves, slightly leaning
rnd = random.Random(4)
x = -CW / 2 + T + 0.12
while x < -T / 2 - 0.12:
    h = inner_h * rnd.uniform(0.86, 0.94)
    lean = rnd.uniform(-4, 4)
    o = rbox("Sleeve", (0.07, h * 0.98, h), (x, -0.1, inner_bottom + h / 2), SLEEVES[rnd.randrange(len(SLEEVES))], c, r=0.008, n=1)
    o.rotation_euler = (0, math.radians(lean), 0)
    x += rnd.uniform(0.1, 0.14)

# right cubby: a warm glowing poster panel and one framed record sleeve leaning in front of it
rbox("GlowPanel", (CW / 2 - T - 0.25, 0.04, inner_h - 0.25), (CW / 4, -CD / 2 + 0.14, inner_bottom + inner_h / 2), GLOW, c, r=0.01, n=1)
o = rbox("FrontSleeve", (1.25, 0.06, 1.25), (CW / 4 + 0.15, 0.55, inner_bottom + 0.66), SLEEVES[0], c, r=0.01, n=1)
o.rotation_euler = (math.radians(-12), 0, 0)
cyl("SleeveDisc", 0.44, 0.02, (CW / 4 + 0.15, 0.62, inner_bottom + 0.7), VINYL, c, seg=20, axis='Y', bevel=0)

# the bamboo plinth: three layers, the middle one darker so it reads as laminated strips
top = CH
for i, (h, m) in enumerate([(0.12, BAMBOO), (0.1, BAMBOO_D), (0.12, BAMBOO)]):
    rbox("Plinth", (3.2, 2.4, h), (0, 0.05, top + h / 2), m, c, r=0.02, n=1)
    top += h
for s in (-1, 1):  # little brass adjustment feet poking out
    for t in (-1, 1):
        cyl("PlinthFoot", 0.07, 0.12, (s * 1.45, 0.05 + t * 1.05, CH + 0.06), METAL, c, seg=10, bevel=0)

# the turntable deck on four feet
deck_z = top + 0.16
for s in (-1, 1):
    for t in (-1, 1):
        cyl("DeckFoot", 0.16, 0.16, (s * 1.1, 0.05 + t * 0.75, top + 0.08), BLACK, c, seg=14, bevel=0.02)
rbox("Deck", (2.9, 2.05, 0.24), (0, 0.05, deck_z + 0.12), WHITE, c, r=0.05, n=2)
deck_top = deck_z + 0.24

# platter + record (centred on the spindle so they can spin in place)
PX, PY = -0.3, 0.12
cyl("Platter", 0.86, 0.1, (PX, PY, deck_top + 0.05), BLACK, c, seg=32, bevel=0.02)
cyl("Record", 0.84, 0.03, (PX, PY, deck_top + 0.115), VINYL, c, seg=32, bevel=0)
for r in (0.45, 0.6, 0.74):
    torus("Groove", r, 0.008, (PX, PY, deck_top + 0.13), GROOVE, c, seg=32, rseg=3)
cyl("Label", 0.24, 0.035, (PX, PY, deck_top + 0.12), LABEL, c, seg=20, bevel=0)
cyl("Spindle", 0.03, 0.12, (PX, PY, deck_top + 0.18), METAL, c, seg=8, bevel=0)

# the tonearm: pivot, arm, counterweight and headshell resting on the record
pivot = Vector((0.95, 0.55, deck_top))
cyl("ArmBase", 0.16, 0.12, (pivot.x, pivot.y, deck_top + 0.06), BLACK, c, seg=16, bevel=0.02)
cyl("ArmPost", 0.06, 0.22, (pivot.x, pivot.y, deck_top + 0.2), METAL, c, seg=10, bevel=0)
arm_h = deck_top + 0.3
tip = Vector((PX + 0.45, PY - 0.35, deck_top + 0.2))
tube("Arm", [(pivot.x, pivot.y + 0.2, arm_h), (pivot.x, pivot.y - 0.25, arm_h), ((pivot.x + tip.x) / 2 + 0.1, (pivot.y + tip.y) / 2 - 0.2, arm_h - 0.03), (tip.x + 0.12, tip.y + 0.02, tip.z + 0.05)], 0.028, METAL, c, rseg=8)
cyl("Counterweight", 0.09, 0.2, (pivot.x, pivot.y + 0.32, arm_h), BLACK, c, seg=14, axis='Y', bevel=0.02)
o = rbox("Headshell", (0.24, 0.13, 0.06), (tip.x, tip.y, tip.z + 0.02), BLACK, c, r=0.015, n=1)
o.rotation_euler = (0, 0, math.radians(35))
rbox("ArmRest", (0.06, 0.06, 0.24), (pivot.x + 0.05, pivot.y - 0.55, deck_top + 0.12), BLACK, c, r=0.01, n=1)
cyl("Knob", 0.1, 0.06, (1.1, -0.75, deck_top + 0.03), METAL, c, seg=14, bevel=0.01)
rbox("Badge", (0.16, 0.02, 0.12), (1.2, 0.05 + 1.03, deck_z + 0.12), BLACK, c, r=0.005, n=1)

for o in c.objects:
    o.hide_viewport = False
    o.hide_render = False
bpy.context.view_layer.update()

dg = bpy.context.evaluated_depsgraph_get()
tris = 0
for o in c.objects:
    me = o.evaluated_get(dg).to_mesh()
    me.calc_loop_triangles()
    tris += len(me.loop_triangles)
    o.evaluated_get(dg).to_mesh_clear()

sc = bpy.context.scene
cam = bpy.data.objects["Camera"]
sc.camera = cam
cam.data.type = 'PERSP'
cam.data.lens = 45
cam.location = (5.5, 9.5, 6.5)
cam.rotation_euler = (Vector((0, 0, 2.6)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.resolution_x, sc.render.resolution_y = 900, 900
for o in bpy.data.objects:
    if o.type == 'LIGHT':
        o.hide_render = o.name not in ("KeyLight", "FillLight")
k = bpy.data.objects.get("KeyLight")
if k:
    k.location = (4, 8, 10)
    k.rotation_euler = (Vector((0, 0, 2)) - k.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = W + r"\prev_recordplayer.png"
info = {"tris": tris}
try:
    bpy.ops.render.render(write_still=True)
    info["render"] = "ok"
except Exception as e:
    info["render"] = str(e)[:200]

info["json"] = [(p[0], p[2]) for p in export("RecordPlayer", W + r"\RecordPlayer.json")]
ex = bpy.data.collections.get("ExportRP") or bpy.data.collections.new("ExportRP")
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
    nm = "RecordPlayer__" + mname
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
bpy.ops.export_scene.fbx(filepath=W + r"\RecordPlayer.fbx", use_selection=True, object_types={'MESH'}, apply_unit_scale=True, axis_forward='-Z', axis_up='Y', mesh_smooth_type='OFF', bake_space_transform=True)
for o in ex.objects:
    o.hide_viewport = True
    o.hide_render = True
for o in c.objects:
    o.hide_viewport = True
    o.hide_render = True
bpy.ops.wm.save_mainfile()
print("RESULT " + json.dumps(info))
