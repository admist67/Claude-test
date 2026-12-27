"""What rolls in the yard of the brickworks: wagons, the shunter, the lorry, the fork-lift and the
gantry crane. Built by factory_yard.py. Rails run along X; the treads stand on RAIL_TOP."""
import math
from mathutils import Vector
from factory_steel import *
from fracture import Structure

RAIL_TOP = 0.25  # rail head above the ground, as factory_yard.track() lays it
GAUGE = 0.795  # from the middle of the track to the middle of a rail head


# ---------------------------------------------------------------- railway

def louvres(k, surface, center, wide, high, count, out=0.035, m=O):
    """Slanted blades in one closed piece, facing -Y of m: a saw-tooth profile drawn out along X."""
    step = high / count; teeth = [(0.0, -high / 2)]
    for i in range(count): teeth += [(-out, -high / 2 + i * step), (0.0, -high / 2 + (i + 0.92) * step)]
    teeth += [(0.02, high / 2), (0.02, -high / 2)]
    at = m @ T4(center)
    rolled(k, surface, [(-y, z) for y, z in teeth], at @ Vector((-wide / 2, 0, 0)), at @ Vector((wide / 2, 0, 0)), at.to_3x3() @ UP)


def planking(k, surface, back, a, b, high, count, up=UP, thick=0.04):
    """Wall of boards laid along a-b, each lapping over the next one below or beside it. The face
    is to the right of the way, `back` is what the other side is made of."""
    step = high / count; face = []
    for i in range(count):
        z = -high / 2 + i * step
        face += [(thick / 2, z), (thick / 2 - 0.016, z + step)]
    first = len(k.faces)
    rolled(k, surface, face + [(-thick / 2, high / 2), (-thick / 2, -high / 2)], a, b, up)
    k.mats[first + len(face)] = back


def wheelset(s, x, r, surface="steel_dark", sides=11):
    """Axle with two flanged wheels, breaks in the middle."""
    z = RAIL_TOP + r
    def draw(k):
        for q in (-1, 1):
            m = T4((x, q * (GAUGE - 0.045), z)) @ rot(-90 * q, "X")
            turned(k, surface, [(0, -0.02), (r + 0.027, -0.02), (r, 0.02), (r, 0.11), (r * 0.82, 0.11), (r * 0.72, 0.05), (0, 0.09)], sides, m)
        pipe(k, surface, [(x, -0.985, z), (x, 0.985, z)], 0.075, 6)
    steel(s, draw, 2, 1.0, 1.0, [Vector((x, q * 0.7, z)) for q in (-1, 1)])


def bogie(s, x, r=0.43):
    """Two wheelsets in cast side frames with springs, a bolster across."""
    z = RAIL_TOP + r
    for q in (-1, 1): wheelset(s, x + q * 0.75, r)
    for q in (-1, 1):
        def draw(k):
            outline = [(-1.0, -0.12), (-0.55, -0.12), (-0.4, -0.3), (0.4, -0.3), (0.55, -0.12), (1.0, -0.12), (1.0, 0.13), (0.55, 0.32), (-0.55, 0.32), (-1.0, 0.13)]
            rolled(k, "steel_dark", [(-px, pz) for px, pz in outline], (x, q * 0.98, z), (x, q * 1.08, z))
            for i in (-1, 1): turned(k, "steel_dark", [(0, 0), (0.11, 0), (0.11, 0.06), (0, 0.06)], 6, lying(x + i * 0.75, q * 1.11 - 0.03, z, "Y"))
            for i in (-1, 1): turned(k, "steel_dark", [(0, 0), (0.075, 0), (0.075, 0.3), (0, 0.3)], 6, T4((x + i * 0.11, q * 1.13, z - 0.22)))
        steel(s, draw)
    steel(s, lambda k: plate(k, "steel_dark", (x, 0, z + 0.34), (0.4, 1.99, 0.23)))


def underframe(s, half=4.1, deck=1.42):
    """Sills, buffer beams with buffers and couplers, brake gear, on two bogies. Deck is the
    underside of the floor boards."""
    for q in (-1, 1):
        steel(s, lambda k: rolled(k, "steel_dark", [(z, x) for z, x in channel(0.08, 0.24, 0.02)], (-half + 0.05, q * 1.24, deck - 0.12), (half - 0.05, q * 1.24, deck - 0.12), UP) if q > 0 else rolled(k, "steel_dark", channel(0.08, 0.24, 0.02), (half - 0.05, q * 1.24, deck - 0.12), (-half + 0.05, q * 1.24, deck - 0.12)), 4)
        bogie(s, q * 2.75)
        steel(s, lambda k: plate(k, "steel_dark", (q * half, 0, deck - 0.17), (0.1, 2.66, 0.34)), 2)
        for y in (-0.88, 0.88):
            steel(s, lambda k: turned(k, "steel_dark", [(0, 0), (0.12, 0), (0.09, 0.2), (0.055, 0.2), (0.055, 0.33), (0.2, 0.34), (0.2, 0.37), (0, 0.4)], 10, T4((q * (half + 0.03), y, deck - 0.2)) @ rot(90 * q, "Y")), 1, 0.5)
        def coupler(k):
            plate(k, "rust", (q * (half + 0.15), 0, deck - 0.22), (0.4, 0.14, 0.16))
            rolled(k, "rust", [(-0.17, -0.02), (0.1, -0.02), (0.17, 0.12), (0.03, 0.06), (-0.06, 0.16), (-0.17, 0.12)], (q * (half + 0.38), 0, deck - 0.34), (q * (half + 0.38), 0, deck - 0.1), (q, 0, 0))
        steel(s, coupler)
    steel(s, lambda k: plate(k, "steel_dark", (0, 0, deck - 0.15), (2 * half - 0.1, 0.34, 0.28)), 4)
    for x in (-1.3, 1.3): steel(s, lambda k: plate(k, "steel_dark", (x, 0, deck - 0.1), (0.12, 2.42, 0.18)))
    steel(s, lambda k: (turned(k, "steel_dark", [(0, -0.45), (0.17, -0.42), (0.17, 0.42), (0, 0.45)], 9, lying(-0.2, -0.75, deck - 0.42)), k.box("steel_dark", (-0.2, -0.75, deck - 0.13), (0.06, 0.12, 0.26)), k.box("steel_dark", (-0.2, -0.45, deck - 0.05), (0.06, 0.7, 0.05))), 1, 0.2)
    steel(s, lambda k: (plate(k, "steel_dark", (0.75, 0.8, deck - 0.4), (0.7, 0.4, 0.34)), bar(k, "steel_dark", (-2.6, 0.19, deck - 0.31), (2.6, 0.19, deck - 0.31), 0.035, 0.035), k.box("steel_dark", (0.75, 0.4, deck - 0.27), (0.08, 0.5, 0.05))))


def wagon(name):
    """Boxcar: planked bays between steel posts, a door on a rail pushed half open, a bent roof."""
    s = Structure(name, 611); s.fine = False
    half, deck, top, y0 = 4.1, 1.42, 3.36, 1.3
    c = "oxide"
    underframe(s, half, deck)
    for i in range(4):
        x = -half + 0.05 + (i + 0.5) * 2.0375
        s.solid("wood", lambda k: planking(k, "wood_old", "wood_old", (x, 1.28, deck + 0.02), (x, -1.28, deck + 0.02), 2.03, 9, (1, 0, 0)), 2)
    high = top - deck - 0.1; mid = deck + 0.05 + high / 2
    for q in (-1, 1):
        for a, b in ((-4.02, -2.55), (-2.48, -0.98), (0.98, 2.48), (2.55, 4.02)):
            s.solid("wood", lambda k: planking(k, c, "wood_old", (b * q, q * (y0 - 0.06), mid), (a * q, q * (y0 - 0.06), mid), high, 8) if q > 0 else planking(k, c, "wood_old", (a, q * (y0 - 0.06), mid), (b, q * (y0 - 0.06), mid), high, 8), 2, joint=0.7)
            d = 1 if (a > 0) == (q > 0) else -1
            steel(s, lambda k: bar(k, c, ((a + b) / 2 - d * 0.68, q * (y0 - 0.02), deck + 0.12), ((a + b) / 2 + d * 0.68, q * (y0 - 0.02), top - 0.12), 0.09, 0.03, (0, 1, 0)))
        for x in (-4.06, -2.515, -0.94, 0.94, 2.515, 4.06):
            steel(s, lambda k: plate(k, c, (x, q * (y0 - 0.02), (deck + top) / 2 - 0.05), (0.09, 0.09, top - deck + 0.1)), 2)
        steel(s, lambda k: plate(k, c, (0, q * (y0 - 0.03), top), (2 * half + 0.06, 0.09, 0.11)), 4)
        steel(s, lambda k: bar(k, "steel_dark", (-1.0, q * (y0 + 0.055), top - 0.02), (2.95, q * (y0 + 0.055), top - 0.02), 0.05, 0.06), 2)
        steel(s, lambda k: bar(k, "steel_dark", (-1.0, q * (y0 + 0.045), deck - 0.02), (2.95, q * (y0 + 0.045), deck - 0.02), 0.06, 0.03), 2)
        boxcar_door(s, c, q, 0.95 if q < 0 else 0.0, y0, deck, top)
        x = q * (half - 0.04)
        s.solid("wood", lambda k: planking(k, c, "wood_old", (x, -q * 1.22, mid), (x, q * 1.22, mid), high, 8), 3, joint=0.7)
        for y in (-0.42, 0.42): steel(s, lambda k: plate(k, c, (q * (half + 0.02), y, (deck + top) / 2), (0.08, 0.09, top - deck)))
        steel(s, lambda k: plate(k, c, (q * (half - 0.02), 0, top), (0.09, 2.5, 0.11)))
        steel(s, lambda k: rolled(k, c, [(-1.24, 0.05), (1.24, 0.05), (0.8, 0.29), (0, 0.38), (-0.8, 0.29)], (q * (half - 0.06), 0, top), (q * (half - 0.01), 0, top)))
    ladder(s, "steel_dark", (half + 0.1, 0.95, 1.1), (half + 0.1, 0.95, top + 0.1), 0.36, 0.36)
    arc = [(1.42 * math.sin(math.radians(a)) / math.sin(math.radians(68)), 0.44 * math.cos(math.radians(a)) - 0.12) for a in (-68, -45, -22, 0, 22, 45, 68)]
    for i in range(3):
        a, b = -half - 0.1 + i * 2.8, -half - 0.1 + (i + 1) * 2.8 - 0.01
        steel(s, lambda k: rolled(k, "rust", [(x, z + 0.03) for x, z in arc] + arc[::-1], (a, 0, top), (b, 0, top)), 3, 0.5)
        if i: steel(s, lambda k: rolled(k, "rust", [(x * 1.005, z + 0.055) for x, z in arc] + [(x, z + 0.02) for x, z in arc[::-1]], (a - 0.05, 0, top), (a + 0.05, 0, top)))
    return s


def boxcar_door(s, c, q, open_by, y0, deck, top):
    """Sliding door on the side q, hanging on two rollers from its rail."""
    w, h = 1.96, top - deck - 0.06; at = T4((open_by, q * (y0 + 0.055), deck + h / 2)) @ rot(180 if q > 0 else 0, "Z")
    s.solid("wood", lambda k: planking(k, c, "wood_old", at @ Vector((-w / 2, 0, 0)), at @ Vector((w / 2, 0, 0)), h, 8, thick=0.05), 3)
    def frame_draw(k):
        for x in (-1, 1): k.box(c, (x * (w / 2 - 0.05), -0.035, 0), (0.1, 0.03, h), at)
        for z in (-1, 1): k.box(c, (0, -0.034, z * (h / 2 - 0.05)), (w - 0.21, 0.028, 0.1), at)
        bar(k, c, at @ Vector((-w / 2 + 0.12, -0.034, -h / 2 + 0.12)), at @ Vector((w / 2 - 0.12, -0.034, h / 2 - 0.12)), 0.09, 0.026, at.to_3x3() @ Vector((0, 1, 0)))
        for x in (-0.6, 0.6): k.box("steel_dark", (x, -0.045, h / 2 + 0.03), (0.09, 0.03, 0.2), at)
        pipe(k, "steel_dark", [at @ Vector(p) for p in ((-0.78, -0.05, -0.25), (-0.78, -0.12, -0.2), (-0.78, -0.12, 0.05), (-0.78, -0.05, 0.1))], 0.014, 4)
    steel(s, frame_draw, 2)


def flatcar(name):
    """Flat wagon with stakes and two stacks of wall slabs, one of them slipped."""
    s = Structure(name, 621); s.fine = False; half, deck = 4.1, 1.42
    underframe(s, half, deck)
    for i in range(4):
        x = -half + 0.05 + (i + 0.5) * 2.0375
        s.solid("wood", lambda k: planking(k, "wood_old", "wood_old", (x, 1.32, deck + 0.02), (x, -1.32, deck + 0.02), 2.03, 9, (1, 0, 0)), 2)
    for q in (-1, 1):
        for x in (-3.6, -1.2, 1.2, 3.6):
            tall = (x, q) not in ((1.2, -1), (3.6, 1))
            steel(s, lambda k: (k.box("steel_dark", (x, q * 1.36, deck - 0.06), (0.16, 0.09, 0.18)), k.box("steel_dark", (x, q * 1.36, deck + 0.3), (0.08, 0.07, 0.66)) if tall else None))
    for x in (-3.2, -1.2, 0.9, 2.9): s.timber("wood_old", (x, 0, deck + 0.09), (0.12, 2.1, 0.1), pieces=1, end="wood_old")
    for x, y, z, l, yaw, tilt in ((-2.2, 0, 0, 3.3, 1.0, 0), (-2.15, 0.04, 1, 3.3, -1.5, 0), (1.9, 0, 0, 3.4, -0.5, 0), (1.75, -0.08, 1, 3.4, 2.5, 0), (2.0, 0.22, 2, 3.0, -6, 0)):
        m = place(x, y, deck + 0.245 + z * 0.215, yaw, tilt)
        s.solid("concrete", lambda k: k.box("panel", (0, 0, 0), (l, 1.9, 0.2), m, masonry=True), 4, joint=0.8)
        for q in (-1, 1): steel(s, lambda k: pipe(k, "rail", [m @ Vector((q * l * 0.3, 0.5, 0.09)), m @ Vector((q * l * 0.3, 0.5, 0.17)), m @ Vector((q * l * 0.3, 0.62, 0.17)), m @ Vector((q * l * 0.3, 0.62, 0.09))], 0.012, 4)) if z == 2 or x == -2.15 else None
    return s


def loco(name):
    """Small diesel shunter: a long bonnet towards +X, the cabin behind it, rods between the wheels."""
    s = Structure(name, 631); s.fine = False
    c, line, dark = "machine_green", "crane_yellow", "steel_dark"
    floor = 1.32
    for x in (-1.35, 1.35): wheelset(s, x, 0.5, dark, 14)
    axle = RAIL_TOP + 0.5
    for q in (-1, 1):
        def frame_draw(k):
            rolled(k, dark, [(-3.0, 0.2), (-3.0, -0.12), (-1.6, -0.08), (-1.5, -0.42), (-1.2, -0.42), (-1.1, -0.08), (1.1, -0.08), (1.2, -0.42), (1.5, -0.42), (1.6, -0.08), (3.0, -0.12), (3.0, 0.2)], (0, q * 0.95, 1.02), (0, q * 1.0, 1.02), UP)
        steel(s, frame_draw, 3)
        def rods(k):
            bar(k, dark, (-1.45, q * 1.07, axle - 0.2), (1.45, q * 1.07, axle - 0.2), 0.045, 0.1)
            for x in (-1.35, 1.35): k.box(dark, (x, q * 1.02, axle - 0.1), (0.14, 0.05, 0.36))
        steel(s, rods, 2)
        for x in (-0.55, 0.45): steel(s, lambda k: plate(k, dark, (x, q * 1.13, 0.98), (0.8, 0.28, 0.42)), 1, 0.3)
        steel(s, lambda k: plate(k, line, (q * 3.05, 0, 1.08), (0.1, 2.7, 0.46)), 2)
        for y in (-0.88, 0.88):
            steel(s, lambda k: turned(k, dark, [(0, 0), (0.12, 0), (0.09, 0.14), (0.055, 0.14), (0.055, 0.27), (0.2, 0.28), (0.2, 0.31), (0, 0.34)], 10, T4((q * 3.09, y, 1.18)) @ rot(90 * q, "Y")), 1, 0.5)
        steel(s, lambda k: plate(k, dark, (q * 3.2, 0, 1.16), (0.24, 0.16, 0.2)))
        for y in (-1, 1):
            def step(k):
                for x in (-1, 1): k.box(dark, (q * 2.75 + x * 0.2, y * 1.24, 0.92), (0.03, 0.05, 0.62))
                for z in (0.62, 0.95): k.box(dark, (q * 2.75, y * 1.24, z), (0.37, 0.24, 0.03))
            steel(s, step)
    for i in range(3): steel(s, lambda k: plate(k, dark, (-2.04 + i * 2.04, 0, floor - 0.05), (2.035, 2.62, 0.07)), 2)
    loco_bonnet(s, c, line, dark, floor)
    loco_cabin(s, c, line, dark, floor)
    ring = [(2.95, -1.2, floor), (2.95, 1.2, floor)]
    railing(s, line, ring, 0.95, step=0.8)
    for q in (-1, 1): railing(s, line, [(-0.1, q * 1.24, floor), (2.9, q * 1.24, floor)], 0.95, step=1.5)
    railing(s, line, [(-2.95, -1.2, floor), (-2.95, 1.2, floor)], 0.95, step=0.8)
    return s


def loco_bonnet(s, c, line, dark, floor):
    """Engine room in three sections with louvres, doors, a radiator and a lamp on the nose."""
    ring = lambda x, w, top: [Vector((x, y, z)) for y, z in ((-w, floor - 0.01), (-w, top - 0.16), (-w + 0.16, top), (w - 0.16, top), (w, top - 0.16), (w, floor - 0.01))]
    top = 2.62; cuts = (-0.52, 0.6, 1.72, 2.62)
    for i in range(3): steel(s, lambda k: loft(k, c, [ring(cuts[i] + 0.002, 0.74, top), ring(cuts[i + 1], 0.74, top)], around=True), 4, 0.06)
    steel(s, lambda k: loft(k, c, [ring(2.622, 0.74, top), ring(2.72, 0.7, top - 0.06)], around=True), 2, 0.1)
    for q in (-1, 1):
        side = T4((0, q * 0.742, 0)) @ rot(180 if q > 0 else 0, "Z")
        def panels(k):
            for x in (-0.24, 1.16): k.box(c, (x * -q, -0.012, floor + 0.55), (0.5, 0.024, 0.86), side)
            louvres(k, c, (0.32 * -q, 0, floor + 0.58), 0.46, 0.8, 6, 0.045, side); louvres(k, c, (2.2 * -q, 0, floor + 0.58), 0.62, 0.8, 6, 0.045, side)
        steel(s, panels, 1, 0.4)
        steel(s, lambda k: k.box(line, (1.04, q * 0.757, floor + 0.11), (3.14, 0.034, 0.1)), 2)
    def nose(k):
        for y in (-0.5, 0.5): k.box(dark, (2.74, y, floor + 0.6), (0.05, 0.07, 0.95))
        for i in range(6): k.box(dark, (2.735, 0, floor + 0.2 + i * 0.155), (0.04, 0.93, 0.075), skip=("-x",))
    steel(s, nose, 1)
    lamp(s, (2.72, 0, 2.62), 0.13, dark)
    for y in (-0.55, 0.55): lamp(s, (3.1, y, 1.42), 0.09, dark)
    steel(s, lambda k: (turned(k, "steel_dark", [(0, top - 0.01), (0.09, top - 0.01), (0.075, top + 0.42), (0.1, top + 0.42), (0.1, top + 0.5), (0, top + 0.47)], 9, T4((0.9, 0.3, 0)))), 1, 0.3)
    steel(s, lambda k: turned(k, dark, [(0, top - 0.01), (0.2, top - 0.01), (0.2, top + 0.1), (0, top + 0.16)], 10, T4((0.1, -0.2, 0))), 1, 0.3)
    steel(s, lambda k: (turned(k, dark, [(0, top - 0.01), (0.36, top - 0.01), (0.36, top + 0.05), (0, top + 0.05)], 12, T4((2.05, 0, 0)))), 1, 0.3)


def lamp(s, at, r, surface):
    """Round head lamp that shines along +X."""
    m = T4(at) @ rot(90, "Y")
    steel(s, lambda k: turned(k, surface, [(0, -0.1), (r * 0.7, -0.06), (r, 0.06), (r * 0.86, 0.08), (0, 0.04)], 10, m), 1, 0.2)
    s.solid("glass", lambda k: turned(k, "lens", [(0, 0.041), (r * 0.84, 0.066), (0, 0.095)], 10, m), 1)


def loco_cabin(s, c, line, dark, floor):
    """Sheet walls with windows all round; the roof hangs over on every side."""
    x0, x1, w, sill, head, top = -2.62, -0.52, 1.24, floor + 0.98, floor + 1.72, floor + 1.98
    t = 0.05
    for q in (-1, 1):  # sides: a door and a window each
        side = T4((0, q * (w - t / 2), 0))
        steel(s, lambda k: plate(k, c, ((x0 + 0.76 + x1) / 2, 0, (floor + sill) / 2), (x1 - x0 - 0.76, t, sill - floor), side), 3, 0.25)
        steel(s, lambda k: plate(k, c, ((x0 + x1) / 2, 0, (head + top) / 2), (x1 - x0, t, top - head), side), 3, 0.25)
        for x, d in ((x0 + 0.03, 0.06), (x0 + 0.76, 0.08), ((x0 + 0.8 + x1) / 2, 0.05), (x1 - 0.04, 0.08)):
            z0 = floor if x < x0 + 0.5 else sill
            steel(s, lambda k: plate(k, c, (x, 0, (z0 + head) / 2), (d, t + 0.01, head - z0), side), 1, 0.4)
        a, b, mid = x0 + 0.8, x1 - 0.08, (x0 + 0.8 + x1) / 2
        for u, v in ((a, mid - 0.025), (mid + 0.025, b)):
            if (q, u) != (-1, a): s.glass(((u + v) / 2, q * (w - 0.03), (sill + head) / 2), (v - u, 0.008, head - sill), pieces=5)
        hinge = T4((x0 + 0.72, q * (w - 0.02), floor + 0.01)) @ rot(q * (-62 if q < 0 else 0), "Z")
        steel(s, lambda k: (plate(k, c, (-0.33, 0, 0.48), (0.64, 0.035, 0.96), hinge), plate(k, c, (-0.33, 0, 1.66), (0.64, 0.035, 0.1), hinge), plate(k, c, (-0.03, 0, 1.28), (0.05, 0.035, 0.66), hinge), plate(k, c, (-0.63, 0, 1.28), (0.05, 0.035, 0.66), hinge), k.box(dark, (-0.56, q * 0.04, 0.86), (0.1, 0.05, 0.03), hinge)), 1, 0.4)
        s.glass((-0.33, 0, 1.28), (0.55, 0.008, 0.65), hinge, pieces=5)
        steel(s, lambda k: [pipe(k, line, [(x, q * w, floor + 0.25), (x, q * (w + 0.06), floor + 0.3), (x, q * (w + 0.06), floor + 1.5), (x, q * w, floor + 1.55)], 0.016, 4) for x in (x0 + 0.03, x0 + 0.78)])
        steel(s, lambda k: k.box(line, ((x0 + 0.76 + x1) / 2, q * (w + 0.005), floor + 0.12), (x1 - x0 - 0.8, 0.02, 0.1)))
    for x, n in ((x0 + 0.03, -1), (x1 - 0.03, 1)):  # ends
        low = sill if n < 0 else sill + 0.3
        steel(s, lambda k: plate(k, c, (x, 0, (floor + low) / 2), (t, 2 * w - 0.11, low - floor)), 4, 0.25)
        steel(s, lambda k: plate(k, c, (x, 0, (head + top) / 2), (t, 2 * w - 0.11, top - head)), 2, 0.25)
        steel(s, lambda k: plate(k, c, (x, 0, (low + head) / 2), (t, 0.12, head - low)))
        for y in (-0.62, 0.62): s.glass((x, y, (low + head) / 2), (0.008, 1.11, head - low), pieces=6)
    arc = [(-1.38, -0.02), (-1.1, 0.13), (-0.5, 0.21), (0.5, 0.21), (1.1, 0.13), (1.38, -0.02)]
    for i in range(2):
        a = x0 - 0.16 + i * 1.21
        steel(s, lambda k: rolled(k, c, [(y, z + 0.035) for y, z in arc] + arc[::-1], (a, 0, top - 0.01), (a + 1.208, 0, top - 0.01)), 3, 0.4)
    for x in (x0 + 0.02, x1 - 0.02): steel(s, lambda k: rolled(k, c, [(-1.2, 0), (1.2, 0), (1.05, 0.13), (0.5, 0.205), (-0.5, 0.205), (-1.05, 0.13)], (x - 0.02, 0, top), (x + 0.02, 0, top)))
    steel(s, lambda k: (plate(k, dark, (x1 - 0.3, 0.1, floor + 0.5), (0.4, 1.3, 1.0)), k.box(dark, (x1 - 0.34, 0.1, floor + 1.03), (0.5, 1.36, 0.06), jitter=0.0)), 2, 0.1)
    s.solid("wood", lambda k: (k.box("rubber", (x0 + 1.0, -0.6, floor + 0.55), (0.44, 0.46, 0.1)), k.box("rubber", (x0 + 0.8, -0.6, floor + 0.85), (0.08, 0.44, 0.5)), k.box("rubber", (x0 + 1.0, -0.6, floor + 0.25), (0.12, 0.12, 0.5))), 1, 0.4)


# ---------------------------------------------------------------- the lorry and the fork-lift

def tyre(k, m, r, w, hub, sides=14, rubber="rubber"):
    """Wheel with a dished disc round the Z axis of m."""
    first = len(k.faces)
    turned(k, rubber, [(0, -w * 0.35), (r * 0.55, -w * 0.4), (r * 0.62, -w / 2), (r * 0.94, -w / 2), (r, -w * 0.3), (r, w * 0.3), (r * 0.94, w / 2), (r * 0.62, w / 2), (r * 0.55, w * 0.1), (0, w * 0.22)], sides, m)
    back = m.inverted()
    for i in range(first, len(k.faces)):
        if all((back @ k.verts[v]).to_2d().length < r * 0.625 for v in k.faces[i]): k.mats[i] = hub


def truck(name):
    """Old flatbed lorry, nose to -X. The front side (-Y) has lost its tyres and stands on blocks,
    its door hangs open and its side board is down."""
    s = Structure(name, 641); s.fine = False
    c, dark, wood = "cab_blue", "steel_dark", "wood_old"
    front, rear, r = -2.25, 1.75, 0.47
    for q in (-1, 1):
        steel(s, lambda k: rolled(k, dark, channel(0.07 * -q, 0.17), (-3.1, q * 0.42, 0.72), (3.15, q * 0.42, 0.72)), 5)
    for x in (-3.0, -1.2, 0.4, 2.9): steel(s, lambda k: plate(k, dark, (x, 0, 0.72), (0.09, 0.78, 0.13)))
    for x, fat in ((front, 0.06), (rear, 0.09)):
        steel(s, lambda k: (pipe(k, dark, [(x, -0.86, r), (x, 0.86, r)], fat, 6), turned(k, dark, [(0, -0.16), (0.2, -0.08), (0.2, 0.08), (0, 0.16)], 8, lying(x, 0, r)) if x == rear else None), 2)
        for q in (-1, 1): steel(s, lambda k: [bar(k, dark, (x + i * 0.55, q * 0.5, 0.66), (x, q * 0.5, 0.56), 0.07, 0.05) for i in (-1, 1)])
        steel(s, lambda k: tyre(k, lying(x, 0.86, r, "Y"), r, 0.25, dark), 2, 0.12)
    steel(s, lambda k: tyre(k, lying(rear, 0.58, r, "Y"), r, 0.25, dark), 1, 0.12)
    for x in (front, rear):  # bare drums on timber
        steel(s, lambda k: turned(k, "steel_dark", [(0, -0.09), (0.2, -0.09), (0.2, 0.03), (0.1, 0.04), (0.1, 0.1), (0, 0.11)], 10, T4((x, -0.86, r)) @ rot(90, "X")), 1, 0.5)
        for i in range(2): s.timber(wood, (x + 0.02, -0.62, 0.09 + i * 0.165), (0.2, 0.62, 0.16) if i else (0.7, 0.2, 0.165), pieces=1, end=wood)
        s.timber(wood, (x, -0.62, 0.37), (0.16, 0.36, 0.08), pieces=1, end=wood)
    steel(s, lambda k: bar(k, dark, (-1.3, 0, 0.62), (rear - 0.1, 0, 0.5), 0.09, 0.09), 1, 0.4)
    steel(s, lambda k: turned(k, dark, [(0, -0.34), (0.2, -0.34), (0.2, 0.34), (0, 0.34)], 9, lying(0.15, 0.68, 0.62)), 2, 0.1)
    truck_nose(s, c, dark, front, r)
    truck_cab(s, c, dark)
    truck_bed(s, wood, dark)
    return s


def truck_nose(s, c, dark, front, r):
    """Bonnet over the engine, grille, mudguards, lamps and bumper."""
    ring = lambda x, w, low, top: [Vector((x, y, z)) for y, z in ((-w, low), (-w, top - 0.2), (-w * 0.72, top - 0.05), (0, top), (w * 0.72, top - 0.05), (w, top - 0.2), (w, low))]
    steel(s, lambda k: loft(k, c, [ring(-3.12, 0.4, 0.86, 1.5), ring(-2.96, 0.46, 0.84, 1.62), ring(-2.35, 0.56, 0.84, 1.7)], around=True), 3, 0.08)
    steel(s, lambda k: loft(k, c, [ring(-2.348, 0.56, 0.84, 1.7), ring(-1.72, 0.68, 0.84, 1.76)], around=True), 3, 0.08)
    def grille(k):
        for i in range(7): k.box(dark, (-3.135, -0.3 + i * 0.1, 1.13), (0.05, 0.035, 0.52))
        k.box("rubber", (-3.124, 0, 1.13), (0.02, 0.66, 0.5))
    steel(s, grille, 1, 0.5)
    for q in (-1, 1):
        def guard(k):
            arc = [(front + 0.62 * math.cos(math.radians(a)), r + 0.13 + 0.55 * math.sin(math.radians(a))) for a in (188, 160, 125, 90, 50, 15, -8)]
            rows = [[Vector((x, q * 0.5, z + 0.02)), Vector((x, q * 1.02, z)), Vector((x, q * 1.06, z - 0.07)), Vector((x + (front - x) * 0.05, q * 1.0, z - 0.03)), Vector((x + (front - x) * 0.05, q * 0.5, z - 0.02))] for x, z in arc]
            loft(k, c, rows, True)
        steel(s, guard, 2, 0.5)
        steel(s, lambda k: plate(k, c, (-2.55, q * 0.52, 0.93), (0.9, 0.06, 0.3)))
        m = T4((-2.93, q * 0.72, 1.14)) @ rot(-90, "Y")
        steel(s, lambda k: (turned(k, c, [(0, -0.16), (0.09, -0.12), (0.13, 0.0), (0.13, 0.05), (0.11, 0.06), (0, 0.03)], 10, m), k.box(c, (-2.88, q * 0.63, 1.08), (0.1, 0.2, 0.06))), 1, 0.2)
        s.solid("glass", lambda k: turned(k, "lens", [(0, 0.035), (0.108, 0.052), (0, 0.085)], 10, m), 1)
    steel(s, lambda k: k.box(dark, (-3.27, 0, 0.68), (0.06, 2.1, 0.2)), 3, 0.6)
    for q in (-1, 1): steel(s, lambda k: k.box(dark, (-3.17, q * 0.42, 0.7), (0.2, 0.08, 0.12)))


def truck_cab(s, c, dark):
    """Rounded cabin: split windscreen, a door on each side, a bench, the wheel."""
    x0, x1, w, low, belt, top = -1.72, -0.5, 1.0, 0.86, 1.72, 2.42
    steel(s, lambda k: plate(k, dark, ((x0 + x1) / 2, 0, low - 0.03), (x1 - x0, 1.9, 0.05)), 2, 0.6)
    steel(s, lambda k: plate(k, c, (x0 + 0.02, 0, (low + belt) / 2), (0.04, 1.96, belt - low)), 3, 0.3)
    steel(s, lambda k: loft(k, c, [[Vector((x1 + dx, y, z)) for y, z in ((-w, low), (-w, belt), (-0.86, 2.36), (0.86, 2.36), (w, belt), (w, low))] for dx in (-0.045, 0)], around=False), 4, 0.3)
    roof = lambda x, w, top: [Vector((x, y, z)) for y, z in ((-w, 2.3), (-w * 0.94, top - 0.07), (-w * 0.6, top), (w * 0.6, top), (w * 0.94, top - 0.07), (w, 2.3))]
    steel(s, lambda k: loft(k, c, [roof(-1.62, 0.82, 2.33), roof(-1.5, 0.87, 2.42), roof(-0.72, 0.9, 2.46), roof(-0.49, 0.88, 2.4)], around=False), 4, 0.12)
    tilt = (-1.7, belt), (-1.56, 2.32)
    for q in (-1, 1):
        steel(s, lambda k: bar(k, c, (tilt[0][0], q * 0.95, tilt[0][1]), (tilt[1][0], q * 0.83, tilt[1][1]), 0.07, 0.06))
        m, high = frame((tilt[0][0], q * 0.46, belt), (tilt[1][0], q * 0.42, 2.32), (-1, 0, 0))
        s.glass((0, 0, 0), (0.84, high, 0.008), m, pieces=6)
        hinge = T4((x0 + 0.1, q * (w - 0.02), low)) @ rot(-68 if q < 0 else 0, "Z")
        h = belt - low
        steel(s, lambda k: plate(k, c, (0.5, 0, h / 2 + 0.02), (0.98, 0.04, h - 0.04), hinge), 2, 0.3)
        lean = lambda x, z: hinge @ Vector((x, -q * z * 0.2, h + z))
        def sash(k):
            for a, b in (((0.03, 0), (0.12, 0.6)), ((0.12, 0.6), (0.96, 0.6)), ((0.96, 0), (0.96, 0.6))): bar(k, c, lean(*a), lean(*b), 0.035, 0.045, hinge.to_3x3() @ Vector((0, 1, 0)))
            k.box(dark, (0.86, q * 0.035, h - 0.1), (0.14, 0.03, 0.03), hinge)
        steel(s, sash)
        if q > 0:
            g, gh = frame(lean(0.52, 0.01), lean(0.52, 0.585), hinge.to_3x3() @ Vector((0, 1, 0)))
            s.glass((0, 0, 0), (0.84, gh, 0.008), g, pieces=5)
        steel(s, lambda k: plate(k, dark, (-1.05, q * 0.98, 0.5), (1.3, 0.24, 0.04)))
        steel(s, lambda k: [k.box(dark, (x, q * 0.72, 0.56), (0.04, 0.6, 0.05)) for x in (-1.5, -0.6)])
    steel(s, lambda k: bar(k, c, (tilt[0][0] - 0.01, 0, belt), (tilt[1][0] - 0.01, 0, 2.32), 0.05, 0.05))
    s.solid("wood", lambda k: (k.box("rubber", (-0.86, 0, 1.18), (0.5, 1.7, 0.22), jitter=0.012), k.box("rubber", (-0.6, 0, 1.55), (0.12, 1.7, 0.52), jitter=0.012), k.box("rubber", (-0.86, 0, 0.96), (0.36, 1.6, 0.2))), 3, 0.3)
    m = place(-1.32, 0.45, 1.5) @ rot(-38, "Y")
    steel(s, lambda k: (turned(k, "rubber", [(0.17, -0.012), (0.2, -0.012), (0.2, 0.012), (0.17, 0.012), (0.17, -0.012)], 12, m), k.box(dark, (0, 0, -0.012), (0.036, 0.36, 0.02), m), pipe(k, dark, [m @ Vector((0, 0, 0)), m @ Vector((0, 0, -0.42))], 0.025, 5)), 1, 0.5)


def truck_bed(s, wood, dark):
    """Timber platform with side boards; the front one is let down."""
    x0, x1, w, z = -0.34, 3.28, 1.17, 1.02
    for q in (-1, 1): s.timber(wood, ((x0 + x1) / 2, q * 0.42, 0.875), (x1 - x0, 0.09, 0.14), pieces=3, end=wood)
    for i in range(4): s.timber(wood, (x0 + 0.25 + i * 1.04, 0, z - 0.035), (0.09, 2.3, 0.08), pieces=2, end=wood)
    for i in range(3):
        a = -w + (i + 0.5) * 2 * w / 3
        s.solid("wood", lambda k: planking(k, wood, wood, (x0, a, z + 0.022), (x1, a, z + 0.022), 2 * w / 3 - 0.004, 4, (0, -1, 0)), 4)
    def board(m, length, step):
        s.solid("wood", lambda k: planking(k, "cab_blue", wood, m @ Vector((-length / 2, 0, 0.23)), m @ Vector((length / 2, 0, 0.23)), 0.44, 3, m.to_3x3() @ UP, 0.035), max(2, round(length)), joint=0.7)
        n = round(length / step)
        steel(s, lambda k: [k.box(dark, (-length / 2 + (i + 0.5) * length / n, -0.026, 0.19), (0.07, 0.014, 0.5), m) for i in range(n)], 1, 0.4)
    mid = (x0 + x1) / 2
    board(T4((mid, w + 0.02, z + 0.045)) @ rot(180, "Z"), x1 - x0, 1.0)
    board(T4((mid, -w - 0.03, z + 0.02)) @ rot(-172, "X") @ rot(180, "Z"), x1 - x0, 1.0)
    board(T4((x1 + 0.02, 0, z + 0.045)) @ rot(90, "Z"), 2 * w - 0.02, 1.0)
    board(T4((x0 - 0.02, 0, z + 0.045)) @ rot(-90, "Z"), 2 * w - 0.02, 1.0)
    for y in (-0.8, 0.8): steel(s, lambda k: k.box(dark, (x0 - 0.05, y, z + 0.35), (0.04, 0.05, 0.7)))


def forklift(name):
    """Fork-lift with its nose to -X: mast and forks, a heavy tail, a cage over the seat."""
    s = Structure(name, 651); s.fine = False; c, dark = "crane_yellow", "steel_dark"
    for q in (-1, 1):
        steel(s, lambda k: tyre(k, lying(-0.5, q * 0.46, 0.3, "Y") if q > 0 else T4((-0.5, q * 0.46, 0.3)) @ rot(90, "X"), 0.3, 0.2, c, 12), 1, 0.4)
        steel(s, lambda k: tyre(k, lying(0.72, q * 0.44, 0.23, "Y") if q > 0 else T4((0.72, q * 0.44, 0.23)) @ rot(90, "X"), 0.23, 0.17, c, 12), 1, 0.4)
    ring = lambda x, w, low, top: [Vector((x, y, z)) for y, z in ((-w, low), (-w, top - 0.12), (-w + 0.1, top), (w - 0.1, top), (w, top - 0.12), (w, low))]
    steel(s, lambda k: loft(k, c, [ring(0.42, 0.52, 0.4, 0.98), ring(0.8, 0.54, 0.4, 0.98), ring(1.06, 0.5, 0.36, 0.92), ring(1.16, 0.4, 0.42, 0.8)], around=True), 3, 0.45)
    steel(s, lambda k: plate(k, c, (-0.02, 0, 0.42), (0.86, 0.72, 0.3)), 2, 0.3)
    steel(s, lambda k: plate(k, c, (0.16, 0, 0.72), (0.52, 0.9, 0.36)), 2, 0.15)
    steel(s, lambda k: (plate(k, c, (-0.52, 0, 0.68), (0.06, 0.96, 0.5)), plate(k, dark, (-0.3, 0, 0.585), (0.42, 0.94, 0.03))), 2, 0.4)
    s.solid("wood", lambda k: (k.box("rubber", (0.2, 0, 0.96), (0.44, 0.46, 0.11), jitter=0.01), k.box("rubber", (0.42, 0, 1.2), (0.1, 0.44, 0.4), jitter=0.01)), 1, 0.4)
    m = place(-0.3, 0, 1.1) @ rot(-30, "Y")
    steel(s, lambda k: (turned(k, "rubber", [(0.14, -0.012), (0.17, -0.012), (0.17, 0.012), (0.14, 0.012), (0.14, -0.012)], 10, m), k.box(dark, (0, 0, -0.012), (0.03, 0.3, 0.02), m), pipe(k, dark, [m @ Vector((0, 0, 0)), m @ Vector((0, 0, -0.42))], 0.022, 5)), 1, 0.5)
    for q in (-1, 1):
        steel(s, lambda k: pipe(k, dark, [(-0.5, q * 0.46, 0.92), (-0.36, q * 0.44, 2.02), (0.62, q * 0.44, 2.05), (0.86, q * 0.44, 0.95)], 0.03, 4), 3)
        steel(s, lambda k: rolled(k, dark, [(x * q, z) for x, z in channel(0.05, 0.13)], (-0.66, q * 0.33, 0.1), (-0.66, q * 0.33, 2.1), (1, 0, 0)), 3)
        steel(s, lambda k: (k.box(dark, (-0.76, q * 0.2, 0.36), (0.045, 0.1, 0.6)), k.box(dark, (-1.18, q * 0.2, 0.07), (0.84, 0.1, 0.035))))
    steel(s, lambda k: [k.box(dark, (-0.2 + i * 0.2, 0, 2.06), (0.05, 0.86, 0.03)) for i in range(5)])
    steel(s, lambda k: [k.box(dark, (-0.71, 0, z), (0.035, 0.72, 0.09)) for z in (0.2, 0.55)])
    steel(s, lambda k: [k.box(dark, (-0.64, 0, z), (0.05, 0.62, 0.08)) for z in (0.95, 2.06)])
    steel(s, lambda k: pipe(k, dark, [(-0.64, 0, 0.14), (-0.64, 0, 2.02)], 0.035, 6), 2)
    steel(s, lambda k: k.box(dark, (-0.6, 0, 0.3), (0.2, 0.5, 0.16)))
    return s


# ---------------------------------------------------------------- the gantry crane

def gantry(name):
    """Gantry crane over the brick yard: two A-shaped legs on bogies, two plane trusses, a trolley on
    top of them, the cabin hung below, a pallet of bricks on the hook."""
    s = Structure(name, 661); s.fine = False; s.legs = True
    c, dark = "crane_yellow", "steel_dark"
    leg, foot, low, high, w = 5.6, 2.05, 5.95, 7.15, 0.62
    for q in (-1, 1):
        x = q * leg
        for i in range(2): s.solid("concrete", lambda k: k.box("concrete", (x, -1.26 + i * 2.52, 0.03), (0.56, 2.5, 0.18), masonry=True), 1)
        steel(s, lambda k: plate(k, dark, (x, 0, 0.17), (0.07, 4.96, 0.1)), 3)
        for y in (-foot, foot): gantry_bogie(s, x, y, dark, c)
        steel(s, lambda k: plate(k, c, (x, 0, 0.93), (0.26, 4.5, 0.3)), 4, 0.45)
        for y in (-1, 1): steel(s, lambda k: bar(k, c, (x, y * foot, 1.07), (x, y * w, low - 0.02), 0.24, 0.3, (0, 1, 0)), 4, 0.45)
        for z in (2.6, 4.4):
            wide = foot + (w - foot) * (z - 1.07) / (low - 1.09)
            steel(s, lambda k: plate(k, c, (x, 0, z), (0.12, 2 * wide - 0.26, 0.14)), 1, 0.6)
        steel(s, lambda k: [bar(k, c, (x, -y * 1.42, 2.66), (x, y * 1.06, 4.34), 0.012, 0.1) for y in (-1, 1)])
        steel(s, lambda k: plate(k, c, (x, 0, low + 0.09), (0.3, 1.1, 0.2)), 1, 0.5)
        steel(s, lambda k: plate(k, c, (q * 6.92, 0, high - 0.1), (0.12, 1.08, 0.2)), 1, 0.5)
    for q in (-1, 1):
        for i in range(3):
            a, b = -7.0 + i * 4.667, -7.0 + (i + 1) * 4.667 - 0.004
            steel(s, lambda k: rolled(k, c, ibeam(0.15, 0.2, 0.02), (a, q * w, high - 0.1), (b, q * w, high - 0.1)), 2)
            steel(s, lambda k: plate(k, c, ((a + b) / 2, q * w, low + 0.08), (b - a, 0.13, 0.16)), 2, 0.6)
        lattice(s, c, (((-6.9, q * w, high - 0.2), (6.9, q * w, high - 0.2)), ((-6.9, q * w, low + 0.16), (6.9, q * w, low + 0.16))), 10, 0.08, 0.05, 2)
        steel(s, lambda k: plate(k, dark, (0, q * w, high + 0.02), (13.6, 0.05, 0.05)), 3)
    walkway(s, c, dark, high, w)
    trolley(s, 1.6, high + 0.045, c, dark)
    crane_cabin(s, -4.15, low, c, dark)
    a, b = Vector((-leg + 0.3, -foot - 0.16, 0.95)), Vector((-leg + 0.3, -1.42, 3.5))
    ladder(s, dark, a, b, 0.42, 0.33, 2)
    steel(s, lambda k: [bar(k, dark, (-leg + 0.1, p.y + 0.06, p.z), (-leg + 0.34, p.y + 0.02, p.z), 0.04, 0.04) for p in (a.lerp(b, 0.12), a.lerp(b, 0.9))])
    steel(s, lambda k: (plate(k, dark, (-5.15, -1.2, 3.62), (0.75, 0.75, 0.04)), k.box(dark, (-5.5, -1.05, 3.55), (0.3, 0.3, 0.08))))
    return s


def gantry_bogie(s, x, y, dark, c):
    """Cast frame on two wheels that run along Y, a motor on its side."""
    def wheels(k):
        for i in (-0.34, 0.34): turned(k, dark, [(0, -0.09), (0.25, -0.09), (0.25, -0.055), (0.22, -0.05), (0.22, 0.05), (0.25, 0.055), (0.25, 0.09), (0, 0.09)], 10, lying(x, y + i, 0.44, "X"))
    steel(s, wheels, 2, 0.6, 1.0, [Vector((x, y + i, 0.44)) for i in (-0.34, 0.34)])
    outline = [(-0.6, 0.4), (-0.52, 0.32), (0.52, 0.32), (0.6, 0.4), (0.6, 0.55), (0.25, 0.79), (-0.25, 0.79), (-0.6, 0.55)]
    for q in (-1, 1): steel(s, lambda k: rolled(k, c, outline, (x + q * 0.11, y, 0), (x + q * 0.15, y, 0)))
    if y < 0: steel(s, lambda k: turned(k, dark, [(0, 0), (0.12, 0), (0.12, 0.3), (0, 0.33)], 8, T4((x - math.copysign(0.15, x), y - 0.34, 0.5)) @ rot(-90 if x > 0 else 90, "Y")), 1, 0.6)


def walkway(s, c, dark, high, w):
    """Grating along the front truss with a rail on its open side."""
    y = -w - 0.42
    for i in range(3):
        x = -4.6 + i * 4.6
        steel(s, lambda k: plate(k, dark, (x, y, high - 0.17), (4.58, 0.6, 0.035)), 2, 0.4)
        steel(s, lambda k: [k.box(c, (x + p * 1.5, y + 0.02, high - 0.22), (0.06, 0.66, 0.07)) for p in (-1, 1)])
        railing(s, c, [(x - 2.29, y - 0.28, high - 0.15), (x + 2.29, y - 0.28, high - 0.15)], 1.0, step=1.55)


def trolley(s, x, z, c, dark):
    """Winch on four wheels with its drum, motor and gear box; ropes, block, hook and load."""
    for q in (-1, 1):
        steel(s, lambda k: plate(k, c, (x, q * 0.62, z + 0.16), (1.7, 0.16, 0.18)), 1, 0.6)
        steel(s, lambda k: [turned(k, dark, [(0, -0.05), (0.11, -0.05), (0.11, 0.05), (0, 0.05)], 8, lying(x + p * 0.6, q * 0.62, z + 0.11, "Y")) for p in (-1, 1)])
    for p in (-1, 1): steel(s, lambda k: plate(k, c, (x + p * 0.74, 0, z + 0.16), (0.16, 1.07, 0.16)), 1, 0.6)
    drum = T4((x, 0, z + 0.42))
    steel(s, lambda k: turned(k, dark, [(0, -0.5), (0.27, -0.5), (0.27, -0.45), (0.2, -0.45), (0.2, 0.45), (0.27, 0.45), (0.27, 0.5), (0, 0.5)], 12, drum @ rot(-90, "X")), 2, 0.4)
    for q in (-1, 1): steel(s, lambda k: plate(k, c, (x, q * 0.56, z + 0.34), (0.42, 0.08, 0.36)))
    steel(s, lambda k: (turned(k, dark, [(0, -0.26), (0.17, -0.26), (0.17, 0.26), (0, 0.29)], 9, lying(x + 0.62, 0.14, z + 0.42, "Y")), k.box(dark, (x + 0.62, 0.14, z + 0.27), (0.3, 0.5, 0.1)), k.box(dark, (x + 0.4, 0.44, z + 0.42), (0.6, 0.13, 0.42))), 1, 0.5)
    hang = 3.35
    for q in (-1, 1):
        steel(s, lambda k: [pipe(k, dark, [(x + p * 0.18, q * 0.2, hang + 0.28), (x + p * 0.19, q * 0.22, z + 0.42)], 0.011, 4) for p in (-1, 1)], 3, 1.0, 0.2, [Vector((x, q * 0.2, hang + 0.6 + 1.3 * i)) for i in range(3)])
    def block(k):
        for q in (-1, 1): k.box(c, (x, q * 0.13, hang + 0.1), (0.5, 0.03, 0.44))
        turned(k, dark, [(0, -0.24), (0.2, -0.24), (0.2, 0.24), (0, 0.24)], 9, lying(x, 0, hang + 0.18, "Y"))
        k.box(dark, (x, 0, hang - 0.12), (0.2, 0.22, 0.12))
    steel(s, block, 1, 0.7)
    hook = [(0, -0.12), (0, -0.3), (0.1, -0.42), (0.02, -0.55), (-0.12, -0.52), (-0.16, -0.4)]
    steel(s, lambda k: pipe(k, dark, [(x + a, 0, hang + b) for a, b in hook], 0.04, 6))
    top = hang - 0.5; under = 1.25
    for q in (-1, 1): steel(s, lambda k: [pipe(k, dark, [(x, 0, top), (x + p * 0.56, q * 0.5, under + 0.98), (x + p * 0.56, q * 0.5, under)], 0.012, 4) for p in (-1, 1)])
    steel(s, lambda k: ([k.box(dark, (x + p * 0.46, 0, under), (0.12, 1.06, 0.07)) for p in (-1, 1)], [k.box(dark, (x, p * 0.36, under + 0.045), (1.16, 0.1, 0.03)) for p in (-1, 1)]))
    for i in range(3):
        for p in (-1, 1):
            m = T4((x + p * 0.263, 0, under + 0.062 + i * 0.302)) @ rot(s.rng.uniform(-1, 1), "Z")
            s.solid("brick", lambda k: k.box("brick_new", (0, 0, 0.15), (0.52, 0.9, 0.3), m, masonry=True), 2, 0.9, 0.3)


def crane_cabin(s, x, low, c, dark):
    """Driver's cabin on two hangers, glazed towards the load."""
    y, w, d, z0, z1 = -1.2, 1.3, 1.3, 3.62, low - 0.34
    m = T4((x, y, 0))
    steel(s, lambda k: plate(k, c, (0, 0, z0), (w, d, 0.07), m), 2, 0.6)
    steel(s, lambda k: plate(k, c, (0, 0, z1 + 0.03), (w + 0.14, d + 0.14, 0.06), m), 2, 0.6)
    for p in (-1, 1):
        for q in (-1, 1): steel(s, lambda k: k.box(c, (p * (w / 2 - 0.03), q * (d / 2 - 0.03), (z0 + z1) / 2), (0.06, 0.06, z1 - z0 - 0.06), m))
        steel(s, lambda k: k.box(c, (p * 0.45, 0.42, (z1 + low) / 2 + 0.03), (0.09, 0.2, low - z1 - 0.03), m))
    sill = z0 + 0.72
    steel(s, lambda k: plate(k, c, (w / 2 - 0.03, 0, (z0 + sill) / 2 + 0.03), (0.03, d - 0.13, sill - z0 - 0.07), m), 1, 0.5)
    for q in (-1, 1): steel(s, lambda k: plate(k, c, (0, q * (d / 2 - 0.03), (z0 + sill) / 2 + 0.03), (w - 0.13, 0.03, sill - z0 - 0.07), m), 1, 0.5)
    steel(s, lambda k: plate(k, c, (-w / 2 + 0.03, 0.22, (z0 + z1) / 2), (0.03, d - 0.56, z1 - z0 - 0.07), m), 1, 0.5)
    high = z1 - sill; mid = (z1 + sill) / 2
    s.glass((w / 2 - 0.03, 0, mid), (0.008, d - 0.12, high), m, pieces=5)
    s.glass((0, -d / 2 + 0.03, mid), (w - 0.12, 0.008, high), m, pieces=5)
    s.glass((0, d / 2 - 0.03, mid), (w - 0.12, 0.008, high), m, pieces=4)
    steel(s, lambda k: (k.box(dark, (0.3, 0, z0 + 0.5), (0.24, 0.9, 0.9), m), k.box(dark, (-0.2, 0, z0 + 0.45), (0.4, 0.4, 0.08), m), k.box(dark, (-0.2, 0, z0 + 0.22), (0.08, 0.08, 0.4), m), k.box(dark, (-0.38, 0, z0 + 0.75), (0.06, 0.38, 0.5), m)), 1, 0.3)
