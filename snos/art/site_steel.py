"""Steel of the building site: python site_steel.py OUT_DIR [name ...]
The tower crane, the hoist next to the house and the scaffold before the brick wing.
Units are metres, Z up; the jib of the crane points to +X, fronts look to -Y."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from kit import place
from fracture import Structure
from factory_steel import *

YELLOW, DARK = "crane_yellow", "steel_dark"
#: Lines of the crane: top of the mast, underside of the jib, tip of the tower head.
MAST, JIB, HEAD, REACH = 30.6, 32.1, 37.6, 28.0


def mast(s, half, z0, bays, high, leg, brace, surface, flip=0):
    """Square lattice mast: a leg per corner and bay, a zigzag on every side."""
    side = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for i in range(bays):
        a, b = z0 + i * high, z0 + (i + 1) * high - 0.002
        for x, y in side: steel(s, lambda k: k.box(surface, (x * half, y * half, (a + b) / 2), (leg, leg, b - a), masonry=True), 1, 0.35)
        for n in range(4):
            p, q = [Vector((c[0] * half, c[1] * half, 0)) for c in (side[n], side[(n + 1) % 4])]
            if (i + n + flip) % 2: p, q = q, p
            cut = (q - p).normalized() * (leg / 2 + 0.001)
            out = (q - p).cross(UP).normalized()
            mid = a + high / 2
            def draw(k):
                bar(k, surface, p + cut + UP * (a + 0.05), q - cut + UP * mid, brace, brace, out)
                bar(k, surface, q - cut + UP * (mid + brace), p + cut + UP * (b - 0.05), brace, brace, out)
                bar(k, surface, p + cut + UP * (b - brace / 2 - 0.12), q - cut + UP * (b - brace / 2 - 0.12), brace, brace, out)
            steel(s, draw, 1, 0.4)


def tower_crane(name):
    """Tower crane that was left with a slab on its hook: the ballast keeps it upright as long as all legs stand."""
    s = Structure(name, 821); s.fine = False; s.mast = True
    crane_foot(s)
    mast(s, 0.74, 0.92, 12, (MAST - 0.92) / 12, 0.15, 0.075, YELLOW)
    s.cluster = 1
    rungs(s, (0.0, 0.5, 1.0), (0.0, 0.5, MAST - 0.02), 8)
    for z in (0.92 + 4 * 2.4733, 0.92 + 8 * 2.4733): steel(s, lambda k: plate(k, DARK, (0, -0.22, z - 0.05), (1.32, 0.86, 0.04)), 1, 0.4)
    steel(s, lambda k: plate(k, DARK, (0, 0.74, 15.2), (0.5, 0.05, 0.5)))
    s.cluster = 2
    crane_top(s)
    s.cluster = 3
    jib(s)
    s.cluster = 4
    counter_jib(s)
    s.cluster = 5
    load(s, 14.0)
    return finish(s)


def rungs(s, a, b, n):
    """A long ladder out of n lengths."""
    a, b = Vector(a), Vector(b)
    for i in range(n): ladder(s, DARK, a.lerp(b, i / n), a.lerp(b, (i + 1) / n), 0.42, 0.4)


def crane_foot(s):
    """Cross of heavy beams on a cast slab, with blocks of concrete piled round the mast."""
    for x in (-1, 1):
        for y in (-1, 1): s.concrete((x * 1.4, y * 1.4, 0.05), (2.79, 2.79, 0.38), pieces=2, joint=1.2)
    for turn in (0, 1):
        for q in (-1, 1):
            m = rot(45 + 90 * turn + (180 if q < 0 else 0), "Z")
            steel(s, lambda k: plate(k, YELLOW, (1.75, 0, 0.45), (2.9, 0.34, 0.42), m), 2, 0.4)
            steel(s, lambda k: turned(k, DARK, [(0, 0), (0.2, 0), (0.2, 0.06), (0.09, 0.08), (0.09, 0.2), (0, 0.2)], 8, m @ T4((3.0, 0, 0.24)) @ T4((0, 0, 0))))
    steel(s, lambda k: plate(k, YELLOW, (0, 0, 0.79), (1.85, 1.85, 0.24)), 4, 0.35)
    steel(s, lambda k: plate(k, YELLOW, (0, 0, 0.45), (0.58, 0.58, 0.42)), 1, 0.4)
    for q in range(4):
        m = rot(90 * q, "Z")
        for i in range(3 if q != 1 else 2):
            for p in (-1, 1): s.concrete((p * 0.62, -1.62, 0.92 + i * 0.52), (1.2 if i else 1.2, 0.95, 0.5), m @ rot(s.rng.uniform(-1, 1), "Z"), pieces=1, joint=0.3)
        for p in (-1, 1): steel(s, lambda k: plate(k, DARK, (p * 0.62, -1.62, 0.65), (0.14, 0.95, 0.04), m))
    # the control box and its cable
    steel(s, lambda k: (k.box("paint_grey", (2.5, -0.6, 0.84), (0.7, 0.36, 1.1)), k.box(DARK, (2.5, -0.6, 0.27), (0.62, 0.3, 0.05))), 2, 0.3)


def crane_top(s):
    """Slewing ring, the head with its four legs, and the driver's cabin at its side."""
    steel(s, lambda k: turned(k, DARK, [(0, 0), (1.12, 0), (1.12, 0.16), (0.98, 0.2), (0.98, 0.42), (1.08, 0.46), (1.08, 0.6), (0, 0.6)], 14, T4((0, 0, MAST))), 3, 0.35)
    steel(s, lambda k: plate(k, YELLOW, (0, 0, MAST + 0.72), (2.0, 2.0, 0.22)), 2, 0.4)
    z0 = MAST + 0.84
    corner = lambda x, y, z: Vector((x, y, 0)) * (0.8 - 0.62 * (z - z0) / (HEAD - z0)) + UP * z
    side = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for a, b in ((z0, (z0 + HEAD) / 2), ((z0 + HEAD) / 2, HEAD)):
        for x, y in side: steel(s, lambda k: bar(k, YELLOW, corner(x, y, a), corner(x, y, b - 0.002), 0.13, 0.13, (0, 1, 0)), 1, 0.35)
        for n in range(4):
            p, q = side[n], side[(n + 1) % 4]
            lattice(s, YELLOW, ((corner(*p, a + 0.1), corner(*p, b)), (corner(*q, a + 0.1), corner(*q, b))), 2, 0.075, 0.06, 2)
    steel(s, lambda k: (plate(k, YELLOW, (0, 0, HEAD + 0.06), (0.52, 0.52, 0.12)), turned(k, DARK, [(0, -0.3), (0.2, -0.3), (0.2, 0.3), (0, 0.3)], 8, lying(0, 0, HEAD + 0.28, "Y"))), 1, 0.6)
    steel(s, lambda k: (k.box(DARK, (0, 0.14, HEAD + 0.62), (0.03, 0.03, 0.6)), turned(k, "fuel_red", [(0, 0), (0.08, 0), (0.08, 0.14), (0, 0.18)], 7, T4((0, 0.14, HEAD + 0.92)))))
    rungs(s, (-0.66, 0, z0), (-0.2, 0, HEAD - 0.1), 2)
    driver_cabin(s, T4((0.55, -1.75, MAST + 0.55)))
    for q in (0, 1): steel(s, lambda k: plate(k, YELLOW, (0.1 + 0.9 * q, -1.35, MAST + 0.71), (0.12, 0.72, 0.16)))


def driver_cabin(s, m):
    """Glazed to the front and to the floor before the driver's feet; some of the panes are gone."""
    w, d, h, sill = 1.7, 1.2, 1.95, 0.55
    steel(s, lambda k: plate(k, DARK, (0, 0, 0.03), (w, d, 0.06), m), 2, 0.5)
    steel(s, lambda k: plate(k, "paint_white", (-0.03, 0, h + 0.03), (w + 0.16, d + 0.14, 0.06), m), 2, 0.4)
    posts = [(-w / 2 + 0.03, q * (d / 2 - 0.03)) for q in (-1, 1)] + [(w / 2 - 0.03, q * (d / 2 - 0.03)) for q in (-1, 1)] + [(-0.1, q * (d / 2 - 0.03)) for q in (-1, 1)]
    for x, y in posts: steel(s, lambda k: k.box("paint_white", (x, y, (h + 0.06) / 2), (0.06, 0.06, h - 0.06), m))
    steel(s, lambda k: plate(k, "paint_white", (-w / 2 + 0.03, 0, h / 2 + 0.03), (0.03, d - 0.13, h - 0.07), m), 2, 0.3)
    for q in (-1, 1):
        steel(s, lambda k: plate(k, "paint_white", (-0.455, q * (d / 2 - 0.03), h / 2 + 0.03), (0.64, 0.03, h - 0.07), m), 2, 0.3)
        steel(s, lambda k: plate(k, "paint_white", (0.36, q * (d / 2 - 0.03), sill / 2 + 0.06), (0.85, 0.03, sill), m), 1, 0.3)
        s.glass((0.36, q * (d / 2 - 0.03), (sill + h) / 2 + 0.06), (0.86, 0.008, h - sill - 0.1), m, pieces=5)
    s.glass((w / 2 - 0.03, 0, h * 0.68), (0.008, d - 0.12, h * 0.56), m, pieces=6)
    steel(s, lambda k: plate(k, "paint_white", (w / 2 - 0.03, 0, 0.42), (0.03, d - 0.13, 0.68), m), 1, 0.3)
    steel(s, lambda k: (k.box("rubber", (-0.25, 0, 0.52), (0.46, 0.46, 0.1), m), k.box("rubber", (-0.46, 0, 0.86), (0.09, 0.44, 0.6), m), k.box(DARK, (-0.25, 0, 0.26), (0.1, 0.1, 0.42), m), [k.box(DARK, (0.1, q * 0.36, 0.42), (0.4, 0.16, 0.7), m) for q in (-1, 1)]), 1, 0.3)


def chord_box(k, surface, a, b, w): bar(k, surface, a, b, w, w)


def jib(s):
    """Three chords with zigzags between them; the last bay tapers. Two pairs of ties hold it from the head."""
    x0, w, tall, n = 0.95, 0.62, 1.15, 14
    step = (REACH - x0) / n
    low = lambda i, q: Vector((x0 + i * step, q * w, JIB))
    top = lambda i: Vector((x0 + i * step, 0, JIB + (tall if i < n else 0.35)))
    for i in range(0, n, 2):
        gap = Vector((0.001, 0, 0))
        for q in (-1, 1): steel(s, lambda k: bar(k, YELLOW, low(i, q) + gap, low(i + 2, q) - gap, 0.11, 0.11), 1, 0.35)
        steel(s, lambda k: (bar(k, YELLOW, top(i) + gap, top(i + 1), 0.12, 0.12), bar(k, YELLOW, top(i + 1), top(i + 2) - gap, 0.12, 0.12)) if i + 2 == n else bar(k, YELLOW, top(i) + gap, top(i + 2) - gap, 0.12, 0.12), 1, 0.35)
        for q in (-1, 1):
            def draw(k):
                for j in (i, i + 1):
                    peak = top(j).lerp(top(j + 1), 0.5)
                    out = Vector((0, q, 0.5))
                    bar(k, YELLOW, low(j, q) + Vector((0.07, 0, 0.03)), peak + Vector((-0.04, q * 0.05, -0.03)), 0.06, 0.06, out)
                    bar(k, YELLOW, peak + Vector((0.04, q * 0.05, -0.03)), low(j + 1, q) + Vector((-0.07, 0, 0.03)), 0.06, 0.06, out)
            steel(s, draw, 1, 0.4)
        def floor(k):
            for j in (i, i + 1):
                flip = 1 if j % 2 else -1
                bar(k, YELLOW, low(j, flip) + Vector((0.06, -flip * 0.05, 0)), low(j + 1, -flip) + Vector((-0.06, flip * 0.05, 0)), 0.055, 0.055)
                bar(k, YELLOW, low(j, -1) + Vector((0.04, 0.056, 0)), low(j, 1) + Vector((0.04, -0.056, 0)), 0.055, 0.055)
        steel(s, floor, 1, 0.4)
    steel(s, lambda k: plate(k, YELLOW, (REACH + 0.08, 0, JIB + 0.05), (0.14, 1.4, 0.24)), 1, 0.5)
    tie(s, (0.1, 0, HEAD + 0.1), top(5) + UP * 0.05, 3)
    tie(s, (0.1, 0, HEAD + 0.1), top(11) + UP * 0.05, 5)
    # winch for the trolley, a walkway along the first bays
    steel(s, lambda k: turned(k, DARK, [(0, -0.25), (0.22, -0.25), (0.22, 0.25), (0, 0.25)], 10, lying(x0 + 1.1, 0, JIB + 0.3, "Y")), 1, 0.5)
    for i in range(3): steel(s, lambda k: plate(k, DARK, (x0 + (i + 0.5) * 4.0, 0.26, JIB + 0.075), (3.9, 0.36, 0.03)), 2, 0.4)


def tie(s, a, b, pieces):
    """A pair of flat bars pinned end to end."""
    a, b = Vector(a), Vector(b)
    for i in range(pieces):
        p, q = a.lerp(b, i / pieces), a.lerp(b, (i + 1) / pieces)
        steel(s, lambda k: ([bar(k, YELLOW, p + Vector((0, y, 0)), q + Vector((0, y, 0)), 0.03, 0.09) for y in (-0.055, 0.055)], bar(k, YELLOW, p.lerp(q, 0.01), p.lerp(q, 0.01) + (q - p).normalized() * 0.16, 0.08, 0.11)))


def counter_jib(s):
    """Two girders with a floor between them: the hoist winch, its cabinet, the ballast slabs at the end."""
    end = -9.6
    for q in (-1, 1):
        for i in range(3):
            a, b = -1.0 + i * (end + 1.0) / 3, -1.0 + (i + 1) * (end + 1.0) / 3 + 0.002
            steel(s, lambda k: rolled(k, YELLOW, ibeam(0.14, 0.32, 0.02), (a, q * 0.66, JIB - 0.05), (b, q * 0.66, JIB - 0.05)))
        railing(s, YELLOW, [(-1.2, q * 1.12, JIB + 0.13), (-4.2, q * 1.12, JIB + 0.13), (-7.2, q * 1.12, JIB + 0.13)], 1.0, 1.5)
    for i in range(3): steel(s, lambda k: plate(k, DARK, (-2.2 - i * 2.0, 0, JIB + 0.128), (1.98, 2.3, 0.035)), 2, 0.3)
    for i in range(3): steel(s, lambda k: plate(k, YELLOW, (-1.6 - i * 3.9, 0, JIB - 0.05), (0.12, 1.17, 0.26)))
    steel(s, lambda k: plate(k, DARK, (-5.6, 0, JIB + 0.2), (1.9, 1.5, 0.1)), 1, 0.4)
    steel(s, lambda k: turned(k, DARK, [(0, -0.55), (0.42, -0.55), (0.42, -0.5), (0.3, -0.5), (0.3, 0.5), (0.42, 0.5), (0.42, 0.55), (0, 0.55)], 14, lying(-5.3, 0, JIB + 0.68, "Y")), 2, 0.45)
    steel(s, lambda k: (turned(k, "machine_green", [(0, -0.35), (0.2, -0.35), (0.22, -0.28), (0.22, 0.28), (0.2, 0.35), (0, 0.35)], 10, lying(-6.2, 0.2, JIB + 0.49, "Y")), k.box(DARK, (-6.2, -0.45, JIB + 0.47), (0.5, 0.45, 0.44))), 1, 0.6)
    steel(s, lambda k: k.box("paint_grey", (-3.5, 0.62, JIB + 0.75), (1.0, 0.45, 1.2)), 2, 0.25)
    for i in range(3): s.concrete((-7.75 - i * 0.62, 0, JIB - 0.34), (0.55, 1.15, 1.75), pieces=2, joint=1.2)
    for q in (-1, 1): steel(s, lambda k: plate(k, YELLOW, (-8.4, q * 0.62, JIB + 0.16), (2.2, 0.16, 0.1)))
    tie(s, (-0.1, 0, HEAD + 0.1), (-6.9, 0, JIB + 0.2), 2)
    steel(s, lambda k: plate(k, YELLOW, (-6.9, 0, JIB + 0.17), (0.3, 1.5, 0.14)))


def load(s, x):
    """Trolley under the jib, block and hook on four ropes, a hollow slab in its slings."""
    z = JIB - 0.12
    steel(s, lambda k: ([plate(k, DARK, (x, q * 0.62, z), (1.3, 0.1, 0.12)) for q in (-1, 1)], [plate(k, DARK, (x + p * 0.5, 0, z), (0.1, 1.14, 0.12)) for p in (-1, 1)], [turned(k, DARK, [(0, -0.06), (0.15, -0.06), (0.15, 0.06), (0, 0.06)], 8, lying(x + p * 0.3, 0, z - 0.02, "Y")) for p in (-1, 1)], k.box(DARK, (x, 0, z), (0.9, 0.18, 0.04))), 1, 0.6)
    hang = z - 2.5
    steel(s, lambda k: [bar(k, DARK, (x + p * 0.3, q * 0.05, hang + 0.2), (x + p * 0.3, q * 0.05, z - 0.04), 0.02, 0.02) for p in (-1, 1) for q in (-1, 1)], 2, 1.0, 0.8)
    steel(s, lambda k: (k.box(YELLOW, (x, 0, hang), (0.8, 0.22, 0.42)), pipe(k, DARK, [(x, 0, hang - 0.2), (x, 0, hang - 0.36), (x + 0.1, 0, hang - 0.48), (x, 0, hang - 0.6), (x - 0.13, 0, hang - 0.54)], 0.04, 5)), 1, 0.8)
    top = hang - 0.6; slab = top - 1.55
    m = T4((x, 0, slab)) @ rot(14, "Z")
    for p in (-1, 1): steel(s, lambda k: [bar(k, DARK, m @ Vector((0, 0, 1.6)), m @ Vector((p * 2.0, q * 0.48, 0.1)), 0.022, 0.022) for q in (-1, 1)], 1, 1.0, 0.8)
    s.concrete((0, 0, 0), (4.8, 1.18, 0.22), m, pieces=4, bars=[((-2.4, q * 0.4, -0.06), (2.4, q * 0.4, -0.06)) for q in (-1, 0, 1)], joint=1.0)


def hoist(name):
    """Goods hoist: a slim mast with a cage that stopped half way up, its winch below."""
    s = Structure(name, 823); s.fine = False; s.mast = True
    for x in (-1, 1): s.concrete((x * 0.75, -0.35, 0.04), (1.49, 2.2, 0.28), pieces=2)
    mast(s, 0.33, 0.18, 12, 2.05, 0.09, 0.045, "paint_red", 1)
    steel(s, lambda k: (plate(k, "paint_red", (0, 0, 24.84), (0.84, 0.84, 0.1)), turned(k, DARK, [(0, -0.05), (0.18, -0.05), (0.18, 0.05), (0, 0.05)], 9, lying(0, -0.42, 25.02, "X"))), 1, 0.5)
    s.cluster = 1
    z = 9.3
    steel(s, lambda k: plate(k, DARK, (0, -1.28, z), (1.9, 1.6, 0.08)), 2, 0.4)
    for p in (-1, 1):
        steel(s, lambda k: (k.box("paint_red", (p * 0.42, -0.45, z + 0.9), (0.09, 0.07, 1.9)), bar(k, "paint_red", (p * 0.42, -0.52, z + 1.7), (p * 0.42, -1.95, z + 0.06), 0.06, 0.06)))
        railing(s, "paint_red", [(p * 0.92, -0.55, z + 0.04), (p * 0.92, -2.02, z + 0.04)], 1.1, 0.75)
    steel(s, lambda k: plate(k, "paint_red", (0, -0.45, z + 1.88), (0.94, 0.08, 0.1)))
    steel(s, lambda k: bar(k, DARK, (0, -0.45, z + 1.94), (0, -0.45, 24.8), 0.02, 0.02), 6, 1.0, 0.6)
    for i in range(6): s.masonry(place(-0.45 + 0.42 * (i % 3), -1.5 + 0.5 * (i // 3), z + 0.041), -0.13, 0, 2, 5, 0.25, 0.4, inside="brick_new", outside="brick_new")
    for f in range(2, 9, 2):  # ties to the house behind
        steel(s, lambda k: [bar(k, "rust", (q * 0.33, 0.38, 0.12 + 3 * f - 0.1), (q * 0.7, 1.28, 0.12 + 3 * f - 0.1), 0.06, 0.06) for q in (-1, 1)])
    s.cluster = 2
    steel(s, lambda k: (k.box("machine_green", (1.05, -0.1, 0.5), (0.6, 0.9, 0.62)), turned(k, DARK, [(0, -0.3), (0.2, -0.3), (0.2, 0.3), (0, 0.3)], 9, lying(1.05, -0.85, 0.42, "X")), k.box(DARK, (1.05, -0.5, 0.21), (0.7, 1.4, 0.06))), 2, 0.4)
    for a, b in (((-1.45, -0.4), (-1.45, -1.4)), ((1.45, -0.4), (1.45, -1.4))): railing(s, "paint_yellow", [(*a, 0.18), (*b, 0.18)], 1.1, 1.0)
    return finish(s)


def scaffold(name, bays=3, lifts=4, seed=825, net=True):
    """Frame scaffold before a wall that is behind it (+Y): posts, planks, rails, a torn net."""
    s = Structure(name, seed)
    long, deep, high = 2.5, 1.0, 2.0
    x = lambda i: (i - bays / 2) * long
    for i in range(bays + 1):
        for y in (0, deep): s.timber("wood_old", (x(i), y, 0.02), (0.6, 0.24, 0.05), pieces=1)
        for f in range(lifts + 1):
            s.cluster = f // 2
            z0, z1 = 0.05 + f * high, 0.05 + (f + 1) * high - 0.002
            if f == lifts: z1 = z0 + 1.1
            def draw(k):
                for y in (0, deep):
                    if f < lifts or y == 0: k.tube("rust", [Vector((x(i), y, z0)), Vector((x(i), y, z1))], 0.03, 5, end="rust")
                if f < lifts:
                    for z in (z1 - 0.12, z1 - 0.55): bar(k, "rust", (x(i), 0.0, z), (x(i), deep, z), 0.04, 0.04)
            steel(s, draw)
    for f in range(lifts):
        s.cluster = f // 2
        z = 0.05 + (f + 1) * high - 0.09
        for i in range(bays):
            gone = s.rng.random()
            for n in range(3):
                if gone < 0.2 and n == 2: continue
                sag = s.rng.uniform(-0.6, 0.6)
                s.timber("wood_raw" if s.rng.random() < 0.3 else "wood_old", ((x(i) + x(i + 1)) / 2, 0.2 + n * 0.29, z + 0.011), (long + 0.1 - 0.02 * n, 0.27, 0.045), rot(0, "Z"), pieces=2, joint=0.6)
            for h in (0.5, 1.0):
                if s.rng.random() < 0.85: steel(s, lambda k: k.tube("rust", [Vector((x(i), -0.05, z + h)), Vector((x(i + 1), -0.05, z + h))], 0.024, 4, end="rust"), 1, 1.0, 0.7)
        i = f % bays
        steel(s, lambda k: bar(k, "rust", (x(i), 0.045, 0.1 + f * high), (x(i + 1), 0.045, z - 0.15), 0.04, 0.03, (0, 1, 0)), 1, 1.0, 0.7)
    i = 1; s.cluster = 0
    for f in range(lifts): ladder(s, "wood_old" if f % 2 else "rust", (x(i) + 0.5 + 1.2 * (f % 2), 0.14 + 0.02, 0.06 + f * high), (x(i) + 0.8 + 0.6 * (f % 2), 0.16, 0.05 + (f + 1) * high + 0.7), 0.4, 0.34, 1) if f < 1 else None
    if net: scaffold_net(s, x, bays, lifts, high)
    return finish(s)


def torn_edge(rng, n):
    """How far the lower edge of a panel is torn up at each point: frayed, one long tear, now and then a loose corner."""
    rise = [0.02 + 0.07 * rng.random() for _ in range(n + 1)]
    at = int(rng.integers(2, n - 1)) if hasattr(rng, "integers") else rng.randint(2, n - 2)
    rise[at] = 0.45 + 0.35 * rng.random(); rise[at + 1] += 0.12
    if rng.random() < 0.4: rise[0] = 0.5; rise[1] = 0.24
    return rise


def scaffold_net(s, x, bays, lifts, high):
    """Green cloth tied to the outside, sagging, torn at its lower edge."""
    for i in range(bays):
        for f in range(1, lifts + 1):
            if s.rng.random() < (0.55 if f == 1 else 0.25): continue
            z1 = 0.05 + (f + 1) * high - 0.9; z0 = z1 - high - 0.06; out = 0.012 * (f % 2)
            a, b, n = x(i), x(i + 1), 9
            rise = torn_edge(s.rng, n) if f == 1 or s.rng.random() < 0.3 else [0.0] * (n + 1)
            def draw(k):
                rows = []
                for r, z in enumerate((z0, (z0 + z1) / 2, z1)):
                    row = []
                    for c in range(n + 1):
                        t = c / n
                        wave = 0.09 * math.sin(t * math.pi) * (1.0 if r == 1 else 0.45) + 0.02 * math.sin(c * 1.4 + i * 3 + f)
                        row.append(Vector((a + (b - a) * t, -0.085 - out - wave, z + (rise[c] if r == 0 else 0.0))))
                    rows.append(row)
                thick = Vector((0, -0.006, 0))
                spot = lambda q: ((q.x - a) / (b - a), (q.z - z0) / (z1 - z0))
                for r in range(2):
                    for c in range(n):
                        p = [rows[r][c], rows[r][c + 1], rows[r + 1][c + 1], rows[r + 1][c]]
                        uv = [spot(q) for q in p]
                        k.quad("net_green", [q + thick for q in p], uv, True); k.quad("net_green", p[::-1], uv[::-1], True)
                edge = rows[0] + [rows[1][-1]] + rows[2][::-1] + [rows[1][0]]
                for p, q in zip(edge, edge[1:] + edge[:1]): k.quad("net_green", [p, q, q + thick, p + thick], [(0.4, 0.4), (0.5, 0.4), (0.5, 0.41), (0.4, 0.41)])
            s.solid("wood", draw, 2, joint=0.5, fill=0.3)


ALL = {"tower_crane": tower_crane, "site_hoist": hoist, "scaffold": scaffold}
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s = ALL[name](name).save(f"{out}/{name}")
        weigh = [(sh.volume * e.fill * {"metal": 7800, "concrete": 2350, "wood": 600, "glass": 2500}.get(e.material, 1900), sum(sh.hull, Vector()) / len(sh.hull)) for e in s.elements for sh in e.shards]
        total = sum(w for w, _ in weigh)
        print(f"{name}: {total / 1000:.1f} t, middle", [round(sum(w * p[i] for w, p in weigh) / total, 2) for i in range(3)], "higher up:", [round(sum(w * p[i] for w, p in weigh if p[2] > 2.6) / sum(w for w, p in weigh if p[2] > 2.6), 2) for i in range(3)])
