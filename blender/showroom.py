# Sets the Showroom up for one themed set (run after exec'ing blib.py): shows that set's chair +
# lantern, colours the room, moves the lantern up under its cord. Call show(key).
import bpy
from mathutils import Vector

SETS = {
    "parlor": dict(n=5, wall=(232, 212, 178), trim=(88, 54, 30), floor=(150, 96, 56), canvas=(170, 40, 35), glow=(1, 0.82, 0.55), key=900, world=0.35),
    "cat": dict(n=6, wall=(255, 224, 198), trim=(222, 188, 138), floor=(244, 204, 160), canvas=(240, 150, 80), glow=(1, 0.9, 0.75), key=850, world=0.4),
    "seal": dict(n=7, wall=(206, 226, 242), trim=(150, 170, 192), floor=(226, 221, 212), canvas=(110, 160, 210), glow=(1, 0.95, 0.88), key=850, world=0.4),
    "spooky": dict(n=8, wall=(74, 44, 100), trim=(40, 28, 32), floor=(58, 42, 48), canvas=(120, 200, 70), glow=(0.6, 1, 0.35), key=450, world=0.12),
}
LANTERN_AT = (-2.3, 0.2, 5.7)

def recolor(name, rgb):
    m = bpy.data.materials[name]
    col = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col

def show(key):
    s = SETS[key]
    for c in bpy.data.collections:
        if c.name.startswith(("Chair", "Lantern")):
            on = c.name in ("Chair%d" % s["n"], "Lantern%d" % s["n"])
            for o in c.objects:
                o.hide_render = not on
                o.hide_viewport = not on
                if c.name.startswith("Lantern"):
                    o.location = Vector(LANTERN_AT) if on else Vector((0, 0, 0))
        elif c.name == "Export":
            for o in c.objects:
                o.hide_render = True
                o.hide_viewport = True
    recolor("Show_Wall", s["wall"])
    recolor("Show_Trim", s["trim"])
    recolor("Show_Floor", s["floor"])
    recolor("Show_Canvas", s["canvas"])
    bpy.data.objects["LanternLight"].data.color = s["glow"]
    bpy.data.objects["KeyLight"].data.energy = s["key"]
    bpy.context.scene.world.node_tree.nodes["Background"].inputs[1].default_value = s["world"]

def reset_lanterns():
    for c in bpy.data.collections:
        if c.name.startswith("Lantern"):
            for o in c.objects:
                o.location = Vector((0, 0, 0))
