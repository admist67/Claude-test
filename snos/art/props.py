"""Yards, road side and trees."""
import math
import bpy
from mathutils import Matrix, Vector
from kit import Kit, place


def fence(k, a, b, height=1.15, broken=0.12):
    a, b = Vector((*a, 0)), Vector((*b, 0))
    d = b - a
    yaw = math.degrees(math.atan2(d.y, d.x))
    n = int(d.length / 0.145)
    r = k.rng
    lean = 0
    for i in range(int(d.length / 2.2) + 1):
        p = a + d * min(i * 2.2 / d.length, 1)
        k.log("wood_old", (p.x, p.y, -0.2), (p.x + r.uniform(-0.04, 0.04), p.y + r.uniform(-0.05, 0.05), height + 0.05), 0.055, sides=8)
    m = place(a.x, a.y, 0, yaw)
    for z in (0.35, height - 0.25):
        k.box("wood_old", (d.length / 2, 0.06, z), (d.length, 0.035, 0.08), m, jitter=0.01)
    for i in range(n):
        lean = lean * 0.85 + r.gauss(0, 1.1)
        if r.random() < broken: continue
        h = height + r.uniform(-0.05, 0.06)
        p = m @ place(i * 0.145, 0.095, 0, 0, r.uniform(-2, 2), lean)
        k.box("fence", (0, 0, h / 2 + 0.06), (0.088, 0.02, h), p, jitter=0.004)
        k.quad("fence", [p @ Vector(q) for q in ((-0.044, -0.01, h + 0.06), (0.044, -0.01, h + 0.06), (0, -0.01, h + 0.13))], [(0, 0), (0.04, 0), (0.02, 0.03)])


def pole(k, x, y, h=7.0, yaw=0):
    m = place(x, y, 0, yaw)
    lean = Vector((k.rng.uniform(-0.15, 0.15), k.rng.uniform(-0.1, 0.1), h))
    k.log("wood_old", m @ Vector((0, 0, -0.3)), m @ lean, 0.13, sides=10, taper=0.25)
    k.log("concrete", m @ Vector((0.2, 0, -0.3)), m @ Vector((0.17, 0, 1.4)), 0.1, end="concrete", sides=8)
    c = lean - Vector((0, 0, 0.5))
    k.box("wood_old", c, (1.5, 0.1, 0.12), m)
    out = []
    for dx in (-0.65, 0, 0.65):
        p = c + Vector((dx, 0, 0.06))
        k.lathe("ceramic", [(0.02, 0), (0.045, 0.03), (0.03, 0.08), (0.05, 0.10), (0.03, 0.17), (0, 0.18)], 8, p, m)
        out.append(m @ (p + Vector((0, 0, 0.13))))
    return out


def wires(k, a, b, sag=0.7):
    for p, q in zip(a, b):
        pts = [p.lerp(q, t / 10) - Vector((0, 0, sag * 4 * (t / 10) * (1 - t / 10))) for t in range(11)]
        k.tube("wire", pts, 0.012, 3)


def well(k, x, y):
    k.at = place(x, y, 0, 18)
    for c in range(6):
        z = 0.09 + c * 0.165
        for s in (-1, 1):
            k.log("log", (-0.72, s * 0.55, z), (0.72, s * 0.55, z), 0.09, sides=8)
            k.log("log", (s * 0.55, -0.72, z + 0.082), (s * 0.55, 0.72, z + 0.082), 0.09, sides=8)
    for s in (-1, 1):
        k.box("wood_old", (s * 0.68, 0, 1.15), (0.1, 0.1, 2.3))
        m = Matrix.Translation((0, 0, 2.62)) @ Matrix.Rotation(math.radians(-38) * s, 4, "X")
        for i in range(9):
            k.box("wood_old", (-0.88 + i * 0.22, s * 0.5, 0), (0.21, 1.05, 0.025), m, jitter=0.005)
    k.log("wood_old", (-0.75, 0, 1.45), (0.75, 0, 1.45), 0.085, sides=10)
    k.tube("rebar", [(0.75, 0, 1.45), (0.95, 0, 1.45), (0.95, 0, 1.15), (1.15, 0, 1.15)], 0.014, 5)
    k.tube("rebar", [(0.1, 0.09, 1.45), (0.1, 0.09, 1.02)], 0.008, 4)
    k.lathe("zinc", [(0.10, 0), (0.14, 0.26), (0.13, 0.26), (0.095, 0.02), (0, 0.02)], 14, (0.42, -0.42, 1.02))
    k.at = Matrix.Identity(4)


def woodpile(k, x, y, yaw=0, w=2.6, h=1.1):
    k.at = place(x, y, 0, yaw)
    z = 0.08
    while z < h:
        t = -w / 2 + k.rng.uniform(0, 0.06)
        while t < w / 2:
            r = k.rng.uniform(0.045, 0.085)
            k.log("bark", (t + r, -0.22 + k.rng.uniform(-0.03, 0.03), z), (t + r, 0.24, z + k.rng.uniform(-0.01, 0.01)), r, "wood_fresh_end", sides=7, wobble=0.18)
            t += 2 * r * 0.98
        z += 0.125
    for s in (-1, 1):
        k.box("wood_old", (s * (w / 2 + 0.07), 0, h / 2), (0.07, 0.07, h + 0.3))
    k.at = Matrix.Identity(4)


def barrel(k, m, mat="rust"):
    k.lathe(mat, [(0, 0.02), (0.27, 0.02), (0.29, 0), (0.29, 0.28), (0.305, 0.295), (0.29, 0.31), (0.29, 0.57), (0.305, 0.585), (0.29, 0.60), (0.29, 0.87), (0.275, 0.86), (0, 0.85)], 20, m=m)


def sledgehammer(k):
    """Handle along Z, head on top, striking face to -Y."""
    k.log("wood_raw", (0, 0, 0), (0, 0, 0.86), 0.0165, sides=12, wobble=0.02)
    h = 0.83
    for y0, y1, s0, s1 in ((-0.095, -0.075, 0.029, 0.036), (-0.075, 0.075, 0.036, 0.036), (0.075, 0.095, 0.036, 0.029)):
        ring = lambda y, s: [Vector((s * (1 if a in (0, 1, 6, 7) else -1) * (1 if a % 2 else 1), 0, 0)) for a in range(8)]
        def oct(y, s):
            c = s * 0.55
            return [Vector(p) for p in ((s, y, h - c), (s, y, h + c), (c, y, h + s), (-c, y, h + s), (-s, y, h + c), (-s, y, h - c), (-c, y, h - s), (c, y, h - s))]
        a, b = oct(y0, s0), oct(y1, s1)
        for i in range(8):
            j = (i + 1) % 8
            k.quad("steel", [a[j], a[i], b[i], b[j]], [(i * 0.1, y0), (i * 0.1 + 0.1, y0), (i * 0.1 + 0.1, y1), (i * 0.1, y1)])
        if y0 < -0.09: k.quad("steel", a, [(p.x * 3, p.z * 3) for p in a])
        if y1 > 0.09: k.quad("steel", b[::-1], [(p.x * 3, p.z * 3) for p in b[::-1]])


def tree(name, seed, height=8.0, spread=2.6, leaves=520, bark="bark"):
    """Trunk, limbs and twig cards whose normals point away from the crown, so light wraps softly."""
    k = Kit(seed); r = k.rng
    tips = []

    def limb(p, d, ln, rad, level):
        pts = [p]
        for _ in range(4):
            d = (d + Vector((r.gauss(0, 0.12), r.gauss(0, 0.12), 0.10 if level else 0.03))).normalized()
            pts.append(pts[-1] + d * ln / 4)
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            k.log(bark, a, b, rad * (1 - i * 0.17), None, 7 if level < 2 else 4, 0.04, taper=0.17)
            if level: tips.append((a.lerp(b, r.random()), d))
        if level == 3 or rad < 0.012: return
        count = 14 if level == 0 else 4
        for i in range(count):
            t = r.uniform(0.27, 1.0) if level == 0 else r.uniform(0.25, 1.0)
            at = pts[0].lerp(pts[-1], t) if level else pts[min(int(t * 4), 3)].lerp(pts[min(int(t * 4) + 1, 4)], t * 4 % 1)
            a = r.uniform(0, math.tau) if level else i * 2.4
            out = Vector((math.cos(a), math.sin(a), r.uniform(0.15, 0.75)))
            limb(at, (out + d * 0.5).normalized(), (spread if level == 0 else ln * 0.55) * r.uniform(0.7, 1.1) * (1.25 - 0.70 * t if level == 0 else 1), rad * 0.42, level + 1)

    limb(Vector((0, 0, -0.2)), Vector((r.gauss(0, 0.05), r.gauss(0, 0.05), 1)), height, 0.17, 0)
    wood = k.build(name + "_wood")
    centre = sum((t[0] for t in tips), Vector()) / len(tips)
    far = max((t[0] - centre).length for t in tips)
    verts, faces, uvs, normals, cols = [], [], [], [], []
    for _ in range(leaves):
        p, d = r.choice(tips)
        s = r.uniform(0.65, 1.1)
        up = (d + Vector((r.gauss(0, 0.5), r.gauss(0, 0.5), r.gauss(0.1, 0.4)))).normalized()
        side = up.cross(Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1)))).normalized()
        base = len(verts)
        q = [p - side * s / 2, p + side * s / 2, p + side * s / 2 + up * s, p - side * s / 2 + up * s]
        verts += q; faces.append((base, base + 1, base + 2, base + 3)); uvs += [(0, 0), (1, 0), (1, 1), (0, 1)]
        for v in q:
            n = (v - centre); depth = min(n.length / far, 1)
            normals.append((n.normalized() + Vector((0, 0, 0.25))).normalized())
            shade = 0.30 + 0.70 * depth ** 1.5
            cols.append((shade, r.random(), 1, 1))
    me = bpy.data.meshes.new(name + "_leaves"); me.from_pydata(verts, [], faces)
    me.materials.append(bpy.data.materials.get("leaves") or bpy.data.materials.new("leaves"))
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for uv in uvs for c in uv])
    c = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); c.data.foreach_set("color", [x for q in cols for x in q])
    me.color_attributes.active_color = c
    me.polygons.foreach_set("use_smooth", [True] * len(faces))
    me.normals_split_custom_set([tuple(n) for n in normals])
    ob = bpy.data.objects.new(name + "_leaves", me); bpy.context.collection.objects.link(ob)
    return wood, ob


def grass(name, seed, blades=16, height=0.42, spread=0.16, seeds=0.0):
    """A tuft of curved blades; vertex colour red is the height along the blade."""
    import random
    r = random.Random(seed)
    verts, faces, cols, normals = [], [], [], []
    for _ in range(blades):
        a = r.uniform(0, math.tau); q = spread * math.sqrt(r.random())
        root = Vector((math.cos(a) * q, math.sin(a) * q, 0))
        yaw = r.uniform(0, math.tau); lean = Vector((math.cos(yaw), math.sin(yaw), 0)) * r.uniform(0.1, 0.6)
        side = Vector((-math.sin(yaw), math.cos(yaw), 0)); h = height * r.uniform(0.55, 1.1); w = r.uniform(0.004, 0.0085); tone = r.random()
        base = len(verts)
        for i, t in enumerate((0, 0.4, 0.75)):
            c = root + lean * h * t * t + Vector((0, 0, h * t * (1 - 0.2 * t)))
            for s in (-1, 1): verts.append(c + side * w * s * (1 - 0.45 * t)); cols.append((t, tone, 0, 1)); normals.append((lean * 0.3 + Vector((0, 0, 1))).normalized())
        verts.append(root + lean * h + Vector((0, 0, h * 0.8))); cols.append((1, tone, 0, 1)); normals.append(Vector((0, 0, 1)))
        faces += [(base, base + 1, base + 3, base + 2), (base + 2, base + 3, base + 5, base + 4), (base + 4, base + 5, base + 6)]
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces)
    me.materials.append(bpy.data.materials.get("grass") or bpy.data.materials.new("grass"))
    c = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); c.data.foreach_set("color", [x for q in cols for x in q]); me.color_attributes.active_color = c
    me.polygons.foreach_set("use_smooth", [True] * len(faces))
    me.normals_split_custom_set_from_vertices([tuple(n) for n in normals])
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    return ob
