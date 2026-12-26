"""What the modified hammer, saw and breaker carry: python mods_a.py OUT_DIR [hammer saw breaker]
Every modification is one object with the parts that move under it, in the axes of its tool."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Matrix, Vector
from kit import bake_ao, export
from power_tools import BAR, BAR_FROM, BAR_X, BAR_Z, bar_edge, circle, slot
from smooth import Machine, fillet, pivot

R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians


def loft(m, part, mat, sections, bevel=0.0, seg=2):
    """Closed solid through sections of equally many points."""
    bm = bmesh.new(); rings = [[bm.verts.new(p) for p in s] for s in sections]; n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.6]
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
    ob = m._keep(part, bm, mat, None); m._flatten(ob); return ob


def upright(z): return T((0, 0, z)) @ R(rad(90), 4, "X")  # what is turned stands along the handle


def wrap(m, part, mat, z0, z1, r, pitch, sides=12, slant=0.32):
    """Tape or cord wound round the handle."""
    n = round((z1 - z0) / pitch); line = [(r - 0.0012, 0)]
    for i in range(n): line += [(r, i * pitch + pitch * 0.12), (r + 0.0006, i * pitch + pitch * 0.6), (r - 0.0010, (i + 1) * pitch)]
    ob = m.turned(part, mat, line, upright(z0), sides)
    ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
    for v in ob.data.vertices: v.co.z += v.co.y * slant
    return ob


def handle(m, part, mat, top, thick=0.0165):
    m.turned(part, mat, [(0, 0), (thick * 1.15, 0.0), (thick * 1.25, 0.012), (thick * 1.0, 0.05), (thick, 0.40), (thick * 0.98, 0.62), (thick * 1.12, top - 0.04), (thick * 1.12, top), (0, top)], upright(0), 14, 1.0)


# ---------------------------------------------------------------- hammer
def octagon(y, w, h, c, z):
    return [(w, y, z - c), (w, y, z + c), (c * w / h, y, z + h), (-c * w / h, y, z + h), (-w, y, z + c), (-w, y, z - c), (-c * w / h, y, z - h), (c * w / h, y, z - h)]


def heavy(m, p="heavy"):
    z = 0.835; handle(m, p, "wood_old", 0.885)
    wrap(m, p, "tape", 0.225, 0.345, 0.0190, 0.0100); wrap(m, p, "cord", 0.475, 0.625, 0.0188, 0.0075)
    # a forged head: thick striking ends, a waist round the eye
    rings = [(-0.128, 0.041), (-0.118, 0.050), (-0.078, 0.052), (-0.062, 0.045), (0.062, 0.045), (0.078, 0.052), (0.118, 0.050), (0.128, 0.041)]
    loft(m, p, "iron", [octagon(y, s, s * 1.06, s * 0.52, z) for y, s in rings], 0.003, 2)
    for s in (-1, 1): m.turned(p, "steel", [(0, 0), (0.036, 0), (0.0385, 0.0012), (0.036, 0.0034), (0, 0.0046)], T((0, s * 0.1275, z)) @ R(rad(0 if s > 0 else 180), 4, "X"), 20)
    # steel clamp round the waist with two bolts, straps down the handle
    for y in (-0.040, 0.040): loft(m, p, "chrome", [octagon(y - 0.009, 0.0485, 0.0512, 0.0255, z), octagon(y + 0.009, 0.0485, 0.0512, 0.0255, z)], 0.0018, 1)
    for s in (-1, 1):
        m.block(p, "chrome", (s * 0.0478, 0, z), (0.005, 0.070, 0.026), 0.0015, 1)
        for y in (-0.018, 0.018): m.bolt(p, (s * 0.0500, y, z), (s, 0, 0), 0.0075, "dark_steel")
        m.block(p, "steel", (s * 0.0195, 0, 0.715), (0.0045, 0.024, 0.165), 0.0018, 2)
        for h in (0.660, 0.735): m.bolt(p, (s * 0.0215, 0, h), (s, 0, 0), 0.0046, "dark_steel")
    m.turned(p, "steel", [(0.018, 0), (0.0245, 0.001), (0.0255, 0.005), (0.0255, 0.017), (0.0245, 0.021), (0.018, 0.022)], upright(0.636), 18)
    for a in (-0.007, 0.007): m.block(p, "steel", (a, 0, z + 0.0535), (0.0030, 0.030, 0.006), 0.0008, 1)  # wedges in the eye


def maul(m, p="maul"):
    z = 0.830; handle(m, p, "wood_raw", 0.872)
    wrap(m, p, "rubber_grip", 0.225, 0.340, 0.0186, 0.0140)
    # poll, cheeks and the edge that looks forward
    def section(y, t, lo, hi, c): return [(t, y, lo + c), (t, y, hi - c), (t - c * 0.8, y, hi), (-t + c * 0.8, y, hi), (-t, y, hi - c), (-t, y, lo + c), (-t + c * 0.8, y, lo), (t - c * 0.8, y, lo)]
    body = [(-0.098, 0.027, 0.794, 0.866, 0.006), (-0.090, 0.0325, 0.788, 0.872, 0.007), (-0.050, 0.0335, 0.786, 0.874, 0.007), (-0.032, 0.0300, 0.789, 0.871, 0.006), (0.030, 0.0345, 0.784, 0.876, 0.006), (0.052, 0.0290, 0.780, 0.881, 0.004), (0.088, 0.0165, 0.772, 0.891, 0.002)]
    loft(m, p, "barrel_red", [section(y, t, lo, hi, c) for y, t, lo, hi, c in body], 0.0012, 1)
    loft(m, p, "blade", [section(0.0878, 0.0163, 0.7722, 0.8908, 0.0018), section(0.112, 0.0080, 0.7665, 0.8975, 0.0010), section(0.134, 0.0007, 0.7640, 0.9010, 0.0002)])
    loft(m, p, "steel", [section(-0.1010, 0.0235, 0.798, 0.862, 0.005), section(-0.0975, 0.0268, 0.7945, 0.8655, 0.006)])
    for s in (-1, 1):  # wings that push the halves apart
        loft(m, p, "barrel_red", [[(s * 0.030, 0.004, 0.806), (s * 0.030, 0.004, 0.854), (s * 0.0435, 0.004, 0.850), (s * 0.0435, 0.004, 0.810)], [(s * 0.022, 0.066, 0.812), (s * 0.022, 0.066, 0.848), (s * 0.0245, 0.066, 0.846), (s * 0.0245, 0.066, 0.814)]], 0.0015, 1)
    # a rubber collar saves the handle from missed blows, a bright band tells it from the hammer
    m.turned(p, "rubber_grip", [(0.018, 0), (0.0225, 0.002), (0.0240, 0.010), (0.0240, 0.098), (0.0225, 0.106), (0.018, 0.108)], upright(0.676), 18)
    for i in range(5): m.turned(p, "rubber_grip", [(0.0238, 0), (0.0262, 0.002), (0.0262, 0.007), (0.0238, 0.009)], upright(0.686 + i * 0.0185), 18)
    m.turned(p, "case_yellow", [(0.0172, 0), (0.0184, 0.001), (0.0184, 0.027), (0.0172, 0.028)], upright(0.640), 16)
    m.block(p, "steel", (0, 0, 0.8735), (0.0032, 0.030, 0.006), 0.0008, 1)


def hammer():
    m = Machine(); heavy(m); maul(m); return m.finish(), {}


# ---------------------------------------------------------------- saw
def along(line, s):
    """Point, direction and the way out of a closed-ish line at the length s."""
    for a, b in zip(line, line[1:]):
        d = (b - a).length
        if s <= d: way = (b - a).normalized(); return a + way * s, way
        s -= d
    return line[-1], (line[-1] - line[-2]).normalized()


def edge_len(line): return sum((b - a).length for a, b in zip(line, line[1:]))


def segments(m, part, shift, line, x, pitch, size):
    """Diamond rim: a block on every other link, no teeth."""
    s = shift * pitch; end = edge_len(line); middle = sum((p for p in line), Vector()) / len(line)
    while s < end:
        p, way = along(line, s); up = Vector((1, 0, 0)).cross(way)
        if up.dot(Vector((0, 0, p.z - middle.z)) + Vector((0, p.y - middle.y, 0)) * 0.2) < 0: up = -up
        turn = Matrix((Vector((1, 0, 0)), way, up)).transposed().to_4x4()
        m.block(part, "bronze", Vector((x, 0, 0)) + p + up * size[2] * 0.42, size, 0.0010, 1, turn)
        q, w2 = along(line, min(s + pitch, end)); m.block(part, "dark_steel", Vector((x, 0, 0)) + q, (size[0] * 0.8, pitch * 0.92, size[2] * 0.7), 0.0008, 1, turn)
        s += pitch * 2


def diamond(m, p="diamond"):
    holes = [slot(BAR_FROM + 0.075, BAR_FROM + 0.150, BAR_Z, 0.0095), slot(BAR_FROM + 0.215, BAR_FROM + 0.290, BAR_Z, 0.0080)]
    m.plate(p, "bar_blue", bar_edge(0.001), BAR_X - 0.0036, BAR_X + 0.0036, 0.0008, 1, holes)
    m.plate(p, "saw_white", fillet([(BAR_FROM + 0.165, BAR_Z - 0.010), (BAR_FROM + 0.200, BAR_Z - 0.010), (BAR_FROM + 0.200, BAR_Z + 0.010), (BAR_FROM + 0.165, BAR_Z + 0.010)], 0.004), BAR_X - 0.0042, BAR_X + 0.0042, 0, 1)
    for i in range(4):  # nose sprocket
        a = i * math.tau / 4; m.bolt(p, (BAR_X - 0.0036, BAR_FROM + BAR - 0.004 + 0.012 * math.cos(a), BAR_Z + 0.012 * math.sin(a)), (-1, 0, 0), 0.0018, "dark_steel")
    rim = [Vector((0, y, z)) for y, z in bar_edge(0.0035)]
    segments(m, "diamond_a", 0.0, rim, BAR_X, 0.0165, (0.0098, 0.0215, 0.0125)); segments(m, "diamond_b", 1.0, rim, BAR_X, 0.0165, (0.0098, 0.0215, 0.0125))
    # water: a hose from behind along the cover, a tap, two jets at the bar; a guard over it
    m.pipe(p, "hose_blue", [(0.128, -0.420, -0.170), (0.122, -0.300, -0.095), (0.118, -0.130, -0.004), (0.116, 0.010, 0.050), (0.108, 0.082, 0.056)], 0.0082, 12, 0.10, 7)
    m.turned(p, "bronze", [(0.0095, 0), (0.0115, 0.001), (0.0115, 0.020), (0.0095, 0.021), (0.0085, 0.040), (0.0105, 0.041), (0.0105, 0.050), (0, 0.051)], T((0.108, 0.078, 0.056)) @ R(rad(-12), 4, "Z"), 14)
    m.block(p, "dynamite", (0.112, 0.103, 0.0735), (0.006, 0.034, 0.009), 0.0025, 2, R(rad(24), 4, "X")); m.turned(p, "bronze", [(0, 0), (0.004, 0), (0.004, 0.016), (0, 0.016)], T((0.112, 0.104, 0.058)) @ R(rad(90), 4, "X"), 10)
    for s in (-1, 1): m.pipe(p, "bronze", [(0.110, 0.122, 0.054), (BAR_X + s * 0.016, 0.142, 0.046), (BAR_X + s * 0.014, 0.172, 0.022)], 0.0036, 8, 0.012, 4)
    m.plate(p, "tape", fillet([(0.105, 0.040), (0.225, 0.036), (0.245, 0.020), (0.250, 0.026), (0.232, 0.050), (0.110, 0.060)], 0.008), BAR_X - 0.018, BAR_X + 0.018, 0.004, 2)
    for y in (-0.060, 0.030): m.block(p, "tape", (0.1185, y, 0.0275 + (0.012 if y > 0 else -0.004)), (0.022, 0.012, 0.024), 0.003, 1)


TUBE = 1.15  # length of a sliding tube of the pole
HEAD = 1.5  # the little saw is seen from five metres away
AXIS = (BAR_X, 0.0, BAR_Z)


def collar(m, part, y, r):
    m.turned(part, "tape", [(r - 0.004, y - 0.034), (r + 0.003, y - 0.033), (r + 0.004, y - 0.028), (r + 0.004, y - 0.004), (r + 0.002, y), (r - 0.004, y)], T((AXIS[0], 0, AXIS[2])), 18)
    m.pipe(part, "saw_orange", [(AXIS[0], y - 0.018, AXIS[2] - r - 0.002), (AXIS[0], y - 0.018, AXIS[2] - r - 0.016)], 0.0075, 10)


def pole(m, p="pole"):
    ax = T((AXIS[0], 0, AXIS[2])); r0 = 0.0212
    # clamp on the saw, the thick tube in it, a grip on that
    m.turned(p, "cast_grey", [(0.018, 0.100), (0.036, 0.100), (0.040, 0.106), (0.040, 0.158), (0.032, 0.176), (0.028, 0.215), (0.021, 0.218)], ax, 24)
    for i in range(6): a = i * math.tau / 6; m.bolt(p, (AXIS[0] + 0.033 * math.cos(a), 0.158, AXIS[2] + 0.033 * math.sin(a)), (0, 1, 0), 0.0034, "chrome")
    m.turned(p, "saw_orange", [(r0, 0.20), (r0, 0.12 + TUBE)], ax, 18)
    m.turned(p, "rubber_grip", [(r0, 0.30), (0.0272, 0.304), (0.0272, 0.500), (r0, 0.504)], ax, 18)
    for i in range(9): m.turned(p, "rubber_grip", [(0.0270, 0.315 + i * 0.020), (0.0295, 0.318 + i * 0.020), (0.0295, 0.325 + i * 0.020), (0.0270, 0.328 + i * 0.020)], ax, 18)
    for i in range(3): m.turned(p, "tape", [(r0 + 0.0002, 0.60 + i * 0.06), (r0 + 0.0006, 0.602 + i * 0.06), (r0 + 0.0006, 0.63 + i * 0.06), (r0 + 0.0002, 0.632 + i * 0.06)], ax, 18)
    collar(m, p, 0.12 + TUBE + 0.010, r0)
    # four tubes that slide out of each other; they start hidden in the first
    for n, (r, mat) in enumerate(((0.0186, "steel"), (0.0162, "saw_white"), (0.0140, "steel"), (0.0118, "saw_white"))):
        part = f"pole_{n + 1}"; m.turned(part, mat, [(r - 0.001, 0.12), (r, 0.121), (r, 0.12 + TUBE)], ax, 16)
        if n < 3: collar(m, part, 0.12 + TUBE + 0.008, r)
        for i in range(5): m.turned(part, "tape", [(r, 0.32 + i * 0.18), (r + 0.0004, 0.321 + i * 0.18), (r + 0.0004, 0.324 + i * 0.18), (r, 0.325 + i * 0.18)], ax, 16)
    # the little saw at the end: its origin is where the last tube ends
    h = "pole_head"; k = HEAD; at = T((AXIS[0], 0.12 + TUBE, AXIS[2])) @ Matrix.Scale(k, 4)
    m.turned(h, "cast_grey", [(0.0095, -0.045), (0.0165, -0.043), (0.0185, -0.030), (0.0185, 0.010), (0.014, 0.020)], at, 18)
    ob = m.plate(h, "saw_orange", fillet([(-0.012, -0.030), (0.074, -0.036), (0.092, -0.020), (0.092, 0.024), (0.066, 0.040), (0.004, 0.036), (-0.012, 0.020)], 0.012), -0.022, 0.018, 0.008, 3); ob.matrix_world = at
    ob = m.plate(h, "tape", fillet([(0.010, -0.024), (0.080, -0.026), (0.080, 0.018), (0.010, 0.022)], 0.010), 0.017, 0.026, 0.004, 2); ob.matrix_world = at
    for y, z in ((0.026, 0.0), (0.060, -0.004)): m.bolt(h, at @ Vector((0.026, y, z)), (1, 0, 0), 0.0045 * k, "chrome")
    end_at = 0.245
    tip = [(0.075, 0.021), (end_at, 0.018)] + [(end_at + 0.021 * math.sin(rad(180 * i / 8)), 0.018 * math.cos(rad(180 * i / 8))) for i in range(1, 8)] + [(end_at, -0.018), (0.075, -0.021)]
    ob = m.plate(h, "chrome", tip, -0.0022, 0.0022, 0.0005, 1, [slot(0.125, 0.180, 0, 0.0060)]); ob.matrix_world = at
    m.pipe(h, "dark_steel", [at @ Vector(q) for q in ((-0.006, 0.030, -0.034), (-0.006, 0.060, -0.060), (-0.006, 0.100, -0.068), (-0.006, 0.122, -0.052))], [0.0065 * k, 0.0065 * k, 0.0055 * k, 0.0030 * k], 10)  # hook for the branch
    line = [Vector((0, y, z)) for y, z in [(0.075 + i * (end_at - 0.075) / 12, 0.0235 - 0.003 * i / 12) for i in range(13)] + [(end_at + 0.024 * math.sin(rad(180 * i / 8)), 0.0205 * math.cos(rad(180 * i / 8))) for i in range(1, 8)] + [(end_at - i * (end_at - 0.075) / 12, -0.0205 - 0.003 * i / 12) for i in range(13)]]
    for part, shift in (("pole_links_a", 0.0), ("pole_links_b", 1.0)):
        s = shift * 0.0125; end = edge_len(line)
        while s < end:
            q, way = along(line, s); up = Vector((1, 0, 0)).cross(way); up = up if up.dot(Vector((0, (q.y - 0.16) * 0.2, q.z))) > 0 else -up
            turn = Matrix((Vector((1, 0, 0)), way, up)).transposed().to_4x4()
            m.block(part, "dark_steel", at @ (q - up * 0.0006), (0.0058 * k, 0.0110 * k, 0.0055 * k), 0.0008, 1, turn); m.block(part, "chrome", at @ (q + up * 0.0046), (0.0070 * k, 0.0066 * k, 0.0040 * k), 0.0006, 1, turn @ R(rad(12), 4, "X"))
            s += 0.0250


def saw():
    m = Machine(); diamond(m); pole(m); head = (AXIS[0], 0.12 + TUBE, AXIS[2])
    return m.finish(), {"pole_head": head, "pole_links_a": head, "pole_links_b": head}


# ---------------------------------------------------------------- breaker
DIAL = T((0.0, 0.020, 0.118)) @ R(rad(-38), 4, "X")  # looks back and up at the one who holds it; its axis is -Y


def wedge(m, p="wedge"):
    # adapter, a short fat cylinder, its head with bolts
    m.turned(p, "dark_steel", [(0, 0.372), (0.030, 0.372), (0.034, 0.378), (0.034, 0.394), (0.046, 0.400), (0.053, 0.404), (0.055, 0.410), (0, 0.411)], None, 28)
    m.turned(p, "case_yellow", [(0.055, 0.408), (0.055, 0.492)], None, 32)
    for y in (0.4085, 0.4865): m.turned(p, "chrome", [(0.055, y), (0.0585, y + 0.001), (0.0585, y + 0.006), (0.055, y + 0.007)], None, 32)
    for i in range(6): m.block(p, "tape", (0.0, 0.422 + i * 0.0115, 0.0552), (0.050 - abs(i - 2.5) * 0.004, 0.0050, 0.0014), 0, 1, R(rad(0), 4, "Y") @ R(rad(35), 4, "Z"))
    m.turned(p, "dark_steel", [(0, 0.491), (0.055, 0.492), (0.052, 0.500), (0.036, 0.508), (0.030, 0.524), (0, 0.526)], None, 28)
    for i in range(8): a = i * math.tau / 8 + 0.39; m.bolt(p, (0.044 * math.cos(a), 0.500, 0.044 * math.sin(a)), (0, 1, 0), 0.0044, "chrome")
    # pressure hose from the housing, with its fittings
    m.pipe(p, "rubber_grip", [(-0.046, 0.030, 0.050), (-0.086, 0.070, 0.092), (-0.094, 0.230, 0.106), (-0.082, 0.380, 0.092), (-0.040, 0.440, 0.070)], 0.0088, 12, 0.07, 7)
    m.turned(p, "chrome", [(0, 0), (0.0125, 0.0), (0.0125, 0.016), (0.0095, 0.018), (0.0095, 0.030), (0, 0.030)], T((-0.030, 0.452, 0.056)) @ R(rad(45), 4, "Z") @ R(rad(35), 4, "X"), 6)
    m.turned(p, "chrome", [(0, 0), (0.0125, 0.0), (0.0125, 0.014), (0.0095, 0.016), (0.0095, 0.026), (0, 0.026)], T((-0.036, 0.022, 0.044)) @ R(rad(48), 4, "Z") @ R(rad(35), 4, "X"), 6)
    # pressure gauge
    m.pipe(p, "bronze", [(0, 0.030, 0.060), (0, 0.030, 0.095)], 0.0085, 10)
    m.turned(p, "chrome", [(0, 0.010), (0.034, 0.010), (0.0385, 0.006), (0.0385, -0.008), (0.0360, -0.0115), (0.0335, -0.0115), (0.0335, -0.006), (0, -0.006)], DIAL, 32)
    m.turned(p, "saw_white", [(0, -0.0066), (0.0334, -0.0066)], DIAL, 32)
    for i in range(11):  # from 225 degrees round to -45: the last three are red
        a = rad(225 - i * 27); q = DIAL @ Vector((0.0275 * math.cos(a), -0.0074, 0.0275 * math.sin(a)))
        m.block(p, "dynamite" if i > 7 else "tape", q, (0.0075, 0.0010, 0.0026 if i % 5 else 0.0040), 0, 1, DIAL.to_3x3().to_4x4() @ R(-a, 4, "Y"))
    m.block("wedge_needle", "dynamite", DIAL @ Vector((0, -0.0090, 0.0095)), (0.0030, 0.0012, 0.0300), 0.0004, 1, DIAL.to_3x3().to_4x4()); m.turned("wedge_needle", "tape", [(0, 0), (0.0052, 0), (0.0052, -0.0022), (0, -0.0028)], DIAL @ T((0, -0.0086, 0)), 14)
    # two feathers and the tongue that drives them apart
    for s, part in ((-1, "wedge_left"), (1, "wedge_right")):
        ring = lambda y, r, flat: [(s * (flat + r * math.cos(rad(-90 + 180 * i / 9))), y, r * math.sin(rad(-90 + 180 * i / 9))) for i in range(10)]
        loft(m, part, "chrome", [ring(0.515, 0.0200, 0.0045), ring(0.540, 0.0210, 0.0045), ring(0.552, 0.0168, 0.0050), ring(0.690, 0.0135, 0.0052), ring(0.712, 0.0095, 0.0052)], 0.0010, 1)
        for i in range(5): loft(m, part, "dark_steel", [ring(0.572 + i * 0.022, 0.0176 - i * 0.0006, 0.0050), ring(0.578 + i * 0.022, 0.0164 - i * 0.0006, 0.0050)])
    m.block("wedge_core", "dark_steel", (0, 0.600, 0), (0.0088, 0.190, 0.026), 0.0015, 1); loft(m, "wedge_core", "dark_steel", [[(-0.0044, 0.694, -0.013), (0.0044, 0.694, -0.013), (0.0044, 0.694, 0.013), (-0.0044, 0.694, 0.013)], [(-0.0008, 0.724, -0.010), (0.0008, 0.724, -0.010), (0.0008, 0.724, 0.010), (-0.0008, 0.724, 0.010)]])


def vibro(m, p="vibro"):
    # neck and the round housing of the weight, lying across
    m.turned(p, "dark_steel", [(0, 0.372), (0.030, 0.372), (0.034, 0.378), (0.034, 0.394), (0.028, 0.400), (0.028, 0.430), (0, 0.431)], None, 28)
    side = T((0, 0.478, 0)) @ R(rad(90), 4, "Z")
    m.turned(p, "saw_orange", [(0, -0.086), (0.040, -0.086), (0.052, -0.080), (0.055, -0.070), (0.055, 0.070), (0.052, 0.080), (0.040, 0.086), (0, 0.086)], side, 34)
    for x in (-0.052, -0.026, 0.0, 0.026, 0.052): m.turned(p, "saw_orange", [(0.054, x - 0.004), (0.0600, x - 0.003), (0.0600, x + 0.003), (0.054, x + 0.004)], side, 34)
    for s in (-1, 1):
        m.turned(p, "dark_steel", [(0, 0), (0.030, 0), (0.030, 0.006), (0.022, 0.009), (0, 0.010)], T((s * 0.0855, 0.478, 0)) @ R(rad(-90 * s), 4, "Z"), 24)
        for i in range(5): a = i * math.tau / 5; m.bolt(p, (s * 0.0855, 0.478 + 0.0375 * math.cos(a), 0.0375 * math.sin(a)), (s, 0, 0), 0.0036, "chrome")
    m.pipe(p, "tape", [(-0.046, 0.060, 0.050), (-0.080, 0.110, 0.088), (-0.086, 0.260, 0.100), (-0.066, 0.400, 0.086), (-0.040, 0.455, 0.050)], 0.0062, 10, 0.06, 6)
    # the plate on four rubber springs
    q = "vibro_plate"
    for x in (-0.095, 0.095):
        for z in (-0.062, 0.062): m.turned(q, "rubber_grip", [(0.010, 0), (0.020, 0.003), (0.013, 0.009), (0.021, 0.015), (0.013, 0.021), (0.021, 0.027), (0.013, 0.033), (0.020, 0.039), (0.010, 0.042)], T((x, 0.514, z)), 16)
    for z in (-0.062, 0.062): m.block(q, "cast_grey", (0, 0.512, z), (0.230, 0.012, 0.030), 0.004, 2)
    m.block(p, "cast_grey", (0, 0.506, 0), (0.060, 0.030, 0.140), 0.005, 2)
    face = fillet([(-0.150, -0.105), (0.150, -0.105), (0.150, 0.105), (-0.150, 0.105)], 0.022, 5)
    lay = T((0, 0.556, 0)) @ R(rad(-90), 4, "Z")  # plates are cut in the plane of y and z, this one faces forward
    m.plate(q, "case_yellow", face, 0.0, 0.016, 0.004, 2, (), R(rad(90), 4, "Z") @ T((0.556, 0, 0)))
    m.plate(q, "rubber_grip", fillet([(-0.146, -0.101), (0.146, -0.101), (0.146, 0.101), (-0.146, 0.101)], 0.020, 5), 0.0, 0.020, 0.005, 2, (), R(rad(90), 4, "Z") @ T((0.570, 0, 0)))
    for i in range(5): m.block(q, "rubber_grip", (0, 0.5905, -0.076 + i * 0.038), (0.260, 0.008, 0.014), 0.003, 1)
    for i in range(7): x = -0.129 + i * 0.043; m.plate(q, "tape", [(x - 0.010, 0.081), (x + 0.006, 0.081), (x + 0.016, 0.1035), (x, 0.1035)], 0.5545, 0.5562, 0, 1, (), R(rad(90), 4, "Z"))
    for x in (-0.128, 0.128):
        for z in (-0.080, 0.062): m.bolt(q, (x, 0.556, z), (0, -1, 0), 0.0062, "chrome")


def breaker():
    m = Machine(); wedge(m); vibro(m)
    return m.finish(), {"wedge_needle": tuple(DIAL @ Vector((0, 0, 0))), "vibro_plate": (0, 0.556, 0)}


THINGS = {"hammer": hammer, "saw": saw, "breaker": breaker}
if __name__ == "__main__":
    out, wanted = sys.argv[1], sys.argv[2:]
    for name, make in THINGS.items():
        if wanted and name not in wanted: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        objs, pivots = make()
        for ob in objs:  # the parts of one modification only darken each other
            family = ob.name.split("_")[0]
            for other in objs: other.hide_render = other.name.split("_")[0] != family
            bake_ao([ob], 32, 0.10)
        for ob in objs: ob.hide_render = False
        for ob in objs:
            if ob.name in pivots: pivot(ob, pivots[ob.name])
        by = {o.name: o for o in objs}; bpy.context.view_layer.update()
        for ob in objs:
            root = by.get("pole_head") if ob.name.startswith("pole_links") else by.get(ob.name.split("_")[0])
            if root and root != ob: ob.parent = root; ob.matrix_parent_inverse = root.matrix_world.inverted()
        os.makedirs(f"{out}/{name}", exist_ok=True); export(f"{out}/{name}/mods.glb", objs)
        print(name, {o.name: len(o.data.polygons) for o in objs})
