"""Machines that were left on the building site, for site_yard.py: the lorry with the concrete drum, the excavator, a small
mixer. Units are metres, Z up, noses to -X."""
import math
from mathutils import Vector
from kit import place
from fracture import Structure
from factory_steel import *
from factory_machines import tyre

DARK, RUST = "steel_dark", "rust"


def wheel(s, x, y, r, w, surface="cab_blue"):
    """Wheel on the side of the lorry on which y lies; the dish looks outwards."""
    m = lying(x, y, r, "Y") if y > 0 else T4((x, y, r)) @ rot(90, "X")
    steel(s, lambda k: tyre(k, m, r, w, surface, 14), 1, 0.12)


def mixer_truck(name):
    """Three axles, a flat-nosed cabin, the drum with its band of paint. The concrete in it has set long ago."""
    s = Structure(name, 901); s.fine = False; c = "truck_white"
    r, front, rears = 0.5, -2.9, (1.35, 2.6)
    for q in (-1, 1): steel(s, lambda k: rolled(k, DARK, channel(0.08 * -q, 0.24), (-3.9, q * 0.42, 0.92), (3.5, q * 0.42, 0.92)), 5)
    for x in (-3.7, -1.4, 0.3, 1.95, 3.4): steel(s, lambda k: plate(k, DARK, (x, 0, 0.92), (0.1, 0.76, 0.18)))
    for x in (front, *rears):
        steel(s, lambda k: pipe(k, DARK, [(x, -0.9, r), (x, 0.9, r)], 0.08, 6), 2, 0.7)
        for q in (-1, 1):
            steel(s, lambda k: bar(k, DARK, (x - 0.5, q * 0.5, 0.74), (x + 0.5, q * 0.5, 0.74), 0.08, 0.1), 1, 0.6)
            steel(s, lambda k: k.box(DARK, (x, q * 0.5, 0.63), (0.14, 0.16, 0.16)), 1, 0.7)
            wheel(s, x, q * 1.0, r, 0.28)
            if x != front: wheel(s, x, q * 0.7, r, 0.26, DARK)
    mixer_cab(s, c)
    # tank for water, tool box, mudguards
    steel(s, lambda k: turned(k, c, [(0, -0.85), (0.24, -0.85), (0.27, -0.8), (0.27, 0.8), (0.24, 0.85), (0, 0.85)], 12, lying(-1.62, 0, 1.38, "Y")), 2, 0.4)
    for y in (-0.6, 0.6): steel(s, lambda k: k.box(DARK, (-1.62, y, 1.085), (0.3, 0.08, 0.1)))
    for q in (-1, 1):
        steel(s, lambda k: plate(k, "container_blue", (-0.35, q * 0.82, 0.82), (1.1, 0.4, 0.42)), 2, 0.25)
        steel(s, lambda k: [plate(k, DARK, (x, q * 0.86, 1.09), (2.35 if x == 1.98 else 0.1, 0.62, 0.04)) for x in (1.98,)], 2, 0.5)
        steel(s, lambda k: k.box("rubber", (3.22, q * 0.86, 0.78), (0.03, 0.6, 0.56)), 1, 0.4)
    drum(s, c)
    return s


def mixer_cab(s, c):
    x0, x1, w, low, belt, top = -4.3, -2.25, 1.18, 0.86, 1.78, 2.85
    steel(s, lambda k: plate(k, DARK, ((x0 + x1) / 2, 0, low - 0.03 + 0.24), (x1 - x0, 2.3, 0.06)), 2, 0.4)
    mid = (x0 + x1) / 2
    steel(s, lambda k: plate(k, c, (x0 + 0.03, 0, (low + belt) / 2), (0.06, 2 * w, belt - low)), 3, 0.3)
    steel(s, lambda k: (k.box(DARK, (x0 - 0.015, 0, 1.3), (0.03, 1.5, 0.34)), [k.box(c, (x0 - 0.035, 0, 1.2 + i * 0.1), (0.02, 1.4, 0.025)) for i in range(3)]), 1, 0.4)
    steel(s, lambda k: plate(k, "container_blue", (x0 - 0.05, 0, 0.66), (0.16, 2.36, 0.34)), 3, 0.4)
    for q in (-1, 1):
        s.solid("glass", lambda k: k.box("lens", (x0 - 0.14, q * 0.86, 0.68), (0.03, 0.34, 0.16)), 1)
        steel(s, lambda k: bar(k, c, (x0 + 0.04, q * (w - 0.05), belt), (x0 + 0.2, q * (w - 0.09), top), 0.09, 0.09, (0, 1, 0)), 1, 0.4)
        steel(s, lambda k: k.box(c, (x1 - 0.05, q * (w - 0.05), (low + top) / 2 + 0.12), (0.1, 0.1, top - low - 0.24), masonry=True), 1, 0.4)
        steel(s, lambda k: plate(k, c, (x1 - 0.45, q * (w - 0.04), (belt + top) / 2), (0.7, 0.05, top - belt)), 1, 0.3)
        steel(s, lambda k: plate(k, c, (x1 - 0.45, q * (w - 0.04), (low + belt) / 2 + 0.12), (0.7, 0.05, belt - low - 0.242)), 1, 0.3)
        hinge = T4((x0 + 0.1, q * (w - 0.03), low + 0.1)) @ rot(-40 if q < 0 else 0, "Z")  # the driver left his door open
        steel(s, lambda k: plate(k, c, (0.56, 0, 0.41), (1.1, 0.05, 0.82), hinge), 2, 0.3)
        steel(s, lambda k: [bar(k, c, hinge @ Vector(a), hinge @ Vector(b), 0.05, 0.05, hinge.to_3x3() @ Vector((0, 1, 0))) for a, b in (((0.08, 0, 0.82), (0.2, 0, 1.72)), ((0.2, 0, 1.72), (1.08, 0, 1.72)), ((1.08, 0, 0.82), (1.08, 0, 1.7)))], 1, 0.5)
        if q > 0: s.glass((0.63, 0, 1.25), (0.82, 0.008, 0.82), hinge, pieces=5)
        steel(s, lambda k: (k.box(DARK, (x0 - 0.06, q * (w + 0.13), 2.1), (0.07, 0.2, 0.4)), k.box(DARK, (x0 + 0.02, q * (w + 0.03), 2.34), (0.04, 0.2, 0.03))), 1, 0.5)
        steel(s, lambda k: k.box(DARK, (front_step := x0 + 0.62, q * 1.0, 0.5), (0.5, 0.3, 0.04)), 1, 0.5)
    m, high = frame((x0 + 0.045, 0, belt + 0.03), (x0 + 0.195, 0, top - 0.06), (-1, 0, 0))
    s.glass((0, 0, 0), (2.06, high, 0.01), m, pieces=9)
    steel(s, lambda k: plate(k, c, (x1 - 0.03, 0, (low + top) / 2 + 0.12), (0.05, 2 * w - 0.21, top - low - 0.25)), 3, 0.25)
    steel(s, lambda k: loft(k, c, [[Vector((x, y, z)) for y, z in ((-h, top), (-h, top + 0.05), (-h + 0.18, top + t), (h - 0.18, top + t), (h, top + 0.05), (h, top))] for x, h, t in ((x0 + 0.12, 1.0, 0.1), (x0 + 0.5, w, 0.2), (x1 - 0.2, w, 0.2), (x1, w, 0.14))]), 3, 0.15)
    s.solid("wood", lambda k: [(k.box("rubber", (mid + 0.35, y, 1.52), (0.55, 0.62, 0.14)), k.box("rubber", (mid + 0.62, y, 1.95), (0.12, 0.58, 0.74)), k.box("rubber", (mid + 0.35, y, 1.28), (0.4, 0.4, 0.34))) for y in (-0.55, 0.55)], 2, 0.3, seeds=[Vector((mid + 0.4, y, 1.6)) for y in (-0.55, 0.55)])
    wheel_at = place(x0 + 0.52, 0.55, 1.85) @ rot(-55, "Y")
    steel(s, lambda k: (turned(k, "rubber", [(0.2, -0.014), (0.235, -0.014), (0.235, 0.014), (0.2, 0.014), (0.2, -0.014)], 12, wheel_at), k.box(DARK, (0, 0, -0.012), (0.036, 0.42, 0.02), wheel_at)), 1, 0.5)
    steel(s, lambda k: k.box(DARK, (x0 + 0.22, 0, 1.5), (0.3, 2.1, 0.5)), 2, 0.12)


def drum(s, c):
    """Pear lying aslant: its mouth looks up and back, under it the bearings, behind it hopper and chute."""
    axis = T4((-1.05, 0, 1.78)) @ rot(12.5, "Y").inverted() @ rot(90, "Y")
    bands = [(0.0, 0.34), (0.05, 0.66), (0.55, 1.04), (1.0, 1.16), (1.9, 1.16), (2.35, 1.1), (3.35, 0.74), (4.1, 0.5), (4.32, 0.5)]
    radius = lambda t: next(a[1] + (b[1] - a[1]) * (t - a[0]) / (b[0] - a[0]) for a, b in zip(bands, bands[1:]) if a[0] <= t <= b[0])
    cuts = [(0.0, 0.8, c), (0.8, 1.25, "hut_orange"), (1.25, 1.7, c), (1.7, 2.15, "hut_orange"), (2.15, 3.0, c), (3.0, 4.32, c)]
    for a, b, colour in cuts:
        ts = [a] + [t for t, _ in bands if a + 0.02 < t < b - 0.02] + [b - 0.002]
        profile = [(0, ts[0])] + [(radius(t), t) for t in ts] + [(0, ts[-1])]
        steel(s, lambda k: turned(k, colour, profile, 16, axis), 3 if b - a > 0.6 else 2, 0.1)
    at = lambda t, side=0.0, drop=0.0: axis @ Vector((0, side, t)) - UP * drop
    steel(s, lambda k: (k.box(DARK, (-1.32, 0, 1.42), (0.5, 0.9, 0.84)), k.box(DARK, (-1.2, 0, 1.8), (0.24, 0.5, 0.4))), 2, 0.2)
    ring = at(3.5)
    for q in (-1, 1):  # the stand behind and the rollers on it
        steel(s, lambda k: (bar(k, DARK, (ring.x + 0.1, q * 0.42, 1.0), (ring.x, q * 0.46, ring.z - 0.56), 0.12, 0.12), bar(k, DARK, (ring.x + 0.85, q * 0.42, 1.0), (ring.x + 0.1, q * 0.46, ring.z - 0.62), 0.08, 0.08)), 1, 0.5)
        steel(s, lambda k: turned(k, DARK, [(0, -0.09), (0.12, -0.09), (0.12, 0.09), (0, 0.09)], 9, lying(ring.x, q * 0.46, ring.z - 0.5, "X")), 1, 0.7)
    mouth = at(4.32)
    steel(s, lambda k: bar(k, DARK, (3.45, 0, 1.0), (mouth.x + 0.25, 0, mouth.z + 0.62), 0.1, 0.1), 2, 0.5)
    def hopper(k):
        o = lambda r, z: [Vector((mouth.x + 0.32 + x * r, y * r, mouth.z + z)) for x, y in ((-0.7, -1), (0.9, -1), (0.9, 1), (-0.7, 1))]
        loft(k, "hut_orange", [o(0.24, 0.1), o(0.58, 0.72), o(0.53, 0.72), o(0.19, 0.12)])
    steel(s, hopper, 2, 0.6)
    a, b = Vector((mouth.x + 0.2, 0, mouth.z - 0.42)), Vector((mouth.x + 1.35, -0.55, mouth.z - 1.15))
    m, long = frame(a, b)
    arc = [(0.24 * math.sin(math.radians(t)), 0.2 - 0.24 * math.cos(math.radians(t))) for t in (-85, -50, -17, 17, 50, 85)]
    inner = [(x * 0.92, z * 0.92 + 0.02) for x, z in arc]
    steel(s, lambda k: rolled(k, "hut_orange", (arc + inner[::-1]), a, b), 2, 1.0)
    steel(s, lambda k: bar(k, DARK, (3.5, 0, 1.05), a.lerp(b, 0.25) - UP * 0.05, 0.08, 0.08), 1, 0.6)
    foot = Vector((3.62, 0.62, 0.62)); head = Vector((mouth.x + 0.3, 0.72, mouth.z + 0.5))
    ladder(s, DARK, foot, head, 0.4, 0.33, 1)
    steel(s, lambda k: [bar(k, DARK, (3.45, 0.62, 1.0), (3.72, 0.62, 1.0), 0.05, 0.05), bar(k, DARK, (mouth.x + 0.28, 0.2, mouth.z + 0.45), (mouth.x + 0.28, 0.62, mouth.z + 0.45), 0.05, 0.05)], 1, 0.6)


def excavator(name):
    """Crawler excavator that stopped with its bucket on the ground."""
    s = Structure(name, 903); s.fine = False; c = "crane_yellow"
    for q in (-1, 1):
        y = q * 0.98
        def loop(r0, k, surface, thick):
            pts = [(-1.45 + r0 * math.cos(math.radians(a)), 0.42 + r0 * math.sin(math.radians(a))) for a in (90, 126, 162, 198, 234, 270)] + [(1.45 + r0 * math.cos(math.radians(a)), 0.42 + r0 * math.sin(math.radians(a))) for a in (-90, -54, -18, 18, 54, 90)]
            rings = [[Vector((x, yy, z)) for x, z in pts] for yy in (y - thick / 2, y + thick / 2)]
            loft(k, surface, rings)
        steel(s, lambda k: loop(0.42, k, DARK, 0.5), 5, 0.4, seeds=[Vector((x, y, 0.42)) for x in (-1.5, -0.75, 0, 0.75, 1.5)])
        def cleats(k):
            for i in range(11):
                for z in (0.852, -0.004): k.box(RUST, (-1.4 + i * 0.28, y, z if z > 0 else 0.012), (0.07, 0.54, 0.03 if z > 0 else 0.03))
        steel(s, cleats, 3, 1.0, seeds=[Vector((x, y, 0.42)) for x in (-1, 0, 1)])
        steel(s, lambda k: [turned(k, c, [(0, 0), (0.24, 0), (0.24, 0.04), (0.1, 0.06), (0, 0.06)], 9, T4((x, y + q * 0.25, 0.42)) @ rot(-90 * q, "X")) for x in (-1.42, 1.42)], 2, 0.8, seeds=[Vector((x, y, 0.42)) for x in (-1.42, 1.42)])
    steel(s, lambda k: plate(k, DARK, (0, 0, 0.6), (1.5, 1.45, 0.36)), 2, 0.5)
    steel(s, lambda k: turned(k, DARK, [(0, 0.78), (0.62, 0.78), (0.62, 0.98), (0, 0.98)], 14), 2, 0.6)
    turn = rot(16, "Z")  # the house has not stopped quite straight
    at = lambda x, y, z: turn @ Vector((x, y, z))
    steel(s, lambda k: plate(k, c, (0.25, 0, 1.08), (3.1, 2.3, 0.2), turn), 4, 0.6)
    steel(s, lambda k: loft(k, c, [[at(x, y, z) for y, z in ((-1.15, 1.182), (-1.15, 1.9), (-1.0, 2.05), (1.0, 2.05), (1.15, 1.9), (1.15, 1.182))] for x in (0.45, 1.4)], around=True), 5, 0.35)
    steel(s, lambda k: loft(k, DARK, [[at(x, y, z) for y, z in ((-w, 0.95), (-w, 1.75), (-w + 0.2, 1.95), (w - 0.2, 1.95), (w, 1.75), (w, 0.95))] for x, w in ((1.802, 1.15), (2.1, 1.05), (2.28, 0.8))], around=True), 3, 0.9)
    steel(s, lambda k: loft(k, c, [[at(x, y, z) for y, z in ((-1.15, 1.182), (-1.15, 1.85), (-1.0, 2.0), (1.0, 2.0), (1.15, 1.85), (1.15, 1.182))] for x in (1.402, 1.8)], around=True), 2, 0.35)
    steel(s, lambda k: pipe(k, RUST, [at(0.9, 0.7, 2.04), at(0.9, 0.7, 2.35), at(1.02, 0.7, 2.5)], 0.05, 6), 1, 0.4)
    for q in (-1, 1): steel(s, lambda k: [k.box(DARK, (0.92, q * 1.16, 1.4 + i * 0.1), (0.7, 0.02, 0.05), turn) for i in range(4)], 1, 0.5)
    cab(s, turn, c)
    boom(s, at, c)
    return s


def cab(s, turn, c):
    """Driver's cabin on the left of the boom."""
    x0, x1, y0, y1, low, belt, top = -1.2, 0.35, -1.12, -0.22, 1.182, 1.85, 2.8
    mid = ((x0 + x1) / 2, (y0 + y1) / 2)
    for x in (x0 + 0.03, x1 - 0.03):
        for y in (y0 + 0.03, y1 - 0.03): steel(s, lambda k: k.box(c, (x, y, (low + top) / 2), (0.06, 0.06, top - low), turn), 1, 0.5)
    for y in (y0 + 0.02, y1 - 0.02):
        steel(s, lambda k: plate(k, c, (mid[0], y, (low + belt) / 2), (x1 - x0 - 0.122, 0.03, belt - low), turn), 1, 0.35)
        s.glass((mid[0], y, (belt + top) / 2), (x1 - x0 - 0.13, 0.008, top - belt - 0.02), turn, pieces=5)
    steel(s, lambda k: plate(k, c, (x1 - 0.02, mid[1], (low + top) / 2), (0.03, y1 - y0 - 0.122, top - low), turn), 2, 0.3)
    steel(s, lambda k: plate(k, c, (x0 + 0.02, mid[1], (low + 1.5) / 2), (0.03, y1 - y0 - 0.122, 1.5 - low), turn), 1, 0.35)
    s.glass((x0 + 0.02, mid[1], (1.5 + top) / 2), (0.008, y1 - y0 - 0.13, top - 1.52), turn, pieces=5)
    steel(s, lambda k: plate(k, c, (*mid, top + 0.03), (x1 - x0 + 0.1, y1 - y0 + 0.08, 0.06), turn), 2, 0.4)
    s.solid("wood", lambda k: (k.box("rubber", (mid[0] + 0.15, mid[1], 1.5), (0.5, 0.5, 0.14), turn), k.box("rubber", (mid[0] + 0.4, mid[1], 1.85), (0.12, 0.48, 0.6), turn), k.box("rubber", (mid[0] + 0.15, mid[1], 1.31), (0.3, 0.3, 0.25), turn)), 1, 0.3)


def boom(s, at, c):
    """Bent boom, stick, bucket, and the rams that move them; all in the plane y = 0.25 of the house."""
    y = 0.25
    root, knee, tip, elbow, wrist = (-0.95, 1.35), (-2.7, 3.35), (-4.6, 3.15), (-4.42, 3.6), (-5.0, 1.0)
    def limb(p, q, wide, h0, h1, pieces, surface=c, cut=0.0):
        a, b = at(p[0], y, p[1]), at(q[0], y, q[1])
        way = (b - a).normalized(); side = way.cross(UP).normalized(); up = side.cross(way)
        a = a + way * cut; b = b - way * cut
        steel(s, lambda k: loft(k, surface, [[e + side * u * wide / 2 + up * v * h / 2 for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for e, h in ((a, h0), (b, h1))]), pieces, 0.35)
    for q in (-1, 1): steel(s, lambda k: k.box(c, (0, 0, 0), (0.6, 0.06, 0.62), T4(at(-0.95, y + q * 0.24, 1.42))), 1, 0.7)
    limb(root, knee, 0.4, 0.42, 0.62, 3)
    limb(knee, tip, 0.4, 0.62, 0.36, 3, cut=0.002)
    limb(elbow, wrist, 0.3, 0.46, 0.28, 3)
    # rams: a thick tube and a thin bright one each
    def ram(p, q, r, off=0.0):
        a, b = at(p[0], y + off, p[1]), at(q[0], y + off, q[1])
        steel(s, lambda k: (pipe(k, c, [a, a.lerp(b, 0.58)], r, 7), pipe(k, "zinc", [a.lerp(b, 0.57), b], r * 0.55, 6)), 1, 0.6)
    for q in (-1, 1): ram((-1.3, 1.24), (-2.35, 2.85), 0.075, q * 0.27)
    ram((-2.75, 3.72), (-4.42, 3.78), 0.07)
    ram((-4.75, 3.4), (-5.32, 1.55), 0.06)
    steel(s, lambda k: k.box(DARK, (0, 0, 0), (0.3, 0.2, 0.34), T4(at(-5.2, y, 1.25))), 1, 0.7)
    # bucket: a half round shell with cheeks and teeth
    c0 = Vector((-4.75, 0.62))
    arc = [c0 + 0.6 * Vector((math.cos(math.radians(t)), math.sin(math.radians(t)))) for t in (130, 165, 200, 235, 270, 300)]
    inner = [c0 + 0.55 * Vector((math.cos(math.radians(t)), math.sin(math.radians(t)))) for t in (130, 165, 200, 235, 270, 300)]
    skin = arc + inner[::-1]
    steel(s, lambda k: loft(k, DARK, [[at(p.x, y + d, max(p.y, 0.03)) for p in skin] for d in (-0.42, 0.42)][::-1]), 3, 1.0)
    for q in (-1, 1):
        cheek = [inner[i] for i in range(6)]
        steel(s, lambda k: loft(k, DARK, [[at(p.x, y + q * 0.4 + d, max(p.y, 0.05)) for p in cheek] for d in (-0.02, 0.02)][::-1]), 1, 1.0)
    steel(s, lambda k: [k.box(RUST, (0, 0, 0), (0.24, 0.09, 0.05), T4(at(arc[-1].x + 0.1, y + (i - 1.5) * 0.24, arc[-1].y + 0.04)) @ rot(-28, "Y")) for i in range(4)], 1, 1.0)


def small_mixer(name):
    """The little mixer every site had: a tilted pear in a frame on two wheels."""
    s = Structure(name, 905); s.fine = False
    m = T4((0, 0, 0.98)) @ rot(-52, "Y")
    steel(s, lambda k: turned(k, "hut_orange", [(0, -0.42), (0.26, -0.42), (0.42, -0.2), (0.42, 0.08), (0.24, 0.42), (0.21, 0.42), (0.37, 0.07), (0.37, -0.18), (0.22, -0.37), (0, -0.37)], 12, m), 1, 0.6)
    s.solid("concrete", lambda k: turned(k, "concrete", [(0, -0.365), (0.2, -0.365), (0.33, -0.2), (0, -0.16)], 9, m), 1, 0.8)
    for q in (-1, 1):
        steel(s, lambda k: (bar(k, DARK, (0.0, q * 0.48, 1.05), (0.42, q * 0.4, 0.02), 0.06, 0.05), bar(k, DARK, (0.0, q * 0.48, 1.05), (-0.42, q * 0.4, 0.22), 0.06, 0.05), bar(k, DARK, (-0.4, q * 0.42, 0.24), (0.36, q * 0.42, 0.2), 0.045, 0.045)), 1, 0.7)
        wheel(s, -0.45, q * 0.52, 0.22, 0.1, DARK)
    steel(s, lambda k: (bar(k, DARK, (-0.45, -0.47, 0.22), (-0.45, 0.47, 0.22), 0.05, 0.05), bar(k, DARK, (0.36, -0.44, 0.12), (0.36, 0.44, 0.12), 0.05, 0.05), bar(k, DARK, (0, -0.5, 1.0), (0, -0.43, 1.0), 0.08, 0.08), bar(k, DARK, (0, 0.5, 1.0), (0, 0.43, 1.0), 0.08, 0.08)), 1, 0.7)
    steel(s, lambda k: (turned(k, DARK, [(0, -0.02), (0.22, -0.02), (0.22, 0.02), (0.18, 0.02), (0.18, -0.0), (0, 0.0)], 12, lying(0.05, 0.58, 1.02, "Y")), k.box("paint_grey", (0.12, -0.6, 0.86), (0.34, 0.24, 0.32))), 2, 0.4, seeds=[Vector((0.05, 0.58, 1.0)), Vector((0.12, -0.6, 0.86))])
    return s
