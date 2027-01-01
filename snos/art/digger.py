"""The brigade's own crawler excavator: python digger.py OUT_DIR
Every joint is a node of its own with its origin in the pin, so that the machine can work: house (turns about Z), boom, stick,
bucket and bonnet (turn about X), rams that point at each other. +Y forward, +Z up, metres. A limb at rest points forward.
Materials: digger is painted, digger_steel bare, digger_rod polished; the game gives each its rusty or its mended look."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import bake_ao, export
from smooth import Machine, fillet

R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians
PAINT, STEEL, ROD, RUBBER, GLASS, LENS, DARK = "digger", "digger_steel", "digger_rod", "rubber_grip", "glass", "lens", "tape"

SLEW = 0.96                              # height of the slewing ring
FOOT = Vector((0.16, 0.62, 0.62))        # pin of the boom, from the ring
KNEE_PIN, LUG = (1.72, 0.36), (1.95, 1.14)   # on the boom: rods of its own rams below, ram of the stick on top
BOOM = 4.05                              # pin to pin
TAIL = (-0.52, 0.34)                     # of the stick, where its ram pulls
STICK_LUG, STICK = (0.10, 0.36), 2.05    # ram of the bucket, pin of the bucket
LINK = 1.78                              # pin of the link on the stick
EAR = (-0.02, 0.30)                      # upper pin of the bucket
RAM_FOOT = (0.30, 0.98, 0.26)            # of the boom's rams, from the ring
GAUGE, WHEEL, LONG = 1.0, 0.36, 1.42     # tracks: half the distance between them, radius, half the wheelbase

up = R(rad(-90), 4, "Y")                 # a plate that lies: its outline is (y, -x), it is thick along Z


def circle(cy, cz, r, n=18): return [(cy + r * math.cos(i * math.tau / n), cz + r * math.sin(i * math.tau / n)) for i in range(n)]
def across(x, y, z): return T((x, y, z)) @ R(rad(-90), 4, "Z")   # a turned part whose axis runs along X
def upright(x, y, z): return T((x, y, z)) @ R(rad(90), 4, "X")   # and along Z


def pin(m, part, y, z, half, r=0.05, mat=ROD):
    m.turned(part, mat, [(0, -half), (r * 1.7, -half), (r * 1.7, -half + 0.03), (r, -half + 0.03), (r, half - 0.03), (r * 1.7, half - 0.03), (r * 1.7, half), (0, half)], across(0, y, z), 14)


# ---------------------------------------------------------------- undercarriage

def loop(sag=0.05, n=96):
    """Middle line of a track: (y, z, direction), evenly spaced."""
    mid, r = WHEEL + 0.045, WHEEL; pts = []
    for i in range(20): pts.append((-LONG + 2 * LONG * i / 20, mid - r))
    for i in range(12): a = rad(-90 + 15 * i); pts.append((LONG + r * math.cos(a), mid + r * math.sin(a)))
    for i in range(20): t = i / 20; pts.append((LONG - 2 * LONG * t, mid + r - sag * (math.sin(math.tau * t) ** 2)))
    for i in range(12): a = rad(90 + 15 * i); pts.append((-LONG + r * math.cos(a), mid + r * math.sin(a)))
    return even(pts, n, True)


def even(pts, n, closed):
    pts = [Vector((0, *p)) for p in pts]
    if closed: pts.append(pts[0])
    far = [0.0]
    for a, b in zip(pts, pts[1:]): far.append(far[-1] + (b - a).length)
    out = []
    for i in range(n):
        s = far[-1] * (i + 0.5) / n; k = max(j for j in range(len(far) - 1) if far[j] <= s)
        out.append((pts[k].lerp(pts[k + 1], (s - far[k]) / (far[k + 1] - far[k])), (pts[k + 1] - pts[k]).normalized()))
    return out


def track(m, part, x, line, wide=0.5, out=1):
    """Shoes with a grouser each, and the links of the chain inside. `out` turns the shoes to the other side of the line."""
    for i, (p, way) in enumerate(line):
        n = Vector((1, 0, 0)).cross(way) * -out  # away from the wheels
        turn = Matrix((Vector((1, 0, 0)), way, Vector((1, 0, 0)).cross(way))).transposed().to_4x4()
        at = Vector((x, p.y, p.z))
        m.block(part, STEEL, at + n * 0.028, (wide, 0.168, 0.022), 0, 1, turn)
        m.block(part, STEEL, at + n * 0.055, (wide, 0.022, 0.040), 0, 1, turn)
        for q in (-1, 1): m.block(part, STEEL, at - n * 0.012 + Vector((q * 0.085, 0, 0)), (0.03, 0.15 if i % 2 else 0.185, 0.07), 0, 1, turn)


def sprocket(teeth=13, r=WHEEL - 0.02):
    pts = []
    for i in range(teeth):
        a = i * math.tau / teeth
        for d, k in ((-0.30, 0.86), (-0.12, 1.0), (0.12, 1.0), (0.30, 0.86)): t = a + d * math.tau / teeth; pts.append((r * k * math.cos(t), r * k * math.sin(t)))
    return pts


def base(m):
    b = "base"; mid = WHEEL + 0.045
    m.turned(b, STEEL, [(0, 0.76), (0.62, 0.76), (0.62, 0.84), (0.56, 0.85), (0.56, SLEW), (0, SLEW)], R(rad(90), 4, "X"), 28)
    m.plate(b, PAINT, fillet([(-0.75, 0.50), (0.75, 0.50), (0.62, 0.78), (-0.62, 0.78)], 0.05), -0.62, 0.62, 0.02, 1)
    for q in (-1, 1):
        for y in (-0.55, 0.55): m.block(b, PAINT, (q * 0.68, y, 0.56), (0.5, 0.34, 0.24), 0.02, 1, R(rad(q * -8), 4, "Y"))
        x = q * GAUGE
        frame = fillet([(-1.18, 0.24), (1.02, 0.24), (1.16, 0.36), (1.16, 0.46), (0.9, 0.60), (-1.0, 0.60), (-1.18, 0.5)], 0.05)
        m.plate(b, PAINT, frame, x - 0.12, x + 0.12, 0.018, 1)
        m.block(b, DARK, (x + q * 0.122, 0.1, 0.43), (0.012, 1.3, 0.10), 0, 1)
        wheel = [(0, -0.09), (0.10, -0.09), (0.12, -0.05), (WHEEL - 0.07, -0.05), (WHEEL - 0.03, -0.04), (WHEEL - 0.03, 0.04), (WHEEL - 0.07, 0.05), (0.12, 0.05), (0.10, 0.09), (0, 0.09)]
        m.turned(b, STEEL, wheel, across(x, LONG, mid), 20)
        w = "sprocket_left" if q < 0 else "sprocket_right"   # turns with the track, its origin is in the axle
        m.plate(w, STEEL, sprocket(), x - 0.03, x + 0.03, 0, 1)
        m.turned(w, PAINT, [(0, -0.05), (0.2, -0.05), (0.2, 0.06), (0.15, 0.12), (0, 0.13)] if q < 0 else [(0, 0.05), (0.2, 0.05), (0.2, -0.06), (0.15, -0.12), (0, -0.13)], T((x, 0, 0)) @ R(rad(90), 4, "Z"), 18)
        for i in range(8): a = i * math.tau / 8; m.bolt(w, (x + q * 0.062, 0.172 * math.cos(a), 0.172 * math.sin(a)), (q, 0, 0), 0.014, STEEL)
        for i in range(6):
            y = -0.98 + i * 0.39
            m.turned(b, STEEL, [(0, -0.15), (0.05, -0.15), (0.105, -0.11), (0.105, 0.11), (0.05, 0.15), (0, 0.15)], across(x, y, 0.185), 12)
        for y in (-0.5, 0.5):
            m.turned(b, STEEL, [(0, -0.10), (0.06, -0.10), (0.06, 0.10), (0, 0.10)], across(x, y, 0.70), 10); m.block(b, PAINT, (x - q * 0.02, y, 0.63), (0.10, 0.12, 0.12), 0.01, 1)
    line = loop(); far = 51
    for q, name in ((-1, "track_left"), (1, "track_right")): track(m, name, q * GAUGE, loop(0.05, far))


def shoe(m):
    """One shoe of a running track, flat at the origin: +Y along the track, +Z away from the wheels."""
    track(m, "shoe", 0.0, [(Vector((0, 0, 0)), Vector((0, -1, 0)))])


def blade(m):
    """A dozer blade between the tracks and the ground in front, welded of the sheets of a crane."""
    b = "blade"
    face = fillet([(2.36, 0.045), (2.24, 0.16), (2.20, 0.34), (2.25, 0.54), (2.36, 0.68)], 0.14, 5, False)
    back = [(q.x - 0.028, q.y + (0.0 if i < len(face) - 1 else 0.006)) for i, q in enumerate(face)]
    m.plate(b, PAINT, [(q.x, q.y) for q in face] + back[::-1], -1.28, 1.28, 0.004, 1)
    m.block(b, ROD, (0, 2.352, 0.085), (2.54, 0.022, 0.13), 0.005, 1, R(rad(36), 4, "X"))
    for i in range(7): m.bolt(b, ((i - 3) * 0.38, 2.335, 0.115), (0, 0.8, 0.6), 0.016, STEEL)
    for x in (-1.27, 1.27): m.plate(b, PAINT, fillet([(2.02, 0.10), (2.33, 0.07), (2.25, 0.20), (2.215, 0.34), (2.26, 0.54), (2.34, 0.66), (2.10, 0.58)], 0.02), x - 0.012, x + 0.012, 0.004, 1)
    for x in (-0.62, -0.1, 0.42): m.plate(b, PAINT, fillet([(2.06, 0.14), (2.27, 0.10), (2.19, 0.34), (2.30, 0.62), (2.12, 0.52)], 0.03), x - 0.014, x + 0.014, 0.004, 1)
    m.block(b, PAINT, (0, 2.15, 0.34), (2.4, 0.09, 0.09), 0.01, 1)
    for q in (-1, 1):
        m.plate(b, PAINT, fillet([(0.62, 0.50), (0.62, 0.64), (0.98, 0.64), (2.16, 0.42), (2.16, 0.26), (1.02, 0.46)], 0.05), q * 0.60 - 0.055, q * 0.60 + 0.055, 0.012, 1)
        m.turned(b, STEEL, [(0, -0.09), (0.05, -0.09), (0.05, 0.09), (0, 0.09)], across(q * 0.60, 0.72, 0.57), 12)
        m.pipe(b, PAINT, [(q * 0.32, 0.72, 0.76), (q * 0.32, 1.46, 0.63)], 0.052, 12); m.pipe(b, ROD, [(q * 0.32, 1.40, 0.64), (q * 0.32, 2.14, 0.51)], 0.028, 10)
        m.block(b, PAINT, (q * 0.32, 2.13, 0.51), (0.13, 0.10, 0.11), 0.012, 1); m.block(b, PAINT, (q * 0.32, 0.70, 0.74), (0.13, 0.16, 0.13), 0.012, 1)
    # what it was once: yellow and black stripes of the jib, painted over in a hurry
    for i in range(6): m.block(b, DARK, (-1.05 + i * 0.42, 2.222, 0.42), (0.13, 0.008, 0.20), 0, 1, R(rad(-6), 4, "X") @ R(rad(30), 4, "Y"))


LASH = ((0.16, 1.02, 0.16), (0.16, 3.86, 0.44))   # from the front of the house to the end of the tied stick, from the ring


def lash(m):
    """A chain that holds the arm while its rams are empty."""
    a, b = Vector(LASH[0]), Vector(LASH[1]); way = (b - a).normalized(); n = round((b - a).length / 0.088)
    for i in range(n):
        t = i / (n - 1); p = a.lerp(b, t) - Vector((0, 0, 0.16 * 4 * t * (1 - t))); next = a.lerp(b, t + 0.01) - Vector((0, 0, 0.16 * 4 * (t + 0.01) * (1 - t - 0.01)))
        y = (next - p).normalized(); x = Vector((1, 0, 0)); z = x.cross(y)
        if i % 2: x, z = z, -x
        ring = [(0.026, -0.030), (0.026, 0.030), (0.0, 0.056), (-0.026, 0.030), (-0.026, -0.030), (0.0, -0.056), (0.026, -0.030)]
        m.pipe("lash", STEEL, [tuple(p + x * u + y * v) for u, v in ring], 0.011, 5)
    for p, half in ((a, 0.10), (b, 0.17)): m.turned("lash", STEEL, [(0, -half), (0.03, -half), (0.03, half), (0, half)], across(*p), 8)


def lying(m):
    """The track that came off lies stretched beside the machine, one end thrown over."""
    pts = [(-2.3 + 0.2 * i, 0.075 + 0.012 * math.sin(i * 1.3)) for i in range(21)]
    pts += [(1.7 + 0.27 * math.sin(rad(a)), 0.345 - 0.27 * math.cos(rad(a))) for a in range(20, 181, 20)]
    pts += [(1.62 - 0.2 * i, 0.61 - 0.075 * i * (1 if i < 7 else 0) - (0.38 if i >= 7 else 0) * 1.0) for i in range(1, 6)]
    track(m, "track_lying", 0.0, even(pts, 35, False))


# ---------------------------------------------------------------- house

CAB = (-1.20, -0.30)   # from x to x


def house(m):
    b = "house"
    m.block(b, STEEL, (0, -0.42, 0.10), (2.36, 3.10, 0.12), 0.02, 1)
    for q in (-1, 1):  # skirts, painted
        m.block(b, PAINT, (q * 1.19, -0.46, 0.13), (0.05, 3.06, 0.17), 0.012, 1)
    # counterweight: round at the back
    plan = [(-1.62, -1.23), (-1.95, -1.21), (-2.16, -1.02), (-2.28, -0.55), (-2.31, 0), (-2.28, 0.55), (-2.16, 1.02), (-1.95, 1.21), (-1.62, 1.23)]
    m.plate(b, PAINT, plan, 0.06, 1.04, 0.05, 2, at=up)
    m.plate(b, DARK, [(y * 1.004, x * 1.004) for y, x in plan], 0.18, 0.24, 0, 1, at=up)
    for q in (-1, 1):
        m.block(b, LENS, (q * 0.86, -2.215, 0.74), (0.20, 0.03, 0.08), 0.008, 1, R(rad(q * -14), 4, "Z"))
        m.turned(b, STEEL, [(0.055, -0.03), (0.085, -0.03), (0.085, 0.03), (0.055, 0.03), (0.055, -0.03)], T((q * 0.55, -1.95, 1.09)) @ R(rad(90), 4, "Z"), 12)
    # doors of the engine bay with their louvres, left and right
    for q in (-1, 1):
        door = fillet([(-1.60, 0.20), (-0.44, 0.20), (-0.44, 1.02), (-1.60, 1.02)], 0.04)
        m.plate(b, PAINT, door, q * 1.17 - 0.02, q * 1.17 + 0.02, 0.012, 1)
        for i in range(7): m.block(b, DARK, (q * 1.195, -1.30, 0.42 + i * 0.068), (0.012, 0.42, 0.036), 0, 1)
        m.block(b, PAINT, (q * 1.196, -0.98, 0.61), (0.014, 0.012, 0.74), 0, 1)
        m.block(b, DARK, (q * 1.2, -0.84, 0.62), (0.03, 0.03, 0.12), 0.006, 1)
        m.block(b, STEEL, (q * 1.10, -1.02, 0.60), (0.03, 1.2, 0.86), 0, 1)
    m.block(b, STEEL, (0, -0.42, 0.60), (2.30, 0.05, 0.86), 0, 1)
    # what is on the right of the boom: tank, steps, rail
    box = fillet([(-0.40, 0.17), (1.10, 0.17), (1.10, 0.62), (0.96, 0.78), (0.42, 0.80), (0.34, 1.02), (-0.40, 1.02)], 0.045)
    m.plate(b, PAINT, box, 0.50, 1.19, 0.022, 2)
    m.block(b, DARK, (1.192, 0.72, 0.42), (0.012, 0.50, 0.30), 0, 1); m.block(b, PAINT, (1.2, 0.72, 0.42), (0.012, 0.46, 0.26), 0, 1)
    m.turned(b, DARK, [(0, 0), (0.07, 0), (0.07, 0.04), (0.05, 0.055), (0, 0.055)], upright(0.86, -0.05, 1.02), 14)
    for i in range(6): m.block(b, DARK, (0.85, 0.52 + i * 0.075, 0.803), (0.5, 0.03, 0.012), 0, 1)
    m.pipe(b, DARK, [(1.12, 1.02, 0.76), (1.12, 1.04, 1.36), (1.12, 0.36, 1.62), (1.12, 0.30, 1.03)], 0.018, 8, 0.12, 4)
    for z in (0.02, 0.30): m.block(b, DARK, (1.0, 1.13, z + 0.12), (0.30, 0.10, 0.03), 0.006, 1)
    # brackets of the boom and of its rams
    for q in (-1, 1):
        plate = fillet([(0.20, 0.14), (0.88, 0.14), (0.80, 0.50), (0.70, 0.74), (0.54, 0.74), (0.34, 0.45)], 0.05)
        m.plate(b, PAINT, plate, FOOT.x + q * 0.25 - 0.025, FOOT.x + q * 0.25 + 0.025, 0.01, 1)
        m.plate(b, PAINT, fillet([(0.78, 0.14), (1.12, 0.14), (1.06, 0.34), (0.92, 0.34)], 0.05), FOOT.x + q * RAM_FOOT[0] - 0.05, FOOT.x + q * RAM_FOOT[0] + 0.05, 0.01, 1)
    pin(m, b, FOOT.y, FOOT.z, 0.32, 0.055); shift(m, b, FOOT.x)
    cab(m)


def shift(m, part, x):
    """The last piece belongs beside the middle."""
    ob = m.parts[part][-1]; ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Translation((x, 0, 0))


def cab(m):
    b = "house"; x0, x1 = CAB; low, belt, top = 0.18, 0.92, 2.02
    side = fillet([(-0.40, low), (1.24, low), (1.30, 0.80), (1.02, top - 0.06), (0.94, top), (-0.34, top), (-0.40, top - 0.06)], [0.03, 0.10, 0.10, 0.10, 0.06, 0.06, 0.06])
    door = fillet([(0.10, belt), (1.17, belt - 0.02), (0.93, top - 0.14), (0.10, top - 0.14)], 0.05)
    rear = fillet([(-0.30, belt), (0.00, belt), (0.00, top - 0.14), (-0.30, top - 0.14)], 0.05)
    lower = fillet([(0.36, low + 0.12), (1.14, low + 0.14), (1.17, belt - 0.12), (0.36, belt - 0.12)], 0.05)
    m.plate(b, PAINT, side, x0, x0 + 0.05, 0.012, 2, [door, rear, lower])
    m.plate(b, PAINT, side, x1 - 0.05, x1, 0.012, 2, [fillet([(-0.24, belt), (1.17, belt - 0.02), (0.93, top - 0.14), (-0.24, top - 0.14)], 0.05)])
    for x in (x0 + 0.022, x1 - 0.022): m.plate(b, GLASS, [(-0.31, low + 0.1), (1.19, low + 0.1), (1.22, 0.8), (0.95, top - 0.11), (-0.31, top - 0.11)], x - 0.003, x + 0.003, 0, 1)
    wide, mid = x1 - x0 - 0.08, (x0 + x1) / 2
    # front: windscreen between two frames, a low pane under it
    slope = math.atan2(1.30 - 1.02, top - 0.06 - 0.80)
    m.block(b, PAINT, (mid, 1.265, 0.80), (wide, 0.06, 0.07), 0.01, 1); m.block(b, PAINT, (mid, 1.22, low + 0.05), (wide, 0.06, 0.12), 0.01, 1)
    m.block(b, GLASS, (mid, 1.142, 1.385), (wide, 0.008, 1.17), 0, 1, R(slope, 4, "X")); m.block(b, GLASS, (mid, 1.25, 0.54), (wide, 0.008, 0.50), 0, 1, R(rad(-7), 4, "X"))
    m.block(b, PAINT, (mid, -0.375, 0.56), (wide, 0.05, 0.74), 0.01, 1); m.block(b, GLASS, (mid, -0.372, 1.41), (wide, 0.008, 1.0), 0, 1)
    m.pipe(b, DARK, [(mid + 0.18, 1.29, 0.86), (mid + 0.16, 1.26, 1.0), (mid - 0.12, 1.12, 1.52)], 0.010, 6)
    # roof with a brim, hatch, work lamps, beacon
    m.plate(b, PAINT, fillet([(-0.43, -x1 - 0.03 + 0.0), (1.10, -x1 - 0.03), (1.10, -x0 + 0.03), (-0.43, -x0 + 0.03)], 0.10), top - 0.01, top + 0.065, 0.028, 2, at=up)
    m.block(b, DARK, (mid, 0.22, top + 0.075), (0.50, 0.50, 0.03), 0.012, 1)
    for x in (x0 + 0.14, x1 - 0.14):
        m.block(b, DARK, (x, 1.10, top + 0.10), (0.17, 0.10, 0.12), 0.02, 2); m.block(b, LENS, (x, 1.153, top + 0.10), (0.13, 0.012, 0.085), 0.004, 1)
    m.turned(b, DARK, [(0, 0), (0.07, 0), (0.07, 0.03), (0, 0.03)], upright(x0 + 0.16, -0.24, top + 0.06), 14)
    m.turned(b, "saw_orange", [(0.055, 0), (0.055, 0.09), (0.035, 0.115), (0, 0.12)], upright(x0 + 0.16, -0.24, top + 0.09), 14)
    # door: seam, handle, rail; mirror; step
    for y in (0.045, 1.215): m.block(b, DARK, (x0 - 0.002, y if y < 1 else 1.2, 0.56), (0.008, 0.010, 0.72), 0, 1)
    m.block(b, DARK, (x0 - 0.02, 0.17, 0.80), (0.03, 0.14, 0.035), 0.008, 1)
    m.pipe(b, DARK, [(x0 - 0.005, -0.10, 0.62), (x0 - 0.06, -0.10, 0.66), (x0 - 0.06, -0.10, 1.28), (x0 - 0.005, -0.10, 1.32)], 0.014, 8, 0.04, 3)
    m.pipe(b, DARK, [(x0 + 0.02, 1.16, 1.12), (x0 - 0.16, 1.26, 1.20), (x0 - 0.16, 1.26, 1.36)], 0.012, 6, 0.05, 3); m.block(b, DARK, (x0 - 0.16, 1.27, 1.48), (0.17, 0.035, 0.28), 0.014, 2)
    m.block(b, DARK, (x0 - 0.06, 0.55, 0.0), (0.20, 0.42, 0.03), 0.008, 1); m.block(b, DARK, (x0 - 0.02, 0.36, 0.09), (0.03, 0.03, 0.18), 0, 1); m.block(b, DARK, (x0 - 0.02, 0.74, 0.09), (0.03, 0.03, 0.18), 0, 1)
    # inside: seat, consoles with levers, screen, a string with a tassel nobody took down
    m.block(b, RUBBER, (mid, 0.20, 0.62), (0.48, 0.48, 0.14), 0.04, 2); m.block(b, RUBBER, (mid, -0.06, 0.98), (0.46, 0.12, 0.66), 0.05, 2, R(rad(-8), 4, "X")); m.block(b, RUBBER, (mid, -0.12, 1.40), (0.26, 0.10, 0.18), 0.04, 2)
    m.block(b, DARK, (mid, 0.18, 0.40), (0.36, 0.40, 0.34), 0.02, 1)
    for q in (-1, 1):
        m.block(b, DARK, (mid + q * 0.33, 0.34, 0.72), (0.12, 0.44, 0.10), 0.02, 1)
        m.pipe(b, DARK, [(mid + q * 0.33, 0.50, 0.77), (mid + q * 0.33, 0.53, 0.92)], 0.010, 6); m.turned(b, RUBBER, [(0, 0), (0.022, 0), (0.028, 0.05), (0.020, 0.08), (0, 0.085)], upright(mid + q * 0.33, 0.53, 0.90), 10)
        m.pipe(b, DARK, [(mid + q * 0.12, 0.86, 0.24), (mid + q * 0.12, 0.80, 0.70)], 0.012, 6); m.turned(b, RUBBER, [(0, 0), (0.026, 0), (0.026, 0.05), (0, 0.06)], upright(mid + q * 0.12, 0.80, 0.68), 10)
    m.block(b, DARK, (x1 - 0.14, 0.94, 0.94), (0.05, 0.16, 0.20), 0.01, 1)


def bay(m):
    """What one sees under the open bonnet of a machine without an engine: bearers, a radiator, hoses that lead nowhere."""
    b = "bay"
    m.block(b, "bitumen", (0, -1.03, 0.19), (2.2, 1.18, 0.03), 0, 1)
    for x in (-0.42, 0.42): m.block(b, STEEL, (x, -1.03, 0.34), (0.10, 1.16, 0.12), 0.01, 1)
    for y in (-1.4, -0.7): m.block(b, STEEL, (0, y, 0.30), (2.1, 0.10, 0.08), 0.01, 1)
    m.block(b, STEEL, (0.93, -1.03, 0.60), (0.10, 0.92, 0.66), 0.01, 1)
    for i in range(9): m.block(b, DARK, (0.875, -1.43 + i * 0.1, 0.60), (0.02, 0.03, 0.58), 0, 1)
    m.pipe(b, RUBBER, [(0.86, -0.70, 0.84), (0.60, -0.66, 0.90), (0.40, -0.72, 0.62), (0.34, -0.80, 0.44)], 0.045, 10, 0.12, 5)
    m.pipe(b, RUBBER, [(0.86, -1.30, 0.36), (0.55, -1.34, 0.46), (0.30, -1.22, 0.42)], 0.040, 10, 0.10, 4)
    m.pipe(b, RUBBER, [(-1.05, -0.60, 0.80), (-0.8, -0.72, 0.98), (-0.62, -0.92, 0.70), (-0.6, -1.0, 0.42)], 0.020, 8, 0.12, 5)
    m.pipe(b, "wire", [(-1.05, -0.9, 0.8), (-0.8, -1.1, 0.9), (-0.72, -1.2, 0.5)], 0.009, 6, 0.1, 4)
    m.block(b, "paint_blue", (-0.86, -1.42, 0.42), (0.26, 0.18, 0.22), 0.01, 1)


HINGE = (0.0, -1.60, 1.045)
def bonnet(m):
    """Its hinge is at the counterweight: open, it stands up behind the cabin. Drawn closed, from the hinge."""
    b = "bonnet"
    m.plate(b, PAINT, fillet([(0.0, 0.0), (1.20, 0.0), (1.20, 0.045), (1.05, 0.15), (0.16, 0.16), (0.0, 0.09)], [0.01, 0.01, 0.02, 0.08, 0.10, 0.03]), -1.19, 0.48, 0.03, 2)
    for i in range(6): m.block(b, DARK, (-0.62, 0.34 + i * 0.10, 0.158), (0.62, 0.045, 0.012), 0, 1)
    m.pipe(b, DARK, [(-1.02, 0.30, 0.14), (-1.02, 0.30, 0.20), (-1.02, 0.58, 0.20), (-1.02, 0.58, 0.14)], 0.012, 6, 0.03, 3)
    m.turned(b, STEEL, [(0.075, 0), (0.075, 0.03), (0.055, 0.03), (0.055, 0.34), (0.040, 0.34), (0.040, 0.02)], upright(0.18, 0.42, 0.14), 14)
    m.turned(b, STEEL, [(0, 0), (0.062, 0), (0.062, 0.012), (0, 0.014)], T((0.18, 0.385, 0.500)) @ R(rad(60), 4, "X"), 14)


# ---------------------------------------------------------------- arm

def hose(m, part, points, r=0.017): m.pipe(part, DARK, points, r, 8, 0.14, 5)


def boom(m):
    b = "boom"
    side = [(-0.13, -0.10), (0.18, -0.19), (0.95, 0.06), (1.62, 0.40), (2.10, 0.47), (3.98, -0.13), (4.15, -0.09), (4.18, 0.06), (4.02, 0.16), (2.36, 0.95), (1.66, 0.99), (0.98, 0.66), (0.10, 0.18), (-0.10, 0.12)]
    m.plate(b, PAINT, fillet(side, [0.10, 0.1, 0.5, 0.3, 0.3, 0.05, 0.08, 0.08, 0.08, 0.35, 0.35, 0.5, 0.1, 0.1], 5), -0.17, 0.17, 0.022, 2)
    for q in (-1, 1):  # doubled plates where the pins go through
        m.plate(b, PAINT, circle(0, 0, 0.15, 20), q * 0.17 - 0.03, q * 0.17 + 0.03, 0.008, 1)
        m.plate(b, PAINT, fillet([(1.42, 0.18), (2.02, 0.32), (1.98, 0.56), (1.55, 0.56)], 0.12), q * 0.17 - 0.025, q * 0.17 + 0.025, 0.008, 1)
        m.plate(b, PAINT, circle(BOOM, 0.02, 0.17, 20), q * 0.17 - 0.03, q * 0.17 + 0.03, 0.008, 1)
        m.plate(b, PAINT, fillet([(1.70, 0.90), (2.24, 0.92), (2.04, 1.22), (1.87, 1.22)], 0.07), q * 0.10 - 0.02, q * 0.10 + 0.02, 0.006, 1)
    pin(m, b, *KNEE_PIN, 0.36, 0.045); pin(m, b, *LUG, 0.15, 0.04); pin(m, b, BOOM, 0.02, 0.25, 0.05)
    for x in (-0.09, -0.03, 0.03): m.pipe(b, STEEL, [(x, 0.30, 0.31), (x, 1.02, 0.72), (x, 1.40, 0.92)], 0.014, 6, 0.3, 4)
    for x in (0.02, 0.07, 0.12): m.pipe(b, STEEL, [(x, 2.02, 1.02), (x, 2.42, 0.97), (x, 3.70, 0.36)], 0.014, 6, 0.3, 4)
    for y, z, t in ((0.70, 0.55, 29), (3.0, 0.70, -25)): m.block(b, DARK, (0, y, z), (0.26, 0.05, 0.035), 0.006, 1, R(rad(t), 4, "X"))
    m.block(b, DARK, (0.24, 1.30, 0.62), (0.10, 0.12, 0.12), 0.02, 1, R(rad(25), 4, "X")); m.block(b, LENS, (0.24, 1.362, 0.65), (0.085, 0.012, 0.085), 0.003, 1, R(rad(25), 4, "X"))


def lines(m):
    """Hoses that bridge the joints: whole on a mended machine, torn on the old one."""
    for x in (-0.09, -0.03, 0.03): hose(m, "hoses", [(x, 0.30, 0.31), (x, 0.02, 0.28), (x, -0.30, 0.02), (x, -0.36, -0.30)])
    for x in (0.02, 0.07, 0.12): hose(m, "hoses", [(x, 3.70, 0.36), (x, 4.0, 0.32), (x, 4.32, 0.40), (x, 4.42, 0.24)])
    hose(m, "hoses", [(-0.09, 1.40, 0.92), (-0.09, 1.55, 1.10), (-0.05, 1.92, 1.26)]); hose(m, "hoses", [(-0.03, 1.40, 0.92), (-0.02, 1.60, 1.13), (0.05, 2.10, 1.25)])
    for x, drop in ((0.02, 0.7), (0.07, 0.95), (0.12, 0.5)): hose(m, "torn", [(x, 3.70, 0.36), (x + 0.05, 3.90, 0.34), (x + 0.16, 4.0, 0.0), (x + 0.17, 3.95, -drop)])
    hose(m, "torn", [(-0.09, 1.40, 0.92), (-0.16, 1.5, 1.04), (-0.25, 1.52, 0.7), (-0.24, 1.48, 0.42)])


def stick(m):
    b = "stick"
    side = [(-0.60, 0.26), (-0.60, 0.42), (-0.46, 0.44), (-0.08, 0.32), (0.55, 0.24), (1.98, 0.12), (2.13, 0.08), (2.13, -0.08), (1.98, -0.10), (0.20, -0.24), (-0.10, -0.20), (-0.18, -0.06)]
    m.plate(b, PAINT, fillet(side, [0.08, 0.08, 0.08, 0.2, 0.3, 0.05, 0.06, 0.06, 0.05, 0.2, 0.1, 0.12], 4), -0.125, 0.125, 0.018, 2)
    for q in (-1, 1):
        m.plate(b, PAINT, circle(0, 0, 0.15, 20), q * 0.125 - 0.02, q * 0.125 + 0.02, 0.006, 1)
        m.plate(b, PAINT, fillet([(-0.10, 0.28), (0.34, 0.24), (0.16, 0.44), (0.04, 0.44)], 0.06), q * 0.08 - 0.016, q * 0.08 + 0.016, 0.005, 1)
    pin(m, b, *TAIL, 0.18, 0.04); pin(m, b, *STICK_LUG, 0.13, 0.036); pin(m, b, STICK, 0, 0.20, 0.042); pin(m, b, LINK, 0, 0.18, 0.034)
    for x in (-0.16, 0.16): m.pipe(b, STEEL, [(x, 0.18, 0.06), (x, 0.9, 0.10), (x, 1.5, 0.04)], 0.012, 6, 0.1, 3)


def bucket(m):
    """Its mouth looks down here; hanging from the stick that is towards the machine."""
    b = "bucket"; half = 0.45
    back = fillet([(-0.10, 0.10), (0.10, 0.40), (0.52, 0.44), (0.90, 0.20), (1.02, -0.18), (0.86, -0.62)], [0, 0.12, 0.30, 0.34, 0.34, 0], 5, False)
    inner = [(y - 0.030 * (1 if i > 6 else 0.6), z - 0.030) for i, (_, y, z) in enumerate((0, *p[1:]) if len(p) == 3 else (0, *p) for p in [(0, q.x, q.y) for q in back])]
    skin = [(q.x, q.y) for q in back]
    m.plate(b, STEEL, skin + inner[::-1], -half, half, 0, 1)
    cheek = skin + [(0.70, -0.62), (0.10, -0.20), (-0.10, -0.02)]
    for q in (-1, 1):
        m.plate(b, STEEL, cheek, q * half - 0.012, q * half + 0.012, 0.003, 1)
        m.plate(b, STEEL, fillet([(0.62, -0.60), (0.88, -0.64), (0.98, -0.34), (0.90, -0.30)], 0.02), q * (half + 0.018) - 0.012, q * (half + 0.018) + 0.012, 0.003, 1)
        m.plate(b, STEEL, fillet([(-0.13, -0.10), (0.12, -0.10), (0.46, 0.44), (0.10, 0.44), (EAR[0] - 0.09, EAR[1] + 0.05), (-0.13, 0.12)], 0.06), q * 0.165 - 0.022, q * 0.165 + 0.022, 0.006, 1)
    m.block(b, STEEL, (0, 0.83, -0.62), (2 * half + 0.05, 0.16, 0.04), 0.006, 1, R(rad(-72), 4, "X"))
    for z, y in ((0.27, 0.86), (-0.12, 1.03)): m.block(b, STEEL, (0, y, z), (2 * half, 0.10, 0.02), 0, 1, R(rad(-55 if z > 0 else -88), 4, "X"))
    pin(m, b, 0, 0, 0.22, 0.044); pin(m, b, *EAR, 0.21, 0.036)
    for i in range(5):
        x = (i - 2) * 0.205
        o = m.plate("teeth", ROD, [(0.0, -0.045), (0.12, -0.045), (0.26, -0.012), (0.26, 0.004), (0.12, 0.04), (0.0, 0.045)], -0.045, 0.045, 0.006, 1, at=T((x, 0.83, -0.66)) @ R(rad(-108), 4, "X"))


def link(m):
    """Two flat bars from the stick to the eye of the ram, and the yoke from there to the bucket. Both point forward."""
    for q in (-1, 1):
        m.plate("link", PAINT, fillet([(-0.06, -0.06), (0.36, -0.05), (0.36, 0.05), (-0.06, 0.06)], 0.04), q * 0.16 - 0.014, q * 0.16 + 0.014, 0.004, 1)
        m.plate("yoke", PAINT, fillet([(-0.06, -0.055), (0.40, -0.055), (0.40, 0.055), (-0.06, 0.055)], 0.04), q * 0.10 - 0.016, q * 0.10 + 0.016, 0.004, 1)
    pin(m, "link", 0.30, 0, 0.18, 0.032)


def ram(m, name, r, tube, rod):
    """Tube and rod lie along +Y from their own eyes; in the machine each looks at the eye of the other."""
    a, b = name + "_tube", name + "_rod"
    m.turned(a, PAINT, [(0, 0.05), (r * 0.8, 0.06), (r, 0.10), (r, tube - 0.10), (r * 1.14, tube - 0.10), (r * 1.14, tube - 0.01), (r * 0.62, tube), (r * 0.58, tube)], None, 16)
    m.turned(a, STEEL, [(0, -r * 0.6), (r * 1.1, -r * 0.6), (r * 1.1, r * 0.6), (0, r * 0.6)], across(0, 0, 0), 12)
    m.pipe(a, STEEL, [(0, 0.12, r + 0.012), (0, tube - 0.14, r + 0.012)], 0.010, 6)
    m.turned(b, ROD, [(0, 0.04), (r * 0.56, 0.05), (r * 0.56, rod), (0, rod)], None, 14)
    m.turned(b, STEEL, [(0, -r * 0.55), (r * 1.0, -r * 0.55), (r * 1.0, r * 0.55), (0, r * 0.55)], across(0, 0, 0), 12)


# ---------------------------------------------------------------- what holds the wreck

def crib(m, part, high, wide=0.9, layers=None):
    rng = random.Random(high * 100); n = layers or round(high / 0.15)
    for i in range(n):
        for q in (-1, 1):
            size = (0.2, wide, high / n - 0.004) if i % 2 else (wide, 0.2, high / n - 0.004)
            at = (q * wide * 0.32, rng.uniform(-0.03, 0.03), (i + 0.5) * high / n) if i % 2 else (rng.uniform(-0.04, 0.04), q * wide * 0.32, (i + 0.5) * high / n)
            m.block(part, "sleeper", at, size, 0.012, 1, R(rad(rng.uniform(-3, 3)), 4, "Z"))


# name: (parent, where its origin is in the parent, how it stands while the shadows are baked: degrees about X)
TREE = {
    "shoe": (None, (6, 0, 0), 0), "sprocket_left": ("base", (0, -LONG, WHEEL + 0.045), 0), "sprocket_right": ("base", (0, -LONG, WHEEL + 0.045), 0),
    "blade": ("base", (0, 0, 0), 0), "lash": ("house", (0, 0, 0), 0),
    "base": (None, (0, 0, 0), 0), "track_left": ("base", (0, 0, 0), 0), "track_right": ("base", (0, 0, 0), 0), "track_lying": (None, (-3.2, 0, 0), 0),
    "house": (None, (0, 0, SLEW), 0), "bay": ("house", (0, 0, 0), 0), "bonnet": ("house", HINGE, 60),
    "boom": ("house", FOOT, 34), "hoses": ("boom", (0, 0, 0), 0), "torn": ("boom", (0, 0, 0), 0),
    "stick": ("boom", (0, BOOM, 0.02), -108), "bucket": ("stick", (0, STICK, 0), -30), "teeth": ("bucket", (0, 0, 0), 0),
    "link": ("stick", (0, LINK, 0), 70), "yoke": ("link", (0, 0.30, 0), -70),
    "boom_left_tube": ("house", (FOOT.x - RAM_FOOT[0], RAM_FOOT[1], RAM_FOOT[2]), 70), "boom_right_tube": ("house", (FOOT.x + RAM_FOOT[0], RAM_FOOT[1], RAM_FOOT[2]), 70),
    "boom_left_rod": ("boom", (-RAM_FOOT[0], *KNEE_PIN), 215), "boom_right_rod": ("boom", (RAM_FOOT[0], *KNEE_PIN), 215),
    "stick_tube": ("boom", (0, *LUG), -20), "stick_rod": ("stick", (0, *TAIL), 90), "bucket_tube": ("stick", (0, *STICK_LUG), 0), "bucket_rod": ("link", (0, 0.30, 0), 110),
    "crib_arm": (None, (0, 5.4, 0), 0), "crib_left": (None, (-1.0, 0, 0), 0),
}


def digger():
    m = Machine()
    base(m); shoe(m); blade(m); lash(m); lying(m); house(m); bay(m); bonnet(m); boom(m); lines(m); stick(m); bucket(m); link(m)
    for side in ("left", "right"): ram(m, "boom_" + side, 0.068, 1.16, 1.02)
    ram(m, "stick", 0.066, 1.55, 1.42); ram(m, "bucket", 0.056, 0.98, 0.88)
    crib(m, "crib_arm", 0.62, 0.95, 4); crib(m, "crib_left", 0.245, 0.62, 2)
    return m.finish()


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    objs = {ob.name: ob for ob in digger()}
    for name, (parent, at, turn) in TREE.items():
        ob = objs[name]
        if parent: ob.parent = objs[parent]
        ob.location = at; ob.rotation_euler = (rad(turn), 0, 0)
    bpy.context.view_layer.update()
    bake_ao(list(objs.values()), 32, 0.7)
    for ob in objs.values(): ob.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    os.makedirs(sys.argv[1], exist_ok=True)
    export(f"{sys.argv[1]}/digger.glb", list(objs.values()))
    count = {n: len(o.data.polygons) for n, o in objs.items()}
    print(sum(count.values()), count)
