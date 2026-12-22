"""Buggy: two-seat sand rail. Run: /opt/blender-py/bin/python art/vehicles/buggy.py [--preview DIR]"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))
from kit import *  # noqa: E402,F403
from mathutils import Euler, Matrix, Vector  # noqa: E402

reset()
PAINT = material("paint", (0.02, 0.33, 0.36), 0.35)
PAINT2 = material("paint2", (0.82, 0.8, 0.74), 0.4)
FRAME = material("frame", (0.035, 0.037, 0.042), 0.42, 0.3)
METAL = material("metal", (0.55, 0.55, 0.56), 0.35, 0.9)
DARK = material("dark", (0.05, 0.05, 0.055), 0.7, 0.2)
RUBBER = material("rubber", (0.028, 0.027, 0.026), 0.92)
RIM = material("rim", (0.12, 0.115, 0.11), 0.38, 0.8)
SEAT = material("seat", (0.05, 0.048, 0.05), 0.85)
STITCH = material("accent", (0.75, 0.2, 0.03), 0.6)
SPRING = material("spring", (0.8, 0.22, 0.03), 0.4)
GLASS = material("lamp", (0.95, 0.93, 0.85), 0.12, 0.0, (1, 0.9, 0.7))
RED = material("tail", (0.5, 0.02, 0.01), 0.25, 0.0, (1, 0.05, 0.02))
SUIT = material("suit", (0.24, 0.22, 0.19), 0.88)
SUIT2 = material("suit2", (0.055, 0.055, 0.06), 0.85)
HELMET = material("helmet", (0.82, 0.8, 0.75), 0.25)
CAN = material("can", (0.36, 0.045, 0.02), 0.5)
CANVAS = material("canvas", (0.20, 0.16, 0.10), 0.95)
VISOR = material("visor", (0.02, 0.018, 0.02), 0.08, 0.6)

FA, RA = 1.27, -1.15          # axle positions
RF, RR = 0.37, 0.41           # tyre radii
TF, TR = 0.80, 0.80           # half track
WF, WR = 0.24, 0.32           # tyre widths

body = []


def both(o):
    body.extend([o, mirrored(o)])


def sym(points, r=0.021, mat=FRAME, bend=0.1):
    both(tube(points, r, mat, bend=bend))


def cross(y, z, x, r=0.018):
    body.append(tube([(-x, y, z), (x, y, z)], r, FRAME))


# --- frame ---------------------------------------------------------------
sym([(0.20, 1.52, 0.44), (0.33, 1.05, 0.36), (0.50, 0.55, 0.32), (0.55, -0.55, 0.32), (0.38, -1.25, 0.40), (0.34, -1.62, 0.50)])
sym([(0.20, 1.52, 0.60), (0.31, 1.05, 0.78), (0.56, 0.60, 0.84), (0.66, 0.05, 0.80), (0.66, -0.50, 0.80), (0.50, -1.10, 0.86), (0.36, -1.62, 0.78)])
sym([(0.52, 0.68, 0.83), (0.50, 0.22, 1.46), (0.50, -0.46, 1.55), (0.44, -1.10, 1.18), (0.36, -1.62, 0.80)], 0.024)
sym([(0.55, -0.52, 0.32), (0.66, -0.52, 0.80), (0.50, -0.48, 1.55)], 0.024, bend=0.05)
sym([(0.555, 0.58, 0.60), (0.60, 0.40, 0.58), (0.60, -0.40, 0.56), (0.61, -0.52, 0.56)], 0.019)
sym([(0.50, 0.55, 0.33), (0.56, 0.60, 0.84)], 0.019)
sym([(0.20, 1.52, 0.44), (0.20, 1.52, 0.60)])
sym([(0.33, 1.05, 0.36), (0.31, 1.05, 0.78)], 0.017)
sym([(0.36, -1.62, 0.50), (0.36, -1.62, 0.80)], 0.019)
sym([(0.54, -0.50, 1.10), (0.50, -1.10, 0.86)], 0.017)
sym([(0.38, -1.25, 0.40), (0.50, -1.10, 0.86)], 0.017)
for y, z, x in [(1.52, 0.44, 0.2), (1.52, 0.60, 0.2), (0.58, 0.84, 0.56), (0.22, 1.46, 0.5), (-0.47, 1.55, 0.5), (-0.52, 0.80, 0.66),
                (-0.51, 1.12, 0.545), (-1.10, 1.18, 0.44), (-1.62, 0.80, 0.36), (-1.62, 0.50, 0.34), (-0.55, 0.32, 0.55), (0.55, 0.33, 0.5)]:
    cross(y, z, x)
body.append(tube([(-0.5, -0.47, 1.55), (0.62, -0.52, 0.80)], 0.017, FRAME))
body.append(tube([(0.5, 0.22, 1.46), (-0.5, -0.46, 1.55)], 0.015, FRAME))
# side bars and bumpers
sym([(0.56, 0.42, 0.34), (0.80, 0.34, 0.36), (0.80, -0.40, 0.36), (0.56, -0.48, 0.34)], 0.022)
body.append(tube([(-0.20, 1.50, 0.46), (-0.32, 1.78, 0.44), (0.32, 1.78, 0.44), (0.20, 1.50, 0.46)], 0.024, FRAME))
body.append(tube([(-0.30, 1.76, 0.44), (-0.24, 1.72, 0.72), (0.24, 1.72, 0.72), (0.30, 1.76, 0.44)], 0.022, FRAME))
both(tube([(0.24, 1.72, 0.70), (0.24, 1.36, 0.72)], 0.017, FRAME))
body.append(tube([(-0.36, -1.60, 0.52), (-0.42, -1.84, 0.54), (0.42, -1.84, 0.54), (0.36, -1.60, 0.52)], 0.024, FRAME))
body.append(tube([(-0.30, -1.82, 0.54), (-0.26, -1.80, 0.80), (0.26, -1.80, 0.80), (0.30, -1.82, 0.54)], 0.02, FRAME))
# gussets where the hoops meet the rails
for p in [(0.655, -0.52, 0.80), (0.50, -0.47, 1.545), (0.505, 0.23, 1.45)]:
    both(sphere(p, 0.032, FRAME, 10, 6))


# --- body panels ---------------------------------------------------------
def nose_section(y, w, zt, zb, crown):
    pts = [(-w * 0.92, y, zb), (-w, y, zb + (zt - zb) * 0.55), (-w * 0.86, y, zt - crown * 0.55), (-w * 0.45, y, zt - crown * 0.1),
           (0, y, zt), (w * 0.45, y, zt - crown * 0.1), (w * 0.86, y, zt - crown * 0.55), (w, y, zb + (zt - zb) * 0.55), (w * 0.92, y, zb)]
    return pts


nose = loft([nose_section(1.60, 0.16, 0.585, 0.43, 0.03), nose_section(1.55, 0.205, 0.66, 0.40, 0.05), nose_section(1.30, 0.27, 0.775, 0.36, 0.06),
             nose_section(1.00, 0.345, 0.865, 0.34, 0.07), nose_section(0.72, 0.47, 0.93, 0.33, 0.07), nose_section(0.56, 0.545, 0.945, 0.33, 0.07)],
            PAINT, "nose", sub=2)
body.append(nose)
# hood stripe and vent sit on the nose
body.append(loft([[(x * s, y, z + 0.006) for x in (-0.09, -0.045, 0, 0.045, 0.09)] for y, z, s in
                  [(1.50, 0.684, 0.7), (1.30, 0.772, 0.9), (1.05, 0.848, 1.1), (0.80, 0.91, 1.3), (0.66, 0.932, 1.4)]], PAINT2, "stripe", caps=False, thick=0.006))
for i in range(4):
    both(box((0.24, 0.98 - i * 0.05, 0.872 + i * 0.013), (0.11, 0.022, 0.012), DARK, 0.004, Euler((math.radians(-13), 0, 0)).to_matrix()))
# windscreen lip
body.append(loft([[(-0.50, 0.60, 0.92), (-0.25, 0.63, 0.95), (0, 0.64, 0.96), (0.25, 0.63, 0.95), (0.50, 0.60, 0.92)],
                  [(-0.50, 0.53, 1.03), (-0.25, 0.555, 1.07), (0, 0.565, 1.08), (0.25, 0.555, 1.07), (0.50, 0.53, 1.03)]], VISOR, "screen", caps=False, thick=0.008, bevel=0.003))


def side_panel():
    rows = []
    for y, zb, zt, x in [(0.56, 0.35, 0.80, 0.535), (0.40, 0.34, 0.80, 0.605), (0.10, 0.34, 0.745, 0.655), (-0.20, 0.34, 0.735, 0.668), (-0.46, 0.34, 0.79, 0.672)]:
        rows.append([(x - 0.085, y, zb), (x - 0.02, y, zb + 0.08), (x + 0.012, y, (zb + zt) / 2), (x + 0.004, y, zt - 0.05), (x - 0.02, y, zt)])
    return loft(rows, PAINT, "door", caps=False, sub=1, thick=0.016)


both(side_panel())
both(loft([[(0.690, y, z + s) for y, z in ((0.34, 0.50), (0.05, 0.50), (-0.25, 0.50), (-0.44, 0.50))] for s in (0.0, 0.055)], PAINT2, "door_stripe", caps=False, thick=0.006))
# roof
body.append(loft([[(-0.49, y, z), (-0.25, y, z + 0.035), (0, y, z + 0.045), (0.25, y, z + 0.035), (0.49, y, z)] for y, z in
                  [(0.28, 1.475), (0.05, 1.52), (-0.2, 1.555), (-0.48, 1.575)]], PAINT, "roof", caps=False, sub=1, thick=0.014))
# floor, firewall, dash
body.append(box((0, 0.0, 0.325), (1.02, 1.12, 0.012), DARK, 0.003))
body.append(box((0, 0.85, 0.40), (0.72, 0.62, 0.012), DARK, 0.003, Euler((math.radians(6), 0, 0)).to_matrix()))
body.append(loft([[(-0.55, -0.60, 0.34), (0.55, -0.60, 0.34)], [(-0.62, -0.57, 0.80), (0.62, -0.57, 0.80)], [(-0.53, -0.535, 1.08), (0.53, -0.535, 1.08)]], DARK, "firewall", caps=False, thick=0.012))
body.append(loft([[(x, 0.56, 0.925), (x, 0.46, 0.93), (x, 0.40, 0.88), (x, 0.43, 0.72), (x, 0.56, 0.68)] for x in (-0.52, -0.26, 0, 0.26, 0.52)], DARK, "dash", bevel=0.008))
for x, r in ((-0.35, 0.045), (-0.21, 0.045), (0.0, 0.03), (0.08, 0.03)):
    a = Vector((x, 0.412, 0.80))
    body.append(cyl(a + Vector((0, 0.02, 0)), a + Vector((0, -0.012, 0)), r, METAL, 20, bevel=0.004))
    body.append(cyl(a + Vector((0, 0.0, 0)), a + Vector((0, -0.0135, 0)), r * 0.82, VISOR, 20))


# --- seats ---------------------------------------------------------------
def seat(x):
    out = []
    rows = []
    for y, z, w, d in [(0.16, 0.47, 0.20, 0.05), (0.02, 0.455, 0.22, 0.075), (-0.20, 0.42, 0.22, 0.10), (-0.36, 0.45, 0.21, 0.11), (-0.42, 0.62, 0.215, 0.10),
                       (-0.46, 0.85, 0.225, 0.085), (-0.49, 1.02, 0.20, 0.055), (-0.505, 1.14, 0.13, 0.02), (-0.51, 1.24, 0.11, 0.015)]:
        up = Vector((0, 0, 1)) if z < 0.45 or y > -0.3 else Vector((0, 0.98, 0.18))
        c = Vector((x, y, z))
        rows.append([c + Vector((u * w, 0, 0)) + up * (d * h) for u, h in ((-1, 1.0), (-0.86, 0.85), (-0.55, 0.05), (0, 0), (0.55, 0.05), (0.86, 0.85), (1, 1.0))])
    out.append(loft(rows, SEAT, "seat", caps=False, sub=1, thick=0.035))
    for s in (-1, 1):
        out.append(tube([(x + s * 0.085, -0.50, 1.10), (x + s * 0.085, -0.425, 1.03), (x + s * 0.075, -0.345 - 0.02, 0.86), (x + s * 0.03, -0.27, 0.62)], 0.016, STITCH, sides=4))
    out.append(box((x, -0.10, 0.375), (0.34, 0.42, 0.06), FRAME, 0.01))
    return out


body += seat(-0.29) + seat(0.29)

# --- engine --------------------------------------------------------------
body.append(box((0, -1.05, 0.60), (0.36, 0.42, 0.34), METAL, 0.03))
body.append(box((0, -1.05, 0.80), (0.26, 0.36, 0.09), DARK, 0.02))
for s in (-1, 1):
    for i in range(6):
        body.append(box((s * 0.235, -0.90 - i * 0.052, 0.60), (0.13, 0.018, 0.20), METAL, 0.004))
    body.append(cyl((s * 0.10, -1.05, 0.84), (s * 0.10, -1.05, 0.97), 0.065, DARK, 18, bevel=0.01))
    body.append(cyl((s * 0.10, -1.05, 0.97), (s * 0.10, -1.05, 0.99), 0.07, STITCH, 18, bevel=0.005))
body.append(cyl((0, -1.26, 0.62), (0, -1.36, 0.62), 0.15, DARK, 24, bevel=0.015))
body.append(cyl((0, -1.36, 0.62), (0, -1.385, 0.62), 0.05, METAL, 16, bevel=0.006))
body.append(cyl((-0.17, -1.24, 0.42), (0.17, -1.24, 0.42), 0.10, METAL, 20, bevel=0.01))
for s in (-1, 1):
    body.append(tube([(s * 0.26, -0.98, 0.52), (s * 0.37, -1.06, 0.47), (s * 0.33, -1.42, 0.50), (s * 0.16, -1.60, 0.62)], 0.024, METAL, bend=0.12))
body.append(cyl((-0.24, -1.62, 0.655), (0.24, -1.62, 0.655), 0.062, METAL, 20, bevel=0.012))
for s in (-1, 1):
    body.append(tube([(s * 0.12, -1.65, 0.67), (s * 0.13, -1.80, 0.70), (s * 0.13, -1.90, 0.73)], 0.027, METAL, bend=0.05, sides=12))
# radiator high behind the cabin
body.append(box((0, -0.80, 1.17), (0.62, 0.05, 0.30), DARK, 0.012, Euler((math.radians(-32), 0, 0)).to_matrix()))
for i in range(9):
    p = Vector((0, -0.80, 1.17)) + Euler((math.radians(-32), 0, 0)).to_matrix() @ Vector((0, -0.028, -0.12 + i * 0.03))
    body.append(box(p, (0.58, 0.006, 0.008), METAL, 0, Euler((math.radians(-32), 0, 0)).to_matrix()))

for s in (-1, 1):
    body.append(tube([(s * 0.29, -0.76, 1.27), (s * 0.485, -0.72, 1.40)], 0.011, FRAME, sides=6))
    body.append(tube([(s * 0.29, -0.86, 1.06), (s * 0.505, -0.78, 1.00)], 0.011, FRAME, sides=6))

# --- lights, whip --------------------------------------------------------
for s in (-1, 1):
    body.append(cyl((s * 0.275, 1.42, 0.86), (s * 0.275, 1.56, 0.86), 0.078, FRAME, 24, r2=0.092, bevel=0.012))
    body.append(cyl((s * 0.275, 1.545, 0.86), (s * 0.275, 1.566, 0.86), 0.079, GLASS, 24, bevel=0.006))
    body.append(tube([(s * 0.275, 1.48, 0.79), (s * 0.24, 1.46, 0.71)], 0.014, FRAME))
    body.append(box((s * 0.29, -1.665, 0.80), (0.12, 0.03, 0.05), RED, 0.008))
bar = Euler((math.radians(6), 0, 0)).to_matrix()
body.append(box((0, 0.27, 1.565), (0.86, 0.06, 0.075), FRAME, 0.012, bar))
for i in range(10):
    body.append(box((-0.375 + i * 0.0833, 0.303, 1.568), (0.066, 0.012, 0.05), GLASS, 0.004, bar))
for s in (-1, 1):
    body.append(box((s * 0.36, 0.25, 1.51), (0.03, 0.04, 0.07), FRAME, 0.006))
body.append(tube([(0.36, -1.58, 0.84), (0.37, -1.70, 1.7), (0.39, -1.92, 2.45)], [0.008, 0.006, 0.004], DARK, bend=0.4, sides=5))
body.append(loft([[(0.385, -1.86, 2.28), (0.392, -1.93, 2.46)], [(0.42, -2.05, 2.24), (0.41, -2.08, 2.38)], [(0.38, -2.24, 2.24), (0.385, -2.25, 2.32)]], STITCH, "flag", caps=False, thick=0.003))
# mirrors
both(tube([(0.52, 0.52, 1.02), (0.64, 0.50, 1.07)], 0.009, FRAME, sides=6))
both(box((0.68, 0.49, 1.08), (0.10, 0.03, 0.065), DARK, 0.012))

# --- numbers, luggage, brake light ---------------------------------------
for s in (-1, 1):
    n = lettering("07", 0.27, PAINT2)
    n.data.transform(Matrix.Translation((s * 0.686, -0.06, 0.63)) @ Matrix.Rotation(math.radians(90 * s), 4, "Z"))
    body.append(n)
n = lettering("07", 0.20, PAINT2)
n.data.transform(Matrix.Translation((0, -0.16, 1.607)) @ Matrix.Rotation(math.radians(-86), 4, "X"))
body.append(n)
can = Vector((0.565, -0.74, 1.00))
body.append(box(can, (0.13, 0.27, 0.33), CAN, 0.022))
for z in (-0.07, 0.07):
    body.append(box(can + Vector((0, 0, z)), (0.137, 0.277, 0.018), DARK, 0.004))
for s in (-1, 1):
    body.append(tube([can + Vector((0, s * 0.09, 0.16)), can + Vector((0, s * 0.085, 0.20)), can + Vector((0, s * 0.02, 0.20))], 0.009, CAN, sides=6))
body.append(cyl(can + Vector((0, 0.07, 0.16)), can + Vector((0, 0.10, 0.205)), 0.022, DARK, 12, bevel=0.004))
bag = Vector((-0.55, -0.76, 0.96))
body.append(cyl(bag + Vector((0, 0.19, 0)), bag + Vector((0, -0.19, 0)), 0.10, CANVAS, 20, bevel=0.03))
for y in (-0.10, 0.10):
    body.append(cyl(bag + Vector((0, y + 0.012, 0)), bag + Vector((0, y - 0.012, 0)), 0.104, DARK, 20, bevel=0.003))
body.append(box((0, -0.512, 1.548), (0.52, 0.022, 0.034), RED, 0.006))
body.append(box((0, -0.500, 1.548), (0.56, 0.022, 0.050), FRAME, 0.006))
for s in (-1, 1):                                            # mud flaps behind the rear wheels
    body.append(loft([[(s * (TR - 0.15), -1.60, 0.62), (s * (TR + 0.15), -1.60, 0.62)], [(s * (TR - 0.15), -1.66, 0.42), (s * (TR + 0.15), -1.66, 0.42)],
                      [(s * (TR - 0.14), -1.70, 0.27), (s * (TR + 0.14), -1.70, 0.27)]], RUBBER, "flap", caps=False, thick=0.010))

# --- fenders -------------------------------------------------------------
def fender(y, r, w, a0, a1, x, mat):
    rows = []
    for i in range(9):
        a = math.radians(a0 + (a1 - a0) * i / 8)
        rr = r + 0.02 * math.sin(math.pi * i / 8)
        rows.append([(x + u * w / 2, y + rr * math.cos(a) * (1 - 0.0 * u), RF * 0 + rr * math.sin(a) - abs(u) ** 3 * 0.035) for u in (-1, -0.6, 0, 0.6, 1)])
    return rows


for (y, z0, r, w, a0, a1, x) in ((FA, RF, RF + 0.10, WF + 0.05, 40, 165, TF), (RA, RR, RR + 0.11, WR + 0.03, 35, 160, TR)):
    rows = [[(px, py, pz + z0) for px, py, pz in row] for row in fender(y, r, w, a0, a1, x, PAINT)]
    both(loft(rows, PAINT, "fender", caps=False, sub=1, thick=0.012))
    both(tube([(x - w * 0.3, y + 0.05, z0 + r - 0.01), (x - 0.28, y + 0.03, z0 + r - 0.16)], 0.012, FRAME, sides=6))

# --- suspension ----------------------------------------------------------
arms = {}


def side_parts(s):
    f = []
    for y0, y1, z0, z1 in ((1.06, 1.46, 0.40, 0.31), (1.10, 1.44, 0.58, 0.48)):
        f.append(tube([(s * 0.29, y0, z0), (s * 0.66, FA, z1)], 0.017, METAL))
        f.append(tube([(s * 0.24, y1, z0), (s * 0.66, FA, z1)], 0.017, METAL))
        f.append(sphere((s * 0.665, FA, z1), 0.03, DARK, 10, 6))
    f.append(tube([(s * 0.15, 1.15, 0.50), (s * 0.66, 1.18, 0.39)], 0.010, METAL, sides=6))
    f.append(cyl((s * 0.63, FA, RF), (s * 0.72, FA, RF), 0.055, DARK, 16, bevel=0.01))
    f.append(tube([(s * 0.665, FA, 0.31), (s * 0.67, FA, 0.48)], 0.026, METAL))
    fs = shock((s * 0.55, FA - 0.02, 0.36), (s * 0.31, FA - 0.10, 0.80))
    r = []
    r.append(tube([(s * 0.52, -0.50, 0.40), (s * 0.60, -0.80, 0.42), (s * 0.63, RA, RR)], 0.03, FRAME, bend=0.15))
    r.append(tube([(s * 0.34, -0.72, 0.36), (s * 0.60, RA + 0.05, RR - 0.03)], 0.02, FRAME))
    r.append(cyl((s * 0.60, RA, RR), (s * 0.70, RA, RR), 0.07, DARK, 16, bevel=0.01))
    r.append(cyl((s * 0.16, -1.24, 0.42), (s * 0.60, RA, RR), 0.02, METAL, 10))
    for q in ((0.21, -1.235, 0.42), (0.54, -1.162, 0.411)):
        r.append(sphere((s * q[0], q[1], q[2]), (0.055, 0.045, 0.045), RUBBER, 12, 8))
    rs = shock((s * 0.60, -0.92, 0.45), (s * 0.475, -0.86, 1.02), 1.15)
    return f + fs + r + rs


def shock(a, b, k=1.0):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    L = (b - a).length
    return [cyl(a, a + d * L * 0.62, 0.016 * k, METAL, 10), cyl(a + d * L * 0.45, b, 0.028 * k, DARK, 14, bevel=0.004),
            cyl(a + d * L * 0.08, a + d * L * 0.11, 0.05 * k, METAL, 16), cyl(a + d * L * 0.86, a + d * L * 0.89, 0.05 * k, METAL, 16),
            spring(a + d * L * 0.11, a + d * L * 0.86, 0.042 * k, 0.0075 * k, 7, SPRING), sphere(a, 0.024, DARK, 8, 6), sphere(b, 0.024, DARK, 8, 6)]


susp = side_parts(1) + side_parts(-1)

# --- steering wheel and driver ------------------------------------------
WX = -0.29
wc = Vector((WX, 0.20, 0.915))
tilt = Euler((math.radians(62), 0, 0)).to_matrix()      # wheel plane normal points at the driver


def on_wheel(ang, r=0.165, up=0.0):
    a = math.radians(ang)
    return wc + tilt @ Vector((r * math.cos(a), r * math.sin(a), up))


n = 28
steer = [tube([on_wheel(360 * i / n) for i in range(n)], 0.014, SEAT, closed=True, bend=0.0001)]
for a in (0, 180, 270):
    steer.append(tube([wc + tilt @ Vector((0, 0, -0.02)), on_wheel(a)], 0.011, METAL, sides=6))
steer.append(cyl(wc + tilt @ Vector((0, 0, -0.035)), wc + tilt @ Vector((0, 0, 0.004)), 0.035, DARK, 16, bevel=0.006))
column = cyl(wc + tilt @ Vector((0, 0, -0.03)), wc + tilt @ Vector((0, 0, -0.26)), 0.017, METAL, 10)
body.append(column)

J = {}
hip = Vector((WX, -0.25, 0.575))
J["pelvis"] = (hip, (0.15, 0.115))
J["belly"] = (hip + Vector((0, -0.06, 0.15)), (0.135, 0.105))
J["chest"] = (hip + Vector((0, -0.085, 0.33)), (0.165, 0.12))
J["neck0"] = (hip + Vector((0, -0.075, 0.46)), (0.095, 0.075))
J["neck"] = (hip + Vector((0, -0.05, 0.54)), 0.055)
B = [("pelvis", "belly"), ("belly", "chest"), ("chest", "neck0"), ("neck0", "neck")]
hands = {}
for s, tag in ((1, "r"), (-1, "l")):
    hand = on_wheel(8 if s > 0 else 172, 0.168)
    hands[tag] = hand
    sh = hip + Vector((s * 0.20, -0.08, 0.395))
    el = Vector((WX + s * 0.275, -0.055, 0.80))
    wrist = hand + Vector((s * 0.012, -0.075, -0.018))
    J["sh" + tag] = (sh, 0.075)
    J["el" + tag] = (el, 0.052)
    J["wr" + tag] = (wrist, 0.036)
    B += [("chest", "sh" + tag), ("sh" + tag, "el" + tag), ("el" + tag, "wr" + tag)]
    hp = hip + Vector((s * 0.095, 0.06, -0.01))
    kn = Vector((WX + s * 0.135, 0.255, 0.715))
    an = Vector((WX + s * 0.10, 0.60, 0.455))
    J["hp" + tag] = (hp, 0.098)
    J["kn" + tag] = (kn, 0.066)
    J["an" + tag] = (an, 0.047)
    B += [("pelvis", "hp" + tag), ("hp" + tag, "kn" + tag), ("kn" + tag, "an" + tag)]
driver = [skin(J, B, SUIT, 2, "driver")]
for s, tag in ((1, "r"), (-1, "l")):
    # boot
    an = J["an" + tag][0]
    driver.append(loft([[an + Vector((dx * w, dy, dz)) for dx, dz in ((-1, -0.03), (-0.8, h), (0.8, h), (1, -0.03), (0.8, -0.075), (-0.8, -0.075))] for dy, w, h in
                        ((-0.075, 0.035, 0.05), (0.0, 0.046, 0.075), (0.09, 0.048, 0.02), (0.17, 0.046, -0.005), (0.215, 0.03, -0.02))], SUIT2, "boot", sub=1))
    driver.append(tube([an + Vector((0, -0.012, 0.03)), an.lerp(J["kn" + tag][0], 0.45)], [0.056, 0.062], SUIT2, sides=12))
    # glove wrapped around the rim
    h = hands[tag]
    ang = 8 if s > 0 else 172
    wr = J["wr" + tag][0]
    driver.append(sphere(h.lerp(wr, 0.45), (0.034, 0.05, 0.040), SUIT2, 14, 10))
    driver.append(tube([wr + (J["el" + tag][0] - wr) * 0.22, wr, h.lerp(wr, 0.5)], [0.044, 0.038, 0.034], SUIT2, sides=10, bend=0.02))
    for i in range(4):
        a = ang + (i - 1.5) * 7.4
        c = on_wheel(a)
        out_dir = (c - wc).normalized()
        nrm = tilt @ Vector((0, 0, 1))
        pts = [c + (out_dir * math.cos(t) + nrm * math.sin(t)) * 0.026 for t in (2.6, 1.9, 1.1, 0.3, -0.5, -1.3, -2.1)]
        driver.append(tube(pts, 0.0118, SUIT2, bend=0.004, sides=7))
    c = on_wheel(ang + s * 22)
    driver.append(tube([h.lerp(wr, 0.35), on_wheel(ang + s * 14, 0.15, 0.022), c + (tilt @ Vector((0, 0, 0.024)))], 0.0125, SUIT2, bend=0.02, sides=7))
# collar and helmet
head = hip + Vector((0, -0.005, 0.70))
driver.append(tube([head + Vector((0.07 * math.cos(a), -0.035 + 0.07 * math.sin(a), -0.135)) for a in (i * math.pi / 6 for i in range(12))], 0.026, SUIT2, closed=True, bend=0.0001))


def helmet_pt(u, v):
    """u: azimuth from the face, v: elevation. Full-face off-road helmet with a chin bar."""
    x, y, z = math.sin(u) * math.cos(v), math.cos(u) * math.cos(v), math.sin(v)
    chin = max(0, -v / 1.1) * max(0, math.cos(u)) ** 1.5
    return head + Vector((x * 0.128, y * 0.152 + chin * 0.055, z * (0.142 if v > 0 else 0.150)))


rows = []
for i in range(13):
    v = math.radians(-62 + 152 * i / 12)
    rows.append([helmet_pt(2 * math.pi * k / 28, v) for k in range(28)])
hm = loft(rows, HELMET, "helmet")
driver.append(hm)
vis = []
for i in range(5):
    v = math.radians(-14 + 34 * i / 4)
    vis.append([head + (helmet_pt(u, v) - head) * 1.03 for u in (math.radians(-68 + 136 * k / 14) for k in range(15))])
driver.append(loft(vis, VISOR, "visor", caps=False, thick=0.01, bevel=0.003))
peak = [[head + Vector((x * w, y - 0.035 * x * x, z - 0.030 * x * x)) for x in (-1, -0.6, 0, 0.6, 1)] for y, z, w in ((0.075, 0.116, 0.098), (0.13, 0.112, 0.108), (0.19, 0.092, 0.104), (0.225, 0.074, 0.088))]
driver.append(loft(peak, PAINT, "peak", caps=False, sub=1, thick=0.008))
driver.append(loft([[head + (helmet_pt(u, v) - head) * 1.012 for u in (math.radians(x) for x in (-9, -4, 4, 9))] for v in (math.radians(20 + 14 * i) for i in range(12)) if v < 1.57], PAINT, "hstripe", caps=False))


# --- wheels --------------------------------------------------------------
def wheel(name, R, W, rim_r, blocks, rows_x, sx):
    parts = []
    h = W / 2
    prof = [(rim_r - 0.012, -h * 0.72), (rim_r + 0.012, -h * 0.90), (rim_r + 0.05, -h * 1.0), ((R + rim_r) / 2 + 0.01, -h * 1.05), (R - 0.045, -h * 0.98), (R - 0.022, -h * 0.80),
            (R - 0.014, -h * 0.4), (R - 0.012, 0), (R - 0.014, h * 0.4), (R - 0.022, h * 0.80), (R - 0.045, h * 0.98), ((R + rim_r) / 2 + 0.01, h * 1.05), (rim_r + 0.05, h), (rim_r + 0.012, h * 0.90), (rim_r - 0.012, h * 0.72)]
    parts.append(lathe(prof, RUBBER, 40, "tyre", 50))
    for r_i, (x, bw, bl, skew) in enumerate(rows_x):
        for k in range(blocks):
            a = 2 * math.pi * (k + 0.5 * (r_i % 2)) / blocks
            drop = 0.012 * (abs(x) / h) ** 2
            rot = Euler((a, 0, 0)).to_matrix() @ Euler((0, math.radians(-26 * (1 if x > 0 else -1)) if abs(x) > h * 0.7 else 0, 0)).to_matrix() @ Euler((0, 0, math.radians(skew))).to_matrix()
            c = Euler((a, 0, 0)).to_matrix() @ Vector((x, 0, R - 0.016 - drop))
            parts.append(box(c, (bw, bl, 0.034), RUBBER, 0.004, rot, 1))
    # rim: barrel, dish, spokes, beadlock ring
    parts.append(lathe([(rim_r, -h * 0.80), (rim_r - 0.02, -h * 0.70), (rim_r - 0.035, 0), (rim_r - 0.02, h * 0.68), (rim_r + 0.002, h * 0.80), (rim_r + 0.004, h * 0.90), (rim_r - 0.022, h * 0.92), (rim_r - 0.03, h * 0.62), (rim_r - 0.045, h * 0.2), (rim_r - 0.045, -h * 0.75)], RIM, 36, "barrel"))
    ring = lathe([(rim_r - 0.024, h * 0.88), (rim_r - 0.022, h * 0.97), (rim_r + 0.008, h * 0.97), (rim_r + 0.010, h * 0.88)], METAL, 36, "beadlock")
    parts.append(ring)
    for k in range(16):
        a = 2 * math.pi * k / 16
        c = Vector((h * 0.97, math.cos(a) * (rim_r - 0.007), math.sin(a) * (rim_r - 0.007)))
        parts.append(cyl(c, c + Vector((0.007, 0, 0)), 0.006, DARK, 6))
    for k in range(6):
        a = 2 * math.pi * k / 6
        q = Euler((a, 0, 0)).to_matrix()
        for dy in (-0.022, 0.022):
            parts.append(loft([[q @ Vector((x0 + px, dy * 1.0 * sp + py, z)) for px, py in ((-0.012, -0.010), (0.012, -0.007), (0.012, 0.007), (-0.012, 0.010))] for z, x0, sp in
                               ((0.045, h * 0.40, 0.8), (rim_r * 0.55, h * 0.46, 1.1), (rim_r - 0.034, h * 0.60, 1.9))], RIM, "spoke", bevel=0.003))
    parts.append(lathe([(0, h * 0.60), (0.026, h * 0.60), (0.030, h * 0.55), (0.055, h * 0.48), (0.062, h * 0.40), (0.062, h * 0.10), (0, h * 0.10)], METAL, 20, "hub"))
    parts.append(lathe([(0, -h * 0.2), (0.115, -h * 0.2), (0.115, -h * 0.08), (0, -h * 0.08)], METAL, 24, "disc"))
    o = join(parts, name)
    return o


front_rows = [(-0.098, 0.05, 0.036, 0), (-0.040, 0.052, 0.034, 18), (0.040, 0.052, 0.034, -18), (0.098, 0.05, 0.036, 0)]
rear_rows = [(-0.135, 0.055, 0.042, 0), (-0.070, 0.072, 0.036, 22), (0.0, 0.05, 0.036, 0), (0.070, 0.072, 0.036, -22), (0.135, 0.055, 0.042, 0)]
wf = wheel("wheel_f", RF, WF, 0.19, 22, front_rows, 1)
wr = wheel("wheel_r", RR, WR, 0.20, 24, rear_rows, 1)

wheels = []
for base, y, z, x in ((wf, FA, RF, TF), (wr, RA, RR, TR)):
    for s, tag in ((1, "r"), (-1, "l")):
        o = bpy.data.objects.new(f"{base.name}{tag}", base.data.copy())
        if s < 0:
            o.data.transform(Matrix.Rotation(math.pi, 4, "Z"))
        o.location = (s * x, y, z)
        bpy.context.scene.collection.objects.link(o)
        wheels.append(o)
bpy.data.objects.remove(wf)
bpy.data.objects.remove(wr)

b = join(body, "body")
sp = join(susp, "suspension")
st = join(steer, "steering", wc)
dr = join(driver, "driver")
objs = [b, sp, st, dr] + wheels
bpy.context.view_layer.update()
bake_ao(objs, rays=24)
bake_wear(objs)
print("TRIS", {o.name: tris([o]) for o in objs}, tris(objs))
if "--preview" in sys.argv:
    out = sys.argv[sys.argv.index("--preview") + 1]
    os.makedirs(out, exist_ok=True)
    views = [("a_front34", 40, 14), ("b_rear34", 215, 16), ("c_side", 270, 6), ("d_front", 0, 8)]
    if "--view" in sys.argv:
        views = [v for v in views if v[0][0] in sys.argv[sys.argv.index("--view") + 1]]
    studio(out, (0, -0.05, 0.75), 5.6, views, samples=20)
if "--cockpit" in sys.argv:
    out = sys.argv[sys.argv.index("--cockpit") + 1]
    os.makedirs(out, exist_ok=True)
    studio(out, (-0.29, 0.1, 0.88), 2.1, [("cockpit_left", 285, 12), ("cockpit_front", 320, 35), ("cockpit_top", 200, 50)], samples=16)
if "--no-export" not in sys.argv:
    here = os.path.dirname(os.path.abspath(__file__))
    one_surface(objs, os.path.join(here, "../../vehicles/buggy/palette.tres"))
    export(os.path.join(here, "../../vehicles/buggy/buggy.glb"), objs)
