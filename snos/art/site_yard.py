"""What stands about on the building site: python site_yard.py OUT_DIR [name ...]
Fence and gate, huts, the board with the house as it was to be, stacks of everything a house is made of.
Fronts look to -Y, units are metres, Z up."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
from kit import place
from fracture import Structure, COURSE, HALF, scatter
from factory_steel import *
from factory_parts import along, blocks, steel_window
from site_machines import mixer_truck, excavator, small_mixer

DARK, RUST = "steel_dark", "rust"


# ---------------------------------------------------------------- fence, gate, board

def fence(name, seed=861, state=0):
    """Three metres of profiled sheet on two rails; the post stands at the -X end. state 1: a sheet hangs, 2: only the frame is left."""
    s = Structure(name, seed); L, H = 3.0, 2.05
    steel(s, lambda k: k.box(RUST, (-L / 2, 0.05, H / 2 - 0.05), (0.07, 0.07, H + 0.1)), 2, 0.4)
    for z in (0.45, 1.65): steel(s, lambda k: k.box(RUST, (0.018, 0.05, z), (L - 0.074, 0.03, 0.05)), 2, 0.5)
    for i in range(3):
        x = -1.0 + i * 1.0
        if state == 2 and i != 0: continue
        m = T4((x, 0.03, 0))
        if state == 1 and i == 1: m = T4((x + 0.12, -0.03, 0.02)) @ rot(9, "Y") @ rot(-5, "X")
        if state == 2: m = T4((x - 0.05, -0.06, -0.03)) @ rot(-4, "X")
        a, b = m @ Vector((0, 0, 0.06)), m @ Vector((0, 0, H))
        sheet(s, "fence_sheet", ribbed(1.0, 4, 0.032), a, b, m.to_3x3() @ Vector((0, -1, 0)), 2)
    return s


def gate(name):
    """Two leaves of pipe and mesh on tall posts; one is wide open, the other hangs by its upper hinge."""
    s = Structure(name, 865); W, H = 3.3, 2.1
    for q in (-1, 1):
        steel(s, lambda k: (k.box("paint_yellow", (q * 3.45, 0, 1.2), (0.16, 0.16, 2.5), masonry=True), k.box(DARK, (q * 3.45, 0, 2.47), (0.2, 0.2, 0.04))), 3, 0.35)
        m = T4((q * 3.34, 0.02, 0.12)) @ rot(-q * (96 if q < 0 else 38), "Z") @ rot(2.2 if q > 0 else 0, "Y")
        at = lambda x, z: m @ Vector((-q * x, 0, z))
        steel(s, lambda k: [bar(k, "paint_yellow", at(*a), at(*b), 0.05, 0.05, m.to_3x3() @ Vector((0, 1, 0))) for a, b in (((0.03, 0), (0.03, H)), ((W, 0), (W, H)), ((0.06, 0.03), (W - 0.03, 0.03)), ((0.06, H - 0.03), (W - 0.03, H - 0.03)), ((0.06, 1.0), (W - 0.03, 1.0)), ((W / 2, 0.06), (W / 2, 0.97)), ((W / 2, 1.03), (W / 2, H - 0.06)))], 4, 0.4)
        def mesh(k):
            for i in range(1, 12): bar(k, "zinc", at(i * W / 12, 0.05), at(i * W / 12, H - 0.05), 0.012, 0.012)
            for i in range(1, 8): bar(k, "zinc", at(0.05, i * H / 8), at(W - 0.03, i * H / 8), 0.012, 0.012)
        steel(s, mesh, 3, 0.8)
        sheet_m = m @ T4((-q * W * 0.27, -0.045, 0.72))
        steel(s, lambda k: k.box("paint_white" if q < 0 else "paint_red", (0, 0, 0.55), (0.9, 0.015, 0.6), sheet_m), 1, 0.6)
    return s


def board(name):
    """The house as it was to be: a painted board on a frame of timber, painted by make_textures.py."""
    s = Structure(name, 867); w, h, z0 = 5.0, 2.8, 1.1
    for x in (-2.2, 0, 2.2):
        s.timber("wood_old", (x, 0.1, (z0 + h) / 2 - 0.02), (0.14, 0.14, z0 + h + 0.12), pieces=3)
        s.solid("wood", lambda k: bar(k, "wood_old", (x, 0.16, 2.5), (x, 1.7, -0.02), 0.1, 0.1, (1, 0, 0)), 2, joint=0.8)
    for z in (z0 + 0.25, z0 + h / 2, z0 + h - 0.25): s.timber("wood_old", (0, 0.0, z), (w, 0.055, 0.1), pieces=3)
    n = 4
    for i in range(n):
        for j in range(2):
            a, b, c, d = i / n, (i + 1) / n, j / 2, (j + 1) / 2
            def draw(k):
                x0, x1, y, lo, hi = -w / 2 + a * w, -w / 2 + b * w, -0.043, z0 + c * h, z0 + d * h
                k.box("zinc", ((x0 + x1) / 2, y + 0.007, (lo + hi) / 2), (x1 - x0 - 0.004, 0.014, hi - lo - 0.004), skip=("-y",))
                k.quad("sign_site", [(x0 + 0.002, y, lo + 0.002), (x1 - 0.002, y, lo + 0.002), (x1 - 0.002, y, hi - 0.002), (x0 + 0.002, y, hi - 0.002)], [(a, c), (b, c), (b, d), (a, d)])
            steel(s, draw, 1, 0.6)
    s.timber("wood_old", (0, 0.04, z0 + h + 0.03), (w + 0.2, 0.3, 0.03), pieces=2)
    return s


# ---------------------------------------------------------------- huts

L, W, H = 6.0, 2.42, 2.52


def module(s, z, paint, trim="paint_white", things=0, x0=0.0):
    """One hut out of profiled sheet: a door and two windows in the front, one behind; z: height of its underside."""
    m = T4((x0, 0, z)); lo, hi = 0.16, H - 0.14
    for x in (-1, 1):
        for y in (-1, 1): steel(s, lambda k: k.box(trim, (x * (L / 2 - 0.06), y * (W / 2 - 0.06), H / 2), (0.12, 0.12, H - 0.004), m, masonry=True), 1, 0.35)
        for zz, t in ((0.08, 0.16), (H - 0.07, 0.14)): steel(s, lambda k: plate(k, trim, (x * (L / 2 - 0.05), 0, zz), (0.1, W - 0.244, t), m), 1, 0.4)
    for y in (-1, 1):
        for zz, t in ((0.08, 0.16), (H - 0.07, 0.14)): steel(s, lambda k: plate(k, trim, (0, y * (W / 2 - 0.05), zz), (L - 0.244, 0.1, t), m), 2, 0.4)
    def wall(q, spans, openings):
        """Sheet between the posts of a long side; openings: (x, width, low, high)."""
        y = q * (W / 2 - 0.05)
        out = Vector((0, q, 0))
        for a, b in spans:
            n = max(2, round((b - a) * 3.4))
            sheet(s, paint, ribbed(b - a - 0.004, n, 0.025), m @ Vector(((a + b) / 2, y, lo)), m @ Vector(((a + b) / 2, y, hi)), out, 2)
        for x, w, c, d in openings:
            if c > lo + 0.05: sheet(s, paint, ribbed(w, max(2, round(w * 3.4)), 0.025), m @ Vector((x, y, lo)), m @ Vector((x, y, c)), out, 1)
            if d < hi - 0.05: sheet(s, paint, ribbed(w, max(2, round(w * 3.4)), 0.025), m @ Vector((x, y, d)), m @ Vector((x, y, hi)), out, 1)
    end = L / 2 - 0.12
    front = [(-1.75, 1.1, 1.0, 2.0), (0.15, 1.1, 1.0, 2.0), (2.05, 0.9, lo, 2.14)]
    edges = [-end] + [v for x, w, *_ in front for v in (x - w / 2, x + w / 2)] + [end]
    wall(-1, list(zip(edges[::2], edges[1::2])), front)
    wall(1, [(-end, -0.55), (0.55, end)], [(0, 1.1, 1.0, 2.0)])
    for q in (-1, 1): sheet(s, paint, ribbed(W - 0.25, 7, 0.025), m @ Vector((q * (L / 2 - 0.05), 0, lo)), m @ Vector((q * (L / 2 - 0.05), 0, hi)), Vector((q, 0, 0)), 2)
    for x, q in ((-1.75, -1), (0.15, -1), (0, 1)):
        at = m @ T4((x, q * (W / 2 - 0.05), 1.5))
        steel_window(s, at, 1.09, 0.99, 2, 1, glass=0.75, surface="paint_white", pieces=2, bar_w=0.06)
        if q < 0: steel(s, lambda k: ([k.box(DARK, (-0.44 + i * 0.22, -0.07, 0), (0.014, 0.014, 1.04), at) for i in range(5)], [k.box(DARK, (0, -0.07, p * 0.5), (1.0, 0.012, 0.03), at) for p in (-1, 1)]), 1, 1.0)
    leaf = m @ T4((2.48, -W / 2 + 0.03, lo)) @ rot(-72 if things % 2 == 0 else -2, "Z")
    steel(s, lambda k: (plate(k, "paint_brown", (-0.43, 0, 0.98), (0.86, 0.04, 1.94), leaf), k.box(DARK, (-0.76, -0.04, 0.95), (0.12, 0.05, 0.03), leaf)), 2, 0.35)
    for i in range(3): s.timber("wood_old", (-1.93 + i * 1.93, 0, lo + 0.018), (1.925, W - 0.26, 0.035), m, pieces=2, end="wood_old")
    for i in range(3): sheet(s, "zinc", ribbed(W - 0.02, 7, 0.03), m @ Vector((-L / 2 + i * 2.0, 0, H + 0.006)), m @ Vector((-L / 2 + (i + 1) * 2.0 - 0.004, 0, H + 0.006)), UP, 2)
    s.inside = True
    floor = m @ T4((0, 0, lo + 0.036))
    if things < 2:  # a table with benches, lockers
        s.solid("wood", lambda k: (k.box("wood_raw", (-1.2, 0.1, 0.74), (1.5, 0.66, 0.04), floor), [k.box("wood_old", (-1.2 + a * 0.66, 0.1 + b * 0.25, 0.36), (0.06, 0.06, 0.71), floor) for a in (-1, 1) for b in (-1, 1)]), 3, joint=0.3)
        for y in (-0.52, 0.72): s.solid("wood", lambda k: (k.box("wood_old", (-1.2, y, 0.44), (1.4, 0.24, 0.04), floor), [k.box("wood_old", (-1.2 + a * 0.55, y, 0.21), (0.05, 0.2, 0.42), floor) for a in (-1, 1)]), 2, joint=0.3)
        for i in range(3): s.solid("metal", lambda k: (k.box("paint_grey", (1.0 + i * 0.41, 0.86, 0.9), (0.4, 0.42, 1.8), floor), k.box(DARK, (1.12 + i * 0.41, 0.64, 1.0), (0.03, 0.02, 0.14), floor)), 1, 0.12, 0.4)
    else:  # beds one over the other
        for q in (-1, 1):
            s.solid("metal", lambda k: [k.box(DARK, (-1.6 + a * 0.95, q * 0.72 + b * 0.36, 0.8), (0.04, 0.04, 1.6), floor) for a in (-1, 1) for b in (-1, 1)] + [k.box("cloth_blue" if h > 1 else "cloth", (-1.6, q * 0.72, h), (1.85, 0.68, 0.12), floor) for h in (0.42, 1.3)], 2, 0.2, 0.4)
    s.inside = False


def step_up(s, x, y, high):
    """A crate and a board as the doorstep."""
    s.solid("wood", lambda k: k.box("wood_old", (x, y, high / 2), (1.0, 0.55, high)), 2, 0.4, 0.4)


def hut(name, seed=871, paint="hut_blue", things=0):
    s = Structure(name, seed); s.fine = False
    for x in (-2.4, 0, 2.4): s.timber("sleeper", (x, 0, 0.08), (0.24, 2.5, 0.2), pieces=2)
    module(s, 0.18, paint, things=things)
    step_up(s, 2.05, -1.55, 0.2)
    steel(s, lambda k: turned(k, RUST, [(0, 0), (0.06, 0), (0.06, 0.75), (0.13, 0.78), (0, 0.9)], 7, T4((-2.3, 0.6, 0.18 + H + 0.03))), 1, 0.3)
    return s


def office(name):
    """Two huts one on the other with a gallery and stairs in front: here the foreman sat."""
    s = Structure(name, 875); s.fine = False
    for x in (-2.4, 0, 2.4): s.timber("sleeper", (x, 0, 0.08), (0.24, 2.5, 0.2), pieces=2)
    module(s, 0.18, "hut_blue", things=0)
    s.cluster = 1
    up = 0.18 + H + 0.05
    module(s, up, "hut_orange", things=3)
    s.cluster = 2
    y0, y1, z = -W / 2 - 0.02, -W / 2 - 1.12, up + 0.1
    for i in range(3): steel(s, lambda k: plate(k, DARK, (-2.0 + i * 2.0, (y0 + y1) / 2, z), (1.98, y0 - y1, 0.05)), 2, 0.4)
    for x in (-2.9, 0.0, 2.9): steel(s, lambda k: (k.box("paint_white", (x, y1 + 0.06, z / 2 - 0.03), (0.08, 0.08, z + 0.0)), bar(k, "paint_white", (x, y0 - 0.02, z - 0.08), (x, y1 + 0.1, z - 0.08), 0.06, 0.1)), 2, 0.4)
    railing(s, "paint_yellow", [(-2.96, y1 + 0.04, z + 0.02), (2.96, y1 + 0.04, z + 0.02)], 1.05, 1.0)
    railing(s, "paint_yellow", [(2.96, y1 + 0.1, z + 0.02), (2.96, y0, z + 0.02)], 1.05, 1.0)
    n = 13; rise = (z + 0.025) / n; run = 0.27  # stairs up the -X end
    foot, head = Vector((-3.0 - n * run, (y0 + y1) / 2, 0)), Vector((-3.0, (y0 + y1) / 2, z + 0.02))
    for q in (-1, 1):
        off = Vector((0, q * 0.47, 0))
        steel(s, lambda k: bar(k, "paint_yellow", foot + off + UP * 0.03, head + off - UP * 0.1, 0.05, 0.2), 3, 0.5)
        steel(s, lambda k: (bar(k, "paint_yellow", foot + off + UP * 1.0, head + off + UP * 0.95, 0.04, 0.04), [bar(k, "paint_yellow", foot.lerp(head, t) + off + UP * 0.05, foot.lerp(head, t) + off + UP * 0.98, 0.035, 0.035) for t in (0.03, 0.5, 0.97)]), 2, 0.5)
    for i in range(3): steel(s, lambda k: [k.box(DARK, (foot.x + (j + 0.5) * run, foot.y, (j + 1) * rise - 0.02), (run + 0.03, 0.888, 0.03)) for j in range(i * 4, min(i * 4 + 4 + (i == 2), n))], 1, 0.6)
    step_up(s, 2.05, -1.55, 0.2)
    return s


def toilet(name):
    s = Structure(name, 877); s.fine = False; c = "toilet_blue"
    steel(s, lambda k: plate(k, DARK, (0, 0, 0.05), (1.12, 1.12, 0.12)), 1, 0.3)
    for x, y, w, d in ((-0.52, 0, 0.04, 1.08), (0.52, 0, 0.04, 1.08), (0, 0.52, 1.0, 0.04)): s.solid("wood", lambda k: k.box(c, (x, y, 1.13), (w, d, 2.02), masonry=True), 2, 0.6, 0.6)
    m = T4((0.46, -0.5, 0.14)) @ rot(-24, "Z")
    s.solid("wood", lambda k: (k.box("paint_white", (-0.46, 0, 1.0), (0.9, 0.04, 1.96), m), k.box(c, (-0.46, -0.026, 1.0), (0.74, 0.012, 1.7), m)), 2, 0.6, 0.6)
    s.solid("wood", lambda k: loft(k, "paint_white", [[Vector((x, y, 2.142)) for x, y in ((-0.56, -0.56), (0.56, -0.56), (0.56, 0.56), (-0.56, 0.56))], [Vector((x, y, 2.3)) for x, y in ((-0.4, -0.46), (0.4, -0.46), (0.4, 0.46), (-0.4, 0.46))]]), 1, 0.3, 0.6)
    s.inside = True; s.solid("wood", lambda k: k.box(c, (0, 0.22, 0.34), (0.96, 0.54, 0.44)), 1, 0.4); s.inside = False
    return s


def fire_board(name):
    """Red board with everything against fire but the extinguisher; a box of sand under it."""
    s = Structure(name, 879)
    for x in (-0.8, 0.8): s.timber("wood_old", (x, 0.06, 1.0), (0.09, 0.09, 2.1), pieces=2)
    for i in range(4): s.timber("fuel_red", (0, 0, 0.98 + i * 0.27), (1.7, 0.03, 0.262), pieces=2)
    s.timber("fuel_red", (0, -0.02, 2.08), (1.86, 0.3, 0.03), pieces=2)
    steel(s, lambda k: (k.box("wood_raw", (-0.5, -0.045, 1.35), (0.035, 0.035, 1.1)), k.box("fuel_red", (-0.5, -0.045, 0.84), (0.22, 0.02, 0.3))), 1, 0.4)
    steel(s, lambda k: bar(k, "zinc", (0.1, -0.04, 0.9), (0.62, -0.04, 1.9), 0.03, 0.03), 1, 0.7)
    s.solid("metal", lambda k: turned(k, "fuel_red", [(0, 0), (0.05, 0.0), (0.15, 0.28), (0, 0.28)], 9, T4((0.05, -0.17, 1.5))), 1, 0.2)
    s.solid("wood", lambda k: (k.box("fuel_red", (0, -0.35, 0.28), (1.3, 0.55, 0.6)), k.box("fuel_red", (0, -0.33, 0.62), (1.36, 0.6, 0.04), rot(3, "X"))), 4, 0.8, 0.5)
    return s


# ---------------------------------------------------------------- stacks

def on_timbers(s, long, deep, n=3, high=0.1):
    for i in range(n): s.timber("wood_old", ((i - (n - 1) / 2) * long, 0, high / 2 - 0.01), (0.12, deep, high + 0.02), pieces=1, end="wood_old")


def bars(name):
    """Reinforcing steel: bundles of long bars, some already bent by the rain and a lorry, and two coils of wire."""
    s = Structure(name, 881); s.fine = False
    on_timbers(s, 2.6, 1.7)
    for b, y in enumerate((-0.55, 0.0, 0.5)):
        for half in (0, 1):
            def draw(k):
                for i in range(7):
                    dy, dz = ((-0.12, 0), (-0.04, 0), (0.04, 0), (0.12, 0), (-0.08, 0.065), (0.0, 0.065), (0.08, 0.065))[i]
                    end = s.rng.uniform(3.0, 3.7)
                    a, c = Vector((0.002, y + dy, 0.135 + dz)), Vector((end, y + dy * 1.3, 0.135 + dz))
                    if half: a.x, c.x = -a.x, -c.x
                    pipe(k, RUST, [a, a.lerp(c, 0.7), c + Vector((0, s.rng.uniform(-0.08, 0.08), -0.05 * s.rng.random()))], 0.022, 4)
            steel(s, draw, 1, 1.0, 0.5)
        for x in (-1.9, 1.9): steel(s, lambda k: k.box("zinc", (x, y, 0.17), (0.02, 0.34, 0.17)), 1, 0.2) if False else None
    for x, y, z, turn in ((-1.0, -1.75, 0.0, 0), (0.45, -1.7, 0.0, 3)):
        steel(s, lambda k: turned(k, RUST, [(0.36, 0.0), (0.56, 0.0), (0.62, 0.12), (0.56, 0.26), (0.36, 0.26), (0.32, 0.13), (0.36, 0.0)], 14, T4((x, y, z)) @ rot(turn, "X")), 4, 0.6, 0.6)
    return s


def rings(name):
    """Concrete rings for a well and two pipes for a drain."""
    s = Structure(name, 883); s.fine = False
    def ring(m, r, h, t=0.09):
        for a in (0, 180): s.shell("concrete", "concrete", [(r, 0), (r, h)], a, a + 180, t, 3, 1.2, 7, m)
    ring(T4((-1.3, 0.0, 0)), 0.58, 0.9); ring(T4((-1.27, 0.03, 0.905)), 0.58, 0.9)
    ring(T4((0.05, -0.35, 0)) @ rot(40, "Z"), 0.58, 0.9)
    for x, y in ((1.35, -0.1), (2.35, -0.05)): ring(T4((x, y - 1.0, 0.46)) @ rot(-90, "X"), 0.46, 2.1, 0.08)
    ring(T4((1.85, -1.1, 0.46 * 2 - 0.12 + 0.46)) @ rot(-90, "X"), 0.46, 2.1, 0.08)
    for x in (0.9, 2.8): s.timber("wood_old", (x, 0, 0.05), (0.1, 0.5, 0.12), rot(0, "Z"), pieces=1)
    return s


def planks(name):
    s = Structure(name, 885); s.fine = False
    on_timbers(s, 1.5, 1.2)
    for z in range(5):
        for i in range(5):
            if z == 4 and i in (0, 3): continue
            l = s.rng.uniform(3.8, 4.2)
            s.timber("wood_raw" if (z + i) % 3 else "wood_old", (s.rng.uniform(-0.1, 0.1), -0.46 + i * 0.23, 0.13 + z * 0.056), (l, 0.215, 0.05), pieces=2, joint=0.35)
    s.solid("wood", lambda k: k.box("wood_raw", (0.4, -0.85, 0.2), (3.6, 0.2, 0.045), rot(12, "Z") @ rot(-14, "X")), 2, joint=0.35)
    return s


def cement(name):
    """Bags on a pallet, gone hard long ago; the film they were wrapped in is in rags."""
    s = Structure(name, 887); s.fine = False
    for y in (-0.42, 0, 0.42): s.timber("wood_old", (0, y, 0.05), (1.2, 0.09, 0.1), pieces=1, end="wood_old")
    s.timber("wood_old", (0, 0, 0.114), (1.2, 1.0, 0.026), pieces=2, end="wood_old")
    for z in range(6):
        for i in range(3):
            for j in range(2):
                if z == 5 and (i, j) in ((0, 0), (1, 1), (2, 0)): continue
                x, y = ((i - 1) * 0.4, (j - 0.5) * 0.5) if z % 2 == 0 else ((i - 1) * 0.4 + 0.012, (j - 0.5) * 0.49)
                m = place(x, y, 0.128 + z * 0.127, s.rng.uniform(-3, 3))
                def bag(k):
                    ring = lambda q, zz, p: [m @ Vector((a * 0.19 * p, b * 0.235 * p, zz)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                    loft(k, "cement_bag", [ring(0, 0.0, 0.9), ring(0, 0.045, 1.0), ring(0, 0.085, 1.0), ring(0, 0.125, 0.88)])
                s.solid("concrete", bag, 1, 0.75, 0.15)
    return s


def block_pallet(name):
    s = Structure(name, 889); s.fine = False
    for y in (-0.42, 0, 0.42): s.timber("wood_old", (0, y, 0.05), (1.2, 0.09, 0.1), pieces=1, end="wood_old")
    s.timber("wood_old", (0, 0, 0.114), (1.2, 1.0, 0.026), pieces=2, end="wood_old")
    for z in range(5):
        for i in range(2):
            for j in range(3):
                if z == 4 and (i, j) != (1, 1) and (i, j) != (1, 2): continue
                m = place((i - 0.5) * 0.604, (j - 1) * 0.334, 0.128 + z * 0.252, s.rng.uniform(-0.8, 0.8))
                s.solid("brick", lambda k: k.box("block", (0, 0, 0.125), (0.6, 0.33, 0.25), m, masonry=True), 1, 0.35, 0.12)
    s.solid("brick", lambda k: k.box("block", (0, 0, 0.125), (0.6, 0.33, 0.25), place(0.9, -0.75, 0, 35), masonry=True), 1, 0.35, 0.1)
    return s


def forms(name):
    """Steel shutters stood against each other and a heap of props."""
    s = Structure(name, 891); s.fine = False
    for q in (-1, 1):
        for i in range(3):
            m = T4((0, q * (0.5 + i * 0.1), 0)) @ rot(q * 13, "X")
            def draw(k):
                k.box("paint_yellow" if i % 2 else "paint_blue", (0, 0, 1.25), (2.6, 0.02, 2.5), m)
                for x in (-1.25, -0.42, 0.42, 1.25): k.box(RUST, (x, q * 0.035, 1.25), (0.06, 0.05, 2.5), m)
                for z in (0.06, 1.25, 2.44): k.box(RUST, (0, q * 0.035, z), (2.44 if z == 1.25 else 2.44, 0.04, 0.05), m)
            steel(s, draw, 2, 0.5, 0.3)
    for i in range(9):
        y, z = 1.75 + (i % 5) * 0.085, 0.04 + (i // 5) * 0.07
        steel(s, lambda k: k.tube("paint_red" if i % 3 else RUST, [Vector((-1.4 + 0.05 * (i % 3), y + 0.04 * (i // 5), z)), Vector((1.4, y + 0.02 * (i % 4) + 0.04 * (i // 5), z))], 0.035, 5, end=RUST), 1, 0.4, 0.2)
    return s


def generator(name):
    """Diesel generator on skids; its tank is still half full."""
    s = Structure(name, 893); s.fine = False; s.fuel = 60000; c = "crane_yellow"
    for q in (-1, 1): steel(s, lambda k: k.box(DARK, (0, q * 0.45, 0.08), (2.3, 0.12, 0.18)), 1, 0.4)
    steel(s, lambda k: plate(k, DARK, (0, 0, 0.3), (2.2, 1.0, 0.25)), 3, 0.35)
    steel(s, lambda k: plate(k, c, (-0.35, 0, 0.93), (1.4, 0.96, 1.0)), 5, 0.3)
    for q in (-1, 1): steel(s, lambda k: [k.box(DARK, (-0.35, q * 0.49, 0.62 + i * 0.1), (0.9, 0.02, 0.05)) for i in range(6)], 1, 0.6)
    steel(s, lambda k: plate(k, c, (0.72, 0, 0.8), (0.7, 0.9, 0.74)), 2, 0.3)
    steel(s, lambda k: (k.box("paint_grey", (0.72, -0.47, 0.85), (0.5, 0.04, 0.4)), [turned(k, "lens", [(0, 0), (0.05, 0), (0.05, 0.02), (0, 0.02)], 8, T4((0.56 + i * 0.16, -0.49, 0.93)) @ rot(90, "X")) for i in range(3)]), 1, 0.5)
    steel(s, lambda k: pipe(k, RUST, [(-0.7, 0.2, 1.42), (-0.7, 0.2, 1.8), (-0.9, 0.2, 1.95)], 0.05, 6), 1, 0.5)
    steel(s, lambda k: (k.box(DARK, (-0.1, -0.2, 1.46), (0.05, 0.05, 0.1)), k.box(DARK, (-0.1, 0.0, 1.46), (0.05, 0.05, 0.1)), k.box(DARK, (-0.1, -0.1, 1.53), (0.05, 0.3, 0.05))))
    return s


def trestle_sign(name):
    """Red and white boards on two trestles: no way through."""
    s = Structure(name, 895)
    for x in (-0.8, 0.8): s.solid("wood", lambda k: [bar(k, "wood_old", (x, q * 0.35, -0.01), (x, q * 0.05, 0.98), 0.06, 0.05, (1, 0, 0)) for q in (-1, 1)], 2, joint=0.7)
    for z in (0.62, 0.9):
        for i in range(5): s.solid("wood", lambda k: k.box("fuel_red" if i % 2 == 0 else "paint_white", (-0.8 + i * 0.4, -0.2 + (z - 0.62) * 0.3 - 0.03, z), (0.399, 0.03, 0.17)), 1, joint=0.8)
    return s


ALL = {
    "site_fence": fence, "site_fence_loose": lambda n: fence(n, 862, 1), "site_fence_bare": lambda n: fence(n, 863, 2), "site_gate": gate, "site_board": board,
    "hut_blue": hut, "hut_orange": lambda n: hut(n, 872, "hut_orange", 3), "hut_green": lambda n: hut(n, 873, "machine_green", 1), "site_office": office, "toilet": toilet, "fire_board": fire_board,
    "bar_stack": bars, "ring_stack": rings, "plank_stack": planks, "cement_pallet": cement, "block_pallet": block_pallet, "form_stack": forms, "generator": generator, "trestle_sign": trestle_sign,
    "mixer_truck": mixer_truck, "excavator": excavator, "small_mixer": small_mixer,
}
LOOSE = {"toilet", "ring_stack", "cement_pallet", "block_pallet", "form_stack", "generator", "trestle_sign", "mixer_truck", "excavator", "small_mixer", "bar_stack", "plank_stack"}


if __name__ == "__main__":
    out = sys.argv[1]
    for name in sys.argv[2:] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        finish(ALL[name](name)).save(f"{out}/{name}", loose=name in LOOSE)
