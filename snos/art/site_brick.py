"""The other two houses of the building site: python site_brick.py OUT_DIR [name ...]
A brick wing left at the fourth storey, and one that never got past its first floor.
Fronts look to -Y; the origin is the middle of the plan on the ground."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from kit import place
from fracture import Structure, COURSE, HALF
from parts import *
from factory_parts import *
from factory_steel import finish
from site_tower import bucket, cage, column, hand_rail, mould_box, panel, prop

# ---------------------------------------------------------------- the brick wing

COLS, DEEP = 120, 72  # half bricks along the front and through the house
L, W, OUTER, INNER = COLS * HALF, DEEP * HALF, 3 * HALF, 2 * HALF
WALL, BAND, STOREYS = 35, 3, 3  # courses of a storey, courses in front of the slabs
STOREY, FOOT, SLAB = (WALL + BAND) * COURSE, 0.3, 0.22
LEVEL = [FOOT + STOREY * f for f in range(STOREYS + 1)]
WINDOWS = [7, 30, 54, 78, 101]  # first half brick of each opening
WIDE = 12
STAIRS = (54 - 4.5, 54 + 16.5)  # the well behind the middle window, in half bricks


def wing(name="site_wing", seed=841):
    s = Structure(name, seed)
    for q in (-1, 1):
        s.concrete((0, q * (W / 2 - 0.22), FOOT / 2 - 0.04), (L + 0.12, 0.56, FOOT + 0.08), pieces=9)
        s.concrete((q * (L / 2 - 0.22), 0, FOOT / 2 - 0.04), (0.56, W - 1.0, FOOT + 0.08), pieces=5)
    s.concrete((0, 0, FOOT / 2 - 0.04), (L - 1.0, 0.4, FOOT + 0.08), pieces=8)
    for q in (-1, 1): ground_floor(s, q)
    for f in range(STOREYS): storey(s, f)
    begun(s)
    stairs(s)
    left_behind(s)
    return finish(s)


def ground_floor(s, q):
    w = (W - 1.0 - 0.4) / 2
    for i in range(5):
        a = (L - 1.0) / 5
        s.concrete((-(L - 1.0) / 2 + (i + 0.5) * a, q * (0.2 + w / 2), FOOT - 0.07), (a - 0.002, w - 0.002, 0.14), pieces=5)


def facade(s, m, cols, rows, holes, thick, density, skin="brick_silicate", stripe="brick"):
    """White wall whose fields under and over the windows are red."""
    def chop(edges, most):
        out = [edges[0]]
        for a, b in zip(edges, edges[1:]):
            n = math.ceil((b - a) / most)
            out += [a + round((b - a) * (i + 1) / n) for i in range(n)]
        return out
    xs = chop(sorted({0, cols} | {h[0] for h in holes} | {h[0] + h[1] for h in holes}), 15)
    zs = chop(sorted({0, rows} | {h[2] for h in holes} | {h[2] + h[3] for h in holes}), 24)
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(zs, zs[1:]):
            if any(h[0] <= a < h[0] + h[1] and h[2] <= c < h[2] + h[3] for h in holes): continue
            red = any(h[0] <= a < h[0] + h[1] for h in holes)
            s.masonry(m, a * HALF - cols * HALF / 2, c * COURSE, b - a, d - c, thick, density, 1.25, inside="brick", outside=stripe if red else skin)


def side(q, z, thick=OUTER):
    """Front (-1) or back (1) wall, seen from outside."""
    return place(0, q * (W / 2 - thick / 2), z, 0 if q < 0 else 180)


def end(q, z, thick=OUTER):
    return place(q * (L / 2 - thick / 2), 0, z, 90 * q)


def storey(s, f):
    s.cluster = f * 2
    z = LEVEL[f]
    openings = [(a, WIDE, 10, 20) for a in WINDOWS]
    front, back = list(openings), list(openings)
    if f == 0: front[2] = (54, 12, 0, 29); back[1] = (30, 12, 0, 29)
    for q, holes in ((-1, front), (1, back)):
        facade(s, side(q, z), COLS, WALL, holes, OUTER, 1.0)
        m = side(q, z)
        for a, k, c, h in holes:
            x = (a + k / 2) * HALF - L / 2; top = (c + h) * COURSE
            s.concrete((x, -OUTER / 2 - 0.012, top + 0.08), (k * HALF + 0.4, 0.05, 0.16), m, pieces=2, joint=0.9)
            if c: s.concrete((x, -OUTER / 2 - 0.05, c * COURSE - 0.02), (k * HALF + 0.1, 0.16, 0.05), m, pieces=2, joint=0.7)
            if f == 0 and c and a != 30 or f == 1 and q < 0 and a in (7, 30):
                steel_window(s, m @ T4((x, 0.03, (c + h / 2) * COURSE)), k * HALF - 0.012, h * COURSE - 0.012, 2, 1, glass=0.6, surface="paint_white", pieces=2, bar_w=0.07)
    s.cluster = f * 2 + 1
    deep = DEEP - 6
    for q in (-1, 1): facade(s, end(q, z), deep, WALL, [], OUTER, 0.95)
    # bearing wall along the middle, with doorways, and two walls across
    inner = COLS - 6
    doors = [(12, 7, 0, 28), (36, 7, 0, 28), (55, 7, 0, 28), (90, 7, 0, 28)]
    facade(s, place(0, 0, z), inner, WALL, doors, INNER, 0.95, "brick", "brick")
    for a, k, c, h in doors: s.concrete(((a + k / 2) * HALF - inner * HALF / 2, -INNER / 2 - 0.02, h * COURSE + 0.08), (k * HALF + 0.4, 0.045, 0.16), place(0, 0, z), pieces=1, joint=0.8)
    span = W / 2 - OUTER - INNER / 2
    cols = round(span / HALF) - 0
    for x in STAIRS:
        rows = WALL
        m = place(x * HALF - L / 2, INNER / 2 + span / 2, z, 90)
        s.masonry(m, -cols * HALF / 2 + 0.0, 0, cols, rows, INNER, 0.95, 1.25, inside="brick", outside="brick")
    floor_slabs(s, f)


def floor_slabs(s, f):
    """Hollow slabs from the front to the middle wall and on to the back, behind a facing of three courses."""
    top = LEVEL[f + 1]
    s.cluster = 6 + f
    n = 13; w = (L - 2 * HALF) / n
    for q in (-1, 1):
        for i in range(n):
            x = -(L - 2 * HALF) / 2 + (i + 0.5) * w
            if q > 0 and STAIRS[0] * HALF - L / 2 < x < STAIRS[1] * HALF - L / 2: continue
            y0, y1 = 0.001, W / 2 - HALF - 0.001
            if f == STOREYS - 1 and q > 0 and i > 10: continue  # never laid
            hollow_slab(s, (x, q * (y0 + y1) / 2, top - SLAB / 2 - 0.0025), w - 0.012, y1 - y0)
    for q in (-1, 1):
        for i in range(4): s.masonry(side(q, top - BAND * COURSE, HALF), -L / 2 + i * 30 * HALF, 0, 30, BAND, HALF, 2.2, 1.0, inside="brick", outside="brick_silicate")
        m = end(q, top - BAND * COURSE, HALF)
        for i in range(2): s.masonry(m, (-35 + i * 35) * HALF, 0, 35, BAND, HALF, 2.2, 1.0, inside="brick", outside="brick_silicate")
    # edge beam of the well, so that the slabs beside it have something to lie against
    s.concrete(((STAIRS[0] + STAIRS[1]) / 2 * HALF - L / 2, W / 2 - HALF - 0.14, top - SLAB / 2 - 0.0025), ((STAIRS[1] - STAIRS[0]) * HALF - 0.06, 0.26, SLAB), pieces=2)


def hollow_slab(s, c, w, d):
    """Slab with the round holes to be seen at its ends only once it has broken: bars run along it."""
    s.concrete(c, (w, d, SLAB), pieces=3, bars=[((c[0] + x, c[1] - d / 2, c[2] - 0.07), (c[0] + x, c[1] + d / 2, c[2] - 0.07)) for x in (-0.4, 0, 0.4)], joint=1.2)


def begun(s):
    """The fourth storey: corners first, the rows between them in steps."""
    s.cluster = 9
    z = LEVEL[STOREYS]
    for q in (-1, 1):
        m = side(q, z)
        steps = [(0, 7, 30), (7, 12, 12), (19, 11, 22), (30, 12, 10), (42, 12, 14), (54, 12, 6), (66, 12, 5), (78, 12, 0), (90, 11, 4), (101, 12, 10), (113, 7, 20)]
        if q > 0: steps = [(0, 7, 18), (7, 12, 10), (19, 11, 12), (30, 12, 5), (42, 12, 0), (54, 12, 0), (66, 12, 6), (78, 12, 10), (90, 11, 16), (101, 12, 10), (113, 7, 28)]
        for a, k, rows in steps:
            if rows: s.masonry(m, a * HALF - L / 2, 0, k, rows, OUTER, 1.6, 1.0, inside="brick", outside="brick" if (a, k) in ((7, 12), (30, 12), (54, 12), (78, 12), (101, 12)) else "brick_silicate")
    for q in (-1, 1):
        m = end(q, z)
        for a, k, rows in ((0, 14, 24), (14, 14, 14), (28, 12, 6), (52, 14, 9)) if q > 0 else ((0, 14, 16), (52, 14, 26), (38, 14, 12)): s.masonry(m, (a - 33) * HALF, 0, k, rows, OUTER, 1.6, 1.0, inside="brick", outside="brick_silicate")
    for a, k, rows in ((20, 16, 12), (36, 7, 6), (62, 16, 18), (78, 12, 8)): s.masonry(place(0, 0, z), a * HALF - 57 * HALF, 0, k, rows, INNER, 1.6, 1.0, inside="brick", outside="brick")


def stairs(s):
    """Two flights a storey in the well behind the middle windows."""
    s.cluster = 10; s.inside = True
    mid = (STAIRS[0] + STAIRS[1]) / 2 * HALF - L / 2
    y0, count, run, rise = 1.02, 8, 0.25, STOREY / 18
    y1 = y0 + count * run
    back = W / 2 - OUTER
    for f in range(STOREYS):
        z = LEVEL[f]; half = z + STOREY / 2
        if f: panel(s, mid - 1.23, mid + 1.23, INNER / 2 + 0.002, y0, z, 0.18, 2.0)
        flight(s, place(mid + 0.62, y0, z), count, rise, run, 1.16, rail=0)
        panel(s, mid - 1.23, mid + 1.23, y1, back - 0.002, half, 0.18, 2.0)
        flight(s, place(mid - 0.62, y1, half, 180), count, rise, run, 1.16, rail=0)
        s.solid("wood", lambda k: hand_rail(k, (mid, y0 + 0.05, z), (mid, y1 - 0.05, half - rise)), 1, joint=0.7)
    panel(s, mid - 1.23, mid + 1.23, INNER / 2 + 0.002, y0, LEVEL[STOREYS], 0.18, 2.0)
    s.inside = False


def left_behind(s):
    """Bricks on pallets, a trough for mortar, a door leaf that was never hung, boards."""
    s.inside = True; s.cluster = 11
    lot = lambda n: [((i - 0.5) * 0.5, (j - 0.5) * 0.45, 0.24 + k * 0.3) for k in range(3) for i in range(2) for j in range(2)][:n]
    for f, x, y, turn, n, what in ((0, -5.4, -2.2, 8, 11, "brick"), (0, 5.2, 2.4, 80, 6, "brick_silicate"), (1, -2.4, -2.6, -5, 7, "brick"), (1, 4.8, -2.2, 14, 9, "brick_silicate"), (2, -5.6, 2.2, 88, 5, "brick"), (3, -4.0, -2.6, 4, 12, "brick_silicate"), (3, 3.4, -2.4, -9, 7, "brick"), (3, -4.6, 2.6, 95, 8, "brick_silicate")):
        m = place(x, y, LEVEL[f], turn)
        for q in (-1, 1): s.timber("wood_old", (0, q * 0.36, 0.045), (1.1, 0.1, 0.09), m, pieces=1)
        blocks(s, "brick", what, lot(n), (0.5, 0.45, 0.3), m, 0.85)
    for f, x, y, turn in ((1, -5.0, -3.2, 20), (3, 0.2, -2.6, 75)):
        m = place(x, y, LEVEL[f], turn)
        def trough(k):
            k.box("rust", (0, 0, 0.03), (1.2, 0.6, 0.04), m)
            for q in (-1, 1): k.box("rust", (0, q * 0.31, 0.17), (1.24, 0.03, 0.3), m); k.box("rust", (q * 0.61, 0, 0.17), (0.03, 0.588, 0.3), m)
            k.box("concrete", (0, 0, 0.13), (1.18, 0.586, 0.14), m)
        s.solid("metal", trough, 2, 0.4)
    for i in range(3): s.timber("wood_raw", (1.2, -2.6 + i * 0.24, LEVEL[2] + 0.025 + 0.0), (3.4 - i * 0.5, 0.18, 0.045), place(0, 0, 0, 0), pieces=2, joint=0.6)
    for x, y in ((-6.6, -3.0), (6.4, -3.1)): s.solid("wood", lambda k: k.box("wood_raw", (x, y, LEVEL[0] + 0.99), (0.9, 0.05, 1.96), T4((0, 0, 0))), 2, joint=0.6)
    s.inside = False


# ---------------------------------------------------------------- what was only begun

def base(name="site_base", seed=845):
    """Slab on the ground with the columns of the first storey: some cast, some in their moulds, some only cages; one
    field of the floor above lies on props, half of its boards still to be nailed."""
    s = Structure(name, seed); s.frame = True
    xs, ys, top, high = (-6.4, -2.2, 2.2, 6.4), (-3.8, 0.4, 4.0), 0.16, 2.8
    for i in range(5):
        for j in range(3): panel(s, -7.25 + i * 2.9, -7.25 + (i + 1) * 2.9, -4.8 + j * 3.2, -4.8 + (j + 1) * 3.2, top, 0.24, 3.4)
    cast_ = {(0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)}
    for i, x in enumerate(xs):
        for j, y in enumerate(ys):
            if (i, j) in cast_: column(s, x, y, top, high, 3)
            elif (i, j) in ((2, 1), (2, 2)): mould_box(s, x, y, top) if j == 2 else (column(s, x, y, top, 1.3, 2), s.solid("metal", lambda k: cage(k, x, y, top + 1.3, 1.6, bent=0.12), 1, 0.5))
            else: s.solid("metal", lambda k: cage(k, x, y, top, 2.5 if j else 1.1, bent=s.rng.uniform(-0.3, 0.3)), 1, 0.5)
    s.cluster = 1
    up = top + high
    for a, b in ((-7.1, -4.3), (-4.3, -1.6)):
        for c, d in ((-4.6, -1.7), (-1.7, 1.6)): panel(s, a, b, c, d, up + 0.2, 0.2, 2.2)
    # the field behind is still boards on beams, with a mat of bars on it
    for x in (-6.0, -4.3, -2.6):
        s.timber("paint_yellow", (x, 3.05, up - 0.12), (0.09, 2.8, 0.2), pieces=2, joint=0.7)
        for y in (2.0, 3.4 if x != -4.3 else 3.0): s.solid("metal", lambda k: prop(k, (x, y, top), high - 0.22), 1, 0.35, 0.7)
    for i in range(3): s.timber("wood_raw" if i == 1 else "wood_old", (-4.35, 2.12 + i * 0.86, up - 0.009), (4.7, 0.85, 0.02), pieces=2, joint=0.7)
    for x in (-5.6, -3.2):
        for y in (-3.0, 0.0): s.solid("metal", lambda k: prop(k, (x, y, top), high), 1, 0.35, 0.7)
    for i in range(6): s.solid("metal", lambda k: k.box("rust", (-6.4 + i * 0.8, 3.0, up + 0.009), (0.016, 2.5, 0.016)), 1, joint=0.5)
    for i in range(4): s.solid("metal", lambda k: k.box("rust", (-4.4, 2.0 + i * 0.6, up + 0.025), (4.6, 0.016, 0.016)), 2, joint=0.5)
    rebars(s, [[(x, -1.0 + i * 0.5, up + 0.1), (x + 0.5, -1.0 + i * 0.5 + 0.02, up + 0.09), (x + 0.95, -1.0 + i * 0.5, up - 0.02 - 0.03 * i)] for x in (-1.62,) for i in range(5)], 0.012, 0.8)
    s.cluster = 2
    # a wall that leans in its shutter, bundles, a bucket, a heap of props
    for i in range(3):
        m = place(6.95, -3.4 + i * 1.24, top, 90)
        def shutter(k):
            k.box("wood_old", (0, 0, 1.2), (1.22, 0.03, 2.4), m)
            for z in (0.3, 1.2, 2.1): k.box("paint_yellow", (0, 0.065, z), (1.22, 0.1, 0.09), m)
        s.solid("wood", shutter, 2, joint=0.7)
        s.solid("metal", lambda k: k.tube("rust", [m @ Vector((0, 0.12, 2.0)), m @ Vector((0, 1.3, 0.02))], 0.028, 5, end="rust"), 1, 0.4, 0.7) if i != 1 else None
    bucket(s, place(4.4, -2.2, top, 20), 1)
    m = place(0.4, -2.6, top, 78)
    for q in (-1, 1): s.timber("wood_old", (q * 1.2, 0, 0.05), (0.1, 0.8, 0.1), m, pieces=1)
    s.solid("metal", lambda k: [k.tube("paint_red" if i % 3 else "rust", [m @ Vector((-1.5 + 0.06 * (i % 4), (i % 5 - 2) * 0.085, 0.135 + 0.072 * (i // 5))), m @ Vector((1.4 + 0.05 * (i % 3), (i % 5 - 2) * 0.085, 0.135 + 0.072 * (i // 5)))], 0.035, 5, end="rust") for i in range(10)], 2, 0.4, 0.6)
    return finish(s)


ALL = {"site_wing": wing, "site_base": base}
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ALL[name]().save(f"{out}/{name}")
