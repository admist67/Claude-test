"""Small brick buildings of the brickworks' yard: garage, transformer booth, gatehouse. Built by
factory_yard.py. The rooms are drawn from near only, see Structure.inside."""
import math
from mathutils import Vector
from factory_gear import insulator
from factory_machines import louvres, tyre
from factory_steel import *
from fracture import COURSE, HALF, Structure
from parts import brick_wall, stool, table

THICK = 0.25


# ---------------------------------------------------------------- shared parts

def box_of_walls(s, cols, deep, rows, holes, density, brick="brick", inside="brick"):
    """Four walls round a room of `deep` half bricks, each a cluster of its own. holes: for front,
    back, left, right as brick_wall() wants them. Returns the size over all."""
    long, wide = cols * HALF, deep * HALF + 2 * THICK
    spots = ((0, -wide / 2 + THICK / 2, 0, cols), (0, wide / 2 - THICK / 2, 180, cols), (-long / 2 + THICK / 2, 0, -90, deep), (long / 2 - THICK / 2, 0, 90, deep))
    for i, (x, y, yaw, count) in enumerate(spots):
        s.cluster = i + 1
        brick_wall(s, place(x, y, 0, yaw), count * HALF, rows * COURSE, THICK, holes[i], density, outside=brick, inside=inside)
    s.cluster = 0
    return long, wide


def lintel(s, m, width, high, z):
    """Concrete beam that fills the top of an opening."""
    s.solid("concrete", lambda k: k.box("concrete", (0, 0, z - high / 2), (width - 0.004, THICK - 0.01, high - 0.004), m, masonry=True), max(2, round(width)))


def flat_roof(s, long, wide, z, thick, slabs, pieces, over=0.18):
    """Concrete slabs side by side, tarred on top."""
    w = (long + 2 * over) / slabs
    for i in range(slabs):
        def draw(k):
            k.box("concrete", (-long / 2 - over + (i + 0.5) * w, 0, z + thick / 2), (w, wide + 2 * over, thick), masonry=True)
            k.mats[5] = "bitumen"
        s.solid("concrete", draw, pieces, 1.0, 1.2)


def leaf(s, m, w, h, paint, side=1, pieces=3, blades=0):
    """Steel leaf of a gate: hinges at the origin of m, goes off along X * side, faces -Y. With
    louvre blades in the upper part if asked."""
    def draw(k):
        k.box(paint, (side * w / 2, 0, h / 2), (w, 0.03, h), m, masonry=True)
        for x in (0.05, w - 0.05): k.box(paint, (side * x, -0.024, h / 2), (0.07, 0.03, h - 0.02), m)
        for z in (0.06, h * 0.52, h - 0.06): k.box(paint, (side * w / 2, -0.022, z), (w - 0.17, 0.026, 0.07), m)
        k.box(paint, (side * (w - 0.12), -0.045, h * 0.46), (0.05, 0.06, 0.2), m)
    steel(s, draw, pieces, 0.7)
    if blades: steel(s, lambda k: louvres(k, paint, (side * w / 2, -0.022, h * 0.76), w - 0.2, h * 0.38, blades, 0.04, m), 1, 0.4)


def lattice_window(s, m, w, h, panes, surface="steel_dark", depth=0.05, gone=(), pieces=5):
    """Steel sash with upright bars and a pane between each two; `gone` ones are out."""
    step = w / panes
    def sash(k):
        for z in (0.02, h - 0.02): k.box(surface, (0, 0, z), (w, depth, 0.04), m)
        for i in range(panes + 1): k.box(surface, (min(max(-w / 2 + i * step, -w / 2 + 0.02), w / 2 - 0.02), 0, h / 2), (0.04, depth * 0.96, h - 0.08), m)
    steel(s, sash, 2)
    for i in range(panes):
        if i not in gone: s.glass((-w / 2 + (i + 0.5) * step, 0, h / 2), (step - 0.036, 0.006, h - 0.07), m, pieces, 0.6)


# ---------------------------------------------------------------- the garage

def garage(name):
    """Three bays for lorries: brick, a tarred flat roof, steel gates. The middle one stands open."""
    s = Structure(name, 701); c = "cab_blue"; rows = 52
    gates = [(5 + 29 * i, 24, 0, 40) for i in range(3)]
    slits = [(16, 12, 30, 9), (40, 12, 30, 9), (64, 12, 30, 9)]
    long, wide = box_of_walls(s, 92, 46, rows, (gates, slits, [(18, 10, 14, 13)], []), 3.3)
    front, z = -wide / 2 + THICK / 2, rows * COURSE
    for i in range(3):
        x = (i - 1) * 29 * HALF; w = 24 * HALF
        s.cluster = 1
        lintel(s, place(x, front), w, 3 * COURSE, 40 * COURSE)
        for q in (-1, 1):
            turn = ((0, 0), (-104, 62), (0, -7))[i][q > 0]
            leaf(s, place(x + q * (w / 2 - 0.01), front - 0.09, 0.03, turn), w / 2 - 0.014, 36.4 * COURSE + 0.02, c, -q, 4)
        s.cluster = 2
        lattice_window(s, place(-x, wide / 2 - THICK / 2, 30 * COURSE, 180), 12 * HALF, 9 * COURSE, 3, gone=(1,) if i == 0 else ())
    s.cluster = 3
    lattice_window(s, place(-long / 2 + THICK / 2, 0, 14 * COURSE, -90), 10 * HALF, 13 * COURSE, 2)
    steel(s, lambda k: pipe(k, "steel_dark", [(long / 2 - 0.22, -wide / 2 - 0.08, z - 0.02), (long / 2 - 0.22, -wide / 2 - 0.08, 0.3), (long / 2 - 0.22, -wide / 2 - 0.3, 0.12)], 0.055, 6), 4, 0.4)
    s.cluster = 5
    flat_roof(s, long, wide, z, 0.18, 6, 5)
    s.cluster = 0
    s.solid("concrete", lambda k: k.box("concrete", (0, 0, 0.01), (long - 2 * THICK, wide - 2 * THICK, 0.08)), 8)
    s.inside = True; s.cluster = 6
    garage_things(s, long, wide)
    return s


def garage_things(s, long, wide):
    """Boards over the pit in the open bay, a bench with a vice, a rack, tyres and barrels."""
    floor, back = 0.05, wide / 2 - THICK
    s.solid("wood", lambda k: [k.box("wood_old", (0.02 * (i % 3 - 1), -1.7 + i * 0.24, floor + 0.025), (1.15, 0.225, 0.05), jitter=0.004) for i in range(17)], 5, 1.0, 0.5)
    m = place(-3.9, back - 0.42, floor)
    table(s, m, 2.6, 0.75, 0.88)
    s.timber("wood_old", (0, 0.02, 0.28), (2.4, 0.6, 0.03), m, pieces=2, end="wood_old")
    def vice(k):
        k.box("steel_dark", (-0.8, -0.2, 0.93), (0.16, 0.2, 0.1), m); k.box("steel_dark", (-0.8, -0.24, 1.03), (0.2, 0.09, 0.12), m); k.box("steel_dark", (-0.8, -0.38, 1.03), (0.2, 0.07, 0.12), m)
        pipe(k, "steel_dark", [m @ Vector((-0.8, -0.52, 1.0)), m @ Vector((-0.8, -0.1, 1.0))], 0.02, 5); pipe(k, "steel_dark", [m @ Vector((-0.93, -0.51, 1.0)), m @ Vector((-0.67, -0.51, 1.0))], 0.011, 4)
    steel(s, vice)
    for x, y, w, d, h, yaw, paint in ((0.35, 0.05, 0.46, 0.2, 0.2, 12, "cab_blue"), (0.95, 0.12, 0.3, 0.3, 0.16, -20, "steel_dark")): steel(s, lambda k: k.box(paint, (0, 0, h / 2), (w, d, h), m @ place(x, y, 0.88, yaw)), 1, 0.3)
    # Tools on a board behind the bench: spanners from long to short.
    s.timber("wood_old", (0, 0.36, 1.5), (2.2, 0.03, 0.7), m, pieces=3, end="wood_old")
    steel(s, lambda k: [k.box("steel_dark", (-0.85 + i * 0.15, 0.335, 1.62 - i * 0.012), (0.035, 0.02, 0.42 - i * 0.03), m, skip=("+y",)) for i in range(9)] + [k.box("steel_dark", (0.66, 0.335, 1.55), (0.34, 0.02, 0.09), m, skip=("+y",))])
    rack = place(3.9, back - 0.3, floor)
    for x in (-1.1, 0, 1.1): steel(s, lambda k: [k.box("steel_dark", (x, y, 1.0), (0.04, 0.04, 2.0), rack) for y in (-0.21, 0.21)])
    for z in (0.25, 0.9, 1.5, 1.98): steel(s, lambda k: k.box("steel_dark", (0, 0, z), (2.24, 0.46, 0.025), rack), 2, 0.5)
    for x, z, w, h, paint in ((-0.8, 0.27, 0.45, 0.3, "wood_old"), (-0.2, 0.27, 0.3, 0.34, "cab_blue"), (0.6, 0.27, 0.7, 0.22, "wood_old"), (-0.55, 0.92, 0.6, 0.26, "wood_old"), (0.35, 0.92, 0.3, 0.3, "cab_blue"), (0.75, 0.92, 0.3, 0.3, "cab_blue"), (-0.8, 1.52, 0.35, 0.2, "cab_blue"), (0.4, 1.52, 0.8, 0.24, "wood_old")):
        s.solid("wood" if paint == "wood_old" else "metal", lambda k: k.box(paint, (0, 0, h / 2), (w, 0.34, h), rack @ place(x, -0.02, z, s.rng.uniform(-7, 7))), 1, 0.3)
    side = long / 2 - THICK
    for i in range(4): s.solid("wood", lambda k: tyre(k, place(side - 0.62 + 0.04 * (i % 2), 0.6 - 0.03 * i, floor + 0.13 + i * 0.262), 0.5, 0.26, "steel_dark" if i < 2 else "rubber", 11), 2, 0.4)
    s.solid("wood", lambda k: tyre(k, place(side - 0.2, -0.75, floor + 0.485) @ rot(77, "Y"), 0.5, 0.26, "rubber", 11), 2, 0.4)
    line = [(0, 0), (0.29, 0), (0.29, 0.29), (0.305, 0.3), (0.29, 0.31), (0.29, 0.59), (0.305, 0.6), (0.29, 0.61), (0.29, 0.88), (0.26, 0.86), (0, 0.86)]
    for x, y, paint in ((-side + 0.42, 1.9, "cab_blue"), (-side + 0.4, 1.2, "steel_dark"), (-side + 1.06, 2.15, "cab_blue")): steel(s, lambda k: turned(k, paint, line, 11, place(x, y, floor)), 3, 0.12)
    steel(s, lambda k: turned(k, "steel_dark", line, 11, place(-side + 0.36, 0.1, floor + 0.3) @ rot(90, "X")), 3, 0.12)


# ---------------------------------------------------------------- the transformer booth

def substation(name):
    """Transformer booth of white brick. One leaf of the door hangs open and shows the board; behind
    the louvred gate stands the transformer. Three insulators on the roof take the line."""
    s = Structure(name, 711); c = "paint_grey"; rows = 50
    door, gate = (3, 12, 0, 32), (19, 12, 0, 32)
    long, wide = box_of_walls(s, 34, 27, rows, ([door, gate], [(5, 8, 36, 7), (21, 8, 36, 7)], [(9, 9, 34, 9)], [(9, 9, 34, 9)]), 3.2, "brick_white", "brick_white")
    front, z = -wide / 2 + THICK / 2, rows * COURSE
    s.cluster = 1
    for first, count, _, _ in (door, gate):
        x, w = (first + count / 2) * HALF - long / 2, count * HALF
        lintel(s, place(x, front), w, 3 * COURSE, 32 * COURSE)
        for q in (-1, 1):
            turn = (0 if first == 19 else (-112, 8)[q > 0])
            leaf(s, place(x + q * (w / 2 - 0.01), front - 0.09, 0.03, turn), w / 2 - 0.014, 29 * COURSE - 0.04, c, -q, 3, 7 if first == 19 else 0)
    for i, (x, y, yaw, w, h, row) in enumerate(((1.105, wide / 2 - 0.1, 180, 8, 7, 36), (-0.975, wide / 2 - 0.1, 180, 8, 7, 36), (-long / 2 + 0.1, 0, -90, 9, 9, 34), (long / 2 - 0.1, 0, 90, 9, 9, 34))):
        s.cluster = max(2, i + 1)
        steel(s, lambda k: louvres(k, c, (0, 0, h * COURSE / 2), w * HALF - 0.004, h * COURSE - 0.004, h - 1, 0.06, place(x, y, row * COURSE, yaw)), 2, 0.4)
    s.cluster = 5
    flat_roof(s, long, wide, z, 0.16, 2, 6, 0.16)
    top = z + 0.16
    steel(s, lambda k: [rolled(k, "steel_dark", channel(0.08, 0.1), (-1.25, 0, top + 0.2), (1.25, 0, top + 0.2))] + [plate(k, "steel_dark", (x, 0, top + 0.075), (0.09, 0.3, 0.16)) for x in (-1.05, 1.05)], 2)
    for x in (-0.9, 0, 0.9): s.solid("glass", lambda k: insulator(k, (x, -0.04, top + 0.25), 0.36), 1, 0.6)
    s.cluster = 0
    s.solid("concrete", lambda k: k.box("concrete", (0, 0, 0.02), (long - 2 * THICK, wide - 2 * THICK, 0.1)), 5)
    s.inside = True; s.cluster = 6
    transformer(s, (0.98, 0.15, 0.07), c)
    switchboard(s, (-1.25, wide / 2 - THICK - 0.26, 0.07), c)
    return s


def transformer(s, at, c):
    """Oil tank with cooling ribs, a drum of spare oil, insulators and bars up to the roof."""
    x, y, z = at; dark = "steel_dark"
    steel(s, lambda k: [k.box(dark, (x + q * 0.36, y, z + 0.06), (0.1, 1.5, 0.12)) for q in (-1, 1)])
    def tank(k):
        k.box(c, (x, y, z + 0.67), (0.7, 1.15, 1.1)); k.box(c, (x, y, z + 1.245), (0.8, 1.25, 0.05))
        for q in (-1, 1):
            for i in range(7): k.box(c, (x + q * 0.42, y - 0.48 + i * 0.16, z + 0.68), (0.16, 0.035, 0.86))
    steel(s, tank, 5, 0.5)
    steel(s, lambda k: (turned(k, c, [(0, -0.45), (0.15, -0.45), (0.15, 0.45), (0, 0.45)], 9, lying(x + 0.3, y, z + 1.6, "Y")), [k.box(c, (x + 0.3, y + q * 0.25, z + 1.38), (0.05, 0.05, 0.24)) for q in (-1, 1)]), 2, 0.5)
    for i in range(3):
        d = (i - 1) * 0.36
        s.solid("glass", lambda k: insulator(k, (x - 0.18, y + d, z + 1.27), 0.4, 0.08), 1, 0.6)
        steel(s, lambda k: pipe(k, dark, [(x - 0.18, y + d, z + 1.6), (x - 0.18, y + d, z + 2.5), (x - 0.18 - 0.25 * (i - 1), y + d * 0.4, 3.76)], 0.014, 4))


def switchboard(s, at, c):
    """Cabinet with levers and round dials on its face."""
    m = place(*at)
    steel(s, lambda k: k.box(c, (0, 0, 0.95), (1.15, 0.46, 1.9), m, masonry=True), 4, 0.35)
    def face(k):
        for i in range(3):
            x = (i - 1) * 0.34
            turned(k, "lens", [(0, 0), (0.085, 0), (0.085, 0.02), (0, 0.02)], 9, m @ T4((x, -0.23, 1.55)) @ rot(90, "X"))
            k.box("steel_dark", (x, -0.25, 1.0), (0.1, 0.05, 0.3), m); k.box("steel_dark", (x, -0.3, 1.08 - 0.1 * (i == 1)), (0.03, 0.12, 0.03), m)
        k.box("steel_dark", (0, -0.235, 0.36), (0.95, 0.012, 0.5), m)
    steel(s, face)


# ---------------------------------------------------------------- the gatehouse

def checkpoint(name):
    """Gatehouse beside the road. The way in runs along X at the back (+Y), past a turnstile; the
    guard sat at the front behind glass, with a view of the road (-Y) and of who came through."""
    s = Structure(name, 721); c = "paint_white"; rows, low = 36, 12; cols, deep = 38, 27; sill, eave = low * COURSE, 34 * COURSE
    way_in = 12  # half bricks from the back wall: the end walls are open there
    long, wide = box_of_walls(s, cols, deep, rows, ([(0, cols, low, rows - low)], [], [(0, way_in, 0, rows), (way_in, deep - way_in, low, rows - low)], [(deep - way_in, way_in, 0, rows), (0, deep - way_in, low, rows - low)]), 4.2, inside="plaster_white")
    front, glass_high = -wide / 2 + THICK / 2, eave - sill - 0.02
    y0, y1 = -wide / 2 + THICK, wide / 2 - THICK; split = y1 - way_in * HALF
    s.cluster = 1
    for i in range(2): lattice_window(s, place((i - 0.5) * (long - 0.2) / 2, front, sill + 0.01), (long - 0.2) / 2 - 0.01, glass_high, 2, c, 0.07, (1,) if i == 1 else (), 6)
    for q in (-1, 1):
        s.cluster = 3 + (q > 0); x = q * (long / 2 - THICK / 2)
        steel(s, lambda k: plate(k, c, (x, front, (sill + eave) / 2), (0.16, 0.16, eave - sill)), 2)
        lattice_window(s, place(x, (front + 0.08 + split - 0.06) / 2, sill + 0.01, 90), split - front - 0.16, glass_high, 2, c, 0.07, (), 6)
        for y in (split, y1 - 0.05): steel(s, lambda k: plate(k, c, (x, y, eave / 2), (0.1, 0.1, eave)), 2)
        gate_door(s, place(x, y1 - 0.105, 0.06, q * -90 + (74 if q < 0 else -128)), way_in * HALF - 0.17, eave - 0.12, c)
    s.cluster = 5
    for y, deep_ in ((front, 0.2), (split, 0.1)): s.timber(c, (0, y, eave + 0.075), (long, deep_, 0.146), pieces=5, end=c)
    for x in (-1, 1):
        for a, b in ((front + 0.13, split - 0.105), (split + 0.055, y1 - 0.015)):
            s.timber(c, (x * (long / 2 - THICK / 2), (a + b) / 2, eave + 0.075), (0.2, b - a, 0.146), pieces=2, end=c)
    flat_roof(s, long, wide, rows * COURSE, 0.15, 3, 4, 0.3)
    s.cluster = 0
    s.solid("concrete", lambda k: k.box("concrete", (0, 0, 0.0), (long + 0.02, y1 - y0, 0.12)), 6)
    s.inside = True; s.cluster = 6
    # Boards and a low pane part the guard from the way in; his own door is at +X.
    for i in range(3): s.timber(c, (-1.72 + i * 1.12, split, 0.5), (1.1, 0.05, 0.86), pieces=2, end=c)
    lattice_window(s, place(-0.6, split, 0.94), 3.34, eave - 0.94, 3, c, 0.05, (1,), 5)
    turnstile(s, (0.1, split + 0.24, 0.06), y1)
    m = place(-0.75, front + 0.62, 0.06)
    table(s, m, 1.7, 0.7, 0.76); stool(s, place(-0.7, front + 1.3, 0.06, 14), back=True)
    steel(s, lambda k: (k.box("rubber", (0.5, 0.05, 0.8), (0.2, 0.22, 0.08), m, jitter=0.01), k.box("rubber", (0.5, 0.05, 0.875), (0.06, 0.26, 0.05), m)), 1, 0.4)
    for i in range(3): s.timber("wood_old", (long / 2 - THICK - 0.35, front + 0.55, 0.35 + i * 0.32), (0.5, 0.75, 0.025), pieces=1, end="wood_old")
    for y in (0.16, 0.95): s.timber("wood_old", (long / 2 - THICK - 0.35, front + y, 0.53), (0.5, 0.03, 0.94), pieces=1, end="wood_old")
    return s


def gate_door(s, m, w, h, paint):
    """Wooden door with a pane in its upper half; hinges at the origin of m, goes off along X."""
    s.solid("wood", lambda k: [k.box(paint, (w / 2, 0, h * 0.21), (w, 0.04, h * 0.42), m)] + [k.box(paint, (x, 0, h * 0.71), (0.09, 0.04, h * 0.58), m) for x in (0.045, w - 0.045)] + [k.box(paint, (w / 2, 0, h - 0.05), (w - 0.18, 0.04, 0.1), m)], 4)
    s.glass((w / 2, 0, h * 0.71 - 0.05), (w - 0.17, 0.006, h * 0.58 - 0.09), m, 6, 0.6)


def turnstile(s, at, wall):
    """Post with three arms at the height of the hip, a rail that closes the rest of the way."""
    x, y, z = at; dark = "steel_dark"
    steel(s, lambda k: turned(k, dark, [(0, 0), (0.13, 0), (0.13, 0.03), (0.06, 0.05), (0.06, 0.86), (0.1, 0.88), (0.1, 1.0), (0, 1.03)], 9, T4((x, y, z))), 2, 0.4)
    steel(s, lambda k: [pipe(k, dark, [(x, y, z + 0.94), (x + math.cos(a) * 0.62, y + math.sin(a) * 0.62, z + 0.94)], 0.022, 6) for a in (1.35, 1.35 + math.tau / 3, 1.35 + math.tau * 2 / 3)], 3)
    steel(s, lambda k: [pipe(k, dark, [(x - 0.45, wall - 0.36, z), (x - 0.45, wall - 0.36, z + 1.0), (x + 0.45, wall - 0.36, z + 1.0), (x + 0.45, wall - 0.36, z)], 0.024, 5), bar(k, dark, (x - 0.44, wall - 0.36, z + 0.55), (x + 0.44, wall - 0.36, z + 0.55), 0.03, 0.03)], 2)
