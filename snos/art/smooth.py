"""Smooth machine parts for close view: rounded casings, bent tubes, plates with holes. Everything is
built with +Y forward, +Z up and +X to the right, in metres; parts of one name become one object."""
import math
import bmesh, bpy
from mathutils import Matrix, Vector
from kit import TILE


def fillet(points, r, steps=4, closed=True):
    """Rounds the corners of a line; `r` may be a list with a radius per corner."""
    pts = [Vector(p) for p in points]; n = len(pts); out = []
    for i, p in enumerate(pts):
        radius = r[i] if isinstance(r, (list, tuple)) else r
        if radius <= 0 or (not closed and i in (0, n - 1)):
            out.append(p); continue
        a, b = pts[i - 1] - p, pts[(i + 1) % n] - p
        cut = min(radius, a.length * 0.49, b.length * 0.49)
        a, b = p + a.normalized() * cut, p + b.normalized() * cut
        for s in range(steps + 1):
            t = s / steps; out.append(a * (1 - t) ** 2 + p * 2 * t * (1 - t) + b * t * t)
    return out


class Machine:
    def __init__(self): self.parts = {}

    def _keep(self, part, bm, mat, at, smooth=True, grain=1.0):
        me = bpy.data.meshes.new(part); bm.normal_update(); bm.to_mesh(me); bm.free()
        me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
        me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
        uv = me.uv_layers.new(name="UVMap")
        for f in me.polygons:
            axis = max(range(3), key=lambda i: abs(f.normal[i])); u, v = [i for i in range(3) if i != axis]
            for l in f.loop_indices:
                p = me.vertices[me.loops[l].vertex_index].co; uv.data[l].uv = (p[u] / TILE * grain, p[v] / TILE * grain)
        ob = bpy.data.objects.new(part, me); bpy.context.collection.objects.link(ob)
        if at: ob.matrix_world = at
        self.parts.setdefault(part, []).append(ob)
        return ob

    def plate(self, part, mat, outline, x0, x1, bevel=0.006, seg=2, holes=(), at=None, grain=1.0):
        """Outline of (y, z) pairs, thick from x0 to x1, its rims rounded. holes: outlines cut right through."""
        bm = bmesh.new()
        loop = [bm.verts.new((x0, p[0], p[1])) for p in outline]
        edges = [bm.edges.new((loop[i], loop[(i + 1) % len(loop)])) for i in range(len(loop))]
        for hole in holes:
            ring = [bm.verts.new((x0, p[0], p[1])) for p in hole]
            edges += [bm.edges.new((ring[i], ring[(i + 1) % len(ring)])) for i in range(len(ring))]
        if holes: bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=True, edges=edges)
        else: bm.faces.new(loop)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        made = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces))
        bmesh.ops.translate(bm, verts=[v for v in made["geom"] if isinstance(v, bmesh.types.BMVert)], vec=(x1 - x0, 0, 0))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bevel > 0:
            rims = [e for e in bm.edges if len(e.link_faces) == 2 and abs(e.verts[0].co.x - e.verts[1].co.x) < 1e-7
                    and e.calc_face_angle(0) > 0.6]
            bmesh.ops.bevel(bm, geom=rims, offset=bevel, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
        ob = self._keep(part, bm, mat, at, grain=grain)
        self._flatten(ob); return ob

    def _flatten(self, ob):
        """Big faces stay flat, only the rounded rims shade smoothly."""
        ob.data.set_sharp_from_angle(angle=math.radians(50))
        w = ob.modifiers.new("w", "WEIGHTED_NORMAL"); w.keep_sharp = True; w.weight = 100

    def block(self, part, mat, center, size, bevel=0.004, seg=2, turn=None, grain=1.0):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Diagonal((*size, 1)))
        if bevel > 0: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
        ob = self._keep(part, bm, mat, Matrix.Translation(center) @ (turn or Matrix.Identity(4)), grain=grain)
        self._flatten(ob); return ob

    def pipe(self, part, mat, points, r, sides=12, round_to=0.0, steps=5, flat=1.0, caps=True, grain=1.0):
        """Bent tube along points. r may be a list, one radius per point (then nothing is rounded)."""
        path = [Vector(p) for p in points]
        if round_to: path = fillet(path, round_to, steps, False)
        radii = r if isinstance(r, (list, tuple)) else [r] * len(path)
        bm = bmesh.new(); rings = []; side = None
        for i, p in enumerate(path):
            way = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if side is None: side = way.orthogonal().normalized() if abs(way.x) > 0.9 else way.cross(Vector((1, 0, 0))).cross(way).normalized() * 1.0
            side = (side - way * side.dot(way)).normalized(); up = way.cross(side)
            rings.append([bm.verts.new(p + (side * math.cos(t * math.tau / sides) * flat + up * math.sin(t * math.tau / sides)) * radii[i]) for t in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for t in range(sides): bm.faces.new((a[t], a[(t + 1) % sides], b[(t + 1) % sides], b[t]))
        if caps: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ob = self._keep(part, bm, mat, None, grain=grain); self._flatten(ob); return ob

    def turned(self, part, mat, profile, at=None, sides=28, grain=1.0):
        """Turned part: (radius, along) pairs; the axis is +Y, `at` moves it."""
        bm = bmesh.new(); rings = []
        for r, y in profile:
            if r < 1e-5: rings.append([bm.verts.new((0, y, 0))])
            else: rings.append([bm.verts.new((r * math.cos(t * math.tau / sides), y, r * math.sin(t * math.tau / sides))) for t in range(sides)])
        for a, b in zip(rings, rings[1:]):
            for t in range(sides):
                n = (t + 1) % sides
                q = [a[t % len(a)], a[n % len(a)], b[n % len(b)], b[t % len(b)]]
                q = [v for i, v in enumerate(q) if v not in q[:i]]
                if len(q) > 2: bm.faces.new(q)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ob = self._keep(part, bm, mat, at, grain=grain); self._flatten(ob); return ob

    def bolt(self, part, at, way, r=0.006, mat="steel"):
        turn = Vector((0, 1, 0)).rotation_difference(Vector(way)).to_matrix().to_4x4()
        self.turned(part, mat, [(0, -0.002), (r * 1.5, -0.002), (r * 1.5, 0.0015), (r, 0.002), (r, 0.005), (r * 0.8, 0.006), (0, 0.006)], Matrix.Translation(at) @ turn, 6 if r > 0.004 else 8)

    def finish(self):
        """One object per part, triangulated, with its normals."""
        out = []; graph = bpy.context.evaluated_depsgraph_get()
        for name, obs in self.parts.items():
            for o in bpy.context.selected_objects: o.select_set(False)
            graph.update()
            for o in obs:
                me = bpy.data.meshes.new_from_object(o.evaluated_get(graph)); o.modifiers.clear(); o.data = me; o.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]
            for o in obs: o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
            if len(obs) > 1: bpy.ops.object.join()
            ob = bpy.context.view_layer.objects.active; ob.name = name; ob.data.name = name
            t = ob.modifiers.new("t", "TRIANGULATE"); t.keep_custom_normals = True
            bpy.ops.object.modifier_apply(modifier="t")
            out.append(ob)
        return out


def pivot(ob, at):
    """Puts the origin of a moving part where it turns or slides from."""
    ob.data.transform(Matrix.Translation(-Vector(at))); ob.matrix_world = Matrix.Translation(at)
