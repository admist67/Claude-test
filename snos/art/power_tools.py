"""Chainsaw, breaker, winch and the bomber's beacon, as held in gloved hands, and what flies out of them:
python power_tools.py OUT_DIR [name ...]        +Y forward, +Z up, +X to the right."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import bake_ao, export
from smooth import Machine, fillet, pivot
from glove import glove

R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians


def frame(at, bar, back):
    """Where a fist closes: `bar` runs along the handle to the thumb, `back` is where the back of the hand looks."""
    z = Vector(bar).normalized(); y = Vector(back); y = (y - z * y.dot(z)).normalized(); x = y.cross(z)
    return Matrix.Translation(at) @ Matrix((x, y, z)).transposed().to_4x4()


def toward(m, way):
    """A direction of the world in the axes of a fist."""
    return tuple(m.to_3x3().inverted() @ Vector(way))


def circle(cy, cz, r, n=20): return [(cy + r * math.cos(i * math.tau / n), cz + r * math.sin(i * math.tau / n)) for i in range(n)]
def slot(y0, y1, z, r, n=6):
    a = [(y1 + r * math.cos(rad(-90 + 180 * i / n)), z + r * math.sin(rad(-90 + 180 * i / n))) for i in range(n + 1)]
    return a + [(y0 + r * math.cos(rad(90 + 180 * i / n)), z + r * math.sin(rad(90 + 180 * i / n))) for i in range(n + 1)]


# ---------------------------------------------------------------- chainsaw
BAR = 0.43          # how far the bar sticks out
BAR_X = 0.083       # plane of the chain
BAR_Z = -0.022
BAR_FROM = 0.145


def bar_edge(grow=0.0, n=10):
    """Rim of the guide bar from its heel along the top, round the nose and back."""
    h0, h1 = 0.033 + grow, 0.027 + grow; y0, y1 = BAR_FROM - 0.09, BAR_FROM + BAR
    top = [(y0 + (y1 - y0) * i / 12, BAR_Z + h0 + (h1 - h0) * i / 12 + 0.004 * math.sin(math.pi * i / 12)) for i in range(13)]
    nose = [(y1 + (0.030 + grow) * math.sin(rad(180 * i / n)), BAR_Z + h1 * math.cos(rad(180 * i / n))) for i in range(1, n)]
    return top + nose + [(y, 2 * BAR_Z - z) for y, z in top[::-1]]


def chain(m, part, shift):
    line = [Vector((0, y, z)) for y, z in bar_edge(0.0045)]
    far = [0.0]
    for a, b in zip(line, line[1:]): far.append(far[-1] + (b - a).length)
    pitch = 0.0165; s = shift * pitch; n = 0
    while s < far[-1]:
        i = max(j for j in range(len(far)) if far[j] <= s); i = min(i, len(line) - 2)
        p = line[i].lerp(line[i + 1], (s - far[i]) / max(far[i + 1] - far[i], 1e-6)); way = (line[i + 1] - line[i]).normalized()
        up = Vector((1, 0, 0)).cross(way) * 1.0
        out = Vector((0, p.y - (BAR_FROM + BAR * 0.5), 0)); up = up if up.dot(Vector((0, 0, p.z - BAR_Z)) + out * 0.2) > 0 else -up
        turn = Matrix((Vector((1, 0, 0)), way, up)).transposed().to_4x4()
        side = 1 if n % 2 else -1
        m.block(part, "dark_steel", Vector((BAR_X + side * 0.0028, 0, 0)) + p, (0.0022, 0.0150, 0.0085), 0.0012, 1, turn)
        if n % 2 == 0:  # a cutter: a hooked tooth with its depth gauge
            m.block(part, "chrome", Vector((BAR_X + side * 0.0012, 0, 0)) + p + up * 0.0062 - way * 0.002, (0.0075, 0.0085, 0.0028), 0.0008, 1, turn @ R(rad(9), 4, "X"))
            m.block(part, "dark_steel", Vector((BAR_X + side * 0.0028, 0, 0)) + p + up * 0.0045 + way * 0.0055, (0.0020, 0.0030, 0.0055), 0.0006, 1, turn)
        s += pitch; n += 1


def chainsaw():
    m = Machine(); b = "body"
    # crankcase and housing
    m.plate(b, "cast_grey", fillet([(-0.165, -0.078), (0.135, -0.078), (0.158, -0.052), (0.158, 0.012), (-0.165, 0.012)], 0.016), -0.062, 0.066, 0.008, 3)
    m.plate(b, "saw_orange", fillet([(-0.172, -0.030), (0.110, -0.030), (0.150, -0.004), (0.148, 0.042), (0.096, 0.088), (-0.030, 0.106), (-0.128, 0.098), (-0.172, 0.058)], [0.012, 0.012, 0.02, 0.03, 0.05, 0.05, 0.05, 0.03]), -0.066, 0.060, 0.017, 4)
    m.plate(b, "tape", fillet([(-0.150, 0.030), (-0.020, 0.036), (-0.012, 0.110), (-0.040, 0.1185), (-0.128, 0.1085), (-0.156, 0.082)], 0.012), -0.050, 0.044, 0.010, 3)  # filter cover
    for y in (-0.120, -0.095, -0.070): m.block(b, "cast_grey", (-0.003, y, 0.1115), (0.070, 0.008, 0.006), 0.002)
    m.turned(b, "steel", [(0, 0), (0.011, 0), (0.011, 0.006), (0.008, 0.009), (0, 0.009)], T((-0.003, -0.038, 0.112)) @ R(rad(90), 4, "X"), 18)
    m.block(b, "chrome", (-0.003, -0.038, 0.1215), (0.016, 0.0022, 0.0015), 0.0005)
    # cylinder fins behind the front handle
    for i in range(6): m.block(b, "cast_grey", (-0.003, 0.022 + i * 0.0125, 0.083 - i * 0.0035), (0.092, 0.0045, 0.046), 0.0015)
    m.turned(b, "rubber_grip", [(0, 0), (0.010, 0), (0.012, 0.012), (0.008, 0.022), (0, 0.024)], T((-0.003, 0.055, 0.100)) @ R(rad(90), 4, "X"), 16)  # spark plug boot
    # starter on the left: a dished cover with slots and a pull handle
    left = T((-0.064, -0.035, 0.012)) @ R(rad(90), 4, "Z")
    m.turned(b, "saw_orange", [(0.086, -0.004), (0.087, 0.006), (0.080, 0.016), (0.062, 0.021), (0.030, 0.0225), (0.026, 0.019), (0, 0.019)], left, 40)
    for i in range(20):
        a = i * math.tau / 20
        m.block(b, "tape", (-0.0815, -0.035 + 0.056 * math.cos(a), 0.012 + 0.056 * math.sin(a)), (0.009, 0.030, 0.0065), 0.002, 1, R(a, 4, "X"))
    m.turned(b, "steel", [(0, 0), (0.016, 0), (0.016, 0.003), (0, 0.004)], T((-0.0835, -0.035, 0.012)) @ R(rad(90), 4, "Z"), 24)
    m.pipe(b, "rubber_grip", [(-0.088, 0.036, 0.070), (-0.088, 0.036, 0.112)], 0.0085, 12); m.pipe(b, "tape", [(-0.084, 0.036, 0.090), (-0.066, 0.030, 0.074)], 0.003, 8)
    for y, z in ((-0.118, -0.055), (0.050, -0.055), (-0.118, 0.078), (0.052, 0.070)): m.bolt(b, (-0.0655, y, z), (-1, 0, 0), 0.0045)
    # caps for petrol and oil
    for y in (-0.125, 0.085):
        cap = T((-0.060, y, -0.050)) @ R(rad(90), 4, "Z")
        m.turned(b, "rubber_grip", [(0, 0), (0.019, 0), (0.019, 0.012), (0.016, 0.014), (0, 0.014)], cap, 14); m.block(b, "rubber_grip", (-0.076, y, -0.050), (0.006, 0.030, 0.006), 0.0015)
    # sprocket cover on the right, two nuts, spikes
    m.plate(b, "saw_white", fillet([(-0.085, -0.070), (0.110, -0.070), (0.142, -0.052), (0.142, 0.014), (0.100, 0.034), (-0.060, 0.034), (-0.085, 0.010)], 0.014), 0.0875, 0.108, 0.007, 3)
    m.plate(b, "cast_grey", fillet([(-0.070, -0.060), (0.120, -0.060), (0.120, 0.026), (-0.070, 0.026)], 0.01), 0.060, 0.089, 0.003, 1)
    for y in (0.058, 0.098): m.bolt(b, (0.108, y, -0.020), (1, 0, 0), 0.0065, "chrome")
    for i in range(5): m.block(b, "saw_orange", (0.1085, -0.060 + i * 0.016, -0.018), (0.002, 0.007, 0.056), 0.0008, 1, R(rad(18), 4, "X"))
    spikes = [(0.140, -0.072)]
    for i in range(5): z = -0.066 + i * 0.020; spikes += [(0.146, z), (0.166, z + 0.008), (0.146, z + 0.013)]
    m.plate(b, "steel", spikes + [(0.140, 0.036)], 0.0685, 0.0735, 0.001, 1)
    # muffler
    m.plate(b, "dark_steel", fillet([(0.145, -0.045), (0.190, -0.040), (0.192, 0.030), (0.146, 0.042)], 0.010), -0.052, 0.036, 0.008, 3)
    m.pipe(b, "dark_steel", [(-0.030, 0.188, 0.012), (-0.034, 0.204, 0.008)], 0.0085, 12)
    for x, z in ((-0.042, -0.030), (0.026, -0.030), (0.026, 0.024)): m.bolt(b, (x, 0.1905, z), (0, 1, 0), 0.004)
    # handles: a loop at the back and an arch over the front
    m.pipe(b, "rubber_grip", [(0.0, -0.150, 0.070), (0.0, -0.215, 0.066), (0.0, -0.318, 0.044), (0.0, -0.342, 0.006), (0.0, -0.326, -0.052), (0.0, -0.250, -0.074), (0.0, -0.150, -0.062)], 0.0175, 14, 0.035, 6, 0.95)
    m.plate(b, "tape", fillet([(-0.258, 0.026), (-0.222, 0.036), (-0.226, 0.020), (-0.240, 0.008), (-0.252, 0.010)], 0.004), -0.006, 0.006, 0.002, 1)  # trigger
    m.block(b, "tape", (0, -0.262, 0.079), (0.014, 0.052, 0.010), 0.004, 2, R(rad(12), 4, "X"))
    m.plate(b, "rubber_grip", fillet([(-0.350, -0.070), (-0.160, -0.086), (-0.160, -0.070), (-0.350, -0.056)], 0.006), -0.030, 0.034, 0.006, 2)  # foot plate
    m.pipe(b, "rubber_grip", [(0.074, 0.020, -0.066), (0.098, 0.022, -0.020), (0.092, 0.026, 0.128), (0.060, 0.034, 0.163), (-0.082, 0.040, 0.158), (-0.108, 0.036, 0.120), (-0.112, 0.028, -0.030), (-0.066, 0.020, -0.066)], 0.0125, 14, 0.036, 6)
    # hand guard, also the brake
    guard = T((-0.008, 0.088, 0.064)) @ R(rad(-20), 4, "X") @ R(rad(90), 4, "Z")
    windows = [fillet([(y - 0.0135, 0.036), (y + 0.0135, 0.036), (y + 0.0135, 0.086), (y - 0.0135, 0.086)], 0.010) for y in (-0.038, 0, 0.038)]
    m.plate(b, "tape", fillet([(-0.070, 0), (0.070, 0), (0.070, 0.040), (0.062, 0.108), (-0.062, 0.108), (-0.070, 0.040)], [0.004, 0.004, 0.03, 0.026, 0.026, 0.03]), -0.0035, 0.0035, 0.0022, 2, windows, guard)
    m.pipe(b, "rubber_grip", [guard @ Vector(q) for q in ((0, -0.066, 0.052), (0, -0.063, 0.092), (0, -0.044, 0.108), (0, 0.044, 0.108), (0, 0.063, 0.092), (0, 0.066, 0.052))], 0.0055, 10, 0.02, 5)
    for x in (-0.078, 0.062): m.plate(b, "tape", fillet([(0.050, 0.030), (0.092, 0.052), (0.104, 0.098), (0.090, 0.098), (0.050, 0.062)], 0.008), x - 0.004, x + 0.004, 0.002, 1)
    # guide bar
    holes = [slot(BAR_FROM + 0.055, BAR_FROM + 0.115, BAR_Z, 0.0085), slot(BAR_FROM + 0.165, BAR_FROM + 0.225, BAR_Z, 0.0075), slot(BAR_FROM + 0.275, BAR_FROM + 0.325, BAR_Z, 0.0065)]
    m.plate("bar", "chrome", bar_edge(), BAR_X - 0.0024, BAR_X + 0.0024, 0.0006, 1, holes)
    m.plate("bar", "saw_orange", fillet([(BAR_FROM + 0.020, BAR_Z - 0.013), (BAR_FROM + 0.040, BAR_Z - 0.013), (BAR_FROM + 0.040, BAR_Z + 0.013), (BAR_FROM + 0.020, BAR_Z + 0.013)], 0.004), BAR_X - 0.0030, BAR_X + 0.0030, 0, 1)
    for i in range(3): m.bolt("bar", (BAR_X - 0.0024, BAR_FROM + BAR - 0.004 + 0.012 * math.cos(i * 2.1), BAR_Z + 0.012 * math.sin(i * 2.1)), (-1, 0, 0), 0.0016, "dark_steel")
    chain(m, "chain_a", 0.0); chain(m, "chain_b", 1.0)
    objs = m.finish()
    rear = frame((0.0, -0.268, 0.056), (0, 1, 0.21), (0.25, 0, 1)); front = frame((-0.026, 0.0375, 0.161), (1, 0, 0), (0, 0.55, 0.85))
    return objs + glove("right", rear, 0.0195, False, toward(rear, (0.42, -0.80, -0.55)), 0.85) + glove("left", front, 0.0135, False, toward(front, (-0.40, -0.86, -0.45)), 0.9)


# ---------------------------------------------------------------- breaker
def breaker():
    m = Machine(); b = "body"
    # hammer tube and gear head
    m.turned(b, "cast_grey", [(0.030, 0.10), (0.048, 0.10), (0.052, 0.106), (0.052, 0.150), (0.046, 0.156), (0.046, 0.215), (0.050, 0.220), (0.050, 0.236), (0.044, 0.242), (0.040, 0.300), (0.043, 0.303), (0.043, 0.318), (0.036, 0.324), (0.022, 0.326)], None, 32)
    m.turned(b, "rubber_grip", [(0.036, 0.318), (0.040, 0.322), (0.041, 0.352), (0.036, 0.372), (0.027, 0.380), (0.018, 0.382)], None, 28)
    for i in range(10):
        a = i * math.tau / 10; m.block(b, "rubber_grip", (0.0405 * math.cos(a), 0.345, 0.0405 * math.sin(a)), (0.006, 0.026, 0.008), 0.0015, 1, R(-a, 4, "Y"))
    # housing: a long body with the motor hanging under it
    m.plate(b, "case_teal", fillet([(-0.215, -0.030), (-0.060, -0.052), (0.112, -0.052), (0.122, 0.046), (-0.070, 0.066), (-0.215, 0.058)], [0.02, 0.02, 0.014, 0.02, 0.04, 0.03]), -0.050, 0.050, 0.020, 4)
    m.plate(b, "case_teal", fillet([(-0.020, -0.175), (0.092, -0.175), (0.106, -0.030), (-0.045, -0.030)], 0.018), -0.046, 0.046, 0.018, 4)
    m.plate(b, "tape", fillet([(-0.030, -0.196), (0.098, -0.196), (0.102, -0.158), (-0.030, -0.158)], 0.012), -0.050, 0.050, 0.010, 3)
    m.plate(b, "tape", fillet([(-0.190, 0.030), (0.080, 0.022), (0.090, 0.036), (0.080, 0.048), (-0.190, 0.052)], 0.008), -0.0535, 0.0535, 0.004, 2)  # stripe along the sides
    for s in (-1, 1):
        for i in range(7): m.block(b, "tape", (s * 0.0445, 0.000 + i * 0.0125, -0.100), (0.006, 0.0055, 0.066), 0.0018, 1, R(rad(-8), 4, "X"))
        for y, z in ((-0.010, -0.150), (0.082, -0.150), (0.086, -0.044), (-0.190, -0.010), (0.100, 0.008)): m.bolt(b, (s * (0.0445 if z < -0.1 else 0.0485), y, z), (s, 0, 0), 0.0036, "dark_steel")
        m.plate(b, "case_yellow", fillet([(-0.120, -0.022), (-0.030, -0.030), (-0.030, 0.006), (-0.120, 0.012)], 0.006), s * 0.0495 - 0.0012, s * 0.0495 + 0.0012, 0.0005, 1)
        for i in range(4): y = -0.106 + i * 0.022; m.plate(b, "tape", [(y, -0.0235), (y + 0.009, -0.0245), (y + 0.017, 0.0075), (y + 0.008, 0.0085)], s * 0.0508 - 0.0005, s * 0.0508 + 0.0005, 0, 1)  # warning stripes
    for i in range(6): m.block(b, "tape", (0, -0.150 + i * 0.018, 0.0655 - i * 0.0004), (0.052, 0.007, 0.005), 0.002)
    # battery at the bottom
    m.plate(b, "rubber_grip", fillet([(-0.052, -0.262), (0.116, -0.262), (0.120, -0.200), (-0.056, -0.200)], 0.012), -0.052, 0.052, 0.010, 3)
    m.plate(b, "case_yellow", fillet([(0.108, -0.246), (0.1225, -0.246), (0.1225, -0.216), (0.108, -0.216)], 0.003), -0.028, 0.028, 0.002, 1)
    for i in range(4): m.block(b, "signal_green", (-0.018 + i * 0.012, 0.1228, -0.206), (0.007, 0.002, 0.003), 0.0008)
    # D handle behind on rubber bellows, bow handle in front
    for s in (0.046, -0.014):
        m.turned(b, "rubber_grip", [(0.012, 0), (0.017, -0.004), (0.013, -0.009), (0.017, -0.014), (0.013, -0.019), (0.016, -0.024), (0.011, -0.030)], T((0, -0.208, s)), 18)
    m.pipe(b, "tape", [(0, -0.226, 0.046), (0, -0.285, 0.050), (0, -0.318, 0.022), (0, -0.316, -0.052), (0, -0.282, -0.078), (0, -0.226, -0.016)], 0.0165, 14, 0.030, 6)
    m.pipe(b, "rubber_grip", [(0, -0.3195, 0.012), (0, -0.3185, -0.048)], 0.0190, 14)
    m.block(b, "saw_orange", (0, -0.300, -0.012), (0.012, 0.012, 0.040), 0.004)
    m.turned(b, "tape", [(0.050, 0.166), (0.056, 0.168), (0.056, 0.204), (0.050, 0.206)], None, 28)
    m.pipe(b, "dark_steel", [(-0.052, 0.186, -0.010), (-0.078, 0.186, -0.018), (-0.098, 0.186, -0.018)], 0.010, 12)
    m.pipe(b, "rubber_grip", [(-0.094, 0.186, -0.018), (-0.106, 0.186, -0.018), (-0.112, 0.186, -0.018), (-0.205, 0.186, -0.018), (-0.212, 0.186, -0.018), (-0.222, 0.186, -0.018)], [0.021, 0.021, 0.0155, 0.0165, 0.021, 0.017], 16)
    # chisel: hexagonal shank, collar, flat point
    m.turned("chisel", "chrome", [(0, 0.340), (0.0135, 0.340), (0.0135, 0.430), (0.019, 0.434), (0.019, 0.446), (0.0135, 0.450), (0.0130, 0.560)], None, 6)
    bm_points = [(-0.013, 0.558), (0.013, 0.558), (0.0165, 0.640), (0.0165, 0.668), (-0.0165, 0.668), (-0.0165, 0.640)]
    ob = m.plate("chisel", "chrome", [(p[1], p[0]) for p in bm_points], -0.0115, 0.0115, 0.0015, 1)
    for v in ob.data.vertices:
        if v.co.y > 0.60: v.co.x *= max(0.12, 1 - (v.co.y - 0.600) / 0.068)
    m.turned("chisel", "soil", [(0.0152, 0.470), (0.0154, 0.471), (0.0150, 0.4715)], None, 6)
    objs = m.finish()
    rear = frame((0, -0.319, -0.018), (0, -0.05, 1), (0.25, -1, 0)); front = frame((-0.158, 0.186, -0.018), (1, 0, 0), (0, 0.65, 0.75))
    return objs + glove("right", rear, 0.0195, True, toward(rear, (0.38, -0.86, -0.35)), 0.85) + glove("left", front, 0.0165, False, toward(front, (-0.34, -0.86, -0.42)), 0.95)


# ---------------------------------------------------------------- winch
def grapnel(m, part, at):
    """Forged hook with four claws, its tip towards +Y."""
    m.turned(part, "dark_steel", [(0, -0.02), (0.010, -0.02), (0.0125, -0.014), (0.0125, 0.028), (0.0085, 0.034), (0.0085, 0.100), (0.014, 0.108), (0.016, 0.124), (0.010, 0.140), (0, 0.146)], at, 18)
    m.turned(part, "chrome", [(0.0088, 0.045), (0.0118, 0.047), (0.0118, 0.056), (0.0088, 0.058)], at, 18)
    for i in range(4):
        turn = at @ R(rad(45 + 90 * i), 4, "Y")
        claw = [(0, 0.112, 0.006), (0, 0.128, 0.024), (0, 0.122, 0.052), (0, 0.092, 0.070), (0, 0.058, 0.074), (0, 0.034, 0.083)]
        path = fillet(claw, 0.03, 3, False); n = len(path)
        radii = [0.0075 * (1 - 0.86 * max(0, (j / (n - 1) - 0.55) / 0.45)) for j in range(n)]
        ob = m.pipe(part, "dark_steel", path, radii, 10); ob.data.transform(turn)
        web = m.plate(part, "dark_steel", [(0.104, 0.006), (0.120, 0.012), (0.112, 0.036), (0.100, 0.020)], -0.002, 0.002, 0.0005, 1); web.data.transform(turn)
    ring = [(0.0, -0.030 + 0.013 * math.cos(a), 0.013 * math.sin(a)) for a in [i * math.tau / 16 for i in range(17)]]
    o = m.pipe(part, "chrome", ring, 0.0034, 8, caps=False); o.data.transform(at)


def winch():
    m = Machine(); b = "body"
    # launching tube on top
    m.turned(b, "cast_grey", [(0.020, 0.060), (0.031, 0.060), (0.034, 0.064), (0.034, 0.300), (0.040, 0.304), (0.040, 0.332), (0.035, 0.336), (0.0255, 0.336), (0.0245, 0.300), (0.0245, 0.110), (0, 0.105)], T((0, 0, 0.052)), 30)
    for y in (0.110, 0.180, 0.250): m.turned(b, "dark_steel", [(0.034, y), (0.0375, y + 0.002), (0.0375, y + 0.010), (0.034, y + 0.012)], T((0, 0, 0.052)), 30)
    m.turned(b, "case_yellow", [(0.0402, 0.308), (0.0412, 0.309), (0.0412, 0.326), (0.0402, 0.327)], T((0, 0, 0.052)), 30)
    # frame: two cheeks that hold the drum
    cheek = fillet([(-0.215, -0.040), (-0.150, -0.075), (0.010, -0.075), (0.060, -0.020), (0.190, -0.012), (0.190, 0.028), (0.050, 0.075), (-0.060, 0.086), (-0.190, 0.060), (-0.215, 0.020)], 0.022)
    for s in (-1, 1):
        m.plate(b, "case_yellow", cheek, s * 0.046, s * 0.056, 0.0035, 2, [circle(-0.080, 0.006, 0.030, 22)])
        m.turned(b, "dark_steel", [(0.020, 0), (0.036, 0), (0.036, 0.005), (0.031, 0.008), (0.016, 0.009), (0.012, 0.013), (0, 0.014)], T((s * 0.0555, -0.080, 0.006)) @ R(rad(-90 * s), 4, "Z"), 26)
        for a in range(6): m.bolt(b, (s * 0.0625, -0.080 + 0.0265 * math.cos(a * 1.047), 0.006 + 0.0265 * math.sin(a * 1.047)), (s, 0, 0), 0.0032, "chrome")
        for y, z in ((-0.196, 0.030), (-0.196, -0.020), (0.030, 0.056), (0.170, 0.010), (0.100, 0.016)): m.bolt(b, (s * 0.056, y, z), (s, 0, 0), 0.0045)
        m.plate(b, "tape", [(-0.176, -0.052), (-0.168, -0.0575), (-0.128, 0.0745), (-0.140, 0.072)], s * 0.0562 - 0.0006, s * 0.0562 + 0.0006, 0, 1)
        m.plate(b, "tape", [(-0.196, -0.043), (-0.188, -0.047), (-0.150, 0.0705), (-0.161, 0.068)], s * 0.0562 - 0.0006, s * 0.0562 + 0.0006, 0, 1)
    for y, z in ((-0.200, -0.030), (-0.200, 0.045), (0.005, -0.066), (0.040, 0.066)): m.pipe(b, "steel", [(-0.05, y, z), (0.05, y, z)], 0.006, 10)
    # motor on the right with cooling ribs, switch box at the back
    m.turned(b, "cast_grey", [(0.0, 0.0), (0.040, 0.0), (0.044, 0.004), (0.044, 0.066), (0.038, 0.074), (0, 0.076)], T((0.058, -0.080, 0.006)) @ R(rad(-90), 4, "Z"), 30)
    for i in range(6): m.turned(b, "cast_grey", [(0.043, 0), (0.0485, 0.001), (0.0485, 0.004), (0.043, 0.005)], T((0.070 + i * 0.0098, -0.080, 0.006)) @ R(rad(-90), 4, "Z"), 30)
    m.pipe(b, "tape", [(0.100, -0.110, 0.045), (0.096, -0.150, 0.070), (0.050, -0.196, 0.066), (0.020, -0.215, 0.040)], 0.0048, 10, 0.03, 5)
    m.plate(b, "tape", fillet([(-0.262, -0.036), (-0.206, -0.036), (-0.206, 0.052), (-0.262, 0.040)], 0.012), -0.040, 0.040, 0.009, 3)
    m.turned(b, "dynamite", [(0, 0), (0.009, 0), (0.010, -0.004), (0.007, -0.008), (0, -0.009)], T((0.018, -0.262, 0.018)), 16)
    m.turned(b, "signal_green", [(0, 0), (0.0045, 0), (0.004, -0.004), (0, -0.005)], T((-0.016, -0.262, 0.018)), 12)
    # drum with the wound cable
    side = R(rad(90), 4, "Z")
    drum = T((0.0, -0.080, 0.006)) @ side
    m.turned("drum", "dark_steel", [(0.012, -0.043), (0.060, -0.043), (0.060, -0.038), (0.030, -0.037), (0.030, 0.037), (0.060, 0.038), (0.060, 0.043), (0.012, 0.043)], drum, 34)
    for layer, count in ((0.0365, 10), (0.0440, 10), (0.0505, 9)):
        for i in range(count):
            y = -0.0335 + (i + (0.5 if count == 9 else 0)) * 0.00744
            m.turned("drum", "cable", [(layer - 0.004, y - 0.0037), (layer + 0.0014, y - 0.0028), (layer + 0.0036, y), (layer + 0.0014, y + 0.0028), (layer - 0.004, y + 0.0037)], drum, 30)
    for a in range(5):
        for s in (-1, 1): m.turned("drum", "cast_grey", [(0, 0), (0.006, 0), (0.006, 0.002), (0, 0.002)], T((s * 0.043, -0.080 + 0.048 * math.cos(a * 1.257), 0.006 + 0.048 * math.sin(a * 1.257))) @ R(rad(-90 * s), 4, "Z"), 10)
    m.pipe(b, "cable", [(0.0, -0.045, 0.045), (0.0, 0.030, 0.050), (0.0, 0.110, 0.052)], 0.0038, 8)
    for z in (0.066, 0.036): m.pipe(b, "steel", [(-0.036, 0.034, z), (0.036, 0.034, z)], 0.0055, 12)
    # grips
    m.pipe(b, "rubber_grip", [(0, -0.170, -0.066), (0, -0.186, -0.120), (0, -0.196, -0.168)], [0.0195, 0.0185, 0.0205], 14, flat=0.85)
    m.plate(b, "tape", fillet([(-0.222, -0.176), (-0.172, -0.166), (-0.172, -0.180), (-0.222, -0.190)], 0.004), -0.018, 0.018, 0.003, 1)
    m.pipe(b, "tape", [(0, -0.150, -0.072), (0, -0.112, -0.082), (0, -0.112, -0.112), (0, -0.172, -0.124)], 0.0042, 8, 0.016, 4)
    m.plate(b, "dark_steel", fillet([(-0.150, -0.078), (-0.136, -0.078), (-0.128, -0.106), (-0.136, -0.110)], 0.004), -0.004, 0.004, 0.0015, 1)
    m.pipe(b, "rubber_grip", [(0, 0.150, -0.010), (0, 0.152, -0.050), (0, 0.150, -0.112)], [0.0165, 0.0175, 0.0195], 14)
    m.plate(b, "cast_grey", fillet([(0.118, -0.020), (0.186, -0.020), (0.186, 0.002), (0.118, 0.002)], 0.006), -0.022, 0.022, 0.004, 1)
    grapnel(m, "hook", T((0, 0.258, 0.052)))
    objs = m.finish()
    rear = frame((0, -0.186, -0.124), (0, 0.24, 1), (0.25, -1, 0)); front = frame((0, 0.152, -0.066), (0, 0.02, 1), (-0.75, -0.6, 0))
    return objs + glove("right", rear, 0.0185, True, toward(rear, (0.36, -0.86, -0.36))) + glove("left", front, 0.0175, False, toward(front, (-0.45, -0.74, -0.5)))


def hook():
    m = Machine(); grapnel(m, "hook", Matrix.Identity(4)); return m.finish()


# ---------------------------------------------------------------- beacon and bomb
def flare_body(m, b, at):
    m.turned(b, "olive", [(0, -0.078), (0.026, -0.078), (0.0295, -0.074), (0.0300, -0.066), (0.0285, -0.062), (0.0285, 0.046), (0.0300, 0.050), (0.0300, 0.058), (0.0260, 0.063), (0.0140, 0.066), (0, 0.066)], at, 30)
    m.turned(b, "saw_orange", [(0.0286, -0.006), (0.0293, -0.005), (0.0293, 0.030), (0.0286, 0.031)], at, 30)
    m.turned(b, "saw_white", [(0.0286, -0.016), (0.0292, -0.015), (0.0292, -0.011), (0.0286, -0.010)], at, 30)
    for i in range(6): a = i * math.tau / 6; m.turned(b, "tape", [(0, 0), (0.0036, 0), (0.0036, 0.0012), (0, 0.0012)], at @ T((0.019 * math.cos(a), 0.0632, 0.019 * math.sin(a))), 10)
    m.turned(b, "steel", [(0.0120, 0.064), (0.0120, 0.078), (0.0095, 0.081), (0.0095, 0.094), (0, 0.095)], at, 18)
    lever = [(0.099, -0.010), (0.099, 0.012), (0.090, 0.026), (0.050, 0.0375), (-0.020, 0.0385), (-0.040, 0.0345), (-0.041, 0.0325), (-0.020, 0.0360), (0.050, 0.0350), (0.087, 0.0235), (0.0955, 0.011), (0.0955, -0.010)]
    o = m.plate(b, "steel", lever, -0.0065, 0.0065, 0.0008, 1); o.data.transform(at)


def flare_ring(m, part, at):
    ring = [(0.026 + 0.0125 * math.cos(a), 0.088, 0.0 + 0.0125 * math.sin(a)) for a in [i * math.tau / 18 for i in range(19)]]
    o = m.pipe(part, "chrome", ring, 0.0015, 8, caps=False); o.data.transform(at)
    o = m.pipe(part, "chrome", [(0.0135, 0.088, 0), (-0.016, 0.088, 0)], 0.0013, 8); o.data.transform(at)


def flare(): m = Machine(); flare_body(m, "flare", Matrix.Identity(4)); return m.finish()


def flare_in_hand():
    m = Machine(); at = R(rad(68), 4, "X"); flare_body(m, "body", at); flare_ring(m, "ring", at)
    objs = m.finish(); grip = frame((0, 0, 0), at.to_3x3() @ Vector((0, 1, 0)), (0.55, 0.75, 0))
    return objs + glove("right", grip, 0.0300, True, toward(grip, (0.42, -0.80, -0.55)))


def bomb():
    m = Machine(); b = "bomb"
    m.turned(b, "olive", [(0, 0.86), (0.030, 0.852), (0.070, 0.82), (0.125, 0.74), (0.165, 0.62), (0.184, 0.46), (0.188, 0.28), (0.184, 0.08), (0.168, -0.12), (0.136, -0.32), (0.100, -0.50), (0.074, -0.66), (0.066, -0.80), (0, -0.80)], None, 40)
    m.turned(b, "case_yellow", [(0.150, 0.676), (0.1545, 0.674), (0.1655, 0.632), (0.1625, 0.628)], None, 40)
    m.turned(b, "chrome", [(0, 0.905), (0.012, 0.905), (0.020, 0.892), (0.026, 0.866), (0.036, 0.848), (0.030, 0.842)], None, 24)
    for y in (0.36, 0.02): m.turned(b, "dark_steel", [(0.186, y - 0.010), (0.1915, y - 0.008), (0.1915, y + 0.008), (0.186, y + 0.010)], None, 40)
    for y in (0.36, 0.02):
        ring = [(0, y + 0.020 * math.cos(a), 0.200 + 0.024 * math.sin(a)) for a in [i * math.tau / 16 for i in range(17)]]
        m.pipe(b, "dark_steel", ring, 0.006, 10, caps=False)
    for i in range(4):
        fin = [(-0.420, 0.060), (-0.560, 0.190), (-0.860, 0.190), (-0.860, 0.040), (-0.700, 0.040)]
        o = m.plate(b, "olive", fin, -0.005, 0.005, 0.002, 1); o.data.transform(R(rad(45 + 90 * i), 4, "Y"))
    m.turned(b, "olive", [(0.186, -0.860), (0.194, -0.860), (0.194, -0.660), (0.186, -0.660), (0.186, -0.860)], None, 40)
    m.turned(b, "tape", [(0.060, -0.801), (0.054, -0.806), (0, -0.806)], None, 24)
    for i in range(8): a = i * math.tau / 8; m.bolt(b, (0.176 * math.cos(a), 0.10, 0.176 * math.sin(a) * 1.0), (math.cos(a), 0, math.sin(a)), 0.007, "dark_steel")
    return m.finish()


THINGS = {"saw/chainsaw": chainsaw, "breaker/breaker": breaker, "winch/winch": winch, "winch/hook": hook,
          "beacon/flare_in_hand": flare_in_hand, "beacon/flare": flare, "beacon/bomb": bomb}
PIVOTS = {"drum": (0.0, -0.080, 0.006), "hook": None}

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
        bake_ao(objs, 48, {"beacon/bomb": 0.5, "winch/winch": 0.05}.get(path, 0.12))
        for ob in objs:
            if ob.name == "drum": pivot(ob, PIVOTS["drum"])
            if "wrist" in ob: pivot(ob, ob["wrist"]); del ob["wrist"]  # the arm turns where the glove ends
        os.makedirs(os.path.dirname(f"{out}/{path}"), exist_ok=True)
        export(f"{out}/{path}.glb", objs)
        print(path, {o.name: len(o.data.polygons) for o in objs})
