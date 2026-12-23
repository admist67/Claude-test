"""What grows in the gardens, coloured by vertices: python plants.py OUT_DIR"""
import math, random, sys, os
import bpy
from mathutils import Matrix, Vector


class Plant:
    def __init__(self, seed): self.r = random.Random(seed); self.v, self.f, self.c, self.n = [], [], [], []

    def blade(self, root, tip, width, low, high, fold=0.0, bend=None, parts=2):
        """Leaf from root to tip, widest in the middle; `bend` is how far its middle rises."""
        root, tip = Vector(root), Vector(tip); d = tip - root
        side = d.cross(Vector((0, 0, 1)))
        side = (side if side.length > 1e-4 else Vector((1, 0, 0))).normalized(); up = side.cross(d).normalized()
        if up.z < 0: up = -up
        rows = []
        for i in range(parts + 1):
            t = i / parts; w = width * math.sin(math.pi * min(0.12 + t * 0.88, 1.0)) ** 0.7 / 2 if t < 1 else 0.0
            m = root + d * t + up * (bend or 0) * math.sin(math.pi * t)
            c = [a + (b - a) * t for a, b in zip(low, high)]
            rows.append(((m - side * w + up * fold * w, m, m + side * w + up * fold * w) if t < 1 else (m,), c))
        for (a, ca), (b, cb) in zip(rows, rows[1:]):
            if len(b) == 3: self.poly([a[0], a[1], b[1], b[0]], [ca, ca, cb, cb]); self.poly([a[1], a[2], b[2], b[1]], [ca, ca, cb, cb])
            else: self.poly([a[0], a[1], b[0]], [ca, ca, cb]); self.poly([a[1], a[2], b[0]], [ca, ca, cb])

    def poly(self, pts, cols):
        k = len(self.v); self.v += [tuple(p) for p in pts]; self.f.append(tuple(range(k, k + len(pts)))); self.c += [tuple(c) for c in cols]

    def stem(self, a, b, r, c0, c1, sides=3):
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); s = d.orthogonal().normalized(); u = d.cross(s)
        ring = lambda o, k: [o + (s * math.cos(t * math.tau / sides) + u * math.sin(t * math.tau / sides)) * r * k for t in range(sides)]
        p, q = ring(a, 1), ring(b, 0.7)
        for i in range(sides): j = (i + 1) % sides; self.poly([p[i], p[j], q[j], q[i]], [c0, c0, c1, c1])

    def disc(self, at, way, r, c, sides=7, dome=0.0):
        at, way = Vector(at), Vector(way).normalized(); s = way.orthogonal().normalized(); u = way.cross(s)
        ring = [at + (s * math.cos(t * math.tau / sides) + u * math.sin(t * math.tau / sides)) * r for t in range(sides)]
        for i in range(sides): self.poly([at + way * dome, ring[i], ring[(i + 1) % sides]], [[x * 1.15 for x in c], c, c])

    def save(self, path):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        me = bpy.data.meshes.new("plant"); me.from_pydata(self.v, [], self.f); me.materials.append(bpy.data.materials.new("plant"))
        c = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); c.data.foreach_set("color", [x for q in self.c for x in (*q[:3], 1.0)]); me.color_attributes.active_color = c
        ob = bpy.data.objects.new("plant", me); bpy.context.collection.objects.link(ob)
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True)
        print(os.path.basename(path), sum(len(f) - 2 for f in self.f))


G0, G1, G2 = (0.035, 0.07, 0.015), (0.10, 0.17, 0.035), (0.20, 0.27, 0.06)
around = lambda p, n, k=0.0: [(i * math.tau / n + k + p.r.uniform(-0.2, 0.2)) for i in range(n)]
at = lambda a, r, z: (math.cos(a) * r, math.sin(a) * r, z)


def cabbage(p):
    for ring, (n, r, z, w) in enumerate(((7, 0.26, 0.10, 0.2), (6, 0.17, 0.2, 0.18))):
        for a in around(p, n, ring * 0.4): p.blade(at(a, 0.03, 0.03), at(a, r, z), w, (0.06, 0.13, 0.05), (0.17, 0.28, 0.13), 0.35, 0.02, 2)
    p.disc((0, 0, 0.1), (0, 0, 1), 0.105, (0.24, 0.36, 0.15), 8, 0.1)


def potato(p):
    for a in around(p, 6):
        r, h = p.r.uniform(0.08, 0.16), p.r.uniform(0.28, 0.42); p.stem((0, 0, 0), at(a, r, h), 0.008, G0, G1)
        for b in around(p, 4, a): p.blade(at(a, r * 0.7, h * p.r.uniform(0.5, 0.95)), (math.cos(a) * r + math.cos(b) * 0.14, math.sin(a) * r + math.sin(b) * 0.14, h * p.r.uniform(0.7, 1.05)), 0.1, G0, G1, 0.2, 0.02, 2)
    for a in around(p, 2): p.disc(at(a, 0.1, 0.45), at(a, 0.4, 1), 0.03, (0.75, 0.72, 0.8), 5)


def sunflower(p, h=1.75):
    lean = (0.05, -0.06, h); p.stem((0, 0, 0), lean, 0.018, G1, G2, 4)
    for i, a in enumerate(around(p, 7)):
        z = 0.3 + i * h * 0.1; p.blade((0.03 * z / h, -0.04 * z / h, z), at(a * 2.1, 0.32, z + 0.06), 0.24, G0, G1, 0.25, 0.08, 2)
    way = Vector((0.1, -1, 0.35)).normalized(); c = Vector(lean) + way * 0.03; s = way.orthogonal().normalized(); u = way.cross(s)
    for i in range(14):
        a = i * math.tau / 14; d = s * math.cos(a) + u * math.sin(a); e = way.cross(d) * 0.035
        p.poly([c + d * 0.09 - e, c + d * 0.2 + way * 0.015, c + d * 0.09 + e], [(0.75, 0.33, 0.02), (0.95, 0.6, 0.04), (0.75, 0.33, 0.02)])
    p.disc(c + way * 0.004, way, 0.1, (0.07, 0.035, 0.012), 10, 0.02)
    p.disc(c - way * 0.01, -way, 0.12, G1, 8, 0.03)


def corn(p):
    p.stem((0, 0, 0), (0.02, 0, 1.5), 0.017, G1, G2, 4)
    for i, a in enumerate(around(p, 8)): z = 0.15 + i * 0.16; p.blade((0, 0, z), at(a * 1.5, 0.42, z + 0.12), 0.075, G1, G2, 0.3, 0.16, 3)
    for a in around(p, 4): p.blade((0.02, 0, 1.48), at(a, 0.1, 1.72), 0.02, G2, (0.5, 0.4, 0.15), 0, 0, 1)
    p.stem((0.03, 0, 0.75), (0.09, 0, 1.0), 0.03, G2, (0.45, 0.42, 0.12), 5)


def flowers(p):
    tone = ((0.75, 0.10, 0.12), (0.85, 0.5, 0.06), (0.62, 0.16, 0.42), (0.85, 0.82, 0.75))
    for i in range(8):
        a, r, h = p.r.uniform(0, 6.3), p.r.uniform(0.02, 0.2), p.r.uniform(0.3, 0.62); t = at(a, r, h); p.stem(at(a, r * 0.6, 0), t, 0.006, G0, G1)
        way = (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.8); c = tone[i % 4]; p.disc(t, way, 0.055, c, 7, -0.012); p.disc(Vector(t) + Vector(way) * 0.004, way, 0.02, (0.7, 0.45, 0.05), 5, 0.006)
        for b in around(p, 2, a): p.blade(at(a, r * 0.8, h * 0.3), (math.cos(b) * 0.2, math.sin(b) * 0.2, h * 0.6), 0.05, G0, G2, 0.1, 0.02, 1)


def tomato(p):
    p.stem((0, 0, 0), (0.02, 0, 1.15), 0.012, G0, G1)
    for i, a in enumerate(around(p, 13)):
        z = 0.15 + i * 0.077; p.blade((0.01, 0, z), at(a * 1.9, 0.24, z + 0.05), 0.15, G0, G1, 0.2, 0.06, 2)
        if i % 3 == 1:
            for q in range(2):
                b = a * 1.9 + 0.6 + q * 0.5; c = Vector(at(b, 0.11, z)); p.disc(c, (math.cos(b), math.sin(b), 0.1), 0.04, (0.6, 0.05, 0.02) if i < 9 else (0.3, 0.32, 0.06), 6, 0.035)


def nettle(p):
    for k in range(5):
        a, r, h = p.r.uniform(0, 6.3), p.r.uniform(0, 0.25), p.r.uniform(0.55, 1.1); x, y = math.cos(a) * r, math.sin(a) * r
        p.stem((x, y, 0), (x * 1.3, y * 1.3, h), 0.007, G0, G1)
        for i in range(6):
            z = h * (0.2 + i * 0.15); b = i * 1.6 + a
            for q in (0, math.pi): p.blade((x, y, z), (x + math.cos(b + q) * 0.17, y + math.sin(b + q) * 0.17, z - 0.02), 0.08, G0, G1, 0.1, 0.03, 1)


def burdock(p):
    for a in around(p, 7): r = p.r.uniform(0.3, 0.55); p.blade(at(a, 0.04, 0.02), at(a, r, p.r.uniform(0.15, 0.4)), r * 0.75, G0, (0.14, 0.19, 0.06), 0.15, 0.1, 3)
    p.stem((0, 0, 0), (0.05, 0, 0.9), 0.012, G0, G1)
    for a in around(p, 5): t = at(a, 0.14, 0.95 + p.r.uniform(-0.2, 0.1)); p.stem((0.04, 0, 0.6), t, 0.006, G1, G1); p.disc(t, (0, 0, 1), 0.03, (0.35, 0.08, 0.28), 5, 0.03)


def meadow(p):
    """A clump of tall grass with ears and a few field flowers."""
    for i in range(20):
        a, r = p.r.uniform(0, 6.3), p.r.uniform(0, 0.3); h = p.r.uniform(0.35, 0.8); b = p.r.uniform(0, 6.3)
        x, y = math.cos(a) * r, math.sin(a) * r; p.blade((x, y, 0), (x + math.cos(b) * h * 0.35, y + math.sin(b) * h * 0.35, h), 0.022, (0.07, 0.09, 0.02), (0.36, 0.30, 0.10), 0, 0.05, 2)
    for i in range(4):
        a, r = p.r.uniform(0, 6.3), p.r.uniform(0, 0.3); h = p.r.uniform(0.4, 0.65); t = at(a, r, h); p.stem(at(a, r, 0), t, 0.004, G0, G1)
        p.disc(t, (0.2, 0.1, 1), 0.035, ((0.85, 0.83, 0.75), (0.25, 0.28, 0.7), (0.85, 0.6, 0.05))[i % 3], 6, 0.008)


def ridge(p):
    """One metre of a tilled ridge along X."""
    n, prof = 6, [(-0.34, -0.03), (-0.2, 0.09), (-0.05, 0.17), (0.09, 0.16), (0.22, 0.08), (0.34, -0.03)]
    j = [[(p.r.uniform(-0.03, 0.03), p.r.uniform(-0.025, 0.025)) for _ in prof] for _ in range(n)]; j.append(j[0])
    g = [[Vector((-0.5 + i / n, y + j[i][k][0], z + j[i][k][1])) for k, (y, z) in enumerate(prof)] for i in range(n + 1)]
    for i in range(n):
        for k in range(len(prof) - 1):
            c = [[0.05 + 0.02 * p.r.random(), 0.032, 0.02]] * 4; p.poly([g[i][k], g[i + 1][k], g[i + 1][k + 1], g[i][k + 1]], c)


if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for i, f in enumerate((cabbage, potato, sunflower, corn, flowers, tomato, nettle, burdock, meadow, ridge)):
        p = Plant(50 + i); f(p); p.save(f"{out}/{f.__name__}.glb")
