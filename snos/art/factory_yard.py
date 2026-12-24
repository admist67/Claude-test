"""What stands in the yard of the brickworks: python factory_yard.py OUT_DIR [name ...]
Fences, tanks, silos, the conveyor gallery, small buildings and stacks; what has wheels is in
factory_machines.py. Everything is destructible; LOOSE things only stand by their own weight."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from factory_steel import *
from fracture import COURSE, HALF, Structure, scatter
from factory_machines import RAIL_TOP, flatcar, forklift, gantry, loco, planking, truck, wagon
from factory_booths import checkpoint, garage, substation
from factory_gear import barrier, cable_drum, dumpster, gas_rack, gate_steel, honor_board, lamp_mast, pipe_rack, pylon, rubble_heap, slab_stack


# ---------------------------------------------------------------- fences and gates

def relief(k, surface, m=O):
    """Concrete fence panel in one closed skin, from the origin along X: rows of low pyramids on
    the front (-Y), a flat back. The pyramids share their edges, there is not one face to spare."""
    x0, x1, z0, z1, y = 0.008, 3.992, 0.03, 2.4, 0.055
    cols, rows, out = 8, 4, 0.07
    gx = [0.15 + 3.7 * i / cols for i in range(cols + 1)]; gz = [0.4 + 1.86 * i / rows for i in range(rows + 1)]
    def face(points):
        flat = [(p[0] / TILE, p[2] / 2.1) if abs(points[0][0] - points[1][0]) + abs(points[1][0] - points[2][0]) > 1e-6 else (p[1] / TILE, p[2] / 2.1) for p in points]
        k.quad(surface, [m @ Vector(p) for p in points], flat)
    for a, b in zip(gx, gx[1:]):
        for c, d in zip(gz, gz[1:]):
            top = ((a + b) / 2, -y - out, (c + d) / 2); ring = [(a, -y, c), (b, -y, c), (b, -y, d), (a, -y, d)]
            for p, q in zip(ring, ring[1:] + ring[:1]): face([p, q, top])
    corner = [(x0, -y, z0), (x1, -y, z0), (x1, -y, z1), (x0, -y, z1)]
    edge = [[(x, -y, gz[0]) for x in gx], [(gx[-1], -y, z) for z in gz], [(x, -y, gz[-1]) for x in gx[::-1]], [(gx[0], -y, z) for z in gz[::-1]]]
    for i in range(4): face([corner[i], corner[(i + 1) % 4], *edge[i][::-1]])
    back = [(x, y, z) for x, _, z in corner]
    face(back[::-1])
    for i in range(4): face([corner[i], back[i], back[(i + 1) % 4], corner[(i + 1) % 4]])


def footing(k, surface="concrete"):
    """Block with a slot that two panels stand in, half of it for the next panel."""
    ring = lambda x, y, z: [Vector(p) for p in ((-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z))]
    loft(k, surface, [ring(0.27, 0.36, -0.05), ring(0.2, 0.25, 0.36)])


def fence_panel(name):
    s = Structure(name, 501)
    s.solid("concrete", lambda k: relief(k, "concrete"), 7, seeds=[Vector(p) for p in ((0.5, 0, 0.5), (0.7, 0, 1.8), (1.7, 0, 1.1), (2.1, 0, 2.1), (2.5, 0, 0.4), (3.2, 0, 1.4), (3.7, 0, 2.2))])
    s.solid("concrete", footing)
    return s


def fence_broken(name):
    """The same panel hit by something: it leans back, is cracked through, and has lost a corner."""
    s = Structure(name, 503); lean = rot(-6, "X")
    seeds = [lean @ Vector(p) for p in ((0.5, 0, 0.6), (0.8, 0, 1.9), (1.7, 0, 1.5), (1.9, 0, 0.4), (2.5, 0, 2.1), (2.9, 0, 1.2), (3.6, 0, 0.5), (3.6, 0, 1.9))]
    def move(i, middle):
        if i == 7: return place(-0.1, -0.75, 0.1 - middle.z, 24, -86)
        far = max(middle.x - 1.2, 0) * 0.02
        return place(far * 0.6, s.rng.uniform(-0.6, 0.6) * far, -far * 0.4, s.rng.uniform(-1, 1), s.rng.uniform(-1.5, 1.0), far * 40)
    rods = [(lean @ Vector((0.1, 0, z)), lean @ Vector((3.9, 0, z)), 0.007) for z in (0.7, 1.75)] + [(lean @ Vector((x, 0, 0.1)), lean @ Vector((x, 0, 2.3)), 0.007) for x in (1.5, 3.1)]
    crumbled(s, "concrete", lambda k: relief(k, "concrete", lean), seeds, move, rods)
    s.solid("concrete", footing)
    return s


# ---------------------------------------------------------------- tanks and silos

def silo(name):
    """Dust silo on four legs: a ring of beams, cone and slide gate below, three courses above."""
    s = Structure(name, 511); r, z0, z1, l = 1.55, 4.15, 9.2, 1.2
    for x in (-l, l):
        for y in (-l, l):
            s.solid("concrete", lambda k: k.box("concrete", (x, y, 0.08), (0.6, 0.6, 0.34), masonry=True))
            steel(s, lambda k: rolled(k, "rust", ibeam(0.2, 0.2, 0.018), (x, y, 0.25), (x, y, z0 - 0.2), (0, 1, 0)), 3)
    for q in (-1, 1):
        steel(s, lambda k: rolled(k, "rust", ibeam(0.16, 0.22), (-l - 0.12, q * l, z0 - 0.1), (l + 0.12, q * l, z0 - 0.1)), 2)
        steel(s, lambda k: rolled(k, "rust", ibeam(0.16, 0.22), (q * l, -l + 0.08, z0 - 0.1), (q * l, l - 0.08, z0 - 0.1)), 2)
        steel(s, lambda k: [bar(k, "rust", (q * (l + 0.1), -p * l, 0.5), (q * (l + 0.1), p * l, 3.6), 0.012, 0.09) for p in (-1, 1)])
    steel(s, lambda k: [bar(k, "rust", (-p * l, l + 0.1, 0.5), (p * l, l + 0.1, 3.6), 0.09, 0.012) for p in (-1, 1)])
    course = (z1 - z0) / 3
    for i in range(3):
        a, b = z0 + i * course, z0 + (i + 1) * course
        for q in range(3):
            e = s.shell("rust" if i == 0 else "paint_grey", "metal", [(r, a), (r, b - 0.09), (r + 0.045, b - 0.085), (r + 0.045, b)], q * 120 + i * 60, q * 120 + i * 60 + 120, 0.02, 3, 2.0, 6)
            drop(e, inwards)
    for q in range(2):
        drop(s.shell("rust", "metal", [(0.2, 2.5), (r - 0.02, z0)], q * 180, q * 180 + 180, 0.02, 3, 2.0, 9), inwards)
        drop(s.shell("paint_grey", "metal", [(r + 0.06, z1), (0.3, z1 + 0.45)], q * 180 + 30, q * 180 + 210, 0.02, 2, 2.0, 9), lambda p, n: n.z < 0.2)
    steel(s, lambda k: (turned(k, "steel_dark", [(0, 1.95), (0.17, 1.95), (0.17, 2.2), (0.24, 2.22), (0.24, 2.5), (0, 2.5)], 10), k.box("steel_dark", (0.28, 0, 2.36), (0.5, 0.34, 0.05))), 1, 0.4)
    steel(s, lambda k: turned(k, "rust", [(0, z1 + 0.42), (0.34, z1 + 0.42), (0.34, z1 + 0.62), (0, z1 + 0.68)], 10), 1, 0.2)
    steel(s, lambda k: pipe(k, "rust", [(1.05, 1.35, 0.9), (1.3, 1.3, 1.3), (1.3, 1.3, 9.6), (1.1, 1.1, 10.2), (0.65, 0.65, 10.3), (0.2, 0.2, z1 + 0.5)], 0.065, 6), 4, 0.4)
    ladder(s, "rust", (0, -r - 0.17, 2.3), (0, -r - 0.17, z1 + 0.9), pieces=3)  # out of reach, and no fifth leg
    for i in range(3):
        def cage(k):
            for j in range(2):
                z = 3.0 + i * 2.3 + j * 1.15
                hoop = [Vector((0.36 * math.cos(a), -r - 0.2 - 0.62 * math.sin(a), z)) for a in (0, 0.9, 2.24, math.pi)]
                for p, q in zip(hoop, hoop[1:]): bar(k, "rust", p, q, 0.01, 0.05)
            for a in (0.9, 2.24): bar(k, "rust", (0.36 * math.cos(a), -r - 0.2 - 0.63 * math.sin(a), 2.95 + i * 2.3), (0.36 * math.cos(a), -r - 0.2 - 0.63 * math.sin(a), 5.2 + i * 2.3), 0.04, 0.012)
            for q in (-1, 1):
                bar(k, "rust", (q * 0.36, -r - 0.2, 3.0 + i * 2.3), (q * 0.2, -r - 0.17, 3.0 + i * 2.3), 0.04, 0.012)
                bar(k, "rust", (q * 0.2, -r - 0.17, 4.6 + i * 2.2), (q * 0.2, -r + 0.03, 4.6 + i * 2.2), 0.04, 0.012)
        steel(s, cage)
    ring = [Vector((1.5 * math.cos(math.radians(a)), 1.5 * math.sin(math.radians(a)), z1 + 0.01)) for a in range(-75, 256, 30)]
    railing(s, "rust", ring[:6], 0.95); railing(s, "rust", ring[5:], 0.95)
    return s


def inwards(p, n):
    """Test for drop(): faces of a round shell, standing round the Z axis, that look inwards."""
    return n.x * p.x + n.y * p.y < -0.01


def fuel_drum(name):
    s = Structure(name, 521); s.fuel = 50000
    p = [(0, 0), (0.285, 0), (0.285, 0.27), (0.302, 0.29), (0.285, 0.31), (0.285, 0.57), (0.302, 0.59), (0.285, 0.61), (0.285, 0.9), (0.258, 0.88), (0, 0.88)]
    def draw(k):
        turned(k, "fuel_red", p, 11); k.box("fuel_red", (0.15, 0.05, 0.885), (0.07, 0.07, 0.03))
    steel(s, draw, 5, 0.1)
    return s


def fuel_tank(name):
    """Fuel cistern lying on two concrete cradles: dished ends, a hatch with a railing, a ladder at
    the front, a valve below. Red with a white band, like everything here that explodes."""
    s = Structure(name, 525); s.fuel = 260000; r, z = 1.08, 1.62
    for q in (-1, 1):
        s.solid("concrete", lambda k: rolled(k, "concrete", [(-1.0, -0.05), (1.0, -0.05), (1.0, 1.05), (0.86, 1.05), (0.6, 0.78), (0.3, 0.61), (0, 0.56), (-0.3, 0.61), (-0.6, 0.78), (-0.86, 1.05), (-1.0, 1.05)], (q * 1.75 - 0.18, 0, 0), (q * 1.75 + 0.18, 0, 0)), 5)
        drop(shell_end(s, q, r, z), lambda p, n: n.x * q < -0.5)
    way = T4((0, 0, z)) @ rot(90, "Y")
    for i, (a, b, c) in enumerate(((-2.75, -0.95, "fuel_red"), (-0.95, 0.95, "paint_white"), (0.95, 2.75, "fuel_red"))):
        lip = [(r, a), (r, b)] if c == "paint_white" else [(r + 0.03, a), (r + 0.03, a + 0.06), (r, a + 0.07), (r, b - 0.07), (r + 0.03, b - 0.06), (r + 0.03, b)]
        for q in range(3):
            e = s.shell(c, "metal", lip, q * 120 + i * 60, q * 120 + i * 60 + 120, 0.025, 4, 1.4, 6, way)
            e.fill = 2.0; upright(e)
            drop(e, lambda p, n: n.y * p.y + n.z * (p.z - z) < 0)
    steel(s, lambda k: turned(k, "steel_dark", [(0, z + r - 0.04), (0.3, z + r - 0.04), (0.3, z + r + 0.16), (0.35, z + r + 0.16), (0.35, z + r + 0.21), (0, z + r + 0.25)], 12), 1, 0.4)
    ladder(s, "steel_dark", (0, -r - 0.24, 0.0), (0, -r - 0.24, z + r + 0.75), pieces=2)
    steel(s, lambda k: [k.box("steel_dark", (x, -0.72, z + r - 0.03), (0.05, 1.1, 0.05)) for x in (-0.19, 0.19)])
    steel(s, lambda k: plate(k, "steel_dark", (0, -0.72, z + r + 0.01), (1.3, 0.62, 0.03)), 1, 0.5)
    for q in (-1, 1): railing(s, "steel_dark", [(q * 0.62, -1.0, z + r + 0.02), (q * 0.62, -0.42, z + r + 0.02), (q * 0.62, 0.5, z + r - 0.08)], 0.72, step=0.9)
    steel(s, lambda k: (pipe(k, "steel_dark", [(2.2, -0.3, z - r + 0.1), (2.2, -0.3, 0.42), (2.2, -1.2, 0.42), (2.2, -1.2, 0.2)], 0.055, 6), turned(k, "steel_dark", [(0, -0.12), (0.11, -0.12), (0.11, 0.12), (0, 0.12)], 8, lying(2.2, -0.75, 0.42, "Y"))), 2, 0.5)
    steel(s, lambda k: (turned(k, "fuel_red", [(0.11, -0.012), (0.14, -0.012), (0.14, 0.012), (0.11, 0.012), (0.11, -0.012)], 9, T4((2.2, -0.75, 0.68))), k.box("fuel_red", (2.2, -0.75, 0.68), (0.25, 0.03, 0.02)), k.box("steel_dark", (2.2, -0.75, 0.6), (0.03, 0.03, 0.15))), 1, 0.6)
    return s


def shell_end(s, q, r, z):
    """Dished end of a lying tank; its paint is laid on flat, so that stains run down."""
    def draw(k):
        turned(k, "fuel_red", [(0, 0), (r + 0.03, 0), (r + 0.03, 0.04), (r * 0.9, 0.13), (r * 0.6, 0.22), (0, 0.27)], 18, T4((q * 2.75, 0, z)) @ rot(90 * q, "Y"))
        k.uvs = [[(k.verts[v].y / TILE, k.verts[v].z / TILE) for v in f] for f in k.faces]
    return steel(s, draw, 4, 0.12, 1.4)


# ---------------------------------------------------------------- hopper and gallery

BAY, RISE = 3.0, 4.0 / 18.0
SLOPE = Matrix(((1, 0, 0, 0), (0, 1, 0, 0), (RISE, 0, 1, 1.2), (0, 0, 0, 1)))  # level -> climbing
FRAME = 3.0  # joints of stringers, portals and legs: weight looks for the strongest way down
BELT = 0.3  # the belt runs beside the middle, the walk on its other side


def climb(s, material, draw, pieces=1, fill=1.0, joint=0.1):
    """An element drawn as if the gallery were level, then set on its slope: uprights stay upright.
    Sheets, floor and belt hang on weak joints, so that only the frame carries from leg to leg."""
    def on_slope(k):
        draw(k); k.verts = [SLOPE @ v for v in k.verts]
    level = s._kit(); draw(level)
    lo, hi = [[f(v[i] for v in level.verts) for i in range(3)] for f in (min, max)]
    return s.solid(material, on_slope, pieces, fill, joint, scatter(s.rng, lo, hi, pieces, SLOPE))


def gallery(name):
    """Conveyor gallery from the hopper up to the press shop, X = 0 ... 18. The floor climbs from 1.2
    to 5.2 m. Portals of steel with corrugated sheets on them, small windows, a belt inside."""
    s = Structure(name, 561); s.fine = False
    rust, dark = "rust", "steel_dark"; w, eave, ridge = 1.22, 2.25, 2.68
    for i in range(7):
        s.cluster = min(i // 2, 2); x = min(max(i * BAY, 0.05), 17.95)
        climb(s, "metal", lambda k: [k.box(dark, (x, q * (w - 0.05), eave / 2 - 0.12), (0.08, 0.08, eave + 0.2)) for q in (-1, 1)], 2, joint=FRAME)
        climb(s, "metal", lambda k: [bar(k, dark, (x, q * w, eave), (x, q * 0.03, ridge - 0.02), 0.07, 0.08) for q in (-1, 1)], 2)
        climb(s, "metal", lambda k: k.box(dark, (x, 0, -0.17), (0.1, 2 * w - 0.2, 0.2)), joint=FRAME)
    for i in range(6):
        s.cluster = i // 2; a = i * BAY
        for q in (-1, 1): climb(s, "metal", lambda k: rolled(k, dark, channel(0.09 * -q, 0.28, 0.02), (a + 0.022, q * (w - 0.01), -0.19), (a + BAY - 0.022, q * (w - 0.01), -0.19)), 2, joint=FRAME)
        climb(s, "wood", lambda k: planking(k, "wood_old", "wood_old", (a + BAY / 2, w - 0.1, -0.025), (a + BAY / 2, -w + 0.1, -0.025), BAY - 0.01, 12, (1, 0, 0)), 3)
        gallery_walls(s, i, a, w, eave, rust, dark)
        for q in (-1, 1):
            if (i, q) == (3, -1): continue  # the wind took this one
            if q > 0: climb(s, "metal", lambda k: rolled(k, rust, [(-0.16, -0.045), (0, 0.0), (0.16, -0.045), (0.16, -0.035), (0, 0.012), (-0.16, -0.035)], (a, 0, ridge + 0.09), (a + BAY - 0.004, 0, ridge + 0.09)))
            edgeless(climb(s, "metal", lambda k: rolled(k, rust, ribbed(BAY - 0.01, 8, 0.035), (a + BAY / 2, q * 1.36, eave), (a + BAY / 2, q * 0.015, ridge + 0.045)), 3, 0.5))
    s.cluster = 2
    for x, wide in ((0.06, 0), (6, 0), (12, 0.45), (17.5, 0.45)):
        s.cluster = min(int(x // 6), 2); trestle(s, x, wide, rust)
    gallery_belt(s, dark)
    return s


def gallery_walls(s, i, a, w, eave, rust, dark):
    """Two sheets a bay on both sides, some with a window. One sheet is gone, one hangs askew."""
    for q in (-1, 1):
        y, up = q * (w + 0.005), (0, q, 0)
        for j in range(2):
            x = a + 0.75 + j * 1.5; key = (i, j, q); wide = 1.49
            if key == (2, 1, -1): continue
            window_here = (i + j) % 2 == 0
            def cladding(z0, z1, pieces):
                skew = 7 if key == (4, 0, -1) and z0 < 0 else 0
                def draw(k):
                    rolled(k, rust, ribbed(wide, 5, 0.03), (x, y, z0), (x, y, z1), up)
                    if skew:
                        turn = T4((x - 0.7, y, z1)) @ rot(-skew, "Y") @ T4((0.0, -0.03, -0.05)) @ T4((0.7 - x, -y, -z1))
                        k.verts = [turn @ v for v in k.verts]
                edgeless(climb(s, "metal", draw, pieces, 0.5))
            if not window_here:
                cladding(-0.34, eave + 0.04, 3); continue
            cladding(-0.34, 0.98, 2); cladding(1.62, eave + 0.04, 1)
            def sash(k):
                for z in (1.0, 1.6): k.box(dark, (x, q * w, z), (wide, 0.06, 0.05))
                for dx in (-0.72, 0, 0.72): k.box(dark, (x + dx, q * w, 1.3), (0.045, 0.05, 0.55))
            climb(s, "metal", sash)
            for dx in (-1, 1):
                if s.rng.random() < 0.8: climb(s, "glass", lambda k: k.box("glass", (x + dx * 0.36, q * w, 1.3), (0.67, 0.006, 0.55)), 3)


def trestle(s, x, wide, rust):
    """Two raking posts, or four when `wide` apart along the gallery, with crossed bracing."""
    top = (SLOPE @ Vector((x, 0, -0.34))).z; ends = (-wide, wide) if wide else (0,)
    at = lambda dx, q, z: Vector((x + dx, q * (1.4 - 0.32 * z / top), z))
    for dx in ends:
        for q in (-1, 1):
            s.solid("concrete", lambda k: k.box("concrete", (x + dx, q * 1.4, 0.06), (0.42, 0.42, 0.3), masonry=True))
            steel(s, lambda k: rolled(k, rust, ibeam(0.15, 0.15, 0.016), at(dx, q, 0.2), at(dx, q, top + dx * RISE), (1, 0, 0)), max(2, round(top / 1.2)), joint=FRAME)
        steel(s, lambda k: bar(k, rust, at(dx, -1, top - (0.07 if wide else 0.0)) + UP * dx * RISE, at(dx, 1, top - (0.07 if wide else 0.0)) + UP * dx * RISE, 0.09, 0.16), joint=FRAME)
        rows = max(1, round((top - 0.4) / 2.1))
        for i in range(rows):
            z0, z1 = 0.4 + (top - 0.6) * i / rows, 0.4 + (top - 0.6) * (i + 1) / rows
            steel(s, lambda k: [bar(k, rust, at(dx, -p, z0), at(dx, p, z1), 0.012, 0.08) for p in (-1, 1)] + ([bar(k, rust, at(dx, -1, z0), at(dx, 1, z0), 0.05, 0.05)] if i else []))
    if wide:
        for q in (-1, 1):
            steel(s, lambda k: k.box(rust, (0, 0, 0), (1, 1, 1), Matrix(((1.1, 0, 0, x), (0, 0.14, 0, q * 1.13), (1.1 * RISE, 0, 0.1, top - 0.045), (0, 0, 0, 1)))), joint=FRAME)
            rows = round(top / 1.7)
            steel(s, lambda k: [bar(k, rust, at(-wide if i % 2 else wide, q, 0.4 + (top - 0.6) * i / rows), at(wide if i % 2 else -wide, q, 0.4 + (top - 0.6) * (i + 1) / rows), 0.05, 0.05) for i in range(rows)], 2)


def gallery_belt(s, dark):
    """Troughed belt on rollers with lumps of clay on it; starts low under the hopper's chute."""
    s.inside = True
    height = lambda x: 0.75 if x >= BAY else 0.2 + 0.55 * max(x, 0.0) / BAY
    for i in range(6):
        s.cluster = i // 2; a, b = max(i * BAY, 0.12), min((i + 1) * BAY, 17.9); za, zb = height(a), height(b)
        climb(s, "metal", lambda k: [bar(k, dark, (a, BELT + q * 0.38, za), (b - 0.004, BELT + q * 0.38, zb), 0.05, 0.12) for q in (-1, 1)], 2)
        trough = [(-0.36, 0.11), (-0.2, 0.03), (0.2, 0.03), (0.36, 0.11), (0.36, 0.125), (0.2, 0.046), (-0.2, 0.046), (-0.36, 0.125)]
        climb(s, "wood", lambda k: rolled(k, "rubber", trough, (a, BELT, za), (b - 0.004, BELT, zb)), 3)
        def legs(k):
            for x in (a + 0.45, a + 1.95):
                for q in (-1, 1): k.box(dark, (x, BELT + q * 0.38, height(x) / 2 - 0.03), (0.05, 0.05, height(x) - 0.06))
                k.box(dark, (x, BELT, height(x) - 0.02), (0.07, 0.7, 0.07))
        climb(s, "metal", legs, 2)
        for _ in range(2):
            x = a + s.rng.uniform(0.3, 2.6)
            if height(x) == 0.75: climb(s, "brick", lambda k: [k.box("brick_raw", (x + d, BELT + s.rng.uniform(-0.05, 0.05), 0.87 - e * 0.02), (0.3 - e * 0.05, 0.28, 0.16), jitter=0.045) for d, e in ((0, 0), (0.33, 1))], 2)
    for x, r in ((0.16, 0.1), (17.75, 0.17)): climb(s, "metal", lambda k: turned(k, dark, [(0, -0.42), (r, -0.42), (r, 0.42), (0, 0.42)], 9, lying(x, BELT, height(x), "Y")), 1, 0.5)
    s.inside = False


def hopper(name):
    """Receiving hopper for clay: a ramp for the loader (-X), a steel bin on concrete posts, a chute
    at +X that ends over the belt of the gallery, a canopy with a sheet missing."""
    s = Structure(name, 571); s.fine = False; dark, rust = "steel_dark", "rust"
    x0, x1, w, rim = -0.1, 2.42, 1.3, 2.85; mid = (x0 + x1) / 2
    for q in (-1, 1):
        s.solid("concrete", lambda k: rolled(k, "concrete", [(-2.5, -0.05), (-0.25, -0.05), (-0.25, 1.42), (-0.6, 1.42), (-2.5, 0.22)], (0, q * 1.42, 0), (0, q * 1.6, 0), UP) if q < 0 else rolled(k, "concrete", [(0.25, -0.05), (2.5, -0.05), (2.5, 0.22), (0.6, 1.42), (0.25, 1.42)], (0, 1.6, 0), (0, 1.42, 0), UP), 5)
    for i in range(2):
        a, b = -2.5 + i * 1.0, -1.5 + i * 1.25
        s.solid("concrete", lambda k: loft(k, "concrete", [[Vector((x, y, z)) for y, z in ((-1.415, -0.05), (1.415, -0.05), (1.415, 0.02 + (x + 2.5) * 0.52), (-1.415, 0.02 + (x + 2.5) * 0.52))] for x in (a, b)]), 5)
    for x in (x0 + 0.18, x1 - 0.18):
        for q in (-1, 1):
            s.solid("concrete", lambda k: k.box("concrete", (x, q * (w - 0.02), 0.76), (0.34, 0.34, 1.62), masonry=True), 3)
            steel(s, lambda k: rolled(k, dark, ibeam(0.12, 0.12, 0.014), (x, q * (w + 0.12), 1.4), (x, q * (w + 0.12), 4.52 + q * 0.2), (1, 0, 0)), 3)
        steel(s, lambda k: plate(k, dark, (x, 0, 1.66), (0.12, 2 * w, 0.18)), 2)
    for q in (-1, 1): steel(s, lambda k: plate(k, dark, (mid, q * (w - 0.04), 1.66), (x1 - x0 - 0.5, 0.12, 0.18)), 2)
    hopper_bin(s, x0, x1, w, rim, rust, dark)
    for i in range(3):
        s.solid("brick", lambda k: k.box("brick_raw", (mid + (i - 1) * 0.42, s.rng.uniform(-0.2, 0.2), 2.3 + 0.1 * (i % 2)), (0.5, 0.75, 0.36), rot(i * 25, "Z"), jitter=0.09), 2, 1.0, 0.4)
    for q in (-1, 1): steel(s, lambda k: bar(k, dark, (x0 - 0.35, q * (w + 0.12), 4.58 + q * 0.2), (x1 + 0.1, q * (w + 0.12), 4.58 + q * 0.2), 0.08, 0.12), 2)
    for x in (x0, mid, x1): steel(s, lambda k: bar(k, dark, (x, -1.95, 4.6 - 0.26), (x, 1.95, 4.6 + 0.29), 0.07, 0.09), 2)
    for i in range(3):
        for q in (-1, 1):
            if (i, q) == (2, -1): continue
            x = x0 - 0.4 + (i + 0.5) * 1.0
            sheet(s, rust, ribbed(1.02, 4, 0.03), (x, q * 1.0 - 1.02, 4.665 + (q * 1.0 - 1.02) * 0.141), (x, q * 1.0 + 1.02, 4.665 + (q * 1.0 + 1.02) * 0.141), UP, 2, 0.7)
    return s


def hopper_bin(s, x0, x1, w, rim, rust, dark):
    """Four sloping plates under an upright rim, ribs outside, a grate, the chute."""
    mid = (x0 + x1) / 2; half = (x1 - x0) / 2; low, h0 = 1.8, 0.32; t = 0.02
    def side(yaw, long, off):
        m = T4((mid, 0, 0)) @ rot(yaw, "Z")
        def draw(k):
            wall = lambda d: [m @ Vector(p) for p in ((-long + d, -off + d, rim), (long - d, -off + d, rim), (long - d, -off + d, 2.4), (h0 - d, -h0 + d, low), (-h0 + d, -h0 + d, low), (-long + d, -off + d, 2.4))]
            a, b = wall(0.0), wall(t)
            uv = lambda p: ((m.inverted() @ p).x / TILE, p.z / 1.6)
            for q in ((0, 1, 2, 5), (5, 2, 3, 4)):
                k.quad(rust, [a[i] for i in q[::-1]], [uv(a[i]) for i in q[::-1]]); k.quad(rust, [b[i] for i in q], [uv(b[i]) for i in q])
            for i in range(6): j = (i + 1) % 6; k.quad(rust, [a[i], a[j], b[j], b[i]])
        steel(s, draw, 4, 1.0, 1.0)
        def ribs(k):
            k.box(dark, (0, -off - 0.03, rim - 0.04), (2 * long + 0.1, 0.06, 0.08), m)
            for x in (-0.5, 0.5): bar(k, dark, m @ Vector((x * long * 1.1, -off - 0.03, 2.4)), m @ Vector((x * h0 * 1.4, -h0 - 0.05, low + 0.05)), 0.05, 0.07)
        steel(s, ribs)
    for yaw, long, off in ((0, half, w - 0.06), (180, half, w - 0.06), (90, w - 0.062, half - 0.002), (270, w - 0.062, half - 0.002)): side(yaw, long, off)
    steel(s, lambda k: [k.box(dark, (mid, y, rim - 0.12), (2 * half - 0.06, 0.03, 0.08)) for y in (-0.8, -0.4, 0, 0.4, 0.8)], 2)
    steel(s, lambda k: k.box(dark, (mid, 0, low - 0.03), (0.72, 0.8, 0.08)))
    # The chute leads to the belt, which lies beside the middle.
    def chute(k):
        trough = ((-0.26, 0.18), (-0.26, 0), (0.26, 0), (0.26, 0.18), (0.24, 0.18), (0.24, 0.02), (-0.24, 0.02), (-0.24, 0.18))
        loft(k, rust, [[Vector((x, y + dy, z + dz)) for dy, dz in trough] for x, y, z in ((mid - 0.3, 0.05, 1.67), (2.62, BELT, 1.5))])
    steel(s, chute, 2)


# ---------------------------------------------------------------- the railway

def track(name):
    """Six metres of rails from the origin along X. A lorry and a walker get over it: the ballast
    is a low bank, the sleepers stick out by a hand, the rail heads are at RAIL_TOP."""
    s = Structure(name, 531); s.fine = False; L = 6.0
    ring = lambda x: [Vector(p) for p in ((x, -1.3, -0.03), (x, -1.0, 0.075), (x, 1.0, 0.075), (x, 1.3, -0.03))]
    s.solid("concrete", lambda k: loft(k, "ballast", [ring(0), ring(L)]), 4, 0.5)
    for i in range(10):
        x = (i + 0.5) * L / 10
        s.timber("sleeper", (x + s.rng.uniform(-0.02, 0.02), s.rng.uniform(-0.03, 0.03), 0.055), (0.24, 2.45, 0.13), rot(s.rng.uniform(-0.8, 0.8), "Z"), pieces=1, end="sleeper")
    rail = [(-0.065, 0), (0.065, 0), (0.065, 0.014), (0.012, 0.03), (0.012, 0.095), (0.034, 0.1), (0.034, 0.135), (-0.034, 0.135), (-0.034, 0.1), (-0.012, 0.095), (-0.012, 0.03), (-0.065, 0.014)]
    for q in (-1, 1): steel(s, lambda k: rolled(k, "rail", rail, (0, q * 0.795, RAIL_TOP - 0.135), (L, q * 0.795, RAIL_TOP - 0.135)), 3)
    return s


def buffer_stop(name):
    """End of the track: bent rails hold a heavy beam. The wagons come from -X."""
    s = Structure(name, 535); s.fine = False
    for q in (-1, 1):
        steel(s, lambda k: pipe(k, "rail", [(-0.35, q * 0.8, 0.02), (-0.35, q * 0.8, 1.02)], 0.07, 4))
        steel(s, lambda k: pipe(k, "rail", [(-0.33, q * 0.8, 1.0), (0.5, q * 0.8, 0.0)], 0.06, 4), 2)
        steel(s, lambda k: pipe(k, "rail", [(-0.5, q * 0.8, 0.06), (0.5, q * 0.8, 0.06)], 0.05, 4), 1)
    s.timber("sleeper", (-0.46, 0, 1.0), (0.2, 2.6, 0.32), pieces=4, end="sleeper")
    for y in (-0.55, 0.55): steel(s, lambda k: k.box("fuel_red", (-0.58, y, 1.0), (0.035, 0.5, 0.26)))
    return s


# ---------------------------------------------------------------- stacks

def container(name):
    """Shipping container along X: ribbed walls in a frame with corner castings, doors at +X, one of
    them open. Painted by the map: container_blue may be swapped."""
    s = Structure(name, 551); s.fine = False
    c, dark = "container_blue", "steel_dark"; L, W, H = 6.0, 2.4, 2.5; x1, y1 = L / 2 - 0.08, W / 2 - 0.08
    for x in (-1, 1):
        for y in (-1, 1):
            steel(s, lambda k: k.box(c, (x * x1, y * y1, H / 2), (0.14, 0.14, H - 0.24), masonry=True), 1, 0.4)
            steel(s, lambda k: [k.box(dark, (x * (x1 + 0.005), y * (y1 + 0.005), z), (0.165, 0.165, 0.125)) for z in (0.0625, H - 0.0625)])
        steel(s, lambda k: plate(k, c, (x * x1, 0, 0.1), (0.12, W - 0.32, 0.17)), 1, 0.5)
        steel(s, lambda k: plate(k, c, (x * x1, 0, H - 0.08), (0.1, W - 0.32, 0.12)), 1, 0.5)
    for q in (-1, 1):
        steel(s, lambda k: plate(k, c, (0, q * (y1 + 0.02), 0.1), (L - 0.33, 0.06, 0.16)), 2, 0.7)
        steel(s, lambda k: plate(k, c, (0, q * (y1 + 0.02), H - 0.07), (L - 0.33, 0.06, 0.08)), 2, 0.7)
        for i in range(2):
            a = -2.85 + i * 2.85
            # The waves go inwards; the skin faces out on either side.
            sheet(s, c, ribbed(2.86, 10, 0.045), (a + 1.425, q * (y1 + 0.035), 0.17), (a + 1.425, q * (y1 + 0.035), H - 0.1), (0, -q, 0), 4)
    sheet(s, c, ribbed(2.1, 7, 0.045), (-x1 - 0.03, 0, 0.17), (-x1 - 0.03, 0, H - 0.13), (1, 0, 0), 3)
    for i in range(3): sheet(s, c, ribbed(2.24, 5, 0.025), (-2.88 + i * 1.92, 0, H - 0.055), (-2.88 + (i + 1) * 1.92, 0, H - 0.055))
    for i in range(4): s.timber("wood_old", (-2.14 + i * 1.43, 0, 0.17), (1.425, 2.16, 0.035), pieces=2, end="wood_old")
    steel(s, lambda k: [k.box(dark, (x * 1.15, 0, 0.1), (0.06, 2.2, 0.09)) for x in (-2, -1, 0, 1, 2)])
    for q in (-1, 1):  # doors, hinged at the outer posts
        m = T4((x1 + 0.02, q * (y1 - 0.075), 0.2)) @ rot(-q * 90 + (118 if q < 0 else -4), "Z")
        w, h = 1.03, H - 0.35
        steel(s, lambda k: k.box(c, (w / 2, 0, h / 2), (w, 0.045, h), m, masonry=True), 2, 0.5)
        def fittings(k):
            for z in (0.18, 0.62, 1.52, 1.96): k.box(c, (w / 2, 0.034 * q, z), (w - 0.1, 0.03, 0.26 if 0.5 < z < 1.6 else 0.12), m)
            for x in (0.26, 0.76):
                bar(k, dark, m @ Vector((x, 0.075 * q, 0.02)), m @ Vector((x, 0.075 * q, h - 0.02)), 0.035, 0.035)
                k.box(dark, (x + 0.13, 0.095 * q, 0.86), (0.3, 0.02, 0.045), m)
        steel(s, fittings, 1, 0.6)
    return s


def brick_stack(name):
    """Pallet of new bricks, set in blocks of a few that part easily. The whole ones show only
    what looks outwards."""
    s = Structure(name, 541); s.fine = False
    for y in (-0.42, 0, 0.42): s.timber("wood_old", (0, y, 0.05), (1.2, 0.09, 0.1), pieces=1, end="wood_old")
    for i in range(3): s.timber("wood_old", (-0.4 + i * 0.4, 0, 0.114), (0.36, 1.0, 0.026), pieces=1, end="wood_old")
    w, d, h = 4 * HALF, 0.42, 3 * COURSE
    for z in range(4):
        for x in (-1, 1):
            for y in (-1, 1):
                if (z, x, y) == (3, 1, -1): continue
                at = place(x * (w / 2 + 0.004) + s.rng.uniform(-0.008, 0.008), y * (d / 2 + 0.004) + s.rng.uniform(-0.008, 0.008), 0.128 + z * (h + 0.002), s.rng.uniform(-0.7, 0.7))
                s.solid("brick", lambda k: k.box("brick_new", (0, 0, h / 2), (w, d, h), at, masonry=True), 1, 0.9, 0.12)
    for x, y, yaw, n in ((0.16, -0.2, 8, 0), (0.42, -0.24, 80, 0), (0.17, -0.19, 14, 1)):
        s.solid("brick", lambda k: k.box("brick_new", (0, 0, 0.0325), (0.25, 0.12, 0.065), place(x, y, 0.128 + 3 * (h + 0.002) + n * 0.066, yaw), masonry=True), 1, 1.0, 0.1)
    return s


ALL = {
    "fence_panel": fence_panel, "fence_broken": fence_broken, "silo": silo, "fuel_drum": fuel_drum, "track": track, "buffer_stop": buffer_stop,
    "brick_stack": brick_stack, "wagon": wagon, "flatcar": flatcar, "loco": loco, "truck": truck,
    "forklift": forklift, "gantry": gantry, "container": container, "fuel_tank": fuel_tank, "gallery": gallery,
    "hopper": hopper, "barrier": barrier, "gate_steel": gate_steel, "pipe_rack": pipe_rack, "lamp_mast": lamp_mast,
    "pylon": pylon, "slab_stack": slab_stack, "cable_drum": cable_drum, "gas_rack": gas_rack,
    "honor_board": honor_board, "dumpster": dumpster, "rubble_heap": rubble_heap,
    "garage": garage, "substation": substation, "checkpoint": checkpoint,
}
LOOSE = {"fuel_drum", "brick_stack", "wagon", "flatcar", "loco", "truck", "forklift", "container", "slab_stack", "cable_drum", "gas_rack", "dumpster", "rubble_heap"}
GROUND = {"wagon": 0.3, "flatcar": 0.3, "loco": 0.3}  # how high above the earth something may end and still stand on it: wheels on rails


if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        finish(ALL[name](name)).save(f"{out}/{name}", GROUND.get(name, 0.06), name in LOOSE)
