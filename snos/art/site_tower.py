"""The unfinished tower of the building site: python site_tower.py OUT_DIR [name ...]
A cast frame of columns and flat slabs round a core with stairs, walled up from below and left at the eighth storey, and the frame of the next section. The
front looks to -Y; the origin is the middle of the plan on the ground."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import place
from fracture import Structure, COURSE, HALF, scatter
from parts import *
from factory_parts import *
from factory_steel import finish, pipe

STOREY, SLAB, FLOORS = 3.0, 0.2, 8
CLEAR = STOREY - SLAB
LEVEL = [0.12 + STOREY * f for f in range(FLOORS + 2)]
#: Lines of the columns, and how thick they are. The core takes the place of three of them.
COLS, ROWS, POST = (-10.1, -6.32, -2.54, 2.54, 6.32, 10.1), (-5.0, 0.86, 5.68), 0.4
CORE = {(2, 1), (3, 1), (2, 2)}
EDGE, FRONT, BACK = 10.5, -6.4, 6.0
#: Slab panels: a column stands in the middle of each big one, the seams run where the slab bends least.
PANELS = [
    (-10.5, -8.2, -6.4, -2.2), (-8.2, -4.5, -6.4, -2.2), (-4.5, 0.0, -6.4, -2.2), (0.0, 4.5, -6.4, -2.2), (4.5, 8.2, -6.4, -2.2), (8.2, 10.5, -6.4, -2.2),
    (-10.5, -8.2, -2.2, 3.3), (-8.2, -4.5, -2.2, 3.3), (-4.5, 0.0, -2.2, 0.76), (0.0, 4.5, -2.2, 0.76), (4.5, 8.2, -2.2, 3.3), (8.2, 10.5, -2.2, 3.3),
    (-10.5, -8.2, 3.3, 6.0), (-8.2, -4.5, 3.3, 6.0), (-4.5, -2.64, 0.76, 6.0), (2.64, 4.5, 0.76, 6.0), (0.4, 2.64, 3.3, 6.0), (4.5, 8.2, 3.3, 6.0), (8.2, 10.5, 3.3, 6.0),
]
LANDING = (-2.44, 0.2, 0.96, 2.3)
BRICK, WALL = 37, 0.25  # courses of a storey, thickness of the outer walls


def tower(name="site_tower", seed=811):
    s = Structure(name, seed); s.frame = True
    for f in range(FLOORS + 1):
        s.cluster = f // 2
        floor_slab(s, f)
        if f < FLOORS: columns(s, f)
        core(s, f)
        if f < FLOORS: stairs(s, f)
    outer_walls(s)
    rails(s)
    clutter(s)
    s.cluster = 4
    shuttering(s)
    top_deck(s)
    return finish(s)


def frame(name="site_frame", seed=823):
    """The section next to it, given up at the fourth storey: nothing but the frame and the first bricks."""
    global FLOORS
    whole, FLOORS = FLOORS, 4
    s = Structure(name, seed); s.frame = True
    for f in range(FLOORS + 1):
        s.cluster = f // 2
        floor_slab(s, f)
        if f < FLOORS: columns(s, f)
        core(s, f)
        if f < FLOORS: stairs(s, f)
    s.cluster = 5
    for f, key, kind in ((0, "f0", "low"), (0, "l0", "low"), (0, "l1", "low"), (0, "b0", "low"), (0, "b1", "steps"), (1, "l0", "steps"), (1, "l1", "few")): outer_wall(s, f, key, kind)
    rails(s)
    clutter(s)
    s.cluster = 4
    shuttering(s)
    top_deck(s)
    FLOORS = whole
    return finish(s)


def panel(s, x0, x1, y0, y1, top, thick=SLAB, area=3.4):
    w, d = x1 - x0, y1 - y0
    bars = [((-w / 2, d * q, -0.05), (w / 2, d * q, -0.05)) for q in (-0.36, -0.12, 0.12, 0.36)] + [((w * q, -d / 2, -0.07), (w * q, d / 2, -0.07)) for q in (-0.3, 0.0, 0.3)]
    s.concrete((0, 0, 0), (w - 0.001, d - 0.001, thick), T4(((x0 + x1) / 2, (y0 + y1) / 2, top - thick / 2)), max(2, round(w * d / area)), bars, 1.3)


def floor_slab(s, f):
    if f == 0:
        for i in range(6):
            for j in range(3): panel(s, -10.5 + i * 3.5, -7.0 + i * 3.5, FRONT + j * 4.134, FRONT + (j + 1) * 4.134, LEVEL[0], 0.18, 5.0)
        return
    for p in PANELS: panel(s, *p, LEVEL[f])
    panel(s, *LANDING, LEVEL[f])


def columns(s, f):
    for i, x in enumerate(COLS):
        for j, y in enumerate(ROWS):
            if (i, j) not in CORE: column(s, x, y, LEVEL[f], CLEAR, 3 if f < 2 else 2)


def column(s, x, y, z, h, pieces):
    q = POST / 2 - 0.05
    s.concrete((x, y, z + h / 2), (POST, POST, h), pieces=pieces, bars=[((x + a * q, y + b * q, z), (x + a * q, y + b * q, z + h)) for a in (-1, 1) for b in (-1, 1)], joint=1.3)


def core(s, f):
    """Walls of the stairs and of the lift next to them; above the last floor only what had been cast."""
    z0, z1 = (LEVEL[f] - SLAB if f else -0.06), LEVEL[f] + CLEAR
    top = f == FLOORS
    lines = [z0, LEVEL[f] + 2.2, z1]
    def wall(m, xs, holes=(), zs=None):
        zs = zs or [z0, z1]
        bars = [(q, z0 + 0.3 + 0.6 * i) for i in range(5) for q in (-0.06, 0.06)]
        grid_wall(s, "concrete", m, xs, zs, 0.2, holes, "concrete", "concrete", 0.34, joint=1.3, bars=bars, edge="concrete")
    wall(place(-2.54, 0, 0, -90), [-5.98, -3.37, -0.76])
    if not top or f == FLOORS: wall(place(0, 0.86), [-2.44, -2.2, -1.2, 0.2], [(1, 0)], lines)
    if top: return
    wall(place(0.3, 0, 0, -90), [-5.98, -3.37, -0.76])
    wall(place(0, 5.88, 0, 180), [-0.2, 0.62, 1.62, 2.44], [(1, 1)], [z0, LEVEL[f] + 1.95, LEVEL[f] + 2.65, z1])  # light for the stairs
    wall(place(0, 0.86), [0.4, 0.92, 1.92, 2.44], [(1, 0)], lines)
    wall(place(2.54, 0, 0, 90), [0.76, 3.3])
    wall(place(0, 3.2, 0, 180), [-2.44, -0.4])
    if f in (1, 2, 4, 5, 7):  # boards across the empty shaft, or what is left of them
        for i in range(2 if f != 4 else 1): s.timber("wood_raw", (1.42 + s.rng.uniform(-0.05, 0.05), 0.74, LEVEL[f] + 0.5 + i * 0.5), (1.5, 0.03, 0.15), pieces=1, joint=0.7)


def stairs(s, f):
    z = LEVEL[f]
    steps(s, place(-1.79, 2.3, z))
    s.concrete((-1.12, 5.165, z + STOREY / 2 - 0.09), (2.638, 1.228, 0.18), pieces=2, joint=1.3)
    steps(s, place(-0.45, 4.55, z + STOREY / 2, 180))
    s.solid("wood", lambda k: hand_rail(k, (-1.12, 2.34, z), (-1.12, 4.5, z + 1.35)), 1, joint=0.7)


def hand_rail(k, a, b, lift=0.95):
    """Two posts and a board, nailed together in a minute."""
    a, b = Vector(a), Vector(b)
    for t in (0.08, 0.92):
        p = a.lerp(b, t); k.box("wood_raw", (p.x, p.y, p.z + lift / 2 + 0.05), (0.05, 0.05, lift))
    for h in (0.5, lift): bar(k, "wood_raw", a + Vector((0, 0, h + 0.06)), b + Vector((0, 0, h + 0.06)), 0.028, 0.12)


def steps(s, m, count=9, rise=0.15, run=0.25, w=1.26):
    """Flight that goes up towards +Y; one more rise leads onto the landing. Broken across it is still a ramp to walk on."""
    slope = math.hypot(count * run, count * rise); tilt = m @ rot(math.degrees(math.atan2(rise, run)), "X")
    def draw(k):
        k.box("concrete", (0, slope / 2, -0.062), (w, slope, 0.12), tilt)
        for i in range(count):
            y, z, e = i * run, i * rise, 0.001
            f, g = [[m @ Vector((x, *p)) for p in ((y + e, z + 0.002), (y + run - e, z + rise - 0.001), (y + e, z + rise))] for x in (-w / 2, w / 2)]
            uv = [(0, 0), (0.1, 0.1), (0, 0.1)]
            k.quad("concrete", g, uv); k.quad("concrete", f[::-1], uv)
            for a, b in ((1, 2), (2, 0), (0, 1)):
                deep = 0.12 if a == 1 else 0.07
                k.quad("concrete", [f[a], g[a], g[b], f[b]], [(0, i * 0.2), (w / 2.08, i * 0.2), (w / 2.08, i * 0.2 + deep), (0, i * 0.2 + deep)])
    cast(s, draw, [(0, (i + 0.5) / 4 * count * run, (i + 0.5) / 4 * count * rise) for i in range(4)], [((x, 0, -0.08), (x, count * run, count * rise - 0.08)) for x in (-0.4, 0, 0.4)], 1.3, m)


# ---------------------------------------------------------------- walls between the columns

def bay(side, i):
    """Middle of a gap between two columns, seen from outside, and how many half bricks it is wide."""
    if side in "fb":
        x, w = (COLS[i] + COLS[i + 1]) / 2, COLS[i + 1] - COLS[i] - POST
        return (place(x, ROWS[0]) if side == "f" else place(x, ROWS[2], 0, 180)), round(w / HALF)
    q = -1 if side == "l" else 1
    return place(q * COLS[-1], (ROWS[i] + ROWS[i + 1]) / 2, 0, 90 * q), round((ROWS[i + 1] - ROWS[i] - POST) / HALF)


def outer_walls(s):
    window, door, wide, low = "window", "door", "wide", "low"
    plan = {
        0: {"f0": wide, "f4": "steps", "l0": low, "l1": low, "b0": low, "b1": low, "b3": None, "b4": low, "r1": low},
        1: {"f0": window, "f1": door, "f2": wide, "f3": door, "f4": window, "l0": window, "l1": window, "r0": window, "r1": window, "b0": window, "b1": window, "b3": window, "b4": window},
        2: {"f0": window, "f1": door, "f2": wide, "f3": door, "f4": window, "l0": window, "l1": window, "r0": window, "r1": window, "b0": window, "b1": window, "b3": window, "b4": window},
        3: {"f0": window, "f1": door, "f2": "sill", "l0": window, "l1": window, "b0": window, "b1": "steps", "b4": "sill"},
        4: {"f0": "steps", "l0": "sill", "b4": "few"},
        5: {"r1": "few"},
    }
    for f, walls in plan.items():
        s.cluster = 5 + f // 2
        for key, kind in walls.items():
            if kind: outer_wall(s, f, key, kind)


def outer_wall(s, f, key, kind):
    m, cols = bay(key[0], int(key[1])); m = m @ T4((0, 0, LEVEL[f]))
    mid = cols // 2
    faced = f == 1 or f == 0 or f == 2 and key in ("f0", "f1", "l0", "l1", "b3", "b4")  # the bricklayers came from the left
    skin = "brick" if faced else "block"
    holes = {
        "window": [(mid - 5, 10, 11, 20)], "door": [(mid - 9, 6, 0, 29), (mid - 3, 10, 11, 18)], "wide": [(mid - 11, 22, 7, 24)], "low": [(mid - 5, 10, 24, 8)],
        "sill": [(mid - 5, 10, 11, 20), (mid + 5, cols - mid - 5, 20, 11)], "steps": [], "few": [],
    }[kind]
    if kind in ("steps", "few"):  # laid as far as the bricks went, in steps
        top = (26, 18, 12, 6) if kind == "steps" else (8, 4)
        edges = [round(cols * i / len(top)) for i in range(len(top) + 1)]
        for a, b, rows in zip(edges, edges[1:], top): s.masonry(m, a * HALF - cols * HALF / 2, 0, b - a, rows, WALL, 1.3, inside="block", outside=skin)
        return
    rows = BRICK if kind != "sill" else 31
    brick_wall(s, m, cols * HALF, rows * COURSE, WALL, holes, 1.25, skin, "block", wide=15, tall=30)
    for a, k, z, rise in holes:
        if kind == "sill": break
        x, w, head = (a + k / 2) * HALF - cols * HALF / 2, k * HALF, (z + rise) * COURSE
        if kind != "door" or a == mid - 9:
            across = w + (10 * HALF if kind == "door" else 0); x0 = x + (across - w) / 2
            s.concrete((x0, -WALL / 2 - 0.015, head + 0.1), (across + 0.4, 0.05, 0.2), m, pieces=2, joint=0.9)
        if f == 1 and key in ("f0", "f1", "l0", "l1", "f2") or f == 2 and key == "l1":  # the first windows had come
            steel_window(s, m @ T4((x, 0.02, (z + rise / 2) * COURSE)), w - 0.012, rise * COURSE - 0.012, 3 if kind == "wide" else (1 if rise > 25 else 2), 1, glass=0.66, surface="paint_white", pieces=2, bar_w=0.07)


# ---------------------------------------------------------------- what the builders left

def rails(s):
    """Boards along the edges against falling, less of them the higher one gets."""
    for f in range(1, FLOORS + 1):
        s.cluster = 8 + f // 3
        xs = [-10.45, -7.0, -3.5, 0.0, 3.5, 7.0, 10.45]
        for i, (a, b) in enumerate(zip(xs, xs[1:])):
            if s.rng.random() < 0.8 - 0.05 * f: edge_rail(s, (a + 0.05, FRONT + 0.06, LEVEL[f]), (b - 0.05, FRONT + 0.06, LEVEL[f]))
        if f < 4: continue
        for q in (-1, 1):
            for a, b in ((-6.3, -2.2), (-2.1, 1.9), (2.0, 5.9)):
                if s.rng.random() < 0.62: edge_rail(s, (q * 10.44, a, LEVEL[f]), (q * 10.44, b, LEVEL[f]))


def edge_rail(s, a, b):
    a, b = Vector(a), Vector(b); wood = "wood_raw" if s.rng.random() < 0.25 else "wood_old"
    def draw(k):
        for t in (0.04, 0.5, 0.96):
            p = a.lerp(b, t); k.box(wood, (p.x, p.y, p.z + 0.54), (0.06, 0.06, 1.08))
        inward = Vector((0, 0.045, 0)) if abs(a.y - b.y) < 0.1 else Vector((-0.045 if a.x > 0 else 0.045, 0, 0))
        for h in (0.55, 1.0):
            if s.rng.random() < 0.92: bar(k, wood, a + inward + Vector((0, 0, h + s.rng.uniform(-0.05, 0.05))), b + inward + Vector((0, 0, h + s.rng.uniform(-0.05, 0.05))), 0.03, 0.13)
    s.solid("wood", draw, 2, joint=0.7, seeds=along(a + Vector((0, 0, 0.6)), b + Vector((0, 0, 0.6)), 2))


def clutter(s):
    """Blocks on pallets, partitions that were begun, buckets, a trestle: what one meets on the way up."""
    s.inside = True
    for f, x, y, turn, lots in ((0, 6.0, -2.6, 8, 8), (0, 8.0, 3.2, 84, 6), (3, 4.6, -3.4, 4, 8), (4, -6.8, -2.0, 12, 5), (4, 7.9, 2.6, 88, 8), (5, 5.6, 3.0, -6, 3)):
        if f >= FLOORS: continue
        s.cluster = 12 + f // 3
        m = place(x, y, LEVEL[f], turn)
        for q in (-1, 1): s.timber("wood_old", (0, q * 0.38, 0.05), (1.2, 0.1, 0.1), m, pieces=1)
        spots = [((i - 0.5) * 0.6, (j - 0.5) * 0.5, 0.25 + n * 0.3) for n in range(3) for i in range(2) for j in range(2)][:lots]
        blocks(s, "brick", "block", spots, (0.6, 0.5, 0.3), m, 0.8)
    s.cluster = 12
    for f, x, y0, cols, rows in ((1, -6.32, -2.0, 20, 36), (1, 6.32, 0.9 - 2.6, 20, 30), (2, -6.32, -2.0, 20, 14)):
        m = place(x, (y0 * 2 + cols * HALF) / 2 - 0.9, LEVEL[f], 90)
        s.masonry(m, -cols * HALF / 2, 0, cols, rows, 0.12, 1.1, inside="block", outside="block")
    for f, x, y, deg in ((1, 3.6, -3.2, 10), (3, -4.0, -2.6, 80), (4, 3.6, 3.6, -20)):  # trestles of a bricklayer
        if f >= FLOORS: continue
        m = place(x, y, LEVEL[f], deg)
        def draw(k):
            for q in (-1, 1):
                for p in (-1, 1): bar(k, "wood_raw", (q * 0.8, p * 0.36, 0.0), (q * 0.8, p * 0.12, 0.9), 0.06, 0.06, m=m)
                k.box("wood_raw", (q * 0.8, 0, 0.92), (0.08, 0.5, 0.07), m)
            for i in range(3): k.box("wood_raw", (0, (i - 1) * 0.18, 0.976), (2.1, 0.17, 0.035), m)
        s.solid("wood", draw, 3, joint=0.6)
    for f, x, y in ((1, 5.0, -3.6), (3, -5.0, -3.4), (5, 4.4, 1.8), (7, -4.0, -3.0)):
        if f >= FLOORS: continue
        s.cluster = 12 + f // 3
        s.solid("metal", lambda k: k.lathe("zinc", [(0, 0), (0.12, 0), (0.16, 0.28), (0.145, 0.28), (0.11, 0.02), (0, 0.02)], 9, (x, y, LEVEL[f])), 1, 0.2)
    s.inside = False


def shuttering(s):
    """The last slab still lies on its props in one corner: beams, boards, steel posts."""
    z = LEVEL[FLOORS] - SLAB
    for x in (4.9, 6.9, 8.9):
        s.timber("paint_yellow", (x, -3.6, z - 0.12), (0.09, 4.9, 0.2), pieces=2, joint=0.7)
        for y in (-5.7, -3.4, -1.6): s.solid("metal", lambda k: prop(k, (x, y, LEVEL[FLOORS - 1]), CLEAR - 0.22), 1, 0.35, 0.7)
    for i in range(4): s.timber("wood_old", (6.95, -5.55 + i * 1.22, z - 0.011), (4.9, 1.2, 0.02), pieces=2, joint=0.7)


def prop(k, foot, h):
    """Telescopic post: thick below, thin above, a plate at each end, the pin between them."""
    x, y, z = foot
    k.tube("paint_red", [Vector((x, y, z + 0.01)), Vector((x, y, z + h * 0.6))], 0.035, 5, end="paint_red")
    k.tube("rust", [Vector((x, y, z + h * 0.6 + 0.001)), Vector((x, y, z + h - 0.01))], 0.024, 5, end="rust")
    k.box("rust", (x, y, z + 0.006), (0.14, 0.14, 0.012)); k.box("rust", (x, y, z + h - 0.006), (0.14, 0.14, 0.012))
    k.box("rust", (x, y, z + h * 0.6 - 0.03), (0.17, 0.025, 0.05))


def cage(k, x, y, z, h, w=0.3, bent=0.0):
    """Reinforcement of a column to come: four bars and their hoops."""
    lean = Vector((bent, bent * 0.6, 0))
    for a in (-1, 1):
        for b in (-1, 1): pipe(k, "rust", [Vector((x + a * w / 2, y + b * w / 2, z - 0.02)), Vector((x + a * w / 2, y + b * w / 2, z + h * 0.5)) + lean * 0.3, Vector((x + a * w / 2, y + b * w / 2, z + h * (0.91 - 0.06 * a - 0.03 * b))) + lean], 0.014, 4)
    for i in range(max(1, round(h / 0.45))):
        c = Vector((x, y, z + 0.15 + i * 0.42)) + lean * ((0.15 + i * 0.42) / h) ** 1.6
        for a, b in ((-1, 0), (1, 0)): k.box("rust", (c.x + a * w / 2, c.y, c.z), (0.012, w + 0.03, 0.012))
        for b in (-1, 1): k.box("rust", (c.x, c.y + b * w / 2, c.z + 0.012), (w + 0.03, 0.012, 0.012))


def top_deck(s):
    """Where the work stopped: cages of the next columns, two of them in their moulds, a pack of bars, a bucket for concrete."""
    z = LEVEL[FLOORS]
    cast_, mould = {(0, 0), (1, 0), (0, 1)}, {(4, 0), (5, 0)}
    for i, x in enumerate(COLS):
        for j, y in enumerate(ROWS):
            if (i, j) in CORE: continue
            if (i, j) in cast_:
                column(s, x, y, z, 2.7, 2)
                s.solid("metal", lambda k: cage(k, x, y, z + 2.7, 0.8, bent=0.1 * (i - 1)), 1, 0.5)
            elif (i, j) in mould:
                mould_box(s, x, y, z)
            else:
                s.solid("metal", lambda k: cage(k, x, y, z, 2.6 if (i + j) % 2 else 0.95, bent=s.rng.uniform(-0.25, 0.25)), 1, 0.5)
    up = z + CLEAR
    for x, y, n, along_y in ((-2.54, 3.35, 9, True), (-1.75, 0.86, 2, False)):  # bars of the core
        def draw(k):
            k.box("rust", (x, y, up + 0.008), (0.03, n * 0.52, 0.016) if along_y else (n * 0.52, 0.03, 0.016))
            for i in range(n):
                t = (i - (n - 1) / 2) * 0.52; p = Vector((x + (0 if along_y else t), y + (t if along_y else 0), up - 0.02))
                pipe(k, "rust", [p, p + Vector((s.rng.uniform(-0.05, 0.05), s.rng.uniform(-0.05, 0.05), 0.45)), p + Vector((s.rng.uniform(-0.2, 0.2), s.rng.uniform(-0.2, 0.2), 0.8))], 0.013, 4)
        s.solid("metal", draw, n, 0.8, 0.8, seeds=[Vector((x + (0 if along_y else (i - (n - 1) / 2) * 0.52), y + ((i - (n - 1) / 2) * 0.52 if along_y else 0), up)) for i in range(n)])
    m = place(4.2, 1.6, z, 12)  # bars in a bundle, on two timbers
    for q in (-1, 1): s.timber("wood_old", (q * 1.6, 0, 0.05), (0.1, 0.7, 0.1), m, pieces=1)
    for i in range(3): s.solid("metal", lambda k: [k.tube("rust", [m @ Vector((-2.7 + s.rng.uniform(-0.2, 0.2), (i - 1) * 0.2 + dy, 0.13 + dz)), m @ Vector((2.7 + s.rng.uniform(-0.2, 0.2), (i - 1) * 0.2 + dy * 1.4, 0.13 + dz))], 0.03, 4, end="rust") for dy, dz in ((-0.05, 0), (0.05, 0), (0, 0.055))], 2, 1.0, 0.6, seeds=along(m @ Vector((-2.7, 0, 0.1)), m @ Vector((2.7, 0, 0.1)), 2))
    bucket(s, place(7.6, 2.2, z, 30), 3 if FLOORS == 8 else 1)
    for i in range(4): s.solid("wood", lambda k: k.box("paint_yellow", (0, 0, 0.04 + i * 0.061), (2.44, 1.22, 0.06), place(-6.6 + 0.04 * i, 2.6, z, 4 + i * 1.5)), 2, joint=0.6)


def mould_box(s, x, y, z):
    """Column in its steel mould, stayed by two raking props."""
    h = 2.8
    def draw(k):
        for q in range(4):
            m = place(x, y, z, 90 * q)
            k.box("paint_blue", (0, -0.24, h / 2), (0.5, 0.05, h), m)
            for i in range(5): k.box("paint_red" if i % 2 else "paint_blue", (0, -0.295, 0.25 + i * 0.57), (0.62, 0.06, 0.08), m)
    s.solid("metal", draw, 2, 0.5, 1.0, seeds=[Vector((x, y, z + h * t)) for t in (0.25, 0.75)])
    for a, b in ((0, -1), (-1, 0)) if x > 8 else ((0, 1), (-1, 0)):
        a = -a if x < 0 else a
        s.solid("metal", lambda k: k.tube("rust", [Vector((x + a * 0.3, y - b * 0.3 if b < 0 else y + 0.3 * b, z + 2.1)), Vector((x + a * 1.6, y + (1.6 if b else 0), z + 0.03))], 0.03, 5, end="rust"), 1, 0.5, 0.7)


def bucket(s, m, pieces=3):
    """Skip that the crane brought concrete up in."""
    def draw(k):
        rings = [(0.18, 0.12), (0.18, 0.3), (0.62, 0.95), (0.62, 1.35)]
        k.lathe("rust", [(0, rings[0][1])] + rings + [(0.58, 1.35), (0.58, 0.97), (0.14, 0.32), (0, 0.32)], 8, m=m)
        for q in range(4): bar(k, "crane_yellow", (0.62 * math.cos(q * 1.57 + 0.8), 0.62 * math.sin(q * 1.57 + 0.8), 0.0), (0.62 * math.cos(q * 1.57 + 0.8), 0.62 * math.sin(q * 1.57 + 0.8), 1.2), 0.06, 0.06, (1, 0, 0), m)
        for q in (-1, 1): bar(k, "crane_yellow", (q * 0.6, 0, 1.3), (0, 0, 2.0), 0.05, 0.05, (0, 1, 0), m)
    s.solid("metal", draw, pieces, 0.3, 0.6)


ALL = {"site_tower": tower, "site_frame": frame}
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ALL[name]().save(f"{out}/{name}")
