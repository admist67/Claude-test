"""What was put up in the yard of the brigade: python base_yard.py OUT_DIR [name ...]
The shed roof of the workshop, the stands of the range with their boards. Fronts look to -Y, metres, Z up."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from kit import place
from fracture import Structure, COURSE, HALF
from factory_booths import THICK, box_of_walls, flat_roof, lintel
from factory_parts import brick_box, wave_sheet
from factory_steel import *

DARK, RUST, OLD = "steel_dark", "rust", "wood_old"
# Boards of the range in the picture sign_base, see base_sheet() in textures/make_textures.py.
LABELS = ("tree", "logs", "brick", "concrete", "glass", "steel", "house", "posts", "fence", "booth")


def workshop(name):
    """A shed roof on posts, open to the front, planks at its back and its left; the bench stands along the back."""
    s = Structure(name, 911); W, D = 7.0, 3.9; x1, front, back = W / 2 - 0.1, -D / 2, D / 2 - 0.1
    high = lambda y: 2.72 + (back - y) / (back - front) * 0.52   # underside of the rafters
    for x in (-x1, x1): s.timber(OLD, (x, front, high(front) / 2 - 0.14), (0.16, 0.16, high(front) - 0.02 + 0.0), pieces=4)
    for x in (-x1, 0, x1): s.timber(OLD, (x, back, high(back) / 2 - 0.14), (0.14, 0.14, high(back) - 0.02), pieces=3)
    s.timber(OLD, (0, front, high(front) - 0.06), (W + 0.3, 0.14, 0.2), pieces=6)
    s.timber(OLD, (0, back, high(back) - 0.06), (W + 0.3, 0.12, 0.18), pieces=6)
    for q in (-1, 1): s.solid("wood", lambda k: bar(k, OLD, (q * (x1 - 0.06), front, high(front) - 0.9), (q * (x1 - 0.86), front, high(front) - 0.16), 0.08, 0.10, (0, 1, 0)), 1, joint=0.9)
    # planks behind the bench and on the windward side
    for z in (0.5, 1.9): s.timber(OLD, (0, back + 0.095, z), (W - 0.1, 0.05, 0.11), pieces=6)
    n = 34
    for i in range(n):
        if i in (27,): continue
        w = (W - 0.06) / n; h = 2.5 + s.rng.uniform(-0.05, 0.03)
        s.timber(OLD if i % 5 else "log_dark", (-W / 2 + 0.03 + (i + 0.5) * w, back + 0.135, 0.05 + h / 2), (w - 0.008, 0.028, h), pieces=2, joint=0.7)
    for z in (0.5, 1.6): s.timber(OLD, (-x1 - 0.095, 0, z), (0.05, D - 0.1, 0.11), pieces=4)
    n = 19
    for i in range(n):
        w = (D - 0.06) / n; y = front + 0.03 + (i + 0.5) * w
        s.timber(OLD if i % 4 else "log_dark", (-x1 - 0.135, y, 1.12), (0.028, w - 0.008, 2.1 + s.rng.uniform(-0.04, 0.04)), pieces=2, joint=0.7)
    # rafters, battens, sheets
    s.cluster = 1
    slope = lambda y: high(y) + 0.10
    for i in range(6):
        x = -W / 2 + 0.05 + i * (W - 0.1) / 5
        s.solid("wood", lambda k: bar(k, OLD, (x, front - 0.45, high(front - 0.45) + 0.06), (x, back + 0.35, high(back + 0.35) + 0.06), 0.07, 0.13), 4, joint=0.8)
    for i in range(4):
        y = front - 0.3 + i * (D + 0.35) / 3
        s.solid("wood", lambda k: bar(k, OLD, (-W / 2 - 0.2, y, slope(y) + 0.04), (W / 2 + 0.2, y, slope(y) + 0.04), 0.09, 0.03), 5, joint=0.8)
    n = 6; w = (W + 0.6) / n
    for i in range(n):
        a, b = Vector((-W / 2 - 0.3 + (i + 0.5) * w, back + 0.45, slope(back + 0.45) + 0.085 + 0.012 * (i % 2))), Vector((0, front - 0.55, slope(front - 0.55) + 0.085 + 0.012 * (i % 2))); b.x = a.x
        way = (b - a).normalized(); out = Vector((1, 0, 0)).cross(way) * -1
        m = Matrix((Vector((-1, 0, 0)), way, Vector((-1, 0, 0)).cross(way))).transposed().to_4x4(); m.translation = a
        wave_sheet(s, "zinc" if i in (1, 4) else RUST, "metal", m, w + 0.07, (b - a).length, 4, 6, joint=0.8)
    # the bench: thick boards on trestles, drawers, a vice; crates and a drum under it
    s.cluster = 2; y0, top = back - 0.52, 0.86
    for i in range(3): s.timber("wood_raw", (0.0, y0 - 0.25 + i * 0.25, top - 0.03), (5.6, 0.245, 0.06), pieces=5, joint=0.8)
    for x in (-2.6, 0, 2.6):
        for q in (-1, 1): s.timber(OLD, (x, y0 + q * 0.28, (top - 0.06) / 2 - 0.02), (0.1, 0.1, top - 0.06 + 0.04 - 0.004), pieces=2)
        s.timber(OLD, (x, y0, 0.25), (0.08, 0.455, 0.09), pieces=1)
    s.timber(OLD, (-1.3, y0, 0.315), (2.5, 0.5, 0.035), pieces=3)
    s.solid("wood", lambda k: [k.box(c, p, z) for c, p, z in ((OLD, (1.3, y0 + 0.02, 0.62), (0.9, 0.52, 0.355)), ("wood_raw", (1.08, y0 - 0.26, 0.62), (0.4, 0.03, 0.27)), ("wood_raw", (1.52, y0 - 0.26, 0.62), (0.4, 0.03, 0.27)), (DARK, (1.08, y0 - 0.285, 0.62), (0.12, 0.02, 0.025)), (DARK, (1.52, y0 - 0.285, 0.62), (0.12, 0.02, 0.025)))], 3, 0.5)
    def vice(k):
        at = place(-2.2, y0 - 0.24, top)
        k.box("machine_green", (0, 0.06, 0.03), (0.17, 0.2, 0.06), at); k.box("machine_green", (0, 0.03, 0.12), (0.11, 0.17, 0.12), at); k.box("machine_green", (0, -0.13, 0.12), (0.11, 0.06, 0.12), at)
        k.box(DARK, (0, 0.03, 0.185), (0.17, 0.05, 0.02), at); k.box(DARK, (0, -0.12, 0.185), (0.17, 0.04, 0.02), at)
        pipe(k, "zinc", [at @ Vector((0, 0.02, 0.1)), at @ Vector((0, -0.27, 0.1))], 0.017, 7); pipe(k, "zinc", [at @ Vector((-0.12, -0.25, 0.06)), at @ Vector((0.12, -0.25, 0.14))], 0.009, 5)
    steel(s, vice, 1, 0.7)
    steel(s, lambda k: turned(k, "fuel_red", [(0, 0), (0.075, 0), (0.075, 0.2), (0.03, 0.24), (0.03, 0.27), (0, 0.27)], 10, T4((-1.62, y0 + 0.08, top))), 1, 0.2)
    steel(s, lambda k: (k.box("paint_blue", (0.25, y0 - 0.05, top + 0.09), (0.46, 0.2, 0.18), rot(6, "Z")), k.box(DARK, (0.25, y0 - 0.05, top + 0.2), (0.24, 0.03, 0.03), rot(6, "Z"))), 1, 0.3)
    for i in range(3): s.solid("wood", lambda k: k.box("wood_raw" if i % 2 else OLD, (-1.9 + i * 0.6, y0 + 0.02, 0.45 + 0.02 * i), (0.5, 0.36, 0.24 + 0.04 * i)), 1, 0.35)
    steel(s, lambda k: turned(k, "fuel_red", [(0, 0), (0.29, 0), (0.29, 0.3), (0.305, 0.31), (0.29, 0.32), (0.29, 0.6), (0.305, 0.61), (0.29, 0.62), (0.29, 0.88), (0.24, 0.88), (0, 0.86)], 14, T4((-2.95, front + 0.55, 0))), 3, 0.12)
    s.timber(OLD, (3.0, front + 1.1, 0.47), (0.36, 1.2, 0.05), pieces=2); [s.timber(OLD, (3.0, front + 1.1 + q * 0.42, 0.22), (0.32, 0.06, 0.448), pieces=1) for q in (-1, 1)]
    return s


def booth(name):
    """Two storeys of brick that lead nowhere, put up only to be taken down: walls, two slabs, windows without glass."""
    s = Structure(name, 913); s.fine = False; rows = 66; low = 31
    window = lambda first, row: (first, 8, row, 16)
    front = [(6, 8, 0, 28), window(6, 42)]; side = [window(4, 10), window(4, 42)]
    long, wide = box_of_walls(s, 20, 16, rows, (front, [window(6, 42)], side, [window(4, 42)]), 3.0, "brick", "brick_dark")
    y = -wide / 2 + THICK / 2
    for q, x, turn, holes, count in ((1, 0, 0, front, 20), (2, 0, 180, [window(6, 42)], 20), (3, -1, -90, side, 16), (4, 1, 90, [window(4, 42)], 16)):
        s.cluster = q
        base = place(x * (long / 2 - THICK / 2), 0 if x else (y if turn == 0 else -y), 0, turn)
        for first, n, row, h in holes:
            at = base @ T4(((first + n / 2) * HALF - count * HALF / 2, 0, 0))
            if row: s.solid("concrete", lambda k: k.box("concrete", (0, -0.04, row * COURSE + 0.03), (n * HALF - 0.004, THICK + 0.05, 0.06), at), 2, joint=0.6)
    s.cluster = 5
    for z in (low * COURSE + 0.075, ): s.concrete((0, 0, z), (long - 2 * THICK - 0.004, wide - 2 * THICK - 0.004, 0.15), pieces=7, bars=[((-0.9, d, z - 0.03), (0.9, d, z - 0.03)) for d in (-0.6, -0.2, 0.2, 0.6)])
    s.cluster = 6
    flat_roof(s, long, wide, rows * COURSE, 0.16, 2, 6, 0.14)
    return s


def posts(name):
    """One post of everything: a tarred log, a steel pipe, a concrete one, a pier of brick with its cap."""
    s = Structure(name, 915)
    s.log((-1.8, 0, -0.05), (-1.8, 0, 3.3), 0.12, pieces=5)
    steel(s, lambda k: turned(k, "paint_yellow", [(0, -0.02), (0.06, -0.02), (0.06, 3.0), (0, 3.03)], 10, T4((-0.7, 0, 0))), 4, 0.35)
    s.concrete((0.45, 0, 1.55), (0.2, 0.2, 3.1), pieces=5, bars=[((0.45 + a, b, 0.02), (0.45 + a, b, 3.06)) for a in (-0.06, 0.06) for b in (-0.06, 0.06)])
    for i in range(3): brick_box(s, "brick", (1.75, 0, 0.45 + i * 0.9), (0.52, 0.52, 0.898), 4)
    s.solid("concrete", lambda k: loft(k, "concrete", [[Vector((1.75 + x * a, y * a, z)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for a, z in ((0.32, 2.70), (0.32, 2.77), (0.05, 2.90))]), 1, joint=0.5)
    return s


def picture(k, surface, w, h, z, y, box):
    """A piece of the sheet of signs, `box` in its pixels: x0, y0, x1, y1 from the upper left corner."""
    u0, v1, u1, v0 = box[0] / 1024, 1 - box[1] / 1024, box[2] / 1024, 1 - box[3] / 1024
    k.quad(surface, [(-w / 2, y, z - h / 2), (w / 2, y, z - h / 2), (w / 2, y, z + h / 2), (-w / 2, y, z + h / 2)], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)])


def label(name, which):
    """The name of a stand on a stake, tilted by a hand's breadth like everything here."""
    s = Structure(name, 917 + which); w, h, z = 1.0, 0.27, 0.86
    s.timber(OLD, (0, 0.03, 0.44), (0.07, 0.05, 1.0), pieces=2, joint=0.8)
    x, y = which % 2 * 512, which // 2 * 150
    def board(k):
        k.box("zinc", (0, -0.006, z), (w, 0.012, h), skip=("-y",)); picture(k, "sign_base", w, h, z, -0.012, (x + 6, y + 6, x + 506, y + 143))
    steel(s, board, 2, 0.7)
    return s


def range_gate(name):
    """Where the range begins: a board over the way in, on two pipes with a chain that nobody ever hangs across."""
    s = Structure(name, 929); w, h, z = 4.6, 0.62, 3.72
    for q in (-1, 1):
        steel(s, lambda k: turned(k, RUST, [(0, -0.04), (0.055, -0.04), (0.055, 4.12), (0, 4.14)], 9, T4((q * 2.42, 0, 0))), 4, 0.35)
        steel(s, lambda k: (k.box("fuel_red", (q * 2.42, 0, 0.55), (0.135, 0.135, 0.28)), k.box("paint_white", (q * 2.42, 0, 0.82), (0.135, 0.135, 0.24)), k.box("fuel_red", (q * 2.42, 0, 1.08), (0.135, 0.135, 0.26))), 1, 0.3)
    for dz in (-0.24, 0.24): steel(s, lambda k: k.box(RUST, (0, 0, z + dz), (4.73, 0.04, 0.05)), 3, 0.6)
    for i in range(3):
        a, b = i / 3, (i + 1) / 3
        def board(k):
            x0, x1 = -w / 2 + a * w + 0.001, -w / 2 + b * w - 0.001; m = T4(((x0 + x1) / 2, 0, 0)); y = -0.036
            k.box("zinc", (0, y + 0.007, z), (x1 - x0, 0.012, h), m, skip=("-y",))
            u = lambda t: (150 + t * 724) / 1024
            k.quad("sign_base", [(x0, y, z - h / 2), (x1, y, z - h / 2), (x1, y, z + h / 2), (x0, y, z + h / 2)], [(u(a), 1 - 1022 / 1024), (u(b), 1 - 1022 / 1024), (u(b), 1 - 928 / 1024), (u(a), 1 - 928 / 1024)])
        steel(s, board, 1, 0.6)
    return s


ALL = {"base_workshop": workshop, "base_booth": booth, "base_posts": posts, "base_range": range_gate}
ALL.update({"base_label_" + what: (lambda n, i=i: label(n, i)) for i, what in enumerate(LABELS)})


if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        finish(ALL[name](name)).save(f"{out}/{name}")
        print(name, "saved")
