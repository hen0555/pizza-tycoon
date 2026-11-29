# Renders every Icon_<name> collection to icon_<name>.png (transparent background).
import bpy

def render_icons(folder, only=None):
    sc = bpy.context.scene
    old = dict(cam=sc.camera, vt=sc.view_settings.view_transform, look=sc.view_settings.look, tr=sc.render.film_transparent,
               rx=sc.render.resolution_x, ry=sc.render.resolution_y, path=sc.render.filepath)
    sc.camera = bpy.data.objects["IconCam"]
    sc.view_settings.view_transform = 'Standard'
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    icon_lights = ("IconKey", "IconFill", "IconRim")
    for o in bpy.data.objects:
        if o.type == 'LIGHT':
            o.hide_render = o.name not in icon_lights
    names = [c.name[5:] for c in bpy.data.collections if c.name.startswith("Icon_")]
    out = []
    for n in names:
        if only and n not in only:
            continue
        for c in bpy.data.collections:
            on = c.name == "Icon_" + n
            for o in c.objects:
                o.hide_render = not on
        tile = n in ("shop", "quests", "upgrades", "rebirth", "pizzas")
        if tile:
            sc.render.resolution_x, sc.render.resolution_y = 480, 520
            bpy.data.objects["IconCam"].data.ortho_scale = 5.5
        elif n == "settings":
            sc.render.resolution_x, sc.render.resolution_y = 480, 480
            bpy.data.objects["IconCam"].data.ortho_scale = 5.1
        else:
            sc.render.resolution_x, sc.render.resolution_y = 480, 480
            bpy.data.objects["IconCam"].data.ortho_scale = 4.4
        sc.render.filepath = folder + "\\icon_" + n + ".png"
        bpy.ops.render.render(write_still=True)
        out.append(sc.render.filepath)
    # put the furniture scene back how it was
    sc.camera = old["cam"]; sc.view_settings.view_transform = old["vt"]; sc.render.film_transparent = old["tr"]
    sc.render.resolution_x, sc.render.resolution_y = old["rx"], old["ry"]; sc.render.filepath = old["path"]
    for o in bpy.data.objects:
        if o.type == 'LIGHT':
            o.hide_render = o.name in icon_lights or o.name == "Light"
    for c in bpy.data.collections:
        if c.name.startswith("Icon_"):
            for o in c.objects:
                o.hide_render = True
    return out
