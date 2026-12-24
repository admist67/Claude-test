"""Small things of the brickworks' yard: gate and barrier, overhead pipes, masts, racks, stacks and
heaps. Built by factory_yard.py. What repeats a lot is kept to a few surfaces and shards."""
import math
from mathutils import Vector
from factory_steel import *
from fracture import Structure, scatter


# ---------------------------------------------------------------- the entrance

def barrier(name):
    """Striped boom across the road, stuck half raised. The post stands at -X, the fork at +X."""
    s = Structure(name, 601); x, z = -2.55, 0.92; up = T4((x, 0, z)) @ rot(-17, "Y")
    s.solid("concrete", lambda k: k.box("concrete", (x, 0, 0.03), (0.6, 0.4, 0.18), masonry=True))
    steel(s, lambda k: plate(k, "paint_red", (x, 0.09, 0.6), (0.26, 0.14, 0.98)), 2, 0.5)
    steel(s, lambda k: turned(k, "paint_red", [(0, -0.12), (0.07, -0.12), (0.07, 0.04), (0, 0.04)], 8, up @ rot(-90, "X")))
    def boom(k):
        cuts = [-0.62] + [0.05 + 0.67 * i for i in range(9)]
        ring = lambda i: [up @ Vector((cuts[i] + 0.05 * q, y, h)) for y, h, q in ((-0.115, -0.05, -1), (-0.045, -0.05, -1), (-0.045, 0.05, 1), (-0.115, 0.05, 1))]
        first = len(k.faces)
        loft(k, "paint_white", [ring(i) for i in range(len(cuts))])
        for i in range(len(k.faces) - first - 2):
            if i // 4 % 2 == 0: k.mats[first + i] = "paint_red"
        k.mats[-2] = "paint_red"
    steel(s, boom, 6, 0.4, seeds=[up @ Vector((-0.3 + i * 1.03, -0.08, 0)) for i in range(6)])
    s.solid("concrete", lambda k: k.box("concrete", (-0.62, -0.08, -0.06), (0.34, 0.2, 0.42), up))
    steel(s, lambda k: (plate(k, "paint_red", (2.72, 0, 0.42), (0.08, 0.08, 0.94)), [plate(k, "paint_red", (2.72, q * 0.1, 0.96), (0.08, 0.03, 0.24)) for q in (-1, 1)], plate(k, "paint_red", (2.72, 0, 0.86), (0.08, 0.23, 0.05))), 2)
    return s


def gate_steel(name):
    """Two leaves of sheet steel on concrete posts. Both stand open to the yard (+Y), one not all
    the way: it has sagged and drags on the ground."""
    s = Structure(name, 605); paint = "paint_green"; W, H = 3.36, 2.1
    for q in (-1, 1):
        s.solid("concrete", lambda k: loft(k, "concrete", [[Vector((q * 3.7 + x, y, z)) for x, y in ((-r, -r), (r, -r), (r, r), (-r, r))] for r, z in ((0.19, -0.05), (0.19, 2.3), (0.03, 2.42))]), 5)
        steel(s, lambda k: [plate(k, "rust", (q * 3.48, 0.1, z), (0.1, 0.1, 0.12)) for z in (0.35, 1.9)], 1)
        m = T4((q * 3.42, 0.12, 0.1)) @ rot(-q * (90 - (6 if q < 0 else 32)), "Z") @ rot(1.1 if q > 0 else 0, "Y")
        # The leaf runs from its hinge towards the middle of the road.
        def frame_draw(k):
            for x in (0.03, W / 2, W - 0.03): plate(k, paint, (-q * x, 0, H / 2), (0.06, 0.05, H), m)
            for z in (0.03, H * 0.5, H - 0.03):
                for a, b in ((0.06, W / 2 - 0.03), (W / 2 + 0.03, W - 0.06)): plate(k, paint, (-q * (a + b) / 2, 0, z), (b - a, 0.05, 0.06), m)
            for i in range(8): k.box(paint, (-q * (0.24 + i * 0.41), 0, H + 0.08), (0.02, 0.02, 0.2), m, skip=("-z",))
        steel(s, frame_draw, 6)
        for a, b in ((0.0, W / 2), (W / 2, W)):
            sheet(s, paint, ribbed(W / 2 - 0.01, 6, 0.03), m @ Vector((-q * (a + b) / 2, -0.028, 0.02)), m @ Vector((-q * (a + b) / 2, -0.028, H - 0.02)), m.to_3x3() @ Vector((0, -1, 0)), 4)
        steel(s, lambda k: turned(k, "rust", [(0, -0.03), (0.08, -0.03), (0.08, 0.03), (0, 0.03)], 8, m @ T4((-q * (W - 0.2), -0.07, 0.0)) @ rot(90, "X")))
    return s


# ---------------------------------------------------------------- pipes and masts

def pipe_rack(name):
    """Overhead pipes on a steel portal at X = 0; the next portal comes with the next piece. The
    thick pipe is lagged: one length of its cover is gone, the wool hangs down."""
    s = Structure(name, 611); s.fine = False; L = 6.0
    for q in (-1, 1):
        steel(s, lambda k: rolled(k, "rust", ibeam(0.16, 0.16, 0.016), (0.09, q * 0.6, 0.0), (0.09, q * 0.6, 5.0), (1, 0, 0)), 4)
        steel(s, lambda k: plate(k, "rust", (0.09, q * 0.6, 0.02), (0.36, 0.36, 0.08)))
    for z in (4.06, 5.06): steel(s, lambda k: rolled(k, "rust", channel(0.1, 0.16), (0.04, -0.7, z), (0.04, 0.7, z)), 1)
    lattice(s, "rust", (((0.09, -0.6, 0.6), (0.09, -0.6, 3.9)), ((0.09, 0.6, 0.6), (0.09, 0.6, 3.9))), 2, 0.07, both=True)
    line = lambda y, z, r, sides, pieces, fill: steel(s, lambda k: turned(k, "rust", [(0, 0), (r, 0), (r, L), (0, L)], sides, lying(0, y, z)), pieces, fill)
    line(0.28, 5.42, 0.16, 8, 4, 0.3); line(-0.22, 5.24, 0.095, 7, 3, 0.4); line(-0.5, 5.2, 0.055, 5, 2, 0.5)
    line(-0.35, 4.25, 0.11, 7, 3, 0.4)
    for a, b in ((0.0, 1.55), (1.55, 3.1), (4.35, 6.0)):
        def cover(k): turned(k, "zinc", [(0.165, a), (0.26, a), (0.26, b - 0.07), (0.27, b - 0.07), (0.27, b), (0.165, b), (0.165, a)], 10, lying(0, 0.28, 5.42))
        drop(steel(s, cover, 2, 0.6), lambda p, n: abs(n.x) < 0.5 and n.y * (p.y - 0.28) + n.z * (p.z - 5.42) < 0)
    def wool(k):
        turned(k, "hay", [(0.16, 3.1), (0.235, 3.12), (0.215, 3.5), (0.24, 4.0), (0.16, 4.1), (0.16, 3.1)], 8, lying(0, 0.28, 5.42))
    s.solid("wood", wool, 2, 0.3)
    for x, long, w in ((3.3, 1.0, 0.3), (3.72, 0.55, 0.24)):
        ring = lambda y, z, r: [Vector((x + q * w / 2 + r, y + p * 0.025, z)) for q, p in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        s.solid("wood", lambda k: loft(k, "hay", [ring(0.12, 5.3 - long, 0.05), ring(0.06, 5.3 - long * 0.5, -0.03), ring(0.09, 5.32, 0)]), 1, 0.2)
    return s


def lamp_mast(name):
    """Concrete lamp post by the road. The arm and its lamp reach out to the front (-Y); two
    insulators on the back carry the wires on to the next mast."""
    s = Structure(name, 621); s.fine = False
    ring = lambda r, z: [Vector((x * r, y * r, z)) for x, y in ((-0.6, -1), (0.6, -1), (1, -0.6), (1, 0.6), (0.6, 1), (-0.6, 1), (-1, 0.6), (-1, -0.6))]
    s.solid("concrete", lambda k: loft(k, "concrete", [ring(0.17, -0.05), ring(0.1, 7.6)]), 6, seeds=[Vector((0.01 * (i % 2), 0, 0.5 + i * 1.32)) for i in range(6)])
    steel(s, lambda k: turned(k, "zinc", [(0, 7.36), (0.135, 7.36), (0.135, 7.64), (0, 7.66)], 8))
    steel(s, lambda k: pipe(k, "zinc", [(0, -0.1, 7.45), (0, -0.55, 7.8), (0, -1.05, 7.9)], 0.035, 5), 2)
    head = lambda y, w, a, b: [Vector((x, y, z)) for x, z in ((-w, a), (w, a), (w * 0.6, b), (-w * 0.6, b))]
    steel(s, lambda k: loft(k, "zinc", [head(-1.62, 0.09, 7.86, 7.94), head(-1.45, 0.15, 7.8, 7.99), head(-1.0, 0.08, 7.84, 7.97)]), 1, 0.3)
    for z in (7.5, 7.05):
        steel(s, lambda k: (k.box("zinc", (0, 0.18, z), (0.03, 0.2, 0.03)), turned(k, "zinc", [(0, z + 0.01), (0.05, z + 0.01), (0.03, z + 0.13), (0, z + 0.14)], 6, T4((0, 0.27, 0)))))
    return s


def insulator(k, at, high, r=0.075, sheds=3, surface="lens", down=False):
    """Porcelain with skirts, standing on `at` or hanging from it."""
    step = high / sheds; line = [(0, 0)]
    for i in range(sheds): line += [(r, i * step + step * 0.12), (r * 0.42, (i + 0.75) * step)]
    turned(k, surface, line + [(0, high)], 7, T4(at) @ (rot(180, "X") if down else O))


def pylon(name):
    """Lattice mast of the power line: four angle bars, crossed flats, two cross arms along X with
    hanging insulators, one on top. The line runs along Y."""
    s = Structure(name, 631); H = 10.3
    corner = lambda x, y, z: Vector((x, y, 0)) * (0.74 - 0.52 * min(z / 8.2, 1.0)) + UP * z
    for x in (-1, 1):
        for y in (-1, 1):
            s.solid("concrete", lambda k: k.box("concrete", (x * 0.74, y * 0.74, 0.03), (0.34, 0.34, 0.2), masonry=True))
            leg = [(0, 0), (-x * 0.09, 0), (-x * 0.09, 0.014), (-x * 0.014, 0.014), (-x * 0.014, 0.09), (0, 0.09)]
            if x > 0: leg = leg[::-1]
            for a, b, n in ((0.1, 8.2, 4), (8.2, H, 1)):
                steel(s, lambda k: rolled(k, "rust", leg, corner(x, y, a), corner(x, y, b), (0, -y, 0)), n)
    side = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for i in range(4):
        p, q = side[i], side[(i + 1) % 4]
        for z0, z1, n in ((0.45, 3.0, 2), (3.0, 5.6, 3), (5.6, 8.2, 4)):
            lattice(s, "rust", ((corner(*p, z0), corner(*p, z1)), (corner(*q, z0), corner(*q, z1))), n, 0.05, 0.008, n, both=True)
        lattice(s, "rust", ((corner(*p, 8.2), corner(*p, H)), (corner(*q, 8.2), corner(*q, H))), 3, 0.045, 0.008, 3)
    for z, reach in ((8.35, 1.25), (9.75, 0.95)):
        def arm(k):
            for y in (-1, 1): bar(k, "rust", (-reach, y * 0.2, z), (reach, y * 0.2, z), 0.05, 0.06)
            for q in (-1, 1):
                bar(k, "rust", (q * reach, -0.23, z), (q * reach, 0.23, z), 0.06, 0.05)
                for y in (-1, 1): bar(k, "rust", (q * (reach - 0.04), y * 0.2, z + 0.03), (q * 0.22, y * 0.2, z + 0.45), 0.03, 0.03)
        steel(s, arm, 3)
        for q in (-1, 1): s.solid("glass", lambda k: insulator(k, (q * (reach - 0.0), 0, z - 0.02), 0.42, down=True), 1, 0.6)
    steel(s, lambda k: plate(k, "rust", (0, 0, H), (0.5, 0.5, 0.05)))
    s.solid("glass", lambda k: insulator(k, (0, 0, H + 0.02), 0.42), 1, 0.6)
    return s


# ---------------------------------------------------------------- stacks and racks

def slab_stack(name):
    """Four hollow-core floor slabs on timbers, the top one set down askew."""
    s = Structure(name, 641); s.fine = False; t = 0.2; z = 0.1
    for i, (yaw, dx, dy) in enumerate(((0, 0, 0), (0.8, 0.03, -0.02), (-0.6, -0.04, 0.02), (3.5, 0.06, -0.05))):
        if i < 3:
            h = 0.1 if i == 0 else 0.06
            for q in (-1, 1): s.timber("wood_old", (q * 1.1, 0.02 * i, z - h / 2), (0.1, 1.42, h), pieces=1, end="wood_old")
        m = T4((dx, dy, z + t / 2)) @ rot(yaw, "Z")
        e = s.solid("concrete", lambda k: k.box("concrete", (0, 0, 0), (2.96, 1.42, t), m, jitter=0.006), 2, 0.6)
        for q in (-1, 1):
            for j in range(6):
                hole = [m @ Vector((q * 1.492, q * ((j - 2.5) * 0.225 + 0.075 * math.cos(a)), 0.075 * math.sin(a))) for a in [math.tau * (n + 0.5) / 6 for n in range(6)]]
                decal(e, "wire", hole)
        z += t + (0.06 if i < 2 else 0.0)
    return s


def cable_drum(name):
    """Wooden drum standing on its rims, axis along Y, a last turn of cable on it."""
    s = Structure(name, 651); s.fine = False; r, n = 0.65, 16
    rim = [(r * math.cos(math.tau * (i + 0.5) / n), r * math.sin(math.tau * (i + 0.5) / n)) for i in range(n)]
    low = min(z for _, z in rim); planks = 5
    for q in (-1, 1):
        def flange(first, last):
            def draw(k):
                for i in range(first, last):
                    a, b = -r * 0.99 + i * 1.98 * r / planks, -r * 0.99 + (i + 1) * 1.98 * r / planks - 0.008
                    y = q * 0.4 + k.rng.uniform(-0.004, 0.004)
                    slice_ = clip(rim, a, b)
                    loft(k, "wood_old", [[Vector((x, y + d, z - low)) for x, z in slice_[::-1]] for d in (-0.03, 0.03)])
                    along_x(k, 2)
            s.solid("wood", draw, 1)
        flange(0, 2); flange(2, 3); flange(3, 5)
        steel(s, lambda k: turned(k, "rust", [(0, 0), (0.13, 0), (0.13, 0.02), (0.05, 0.02), (0.05, 0.05), (0, 0.05)], 8, T4((0, q * 0.43, -low)) @ rot(-90 * q, "X")))
    def core(k):
        line = [(0, -0.37), (0.4, -0.37)]
        for i in range(6): line += [(0.4, -0.37 + i * 0.1233), (0.43, -0.37 + (i + 0.5) * 0.1233)]
        turned(k, "wire", line + [(0.4, 0.37), (0, 0.37)], 12, T4((0, 0, -low)) @ rot(90, "X"))
    s.solid("wood", core, 4, 0.7)
    s.solid("wood", lambda k: pipe(k, "wire", [(0.43, -0.2, -low - 0.05), (0.47, -0.22, 0.25), (0.6, -0.3, 0.04), (0.95, -0.5, 0.025), (1.0, -0.2, 0.025)], 0.022, 5), 1)
    s.timber("wood_old", (-0.33, 0, 0.05), (0.14, 0.9, 0.1), rot(24, "Y"), pieces=1, end="wood_old")
    return s


def along_x(k, last):
    """Lays the grain of the last faces along X, as on planks that lie level."""
    for i in range(len(k.faces) - last, len(k.faces)): k.uvs[i] = [(k.verts[v].z / TILE, k.verts[v].x / TILE + i * 0.37) for v in k.faces[i]]


def clip(outline, low, high):
    """What lies between two heights of a convex outline."""
    for level, sign in ((low, 1), (high, -1)):
        out = []
        for p, q in zip(outline, outline[1:] + outline[:1]):
            a, b = (p[1] - level) * sign, (q[1] - level) * sign
            if a >= 0: out.append(p)
            if a * b < 0: out.append((p[0] + (q[0] - p[0]) * a / (a - b), level))
        outline = out
    return outline


def gas_rack(name):
    """Cage with six gas cylinders, open at the front but for a chain bar."""
    s = Structure(name, 661); s.fuel = 90000; s.fine = False; dark = "steel_dark"; w, d = 0.77, 0.27
    steel(s, lambda k: plate(k, dark, (0, 0, 0.06), (1.6, 0.6, 0.05)), 2)
    steel(s, lambda k: [k.box(dark, (x * 0.7, 0, 0.02), (0.08, 0.56, 0.05)) for x in (-1, 1)])
    for x in (-1, 1): steel(s, lambda k: [plate(k, dark, (x * w, y * d, 0.905 + y * 0.012), (0.045, 0.045, 1.65 + y * 0.024)) for y in (-1, 1)] + [plate(k, dark, (x * w, 0, z), (0.03, 2 * d - 0.05, 0.035)) for z in (0.6, 1.15)], 2)
    for z in (0.6, 1.15): steel(s, lambda k: plate(k, dark, (0, d, z), (2 * w - 0.045, 0.03, 0.04)))
    steel(s, lambda k: plate(k, dark, (0, -d, 0.92), (2 * w - 0.045, 0.025, 0.035)))
    steel(s, lambda k: k.box(dark, (0, 0, 1.75), (1.72, 0.72, 0.03), rot(5, "X"), masonry=True), 2, 0.6)
    line = [(0, 0), (0.108, 0), (0.108, 1.12), (0.09, 1.21), (0.045, 1.27), (0.045, 1.3), (0.055, 1.3), (0.055, 1.42), (0, 1.43)]
    for i, x in enumerate((-0.6, -0.36, -0.12, 0.12, 0.36, 0.6)):
        y = 0.13 + (-0.04, 0.0, -0.02, 0.0, -0.16, -0.01)[i]
        steel(s, lambda k: turned(k, "fuel_red", line, 10, T4((x, y, 0.086)) @ rot(-5 if i == 4 else 0, "X")), 2, 0.25)
    return s


def honor_board(name):
    """Board where the pictures of the best workers hung: concrete uprights, a beam, faded frames.
    The pictures are gone, some of the frames too."""
    s = Structure(name, 671); s.fine = False
    for x in (-2.38, 0, 2.38):
        s.solid("concrete", lambda k: loft(k, "concrete", [[Vector((x + a * r, b * r2, z)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for r, r2, z in ((0.12, 0.25, -0.05), (0.12, 0.14, 2.16))]), 4)
    for a, b in ((-2.5, 0.0), (0.0, 2.5)):
        s.solid("concrete", lambda k: plate(k, "concrete", ((a + b) / 2, -0.03, 2.28), (b - a - 0.004, 0.46, 0.23)), 3)
        c = (a + b) / 2 + (0.06 if a < 0 else -0.06)
        steel(s, lambda k: [plate(k, "rust", (c, 0.03, z), (2.27, 0.04, 0.05)) for z in (0.66, 1.33, 2.02)], 2)
        for i in range(3):
            for j in range(2):
                if (a < 0, i, j) in ((True, 1, 0), (False, 2, 1), (False, 0, 0)): continue
                x, z = c + (i - 1) * 0.72, 1.0 + j * 0.68; tilt = rot(-9 if (a < 0, i, j) == (False, 1, 0) else 0, "Y")
                m = T4((x, -0.02, z)) @ tilt; blank = (i + j + (a < 0)) % 3 != 0
                def picture(k):
                    for q in (-1, 1): k.box("paint_blue", (q * 0.255, 0, 0), (0.05, 0.05, 0.64), m); k.box("paint_blue", (0, 0, q * 0.295), (0.46, 0.05, 0.05), m)
                    if blank: k.box("paint_blue", (0, 0.012, 0), (0.46, 0.012, 0.54), m)
                steel(s, picture, 2)
    s.solid("concrete", lambda k: plate(k, "concrete", (0, -0.17, 0.05), (4.5, 0.14, 0.22)), 4)
    return s


def dumpster(name):
    """Steel skip for rubbish on two skids; one lid thrown open, black sacks in it."""
    s = Structure(name, 681); s.fine = False; c = "machine_green"; h = 1.12
    def body(k):
        ring = lambda w, d, z: [Vector((x * w, y * d, z)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        rings = [ring(0.72, 0.5, 0.1), ring(0.86, 0.62, 0.62), ring(0.86, 0.62, h - 0.06), ring(0.9, 0.65, h - 0.06), ring(0.9, 0.65, h), ring(0.83, 0.59, h), ring(0.69, 0.47, 0.14)]
        loft(k, c, rings)
    steel(s, body, 6, 0.8)
    for x in (-0.45, 0.45): steel(s, lambda k: rolled(k, "steel_dark", channel(0.1, 0.12), (x, -0.6, 0.06), (x, 0.6, 0.06)))
    for q, open_by in ((-1, 0), (1, -112)):
        m = T4((q * 0.45, 0.64, h + 0.012)) @ rot(open_by, "X")
        steel(s, lambda k: loft(k, c, [[m @ Vector((x, y, z)) for x, z in ((-0.43, 0), (0.43, 0), (0.41, 0.05), (-0.41, 0.05))] for y in (0.0, -1.27)][::-1]), 1, 0.6)
    for x, y, z, r in ((0.33, -0.12, 0.44, 0.36), (0.28, 0.1, 0.86, 0.3)):
        s.solid("wood", lambda k: turned(k, "wire", [(0, -r * 0.8), (r * 0.8, -r * 0.6), (r, 0), (r * 0.7, r * 0.6), (r * 0.15, r * 0.85), (r * 0.2, r * 1.1), (0, r * 1.1)], 7, T4((x, y, z))), 1, 0.2)
    return s


def rubble_heap(name):
    """What a wall leaves behind: a bank of brick dust, broken slabs with their bars out, bricks."""
    s = Structure(name, 691); s.fine = False; rng = s.rng
    def bank(k):
        rings = []
        for r, z in ((1.5, -0.04), (1.22, 0.1), (0.8, 0.33), (0.3, 0.45)):
            rings.append([Vector((r * math.cos(a) * f, r * math.sin(a) * f, z + rng.uniform(-0.04, 0.04) * (z > 0))) for a, f in [(math.tau * i / 10, rng.uniform(0.86, 1.03)) for i in range(10)]])
        loft(k, "brick_raw", rings)
        k.uvs = [[(k.verts[v].x / TILE, k.verts[v].y / TILE) for v in f] for f in k.faces]
    s.solid("brick", bank, 6, 0.8, 0.2, seeds=[Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, 0.15)) for a in [math.tau * i / 6 for i in range(6)]])
    slab = lambda k: k.box("concrete", (0, 0, 0), (1.7, 1.15, 0.14), jitter=0.01)
    bars = [(Vector((-1.05, y, 0)), Vector((1.05, y, 0)), 0.011) for y in (-0.35, 0.0, 0.35)]
    spots = [(-0.55, -0.35, 0.36, 28, 24, -10), (0.5, 0.2, 0.42, 110, -22, 14), (0.15, -0.75, 0.24, -20, 30, 6), (-0.35, 0.65, 0.33, 200, 26, 8), (0.85, -0.5, 0.16, 60, 12, -18), (-1.0, 0.3, 0.13, 140, 9, 12)]
    def lies(i, middle):
        x, y, z, yaw, tilt, roll = spots[i]
        return T4(-middle) @ T4((x, y, z)) @ rot(yaw, "Z") @ rot(tilt, "X") @ rot(roll, "Y")
    crumbled(s, "concrete", slab, scatter(rng, (-0.85, -0.55, -0.05), (0.85, 0.55, 0.05), len(spots)), lies, bars, 0.2)
    for e in s.elements: repaint(e, "concrete_core", "concrete")
    for i in range(13):
        a = rng.uniform(0, math.tau); r = rng.uniform(0.35, 1.35); z = max(0.03, 0.5 - r * 0.36)
        def bricks(k):
            for j in range(3): k.box("brick_new", (rng.uniform(-0.16, 0.16) , rng.uniform(-0.16, 0.16), 0.02 + j * 0.035), (rng.choice((0.25, 0.25, 0.14)), 0.12, 0.065), T4((r * math.cos(a), r * math.sin(a), z)) @ rot(rng.uniform(0, 180), "Z") @ rot(rng.uniform(-30, 30), "X") @ rot(rng.uniform(-25, 25), "Y"))
        s.solid("brick", bricks, 1, 0.8, 0.1)
    return s
