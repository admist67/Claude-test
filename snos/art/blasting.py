"""What the modifications of the explosive tools look like, in the hands and on the map:
python blasting.py OUT_DIR [name ...]        +Y forward, +Z up, +X to the right."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
from mathutils import Matrix, Vector, noise
from kit import bake_ao, export
from smooth import Machine, fillet, pivot
from glove import glove
from power_tools import R, T, circle, flare_body, frame, rad, toward
from throwers import FLAT, FONT, UP, words, wrapped

DIGITS = FONT.replace("cyrillic", "latin")
DOWN = R(rad(-90), 4, "X")   # turned parts look down: their +Y becomes -Z
AHEAD = Matrix.Identity(4)
BACK = R(math.pi, 4, "X")    # their +Y becomes -Y


def ball(m, part, mat, at, r, sides=14, rings=8, squash=1.0):
    """A sphere, or an egg along +Y."""
    line = [(r * math.sin(math.pi * i / rings), -r * squash * math.cos(math.pi * i / rings)) for i in range(rings + 1)]
    line[0] = (0, line[0][1]); line[-1] = (0, line[-1][1])
    return m.turned(part, mat, line, at, sides)


def shaped_by(m, part, mat, make, at=None, smooth=True):
    """Any mesh that `make(bm)` builds."""
    bm = bmesh.new(); make(bm); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = m._keep(part, bm, mat, at, smooth); return ob


def goo(m, part, at, r, tall, seed, sides=44, rings=8):
    """A dollop of glue that was pressed flat: uneven rim, a soft swelling, runs that creep up."""
    rnd = random.Random(seed); waves = [(n, rnd.uniform(0.03, 0.085), rnd.uniform(0, 6.3)) for n in (2, 3, 5, 7)]

    def make(bm):
        rows = []
        for i in range(rings + 1):
            t = i / rings; row = []
            for s in range(sides):
                a = s * math.tau / sides; k = 1 + sum(w * math.sin(n * a + p) for n, w, p in waves) * (1 - 0.55 * t)
                q = r * k * math.cos(t * math.pi / 2) ** 0.55; h = tall * math.sin(t * math.pi / 2) * (1 + 0.16 * math.sin(3 * a + seed))
                row.append(bm.verts.new((q * math.cos(a), q * math.sin(a), h if t < 1 else tall)) if t < 1 else None)
            rows.append(row if t < 1 else [bm.verts.new((0, 0, tall * 1.02))])
        for a, b in zip(rows, rows[1:]):
            for s in range(sides):
                n = (s + 1) % sides
                bm.faces.new((a[s], a[n], b[n], b[s]) if len(b) > 1 else (a[s], a[n], b[0]))
        bm.faces.new(rows[0][::-1])
    return shaped_by(m, part, "goo", make, at)


# ---------------------------------------------------------------- charges: the foot at z = 0, the top at +Z
STICK, PACK = 0.0262, 0.0268


def stick(m, part, x, y, z0, z1, at):
    r = STICK
    m.turned(part, "dynamite", [(0, z0), (r * 0.86, z0), (r, z0 + 0.004), (r, z1 - 0.006), (r * 0.93, z1 - 0.001), (r * 0.80, z1), (r * 0.72, z1 - 0.004), (0, z1 - 0.004)], at @ T((x, y, 0)) @ UP, 18)
    for h in (0.30, 0.62): z = z0 + (z1 - z0) * h; m.turned(part, "saw_white", [(r, z - 0.0022), (r + 0.0006, z - 0.0016), (r + 0.0006, z + 0.0016), (r, z + 0.0022)], at @ T((x, y, 0)) @ UP, 18)


def lamp(m, part, at):
    m.turned(part, "chrome", [(0, 0), (0.0135, 0), (0.0145, 0.003), (0.0145, 0.007), (0.0115, 0.009), (0, 0.009)], at @ UP, 16)
    m.turned(part, "dynamite", [(0.0105, 0.008), (0.0105, 0.013), (0.0085, 0.0185), (0.0045, 0.0215), (0, 0.0222)], at @ UP, 14)


def sticky_body(m, b, at):
    goo(m, b, at, 0.100, 0.040, 4); goo(m, b, at @ T((0.012, -0.018, 0.016)), 0.074, 0.046, 9, 30, 6)
    for i, (x, y) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))): stick(m, b, x * PACK, y * PACK, 0.024, 0.186 + 0.006 * (i % 2), at)
    # runs of glue between the sticks
    for x, y, z, r in ((PACK * 2.02, 0.004, 0.062, 0.013), (-0.004, -PACK * 2.02, 0.070, 0.015), (-PACK * 2.0, -0.006, 0.058, 0.012), (0.006, PACK * 2.0, 0.066, 0.013)):
        ball(m, b, "goo", at @ T((x, y, z)) @ UP, r, 10, 6, 2.0)
    q = PACK + STICK + 0.0018
    for z in (0.092, 0.146):
        band = fillet([(-q, -q), (q, -q), (q, q), (-q, q)], STICK * 0.9, 5)
        m.plate(b, "tape", band, z - 0.012, z + 0.012, 0.0014, 1, (), at @ FLAT)
    # fuse box between the ends of the sticks
    m.block(b, "cast_grey", at @ Vector((0, 0, 0.201)), (0.056, 0.050, 0.026), 0.005, 2, at.to_3x3().to_4x4())
    m.block(b, "case_yellow", at @ Vector((0, -0.0258, 0.201)), (0.040, 0.0022, 0.013), 0.0006, 1, at.to_3x3().to_4x4())
    lamp(m, b, at @ T((0.010, 0, 0.213)))
    for s in (-1, 1): m.pipe(b, "dynamite" if s < 0 else "cord", [at @ Vector(p) for p in ((-0.016, s * 0.012, 0.212), (-0.022, s * 0.016, 0.228), (s * PACK - 0.004, s * 0.040, 0.222), (s * PACK, s * PACK, 0.186))], 0.0024, 7, 0.010, 4)


def shaped_body(m, b, at):
    up = at @ UP
    # shell: narrow behind, wide at the mouth, a copper funnel inside
    m.turned(b, "olive", [(0.060, 0.085), (0.0685, 0.083), (0.0705, 0.088), (0.0705, 0.100), (0.0660, 0.104), (0.0620, 0.150), (0.0560, 0.196), (0.0470, 0.216), (0.0300, 0.226), (0, 0.227)], up, 34)
    funnel = m.turned(b, "bronze", [(0.0600, 0.085), (0.0585, 0.092), (0.0300, 0.146), (0.0040, 0.194), (0, 0.196)], up, 34)
    funnel.modifiers.clear(); funnel.data.flip_normals()  # it is looked into from below
    m.turned(b, "case_yellow", [(0.0640, 0.128), (0.0652, 0.129), (0.0622, 0.163), (0.0610, 0.164)], up, 34)
    for i in range(9):  # slanted bars on the yellow band
        a = i * math.tau / 9; bar = [(0.0, 0.130), (0.0105, 0.130), (0.0215, 0.162), (0.0110, 0.162)]
        m.pipe(b, "tape", [at @ Vector(((0.0647 - (z - 0.128) * 0.086) * math.cos(a + (p + 0.0055) / 0.063), (0.0647 - (z - 0.128) * 0.086) * math.sin(a + (p + 0.0055) / 0.063), z)) for p, z in ((bar[0][0], 0.131), (0.0055, 0.146), (bar[3][0], 0.161))], 0.0046, 5)
    # legs keep the mouth away from the wall
    for i in range(3):
        a = rad(90 + 120 * i); c, s = math.cos(a), math.sin(a); p = lambda q, z: at @ Vector((q * c, q * s, z))
        m.pipe(b, "steel", [p(0.064, 0.118), p(0.086, 0.106), p(0.112, 0.016)], 0.0052, 10, 0.012, 4)
        m.block(b, "dark_steel", p(0.068, 0.114), (0.020, 0.022, 0.024), 0.003, 1, at.to_3x3().to_4x4() @ R(a, 4, "Z"))
        m.turned(b, "rubber_grip", [(0, 0), (0.021, 0), (0.0225, 0.004), (0.017, 0.011), (0.0085, 0.017), (0, 0.018)], at @ T((0.112 * c, 0.112 * s, 0)) @ UP, 16)
    # detonator behind, its wires and the lamp
    m.turned(b, "dark_steel", [(0.030, 0.224), (0.030, 0.236), (0.026, 0.240), (0, 0.240)], up, 8)
    m.turned(b, "chrome", [(0.014, 0.239), (0.014, 0.258), (0.011, 0.262), (0, 0.262)], up, 6)
    m.block(b, "cast_grey", at @ Vector((0, -0.066, 0.178)), (0.036, 0.020, 0.048), 0.004, 2, at.to_3x3().to_4x4() @ R(rad(-7), 4, "X"))
    lamp(m, b, at @ T((0, -0.074, 0.196)) @ R(rad(62), 4, "X"))
    m.pipe(b, "dynamite", [at @ Vector(p) for p in ((0.006, -0.064, 0.202), (0.010, -0.058, 0.236), (0.008, -0.030, 0.262), (0.002, -0.004, 0.262))], 0.0028, 8, 0.012, 4)
    m.pipe(b, "tape", [at @ Vector(p) for p in ((-0.008, -0.064, 0.202), (-0.014, -0.056, 0.230), (-0.012, -0.024, 0.256), (-0.004, -0.002, 0.258))], 0.0028, 8, 0.012, 4)


def sticky(): m = Machine(); sticky_body(m, "sticky", Matrix.Identity(4)); return m.finish()
def shaped(): m = Machine(); shaped_body(m, "shaped", Matrix.Identity(4)); return m.finish()


def charge_mods():
    """The foot looks away from the player, a little up, so that the working end is seen."""
    m = Machine()
    sticky_body(m, "sticky", T((-0.016, 0.150, 0.046)) @ R(rad(112), 4, "X") @ R(rad(30), 4, "Z"))
    shaped_body(m, "shaped", T((-0.016, 0.185, 0.040)) @ R(rad(108), 4, "X") @ R(rad(180), 4, "Z"))
    return m.finish()


# ---------------------------------------------------------------- rocket launchers; the grips are where those of the plain one are
TUBE, STEP = 0.0365, 0.0400
NEST = [(-STEP, STEP), (STEP, STEP), (-STEP, -STEP), (STEP, -STEP)]


def small_rocket(m, b, at, inside=False):
    """Its nose at y = 0. In the tube only the nose is seen."""
    m.turned(b, "saw_orange", [(0.0290, -0.092), (0.0282, -0.070), (0.0225, -0.036), (0.0130, -0.012), (0.0060, -0.003), (0, -0.002)], at, 18)
    m.turned(b, "chrome", [(0.0062, -0.004), (0.0050, 0.006), (0, 0.009)], at, 10)
    if inside: m.turned(b, "olive", [(0.0290, -0.130), (0.0290, -0.092)], at, 18); return
    m.turned(b, "olive", [(0, -0.300), (0.0200, -0.300), (0.0235, -0.288), (0.0235, -0.150), (0.0290, -0.128), (0.0290, -0.092)], at, 18)
    m.turned(b, "saw_white", [(0.0236, -0.222), (0.0241, -0.221), (0.0241, -0.206), (0.0236, -0.205)], at, 18)
    m.turned(b, "dark_steel", [(0.0130, -0.300), (0.0165, -0.318), (0.0145, -0.318), (0.0110, -0.300)], at, 14)
    for i in range(4):
        fin = [(-0.236, 0.022), (-0.262, 0.060), (-0.306, 0.060), (-0.298, 0.022)]
        m.plate(b, "steel", fin, -0.0016, 0.0016, 0.0005, 1, (), at @ R(rad(45 + 90 * i), 4, "Y"))


def grips(m, b, top):
    """Two wooden grips, just where the hands of the plain launcher close."""
    m.plate(b, "wood_old", fillet([(0.026, top), (0.076, top), (0.071, -0.178), (0.024, -0.182)], 0.007), -0.0165, 0.0165, 0.005, 2)
    m.plate(b, "wood_old", fillet([(0.212, top), (0.258, top), (0.255, -0.174), (0.215, -0.176)], 0.007), -0.0165, 0.0165, 0.005, 2)
    m.plate(b, "dark_steel", fillet([(0.016, top + 0.012), (0.268, top + 0.012), (0.268, top - 0.004), (0.016, top - 0.004)], 0.004), -0.020, 0.020, 0.002, 1)
    m.pipe(b, "steel", [(0, 0.082, top), (0, 0.128, top - 0.006), (0, 0.128, top - 0.046), (0, 0.078, top - 0.054)], 0.0038, 8, 0.014, 4)
    m.plate(b, "dynamite", fillet([(0.090, top - 0.002), (0.101, top - 0.002), (0.106, top - 0.030), (0.099, top - 0.033)], 0.003), -0.0040, 0.0040, 0.0012, 1)


def salvo():
    m = Machine(); b = "salvo"; q = STEP + TUBE + 0.006
    for i, (x, z) in enumerate(NEST):
        at = T((x, 0, z))
        m.turned(b, "olive", [(TUBE, -0.300), (TUBE, 0.414), (TUBE + 0.0055, 0.416), (TUBE + 0.0055, 0.440), (TUBE + 0.001, 0.444), (TUBE - 0.003, 0.440), (TUBE - 0.004, 0.290)], at, 18)
        m.turned(b, "saw_orange", [(TUBE + 0.0056, 0.4185), (TUBE + 0.0066, 0.4195), (TUBE + 0.0066, 0.4335), (TUBE + 0.0056, 0.4345)], at, 18)
        m.turned(b, "dark_steel", [(TUBE - 0.012, -0.290), (TUBE - 0.003, -0.300), (TUBE + 0.004, -0.340), (TUBE + 0.001, -0.342), (TUBE - 0.010, -0.312), (0, -0.300)], at, 14)
        small_rocket(m, f"tip{i}", T((x, 0.462, z)), True)
        # wire from the trigger box to every nozzle
        side = 1 if x > 0 else -1; high = 1 if z > 0 else -1
        m.pipe(b, "dynamite" if i % 2 else "cord", [(side * 0.014, -0.120, q + 0.012), (side * 0.024, -0.190, q + 0.008), (side * (q - 0.004), -0.240, high * 0.040 + 0.012), (x + side * 0.024, -0.312, z + 0.018)], 0.0030, 5, 0.03, 3)
    clamp = fillet([(-q, -q), (q, -q), (q, q), (-q, q)], 0.026, 5)
    for y0, y1, mat in ((-0.262, -0.236, "cast_grey"), (-0.030, 0.004, "cast_grey"), (0.330, 0.352, "cast_grey")):
        o = m.plate(b, mat, clamp, y0, y1, 0.0035, 1); o.data.transform(Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
        for sx in (-1, 1):
            m.bolt(b, (sx * (q - 0.001), (y0 + y1) / 2, 0.020), (sx, 0, 0), 0.0046)
    for s in (-1, 1):  # plates on the flanks, with the number of tubes on them
        m.plate(b, "case_yellow", fillet([(0.044, -0.030), (0.300, -0.030), (0.300, 0.030), (0.044, 0.030)], 0.008), s * (q - 0.004) - 0.0022, s * (q - 0.004) + 0.0022, 0.001, 1)
        y = 0.056
        while y < 0.110: m.plate(b, "tape", [(y, -0.026), (y + 0.013, -0.026), (y + 0.034, 0.026), (y + 0.021, 0.026)], s * (q - 0.0014) - 0.0006, s * (q - 0.0014) + 0.0006, 0, 1); y += 0.027
        for i, (dx, dz) in enumerate(((-1, 1), (1, 1), (-1, -1), (1, -1))):
            m.turned(b, "tape", [(0, 0), (0.0098, 0), (0.0098, 0.0008), (0, 0.0008)], T((s * (q - 0.0018), 0.222 + dx * 0.0125, dz * 0.0125)) @ R(rad(-90 * s), 4, "Z"), 10)
    # rail with the sights and the trigger box
    m.block(b, "dark_steel", (0, 0.120, q + 0.006), (0.026, 0.430, 0.012), 0.002, 1)
    m.block(b, "cast_grey", (0, -0.105, q + 0.012), (0.044, 0.072, 0.026), 0.005, 2); lamp(m, b, T((0, -0.112, q + 0.024)))
    m.pipe(b, "steel", [(-0.018, 0.300, q + 0.010), (-0.018, 0.300, q + 0.048), (0.018, 0.300, q + 0.048), (0.018, 0.300, q + 0.010)], 0.0028, 8, 0.008, 4)
    m.pipe(b, "saw_orange", [(0, 0.300, q + 0.010), (0, 0.300, q + 0.034)], 0.0022, 8); m.plate(b, "steel", [(0.020, q + 0.010), (0.028, q + 0.010), (0.028, q + 0.040), (0.020, q + 0.040)], -0.014, 0.014, 0.001, 1, ())
    grips(m, b, -q + 0.004)
    # shoulder pad
    m.plate(b, "rubber_grip", fillet([(-0.232, -q + 0.006), (-0.120, -q + 0.006), (-0.128, -q - 0.030), (-0.176, -q - 0.040), (-0.224, -q - 0.030)], 0.012), -0.036, 0.036, 0.008, 2)
    return m.finish()


def tandem_head(m, b, at):
    """The nose at y = 0: a small charge on a rod opens the wall, the big one behind it flies through."""
    m.turned(b, "saw_orange", [(0.0235, -0.075), (0.0240, -0.050), (0.0200, -0.026), (0.0080, -0.006), (0, -0.004)], at, 20)
    m.turned(b, "dark_steel", [(0.0120, -0.118), (0.0180, -0.086), (0.0235, -0.075)], at, 18)
    m.turned(b, "chrome", [(0.0110, -0.190), (0.0110, -0.112), (0.0128, -0.108)], at, 14)
    for y in (-0.170, -0.150, -0.130): m.turned(b, "tape", [(0.0111, y - 0.004), (0.0134, y - 0.003), (0.0134, y + 0.003), (0.0111, y + 0.004)], at, 14)
    m.turned(b, "olive", [(0.0420, -0.392), (0.0540, -0.350), (0.0580, -0.310), (0.0565, -0.262), (0.0460, -0.222), (0.0250, -0.196), (0.0110, -0.188)], at, 28)
    m.turned(b, "case_yellow", [(0.0578, -0.318), (0.0590, -0.316), (0.0580, -0.284), (0.0568, -0.282)], at, 28)
    for i in range(10): a = i * math.tau / 10; m.block(b, "tape", (0, 0, 0), (0.013, 0.031, 0.0014), 0, 1, at @ R(a, 4, "Y") @ T((0, -0.300, 0.0588)) @ R(rad(26), 4, "Z"))
    m.turned(b, "dark_steel", [(0.0270, -0.440), (0.0330, -0.420), (0.0420, -0.392)], at, 22)


def tandem_rocket():
    m = Machine(); b = "rocket"; at = T((0, 0.30, 0)); tandem_head(m, b, at)
    m.turned(b, "olive", [(0, -0.640), (0.0220, -0.640), (0.0262, -0.626), (0.0262, -0.440)], at, 20)
    m.turned(b, "saw_white", [(0.0263, -0.530), (0.0270, -0.529), (0.0270, -0.505), (0.0263, -0.504)], at, 20)
    m.turned(b, "dark_steel", [(0.0150, -0.638), (0.0200, -0.664), (0.0180, -0.664), (0.0130, -0.638)], at, 16)
    for i in range(6): m.plate(b, "steel", [(-0.545, 0.024), (-0.580, 0.078), (-0.640, 0.078), (-0.630, 0.024)], -0.0018, 0.0018, 0.0005, 1, (), at @ R(rad(60 * i), 4, "Y"))
    return m.finish()


def tandem():
    m = Machine(); b = "tandem"
    tandem_head(m, "head", T((0, 0.800, 0)))
    # collar that holds the thick head, a second sight and the box that counts the walls
    m.turned(b, "dark_steel", [(0.0600, 0.392), (0.0720, 0.394), (0.0740, 0.402), (0.0740, 0.452), (0.0705, 0.468), (0.0560, 0.468), (0.0500, 0.440)], None, 28)
    for i in range(6): a = i * math.tau / 6 + 0.3; m.bolt(b, (0.0735 * math.cos(a), 0.426, 0.0735 * math.sin(a)), (math.cos(a), 0, math.sin(a)), 0.0052)
    m.turned(b, "saw_orange", [(0.0742, 0.4085), (0.0752, 0.4095), (0.0752, 0.4165), (0.0742, 0.4175)], None, 28)
    m.block(b, "cast_grey", (-0.068, 0.150, 0.030), (0.034, 0.110, 0.058), 0.006, 2); m.block(b, "case_yellow", (-0.0855, 0.150, 0.030), (0.002, 0.088, 0.036), 0.0006, 1)
    for i in range(3): m.block(b, "tape" if i else "dynamite", (-0.0868, 0.122 + i * 0.026, 0.030), (0.0012, 0.0070, 0.026), 0, 1)
    m.pipe(b, "tape", [(-0.070, 0.206, 0.036), (-0.078, 0.260, 0.040), (-0.074, 0.330, 0.034), (-0.062, 0.396, 0.026)], 0.0048, 10, 0.03, 4)
    lamp(m, b, T((-0.068, 0.120, 0.058)))
    m.turned(b, "dark_steel", [(0, -0.070), (0.0150, -0.070), (0.0185, -0.062), (0.0185, -0.030), (0.0150, -0.020), (0.0150, 0.050), (0.0220, 0.064), (0.0220, 0.096), (0.0195, 0.098), (0.0190, 0.090), (0, 0.090)], T((-0.030, 0.030, 0.098)), 20)
    m.turned(b, "case_teal", [(0, 0.0905), (0.0188, 0.0905)], T((-0.030, 0.030, 0.098)), 20)
    for y in (0.004, 0.062): m.block(b, "dark_steel", (-0.028, y, 0.074), (0.014, 0.012, 0.030), 0.002, 1)
    return m.finish()


def rocket_mods(): return salvo() + tandem()
def small(): m = Machine(); small_rocket(m, "rocket", T((0, 0.17, 0))); return m.finish()


# ---------------------------------------------------------------- beacons: the can stands along +Y
def row_body(m, b, at):
    """Three cans in a row on one handle."""
    m.turned(b, "rubber_grip", [(0, -0.086), (0.024, -0.086), (0.0285, -0.080), (0.0290, -0.060), (0.0262, -0.050), (0.0262, 0.036), (0.0295, 0.044), (0.0295, 0.052), (0, 0.052)], at, 22)
    m.turned(b, "steel", [(0, -0.096), (0.010, -0.096), (0.012, -0.090), (0.012, -0.084), (0, -0.084)], at, 12)
    m.block(b, "dark_steel", at @ Vector((0, 0.058, 0)), (0.150, 0.012, 0.046), 0.004, 1, at.to_3x3().to_4x4())
    for i in (-1, 0, 1):
        c = at @ T((i * 0.0545, 0.134 + 0.010 * (i == 0), 0)); r = 0.0262
        m.turned(b, "olive", [(0, -0.072), (r - 0.002, -0.072), (r + 0.001, -0.068), (r + 0.001, -0.062), (r, -0.058), (r, 0.046), (r + 0.0012, 0.050), (r + 0.0012, 0.057), (r - 0.004, 0.062), (0.013, 0.064), (0, 0.064)], c, 24)
        m.turned(b, "saw_orange", [(r + 0.0001, -0.028), (r + 0.0008, -0.027), (r + 0.0008, 0.022), (r + 0.0001, 0.023)], c, 24)
        m.turned(b, "steel", [(0.0105, 0.063), (0.0105, 0.074), (0.0080, 0.078), (0.0080, 0.086), (0, 0.087)], c, 14)
        for k in range(5): a = k * math.tau / 5; m.turned(b, "tape", [(0, 0), (0.0030, 0), (0.0030, 0.0012), (0, 0.0012)], c @ T((0.0178 * math.cos(a), 0.0622, 0.0178 * math.sin(a))), 8)
    for y in (0.096, 0.170):
        strap = fillet([(-0.082, -0.0275), (0.082, -0.0275), (0.082, 0.0275), (-0.082, 0.0275)], 0.026, 5)
        o = m.plate(b, "tape", strap, y - 0.007, y + 0.007, 0.0012, 1); o.data.transform(at @ Matrix(((0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))))
    m.block(b, "chrome", at @ Vector((0.028, 0.096, 0.0285)), (0.022, 0.016, 0.004), 0.001, 1, at.to_3x3().to_4x4())


PEAR = [(0, -0.620), (0.180, -0.612), (0.330, -0.560), (0.452, -0.455), (0.520, -0.320), (0.540, -0.200), (0.540, 0.060), (0.512, 0.170), (0.440, 0.290), (0.330, 0.390), (0.235, 0.460), (0.180, 0.530), (0.165, 0.600), (0.150, 0.640), (0.060, 0.660), (0, 0.660)]


def pear(m, b, at, k, sides=36, eye=True):
    """The weight of a pile driver, cast in two halves."""
    m.turned(b, "iron", fillet([(r * k, y * k) for r, y in PEAR], [0 if r == 0 else 0.05 * k for r, y in PEAR], 2, False), at, sides)
    m.turned(b, "iron", [(0.538 * k, 0.045 * k), (0.553 * k, 0.050 * k), (0.553 * k, 0.074 * k), (0.532 * k, 0.082 * k)], at, sides)
    m.turned(b, "iron", [(0.538 * k, -0.215 * k), (0.553 * k, -0.210 * k), (0.553 * k, -0.186 * k), (0.538 * k, -0.180 * k)], at, sides)
    if eye:
        ring = [(0, (0.735 + 0.105 * math.sin(a)) * k, 0.105 * k * math.cos(a)) for a in [i * math.tau / 16 for i in range(17)]]
        o = m.pipe(b, "steel_dark", ring, 0.030 * k, 10, caps=False); o.data.transform(at)


def iron_body(m, b, at):
    """A black can; on top of it sits what will fall."""
    m.turned(b, "iron", [(0, -0.078), (0.026, -0.078), (0.0295, -0.074), (0.0300, -0.066), (0.0285, -0.062), (0.0285, 0.046), (0.0300, 0.050), (0.0300, 0.058), (0.0260, 0.063), (0.0140, 0.066), (0, 0.066)], at, 30)
    m.turned(b, "saw_white", [(0.0286, 0.004), (0.0293, 0.005), (0.0293, 0.036), (0.0286, 0.037)], at, 30)
    m.turned(b, "case_yellow", [(0.0286, -0.012), (0.0292, -0.011), (0.0292, -0.006), (0.0286, -0.005)], at, 30)
    m.turned(b, "steel", [(0.0120, 0.064), (0.0120, 0.074), (0.0100, 0.078), (0.0100, 0.084), (0, 0.084)], at, 18)
    pear(m, b, at @ T((0, 0.128, 0)), 0.074, 26)
    lever = [(0.092, -0.018), (0.092, 0.020), (0.080, 0.032), (0.050, 0.0375), (-0.020, 0.0385), (-0.040, 0.0345), (-0.041, 0.0325), (-0.020, 0.0360), (0.050, 0.0350), (0.078, 0.0295), (0.0885, 0.018), (0.0885, -0.018)]
    o = m.plate(b, "steel", lever, -0.0065, 0.0065, 0.0008, 1); o.data.transform(at)


HELD = R(rad(68), 4, "X")


def beacon_mods(): m = Machine(); row_body(m, "row", HELD); iron_body(m, "iron", HELD); return m.finish()
def flare_row(): m = Machine(); row_body(m, "flare", T((0, -0.05, 0))); return m.finish()
def flare_iron(): m = Machine(); iron_body(m, "flare", T((0, -0.03, 0))); return m.finish()


def iron():
    """Five tons: it stands on its round foot, the eye on top."""
    m = Machine(); b = "iron"; pear(m, b, UP, 1.0, 44)
    for turn in (0.0, math.pi):
        words(m, b, "saw_white", "ТОНН", 0.20, 0.540, -0.145, turn + 0.17, 0.004); words(m, b, "saw_white", "5", 0.20, 0.540, -0.145, turn - 0.31, 0.004, DIGITS)
    for a in (rad(90), rad(270)):  # it slid between two rails by these
        for z in (-0.07 - 0.20, -0.07 + 0.20): m.block(b, "iron", (0.548 * math.sin(a), -0.548 * math.cos(a), z), (0.075, 0.120, 0.060), 0.012, 2)
    return m.finish()


def bomb_small():
    """Slimmer than the one that comes alone, orange bands."""
    m = Machine(); b = "bomb"
    m.turned(b, "olive", [(0, 0.66), (0.024, 0.652), (0.056, 0.62), (0.098, 0.55), (0.126, 0.45), (0.138, 0.32), (0.140, 0.18), (0.137, 0.02), (0.124, -0.14), (0.100, -0.30), (0.074, -0.44), (0.054, -0.56), (0.050, -0.66), (0, -0.66)], None, 32)
    m.turned(b, "chrome", [(0, 0.700), (0.010, 0.700), (0.016, 0.688), (0.021, 0.664), (0.028, 0.646), (0.024, 0.640)], None, 20)
    for y in (0.30, 0.23, 0.16): m.turned(b, "saw_orange", [(0.1385, y - 0.016), (0.1415, y - 0.014), (0.1415, y + 0.014), (0.1385, y + 0.016)], None, 32)
    for i in range(4): o = m.plate(b, "olive", [(-0.35, 0.046), (-0.47, 0.150), (-0.72, 0.150), (-0.72, 0.034), (-0.58, 0.034)], -0.004, 0.004, 0.0015, 1); o.data.transform(R(rad(45 + 90 * i), 4, "Y"))
    m.turned(b, "saw_orange", [(0.146, -0.720), (0.153, -0.720), (0.153, -0.570), (0.146, -0.570), (0.146, -0.720)], None, 32)
    m.turned(b, "tape", [(0.046, -0.661), (0.040, -0.666), (0, -0.666)], None, 20)
    return m.finish()


# ---------------------------------------------------------------- barrels
TALL, WIDE = 0.62, 0.205


def shell(m, b, mat, sides=36, lid=True, open_top=0.0):
    r, h = WIDE, TALL
    wall = [(0, 0.014), (r - 0.022, 0.014), (r - 0.012, 0.006), (r - 0.003, 0.000), (r + 0.004, 0.003), (r + 0.004, 0.013), (r - 0.002, 0.019), (r, 0.030)]
    for ring in (0.205, 0.415): wall += [(r, ring - 0.018), (r + 0.0095, ring - 0.005), (r + 0.0095, ring + 0.005), (r, ring + 0.018)]
    wall += [(r, h - 0.030), (r - 0.002, h - 0.019), (r + 0.004, h - 0.013), (r + 0.004, h - 0.003), (r - 0.002, h), (r - 0.009, h - 0.004)]
    wall += [(r - 0.012, h - 0.018), (r - 0.026, h - 0.020), (0, h - 0.018)] if lid else [(r - 0.011, h - 0.030), (r - 0.011, h - open_top)]
    m.turned(b, mat, wall, UP, sides)


def stone(m, part, mat, at, size, rnd):
    def make(bm):
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        turn = Matrix.Rotation(rnd.uniform(0, 6.3), 3, Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized())
        long = Vector((rnd.uniform(0.75, 1.25), rnd.uniform(0.7, 1.1), rnd.uniform(0.55, 0.85)))
        for v in bm.verts: v.co = turn @ (Vector(v.co * rnd.uniform(0.78, 1.08)) * size * long) + Vector(at)
        bmesh.ops.dissolve_limit(bm, angle_limit=0.30, verts=bm.verts, edges=bm.edges); bmesh.ops.triangulate(bm, faces=bm.faces)
    return shaped_by(m, part, mat, make, None, False)


def fuse_cord(m, b, cord):
    m.pipe(b, "cord", cord, 0.0056, 10, 0.03, 4)
    m.pipe(b, "tape", [cord[-1] + (cord[-1] - cord[-2]).normalized() * t for t in (-0.012, 0.004)], 0.0066, 10)


def gravel_body(m, b):
    r, h = WIDE, TALL; rnd = random.Random(8)
    shell(m, b, "cast_grey", 36, False, 0.075)
    m.turned(b, "steel", [(r + 0.0035, h - 0.016), (r + 0.0085, h - 0.012), (r + 0.0085, h - 0.004), (r + 0.001, h + 0.002), (r - 0.010, h + 0.001), (r - 0.011, h - 0.006)], UP, 36)
    m.turned(b, "ballast", [(r - 0.010, h - 0.062), (r * 0.6, h - 0.034), (0, h - 0.012)], UP, 28)
    for ring, count, size, high in ((0.176, 17, 0.030, -0.034), (0.134, 13, 0.034, -0.018), (0.088, 9, 0.036, -0.004), (0.042, 5, 0.036, 0.008)):
        for i in range(count):
            a = (i + rnd.uniform(-0.25, 0.25)) * math.tau / count; q = ring + rnd.uniform(-0.008, 0.008)
            stone(m, b, rnd.choice(("ballast", "ballast", "concrete", "slate")), (q * math.sin(a), -q * math.cos(a), h + high + rnd.uniform(-0.006, 0.010)), size * rnd.uniform(0.85, 1.2), rnd)
    # the tube with the charge stands in the middle of the stones
    m.turned(b, "barrel_red", [(0.030, h - 0.02), (0.030, h + 0.052), (0.026, h + 0.057), (0, h + 0.057)], UP, 18)
    m.turned(b, "saw_white", [(0.0302, h + 0.026), (0.0310, h + 0.027), (0.0310, h + 0.040), (0.0302, h + 0.041)], UP, 18)
    fuse_cord(m, b, [Vector(p) for p in ((0, 0, h + 0.050), (0, 0.004, h + 0.082), (0.012, 0.034, h + 0.104), (0.050, 0.050, h + 0.086), (0.076, 0.022, h + 0.066), (0.066, -0.020, h + 0.058))])
    for s in (-1, 1):  # the handles the gloves close on
        for y in (-0.062, 0.062): m.block(b, "dark_steel", (s * (r - 0.004), y, 0.522), (0.018, 0.030, 0.044), 0.003, 1); m.bolt(b, (s * (r + 0.004), y, 0.510), (s, 0, 0), 0.0036)
        m.pipe(b, "steel", [(s * r, -0.062, 0.528), (s * (r + 0.042), -0.062, 0.536), (s * (r + 0.042), 0.062, 0.536), (s * r, 0.062, 0.528)], 0.0066, 10, 0.016, 4)
        m.pipe(b, "rubber_grip", [(s * (r + 0.042), -0.040, 0.536), (s * (r + 0.042), 0.040, 0.536)], 0.0115, 12)
    m.turned(b, "case_yellow", [(r + 0.0002, 0.236), (r + 0.0010, 0.237), (r + 0.0010, 0.384), (r + 0.0002, 0.385)], UP, 36)
    around = math.tau * r; n = 26; step = around / n
    bars = [[(-around / 2 + i * step, z0), (-around / 2 + (i + 0.5) * step, z0), (-around / 2 + (i + 0.5) * step + 0.022, z1), (-around / 2 + i * step + 0.022, z1)] for i in range(n) for z0, z1 in ((-0.074, -0.052), (0.052, 0.074))]
    wrapped(m, b, "tape", bars, r, 0.310, 0.0016)
    for turn in (0.0, math.pi): words(m, b, "tape", "ЩЕБЕНЬ", 0.082, r, 0.281, turn, 0.0017)


def rolling_body(m, b, at):
    """Lies on its side: two tyres, an axle to push it by, the fuse in the lid."""
    r, h = WIDE, TALL; lie = at @ R(rad(90), 4, "Y") @ T((0, 0, -h / 2))   # up of the barrel becomes +X
    n = Machine(); shell(n, b, "case_yellow", 36)
    for z in (0.118, 0.502):  # tyres with treads
        n.turned(b, "rubber_grip", [(r - 0.002, z - 0.044), (r + 0.018, z - 0.042), (r + 0.028, z - 0.032), (r + 0.030, z - 0.010), (r + 0.030, z + 0.010), (r + 0.028, z + 0.032), (r + 0.018, z + 0.042), (r - 0.002, z + 0.044)], UP, 36)
        for i in range(24):
            a = i * math.tau / 24; n.block(b, "tape", (0, 0, 0), (0.012, 0.007, 0.066), 0.0015, 1, T((0, 0, z)) @ R(a, 4, "Z") @ T((r + 0.0295, 0, 0)) @ R(rad(16 if i % 2 else -16), 4, "X"))
    around = math.tau * r; k = 12; step = around / k
    arrows = [[(-around / 2 + i * step - x, z) for x, z in line] for i in range(k) for line in (((-0.030, -0.062), (0.004, -0.062), (0.038, 0.0), (0.004, 0.0)), ((0.004, 0.0), (0.038, 0.0), (0.004, 0.062), (-0.030, 0.062)))]
    wrapped(n, b, "tape", arrows, r, 0.310, 0.0012)
    for z, up in ((h - 0.018, UP), (0.014, DOWN)):  # both ends: a boss, the axle, spokes
        s = 1 if up is UP else -1; end = T((0, 0, z))
        n.turned(b, "dark_steel", [(0.060, -0.002), (0.060, 0.006), (0.046, 0.014), (0.024, 0.018), (0, 0.018)], end @ up, 24)
        n.turned(b, "steel", [(0.0165, 0.010), (0.0165, 0.116), (0.0130, 0.120), (0, 0.120)], end @ up, 14)
        for i in range(5): a = i * math.tau / 5; n.bolt(b, (0.051 * math.cos(a), 0.051 * math.sin(a), z + s * 0.012), (0, 0, s), 0.0055)
        for i in range(6): a = i * math.tau / 6 + 0.26; n.pipe(b, "case_yellow", [(0.058 * math.cos(a), 0.058 * math.sin(a), z + s * 0.003), (0.182 * math.cos(a), 0.182 * math.sin(a), z + s * 0.002)], 0.0075, 6)
    top = h - 0.018
    n.turned(b, "bronze", [(0.026, 0), (0.026, 0.016), (0.020, 0.022), (0.010, 0.022), (0, 0.020)], T((0.118, 0.0, top)) @ UP, 8)
    fuse_cord(n, b, [Vector(p) for p in ((0.118, 0, top + 0.012), (0.120, 0.004, top + 0.040), (0.128, 0.040, top + 0.056), (0.110, 0.076, top + 0.040), (0.080, 0.092, top + 0.034))])
    for obs in n.parts.values():
        for ob in obs: ob.matrix_world = lie @ ob.matrix_world
    for part, obs in n.parts.items(): m.parts.setdefault(part, []).extend(obs)


def gravel(): m = Machine(); gravel_body(m, "gravel"); return m.finish()


def rolling():
    """As a barrel that stands, for the same collision shape: its axis is up."""
    m = Machine(); rolling_body(m, "rolling", T((0, 0, TALL / 2)) @ R(rad(-90), 4, "Y")); return m.finish()


PUSHED = T((0, -0.02, 0.44))


def barrel_mods():
    m = Machine(); gravel_body(m, "gravel"); rolling_body(m, "rolling", PUSHED); objs = m.finish(); hands = []
    for name, s in (("right", 1), ("left", -1)):
        grip = frame(PUSHED @ Vector((s * (TALL / 2 + 0.064), 0, 0)), (s, 0, 0), (0, 0.45, 0.9)); hands += glove(name, grip, 0.0165, s > 0, toward(grip, (s * 0.24, -0.88, -0.34)), 0.8)
    for hand in hands: hand["under"] = "rolling"
    return objs + hands


THINGS = {"charge/charge_mods": charge_mods, "charge/sticky": sticky, "charge/shaped": shaped,
          "rocket/rocket_mods": rocket_mods, "rocket/small": small, "rocket/tandem": tandem_rocket,
          "beacon/beacon_mods": beacon_mods, "beacon/flare_row": flare_row, "beacon/flare_iron": flare_iron, "beacon/iron": iron, "beacon/bomb_small": bomb_small,
          "barrel/barrel_mods": barrel_mods, "barrel/gravel": gravel, "barrel/rolling": rolling}
# Parts that hang under a modification, so that the game hides them together with it.
UNDER = {"tip0": "salvo", "tip1": "salvo", "tip2": "salvo", "tip3": "salvo", "head": "tandem"}
FAR = {"beacon/iron": 1.2, "beacon/bomb_small": 0.4, "barrel/gravel": 0.3, "barrel/rolling": 0.3}


def bake_apart(objs, groups, distance):
    """The modifications of a tool take the same place, so each is shaded without the others."""
    for one in set(groups.values()):
        for ob in objs: ob.hide_render = groups[ob.name] != one
        bake_ao([ob for ob in objs if groups[ob.name] == one], 48, distance)
    for ob in objs: ob.hide_render = False


if __name__ == "__main__":
    out, wanted = sys.argv[1], sys.argv[2:]
    for path, make in THINGS.items():
        if wanted and path.split("/")[1] not in wanted: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        objs = make()
        for ob in objs:
            if ob.matrix_world != Matrix.Identity(4): ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
            if ob.modifiers:  # colours are baked on the mesh as it is without its modifiers
                bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = me
        mods = path.endswith("_mods"); own = {ob.name: UNDER.get(ob.name, ob.get("under", ob.name)) for ob in objs}
        if mods: bake_apart(objs, own, 0.12)
        else: bake_ao(objs, 48, FAR.get(path, 0.12))
        for ob in objs:
            if "wrist" in ob: pivot(ob, ob["wrist"]); del ob["wrist"]  # the arm turns where the glove ends
            if "under" in ob: del ob["under"]
            if mods and own[ob.name] != ob.name: ob.parent = bpy.data.objects[own[ob.name]]
        folder, name = path.split("/"); os.makedirs(f"{out}/{folder}", exist_ok=True)
        export(f"{out}/{folder}/{'mods' if mods else name}.glb", objs)
        print(path, {o.name: len(o.data.polygons) for o in objs})
