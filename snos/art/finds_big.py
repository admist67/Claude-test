"""The three finds that only a crane can lift, see finds.py: a motorbike with a sidecar, a trolley with bricks, a boat."""
import math, random
import bpy
from mathutils import Matrix, Vector
from smooth import fillet
from base_things import R, T, rad, ring, up
from finds import BLACK, CREAM, GLASS, IRON, NICKEL, RED, RUBBER, STEEL, WOOD, letters, loft

SEAT = "find_leather"


# ---------------------------------------------------------------- motorbike

def wheel(m, part, at, r, spokes=16):
    """Stands along X and turns round Y. The tyre has blocks, the spokes cross."""
    x, y, z = at; n = 20
    rows = [(r - 0.078, -0.030), (r - 0.040, -0.048), (r - 0.010, -0.040), (r, -0.020), (r, 0.020), (r - 0.010, 0.040), (r - 0.040, 0.048), (r - 0.078, 0.030)]
    m.turned(part, RUBBER, rows, T(at), n)
    for i in range(14):
        a = i * math.tau / 14; q = 1 if i % 2 else -1
        m.block(part, RUBBER, (x + (r + 0.002) * math.cos(a), y + q * 0.017, z + (r + 0.002) * math.sin(a)), (0.012, 0.034, 0.056), 0, 1, R(-a, 4, "Y"))
    m.turned(part, NICKEL, [(r - 0.094, -0.022), (r - 0.074, -0.032), (r - 0.082, 0.0), (r - 0.074, 0.032), (r - 0.094, 0.022), (r - 0.094, -0.022)], T(at), 18)
    m.turned(part, NICKEL, [(0, -0.062), (0.018, -0.060), (0.020, -0.050), (0.064, -0.046), (0.036, -0.030), (0.036, 0.030), (0.064, 0.046), (0.020, 0.050), (0.018, 0.060), (0, 0.062)], T(at), 9)
    for i in range(spokes):
        a = i * math.tau / spokes; q = 1 if i % 2 else -1; b = a + q * 0.42 * (1 if i % 4 < 2 else -1)
        m.pipe(part, NICKEL, [(x + 0.058 * math.cos(b), y + q * 0.040, z + 0.058 * math.sin(b)), (x + (r - 0.090) * math.cos(a), y + q * 0.006, z + (r - 0.090) * math.sin(a))], 0.0030, 3, caps=False)


def guard(m, part, at, r, a0, a1, wide, mat=RED, n=7):
    """A mudguard from angle a0 to a1, seen from the side; its cross-section is an arch."""
    rows = []
    for i in range(n + 1):
        a = rad(a0 + (a1 - a0) * i / n); c, s = math.cos(a), math.sin(a); ringed = []
        for k, (w, d) in enumerate(((-1, -0.040), (-0.86, 0.004), (-0.40, 0.024), (0.40, 0.024), (0.86, 0.004), (1, -0.040), (0.78, 0.0), (0, 0.016), (-0.78, 0.0))):
            ringed.append(Vector((at[0] + (r + d) * c, at[1] + w * wide / 2, at[2] + (r + d) * s)))
        rows.append(ringed)
    loft(m, part, mat, rows)


def body_line(x, wide, low, high, power=2.6, n=20, y=0.0):
    """One rib of the sidecar: a rounded box."""
    pts = []
    for i in range(n):
        a = i * math.tau / n; c, s = math.cos(a), math.sin(a)
        pts.append(Vector((x, y + wide / 2 * abs(c) ** (2 / power) * (1 if c > 0 else -1), (low + high) / 2 + (high - low) / 2 * abs(s) ** (2 / power) * (1 if s > 0 else -1))))
    return pts


def motorbike(m):
    """Cherry red with a cream line, seen from its left side: it drives to -X, the sidecar is on the far side, +Y."""
    r, zr = 0.335, 0.337; xf, xb = -0.72, 0.62; y = -0.28   # wheels; the bike itself stands at y
    f, b, e, t, s = "motorbike.1", "motorbike.2", "motorbike.3", "motorbike.4", "motorbike.5"
    wheel(m, f, (xf, y, zr), r); wheel(m, b, (xb, y, zr), r)
    guard(m, f, (xf, y, zr), r + 0.042, 22, 176, 0.135); guard(m, b, (xb, y, zr), r + 0.040, -8, 168, 0.150)
    # the fork, its lamp, the handlebar
    head = Vector((-0.445, y, 0.860)); axle = Vector((xf, y, zr))
    for q in (-1, 1):
        a = axle + Vector((0, q * 0.082, 0)); h = head + Vector((0, q * 0.082, 0)); mid = a.lerp(h, 0.46)
        m.pipe(f, NICKEL, [a, mid], 0.017, 7); m.pipe(f, RED, [mid - (h - a) * 0.02, h + (h - a) * 0.03], 0.027, 8); m.pipe(f, IRON, [a + Vector((0, q * 0.004, -0.02)), a + Vector((0, q * 0.004, 0.03))], 0.024, 7)
        m.pipe(f, RED, [a + Vector((0.01, 0, 0.02)), Vector((xf + 0.12, y + q * 0.066, zr + r + 0.020))], 0.007, 5)
        # bar and grips
        m.pipe(f, NICKEL, [head + Vector((0.02, q * 0.020, 0.085)), head + Vector((-0.01, q * 0.150, 0.150)), head + Vector((0.050, q * 0.300, 0.150)), head + Vector((0.150, q * 0.390, 0.120))], 0.0125, 7, 0.06, 3)
        m.pipe(f, RUBBER, [head + Vector((0.080, q * 0.327, 0.141)), head + Vector((0.165, q * 0.404, 0.115))], 0.0185, 8)
        m.pipe(f, NICKEL, [head + Vector((0.040, q * 0.300, 0.146)), head + Vector((0.010, q * 0.345, 0.138)), head + Vector((0.085, q * 0.420, 0.110))], 0.0050, 5)
        m.block(f, IRON, head + Vector((0, q * 0.0, (0.050 if q > 0 else -0.090))), (0.080, 0.200, 0.026), 0.006, 1)
    lamp = T(head + Vector((-0.075, 0, 0.000))) @ R(rad(90), 4, "Z")
    m.turned(f, RED, [(0, -0.110), (0.040, -0.100), (0.075, -0.062), (0.092, -0.010), (0.094, 0.030), (0, 0.030)], lamp, 12); m.turned(f, NICKEL, [(0.086, 0.028), (0.098, 0.028), (0.099, 0.042), (0.086, 0.046)], lamp, 14); m.turned(f, GLASS, [(0.088, 0.040), (0.060, 0.052), (0.0, 0.058)], lamp, 14)
    # the frame: two loops under the engine and up to the saddle
    for q in (-1, 1):
        yy = y + q * 0.090
        m.pipe(e, IRON, [(-0.40, y + q * 0.02, 0.840), (-0.330, yy, 0.560), (-0.250, yy, 0.235), (0.220, yy, 0.225), (0.360, yy, 0.330), (xb, yy, zr)], 0.0165, 6, 0.09, 2)
        m.pipe(e, IRON, [(-0.38, y + q * 0.02, 0.800), (0.0, yy * 1.0, 0.660), (0.330, yy, 0.600), (xb, yy, zr)], 0.0150, 5, 0.09, 2)
        m.pipe(e, NICKEL, [(xb - 0.02, yy, zr + 0.03), (xb - 0.055, yy, 0.560)], 0.026, 7); m.pipe(e, NICKEL, [(xb - 0.020, yy, zr + 0.04), (xb - 0.055, yy, 0.550)], 0.016, 6)
    m.pipe(e, IRON, [(-0.42, y, 0.900), (-0.47, y, 0.730)], 0.036, 9)
    # a flat twin: round case, two finned cylinders that stick out
    m.pipe(e, STEEL, [(-0.235, y, 0.375), (0.030, y, 0.375)], 0.122, 15); m.turned(e, STEEL, [(0, 0), (0.108, 0), (0.104, 0.012), (0.060, 0.022), (0, 0.024)], T((-0.235, y, 0.375)) @ R(rad(90), 4, "Z"), 17)
    m.block(e, STEEL, (0.150, y, 0.370), (0.26, 0.170, 0.190), 0.030, 2); m.block(e, STEEL, (-0.100, y, 0.265), (0.30, 0.150, 0.080), 0.02, 2); m.pipe(e, STEEL, [(-0.150, y, 0.470), (0.02, y, 0.470)], 0.050, 9)
    for q in (-1, 1):
        cyl = T((-0.110, y + q * 0.110, 0.385)) @ R(rad(0 if q > 0 else 180), 4, "Z")
        fins = [(0, 0.0), (0.048, 0.0)]
        for i in range(4): v = 0.012 + i * 0.028; fins += [(0.048, v), (0.082, v + 0.005), (0.048, v + 0.012)]
        m.turned(e, STEEL, fins + [(0.050, 0.124), (0.078, 0.126), (0.080, 0.150), (0.060, 0.172), (0, 0.176)], cyl, 10)
        m.pipe(e, NICKEL, [(-0.170, y + q * 0.215, 0.350), (-0.255, y + q * 0.215, 0.335), (-0.245, y + q * 0.185, 0.215), (0.020, y + q * 0.170, 0.190), (0.300, y + q * 0.165, 0.200)], 0.0195, 7, 0.075, 2)
        m.pipe(e, NICKEL, [(0.280, y + q * 0.165, 0.199), (0.340, y + q * 0.165, 0.205), (0.780, y + q * 0.165, 0.240), (0.840, y + q * 0.165, 0.246)], [0.020, 0.040, 0.044, 0.020], 9)
        m.pipe(e, STEEL, [(0.040, y + q * 0.160, 0.440), (-0.060, y + q * 0.185, 0.425)], 0.024, 7)
        m.pipe(e, RUBBER, [(0.085, y + q * 0.105, 0.285), (0.085, y + q * 0.245, 0.285)], 0.014, 6)
    m.pipe(e, NICKEL, [(0.200, y - 0.095, 0.400), (0.235, y - 0.150, 0.400), (0.320, y - 0.165, 0.555)], 0.008, 6); m.pipe(e, RUBBER, [(0.320, y - 0.150, 0.555), (0.320, y - 0.215, 0.555)], 0.013, 7)
    # the tank like a drop, cream line and rubber at the knees
    tank = [(-0.425, 0.040, 0.800, 0.875), (-0.400, 0.120, 0.765, 0.915), (-0.330, 0.200, 0.715, 0.945), (-0.230, 0.232, 0.690, 0.952), (-0.110, 0.222, 0.682, 0.930), (0.010, 0.186, 0.680, 0.885), (0.100, 0.130, 0.685, 0.835), (0.150, 0.060, 0.700, 0.790)]
    loft(m, t, RED, [body_line(x, w, lo, hi, 2.4, 15, y) for x, w, lo, hi in tank])
    for q in (-1, 1):
        side = lambda x, w, z, k: (x, y + q * (w / 2 + k), z)
        m.pipe(t, CREAM, [side(-0.395, 0.114, 0.850, 0.0), side(-0.330, 0.190, 0.862, 0.0), side(-0.230, 0.219, 0.866, 0.0), side(-0.110, 0.212, 0.850, 0.0), side(0.010, 0.178, 0.816, 0.0), side(0.092, 0.126, 0.786, 0.0)], 0.0055, 5)
        m.block(t, RUBBER, side(-0.060, 0.206, 0.772, 0.002), (0.150, 0.016, 0.085), 0.007, 2, R(rad(q * 6), 4, "Z"))
    m.turned(t, NICKEL, [(0, 0), (0.034, 0), (0.034, 0.012), (0.026, 0.018), (0, 0.020)], up(-0.215, y, 0.950), 12)
    # two saddles on springs
    for x, z in ((0.245, 0.800), (0.640, 0.850)):
        rows = [(x - 0.150, 0.070, z - 0.026, z + 0.020), (x - 0.120, 0.130, z - 0.034, z + 0.034), (x - 0.030, 0.220, z - 0.036, z + 0.028), (x + 0.060, 0.262, z - 0.036, z + 0.030), (x + 0.120, 0.240, z - 0.034, z + 0.046), (x + 0.150, 0.160, z - 0.020, z + 0.040)]
        loft(m, s, SEAT, [body_line(px, w, lo, hi, 2.8, 11, y) for px, w, lo, hi in rows])
        for q in (-1, 1):
            coil = [(x + 0.085 + 0.022 * math.cos(a), y + q * 0.075 + 0.022 * math.sin(a), z - 0.130 + 0.100 * a / (math.tau * 2.2)) for a in [i * math.tau / 5 for i in range(12)]]; m.pipe(s, NICKEL, coil, 0.0060, 3)
        m.pipe(s, IRON, [(x - 0.130, y, z - 0.030), (x - 0.120, y, z - 0.120), (x + 0.100, y, z - 0.135)], 0.012, 6)
    m.pipe(s, NICKEL, [(0.420, y - 0.10, 0.905), (0.420, y - 0.10, 0.960), (0.420, y + 0.10, 0.960), (0.420, y + 0.10, 0.905)], 0.009, 6, 0.03, 3); m.block(s, IRON, (0.420, y, 0.780), (0.030, 0.200, 0.250), 0.004, 1)
    m.turned(b, RED, [(0, 0), (0.030, 0), (0.032, 0.030), (0, 0.032)], T((xb + 0.345, y, 0.560)) @ R(rad(-90), 4, "Z"), 11); m.block(b, CREAM, (xb + 0.372, y, 0.455), (0.006, 0.200, 0.120), 0.003, 1, R(rad(-14), 4, "Y"))
    # the sidecar: a slipper with a windscreen, a spare wheel on its back
    c, w3 = "motorbike.6", "motorbike.7"; cy = 0.40
    hull = [(-0.800, 0.060, 0.440, 0.500), (-0.770, 0.190, 0.390, 0.560), (-0.660, 0.330, 0.330, 0.630), (-0.470, 0.440, 0.290, 0.690), (-0.250, 0.510, 0.270, 0.725), (0.000, 0.540, 0.262, 0.735), (0.300, 0.540, 0.265, 0.750), (0.520, 0.500, 0.290, 0.760), (0.660, 0.430, 0.330, 0.740), (0.730, 0.330, 0.390, 0.680)]
    loft(m, c, RED, [body_line(x, w, lo, hi, 3.2, 18, cy) for x, w, lo, hi in hull])
    for q in (-1, 1): m.pipe(c, CREAM, [(x, cy + q * (w / 2 + 0.0005), (lo + hi) / 2 + 0.040) for x, w, lo, hi in hull[1:-1]], 0.0070, 5)
    m.plate(c, BLACK, fillet([(-0.180, cy - 0.200), (0.330, cy - 0.205), (0.330, cy + 0.205), (-0.180, cy + 0.200)], 0.14, 5), 0.700, 0.756, 0.0, 1, (), Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1))))
    rim = [(-0.180, cy - 0.200, 0.752), (0.330, cy - 0.205, 0.758), (0.330, cy + 0.205, 0.758), (-0.180, cy + 0.200, 0.752)]; loop = fillet(rim, 0.14, 4); m.pipe(c, SEAT, loop + loop[:1], 0.018, 5, caps=False)
    m.block(c, SEAT, (0.260, cy, 0.800), (0.075, 0.370, 0.190), 0.028, 2, R(rad(12), 4, "Y"))
    m.plate(c, "glass", [(cy - 0.200, 0.0), (cy + 0.200, 0.0), (cy + 0.165, 0.210), (cy - 0.165, 0.210)], -0.003, 0.003, 0, 1, (), T((-0.215, 0, 0.745)) @ R(rad(26), 4, "Y"))
    top = [T((-0.215, 0, 0.745)) @ R(rad(26), 4, "Y") @ Vector(p) for p in ((0, cy - 0.200, 0), (0, cy - 0.165, 0.212), (0, cy + 0.165, 0.212), (0, cy + 0.200, 0))]; m.pipe(c, NICKEL, top, 0.0075, 6, 0.03, 3)
    m.pipe(c, NICKEL, [(-0.560, cy - 0.10, 0.650), (-0.560, cy - 0.10, 0.700), (-0.560, cy + 0.10, 0.700), (-0.560, cy + 0.10, 0.650)], 0.008, 6, 0.03, 3)
    m.turned(c, NICKEL, [(0, 0), (0.040, 0), (0.044, 0.020), (0.036, 0.060), (0, 0.075)], T((-0.60, cy + 0.215, 0.585)) @ R(rad(-90), 4, "Z"), 9); m.turned(c, GLASS, [(0, 0.0), (0.038, 0.0), (0, -0.010)], T((-0.600, cy + 0.215, 0.585)) @ R(rad(-90), 4, "Z"), 9)
    wheel(m, w3, (0.300, cy + 0.400, zr), r, 11); guard(m, w3, (0.300, cy + 0.400, zr), r + 0.040, 12, 168, 0.145)
    m.pipe(w3, IRON, [(0.300, cy - 0.10, 0.300), (0.300, cy + 0.340, zr)], 0.022, 6); m.pipe(w3, IRON, [(0.300, cy + 0.300, zr), (0.300, cy + 0.300, zr + r + 0.050), (0.300, cy + 0.360, zr + r + 0.055)], 0.010, 6)
    for x in (-0.300, 0.300): m.pipe(e, IRON, [(x + (0.05 if x < 0 else 0.0), y + 0.085, 0.250), (x, cy - 0.150, 0.262)], 0.020, 6); m.pipe(c, IRON, [(x, cy - 0.220, 0.262), (x, cy + 0.220, 0.262)], 0.022, 6)
    m.pipe(e, IRON, [(0.050, y + 0.080, 0.640), (0.040, cy - 0.250, 0.400)], 0.014, 7)


# ---------------------------------------------------------------- brick trolley

GAUGE = 0.437  # the rails of the kiln shop are 0.9 m apart


def trolley(m):
    """A kiln car: four flanged wheels, a steel frame, on it the last bricks set the way they were burnt."""
    fr, y0 = "trolley.1", -0.28
    for q in (-1, 1): m.plate(fr, "find_rust", [(-0.045, 0.250), (0.045, 0.250), (0.045, 0.262), (0.008, 0.268), (0.008, 0.342), (0.045, 0.348), (0.045, 0.360), (-0.045, 0.360), (-0.045, 0.348), (-0.008, 0.342), (-0.008, 0.268), (-0.045, 0.262)], -0.74, 0.74, 0.003, 1, (), T((0, q * 0.31, 0)))
    for x in (-0.70, -0.24, 0.24, 0.70): m.block(fr, "find_rust", (x, 0, 0.312), (0.075, 0.80, 0.080), 0.006, 1)
    for i in range(5): m.block(fr, "find_plank", (0, -0.376 + i * 0.188, 0.384), (1.56, 0.180, 0.046), 0.006, 1)
    for q in (-1, 1):
        m.block(fr, "find_rust", (q * 0.785, 0, 0.330), (0.022, 0.92, 0.150), 0.005, 1); m.turned(fr, "find_rust", [(0, 0), (0.030, 0), (0.030, 0.050), (0.085, 0.054), (0.090, 0.066), (0.080, 0.078), (0, 0.082)], T((q * 0.795, 0, 0.330)) @ R(rad(-90 * q), 4, "Z"), 18)
        for y in (-0.36, 0.36): m.bolt(fr, (q * 0.796, y, 0.330), (q, 0, 0), 0.013, "find_rust")
        for k in (-1, 1): m.block(fr, "find_rust", (k * 0.46, q * 0.31, 0.205), (0.150, 0.060, 0.096), 0.012, 2)
    for i, (x, q) in enumerate(((-0.46, -1), (0.46, -1), (-0.46, 1), (0.46, 1))):
        p = f"trolley.{2 + i}"
        prof = [(0.030, 0.052), (0.044, 0.048), (0.046, 0.022), (0.106, 0.014), (0.112, 0.044), (0.139, 0.040), (0.141, -0.018), (0.160, -0.022), (0.160, -0.036), (0.106, -0.038), (0.100, -0.010), (0.046, -0.006), (0.044, -0.036), (0, -0.036)]
        m.turned(p, "find_rust", [(0, 0.052)] + prof, T((x, q * GAUGE, 0.160)) @ (R(rad(180), 4, "Z") if q < 0 else Matrix.Identity(4)), 26)
        for k in range(5): a = k * math.tau / 5; m.block(p, "find_rust", (x + 0.075 * math.cos(a), q * (GAUGE + 0.010), 0.160 + 0.075 * math.sin(a)), (0.075, 0.024, 0.022), 0.004, 1, R(-a, 4, "Y"))
        if q < 0: m.pipe(p, "find_rust", [(x, -0.44, 0.160), (x, 0.44, 0.160)], 0.022, 10)
    m.pipe(fr, "find_rust", [(0.80, -0.34, 0.40), (0.88, -0.34, 0.98), (0.88, 0.34, 0.98), (0.80, 0.34, 0.40)], 0.020, 9, 0.08, 4)   # what one pushes it with
    # kiln setting: on edge, a finger apart, every layer across the last one; a few are missing on top
    rng = random.Random(4); L, W, H = 0.250, 0.065, 0.120; z = 0.408; which = 0
    for layer in range(6):
        along = layer % 2 == 0
        a, b = ((5, 9) if along else (14, 3))
        for i in range(a):
            for j in range(b):
                x, y = ((i - (a - 1) / 2) * 0.272, (j - (b - 1) / 2) * 0.0935) if along else ((i - (a - 1) / 2) * 0.1000, (j - (b - 1) / 2) * 0.272)
                if layer == 5 and (i < 5 or (i + j) % 4 == 0) or layer == 4 and i == 0 and j < 5: continue
                part = f"trolley.{6 + (0 if x < -0.02 else 1) + (2 if layer > 2 else 0)}"
                size = (L, W, H) if along else (W, L, H)
                mat = ("find_brick", "find_brick", "find_brick_dark", "find_brick_pale")[rng.randrange(4)]
                m.block(part, mat, (x + rng.uniform(-0.004, 0.004), y + rng.uniform(-0.004, 0.004), z + H / 2), (size[0], size[1], size[2] - 0.001), 0.0, 1, R(rad(rng.uniform(-1.6, 1.6)), 4, "Z"), 1.0)
        z += H
    for at, turn in (((-0.60, -0.06, 0.408 + 5 * H + 0.034), 24), ((-0.38, 0.22, 0.408 + 5 * H + 0.034), -61)): m.block("trolley.8", "find_brick", at, (L, H, W), 0.0, 1, R(rad(turn), 4, "Z"))
    m.pipe("trolley.8", "find_glove", [(-0.50, 0.16, 0.408 + 5 * H + 0.012), (-0.44, 0.10, 0.408 + 5 * H + 0.022), (-0.37, 0.02, 0.408 + 5 * H + 0.014)], [0.030, 0.052, 0.040], 10, flat=1.0)


# ---------------------------------------------------------------- boat

def boat(m):
    """Clinker built, blue with a white top strake, two oars over the benches. Its bow looks to -X, one sees its side."""
    L, hull, n = 3.20, "boat.1", 22
    def rib(u):  # half a rib at u = 0 bow … 1 stern: y and z from the keel to the rim
        full = math.sin(math.pi * min(u * 0.62 + 0.0, 0.5)) ** 0.62 if u < 0.80 else 1.0 - 0.32 * ((u - 0.80) / 0.20) ** 1.6
        wide = 0.60 * full; sheer = 0.44 + 0.150 * (1 - u) ** 2.2 + 0.040 * u ** 3; keel = 0.030 + 0.17 * max(0.0, 1 - u / 0.17) ** 2.0
        return wide, sheer, keel
    def point(u, k, skin):  # k 0 keel … 1 rim
        wide, sheer, keel = rib(u); a = k * math.pi / 2; flat = 0.16 * wide
        y = flat * min(k * 5, 1) + (wide - flat) * math.sin(a) ** 0.82; z = keel + (sheer - keel) * (1 - math.cos(a)) ** 0.92
        return Vector((-L / 2 + u * L, max(y - skin, 0.0), z + skin * 0.5))
    us = [0.0, 0.03, 0.07, 0.12, 0.18, 0.25, 0.33, 0.42, 0.52, 0.62, 0.72, 0.82, 0.91, 1.0]; strakes = 6
    for q in (-1, 1):
        for s in range(strakes):  # each board laps over the one under it
            k0, k1 = s / strakes, (s + 1.10) / strakes if s < strakes - 1 else 1.0
            rows = []
            for u in us:
                a0, a1 = point(u, k0, -0.010), point(u, min(k1, 1), 0.0); b0, b1 = point(u, k0, 0.008), point(u, min(k1, 1), 0.016)
                if u < 0.02: a0.y, a1.y, b0.y, b1.y = 0.012, 0.012, 0.0, 0.0
                rows.append([Vector((p.x, p.y * q, p.z)) for p in (a0, a1, b1, b0)])
            ob = loft(m, hull, "find_boat_white" if s == strakes - 1 else "find_boat_blue", rows)
            slot = len(ob.data.materials); ob.data.materials.append(bpy.data.materials.get("find_plank") or bpy.data.materials.new("find_plank"))
            for f in ob.data.polygons:  # inside it was never painted
                if f.normal.y * q < -0.2 or (s == 0 and f.normal.z > 0.5): f.material_index = slot
        gun = [point(u, 1.0, -0.004) for u in us]; gun[0].y = 0.010
        m.pipe(hull, WOOD, [(p.x, p.y * q, p.z + 0.008) for p in gun], 0.021, 7)
    keel = [point(u, 0, 0) for u in us]; m.pipe(hull, WOOD, [(p.x, 0, p.z - 0.010) for p in keel], 0.022, 6)
    stem = [(-L / 2 + 0.10, 0, 0.070), (-L / 2 + 0.018, 0, 0.170), (-L / 2 - 0.012, 0, 0.400), (-L / 2 - 0.022, 0, 0.655)]; m.pipe(hull, WOOD, stem, 0.026, 8, 0.12, 4)
    wide, sheer, low = rib(1.0); edge = [point(1.0, k / 8, 0.004) for k in range(9)]
    m.plate(hull, "find_boat_blue", [(-p.y, p.z) for p in edge[::-1]] + [(p.y, p.z) for p in edge[1:]], L / 2 - 0.028, L / 2 + 0.004, 0.004, 1)
    ring(m, hull, IRON, (-L / 2 - 0.045, 0, 0.500), 0.035, 0.008, None, 16, 6)
    for u in (0.16, 0.28, 0.42, 0.56, 0.70, 0.84):
        for q in (-1, 1): m.pipe(hull, "find_plank", [(p.x, p.y * q, p.z + 0.010) for p in [point(u, k / 6, 0.030) for k in range(7)]], 0.016, 5)
    for i in range(4): m.block(hull, "find_plank", (0.20, -0.195 + i * 0.130, 0.090), (1.90, 0.110, 0.018), 0.004, 1)
    bench = "boat.2"
    for u, d in ((0.24, 0.20), (0.53, 0.26), (0.85, 0.30)):
        p = point(u, 0.62, 0.03); m.block(bench, WOOD, (p.x, 0, 0.335), (d, 2 * p.y + 0.010, 0.030), 0.006, 2)
    m.pipe(bench, WOOD, [(-L / 2 + 0.53 * L, 0, 0.090), (-L / 2 + 0.53 * L, 0, 0.320)], 0.022, 8)
    for i, q in enumerate((-1, 1)):
        oar = f"boat.{3 + i}"; a, b = Vector((-1.05, q * 0.17, 0.372)), Vector((1.02, q * 0.29, 0.378)); way = (b - a)
        m.pipe(oar, WOOD, [a, a + way * 0.10, a + way * 0.72, a + way * 0.76, b], [0.015, 0.021, 0.021, 0.020, 0.010], 9)
        blade = T(a + way * 0.86) @ R(math.atan2(way.y, way.x), 4, "Z"); o = m.block(oar, "find_boat_white", (0, 0, 0), (0.52, 0.130, 0.014), 0.006, 2); o.matrix_world = blade
        o = m.block(oar, RED, (0, 0, 0), (0.10, 0.133, 0.0165), 0.006, 2); o.matrix_world = blade @ T((0.10, 0, 0))
        p = point(0.50, 1.0, 0.0); m.pipe(hull, IRON, [(p.x, (p.y + 0.004) * q, p.z + 0.01), (p.x, (p.y + 0.004) * q, p.z + 0.060), (p.x - 0.035, (p.y + 0.004) * q, p.z + 0.085), (p.x - 0.035, (p.y + 0.004) * q, p.z + 0.130)], 0.0085, 6); m.pipe(hull, IRON, [(p.x, (p.y + 0.004) * q, p.z + 0.060), (p.x + 0.035, (p.y + 0.004) * q, p.z + 0.085), (p.x + 0.035, (p.y + 0.004) * q, p.z + 0.130)], 0.0085, 6)
    # its name, the paint still holds; and a tin for bailing
    p, p2 = point(0.12, 0.93, -0.016), point(0.27, 0.93, -0.016); yaw = math.atan2(-(p2.y - p.y), p2.x - p.x); mid = (p + p2) / 2
    ob = letters(m, hull, "find_boat_blue", "ВОЛНА", (0, 0, 0), 0.066, 0.004, None, 0.40); ob.matrix_world = T((mid.x, -mid.y - 0.004, mid.z - 0.034)) @ R(yaw, 4, "Z") @ R(rad(-13), 4, "X") @ ob.matrix_world
    m.turned(bench, "find_rust", [(0, 0), (0.052, 0), (0.052, 0.115), (0.048, 0.115), (0.047, 0.006), (0, 0.006)], up(-0.62, 0.10, 0.100), 16)


# ---------------------------------------------------------------- the crane that lifts them

def hook(m):
    """Block and hook of the crane; the slings hang in its mouth, at the origin."""
    t = "hook.1"; YELLOW, DARK = "paint_yellow", "steel_dark"
    for q in (-1, 1):
        rows = fillet([(-0.10, 0.42), (0.10, 0.42), (0.23, 0.62), (0.23, 0.88), (0.13, 1.02), (-0.13, 1.02), (-0.23, 0.88), (-0.23, 0.62)], 0.05, 3)
        m.plate(t, YELLOW, rows, -0.016, 0.016, 0.004, 1, (), T((0, q * 0.10, 0)) @ R(rad(90), 4, "Z"))
        for k in (-1, 0, 1): o = m.block(t, "find_black", (0, 0, 0), (0.055, 0.005, 0.50), 0, 1); o.matrix_world = T((k * 0.145, q * 0.118, 0.74 - abs(k) * 0.02)) @ R(rad(34), 4, "Y") @ T((0, 0, 0)) @ Matrix.Diagonal((1, 1, 0.55 if k else 0.8, 1))
        m.turned(t, DARK, [(0, 0), (0.060, 0), (0.060, 0.022), (0.034, 0.030), (0.034, 0.048), (0, 0.048)], T((0, q * 0.114, 0.76)) @ (R(rad(180), 4, "Z") if q < 0 else Matrix.Identity(4)), 12)
    m.turned(t, "steel", [(0.05, -0.040), (0.170, -0.034), (0.200, -0.060), (0.200, -0.044), (0.178, 0.0), (0.200, 0.044), (0.200, 0.060), (0.170, 0.034), (0.05, 0.040)], T((0, 0, 0.76)), 20)
    m.block(t, DARK, (0, 0, 0.44), (0.20, 0.22, 0.075), 0.012, 2)
    m.pipe(t, "steel", [(0, 0, 0.16), (0, 0, 0.42)], 0.030, 10)
    ring_ = [(0.0, 0, 0.17), (-0.055, 0, 0.13), (-0.112, 0, 0.055), (-0.118, 0, -0.03), (-0.070, 0, -0.105), (0.010, 0, -0.125), (0.085, 0, -0.085), (0.112, 0, -0.010), (0.098, 0, 0.055)]
    m.pipe(t, "steel", ring_, [0.032, 0.036, 0.042, 0.046, 0.050, 0.048, 0.038, 0.024, 0.010], 10)


CUTS = {
    "motorbike": {"6": [((0.0, 0.4, 0.5), (1, 0.15, 0.2))]},
    "trolley": {},
    "boat": {"1": [((-0.42, 0, 0.2), (1, 0.22, 0.1)), ((0.62, 0, 0.2), (1, -0.2, -0.15))]},
}
