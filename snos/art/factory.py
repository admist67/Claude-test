"""The brickworks: kiln hall, chimney stack, office, press shop: python factory.py OUT_DIR [name ...]
The front looks to -Y; the origin is the middle of the plan on the ground."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import place
from fracture import Structure, COURSE, HALF, scatter
from parts import *
from factory_parts import *


def stack(name="stack", seed=701):
    """Chimney: square brick pedestal, tapered round shaft in steel hoops, a corbelled head black with soot."""
    s = Structure(name, seed)
    foot, W, T = 0.3, 28 * HALF, 3 * HALF
    s.cluster = 0
    for q in (-1, 1):
        s.concrete((0, q * 1.62, foot / 2 - 0.05), (3.96, 0.72, foot + 0.1), pieces=4)
        s.concrete((q * 1.62, 0, foot / 2 - 0.05), (0.72, 2.516, foot + 0.1), pieces=3)
    walls = ((place(0, -W / 2 + T / 2, foot), 28), (place(0, W / 2 - T / 2, foot, 180), 28), (place(-W / 2 + T / 2, 0, foot, -90), 22), (place(W / 2 - T / 2, 0, foot, 90), 22))
    for i, (m, cols) in enumerate(walls):  # 48 courses, a soot door in front
        brick_wall(s, m, cols * HALF, 48 * COURSE, T, [(11, 6, 4, 13)] if i == 0 else [], 1.2, inside="brick_dark", wide=14, tall=16)
    top = foot + 48 * COURSE
    strip = lambda c, size: s.solid("brick", lambda k: k.box("brick", c, size, masonry=True), 3, seeds=along(*[[c[i] + q * size[i] / 2 * (size[i] > 1) for i in range(3)] for q in (-1, 1)], 3))
    for q in (-1, 1):  # projecting courses under the cap
        strip((0, q * (W / 2 + 0.04), top - 0.1125), (W + 0.16, 0.08, 0.225)); strip((q * (W / 2 + 0.04), 0, top - 0.1125), (0.08, W, 0.225))
    cap = top + 0.2
    for q in (-1, 1):
        s.concrete((0, q * 1.36, top + 0.1), (3.92, 1.2, 0.2), pieces=4)
        s.concrete((q * 1.36, 0, top + 0.1), (1.2, 1.516, 0.2), pieces=2)
    s.solid("metal", lambda k: [k.box("rust", (0, -W / 2 + 0.05, foot + 10.5 * COURSE), (6 * HALF - 0.01, 0.05, 13 * COURSE - 0.01)), k.box("steel_dark", (0.24, -W / 2 + 0.0, foot + 10.5 * COURSE), (0.04, 0.06, 0.2))], 2, 0.5)
    # shaft
    H, tier = 22.0, 27
    radius = lambda z: 1.5 - 0.52 * (z - cap) / H + max(0.0, 0.10 - (z - cap) * 0.2)
    turn, sides = 18.0, 20
    belt = cap + 13.5 * tier * COURSE / 2
    def paint(facet, z):
        if z > cap + 9 * tier * COURSE: return "brick_dark"
        if belt < z < belt + 0.9: return "brick_white" if (facet + int((z - belt) / 0.3)) % 2 else "brick"
        return "brick"
    for i in range(10):
        z = cap + i * tier * COURSE; r = radius(z)
        s.cluster = 1 + i // 4
        thick = (0.40, 0.33, 0.27)[i // 4]
        lines = [b for b in (cap + 0.5, belt, belt + 0.3, belt + 0.6, belt + 0.9) if z < b < z + tier * COURSE]
        for q in range(4):
            round_wall(s, radius, z, tier, q * 90 + (i % 2) * 36, 5, turn, thick, 1.38, breaks=lines, paint=paint, shade=0.95)
    z = cap + 10 * tier * COURSE; r = radius(z)
    for q in range(4):  # corbelled head
        s.shell("brick_dark", "brick", [(r, z), (r, z + 0.54), (r + 0.07, z + 0.56), (r + 0.07, z + 0.74), (r + 0.15, z + 0.76), (r + 0.15, z + 1.2), (r + 0.06, z + 1.26), (r + 0.06, z + 1.55)], q * 90, q * 90 + 90, 0.27, 5, steps=5)
    head = z + 1.55
    for q in range(2): s.shell("rust", "metal", [(r + 0.1, head), (r + 0.1, head + 0.06)], q * 180, q * 180 + 180, 0.36, 2, steps=10)
    for i in range(14):  # hoops
        zz = cap + 0.75 + i * 1.5; rr = radius(zz) + 0.026
        s.cluster = 1 + min(int((zz - cap) / (tier * COURSE * 4)), 2)
        for q in range(2): s.shell("rust", "metal", [(rr, zz), (rr, zz + 0.09)], q * 180 + 90, q * 180 + 270, 0.03, 1, joint=0.5, steps=10)
    # ladder: up the pedestal, then up the shaft in a cage
    s.cluster = 0
    metal = lambda draw, n=1: s.solid("metal", draw, n, 0.4, 0.8)
    metal(lambda k: ladder(k, "rust", (-1.05, -W / 2 - 0.17, 1.5), (-1.05, -W / 2 - 0.17, cap + 0.9), wall=0.17))
    way = Vector((math.cos(math.radians(-135)), math.sin(math.radians(-135)), 0))
    flat = math.cos(math.radians(turn / 2))  # the middle of a facet is nearer than its edges
    spot = lambda z: way * (radius(z) * flat + 0.2) + Vector((0, 0, z))
    n = 7; lo, hi = cap + 0.05, head + 0.35
    for i in range(n):
        a, b = lo + (hi - lo) * i / n, lo + (hi - lo) * (i + 1) / n - 0.01
        s.cluster = 1 + min(int(((a + b) / 2 - cap) / (tier * COURSE * 4)), 2)
        metal(lambda k: ladder(k, "rust", spot(a), spot(b), out=way, wall=0.2, cage=i > 0))
    for a in (30, 210):
        p = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)) * r
        metal(lambda k: [k.box("rust", (p.x, p.y, head + 0.35), (0.04, 0.04, 0.6)), k.box("fuel_red", (p.x, p.y, head + 0.68), (0.13, 0.13, 0.18))])
    return s


def kiln_hall(name="kiln_hall", seed=711):
    """The kiln shop: brick walls with piers, steel frame, slate roof with a lantern, a tunnel kiln, a travelling crane."""
    s = Structure(name, seed)
    n, B = 5, 39  # bays, half-bricks in each
    L, W, T = n * B * HALF, 96 * HALF, 3 * HALF  # 25.35 x 12.48
    bay, rows = B * HALF, 88
    H = rows * COURSE  # 6.6
    end = 90 * HALF
    line = lambda i: -L / 2 + i * bay
    front, back = place(0, -W / 2 + T / 2), place(0, W / 2 - T / 2, 0, 180)
    left, right = place(-L / 2 + T / 2, 0, 0, -90), place(L / 2 - T / 2, 0, 0, 90)
    win = lambda i: (i * B + 10, 20, 20, 50)
    gate = (B + 5, 28, 0, 52)
    fr = [win(0), gate, win(2), win(3), win(4)]
    bk = [win(0), win(1), (2 * B + 15, 8, 0, 29), win(3), win(4)]
    lf = [(9, 20, 20, 50), (61, 20, 20, 50), (41, 9, 0, 29)]
    rt = [(21, 22, 0, 40), (60, 20, 20, 50)]
    kw = dict(density=1.95, inside="plaster_white", wide=13, tall=25)
    for c, m, length, holes in ((0, front, L, fr), (1, back, L, bk), (2, left, end, lf), (3, right, end, rt)):
        s.cluster = c
        brick_wall(s, m, length, H, T, holes, **kw)
        for a, k, z, rise in holes:
            x, w = (a + k / 2) * HALF - length / 2, k * HALF
            s.concrete((x, -T / 2 - 0.02, (z + rise) * COURSE + 0.13), (w + 0.5, 0.09, 0.26), m, pieces=2, joint=0.9)
            if z:
                s.concrete((x, -T / 2 - 0.05, z * COURSE - 0.04), (w + 0.2, 0.16, 0.08), m, pieces=2, joint=0.8)
                steel_window(s, m @ T4((x, -0.06, (z + rise / 2) * COURSE)), w - 0.01, rise * COURSE - 0.01, 4, 4 if c == 1 else 5, glass=0.66)
    # gables: steps of a parapet that hides the roof's edge
    for c, m in ((2, left), (3, right)):
        s.cluster = c
        for a, cols, up in ((0, 18, 12), (18, 15, 20), (33, 30, 28), (63, 15, 20), (78, 18, 12)):
            x = (a + cols / 2) * HALF - W / 2
            brick_wall(s, m @ T4((x, 0, H)), cols * HALF, up * COURSE, T, [], 1.9, inside="brick", wide=15, tall=30)
            s.concrete((x, 0, H + up * COURSE + 0.04), (cols * HALF + 0.04, T + 0.12, 0.08), m, pieces=2)
    # piers, cornice, plinth
    for c, m, length, holes in ((0, front, L, fr), (1, back, L, bk)):
        s.cluster = c
        for i in range(n + 1):
            x = min(max(line(i), -L / 2 + 0.26), L / 2 - 0.26)
            brick_box(s, "brick", (x, -T / 2 - 0.065, 3.25), (0.52, 0.13, 5.7), 5, m)
        for i in range(n): brick_box(s, "brick", (line(i + 0.5), -T / 2 - 0.09, H - 0.2625), (bay, 0.18, 0.375), 3, m)
    for c, m, length, holes in ((0, front, L, fr), (1, back, L, bk), (2, left, W + 0.24, lf), (3, right, W + 0.24, rt)):
        s.cluster = c
        doors = sorted(((a + q) * HALF - (length if c < 2 else end) / 2 for a, k, z, _ in holes if not z for q in (0, k)))
        edges = [-length / 2 - (0.12 if c < 2 else 0), *doors, length / 2 + (0.12 if c < 2 else 0)]
        for a, b in zip(edges[::2], edges[1::2]):
            parts = max(1, round((b - a) / 4))
            for i in range(parts):
                s.concrete((a + (i + 0.5) * (b - a) / parts, -T / 2 - 0.075, 0.2), ((b - a) / parts, 0.15, 0.4), m, pieces=3)
    s.cluster = 4; hall_steel(s, L, W, T, line, n)
    hall_roof(s, L, W, T, line, n)
    s.cluster = 8; tunnel_kiln(s, 2.6, -9.1, 9)
    s.inside = True
    s.cluster = 9; hall_floor(s, L, W, T)
    kiln_shop(s, L, W, T, line)
    s.inside = False
    hall_front(s, L, W, line, (gate[0] * HALF - L / 2, (gate[0] + gate[1]) * HALF - L / 2, gate[3] * COURSE))
    return s


def hall_front(s, L, W, line, gate):
    """Gate, sign, lamp, gutters and downpipes."""
    s.cluster = 0
    x0, x1, h = gate; y = -W / 2 - 0.035
    gate_leaf(s, place(x0 + 0.04, y, 0.1, -98), 1.78, h - 0.12, "paint_green")
    gate_leaf(s, place(x1 - 0.04, y, 0.1, 216), 1.78, h - 0.12, "paint_green")
    mid = (x0 + x1) / 2
    s.solid("metal", lambda k: [k.box("paint_red", (mid, y - 0.06, 5.2), (3.4, 0.03, 0.7)), *(k.box("rust", (mid + q, y, 5.2), (0.05, 0.1, 0.8)) for q in (-1.2, 1.2))], 3, 0.3)
    s.solid("metal", lambda k: [k.box("rust", (x1 + 0.45, y - 0.25, 4.62), (0.04, 0.5, 0.04)), k.lathe("machine_green", [(0, 4.38), (0.2, 4.4), (0.06, 4.58), (0, 4.6)], 8, (x1 + 0.45, y - 0.5, 0))], 1, 0.2)
    for q in (-1, 1):
        s.cluster = 0 if q < 0 else 1
        for i in range(5): s.solid("metal", lambda k: k.box("zinc", (line(i + 0.5), q * 6.62, 6.6), (line(1) - line(0) - 0.01, 0.12, 0.1)), 2, 0.25, 0.6)
        for i in (0, 2, 4) if q < 0 else (1, 3):
            x = line(i) + (0.62 if i == 0 else 0.36)
            s.solid("metal", lambda k: [k.log("zinc", (x, q * (W / 2 + 0.235), 0.45), (x, q * (W / 2 + 0.235), 6.1), 0.055, "zinc", 6, 0), k.log("zinc", (x, q * (W / 2 + 0.235), 6.1), (x, q * 6.6, 6.56), 0.055, "zinc", 6, 0)], 3, 0.2, 0.7, seeds=along((x, q * 6.3, 0.4), (x, q * 6.3, 6.6), 3))


def kiln_shop(s, L, W, T, line):
    """What stands about in the hall: rails, kiln cars, a fan, a cabinet, pallets, a ladder to the crane."""
    aisle, kiln, f, r = -1.7, 2.6, 0.08, 0.15
    inner = L / 2 - T - 0.02
    s.cluster = 9
    for y in (aisle, kiln):
        for q in (-1, 1): s.solid("metal", lambda k: k.box("steel_dark", (0, y + q * 0.45, f + 0.035), (2 * inner, 0.055, 0.07)), 6, 0.8, seeds=along((-inner, y, f), (inner, y, f), 6))
    s.cluster = 10
    for x, y, kind in ((-10.9, aisle, "brick_raw"), (1.6, aisle, "brick_raw"), (9.7, aisle, "brick_new"), (9.6, kiln, "brick_new"), (-3.0, kiln, "brick_raw")): raw_car(s, place(x, y, r), kind, 0.12)
    s.cluster = 11
    metal = lambda draw, n=1, fill=0.3: s.solid("metal", draw, n, fill, 0.8)
    m = place(-10.9, 4.85, f)  # fan that blew the air through the kiln
    metal(lambda k: [k.log("machine_green", m @ Vector((0, -0.24, 0.95)), m @ Vector((0, 0.24, 0.95)), 0.72, "machine_green", 12, 0), k.box("machine_green", (0.46, 0, 1.45), (0.5, 0.4, 1.0), m), k.log("rust", m @ Vector((0, 0.24, 0.95)), m @ Vector((0, 0.5, 0.95)), 0.3, "rust", 8, 0)], 3, 0.06)
    metal(lambda k: [k.box("steel_dark", (0, -0.2, 0.12), (1.5, 1.3, 0.24), m), k.log("machine_green", m @ Vector((0, -0.95, 0.62)), m @ Vector((0, -0.24, 0.62)), 0.24, "steel_dark", 10, 0)], 2, 0.5)
    m = place(-1.76, -W / 2 + T + 0.2, f)  # cabinet with a cable duct up the wall
    metal(lambda k: [k.box("paint_grey", (0, 0, 0.95), (1.1, 0.36, 1.9), m), *(k.box("paint_grey", (q * 0.27, 0.19, 0.98), (0.51, 0.02, 1.7), m) for q in (-1, 1)), k.box("steel_dark", (0.06, 0.21, 1.0), (0.03, 0.03, 0.2), m), k.box("steel_dark", (-0.3, 0.205, 1.6), (0.3, 0.012, 0.14), m)], 2, 0.25)
    metal(lambda k: k.box("zinc", (0.2, -0.1, 2.85), (0.2, 0.08, 1.9), m), 1, 0.3)
    for x, y in ((11.2, -4.6), (9.5, -4.75), (-12.0, -4.3)):  # pallets of fired bricks
        for q in (-1, 1): s.timber("wood_old", (x, y + q * 0.35, f + 0.05), (1.15, 0.1, 0.1), pieces=1)
        blocks(s, "brick", "brick_new", [((i - 0.5) * 0.53, (j - 0.5) * 0.51, 0.36 + z * 0.525) for i in range(2) for j in range(2) for z in range(2) if i + j + z < 2 or i + j == 0], (0.53, 0.51, 0.525), place(x, y, f), 0.75)
    metal(lambda k: ladder(k, "rust", (inner - 0.16, -4.55, f), (inner - 0.16, -4.55, 5.2), step=0.42, out=(-1, 0, 0), wall=0.16), 2, 0.4)


def hall_steel(s, L, W, T, line, n):
    """Columns with brackets, crane beams with rails, the crane."""
    s.inside = True
    rail, y = 4.95, 5.2
    xs = [-L / 2 + T + 0.2] + [line(i) for i in range(1, n)] + [L / 2 - T - 0.2]
    for x in xs:
        for q in (-1, 1):
            def column(k):
                ibeam(k, "rust", (x, q * 5.62, 0.08), (x, q * 5.62, 6.57), 0.3, 0.22, 0.03, (0, 1, 0))
                k.box("rust", (x, q * 5.26, rail - 0.62), (0.2, 0.42, 0.24)); bar(k, "rust", (x, q * 5.46, rail - 1.1), (x, q * 5.14, rail - 0.74), 0.16, 0.05, (0, 1, 1))
            s.solid("metal", column, 3, 0.4, seeds=along((x, q * 5.5, 0), (x, q * 5.5, 6.6), 3))
    for q in (-1, 1):
        for a, b in zip(xs, xs[1:]):
            def beam(k):
                ibeam(k, "rust", (a + 0.004, q * y, rail - 0.285), (b - 0.004, q * y, rail - 0.285), 0.43, 0.24, 0.03)
                k.box("steel_dark", ((a + b) / 2, q * y, rail - 0.035), (b - a - 0.01, 0.06, 0.07))
            s.solid("metal", beam, 2, 0.45, seeds=along((a, q * y, rail - 0.25), (b, q * y, rail - 0.25), 2))
    s.cluster = 5
    crane(s, 4.6, 2 * y, rail, -1.7, 2.35)
    s.inside = False


def hall_roof(s, L, W, T, line, n):
    """Trusses, purlins, slate in long sheets, a glazed lantern over the three middle bays."""
    chord = lambda y: 8.15 - 0.25 * abs(y)
    purlin = lambda y: chord(y) + 0.045
    top = lambda y: purlin(y) + 0.14
    inner = L / 2 - T
    s.cluster = 6; s.inside = True
    for i in range(1, n): truss(s, line(i), 6.1, 6.62, chord, (1.55, 3.7, 5.45))
    ends = [-inner] + [line(i) for i in range(1, n)] + [inner]
    for q in (-1, 1):
        for y in (1.55, 3.7, 5.95):
            for a, b in zip(ends, ends[1:]):
                s.solid("metal", lambda k: k.box("rust", ((a + b) / 2, q * y, purlin(y) + 0.07), (b - a - 0.006, 0.07, 0.14)), 2, 0.3, 0.8, seeds=along((a, q * y, 7), (b, q * y, 7), 2))
        for a, b in ((ends[0], ends[1]), (ends[-2], ends[-1])): s.solid("metal", lambda k: k.box("rust", ((a + b) / 2, q * 0.12, purlin(0) + 0.06), (b - a - 0.006, 0.07, 0.12)), 2, 0.3, 0.8, seeds=along((a, 0, 7), (b, 0, 7), 2))
    s.inside = False
    s.cluster = 7
    rust = {(-1, 3), (1, 8), (1, 9), (-1, 12)}
    gone = {(1, 4), (-1, 7)}
    per = 3; w = 2 * inner / (n * per)
    for q in (-1, 1):
        for i in range(n * per):
            x = -inner + (i + 0.5) * w
            if (q, i) in gone: continue
            metal = (q, i) in rust
            pitched_sheet(s, x, 1.42, 6.72, q, top, w + 0.05, "rust" if metal else "slate", 3 if metal else 4, 0.007 * (i % 2), s.rng.choice((0, 0, 0.04)), material="metal" if metal else "slate")
            if i // per in (0, n - 1): pitched_sheet(s, x, 0.02, 1.6, q, top, w + 0.05, "slate", 2, 0.018 + 0.007 * (i % 2), waves=4)
    for a, b in ((-inner, line(1)), (line(n - 1), inner)):
        for q in (-1, 1): s.solid("metal", lambda k: k.box("rust", ((a + b) / 2, q * 0.15, top(0) + 0.055), (b - a, 0.298, 0.012)), 2, 0.4, 0.7, seeds=along((a, 0, 8), (b, 0, 8), 2))
    # lantern
    z0, z1, y = top(1.5) - 0.02, 8.86, 1.5
    rise = lambda d: 9.24 - 0.25 * abs(d)
    for i in range(1, n):
        x = line(i)
        for q in (-1, 1): s.solid("metal", lambda k: [k.box("rust", (x, q * y, (chord(y) + z1) / 2 + 0.02), (0.1, 0.1, z1 - chord(y) - 0.04)), bar(k, "rust", (x, 0, rise(0) - 0.05), (x, q * 1.62, rise(1.62) - 0.05), 0.07, 0.1)], 2, 0.4)
    for q in (-1, 1):
        for i in range(1, n - 1):
            a, b = line(i), line(i + 1); mid = (a + b) / 2
            m = place(mid, q * y, (z0 + z1) / 2, 0 if q < 0 else 180)
            steel_window(s, m, b - a - 0.102, z1 - z0, 5, 1, glass=0.62, pieces=2)
            for d in (0.1, 1.55): s.solid("metal", lambda k: k.box("rust", (mid, q * d, rise(d) + 0.05), (b - a - 0.006, 0.06, 0.1)), 1, 0.3, 0.8)
            for j in range(per): pitched_sheet(s, a + (j + 0.5) * w, 0.02, 1.9, q, lambda d: rise(d) + 0.10, w + 0.05, "slate" if (q * i + j) % 5 else "rust", 2, 0.007 * (j % 2), waves=4, material="slate" if (q * i + j) % 5 else "metal")
    for x, e in ((line(1) - 0.06, -1), (line(n - 1) + 0.06, 1)):  # its blind ends
        s.solid("metal", lambda k: gable_plate(k, "rust", x, y + 0.06, z0 - 0.05, rise(y) + 0.04, rise(0) + 0.08), 3, 0.3)
    s.solid("metal", lambda k: [k.box("rust", (0, q * 0.13, rise(0) + 0.165), (line(n - 1) - line(1) + 0.2, 0.28, 0.012)) for q in (-1, 1)], 4, 0.4, 0.7, seeds=along((line(1), 0, 9.3), (line(n - 1), 0, 9.3), 4))


def tunnel_kiln(s, y, x0, rings):
    """Barrel vault of firebrick on low walls, bound with steel posts and rods; gas main and burners on top."""
    R, T, spring, step = 1.75, 3 * HALF, 1.205, 27 * COURSE
    turned = T4((x0, y, spring)) @ rot(90, "Y")  # the wall's own Z runs along the hall
    for i in range(rings):
        sooty = i in (0, rings - 1)
        for j in range(2):
            round_wall(s, lambda z: R, i * step, 27, 90 + j * 90, 4, 22.5, T, 1.0, outside="brick_dark" if sooty else "brick", inside="brick_dark", shade=0.8, m=turned)
    length = rings * step
    cols = round(length / HALF)
    for q in (-1, 1):
        m = place(x0 + length / 2, y + q * (R - T / 2), 0.08, 0 if q < 0 else 180)
        brick_wall(s, m, cols * HALF, 15 * COURSE, T, [], 1.3, inside="brick_dark", wide=16, tall=15)
    s.inside = True  # the vault itself is dark inside only because it casts shadows
    metal = lambda draw, n=1, seeds=None: s.solid("metal", draw, n, 0.4, 0.8, seeds=seeds)
    top = spring + R
    for i in (1, 3, 6, 8):  # posts in pairs, tied over the crown
        x = x0 + i * step
        for q in (-1, 1): metal(lambda k: k.box("rust", (x, y + q * (R + 0.06), (top + 0.24) / 2), (0.14, 0.11, top + 0.08)), 2)
        metal(lambda k: k.box("rust", (x, y, top + 0.1), (0.05, 2 * R + 0.02, 0.05)), 2)
    a, b = x0 + 0.9 * step, x0 + 8.1 * step
    metal(lambda k: k.log("crane_yellow", (a, y - 0.62, top + 0.20), (b, y - 0.62, top + 0.20), 0.075, "crane_yellow", 8, 0), 5, along((a, y, top), (b, y, top), 5))
    metal(lambda k: [k.log("crane_yellow", (x0 + (i + 0.5) * step, y - 0.62, top - 0.2), (x0 + (i + 0.5) * step, y - 0.62, top + 0.14), 0.035, "rust", 6, 0) for i in range(1, 8)], 7, [Vector((x0 + (i + 0.5) * step, y - 0.62, top)) for i in range(1, 8)])
    x = 0.0  # smoke flue from the crown out through the back wall
    metal(lambda k: [k.box("rust", (x, y + 0.75, top + 0.18), (0.8, 0.8, 0.9)), k.box("rust", (x, y + 2.18, top + 0.33), (0.7, 2.10, 0.6))], 3)


def hall_floor(s, L, W, T):
    """Concrete slabs level with the threshold."""
    nx, ny = 5, 4; dx, dy = (L - 2 * T) / nx, (W - 2 * T) / ny
    for i in range(nx):
        for j in range(ny):
            s.concrete((-L / 2 + T + (i + 0.5) * dx, -W / 2 + T + (j + 0.5) * dy, 0.02), (dx - 0.001, dy - 0.001, 0.12), pieces=4)


# ---------------------------------------------------------------- press shop

def press_shop(name="press_shop", seed=721):
    """The shop that formed the bricks: precast columns, beams and ribbed slabs, wall panels, ribbon windows. The back
    right corner has come down already."""
    s = Structure(name, seed)
    L, T = 20.0, 0.18  # over the end walls; thickness of a wall panel
    lines = [-9.54, -4.77, 0.0, 4.77, 9.54]
    inner = 5.33  # half the depth between the panels
    shop_frame(s, lines, inner)
    shop_walls(s, L, T, lines, inner)
    shop_ends(s, L, inner)
    shop_ruin(s, inner)
    shop_front(s, L, T, inner)
    s.inside = True
    s.cluster = 9
    for i in range(6):
        for j in range(4): s.concrete((-9.74 + (i + 0.5) * 3.2467, -inner + (j + 0.5) * 2.665, 0.02), (3.2457, 2.664, 0.12), pieces=4)
    shop_machines(s, inner)
    return s


def shop_frame(s, lines, inner):
    """Columns, gabled beams across the hall, ribbed roof slabs along it."""
    bend = Matrix.Rotation(0.0563, 4, "X")
    fallen = lambda p: p.y < 1.45
    for i, x in enumerate(lines):
        s.cluster = 4
        for q in (-1, 1):
            m = place(x, q * 5.13)
            corner = (lambda p: p.z < 1.7) if i == 4 and q > 0 else None
            precast(s, "concrete", [((0, 0, 2.6), (0.4, 0.4, 5.1)), ((0, -q * 0.29, 4.98), (0.34, 0.18, 0.34))], m, 7, [((a * 0.14, b * 0.14, 0), (a * 0.14, b * 0.14, 5.1)) for a in (-1, 1) for b in (-1, 1)], keep=corner)
        roof_beam(s, x, keep=fallen if i == 4 else None)
    for i, (a, b) in enumerate(zip(lines, lines[1:])):
        s.cluster = 5 + i // 2
        a, b = max(a, -9.74) - (0.2 if i == 0 else 0), b + (0.2 if i == 3 else 0)
        for j in range(8):
            y = (j - 3.5) * inner / 4
            m = T4(((a + b) / 2, y, 5.952 - 0.0563 * abs(y))) @ (bend.inverted() if y > 0 else bend)
            if i == 3 and j in (5, 6): continue  # lies in the hall
            roof_slab(s, m, b - a - 0.012, keep=(lambda p: p.x < 0.1) if i == 3 and j == 7 else None)


def roof_beam(s, x, m=None, keep=None, inner=5.33):
    """Gabled beam with a foot, five metres above the floor."""
    m = (m or Matrix.Identity(4)) @ T4((x, 0, 0))
    def draw(k):
        k.box("concrete", (0, 0, 5.23), (0.38, 2 * inner, 0.16), m)
        gable_plate(k, "concrete", 0, inner - 0.003, 5.31, 5.645, 5.945, 0.22, m)
    cast(s, draw, [(0, -inner + (i + 0.5) * inner / 5 + s.rng.uniform(-0.2, 0.2), 5.3 + s.rng.uniform(0, 0.4)) for i in range(10)], [((q * 0.13, -inner, 5.2), (q * 0.13, inner, 5.2)) for q in (-1, 1)] + [((0, -inner, 5.6), (0, inner, 5.6))], m=m, keep=keep)


def roof_slab(s, m, length, keep=None, pieces=5, wide=1.326):
    """Ribbed slab with its layer of bitumen; m: middle of its underside, X along the span."""
    ribs = [((0, q * (wide / 2 - 0.06), 0.095), (length - 0.01, 0.1, 0.19)) for q in (-1, 1)]
    cross = [((x * length / 2, 0, 0.12), (0.08, wide - 0.22, 0.14)) for x in (-0.94, -0.33, 0.33, 0.94)]
    boxes = [((0, 0, 0.22), (length, wide, 0.06)), *ribs, *cross, ((0, 0, 0.2585), (length + 0.01, wide + 0.006, 0.017), "bitumen")]
    precast(s, "concrete", boxes, m, pieces, [((-length / 2, q * (wide / 2 - 0.06), z), (length / 2, q * (wide / 2 - 0.06), z)) for q in (-1, 1) for z in (0.04, 0.21)], keep=keep)


def shop_walls(s, L, T, lines, inner):
    """Wall panels in three belts with ribbons of steel windows between them, along both long sides."""
    edges = [-L / 2, *lines[1:-1], L / 2]
    y = inner + T / 2
    for q in (-1, 1):
        for i, (a, b) in enumerate(zip(edges, edges[1:])):
            s.cluster = (0 if q < 0 else 2) + i // 2
            x, w = (a + b) / 2, b - a - 0.035
            ruin, gate = q > 0 and i == 3, q < 0 and i == 1
            bars = lambda z: [((-w / 2, 0, z + d), (w / 2, 0, z + d)) for d in (-0.4, 0, 0.4)]
            m = place(x, q * y, 0, 0 if q < 0 else 180)
            def panel(z0, z1, keep=None, n=7, ribs=0):
                fluted = [(((j + 0.5) * w / ribs - w / 2, -T / 2 - 0.02, (z0 + z1) / 2), (0.16, 0.04, z1 - z0 - 0.24)) for j in range(ribs)]
                precast(s, "panel", [((0, 0, (z0 + z1) / 2), (w, T, z1 - z0 - 0.006)), *fluted], m, n, bars((z0 + z1) / 2), keep=keep)
            if gate:
                for e in (-1, 1): precast(s, "panel", [((e * (w / 2 - 0.34), 0, 2.03), (0.68, T, 3.94))], m, 5, [((e * (w / 2 - 0.34 + d), 0, 0), (e * (w / 2 - 0.34 + d), 0, 4)) for d in (-0.2, 0.2)])
                panel(4.0, 5.1)
            else:
                s.concrete((0, -0.02, 0.17), (w + 0.03, T + 0.04, 0.34), m, pieces=4)
                panel(0.34, 1.4)
                panel(3.2, 4.3, (lambda p: p.x > 0.1 + p.z * 0.3 - 1.0) if ruin else None)
                if not ruin:
                    for j, (z0, z1, rows) in enumerate(((1.4, 3.2, 2), (4.3, 5.1, 1))): steel_window(s, m @ T4((0, -0.02, (z0 + z1) / 2)), w - 0.01, z1 - z0 - 0.01, 7, rows, 0.68, pieces=3, opened=[(5, 0)] if j == 0 else [])
            panel(5.1, 6.3, (lambda p: p.x > 0.9) if ruin else None, 6, ribs=10)
            s.solid("metal", lambda k: k.box("zinc", (0.0 if not ruin else 1.75, 0, 6.31), (w if not ruin else w - 3.5, T + 0.08, 0.02), m), 1 if ruin else 3, 0.8, 0.7)


def shop_ends(s, L, inner):
    """End walls of white brick; the right one is broken down towards the fallen corner."""
    T = 2 * HALF; cols, rows = 82, 87
    left, right = place(-L / 2 + T / 2, 0, 0, -90), place(L / 2 - T / 2, 0, 0, 90)
    lf = [(10, 18, 19, 28), (34, 8, 0, 29), (54, 18, 19, 28)]
    rt = [(17, 20, 0, 41), (50, 32, 66, 21), (56, 26, 52, 14), (64, 18, 38, 14), (70, 12, 23, 15)]
    for c, m, holes in ((7, left, lf), (8, right, rt)):
        s.cluster = c
        brick_wall(s, m, cols * HALF, rows * COURSE, T, holes, 1.75, outside="brick_white", inside="plaster_white", wide=16, tall=22)
        for a, k, z, rise in holes[:3] if c == 7 else holes[:1]:
            x, w = (a + k / 2 - cols / 2) * HALF, k * HALF
            s.concrete((x, -T / 2 - 0.02, (z + rise) * COURSE + 0.11), (w + 0.5, 0.06, 0.22), m, pieces=2, joint=0.9)
            if z:
                s.concrete((x, -T / 2 - 0.04, z * COURSE - 0.035), (w + 0.16, 0.12, 0.07), m, pieces=1, joint=0.8)
                steel_window(s, m @ T4((x, -0.02, (z + rise / 2) * COURSE)), w - 0.01, rise * COURSE - 0.01, 4, 3)
        far = 50 if c == 8 else cols
        n = round(far / 16)
        for i in range(n): s.concrete(((i + 0.5) * far * HALF / n - cols * HALF / 2, 0, rows * COURSE + 0.035), (far * HALF / n - 0.004, T + 0.1, 0.07), m, pieces=2)


def shop_ruin(s, inner):
    """What came down in the corner: half a beam, two slabs, lumps of panel and brick, bare bars."""
    s.cluster = 3
    x = 9.5
    tilt = math.atan2(1.5, 3.4)
    lean = T4((x, 5.02, 1.72)) @ rot(-3, "Z") @ Matrix.Rotation(tilt, 4, "X") @ T4((-9.54, -5.2, -5.15))
    roof_beam(s, 9.54, lean, lambda p: p.y > 1.5)
    # one slab still hangs by its bars from the beam it lay on, the other leans on the wall panel
    hinge = T4((6.45, 2.0, 5.79)) @ rot(4, "X") @ rot(67, "Y")
    roof_slab(s, hinge @ T4((2.475, 0, 0)), 4.95, lambda p: -2.4 < p.x < 0.5, 8)
    m = T4((4.88 + 2.475, 2.0, 5.952 - 0.0563 * 2.0)) @ Matrix.Rotation(-0.0563, 4, "X")
    roof_slab(s, m, 4.95, lambda p: p.x < -0.95, 8)
    rebars(s, [[(5.6, 2.0 + q, 5.86), (6.3, 2.0 + q * 0.97, 5.87), (6.5, 2.0 + q * 0.95, 5.6), (6.72, 2.0 + q * 0.95, 4.9)] for q in (-0.6, 0.6)])
    a, b = Vector((5.9, 1.15, 0.09)), Vector((7.3, 5.27, 1.42))
    at, _ = aim(a, b)
    roof_slab(s, T4(a) @ at.to_3x3().to_4x4() @ T4((2.4, 0, 0.0)), 4.95, lambda p: p.x < 2.3, 7)
    droop = lambda x, y, z, l: [(x, y, z), (x + l * 0.6, y, z - 0.03), (x + l, y + 0.04, z - 0.3 * l)]
    rebars(s, [droop(6.9, 4.66 + q * 0.6, 5.72, l) for q, l in ((-1, 0.9), (1, 0.7))] + [droop(6.0, inner + 0.022, z, l) for z, l in ((5.35, 0.9), (5.75, 0.6), (6.1, 1.0))] + [droop(6.75, inner + 0.022, z, l) for z, l in ((3.4, 0.9), (4.1, 0.7))])
    rebars(s, [[(9.54 + a * 0.13, 5.13 + b * 0.13, 1.4), (9.54 + a * 0.15, 5.13 + b * 0.14, 2.0 + 0.2 * a), (9.6 + a * 0.3, 5.2 + b * 0.25, 2.35)] for a, b in ((-1, -1), (1, 1), (-1, 1))])
    rubble(s, 7.2, 9.0, 0.6, 4.4, 0.08, 16); rubble(s, 8.0, 9.3, 1.5, 4.8, 0.08, 9, (0.2, 0.42), "brick_white")
    rubble(s, 7.0, 9.6, 5.9, 6.7, 0.0, 8, (0.2, 0.45), "panel"); rubble(s, 10.2, 11.0, 2.2, 5.4, 0.0, 10, (0.2, 0.45), "brick_white")


def shop_front(s, L, T, inner):
    """Sliding gate on its rail, lamp, sign, downpipes, vents on the roof, ladder, steps."""
    s.cluster = 0
    y = -inner - T
    metal = lambda draw, n=1, fill=0.3, seeds=None: s.solid("metal", draw, n, fill, 0.8, seeds=seeds)
    metal(lambda k: [k.box("rust", (-1.9, y - 0.1, 4.14), (5.6, 0.05, 0.1)), *(k.box("rust", (x, y - 0.05, 4.18), (0.08, 0.1, 0.16)) for x in (-4.5, -2.6, -0.4, 0.8))], 3, 0.6, along((-4.7, y, 4.1), (0.9, y, 4.1), 3))
    for x in (-3.36, 0.16):
        gate_leaf(s, place(x + 0.98, y - 0.13, 0.03, 180), 1.96, 4.0, "paint_blue")
        metal(lambda k: [k.log("iron", (x + q * 0.7, y - 0.16, 4.2), (x + q * 0.7, y - 0.05, 4.2), 0.08, "iron", 8, 0) for q in (-1, 1)] + [k.box("rust", (x + q * 0.7, y - 0.17, 4.08), (0.06, 0.02, 0.3)) for q in (-1, 1)], 2, 0.5)
    metal(lambda k: [k.box("paint_yellow", (-2.4, y - 0.05, 4.75), (3.0, 0.03, 0.56)), k.box("rust", (-2.4, y - 0.02, 4.75), (2.6, 0.04, 0.06))], 2)
    metal(lambda k: [k.box("rust", (-4.62, y - 0.3, 4.92), (0.04, 0.6, 0.04)), k.lathe("machine_green", [(0, 4.68), (0.2, 4.7), (0.06, 4.88), (0, 4.9)], 8, (-4.62, y - 0.58, 0))], 1, 0.2)
    for x, q in ((4.77, -1), (-4.77, 1), (9.7, -1)):
        yy = q * (inner + T + 0.075)
        metal(lambda k: [k.log("zinc", (x, yy, 0.3), (x, yy, 6.0), 0.06, "zinc", 6, 0), k.box("zinc", (x, yy, 6.12), (0.26, 0.15, 0.24))], 3, 0.2, along((x, yy, 0.3), (x, yy, 6.2), 3))
    s.cluster = 5
    for x in (-7.2, 2.4): metal(lambda k: [k.log("zinc", (x, 0.66, 6.18), (x, 0.66, 6.66), 0.24, "zinc", 10, 0), k.lathe("zinc", [(0, 6.78), (0.42, 6.78), (0.05, 7.0), (0, 7.0)], 10, (x, 0.66, 0)), *(k.box("rust", (x + a, 0.66, 6.7), (0.03, 0.03, 0.18)) for a in (-0.2, 0.2))], 1, 0.1)
    s.cluster = 7
    metal(lambda k: ladder(k, "rust", (-L / 2 - 0.18, -4.4, 0.9), (-L / 2 - 0.18, -4.4, 7.0), step=0.36, out=(-1, 0, 0), wall=0.18), 4, 0.4)
    s.concrete((-L / 2 - 0.62, 0.39, 0.0), (1.2, 1.7, 0.18), pieces=3)


def shop_machines(s, inner):
    """Press, conveyor, racks, booth, a car on rails, duct, lamps, cables."""
    f = 0.08
    metal = lambda draw, n=1, fill=0.3, seeds=None: s.solid("metal", draw, n, fill, 0.8, seeds=seeds)
    s.cluster = 10
    clay_press(s, place(-3.3, 2.3, f, 180))
    conveyor(s, (4.5, 2.3, 0.55), (-2.75, 2.3, 2.95), (0.05, 0.42, 0.72), load=[(s.rng.uniform(-0.9, 0.9), s.rng.uniform(-0.12, 0.12), s.rng.uniform(0.16, 0.26)) for _ in range(9)])
    metal(lambda k: funnel(k, "rust", Vector((4.75, 2.3, 0)), 0.5, 1.3, 0.75, 1.3), 2, 1.0)
    metal(lambda k: [k.box("rust", (4.75 + a * 0.55, 2.3 + b * 0.55, 0.62), (0.06, 0.06, 1.08)) for a in (-1, 1) for b in (-1, 1)], 4, 0.6)
    s.cluster = 11
    for i, x in enumerate((2.0, 4.6, 7.2)): drying_rack(s, place(x, -4.25, f), gone=(0.1, 0.3, 0.55)[i])
    y = -1.5
    for q in (-1, 1): metal(lambda k: k.box("steel_dark", (0, y + q * 0.45, f + 0.035), (19.4, 0.055, 0.07)), 5, 0.8, along((-9.7, y, f), (9.7, y, f), 5))
    raw_car(s, place(3.6, y, f + 0.07)); raw_car(s, place(-0.2, y, f + 0.07), gone=0.6)
    s.cluster = 12
    m = place(-7.95, -3.75, f)
    s.concrete((0, 0, 0.17), (3.0, 2.5, 0.35), m, pieces=7)
    s.concrete((1.75, 0.75, 0.09), (0.48, 1.0, 0.17), m, pieces=2)
    m = m @ T4((0, 0, 0.345)); booth = m @ rot(90, "Z")
    cabin(s, booth, 2.36, 2.86, 2.2)
    metal(lambda k: [k.box("paint_grey", (0, 0.86, 0.42), (1.9, 0.5, 0.82), booth), k.box("paint_grey", (0, 1.0, 0.98), (1.9, 0.2, 0.3), booth @ T4((0, 0, 0))), *(k.box("steel_dark", (-0.75 + i * 0.3, 0.892, 1.0), (0.18, 0.016, 0.16), booth) for i in range(6)), *(k.box(c, (-0.8 + i * 0.13, 0.72, 0.84), (0.05, 0.05, 0.03), booth) for i, c in enumerate(["fuel_red", "signal_green", "steel_dark", "fuel_red", "steel_dark", "signal_green", "steel_dark", "steel_dark", "fuel_red", "steel_dark", "signal_green", "steel_dark"]))], 3, 0.25)
    stool(s, booth @ place(0.1, 0.15, 0, 170), back=True)
    metal(lambda k: [k.box("paint_grey", (-0.9, -1.05, 0.85), (0.6, 0.32, 1.7), booth), k.box("steel_dark", (-0.7, -0.87, 0.95), (0.03, 0.04, 0.16), booth)], 2, 0.2)
    s.cluster = 13
    for a, b in ((-9.6, -4.9), (-4.9, 0.1), (0.1, 4.9)):  # air duct under the beams
        metal(lambda k: k.log("zinc", (a, -2.9, 4.78), (b - 0.01, -2.9, 4.78), 0.27, "zinc", 10, 0), 3, 0.06, along((a, 0, 4.78), (b, 0, 4.78), 3))
        metal(lambda k: [k.box("zinc", (b - 1.6, -2.9, 4.42), (0.5, 0.4, 0.24)), k.box("steel_dark", (b - 1.6, -2.9, 4.3), (0.42, 0.32, 0.02))], 1, 0.1)
    for x in (-4.77, 0.0, 4.77): metal(lambda k: [k.box("rust", (x, -2.9 + q * 0.29, 5.0), (0.05, 0.025, 0.42)) for q in (-1, 1)] + [k.box("rust", (x, -2.9, 4.495), (0.05, 0.6, 0.02))], 1, 0.8)
    metal(lambda k: k.box("zinc", (-4.8, -4.86, 3.76), (9.4, 0.2, 0.05)), 5, 0.4, along((-9.5, -4.86, 3.8), (-0.1, -4.86, 3.8), 5))
    metal(lambda k: [k.box("rust", (x, -4.86, 3.71), (0.05, 0.3, 0.05)) for x in (-9.5, -4.77, -0.02)], 3, 0.8, [Vector((x, -4.86, 3.7)) for x in (-9.5, -4.77, -0.02)])
    metal(lambda k: [k.box("paint_grey", (-5.35, -5.16, 1.25), (0.72, 0.3, 1.7)), k.box("steel_dark", (-5.12, -4.995, 1.3), (0.03, 0.03, 0.18)), k.box("zinc", (-5.35, -5.14, 2.93), (0.14, 0.06, 1.66))], 2, 0.3)
    for x, yy in ((-4.77, 2.3), (0.0, 2.3), (-4.77, -1.3), (0.0, -1.3)):
        metal(lambda k: [k.box("steel_dark", (x, yy, 5.135), (0.12, 0.12, 0.03)), k.box("wire", (x, yy, 4.69), (0.014, 0.014, 0.86)), k.lathe("machine_green", [(0, 4.05), (0.24, 4.07), (0.07, 4.24), (0, 4.26)], 10, (x, yy, 0))], 1, 0.1)


# ---------------------------------------------------------------- office

LEVEL = [0.15, 3.35, 6.55, 9.75]  # top of the floors and of the roof
CLEAR = 2.98  # height of a room
BAYS = [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]
FACE, WALL = 3.95, 0.25  # outer face of the long walls, thickness of a panel
FORE, REAR = -0.95, 0.65  # middle of the walls along the corridor


def office(name="office", seed=731):
    """Administration: three storeys of panels, a corridor along the middle, stairs in the middle bay behind, rooms on
    both sides, an ornament over the way in."""
    s = Structure(name, seed)
    office_front(s); office_back(s); office_ends(s); office_floors(s); office_roof(s)
    for f in range(3): office_partitions(s, f)
    s.inside = True
    office_stairs(s); office_rooms(s)
    return s


def office_panel(s, m, f, w, holes, xs, zs, colour="panel", back="wall_white"):
    """Outer panel of one storey, w wide; xs, zs: lines of its openings, zs over the floor."""
    lo = -0.04 if f == 0 else LEVEL[f] - 0.22
    hi = LEVEL[f] + CLEAR
    ys = [lo] + ([0.45] if f == 0 and all(j > 0 for _, j in holes) else []) + [LEVEL[f] + z for z in zs] + [hi]
    skin = (lambda i, j: "concrete" if j == 0 and len(ys) > len(zs) + 2 else (colour if len(zs) == 2 and j == len(ys) - 3 else "panel"))
    shift = len(ys) - len(zs) - 2
    grid_wall(s, "concrete", m, [-w / 2, *xs, w / 2], ys, WALL, [(i, j + shift) for i, j in holes], skin, back, 1.0, 0.014, 0.4, edge="panel", bars=[(0.06, z) for z in (lo + 0.3, lo + 0.6, lo + 1.6, hi - 0.15)])


def office_window(s, m, f, w=1.8, z0=0.85, z1=2.4, glass=0.75, sill=True, cols=3):
    """Painted wooden sash with a tin sill outside, a board inside."""
    mid = m @ T4((0, -0.03, LEVEL[f] + (z0 + z1) / 2))
    steel_window(s, mid, w - 0.012, z1 - z0 - 0.012, cols, 1, glass, "paint_white", 3, 0.07, material="wood")
    if sill: s.solid("metal", lambda k: [k.box("zinc", (0, -WALL / 2 - 0.02, LEVEL[f] + z0 - 0.012), (w + 0.1, 0.12, 0.02), m)], 1, 1.0, 0.7)


def office_front(s):
    front = lambda x: place(x, -FACE + WALL / 2)
    for f in range(3):
        for i in (0, 1, 3, 4):
            s.cluster = f * 2 + i // 3
            m = front((BAYS[i] + BAYS[i + 1]) / 2)
            office_panel(s, m, f, 3.0, [(1, 1)], [-0.9, 0.9], [0.85, 2.4], "panel_ochre")
            if f or i < 4: office_window(s, m, f, glass=(0.6, 0.72, 0.8)[f], cols=3 if i == 0 else 2)
            else: boarded(s, m, LEVEL[0] + 0.85, LEVEL[0] + 2.4)
    s.cluster = 0
    office_panel(s, front(0), 0, 3.0, [(1, 0)], [-0.85, 0.85], [2.3])
    for f in (1, 2):  # narrow panes on both sides of the ornament
        s.cluster = f * 2
        office_panel(s, front(0), f, 3.0, [(1, 1), (3, 1)], [-1.38, -1.08, 1.08, 1.38], [0.45, 2.5])
        for q in (-1, 1): s.glass((q * 1.23, 0, LEVEL[f] + 1.475), (0.294, 0.012, 2.044), front(0), pieces=4, joint=0.6)
    ornament(s, place(0, -FACE), LEVEL[1] - 0.1, LEVEL[2] - 0.24, LEVEL[3] - 0.3)
    entrance(s)


def boarded(s, m, z0, z1, w=1.8):
    """Boards nailed over an opening from outside."""
    n = 6; pitch = (z1 - z0) / n
    for i in range(n):
        if i != n - 2: s.timber("fence", (s.rng.uniform(-0.05, 0.05), -WALL / 2 - 0.014, 0), (w + 0.26, 0.026, pitch - 0.03), m @ T4((0, 0, z0 + (i + 0.5) * pitch)) @ rot(s.rng.uniform(-1.6, 1.6), "Y"), pieces=2, joint=0.8)


def ornament(s, m, z0, z1, z2):
    """Relief of coloured slabs: courses of brick, fire over them, a sun that is half a wheel. z1: joint of the panels."""
    red, gold, blue, white = "mosaic_red", "mosaic_gold", "mosaic_blue", "mosaic_white"
    w = 0.96
    box = lambda c, a, b, x, y: (c, [(a + 0.008, x + 0.008), (b - 0.008, x + 0.008), (b - 0.008, y - 0.008), (a + 0.008, y - 0.008)])
    rows = []
    for r in range(3):  # bricks
        z = z0 + 0.12 + r * 0.24
        edges = [-w, -0.32, 0.32, w] if r % 2 == 0 else [-w, -0.64, 0.0, 0.64, w]
        rows += [box((red, white, gold)[(r + i) % 3], a, b, z, z + 0.24) for i, (a, b) in enumerate(zip(edges, edges[1:]))]
    s.cluster = 2; relief(s, m, rows)
    base, flames = z0 + 0.9, []
    for r, c in enumerate((blue, red, gold, white)):  # zigzags, each lower at the edges
        z, h, tip = base + r * 0.46, 0.38, 0.42
        for i in range(4):
            a, b = -w + i * w / 2, -w + (i + 1) * w / 2
            up = (0, tip) if i % 2 == 0 else (tip, 0)
            flames.append((c, [(a + 0.006, z + up[0] * 0.6), (b - 0.006, z + up[1] * 0.6), (b - 0.006, z + up[1] * 0.6 + h), (a + 0.006, z + up[0] * 0.6 + h)]))
    relief(s, m, flames)
    s.cluster = 4
    cx, cz, sun = 0.0, z1 + 1.55, []
    ring = lambda r, t: (cx + r * math.cos(math.radians(t)), cz + r * math.sin(math.radians(t)))
    sun.append((gold, [ring(0.30, 22.5 + 45 * i) for i in range(8)]))
    for i in range(8):
        a, b = 22.5 + 45 * i, 67.5 + 45 * i
        sun.append(((red, white)[i % 2], [ring(0.33, a), ring(0.60, a + 1.5), ring(0.60, b - 1.5), ring(0.33, b)]))
        sun.append(((gold, blue)[i % 2], [ring(0.63, a + 3), ring(0.95, (a + b) / 2), ring(0.63, b - 3)]))
    relief(s, m, sun)
    relief(s, m, [box((blue, white, red)[i % 3], -w + i * w / 2, -w + (i + 1) * w / 2, z1 + 0.10, z1 + 0.34) for i in range(4)] + [box((red, gold, blue)[i % 3], -w + i * w / 2, -w + (i + 1) * w / 2, z2 - 0.34, z2 - 0.1) for i in range(4)])


def entrance(s):
    """Platform, canopy on two posts, double door, blind sign boards, a lamp."""
    s.cluster = 0; f = LEVEL[0]
    s.concrete((0, -FACE - 0.81, f / 2 - 0.03), (3.4, 1.6, f + 0.06), pieces=7)
    s.concrete((0, -FACE + WALL / 2 - 0.002, f / 2 - 0.03), (1.69, WALL - 0.006, f + 0.06), pieces=2)
    precast(s, "panel", [((0, -FACE - 0.85, 2.88), (3.5, 1.7, 0.16)), ((0, -FACE - 0.85, 2.968), (3.4, 1.6, 0.012), "bitumen")], None, 8, [((x, -FACE - 1.6, 2.84), (x, -FACE, 2.84)) for x in (-1.2, -0.4, 0.4, 1.2)])
    for q in (-1, 1): s.solid("metal", lambda k: [k.log("paint_blue", (q * 1.5, -FACE - 1.45, f), (q * 1.5, -FACE - 1.45, 2.80), 0.055, "paint_blue", 8, 0), k.box("rust", (q * 1.5, -FACE - 1.45, f + 0.01), (0.22, 0.22, 0.018))], 2, 0.4)
    y = -FACE + 0.13
    s.solid("wood", lambda k: [k.box("paint_brown", (q * 0.82, y, f + 1.14), (0.055, 0.1, 2.28)) for q in (-1, 1)] + [k.box("paint_brown", (0, y, 2.40), (1.58, 0.1, 0.07))], 3, 1.0, 0.9, seeds=[Vector((x, y, h)) for x, h in ((-0.82, 1.4), (0.82, 1.4), (0, 2.9))])
    door_leaf(s, place(-0.785, y, f + 0.01), 0.775, 2.18, 4, "paint_brown", True)
    door_leaf(s, place(0.785, y, f + 0.01, 180), 0.775, 2.18, -98, "paint_brown", True)
    for x, w, h, c in ((-1.17, 0.42, 0.56, "paint_blue"), (1.17, 0.42, 0.3, "paint_red")): s.solid("metal", lambda k: k.box(c, (x, -FACE - 0.012, 1.85), (w, 0.02, h)), 1, 1.0, 0.7)


def office_back(s):
    back = lambda x: place(x, FACE - WALL / 2, 0, 180)
    for f in range(3):
        for i in (0, 1, 3, 4):
            s.cluster = f * 2 + i // 3
            m = back((BAYS[i] + BAYS[i + 1]) / 2)
            tiled = f == 0 and i < 2
            office_panel(s, m, f, 3.0, [(1, 1)], [-0.9, 0.9], [0.85, 2.4], "panel_ochre", "tile_white" if tiled else "wall_white")
            office_window(s, m, f, glass=0.7, cols=2, sill=f == 0)
        s.cluster = f * 2 + 1  # the stairs are lit from half a storey higher
        office_panel(s, back(0), f, 3.0, [(1, 1)], [-0.9, 0.9], [2.0, 2.78], "panel", "wall_white")
        office_window(s, back(0), f, z0=2.0, z1=2.78, glass=0.6, cols=2)


def office_ends(s):
    """End walls: blind panels, a window for the corridor, a door on the left; ladder and downpipes."""
    for q in (-1, 1):
        end = lambda y: place(q * (7.5 - WALL / 2), y, 0, 90 * q)
        for f in range(3):
            s.cluster = f * 2 + (q > 0)
            for y0, y1 in ((-FACE + WALL, -1.25), (-1.25, 0.95), (0.95, FACE - WALL)):
                m, w = end((y0 + y1) / 2), y1 - y0
                if y0 != -1.25: office_panel(s, m, f, w, [], [], [])
                elif f == 0 and q < 0: office_panel(s, m, f, w, [(1, 0)], [-0.45, 0.45], [2.1])
                else:
                    office_panel(s, m, f, w, [(1, 1)], [-0.6, 0.6], [0.85, 2.4])
                    office_window(s, m, f, 1.2, cols=2)
    s.cluster = 0
    s.concrete((-7.5 + WALL / 2, -0.15, LEVEL[0] / 2 - 0.03), (WALL - 0.004, 0.89, LEVEL[0] + 0.06), pieces=2)
    s.concrete((-8.0, -0.15, 0.02), (0.98, 1.5, 0.12), pieces=3)
    metal = lambda draw, n, seeds: s.solid("metal", draw, n, 0.4, 0.8, seeds=seeds)
    s.cluster = 4
    metal(lambda k: ladder(k, "rust", (-7.68, 2.2, 2.3), (-7.68, 2.2, 10.9), step=0.42, out=(-1, 0, 0), wall=0.18), 5, along((-7.68, 2.2, 2.3), (-7.68, 2.2, 10.9), 5))
    for x, y in ((7.35, -FACE - 0.08), (-7.35, FACE + 0.08), (1.62, FACE + 0.08)):
        s.cluster = 1 if x > 0 else 0
        metal(lambda k: [k.log("zinc", (x, y, 0.35), (x, y, 9.6), 0.06, "zinc", 6, 0), k.box("zinc", (x, y, 9.72), (0.26, 0.15, 0.24))], 5, along((x, y, 0.3), (x, y, 9.8), 5))


def office_floors(s):
    """Hollow slabs across the building, laid on the outer panels and the corridor walls."""
    xs = [-7.25, -6.0, -4.5, -3.0, -1.5, 0.0, 1.5, 3.0, 4.5, 6.0, 7.25]
    finish = lambda level, i, row: "bitumen" if level == 3 else ("tile_floor" if row == 1 or level == 0 and i < 4 and row == 2 else "floor")
    for level in range(4):
        z, thick = LEVEL[level], 0.22 if level else 0.19
        for row, (y0, y1) in enumerate(((-FACE + WALL, FORE), (FORE, REAR), (REAR, FACE - WALL))):
            for i, (a, b) in enumerate(zip(xs, xs[1:])):
                stairs = row == 2 and 4 <= i <= 5
                if stairs and level in (1, 2): continue
                if row == 1:  # the corridor has them two and two
                    if i % 2: continue
                    b = xs[i + 2]
                hatch = level == 3 and row == 1 and i == 8
                s.cluster = 6 + max(level - 1, 0) * 2 + (a >= 0)
                top = REAR - 0.07 if row == 1 and i == 4 and level in (1, 2) else y1
                size = (b - a - 0.001, top - y0 - 0.001, thick)
                bars = [((x, -size[1] / 2, -0.07), (x, size[1] / 2, -0.07)) for x in (-size[0] * 0.36, -size[0] * 0.12, size[0] * 0.12, size[0] * 0.36)]
                m = T4(((a + b) / 2, (y0 + top) / 2, z - thick / 2))
                cover = {"+z": finish(level, i, row), "-z": "wall_white"}
                if hatch:
                    for q in (-1, 1): cast(s, lambda k: k.box("concrete", (q * size[0] * 0.325, 0, 0), (size[0] * 0.35, size[1], thick), m, cuts=cover), [(q * size[0] * 0.325, y, 0) for y in (-0.4, 0.4)], m=m)
                    for q in (-1, 1): cast(s, lambda k: k.box("concrete", (0, q * size[1] * 0.375, 0), (size[0] * 0.3 - 0.004, size[1] * 0.25, thick), m, cuts=cover), [(0, q * size[1] * 0.375, 0)], m=m)
                    continue
                h = Vector(size) / 2
                cast(s, lambda k: k.box("concrete", (0, 0, 0), size, m, cuts=cover), scatter(s.rng, -h * 0.9, h * 0.9, 4), bars if level else (), 0.2, m)


def office_roof(s):
    """Parapet with its tin, vent shafts, hatch."""
    z, h = LEVEL[2] + CLEAR, 0.87
    for q in (-1, 1):
        for i in range(5):
            s.cluster = 10 + i // 3
            m = place((BAYS[i] + BAYS[i + 1]) / 2, q * (FACE - 0.1), 0, 0 if q < 0 else 180)
            corner = q < 0 and i == 4
            e, = grid_wall(s, "concrete", m, [-1.5, 1.5], [z, z + h], 0.2, density=3 if corner else 1.6, bevel=0.014, back="concrete", bars=[(0, z + a) for a in (0.2, 0.6)])
            if corner:  # a piece has dropped off, its bars are still there
                broken(e, lambda p: p.x < 6.35 - (p.z - z) * 0.9)
                rebars(s, [[(5.3 - a, q * (FACE - 0.1) - 0.08, z + 0.2 + a), (6.9 - a, q * (FACE - 0.1) - 0.09, z + 0.17 + a), (7.2 - a, q * FACE - 0.1, z + 0.05 + a)] for a in (0.0, 0.42)])
            s.solid("metal", lambda k: k.box("zinc", (-0.65 if corner else 0, 0, z + h + 0.012), (1.68 if corner else 2.99, 0.28, 0.02), m), 2, 1.0, 0.7)
        for j in range(3):
            s.cluster = 10 + (q > 0)
            y = (j - 1) * 2.5; m = place(q * 7.4, y, 0, 90 * q)
            grid_wall(s, "concrete", m, [-1.25, 1.25], [z, z + h], 0.2, density=1.6, bevel=0.014, back="concrete")
            s.solid("metal", lambda k: k.box("zinc", (0, 0, z + h + 0.012), (2.49, 0.28, 0.02), m), 2, 1.0, 0.7)
    for x, y in ((-3.1, 1.2), (3.2, -1.5)):
        s.cluster = 10 + (x > 0)
        brick_box(s, "brick", (x, y, LEVEL[3] + 0.42), (0.78, 0.52, 0.84), 4)
        s.concrete((x, y, LEVEL[3] + 0.88), (0.98, 0.72, 0.07), pieces=3)
    s.cluster = 11
    x, y, z = 6.0 - 0.13, (FORE + REAR) / 2, LEVEL[3]
    s.solid("metal", lambda k: [k.box("rust", (x + q * 0.42, y, z + 0.13), (0.05, 0.9, 0.26)) for q in (-1, 1)] + [k.box("rust", (x, y + q * 0.425, z + 0.13), (0.78, 0.05, 0.26)) for q in (-1, 1)], 2, 0.6)
    s.solid("metal", lambda k: k.box("rust", (0, 0.47, 0.0), (0.96, 0.94, 0.03), place(x, y + 0.46, z + 0.28, 180) @ rot(-68, "X").inverted()), 2, 0.6)


def office_partitions(s, f):
    """Walls along the corridor and between the rooms: brick, plastered, green up to the shoulder in the corridor."""
    z = LEVEL[f]
    rows = [0, 1.5, 2.05, CLEAR]
    dado = lambda i, j: "plaster_green" if j == 0 else "wall_white"
    tiled = lambda i, j: "tile_white" if j < 2 else "wall_white"
    paper = ("plaster_white", "wallpaper", "wallpaper_blue")[f]
    def wall(x0, x1, y, door, flip, room):
        """door: middle of its opening or None; flip: the corridor lies on the +Y side."""
        m = place((x0 + x1) / 2, y, z, 180 if flip else 0); w = x1 - x0
        d = None if door is None else (door - (x0 + x1) / 2) * (-1 if flip else 1)
        xs = [-w / 2, w / 2] if d is None else [-w / 2, d - 0.43, d + 0.43, w / 2]
        grid_wall(s, "brick", m, xs, rows, 0.14, [] if d is None else [(1, 0), (1, 1)], dado, room, 2.0 if f == 0 else 1.1, joint=0.5)
        if d is not None:
            s.solid("wood", lambda k: [k.box("paint_white", (d + q * 0.41, 0, 1.0), (0.04, 0.18, 2.0), m) for q in (-1, 1)] + [k.box("paint_white", (d, 0, 2.025), (0.86, 0.18, 0.045), m)], 3, 1.0, 0.8, seeds=[m @ Vector((d + x, 0, y)) for x, y in ((-0.41, 1.0), (0.41, 1.0), (0, 2.625))])
            if s.rng.random() < 0.8: door_leaf(s, m @ place(d - 0.385, 0.05, 0.01), 0.77, 1.98, -s.rng.choice((12, 70, 95, 100)))
    s.cluster = 12 + f
    for side, y, flip in ((0, FORE, True), (1, REAR, False)):
        for i in (0, 1, 3, 4):
            x0, x1 = max(BAYS[i], -7.25), min(BAYS[i + 1], 7.25)
            if side and i == 1: x1 = -1.42
            if side and i == 3: x0 = 1.42
            door = {0: None, 1: -2.3, 3: 2.3, 4: 5.9 if split_room(f, side) else None}[i]
            if i == 0 and split_room(f, side): door = -5.9
            room = tiled if f == 0 and side and i < 2 else paper
            wall(x0, x1, y, door, flip, room)
    if f: wall(-1.5, 1.5, FORE, 0.6, True, paper)
    else:
        for q in (-1, 1): precast(s, "wall_white", [((q * 1.35, FORE, z + (CLEAR - 0.3) / 2), (0.3, 0.3, CLEAR - 0.302))], None, 4, [((q * 1.35 + a, FORE + a, z), (q * 1.35 + a, FORE + a, z + 2.7)) for a in (-0.1, 0.1)])
        precast(s, "wall_white", [((0, FORE, z + CLEAR - 0.15), (3.0, 0.3, 0.297))], None, 5, [((-1.5, FORE + a, z + CLEAR - 0.25), (1.5, FORE + a, z + CLEAR - 0.25)) for a in (-0.1, 0.1)])
    # across: beside the stairs and the middle room, and where a big room is parted
    def cross(x, y0, y1, a, b, thick=0.16):
        grid_wall(s, "brick", place(x, (y0 + y1) / 2, z, 90), [-(y1 - y0) / 2, (y1 - y0) / 2], rows if callable(a) or callable(b) else [0, CLEAR], thick, front=a, back=b, density=1.6 if f == 0 else 0.85, joint=0.5)
    fore, rear = (-FACE + WALL, FORE - 0.07 if f else FORE - 0.15), (REAR + 0.07, FACE - WALL)
    cross(-1.5, *fore, dado if f == 0 else paper, paper); cross(1.5, *fore, paper, dado if f == 0 else paper)
    cross(-1.5, *rear, dado, tiled if f == 0 else paper); cross(1.5, *rear, paper, dado)
    for side, (y0, y1) in enumerate((fore, rear)):
        if split_room(f, side):
            for x in (-4.5, 4.5): cross(x, y0 if side == 0 else REAR + 0.07, FORE - 0.07 if side == 0 else y1, paper, paper, 0.12)


def split_room(f, side):
    """Where the rooms are one bay wide: in front on the first floor, behind on the second."""
    return (f, side) in ((1, 0), (2, 1))


def office_stairs(s):
    """Two flights a storey, landings, rails."""
    for f in range(2):
        s.cluster = 18
        z, y0, y1 = LEVEL[f], REAR - 0.07, REAR - 0.07 + 9 * 0.25
        flight(s, place(-0.72, y0, z), rail=1)
        precast(s, "concrete", [((0, (y1 + FACE - WALL) / 2, z + 1.52), (2.836, FACE - WALL - y1 - 0.004, 0.158))], None, 5, [((-1.4, y1 + d, z + 1.47), (1.4, y1 + d, z + 1.47)) for d in (0.2, 0.6)])
        flight(s, place(0.72, y1, z + 1.6, 180), rail=1)
    z = LEVEL[2]
    s.solid("metal", lambda k: [*(k.box("rust", (x, REAR - 0.12, z + 0.45), (0.035, 0.035, 0.9)) for x in (-1.36, -0.72, -0.05)), k.box("wood_old", (-0.7, REAR - 0.12, z + 0.92), (1.4, 0.05, 0.04)), k.box("rust", (-0.7, REAR - 0.12, z + 0.45), (1.38, 0.025, 0.04))], 2, 0.5)
    s.solid("metal", lambda k: ladder(k, "rust", (6.33, -0.15, z), (6.33, -0.15, LEVEL[3] + 0.24), step=0.4, out=(-1, 0, 0)), 3, 0.5, seeds=along((6.33, -0.15, z), (6.33, -0.15, LEVEL[3]), 3))


def office_rooms(s):
    """Furniture, radiators, lamps; every storey has its own use."""
    fy, ry = -FACE + WALL, FACE - WALL  # skins of the outer walls
    metal = lambda draw, n=1, fill=0.3: s.solid("metal", draw, n, fill, 0.7)
    for f in range(3):
        z = LEVEL[f]; s.cluster = 20 + f
        for i in (0, 1, 3, 4):
            x = (BAYS[i] + BAYS[i + 1]) / 2
            if i != 1 or f == 1: radiator(s, place(x, fy + 0.09, z, 180))
            if i in (0, 4): radiator(s, place(x, ry - 0.09, z))
        for x, y in ((-4.5, -2.3), (3.0, -2.3), (-3.4, -0.15), (3.4, -0.15)): tube_lamp(s, place(x, y, z + CLEAR), s.rng.choice((0, 0, 0, 8)))
    at = lambda f, x, y, yaw=0: place(x, y, LEVEL[f], yaw)
    # ground floor: hall with a watchman's desk, lockers, wash room, canteen, store
    s.cluster = 20
    desk(s, at(0, 0.85, -2.6, 90), 1.1); chair(s, at(0, 0.2, -2.55, -80))
    metal(lambda k: [k.box("paint_red", (0, 0, 1.45), (0.9, 0.04, 1.1), at(0, -1.40, -2.4, -90)), k.box("wood_old", (-0.25, -0.05, 1.4), (0.04, 0.04, 0.9), at(0, -1.40, -2.4, -90)), k.box("steel_dark", (-0.25, -0.05, 1.86), (0.2, 0.03, 0.14), at(0, -1.40, -2.4, -90)), k.box("fuel_red", (0.2, -0.13, 1.25), (0.2, 0.2, 0.34), at(0, -1.40, -2.4, -90))], 2)
    lockers(s, at(0, -5.0, -1.27), 6)
    for x in (-5.9, -3.9): bench(s, at(0, x, -2.45), 1.6)
    for x in (-6.4, -5.3, -4.2): basin(s, at(0, x, REAR + 0.28, 180))
    metal(lambda k: k.box("rust", (-5.3, REAR + 0.1, LEVEL[0] + 1.12), (2.9, 0.04, 0.04)), 2, 0.6)
    for i, x in enumerate((3.1, 5.6)):
        table(s, at(0, x, -2.55, 4 * i), 1.3, 0.75)
        for q in (-1, 1):
            for d in (-0.3, 0.35): chair(s, at(0, x + d, -2.55 + q * 0.62, (0 if q < 0 else 180) + s.rng.uniform(-14, 14)), "paint_brown")
    for x in (3.5, 4.8): folder_shelf(s, at(0, x, REAR + 0.26, 180), full=0.3)
    for x, y, a in ((6.3, 3.0, 8), (6.2, 2.1, -12), (5.4, 3.05, 20)): s.solid("wood", lambda k: k.box("wood_raw", (0, 0, 0.26), (0.7, 0.5, 0.52), at(0, x, y, a)), 3, 0.3)
    # first floor: small offices in front, drawing office and book-keeping behind, files in the middle
    s.cluster = 21
    for x, a in ((-6.0, 0), (-2.9, 180), (3.0, 0), (6.0, 180)):
        desk(s, at(1, x + 0.2, -2.55, 180 if a else 0)); chair(s, at(1, x + 0.1, -2.55 + (0.62 if a else -0.62), 180 - s.rng.uniform(-25, 25) if a else s.rng.uniform(-25, 25)))
    for x, y, a in ((-6.95, -1.7, 90), (-1.95, -3.0, -90), (4.15, -1.75, -90), (4.85, -3.1, 90)): cabinet(s, at(1, x, y, a), open_=s.rng.choice((0, 75)))
    for x, a in ((-1.2, 90), (1.2, -90)): folder_shelf(s, at(1, x, -2.5, a), full=0.75)
    for x, a in ((-6.3, 6), (-4.7, 0), (-3.0, -4)): desk(s, at(1, x, 2.4, a), 1.4, 0.8); chair(s, at(1, x + 0.1, 1.75, a))
    for x, a in ((3.1, 0), (4.8, 3), (6.4, -5)): desk(s, at(1, x, 2.5, a)); chair(s, at(1, x - 0.1, 1.85, 12 * a))
    folder_shelf(s, at(1, -4.6, REAR + 0.25, 180), full=0.65)
    # second floor: meeting room, the manager, files, one room emptied
    s.cluster = 22
    for x in (-5.6, -4.1): table(s, at(2, x, -2.4), 1.5, 0.9, surface="paint_brown")
    for x in (-5.9, -4.0):
        for q in (-1, 1): chair(s, at(2, x + s.rng.uniform(-0.1, 0.1), -2.4 + q * 0.75, (0 if q < 0 else 180) + s.rng.uniform(-18, 18)))
    cabinet(s, at(2, -2.3, -1.25, 0), 1.0); desk(s, at(2, 3.4, -2.5), 1.6, 0.8); chair(s, at(2, 3.4, -3.2, -20)); table(s, at(2, 3.4, -1.65), 1.2, 0.55)
    for x in (5.3, 6.3): cabinet(s, at(2, x, -1.25, 0), open_=70 if x > 6 else 0)
    cabinet(s, at(2, 0.9, -3.0, -90) , 0.9, open_=80)
    for x in (-6.9, -5.7): folder_shelf(s, at(2, x + 0.3, ry - 1.2, 0), full=0.75)
    desk(s, at(2, -3.0, 2.3, 90)); chair(s, at(2, -2.3, 2.3, 100)); desk(s, at(2, 3.2, 2.5, 184)); chair(s, at(2, 3.1, 3.1, 170))
    cabinet(s, T4((6.2, 2.35, LEVEL[2] + 0.22)) @ rot(12, "Z") @ rot(90, "X"), 0.9, open_=0)  # lies on its back
    # corridors: benches, blind notice boards
    for f, x in ((0, 4.4), (1, -4.4), (2, 4.0)):
        s.cluster = 20 + f
        bench(s, at(f, x, FORE + 0.25), 1.5)
        for w in (-3.9, 4.0): s.solid("wood", lambda k: [k.box("wood_old", (w, REAR - 0.085, LEVEL[f] + 1.62), (1.3, 0.03, 0.8)), k.box("cloth", (w, REAR - 0.105, LEVEL[f] + 1.62), (1.2, 0.012, 0.7))], 2, 1.0, 0.6)


ALL = {"stack": stack, "kiln_hall": kiln_hall, "press_shop": press_shop, "office": office}
LOOSE = set()
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ALL[name]().save(f"{out}/{name}", loose=name in LOOSE)
