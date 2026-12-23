"""Building kit: collects simple solids per material and turns them into one Blender object.
Units are metres, Z up. Textures tile every 2 m (TILE), wood grain runs along V."""
import math, random
import bpy
from mathutils import Matrix, Vector

TILE = 2.08
FACES = {  # name: (corner indices, axis u, axis v)
    "-x": ((4, 0, 2, 6), 1, 2), "+x": ((1, 5, 7, 3), 1, 2),
    "-y": ((0, 1, 3, 2), 0, 2), "+y": ((5, 4, 6, 7), 0, 2),
    "-z": ((4, 5, 1, 0), 0, 1), "+z": ((2, 3, 7, 6), 0, 1),
}


def place(x=0, y=0, z=0, yaw=0, pitch=0, roll=0):
    r = math.radians
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(r(yaw), 4, "Z") @ Matrix.Rotation(r(pitch), 4, "X") @ Matrix.Rotation(r(roll), 4, "Y")


class Kit:
    def __init__(self, seed=1):
        self.rng = random.Random(seed)
        self.verts, self.faces, self.uvs, self.mats, self.smooth = [], [], [], [], []
        self.at = Matrix.Identity(4)

    def _face(self, pts, uvs, mat, smooth=False):
        base = len(self.verts)
        self.verts += [self.at @ Vector(p) for p in pts]
        self.faces.append(tuple(range(base, base + len(pts))))
        self.uvs.append(uvs); self.mats.append(mat); self.smooth.append(smooth)

    def box(self, mat, center, size, m=None, ends=None, masonry=False, skip=(), cuts=None, jitter=0.0):
        """ends: material of the two faces across the longest side. masonry keeps courses aligned."""
        m = m or Matrix.Identity(4)
        c, h = Vector(center), Vector(size) / 2
        long = max(range(3), key=lambda i: size[i])
        rnd = lambda: self.rng.uniform(-jitter, jitter)
        corners = []
        for i in range(8):
            corners.append(Vector(((h.x if i & 1 else -h.x) + rnd(), (h.y if i & 4 else -h.y) + rnd(), (h.z if i & 2 else -h.z) + rnd())))
        off = (self.rng.random() * 3, self.rng.random() * 3)
        for name, (idx, u, v) in FACES.items():
            if name in skip:
                continue
            axis = "xyz".index(name[1])
            use = (cuts or {}).get(name) or (ends if ends and axis == long else mat)
            pts, uvs = [], []
            for i in idx:
                p = corners[i]
                pts.append(m @ (c + p))
                if masonry:
                    q = c + p
                    uvs.append((q[u] / TILE, q[v] / (2.1 if v == 2 else TILE)))
                elif use == "wood_end":
                    uvs.append((0.5 + p[u] / 0.5, 0.5 + p[v] / 0.5))
                else:
                    a, b = (u, v) if v == long or u != long else (v, u)
                    uvs.append((off[0] + p[a] / TILE, off[1] + p[b] / TILE))
            self._face(pts, uvs, use)

    def log(self, mat, a, b, r, end="wood_end", sides=10, wobble=0.04, taper=0.0):
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        side = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
        up = side.cross(axis)
        off = (self.rng.random(), self.rng.random() * 3)
        length = (b - a).length
        rad = [r * (1 + self.rng.uniform(-wobble, wobble)) for _ in range(sides)]
        ring = lambda o, k: [o + (side * math.cos(t * math.tau / sides) + up * math.sin(t * math.tau / sides)) * rad[t] * k for t in range(sides)]
        ra, rb = ring(a, 1), ring(b, 1 - taper)
        around = math.tau * r / TILE
        for t in range(sides):
            n = (t + 1) % sides
            u0, u1 = off[0] + around * t / sides, off[0] + around * (t + 1) / sides
            self._face([ra[n], ra[t], rb[t], rb[n]], [(u1, off[1]), (u0, off[1]), (u0, off[1] + length / TILE), (u1, off[1] + length / TILE)], mat, True)
        if end:
            disc = [(0.5 + 0.46 * math.cos(t * math.tau / sides), 0.5 + 0.46 * math.sin(t * math.tau / sides)) for t in range(sides)]
            self._face(ra, disc, end)
            self._face(rb[::-1], disc[::-1], end)

    def tube(self, mat, points, r, sides=6, end=None):
        for a, b in zip(points, points[1:]):
            self.log(mat, a, b, r, end, sides, 0)

    def lathe(self, mat, profile, sides=20, origin=(0, 0, 0), m=None):
        """profile: list of (radius, height) from bottom to top."""
        m = m or Matrix.Identity(4)
        o = Vector(origin)
        run = 0
        for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
            step = math.hypot(r1 - r0, z1 - z0)
            wide = max(r0, r1)
            for t in range(sides):
                a0, a1 = t * math.tau / sides, (t + 1) * math.tau / sides
                p = lambda r, a, z: m @ (o + Vector((r * math.cos(a), r * math.sin(a), z)))
                u0, u1 = a0 * wide / TILE, a1 * wide / TILE
                pts = [p(r0, a0, z0), p(r0, a1, z0), p(r1, a1, z1), p(r1, a0, z1)]
                uv = [(u0, run / TILE), (u1, run / TILE), (u1, (run + step) / TILE), (u0, (run + step) / TILE)]
                if r1 < 1e-4: pts.pop(); uv.pop()
                elif r0 < 1e-4: pts.pop(1); uv.pop(1)
                self._face(pts, uv, mat, True)
            run += step

    def sheet(self, mat, m, w, l, waves=6, amp=0.027, thick=0.008, chip=0.0, steps=4):
        """Corrugated roofing sheet in the local XY plane, waves across X, origin at the lower middle."""
        cols = waves * steps
        off = self.rng.random() * 3
        cut = [self.rng.random() * chip for _ in range(cols + 1)]
        pos = lambda i, y, d: m @ Vector((-w / 2 + w * i / cols, y, math.sin(i / steps * math.tau) * amp + d))
        for i in range(cols):
            u0, u1 = off + w * i / cols / TILE, off + w * (i + 1) / cols / TILE
            uv = [(u0, cut[i] / TILE), (u1, cut[i + 1] / TILE), (u1, l / TILE), (u0, l / TILE)]
            top = [pos(i, cut[i], thick), pos(i + 1, cut[i + 1], thick), pos(i + 1, l, thick), pos(i, l, thick)]
            bot = [pos(i, cut[i], -thick), pos(i + 1, cut[i + 1], -thick), pos(i + 1, l, -thick), pos(i, l, -thick)]
            self._face(top, uv, mat, True)
            self._face(bot[::-1], uv[::-1], mat, True)
            self._face([bot[0], bot[1], top[1], top[0]], [uv[0], uv[1], uv[1], uv[0]], mat)

    def slab(self, mat, outline, z0, z1, side=None):
        """Horizontal plate with any convex-ish outline (counter-clockwise)."""
        uv = lambda p: (p[0] / TILE, p[1] / TILE)
        top = [(x, y, z1) for x, y in outline]
        bot = [(x, y, z0) for x, y in outline][::-1]
        self._face(top, [uv(p) for p in top], mat)
        self._face(bot, [uv(p) for p in bot], mat)
        for a, b in zip(outline, outline[1:] + outline[:1]):
            d = math.dist(a, b) / TILE
            self._face([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], [(0, z0 / TILE), (d, z0 / TILE), (d, z1 / TILE), (0, z1 / TILE)], side or mat)

    def quad(self, mat, pts, uvs=None, smooth=False):
        self._face(pts, uvs or [(0, 0), (1, 0), (1, 1), (0, 1)], mat, smooth)

    def build(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in self.verts], [], self.faces)
        names = sorted(set(self.mats))
        for n in names:
            me.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        layer = me.uv_layers.new(name="UVMap")
        flat = [c for uv in self.uvs for p in uv for c in p]
        layer.data.foreach_set("uv", flat)
        me.polygons.foreach_set("material_index", [names.index(m) for m in self.mats])
        me.polygons.foreach_set("use_smooth", self.smooth)
        me.validate()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        weld(ob)
        return ob


def weld(ob):
    """Merges only the seams that must shade smoothly, then triangulates (glTF tangents need it)."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(ob.data)
    vs = [v for v in bm.verts if all(f.smooth for f in v.link_faces)]
    bmesh.ops.remove_doubles(bm, verts=vs, dist=1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(ob.data); bm.free()


def bake_ao(objects, samples=24, distance=1.6):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = samples
    sc.world = sc.world or bpy.data.worlds.new("w")
    sc.world.light_settings.distance = distance
    sc.render.bake.target = "VERTEX_COLORS"
    for ob in objects:
        me = ob.data
        col = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        me.color_attributes.active_color = col
        for o in bpy.context.selected_objects: o.select_set(False)
        ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type="AO")


def export(path, objects):
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in objects: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_materials="EXPORT", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=True)
