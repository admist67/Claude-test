"""Shared Blender helpers for the game's models. Axes: +Y forward, +X right, +Z up, metres."""
import math
import random

import bpy
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name, color, rough=0.6, metal=0.0, emit=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = 1.0
    return m


def link(name, mesh, mat=None, smooth=True, angle=35):
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        mesh.materials.append(mat)
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
        mesh.set_sharp_from_angle(angle=math.radians(angle))
    return o


def apply_mods(o):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    old = o.data
    o.modifiers.clear()
    if o.type == "MESH":
        o.data = me
        return o
    n = bpy.data.objects.new(o.name, me)
    bpy.context.scene.collection.objects.link(n)
    bpy.data.objects.remove(o)
    return n


def fillet(points, r, closed=False, steps=4):
    pts = [Vector(p) for p in points]
    n = len(pts)
    out = []
    for i, p in enumerate(pts):
        if not closed and i in (0, n - 1):
            out.append(p)
            continue
        a, b = pts[i - 1] - p, pts[(i + 1) % n] - p
        d = min(r, a.length * 0.45, b.length * 0.45)
        p0, p1 = p + a.normalized() * d, p + b.normalized() * d
        for k in range(steps + 1):
            t = k / steps
            out.append(p0 * (1 - t) ** 2 + p * 2 * t * (1 - t) + p1 * t**2)
    return out


def tube(points, r=0.02, mat=None, closed=False, bend=0.12, sides=8, name="tube"):
    """Round pipe through the points with rounded corners."""
    pts = fillet(points, bend, closed) if len(points) > 2 else [Vector(p) for p in points]
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    n = len(pts)
    rings = []
    up = None
    for i, p in enumerate(pts):
        if closed:
            t = (pts[(i + 1) % n] - pts[i - 1]).normalized()
        else:
            t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        if up is None:
            up = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
        up = (up - t * up.dot(t)).normalized()
        side = t.cross(up)
        rr = r[i * (len(r) - 1) // max(n - 1, 1)] if isinstance(r, (list, tuple)) else r
        rings.append([bm.verts.new(p + (up * math.cos(a) + side * math.sin(a)) * rr)
                      for a in (2 * math.pi * k / sides for k in range(sides))])
    for i in range(n if closed else n - 1):
        a, b = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    if not closed:
        bm.faces.new(rings[0])
        bm.faces.new(reversed(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return link(name, me, mat, angle=60)


def box(center, size, mat, bevel=0.01, rot=None, seg=2, name="box"):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45), segments=seg, profile=0.6, affect="EDGES")
    if rot:
        bmesh.ops.rotate(bm, matrix=rot, verts=bm.verts)
    bmesh.ops.translate(bm, vec=center, verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    return link(name, me, mat, angle=40)


def lathe(profile, mat, seg=32, name="lathe", angle=35):
    """Revolve (radius, x) pairs around the X axis; profile order gives outward faces."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    for rad, x in profile:
        if rad < 1e-5:
            rings.append([bm.verts.new((x, 0, 0))])
        else:
            rings.append([bm.verts.new((x, rad * math.cos(a), rad * math.sin(a)))
                          for a in (2 * math.pi * k / seg for k in range(seg))])
    for a, b in zip(rings, rings[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            v = [a[k % len(a)], a[j % len(a)], b[j % len(b)], b[k % len(b)]]
            v = list(dict.fromkeys(v))
            if len(v) > 2:
                bm.faces.new(v)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return link(name, me, mat, angle=angle)


def cyl(a, b, r, mat, sides=16, r2=None, name="cyl", bevel=0.0):
    a, b = Vector(a), Vector(b)
    L = (b - a).length
    r2 = r if r2 is None else r2
    prof = [(0, 0), (r - bevel, 0), (r, bevel), (r2, L - bevel), (r2 - bevel, L), (0, L)] if bevel else [(0, 0), (r, 0), (r2, L), (0, L)]
    o = lathe(prof, mat, sides, name)
    o.data.transform(Matrix.Translation(a) @ Vector((1, 0, 0)).rotation_difference(b - a).to_matrix().to_4x4())
    return o


def loft(sections, mat, name="loft", caps=True, sub=0, thick=0.0, bevel=0.0, angle=40):
    """Skin through sections with equal point counts (open or closed outlines)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rows = [[bm.verts.new(p) for p in s] for s in sections]
    m = len(rows[0])
    for a, b in zip(rows, rows[1:]):
        for k in range(m if caps else m - 1):
            j = (k + 1) % m
            bm.faces.new((a[k], a[j], b[j], b[k]))
    if caps:
        bm.faces.new(rows[0])
        bm.faces.new(reversed(rows[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = link(name, me, mat, angle=angle)
    if sub:
        s = o.modifiers.new("s", "SUBSURF")
        s.levels = s.render_levels = sub
    if thick:
        s = o.modifiers.new("t", "SOLIDIFY")
        s.thickness = thick
        s.offset = 0
    if bevel:
        s = o.modifiers.new("b", "BEVEL")
        s.width = bevel
        s.segments = 2
        s.limit_method = "ANGLE"
    if sub or thick or bevel:
        apply_mods(o)
    return o


def spring(a, b, r, wire, turns, mat, name="spring"):
    a, b = Vector(a), Vector(b)
    q = Vector((0, 0, 1)).rotation_difference(b - a)
    L = (b - a).length
    n = int(turns * 8)
    pts = [a + q @ Vector((r * math.cos(2 * math.pi * turns * i / n), r * math.sin(2 * math.pi * turns * i / n), L * i / n)) for i in range(n + 1)]
    return tube(pts, wire, mat, bend=0, sides=5, name=name)


def sphere(center, scale, mat, seg=20, rings=12, name="sphere", rot=None):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=scale if hasattr(scale, "__len__") else (scale,) * 3, verts=bm.verts)
    if rot:
        bmesh.ops.rotate(bm, matrix=rot, verts=bm.verts)
    bmesh.ops.translate(bm, vec=center, verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    return link(name, me, mat, angle=60)


def skin(joints, bones, mat, sub=2, name="skin"):
    """Organic body: joints {name: (pos, radius)}, bones [(a, b)]."""
    keys = list(joints)
    me = bpy.data.meshes.new(name)
    me.from_pydata([joints[k][0] for k in keys], [(keys.index(a), keys.index(b)) for a, b in bones], [])
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.modifiers.new("skin", "SKIN")
    for i, k in enumerate(keys):
        r = joints[k][1]
        me.skin_vertices[0].data[i].radius = r if hasattr(r, "__len__") else (r, r)
    me.skin_vertices[0].data[0].use_root = True
    s = o.modifiers.new("s", "SUBSURF")
    s.levels = s.render_levels = sub
    apply_mods(o)
    o.data.materials.clear()
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = True
        p.material_index = 0
    return o


def mirrored(o, axis_x=0.0):
    me = o.data.copy()
    me.transform(Matrix.Translation((2 * axis_x, 0, 0)) @ Matrix.Diagonal((-1, 1, 1, 1)))
    me.flip_normals()
    n = bpy.data.objects.new(o.name + "_m", me)
    n.matrix_world = o.matrix_world
    bpy.context.scene.collection.objects.link(n)
    return n


def join(objs, name, origin=(0, 0, 0)):
    """Merge objects into one mesh whose pivot is `origin`."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.transform(Matrix.Translation(-Vector(origin)))
    o.location = origin
    o.name = o.data.name = name
    return o


def bake_ao(objs, rays=40, dist=0.9, floor_z=0.0, strength=1.0, occluders=None):
    """Ambient occlusion into the vertex colour (linear grey), so the phone gets it for free."""
    random.seed(4)
    bm = bmesh.new()
    for o in occluders or objs:
        me = o.data.copy()
        me.transform(o.matrix_world)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    tree = BVHTree.FromBMesh(bm)
    bm.free()
    dirs = []
    for i in range(rays):
        z = 1 - (i + 0.5) / rays
        a = i * 2.399963
        s = math.sqrt(1 - z * z)
        dirs.append(Vector((s * math.cos(a), s * math.sin(a), z)))
    for o in objs:
        me = o.data
        att = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        mw, nm = o.matrix_world, o.matrix_world.to_3x3()
        cache = {}
        nl = len(me.loops)
        normals, index = [0.0] * (nl * 3), [0] * nl
        me.corner_normals.foreach_get("vector", normals)
        me.loops.foreach_get("vertex_index", index)
        out = []
        for c, vi in enumerate(index):
            n = (nm @ Vector(normals[c * 3:c * 3 + 3])).normalized()
            p = mw @ me.vertices[vi].co
            key = (vi, round(n.x, 1), round(n.y, 1), round(n.z, 1))
            if key not in cache:
                q = Vector((0, 0, 1)).rotation_difference(n)
                hit = tot = 0.0
                for d in dirs:
                    w = d.z
                    r = q @ d
                    tot += w
                    loc, _, _, t = tree.ray_cast(p + n * 0.004, r, dist)
                    if loc:
                        hit += w * (1 - (t / dist) * 0.7)
                    elif r.z < 0 and (p.z - floor_z) / max(-r.z, 1e-4) < dist:
                        hit += w * 0.35
                cache[key] = max(0.0, 1 - strength * hit / tot)
            v = cache[key]
            out += (v, v, v, 1.0)
        att.data.foreach_set("color", out)


def bake_wear(objs):
    """Convex edges into the green channel: that is where paint rubs off."""
    for o in objs:
        me = o.data
        sharp = [0.0] * len(me.vertices)
        count = [0] * len(me.vertices)
        for e in me.edges:
            a, b = (me.vertices[i] for i in e.vertices)
            d = (a.co - b.co)
            if d.length < 1e-6:
                continue
            d.normalize()
            sharp[a.index] += a.normal.dot(d)
            sharp[b.index] -= b.normal.dot(d)
            count[a.index] += 1
            count[b.index] += 1
        data = me.color_attributes["Color"].data
        for c, loop in enumerate(me.loops):
            i = loop.vertex_index
            r = data[c].color
            data[c].color = (r[0], min(1.0, max(0.0, sharp[i] / max(count[i], 1) - 0.10) * 3.2), r[2], 1.0)


def one_surface(objs, path):
    """One draw per part: the material becomes a column in UV.x, its numbers go to a palette resource."""
    names = []
    for o in objs:
        names += [m.name for m in o.data.materials if m.name not in names]
    rows = []
    for n in names:
        b = bpy.data.materials[n].node_tree.nodes["Principled BSDF"].inputs
        rows.append((tuple(b["Base Color"].default_value)[:3], b["Roughness"].default_value, b["Metallic"].default_value))
    whole = bpy.data.materials.new("vehicle")
    for o in objs:
        me = o.data
        column = [names.index(m.name) for m in me.materials]
        while me.uv_layers:
            me.uv_layers.remove(me.uv_layers[0])
        uv = me.uv_layers.new(name="UVMap")
        for p in me.polygons:
            for i in p.loop_indices:
                uv.data[i].uv = ((column[p.material_index] + 0.5) / 32.0, 0.5)
            p.material_index = 0
        me.materials.clear()
        me.materials.append(whole)
    srgb = lambda c: 12.92 * c if c < 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    with open(path, "w") as f:
        f.write('[gd_resource type="Resource" script_class="VehiclePalette" format=3]\n\n')
        f.write('[ext_resource type="Script" path="res://vehicles/common/vehicle_palette.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n')
        f.write("names = PackedStringArray(%s)\n" % ", ".join(f'"{n}"' for n in names))
        f.write("colors = PackedColorArray(%s)\n" % ", ".join(f"{srgb(c):.4f}" for r in rows for c in (*r[0], 1.0)))
        f.write("roughness = PackedFloat32Array(%s)\n" % ", ".join(f"{r[1]:.3f}" for r in rows))
        f.write("metallic = PackedFloat32Array(%s)\n" % ", ".join(f"{r[2]:.3f}" for r in rows))


def lettering(text, height, mat, depth=0.004):
    """Flat letters in the XZ plane facing -Y, centred on the origin."""
    c = bpy.data.curves.new(text, "FONT")
    c.body, c.size, c.extrude, c.align_x, c.align_y, c.resolution_u = text, height, depth, "CENTER", "CENTER", 4
    o = bpy.data.objects.new(text, c)
    me = bpy.data.meshes.new_from_object(o)
    bpy.data.objects.remove(o)
    me.transform(Matrix.Rotation(math.radians(90), 4, "X"))
    me.materials.clear()
    return link(text, me, mat, smooth=False)


def export(path, objs=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs or bpy.context.scene.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_yup=True)


def tris(objs):
    t = 0
    for o in objs:
        o.data.calc_loop_triangles()
        t += len(o.data.loop_triangles)
    return t


def studio(out, target, dist, views, res=(960, 720), samples=24, hide=(), lens=50):
    """Neutral studio renders from several sides. views: [(name, azimuth, elevation)]."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.82, 0.95, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    fl = box((0, 0, -0.05), (60, 60, 0.1), material("floor", (0.42, 0.36, 0.3), 0.95), 0)
    s = bpy.data.lights.new("sun", "SUN")
    s.energy = 3.2
    s.angle = 0.04
    s.color = (1, 0.86, 0.68)
    so = bpy.data.objects.new("sun", s)
    so.rotation_euler = (math.radians(52), 0, math.radians(35))
    sc.collection.objects.link(so)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = lens
    sc.collection.objects.link(cam)
    sc.camera = cam
    T = Vector(target)
    for name, az, el in views:
        a, e = math.radians(az), math.radians(el)
        p = T + Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))) * dist
        cam.location = p
        cam.rotation_euler = (T - p).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = f"{out}/{name}.png"
        bpy.ops.render.render(write_still=True)
    return fl
