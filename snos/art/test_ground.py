"""Everything that stands on the test ground: python test_ground.py OUT_DIR [name ...]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import place
from fracture import Structure, COURSE, HALF


def brick_wall():
    s = Structure("test_brick_wall", 3)
    for i in range(3):
        for j in range(3):
            s.masonry(place(), -1.95 + i * 1.3, j * 0.9, 10, 12, 0.25, inside="brick")
    return s


def log_wall():
    s = Structure("test_log_wall", 5)
    for x in (-1.75, 1.75):
        s.timber("wood_old", (x, 0, 1.2), (0.18, 0.18, 2.6), pieces=5)
    for i in range(9):
        s.log((-1.66, 0, 0.13 + i * 0.245), (1.66, 0, 0.13 + i * 0.245), 0.127, pieces=6)
    for i in range(14):
        s.cluster = 1
        s.timber("wood_old", (-1.62 + i * 0.25, 0, 2.238), (0.22, 0.5, 0.04), pieces=2)
    return s


def concrete_frame():
    s = Structure("test_concrete", 7)
    for x in (-1.5, 1.5):
        for y in (-0.9, 0.9):
            s.concrete((x, y, 1.2), (0.26, 0.26, 2.4), pieces=6, bars=[((x + a, y + b, 0.02), (x + a, y + b, 2.38)) for a in (-0.08, 0.08) for b in (-0.08, 0.08)])
    s.cluster = 1
    for i in range(3):
        y = -0.8 + i * 0.8
        s.concrete((0, y, 2.5), (3.6, 0.796, 0.2), pieces=9, bars=[((-1.78, y + d, 2.46), (1.78, y + d, 2.46)) for d in (-0.3, -0.1, 0.1, 0.3)])
    return s


def window_unit(s, m, w, h, panes=2, depth=0.09):
    t = 0.07
    for x in (-(w - t) / 2, (w - t) / 2):
        s.timber("paint_white", (x, 0, 0), (t, depth, h), m, pieces=2, joint=0.6)
    for z in (-(h - t) / 2, (h - t) / 2):
        s.timber("paint_white", (0, 0, z), (w - 2 * t, depth, t), m, pieces=2, joint=0.6)
    step = (w - 2 * t) / panes
    for i in range(1, panes):
        s.timber("paint_white", (-(w - 2 * t) / 2 + i * step, 0, 0), (0.05, depth * 0.8, h - 2 * t), m, pieces=2, joint=0.6)
    for i in range(panes):
        s.glass((-(w - 2 * t) / 2 + (i + 0.5) * step, 0, 0), (step - 0.045, 0.006, h - 2 * t - 0.01), m, pieces=9, joint=0.5)


def glass_wall():
    s = Structure("test_glass", 9)
    window_unit(s, place(z=1.15), 3.0, 2.3, 3)
    return s


def metal_fence():
    s = Structure("test_metal", 11)
    for i in range(4):
        k = s._kit(); x = -1.65 + i * 1.1
        s.steel_post(x)
    for z in (0.35, 1.75):
        s.steel_rail(z)
    s.cluster = 1
    for i in range(3):
        m = Matrix.Translation((-1.1 + i * 1.1, -0.085, 0.12)) @ Matrix.Rotation(math.pi / 2, 4, "X")
        s.sheet("rust", "metal", m, 1.09, 1.95, 4, joint=0.8)
    return s


def steel(self, center, size, pieces):
    from kit import Kit
    from fracture import voronoi, scatter
    k = self._kit(); k.box("rust", center, size)
    c, h = Vector(center), Vector(size) / 2
    long = max(range(3), key=lambda i: size[i])
    seeds = []
    for i in range(pieces):
        p = c.copy(); p[long] += (i + 0.5) / pieces * size[long] - h[long]; seeds.append(p)
    return self._add(voronoi(k, "metal", seeds), 1.0)


Structure.steel_post = lambda self, x: steel(self, (x, 0, 1.0), (0.06, 0.06, 2.0), 3)
Structure.steel_rail = lambda self, z: steel(self, (0, -0.045, z), (3.4, 0.03, 0.05), 5)


def wall(s, m, length, height, thick, holes):
    """Brick wall cut into panels around its openings. holes: (first half-brick, count, first course, count)."""
    cols, rows = round(length / HALF), round(height / COURSE)
    xs = sorted({0, cols} | {h[0] for h in holes} | {h[0] + h[1] for h in holes})
    zs = sorted({0, rows} | {h[2] for h in holes} | {h[2] + h[3] for h in holes})

    def chop(edges, most):
        out = [edges[0]]
        for a, b in zip(edges, edges[1:]):
            n = math.ceil((b - a) / most)
            out += [a + round((b - a) * (i + 1) / n) for i in range(n)]
        return out

    for x0, x1 in zip(chop(xs, 12), chop(xs, 12)[1:]):
        for z0, z1 in zip(chop(zs, 14), chop(zs, 14)[1:]):
            if any(h[0] <= x0 < h[0] + h[1] and h[2] <= z0 < h[2] + h[3] for h in holes): continue
            s.masonry(m, x0 * HALF - length / 2, z0 * COURSE, x1 - x0, z1 - z0, thick)


def house():
    """One room and a half: brick walls, plank ceiling on beams, rafters, slate."""
    s = Structure("test_house", 13)
    L, W, H, T = 40 * HALF, 32 * HALF, 36 * COURSE, 0.25  # 5.2 x 4.16 x 2.7
    win, door = lambda c: (c, 9, 12, 18), lambda c: (c, 8, 0, 28)
    s.cluster = 0; wall(s, place(0, -W / 2 + T / 2), L, H, T, [win(5), door(18), win(28)])
    s.cluster = 1; wall(s, place(0, W / 2 - T / 2, 0, 180), L, H, T, [win(15)])
    inner = 28 * HALF
    s.cluster = 2; wall(s, place(-L / 2 + T / 2, 0, 0, -90), inner, H, T, [win(9)])
    s.cluster = 3; wall(s, place(L / 2 - T / 2, 0, 0, 90), inner, H, T, [])
    s.cluster = 4
    X = lambda c, n: (c + n / 2) * HALF - L / 2
    zc = (12 + 9) * COURSE
    for c in (5, 28): window_unit(s, place(X(c, 9), -W / 2 + 0.10, zc), 9 * HALF - 0.02, 18 * COURSE - 0.02)
    window_unit(s, place(-X(15, 9), W / 2 - 0.10, zc, 180), 9 * HALF - 0.02, 18 * COURSE - 0.02)
    window_unit(s, place(-L / 2 + 0.10, -((9 + 4.5) * HALF - inner / 2), zc, -90), 9 * HALF - 0.02, 18 * COURSE - 0.02)
    for c, n, z in ((5, 9, 30), (28, 9, 30), (18, 8, 28)):  # lintels sit over the openings as boards
        s.timber("wood_old", (X(c, n), -W / 2 - 0.01, z * COURSE + 0.05), (n * HALF + 0.3, 0.05, 0.11), pieces=3)
    dx = X(18, 8)
    for i in range(5):
        s.timber("paint_blue", (dx - 0.40 + i * 0.2, -W / 2 + 0.12, 1.04), (0.196, 0.035, 2.04), pieces=3, joint=0.7)
    for z in (0.35, 1.75):
        s.timber("wood_old", (dx, -W / 2 + 0.155, z), (0.98, 0.035, 0.11), pieces=2)
    # partition with a doorway
    s.cluster = 5
    px, y0 = 0.9, -W / 2 + T
    for y in (y0 + 0.05, y0 + 1.1, y0 + 2.0, W / 2 - T - 0.05):
        s.timber("wood_old", (px, y, H / 2), (0.08, 0.08, H - 0.01), pieces=4)
    n = 24
    for i in range(n):
        y = y0 + 0.02 + (i + 0.5) * (W - 2 * T - 0.04) / n
        if y0 + 1.1 < y < y0 + 2.0: continue
        s.timber("wood_old", (px - 0.055, y, H / 2), (0.025, (W - 2 * T - 0.04) / n - 0.004, H - 0.03), pieces=3, joint=0.7)
    # table, bench, shelf
    s.timber("wood_old", (-1.3, 0.6, 0.76), (1.3, 0.7, 0.04), pieces=5)
    for x in (-1.85, -0.75):
        for y in (0.32, 0.88): s.timber("wood_old", (x, y, 0.37), (0.06, 0.06, 0.74), pieces=2)
    s.timber("wood_old", (-1.3, 1.25, 0.44), (1.2, 0.28, 0.04), pieces=4)
    for x in (-1.75, -0.85): s.timber("wood_old", (x, 1.25, 0.21), (0.05, 0.24, 0.42), pieces=2)
    # beams and ceiling planks
    s.cluster = 6
    beams = [-L / 2 + 0.3 + i * (L - 0.6) / 5 for i in range(6)]
    for x in beams: s.timber("wood_old", (x, 0, H + 0.075), (0.12, W + 0.5, 0.15), pieces=7)
    n = 20
    for i in range(n):
        y = -W / 2 + (i + 0.5) * W / n
        s.timber("wood_old", (0, y, H + 0.165), (L, W / n - 0.006, 0.028), pieces=7, joint=0.8)
    # rafters, battens, slate
    s.cluster = 7
    base, rise, over = H + 0.17, 1.55, 0.35
    half = W / 2 + over
    ang = math.atan2(rise, W / 2); slope = half / math.cos(ang); ridge = base + rise
    s.timber("wood_old", (0, 0, ridge - 0.10), (L + 0.5, 0.06, 0.16), pieces=7)
    for x in (-L / 2 + 0.1, 0, L / 2 - 0.1): s.timber("wood_old", (x, 0, base + (rise - 0.2) / 2), (0.09, 0.09, rise - 0.2), pieces=3)
    for side in (-1, 1):
        m = Matrix.Translation((0, 0, ridge)) @ (Matrix.Rotation(math.pi, 4, "Z") if side > 0 else Matrix.Identity(4)) @ Matrix.Rotation(ang, 4, "X")
        for x in beams: s.timber("wood_old", (x, -slope / 2 - 0.02, -0.075), (0.07, slope - 0.04, 0.12), m, pieces=5)
        for d in (0.12, 0.62, 1.12, 1.62, 2.12, slope - 0.08):
            s.timber("wood_old", (0, -d, 0.0), (L + 0.6, 0.09, 0.03), m, pieces=7)
    s.cluster = 8
    for side in (-1, 1):
        m = Matrix.Translation((0, 0, ridge)) @ (Matrix.Rotation(math.pi, 4, "Z") if side > 0 else Matrix.Identity(4)) @ Matrix.Rotation(ang, 4, "X")
        cols = 6; w = (L + 0.7) / (cols - 0.06 * (cols - 1))
        for r in range(2):
            top = -r * (slope * 0.5 - 0.02); l = slope * 0.5 + 0.08
            for c in range(cols):
                x = -(L + 0.7) / 2 + w / 2 + c * w * 0.94
                tilt = Matrix.Translation((x, top - l, 0.046 + 0.013 * (1 - r) + 0.004 * (c % 2)))
                s.sheet("slate", "slate", m @ tilt, w, l, 6, joint=0.8)
    s.cluster = 9
    for e in (-1, 1):  # gables
        n = 26
        for i in range(n):
            y = -W / 2 + (i + 0.5) * W / n
            h = (rise - 0.12) * (1 - abs(y) / (W / 2)) + 0.05
            if h > 0.12: s.timber("wood_old", (e * (L / 2 - 0.02), y, base + h / 2), (0.028, W / n - 0.006, h), pieces=2 if h > 0.7 else 1, joint=0.7)
    return s


ALL = {"test_brick_wall": brick_wall, "test_log_wall": log_wall, "test_concrete": concrete_frame, "test_glass": glass_wall, "test_metal": metal_fence, "test_house": house}
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ALL[name]().save(f"{out}/{name}")
