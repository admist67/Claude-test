"""The disc launcher and its discs, the barrel, the can of powder and the match that lights it:
python throwers.py OUT_DIR [name ...]        +Y forward, +Z up, +X to the right."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
from mathutils import Matrix, Vector
from kit import bake_ao, export, TILE
from smooth import Machine, fillet, pivot
from glove import glove
from power_tools import R, T, circle, frame, rad, slot, toward

FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../ui/fonts/head_cyrillic.woff")
UP = R(rad(90), 4, "X")      # turned parts stand up: their +Y becomes +Z
FLAT = Matrix(((0, 1, 0, 0), (0, 0, 1, 0), (1, 0, 0, 0), (0, 0, 0, 1)))   # plates lie down: (x, y) outlines, thickness goes up


# ---------------------------------------------------------------- disc
BLADE = 0.115


def blade(m, part, at, r=BLADE, teeth=24, plain=False):
    """A circular saw blade that lies flat: hooked teeth, hard tips, slots against the heat, painted ring."""
    line = []; shape = [(0.0, 1.0), (0.03, 0.93), (0.12, 0.868), (0.26, 0.858), (0.40, 0.890), (0.58, 0.945), (0.86, 0.982)]
    if plain: shape = [(0.0, 1.0), (0.06, 0.87), (0.36, 0.87)]
    for i in range(teeth):
        for f, k in shape: a = (i + f) * math.tau / teeth; line.append((r * k * math.cos(a), r * k * math.sin(a)))
    holes = [] if plain else [circle(0, 0, r * 0.105, 16)]
    if not plain:
        for i in range(4):  # slits that end in a round hole
            a = i * math.tau / 4 + 0.35; c, s = math.cos(a), math.sin(a)
            slit = [(0.625, -0.016), (0.655, -0.044), (0.715, -0.044), (0.745, -0.014), (0.830, -0.014), (0.830, 0.014), (0.745, 0.014), (0.715, 0.044), (0.655, 0.044), (0.625, 0.016)]
            holes.append([(r * (p * c - q * s), r * (p * s + q * c)) for p, q in slit])
    m.plate(part, "blade", line, -0.0012, 0.0012, 0, 1, holes, at @ FLAT)
    if plain:
        m.turned(part, "saw_orange", [(r * 0.42, 0.0016), (r * 0.62, 0.0016)], at @ UP, 24); return
    for i in range(teeth):
        a = (i + 0.035) * math.tau / teeth
        m.block(part, "dark_steel", (0, 0, 0), (0.0042, 0.0105, 0.0044), 0.0006, 1, at @ R(a, 4, "Z") @ T((r * 0.957, 0, 0)) @ R(rad(80), 4, "Z"))
    for s in (1, -1):
        side = at @ (Matrix.Identity(4) if s > 0 else R(math.pi, 4, "X")) @ UP
        m.turned(part, "saw_orange", [(r * 0.36, 0.00125), (r * 0.365, 0.0017), (r * 0.595, 0.0017), (r * 0.60, 0.00125)], side, 40)
        m.turned(part, "dark_steel", [(r * 0.105, 0.0012), (r * 0.105, 0.0024), (r * 0.20, 0.0024), (r * 0.215, 0.0012)], side, 28)


def disc(): m = Machine(); blade(m, "disc", Matrix.Identity(4), 0.13); return m.finish()


# ---------------------------------------------------------------- launcher
SEAT = (0.0, 0.170, 0.058)   # where the loaded disc turns
WHEEL = (0.066, 0.032, 0.058)
DIAL = T((-0.004, -0.136, 0.094)) @ R(rad(52), 4, "X")


def stripes(m, part, x, y0, y1, z0, z1, side, step=0.022):
    """Yellow plate with black slanted bars on a side of something."""
    m.plate(part, "case_yellow", [(y0, z0), (y1, z0), (y1, z1), (y0, z1)], x - 0.0008, x + 0.0008, 0, 1)
    h = z1 - z0; y = y0 + 0.004
    while y + step * 0.5 + h * 0.6 < y1:
        m.plate(part, "tape", [(y, z0), (y + step * 0.5, z0), (y + step * 0.5 + h * 0.6, z1), (y + h * 0.6, z1)], x + side * 0.0012 - 0.0005, x + side * 0.0012 + 0.0005, 0, 1); y += step


def launcher():
    m = Machine(); b = "body"; z = SEAT[2]
    # floor under the disc, with holes so that it weighs less
    floor = fillet([(-0.108, 0.030), (0.108, 0.030), (0.108, 0.330), (0.070, 0.352), (-0.070, 0.352), (-0.108, 0.330)], 0.014)
    m.plate(b, "cast_grey", floor, 0.026, 0.034, 0.002, 1, [circle(0.0, SEAT[1], 0.052, 28), circle(-0.062, 0.300, 0.017, 16), circle(0.062, 0.300, 0.017, 16), slot(-0.026, 0.026, 0.302, 0.014)], FLAT)
    for s in (-1, 1):
        # rail: a channel that holds the rim of the disc, with a painted guard outside
        x = s * 0.128
        m.plate(b, "dark_steel", fillet([(-0.030, z - 0.034), (0.352, z - 0.034), (0.366, z - 0.018), (0.366, z + 0.018), (0.352, z + 0.030), (-0.030, z + 0.030)], 0.008), x - 0.005, x + 0.005, 0.002, 1)
        for lip in (-0.013, 0.013): m.block(b, "chrome", (s * 0.1185, 0.176, z + lip), (0.012, 0.352, 0.004), 0.0012, 1)
        windows = [slot(y, y + 0.034, z - 0.001, 0.0115) for y in (0.028, 0.094, 0.160, 0.226)]
        m.plate(b, "case_lime", fillet([(-0.044, z - 0.040), (0.290, z - 0.040), (0.306, z - 0.022), (0.306, z + 0.026), (0.290, z + 0.037), (0.010, z + 0.037), (-0.044, z + 0.024)], 0.010), x + s * 0.0045, x + s * 0.0125, 0.0028, 2, windows)
        stripes(m, b, x + s * 0.0054, 0.309, 0.360, z - 0.015, z + 0.015, s, 0.017)
        for y, h in ((-0.026, z - 0.020), (0.004, z + 0.022), (0.292, z + 0.022), (0.292, z - 0.026)): m.bolt(b, (x + s * 0.0122, y, h), (s, 0, 0), 0.0042)
        # rubber nose with a roller
        m.plate(b, "rubber_grip", fillet([(0.350, z - 0.038), (0.392, z - 0.024), (0.396, z + 0.020), (0.380, z + 0.034), (0.350, z + 0.034)], 0.012), x - 0.0125, x + 0.0125, 0.005, 2)
        m.turned(b, "chrome", [(0, -0.016), (0.0095, -0.016), (0.0095, 0.016), (0, 0.016)], T((s * 0.1105, 0.368, z)) @ UP, 18)
        m.turned(b, "steel", [(0, 0), (0.0062, 0), (0.0062, 0.003), (0, 0.004)], T((x + s * 0.0122, 0.372, z)) @ R(rad(-90 * s), 4, "Z"), 6)
    # cage below with the discs to come
    for i in range(5): blade(m, b, T((0, SEAT[1], 0.010 - i * 0.0155)) @ R(i * 0.37, 4, "Z"), 0.108, 20, True)
    m.turned(b, "case_lime", [(0, -0.082), (0.084, -0.082), (0.112, -0.080), (0.118, -0.075), (0.118, -0.068), (0.112, -0.064), (0, -0.064)], T((0, SEAT[1], 0)) @ UP, 44)
    m.turned(b, "dark_steel", [(0, -0.094), (0.020, -0.094), (0.026, -0.088), (0.030, -0.080), (0, -0.080)], T((0, SEAT[1], 0)) @ UP, 24)
    for i in range(6):
        a = rad(30 + 60 * i); m.pipe(b, "steel", [(0.1155 * math.cos(a), SEAT[1] + 0.1155 * math.sin(a), -0.076), (0.1155 * math.cos(a), SEAT[1] + 0.1155 * math.sin(a), 0.030)], 0.0042, 10)
        m.turned(b, "chrome", [(0, -0.088), (0.0068, -0.088), (0.0068, -0.081), (0, -0.081)], T((0.106 * math.cos(a), SEAT[1] + 0.106 * math.sin(a), 0)) @ UP, 6)
    coil = [(0.016 * math.cos(i * 0.5), SEAT[1] + 0.016 * math.sin(i * 0.5), -0.064 + i * 0.00042) for i in range(26)]
    m.pipe(b, "chrome", coil, 0.0018, 6)
    # motor: a flat drum with fins, the wheel beside it whips the disc out
    drum = T((-0.012, -0.050, 0.0)) @ UP
    m.turned(b, "cast_grey", [(0, -0.010), (0.070, -0.010), (0.076, -0.004), (0.076, 0.046), (0, 0.046)], drum, 40)
    for i in range(5): m.turned(b, "cast_grey", [(0.074, i * 0.0095), (0.0815, 0.0008 + i * 0.0095), (0.0815, 0.0034 + i * 0.0095), (0.074, 0.0042 + i * 0.0095)], drum, 40)
    m.turned(b, "case_lime", [(0.077, 0.044), (0.080, 0.049), (0.080, 0.064), (0.072, 0.077), (0.052, 0.083), (0.030, 0.0845), (0.027, 0.080), (0, 0.080)], drum, 44)
    for i in range(14):
        a = i * math.tau / 14; m.block(b, "tape", (-0.012 + 0.053 * math.cos(a), -0.050 + 0.053 * math.sin(a), 0.0815), (0.024, 0.0055, 0.005), 0.0018, 1, R(a, 4, "Z") @ R(rad(11), 4, "Y"))
    m.turned(b, "chrome", [(0, 0.080), (0.013, 0.080), (0.013, 0.087), (0.010, 0.0895), (0, 0.0895)], drum, 6)
    for i in range(4): a = rad(45 + 90 * i); m.bolt(b, (-0.012 + 0.0785 * math.cos(a), -0.050 + 0.0785 * math.sin(a), 0.052), (math.cos(a), math.sin(a), 0), 0.0036)
    m.plate(b, "cast_grey", fillet([(-0.118, -0.036), (0.118, -0.036), (0.118, 0.046), (-0.118, 0.046)], 0.012), 0.020, 0.034, 0.003, 1, (), FLAT)
    wheel = T(WHEEL) @ UP
    m.turned("wheel", "rubber_grip", [(0.024, -0.0085), (0.031, -0.0085), (0.0335, -0.005), (0.0335, 0.005), (0.031, 0.0085), (0.024, 0.0085)], wheel, 30)
    m.turned("wheel", "case_yellow", [(0, -0.007), (0.0245, -0.007), (0.0245, 0.007), (0.018, 0.010), (0, 0.010)], wheel, 30)
    for i in range(5): a = i * math.tau / 5; m.turned("wheel", "tape", [(0, 0), (0.0042, 0), (0.0042, 0.0006), (0, 0.0006)], T(WHEEL) @ T((0.0135 * math.cos(a), 0.0135 * math.sin(a), 0.0100)) @ UP, 10)
    m.turned(b, "chrome", [(0, 0.010), (0.0062, 0.010), (0.0062, 0.0155), (0, 0.0165)], wheel, 6)
    # receiver, stock and grip
    m.plate(b, "case_lime", fillet([(-0.250, -0.022), (-0.150, -0.044), (0.020, -0.044), (0.030, 0.018), (-0.100, 0.052), (-0.196, 0.058), (-0.250, 0.040)], [0.014, 0.02, 0.012, 0.01, 0.03, 0.03, 0.018]), -0.036, 0.036, 0.012, 3)
    m.plate(b, "tape", fillet([(-0.236, -0.004), (-0.112, -0.012), (-0.106, 0.014), (-0.200, 0.030), (-0.236, 0.024)], 0.008), -0.0385, 0.0385, 0.003, 2)
    for s in (-1, 1):
        for i in range(5): m.block(b, "cast_grey", (s * 0.0385, -0.218 + i * 0.017, 0.010 - i * 0.0004), (0.003, 0.006, 0.019), 0.001, 1, R(rad(-10), 4, "X"))
        for y, h in ((-0.236, 0.036), (-0.140, -0.034), (0.008, -0.034)): m.bolt(b, (s * 0.0352, y, h), (s, 0, 0), 0.0038)
    m.pipe(b, "dark_steel", [(0, -0.240, 0.026), (0, -0.300, 0.030), (0, -0.372, 0.012)], 0.0115, 14, 0.03, 5); m.pipe(b, "dark_steel", [(0, -0.240, -0.008), (0, -0.300, -0.030), (0, -0.372, -0.072)], 0.0095, 14, 0.03, 5)
    m.plate(b, "rubber_grip", fillet([(-0.394, -0.100), (-0.366, -0.100), (-0.362, 0.040), (-0.386, 0.046)], 0.010), -0.024, 0.024, 0.008, 3)
    m.pipe(b, "rubber_grip", [(0, -0.166, -0.038), (0, -0.184, -0.092), (0, -0.196, -0.142)], [0.0200, 0.0185, 0.0205], 14, flat=0.85)
    m.plate(b, "tape", fillet([(-0.222, -0.150), (-0.172, -0.140), (-0.172, -0.154), (-0.222, -0.164)], 0.004), -0.018, 0.018, 0.003, 1)
    m.pipe(b, "tape", [(0, -0.146, -0.044), (0, -0.104, -0.050), (0, -0.104, -0.086), (0, -0.170, -0.098)], 0.0042, 8, 0.016, 4)
    m.plate(b, "saw_orange", fillet([(-0.144, -0.046), (-0.130, -0.046), (-0.122, -0.076), (-0.130, -0.080)], 0.004), -0.0045, 0.0045, 0.0015, 1)
    # handle on the left rail
    m.plate(b, "cast_grey", fillet([(0.098, z - 0.024), (0.146, z - 0.024), (0.146, z + 0.016), (0.098, z + 0.016)], 0.010), -0.156, -0.138, 0.004, 2)
    m.pipe(b, "dark_steel", [(-0.150, 0.122, z - 0.004), (-0.176, 0.122, z - 0.008)], 0.0095, 14)
    m.pipe(b, "rubber_grip", [(-0.170, 0.122, z - 0.007), (-0.181, 0.122, z - 0.0085), (-0.187, 0.122, z - 0.009), (-0.282, 0.122, z - 0.022), (-0.289, 0.122, z - 0.023), (-0.299, 0.122, z - 0.0245)], [0.0215, 0.0215, 0.0155, 0.0165, 0.0215, 0.0175], 16)
    # bottle with air, its hose and the gauge that looks at the shooter
    bottle = T((0.078, -0.330, -0.012))
    m.turned(b, "saw_white", [(0, 0), (0.016, 0.001), (0.028, 0.008), (0.034, 0.022), (0.034, 0.178), (0.030, 0.196), (0.018, 0.208), (0.013, 0.210), (0.013, 0.222), (0, 0.222)], bottle, 32)
    m.turned(b, "case_yellow", [(0.0342, 0.140), (0.0350, 0.141), (0.0350, 0.166), (0.0342, 0.167)], bottle, 32)
    m.turned(b, "tape", [(0.0342, 0.050), (0.0348, 0.051), (0.0348, 0.056), (0.0342, 0.057)], bottle, 32)
    m.turned(b, "chrome", [(0.0130, 0.212), (0.0175, 0.213), (0.0175, 0.234), (0.010, 0.238), (0, 0.238)], bottle, 8)
    m.turned(b, "dynamite", [(0, 0), (0.0135, 0), (0.0145, 0.004), (0.0125, 0.011), (0, 0.012)], T((0.078, -0.103, 0.004)) @ UP, 10)
    for y in (-0.286, -0.176):
        ring = [(0.078 + 0.0365 * math.cos(a), y, -0.012 + 0.0365 * math.sin(a)) for a in [i * math.tau / 28 for i in range(29)]]
        m.pipe(b, "dark_steel", ring, 0.0036, 8, caps=False); m.block(b, "dark_steel", (0.040, y, -0.008), (0.016, 0.012, 0.018), 0.003)
    m.pipe(b, "rubber_grip", [(0.078, -0.094, -0.012), (0.080, -0.062, -0.012), (0.088, -0.050, 0.012), (0.072, -0.034, 0.024)], 0.0062, 12, 0.02, 5)
    m.pipe(b, "bronze", [(0.030, -0.180, 0.050), (0.030, -0.172, 0.076), (0.012, -0.140, 0.082)], 0.0040, 10, 0.014, 5)
    m.turned(b, "dark_steel", [(0, -0.016), (0.022, -0.016), (0.0275, -0.010), (0.0275, 0.002), (0, 0.002)], DIAL @ UP, 32)
    m.turned(b, "chrome", [(0.0265, -0.002), (0.0300, -0.002), (0.0300, 0.0045), (0.0262, 0.0055), (0.0252, 0.0025)], DIAL @ UP, 36)
    m.turned(b, "saw_white", [(0, 0.0024), (0.0256, 0.0024)], DIAL @ UP, 32)
    for i in range(11):
        a = rad(-130 + 26 * i); long = i % 5 == 0
        m.block(b, "dynamite" if i > 7 else "tape", (0, 0, 0), (0.0016 if long else 0.0011, 0.0060 if long else 0.0040, 0.0005), 0, 1, DIAL @ R(-a, 4, "Z") @ T((0, 0.0205, 0.0027)))
    m.pipe(b, "dark_steel", [(-0.004, -0.128, 0.086), (-0.004, -0.120, 0.050)], 0.0075, 12)
    m.plate("needle", "dynamite", [(-0.0014, -0.005), (0.0014, -0.005), (0.0005, 0.0185), (-0.0005, 0.0185)], 0.0032, 0.0040, 0, 1, (), DIAL @ FLAT)
    m.turned("needle", "tape", [(0, 0.0032), (0.0034, 0.0032), (0.0030, 0.0052), (0, 0.0054)], DIAL @ UP, 14)
    # sights
    for s in (-1, 1): m.plate(b, "dark_steel", fillet([(0.328, z + 0.026), (0.350, z + 0.026), (0.346, z + 0.050), (0.336, z + 0.050)], 0.003), s * 0.128 - 0.002, s * 0.128 + 0.002, 0.0008, 1)
    m.pipe(b, "dark_steel", [(-0.128, 0.341, z + 0.047), (0.128, 0.341, z + 0.047)], 0.0032, 10); m.block(b, "saw_orange", (0, 0.341, z + 0.056), (0.004, 0.006, 0.018), 0.001, 1)
    blade(m, "disc", T(SEAT))
    objs = m.finish()
    rear = frame((0, -0.182, -0.092), (0, 0.24, 1), (0.25, -1, 0)); front = frame((-0.234, 0.122, z - 0.0155), (1, 0, 0.13), (0, 0.72, 0.70))
    return objs + glove("right", rear, 0.0185, True, toward(rear, (0.36, -0.86, -0.36))) + glove("left", front, 0.0162, False, toward(front, (-0.30, -0.84, -0.46)), 0.9)


# ---------------------------------------------------------------- barrel
TALL, WIDE = 0.62, 0.205


def wrapped(m, part, mat, outlines, r, up, lift=0.0009, turn=0.0, step=0.018):
    """Flat outlines of (along, up) pairs laid round the wall of a barrel."""
    bm = bmesh.new()
    for line in outlines:
        try: bm.faces.new([bm.verts.new((p[0], 0, p[1])) for p in line])
        except ValueError: pass
    bend(m, part, mat, bm, r, up, lift, turn, step)


def bend(m, part, mat, bm, r, up, lift, turn, step=0.018):
    lo, hi = min(v.co.x for v in bm.verts), max(v.co.x for v in bm.verts)
    s = lo + step
    while s < hi: bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(s, 0, 0), plane_no=(1, 0, 0)); s += step
    bmesh.ops.triangulate(bm, faces=bm.faces)
    uv = {v: (v.co.x, v.co.z) for v in bm.verts}
    for v in bm.verts:
        a = v.co.x / r + turn; h = v.co.z + up; v.co = (math.sin(a) * (r + lift), -math.cos(a) * (r + lift), h)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        if f.normal.dot(Vector((f.calc_center_median().x, f.calc_center_median().y, 0))) < 0: f.normal_flip()
    m._keep(part, bm, mat, None)


def words(m, part, mat, text, size, r, up, turn, lift=0.0015, font=FONT):
    curve = bpy.data.curves.new("words", "FONT"); curve.body = text; curve.size = size; curve.align_x = "CENTER"; curve.resolution_u = 2
    curve.font = bpy.data.fonts.load(font); curve.space_character = 1.06
    ob = bpy.data.objects.new("words", curve); bpy.context.collection.objects.link(ob); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob)
    bm = bmesh.new(); bm.from_mesh(me)
    for v in bm.verts: v.co = (v.co.x, 0, v.co.y)
    bend(m, part, mat, bm, r, up, lift, turn, 0.022)


FLAME = [(0.000, -0.046), (0.016, -0.043), (0.028, -0.033), (0.033, -0.018), (0.031, -0.002), (0.024, 0.012), (0.021, 0.004), (0.016, -0.001), (0.017, 0.014), (0.013, 0.030), (0.004, 0.043), (-0.006, 0.052),
         (-0.003, 0.040), (-0.006, 0.028), (-0.013, 0.018), (-0.021, 0.010), (-0.026, 0.017), (-0.027, 0.008), (-0.032, -0.004), (-0.033, -0.018), (-0.028, -0.033), (-0.016, -0.043)]
HEART = [(0.000, -0.041), (0.010, -0.038), (0.015, -0.029), (0.013, -0.018), (0.006, -0.009), (0.001, 0.003), (-0.003, -0.006), (-0.011, -0.014), (-0.015, -0.026), (-0.010, -0.038)]


def split(line):
    """An uneven outline as convex enough slices: triangles of its own."""
    from mathutils.geometry import tessellate_polygon
    pts = [Vector((p[0], p[1], 0)) for p in line]; return [[line[i] for i in tri] for tri in tessellate_polygon([pts])]


def barrel_body(m, b):
    r, h = WIDE, TALL
    wall = [(0, 0.014), (r - 0.022, 0.014), (r - 0.012, 0.006), (r - 0.003, 0.000), (r + 0.004, 0.003), (r + 0.004, 0.013), (r - 0.002, 0.019), (r, 0.030)]
    for ring in (0.205, 0.415):  # hoops pressed out of the wall, it rolls on them
        wall += [(r, ring - 0.020), (r + 0.004, ring - 0.012), (r + 0.0105, ring - 0.005), (r + 0.0105, ring + 0.005), (r + 0.004, ring + 0.012), (r, ring + 0.020)]
    wall += [(r, h - 0.030), (r - 0.002, h - 0.019), (r + 0.004, h - 0.013), (r + 0.004, h - 0.003), (r - 0.002, h), (r - 0.009, h - 0.004), (r - 0.012, h - 0.018), (r - 0.026, h - 0.020), (0, h - 0.018)]
    m.turned(b, "barrel_red", wall, UP, 40)
    for ring in (0.205, 0.415): m.turned(b, "steel_dark", [(r + 0.0104, ring - 0.0046), (r + 0.0109, ring - 0.0030), (r + 0.0109, ring + 0.0030), (r + 0.0104, ring + 0.0046)], UP, 40)  # worn to the metal
    m.turned(b, "saw_white", [(r + 0.0002, 0.248), (r + 0.0008, 0.249), (r + 0.0008, 0.371), (r + 0.0002, 0.372)], UP, 40)
    # clamp ring with its bolt
    m.turned(b, "steel", [(r + 0.0035, h - 0.016), (r + 0.0075, h - 0.012), (r + 0.0075, h - 0.004), (r + 0.001, h + 0.002), (r - 0.010, h + 0.001), (r - 0.010, h - 0.004)], UP, 40)
    m.block(b, "dark_steel", (0, -r - 0.016, h - 0.008), (0.046, 0.016, 0.013), 0.003); m.pipe(b, "chrome", [(-0.034, -r - 0.017, h - 0.008), (0.036, -r - 0.017, h - 0.008)], 0.0036, 8)
    # lid: pressed rings, a big plug with the fuse in it, a small one
    for q in (0.150, 0.086): m.turned(b, "barrel_red", [(q - 0.012, h - 0.0186), (q - 0.006, h - 0.0145), (q + 0.006, h - 0.0145), (q + 0.012, h - 0.0190)], UP, 36)
    plug = T((0.0, -0.118, h - 0.020)); small = T((0.052, 0.112, h - 0.020))
    m.turned(b, "dark_steel", [(0.040, 0), (0.040, 0.007), (0.034, 0.012), (0, 0.012)], plug @ UP, 28)
    m.turned(b, "bronze", [(0.026, 0.011), (0.026, 0.024), (0.022, 0.028), (0.010, 0.028), (0.008, 0.024), (0, 0.024)], plug @ UP, 8)
    m.turned(b, "chrome", [(0.018, 0), (0.018, 0.012), (0.014, 0.015), (0, 0.015)], small @ UP, 6)
    cord = [plug @ Vector(p) for p in ((0, 0, 0.018), (0, 0.004, 0.050), (0.012, 0.034, 0.078), (0.050, 0.050, 0.062), (0.074, 0.022, 0.034), (0.060, -0.020, 0.024))]
    m.pipe(b, "cord", cord, 0.0056, 10, 0.03, 4); m.pipe(b, "tape", [cord[-1] + (cord[-1] - cord[-2]).normalized() * t for t in (-0.012, 0.004)], 0.0066, 10)
    # handles on two sides
    for s in (-1, 1):
        for y in (-0.062, 0.062):
            m.block(b, "dark_steel", (s * (r - 0.006), y, 0.522), (0.016, 0.030, 0.044), 0.003); m.bolt(b, (s * (r + 0.002), y, 0.510), (s, 0, 0), 0.0036)
        m.pipe(b, "steel", [(s * (r + 0.000), -0.062, 0.528), (s * (r + 0.042), -0.062, 0.536), (s * (r + 0.042), 0.062, 0.536), (s * (r + 0.000), 0.062, 0.528)], 0.0066, 12, 0.016, 5)
        m.pipe(b, "rubber_grip", [(s * (r + 0.042), -0.040, 0.536), (s * (r + 0.042), 0.040, 0.536)], 0.0115, 14)
    # sign of fire, twice, and what is inside
    for turn in (0.0, math.pi):
        sign = 0.078
        for size, mat, lift in ((sign + 0.006, "tape", 0.0012), (sign, "saw_orange", 0.0017)): wrapped(m, b, mat, [[(-size, 0), (0, -size), (size, 0), (0, size)]], r, 0.310, lift, turn)
        wrapped(m, b, "tape", split([(x * 0.86, z * 0.86) for x, z in FLAME]), r, 0.310, 0.0023, turn); wrapped(m, b, "saw_orange", split([(x * 0.86, z * 0.86) for x, z in HEART]), r, 0.310, 0.0028, turn)
        for side in (-1, 1): words(m, b, "tape", "ОГНЕОПАСНО", 0.050, r, 0.294, turn + side * 0.92, 0.0013)
        words(m, b, "saw_white", "ГОРЮЧЕЕ", 0.056, r, 0.098, turn, 0.0012)


def barrel(): m = Machine(); barrel_body(m, "barrel"); return m.finish()


def barrel_in_hands():
    m = Machine(); barrel_body(m, "body"); objs = m.finish(); out = []
    for name, s in (("right", 1), ("left", -1)):
        grip = frame((s * (WIDE + 0.042), 0.0, 0.536), (0, 1, 0), (s * 0.85, 0, 0.55)); out += glove(name, grip, 0.0115, s < 0, toward(grip, (s * 0.52, -0.80, -0.30)), 0.8)
    return objs + out


# ---------------------------------------------------------------- powder and match
def powder():
    """Tin can with a long spout, tilted over the ground."""
    m = Machine(); b = "body"; at = R(rad(-24), 4, "X") @ UP
    m.turned(b, "olive", [(0, -0.075), (0.052, -0.075), (0.056, -0.071), (0.056, -0.064), (0.053, -0.060), (0.053, 0.052), (0.056, 0.056), (0.056, 0.063), (0.050, 0.068), (0.026, 0.092), (0.018, 0.098), (0, 0.098)], at, 34)
    m.turned(b, "saw_white", [(0.0532, -0.034), (0.0537, -0.033), (0.0537, 0.026), (0.0532, 0.027)], at, 34)
    m.turned(b, "bronze", [(0, 0.096), (0.020, 0.096), (0.021, 0.100), (0.021, 0.112), (0.016, 0.117), (0, 0.118)], at, 12)
    tilt = R(rad(-24), 4, "X")
    m.pipe(b, "olive", [tilt @ Vector(p) for p in ((0, 0.040, 0.020), (0, 0.082, 0.036), (0, 0.128, 0.078), (0, 0.166, 0.108), (0, 0.186, 0.112))], [0.017, 0.0145, 0.0105, 0.0085, 0.0095], 14)
    side = tilt @ R(rad(62), 4, "Z")  # the handle stands off to the right, or the fist would hide the can
    m.pipe(b, "dark_steel", [side @ Vector(p) for p in ((0, -0.050, 0.052), (0, -0.092, 0.058), (0, -0.104, 0.026), (0, -0.104, -0.034), (0, -0.090, -0.056), (0, -0.050, -0.052))], 0.0080, 12, 0.022, 5)
    for s in (-1, 1):
        flank = tilt @ R(rad(-28), 4, "Z") @ T((s * 0.0545, 0, -0.004))
        m.plate(b, "saw_orange", [(-0.024, 0), (0, -0.024), (0.024, 0), (0, 0.024)], -0.0010, 0.0010, 0, 1, (), flank)
        for tri in split([(x * 0.38, z * 0.38) for x, z in FLAME]): m.plate(b, "tape", tri, s * 0.0014 - 0.0004, s * 0.0014 + 0.0004, 0, 1, (), flank)
    objs = m.finish(); grip = frame(side @ Vector((0, -0.104, -0.004)), tilt.to_3x3() @ Vector((0, 0.03, 1)), (0.95, -0.55, 0))
    return objs + glove("right", grip, 0.0105, True, toward(grip, (0.50, -0.80, -0.42)))


def match():
    """A long match for bad weather, its head already burning."""
    m = Machine(); b = "body"; way = Vector((0.10, 0.80, 0.52)).normalized(); at = Vector((0, 1, 0)).rotation_difference(way).to_matrix().to_4x4()
    m.pipe(b, "wood_raw", [at @ Vector((0, y, 0)) for y in (-0.055, 0.0, 0.10, 0.165)], [0.0040, 0.0042, 0.0041, 0.0040], 8)
    m.pipe(b, "wire", [at @ Vector((0, y, 0)) for y in (0.150, 0.165, 0.176, 0.196, 0.204)], [0.0042, 0.0046, 0.0062, 0.0058, 0.0030], 10)
    objs = m.finish(); grip = frame((0, 0, 0), way, (-0.55, -0.2, 0.75))
    return objs + glove("left", grip, 0.0062, False, toward(grip, (-0.42, -0.80, -0.50)))


THINGS = {"disc/launcher": launcher, "disc/disc": disc, "barrel/barrel": barrel, "barrel/barrel_in_hands": barrel_in_hands, "barrel/powder": powder, "barrel/match": match}
PIVOTS = {"disc": SEAT, "wheel": WHEEL, "needle": tuple(DIAL.translation)}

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
        bake_ao(objs, 48, 0.3 if path == "barrel/barrel" else 0.12)
        for ob in objs:
            if path == "disc/launcher" and ob.name in PIVOTS: pivot(ob, PIVOTS[ob.name])
            if "wrist" in ob: pivot(ob, ob["wrist"]); del ob["wrist"]  # the arm turns where the glove ends
        os.makedirs(os.path.dirname(f"{out}/{path}"), exist_ok=True)
        export(f"{out}/{path}.glb", objs)
        print(path, {o.name: len(o.data.polygons) for o in objs})
