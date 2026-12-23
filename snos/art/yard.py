"""Yards, road side, trees and the water tower: python yard.py OUT_DIR [name ...]
Like the houses these are destructible; the small ones only stand on the ground (LOOSE)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import Kit, place, TILE
from fracture import Element, Part, Structure, voronoi, COURSE, HALF
from parts import *

O = Matrix.Identity(4)


def metal(s, draw, pieces=1, fill=0.4, joint=1.0): return s.solid("metal", draw, pieces, fill, joint)
def wood(s, draw, pieces=1, fill=1.0, joint=1.0): return s.solid("wood", draw, pieces, fill, joint)
def drum(s, surface, profile, m=O, pieces=2, fill=0.08, sides=16, material="metal"): return s.solid(material, lambda k: k.lathe(surface, profile, sides, m=m), pieces, fill)


def picket(s, L=4.8, H=1.12, surface="paint_blue", skip=0.06):
    """Section of a garden fence from the origin along X; the last post belongs to the next one."""
    for i in range(2):
        x = i * L / 2
        s.timber("wood_old", (x, 0.07, H / 2 - 0.05), (0.1, 0.1, H + 0.3), pieces=3)
        for z in (0.32, H - 0.24): s.timber("wood_old", (x + L / 4, 0.0, z), (L / 2 - 0.004, 0.035, 0.08), pieces=2)
    n = round(L / 0.16)
    for i in range(n):
        if s.rng.random() < skip: continue
        h = H + s.rng.uniform(-0.03, 0.03); w = 0.045
        m = place((i + 0.5) * L / n, -0.03, 0.07, 0, 0, s.rng.gauss(0, 1.3))
        def draw(k):
            front = [(-w, 0), (w, 0), (w, h - 0.07), (0, h), (-w, h - 0.07)]
            uv = [(p[0] / TILE + i * 0.13, p[1] / TILE) for p in front]
            a, b = [m @ Vector((x, -0.011, z)) for x, z in front], [m @ Vector((x, 0.011, z)) for x, z in front]
            k._face(a, uv, surface); k._face(b[::-1], uv[::-1], surface)
            for j in range(5):
                q = (j + 1) % 5; k._face([a[q], a[j], b[j], b[q]], [uv[q], uv[j], uv[j], uv[q]], surface)
        wood(s, draw, 2 if s.rng.random() < 0.15 else 1, joint=0.7)


def fence_picket(name): s = Structure(name, 11); picket(s); return s


def fence_board(name):
    """Tall blind fence between back yards."""
    s = Structure(name, 21); L, H = 4.8, 1.75
    for i in range(2):
        x = i * L / 2
        s.timber("wood_old", (x, 0.09, H / 2 - 0.05), (0.12, 0.12, H + 0.25), pieces=3)
        for z in (0.35, H - 0.3): s.timber("wood_old", (x + L / 4, 0.0, z), (L / 2 - 0.004, 0.05, 0.1), pieces=2)
    n = 27
    for i in range(n):
        if s.rng.random() < 0.05: continue
        h = H + s.rng.uniform(-0.06, 0.05)
        s.timber("wood_old", ((i + 0.5) * L / n, -0.04, h / 2 + 0.04), (L / n - 0.006, 0.024, h), place(0, 0, 0, 0, 0, s.rng.gauss(0, 0.1)), pieces=2 if s.rng.random() < 0.3 else 1, joint=0.7)
    return s


def fence_rails(name):
    """Two poles between posts round the pasture."""
    s = Structure(name, 31); L = 4.8
    for i in range(2):
        s.log((i * L / 2, 0, -0.2), (i * L / 2 + s.rng.uniform(-0.03, 0.03), 0, 1.2), 0.065, 3)
        for z in (0.5, 0.98): s.log((i * L / 2 - 0.1, -0.1, z + s.rng.uniform(-0.05, 0.05)), (i * L / 2 + L / 2 + 0.1, -0.1, z + s.rng.uniform(-0.05, 0.05)), 0.042, 4)
    return s


def gate(name, W=1.2, H=1.12, surface="paint_blue", leaves=1, ajar=35):
    s = Structure(name, 41 + int(W * 10))
    for x in (0, W): s.timber("wood_old", (x, 0, H / 2 + 0.05), (0.13, 0.13, H + 0.5), pieces=4)
    w = (W - 0.15) / leaves
    for q in range(leaves):
        g = place(0.075 if q == 0 else W - 0.075, -0.02, 0.1, ajar if q == 0 else 180 - ajar * 0.4)
        y = 0
        n = round(w / 0.16)
        for i in range(n): s.timber(surface, ((i + 0.5) * w / n, y, H / 2), (0.09, 0.022, H), g, pieces=2, joint=0.8)
        for z in (0.2, H - 0.22): s.timber("wood_old", (w / 2, y + 0.03, z), (w - 0.02, 0.035, 0.08), g, pieces=max(1, round(w)))
        a = math.atan2(H - 0.42, w)
        s.timber("wood_old", (0, 0, 0), (w / math.cos(a) - 0.15, 0.03, 0.07), g @ T4((w / 2, y + 0.03, H / 2 - 0.01)) @ rot(-math.degrees(a), "Y"), pieces=2)
    return s


def pole(name, lamp_on=False):
    """Electric pole; wires are hung by the game on the insulators at INSULATORS."""
    s = Structure(name, 61); H = 7.2
    k = s._kit(); k.log("wood_old", (0, 0, -0.3), (0, 0, H), 0.14, sides=10, taper=0.28)
    s._add(s._grain(k, O, Vector((0, 0, H / 2)), Vector((0.1, 0.1, H / 2)), 2, 9))
    s.solid("concrete", lambda k: k.log("concrete", (0.23, 0, -0.3), (0.21, 0, 1.4), 0.1, end="concrete", sides=8), 3)
    for z in (0.35, 1.15): metal(s, lambda k: k.box("rust", (0.1, 0, z), (0.5, 0.34, 0.03)))
    s.timber("wood_old", (0, -0.14, H - 0.45), (1.5, 0.1, 0.12), pieces=3)
    for dx in (-0.65, 0.65, 0.22):
        s.solid("glass", lambda k: k.lathe("paint_white", [(0, 0), (0.045, 0.0), (0.03, 0.08), (0.05, 0.10), (0.03, 0.17), (0, 0.18)], 8, (dx, -0.14, H - 0.385)), 2)
    if lamp_on:
        metal(s, lambda k: k.tube("steel_dark", [(-0.1, 0, H - 1.1), (-1.0, 0, H - 0.75)], 0.025, 6, "steel_dark"), 1, 0.4)
        metal(s, lambda k: k.lathe("steel_dark", [(0, 0), (0.2, -0.04), (0.06, 0.1), (0, 0.12)][::1], 12, (-1.05, 0, H - 0.85)), 1, 0.1)
    return s


def well(name):
    s = Structure(name, 71)
    for c in range(5):
        z = 0.09 + c * 0.18
        for q in (-1, 1):
            s.log((-0.74, q * 0.56, z), (0.74, q * 0.56, z), 0.095, 2); s.log((q * 0.56, -0.74, z + 0.09), (q * 0.56, 0.74, z + 0.09), 0.095, 2)
    for q in (-1, 1): s.timber("wood_old", (q * 0.7, 0, 1.72), (0.11, 0.11, 1.75), pieces=3)
    s.log((-0.78, 0, 1.5), (0.8, 0, 1.5), 0.09, 3)
    s.timber("wood_old", (0, 0, 2.62), (1.7, 0.08, 0.1), pieces=3)
    for q in (-1, 1):
        m = T4((0, 0, 2.7)) @ rot(-38 * q, "X")
        for i in range(8): s.timber("wood_old", (-0.8 + i * 0.228, q * 0.52, 0), (0.222, 1.04, 0.028), m, pieces=2)
        for x in (-0.7, 0.7): s.timber("wood_old", (x, q * 0.42, -0.05), (0.07, 0.8, 0.07), m, pieces=1)
    metal(s, lambda k: k.tube("rust", [(0.8, 0, 1.5), (0.98, 0, 1.5)], 0.015, 6, "rust")); metal(s, lambda k: k.tube("rust", [(0.965, 0, 1.51), (0.965, 0, 1.18)], 0.015, 6, "rust"))
    drum(s, "zinc", [(0, 1.02), (0.1, 1.02), (0.14, 1.28), (0, 1.27)], place(0.42, -0.6, 0), 1, 0.1, 12)
    s.timber("wood_old", (0, -0.62, 0.99), (1.1, 0.26, 0.035), pieces=2)
    return s


def woodpile(name, W=2.8, H=1.2, cover=True):
    s = Structure(name, 81)
    for q in (-1, 1):
        for y in (-0.16, 0.16): s.timber("wood_old", (q * (W / 2 + 0.05), y, H / 2 + 0.1), (0.07, 0.07, H + 0.2), pieces=2)
    z, row = 0.09, 0
    while z < H:
        n = round(W / 0.175); off = 0.0 if row % 2 else 0.5
        for i in range(n - (0 if row % 2 else 1)):
            r = s.rng.uniform(0.075, 0.092); x = -W / 2 + (i + 0.5 + off) * W / n; dy = s.rng.uniform(-0.03, 0.03)
            k = s._kit(); k.log("bark", (x, -0.24 + dy, z), (x, 0.24 + dy, z), r, "wood_fresh_end", sides=7, wobble=0.12)
            s._add(s._grain(k, O, Vector((x, 0, z)), Vector((r, 0.2, r)), 1, 1), 0.25)
        z += 0.152; row += 1
    if cover:
        for q in (-1, 1): s.sheet("slate", "slate", place(q * W / 4, -0.45, z + 0.0, 0, 4), W / 2 + 0.12, 0.95, 3, waves=5, steps=3)
    return s


def barrel(name):
    s = Structure(name, 91)
    p = [(0.0, 0.0), (0.29, 0.0), (0.29, 0.28), (0.305, 0.295), (0.29, 0.31), (0.29, 0.57), (0.305, 0.585), (0.29, 0.60), (0.29, 0.87), (0, 0.86)]
    drum(s, "rust", p, pieces=5, fill=0.045, sides=18); return s


def rain_barrel(name):
    s = Structure(name, 95)
    for i in range(12):
        a = i * 30; s.solid("wood", lambda k: k.box("wood_old", (0, -0.31, 0.45), (0.165, 0.035, 0.9), place(0, 0, 0, a)), 1)
    drum(s, "wood_old", [(0, 0.05), (0.29, 0.05), (0.29, 0.1), (0, 0.1)], pieces=2, fill=1, sides=12, material="wood")
    for z in (0.2, 0.7): s.shell("rust", "metal", [(0.345, z), (0.345, z + 0.05)], 0, 180, 0.006, 1, steps=6); s.shell("rust", "metal", [(0.345, z), (0.345, z + 0.05)], 180, 360, 0.006, 1, steps=6)
    return s


def crate(name):
    s = Structure(name, 101); w, h = 0.7, 0.55
    for q in (-1, 1):
        for i in range(3):
            z = 0.1 + i * 0.18
            s.timber("wood_old", (0, q * (w / 2), z), (w, 0.02, 0.15), pieces=1, joint=0.6); s.timber("wood_old", (q * (w / 2 - 0.02), 0, z), (0.02, w - 0.04, 0.15), pieces=1, joint=0.6)
        for x in (-1, 1): s.timber("wood_old", (x * (w / 2 - 0.05), q * (w / 2 - 0.035), h / 2), (0.05, 0.05, h), pieces=1)
    for i in range(4): s.timber("wood_old", (-w / 2 + (i + 0.5) * w / 4, 0, h + 0.012), (w / 4 - 0.01, w + 0.02, 0.022), pieces=1, joint=0.6)
    return s


def pallet(name):
    s = Structure(name, 105)
    for y in (-0.36, 0, 0.36): s.timber("wood_old", (0, y, 0.05), (1.2, 0.1, 0.1), pieces=2)
    for i in range(7): s.timber("wood_old", (-0.54 + i * 0.18, 0, 0.112), (0.13, 0.82, 0.022), pieces=2, joint=0.7)
    return s


def garden_bench(name):
    s = Structure(name, 111)
    for x in (-0.65, 0.65):
        s.timber("wood_old", (x, 0, 0.21), (0.08, 0.34, 0.42), pieces=1); s.timber("wood_old", (x, 0.2, 0.45), (0.06, 0.05, 0.9), pieces=2)
    for y in (-0.12, 0.05): s.timber("wood_old", (0, y, 0.44), (1.7, 0.16, 0.04), pieces=3)
    for z in (0.65, 0.82): s.timber("wood_old", (0, 0.165, z), (1.7, 0.03, 0.12), pieces=3)
    return s


def yard_table(name):
    s = Structure(name, 115); table(s, O, 1.5, 0.8)
    for q in (-1, 1): bench(s, place(0, q * 0.68), 1.5)
    drum(s, "zinc", [(0, 0.755), (0.08, 0.755), (0.12, 0.98), (0, 0.97)], place(0.4, 0.1), 1, 0.1, 10); return s


def clothesline(name):
    s = Structure(name, 121); L = 4.0
    for x in (0, L):
        s.timber("wood_old", (x, 0, 0.95), (0.09, 0.09, 2.2), pieces=3); s.timber("wood_old", (x, 0, 1.95), (0.07, 0.7, 0.07), pieces=1)
    for y in (-0.28, 0.28): s.solid("wood", lambda k: k.log("wire", (0.02, y, 1.99), (L - 0.02, y, 1.99), 0.007, "wire", 4, 0), 4, joint=2.0)
    for x, y, w, h, c in ((0.75, -0.28, 0.9, 0.75, "paint_white"), (1.85, -0.28, 0.55, 0.7, "cloth"), (2.9, -0.28, 1.1, 1.05, "cloth_blue"), (1.3, 0.28, 1.2, 1.15, "cloth"), (2.9, 0.28, 0.7, 0.65, "paint_white")):
        s.sheet(c, "wood", place(x, y, 1.99 - h, 0, 90), w, h, 2, 0.8, 0.022, 0.006, 3).fill = 0.4
    return s


def beehive(name):
    s = Structure(name, 131)
    for x in (-0.19, 0.19):
        for y in (-0.17, 0.17): s.timber("wood_old", (x, y, 0.13), (0.05, 0.05, 0.26), pieces=1)
    for i, z in enumerate((0.27, 0.56)):
        for q in (-1, 1): s.timber("paint_yellow", (0, q * 0.21, z + 0.14), (0.5, 0.03, 0.28), pieces=1); s.timber("paint_yellow", (q * 0.235, 0, z + 0.14), (0.03, 0.39, 0.28), pieces=1)
        s.timber("wood_raw", (0, 0, z + 0.13), (0.42, 0.36, 0.22), pieces=2).fill = 0.3
    s.timber("wood_old", (0, 0, 0.255), (0.56, 0.5, 0.025), pieces=1); s.timber("zinc", (0, 0, 0.86), (0.58, 0.54, 0.035), pieces=2); return s


def doghouse(name):
    s = Structure(name, 141); w, l, h = 0.8, 1.0, 0.6
    for q in (-1, 1):
        for i in range(3): s.timber("wood_old", (q * w / 2, 0, 0.12 + i * 0.2), (0.024, l, 0.19), pieces=1)
        m = T4((0, 0, h + 0.36)) @ rot(38 * q, "Y")
        for i in range(4): s.timber("rust", (q * 0.32, -0.45 + i * 0.3, 0), (0.64, 0.29, 0.022), m, pieces=1)
    for y, hole in ((-l / 2 + 0.012, True), (l / 2 - 0.012, False)):
        n = 5
        for i in range(n):
            x = -w / 2 + (i + 0.5) * w / n; top = h + 0.3 - abs(x) * 0.78; z0 = 0.5 if hole and abs(x) < 0.2 else 0.02
            s.timber("wood_old", (x, y, (z0 + top) / 2), (w / n - 0.004, 0.022, top - z0), pieces=1)
    s.timber("wood_old", (0, 0, 0.05), (w - 0.04, l - 0.06, 0.03), pieces=2); return s


def scarecrow(name):
    s = Structure(name, 151)
    s.log((0, 0, -0.15), (0, 0, 1.75), 0.035, 3); s.log((-0.65, 0, 1.3), (0.65, 0, 1.3), 0.025, 2)
    wood(s, lambda k: k.box("cloth_blue", (0, 0, 1.02), (0.46, 0.2, 0.62), jitter=0.04), 2, 0.15)
    for q in (-1, 1): wood(s, lambda k: k.box("cloth_blue", (q * 0.41, 0, 1.28), (0.38, 0.14, 0.17), jitter=0.02), 1, 0.15); wood(s, lambda k: k.box("hay", (q * 0.64, 0, 1.28), (0.14, 0.1, 0.12), jitter=0.02), 1, 0.15)
    wood(s, lambda k: k.lathe("cloth", [(0, 1.4), (0.11, 1.45), (0.14, 1.58), (0.1, 1.7), (0, 1.73)], 10), 1, 0.15)
    wood(s, lambda k: k.lathe("hay", [(0, 1.66), (0.27, 1.65), (0.13, 1.72), (0.1, 1.86), (0, 1.87)], 12), 1, 0.15); return s


def swing(name):
    s = Structure(name, 161)
    pipe = lambda a, b, r=0.03: metal(s, lambda k: k.log("paint_yellow", a, b, r, "paint_yellow", 8, 0), 3, 0.3)
    for x in (-1.1, 1.1):
        for y in (-0.75, 0.75): pipe((x, y, -0.1), (x, y * 0.05, 2.25))
    pipe((-1.2, 0, 2.27), (1.2, 0, 2.27))
    for x in (-0.25, 0.25): metal(s, lambda k: k.log("rust", (x, 0, 0.5), (x, 0, 2.25), 0.012, "rust", 5, 0), 2, 0.6)
    s.timber("wood_old", (0, 0, 0.48), (0.62, 0.24, 0.035), pieces=2); return s


def haystack(name):
    s = Structure(name, 171)
    wood(s, lambda k: k.lathe("hay", [(0, 0), (1.35, 0), (1.55, 0.55), (1.45, 1.2), (0.95, 1.95), (0.35, 2.4), (0, 2.45)], 18), 16, 0.12, 0.15)
    s.log((0, 0, 2.3), (0.05, 0, 2.95), 0.03, 1); return s


def bale(name):
    s = Structure(name, 175)
    wood(s, lambda k: k.log("hay", (-0.6, 0, 0.65), (0.6, 0, 0.65), 0.65, "hay", 16, 0.02), 6, 0.2, 0.3); return s


def mailbox(name):
    s = Structure(name, 181); s.timber("wood_old", (0, 0, 0.6), (0.08, 0.08, 1.4), pieces=2)
    metal(s, lambda k: k.box("paint_blue", (0, -0.03, 1.38), (0.36, 0.22, 0.42)), 2, 0.04); return s


def sign_board(name, text_w=1.5):
    """Village name on two legs; the picture is painted by make_textures.py."""
    s = Structure(name, 185)
    for x in (-0.6, 0.6): metal(s, lambda k: k.log("zinc", (x, 0.03, -0.2), (x, 0.03, 2.2), 0.035, "zinc", 8, 0), 2, 0.4)
    def draw(k):
        k.box("zinc", (0, -0.02, 1.9), (text_w, 0.02, 0.5), skip=("-y",))
        w = text_w / 2; k.quad("sign_village", [(-w, -0.03, 1.65), (w, -0.03, 1.65), (w, -0.03, 2.15), (-w, -0.03, 2.15)], [(0, 0), (1, 0), (1, 1), (0, 1)])
    metal(s, draw, 3, 0.5); return s


def notice_board(name):
    s = Structure(name, 187)
    for x in (-0.7, 0.7): s.timber("wood_old", (x, 0.03, 0.9), (0.09, 0.09, 2.1), pieces=3)
    boards(s, place(0, -0.03, 0.85), 1.5, 0.9, surface="paint_green", step=0.25, pieces=1)
    for q in (-1, 1): s.timber("wood_old", (0, q * 0.13, 1.93), (1.75, 0.3, 0.025), T4((0, 0, 0)), pieces=2)
    for x, z, w, h in ((-0.45, 1.35, 0.26, 0.36), (0.0, 1.4, 0.3, 0.22), (0.42, 1.28, 0.21, 0.3), (-0.05, 1.08, 0.2, 0.26)):
        wood(s, lambda k: k.box("paint_white", (x, -0.05, z), (w, 0.006, h), place(0, 0, 0, 0, 0, s.rng.uniform(-1, 1))), 1, 0.3, 0.3)
    return s


def bus_stop(name):
    """Brick shelter with a concrete roof, a mosaic-blue band and a bench inside."""
    s = Structure(name, 191); L, D, T = 26 * HALF, 14 * HALF, 0.25
    kw = dict(outside="paint_white", inside="paint_yellow", density=4.5, tall=16)
    s.concrete((0, 0, 0.06), (L + 0.5, D + 0.7, 0.14), pieces=9)
    brick_wall(s, place(0, D / 2 - T / 2, 0.13, 180), L, 30 * COURSE, T, [], **kw)
    for q in (-1, 1): brick_wall(s, place(q * (L / 2 - T / 2), -T / 2, 0.13, 90 * q), 12 * HALF, 30 * COURSE, T, [(4, 5, 12, 10)], **kw)
    s.concrete((0, -0.15, 0.13 + 30 * COURSE + 0.075), (L + 0.5, D + 0.7, 0.15), pieces=12, bars=[((x, -D / 2 - 0.45, 2.42), (x, D / 2 + 0.15, 2.42)) for x in (-1.5, -0.9, -0.3, 0.3, 0.9, 1.5)])
    for i in range(3): s.timber("wood_old", (0, 0.32 + i * 0.13, 0.58), (L - 2 * T - 0.1, 0.12, 0.045), pieces=3)
    for x in (-1.0, 0, 1.0): s.masonry(place(x, 0.45, 0.13), -HALF, 0, 2, 5, 0.36, 5.0, inside="brick")
    metal(s, lambda k: k.log("zinc", (-L / 2 - 0.55, -D / 2, -0.2), (-L / 2 - 0.55, -D / 2, 2.7), 0.03, "zinc", 8, 0), 2, 0.4)
    metal(s, lambda k: k.box("paint_blue", (-L / 2 - 0.55, -D / 2 - 0.04, 2.45), (0.5, 0.02, 0.4)), 1, 0.6); return s


def trough(name):
    s = Structure(name, 201); s.solid("concrete", lambda k: k.box("concrete", (0, 0, 0.25), (1.8, 0.6, 0.5), jitter=0.02), 6, 0.6); return s


def tyres(name):
    s = Structure(name, 205)
    for i, (x, y) in enumerate(((0, 0), (0.03, 0.02), (-0.02, 0.03))):
        z = i * 0.2; drum(s, "rubber", [(0.0, z), (0.26, z), (0.34, z + 0.05), (0.34, z + 0.15), (0.26, z + 0.2), (0.0, z + 0.2)], T4((x, y, 0)), 1, 0.4, 16, "wood")
    return s


def wheel(s, m, r, w, hub="paint_red", sides=18):
    """Axis along X."""
    mm = m @ rot(90, "Y")
    p = [(0, -w * 0.3), (r * 0.5, -w * 0.3), (r * 0.52, -w / 2), (r * 0.92, -w / 2), (r, -w * 0.3), (r, w * 0.3), (r * 0.92, w / 2), (r * 0.52, w / 2), (r * 0.5, w * 0.3), (0, w * 0.3)]
    def draw(k):
        k.lathe("rubber", p, sides, m=mm)
        for i, f in enumerate(k.faces):
            if all(((mm.inverted() @ k.verts[v]).to_2d().length) < r * 0.505 for v in f): k.mats[i] = hub
    return metal(s, draw, 2, 0.05, 1.5)


def tractor(name):
    """Old wheeled tractor, no badge. Nose to -Y."""
    s = Structure(name, 211); c = "paint_blue"
    metal(s, lambda k: k.box("steel_dark", (0, -0.15, 0.78), (0.42, 2.7, 0.34)), 4, 0.35, 2)  # frame and engine
    metal(s, lambda k: k.box(c, (0, -0.95, 1.21), (0.62, 1.35, 0.5), jitter=0.012), 3, 0.03)  # hood
    metal(s, lambda k: k.box("steel_dark", (0, -1.66, 1.17), (0.56, 0.06, 0.56)), 1, 0.3)
    for i in range(5): metal(s, lambda k: k.box("zinc", (0, -1.7, 0.98 + i * 0.1), (0.46, 0.02, 0.025)), 1, 1)
    for q in (-1, 1):
        drum(s, "paint_white", [(0, 0), (0.1, 0), (0.1, 0.06), (0.05, 0.12), (0, 0.12)], place(q * 0.36, -1.66, 1.32) @ rot(-90, "X") , 1, 0.15, 12)
        wheel(s, place(q * 0.72, 0.62, 0.78), 0.78, 0.36); wheel(s, place(q * 0.62, -1.28, 0.42), 0.42, 0.2)
        metal(s, lambda k: k.log("steel_dark", (q * 0.15, 0.62, 0.78), (q * 0.6, 0.62, 0.78), 0.09, "steel_dark", 8, 0), 1, 0.7); metal(s, lambda k: k.log("steel_dark", (q * 0.05, -1.28, 0.55), (q * 0.55, -1.28, 0.42), 0.05, "steel_dark", 8, 0), 1, 0.8)
        for a in range(3):  # mudguard
            b = math.radians(20 + a * 45); b2 = b + math.radians(45); r = 0.9
            p1, p2 = Vector((q * 0.72, 0.62 - math.cos(b) * r, 0.78 + math.sin(b) * r)), Vector((q * 0.72, 0.62 - math.cos(b2) * r, 0.78 + math.sin(b2) * r))
            d = p2 - p1; mm = T4((p1 + p2) / 2) @ d.to_track_quat("Y", "Z").to_matrix().to_4x4()
            metal(s, lambda k: k.box(c, (0, 0, 0), (0.42, d.length + 0.03, 0.02), mm), 1, 0.4)
        for y in (-0.22, 1.05): metal(s, lambda k: k.box(c, (q * 0.56, y, 1.85), (0.06, 0.06, 1.3)), 2, 0.25)
        metal(s, lambda k: k.box(c, (q * 0.56, 0.42, 1.25), (0.03, 1.2, 0.3)), 1, 0.4)
        if q < 0: s.glass((q * 0.56, 0.42, 1.93), (0.008, 1.2, 1.02), pieces=7)
    metal(s, lambda k: k.box(c, (0, 0.42, 2.53), (1.35, 1.5, 0.07)), 4, 0.2)
    metal(s, lambda k: k.box(c, (0, -0.24, 1.28), (1.06, 0.03, 0.42)), 2, 0.4); s.glass((0, -0.235, 2.0), (1.05, 0.008, 1.0), pieces=8)
    metal(s, lambda k: k.box("steel_dark", (0, 0.42, 0.98), (1.06, 1.24, 0.05)), 2, 0.6)
    wood(s, lambda k: k.box("rubber", (0, 0.66, 1.2), (0.46, 0.42, 0.4), jitter=0.02), 1, 0.4); wood(s, lambda k: k.box("rubber", (0, 0.86, 1.55), (0.46, 0.09, 0.44), jitter=0.015), 1, 0.4)
    metal(s, lambda k: k.log("steel_dark", (0, -0.14, 1.3), (0, 0.16, 1.62), 0.02, "steel_dark", 6, 0), 1, 1)
    drum(s, "steel_dark", [(0, 0), (0.19, 0), (0.19, 0.025), (0, 0.03)], place(0, 0.16, 1.62) @ rot(-42, "X"), 1, 0.3, 14)
    metal(s, lambda k: k.log("rust", (0.2, -0.75, 1.45), (0.2, -0.75, 2.2), 0.035, "rust", 8, 0), 2, 0.4); return s


def cart(name):
    """Four-wheeled wooden cart with a little hay."""
    s = Structure(name, 221)
    for i in range(5): s.timber("wood_old", (-0.44 + i * 0.22, 0, 0.78), (0.21, 2.6, 0.035), pieces=3)
    for y in (-0.8, 0.8):
        s.timber("wood_old", (0, y, 0.7), (1.15, 0.12, 0.12), pieces=2); s.timber("wood_old", (0, y, 0.5), (1.5, 0.09, 0.09), pieces=2); s.timber("wood_old", (0, y, 0.595), (0.5, 0.1, 0.1), pieces=1)
        for q in (-1, 1):
            m = place(q * 0.72, y, 0.44)
            for a in range(8):
                g = m @ rot(a * 45 + 22, "X"); s.timber("wood_old", (0, 0, 0.4), (0.06, 0.335, 0.075), g, pieces=1, joint=1.3); s.timber("wood_old", (0, 0, 0.215), (0.035, 0.035, 0.3), g, pieces=1, joint=1.3)
            wood(s, lambda k: k.log("wood_old", m @ Vector((-0.09, 0, 0)), m @ Vector((0.09, 0, 0)), 0.08, "wood_end", 8, 0), 1, joint=1.3)
    for q in (-1, 1):
        for z in (0.92, 1.12): s.timber("wood_old", (q * 0.56, 0, z), (0.03, 2.6, 0.12), pieces=3)
        for y in (-1.15, 0, 1.15): s.timber("wood_old", (q * 0.525, y, 0.98), (0.04, 0.06, 0.42), pieces=1)
        s.timber("wood_old", (q * 0.3, -2.1, 0.62), (0.07, 1.9, 0.07), place(0, 0, 0, 0, 0), pieces=3)
    wood(s, lambda k: k.box("hay", (0, 0.3, 0.98), (0.96, 1.7, 0.36), jitter=0.05), 4, 0.15, 0.3); return s


def ladder(name):
    """Leans against a wall that is 0.9 m behind the origin."""
    s = Structure(name, 231); a = math.degrees(math.atan2(0.85, 3.2)); m = rot(-a, "X")
    for q in (-1, 1): s.timber("wood_old", (q * 0.23, 0, 1.7), (0.05, 0.08, 3.4), m, pieces=4)
    for i in range(10): s.timber("wood_old", (0, 0, 0.3 + i * 0.32), (0.46, 0.035, 0.045), m, pieces=1)
    return s


def water_tank(name):
    """Summer shower: a blue tank on a timber stand behind a curtain of boards."""
    s = Structure(name, 241)
    for x in (-0.55, 0.55):
        for y in (-0.55, 0.55): s.timber("wood_old", (x, y, 1.05), (0.09, 0.09, 2.3), pieces=3)
    for q in (-1, 1): s.timber("wood_old", (0, q * 0.55, 2.24), (1.3, 0.09, 0.1), pieces=2); boards(s, place(q * 0.6, 0, 0.25, 90), 1.15, 1.6, step=0.19, surface="paint_green", pieces=1)
    boards(s, place(0, 0.6, 0.25), 1.15, 1.6, step=0.19, surface="paint_green", pieces=1)
    for i in range(5): s.timber("wood_old", (-0.5 + i * 0.25, 0, 2.31), (0.2, 1.3, 0.035), pieces=1)
    drum(s, "paint_blue", [(0, -0.6), (0.42, -0.6), (0.42, 0.6), (0, 0.6)], T4((0, 0, 2.75)) @ rot(90, "Y"), 5, 0.12, 16); return s


def stump(name):
    """Chopping block with an axe and split logs round it."""
    s = Structure(name, 251)
    k = s._kit(); k.log("bark", (0, 0, 0), (0, 0, 0.45), 0.26, "wood_fresh_end", 12, 0.08); s._add(s._grain(k, O, Vector((0, 0, 0.22)), Vector((0.2, 0.2, 0.2)), 2, 3))
    m = place(0.02, 0, 0.44) @ rot(32, "Y")
    metal(s, lambda k: k.box("steel_dark", (0.03, 0, 0.03), (0.2, 0.03, 0.12), m), 1, 1); s.timber("wood_raw", (0, 0, 0.0), (0.03, 0.035, 0.6), m @ T4((0.1, 0, 0.33)), pieces=1)
    for i in range(7):
        a = i * 0.9; x, y = math.cos(a) * s.rng.uniform(0.5, 0.95), math.sin(a) * s.rng.uniform(0.5, 0.95); r = s.rng.uniform(0.06, 0.085); d = Vector((math.cos(a * 2.3), math.sin(a * 2.3), 0)) * 0.21
        k = s._kit(); k.log("bark", Vector((x, y, r)) - d, Vector((x, y, r)) + d, r, "wood_fresh_end", 7, 0.1); s._add(s._grain(k, O, Vector((x, y, r)), Vector((0.1, 0.1, r)), 0, 1))
    return s


def buckets(name):
    s = Structure(name, 261)
    p = [(0, 0), (0.1, 0), (0.145, 0.28), (0.13, 0.28), (0.1, 0.05), (0, 0.05)]
    drum(s, "zinc", p, T4((0, 0, 0)), 1, 0.3, 12); drum(s, "zinc", p, T4((0.36, 0.1, 0)), 1, 0.3, 12)
    drum(s, "zinc", [(0, 0), (0.15, 0), (0.17, 0.1), (0.17, 0.42), (0.1, 0.52), (0.1, 0.6), (0, 0.6)], T4((0.12, 0.42, 0)), 1, 0.1, 14); return s


def trellis(name):
    """Poles for beans with leaves on them."""
    s = Structure(name, 271)
    for i in range(4):
        x = i * 0.7
        for q in (-1, 1): e = wood(s, lambda k: k.log("wood_old", (x, q * 0.32, -0.1), (x, -q * 0.04, 1.75), 0.018, "wood_end", 6, 0), 1); dress_leaves(s, e, 9, 0.42, Vector((x, 0, 0.9)), 0.9)
    s.log((-0.15, 0, 1.63), (2.25, 0, 1.63), 0.02, 2); return s


# ---------------------------------------------------------------- what grows

def dress_leaves(s, element, count, size, centre, far, along=(0.15, 1.0), lift=0.25):
    """Cards of leaves on a limb. They light softly, as if they were one round crown."""
    r = s.rng; wood_poly = element.whole
    pts = [Vector(p) for p in wood_poly.hull]
    a = pts[0]; b = max(pts, key=lambda p: (p - a).length)
    if (a - centre).length > (b - centre).length and far > 1: a, b = b, a
    mids = [sum((Vector(p) for p in sh.hull), Vector()) / len(sh.hull) for sh in element.shards]
    for _ in range(count):
        p = a.lerp(b, r.uniform(*along)); sz = size * r.uniform(0.75, 1.25)
        up = ((p - centre).normalized() * 0.7 + Vector((r.gauss(0, 0.6), r.gauss(0, 0.6), r.gauss(0.15, 0.4)))).normalized()
        side = up.cross(Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1)))).normalized()
        q = [p - side * sz / 2 - up * sz * 0.2, p + side * sz / 2 - up * sz * 0.2, p + side * sz / 2 + up * sz * 0.8, p - side * sz / 2 + up * sz * 0.8]
        ns = [((v - centre).normalized() + Vector((0, 0, lift))).normalized() for v in q]
        depth = min(((p + up * sz * 0.4) - centre).length / far, 1)
        look = (ns, (round(0.3 + 0.7 * depth ** 1.4, 3), round(r.random(), 3), 1.0, 1.0))
        own = element.shards[min(range(len(mids)), key=lambda i: (mids[i] - p).length)]
        for part in (element.whole, own):
            part.look[len(part.polys)] = look; part.polys.append((q, [(0, 0), (1, 0), (1, 1), (0, 1)], "leaves", False, True))


def tree(name, seed, H=7.5, R=0.17, first=0.3, spread=2.5, limbs=13, cards=17, size=1.35, bark="bark", up=0.55, cone=0.45, twigs=2, pieces=6):
    """Trunk that breaks across, limbs that come off with their leaves."""
    s = Structure(name, seed); r = s.rng
    lean = Vector((r.gauss(0, 0.03), r.gauss(0, 0.03), 1)); bend = Vector((r.gauss(0, 0.25), r.gauss(0, 0.25), 0))
    at = lambda t: lean * (H * t - 0.25) + bend * (t * t)
    cuts = 3
    for i in range(cuts):
        k = s._kit(); a, b = at(i / cuts), at((i + 1) / cuts)
        k.log(bark, a, b, R * (1 - 0.27 * i), "wood_fresh_end", 8, 0.05, taper=0.27 / (1 - 0.27 * i))
        n = max(2, round(pieces * (0.45 - 0.12 * i))); e = s._add(s._grain(k, O, (a + b) / 2, Vector((R * 0.6, R * 0.6, H / cuts / 2)), 2, n), 3.0)
        if i == cuts - 1: top = e
    centre = at(first + (1 - first) * 0.42); far = max(spread, H * (1 - first) * 0.5) * 1.05
    for i in range(limbs):
        t = first + (0.97 - first) * (i + 0.5) / limbs
        a = i * 2.4 + r.uniform(-0.3, 0.3); p = at(t)
        ln = spread * (1 - cone * (t - first) / (1 - first)) * r.uniform(0.75, 1.1)
        d = Vector((math.cos(a), math.sin(a), up * r.uniform(0.6, 1.4) + t * 0.5)).normalized()
        rad = max(R * 0.34 * (1.15 - t), 0.022)
        k = s._kit(); k.log(bark, p, p + d * ln, rad, None, 5, 0.04, taper=0.6)
        cap(k, bark)
        e = s._add(s._grain(k, O, p + d * ln / 2, Vector((ln / 2 * abs(d.x) + 0.02, ln / 2 * abs(d.y) + 0.02, ln / 2 * abs(d.z) + 0.02)), max(range(3), key=lambda q: abs(d[q])), 2 if ln > 1.5 else 1), 1.4)
        dress_leaves(s, e, cards, size, centre, far, (0.3, 1.08))
    dress_leaves(s, top, max(cards // 2, 4), size, centre, far, (0.45, 1.05))
    return s


def cap(k, mat):
    """Closes the two ends of the open tube that log() left."""
    n = len(k.faces); ra = [k.verts[k.faces[t][1]] for t in range(n)]; rb = [k.verts[k.faces[t][2]] for t in range(n)]
    k._face(ra, [(p.x, p.y) for p in ra], mat); k._face(rb[::-1], [(p.x, p.y) for p in rb[::-1]], mat)


def birch(name): return tree(name, 311, 9.0, 0.13, 0.32, 1.7, 14, 13, 1.15, "bark_birch", 0.75, 0.55, pieces=8)
def linden(name): return tree(name, 321, 8.0, 0.2, 0.28, 2.6, 15, 17, 1.5, "bark", 0.5, 0.45, pieces=8)
def poplar(name): return tree(name, 351, 12.0, 0.2, 0.16, 1.2, 18, 11, 1.25, "bark", 1.5, 0.6, pieces=10)
def apple(name): return tree(name, 331, 3.7, 0.11, 0.3, 1.6, 10, 14, 0.95, "bark", 0.55, 0.3, pieces=5)
def birch_far(name): return tree(name, 312, 9.0, 0.13, 0.3, 1.5, 7, 7, 1.9, "bark_birch", 0.75, 0.5, pieces=3)
def linden_far(name): return tree(name, 322, 8.0, 0.2, 0.26, 2.4, 8, 8, 2.4, "bark", 0.5, 0.45, pieces=3)
def poplar_far(name): return tree(name, 352, 12.0, 0.2, 0.14, 1.1, 9, 6, 2.0, "bark", 1.5, 0.6, pieces=3)
def bush(name): return shrub(name, 341)


def shrub(name, seed):
    s = Structure(name, seed); r = s.rng; c = Vector((0, 0, 0.75))
    for i in range(6):
        a = i * math.tau / 6; b = Vector((math.cos(a) * r.uniform(0.35, 0.7), math.sin(a) * r.uniform(0.35, 0.7), r.uniform(1.0, 1.5)))
        e = wood(s, lambda k: k.log("bark", b * 0.05 + Vector((0, 0, -0.1)), b, 0.022, "bark", 5, 0), 1); dress_leaves(s, e, 9, 0.8, c, 0.95, (0.2, 1.0))
    return s


def tower(name):
    """Water tower: steel trunk, wide tank full of water, a ladder. The landmark of the village."""
    s = Structure(name, 401); Z = 0.45; h1 = 8.4; r1, r2 = 0.85, 1.75; t = 0.03
    for i in range(6):
        a = i * 60; m = rot(a, "Z")
        s.solid("concrete", lambda k: k.slab("concrete", [(0.0, 0.0), tuple((m @ Vector((1.7, 0, 0))).xy), tuple((m @ rot(60, "Z") @ Vector((1.7, 0, 0))).xy)], -0.1, Z), 3)
    n = 5
    for i in range(n):
        for q in range(3):
            a0 = q * 120 + (i % 2) * 60
            s.shell("rust" if i in (1, 3) else "paint_grey", "metal", [(r1, Z + i * h1 / n), (r1, Z + (i + 1) * h1 / n)], a0, a0 + 120, t, 3, joint=2.0, steps=6)
    z = Z + h1; zt = z + 1.3
    for q in range(5):
        a = q * 72; s.shell("paint_grey", "metal", [(r1 - 0.02, z), (r2, zt)], a, a + 72, t, 2, joint=2.0, steps=5)
    for i in range(3):
        for q in range(5):
            a = q * 72 + (i % 2) * 36; e = s.shell("rust" if i == 0 else "paint_grey", "metal", [(r2, zt + i * 1.35), (r2, zt + (i + 1) * 1.35)], a, a + 72, t, 2, joint=2.0, steps=5); e.fill = 2.2
    top = zt + 4.05
    for q in range(5):
        a = q * 72 + 20; s.shell("rust", "metal", [(r2 + 0.06, top), (0.3, top + 1.0)], a, a + 72, t, 2, joint=2.0, steps=5)
    drum(s, "rust", [(0, top + 0.98), (0.34, top + 0.98), (0.3, top + 1.4), (0, top + 1.5)], pieces=1, fill=0.1)
    for i, zz in enumerate((Z + 2.8, Z + 5.6, z, zt, zt + 2.7, top)):  # bands
        r = (r1 if zz < z + 0.1 else r2) + 0.035
        for q in range(2): s.shell("rust", "metal", [(r, zz - 0.07), (r, zz + 0.07)], q * 180, q * 180 + 180, 0.035, 2, joint=2.0, steps=8)
    def rungs(z0, z1, y):
        def draw(k):
            for x in (-0.22, 0.22): k.box("rust", (x, y, (z0 + z1) / 2), (0.04, 0.04, z1 - z0))
            c = int((z1 - z0) / 0.33)
            for i in range(c): k.box("rust", (0, y, z0 + (i + 0.5) * (z1 - z0) / c), (0.39, 0.025, 0.025))
            for q in (z0 + 0.12, z1 - 0.12): k.box("rust", (0, y + 0.09, q), (0.3, 0.14, 0.03))
        metal(s, draw, 1, 0.5)
    for i in range(3): rungs(Z + i * 2.8, Z + (i + 1) * 2.8 - 0.01, -r1 - 0.14)
    for i in range(2): rungs(zt - 0.1 + i * 2.05, zt + 1.94 + i * 2.05, -r2 - 0.14)
    return s


ALL = {
    "fence_picket": fence_picket, "fence_board": fence_board, "fence_rails": fence_rails, "gate_small": gate,
    "gate_wide": lambda n: gate(n, 3.6, 1.25, "paint_blue", 2, 70), "pole": pole, "pole_lamp": lambda n: pole(n, True), "well": well,
    "woodpile": woodpile, "barrel": barrel, "rain_barrel": rain_barrel, "crate": crate, "pallet": pallet, "garden_bench": garden_bench,
    "yard_table": yard_table, "clothesline": clothesline, "beehive": beehive, "doghouse": doghouse, "scarecrow": scarecrow, "swing": swing,
    "haystack": haystack, "bale": bale, "mailbox": mailbox, "sign_board": sign_board, "notice_board": notice_board, "bus_stop": bus_stop,
    "trough": trough, "tyres": tyres, "tractor": tractor, "cart": cart, "ladder": ladder, "water_tank": water_tank, "stump": stump, "buckets": buckets,
    "trellis": trellis, "birch": birch, "linden": linden, "poplar": poplar, "apple": apple, "bush": bush, "tower": tower,
    "birch_far": birch_far, "linden_far": linden_far, "poplar_far": poplar_far,
}
LOOSE = {"woodpile", "barrel", "rain_barrel", "crate", "pallet", "garden_bench", "yard_table", "beehive", "doghouse", "haystack", "bale", "trough", "tyres", "tractor", "cart", "ladder", "stump", "buckets"}
if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ALL[name](name).save(f"{out}/{name}", loose=name in LOOSE)
