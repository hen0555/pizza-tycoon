# Blender helpers for the Pizza Tycoon furniture (1 Blender unit = 1 Roblox stud).
# Blender is Z-up with the furniture's FRONT facing +Y; the exporter turns that into
# Roblox's Y-up with the front facing -Z.
import bpy, bmesh, math, json, random
from mathutils import Vector, Matrix

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def mat(name, rgb, rbx="SmoothPlastic", rough=0.6, metal=0.0, emit=0.0, alpha=1.0, collide=False):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    col = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
    m.diffuse_color = col
    m["rgb"] = list(rgb)
    m["rbx"] = rbx
    m["neon"] = emit > 0
    m["alpha"] = alpha
    m["collide"] = collide
    return m

def coll(name):
    c = bpy.data.collections.get(name)
    if c:
        for o in list(c.objects):
            bpy.data.objects.remove(o, do_unlink=True)
    else:
        c = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(c)
    return c

def obj_from_bm(name, bm, m, c, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new(name, me)
    o.data.materials.append(m)
    c.objects.link(o)
    return o

# ---------------------------------------------------------------- shapes
def rbox_bm(size, r, n=10, origin=(0, 0, 0)):
    """rounded box: quad grid cube whose corners are rounded with radius r"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=n, use_grid_fill=True)
    h = Vector(size) / 2
    rr = [min(r, h[i] * 0.999) for i in range(3)]
    for v in bm.verts:
        p = Vector((v.co.x * h.x, v.co.y * h.y, v.co.z * h.z))
        inner = Vector((max(-(h[i] - rr[i]), min(h[i] - rr[i], p[i])) for i in range(3)))
        d = p - inner
        if d.length > 1e-6:
            dn = d.normalized()
            v.co = inner + Vector((dn.x * rr[0], dn.y * rr[1], dn.z * rr[2]))
        else:
            v.co = p
        v.co += Vector(origin)
    return bm

def rbox(name, size, loc, m, c, r=0.15, n=10):
    return obj_from_bm(name, rbox_bm(size, r, n, loc), m, c)

def ellipsoid(name, radii, loc, m, c, seg=32, ring=20, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=ring, radius=1)
    R = Matrix.Rotation(rot[0], 4, 'X') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[2], 4, 'Z')
    for v in bm.verts:
        v.co = (R @ Vector((v.co.x * radii[0], v.co.y * radii[1], v.co.z * radii[2]))) + Vector(loc)
    return obj_from_bm(name, bm, m, c)

def lathe(name, profile, loc, m, c, seg=24, axis='Z'):
    """profile: list of (radius, height) bottom->top; spun round the Z axis"""
    bm = bmesh.new()
    rings = []
    for (rad, z) in profile:
        ring = []
        for k in range(seg):
            a = k / seg * math.tau
            ring.append(bm.verts.new((math.cos(a) * rad, math.sin(a) * rad, z)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(seg):
            a, b = rings[i][k], rings[i][(k + 1) % seg]
            cc, d = rings[i + 1][(k + 1) % seg], rings[i + 1][k]
            bm.faces.new((a, b, cc, d))
    # caps
    for ring, up in ((rings[0], False), (rings[-1], True)):
        if profile[0 if not up else -1][0] > 1e-4:
            f = bm.faces.new(ring if up else list(reversed(ring)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    T = Matrix.Translation(loc)
    if axis == 'X':
        T = T @ Matrix.Rotation(math.pi / 2, 4, 'Y')
    elif axis == 'Y':
        T = T @ Matrix.Rotation(-math.pi / 2, 4, 'X')
    bm.transform(T)
    return obj_from_bm(name, bm, m, c)

def cyl(name, r, h, loc, m, c, seg=24, axis='Z', bevel=0.04):
    b = min(bevel, r * 0.4, h * 0.3)
    prof = [(0, -h / 2), (r - b, -h / 2), (r, -h / 2 + b), (r, h / 2 - b), (r - b, h / 2), (0, h / 2)]
    o = lathe(name, prof, loc, m, c, seg, axis)
    return o

def torus(name, R, r, loc, m, c, seg=32, rseg=10, rot=(0, 0, 0), arc=math.tau):
    bm = bmesh.new()
    closed = arc >= math.tau - 1e-6
    nU = seg if closed else seg + 1
    rings = []
    for i in range(nU):
        a = i / seg * arc
        ring = []
        for j in range(rseg):
            b = j / rseg * math.tau
            x = (R + r * math.cos(b)) * math.cos(a)
            y = (R + r * math.cos(b)) * math.sin(a)
            z = r * math.sin(b)
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for i in range(seg):
        r1, r2 = rings[i], rings[(i + 1) % nU]
        for j in range(rseg):
            bm.faces.new((r1[j], r2[j], r2[(j + 1) % rseg], r1[(j + 1) % rseg]))
    if not closed:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    R4 = Matrix.Translation(loc) @ Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X')
    bm.transform(R4)
    return obj_from_bm(name, bm, m, c)

def tube(name, pts, r, m, c, rseg=10, taper=None):
    """a round tube along a list of points (capsule ends)"""
    bm = bmesh.new()
    pts = [Vector(p) for p in pts]
    rings = []
    u = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if u is None:
            up = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
            u = t.cross(up).normalized()
        else:  # parallel transport so the tube doesn't twist
            u = (u - t * u.dot(t)).normalized()
        w = t.cross(u).normalized()
        rad = r * (taper[i] if taper else 1)
        rings.append([bm.verts.new(p + (u * math.cos(j / rseg * math.tau) + w * math.sin(j / rseg * math.tau)) * rad) for j in range(rseg)])
    for i in range(len(rings) - 1):
        for j in range(rseg):
            bm.faces.new((rings[i][j], rings[i][(j + 1) % rseg], rings[i + 1][(j + 1) % rseg], rings[i + 1][j]))
    s = bm.verts.new(pts[0] - (pts[1] - pts[0]).normalized() * r * 0.6 * (taper[0] if taper else 1))
    e = bm.verts.new(pts[-1] + (pts[-1] - pts[-2]).normalized() * r * 0.6 * (taper[-1] if taper else 1))
    for j in range(rseg):
        bm.faces.new((rings[0][(j + 1) % rseg], rings[0][j], s))
        bm.faces.new((rings[-1][j], rings[-1][(j + 1) % rseg], e))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return obj_from_bm(name, bm, m, c)

def prism(name, poly, depth, loc, m, c, plane='XZ', bevel=0.03):
    """extrude a 2D polygon (in the given plane) by depth along the plane normal, centred"""
    bm = bmesh.new()
    front, back = [], []
    for (a, b) in poly:
        if plane == 'XZ':
            front.append(bm.verts.new((a, depth / 2, b)))
            back.append(bm.verts.new((a, -depth / 2, b)))
        else:  # XY (flat, normal +Z)
            front.append(bm.verts.new((a, b, depth / 2)))
            back.append(bm.verts.new((a, b, -depth / 2)))
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(poly)
    for i in range(n):
        bm.faces.new((front[i], back[i], back[(i + 1) % n], front[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.transform(Matrix.Translation(loc))
    o = obj_from_bm(name, bm, m, c, smooth=False)
    if bevel > 0:
        md = o.modifiers.new("b", 'BEVEL')
        md.width = bevel
        md.segments = 2
        md.limit_method = 'ANGLE'
    return o

# ---------------------------------------------------------------- deformers
def tuft(o, axis_sign, pts, depth=0.12, rad=0.22, puff=0.0):
    """press button dents into the face pointing along +/-Y; pts are (x, z) button spots"""
    me = o.data
    vs = me.vertices
    ys = [v.co.y for v in vs]
    face_y = max(ys) if axis_sign > 0 else min(ys)
    for v in vs:
        if (v.co.y - face_y) * axis_sign > -0.2 and abs(v.normal.y) > 0.3:
            k = 0.0
            for (x, z) in pts:
                d2 = (v.co.x - x) ** 2 + (v.co.z - z) ** 2
                k = max(k, math.exp(-d2 / (rad * rad)))
            v.co.y -= axis_sign * (depth * k - puff * (1 - k))
    me.update()

def arch(o, amount, half_w, z_from):
    for v in o.data.vertices:
        if v.co.z > z_from:
            t = 1 - min(1, (v.co.x / half_w) ** 2)
            v.co.z += amount * t * min(1, (v.co.z - z_from) / 0.6)
    o.data.update()

def paint(o, mats, rule):
    """assign extra materials to faces: rule(center) -> index into mats (0 = keep)"""
    for m in mats:
        o.data.materials.append(m)
    for p in o.data.polygons:
        p.material_index = rule(p.center)

def blob_rule(spots):
    """spots: list of (center xyz, radius, mat index) -> rule for paint()"""
    def r(cn):
        for (cc, rad, idx) in spots:
            if (Vector(cn) - Vector(cc)).length < rad:
                return idx
        return 0
    return r

def stick_spots(target, n, m, c, rmin=0.09, rmax=0.17, keep=None, seed=1, name="Spot", thick=0.025):
    """round flat spots stuck onto target's surface (raycast from outside towards its middle)"""
    from mathutils.bvhtree import BVHTree
    rnd = random.Random(seed)
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(target, dg)
    lo = Vector([min(v.co[i] for v in target.data.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in target.data.vertices) for i in range(3)])
    mid = (lo + hi) / 2
    made, tries = [], 0
    while len(made) < n and tries < n * 50:
        tries += 1
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized()
        hit, nrm, _, _ = bvh.ray_cast(mid + d * 10, -d)
        if hit is None or (keep and not keep(hit, nrm)):
            continue
        rad = rnd.uniform(rmin, rmax)
        if any((hit - h).length < (rad + r2) * 0.9 for h, r2 in made):
            continue
        made.append((hit, rad))
        q = nrm.to_track_quat('Z', 'Y')
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=5, radius=1)
        sx = rad * rnd.uniform(0.8, 1.2)
        for v in bm.verts:
            v.co = Vector((v.co.x * sx, v.co.y * rad, v.co.z * thick))
        bm.transform(Matrix.Translation(hit - nrm * thick * 0.35) @ q.to_matrix().to_4x4())
        obj_from_bm(name, bm, m, c)
    return len(made)

# ---------------------------------------------------------------- export
def to_rbx(v):
    return (v[0], v[2], -v[1])

def export(coll_name, path):
    """one Roblox MeshPart per material across every object in the collection"""
    c = bpy.data.collections[coll_name]
    dg = bpy.context.evaluated_depsgraph_get()
    groups = {}
    for o in c.objects:
        if o.type != 'MESH':
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        me.calc_loop_triangles()
        mw = o.matrix_world
        nm = mw.to_3x3().inverted().transposed()
        uvl = me.uv_layers.active
        for tri in me.loop_triangles:
            m = o.material_slots[tri.material_index].material if o.material_slots else None
            g = groups.setdefault(m.name, {"mat": m, "v": [], "n": [], "uv": []})
            for li in tri.loops:
                lp = me.loops[li]
                p = mw @ me.vertices[lp.vertex_index].co
                n = (nm @ (lp.normal if tri.use_smooth else tri.normal)).normalized()
                g["v"].append(to_rbx(p))
                g["n"].append(to_rbx(n))
                g["uv"].append(tuple(uvl.data[li].uv) if uvl else (0.0, 0.0))
        ev.to_mesh_clear()
    out = []
    for name, g in groups.items():
        m = g["mat"]
        # weld identical corners so the mesh stays small
        idx, verts, norms, uvs, tris = {}, [], [], [], []
        for p, n, uv in zip(g["v"], g["n"], g["uv"]):
            key = (round(p[0], 4), round(p[1], 4), round(p[2], 4), round(n[0], 2), round(n[1], 2), round(n[2], 2), round(uv[0], 3), round(uv[1], 3))
            if key not in idx:
                idx[key] = len(verts)
                verts.append(p); norms.append(n); uvs.append(uv)
            tris.append(idx[key])
        lo = [min(v[i] for v in verts) for i in range(3)]
        hi = [max(v[i] for v in verts) for i in range(3)]
        ctr = [(lo[i] + hi[i]) / 2 for i in range(3)]
        out.append({
            "name": name, "rgb": list(m["rgb"]), "rbx": m["rbx"], "neon": bool(m["neon"]),
            "alpha": float(m["alpha"]), "collide": bool(m["collide"]),
            "center": [round(x, 4) for x in ctr],
            "size": [round(hi[i] - lo[i], 4) for i in range(3)],
            "v": [round(x - ctr[i % 3], 4) for p in verts for i, x in enumerate(p)],
            "n": [round(x, 3) for n in norms for x in n],
            "uv": [round(x, 4) for uv in uvs for x in (uv[0], 1 - uv[1])],
            "t": tris,
        })
    with open(path, "w") as f:
        json.dump({"model": coll_name, "parts": out}, f, separators=(",", ":"))
    return [(p["name"], len(p["v"]) // 3, len(p["t"]) // 3) for p in out]

def uv_all(c):
    for o in c.objects:
        if o.type != 'MESH':
            continue
        bpy.context.view_layer.objects.active = o
        for s in bpy.context.view_layer.objects:
            s.select_set(False)
        o.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02, scale_to_bounds=False)
        bpy.ops.object.mode_set(mode='OBJECT')
