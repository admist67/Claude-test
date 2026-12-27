"""The walls of the brigade's yard for the brickworks and for the building site, each made of what that place had
plenty of, and the sixteen trophies from there; base_things.py puts them into its file. A wall is a frame
(wall_<map>) that stands from the beginning and what one hangs things on (boards_<map>), there once the orders are."""
import math
import bmesh, bpy
from mathutils import Matrix, Vector
from base_kit import DARK, IRON, OLD, R, RUST, T, face, out, picture, rad, ring, up
from smooth import fillet

CLAY, STEEL, WHITE = "clay", "steel", "paint_white"
HALF = 3.70       # of the boards of both walls
SITE = (1280, 720)  # the board at the gate of the building site, see tex_sign_site() in make_textures.py


def flat(m, part, mat, faces):
    """Single faces without a back, for what is too small to have one."""
    bm = bmesh.new()
    for f in faces: bm.faces.new([bm.verts.new(p) for p in f])
    return m._keep(part, bm, mat, None, False)


def bracket(m, p, x, z, w, by):
    """A little shelf on two irons."""
    m.block(p, OLD, (x, -by / 2, z - 0.014), (w, by, 0.028), 0.003, 1)
    for q in (-1, 1): m.pipe(p, DARK, [(x + q * (w / 2 - 0.05), -0.004, z - 0.16), (x + q * (w / 2 - 0.05), -0.012, z - 0.03), (x + q * (w / 2 - 0.05), -by + 0.02, z - 0.03)], 0.007, 5)


# ---------------------------------------------------------------- walls

def factory_wall(m):
    """Brick piers and a crane rail on top of them, between them sheets of steel."""
    p = "wall_factory"
    for q in (-1, 1):
        x = q * (HALF + 0.21); m.block(p, "brick", (x, 0.05, 1.42), (0.40, 0.40, 2.84), 0.006, 1); m.block(p, "concrete", (x, 0.05, 0.10), (0.52, 0.52, 0.20), 0.012, 1); m.block(p, "concrete", (x, 0.05, 2.87), (0.48, 0.48, 0.07), 0.010, 1)
    for z, w, h in ((2.915, 0.16, 0.018), (3.105, 0.16, 0.018), (3.01, 0.014, 0.18)): m.block(p, "crane_yellow", (0, 0.05, z), (2 * HALF + 1.0, w, h), 0.002, 1)
    for x in (-HALF / 3, HALF / 3): m.block(p, DARK, (x, 0.10, 1.45), (0.10, 0.10, 2.9), 0.006, 1); m.pipe(p, DARK, [(x, 0.13, 1.9), (x, 0.95, -0.02)], 0.028, 7)
    m.pipe(p, DARK, [(-HALF, 0.06, 0.34), (HALF, 0.06, 0.34)], 0.026, 6); m.pipe(p, DARK, [(-HALF, 0.06, 2.60), (HALF, 0.06, 2.60)], 0.026, 6)
    p = "boards_factory"; n = 5; w = 2 * HALF / n
    for i in range(n):
        x = -HALF + (i + 0.5) * w; m.block(p, "fence_sheet", (x, 0.008 if i % 2 else 0.014, 1.47), (w + 0.03, 0.012, 2.36), 0.002, 1)
    for i in range(n + 1):
        for k in range(9): m.turned(p, RUST, [(0.014, 0), (0.009, 0.009), (0, 0.011)], out(max(-HALF + 0.03, min(HALF - 0.03, -HALF + i * w)), 0.0, 0.36 + k * 0.2775), 5)


def site_wall(m):
    """A scaffold, boarded with what the floors were cast on."""
    p = "wall_site"; xs = (-HALF - 0.08, -1.25, 1.25, HALF + 0.08)
    for x in xs:
        for y in (0.08, 0.98):
            m.pipe(p, STEEL, [(x, y, 0.03), (x, y, 3.45 if y > 0.5 else 2.95)], 0.026, 8); m.block(p, OLD, (x, y, 0.012), (0.26, 0.26, 0.036), 0.004, 1)
        for z in (0.42, 2.62): m.pipe(p, STEEL, [(x, -0.02, z), (x, 1.08, z)], 0.024, 6)
        for y, z in ((0.08, 0.42), (0.08, 2.62), (0.98, 0.42), (0.98, 2.62)): m.turned(p, "hut_orange", [(0.030, -0.045), (0.050, -0.040), (0.050, 0.040), (0.030, 0.045)], up(x, y, z + 0.05), 8)
    for y, z in ((0.13, 0.42), (0.13, 2.62), (1.03, 0.42), (1.03, 2.62), (1.03, 3.30)): m.pipe(p, STEEL, [(xs[0] - 0.12, y, z), (xs[-1] + 0.12, y, z)], 0.024, 6)
    for a, b in ((0, 1), (3, 2)): m.pipe(p, STEEL, [(xs[a], 1.03, 0.30), (xs[b], 1.03, 2.70)], 0.022, 6)
    for y in (0.24, 0.50, 0.76): m.block(p, OLD, (0.02 * (y - 0.5), y, 2.665), (2 * HALF + 0.36, 0.24, 0.04), 0.004, 1)
    m.block(p, OLD, (0.4, 1.0, 2.79), (2 * HALF - 0.9, 0.03, 0.17), 0.004, 1)
    # a piece of the green net that kept the dust in, blown against its rail
    for x0, x1, low in ((-HALF, -1.35, 0.0), (-1.35, -0.2, 0.42)):
        n = 9; rows = [(3.30, 0.0), (3.02, 0.05), (2.72 + low * 0.5, 0.02)]
        faces = []
        at = lambda i, k: (x0 + (x1 - x0) * i / n, 1.06 + rows[k][1] * math.sin(i * 1.9 + k), rows[k][0] - (0.05 * math.sin(i * 1.3) if k == 2 else 0))
        for i in range(n):
            for k in range(2): faces.append([at(i, k + 1), at(i + 1, k + 1), at(i + 1, k), at(i, k)])
        flat(m, p, "net_green", faces + [f[::-1] for f in faces])
    p = "boards_site"; w = 2 * HALF / 3; h = 1.18
    for i in range(3):
        for k in range(2):
            x, z = -HALF + (i + 0.5) * w, 0.30 + (k + 0.5) * h; y = 0.010 + 0.004 * ((i + k) % 2)
            m.block(p, "wood_raw", (x, y + 0.004, z), (w - 0.006, 0.014, h - 0.006), 0.002, 1); m.block(p, "oxide", (x, y - 0.004, z), (w - 0.022, 0.008, h - 0.022), 0.002, 1)
            for q in (-1, 1):
                for s in (-1, 1): m.turned(p, STEEL, [(0, 0), (0.017, 0), (0.017, 0.003), (0, 0.004)], out(x + q * (w / 2 - 0.10), y - 0.008, z + s * (h / 2 - 0.09)), 7)


# ---------------------------------------------------------------- from the brickworks

def turnstile(m):
    """From the way in: a grey box with three arms and two lamps. Stands on the ground."""
    p = "t_gatehouse"; x, y = -0.26, -0.66
    m.block(p, "concrete", (x + 0.02, y, 0.03), (0.52, 1.02, 0.06), 0.012, 1)
    m.block(p, "valve_blue", (x, y, 0.50), (0.26, 0.86, 0.90), 0.020, 2); m.block(p, STEEL, (x, y, 0.975), (0.30, 0.92, 0.05), 0.016, 2)
    m.block(p, "valve_blue", (x, y - 0.436, 0.55), (0.20, 0.012, 0.56), 0.004, 1); m.turned(p, STEEL, [(0, 0), (0.016, 0), (0.016, 0.010), (0, 0.012)], out(x + 0.06, y - 0.442, 0.60), 10)
    for q, mat in ((-1, "fuel_red"), (1, "machine_green")): m.turned(p, mat, [(0, 0), (0.030, 0), (0.026, 0.014), (0, 0.022)], out(x + q * 0.05, y - 0.460, 0.975) @ T((0, 0, 0)), 12)
    m.block(p, IRON, (x, y - 0.28, 1.002), (0.15, 0.12, 0.012), 0.004, 1)
    hub = Vector((x + 0.15, y, 0.80)); axis = Vector((0.7071, 0, -0.7071)); high = Vector((0.7071, 0, 0.7071)); side = Vector((0, 1, 0))
    m.block(p, STEEL, (x + 0.145, y, 0.80), (0.05, 0.30, 0.26), 0.018, 2)
    turn = Vector((0, 1, 0)).rotation_difference(axis).to_matrix().to_4x4()
    m.turned(p, "chrome", [(0, -0.04), (0.105, -0.04), (0.105, 0.03), (0.075, 0.085), (0.03, 0.10), (0, 0.10)], T(hub) @ turn, 18)
    for k in range(3):
        a = rad(14 + 120 * k); way = (axis * 0.5774 + (high * math.cos(a) + side * math.sin(a)) * 0.8165).normalized(); root = hub + axis * 0.035
        m.pipe(p, "chrome", [root + way * 0.05, root + way * 0.50], 0.0185, 10); m.pipe(p, "rubber", [root + way * 0.50, root + way * 0.53], [0.022, 0.014], 10)


def silo_gate(m):
    """The slide of a silo, half shut, with the cement it died of. Its origin is the middle of the opening."""
    p = "t_silos"; r = 0.27
    circle = [(r * math.cos(a), r * math.sin(a)) for a in [i * math.tau / 24 for i in range(24)]]
    m.plate(p, "paint_grey", fillet([(-0.42, -0.42), (0.42, -0.42), (0.42, 0.46), (-0.42, 0.46)], 0.03, 3), 0.0, 0.030, 0.004, 1, [circle], face)
    ring(m, p, RUST, (0, -0.045, 0), r + 0.035, 0.022, None, 24, 6)
    for i in range(6): a = i * math.tau / 6 + 0.52; m.bolt(p, (0.36 * math.cos(a), -0.030, 0.36 * math.sin(a)), (0, -1, 0), 0.015, DARK)
    for q in (-1, 1): m.block(p, DARK, (q * 0.36, -0.052, 0.16), (0.055, 0.045, 1.12), 0.005, 1)
    m.block(p, "digger_steel", (0, -0.012, 0.0), (0.60, 0.010, 0.56), 0, 1)
    m.plate(p, "container_red", fillet([(-0.325, 0.03), (0.325, 0.03), (0.325, 0.80), (-0.325, 0.80)], 0.02, 2), 0.046, 0.060, 0.002, 1, at=face)
    m.pipe(p, DARK, [(-0.16, -0.060, 0.73), (-0.16, -0.135, 0.73), (0.16, -0.135, 0.73), (0.16, -0.060, 0.73)], 0.015, 8, 0.03, 4)
    # what ran through it, hard as stone: it fills the hole and hangs over the rim in three tongues
    crust = lambda pts, a, b: m.plate(p, "concrete", fillet(pts, 0.036, 3), a, b, min(0.024, (b - a) * 0.45), 2, at=face)
    crust([(-0.255, 0.04), (0.255, 0.04), (0.255, -0.09), (0.215, -0.17), (0.212, -0.40), (0.125, -0.40), (0.120, -0.235), (0.062, -0.262), (0.058, -0.64), (-0.040, -0.64), (-0.044, -0.265),
           (-0.098, -0.245), (-0.102, -0.50), (-0.188, -0.50), (-0.192, -0.19), (-0.255, -0.09)], 0.02, 0.088)
    crust([(-0.20, 0.03), (0.20, 0.03), (0.195, -0.09), (0.10, -0.18), (-0.10, -0.18), (-0.195, -0.09)], 0.075, 0.128)


def crane_hook(m):
    """The hook of the overhead crane in its block, on ropes from the rail; the kettle of the brigade hangs on it. Its origin is the eye of the hook."""
    p = "t_gantry"; y = -0.17
    for q in (-1, 1):
        for s in (-1, 1): m.pipe(p, "cable", [(q * 0.070, y + s * 0.028, 0.50), (q * 0.055, y * 0.6 + s * 0.028, 1.30)], 0.008, 5, caps=False)
    cheek = fillet([(-0.10, 0.20), (0.10, 0.20), (0.175, 0.34), (0.175, 0.50), (0.09, 0.64), (-0.09, 0.64), (-0.175, 0.50), (-0.175, 0.34)], 0.05, 4)
    for a in (0.10, 0.225): m.plate(p, "crane_yellow", cheek, a, a + 0.018, 0.004, 1, at=face)
    for k in (-1, 0, 1): m.plate(p, IRON, [(k * 0.10 - 0.035, 0.40 - 0.03), (k * 0.10 + 0.005, 0.40 - 0.03), (k * 0.10 + 0.045, 0.40 + 0.05), (k * 0.10 + 0.005, 0.40 + 0.05)], 0.243, 0.246, 0, 1, at=face)
    m.turned(p, DARK, [(0, -0.048), (0.155, -0.048), (0.160, -0.030), (0.125, 0.0), (0.160, 0.030), (0.155, 0.048), (0, 0.048)], T((0, y, 0.43)), 22)
    m.turned(p, STEEL, [(0, 0), (0.045, 0), (0.045, 0.02), (0.022, 0.03), (0, 0.03)], out(0, -0.243, 0.43 + 0.0), 12)
    m.block(p, DARK, (0, y, 0.215), (0.20, 0.12, 0.05), 0.012, 2); m.turned(p, DARK, [(0, 0.0), (0.036, 0.0), (0.036, 0.05), (0, 0.055)], up(0, y, 0.145), 12)
    bow = [(0.0, 0.17)] + [(0.004 + 0.105 * math.sin(rad(a)), 0.105 * math.cos(rad(a))) for a in (18, 45, 72, 100, 128, 155, 182, 209, 236, 262)] + [(-0.140, 0.045)]
    m.pipe(p, "digger_steel", [(a, y, b) for a, b in bow], [0.026, 0.027, 0.030, 0.034, 0.037, 0.040, 0.041, 0.040, 0.036, 0.030, 0.021, 0.010], 10)
    m.pipe(p, STEEL, [(0.055, y, 0.125), (-0.01, y - 0.006, 0.075), (-0.085, y, 0.032)], 0.007, 6)
    # the kettle: blue enamel, black from the fire
    z = -0.47; body = [(0, 0.0), (0.115, 0.0), (0.135, 0.02), (0.138, 0.07), (0.120, 0.145), (0.080, 0.185), (0.066, 0.19), (0.066, 0.20), (0.030, 0.222), (0, 0.226)]
    m.turned(p, "paint_blue", body, up(0, y, z), 24); m.turned(p, IRON, [(0, -0.004), (0.118, -0.004), (0.139, 0.019), (0.1395, 0.035), (0.137, 0.05)], up(0, y, z), 24)
    m.turned(p, "tape", [(0, 0), (0.014, 0.0), (0.018, 0.016), (0.010, 0.028), (0, 0.03)], up(0, y, z + 0.224), 10)
    m.pipe(p, "paint_blue", [(0.115, y, z + 0.055), (0.185, y, z + 0.10), (0.215, y, z + 0.165), (0.245, y, z + 0.185)], [0.030, 0.021, 0.015, 0.014], 10)
    m.pipe(p, DARK, [(-0.115, y, z + 0.135), (-0.135, y, z + 0.25), (-0.075, y, z + 0.40), (0.0, y, z + 0.435), (0.075, y, z + 0.40), (0.128, y, z + 0.25), (0.112, y, z + 0.135)], 0.0065, 6, 0.05, 4)


def no_smoking(m):
    """The round sign of the fuel store, scorched but whole: a cigarette, struck out. Its origin is its middle."""
    p = "t_fuel"; r = 0.30
    disc = lambda q, n=36: [(q * math.cos(i * math.tau / n), q * math.sin(i * math.tau / n)) for i in range(n)]
    m.plate(p, "zinc", fillet([(-0.34, -0.34), (0.34, -0.34), (0.34, 0.34), (-0.34, 0.34)], 0.035, 3), 0.004, 0.012, 0.002, 1, at=face)
    m.plate(p, WHITE, disc(r), 0.012, 0.018, 0, 1, at=face); m.plate(p, "fuel_red", disc(r), 0.018, 0.026, 0.002, 1, [disc(r - 0.052)[::-1]], face)
    turn = R(rad(45), 4, "Y"); m.block(p, "fuel_red", (0, -0.027, 0), (2 * r - 0.09, 0.008, 0.050), 0.002, 1, turn)
    m.block(p, IRON, (0.022, -0.0195, -0.012), (0.24, 0.006, 0.052), 0, 1); m.block(p, "clay", (-0.140, -0.0195, -0.012), (0.075, 0.006, 0.052), 0, 1); m.block(p, "fuel_red", (0.150, -0.0195, -0.012), (0.012, 0.007, 0.052), 0, 1)
    m.pipe(p, IRON, [(0.165, -0.020, 0.03), (0.185, -0.020, 0.075), (0.160, -0.020, 0.115), (0.180, -0.020, 0.16)], 0.007, 5, 0.03, 3)
    soot = lambda pts: m.plate(p, "tape", fillet(pts, 0.03, 3), 0.0125, 0.0295, 0, 1, at=face)
    soot([(-0.34, -0.34), (0.02, -0.34), (-0.03, -0.29), (-0.10, -0.30), (-0.15, -0.23), (-0.22, -0.24), (-0.25, -0.13), (-0.31, -0.10), (-0.34, 0.0)]); soot([(0.34, 0.34), (0.20, 0.34), (0.24, 0.28), (0.30, 0.26), (0.34, 0.16)])
    for x in (-0.29, 0.29):
        for z in (-0.29, 0.29): m.turned(p, RUST, [(0, 0), (0.014, 0), (0.010, 0.008), (0, 0.010)], out(x, -0.029 if x * z > 0 else -0.012, z), 7)


def first_brick(m):
    """The brick with the stamp of the works, on a shelf of its own. Its origin is the top of the shelf."""
    p = "t_kiln"; w, h, t = 0.36, 0.18, 0.11; bracket(m, p, 0, 0, 0.52, 0.20)
    lean = T((0, -0.115, h / 2 + 0.004)) @ R(rad(-9), 4, "X")
    ob = m.block(p, CLAY, (0, 0, 0), (w, t, h), 0.010, 2); ob.matrix_world = lean
    ob = picture(m, p, "sign_plates", (450, 915, 602, 988), -w / 2 + 0.012, w / 2 - 0.012, -h / 2 + 0.010, h / 2 - 0.010, -t / 2 - 0.0015); ob.matrix_world = lean
    for q in (-1, 1): m.pipe(p, "bronze", [(q * 0.10, -0.03, 0.10), (q * 0.10, -0.05, 0.004), (q * 0.10, -0.185, 0.004), (q * 0.10, -0.19, 0.035)], 0.006, 6)


def time_sheet(m):
    """The time sheet of the office in its frame, under it the tags of the seven who are at work. Its origin is its middle."""
    p = "t_office"; w, h = 0.98, 0.75
    m.block(p, OLD, (0, -0.010, -0.06), (w + 0.12, 0.020, h + 0.30), 0.004, 1)
    picture(m, p, "sign_plates", (529, 491, 1023, 869), -w / 2, w / 2, -h / 2 + 0.05, h / 2 + 0.05, -0.0215)
    for q in (-1, 1): m.block(p, "paint_brown", (q * (w / 2 + 0.018), -0.026, 0.05), (0.045, 0.030, h + 0.08), 0.005, 1); m.block(p, "paint_brown", (0, -0.026, 0.05 + q * (h / 2 + 0.018)), (w + 0.08, 0.030, 0.045), 0.005, 1)
    for i in range(7):
        x = -0.42 + i * 0.14; m.turned(p, "case_yellow", [(0, 0), (0.040, 0), (0.040, 0.005), (0, 0.006)], out(x, -0.026, -0.462), 14); m.turned(p, STEEL, [(0.006, 0), (0.006, 0.022), (0.010, 0.026), (0, 0.030)], out(x, -0.020, -0.418), 6)
    m.pipe(p, "cord", [(w / 2 + 0.02, -0.045, 0.36), (w / 2 + 0.045, -0.055, 0.10), (w / 2 + 0.02, -0.050, -0.10)], 0.004, 5); m.pipe(p, "paint_yellow", [(w / 2 + 0.02, -0.050, -0.08), (w / 2 + 0.030, -0.050, -0.25)], [0.009, 0.009], 6); m.pipe(p, "wood_raw", [(w / 2 + 0.030, -0.050, -0.25), (w / 2 + 0.032, -0.050, -0.285)], [0.009, 0.002], 6)


def beacon(m):
    """The red light from the top of the chimney, on the arm it had there. The glass (surface flash) blinks. Its origin is the flange."""
    p = "t_stack"; y = -0.26
    m.plate(p, DARK, fillet([(-0.09, -0.14), (0.09, -0.14), (0.09, 0.14), (-0.09, 0.14)], 0.02, 3), 0.0, 0.014, 0.003, 1, at=face)
    for q in (-1, 1):
        for s in (-1, 1): m.bolt(p, (q * 0.062, -0.014, s * 0.108), (0, -1, 0), 0.010, RUST)
    m.pipe(p, DARK, [(0, -0.01, -0.02), (0, y, -0.02), (0, y, 0.10)], 0.024, 10, 0.07, 5); m.pipe(p, DARK, [(0, -0.012, -0.11), (0, y + 0.05, -0.03)], 0.010, 6)
    base = [(0, 0.09), (0.135, 0.09), (0.145, 0.11), (0.140, 0.20), (0.150, 0.215), (0.150, 0.24), (0, 0.24)]
    m.turned(p, "crane_yellow", base, up(0, y, 0), 24); m.pipe(p, "rubber", [(0.10, y, 0.13), (0.17, y + 0.02, 0.10), (0.15, y + 0.12, -0.10), (0.05, -0.02, -0.17)], 0.009, 6, 0.05, 4)
    dome = [(0.108, 0.24), (0.120, 0.255), (0.112, 0.275), (0.121, 0.295), (0.112, 0.315), (0.121, 0.335), (0.112, 0.355), (0.118, 0.375), (0.100, 0.42), (0.060, 0.452), (0, 0.462)]
    m.turned(p, "flash", dome, up(0, y, 0), 22)
    for i in range(6):
        a = i * math.tau / 6 + 0.3; c, s = math.cos(a), math.sin(a)
        m.pipe(p, DARK, [(0.142 * c, y + 0.142 * s, 0.235), (0.142 * c, y + 0.142 * s, 0.38), (0.10 * c, y + 0.10 * s, 0.462), (0, y, 0.492)], 0.0055, 5, 0.05, 3)
    m.turned(p, DARK, [(0.137, -0.006), (0.147, -0.006), (0.147, 0.006), (0.137, 0.006), (0.137, -0.006)], up(0, y, 0.315), 22); m.turned(p, DARK, [(0, 0), (0.022, 0), (0.022, 0.012), (0, 0.016)], up(0, y, 0.486), 10)


def steam_whistle(m):
    """The whistle that called to lunch: a brass bell over its bowl, the lever and the chain one pulls. Its origin is the flange below."""
    p = "t_works"; y = -0.20; b = "bronze"
    m.plate(p, DARK, fillet([(-0.10, -0.10), (0.10, -0.10), (0.10, 0.10), (-0.10, 0.10)], 0.03, 3), 0.0, 0.016, 0.003, 1, at=face)
    for i in range(4): a = i * math.tau / 4 + 0.785; m.bolt(p, (0.10 * math.cos(a), -0.016, 0.10 * math.sin(a)), (0, -1, 0), 0.010, RUST)
    m.pipe(p, RUST, [(0, -0.01, 0), (0, y, 0), (0, y, 0.13)], 0.042, 12, 0.09, 6); m.turned(p, DARK, [(0.042, 0), (0.062, 0), (0.062, 0.03), (0.042, 0.03)], up(0, y, 0.10), 6)
    m.turned(p, b, [(0, 0.13), (0.050, 0.13), (0.072, 0.155), (0.072, 0.215), (0.045, 0.24), (0.034, 0.28), (0.050, 0.305), (0.122, 0.330), (0.128, 0.350), (0.112, 0.356), (0, 0.350)], up(0, y, 0), 22)
    m.turned(p, STEEL, [(0.016, 0.34), (0.016, 0.44), (0.0, 0.44)], up(0, y, 0), 8)
    m.turned(p, b, [(0.104, 0.415), (0.118, 0.405), (0.121, 0.42), (0.118, 0.70), (0.124, 0.715), (0.112, 0.745), (0.070, 0.775), (0.030, 0.785), (0, 0.785)], up(0, y, 0), 22); m.turned(p, IRON, [(0.104, 0.415), (0.100, 0.55), (0, 0.55)], up(0, y, 0), 16)
    for z in (0.47, 0.66): m.turned(p, b, [(0.118, z - 0.009), (0.127, z), (0.118, z + 0.009)], up(0, y, 0), 22)
    m.turned(p, STEEL, [(0, 0.78), (0.034, 0.78), (0.034, 0.805), (0.016, 0.812), (0.016, 0.840), (0, 0.845)], up(0, y, 0), 6)
    m.block(p, b, (0.085, y, 0.185), (0.05, 0.045, 0.045), 0.006, 1); m.pipe(p, DARK, [(0.10, y, 0.19), (0.20, y - 0.01, 0.235), (0.32, y - 0.01, 0.235)], 0.011, 8, 0.05, 4)
    for i in range(7): ring(m, p, DARK, (0.312, y - 0.01, 0.215 - i * 0.050), 0.019, 0.005, R(rad(90 * (i % 2)), 4, "Z"), 8, 4)
    ring(m, p, OLD, (0.312, y - 0.01, -0.170), 0.040, 0.011, None, 14, 6)


# ---------------------------------------------------------------- from the building site

def washstand(m):
    """The tank with the little rod one pushes up, soap, a towel, and the basin under it. Its origin is the middle of its board."""
    p = "t_huts"
    for i in range(4): m.block(p, "fence", (-0.24 + i * 0.16, -0.010, 0.03 - 0.012 * (i % 2)), (0.154, 0.020, 1.20), 0.004, 1)
    for z in (-0.42, 0.46): m.block(p, OLD, (0, 0.0, z), (0.62, 0.016, 0.07), 0, 1)
    tank = [(0.150, 0.10), (0.158, 0.11), (0.158, 0.36), (0.164, 0.365), (0.164, 0.385), (0.150, 0.390), (0.085, 0.425), (0, 0.430)]
    at = up(-0.06, -0.18, 0); m.turned(p, WHITE, [(0, 0.055), (0.030, 0.060)] + tank, at, 22); m.turned(p, "valve_blue", [(0, 0), (0.016, 0), (0.020, 0.016), (0, 0.022)], up(-0.06, -0.18, 0.43), 9)
    m.turned(p, "chrome", [(0, -0.055), (0.018, -0.050), (0.018, -0.030), (0.007, -0.026), (0.007, 0.06)], at, 9)
    for q in (-1, 1): m.block(p, WHITE, (-0.06 + q * 0.10, -0.022, 0.31), (0.03, 0.05, 0.10), 0.004, 1)
    m.block(p, OLD, (0.215, -0.065, 0.08), (0.16, 0.11, 0.018), 0.003, 1); m.block(p, "clay", (0.215, -0.065, 0.107), (0.085, 0.055, 0.036), 0.012, 2)
    # the basin, chipped enamel on two irons
    m.turned(p, WHITE, [(0, -0.400), (0.10, -0.400), (0.185, -0.330), (0.235, -0.285), (0.245, -0.288), (0.250, -0.278), (0.235, -0.272), (0.180, -0.318), (0.09, -0.385), (0, -0.386)], up(-0.04, -0.275, 0), 26)
    ring(m, p, "valve_blue", (-0.04, -0.275, -0.281), 0.247, 0.008, R(rad(90), 4, "X"), 26, 5)
    for q in (-1, 1): m.pipe(p, DARK, [(-0.04 + q * 0.13, -0.022, -0.49), (-0.04 + q * 0.13, -0.022, -0.365), (-0.04 + q * 0.13, -0.32, -0.345)], 0.010, 6)
    # the towel on its nail
    m.turned(p, RUST, [(0, 0), (0.006, 0), (0.006, 0.05), (0.012, 0.052), (0, 0.056)], out(0.27, -0.018, 0.52), 6); n = 5; rows = ((0.52, 0.012, 0.046), (0.40, 0.055, 0.034), (0.10, 0.075, 0.030), (-0.14, 0.080, 0.028))
    at = lambda i, k: (0.27 + (i / n * 2 - 1) * rows[k][1], -rows[k][2] - 0.012 * math.sin(i * 2.4 + 0.5) * min(k, 1), rows[k][0])
    cloth = [[at(i, k + 1), at(i + 1, k + 1), at(i + 1, k), at(i, k)] for i in range(n) for k in range(3)]; flat(m, p, "cloth_blue", cloth)
    flat(m, p, WHITE, [[Vector(at(i, 3)) + Vector((0, -0.002, z)) for i, z in ((0, h), (n, h), (n, h + 0.022), (0, h + 0.022))] for h in (0.03, 0.075)])


def coupler(m):
    """One coupler with the two tubes it held together. Its origin is where they cross."""
    p = "t_scaffolds"; y0, y1, r = -0.085, -0.185, 0.040
    m.pipe(p, STEEL, [(-0.50, y0, 0), (0.50, y0, 0)], r, 14); m.pipe(p, STEEL, [(0, y1, -0.46), (0, y1, 0.46)], r, 14)
    for x in (-0.42, 0.42): m.block(p, OLD, (x, -0.022, 0), (0.09, 0.044, 0.16), 0.004, 1); m.pipe(p, DARK, [(x, -0.03, 0.055), (x, y0 - 0.050, 0.030), (x, y0 - 0.050, -0.030), (x, -0.03, -0.055)], 0.007, 6, 0.03, 3)
    # two clamps back to back, each of two halves with a bolt and a nut
    for y, turn, s in ((y0, R(rad(90), 4, "Z"), 1), (y1, R(rad(90), 4, "X"), -1)):
        at = T((0, y, 0)) @ turn
        m.turned(p, "hut_orange", [(r + 0.002, -0.052), (r + 0.017, -0.050), (r + 0.017, 0.050), (r + 0.002, 0.052)], at, 18)
        for q in (-1, 1):
            spot = (0, y, q * (r + 0.034)) if s > 0 else (q * (r + 0.034), y, 0)
            m.block(p, "hut_orange", spot, (0.075, 0.050, 0.040) if s > 0 else (0.040, 0.050, 0.075), 0.008, 2)
        spot = Vector((0, y, r + 0.034)) if s > 0 else Vector((r + 0.034, y, 0))
        m.turned(p, "chrome", [(0, 0.0), (0.012, 0.0), (0.012, 0.075), (0, 0.078)], T(spot) @ R(rad(180), 4, "Z"), 8); m.turned(p, DARK, [(0, 0.022), (0.025, 0.022), (0.025, 0.046), (0, 0.048)], T(spot) @ R(rad(180), 4, "Z"), 6)
    m.block(p, "hut_orange", (0, (y0 + y1) / 2, 0), (0.09, 0.03, 0.09), 0.006, 1)


def helmet(m):
    """A hard hat on a peg, its front to the one who looks. Its origin is the peg."""
    p = "t_frame"; m.turned(p, OLD, [(0, 0), (0.022, 0), (0.018, 0.13), (0.026, 0.145), (0, 0.155)], out(0, 0, 0.045), 10)
    at = T((0, -0.185, -0.045)) @ R(rad(16), 4, "X"); n = 26; a0, b0 = 0.150, 0.185
    bm = bmesh.new(); rows = [(1.0, 0.0), (0.995, 0.05), (0.95, 0.10), (0.83, 0.155), (0.62, 0.195), (0.34, 0.215)]
    rings = [[bm.verts.new((a0 * k * math.cos(i * math.tau / n), b0 * k * math.sin(i * math.tau / n), z)) for i in range(n)] for k, z in rows]
    for a, b in zip(rings, rings[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rings[-1]); m._flatten(m._keep(p, bm, "crane_yellow", at))
    bm = bmesh.new(); far = lambda a: 1.13 + 0.17 * max(0.0, -math.sin(a)) ** 3  # the brim, longer over the eyes
    rim = [[bm.verts.new((a0 * k(i * math.tau / n) * math.cos(i * math.tau / n), b0 * k(i * math.tau / n) * math.sin(i * math.tau / n), z(i * math.tau / n))) for i in range(n)] for k, z in ((lambda a: 0.985, lambda a: 0.012), (far, lambda a: -0.004 - 0.016 * max(0.0, -math.sin(a))), (far, lambda a: -0.013 - 0.016 * max(0.0, -math.sin(a))), (lambda a: 0.93, lambda a: 0.0))]
    for a, b in zip(rim, rim[1:]):
        for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); m._keep(p, bm, "crane_yellow", at)
    for x, w in ((0, 0.030), (-0.062, 0.016), (0.062, 0.016)):  # ribs over the crown
        top = 0.222 if x == 0 else 0.205; path = [(x, -b0 * 0.93, 0.105), (x, -b0 * 0.80, 0.170), (x, -b0 * 0.45, top - 0.008), (x, 0, top), (x, b0 * 0.45, top - 0.008), (x, b0 * 0.80, 0.168)]
        ob = m.pipe(p, "crane_yellow", path, w / 2, 6); ob.matrix_world = at
    for q in (-1, 1): ob = m.pipe(p, "tape", [(q * a0 * 0.97, -0.02, 0.0), (q * 0.12, -0.05, -0.12), (q * 0.03, -0.07, -0.20), (0, -0.07, -0.205)], 0.006, 5, 0.05, 3); ob.matrix_world = at


def lever(m):
    """The lever of the excavator from the site, on a shelf: a bent rod out of its rubber boot. Its origin is the top of the shelf."""
    p = "t_donor"; y = -0.15; bracket(m, p, 0, 0, 0.46, 0.30)
    m.plate(p, "digger_old", fillet([(-0.15, -0.115), (0.15, -0.115), (0.15, 0.115), (-0.15, 0.115)], 0.03, 3), 0.0, 0.016, 0.004, 1, at=T((0, y, 0)) @ R(rad(-90), 4, "Y") @ R(rad(90), 4, "X"))
    for q in (-1, 1):
        for s in (-1, 1): m.turned(p, DARK, [(0, 0.014), (0.012, 0.014), (0.012, 0.022), (0, 0.024)], up(q * 0.125, y + s * 0.088, 0), 6)
    boot = [(0.098, 0.016)]
    for i in range(5): r = 0.092 - i * 0.013; z = 0.030 + i * 0.027; boot += [(r, z), (r - 0.018, z + 0.013)]
    m.turned(p, "rubber", boot + [(0.022, 0.165), (0.020, 0.178)], up(0, y, 0), 20)
    m.pipe(p, "chrome", [(0, y, 0.15), (0.0, y, 0.28), (0.055, y - 0.02, 0.42), (0.055, y - 0.02, 0.56)], 0.0125, 10, 0.09, 5)
    m.turned(p, STEEL, [(0, 0), (0.019, 0), (0.019, 0.022), (0, 0.024)], up(0.055, y - 0.02, 0.525), 6)
    knob = [(0.018, 0.545), (0.030, 0.560), (0.044, 0.590), (0.050, 0.622)]; m.turned(p, "tape", knob, up(0.055, y - 0.02, 0), 18)
    m.turned(p, STEEL, [(0.050, 0.622), (0.048, 0.645), (0.036, 0.668), (0.018, 0.680), (0, 0.683)], up(0.055, y - 0.02, 0), 18)  # worn bright


def trowel(m):
    """A stub of the wall as the mason left it, the trowel still in the mortar. Stands on the ground."""
    p = "t_wing"; L, D, H, J = 0.25, 0.12, 0.066, 0.013; y = -0.42
    for q in (-0.30, 0.0, 0.30): m.block(p, OLD, (q, y, 0.045), (0.10, 0.44, 0.09), 0.004, 1)
    for k in range(4): m.block(p, OLD, (0, y - 0.165 + k * 0.11, 0.102), (0.94, 0.095, 0.024), 0.003, 1)
    z0 = 0.114; tint = (CLAY, CLAY, "cloth", CLAY, "container_red")
    for row in range(6):
        n = (3, 3, 3, 3, 2, 1)[row]; off = 0.0 if row % 2 else 0.066; w = L + J
        for i in range(n):
            x = -0.40 + L / 2 + off + i * w - (0 if row % 2 else 0.066); z = z0 + row * (H + J) + J + H / 2
            for d in (-1, 1): m.block(p, tint[(row * 3 + i + (d > 0)) % 5], (x, y + d * (D / 2 + J / 2), z), (L, D, H), 0.004 if d < 0 or row > 3 else 0, 1)
        x0 = -0.40 + (0 if row % 2 else 0.0); wide = n * w - J
        m.block(p, "concrete", (x0 + wide / 2 + (off if row % 2 == 0 else 0) - (0.066 if row % 2 == 0 else 0), y, z0 + row * (H + J) + (H + J) / 2), (wide - 0.012, 2 * D + J - 0.014, H + J), 0.004, 1)
    top = z0 + 4 * (H + J)
    heap = [(0.150, 0.0), (0.135, 0.030), (0.095, 0.060), (0.045, 0.080), (0, 0.084)]; ob = m.turned(p, "concrete", heap, up(0.245, y - 0.01, top - 0.004), 16)
    # blade, neck and handle, stuck in at a slant
    at = T((0.255, y - 0.03, top + 0.040)) @ R(rad(-24), 4, "Y") @ R(rad(16), 4, "X")
    ob = m.plate(p, STEEL, fillet([(0.0, -0.04), (0.052, 0.06), (0.068, 0.16), (0.050, 0.19), (-0.050, 0.19), (-0.068, 0.16), (-0.052, 0.06)], 0.012, 2), -0.0015, 0.0015, 0, 1, at=face); ob.matrix_world = at @ ob.matrix_world
    ob = m.pipe(p, DARK, [(0, 0, 0.18), (0, -0.045, 0.205), (0, -0.05, 0.25), (0, -0.05, 0.28)], 0.0065, 7, 0.03, 4); ob.matrix_world = at
    ob = m.turned(p, "wood_raw", [(0, 0.27), (0.014, 0.27), (0.019, 0.30), (0.021, 0.35), (0.016, 0.39), (0.020, 0.41), (0.012, 0.425), (0, 0.428)], up(0, -0.05, 0)); ob.matrix_world = at @ ob.matrix_world


def fan(m):
    """The little fan from the cab of the tower crane, on a shelf. Its origin is the top of the shelf."""
    p = "t_crane"; y, z, r = -0.16, 0.34, 0.215; bracket(m, p, 0, 0, 0.46, 0.30)
    m.turned(p, WHITE, [(0, 0.0), (0.125, 0.0), (0.125, 0.016), (0.090, 0.034), (0.028, 0.046), (0.022, 0.10), (0.020, 0.22), (0, 0.22)], up(0, y + 0.02, 0), 22)
    m.turned(p, "fuel_red", [(0, 0), (0.014, 0), (0.012, 0.008), (0, 0.010)], T((0.06, y - 0.055, 0.030)) @ R(rad(90), 4, "X"), 8)
    m.turned(p, WHITE, [(0, 0.115), (0.030, 0.11), (0.055, 0.08), (0.062, 0.02), (0.062, -0.03), (0.040, -0.045), (0, -0.045)], T((0, y + 0.02, z)), 18)
    hub = T((0, y - 0.055, z)) @ R(rad(-6), 4, "X")
    for k in range(4):  # blades with a twist
        a = k * math.tau / 4 + 0.35; ob = m.plate(p, "valve_blue", fillet([(0.02, -0.022), (0.10, -0.072), (0.175, -0.060), (0.185, 0.010), (0.12, 0.052), (0.02, 0.022)], 0.02, 2), -0.002, 0.002, 0, 1, at=face)
        ob.matrix_world = hub @ R(-a, 4, "Y") @ R(rad(26), 4, "X") @ ob.matrix_world
    ob = m.turned(p, "chrome", [(0, -0.02), (0.032, -0.02), (0.030, 0.012), (0.018, 0.026), (0, 0.030)], hub @ R(rad(180), 4, "Z"), 14)
    for q, d in ((-0.050, r * 0.97), (0.0, r), (0.036, r * 0.96)): ring(m, p, STEEL, Vector(hub @ Vector((0, q, 0))), d, 0.0045, R(rad(-6), 4, "X"), 26, 5)
    for i in range(20):  # the guard before and behind
        a = i * math.tau / 20; c, s = math.cos(a), math.sin(a)
        ob = m.pipe(p, STEEL, [(c * 0.045, -0.062, s * 0.045), (c * r * 0.72, -0.060, s * r * 0.72), (c * r, 0.0, s * r), (c * r * 0.72, 0.045, s * r * 0.72)], 0.0028, 4, caps=False); ob.matrix_world = hub
    ob = m.turned(p, "fuel_red", [(0, 0), (0.048, 0), (0.046, 0.007), (0, 0.010)], hub @ T((0, -0.060, 0)) @ R(rad(180), 4, "Z"), 16)


def key_board(m):
    """Seventy-two keys on their nails, each with its tag. Its origin is the middle of the board."""
    p = "t_highrise"; w, h = 1.20, 0.98
    m.block(p, OLD, (0, -0.012, 0), (w, 0.024, h), 0.004, 1)
    for q in (-1, 1): m.block(p, "paint_brown", (q * (w / 2), -0.020, 0), (0.05, 0.045, h + 0.05), 0.005, 1); m.block(p, "paint_brown", (0, -0.020, q * (h / 2)), (w + 0.05, 0.045, 0.05), 0.005, 1)
    m.block(p, WHITE, (0, -0.027, 0.385), (0.62, 0.008, 0.130), 0.002, 1); picture(m, p, "sign_plates", (2, 918, 298, 974), -0.30, 0.30, 0.328, 0.442, -0.0320)
    tags = ("fuel_red", WHITE, "valve_blue"); keys, plates = {STEEL: [], "bronze": []}, {t: [] for t in tags}; y = -0.036
    for row in range(6):
        for k in range(12):
            x, z = -0.52 + k * 0.0945, 0.265 - row * 0.130; lean = 0.10 * math.sin(row * 5.1 + k * 2.3); s, c = math.sin(lean), math.cos(lean); i = row * 12 + k
            at = lambda a, b, d=0.0: (x + a * c + b * s, y - d, z - a * s + b * c)
            metal = keys[STEEL if i % 5 else "bronze"]
            metal.append([at(0.018 * math.cos(t), -0.014 + 0.018 * math.sin(t)) for t in [n * math.tau / 8 for n in range(8)]])
            metal.append([at(-0.005, -0.085), at(0.005, -0.085), at(0.005, -0.028), at(-0.005, -0.028)]); metal.append([at(0.005, -0.083), at(0.020, -0.083), at(0.020, -0.064), at(0.005, -0.064)])
            plates[tags[row % 3]].append([at(-0.034, -0.068, 0.004), at(-0.010, -0.068, 0.004), at(-0.006, -0.030, 0.004), at(-0.020, -0.018, 0.004), at(-0.034, -0.030, 0.004)])
    for mat, faces in list(keys.items()) + list(plates.items()): flat(m, p, mat, faces)
    for row in range(6): m.pipe(p, DARK, [(-0.55, -0.034, 0.262 - row * 0.130), (0.55, -0.034, 0.262 - row * 0.130)], 0.004, 4)


def passport(m):
    """The upper corner of the board at the gate: what the house was to be, and when. Stands on the ground, leaning against the wall."""
    p = "t_leftovers"; lean = T((0, -0.27, 0)) @ R(rad(-7), 4, "X"); w, h, z = 1.02, 1.30, 1.06; start = len(m.parts.get(p, []))
    m.block(p, "zinc", (0, 0, z), (w, 0.014, h), 0.003, 1); picture(m, p, "sign_site", (881, 1, 1279, 511), -w / 2 + 0.006, w / 2 - 0.006, z - h / 2 + 0.006, z + h / 2 - 0.006, -0.0085, SITE)
    for q in (-1, 1):
        m.block(p, DARK, (q * (w / 2 - 0.02), 0.026, 0.86), (0.045, 0.040, 1.70), 0.004, 1)
        for k in (0.50, 1.06, 1.62): m.turned(p, RUST, [(0, 0), (0.013, 0), (0.009, 0.007), (0, 0.009)], out(q * (w / 2 - 0.03), -0.008, k), 7)
    m.block(p, DARK, (0, 0.026, 0.56), (w - 0.06, 0.036, 0.045), 0.004, 1)
    m.plate(p, "concrete", fillet([(-0.62, 0.0), (-0.36, 0.0), (-0.38, 0.13), (-0.46, 0.17), (-0.58, 0.14)], 0.03, 3), -0.13, 0.11, 0.02, 1, at=face)  # its footing came along
    for ob in m.parts[p][start:]: ob.matrix_world = lean @ ob.matrix_world


def places(m): factory_wall(m); site_wall(m)


def trophies(m):
    for one in (turnstile, silo_gate, crane_hook, no_smoking, first_brick, time_sheet, beacon, steam_whistle, washstand, coupler, helmet, lever, trowel, fan, key_board, passport): one(m)
