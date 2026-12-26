"""What modifications add to the cannon, the disc launcher and the winch, and what flies out of them then:
python mods_c.py OUT_DIR [name ...]        +Y forward, +Z up, +X to the right, in the axes of the tool."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import bake_ao, export
from smooth import Machine, fillet, pivot
from power_tools import R, T, circle, grapnel, rad, slot
from throwers import SEAT, UP

ALONG_X = R(rad(-90), 4, "Z")   # turned parts lie down: their +Y becomes +X
LEFT = R(rad(-26), 4, "Y")      # the cannon is held rolled over: what leans this far to the left looks up


def torus(m, part, mat, at, r, thin, sides=8, count=16, way=((1, 0, 0), (0, 1, 0))):
    a, b = Vector(way[0]), Vector(way[1])
    m.pipe(part, mat, [Vector(at) + (a * math.cos(i * math.tau / count) + b * math.sin(i * math.tau / count)) * r for i in range(count + 1)], thin, sides, caps=False)


def sphere(m, part, mat, at, r, sides=9, rings=5):
    m.turned(part, mat, [(r * math.sin(math.pi * i / rings), -r * math.cos(math.pi * i / rings)) for i in range(rings + 1)], T(at), sides)


# ---------------------------------------------------------------- cannon
WIRE = 0.0098               # half the thickness of a link
LINK = 0.068                # from one link to the next


def link(m, part, at, count=5, sides=6):
    """One link, long along +X of `at`."""
    half, r = LINK * 0.5 - 0.003, 0.0195; line = []
    for s in (1, -1):
        for i in range(count + 1):
            a = rad(-90 + 180 * i / count); line.append(at @ Vector((s * (half + r * math.cos(a)), s * r * math.sin(a), 0)))
    m.pipe(part, "iron", line + [line[0]], WIRE, sides, caps=False)


def chain(m, part, points, step=LINK):
    """Links along a line, every other one on its edge."""
    pts = [Vector(p) for p in points]; far = [0.0]
    for a, b in zip(pts, pts[1:]): far.append(far[-1] + (b - a).length)
    count = round(far[-1] / step)

    def at(s):
        i = max(j for j in range(len(far) - 1) if far[j] <= s + 1e-9); return pts[i].lerp(pts[i + 1], (s - far[i]) / (far[i + 1] - far[i]))
    for n in range(count):
        a, b = at(far[-1] * n / count), at(far[-1] * (n + 1) / count); x = (b - a).normalized()
        z = x.cross(Vector((0, 0, 1)) if abs(x.z) < 0.9 else Vector((0, 1, 0))).normalized()
        turn = Matrix((x, z.cross(x), z)).transposed().to_4x4() @ R((n % 2) * math.pi / 2 + 0.4, 4, "X")
        link(m, part, T((a + b) / 2) @ turn)


def half_ball(m, part, at, r=0.075):
    """Its eye looks along +X, the round side the other way."""
    dome = [(r * math.sin(rad(a)), -r * math.cos(rad(a))) for a in range(0, 91, 15)]
    m.turned(part, "iron", dome + [(r * 0.97, 0.006), (r * 0.80, 0.008), (r * 0.72, 0.002), (r * 0.30, 0.000), (r * 0.26, 0.008), (0, 0.008)], at @ ALONG_X, 20)
    eye = [at @ Vector((0.052 + 0.040 * math.cos(a), 0.020 * math.sin(a), 0)) for a in (i * math.tau / 12 for i in range(13))]
    m.pipe(part, "dark_steel", eye, 0.0098, 7, caps=False)


def cannon():
    m = Machine(); g = "grape"
    # the horn: a sleeve of iron plate on the mouth, its rim hammered over
    horn = [(0.077, 0.420), (0.104, 0.424), (0.110, 0.430), (0.110, 0.446), (0.1045, 0.452), (0.1045, 0.532), (0.108, 0.556), (0.121, 0.588), (0.145, 0.622), (0.171, 0.648), (0.180, 0.654), (0.183, 0.662), (0.178, 0.669), (0.168, 0.667), (0.138, 0.638),
            (0.110, 0.604), (0.088, 0.570), (0.072, 0.545), (0.061, 0.534)]
    m.turned(g, "dark_steel", horn, None, 30)
    for r, y in ((0.1045, 0.470), (0.1045, 0.520)): m.turned(g, "bronze", [(r, y - 0.009), (r + 0.0052, y - 0.006), (r + 0.0052, y + 0.006), (r, y + 0.009)], None, 34)
    for i in range(10): a = i * math.tau / 10 + 0.2; m.bolt(g, (0.1040 * math.cos(a), 0.495, 0.1040 * math.sin(a)), (math.cos(a), 0, math.sin(a)), 0.0058, "bronze")
    for i in range(12): a = i * math.tau / 12; m.bolt(g, (0.1335 * math.cos(a), 0.604, 0.1335 * math.sin(a)), (math.cos(a) * 0.8, -0.6, math.sin(a) * 0.8), 0.0046, "steel")
    # a tray with the next loads, strapped on top
    tray = LEFT @ T((0, 0.150, 0.104)); w, l, h = 0.075, 0.100, 0.044
    m.block(g, "wood_old", tray @ Vector((0, 0, 0.004)), (w * 2, l * 2, 0.008), 0.0015, 1, LEFT)
    for s in (-1, 1):
        m.block(g, "wood_old", tray @ Vector((s * w, 0, h * 0.5)), (0.010, l * 2 + 0.008, h), 0.002, 1, LEFT); m.block(g, "wood_old", tray @ Vector((0, s * l, h * 0.5)), (w * 2, 0.010, h * 0.9), 0.002, 1, LEFT)
        for t in (-0.055, 0.055): m.block(g, "dark_steel", tray @ Vector((s * (w + 0.0055), t, h * 0.42)), (0.0022, 0.018, h * 0.9), 0, 1, LEFT); m.bolt(g, tray @ Vector((s * (w + 0.006), t, h * 0.62)), LEFT.to_3x3() @ Vector((s, 0, 0)), 0.0036)
    for t in (0.095, 0.205): m.turned(g, "tape", [(0.0905, t - 0.010), (0.0945, t - 0.009), (0.0945, t + 0.009), (0.0905, t + 0.010)], None, 28)
    r = 0.0225
    for i in range(3):
        for j in range(4): sphere(m, g, "iron", tray @ Vector(((i - 1) * 0.0465, (j - 1.5) * 0.0480, 0.008 + r)), r)
    for i in range(2):
        for j in range(3): sphere(m, g, "iron", tray @ Vector(((i - 0.5) * 0.0465, (j - 1) * 0.0480, 0.008 + r * 2.45)), r)
    # chain shot: a collar with a fork that leads the chain, a cradle for the ball that stays outside
    c = "chainshot"
    m.turned(c, "dark_steel", [(0.099, 0.488), (0.112, 0.490), (0.116, 0.496), (0.116, 0.526), (0.111, 0.532), (0.088, 0.5335)], None, 34)
    for i in range(8): a = i * math.tau / 8 + 0.35; m.bolt(c, (0.115 * math.cos(a), 0.511, 0.115 * math.sin(a)), (math.cos(a), 0, math.sin(a)), 0.0056, "bronze")
    fork = LEFT @ T((0, 0.511, 0.112))
    for s in (-1, 1): m.pipe(c, "dark_steel", [fork @ Vector(p) for p in ((s * 0.020, 0, 0), (s * 0.027, 0, 0.030), (s * 0.034, 0, 0.056))], [0.0100, 0.0088, 0.0064], 9)
    cradle = LEFT @ T((0, 0.085, 0.108))
    m.turned(c, "dark_steel", [(0.030, -0.006), (0.056, -0.004), (0.064, 0.008), (0.071, 0.030), (0.066, 0.031), (0.058, 0.012), (0.030, 0.004)], cradle @ UP, 22)
    for t in (0.052, 0.118): m.turned(c, "dark_steel", [(0.0905, t - 0.009), (0.0955, t - 0.008), (0.0955, t + 0.008), (0.0905, t + 0.009)], None, 28)
    # what flies away with the shot
    p = "loaded"
    half_ball(m, p, cradle @ T((0, 0, 0.062)) @ R(rad(90), 4, "Z") @ R(rad(-24), 4, "Y"), 0.058)
    half_ball(m, p, T((0, 0.530, 0)) @ R(rad(90), 4, "Z"), 0.056)
    lay = lambda x, y, z: LEFT @ Vector((x, y, z))
    chain(m, p, fillet([lay(0, 0.170, 0.196), lay(-0.030, 0.225, 0.150), lay(-0.098, 0.300, 0.072), lay(-0.092, 0.400, 0.078), lay(-0.030, 0.480, 0.134), lay(0, 0.520, 0.148), lay(0, 0.580, 0.120), lay(0, 0.592, 0.040)], 0.05, 4, False))
    return m.finish()


def chainshot():
    m = Machine(); c = "chainshot"
    half_ball(m, c, T((-0.65, 0, 0))); half_ball(m, c, T((0.65, 0, 0)) @ R(math.pi, 4, "Z")); chain(m, c, [(-0.575, 0, 0), (0.575, 0, 0)], LINK)
    return m.finish()


def half(): m = Machine(); half_ball(m, "half_ball", Matrix.Identity(4)); return m.finish()
def one_link(): m = Machine(); link(m, "link", Matrix.Identity(4)); return m.finish()


# ---------------------------------------------------------------- disc launcher
def puck(m, part, at, fine=30):
    """The charge in the middle of a blade."""
    m.turned(part, "barrel_red", [(0.0, 0.002), (0.046, 0.002), (0.049, 0.005), (0.049, 0.014), (0.045, 0.019), (0.024, 0.020), (0.022, 0.017), (0, 0.017)], at @ UP, fine)
    m.turned(part, "saw_white", [(0.0492, 0.0072), (0.0497, 0.0078), (0.0497, 0.0112), (0.0492, 0.0118)], at @ UP, fine)
    for i in range(3): a = i * math.tau / 3; m.bolt(part, at @ Vector((0.035 * math.cos(a), 0.035 * math.sin(a), 0.0190)), (0, 0, 1), 0.0040, "chrome")
    m.turned(part, "dark_steel", [(0.0175, 0.016), (0.0175, 0.022), (0.0140, 0.024), (0.0125, 0.020)], at @ UP, fine * 2 // 3)


def disc_mods():
    m = Machine(); z = SEAT[2]; g = "guided"
    # the pilot: a case on the left rail with an eye in front, a green window behind and a whip
    x = -0.128; box = (x, 0.150, z + 0.066)
    m.block(g, "case_teal", box, (0.062, 0.118, 0.054), 0.010, 3)
    m.block(g, "cast_grey", (x, 0.150, z + 0.036), (0.046, 0.092, 0.012), 0.003, 1)
    for y in (0.112, 0.188):
        m.block(g, "dark_steel", (x, y, z + 0.022), (0.040, 0.016, 0.040), 0.003, 1); m.bolt(g, (x - 0.0195, y, z + 0.026), (-1, 0, 0), 0.0042)
    eye = T((x - 0.004, 0.205, z + 0.070))
    m.turned(g, "dark_steel", [(0.0225, 0), (0.0235, 0.004), (0.0235, 0.030), (0.0265, 0.034), (0.0265, 0.048), (0.0225, 0.049), (0.0215, 0.040)], eye, 26)
    m.turned(g, "lens", [(0.0218, 0.038), (0.0170, 0.043), (0.0090, 0.0465), (0, 0.0475)], eye, 22)
    m.turned(g, "saw_orange", [(0.0266, 0.036), (0.0273, 0.037), (0.0273, 0.043), (0.0266, 0.044)], eye, 26)
    back = T((x, 0.0905, z + 0.068)) @ R(math.pi, 4, "Z")
    m.turned(g, "dark_steel", [(0.0165, -0.001), (0.0215, 0.000), (0.0215, 0.005), (0.0165, 0.006), (0.0160, 0.002), (0, 0.002)], back, 24)
    for i in range(3): m.block(g, "tape", (x + 0.0315, 0.130 + i * 0.014, z + 0.066), (0.003, 0.006, 0.030), 0.001, 1)
    whip = Vector((x - 0.018, 0.176, z + 0.092))
    m.turned(g, "rubber_grip", [(0.0085, 0), (0.0095, 0.004), (0.0070, 0.016), (0.0040, 0.022), (0, 0.022)], T(whip) @ UP, 14)
    coil = [whip + Vector((0.0056 * math.cos(i * 0.9), 0.0056 * math.sin(i * 0.9), 0.020 + i * 0.0010)) for i in range(29)]
    m.pipe(g, "chrome", coil, 0.0012, 5)
    m.pipe(g, "dark_steel", [whip + Vector(p) for p in ((0, 0, 0.046), (-0.004, -0.014, 0.110), (-0.012, -0.040, 0.178), (-0.024, -0.078, 0.240))], [0.0024, 0.0020, 0.0016, 0.0013], 7)
    sphere(m, g, "saw_orange", whip + Vector((-0.024, -0.078, 0.243)), 0.0062, 12, 7)
    m.pipe(g, "rubber_grip", [(x + 0.028, 0.096, z + 0.050), (x + 0.050, 0.060, z + 0.046), (x + 0.062, 0.010, z + 0.040), (-0.064, -0.034, 0.052)], 0.0042, 9, 0.02, 4)
    m.turned("glow", "signal_green", [(0.0156, 0.0025), (0.0120, 0.0046), (0, 0.0054)], back, 20)
    # charges: a red drum in the place of the open cage, three spare ones in a clip on the left rail
    b = "blasting"; drum = T((0, SEAT[1], 0)) @ UP
    m.turned(b, "barrel_red", [(0.1195, -0.066), (0.1235, -0.062), (0.1235, 0.018), (0.1195, 0.022), (0.110, 0.0225)], drum, 36)
    for h in (-0.050, 0.008): m.turned(b, "dark_steel", [(0.1236, h - 0.005), (0.1262, h - 0.003), (0.1262, h + 0.003), (0.1236, h + 0.005)], drum, 36)
    m.turned(b, "saw_white", [(0.1237, -0.036), (0.1243, -0.035), (0.1243, -0.007), (0.1237, -0.006)], drum, 36)
    for i in range(24):
        a = i * math.tau / 24; turn = T((0, SEAT[1], -0.021)) @ R(a, 4, "Z") @ T((0.1243, 0, 0))
        m.plate(b, "tape", [(-0.0105, -0.014), (0.0015, -0.014), (0.0105, 0.014), (-0.0015, 0.014)], -0.0004, 0.0006, 0, 1, (), turn)
    clip = T((-0.128, 0.150, z + 0.040))
    m.block(b, "dark_steel", clip @ Vector((0, 0, 0.002)), (0.052, 0.150, 0.008), 0.002, 1)
    for i in range(3):
        at = clip @ T((0, -0.048 + i * 0.048, 0.050)) @ R(rad(74), 4, "X")
        puck(m, b, at @ T((0, 0, -0.010)), 18)
        m.turned(b, "dynamite", [(0.0130, 0.019), (0.0100, 0.0262), (0, 0.0285)], at @ T((0, 0, -0.010)) @ UP, 10)
    for s in (-1, 1): m.pipe(b, "chrome", [clip @ Vector(p) for p in ((s * 0.026, -0.076, 0.004), (s * 0.026, -0.076, 0.034), (s * 0.026, 0.074, 0.034), (s * 0.026, 0.074, 0.004))], 0.0030, 8, 0.012, 3)
    puck(m, "insert", T(SEAT)); m.turned("insert", "dynamite", [(0.0130, 0.019), (0.0100, 0.0262), (0, 0.0285)], T(SEAT) @ UP, 14)
    return m.finish()


def charge(): m = Machine(); puck(m, "puck", Matrix.Identity(4)); return m.finish()


# ---------------------------------------------------------------- winch
def winch_mods():
    m = Machine(); t = "twin"
    # the second reel on the left cheek, its hook beside it
    reel = T((-0.058, -0.080, 0.006)) @ R(rad(90), 4, "Z")
    m.turned(t, "dark_steel", [(0.012, 0.008), (0.050, 0.008), (0.052, 0.011), (0.050, 0.014), (0.024, 0.015), (0.024, 0.036), (0.050, 0.037), (0.052, 0.040), (0.050, 0.043), (0.014, 0.044), (0.012, 0.050), (0, 0.051)], reel, 30)
    for layer, count in ((0.030, 4), (0.037, 4)):
        for i in range(count): y = 0.0185 + i * 0.0048; m.turned(t, "cable", [(layer - 0.003, y - 0.0024), (layer + 0.0016, y), (layer - 0.003, y + 0.0024)], reel, 26)
    for a in range(5): m.turned(t, "saw_orange", [(0, 0), (0.0052, 0), (0.0052, 0.002), (0, 0.002)], reel @ T((0.036 * math.cos(a * 1.257), 0.0425, 0.036 * math.sin(a * 1.257))), 8)
    for y in (0.070, 0.170):
        m.block(t, "dark_steel", (-0.066, y, 0.018), (0.020, 0.018, 0.022), 0.003, 1); m.turned(t, "rubber_grip", [(0.0130, -0.009), (0.0205, -0.009), (0.0205, 0.009), (0.0130, 0.009), (0.0130, -0.009)], T((-0.088, y, 0.018)), 16)
    m.pipe(t, "cable", [(-0.084, -0.052, 0.040), (-0.086, 0.000, 0.034), (-0.088, 0.060, 0.018)], 0.0034, 7, 0.02, 3)
    grapnel(m, "spare", T((-0.088, 0.196, 0.018)))
    # a harness: belts from the frame to the shoulders, an eye plate, a guide wheel at the mouth
    c = "climb"
    for s in (-1, 1):
        belt = fillet([(s * 0.054, -0.196, 0.040), (s * 0.090, -0.250, 0.062), (s * 0.150, -0.330, 0.040), (s * 0.215, -0.420, -0.060), (s * 0.250, -0.470, -0.200)], 0.06, 5, False)
        for a, b in zip(belt, belt[1:]):
            way = (b - a).normalized(); up = Vector((s * 0.5, -0.2, 1)); up = (up - way * up.dot(way)).normalized(); turn = Matrix((way.cross(up), way, up)).transposed().to_4x4()
            m.block(c, "saw_orange", (a + b) / 2, (0.034, (b - a).length + 0.004, 0.0042), 0, 1, turn); m.block(c, "saw_white", Vector((a + b) / 2) + up * 0.0024, (0.006, (b - a).length + 0.004, 0.0008), 0, 1, turn)
        torus(m, c, "chrome", (s * 0.060, -0.198, 0.040), 0.021, 0.0048, 9, 18, ((0.5 * s, -0.86, 0), (0, 0, 1)))
        m.block(c, "dark_steel", (s * 0.094, -0.256, 0.063), (0.044, 0.022, 0.014), 0.003, 1, R(rad(-38 * s), 4, "Z"))
        m.block(c, "chrome", (s * 0.094, -0.256, 0.0715), (0.026, 0.010, 0.004), 0.001, 1, R(rad(-38 * s), 4, "Z"))
        m.plate(c, "saw_orange", fillet([(0.236, 0.040), (0.300, 0.034), (0.352, 0.052), (0.352, 0.104), (0.330, 0.122), (0.236, 0.098)], 0.012), s * 0.043 - 0.003, s * 0.043 + 0.003, 0.0015, 1, [circle(0.296, 0.070, 0.011, 14)])
        m.bolt(c, (s * 0.046, 0.334, 0.104), (s, 0, 0), 0.0056, "chrome"); m.bolt(c, (s * 0.046, 0.250, 0.076), (s, 0, 0), 0.0044)
    wheel = T((0, 0.334, 0.104)) @ R(rad(-90), 4, "Z")
    m.turned(c, "cast_grey", [(0, -0.013), (0.021, -0.013), (0.022, -0.011), (0.0145, -0.002), (0.0145, 0.002), (0.022, 0.011), (0.021, 0.013), (0, 0.013)], wheel, 24)
    m.pipe(c, "chrome", [(-0.044, 0.334, 0.104), (0.044, 0.334, 0.104)], 0.0050, 10)
    m.turned(c, "saw_orange", [(0.0382, 0.196), (0.0402, 0.198), (0.0402, 0.240), (0.0382, 0.242)], T((0, 0, 0.052)), 28)
    return m.finish()


def tackle():
    """Hangs in the middle of a rope between two hooks and winds it up from both sides."""
    m = Machine(); b = "tackle"
    cheek = fillet([(-0.150, -0.018), (-0.080, -0.062), (0.080, -0.062), (0.150, -0.018), (0.150, 0.018), (0.080, 0.062), (-0.080, 0.062), (-0.150, 0.018)], 0.026)
    for s in (-1, 1):
        m.plate(b, "case_yellow", cheek, s * 0.040, s * 0.050, 0.003, 2, [circle(-0.066, 0, 0.017, 14), circle(0.066, 0, 0.017, 14)])
        m.turned(b, "dark_steel", [(0.030, 0), (0.030, 0.006), (0.024, 0.010), (0, 0.010)], T((s * 0.050, 0, 0)) @ R(rad(-90 * s), 4, "Z"), 22)
        for y in (-0.122, 0.122): m.bolt(b, (s * 0.050, y, 0), (s, 0, 0), 0.0062, "chrome")
    m.turned(b, "cast_grey", [(0, 0), (0.036, 0), (0.040, 0.004), (0.040, 0.048), (0.034, 0.056), (0, 0.058)], T((0.052, 0, 0)) @ R(rad(-90), 4, "Z"), 26)
    m.turned("drum", "dark_steel", [(0.010, -0.037), (0.052, -0.037), (0.052, -0.032), (0.030, -0.031), (0.030, 0.031), (0.052, 0.032), (0.052, 0.037), (0.010, 0.037)], R(rad(90), 4, "Z"), 28)
    for i in range(7): y = -0.027 + i * 0.009; m.turned("drum", "cable", [(0.028, y - 0.0045), (0.0385, y), (0.028, y + 0.0045)], R(rad(90), 4, "Z"), 24)
    for a in range(4):
        for s in (-1, 1): m.turned("drum", "saw_orange", [(0, 0), (0.006, 0), (0.006, 0.002), (0, 0.002)], T((s * 0.037, 0.041 * math.cos(a * 1.571), 0.041 * math.sin(a * 1.571))) @ R(rad(-90 * s), 4, "Z"), 8)
    for s in (-1, 1): m.pipe(b, "steel", [(-0.046, s * 0.122, 0), (0.046, s * 0.122, 0)], 0.0080, 12); m.pipe(b, "cable", [(0, s * 0.030, 0.034), (0, s * 0.110, 0.008), (0, s * 0.168, 0)], 0.0052, 8, 0.03, 3)
    m.turned(b, "dynamite", [(0.011, 0), (0.010, 0.008), (0, 0.011)], T((-0.020, 0.0, 0.0625)) @ UP, 14)
    m.block(b, "dark_steel", (0, 0, 0.0585), (0.084, 0.062, 0.010), 0.003, 1)
    return m.finish()


THINGS = {"cannon/mods": cannon, "cannon/chainshot": chainshot, "cannon/half_ball": half, "cannon/link": one_link, "disc/mods": disc_mods, "disc/puck": charge, "winch/mods": winch_mods, "winch/tackle": tackle}
# A part that moves or goes away by itself, under the modification it belongs to
UNDER = {"loaded": "chainshot", "glow": "guided", "insert": "blasting", "spare": "twin"}
PIVOTS = {"insert": SEAT}

if __name__ == "__main__":
    out, wanted = sys.argv[1], sys.argv[2:]
    for path, make in THINGS.items():
        if wanted and path not in wanted: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        objs = make()
        for ob in objs:
            if ob.modifiers:  # colours are baked on the mesh as it is without its modifiers
                bpy.context.view_layer.update(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); ob.modifiers.clear(); ob.data = me
        own = {ob.name: ob for ob in objs}
        for ob in objs:  # each modification is seen without the others, so they must not darken each other
            for other in objs: other.hide_render = other not in (ob, own.get(UNDER.get(ob.name)), *(o for o in objs if UNDER.get(o.name) == ob.name))
            bake_ao([ob], 48, 0.12)
        for ob in objs:
            if ob.name in PIVOTS: pivot(ob, PIVOTS[ob.name])
            if ob.name in UNDER: ob.parent = own[UNDER[ob.name]]
        os.makedirs(os.path.dirname(f"{out}/{path}"), exist_ok=True)
        export(f"{out}/{path}.glb", objs)
        print(path, {o.name: len(o.data.polygons) for o in objs})
